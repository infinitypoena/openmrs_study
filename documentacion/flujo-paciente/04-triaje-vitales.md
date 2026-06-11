# Triaje y Registro de Vitales en OpenMRS O3

> **Versión:** OpenMRS Reference Application 3.6.0 (O3)  
> **Módulo:** `esm-patient-vitals-app`  
> **Roles requeridos:** Privilegios `Add Encounters`, `Add Observations`, `Form Entry`

---

## 1. Descripción general

El triaje en OpenMRS O3 se implementa a través del **formulario de Vitales y Biométricos**. Permite al personal de enfermería o triaje registrar los signos vitales y medidas antropométricas del paciente al inicio de la atención.

Cada registro de vitales crea un **Encuentro** (`Encounter`) de tipo **Vitales**, asociado a la visita activa del paciente.

> ⚠️ **Prerequisito:** El paciente debe tener una visita activa. Ver [02-inicio-visita.md](02-inicio-visita.md).

---

## 2. Signos Vitales capturados

OpenMRS usa los conceptos CIEL estándar para los signos vitales. Los UUIDs son de la forma `XXXXAAAA...` donde los ceros representan el sufijo estándar CIEL.

| Signo Vital | Concepto CIEL | Unidad | Rango normal orientativo |
|---|---|---|---|
| **Presión Arterial Sistólica** | `5085AAAAAAAAAAAAAAAAAAAA` | mmHg | 90 – 140 |
| **Presión Arterial Diastólica** | `5086AAAAAAAAAAAAAAAAAAAA` | mmHg | 60 – 90 |
| **Pulso / Frecuencia Cardíaca** | `5087AAAAAAAAAAAAAAAAAAAA` | lpm | 60 – 100 |
| **Temperatura** | `5088AAAAAAAAAAAAAAAAAAAA` | °C | 36.1 – 37.2 |
| **Saturación de Oxígeno (SpO₂)** | `5092AAAAAAAAAAAAAAAAAAAA` | % | > 95 |
| **Frecuencia Respiratoria** | `5242AAAAAAAAAAAAAAAAAAAA` | rpm | 12 – 20 |

---

## 3. Biométricos capturados

| Biométrico | Concepto CIEL | Unidad | Notas |
|---|---|---|---|
| **Peso** | `5089AAAAAAAAAAAAAAAAAAAA` | kg | — |
| **Talla / Altura** | `5090AAAAAAAAAAAAAAAAAAAA` | cm | — |
| **IMC / BMI** | (calculado) | kg/m² | Calculado automáticamente a partir de peso y talla |
| **MUAC** (Circunferencia del brazo medio) | `1343AAAAAAAAAAAAAAAAAAAA` | cm | Con código de colores según clasificación nutricional (opcional) |

> El **IMC** no se ingresa manualmente — el sistema lo calcula y muestra en tiempo real al ingresar peso y talla.

---

## 4. Tipo de Encuentro para Vitales

Cuando se guarda el formulario de vitales, se crea un Encuentro de tipo:

| Campo | Valor |
|---|---|
| **Encounter Type UUID** | `67a71486-1a54-468f-ac3e-7091a9a79584` |
| **Form UUID** | `a000cb34-9ec1-4344-a1c8-f692232f6edd` |

---

## 5. Umbrales y alertas visuales

El sistema puede configurar rangos normales para cada signo vital. Los valores fuera de rango se marcan visualmente:

- 🟡 **Amarillo / Advertencia:** El valor está fuera del rango normal pero dentro de un rango de precaución.
- 🔴 **Rojo / Crítico:** El valor está significativamente fuera de rango y puede requerir atención inmediata.

### Vitalidades desactualizadas

Si los vitales tienen más horas de antigüedad que el umbral configurado, se marcan como desactualizados:

```json
{
  "@openmrs/esm-patient-vitals-app": {
    "vitalsOverdueThresholdHours": 12
  }
}
```

Por defecto, vitales con más de **12 horas** de antigüedad se consideran desactualizados.

---

## 6. Formulario personalizado de triaje (Form Engine)

Para implementaciones que requieren una evaluación de triaje más detallada (ej: triaje de Manchester, triaje ESI), se puede reemplazar el formulario nativo con uno creado usando el **Form Engine** de OpenMRS O3:

```json
{
  "@openmrs/esm-patient-vitals-app": {
    "vitals": {
      "useFormEngine": true,
      "formName": "Evaluación de Triaje",
      "formUuid": "<uuid-del-formulario-de-triaje>"
    },
    "biometrics": {
      "useFormEngine": true,
      "formName": "Medidas Antropométricas",
      "formUuid": "<uuid-del-formulario-biometrico>"
    }
  }
}
```

Con esto, el sistema abrirá el formulario personalizado en lugar del formulario estándar de vitales.

---

## 7. Flujo paso a paso — Registrar Vitales y Biométricos

### Prerrequisitos
- El paciente tiene una visita activa.
- El personal ha llamado al paciente desde la cola (estado **In Service** en la cola de triaje).

### Procedimiento

