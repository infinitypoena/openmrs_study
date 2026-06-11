#!/usr/bin/env bash
# =============================================================================
# exportar_bd.sh — Respaldo de base de datos OpenMRS (Linux / macOS)
# =============================================================================
# Uso:
#   Desde el directorio del compose (donde esta docker-compose.yml):
#   bash db_scripts/exportar_bd.sh
#   — o bien, darle permisos de ejecucion primero —
#   chmod +x db_scripts/exportar_bd.sh
#   ./db_scripts/exportar_bd.sh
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
#   - Docker instalado y corriendo (o Docker Desktop en Mac)
#   - gzip instalado (incluido por defecto en Linux y macOS)
#   - Archivo .env en el directorio de docker-compose.yml con MYSQL_ROOT_PASSWORD
#   - Los contenedores del proyecto deben estar levantados (docker compose up -d)
# =============================================================================

# Salir inmediatamente si cualquier comando falla,
# tratar variables no definidas como error, y propagar errores en pipelines
set -euo pipefail

# ─────────────────────────────────────────────────────────────────────────────
# Colores para la salida en consola
# ─────────────────────────────────────────────────────────────────────────────
RED='\033[0;31m'
GREEN='\033[0;32m'
CYAN='\033[0;36m'
YELLOW='\033[1;33m'
NC='\033[0m'  # Sin color (reset)

# ─────────────────────────────────────────────────────────────────────────────
# 0. Resolver rutas relativas al script
# ─────────────────────────────────────────────────────────────────────────────

# Directorio donde vive este script (db_scripts/), resuelto en absoluto
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Directorio donde esta docker-compose.yml (padre de db_scripts/)
COMPOSE_DIR="$(dirname "$SCRIPT_DIR")"

# Carpeta de destino de los respaldos (compartida con importar_bd)
BACKUP_DIR="$COMPOSE_DIR/backups_bd"

# ─────────────────────────────────────────────────────────────────────────────
# Trampa de limpieza: si el script termina con error, elimina el .sql parcial
# ─────────────────────────────────────────────────────────────────────────────
SQL_FILE=""  # se asigna mas adelante; la trampa lo usara si hay un fallo

cleanup() {
    if [[ -n "$SQL_FILE" && -f "$SQL_FILE" ]]; then
        echo -e "${YELLOW}    Limpiando archivo parcial: $(basename "$SQL_FILE")${NC}"
        rm -f "$SQL_FILE"
    fi
}
trap cleanup EXIT

# ─────────────────────────────────────────────────────────────────────────────
# 1. Verificar que Docker esta corriendo
# ─────────────────────────────────────────────────────────────────────────────
echo ""
echo -e "${CYAN}>>> [1/6] Verificando Docker...${NC}"

if ! docker info --format "{{.ServerVersion}}" &>/dev/null; then
    echo -e "${RED}ERROR: Docker no esta corriendo. Inicia Docker e intenta de nuevo.${NC}"
    exit 1
fi

DOCKER_VERSION=$(docker info --format "{{.ServerVersion}}" 2>/dev/null)
echo -e "${GREEN}    OK — Docker ${DOCKER_VERSION}${NC}"

# ─────────────────────────────────────────────────────────────────────────────
# 2. Leer variables del archivo .env del proyecto
# ─────────────────────────────────────────────────────────────────────────────
echo -e "${CYAN}>>> [2/6] Leyendo credenciales del .env...${NC}"

ENV_FILE="$COMPOSE_DIR/.env"
if [[ ! -f "$ENV_FILE" ]]; then
    echo -e "${RED}ERROR: No se encontro el archivo .env en: $COMPOSE_DIR${NC}"
    echo -e "${YELLOW}       Crea el .env a partir de .env.example antes de ejecutar este script.${NC}"
    exit 1
fi

# Parsear el .env: ignorar comentarios (#) y lineas vacias
# Eliminar comillas simples o dobles del valor si las hubiera
MYSQL_ROOT_PASSWORD="openmrs"  # valor por defecto de docker-compose.yml

