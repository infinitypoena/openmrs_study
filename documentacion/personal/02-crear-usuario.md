# Crear un Usuario en OpenMRS O3

> **Versión:** OpenMRS Reference Application 3.6.0 (O3)  
> **Módulo:** Legacy Admin UI (`/openmrs/admin`)  
> **Requisito previo:** Tener el rol `System Developer` o el privilegio `Add Users`

---

## 1. Conceptos previos

Un **Usuario** (`User`) es una cuenta de acceso al sistema vinculada a una **Persona** (`Person`). Al crear un usuario:
- Si la persona no existe aún, se crea en el mismo formulario.
- Si la persona ya existe (ej: ya fue registrada como proveedor), se puede buscar y vincular.

Ver: [01-conceptos-usuario-proveedor.md](01-conceptos-usuario-proveedor.md)

---

## 2. Reglas de contraseña

OpenMRS impone las siguientes restricciones de contraseña:

| Requisito | Detalle |
|---|---|
| Longitud mínima | 8 caracteres |
| Mayúscula | Al menos una letra mayúscula (A-Z) |
| Minúscula | Al menos una letra minúscula (a-z) |
| Número | Al menos un dígito numérico (0-9) |

**Ejemplo válido:** `Enf3rmeria!` / `Admin2024` / `MedJuan01`

> ⚠️ Las contraseñas son case-sensitive. Se recomienda informar al usuario de su contraseña inicial y exigirle cambiarla en el primer acceso.

---

## 3. Crear un usuario vía la interfaz de administración

### Paso 1 — Acceder al panel de administración

1. Abrir el navegador y navegar a: `http://<servidor>/openmrs/admin`
2. Iniciar sesión con una cuenta que tenga el privilegio `Add Users` (o `System Developer`).

### Paso 2 — Navegar a la gestión de usuarios

1. En el menú de administración, hacer clic en **"Administración"** → sección **"Gestión de Usuarios"**.
2. Seleccionar **"Crear Usuario"** (`/openmrs/admin/users/newUser.form`).

### Paso 3 — Definir la Person asociada

El formulario pregunta si el usuario es una persona nueva o existente:

**Opción A — Persona nueva (más común):**
1. Seleccionar **"Crear usuario para una nueva persona"**.
2. Completar los datos demográficos:
   - **Nombre(s):** Nombre de pila (Given Name)
   - **Segundo nombre:** Opcional (Middle Name)
   - **Apellido:** Apellido (Family Name)
   - **Género:** Masculino / Femenino / Otro
   - **Fecha de nacimiento:** (opcional pero recomendado)

**Opción B — Persona existente:**
1. Seleccionar **"Crear usuario para una persona existente"**.
2. Buscar por nombre, System ID o UUID de la Person.
3. Seleccionar la Person correcta en los resultados.

> ⚠️ Si el profesional ya tiene un registro de **Proveedor** en el sistema, **siempre** usar la Opción B para vincular al mismo Person y mantener la coherencia de datos.

### Paso 4 — Configurar la cuenta de acceso

Completar los siguientes campos:

| Campo | Descripción | Obligatorio |
|---|---|---|
| **Nombre de usuario** (`Username`) | Nombre de inicio de sesión. Único en el sistema. | ✅ |
| **Contraseña** (`Password`) | Debe cumplir las reglas del punto 2. | ✅ |
| **Confirmar contraseña** | Repetir la contraseña para verificar. | ✅ |
| **System ID** | Identificador interno único. Puede autogenerarse. | ✅ |
| **Secreto** | Respuesta a pregunta secreta (para recuperación). | Opcional |

### Paso 5 — Asignar Roles

1. En la sección **"Roles"**, aparece la lista de roles disponibles.
2. Seleccionar uno o más roles según el perfil del usuario:

| Perfil de personal | Roles recomendados |
|---|---|
| Médico / Clinician | `Clinician` (rol personalizado) + `Provider` |
| Enfermero de triaje | Rol de enfermería personalizado + `Provider` |
| Administrador del sistema | `System Developer` |
| Personal de registro | Rol de registro personalizado |
| Farmacéutico | Rol de farmacia personalizado |

> Los roles `Anonymous` y `Authenticated` se asignan automáticamente y no aparecen en la lista de selección manual.

### Paso 6 — Guardar

1. Revisar todos los campos.
2. Hacer clic en **"Guardar Usuario"**.
3. El sistema redirige a la página del usuario creado y muestra su UUID.

---

## 4. Crear un usuario vía API REST

Para integraciones o creación masiva de usuarios:

```json
POST /ws/rest/v1/user
Content-Type: application/json
Authorization: Basic <base64(usuario:contraseña)>

{
  "username": "jperez",
  "password": "Medico01!",
  "person": {
    "names": [
      {
        "givenName": "Juan",
        "familyName": "Pérez",
        "preferred": true
      }
    ],
    "gender": "M",
    "birthdate": "1985-03-15"
  },
  "roles": [
    {
      "uuid": "<uuid-del-rol-clinician>"
    },
    {
      "uuid": "8d94f280-c2cc-11de-8d13-0010c6dffd0f"
    }
  ],
  "systemId": "JP-001"
}
```

**Respuesta exitosa:** HTTP 201 con el objeto User creado incluyendo el `uuid` del User y el `uuid` de la Person creada.

### Cambiar contraseña de un usuario (por administrador)

```json
POST /ws/rest/v1/password/<uuid-del-usuario>
Content-Type: application/json

{
  "newPassword": "NuevoPassword456!"
}
```

> El administrador necesita el privilegio `Edit User Passwords` para realizar esta operación.

---

## 5. Gestión posterior del usuario

### Ver o editar un usuario existente
1. **Administración** → **Gestión de Usuarios** → **Listar Usuarios**.
2. Buscar por nombre de usuario, nombre completo o System ID.
3. Hacer clic en el nombre para ver su perfil o en **"Editar"** para modificar.

### Retirar (desactivar) un usuario
Cuando un empleado deja la institución:

1. Ir al perfil del usuario.
2. Hacer clic en **"Retirar este usuario"**.
3. Ingresar el motivo del retiro.
4. Confirmar.

> ⚠️ **Nunca eliminar un usuario** que haya realizado actividad en el sistema. El retiro preserva la trazabilidad histórica de todos los registros clínicos y administrativos asociados. Un usuario retirado no puede iniciar sesión pero sus registros permanecen intactos.

---

## 6. Solución a problemas comunes

| Problema | Causa probable | Solución |
|---|---|---|
| "El nombre de usuario ya existe" | Username duplicado | Usar un nombre de usuario diferente o agregar un número/inicial |
| "Contraseña no cumple los requisitos" | Contraseña muy simple | Verificar que tenga mayúscula, minúscula y número, mínimo 8 caracteres |
| "No tiene permisos para crear usuarios" | Falta de privilegio | Verificar que la cuenta con la que se inicia sesión tenga `Add Users` o `System Developer` |
| "La persona ya tiene una cuenta de usuario" | Se intenta duplicar | Usar "Persona existente" y editar el usuario existente en su lugar |

---

## Siguientes pasos

- [03-crear-proveedor.md](03-crear-proveedor.md) — Crear el perfil de Proveedor vinculado a este usuario
- [04-roles-personalizados.md](04-roles-personalizados.md) — Configurar roles con los privilegios correctos
