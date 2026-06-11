# OpenMRS Cohort Module — Resumen Detallado

> **Fecha de investigación:** 30 de mayo de 2026  
> **Versión de referencia:** OpenMRS Reference Application 3.6.0  
> **Repositorio oficial:** [github.com/openmrs/openmrs-module-cohort](https://github.com/openmrs/openmrs-module-cohort)

---

## 1. ¿Qué es el Cohort Module?

El **Cohort Module** es un módulo OMOD (estándar de OpenMRS) que extiende las capacidades nativas de la plataforma para la **gestión avanzada de grupos de pacientes (cohortes)**. El núcleo de OpenMRS ya incluye un concepto básico de cohorte (lista estática de IDs de pacientes), pero este módulo lo amplía con un modelo de datos rico, atributos personalizados, gestión de membresía, encuentros y observaciones a nivel grupal, y una API REST completa.

> *"A cohort consists of a group of patients based on a condition like patients receiving similar kind of treatment which can be monitored over a period of time."*
> — Wiki oficial de OpenMRS

---

## 2. Casos de Uso

### 2.1 Estudios Clínicos y Ensayos
Agrupar pacientes que reciben el mismo tratamiento o participan en el mismo protocolo clínico para monitorearlos longitudinalmente. Ejemplo: ensayo de recuperación neurológica, seguimiento de pacientes en tratamiento antirretroviral (VIH).

### 2.2 Programas de Salud Pública
Gestión de grupos de pacientes dentro de programas sanitarios específicos:
- Programas de tuberculosis (TB)
- Campañas de vacunación
- Programas de control de VIH/SIDA
- Programas de salud materno-infantil

### 2.3 Familias y Hogares
Modelar una **unidad familiar completa como una sola cohorte**, con cada integrante como miembro. Permite registrar observaciones o intervenciones a nivel familiar sin duplicar registros en el historial individual de cada paciente.

### 2.4 Patient Lists en OpenMRS 3 (O3)
En la versión moderna de OpenMRS (O3), el Cohort Module es la **base técnica** de las *Patient Lists* (listas de pacientes). La UI distingue entre:
- **Listas de sistema**: generadas automáticamente (por programa, por sala, etc.)
- **Listas de usuario**: creadas manualmente por el personal de salud

### 2.5 Sesiones Grupales
Permite registrar **encuentros y observaciones a nivel de grupo** en lugar de hacerlo individualmente por paciente. Fue implementado para organizaciones como el Comité Internacional de la Cruz Roja (CICR).

### 2.6 Investigación y Análisis de Datos
Agrupación de pacientes para análisis de tendencias, generación de reportes por cohorte y monitoreo epidemiológico.

---

## 3. Modelo de Datos

El módulo gestiona las siguientes entidades principales:

```
CohortM (cohorte)
│
├── CohortType                  → Clasificación/categoría de la cohorte
│
├── CohortAttribute             → Atributos personalizados de la cohorte
│   └── CohortAttributeType     → Definición del tipo de atributo (nombre, datatype)
│
├── CohortMember                → Paciente miembro (referencia al paciente de OpenMRS)
│   ├── CohortMemberAttribute   → Atributos específicos de ese miembro en la cohorte
│   └── CohortMemberAttributeType
│
├── CohortEncounter             → Encuentro registrado a nivel de cohorte (no individual)
│
└── CohortObservation           → Observación registrada a nivel de cohorte
```

### Características del modelo
- Cada `CohortMember` referencia a un **paciente existente** en OpenMRS (no crea registros duplicados).
- Los `CohortAttribute` y `CohortMemberAttribute` permiten extensión sin modificar el esquema base.
- Soporta **retiro lógico (void)** y **eliminación física (purge)** de cohortes y miembros.
- Compatible con dos modos: **cohortes simples** (individuos) y **cohortes grupales** (hogares/familias).

---

## 4. Funcionalidades Principales

| Funcionalidad | Descripción |
|---|---|
| Crear/editar cohortes | Gestión completa del ciclo de vida de una cohorte |
| Tipos de cohorte | Clasificación personalizable (ej. "Programa VIH", "Hogar", "Estudio X") |
| Atributos personalizados | Atributos tanto de la cohorte como de cada miembro individual |
| Gestión de membresía | Añadir y retirar pacientes con fechas de inicio/fin |
| Búsqueda por nombre | Permite buscar cohortes por nombre (a diferencia del core que busca por paciente) |
| Encuentros grupales | Formularios HTML Form Entry extendidos para nivel de grupo |
| Observaciones grupales | Registro de obs a nivel de cohorte |
| `CohortDefinitionHandler` | Interfaz para definiciones programáticas de cohortes (mantenidas manualmente) |

---

## 5. API REST

Todos los recursos se exponen bajo el prefijo base:

```
/ws/rest/v1/cohortm/
```

### 5.1 Cohortes (`/cohort`)

```http
GET    /ws/rest/v1/cohortm/cohort
GET    /ws/rest/v1/cohortm/cohort/{uuid}
POST   /ws/rest/v1/cohortm/cohort
       Body: {"name":"nombre-cohorte", "cohortType":"{uuid}", "cohortProgram":"{uuid}"}
PUT    /ws/rest/v1/cohortm/cohort/{uuid}
DELETE /ws/rest/v1/cohortm/cohort/{uuid}?purge=true|false
```

### 5.2 Miembros (`/cohortmember`)

```http
GET    /ws/rest/v1/cohortm/cohortmember/{uuid}
GET    /ws/rest/v1/cohortm/cohortmember/{uuid}/attribute
POST   /ws/rest/v1/cohortm/cohortmember
       Body: {"name":"...", "person":"{uuid}", "cohort":"{uuid}"}
```

### 5.3 Tipos de Atributo de Miembro (`/cohort-member-attribute-type`)

```http
GET    /ws/rest/v1/cohortm/cohort-member-attribute-type
GET    /ws/rest/v1/cohortm/cohort-member-attribute-type/{uuid}
POST   /ws/rest/v1/cohortm/cohort-member-attribute-type
       Body: {"name":"...", "description":"...", "datatypeClassname":"java.lang.String"}
PUT    /ws/rest/v1/cohortm/cohort-member-attribute-type/{uuid}
DELETE /ws/rest/v1/cohortm/cohort-member-attribute-type/{uuid}?purge=true|false
```

### 5.4 Encuentros de Cohorte (`/cohortenc`)

```http
GET    /ws/rest/v1/cohortm/cohortenc/{uuid}
POST   /ws/rest/v1/cohortm/cohortenc
       Body: {"encounterType":"{uuid}", "visit":"{uuid}", "cohort":"{uuid}", "form":"{uuid}"}
```

### 5.5 Observaciones de Cohorte (`/cohortobs`)

```http
GET    /ws/rest/v1/cohortm/cohortobs/{uuid}
POST   /ws/rest/v1/cohortm/cohortobs
       Body: {"encounterId":"{uuid}", "concept":"{uuid}", "cohort":"{uuid}"}
```

---

## 6. Módulos Relacionados e Integraciones

| Módulo | Tipo de relación | Notas |
|---|---|---|
| **REST Web Services** (≥ 2.11) | **Requerido** | Expone la API REST del módulo |
| **HTML Form Entry** (≥ 2.5) | **Requerido** | Extendido para formularios grupales |
| **Reporting Module** | Integración parcial | Definición dinámica de cohortes por query; los miembros aún deben añadirse manualmente |
| **emrapi** | Conflicto potencial | Puede causar problemas en distribuciones complejas; requiere configuración cuidadosa |
| **FHIR2 Module** | Integración | `CohortM` mapea al recurso FHIR `Group`; soporte de `group.code` en discusión |
| **O3 ESM Cohort Builder** | Frontend | UI moderna en OpenMRS 3 para construir y gestionar cohortes con ad-hoc queries |
| **OpenSRP** | Fork externo | OpenSRP (Smart Register Platform) usa un fork propio del módulo |

---

## 7. Detalles Técnicos

| Aspecto | Detalle |
|---|---|
| Lenguaje | 100% Java |
| Estructura | `api/` (modelos, servicios, DAOs) + `omod/` (controladores REST, resources) |
| Versión mínima de core | OpenMRS Core ≥ 1.11.0 |
| Compatibilidad moderna | Platform 2.7.3 + Java 21 |
| Número de releases | 31 releases publicados |
| Comunidad | 23 forks, 18 contribuyentes activos |

---

## 8. Limitaciones y Aspectos Pendientes

- **Sin soporte de Obs Group Component**: no permite observaciones agrupadas en el contexto del módulo.
- **Integración parcial con Reporting Module**: los miembros de la cohorte deben añadirse manualmente; las cohortes definidas por query no se sincronizan automáticamente.
- **Encuentros/Obs grupales removidos en versiones recientes**: esta funcionalidad fue extraída a un módulo separado (originalmente solo la usaba AMPATH).
- **Sin implementación FHIR para añadir miembros**: la API FHIR para gestionar membresía está en discusión desde 2025.
- **Conflictos de Liquibase**: pueden ocurrir al instalar el módulo en distribuciones como la Reference Application 3.x.
- **Conflicto de nombres de controlador**: con el módulo HTML Widgets en ciertas versiones.

---

## 9. Diferencia con el Cohort Nativo de OpenMRS Core

| Aspecto | Core de OpenMRS | Cohort Module |
|---|---|---|
| Modelo de datos | Lista básica de IDs de pacientes | Entidad rica con tipos, atributos, miembros |
| Atributos de cohorte | No soporta | Atributos personalizados por cohorte |
| Atributos por miembro | No soporta | Atributos individuales por miembro en la cohorte |
| Encuentros grupales | No soporta | Soportado (via HTML Form Entry extendido) |
| API REST | Limitada | API completa bajo `/ws/rest/v1/cohortm/` |
| Búsqueda | Por paciente | Por nombre de cohorte |
| Integración FHIR | No | Mapeo al recurso FHIR `Group` |

---

## 10. Relevancia para esta Distribución (OpenMRS Ref App 3.6.0)

En la Reference Application 3.6.0, el Cohort Module es relevante como **backend de las Patient Lists** en la interfaz O3. Si se trabaja con programas de salud pública o se desean implementar listas de trabajo (worklists) por sala, programa o criterio clínico, este módulo es el componente que lo habilita.

Para verificar si está habilitado en esta distribución, revisar el archivo `distro/distro.properties` bajo la clave correspondiente al módulo cohort.
