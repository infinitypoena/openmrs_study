#!/usr/bin/env bash
# =============================================================================
# importar_bd.sh — Importacion de base de datos OpenMRS (Linux / macOS)
# =============================================================================
# Uso:
#   Desde el directorio del compose (donde esta docker-compose.yml):
#   bash db_scripts/importar_bd.sh
#   — o con permisos de ejecucion —
#   chmod +x db_scripts/importar_bd.sh && ./db_scripts/importar_bd.sh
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
#   - Docker instalado y corriendo (o Docker Desktop en Mac)
#   - gzip/zcat disponible (incluido por defecto en Linux y macOS)
#   - Archivo .env en el directorio de docker-compose.yml con MYSQL_ROOT_PASSWORD
#   - Coloca el archivo de respaldo en la carpeta backups_bd/ antes de ejecutar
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

# Carpeta con los archivos a importar (compartida con exportar_bd)
IMPORT_DIR="$COMPOSE_DIR/backups_bd"

# ─────────────────────────────────────────────────────────────────────────────
# 1. Verificar que Docker esta corriendo
# ─────────────────────────────────────────────────────────────────────────────
echo ""
echo -e "${CYAN}>>> [1/7] Verificando Docker...${NC}"

if ! docker info --format "{{.ServerVersion}}" &>/dev/null; then
    echo -e "${RED}ERROR: Docker no esta corriendo. Inicia Docker e intenta de nuevo.${NC}"
    exit 1
fi
DOCKER_VERSION=$(docker info --format "{{.ServerVersion}}" 2>/dev/null)
echo -e "${GREEN}    OK — Docker ${DOCKER_VERSION}${NC}"

# ─────────────────────────────────────────────────────────────────────────────
# 2. Leer variables del archivo .env del proyecto
# ─────────────────────────────────────────────────────────────────────────────
echo -e "${CYAN}>>> [2/7] Leyendo credenciales del .env...${NC}"

ENV_FILE="$COMPOSE_DIR/.env"
if [[ ! -f "$ENV_FILE" ]]; then
    echo -e "${RED}ERROR: No se encontro el archivo .env en: $COMPOSE_DIR${NC}"
    echo -e "${YELLOW}       Crea el .env a partir de .env.example antes de ejecutar este script.${NC}"
    exit 1
fi

# Valor por defecto de docker-compose.yml si la variable no esta en .env
MYSQL_ROOT_PASSWORD="openmrs"

