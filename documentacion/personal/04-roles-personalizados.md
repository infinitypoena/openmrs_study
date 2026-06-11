# Roles y Privilegios Personalizados en OpenMRS O3

> **Versión:** OpenMRS Reference Application 3.6.0 (O3)  
> **Módulo:** Legacy Admin UI (`/openmrs/admin`)  
> **Requisito previo:** Privilegios `Manage Roles` y `Manage Privileges`, o rol `System Developer`

---

## 1. Referencia a documentación existente

Para una visión general de los roles integrados del sistema y el modelo de seguridad, consultar:  
[../roles-y-privilegios/resumen-roles-openmrs.md](../roles-y-privilegios/resumen-roles-openmrs.md)

Esta guía se enfoca en la **creación y gestión de roles personalizados** adaptados a las necesidades de cada institución.

---

## 2. Roles integrados del sistema (referencia rápida)

| Rol | Descripción | Uso en producción |
|---|---|---|
| **System Developer** | Superusuario con acceso total al sistema. | Solo para administradores técnicos. Limitar al máximo. |
| **Anonymous** | Privilegios mínimos para usuarios no autenticados. | Se asigna automáticamente, no modificar. |
| **Authenticated** | Privilegios base para cualquier sesión autenticada. | Se asigna automáticamente al iniciar sesión. |
| **Provider** | Identifica al usuario como proveedor clínico. | Asignar junto con el rol funcional correspondiente. |

> ⚠️ El rol `System Developer` equivale a un superusuario (`root`). El código de OpenMRS lo verifica especialmente y le otorga acceso a **cualquier privilegio sin restricción**. Asignarlo con extrema precaución.

---

## 3. Catálogo de privilegios por categoría

Los privilegios son definidos por el núcleo del sistema y por los módulos instalados. No se crean libremente — se asignan a roles desde el catálogo existente.

### 3.1 Gestión de Pacientes

| Privilegio | Descripción |
|---|---|
| `Get Patients` | Ver información de pacientes |
| `Add Patients` | Registrar nuevos pacientes |
| `Edit Patients` | Modificar datos demográficos de pacientes |
| `Delete Patients` | Eliminar registros de pacientes (usar con precaución) |
| `Get Patient Identifiers` | Ver identificadores del paciente |
| `Add Patient Identifiers` | Agregar identificadores |
| `Edit Patient Identifiers` | Modificar identificadores |

### 3.2 Encuentros y Observaciones Clínicas

| Privilegio | Descripción |
|---|---|
| `Get Encounters` | Ver encuentros clínicos |
| `Add Encounters` | Crear nuevos encuentros |
| `Edit Encounters` | Modificar encuentros existentes |
| `Delete Encounters` | Eliminar encuentros |
| `Get Observations` | Ver observaciones clínicas (vitales, diagnósticos) |
| `Add Observations` | Registrar nuevas observaciones |
| `Edit Observations` | Modificar observaciones |
| `Form Entry` | Acceder a formularios clínicos |

### 3.3 Órdenes y Medicamentos

| Privilegio | Descripción |
|---|---|
| `Add Orders` | Crear órdenes de laboratorio, radiología o medicamentos |
| `Edit Orders` | Modificar órdenes existentes |
| `Delete Orders` | Eliminar órdenes |
| `Get Drug Orders` | Ver prescripciones |

### 3.4 Visitas

| Privilegio | Descripción |
|---|---|
| `Get Visits` | Ver visitas del paciente |
| `Add Visits` | Iniciar nuevas visitas |
| `Edit Visits` | Modificar información de visitas |
| `Delete Visits` | Eliminar visitas |

### 3.5 Gestión de Usuarios y Seguridad

| Privilegio | Descripción |
|---|---|
| `Get Users` | Ver usuarios del sistema |
| `Add Users` | Crear nuevos usuarios |
| `Edit Users` | Modificar información de usuarios |
| `Delete Users` | Eliminar usuarios |
| `Edit User Passwords` | Cambiar contraseñas de otros usuarios |
| `Manage Roles` | Crear y editar roles |
| `Manage Privileges` | Ver y gestionar privilegios |
| `Assign System Developer Role` | Asignar el rol de superusuario |

### 3.6 Administración del Sistema

| Privilegio | Descripción |
|---|---|
| `Manage Global Properties` | Configurar propiedades globales del sistema |
| `Manage Modules` | Instalar y desinstalar módulos |
| `Manage Locations` | Gestionar ubicaciones |
| `Manage Concepts` | Gestionar el diccionario de conceptos |
| `Manage Scheduler` | Administrar tareas programadas del sistema |
| `SQL Level Access` | Ejecutar consultas SQL directas (solo para desarrolladores) |
| `Manage Providers` | Crear y editar proveedores |

---

## 4. Herencia de roles

Un rol puede **heredar** todos los privilegios de otro rol. Esto facilita la creación de jerarquías sin duplicar configuración.

**Ejemplo de jerarquía clínica:**

```
Rol: Médico Jefe
  ├── hereda ──▶ Rol: Médico Clinician
  │               ├── hereda ──▶ Rol: Personal Clínico Base
  │               │               ├── Get Patients
  │               │               ├── Get Encounters
  │               │               └── Get Observations
  │               ├── Add Encounters
  │               ├── Add Observations
  │               ├── Add Orders
  │               └── Form Entry
  └── Manage Providers (privilegio adicional del Jefe)
```

