# Sistema de Gestión de Historias Clínicas Electrónicas para Pabellón de Salud Mental (HCE - Salud Mental)

Universidad Tecnológica Nacional - Facultad Regional San Nicolás

Tecnicatura Universitaria en Programación A distancia

Miguel Pichulman, Joaquín Gabriel Rodríguez

**Tutor:**
 Oscar Londero  

---

## 1. Identificación de la problemática y propuesta de solución

El presente proyecto aborda una problemática observada en el pabellón de internación de una institución de salud mental ubicada en la provincia de Mendoza. Actualmente, la gestión clínica y administrativa de los pacientes se realiza de forma manual, mediante hojas de papel en las que los profesionales registran a mano la información correspondiente a cada paciente y que posteriormente son organizadas y almacenadas en carpetas físicas.

La utilización constante de estas carpetas provoca el deterioro progresivo de las hojas y aumenta el riesgo de pérdida o extravío de información. El uso de una carpeta física para concentrar los registros de cada paciente también limita el acceso simultáneo a los datos; cuando un profesional necesita consultar o actualizar la documentación, el resto del personal debe esperar para acceder a esa misma información. A esto se suma que la consulta de internaciones anteriores requiere buscar y revisar manualmente las hojas almacenadas en las carpetas, lo que incrementa el tiempo necesario para recuperar antecedentes y registros de tratamientos previos.

### Propuesta de valor

La propuesta consiste en desarrollar una plataforma para gestionar la información clínica de los pacientes, permitiendo registrar, almacenar y consultar los datos de forma organizada. Los profesionales autorizados podrán acceder a la información según sus roles y realizar las operaciones correspondientes desde distintos equipos, evitando depender de una única carpeta física para consultar o actualizar los registros. Permitiendo asi reducir la necesidad de trasladar carpetas y buscar documentación entre los distintos sectores de la institución, facilitando el acceso a la información necesaria durante la atención y seguimiento de los pacientes.


> **Atención:** Al ser un proyecto académico, el sistema funcionará exclusivamente con datos ficticios.

## 2. Dominio y Alcance (Proceso Clínico)

En el relevamiento, el sistema distingue al **paciente**, la **admisión de guardia** y la **internación**.

El paciente llega primero a la guardia, donde un médico lo entrevista y decide si corresponde internarlo. Esa atención se registra siempre como una admisión de guardia, pero solo genera una internación si la decisión fue internar. Si la persona no se interna, no existe ninguna internación.

Un mismo paciente puede ser atendido e internado más de una vez. Cada admisión y cada internación se registra de forma independiente, manteniendo la relación con el paciente:


    Paciente
       ├── Admisión de guardia 1 (se decide internar)
       │      └── Internación 1
       │             ├── Evolución
       │             ├── Evolución
       │             └── ...
       │
       ├── Admisión de guardia 2 (se decide no internar)
       │
       ├── Admisión de guardia 3 (se decide internar)
       │      └── Internación 2
       │             ├── Evolución
       │             └── ...
       │
       └── ...

### Recorrido principal

El recorrido principal a cerrar en el prototipo será:

**Admisión (guardia) → Internación (pabellón) → Evolución (equipo tratante/enfermería) → Egreso → Consulta histórica**

Medicación, permisos de salida y el circuito de consulta a la guardia se desarrollan sobre este recorrido y se consideran prioridad P1 (ver `docs/listado-modulos.md`).

### Trazabilidad, consistencia y permisos concretos

#### Trazabilidad y auditoría

La trazabilidad permite saber quién realizó cada acción y cuándo. Cada evolución será un registro que contendrá:

- Autor.
- Fecha y hora.
- Tipo de evolución (psiquiátrica, psicológica o de enfermería).
- Información correspondiente a la evolución clínica.

De esta manera, se construye una línea temporal de las acciones realizadas sobre cada internación.

#### Consistencia ante operaciones simultáneas

La consistencia no se resuelve mediante trazabilidad, sino mediante las reglas y transacciones del backend:

- Las evoluciones son registros que solo se agregan (append-only), por lo que dos profesionales pueden evolucionar al mismo tiempo sin sobrescribirse.
- Las operaciones compuestas son atómicas: registrar el egreso y cambiar el estado de la internación a `DE_ALTA` ocurre en una única transacción, igual que invalidar un diagnóstico o una indicación anterior y crear el nuevo registro.
- Las operaciones que modifican estado (alta de egreso, modificación o suspensión de indicaciones, corrección de diagnósticos) usan control de concurrencia optimista.
- Cada internación tiene a lo sumo un egreso, garantizado por la base de datos.

