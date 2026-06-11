# Cola de Servicio en OpenMRS O3

> **Versión:** OpenMRS Reference Application 3.6.0 (O3)  
> **Módulo:** `esm-service-queues-app`  
> **Roles requeridos:** Acceso a visitas y colas según configuración institucional

---

## 1. ¿Qué es la Cola de Servicio?

El módulo de **Colas de Servicio** (`Service Queues`) permite rastrear el progreso de cada paciente a través de las distintas fases de atención en la institución. Es el equivalente digital del sistema de turnos y llamado de pacientes.

Funciona como un **tablero de control del flujo de pacientes**: desde que llegan y se registran, pasando por triaje, hasta que terminan su consulta médica.

```
Paciente llega
      │
      ▼
Cola: Triaje ────── estado: Waiting
      │
      ▼ (personal de triaje lo llama)
Cola: Triaje ────── estado: In Service
      │
      ▼ (triaje completo, pasa a siguiente cola)
Cola: Consulta Médica ── estado: Waiting
      │
      ▼ (médico lo llama)
Cola: Consulta Médica ── estado: In Service
      │
      ▼ (consulta finalizada)
Fin de Visita
```

---

## 2. Métricas del panel de colas

El panel principal del módulo muestra:

| Métrica | Descripción |
|---|---|
| **Visitas activas** | Total de pacientes con visita en curso en este momento |
| **Esperando por servicio** | Pacientes en estado `Waiting` en alguna cola |
| **Tiempo promedio de espera** | Tiempo promedio entre que un paciente entra a una cola y es atendido |

---

## 3. Prioridades de atención

Cada paciente en la cola tiene asignada una **prioridad** que indica la urgencia de su atención. Las prioridades son configurables mediante conceptos en el diccionario.

| Prioridad | Color visual | UUID del Concepto |
|---|---|---|
| **Not Urgent** (No urgente) | 🟢 Verde | `f4620bfa-3f64-4b5a-b38c-8a817e16b0c3` (referencia) |
| **Urgent** (Urgente) | 🟠 Naranja | `dc3492ef-b5ed-4f9e-9b21-1fd46a1ad0cb` (referencia) |
| **Emergency** (Emergencia) | 🔴 Rojo | `04f6f7e0-b932-4e53-b08d-42b6be804cf8` (referencia) |

> Los UUIDs exactos dependen de la instalación y el diccionario de conceptos cargado. Verificar en **Administración → Diccionario de Conceptos** buscando los conceptos de prioridad de cola.

---

## 4. Estados del paciente en la cola

| Estado | UUID del Concepto | Descripción |
|---|---|---|
| **Waiting** (Esperando) | `51ae5e4d-b72b-4912-bf31-a17efb690aeb` (referencia) | Estado inicial. El paciente está esperando ser llamado. |
| **In Service** (En Atención) | `ca7494ae-437f-4fd0-8aae-b88b9a2d1384` (referencia) | El personal ha llamado al paciente y está siendo atendido. |

---

## 5. Tabla de Visitas Activas

La tabla de visitas activas es el componente central del módulo. Para cada paciente muestra:

| Columna | Descripción |
|---|---|
| Nombre del paciente | Nombre completo enlazado al expediente |
| Identificador | OpenMRS ID u otro identificador principal |
| Tipo de visita | Ambulatoria, Urgencias, etc. |
| Prioridad | Indicador visual de urgencia |
| Estado | Waiting / In Service |
| Cola asignada | Servicio donde está el paciente actualmente |
| Tiempo de espera | Tiempo transcurrido desde que entró a la cola actual |
| Acciones | Botones de acción (ver sección 6) |

---

## 6. Acciones disponibles desde la cola

| Acción | Ícono / Botón | Descripción |
|---|---|---|
| **Llamar** (`call`) | Ícono de campana | Marca al paciente como **In Service**. Indica que el personal está atendiendo al paciente. |
| **Mover** (`move`) | Ícono de flecha | Mueve al paciente a otra cola (ej: de Triaje a Consulta Médica). |
| **Editar** (`edit`) | Ícono de lápiz | Editar la entrada en la cola (prioridad, notas). |
| **Eliminar** (`remove`) | Ícono de papelera | Eliminar al paciente de la cola (si llegó por error o ya no espera). |
| **Deshacer** (`undo`) | Ícono de retroceso | Revertir la última acción sobre el paciente. |

---

## 7. Flujo del paciente a través de la cola

### 7.1 Ingreso automático a la cola (al iniciar la visita)

Si el formulario de **Inicio de Visita** tiene habilitado `showServiceQueueFields: true`:
1. Al iniciar la visita, el sistema muestra campos adicionales para asignar una cola.
2. El personal selecciona el servicio (ej: "Triaje") y la prioridad (ej: "No Urgente").
3. Al confirmar la visita, el paciente entra automáticamente a la cola con estado **Waiting**.

