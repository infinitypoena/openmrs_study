# Consulta Clínica en OpenMRS O3

> **Versión:** OpenMRS Reference Application 3.6.0 (O3)  
> **Módulo:** `esm-patient-chart-app`  
> **Roles requeridos:** Privilegios `Add Encounters`, `Add Observations`, `Add Orders`, `Form Entry`

---

## 1. El Encuentro Clínico (Encounter)

En OpenMRS, un **Encuentro** (`Encounter`) representa una interacción específica entre el paciente y el sistema de salud en un punto del tiempo. Cada encuentro:

- Pertenece a una **visita activa**.
- Tiene un **tipo de encuentro** (ej: Consulta Clínica, Vitales, Alta).
- Tiene uno o más **proveedores** responsables.
- Contiene **observaciones** clínicas (síntomas, diagnósticos, hallazgos).
- Puede contener **órdenes** (laboratorio, medicamentos).

### Tipos de Encuentro más comunes

| Tipo de Encuentro | UUID | Descripción |
|---|---|---|
| Vitals | `67a71486-1a54-468f-ac3e-7091a9a79584` | Registro de signos vitales (triaje) |
| Clinic Visit | (personalizable) | Consulta clínica general |
| Admission | (personalizable) | Ingreso hospitalario |
| Discharge | (personalizable) | Alta hospitalaria |
| Emergency | (personalizable) | Atención de urgencias |

---

## 2. El Expediente del Paciente (Patient Chart)

El **Patient Chart** es el centro de toda la actividad clínica en O3. Se accede en: `/patient/<uuid>/chart`.

### Pestañas de la Visita Actual

| Pestaña | Contenido |
|---|---|
| **Notes** (Notas) | Notas clínicas de texto libre y formularios de consulta |
| **Tests** (Exámenes) | Órdenes de laboratorio y radiología de la visita |
| **Medications** (Medicamentos) | Prescripciones activas de la visita |
| **Orders** (Órdenes) | Todas las órdenes de la visita |
| **Encounters** | Listado de todos los encuentros de la visita |

### Widgets del expediente (columna lateral)

| Widget | Descripción |
|---|---|
| **Vitales y Biométricos** | Resumen de los últimos signos vitales registrados |
| **Alergias** | Lista de alergias conocidas del paciente |
| **Condiciones** | Lista de problemas activos y crónicos |
| **Diagnósticos** | Diagnósticos registrados en la visita actual |
| **Medicamentos** | Medicamentos activos y pasados del paciente |
| **Resultados de Laboratorio** | Resultados de pruebas ordenadas |
| **Programas de Salud** | Programas de seguimiento (ej: VIH, TB, etc.) |

---

## 3. Diagnósticos en OpenMRS O3

### Tipos de Diagnóstico

**Condiciones (`Conditions`):**
- Problemas activos y crónicos del paciente.
- Persisten entre visitas (lista de problemas longitudinal).
- Estados: `Active` (Activo), `Inactive` (Inactivo), `History of` (Antecedente).
- Se accede desde el widget **Condiciones** en el expediente.

**Diagnósticos de Visita:**
- Diagnósticos específicos de la visita actual.
- UUID del concepto: `159947AAAAAAAAAAAAAAAAAAAA` (Visit Diagnoses).
- Cada diagnóstico tiene:

| Campo | Opciones |
|---|---|
| **Concepto de diagnóstico** | Buscado en el diccionario CIEL/ICD-10 |
| **Certeza** | `Confirmed` (Confirmado) / `Presumed` (Presunto) |
| **Orden** | `Primary` (Primario) / `Secondary` (Secundario/Otro) |

---

## 4. Documentación clínica — Notas SOAP

En O3, la documentación de la consulta se realiza principalmente a través de **formularios configurados con el Form Engine**. Un formulario estándar de consulta puede estructurarse en formato SOAP:

| Componente SOAP | Campo OpenMRS | Concepto |
|---|---|---|
| **S**ubjetivo | Nota clínica general / Motivo de consulta | `162169AAAAAAAAAAAAAAAAAAAA` |
| **O**bjetivo | Vitales (capturados en triaje) | Encuentro de Vitales |
| **A**nálisis | Diagnósticos (primario y secundarios) | `159947AAAAAAAAAAAAAAAAAAAA` |
| **P**lan | Órdenes / Prescripciones | DrugOrder / TestOrder |

### Nota clínica de texto libre (Clinical Note)

El concepto `162169AAAAAAAAAAAAAAAAAAAA` captura la nota clínica de texto libre. Se accede en el workspace de **Notas** del expediente:
- En la sección **Notes** de la visita actual.
- Clic en **"Add Note"** o equivalente.

---

## 5. Configuración de edición de encuentros

Los encuentros pueden ser editados por un tiempo limitado después de crearse:

```json
{
  "@openmrs/esm-patient-chart-app": {
    "encounterEditableDuration": 30,
    "encounterEditableDurationOverridePrivileges": ["Edit Encounters"],
    "requireActiveVisitForEncounterTile": true
  }
}
```

| Configuración | Descripción |
|---|---|
| `encounterEditableDuration` | Minutos durante los cuales el encuentro puede editarse sin privilegio especial. Por defecto: 30 min. |
| `encounterEditableDurationOverridePrivileges` | Lista de privilegios que permiten editar encuentros más allá del tiempo límite. |
| `requireActiveVisitForEncounterTile` | Si es `true`, solo muestra encuentros cuando hay una visita activa. |

---

## 6. Flujo paso a paso — Consulta Clínica

