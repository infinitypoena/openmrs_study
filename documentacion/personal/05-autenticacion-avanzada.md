# Autenticación Avanzada en OpenMRS O3

> **Versión:** OpenMRS Reference Application 3.6.0 (O3)  
> **Aplica a:** Administradores de sistema / arquitectos de solución

---

## 1. Autenticación estándar en OpenMRS 3.6.0

En la Reference Application 3.6.0, la autenticación predeterminada funciona mediante:

- **Mecanismo:** Usuario y contraseña (Basic Auth para la API REST, formulario web para el legacy admin).
- **Gestión de sesión:** Cookies de sesión (`JSESSIONID`) en el backend Spring.
- **Frontend O3:** Tras el login, el SPA obtiene una cookie de sesión o un token que se envía en cada petición a la API REST (`/ws/rest/v1/*`).
- **Almacenamiento:** Las credenciales se guardan en la base de datos de OpenMRS (tabla `users`, contraseñas hasheadas con SHA-512 + sal).

### Flujo de autenticación estándar

```
Usuario ingresa usuario/contraseña en O3
          │
          ▼
POST /ws/rest/v1/session
          │
          ▼
Backend valida contra base de datos (SHA-512 + salt)
          │
     ┌────┴────┐
     │ Éxito   │ Fallo
     ▼         ▼
Cookie        HTTP 401
JSESSIONID    Unauthorized
   │
   ▼
Sesión activa en OpenMRS
(válida mientras no expire o se cierre)
```

### Propiedades globales relacionadas con la sesión

| Propiedad global | Descripción | Valor por defecto |
|---|---|---|
| `security.loginAttempts.numberAllowed` | Intentos fallidos antes de bloquear la cuenta | `7` |
| `security.loginAttempts.lockoutDuration` | Duración del bloqueo (minutos) | `5` |
| `auto.close.session` | Cerrar sesión inactiva automáticamente | — |

Se configuran en: **Administración → Configuración → Propiedades Globales**.

---

## 2. Limitaciones LDAP en la plataforma base

> **OpenMRS Platform NO incluye soporte LDAP nativo** en su núcleo.

La autenticación de la Reference Application 3.6.0 no soporta LDAP ni Active Directory de forma incorporada. Para integrar con directorios empresariales se requieren módulos adicionales.

---

## 3. Módulo de autenticación pluggable (Platform 2.3+)

A partir de OpenMRS Platform 2.3, se introdujo una API de autenticación extensible que permite conectar esquemas de autenticación externos mediante módulos.

### Cómo funciona

1. OpenMRS define una interfaz `AuthenticationScheme`.
2. Los módulos implementan esta interfaz para delegar la autenticación a sistemas externos.
3. Se configura qué esquema usar mediante propiedades globales.

### Módulos de autenticación conocidos en la comunidad

| Módulo | Autenticación | Estado |
|---|---|---|
| `openmrs-module-authentication` | Framework base para esquemas pluggables | Mantenido |
| Módulos de terceros institucionales | LDAP / Active Directory | Implementaciones específicas |
| Keycloak adapter (via REST) | OAuth2 / OIDC con Keycloak | Requiere configuración adicional |

> La disponibilidad de estos módulos depende de la versión de OpenMRS y del módulo. Verificar compatibilidad con Platform 2.x antes de instalar.

---

## 4. Integración con Keycloak para O3

Para implementaciones que requieren autenticación empresarial centralizada (SSO, LDAP vía Keycloak, SAML), la arquitectura recomendada por la comunidad OpenMRS para O3 es:

```
Usuario / Navegador
        │
        ▼
   Keycloak (IdP)
   - Autentica contra LDAP/AD
   - Emite tokens JWT (OIDC)
        │
        ▼
   Gateway (nginx)
   - Verifica token con Keycloak
        │
        ▼
   OpenMRS Backend
   - Módulo de autenticación con soporte OIDC
        │
        ▼
   OpenMRS O3 Frontend
```

### Consideraciones para implementar Keycloak

1. **Keycloak** actúa como Identity Provider (IdP).
2. Los usuarios se mantienen en Keycloak (o sincronizados desde LDAP/AD vía Keycloak).
3. OpenMRS requiere un módulo que acepte tokens JWT de Keycloak en lugar de credenciales directas.
4. Esta arquitectura no está incluida en la Reference Application 3.6.0 de forma predeterminada — requiere configuración adicional.