El **Médico Jefe** obtiene todos los privilegios de **Médico Clinician** más los suyos propios sin necesidad de listarlos todos nuevamente.

---

## 5. Crear un rol personalizado vía UI

### Paso 1 — Acceder a gestión de roles

1. Ir a: `http://<servidor>/openmrs/admin`
2. **Administración** → **Gestión de Roles** → **Añadir Rol**.

### Paso 2 — Definir el rol

1. **Nombre del Rol:** Debe ser único y descriptivo.  
   Ejemplos: `Enfermero Triaje`, `Médico Clinician`, `Personal de Farmacia`, `Registrador`.
2. **Descripción:** Explicar el propósito del rol.

### Paso 3 — Seleccionar roles heredados (opcional)

1. En la sección **"Roles Heredados"**, marcar los roles base de los que heredará.
2. Se pueden heredar múltiples roles.

### Paso 4 — Asignar privilegios

1. En la sección **"Privilegios"**, marcar los privilegios que tendrá este rol.
2. Los privilegios heredados de otros roles se incluyen automáticamente (no necesitan marcarse nuevamente).

### Paso 5 — Guardar

1. Hacer clic en **"Guardar Rol"**.
2. El rol queda disponible inmediatamente para asignar a usuarios.

---

## 6. Crear un rol vía API REST

```json
POST /ws/rest/v1/role
Content-Type: application/json

{
  "name": "Enfermero de Triaje",
  "description": "Personal de enfermería responsable del triaje y registro de vitales",
  "privileges": [
    { "name": "Get Patients" },
    { "name": "Get Encounters" },
    { "name": "Add Encounters" },
    { "name": "Add Observations" },
    { "name": "Edit Observations" },
    { "name": "Get Visits" },
    { "name": "Form Entry" }
  ],
  "inheritedRoles": [
    { "uuid": "<uuid-del-rol-base>" }
  ]
}
```

---

## 7. Roles recomendados por perfil de personal

A continuación, una configuración de referencia para implementaciones típicas:

### Rol: Registrador / Personal de Admisión

```
Privilegios mínimos:
  - Get Patients
  - Add Patients
  - Edit Patients
  - Add Patient Identifiers
  - Edit Patient Identifiers
  - Get Visits
  - Add Visits
  - Edit Visits
```

### Rol: Enfermero de Triaje

```
Hereda de: Registrador
Privilegios adicionales:
  - Add Encounters
  - Add Observations
  - Edit Observations
  - Form Entry
```

### Rol: Médico Clinician

```
Hereda de: Enfermero de Triaje
Privilegios adicionales:
  - Edit Encounters
  - Add Orders
  - Edit Orders
  - Get Drug Orders
```

### Rol: Administrador de Sistema (no técnico)

```
Privilegios:
  - Add Users
  - Edit Users
  - Get Users
  - Manage Roles
  - Manage Locations
  - Manage Providers
```

> **No usar `System Developer`** para administradores funcionales. Crear un rol específico con solo los privilegios necesarios.

---

## 8. Encounter Roles

Los **Encounter Roles** son distintos a los User Roles. Categorizan el papel de un Provider dentro de un encuentro clínico específico. No controlan permisos de acceso.

| Encounter Role | UUID | Cuándo se usa |
|---|---|---|
| `Clinician` | `240b26f9-dd88-4172-823d-4a8bfeb7841f` | Médico/enfermero responsable de la nota clínica |

### Crear un Encounter Role vía API REST

```json
POST /ws/rest/v1/encounterrole
Content-Type: application/json

{
  "name": "Médico Responsable",
  "description": "Médico que firma y es responsable del encuentro clínico"
}
```

### Crear un Encounter Role vía UI

1. Ir a **Administración → Tipos de Encuentro → Gestionar Encounter Roles**.
2. Hacer clic en **"Añadir Encounter Role"**.
3. Completar nombre y descripción.
4. Guardar.

---

## 9. Consideraciones de seguridad para producción

1. **Limitar `System Developer`:** Solo para el o los administradores técnicos responsables de la plataforma. No más de 2-3 usuarios en producción.
2. **Principio de mínimo privilegio:** Asignar solo los privilegios estrictamente necesarios para cada función.
3. **Revisar roles periódicamente:** Auditar qué usuarios tienen qué roles, especialmente `System Developer` y `Manage Roles`.
4. **El privilegio `SQL Level Access`** debe estar ausente de todos los roles de usuarios funcionales. Solo para desarrolladores con acceso controlado.
5. **El privilegio `Assign System Developer Role`** debe estar ausente de todos los roles excepto del administrador técnico principal.
6. **Documentar los roles creados:** Mantener un registro institucional de qué rol tiene qué privilegios y por qué.

---

## Siguientes pasos

- [02-crear-usuario.md](02-crear-usuario.md) — Asignar el rol creado a un usuario
- [../flujo-paciente/01-registro-paciente.md](../flujo-paciente/01-registro-paciente.md) — Flujo del paciente que se ve afectado por los permisos configurados
