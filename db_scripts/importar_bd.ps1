# =============================================================================
# importar_bd.ps1 — Importacion de base de datos OpenMRS (Windows / PowerShell)
# =============================================================================
# Uso:
#   powershell -ExecutionPolicy Bypass -File .\db_scripts\importar_bd.ps1
#
# Que hace:
#   1. Verifica que Docker este corriendo
#   2. Lee las credenciales del archivo .env del proyecto
#   3. Busca en backups_bd/ el archivo .sql.gz o .sql mas reciente
#   4. Detiene los servicios dependientes (gateway, frontend, backend)
#   5. Limpia la base de datos openmrs (DROP + CREATE)
#   6. Importa el dump al contenedor db
#   7. Reinicia todos los servicios
#
# Soporta: .sql.gz  y  .sql
#
# Requisitos:
#   - Docker Desktop instalado y corriendo
#   - Archivo .env en el directorio de docker-compose.yml con MYSQL_ROOT_PASSWORD
#   - Coloca el archivo de respaldo en la carpeta backups_bd/ antes de ejecutar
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

# Carpeta con los archivos a importar (compartida con exportar_bd)
$importDir  = Join-Path $composeDir "backups_bd"

# ─────────────────────────────────────────────────────────────────────────────
# 1. Verificar que Docker esta corriendo
# ─────────────────────────────────────────────────────────────────────────────
Write-Host ""
Write-Host ">>> [1/7] Verificando Docker..." -ForegroundColor Cyan

$dockerCheck = docker info --format "{{.ServerVersion}}" 2>&1
if ($LASTEXITCODE -ne 0) {
    Write-Host "ERROR: Docker no esta corriendo. Inicia Docker Desktop e intenta de nuevo." -ForegroundColor Red
    exit 1
}
Write-Host "    OK — Docker $dockerCheck" -ForegroundColor Green

# ─────────────────────────────────────────────────────────────────────────────
# 2. Leer variables del archivo .env del proyecto
# ─────────────────────────────────────────────────────────────────────────────
Write-Host ">>> [2/7] Leyendo credenciales del .env..." -ForegroundColor Cyan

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
} else { "openmrs" }

Write-Host "    OK — Credenciales cargadas" -ForegroundColor Green

# ─────────────────────────────────────────────────────────────────────────────
# 3. Buscar el archivo mas reciente en import_bd/ (.sql.gz o .sql)
# ─────────────────────────────────────────────────────────────────────────────
Write-Host ">>> [3/7] Buscando archivo en import_bd/..." -ForegroundColor Cyan

if (-not (Test-Path $importDir)) {
    Write-Host "ERROR: La carpeta import_bd/ no existe en: $rootDir" -ForegroundColor Red
    exit 1
}

# Listar .sql.gz y .sql, ordenar por fecha de modificacion descendente, tomar el primero
$importFile = Get-ChildItem -Path $importDir -File |
              Where-Object { $_.Name -match '\.sql\.gz$' -or $_.Name -match '\.sql$' } |
              Sort-Object LastWriteTime -Descending |
              Select-Object -First 1

if (-not $importFile) {
    Write-Host "ERROR: No se encontraron archivos .sql.gz ni .sql en import_bd/" -ForegroundColor Red
    Write-Host "       Coloca el archivo de respaldo en la carpeta import_bd/ e intenta de nuevo." -ForegroundColor Yellow
    exit 1
}

# Determinar si el archivo esta comprimido
$isGzip = $importFile.Name -match '\.sql\.gz$'

Write-Host "    Archivo seleccionado : $($importFile.Name)" -ForegroundColor Green
Write-Host "    Ultima modificacion  : $($importFile.LastWriteTime)" -ForegroundColor Green
Write-Host "    Formato              : $(if ($isGzip) { '.sql.gz (comprimido)' } else { '.sql (plano)' })" -ForegroundColor Green

# ─────────────────────────────────────────────────────────────────────────────
# 4. Verificar que el servicio db esta levantado
# ─────────────────────────────────────────────────────────────────────────────
Write-Host ">>> [4/7] Verificando servicio db..." -ForegroundColor Cyan

# Navegar al directorio del compose para que docker compose reconozca el proyecto
Set-Location $composeDir

$psOutput = docker compose ps db 2>&1 | Out-String
if (-not ($psOutput -match "Up")) {
    Write-Host "ERROR: El servicio 'db' no esta en estado 'Up'." -ForegroundColor Red
    Write-Host "       Ejecuta 'docker compose up -d' desde $composeDir" -ForegroundColor Yellow
    exit 1
}
Write-Host "    OK — Servicio db: Up" -ForegroundColor Green

# ─────────────────────────────────────────────────────────────────────────────
# 5. Detener servicios dependientes (mantener db activo para poder importar)
# ─────────────────────────────────────────────────────────────────────────────
Write-Host ">>> [5/7] Deteniendo gateway, frontend y backend..." -ForegroundColor Cyan