### Variables de entorno relevantes en Docker

Si se despliega con Docker (como en este proyecto), se pueden configurar variables de entorno para el backend:

```yaml
# En docker-compose.yml o docker-compose.override.yml
environment:
  - OMRS_CONFIG_MODULE_WEB_ADMIN=true
  # Configuraciones específicas del módulo de autenticación
  # se hacen mediante propiedades globales en la interfaz de administración
```

---

## 5. Autenticación en la API REST

La API REST de OpenMRS en la Reference Application 3.6.0 soporta dos métodos:

### 5.1 Basic Authentication

```
Authorization: Basic <base64(username:password)>
```

**Ejemplo con curl:**
```bash
curl -u "admin:Admin01!" http://localhost/openmrs/ws/rest/v1/session
```

**Recomendación:** Usar Basic Auth solo sobre HTTPS (nunca en HTTP plano en producción).

### 5.2 Cookie de sesión (JSESSIONID)

1. Obtener la sesión:
   ```
   POST /ws/rest/v1/session
   Authorization: Basic <base64(username:password)>
   ```
2. Guardar la cookie `JSESSIONID` de la respuesta.
3. Usar la cookie en peticiones subsiguientes:
   ```
   Cookie: JSESSIONID=<valor>
   ```

### 5.3 Token CSRF

Para peticiones que modifican datos (POST, PUT, DELETE) desde el navegador, OpenMRS requiere un token CSRF:

```
GET /ws/rest/v1/session
```

La respuesta incluye el campo `"sessionId"` que actúa como token CSRF. Se envía en el header:
```
Cookie: JSESSIONID=<valor>; openmrs.sid=<sessionId>
```

---

## 6. Seguridad de la sesión — Recomendaciones para producción

| Aspecto | Recomendación |
|---|---|
| **HTTPS obligatorio** | Nunca exponer OpenMRS en HTTP plano. Usar el módulo gateway con SSL (ver `docker-compose.ssl.yml` del proyecto). |
| **Contraseña del admin** | Cambiar la contraseña por defecto de `admin` inmediatamente tras la instalación. |
| **Bloqueo de cuentas** | Configurar `security.loginAttempts.numberAllowed` a un valor bajo (5-7). |
| **Sesiones inactivas** | Configurar tiempo de expiración de sesión apropiado para el entorno. |
| **API REST en producción** | Restringir acceso a `/ws/rest/v1/*` solo desde redes internas o con autenticación. |
| **Rotación de contraseñas** | Establecer política institucional de cambio periódico de contraseñas. |
| **Cuentas de servicio** | Si hay integraciones que consumen la API, usar cuentas de servicio con mínimos privilegios y no compartir con usuarios humanos. |
| **Auditoría de acceso** | El módulo Audit Log registra acciones del sistema. Habilitarlo y revisarlo periódicamente. |

---

## 7. Módulo Audit Log

OpenMRS incluye soporte para registro de auditoría de acciones:

- Registra quién hizo qué y cuándo en el sistema.
- Se puede instalar y configurar desde la interfaz de administración.
- Proporciona trazabilidad de accesos y modificaciones.

### Acceder al Audit Log

1. **Administración → Herramientas → Visor de Registro de Auditoría**.
2. Filtrar por usuario, fecha, tipo de objeto o acción.

---

## 8. Resumen de opciones de autenticación

| Escenario | Opción disponible | Complejidad | Requiere módulos adicionales |
|---|---|---|---|
| Autenticación estándar usuario/contraseña | ✅ Incorporado | Baja | No |
| Bloqueo por intentos fallidos | ✅ Propiedades globales | Baja | No |
| HTTPS con certificados | ✅ Gateway nginx + certbot | Media | No (incluido en el proyecto) |
| Autenticación con Keycloak / OIDC | ⚠️ Posible | Alta | Sí |
| Integración LDAP / Active Directory | ⚠️ Posible vía Keycloak | Alta | Sí |
| SAML 2.0 | ⚠️ Posible vía Keycloak | Alta | Sí |
| Autenticación de dos factores (2FA) | ⚠️ No nativo | Muy alta | Sí (módulo externo) |

---

## Siguientes pasos

- [02-crear-usuario.md](02-crear-usuario.md) — Gestión de cuentas de usuario con autenticación estándar
- [04-roles-personalizados.md](04-roles-personalizados.md) — Configurar privilegios para cada tipo de usuario
