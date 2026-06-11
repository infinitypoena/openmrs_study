# Registro de Paciente en OpenMRS O3

> **Versión:** OpenMRS Reference Application 3.6.0 (O3)  
> **Módulo:** `esm-patient-registration-app`  
> **Roles requeridos:** Privilegios `Add Patients`, `Add Patient Identifiers`

---

## 1. Descripción general

El módulo de registro de pacientes en O3 permite crear nuevos registros de pacientes en el sistema. El formulario de registro es altamente configurable y se puede adaptar a las necesidades de cada institución mediante el archivo de configuración `config-core_demo.json` (o equivalente).

El flujo comienza aquí para **cualquier paciente nuevo** que llegue a la institución.

---

## 2. Secciones del formulario de registro

El formulario de registro está dividido en secciones configurables. Las secciones predeterminadas son:

| # | Sección | Campos incluidos |
|---|---|---|
| 1 | **Datos Demográficos** (`demographics`) | Nombre, género, fecha de nacimiento, foto |
| 2 | **Datos de Contacto** (`contact`) | Dirección, teléfono, correo |
| 3 | **Relaciones** (`relationships`) | Parentescos con otros pacientes o personas |
| 4 | **Defunción** (`death`) | (Solo si aplica) causa y fecha de muerte |

---

## 3. Campos del formulario

### 3.1 Nombre del Paciente

| Campo | Descripción | Configurable |
|---|---|---|
| Nombre (`givenName`) | Nombre de pila del paciente | ✅ |
| Segundo nombre (`middleName`) | Segundo nombre (opcional) | ✅ `displayMiddleName` |
| Apellido (`familyName`) | Apellido del paciente | ✅ |
| Orden de campos | Apellido primero o nombre primero | ✅ `displayReverseFieldOrder` |

### 3.2 Género

OpenMRS O3 usa los valores FHIR estándar:
- `male` — Masculino
- `female` — Femenino
- `other` — Otro
- `unknown` — Desconocido

### 3.3 Fecha de Nacimiento

| Opción | Descripción |
|---|---|
| Fecha exacta | Día, mes y año conocidos |
| Fecha estimada | Solo el año si no se conoce la fecha exacta |
| Solo edad | El sistema calcula la fecha aproximada |

> La opción de fecha estimada se habilita con `allowEstimatedDateOfBirth: true` en la configuración.

### 3.4 Foto del Paciente

- Se puede capturar directamente desde la cámara del dispositivo o subir un archivo.
- Se habilita/deshabilita con `displayCapturePhoto: true/false`.

### 3.5 Paciente No Identificado

Para situaciones de emergencia donde se desconoce la identidad del paciente:
- Activar la opción "Paciente no identificado" si está habilitada.
- Se configura con `allowUnidentifiedPatients: true`.
- Se asigna un nombre provisional (ej: "Desconocido + fecha").

---

## 4. Identificadores del Paciente

Los identificadores son los códigos únicos que permiten identificar al paciente en el sistema.

### Tipos de identificadores comunes

| Identificador | UUID estándar | Descripción |
|---|---|---|
| OpenMRS ID | `05a29f94-c0ed-11e2-94be-8c13b969e334` | Identificador interno único autogenerado por OpenMRS |
| Cédula / ID Nacional | (personalizado por institución) | Documento de identidad nacional |
| Número de Historia Clínica | (personalizado) | Número asignado por la institución |

### Generación automática del OpenMRS ID

El **OpenMRS ID** se genera automáticamente con un dígito verificador Luhn. El sistema asigna el siguiente número disponible en la secuencia.

> Si se configuran múltiples tipos de identificadores, el formulario mostrará un campo por cada tipo marcado como `defaultPatientIdentifierTypes`.

---

## 5. Configuración relevante del módulo

En el archivo de configuración del frontend (`config-core_demo.json` o equivalente):

