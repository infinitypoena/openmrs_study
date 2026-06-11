# Prescripciones de Medicamentos en OpenMRS O3

> **Versión:** OpenMRS Reference Application 3.6.0 (O3)  
> **Módulo:** `esm-patient-medications-app`  
> **Roles requeridos:** Privilegios `Add Orders`, `Get Drug Orders`, `Form Entry`

---

## 1. Drug Order — Modelo de prescripción

En OpenMRS, una **prescripción de medicamento** se representa como un **Drug Order** (`DrugOrder`), que extiende el tipo base `Order`.

### UUID del tipo de orden de medicamentos

| Campo | Valor |
|---|---|
| **Order Type UUID** | `131168f4-15f5-102d-96e4-000c29c2a5d7` |
| **Order Type Name** | Drug Order |

---

## 2. Campos de una prescripción

Una prescripción completa en OpenMRS incluye los siguientes campos:

### Campos obligatorios

| Campo | Descripción | Ejemplo |
|---|---|---|
| **Drug** | El medicamento del catálogo de fármacos | Amoxicilina 500mg cápsula |
| **Dose** | Cantidad de medicamento por toma | `500` |
| **Dose Units** | Unidad de medida de la dosis | `mg`, `ml`, `unidades` |
| **Route** | Vía de administración | `Oral`, `IV`, `IM`, `SC` |
| **Frequency** | Con qué frecuencia se toma | `Cada 8 horas`, `Dos veces al día` |

### Campos recomendados

| Campo | Descripción | Ejemplo |
|---|---|---|
| **Duration** | Cuánto tiempo dura el tratamiento | `7` |
| **Duration Units** | Unidad del tiempo de duración | `Días`, `Semanas`, `Meses` |
| **Quantity** | Cantidad total a dispensar | `21` |
| **Quantity Units** | Unidad de la cantidad dispensada | `Cápsulas`, `Tabletas`, `ml` |
| **Number of Refills** | Reposiciones permitidas | `0`, `1`, `2` |
| **Indication** | Diagnóstico o condición asociada | Sinusitis aguda |
| **Instructions** | Instrucciones adicionales para el paciente | "Tomar con alimentos" |

---

## 3. Catálogo de Medicamentos

Los medicamentos disponibles provienen del catálogo de fármacos (`Drug`) del sistema. Para que un medicamento aparezca al buscar en el formulario de prescripción, debe estar registrado en:

**Administración → Gestión de Medicamentos → Lista de Medicamentos**

O vía API:
```
GET /ws/rest/v1/drug?q=<nombre-del-medicamento>
```

### Estructura de un Drug en OpenMRS

| Campo | Descripción |
|---|---|
| `name` | Nombre del medicamento (ej: "Amoxicilina") |
| `concept` | Concepto del principio activo (CIEL) |
| `dosageForm` | Forma farmacéutica (cápsula, tableta, solución, etc.) |
| `strength` | Concentración (ej: "500mg", "5mg/ml") |
| `combination` | Si es un medicamento combinado |

---

## 4. Vías de Administración

Las vías de administración son conceptos del diccionario. Las más comunes:

| Vía | Abreviatura | UUID CIEL (referencia) |
|---|---|---|
| Oral | PO | `160240AAAAAAAAAAAAAAAAAA` |
| Intravenosa | IV | `160242AAAAAAAAAAAAAAAAAA` |
| Intramuscular | IM | `160243AAAAAAAAAAAAAAAAAA` |
| Subcutánea | SC | `160245AAAAAAAAAAAAAAAAAA` |
| Sublingual | SL | `160244AAAAAAAAAAAAAAAAAA` |
| Tópica | TOP | `160248AAAAAAAAAAAAAAAAAA` |
| Inhalatoria | INH | `160241AAAAAAAAAAAAAAAAAA` |

---

## 5. Frecuencias de Dosificación

Las frecuencias son conceptos configurables. Las más comunes:

