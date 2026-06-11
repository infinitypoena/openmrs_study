# Conceptos Clave: Person, User y Provider en OpenMRS O3

> **Versión:** OpenMRS Reference Application 3.6.0 (O3)  
> **Aplica a:** Gestión de personal / configuración inicial

---

## 1. Los tres registros fundamentales

Antes de crear cualquier cuenta de usuario o perfil de proveedor, es imprescindible entender cómo OpenMRS modela a las personas dentro del sistema. Todo individuo —sea paciente, médico, enfermero o administrador— existe primero como una **Person**.

| Registro | Propósito | Permite... |
|---|---|---|
| **Person** | Registro demográfico base. Todo individuo en el sistema. | Almacenar nombre, género, fecha de nacimiento, dirección. |
| **User** | Cuenta de acceso vinculada a una Person. | Iniciar sesión en OpenMRS, asignación de roles y privilegios. |
| **Provider** | Perfil de profesional de salud vinculado a una Person. | Ser asignado como responsable en encuentros clínicos, tener un identificador profesional (ej: número de matrícula). |

### Relación entre los registros

```
                 ┌─────────────────────────────┐
                 │           Person            │
                 │   (nombre, género, DOB,     │
                 │    dirección, teléfono)      │
                 └──────────┬──────────────────┘
                            │ 1:N
              ┌─────────────┴─────────────┐
              ▼                           ▼
   ┌─────────────────┐         ┌─────────────────────┐
   │      User       │         │      Provider       │
   │  username       │         │  identifier         │
   │  password       │         │  (matrícula/código) │
   │  systemId       │         │  attributes         │
   │  roles          │         │  (especialidad...) │
   └─────────────────┘         └─────────────────────┘
```

**Puntos clave:**
- Una misma **Person** puede tener asociado un **User** Y un **Provider** al mismo tiempo.
- Un **Provider** puede existir sin cuenta de **User** (solo como nombre para asignarlo en encuentros).
- Un **User** puede existir sin ser **Provider** (ej: un administrador que no brinda atención directa).
- Una Person puede tener **múltiples cuentas User** asociadas (aunque no es práctica habitual).

---

## 2. Modelo de seguridad: User → Roles → Privilegios

El control de acceso de OpenMRS funciona así:

```
User  ──asignado a──▶  Role  ──agrupa──▶  Privilege
                         │
                    hereda de
                         │
                         ▼
                    Otro Role  ──agrupa──▶  Más Privileges
```

- Un **Privilege** es la unidad mínima de permiso (ej: `Add Patients`, `Edit Encounters`).
- Un **Role** agrupa privilegios. Puede heredar privilegios de otros roles.
- Un **User** tiene uno o más Roles. Nunca se asignan privilegios directamente al User.

Ver documentación detallada de roles en: [resumen-roles-openmrs.md](../roles-y-privilegios/resumen-roles-openmrs.md)

---

## 3. User Roles vs. Encounter Roles

Son dos conceptos distintos que se suelen confundir:

| Tipo | ¿Qué controla? | ¿Dónde se configura? |
|---|---|---|
| **User Role** | Permisos de acceso al sistema (qué puede ver/hacer al iniciar sesión). | Administración → Gestión de Roles. Asignado al **User**. |
| **Encounter Role** | El papel del proveedor *dentro de un encuentro clínico* (ej: "Médico tratante", "Enfermero de triaje"). | Administración → Tipos de Encuentro. Asignado al **Provider** en cada encounter. |

**Ejemplo:**  
Un médico tiene el *User Role* `Clinician` (que le da privilegios para crear órdenes y diagnósticos) y al documentar una consulta es asignado con el *Encounter Role* `Clinician` (que registra que él fue el responsable clínico de ese encuentro).

Los Encounter Roles predefinidos incluyen:

| Encounter Role | UUID | Descripción |
|---|---|---|
| Clinician | `240b26f9-dd88-4172-823d-4a8bfeb7841f` | Proveedor primario que firma la nota clínica. |

---

## 4. ¿Cuándo crear cada registro?

| Escenario | Crear Person | Crear User | Crear Provider |
|---|---|---|---|
| Médico que accede al sistema y atiende pacientes | ✅ (automático al crear User) | ✅ | ✅ |
| Enfermero de triaje que registra vitales y accede al sistema | ✅ | ✅ | ✅ |
| Administrador del sistema (solo gestiona configuración) | ✅ | ✅ | ❌ |
| Médico externo o consultor que se referencia en registros pero no accede al sistema | ✅ | ❌ | ✅ |
| Paciente (solo como paciente) | ✅ (como Patient, extiende Person) | ❌ | ❌ |

---

## 5. Flujo recomendado para agregar nuevo personal

```
1. Crear el Usuario (User)
   └─▶ El sistema crea automáticamente una Person asociada
       └─▶ Se asignan Roles al User

2. Crear el Proveedor (Provider)
   └─▶ Vincular a la MISMA Person del Usuario creado
       └─▶ Asignar Identifier (matrícula profesional)
           └─▶ Agregar atributos adicionales (especialidad, etc.)
```

> ⚠️ **Regla crítica:** El vínculo entre User y Provider se establece a través del registro `Person` compartido. Si se crean por separado sin vincular al mismo Person, el sistema no los reconocerá como el mismo individuo.

---

## 6. Referencias rápidas de API REST

| Operación | Endpoint |
|---|---|
| Crear User | `POST /ws/rest/v1/user` |
| Obtener User por UUID | `GET /ws/rest/v1/user/{uuid}` |
| Crear Provider | `POST /ws/rest/v1/provider` |
| Obtener Provider por UUID | `GET /ws/rest/v1/provider/{uuid}` |
| Obtener Person por UUID | `GET /ws/rest/v1/person/{uuid}` |

---

## Siguientes pasos

- [02-crear-usuario.md](02-crear-usuario.md) — Guía paso a paso para crear un Usuario
- [03-crear-proveedor.md](03-crear-proveedor.md) — Guía paso a paso para crear un Proveedor
- [04-roles-personalizados.md](04-roles-personalizados.md) — Crear y gestionar roles personalizados
