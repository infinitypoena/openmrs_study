# =============================================================================
# exportar_bd.ps1 — Respaldo de base de datos OpenMRS (Windows / PowerShell)
# =============================================================================
# Uso:
#   Desde el directorio del compose (donde esta docker-compose.yml):
#   .\db_scripts\exportar_bd.ps1
#   — o bien con ruta completa —
#   powershell -ExecutionPolicy Bypass -File .\db_scripts\exportar_bd.ps1
#
# Que hace:
#   1. Verifica que Docker este corriendo
#   2. Lee las credenciales del archivo .env del proyecto
#   3. Ejecuta mysqldump dentro del contenedor db (sin detener servicios)
#   4. Guarda el dump como .sql y lo comprime a .sql.gz
#   5. Elimina el .sql intermedio
#
# Archivo generado en backups_bd/:
#   openmrs_backup_YYYYMMDD_HHMMSS.sql.gz
#
# Requisitos:
#   - Docker Desktop instalado y corriendo
#   - Archivo .env en el directorio de docker-compose.yml con MYSQL_ROOT_PASSWORD
#   - Los contenedores del proyecto deben estar levantados (docker compose up -d)
# =============================================================================

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

# ─────────────────────────────────────────────────────────────────────────────
# 0. Resolver rutas relativas al script
# ─────────────────────────────────────────────────────────────────────────────

# Directorio donde vive este script (db_scripts/)
$scriptDir  = $PSScriptRoot

# Directorio donde esta docker-compose.yml (padre de db_scripts/)
$composeDir = Split-Path $scriptDir -Parent

# Carpeta de destino de los respaldos (compartida con importar_bd)
$backupDir  = Join-Path $composeDir "backups_bd"

# ─────────────────────────────────────────────────────────────────────────────
# 1. Verificar que Docker esta corriendo
# ─────────────────────────────────────────────────────────────────────────────
Write-Host ""
Write-Host ">>> [1/6] Verificando Docker..." -ForegroundColor Cyan

$dockerCheck = docker info --format "{{.ServerVersion}}" 2>&1
if ($LASTEXITCODE -ne 0) {
    Write-Host "ERROR: Docker no esta corriendo. Inicia Docker Desktop e intenta de nuevo." -ForegroundColor Red
    exit 1
}
Write-Host "    OK — Docker $dockerCheck" -ForegroundColor Green

# ─────────────────────────────────────────────────────────────────────────────
# 2. Leer variables del archivo .env del proyecto
# ─────────────────────────────────────────────────────────────────────────────
Write-Host ">>> [2/6] Leyendo credenciales del .env..." -ForegroundColor Cyan

$envFile = Join-Path $composeDir ".env"
if (-not (Test-Path $envFile)) {
    Write-Host "ERROR: No se encontro el archivo .env en: $composeDir" -ForegroundColor Red
    Write-Host "       Crea el .env a partir de .env.example antes de ejecutar este script." -ForegroundColor Yellow
    exit 1
}

# Parsear el .env: ignorar comentarios (#) y lineas vacias
$envVars = @{}
Get-Content $envFile | ForEach-Object {
    if ($_ -match '^\s*([^#=\s]+)\s*=\s*(.*)$') {
        # Eliminar comillas simples o dobles del valor si las hubiera
        $valor = $Matches[2].Trim().Trim('"').Trim("'")
        $envVars[$Matches[1]] = $valor
    }
}

# Usar el valor del .env o el valor por defecto de docker-compose.yml
$rootPassword = if ($envVars.ContainsKey("MYSQL_ROOT_PASSWORD") -and $envVars["MYSQL_ROOT_PASSWORD"] -ne "") {
    $envVars["MYSQL_ROOT_PASSWORD"]
} else {
    "openmrs"
}

Write-Host "    OK — Credenciales cargadas" -ForegroundColor Green

# ─────────────────────────────────────────────────────────────────────────────
# 3. Generar nombre de archivo con timestamp para identificar cada respaldo
# ─────────────────────────────────────────────────────────────────────────────
Write-Host ">>> [3/6] Preparando archivo de destino..." -ForegroundColor Cyan

$timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
$baseName  = "openmrs_backup_$timestamp"
$sqlFile   = Join-Path $backupDir "$baseName.sql"
$gzFile    = Join-Path $backupDir "$baseName.sql.gz"

# Crear la carpeta copias_bd/ si no existe (p. ej. primer uso)
if (-not (Test-Path $backupDir)) {
    New-Item -ItemType Directory -Path $backupDir | Out-Null
    Write-Host "    Carpeta copias_bd/ creada" -ForegroundColor Yellow
}

Write-Host "    Destino: $gzFile" -ForegroundColor Green

# ─────────────────────────────────────────────────────────────────────────────
# 4. Verificar que el servicio db esta levantado y saludable
# ─────────────────────────────────────────────────────────────────────────────
Write-Host ">>> [4/6] Verificando servicio db..." -ForegroundColor Cyan