### Prerrequisitos
- El paciente tiene una visita activa.
- El triaje ha sido completado (vitales registrados).
- El médico tiene al paciente en su cola con estado **In Service**.

### Procedimiento

**1. Acceder al expediente del paciente**
1. Desde la cola de consulta médica, hacer clic en el nombre del paciente (o en el ícono de expediente).
2. Se abre el **Patient Chart** del paciente.

**2. Revisar vitales registrados en triaje**
1. El banner del paciente muestra los vitales más recientes (temperatura, pulso, SpO₂, PA).
2. En el widget **Vitales y Biométricos** de la columna lateral, ver el detalle completo.
3. Revisar si algún valor está marcado con alerta (amarillo/rojo).

**3. Revisar alergias y condiciones activas**
1. En los widgets laterales, revisar **Alergias** y **Condiciones**.
2. Si hay alergias conocidas, tomarlas en cuenta antes de prescribir.
3. Las condiciones activas proveen contexto sobre los problemas crónicos del paciente.

**4. Abrir el formulario de consulta**
1. En la pestaña **Notes** de la visita actual, hacer clic en **"Add Note"** o abrir el formulario de consulta configurado.
2. Se abre el workspace con el formulario clínico.

**5. Registrar el motivo de consulta y anamnesis**
1. Completar el campo de nota clínica con:
   - Motivo de consulta (síntoma principal).
   - Historia de la enfermedad actual.
   - Antecedentes relevantes.
   - Medicamentos actuales.
2. Ingresar los hallazgos del examen físico.

**6. Registrar diagnósticos**
1. En el workspace de notas (o en el widget de Diagnósticos), hacer clic en **"Añadir Diagnóstico"**.
2. Buscar el diagnóstico en el campo de búsqueda (busca en el diccionario CIEL/ICD-10).
3. Seleccionar el diagnóstico correcto.
4. Configurar:
   - **Certeza:** `Confirmed` si está confirmado, `Presumed` si es presuntivo.
   - **Orden:** `Primary` para el diagnóstico principal, `Secondary` para diagnósticos adicionales.
5. Repetir para cada diagnóstico relevante.

**7. Actualizar condiciones (si aplica)**
1. Si el diagnóstico corresponde a un problema crónico nuevo, agregarlo a la lista de **Condiciones** del paciente.
2. En el widget **Condiciones**, hacer clic en **"Añadir Condición"**.
3. Buscar y seleccionar la condición.
4. Establecer el estado: `Active`.

**8. Guardar el formulario de consulta**
1. Revisar que toda la información sea correcta.
2. Hacer clic en **"Guardar"**.
3. Se crea un Encuentro de tipo Consulta Clínica vinculado a la visita activa.
4. El encuentro queda visible en la pestaña **Encounters** y en **Notes** de la visita.

**9. Continuar con órdenes y prescripciones**
- Si se necesitan exámenes: ver [06-ordenes-laboratorio.md](06-ordenes-laboratorio.md).
- Si se necesitan medicamentos: ver [07-prescripciones.md](07-prescripciones.md).

---

## 7. API REST — Crear un Encuentro Clínico

```json
POST /ws/rest/v1/encounter
Content-Type: application/json

{
  "encounterType": "<uuid-tipo-de-encuentro-consulta>",
  "patient": "<uuid-del-paciente>",
  "visit": "<uuid-de-la-visita>",
  "location": "<uuid-de-la-ubicacion>",
  "encounterDatetime": "2026-05-31T10:00:00.000+0000",
  "encounterProviders": [
    {
      "provider": "<uuid-del-provider>",
      "encounterRole": "240b26f9-dd88-4172-823d-4a8bfeb7841f"
    }
  ],
  "obs": [
    {
      "concept": "162169AAAAAAAAAAAAAAAAAAAA",
      "value": "Paciente refiere cefalea frontal de 3 días de evolución, de intensidad moderada."
    },
    {
      "concept": "159947AAAAAAAAAAAAAAAAAAAA",
      "groupMembers": [
        {
          "concept": "1284AAAAAAAAAAAAAAAAAAAA",
          "value": "<uuid-concepto-diagnostico>"
        },
        {
          "concept": "159946AAAAAAAAAAAAAAAAAAAA",
          "value": "1066AAAAAAAAAAAAAAAAAAAA"
        }
      ]
    }
  ]
}
```

---

## 8. Solución a problemas comunes

| Problema | Causa probable | Solución |
|---|---|---|
| No se puede guardar el formulario | Campo obligatorio vacío | Revisar los campos marcados como requeridos en el formulario |
| El diagnóstico buscado no aparece | El concepto no está en el diccionario | Verificar la importación del diccionario CIEL o agregar el concepto manualmente |
| No se puede editar el encuentro | Ha pasado el tiempo de edición permitido | Un usuario con el privilegio `Edit Encounters` puede editarlo sin restricción de tiempo |
| Los vitales no aparecen en el banner | No se registraron vitales en esta visita | Registrar vitales en la sesión de triaje (ver guía de triaje) |
| El encuentro se creó en la visita equivocada | Había múltiples visitas abiertas | Cerrar las visitas innecesarias y verificar cuál es la visita activa actual |

---

## Siguientes pasos

- [06-ordenes-laboratorio.md](06-ordenes-laboratorio.md) — Ordenar pruebas de laboratorio o radiología
- [07-prescripciones.md](07-prescripciones.md) — Prescribir medicamentos al paciente
- [08-alta-fin-visita.md](08-alta-fin-visita.md) — Finalizar la visita y dar de alta al paciente