**1. Acceder al expediente del paciente**
1. Desde la cola de servicio, hacer clic en el nombre del paciente.
2. Se abre el **expediente del paciente** (`Patient Chart`).

**2. Abrir el workspace de Vitales**
1. En el panel lateral derecho del expediente (siderail), buscar el ícono de **Vitales** (ícono de corazón o termómetro).
2. Hacer clic en el ícono o en el widget de **Vitales y Biométricos**.
3. Hacer clic en el botón **"Registrar Vitales"** o **"Ingresar Vitales"**.
4. Se abre el formulario de vitales en el workspace del panel derecho.

**3. Registrar los signos vitales**

Ingresar los valores medidos en el equipo:

| Campo | Instrucción |
|---|---|
| **Presión Arterial** | Ingresar sistólica / diastólica (ej: 120/80) |
| **Pulso** | Ingresar frecuencia cardíaca en lpm |
| **Temperatura** | Ingresar en °C |
| **SpO₂** | Ingresar saturación de oxígeno en % |
| **Frecuencia Respiratoria** | Ingresar en respiraciones por minuto |

**4. Registrar los biométricos**

| Campo | Instrucción |
|---|---|
| **Peso** | Ingresar en kg (ej: 65.5) |
| **Talla** | Ingresar en cm (ej: 165) |
| **MUAC** | (Si aplica) Ingresar en cm |

> El **IMC** se calcula y muestra automáticamente al completar peso y talla.

**5. Verificar alertas**
1. Si algún valor está fuera del rango normal, el sistema lo marcará visualmente.
2. Prestar atención a valores marcados en amarillo o rojo.
3. Para valores críticos (SpO₂ < 90%, PA sistólica > 180 mmHg, etc.), alertar al médico de guardia inmediatamente.

**6. Guardar**
1. Hacer clic en el botón **"Guardar"** o **"Guardar y Cerrar"**.
2. Los vitales quedan registrados como un Encuentro de tipo Vitales en la visita activa.
3. El resumen de vitales aparece en el **banner del paciente** y en el widget de **Vitales** del expediente.

**7. Transicionar al paciente en la cola**
1. Volver a la cola de servicio.
2. Mover al paciente de la cola **Triaje** a la cola de **Consulta Médica** (ver [03-cola-de-servicio.md](03-cola-de-servicio.md)).

---

## 8. Dónde se visualizan los vitales

Los vitales registrados aparecen en múltiples lugares del expediente:

1. **Banner del paciente:** Se muestran los valores más recientes (temperatura, pulso, SpO₂, PA).
2. **Widget de Vitales y Biométricos:** Tabla con el historial completo de mediciones.
3. **Gráficas temporales:** En el widget `obs-by-encounter`, los vitales se pueden graficar a lo largo del tiempo (ej: evolución de la presión arterial en múltiples visitas).
4. **Pestaña de la visita actual:** En la sección de la visita activa, se lista el encuentro de vitales.

---

## 9. API REST — Registrar vitales

Para integraciones con equipos de signos vitales o sistemas de IOT médico:

```json
POST /ws/rest/v1/encounter
Content-Type: application/json

{
  "encounterType": "67a71486-1a54-468f-ac3e-7091a9a79584",
  "patient": "<uuid-del-paciente>",
  "visit": "<uuid-de-la-visita>",
  "location": "<uuid-de-la-ubicacion>",
  "encounterDatetime": "2026-05-31T09:00:00.000+0000",
  "obs": [
    {
      "concept": "5085AAAAAAAAAAAAAAAAAAAA",
      "value": 120
    },
    {
      "concept": "5086AAAAAAAAAAAAAAAAAAAA",
      "value": 80
    },
    {
      "concept": "5087AAAAAAAAAAAAAAAAAAAA",
      "value": 72
    },
    {
      "concept": "5088AAAAAAAAAAAAAAAAAAAA",
      "value": 36.8
    },
    {
      "concept": "5092AAAAAAAAAAAAAAAAAAAA",
      "value": 98
    },
    {
      "concept": "5089AAAAAAAAAAAAAAAAAAAA",
      "value": 65.5
    },
    {
      "concept": "5090AAAAAAAAAAAAAAAAAAAA",
      "value": 165
    }
  ]
}
```

---

## 10. Solución a problemas comunes

| Problema | Causa probable | Solución |
|---|---|---|
| No aparece el botón de registrar vitales | No hay visita activa | Verificar que la visita esté iniciada y activa |
| Los vitales no se guardan | Error de validación (valor fuera de rango extremo) | Verificar que los valores ingresados sean clínicamente posibles |
| El IMC no se calcula | No se ingresaron peso Y talla | Ingresar ambos valores para que el cálculo funcione |
| Los vitales aparecen como "desactualizados" | Han pasado más de 12 horas desde el último registro | Registrar nuevos vitales en la visita actual |
| Los conceptos CIEL no están disponibles | El diccionario de conceptos no está cargado | Verificar la importación del diccionario CIEL en el sistema |

---

## Siguientes pasos

- [05-consulta-clinica.md](05-consulta-clinica.md) — Consulta clínica del médico después del triaje
