# Inicio de Visita en OpenMRS O3

> **Versión:** OpenMRS Reference Application 3.6.0 (O3)  
> **Módulo:** `esm-patient-chart-app`  
> **Roles requeridos:** Privilegios `Add Visits`, `Get Visits`

---

## 1. ¿Qué es una Visita?

En OpenMRS, una **Visita** (`Visit`) es el contenedor que agrupa todos los **encuentros clínicos** de un episodio de atención. Representa la "razón" por la que el paciente está en la institución en un momento dado.

> ⚠️ **Sin una visita activa no es posible crear encuentros clínicos** (notas, vitales, órdenes, prescripciones). La visita debe estar abierta antes de cualquier actividad clínica.

```
Visita (contenedor)
   ├── Encuentro: Vitales/Triaje
   ├── Encuentro: Consulta Clínica
   ├── Encuentro: Órdenes de Laboratorio
   └── Encuentro: Prescripción de Medicamentos
```

---

## 2. Tipos de Visita

Los tipos de visita se configuran en el backend y definen la naturaleza del episodio de atención. Los tipos comunes en una implementación típica son:

| Tipo de Visita | Descripción |
|---|---|
| **Outpatient Visit** (Visita Ambulatoria) | Consulta externa, atención sin hospitalización. El más común. |
| **Emergency Visit** (Urgencias) | Atención de emergencia. |
| **Facility Visit** | Visita dentro de las instalaciones de la clínica/hospital. |
| **Home Visit** (Visita Domiciliaria) | Atención en el domicilio del paciente. |

> Los tipos de visita se administran en: **Administración → Tipos de Visita**.

---

## 3. Relación con Citas (Appointments)

Si el paciente llegó con una **cita programada** previamente:

- Desde el módulo de **Citas** (`esm-appointments-app`), el personal puede hacer clic en **"Check-In"** en la cita correspondiente.
- El Check-In puede **iniciar la visita automáticamente** o simplemente actualizar el estado de la cita a `CheckedIn`.
- Si ya existe una visita activa para ese día, el Check-In solo actualiza el estado de la cita sin crear una visita nueva.

---

## 4. Configuración del formulario de inicio de visita

En el archivo de configuración del módulo se pueden ajustar varias opciones:

```json
{
  "@openmrs/esm-patient-chart-app": {
    "startVisitLabel": "Iniciar visita",
    "restrictByVisitLocationTag": true,
    "showUpcomingAppointments": true,
    "showRecommendedVisitTypeTab": true,
    "showServiceQueueFields": true,
    "disableChangingVisitLocation": false
  }
}
```

| Configuración | Descripción |
|---|---|
| `restrictByVisitLocationTag` | Solo muestra ubicaciones que tengan el tag `Visit Location`. |
| `showUpcomingAppointments` | Muestra las citas próximas del paciente al iniciar la visita. |
| `showRecommendedVisitTypeTab` | Sugiere un tipo de visita basado en las citas del paciente. |
| `showServiceQueueFields` | Muestra campos para asignar al paciente a una cola de servicio al iniciar la visita. |
| `disableChangingVisitLocation` | Si es `true`, bloquea el cambio de ubicación de la visita. |

---

## 5. Location Tags — Restricción por ubicación

OpenMRS permite etiquetar ubicaciones con **tags** para filtrarlas según contexto:

- El tag **`Visit Location`** marca las ubicaciones válidas para iniciar una visita.
- Si `restrictByVisitLocationTag: true`, el formulario solo muestra esas ubicaciones.
- Los tags de ubicación se administran en: **Administración → Gestión de Ubicaciones**.

---

## 6. Flujo paso a paso — Iniciar una Visita

### Prerrequisitos
- El paciente debe estar registrado en el sistema.
- Tener los privilegios `Add Visits` y `Get Visits`.

### Procedimiento

**1. Acceder al expediente del paciente**
1. Buscar al paciente en la barra de búsqueda de la pantalla principal de O3.
2. Hacer clic en el nombre del paciente en los resultados.
3. Se abre el **expediente del paciente** (`Patient Chart`).

