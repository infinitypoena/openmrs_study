# Crear un Proveedor (Provider) en OpenMRS O3

> **Versión:** OpenMRS Reference Application 3.6.0 (O3)  
> **Módulo:** Legacy Admin UI (`/openmrs/admin`)  
> **Requisito previo:** Tener el privilegio `Manage Providers` o `System Developer`

---

## 1. ¿Qué es un Provider?

Un **Proveedor** (`Provider`) es el registro que identifica a un profesional de salud dentro del sistema clínico. A diferencia del **User** (que gestiona el acceso al sistema), el Provider gestiona la **identidad clínica**: quién atendió al paciente, quién firmó la nota, quién realizó el procedimiento.

| Característica | User | Provider |
|---|---|---|
| Propósito | Acceso al sistema | Identidad clínica |
| Tiene contraseña | ✅ | ❌ |
| Tiene roles/privilegios | ✅ | ❌ |
| Aparece en encuentros clínicos | ❌ | ✅ |
| Tiene identifier (matrícula) | ❌ | ✅ |
| Puede existir sin el otro | ✅ | ✅ |

Ver: [01-conceptos-usuario-proveedor.md](01-conceptos-usuario-proveedor.md)

---

## 2. Provider Identifier

El **Provider Identifier** es el código único que identifica al proveedor en el sistema. Generalmente corresponde a:
- Número de matrícula profesional
- Código interno asignado por la institución
- Número de licencia médica

Este identificador aparece en los registros clínicos y puede ser requerido para integración con sistemas externos (ej: HIS, sistemas de facturación).

---

## 3. Crear un Proveedor vía la interfaz de administración

### Paso 1 — Acceder a la gestión de proveedores

1. Navegar a: `http://<servidor>/openmrs/admin`
2. Ir a **"Administración"** → **"Proveedores"** → **"Gestión de Proveedores"**.
3. Hacer clic en **"Agregar Proveedor"** (`/openmrs/admin/provider/provider.form`).

### Paso 2 — Vincular a la Person correcta

> ⚠️ **Este es el paso más importante.** El proveedor debe vincularse a la misma `Person` que el usuario creado previamente.

1. En el campo **"Persona"**, escribir el nombre del profesional.
2. El sistema buscará personas registradas y mostrará resultados.
3. Seleccionar la Person correcta (la misma que tiene el User asociado).

Si el profesional no tiene User todavía pero ya se quiere registrar como Provider:
- Crear primero la Person por separado: **Administración → Gestionar Personas → Crear Persona**.
- O se puede crear el User primero y el sistema crea la Person automáticamente.

### Paso 3 — Asignar el Identifier

1. En el campo **"Identifier"**, ingresar el código identificador del proveedor.
   - Ejemplo: `MED-0042`, `ENF-015`, `12345678` (número de matrícula).
2. Este campo es **obligatorio**.

### Paso 4 — Agregar atributos opcionales

Si se han configurado atributos de proveedor personalizados (ver sección 5), aparecen en esta sección:
- Especialidad médica
- Categoría profesional (Médico, Enfermero, Técnico, etc.)
- Ubicación principal de trabajo
- Otros campos definidos por la institución

### Paso 5 — Guardar

1. Hacer clic en **"Guardar"**.
2. El sistema redirige al listado de proveedores mostrando el registro creado.

---

## 4. Crear un Proveedor vía API REST

```json
POST /ws/rest/v1/provider
Content-Type: application/json
Authorization: Basic <base64(usuario:contraseña)>

{
  "person": "<uuid-de-la-person>",
  "identifier": "MED-0042",
  "retired": false
}
```

**Respuesta exitosa:** HTTP 201 con el objeto Provider creado.

### Obtener el UUID de la Person de un usuario existente

```
GET /ws/rest/v1/user/<uuid-del-user>?v=full
```

En la respuesta, buscar el campo `"person": { "uuid": "..." }`.

### Verificar si una Person ya tiene Provider asociado

```
GET /ws/rest/v1/provider?person=<uuid-de-la-person>
```