# Navegar al directorio del compose para que docker compose reconozca el proyecto
Set-Location $composeDir

# Obtener el estado del servicio db
$psOutput = docker compose ps db 2>&1 | Out-String
if (-not ($psOutput -match "Up")) {
    Write-Host "ERROR: El servicio 'db' no esta en estado 'running'." -ForegroundColor Red
    Write-Host "       Ejecuta 'docker compose up -d' desde $composeDir" -ForegroundColor Yellow
    exit 1
}
Write-Host "    OK — Servicio db: running" -ForegroundColor Green

# ─────────────────────────────────────────────────────────────────────────────
# 5. Ejecutar mysqldump y guardar el resultado como archivo .sql
# ─────────────────────────────────────────────────────────────────────────────
Write-Host ">>> [5/6] Ejecutando mysqldump (puede tardar varios minutos)..." -ForegroundColor Cyan
$startTime = Get-Date

# Archivo temporal para capturar errores de mysqldump
$errFile = [System.IO.Path]::GetTempFileName()

# Argumentos del comando docker
# --single-transaction : genera un snapshot consistente sin bloquear tablas InnoDB
# --databases openmrs  : incluye CREATE DATABASE en el dump (mayor portabilidad)
# --routines           : incluye procedimientos almacenados
# --events             : incluye eventos programados
$dockerArgs = @(
    "compose", "exec", "-T", "db",
    "mysqldump",
    "-uroot", "-p$rootPassword",
    "--single-transaction",
    "--databases", "openmrs",
    "--routines",
    "--events"
)

# Start-Process redirige stdout directamente al archivo (sin buffering en memoria)
# Esto es importante para dumps grandes (puede superar 500 MB sin comprimir)
$proc = Start-Process `
    -FilePath "docker" `
    -ArgumentList $dockerArgs `
    -RedirectStandardOutput $sqlFile `
    -RedirectStandardError  $errFile `
    -WorkingDirectory $composeDir `
    -Wait -PassThru -NoNewWindow

if ($proc.ExitCode -ne 0) {
    # Mostrar el error reportado por mysqldump
    $errContent = Get-Content $errFile -Raw -ErrorAction SilentlyContinue
    Write-Host "ERROR: mysqldump fallo (codigo $($proc.ExitCode))." -ForegroundColor Red
    if ($errContent) { Write-Host $errContent -ForegroundColor Red }
    # Limpiar archivos parciales
    Remove-Item $sqlFile, $errFile -ErrorAction SilentlyContinue
    exit 1
}

Remove-Item $errFile -ErrorAction SilentlyContinue
Write-Host "    OK — Dump SQL generado: $(Split-Path $sqlFile -Leaf)" -ForegroundColor Green

# ─────────────────────────────────────────────────────────────────────────────
# 6. Comprimir el .sql a .sql.gz y eliminar el archivo intermedio
# ─────────────────────────────────────────────────────────────────────────────
Write-Host ">>> [6/6] Comprimiendo archivo..." -ForegroundColor Cyan

# Usar GZipStream de .NET para comprimir en streaming (sin cargar todo en memoria)
Add-Type -AssemblyName System.IO.Compression.FileSystem

$inputStream  = [System.IO.File]::OpenRead($sqlFile)
$outputStream = [System.IO.File]::Create($gzFile)
$gzStream     = New-Object System.IO.Compression.GZipStream(
    $outputStream,
    [System.IO.Compression.CompressionMode]::Compress
)

# Leer en bloques de 64 KB para no saturar la memoria con archivos grandes
$buffer = New-Object byte[] 65536
while (($bytesRead = $inputStream.Read($buffer, 0, $buffer.Length)) -gt 0) {
    $gzStream.Write($buffer, 0, $bytesRead)
}

# Cerrar streams en orden: gz → output → input
$gzStream.Close()
$outputStream.Close()
$inputStream.Close()

# Eliminar el .sql intermedio; el contenido ya esta dentro del .gz
Remove-Item $sqlFile
Write-Host "    OK — Archivo .sql intermedio eliminado" -ForegroundColor Green

# ─────────────────────────────────────────────────────────────────────────────
# Resumen final
# ─────────────────────────────────────────────────────────────────────────────
$elapsed  = [math]::Round(((Get-Date) - $startTime).TotalSeconds, 1)
$fileSizeMB = [math]::Round((Get-Item $gzFile).Length / 1MB, 2)

Write-Host ""
Write-Host "==========================================" -ForegroundColor Green
Write-Host "  Respaldo completado exitosamente" -ForegroundColor Green
Write-Host "==========================================" -ForegroundColor Green
Write-Host "  Archivo : $(Split-Path $gzFile -Leaf)"
Write-Host "  Ruta    : $gzFile"
Write-Host "  Tamano  : $fileSizeMB MB"
Write-Host "  Tiempo  : $elapsed segundos"
Write-Host "==========================================" -ForegroundColor Green
Write-Host ""