# Se detienen para evitar conexiones activas durante la restauracion
docker compose stop gateway frontend backend

Write-Host "    OK — Servicios detenidos" -ForegroundColor Green

# ─────────────────────────────────────────────────────────────────────────────
# 6. Limpiar la base de datos y restaurar el dump
# ─────────────────────────────────────────────────────────────────────────────
Write-Host ">>> [6/7] Restaurando base de datos..." -ForegroundColor Cyan
$startTime = Get-Date

# 6a. DROP + CREATE para empezar con la BD limpia y el charset correcto
Write-Host "    Limpiando base de datos openmrs..." -ForegroundColor Yellow
$resetSql = "DROP DATABASE IF EXISTS openmrs; CREATE DATABASE openmrs CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;"
echo $resetSql | docker compose exec -T db mysql -uroot "-p$rootPassword"

# 6b. Descomprimir si es .gz y luego importar, o importar directamente si es .sql
if ($isGzip) {
    Write-Host "    Descomprimiendo y volcando datos (puede tardar varios minutos)..." -ForegroundColor Yellow

    # El .gz contiene el .sql dentro; descomprimir a un archivo temporal
    # El nombre del .sql es el BaseName del .gz (quita la extension .gz)
    $tempSql = Join-Path $importDir ($importFile.BaseName)
    Add-Type -AssemblyName System.IO.Compression.FileSystem

    $inputStream  = [System.IO.File]::OpenRead($importFile.FullName)
    $gzStream     = New-Object System.IO.Compression.GZipStream($inputStream, [System.IO.Compression.CompressionMode]::Decompress)
    $outputStream = [System.IO.File]::Create($tempSql)

    # Descomprimir en bloques de 64 KB para no saturar la memoria
    $buffer = New-Object byte[] 65536
    while (($bytesRead = $gzStream.Read($buffer, 0, $buffer.Length)) -gt 0) {
        $outputStream.Write($buffer, 0, $bytesRead)
    }
    $gzStream.Close()
    $outputStream.Close()
    $inputStream.Close()

    # Importar el .sql descomprimido redirigiendo stdin al mysql del contenedor
    $proc = Start-Process "docker" `
        -ArgumentList @("compose","exec","-T","db","mysql","-uroot","-p$rootPassword","openmrs") `
        -RedirectStandardInput $tempSql `
        -WorkingDirectory $composeDir `
        -Wait -PassThru -NoNewWindow

    # Eliminar el .sql temporal; era solo un paso intermedio
    Remove-Item $tempSql -ErrorAction SilentlyContinue

    if ($proc.ExitCode -ne 0) {
        Write-Host "ERROR: La importacion fallo (codigo $($proc.ExitCode))." -ForegroundColor Red
        exit 1
    }
} else {
    # Importar el .sql plano directamente redirigiendo stdin
    Write-Host "    Volcando datos (puede tardar varios minutos)..." -ForegroundColor Yellow

    $proc = Start-Process "docker" `
        -ArgumentList @("compose","exec","-T","db","mysql","-uroot","-p$rootPassword","openmrs") `
        -RedirectStandardInput $importFile.FullName `
        -WorkingDirectory $composeDir `
        -Wait -PassThru -NoNewWindow

    if ($proc.ExitCode -ne 0) {
        Write-Host "ERROR: La importacion fallo (codigo $($proc.ExitCode))." -ForegroundColor Red
        exit 1
    }
}

Write-Host "    OK — Datos importados" -ForegroundColor Green

# ─────────────────────────────────────────────────────────────────────────────
# 7. Reiniciar todos los servicios
# ─────────────────────────────────────────────────────────────────────────────
Write-Host ">>> [7/7] Reiniciando todos los servicios..." -ForegroundColor Cyan

docker compose up -d

Write-Host "    OK — Servicios en marcha" -ForegroundColor Green

# ─────────────────────────────────────────────────────────────────────────────
# Resumen final
# ─────────────────────────────────────────────────────────────────────────────
$elapsed = [math]::Round(((Get-Date) - $startTime).TotalSeconds, 1)

Write-Host ""
Write-Host "==========================================" -ForegroundColor Green
Write-Host "  Importacion completada exitosamente" -ForegroundColor Green
Write-Host "==========================================" -ForegroundColor Green
Write-Host "  Archivo : $($importFile.Name)"
Write-Host "  Tiempo  : $elapsed segundos"
Write-Host "  URL     : http://localhost/openmrs/spa/home"
Write-Host "==========================================" -ForegroundColor Green
Write-Host ""
Write-Host "Nota: el backend puede tardar 2-5 minutos en arrancar completamente." -ForegroundColor Yellow
Write-Host ""