#### Correcciones sin `DELETE`

Los datos clínicos no desaparecerán mediante operaciones `DELETE`.

Toda corrección deberá preservar la trazabilidad mediante:

- Versionado de registros.
- Referencias al registro original.
- Identificación del usuario que realizó la modificación.
- Fecha y hora de la modificación.
- Motivo de la corrección.

### Roles definidos

| **Rol** | **Responsabilidades** |
|---|---|
| **Médico de Guardia** | Entrevista al paciente en la guardia, registra los primeros datos y decide si corresponde la internación. No participa del tratamiento posterior, salvo la respuesta a consultas excepcionales de enfermería (P1). |
| **Equipo Tratante del Pabellón (Psiquiatras y Psicólogos)** | Cada internación es atendida por un equipo. Sus integrantes informan la evolución, diagnostican, indican la medicación (psiquiatras) y deciden el alta. |
| **Enfermería** | Atiende a todos los pacientes internados del pabellón, sin pacientes asignados. Suministra medicación y registra el comportamiento diario. |
| **Administrador** | Gestiona usuarios y roles. No accede a información clínica. |

Los permisos detallados por rol y entidad se encuentran en `database/modelo-datos-hce.md`.

## 3. Stack Tecnológico

| **Área** | **Tecnología** | **Uso** |
|---|---|---|
| **Backend** | Java | Lenguaje principal del sistema. |
| **Framework Backend** | Spring Boot | Implementación de la lógica de negocio y API/web. |
| **Base de datos** | MySQL | Persistencia de pacientes, internaciones, evoluciones y demás entidades. |
| **Frontend** | HTML5 | Estructura de las interfaces. |
| **Estilos** | CSS3 | Diseño y presentación de las interfaces. |
| **Frontend** | JavaScript | Interactividad y comportamiento del cliente. |
| **Framework CSS** | Tailwind CSS | Diseño responsive ágil mediante clases de utilidad. |
| **Motor de plantillas** | Thymeleaf | Generación de vistas dinámicas desde Spring Boot. |
| **Seguridad** | Spring Security | Autenticación y autorización basada en roles. |
| **Despliegue** | Render | Despliegue de la aplicación mediante PaaS. |

### Seguridad

- Autenticación de usuarios.
- Autorización mediante roles.
- Contraseñas almacenadas de forma segura.
- Control de acceso según el tipo de profesional y, para el equipo tratante, según la pertenencia a la internación.
- Trazabilidad de las acciones relevantes (autor y fecha en cada registro) y, como P1, bitácora de auditoría.
- Comunicación mediante HTTPS en el entorno desplegado.

### Base de datos

Se utilizará MySQL para almacenar la información del sistema y mantener las relaciones entre las principales entidades:

- Pacientes.
- Admisiones de guardia.
- Internaciones y equipo tratante.
- Evoluciones.
- Diagnósticos.
- Profesionales y roles.
- Indicaciones y administraciones de medicación (P1).
- Permisos de salida y consultas a la guardia (P1).
- Registros de auditoría (P1).

Los antecedentes de un paciente no se almacenan como entidad aparte: se obtienen de sus admisiones e internaciones anteriores.

## 4. Conocimiento del Stack del Equipo

| **Tecnología**        | **Joaquín Gabriel Rodríguez** | **Miguel Pichulman** |
| --------------------- | ----------------------------- | -------------------- |
| **Java**              | Intermedio                    | Intermedio           |
| **Spring Boot**       | Intermedio                    | Intermedio           |
| **Spring Security**   | Intermedio                    | Intermedio           |
| **MySQL**             | Intermedio                    | Intermedio           |
| **HTML / JavaScript** | Intermedio                    | Intermedio           |
| **CSS**               | Intermedio                    | Intermedio           |
| **Testing**           | Intermedio                    | Intermedio           |
| **Deployment**        | Intermedio                    | Intermedio           |



## 5. Organización de Sprints

El proyecto se gestionará mediante Scrum, dividiendo el desarrollo en distintos sprints. Cada sprint tendrá objetivos y funcionalidades definidos, permitiendo organizar el desarrollo de forma progresiva e incorporar nuevas funcionalidades sobre la versión existente del sistema.

El primer sprint entrega un corte vertical ejecutable del recorrido principal, para comprobar que Spring Security, Spring Boot, MySQL, Thymeleaf y las reglas del dominio funcionan juntos. Los sprints siguientes crecen sobre ese corte. Si el tiempo obliga a priorizar, los módulos P1 son los primeros en diferirse.

### Sprint 1 — Primer corte vertical: de la admisión al historial

