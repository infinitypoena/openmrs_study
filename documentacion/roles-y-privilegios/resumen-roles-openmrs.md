# Roles y Privilegios en OpenMRS 3.x

## ¿Qué es un Rol en OpenMRS?

Un **rol** es un contenedor de privilegios. Los usuarios NO tienen privilegios directamente, sino que se les asignan roles, y cada rol agrupa uno o más privilegios. Los roles también pueden **heredar privilegios de otros roles**, formando jerarquías.

---

## Roles iniciales del sistema (predefinidos en el core)

| Rol | ¿Auto-asignado? | Descripción |
|-----|----------------|-------------|
| **System Developer** | No | Superusuario con acceso TOTAL al sistema |
| **Anonymous** | Sí (siempre) | Privilegios mínimos para usuarios no autenticados |
| **Authenticated** | Sí (al iniciar sesión) | Privilegios adicionales una vez autenticado |
| **Provider** | No | Identifica al usuario como proveedor clínico |

> `Anonymous` y `Authenticated` se asignan automáticamente y no pueden quitarse manualmente.

---

## ¿Existe un rol con control total?

**SÍ. El rol `System Developer` equivale a un superusuario (`root`).**

Internamente, cuando el sistema verifica si un usuario tiene cierto privilegio, el código hace lo siguiente:

```java
// Role.java - openmrs-core
public boolean hasPrivilege(String privilegeName) {
    if (RoleConstants.SUPERUSER.equals(this.role)) {
        return true; // Pasa CUALQUIER verificación sin importar el privilegio
    }
    // ... verificar privilegios normales
}
```

Esto significa que un usuario con `System Developer` **no tiene restricciones de ningún tipo** dentro del sistema.

### Consideraciones de seguridad sobre System Developer

- Solo usuarios con el privilegio `Assign System Developer Role` pueden asignar este rol a otros.
- **Se recomienda limitar al máximo los usuarios con este rol** en entornos de producción.
- El usuario `admin` por defecto tiene este rol al instalar OpenMRS.

---

## ¿Las acciones están segmentadas?

**SÍ.** Para cualquier rol distinto de `System Developer`, el acceso se controla mediante **privilegios individuales y granulares**. Cada acción tiene su propio privilegio.

### Categorías de privilegios (ejemplos)

#### Pacientes
| Privilegio | Descripción |
|-----------|-------------|
| `Get Patients` | Ver pacientes |
| `Add Patients` | Crear nuevos pacientes |
| `Edit Patients` | Modificar datos de pacientes |
| `Delete Patients` | Eliminar pacientes |

#### Usuarios y seguridad
| Privilegio | Descripción |
|-----------|-------------|
| `Get Users` | Ver usuarios del sistema |
| `Add Users` | Crear nuevos usuarios |
| `Edit Users` | Modificar usuarios |
| `Delete Users` | Eliminar usuarios |
| `Edit User Passwords` | Cambiar contraseñas |
| `Manage Roles` | Administrar roles |
| `Manage Privileges` | Administrar privilegios |
| `Assign System Developer Role` | Asignar el rol de superusuario |

#### Clínica / Atención
| Privilegio | Descripción |
|-----------|-------------|
| `Get Encounters` / `Add Encounters` / `Edit Encounters` | Gestión de encuentros |
| `Get Observations` / `Add Observations` / `Edit Observations` | Gestión de observaciones |
| `Add Orders` / `Edit Orders` / `Delete Orders` | Gestión de órdenes médicas |
| `Form Entry` | Llenar formularios clínicos |

#### Administración del sistema
| Privilegio | Descripción |
|-----------|-------------|
| `Manage Global Properties` | Configuración global del sistema |
| `Manage Modules` | Instalar/desinstalar módulos |
| `Manage Scheduler` | Administrar tareas programadas |
| `Manage Locations` | Gestionar ubicaciones |
| `Manage Concepts` | Gestionar el diccionario de conceptos |
| `SQL Level Access` | Acceso directo a consultas SQL |

---

## Herencia de roles

Un rol puede **heredar privilegios de otros roles**. Esto permite construir jerarquías sin duplicar configuración.

```
Rol: Médico Jefe
  ├── hereda → Rol: Médico
  │              ├── hereda → Rol: Proveedor Básico
  │              └── privilegios propios: Add Orders, Edit Diagnoses...
  └── privilegios propios: Manage Programs, Delete Encounters...
```

---

## Flujo para crear un nuevo usuario con acceso controlado

1. Ir a **Administración → Gestionar Roles** y crear un rol nuevo.
2. Asignar los **privilegios específicos** que necesita ese perfil.
3. Opcionalmente, configurar **herencia** desde un rol base.
4. Ir a **Administración → Gestionar Usuarios**.
5. Crear el usuario y asignarle el rol creado.

---

## Resumen rápido de decisión

```
¿Necesita acceso total al sistema?
  → Sí → Asignar: System Developer  ⚠️ (usar con cuidado)
  → No  → Crear un rol con solo los privilegios necesarios

¿El usuario es personal clínico?
  → Sí → Incluir el rol: Provider (para aparecer en formularios)

¿El usuario solo consulta datos?
  → Asignar solo privilegios "Get ..." (sin Add/Edit/Delete)
```

---

## Referencias técnicas

- Código fuente: `openmrs-core/api/src/main/java/org/openmrs/util/RoleConstants.java`
- Código fuente: `openmrs-core/api/src/main/java/org/openmrs/util/PrivilegeConstants.java`
- Repositorio: https://github.com/openmrs/openmrs-core
- Versión de esta distribución: OpenMRS Reference Application 3.6.0