```json
{
  "@openmrs/esm-patient-registration-app": {
    "fieldDefinitions": [],
    "sectionDefinitions": [],
    "sections": ["demographics", "contact", "relationships"],
    "registrationObs": {
      "encounterTypeUuid": null,
      "conceptUuids": []
    },
    "links": {
      "submitButton": "/patient/\${patientUuid}/chart"
    },
    "defaultPatientIdentifierTypes": [
      "05a29f94-c0ed-11e2-94be-8c13b969e334"
    ],
    "allowUnidentifiedPatients": true,
    "displayCapturePhoto": true,
    "displayMiddleName": true,
    "displayReverseFieldOrder": false,
    "allowEstimatedDateOfBirth": true
  }
}
```

---

## 6. Flujo paso a paso — Registrar un nuevo paciente

### Prerrequisitos
- Tener una sesión activa con privilegios `Add Patients` y `Add Patient Identifiers`.
- El paciente no debe existir ya en el sistema (buscar primero).

### Procedimiento

**1. Buscar si el paciente ya existe**
1. En la pantalla principal de O3, usar la barra de búsqueda.
2. Buscar por nombre, OpenMRS ID u otro identificador.
3. Si el paciente aparece en los resultados, **no registrarlo nuevamente** — acceder a su expediente existente.

**2. Iniciar el registro**
1. Si el paciente no existe, hacer clic en **"Registrar Paciente"** o el botón equivalente en la pantalla de inicio.
2. Se abre el formulario de registro.

**3. Completar datos demográficos**
1. Ingresar **Nombre** (nombre, segundo nombre si aplica, apellido).
2. Seleccionar **Género**.
3. Ingresar **Fecha de Nacimiento** (exacta, estimada o solo la edad).
4. (Opcional) Capturar o subir **foto** del paciente.

**4. Completar datos de contacto**
1. Ingresar **Dirección** (con jerarquía de direcciones si está configurada: país, departamento, municipio, etc.).
2. Ingresar **Teléfono** de contacto.
3. Otros campos de contacto configurados por la institución.

**5. Asignar identificadores**
1. El sistema puede generar automáticamente el **OpenMRS ID**.
2. Ingresar cualquier identificador adicional requerido (ej: cédula de identidad).

**6. Relaciones (opcional)**
1. Si el paciente tiene relaciones con otros individuos en el sistema (ej: tutor, familiar), registrarlas en la sección "Relaciones".

**7. Registrar el paciente**
1. Revisar que todos los campos obligatorios estén completos.
2. Hacer clic en **"Registrar Paciente"** (botón de envío del formulario).
3. El sistema crea el registro y redirige automáticamente al **expediente del paciente** (`/patient/{uuid}/chart`).

---

## 7. API REST — Crear paciente

Para integraciones o migraciones de datos:

```json
POST /ws/rest/v1/patient
Content-Type: application/json

{
  "person": {
    "names": [
      {
        "givenName": "María",
        "familyName": "García",
        "preferred": true
      }
    ],
    "gender": "F",
    "birthdate": "1990-05-15",
    "addresses": [
      {
        "address1": "Calle Principal 123",
        "cityVillage": "San José",
        "country": "Costa Rica",
        "preferred": true
      }
    ],
    "attributes": [
      {
        "attributeType": "<uuid-tipo-atributo-telefono>",
        "value": "+506 8888-1234"
      }
    ]
  },
  "identifiers": [
    {
      "identifier": "301456789",
      "identifierType": "<uuid-tipo-identificador-cedula>",
      "location": "<uuid-ubicacion>",
      "preferred": true
    }
  ]
}
```

---

## 8. Solución a problemas comunes

| Problema | Causa probable | Solución |
|---|---|---|
| "El identificador ya existe" | Ya existe un paciente con ese número | Buscar al paciente existente y no registrarlo nuevamente |
| El formulario no muestra la sección de dirección | No está configurada la jerarquía de direcciones | Revisar la configuración de `addressTemplate` en las propiedades globales |
| No aparece el campo de segundo nombre | `displayMiddleName: false` en la configuración | Cambiar a `true` en el archivo de configuración del módulo |
| La foto no se puede capturar | Permisos de cámara bloqueados en el navegador | Permitir el acceso a la cámara en la configuración del navegador |
| El registro falla sin mensaje claro | Falta un campo obligatorio o error de validación | Revisar que todos los campos marcados con * estén completos |

---

## Siguientes pasos

- [02-inicio-visita.md](02-inicio-visita.md) — Iniciar una visita para el paciente recién registrado
