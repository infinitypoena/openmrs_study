# Órdenes de Laboratorio y Radiología en OpenMRS O3

> **Versión:** OpenMRS Reference Application 3.6.0 (O3)  
> **Módulo:** `esm-patient-chart-app` (órdenes integradas)  
> **Roles requeridos:** Privilegios `Add Orders`, `Get Encounters`, `Form Entry`

---

## 1. Sistema de Órdenes en OpenMRS

OpenMRS usa el modelo de **Órdenes** (`Orders`) para gestionar cualquier indicación clínica que requiere ser procesada por otro servicio. Las órdenes se crean dentro de un encuentro activo.

### Tipos de órdenes disponibles

| Tipo | Clase Java | Descripción |
|---|---|---|
| **Test Order** | `org.openmrs.TestOrder` | Pruebas de laboratorio, radiología u otros estudios diagnósticos |
| **Drug Order** | `org.openmrs.DrugOrder` | Prescripciones de medicamentos |
| Referral Order | (extensible) | Referencia a otro servicio o especialista |

> Las órdenes de medicamentos se cubren en la guía [07-prescripciones.md](07-prescripciones.md).

---

## 2. TestOrder — Orden de Prueba Diagnóstica

Una **Test Order** es una indicación clínica para que el laboratorio u otro servicio diagnóstico realice una o más pruebas específicas al paciente.

### Campos de una Test Order

| Campo | Descripción | Obligatorio |
|---|---|---|
| **Concepto de la prueba** | El tipo de prueba/estudio ordenado (ej: Hemograma completo, Glucosa en ayunas) | ✅ |
| **Prioridad** | Urgencia de la prueba (Routine / Urgent / STAT) | ✅ |
| **Fecha de la orden** | Se toma automáticamente de la fecha del encuentro | ✅ |
| **Tipo de muestra** | (si aplica) Sangre venosa, orina, etc. | ❌ |
| **Instrucciones especiales** | Instrucciones para el laboratorio (ej: "muestra en ayunas") | ❌ |
| **Número de repeticiones** | Cuántas veces se realiza la prueba | ❌ |

### Prioridades de órdenes

| Prioridad | Descripción | Tiempo de respuesta típico |
|---|---|---|
| **Routine** (Rutina) | Prueba de rutina no urgente | Horas o día hábil |
| **Urgent** (Urgente) | Requiere resultado lo antes posible | 1-2 horas |
| **STAT** | Emergencia, resultado inmediato | Minutos |

---

## 3. Catálogo de Pruebas de Laboratorio

Las pruebas disponibles se obtienen del **diccionario de conceptos** de OpenMRS. Deben estar configuradas como conceptos con clase `Test`.

### Pruebas comunes (ejemplos con conceptos CIEL)

| Prueba | UUID CIEL (referencia) |
|---|---|
| Hemograma completo (CBC) | `1021AAAAAAAAAAAAAAAAAAAA` |
| Glucosa en sangre | `887AAAAAAAAAAAAAAAAAAAA` |
| Creatinina sérica | `790AAAAAAAAAAAAAAAAAAAA` |
| ALT (TGP) | `654AAAAAAAAAAAAAAAAAAAA` |
| Hemoglobina | `21AAAAAAAAAAAAAAAAAAAAAAA` |
| Prueba rápida de VIH | `1040AAAAAAAAAAAAAAAAAAAA` |
| Baciloscopia (BK) | `307AAAAAAAAAAAAAAAAAAAA` |
| Uroanálisis (EGO) | `856AAAAAAAAAAAAAAAAAAAA` |

> Los UUIDs exactos dependen de la versión del diccionario CIEL instalado. Buscar en **Administración → Diccionario de Conceptos** o vía `GET /ws/rest/v1/concept?class=Test&q=<nombre-de-la-prueba>`.

---

## 4. Flujo paso a paso — Ordenar prueba de laboratorio

### Prerrequisitos
- El paciente tiene una visita activa y un encuentro clínico abierto (o se creará uno al guardar la orden).
- El clínico tiene el privilegio `Add Orders`.

### Procedimiento

**1. Acceder al expediente del paciente**
1. Abrir el expediente del paciente desde la cola de consulta o busqueda.

**2. Navegar a la sección de órdenes**
1. Opción A: Ir a la pestaña **Tests** de la visita actual → hacer clic en **"Add"** u **"Order Test"**.
2. Opción B: En el workspace de la consulta clínica, seleccionar la pestaña **Orders** o el botón de **"Add Orders"**.
3. Se abre el panel de órdenes de laboratorio.

**3. Buscar la prueba a ordenar**
1. En el campo de búsqueda, escribir el nombre de la prueba (ej: "glucosa", "hemograma", "creatinina").
2. El sistema muestra sugerencias del catálogo de pruebas disponibles.
3. Hacer clic en la prueba deseada.

**4. Configurar la orden**
1. **Prioridad:** Seleccionar `Routine`, `Urgent` o `STAT` según la urgencia clínica.
2. **Instrucciones especiales:** (Opcional) Agregar indicaciones para el laboratorio.
3. Si la prueba es en ayunas u requiere preparación especial, indicarlo aquí.