### 7.2 Ingreso manual a la cola

Si el paciente ya tiene visita activa pero no está en ninguna cola:
1. En la tabla de visitas activas, buscar al paciente.
2. Usar el botón de **Agregar a cola** o **Mover** para asignarlo a un servicio.

### 7.3 Llamar al paciente (triaje)

**Personal de triaje:**
1. Ver la lista de pacientes en la cola **Triaje** con estado **Waiting**.
2. Seleccionar al paciente siguiente (por prioridad y tiempo de espera).
3. Hacer clic en el ícono de **campana** (llamar).
4. El estado cambia a **In Service**.
5. Registrar los vitales del paciente (ver [04-triaje-vitales.md](04-triaje-vitales.md)).

### 7.4 Transicionar al paciente (de triaje a consulta)

Una vez completado el triaje:
1. Hacer clic en el botón **Mover** o **Transicionar**.
2. Seleccionar la cola de destino (ej: "Consulta Médica General").
3. Mantener o cambiar la prioridad según la evaluación del triaje.
4. Confirmar.
5. El paciente desaparece de la cola de Triaje y aparece en la cola de Consulta Médica con estado **Waiting**.

### 7.5 Llamar al paciente (consulta médica)

**Personal médico:**
1. Ver la lista de pacientes en la cola **Consulta Médica** con estado **Waiting**.
2. Hacer clic en el ícono de **campana** para llamar al paciente.
3. El estado cambia a **In Service**.
4. Acceder al expediente del paciente para la consulta clínica.

---

## 8. Pantalla de sala de espera (Queue Screen)

El módulo incluye una pantalla de visualización pública para sala de espera:

1. En el panel de colas, hacer clic en **"Queue Screen"** o equivalente.
2. Se abre una vista de pantalla completa apta para monitores en la sala de espera.
3. Muestra los nombres o números de los pacientes que están siendo llamados.

---

## 9. Configurar servicios y salas

### Agregar un nuevo servicio

1. En el panel de colas, ir a **"Configuración de servicios"** o hacer clic en **"Add new service"**.
2. Completar:
   - **Nombre del servicio:** (ej: "Triaje", "Consulta Médica General", "Farmacia")
   - **Descripción:** Descripción del servicio
   - **Tipo de atención:** Outpatient, Inpatient, etc.
   - **Ubicación:** Vincular al servicio con una ubicación del sistema

### Agregar salas a un servicio

1. Seleccionar el servicio al que se agregarán salas.
2. Hacer clic en **"Add new room"**.
3. Ingresar el nombre de la sala (ej: "Consultorio 1", "Sala de Triaje A").
4. Guardar.

> Las salas permiten un rastreo más granular dentro de un mismo servicio.

---

## 10. API REST — Gestión de colas

### Obtener entradas activas de una cola

```
GET /ws/rest/v1/queue-entry?queue=<uuid-del-servicio>&status=waiting&v=full
```

### Crear una entrada en la cola manualmente

```json
POST /ws/rest/v1/queue-entry
Content-Type: application/json

{
  "visit": "<uuid-de-la-visita>",
  "queue": "<uuid-del-servicio>",
  "status": {
    "uuid": "51ae5e4d-b72b-4912-bf31-a17efb690aeb"
  },
  "priority": {
    "uuid": "f4620bfa-3f64-4b5a-b38c-8a817e16b0c3"
  },
  "startedAt": "2026-05-31T08:30:00.000+0000"
}
```

### Actualizar el estado de una entrada en la cola

```json
POST /ws/rest/v1/queue-entry/<uuid-de-la-entrada>
Content-Type: application/json

{
  "status": {
    "uuid": "ca7494ae-437f-4fd0-8aae-b88b9a2d1384"
  }
}
```

---

## 11. Solución a problemas comunes

| Problema | Causa probable | Solución |
|---|---|---|
| El paciente no aparece en ninguna cola | La visita se inició sin seleccionar cola | Agregar manualmente al paciente a la cola correspondiente |
| No se puede mover al paciente de cola | Estado In Service activo en la cola actual | Completar la atención actual o cambiar estado antes de mover |
| La pantalla de sala de espera no funciona | Módulo no configurado correctamente | Verificar la configuración del módulo de colas en el archivo de configuración |
| No aparecen los servicios para seleccionar | No se han creado servicios en el módulo | Crear los servicios desde la configuración del módulo de colas |

---

## Siguientes pasos

- [04-triaje-vitales.md](04-triaje-vitales.md) — Registrar vitales cuando el paciente es llamado desde la cola de triaje
- [05-consulta-clinica.md](05-consulta-clinica.md) — Consulta clínica cuando el médico atiende al paciente