Recorrido: login → buscar/crear paciente → registrar admisión → abrir internación → registrar evolución → egreso → consultar la internación en el historial del paciente.

#### Backend

- Configuración inicial de Spring Boot.
- Organización de la estructura del proyecto por módulo funcional.
- Implementación de las entidades `Rol`, `Profesional`, `Paciente`, `AdmisionGuardia`, `Internacion`, `EquipoTratante`, `Evolucion` y `Egreso`.
- Implementación de repositorios, servicios y controladores.
- Reglas de dominio: solo se abre una internación si la admisión decidió internar; solo los integrantes del equipo tratante escriben sobre su internación; el tipo de evolución coincide con el rol del autor.
- Egreso único por internación, registrado junto con el cambio de estado en una sola transacción.

#### Base de datos

- Configuración de MySQL.
- Creación de las tablas del recorrido principal.
- Definición de las relaciones, claves únicas y restricciones.

#### Frontend

- Estructura inicial de las vistas utilizando HTML, CSS, Tailwind CSS y Thymeleaf.
- Implementación del inicio de sesión.
- Pantallas para buscar y registrar pacientes y registrar la admisión de guardia.
- Pantallas para abrir y consultar internaciones, registrar evoluciones y registrar el egreso.
- Pantalla para consultar el historial de admisiones e internaciones de un paciente.

#### Seguridad y testing

- Configuración inicial de Spring Security.
- Implementación de la autenticación de usuarios y de los permisos por rol.
- Registro del autor y fecha/hora de las evoluciones.
- Pruebas del recorrido completo y de la atomicidad del egreso.

### Sprint 2 — Diagnóstico y tratamiento

#### Backend

- Implementación de la entidad `Diagnostico`, con versionado y motivo de corrección.
- Control de concurrencia en la corrección de diagnósticos: invalidar el anterior y crear el nuevo en una misma transacción.
- Implementación de las entidades `IndicacionMedica` y `AdministracionMedicacion` (P1), con modificación y suspensión versionadas.
- Implementación de repositorios, servicios y controladores correspondientes.

#### Base de datos

- Incorporación de las nuevas tablas y relaciones.
- Definición de claves y restricciones necesarias para mantener la integridad de los datos.

#### Frontend

- Implementación de las vistas para registrar y consultar diagnósticos.
- Implementación de las vistas para gestionar medicación (P1).
- Integración de las nuevas funcionalidades con las desarrolladas en el Sprint 1.

#### Seguridad y testing

- Ajuste de permisos según el rol del profesional.
- Pruebas de versionado y de modificaciones concurrentes.

### Sprint 3 — Módulos complementarios y cierre

#### Backend

- Implementación del permiso de salida (P1), con quién solicita y quién autoriza o deniega.
- Implementación del circuito de consulta a la guardia (P1), con su ciclo solicitada/resuelta.
- Implementación de la bitácora de auditoría (P1).
- Integración de las nuevas funcionalidades con las desarrolladas anteriormente.

#### Base de datos

- Incorporación de las tablas de permisos, consultas a la guardia y auditoría.
- Revisión de la integridad de las relaciones entre las entidades.

#### Frontend

- Implementación de las vistas para permisos de salida y consultas a la guardia.
- Visualización de las acciones registradas.

#### Seguridad y testing

- Revisión de los permisos de acceso a la información clínica.
- Pruebas de trazabilidad y auditoría.
- Pruebas de integración del recorrido completo del sistema.
- Correcciones y ajustes finales sobre las funcionalidades desarrolladas.

## 6. Recorrido General del Sistema


    ┌───────────────┐
    │     Login     │
    └───────┬───────┘
            ↓
    ┌───────────────┐
    │   Paciente    │
    └───────┬───────┘
            ↓
    ┌───────────────┐
    │   Admisión    │
    │    Guardia    │
    └───────┬───────┘
            ↓
      ¿Se interna?
       │         │
      No         Sí
       │         ↓
       │  ┌───────────────┐
       │  │  Internación  │
       │  │    Pabellón   │
       │  └───────┬───────┘
       │          ↓
       │  ┌───────────────┐
       │  │   Evolución   │
       │  │ del equipo y  │
       │  │ de enfermería │
       │  └───────┬───────┘
       │          ↓
       │  ┌───────────────┐
       │  │     Egreso    │
       │  └───────┬───────┘
       │          │
       └────┬─────┘
            ↓
    ┌───────────────┐
    │    Consulta   │
    │   Histórica   │
    └───────────────┘

La medicación, los permisos de salida y la consulta a la guardia (P1) se suman sobre este recorrido durante la internación.
