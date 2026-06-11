# Alta y Fin de Visita en OpenMRS O3

> **Versión:** OpenMRS Reference Application 3.6.0 (O3)  
> **Módulo:** `esm-patient-chart-app` / `esm-ward-app`  
> **Roles requeridos:** Privilegios `Edit Visits`, `Add Encounters` (para nota de alta)

---

## 1. ¿Qué significa "dar de alta" en OpenMRS O3?

En OpenMRS O3, el proceso de **alta del paciente** varía según el tipo de atención:

| Tipo de atención | Proceso de alta |
|---|---|
| **Consulta externa / Ambulatoria** | **Finalizar la Visita** (`End Visit`) — cierra el contenedor de la visita |
| **Hospitalización** | **Alta Hospitalaria** — proceso más completo con nota de alta, liberación de cama y cierre de visita |

En ambos casos, el objetivo es registrar que el episodio de atención ha concluido y que el paciente ha salido de la institución.

---

## 2. Finalizar una Visita Ambulatoria (End Visit)

### Descripción

Finalizar una visita cierra el contenedor de la visita estableciendo un `stopDatetime`. Después de cerrada:
- La visita queda en estado **terminada** (no activa).
- El paciente desaparece de la tabla de **Visitas Activas**.
- Ya no se pueden crear nuevos encuentros dentro de esa visita.
- Todo el historial de la visita queda accesible de forma permanente en el expediente del paciente.

### Flujo paso a paso

**1. Verificar que la consulta está completa**

Antes de finalizar la visita, confirmar que se han completado todas las actividades:
- ✅ Nota clínica guardada
- ✅ Diagnósticos registrados
- ✅ Órdenes de laboratorio creadas (si aplica)
- ✅ Prescripciones creadas (si aplica)
- ✅ Instrucciones de alta comunicadas al paciente

**2. Acceder al expediente del paciente**
1. Abrir el **Patient Chart** del paciente.

**3. Finalizar la visita**
1. En el **banner del paciente** (parte superior del expediente), buscar el botón **"Finalizar Visita"** o **"End Visit"**.
2. Hacer clic en el botón.
3. Se abre un **modal de confirmación**.

**4. Confirmar la acción**
1. Leer la advertencia: "¿Está seguro de que desea finalizar esta visita? Ya no se podrán agregar encuentros."
2. Hacer clic en **"Finalizar Visita"** / **"Confirmar"**.
3. El sistema establece el `stopDatetime` en la visita.
4. El paciente desaparece de **Visitas Activas**.
5. La visita queda accesible en el historial del expediente.

> ⚠️ La finalización de visita es **irreversible** desde la interfaz estándar. Si se necesita reabrir una visita accidentalmente cerrada, se requiere el privilegio `Edit Visits` y hacerlo desde el legacy admin.

---

## 3. Nota de Alta (Discharge Note)

En muchas instituciones es requisito documentar un **resumen de alta** o nota de egreso antes de cerrar la visita.

### Crear una nota de alta

1. En el expediente del paciente, con la visita aún activa, abrir el workspace de **Notas**.
2. Seleccionar el formulario de **"Nota de Alta"** (si está configurado) o crear una nota clínica de texto libre.
3. Documentar:
   - **Diagnóstico de egreso** (diagnóstico principal con el que se da de alta).
   - **Estado del paciente al egreso** (mejorado, sin cambios, complicado).
   - **Plan de seguimiento** (próxima cita, medicamentos a continuar, instrucciones).
   - **Condición de alta** (condición física del paciente al salir).
4. Guardar la nota.
5. Posteriormente, finalizar la visita.

---

## 4. Instrucciones de alta para el paciente

Antes de cerrar la visita, el personal puede imprimir o entregar instrucciones de alta:

- Diagnóstico(s) de la visita.
- Medicamentos prescritos (nombre, dosis, frecuencia, duración).
- Instrucciones específicas de tratamiento.
- Cuándo regresar o cuándo ir a urgencias.
- Próxima cita (si se programó).

> En O3, la impresión de documentos del paciente puede habilitarse con extensiones adicionales o módulos de reportes configurados con la distribución.

---

## 5. Alta Hospitalaria — Módulo esm-ward-app

Para pacientes hospitalizados, el proceso de alta involucra el módulo de **Ward Management** (`esm-ward-app`), que gestiona la ocupación de camas.

### Componentes del Ward Management

| Componente | Descripción |
|---|---|
| **Bed Management** | Asignación y liberación de camas en las salas del hospital |
| **Active Inpatients** | Lista de pacientes hospitalizados actualmente |
| **Admission** | Proceso de ingreso (asignación de cama, tipo de admisión) |
| **Transfer** | Traslado de paciente entre salas o camas |
| **Discharge** | Alta hospitalaria formal |

### Flujo de Alta Hospitalaria

**1. Documentar el resumen de alta**
1. Acceder al expediente del paciente hospitalizado.
2. Crear el **Encuentro de Alta** (`Discharge Encounter`).
3. Completar la **nota de alta hospitalaria**:
   - Diagnóstico de egreso
   - Resumen de la evolución durante la hospitalización
   - Procedimientos realizados
   - Medicamentos al alta
   - Plan de seguimiento ambulatorio
4. Guardar el encuentro de alta.

**2. Liberar la cama**
1. En el módulo **Ward Management**, acceder a la vista de la sala del paciente.
2. Seleccionar la cama del paciente.
3. Hacer clic en **"Discharge"** o **"Alta"**.
4. Confirmar la acción.
5. La cama queda disponible para otro paciente.