---

## 5. Atributos de Proveedor personalizados

OpenMRS permite extender el modelo de datos del Proveedor con atributos personalizados. Estos se configuran como **Provider Attribute Types**.

### Crear un tipo de atributo de proveedor (API REST)

```json
POST /ws/rest/v1/providerattributetype
Content-Type: application/json

{
  "name": "Especialidad Médica",
  "description": "Especialidad clínica principal del proveedor",
  "datatypeClassname": "org.openmrs.customdatatype.datatype.FreeTextDatatype",
  "minOccurs": 0,
  "maxOccurs": 1
}
```

### Tipos de datos disponibles para atributos

| Tipo de dato | Clase | Uso típico |
|---|---|---|
| Texto libre | `FreeTextDatatype` | Especialidad, notas |
| Booleano | `BooleanDatatype` | Activo/inactivo, certificado |
| Concepto | `ConceptDatatype` | Categorías del diccionario |
| Fecha | `DateDatatype` | Fecha de vencimiento de licencia |
| Número entero | `IntegerDatatype` | Años de experiencia |
| Expresión regular | `RegexValidatedTextDatatype` | Formatos específicos (ej: matrícula) |

### Asignar un atributo al proveedor (API REST)

```json
POST /ws/rest/v1/provider/<uuid-del-provider>/attribute
Content-Type: application/json

{
  "attributeType": "<uuid-del-attribute-type>",
  "value": "Cardiología"
}
```

---

## 6. Retirar un Proveedor

Cuando un profesional deja la institución o ya no ejerce funciones clínicas:

### Vía UI
1. Ir a **Administración → Gestión de Proveedores**.
2. Buscar y seleccionar el proveedor.
3. Hacer clic en **"Retirar este proveedor"**.
4. Ingresar el motivo.
5. Confirmar.

### Vía API REST

```json
DELETE /ws/rest/v1/provider/<uuid-del-provider>?reason=Retiro+por+salida+del+personal
```

> En OpenMRS, `DELETE` en providers realiza un **retiro lógico** (`retired = true`), no una eliminación física.

> ⚠️ **Nunca eliminar físicamente un Provider** que tenga encuentros clínicos registrados. Todos los encuentros están vinculados al Provider permanentemente. El retiro preserva la integridad histórica de los datos clínicos.

---

## 7. Verificar la vinculación User ↔ Provider

Para confirmar que un mismo individuo tiene correctamente vinculados su User y su Provider:

1. **Vía UI:** 
   - Ir al perfil del **Usuario** → verificar la sección "Persona" → anotar el nombre de la Person.
   - Ir al **Proveedor** correspondiente → verificar que la "Persona" sea la misma.

2. **Vía API:**
   ```
   GET /ws/rest/v1/user/<uuid-user>?v=default
   ```
   Obtener el UUID de `person` en la respuesta.

   ```
   GET /ws/rest/v1/provider?person=<uuid-de-la-person>&v=default
   ```
   Si devuelve un resultado, el vínculo está correcto.

---

## 8. Solución a problemas comunes

| Problema | Causa probable | Solución |
|---|---|---|
| El proveedor no aparece al asignar en encuentros | La Person no está vinculada correctamente | Verificar que el Provider comparte el mismo Person UUID que el User |
| "Identifier ya existe" | El identificador está duplicado | Usar un identificador diferente o verificar si el proveedor ya existe |
| El proveedor retirado sigue apareciendo | La interfaz puede mostrar retirados | Filtrar por estado activo en la búsqueda |
| No aparecen atributos de proveedor | No se han configurado ProviderAttributeTypes | Crear los tipos de atributo primero (ver sección 5) |

---

## Siguientes pasos

- [04-roles-personalizados.md](04-roles-personalizados.md) — Configurar los roles correctos para este proveedor/usuario
- [../flujo-paciente/05-consulta-clinica.md](../flujo-paciente/05-consulta-clinica.md) — Cómo el Provider aparece durante una consulta clínica