# Parsear el .env: ignorar comentarios (#) y lineas vacias
while IFS='=' read -r key remainder; do
    [[ "$key" =~ ^[[:space:]]*# ]] && continue
    [[ -z "${key// /}" ]]          && continue
    key="${key// /}"
    value="$remainder"
    # Eliminar comillas del valor si las hubiera
    value="${value%\"}" ; value="${value#\"}"
    value="${value%\'}" ; value="${value#\'}"
    # Eliminar \r final si el .env tiene saltos de linea Windows (CRLF)
    value="${value%$'\r'}"
    if [[ "$key" == "MYSQL_ROOT_PASSWORD" ]]; then
        MYSQL_ROOT_PASSWORD="$value"
    fi
done < "$ENV_FILE"

echo -e "${GREEN}    OK — Credenciales cargadas${NC}"

# ─────────────────────────────────────────────────────────────────────────────
# 3. Buscar el archivo mas reciente en import_bd/ (.sql.gz o .sql)
# ─────────────────────────────────────────────────────────────────────────────
echo -e "${CYAN}>>> [3/7] Buscando archivo en import_bd/...${NC}"

if [[ ! -d "$IMPORT_DIR" ]]; then
    echo -e "${RED}ERROR: La carpeta backups_bd/ no existe en: $COMPOSE_DIR${NC}"
    exit 1
fi

# Seleccionar el archivo mas reciente por fecha de modificacion.
# find con -printf funciona en Linux; el fallback con ls -t cubre macOS.
IMPORT_FILE=""
if find "$IMPORT_DIR" -maxdepth 1 \( -name "*.sql.gz" -o -name "*.sql" \) -type f 2>/dev/null | grep -q .; then
    IMPORT_FILE=$(find "$IMPORT_DIR" -maxdepth 1 \( -name "*.sql.gz" -o -name "*.sql" \) -type f \
                  -printf "%T@ %p\n" 2>/dev/null | sort -rn | head -1 | awk '{print $2}')
fi

# Fallback para macOS donde find no soporta -printf
if [[ -z "$IMPORT_FILE" ]]; then
    IMPORT_FILE=$(ls -t "$IMPORT_DIR"/*.sql.gz "$IMPORT_DIR"/*.sql 2>/dev/null | head -1 || true)
fi

if [[ -z "$IMPORT_FILE" || ! -f "$IMPORT_FILE" ]]; then
    echo -e "${RED}ERROR: No se encontraron archivos .sql.gz ni .sql en backups_bd/${NC}"
    echo -e "${YELLOW}       Coloca el archivo de respaldo en la carpeta backups_bd/ e intenta de nuevo.${NC}"
    exit 1
fi

BASENAME=$(basename "$IMPORT_FILE")

# Determinar si el archivo esta comprimido comprobando la doble extension .sql.gz
IS_GZ=false
[[ "$BASENAME" == *.sql.gz ]] && IS_GZ=true

# Fecha de modificacion compatible con Linux (date -r) y macOS (stat -c)
MOD_DATE=$(date -r "$IMPORT_FILE" '+%Y-%m-%d %H:%M:%S' 2>/dev/null \
           || stat -c '%y' "$IMPORT_FILE" 2>/dev/null | cut -d'.' -f1 \
           || echo "desconocida")

echo -e "${GREEN}    Archivo seleccionado : $BASENAME${NC}"
echo -e "${GREEN}    Ultima modificacion  : $MOD_DATE${NC}"
echo -e "${GREEN}    Formato              : $($IS_GZ && echo '.sql.gz (comprimido)' || echo '.sql (plano)')${NC}"

# ─────────────────────────────────────────────────────────────────────────────
# 4. Verificar que el servicio db esta levantado
# ─────────────────────────────────────────────────────────────────────────────
echo -e "${CYAN}>>> [4/7] Verificando servicio db...${NC}"

# Navegar al directorio del compose para que docker compose reconozca el proyecto
cd "$COMPOSE_DIR"

if ! docker compose ps db 2>/dev/null | grep -q "Up"; then
    echo -e "${RED}ERROR: El servicio 'db' no esta en estado 'Up'.${NC}"
    echo -e "${YELLOW}       Ejecuta 'docker compose up -d' desde: $COMPOSE_DIR${NC}"
    exit 1
fi
echo -e "${GREEN}    OK — Servicio db: Up${NC}"

# ─────────────────────────────────────────────────────────────────────────────
# 5. Detener servicios dependientes (mantener db activo para poder importar)
# ─────────────────────────────────────────────────────────────────────────────
echo -e "${CYAN}>>> [5/7] Deteniendo gateway, frontend y backend...${NC}"

# Se detienen para evitar conexiones activas durante la restauracion
docker compose stop gateway frontend backend

echo -e "${GREEN}    OK — Servicios detenidos${NC}"

# ─────────────────────────────────────────────────────────────────────────────
# 6. Limpiar la base de datos y restaurar el dump
# ─────────────────────────────────────────────────────────────────────────────
echo -e "${CYAN}>>> [6/7] Restaurando base de datos...${NC}"
START_TIME=$SECONDS

# 6a. DROP + CREATE para empezar con la BD limpia y el charset correcto
echo -e "${YELLOW}    Limpiando base de datos openmrs...${NC}"
echo "DROP DATABASE IF EXISTS openmrs; \
      CREATE DATABASE openmrs CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;" \
    | docker compose exec -T db mysql -uroot "-p${MYSQL_ROOT_PASSWORD}"

# 6b. Importar el dump segun su formato
echo -e "${YELLOW}    Volcando datos (puede tardar varios minutos)...${NC}"

if $IS_GZ; then
    # Descomprimir en streaming (zcat) y piping directo a mysql.
    # El .sql dentro del .gz nunca toca el disco de la maquina host.
    zcat "$IMPORT_FILE" | docker compose exec -T db mysql -uroot "-p${MYSQL_ROOT_PASSWORD}" openmrs
else
    # Importar el .sql plano directamente via redireccion de stdin
    docker compose exec -T db mysql -uroot "-p${MYSQL_ROOT_PASSWORD}" openmrs < "$IMPORT_FILE"
fi

echo -e "${GREEN}    OK — Datos importados${NC}"

# ─────────────────────────────────────────────────────────────────────────────
# 7. Reiniciar todos los servicios
# ─────────────────────────────────────────────────────────────────────────────
echo -e "${CYAN}>>> [7/7] Reiniciando todos los servicios...${NC}"

docker compose up -d

echo -e "${GREEN}    OK — Servicios en marcha${NC}"

# ─────────────────────────────────────────────────────────────────────────────
# Resumen final
# ─────────────────────────────────────────────────────────────────────────────
ELAPSED=$(( SECONDS - START_TIME ))

echo ""
echo -e "${GREEN}==========================================${NC}"
echo -e "${GREEN}  Importacion completada exitosamente${NC}"
echo -e "${GREEN}==========================================${NC}"
echo    "  Archivo : $BASENAME"
echo    "  Tiempo  : ${ELAPSED}s"
echo    "  URL     : http://localhost/openmrs/spa/home"
echo -e "${GREEN}==========================================${NC}"
echo ""
echo -e "${YELLOW}Nota: el backend puede tardar 2-5 minutos en arrancar completamente.${NC}"
echo ""