| Frecuencia | Descripción | Ejemplo de horario |
|---|---|---|
| Una vez al día | `Once daily (OD)` | 8:00 AM |
| Dos veces al día | `Twice daily (BD)` | 8 AM - 8 PM |
| Tres veces al día | `Three times daily (TDS)` | 8 AM - 2 PM - 8 PM |
| Cada 8 horas | `Every 8 hours (Q8H)` | 8 AM - 4 PM - 12 AM |
| Cada 6 horas | `Every 6 hours (Q6H)` | 6 AM - 12 PM - 6 PM - 12 AM |
| Cada 12 horas | `Every 12 hours (Q12H)` | 8 AM - 8 PM |
| Una vez (dosis única) | `Single dose (STAT)` | — |
| Antes de dormir | `At bedtime (HS)` | 10 PM |

---

## 6. Estados de una prescripción

| Estado | Descripción |
|---|---|
| **Active** (Activo) | La prescripción está vigente y el paciente debe estar tomándola. |
| **Completed** (Completado) | El tratamiento terminó (duración cumplida). |
| **Discontinued** (Discontinuado) | La prescripción fue suspendida manualmente antes de terminar. |
| **Expired** (Vencido) | La prescripción venció sin que el tratamiento fuera completado o discontinuado explícitamente. |

---

## 7. Flujo paso a paso — Prescribir un medicamento

### Prerrequisitos
- El paciente tiene una visita activa y un encuentro clínico en curso.
- El clínico tiene el privilegio `Add Orders` y `Get Drug Orders`.

### Procedimiento

**1. Acceder al expediente del paciente**
1. Abrir el **Patient Chart** del paciente desde la cola de consulta o búsqueda.

**2. Navegar a la sección de medicamentos**
1. Ir a la pestaña **Medications** de la visita actual.
2. En esta pestaña aparecen los medicamentos activos y el historial del paciente.
3. Hacer clic en **"Add Drug Order"** o **"Prescribir medicamento"**.
4. Se abre el workspace de prescripción.

**3. Buscar el medicamento**
1. En el campo de búsqueda, escribir el nombre del medicamento (nombre genérico o comercial).
2. El sistema muestra sugerencias del catálogo de medicamentos.
3. Seleccionar el medicamento deseado.

> ⚠️ **Alergias:** Antes de prescribir, verificar si el paciente tiene alergias al medicamento o a su familia farmacológica (widget de Alergias en el expediente).

**4. Configurar la dosis**
1. Ingresar la **dosis** y seleccionar las **unidades** (mg, ml, etc.).
2. Seleccionar la **vía de administración** (oral, IV, IM, etc.).
3. Seleccionar la **frecuencia** (cada 8h, dos veces al día, etc.).

**5. Configurar la duración**
1. Ingresar el número de **días/semanas/meses** que dura el tratamiento.
2. Seleccionar las **unidades de duración** (Días, Semanas, Meses).

**6. Configurar la dispensación**
1. El sistema puede calcular automáticamente la **cantidad total** a dispensar basándose en dosis × frecuencia × duración.
   - Ejemplo: 500mg / 3 veces al día / 7 días = 21 cápsulas.
2. Verificar o ajustar la cantidad si es necesario.
3. Seleccionar las **unidades de cantidad** (Cápsulas, Tabletas, ml, etc.).
4. Ingresar el número de **reposiciones permitidas** (generalmente 0 para prescripciones cortas).

**7. Asociar a un diagnóstico (opcional)**
1. En el campo **"Indicación"**, seleccionar el diagnóstico de la visita al que corresponde esta prescripción.
2. Esto vincula la prescripción al diagnóstico para trazabilidad clínica.

**8. Agregar instrucciones para el paciente (opcional)**
1. En el campo **"Instrucciones"**, escribir indicaciones especiales.
   - Ejemplos: "Tomar con alimentos", "No consumir alcohol durante el tratamiento", "Refrigerar después de abrir".