while IFS='=' read -r key remainder; do
    # Saltar comentarios y lineas vacias
    [[ "$key" =~ ^[[:space:]]*# ]] && continue
    [[ -z "${key// /}" ]]          && continue

    key="${key// /}"   # eliminar espacios del nombre de la variable
    # Reconstruir el valor (puede contener '=')
    value="$remainder"
    # Eliminar comillas del valor
    value="${value%\"}" ; value="${value#\"}"
    value="${value%\'}" ; value="${value#\'}"    # Eliminar \r final si el .env tiene saltos de linea Windows (CRLF)
    value="${value%$'\r'}"
    if [[ "$key" == "MYSQL_ROOT_PASSWORD" ]]; then
        MYSQL_ROOT_PASSWORD="$value"
    fi
done < "$ENV_FILE"

echo -e "${GREEN}    OK — Credenciales cargadas${NC}"

# ─────────────────────────────────────────────────────────────────────────────
# 3. Generar nombre de archivo con timestamp para identificar cada respaldo
# ─────────────────────────────────────────────────────────────────────────────
echo -e "${CYAN}>>> [3/6] Preparando archivo de destino...${NC}"

TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
BASE_NAME="openmrs_backup_${TIMESTAMP}"
SQL_FILE="$BACKUP_DIR/${BASE_NAME}.sql"    # archivo intermedio
GZ_FILE="$BACKUP_DIR/${BASE_NAME}.sql.gz"  # archivo final comprimido

# Crear la carpeta copias_bd/ si no existe (p. ej. primer uso)
if [[ ! -d "$BACKUP_DIR" ]]; then
    mkdir -p "$BACKUP_DIR"
    echo -e "${YELLOW}    Carpeta copias_bd/ creada${NC}"
fi

echo -e "${GREEN}    Destino: $GZ_FILE${NC}"

# ─────────────────────────────────────────────────────────────────────────────
# 4. Verificar que el servicio db esta levantado y saludable
# ─────────────────────────────────────────────────────────────────────────────
echo -e "${CYAN}>>> [4/6] Verificando servicio db...${NC}"

# Navegar al directorio del compose para que docker compose reconozca el proyecto
cd "$COMPOSE_DIR"

# Verificar que el contenedor db aparece como "running" en docker compose ps
if ! docker compose ps db 2>/dev/null | grep -q "Up"; then
    echo -e "${RED}ERROR: El servicio 'db' no esta en estado 'Up'.${NC}"
    echo -e "${YELLOW}       Ejecuta 'docker compose up -d' desde:${NC}"
    echo -e "${YELLOW}       $COMPOSE_DIR${NC}"
    exit 1
fi

echo -e "${GREEN}    OK — Servicio db: Up${NC}"

# ─────────────────────────────────────────────────────────────────────────────
# 5. Ejecutar mysqldump y guardar el resultado como archivo .sql
# ─────────────────────────────────────────────────────────────────────────────
echo -e "${CYAN}>>> [5/6] Ejecutando mysqldump (puede tardar varios minutos)...${NC}"
START_TIME=$SECONDS

# --single-transaction : genera un snapshot consistente sin bloquear tablas InnoDB
# --databases openmrs  : incluye CREATE DATABASE en el dump (mayor portabilidad)
# --routines           : incluye procedimientos almacenados
# --events             : incluye eventos programados
# El warning "Using a password on the command line..." va a stderr y no corrompe el dump
docker compose exec -T db mysqldump \
    -uroot "-p${MYSQL_ROOT_PASSWORD}" \
    --single-transaction \
    --databases openmrs \
    --routines \
    --events \
    > "$SQL_FILE"

echo -e "${GREEN}    OK — Dump SQL generado: $(basename "$SQL_FILE")${NC}"

# ─────────────────────────────────────────────────────────────────────────────
# 6. Comprimir el .sql a .sql.gz y eliminar el archivo intermedio
# ─────────────────────────────────────────────────────────────────────────────
echo -e "${CYAN}>>> [6/6] Comprimiendo archivo...${NC}"

# Redirigir la entrada de gzip desde el .sql y la salida al .gz
# De esta forma el .sql queda empaquetado dentro del .gz
gzip < "$SQL_FILE" > "$GZ_FILE"

# Eliminar el .sql intermedio; el contenido ya esta dentro del .gz
rm "$SQL_FILE"
SQL_FILE=""  # limpiar la variable para que la trampa EXIT no intente eliminarlo

echo -e "${GREEN}    OK — Archivo .sql intermedio eliminado${NC}"

# ─────────────────────────────────────────────────────────────────────────────
# Resumen final
# ─────────────────────────────────────────────────────────────────────────────
ELAPSED=$(( SECONDS - START_TIME ))
FILE_SIZE=$(du -sh "$GZ_FILE" | cut -f1)

echo ""
echo -e "${GREEN}==========================================${NC}"
echo -e "${GREEN}  Respaldo completado exitosamente${NC}"
echo -e "${GREEN}==========================================${NC}"
echo    "  Archivo : $(basename "$GZ_FILE")"
echo    "  Ruta    : $GZ_FILE"
echo    "  Tamano  : $FILE_SIZE"
echo    "  Tiempo  : ${ELAPSED}s"
echo -e "${GREEN}==========================================${NC}"
echo ""
