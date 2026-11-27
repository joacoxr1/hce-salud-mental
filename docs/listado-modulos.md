# Listado de Módulos — HCE Pabellón de Salud Mental

| # | Módulo | Descripción breve | Prioridad | Sprint |
|---|---|---|---|---|
| 1 | **Autenticación y roles** | Login, gestión de usuarios/profesionales, control de acceso por rol (médico de guardia, psiquiatra, psicólogo, enfermería, admin) y pertenencia al equipo tratante de cada internación. Transversal a todo el sistema. | P0 | 1 |
| 2 | **Pacientes** | Búsqueda y alta de pacientes (primera vez). El DNI es opcional porque puede no estar disponible al momento de la admisión. | P0 | 1 |
| 3 | **Admisión de guardia** | Registro de la entrevista de guardia (motivo, resumen) y de la decisión de internar o no. Si no se interna, el recorrido termina en la admisión y no se crea una internación. | P0 | 1 |
| 4 | **Internación** | Apertura de la internación cuando la admisión decidió internar; conformación del equipo tratante (psiquiatras y psicólogos); estado de la internación (internado / de alta). | P0 | 1 |
| 5 | **Consulta de internación activa** | Ver el estado, el equipo y los datos de una internación en curso. | P0 | 1 |
| 6 | **Evolución (timeline)** | Registro de evoluciones psiquiátricas, psicológicas y de enfermería (comportamiento diario) sobre la línea de tiempo de la internación, con autor y fecha/hora. Las correcciones se registran como nuevas evoluciones con motivo. | P0 | 1 |
| 7 | **Egreso / Alta** | Cierre formal de la internación: fecha, profesional que da el alta, motivo, indicaciones post-alta. Un único egreso por internación, registrado junto con el cambio de estado en una sola transacción. Prioridad explícita del tutor. | P0 | 1 |
| 8 | **Consulta histórica / antecedentes** | Ver, desde un paciente, todas sus admisiones e internaciones anteriores y navegar a los datos de cada una. | P0 | 1 |
| 9 | **Diagnóstico** | Alta y actualización de diagnósticos durante la internación, con historial y motivo de corrección (nunca se pisa un diagnóstico anterior). | P0 | 2 |
| 10 | **Indicación de medicación** | Alta, modificación y suspensión de indicaciones médicas, con historial versionado y motivo (sin DELETE). | P1 | 2 |
| 11 | **Administración de medicación** | Registro por parte de enfermería de que una indicación fue efectivamente suministrada (o no, con motivo). | P1 | 2 |
| 12 | **Permiso de salida transitorio** | Versión simple: un profesional del equipo solicita y otro autoriza o deniega, quedando registrado quién hizo cada acción. Sin flujos administrativos adicionales por ahora. | P1 | 3 |
| 13 | **Consulta de guardia (circuito de excepción)** | Enfermería solicita una consulta al médico de guardia cuando no hay médico en el pabellón; la consulta queda solicitada hasta que guardia la resuelve. Puede generar una indicación médica. | P1 | 3 |
| 14 | **Auditoría** | Bitácora transversal de acciones relevantes (creación/modificación de diagnósticos, indicaciones, evoluciones, cambios de estado de internación, consultas de historiales) con autor y fecha. En P0 la trazabilidad la dan el autor y la fecha de cada entidad. | P1 | 3 |

## Criterio de prioridad

**P0** es el núcleo del recorrido clínico, que debe estar funcionando de punta a punta en el primer
corte: login → paciente → admisión → internación → evolución → egreso → consulta histórica, con
permisos de acceso por rol. El diagnóstico se suma en el Sprint 2.

**P1** son los módulos que crecen sobre ese núcleo: medicación, permisos de salida, circuito de
excepción con guardia y bitácora de auditoría. Su ausencia no impide ningún paso del recorrido
principal, y si el tiempo obliga a priorizar son los primeros en diferirse. El modelo de datos
(`database/modelo-datos-hce.md`) y el esquema (`database/schema.sql`) los contemplan, y las tablas
correspondientes están marcadas como P1.