**9. Guardar la prescripción**
1. Revisar todos los campos.
2. Hacer clic en **"Guardar"** o **"Prescribir"**.
3. La prescripción queda registrada en el encuentro activo.
4. Aparece en la pestaña **Medications** de la visita actual y en los medicamentos activos del paciente.

---

## 8. Gestión de prescripciones existentes

### Ver medicamentos activos y pasados

En la pestaña **Medications** del expediente:
- **Medicamentos activos:** Prescripciones vigentes del paciente (de esta y otras visitas).
- **Medicamentos pasados:** Historial completo de prescripciones.

### Discontinuar una prescripción

Si un medicamento debe suspenderse antes de que termine el tratamiento:
1. En la lista de medicamentos activos, buscar la prescripción.
2. Hacer clic en el botón **"Discontinue"** o equivalente.
3. Ingresar el motivo de la discontinuación (obligatorio).
4. Confirmar.
5. El estado cambia a **Discontinued**.

> ⚠️ No se puede eliminar físicamente una prescripción que ya fue dispensada o que tiene historial. Solo se puede discontinuar.

### Modificar una prescripción activa

Para modificar dosis, frecuencia u otros parámetros:
1. Discontinuar la prescripción actual (ver paso anterior).
2. Crear una nueva prescripción con los parámetros corregidos.
3. La nueva prescripción queda como **Active**, la anterior como **Discontinued**.

---

## 9. API REST — Crear una Drug Order

```json
POST /ws/rest/v1/order
Content-Type: application/json

{
  "type": "drugorder",
  "action": "NEW",
  "patient": "<uuid-del-paciente>",
  "encounter": "<uuid-del-encuentro>",
  "orderer": "<uuid-del-proveedor>",
  "careSetting": "<uuid-del-care-setting-outpatient>",
  "drug": "<uuid-del-medicamento>",
  "dose": 500,
  "doseUnits": "<uuid-concepto-mg>",
  "route": "<uuid-concepto-via-oral>",
  "frequency": "<uuid-concepto-tres-veces-dia>",
  "duration": 7,
  "durationUnits": "<uuid-concepto-dias>",
  "quantity": 21,
  "quantityUnits": "<uuid-concepto-capsulas>",
  "numRefills": 0,
  "dosingInstructions": "Tomar con alimentos",
  "concept": "<uuid-del-concepto-del-principio-activo>"
}
```

### Discontinuar una Drug Order (API)

```json
POST /ws/rest/v1/order
Content-Type: application/json

{
  "type": "drugorder",
  "action": "DISCONTINUE",
  "patient": "<uuid-del-paciente>",
  "encounter": "<uuid-del-encuentro>",
  "orderer": "<uuid-del-proveedor>",
  "careSetting": "<uuid-del-care-setting>",
  "previousOrder": "<uuid-de-la-orden-a-discontinuar>",
  "concept": "<uuid-del-concepto-del-principio-activo>",
  "drug": "<uuid-del-medicamento>"
}
```

---

## 10. Solución a problemas comunes

| Problema | Causa probable | Solución |
|---|---|---|
| El medicamento buscado no aparece | No está registrado en el catálogo de drugs | Agregar el medicamento: **Administración → Gestión de Medicamentos** |
| La cantidad calculada no es correcta | Unidades de frecuencia o duración incorrectas | Verificar que las frecuencias estén configuradas con la dosis por día correcta |
| No se puede prescribir sin encuentro activo | No hay encuentro clínico abierto | Crear un encuentro clínico antes de prescribir |
| Error de alerta de alergia | El paciente tiene registrada una alergia al medicamento | Revisar las alergias en el expediente, confirmar con el paciente, y si procede, seleccionar un medicamento alternativo |
| La prescripción no aparece en farmacia | No hay integración con el sistema de dispensación | Verificar la configuración de integración con el módulo de farmacia |

---

## Siguientes pasos

- [08-alta-fin-visita.md](08-alta-fin-visita.md) — Finalizar la visita del paciente