**5. Guardar la orden**
1. Hacer clic en **"Order"** o **"Guardar Orden"**.
2. La orden queda registrada en la pestaña **Tests** de la visita actual.
3. Si no hay un encuentro de consulta abierto, el sistema puede crear automáticamente un encuentro de tipo "Visita Clínica" para contener la orden.

**6. Verificar la orden**
1. Ir a la pestaña **Tests** de la visita actual para verificar que la orden aparece listada.
2. El estado inicial de la orden es **Ordered** (Ordenada).

---

## 5. Ciclo de vida de una Test Order

```
Ordered (Ordenada)
      │
      ▼
In Progress (En Proceso)  ◄── El laboratorio procesa la muestra
      │
      ▼
Completed (Completada)  ◄── Resultado cargado al sistema
      │
   (opcional)
      ▼
Discontinued (Discontinuada)  ◄── Cancelada antes de procesarse
```

---

## 6. Visualización de resultados de laboratorio

Los resultados se cargan al sistema por el personal del laboratorio (manualmente o por integración con equipos).

### Dónde ver los resultados

1. **Widget de Resultados de Laboratorio:** En el expediente del paciente (columna lateral). Muestra los resultados más recientes con sus rangos normales de referencia.
2. **Pestaña Tests de la visita:** Muestra las órdenes de la visita actual con su estado (pendiente/completado) y el resultado si ya está disponible.
3. **Gráfica de resultados:** El widget `obs-by-encounter` permite ver la evolución de un valor de laboratorio a lo largo del tiempo (ej: glucosa en múltiples visitas).

### Rangos de referencia

Los rangos normales se configuran en el concepto de cada prueba en el diccionario de conceptos:
- `hiAbsolute` / `lowAbsolute`: Valores extremos (fuera = alerta crítica)
- `hiNormal` / `lowNormal`: Rango de referencia normal
- `hiCritical` / `lowCritical`: Rango crítico que requiere atención inmediata

---

## 7. Órdenes de Radiología

Las órdenes de radiología en O3 funcionan de forma similar a las de laboratorio, pero su gestión de resultados (imágenes DICOM) generalmente requiere integración con sistemas externos.

### Opciones de implementación

| Opción | Descripción | Complejidad |
|---|---|---|
| **Integración con PACS** | O3 envía la orden y el PACS gestiona las imágenes | Alta |
| **bahmni-patient-documents** | Módulo para adjuntar imágenes/PDFs a la historia clínica | Media |
| **Ingreso manual de informe** | El médico ingresa el texto del informe radiológico como observación | Baja |

### Flujo básico de orden de radiología

1. En el expediente del paciente → pestaña **Tests** → **"Order Test"**.
2. Buscar el tipo de estudio de radiología (ej: "Rx de tórax", "Ecografía abdominal").
3. Seleccionar prioridad y agregar indicaciones clínicas.
4. Guardar la orden.
5. El sistema de radiología recibe la solicitud (si está integrado) o el personal imprime la orden para el paciente.

---

## 8. API REST — Crear una Test Order

```json
POST /ws/rest/v1/order
Content-Type: application/json

{
  "type": "testorder",
  "action": "NEW",
  "patient": "<uuid-del-paciente>",
  "encounter": "<uuid-del-encuentro>",
  "orderer": "<uuid-del-proveedor>",
  "concept": "<uuid-del-concepto-de-la-prueba>",
  "careSetting": "<uuid-del-care-setting-outpatient>",
  "urgency": "ROUTINE",
  "instructions": "Muestra en ayunas de 8 horas"
}
```

### Obtener el UUID del careSetting para ambulatorio

```
GET /ws/rest/v1/caresetting?careSettingType=OUTPATIENT
```

### Obtener órdenes activas de un paciente

```
GET /ws/rest/v1/order?patient=<uuid-del-paciente>&status=active&type=testorder
```

---

## 9. Solución a problemas comunes

| Problema | Causa probable | Solución |
|---|---|---|
| La prueba buscada no aparece | El concepto no está en el diccionario o no tiene clase `Test` | Agregar el concepto al diccionario con la clase correcta |
| La orden se guarda pero no aparece en el laboratorio | No hay integración configurada | Verificar la configuración de integración con el LIS/PACS o la impresión manual de órdenes |
| No se puede ordenar sin encuentro activo | `requireActiveVisitForEncounterTile: true` | Asegurarse de que haya un encuentro activo antes de intentar crear órdenes |
| Los resultados no aparecen en el expediente | Los resultados no fueron ingresados al sistema | El personal del laboratorio debe cargar los resultados manualmente o verificar la integración |
| Error "You are not allowed to make orders" | Falta el privilegio `Add Orders` | Agregar el privilegio al rol del usuario |

---

## Siguientes pasos

- [07-prescripciones.md](07-prescripciones.md) — Prescribir medicamentos al paciente
- [08-alta-fin-visita.md](08-alta-fin-visita.md) — Finalizar la visita