**3. Finalizar la visita**
1. Una vez liberada la cama y documentada la nota de alta, proceder a **Finalizar la Visita** desde el expediente del paciente (igual que en consulta ambulatoria).
2. El `stopDatetime` de la visita queda registrado.

---

## 6. Impacto en el sistema tras finalizar la visita

| Aspecto | ¿Qué ocurre? |
|---|---|
| **Tabla de Visitas Activas** | El paciente desaparece |
| **Cola de Servicio** | La entrada en la cola se resuelve automáticamente |
| **Expediente del paciente** | La visita queda en el historial, accesible en modo lectura |
| **Medicamentos activos** | Las prescripciones activas siguen vigentes (no se discontinúan automáticamente) |
| **Órdenes pendientes** | Las órdenes pendientes sin resultado quedan en estado `Ordered` en el historial |
| **Creación de nuevos encuentros** | No es posible sin iniciar una nueva visita |

---

## 7. API REST — Finalizar una Visita

```json
POST /ws/rest/v1/visit/<uuid-de-la-visita>
Content-Type: application/json

{
  "stopDatetime": "2026-05-31T16:30:00.000+0000"
}
```

### Verificar el estado de la visita

```
GET /ws/rest/v1/visit/<uuid-de-la-visita>?v=default
```

Si el campo `stopDatetime` tiene un valor, la visita está finalizada.

### Obtener visitas activas de un paciente

```
GET /ws/rest/v1/visit?patient=<uuid-del-paciente>&includeInactive=false&v=default
```

---

## 8. Consideraciones de trazabilidad histórica

La trazabilidad de datos en OpenMRS está diseñada para ser **inmutable**:

- Los encuentros, observaciones y órdenes **nunca se eliminan físicamente** en un uso correcto del sistema.
- Los datos solo se marcan como `voided` (anulados) o `retired` (retirados) con un motivo registrado.
- El historial completo de cualquier visita, incluyendo correcciones y anulaciones, está disponible para auditoría.
- Los proveedores vinculados a encuentros y órdenes **no pueden eliminarse** — solo retirarse.
- Esta trazabilidad es esencial para el cumplimiento normativo de registros clínicos.

### Anular un encuentro (si se creó por error)

```json
DELETE /ws/rest/v1/encounter/<uuid-del-encuentro>?reason=Creado+por+error+de+seleccion
```

> Este DELETE es un **void lógico** (no eliminación física). El encuentro quedará marcado como `voided: true` y no aparecerá en la interfaz, pero sus datos persisten en la base de datos.

---

## 9. Reabrir una visita finalizada accidentalmente

Si una visita fue cerrada prematuramente:

**Vía Legacy Admin:**
1. Ir a `/openmrs/admin`.
2. Buscar la visita del paciente.
3. Editar la visita y eliminar el `stopDatetime` (dejarlo en blanco).
4. Guardar.
5. La visita vuelve a estar activa.

**Vía API REST:**
```json
POST /ws/rest/v1/visit/<uuid-de-la-visita>
Content-Type: application/json

{
  "stopDatetime": null
}
```

> Se requiere el privilegio `Edit Visits` para esta operación.

---

## 10. Solución a problemas comunes

| Problema | Causa probable | Solución |
|---|---|---|
| El botón "Finalizar Visita" no aparece | No hay visita activa o el usuario no tiene el privilegio | Verificar que hay visita activa y que el rol incluye `Edit Visits` |
| La visita se cerró antes de completar todo | Error del operador | Reabrir la visita (ver sección 9) |
| El paciente sigue en la cola después de cerrar la visita | La entrada en la cola no se cerró automáticamente | Eliminar manualmente la entrada de la cola en el módulo de colas |
| No se puede crear una nueva visita el mismo día | La visita anterior del mismo día sigue activa | Finalizar la visita anterior primero |
| La cama no aparece como disponible después del alta | El proceso de alta del ward no se completó | Liberar la cama manualmente desde el módulo Ward Management |

---

## Flujo completo del paciente — Resumen

```
[Registro del Paciente]
         │
         ▼
[Inicio de Visita]  ◄── Check-in desde cita (opcional)
         │
         ▼
[Cola de Servicio]  ──── Estado: Waiting ──── Prioridad asignada
         │
         ▼  (triaje lo llama)
[Triaje / Vitales]  ──── Estado: In Service
         │
         ▼  (se mueve a cola de consulta)
[Cola: Consulta]  ──── Estado: Waiting
         │
         ▼  (médico lo llama)
[Consulta Clínica]  ──── Diagnósticos, notas SOAP
         │
    ┌────┴────┐
    ▼         ▼
[Órdenes]  [Prescripciones]
    │         │
    └────┬────┘
         │
         ▼
[Nota de Alta]  (opcional)
         │
         ▼
[Fin de Visita / Alta]
```

---

## Referencias cruzadas

| Paso del flujo | Guía |
|---|---|
| Registro del paciente | [01-registro-paciente.md](01-registro-paciente.md) |
| Inicio de visita | [02-inicio-visita.md](02-inicio-visita.md) |
| Cola de servicio | [03-cola-de-servicio.md](03-cola-de-servicio.md) |
| Triaje y vitales | [04-triaje-vitales.md](04-triaje-vitales.md) |
| Consulta clínica | [05-consulta-clinica.md](05-consulta-clinica.md) |
| Órdenes de laboratorio | [06-ordenes-laboratorio.md](06-ordenes-laboratorio.md) |
| Prescripciones | [07-prescripciones.md](07-prescripciones.md) |
| **Alta y fin de visita** | **Esta guía** |