**2. Verificar que no hay visita activa**
1. En el banner superior del paciente, verificar si ya hay una visita activa en curso.
2. Si hay una visita activa, **no crear otra** — usar la existente.
3. Si no hay visita activa, proceder a iniciar una.

**3. Iniciar la visita**
1. En el banner del paciente, hacer clic en el botón **"Iniciar Visita"** (ícono o texto según la versión).
2. Se abre el formulario de inicio de visita en un panel lateral (workspace).

**4. Completar el formulario**

| Campo | Acción |
|---|---|
| **Tipo de Visita** | Seleccionar el tipo apropiado (Ambulatoria, Urgencias, etc.) |
| **Ubicación** | Seleccionar la sede/unidad donde se brinda la atención |
| **Fecha y hora de inicio** | Se completa automáticamente con la fecha y hora actual (editable si es necesario) |
| **Citas próximas** | (Si está habilitado) Revisar si el paciente tiene citas programadas para este día |
| **Cola de servicio** | (Si está habilitado) Asignar al paciente a una cola (ej: Triaje, Consulta General) |

**5. Confirmar inicio de visita**
1. Revisar que el tipo de visita y la ubicación sean correctos.
2. Hacer clic en **"Iniciar Visita"**.
3. La visita queda activa y el paciente aparece en la tabla de **Visitas Activas**.
4. Si se configuró una cola de servicio, el paciente también aparece en la cola seleccionada.

---

## 7. Visitas Activas — Panel de monitoreo

La tabla de **Visitas Activas** (`Active Visits`) muestra todos los pacientes con visitas en curso:
- Nombre del paciente
- Identificador
- Tipo de visita
- Ubicación
- Duración de la visita
- Estado en la cola de servicio

Este panel es el punto de partida del personal clínico para gestionar los pacientes del día.

---

## 8. Atributos de Visita personalizados

Al igual que los Providers y Patients, las visitas pueden tener **atributos personalizados** para capturar información adicional específica de la institución:

- Forma de pago (seguro médico, efectivo, etc.)
- Referencia de otra institución
- Código de autorización de seguro
- Número de expediente físico

Los tipos de atributos de visita se configuran en: **Administración → Tipos de Atributo de Visita**.

---

## 9. API REST — Iniciar una Visita

```json
POST /ws/rest/v1/visit
Content-Type: application/json

{
  "patient": "<uuid-del-paciente>",
  "visitType": "<uuid-del-tipo-de-visita>",
  "location": "<uuid-de-la-ubicacion>",
  "startDatetime": "2026-05-31T08:30:00.000+0000",
  "indication": "Consulta de rutina"
}
```

### Tipos de visita (obtener UUIDs disponibles)

```
GET /ws/rest/v1/visittype
```

### Finalizar una visita mediante API

```json
POST /ws/rest/v1/visit/<uuid-de-la-visita>
Content-Type: application/json

{
  "stopDatetime": "2026-05-31T12:00:00.000+0000"
}
```

---

## 10. Solución a problemas comunes

| Problema | Causa probable | Solución |
|---|---|---|
| No aparece el botón "Iniciar Visita" | El usuario ya tiene una visita activa | Verificar en el banner si hay una visita activa |
| No se pueden seleccionar ubicaciones | `restrictByVisitLocationTag: true` y no hay ubicaciones con ese tag | Agregar el tag `Visit Location` a las ubicaciones correctas en la administración |
| El paciente no aparece en Active Visits | La visita fue creada sin completar el formulario | Verificar en el expediente del paciente si la visita está activa |
| Error al asignar a cola de servicio | El servicio de colas no está configurado | Revisar la configuración del módulo `esm-service-queues-app` |

---

## Siguientes pasos

- [03-cola-de-servicio.md](03-cola-de-servicio.md) — Gestionar al paciente en la cola de atención
- [04-triaje-vitales.md](04-triaje-vitales.md) — Registrar signos vitales en el triaje
