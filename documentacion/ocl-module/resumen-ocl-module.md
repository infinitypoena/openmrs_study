# Open Concept Lab (OCL) — Resumen del Módulo

## ¿Qué es OCL?

Open Concept Lab es un **gestor de diccionarios de conceptos médicos** para OpenMRS. Su función es importar y mantener sincronizados los conceptos clínicos (diagnósticos, signos vitales, medicamentos, procedimientos, observaciones) que se usan en formularios, registros y reportes dentro del sistema.

Sin conceptos importados, OpenMRS funciona pero los formularios clínicos quedan vacíos o con datos de demo genéricos. Con OCL se puede cargar un diccionario estandarizado o propio.

---

## Componentes instalados en este distro

| Componente | Versión | Archivo de configuración |
|---|---|---|
| `openconceptlab-omod` (backend) | 3.0.0 | `distro/distro.properties` |
| `@openmrs/esm-openconceptlab-app` (frontend ESM) | 4.3.0 | `frontend/spa-assemble-config.json` |

---

## Modos de importación

### 1. Online (con suscripción)
Requiere una cuenta en [app.openconceptlab.org](https://app.openconceptlab.org) y configurar una URL de suscripción + token. El módulo consulta periódicamente el servidor OCL y descarga actualizaciones automáticamente.

**Cuándo usarlo:** cuando se quiere mantener el diccionario actualizado automáticamente con la fuente original (ej: nuevas versiones de CIEL).

### 2. Offline (importación desde archivo ZIP)
No requiere cuenta ni suscripción. Se sube un archivo ZIP con un `export.json` en la raíz con la estructura estándar de OCL.

**Cuándo usarlo:** entornos sin acceso a internet, ambientes de prueba, o cuando se tiene una exportación propia de conceptos.

### 3. Auto-carga al inicio del servidor
Se coloca exactamente un archivo ZIP en el directorio:
```
<openmrs_app_data>/ocl/configuration/loadAtStartup/
```
El módulo lo detecta y lo importa automáticamente al arrancar, sin intervención manual.

---

## Privilegios requeridos

El módulo requiere el privilegio **`Manage Concepts`** para todas sus operaciones (consultar importaciones, subir archivos, configurar suscripción). Sin este privilegio, el backend devuelve **HTTP 403**.

- El rol **System Administrator** tiene este privilegio por defecto.
- Cualquier otro rol que necesite usar OCL debe tenerlo asignado explícitamente en:
  `http://localhost/openmrs/admin/users/role.form?roleName=<nombre-del-rol>`

---

## Acceso a la interfaz

### ✅ URL correcta (ESM / O3)
```
http://localhost/openmrs/spa/system-administration
```
o
```
http://localhost/openmrs/spa/administration
```
Dentro de esas páginas aparece el widget **"Open Concept Lab"** con las opciones del ESM.

### ❌ URL incorrecta (OWA legacy — NO usar en O3)
```
http://localhost/openmrs/owa/openconceptlab/index.html
```
Esta URL siempre devuelve **404** en OpenMRS 3.x porque el módulo OWA no está instalado (ni debe estarlo). Los links del panel de administración legacy apuntan a esta URL pero están desactualizados — ignorarlos.

---

## Endpoints REST del módulo

| Método | Endpoint | Descripción |
|---|---|---|
| `GET` | `/ws/rest/v1/openconceptlab/import` | Lista las últimas 20 importaciones |
| `GET` | `/ws/rest/v1/openconceptlab/import/{uuid}?v=full` | Detalle completo de una importación |
| `POST` (multipart) | `/ws/rest/v1/openconceptlab/import` | **Importar un ZIP local** (campo `file`) |
| `POST` (JSON `{}`) | `/ws/rest/v1/openconceptlab/import` | Disparar importación desde suscripción configurada |
| `GET` | `/ws/rest/v1/openconceptlab/import/{uuid}/item` | Items de una importación (filtrable por `?state=ERROR`) |
| `GET` | `/ws/rest/v1/openconceptlab/subscription` | Ver suscripción configurada |
| `POST` | `/ws/rest/v1/openconceptlab/subscription` | Crear/actualizar suscripción |

---

## Cómo hacer una importación offline (paso a paso)

### Prerequisitos
- OpenMRS corriendo en local (`docker compose up -d`)
- Un archivo ZIP con `export.json` en la raíz (estructura OCL estándar)

### Opción A — Por REST (PowerShell)
```powershell
# 1. Empaquetar el JSON en ZIP si aún no está empaquetado
Compress-Archive -Path "C:\ruta\al\archivo.json" -DestinationPath "C:\ruta\al\archivo.zip"

# 2. Subir el ZIP al módulo OCL
curl -u admin:Admin123 `
  -X POST `
  -F "file=@C:\ruta\al\archivo.zip" `
  http://localhost/openmrs/ws/rest/v1/openconceptlab/import

# 3. Monitorear usando el UUID devuelto
curl -u admin:Admin123 `
  "http://localhost/openmrs/ws/rest/v1/openconceptlab/import/{uuid}?v=full"
```

### Opción B — Por la UI del SPA
1. Ir a `http://localhost/openmrs/spa/system-administration`
2. Localizar el widget **"Open Concept Lab"**
3. Sección **"Import from file (Offline)"**
4. Subir el ZIP y monitorear el progreso en la misma pantalla

---

## Campos clave en la respuesta de estado de importación

```xml
<status>COMPLETED / FAILED / IN_PROGRESS / "N items fetched"</status>
<importProgress>100</importProgress>       <!-- porcentaje -->
<addedItemsCount>0</addedItemsCount>       <!-- conceptos nuevos añadidos -->
<updatedItemsCount>0</updatedItemsCount>   <!-- conceptos actualizados -->
<errorItemsCount>0</errorItemsCount>       <!-- conceptos con error -->
<upToDateItemsCount>0</upToDateItemsCount> <!-- conceptos sin cambios -->
<errorMessage/>                            <!-- mensaje de error si falló -->
```

---

## Diccionarios disponibles

### CIEL (recomendado para simulación de empresa real)
- Organización: Columbia International eHealth Laboratory
- Contiene diagnósticos, signos vitales, medicamentos, procedimientos
- Incluye **traducciones al español** en la mayoría de conceptos
- Descarga: `https://app.openconceptlab.org/#/orgs/CIEL/sources/CIEL/` → Releases

### Otros diccionarios públicos
Disponibles en `https://app.openconceptlab.org` (no requieren cuenta para colecciones públicas).

---

## Consideraciones importantes

1. **La importación puede tardar mucho tiempo** — CIEL tiene más de 30.000 conceptos. Una importación completa puede durar horas. No interrumpir el proceso.

2. **No requiere reinicio** — Los conceptos importados quedan disponibles de inmediato. Los cambios en privilegios tampoco requieren reinicio.

3. **Las importaciones previas no se borran** — El historial queda registrado en la base de datos. El endpoint `/import` muestra las últimas 20.

4. **Formato del ZIP** — Debe contener un archivo `export.json` en la raíz con la estructura:
   ```json
   {
     "type": "Source",
     "concepts": [...],
     "mappings": [...]
   }
   ```

5. **Un ZIP a la vez** — El modo `loadAtStartup` requiere exactamente un ZIP en el directorio; si hay más de uno, el módulo no importa ninguno.

6. **Verificación post-importación** — Los conceptos importados se pueden ver en:
   `http://localhost/openmrs/admin/concepts/concept.list`

---

## Estado actual del módulo (verificado 2026-05-30)

- ✅ Backend (`openconceptlab-omod 3.0.0`) instalado y funcional
- ✅ Frontend ESM (`esm-openconceptlab-app 4.3.0`) instalado
- ✅ 20 importaciones previas registradas (historial disponible)
- ✅ Última importación completada sin errores (1 concepto añadido)
- ❌ Links del panel admin legacy (OWA) — dan 404, ignorar
- ⚠️ Interfaz ESM en `/spa/system-administration` — pendiente de verificación
