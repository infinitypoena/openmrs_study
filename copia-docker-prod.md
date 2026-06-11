# Guía de Replicación — OpenMRS 3.6.0 Producción (Docker)

## ¿Qué hay aquí?

OpenMRS Reference Application 3.6.0 corriendo con 4 contenedores Docker:

| Contenedor | Imagen | Puerto |
|---|---|---|
| gateway | openmrs/openmrs-reference-application-3-gateway:3.6.0 | 80 |
| frontend | openmrs/openmrs-reference-application-3-frontend:3.6.0 | interno |
| backend | openmrs/openmrs-reference-application-3-backend:3.6.0 | interno |
| db | mariadb:10.11.7 | interno |

**Acceso**: http://localhost/openmrs/spa/home  
**Usuario por defecto**: admin / Admin123 (cambiar inmediatamente en producción)

---

## Prerrequisitos en la PC destino

- **Docker Desktop** instalado y corriendo (Windows/Mac/Linux)
  - Descargar: https://www.docker.com/products/docker-desktop/
- **Recursos mínimos** asignados a Docker:
  - RAM: 4 GB (recomendado 6 GB)
  - CPU: 2 cores
  - Disco: 10 GB libres
- Conexión a internet (solo en la primera ejecución, para descargar imágenes ~2 GB)

---

## Opción A — Instalación limpia en otra PC (recomendada)

### Paso 1: Copiar los archivos del proyecto

Solo necesitas estos 2 archivos del directorio del proyecto:

```
docker-compose.yml       ← orquestación de contenedores
.env.example             ← plantilla de variables de entorno
```

> **NO copies** el archivo `.env` — contiene contraseñas. Crea uno nuevo en cada máquina.

### Paso 2: Crear el archivo `.env` con contraseñas nuevas

En la PC destino, en la misma carpeta que `docker-compose.yml`, crea el archivo `.env`:

```env
TAG=3.6.0

OMRS_DB_USER=openmrs
OMRS_DB_PASSWORD=<contraseña-segura-aleatoria>
MYSQL_ROOT_PASSWORD=<otra-contraseña-segura-aleatoria>
```

**Generar contraseñas seguras** (ejecutar en PowerShell):
```powershell
# Genera 2 contraseñas de 24 caracteres
-join ((65..90)+(97..122)+(48..57) | Get-Random -Count 24 | ForEach-Object {[char]$_})
-join ((65..90)+(97..122)+(48..57) | Get-Random -Count 24 | ForEach-Object {[char]$_})
```

### Paso 3: Arrancar

```powershell
# Desde la carpeta donde están docker-compose.yml y .env
docker compose pull          # descarga imágenes (~2 GB, solo la primera vez)
docker compose up -d         # inicia los 4 contenedores
```

### Paso 4: Esperar la inicialización

> ⚠️ **La primera ejecución tarda entre 45 y 70 minutos.**  
> OpenMRS crea toda la base de datos y carga el diccionario de conceptos CIEL (~26.000 items).  
> Las ejecuciones posteriores son rápidas (2-5 min).

Para monitorear el progreso (ejecutar cada 5 min):
```powershell
# Ver estado de contenedores
docker compose ps

# Ver cuántos conceptos se han cargado (crece de 0 a ~5500)
docker exec <nombre-contenedor-db> mysql -u root -p<MYSQL_ROOT_PASSWORD> openmrs -e "SELECT COUNT(*) FROM concept;"
```

Cuando termine, la URL http://localhost/openmrs/spa/home estará disponible.

---

## Opción B — Migrar datos existentes de esta PC

Si quieres llevar la base de datos ya inicializada (sin esperar 70 minutos):

### En la PC origen (esta PC):

```powershell
# 1. Detener contenedores (sin borrar volúmenes)
docker compose stop

# 2. Exportar base de datos
docker run --rm `
  -v openmrs-distro-referenceapplication-360_db-data:/data `
  -v ${PWD}:/backup `
  alpine tar czf /backup/db-backup.tar.gz /data

# 3. Exportar datos de OpenMRS (módulos, configuración)
docker run --rm `
  -v openmrs-distro-referenceapplication-360_openmrs-data:/data `
  -v ${PWD}:/backup `
  alpine tar czf /backup/openmrs-data-backup.tar.gz /data

# 4. Volver a arrancar
docker compose start
```

Se generan 2 archivos: `db-backup.tar.gz` (~500 MB) y `openmrs-data-backup.tar.gz`.  
Cópialos a la PC destino junto con `docker-compose.yml` y el `.env` nuevo.

### En la PC destino:

```powershell
# 1. Crear el .env con contraseñas IGUALES a las del origen
#    (obligatorio para que la DB restaurada funcione)

# 2. Crear los volúmenes vacíos arrancando y parando de inmediato
docker compose up --no-start

# 3. Restaurar base de datos
docker run --rm `
  -v openmrs-distro-referenceapplication-360_db-data:/data `
  -v ${PWD}:/backup `
  alpine sh -c "cd /data && tar xzf /backup/db-backup.tar.gz --strip-components=1"

# 4. Restaurar datos OpenMRS
docker run --rm `
  -v openmrs-distro-referenceapplication-360_openmrs-data:/data `
  -v ${PWD}:/backup `
  alpine sh -c "cd /data && tar xzf /backup/openmrs-data-backup.tar.gz --strip-components=1"

# 5. Arrancar (debería estar listo en 2-5 min, sin reinicializar)
docker compose up -d
```

---

## Comandos de operación diaria

```powershell
# Arrancar
docker compose up -d

# Detener (conserva datos)
docker compose stop

# Detener y eliminar contenedores (conserva datos en volúmenes)
docker compose down

# Ver logs en tiempo real
docker compose logs -f backend

# Ver estado
docker compose ps

# ⚠️ Eliminar TODO incluyendo datos (¡irreversible!)
docker compose down -v
```

---

## Notas de seguridad

- Cambiar la contraseña de admin de OpenMRS inmediatamente después del primer login
- El archivo `.env` con contraseñas NO debe subirse a Git (ya está en `.gitignore`)
- `OMRS_CONFIG_MODULE_WEB_ADMIN: "false"` — consola de administración de módulos deshabilitada en producción
- Para exponer en internet, agregar un proxy inverso (nginx/caddy) con certificado TLS

---

## Estructura de archivos mínimos para replicar

```
mi-carpeta/
├── docker-compose.yml    ← REQUERIDO (este archivo ya modificado)
├── .env                  ← REQUERIDO (crear en cada máquina, NO copiar)
└── .env.example          ← referencia de variables disponibles
```

Eso es todo. No se necesita compilar código — todo usa imágenes precompiladas de Docker Hub.
