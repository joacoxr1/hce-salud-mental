# Modelo de Datos — HCE Pabellón de Salud Mental

## 1. Diagrama entidad-relación

```mermaid
erDiagram
    PACIENTE ||--o{ ADMISION_GUARDIA : "es_atendido_en"
    ADMISION_GUARDIA ||--o| INTERNACION : "da_lugar_a"
    ROL ||--o{ PROFESIONAL : "clasifica"

    PROFESIONAL ||--o{ ADMISION_GUARDIA : "entrevista"
    PROFESIONAL ||--o{ EQUIPO_TRATANTE : "integra"
    PROFESIONAL ||--o{ DIAGNOSTICO : "autor"
    PROFESIONAL ||--o{ INDICACION_MEDICA : "autor"
    PROFESIONAL ||--o{ EVOLUCION : "autor"
    PROFESIONAL ||--o{ PERMISO_SALIDA : "solicita"
    PROFESIONAL |o--o{ PERMISO_SALIDA : "resuelve"
    PROFESIONAL ||--o{ ADMINISTRACION_MEDICACION : "administra"
    PROFESIONAL ||--o{ CONSULTA_GUARDIA_EXCEPCION : "solicita"
    PROFESIONAL |o--o{ CONSULTA_GUARDIA_EXCEPCION : "responde"
    PROFESIONAL ||--o{ EGRESO : "da_alta"
    PROFESIONAL |o--o{ AUDITORIA : "realiza"

    INTERNACION ||--o{ EQUIPO_TRATANTE : "tiene"
    INTERNACION ||--o{ DIAGNOSTICO : "registra"
    INTERNACION ||--o{ INDICACION_MEDICA : "registra"
    INTERNACION ||--o{ EVOLUCION : "registra"
    INTERNACION ||--o{ PERMISO_SALIDA : "registra"
    INTERNACION ||--o{ CONSULTA_GUARDIA_EXCEPCION : "puede_generar"
    INTERNACION ||--o| EGRESO : "cierra_con"

    INDICACION_MEDICA ||--o{ ADMINISTRACION_MEDICACION : "se_administra_en"
    INDICACION_MEDICA |o--o| INDICACION_MEDICA : "reemplaza_a"
    DIAGNOSTICO |o--o| DIAGNOSTICO : "reemplaza_a"
    EVOLUCION |o--o| EVOLUCION : "corrige_a"
    CONSULTA_GUARDIA_EXCEPCION |o--o| INDICACION_MEDICA : "genera"

    PACIENTE {
        int id_paciente PK
        string nombre
        string apellido
        string dni UK "opcional"
        date fecha_nacimiento
        string sexo
        string contacto_familiar
        datetime fecha_alta_registro
    }

    ROL {
        int id_rol PK
        string nombre_rol "MEDICO_GUARDIA, PSIQUIATRA, PSICOLOGO, ENFERMERIA, ADMIN"
        string descripcion
    }

    PROFESIONAL {
        int id_profesional PK
        string nombre
        string apellido
        string matricula
        int id_rol FK
        string usuario
        string password_hash
        boolean activo
    }

    ADMISION_GUARDIA {
        int id_admision PK
        int id_paciente FK
        int id_profesional FK "medico de guardia"
        datetime fecha_hora
        string motivo_consulta
        string resumen_entrevista
        string decision "INTERNAR, NO_INTERNAR"
    }

    INTERNACION {
        int id_internacion PK
        int id_admision FK "unica"
        datetime fecha_ingreso
        string estado "INTERNADO, DE_ALTA"
        int version
    }

    EQUIPO_TRATANTE {
        int id_equipo_tratante PK
        int id_internacion FK
        int id_profesional FK "psiquiatra o psicologo"
        datetime fecha_desde
        datetime fecha_hasta
    }

    DIAGNOSTICO {
        int id_diagnostico PK
        int id_internacion FK
        int id_profesional FK
        datetime fecha
        string descripcion
        boolean vigente
        int id_diagnostico_anterior FK "reemplaza_a"
        string motivo_correccion
        int version
    }

    INDICACION_MEDICA {
        int id_indicacion PK
        int id_internacion FK
        int id_profesional FK
        datetime fecha_indicacion
        string droga
        string dosis
        string frecuencia
        string via_administracion
        string estado "ACTIVA, MODIFICADA, SUSPENDIDA"
        int id_indicacion_anterior FK "reemplaza_a"
        string motivo_correccion
        string origen "EQUIPO_TRATANTE, CONSULTA_GUARDIA"
        int version
    }

    ADMINISTRACION_MEDICACION {
        int id_administracion PK
        int id_indicacion FK
        int id_profesional FK "enfermeria"
        datetime fecha_hora
        boolean administrada
        string observaciones
    }

    EVOLUCION {
        int id_evolucion PK
        int id_internacion FK
        int id_profesional FK
        string tipo "PSIQUIATRICA, PSICOLOGICA, ENFERMERIA"
        datetime fecha_hora
        string contenido
        int id_evolucion_corregida FK "corrige_a"
        string motivo_correccion
    }

    PERMISO_SALIDA {
        int id_permiso PK
        int id_internacion FK
        int id_profesional_solicitante FK
        int id_profesional_resolutor FK "autoriza o deniega"
        datetime fecha_solicitud
        datetime fecha_resolucion
        string condiciones
        string estado "SOLICITADO, AUTORIZADO, DENEGADO, USADO"
        int version
    }

    CONSULTA_GUARDIA_EXCEPCION {
        int id_consulta PK
        int id_internacion FK
        int id_profesional_enfermeria FK
        int id_profesional_guardia FK "nulo hasta resolver"
        datetime fecha_hora_solicitud
        datetime fecha_hora_respuesta
        string motivo
        string decision
        string estado "SOLICITADA, RESUELTA"
        int id_indicacion_generada FK
        int version
    }

    EGRESO {
        int id_egreso PK
        int id_internacion FK "unico"
        int id_profesional FK
        datetime fecha_egreso
        string motivo_egreso
        string indicaciones_post_alta
    }

    AUDITORIA {
        int id_auditoria PK
        int id_profesional FK
        string entidad
        int id_entidad
        string accion "CREATE, UPDATE_LOGICO, CONSULTA, LOGIN, LOGIN_FALLIDO"
        datetime fecha_hora
        string detalle
    }
```

## 2. Decisiones de diseño (y por qué)

**Admisión de guardia vs. Internación.** `PACIENTE` es la entidad persistente (datos que no
cambian entre episodios). `ADMISION_GUARDIA` es cada atención en guardia: guarda quién entrevistó,
cuándo, el motivo, el resumen y la `decision` de internar o no. Una `INTERNACION` existe
únicamente si esa decisión fue `INTERNAR`, y cada admisión da lugar a lo sumo a una internación
(`id_admision` es único). Si la persona es atendida y no se interna, queda la admisión pero no
existe ninguna internación que represente algo que nunca ocurrió. Todo lo demás (equipo,
diagnósticos, medicación, evoluciones, permisos, egreso) cuelga de la internación. Un mismo
paciente puede tener N admisiones y, por lo tanto, N internaciones: "consultar internaciones
anteriores" es recorrer `Paciente → Admisiones → Internación`. Que un ingreso sea un reingreso no
se persiste: se deriva de la existencia de internaciones anteriores del mismo paciente.

**Equipo tratante.** Cada internación es atendida por un equipo de psiquiatras y psicólogos, no
por un único profesional. `EQUIPO_TRATANTE` registra qué profesionales integran el equipo y desde
cuándo (`fecha_desde`, `fecha_hasta`); un cambio de integrantes cierra la fila anterior y agrega
una nueva, sin borrar. El servicio valida que los integrantes tengan rol `PSIQUIATRA` o
`PSICOLOGO`, y que solo los integrantes del equipo de una internación puedan escribir sobre ella.
El médico de guardia solo interviene en la admisión (y, de forma excepcional, en la consulta de
guardia). Enfermería atiende a todos los pacientes internados del pabellón, por eso no tiene
asignación por internación: su acceso es por rol.

**Nunca DELETE, todo versionado.** `DIAGNOSTICO` e `INDICACION_MEDICA` tienen `id_..._anterior` y
un flag de vigencia/estado. Modificar un diagnóstico o una indicación crea un registro nuevo que
referencia al anterior (que pasa a `vigente = false` / `estado = MODIFICADA`), en vez de pisar el
dato. Ambos cambios se hacen en una única transacción. Lo mismo con `EVOLUCION` e
`id_evolucion_corregida`: una corrección es un nuevo registro que apunta al que corrige. Toda
corrección registra, además de autor y fecha, un `motivo_correccion` obligatorio. Las columnas
`id_..._anterior` son únicas, de modo que la cadena de versiones es lineal y no puede haber dos
reemplazos del mismo registro.

**Evolución con tres orígenes.** `EVOLUCION.tipo` distingue la evolución psiquiátrica, la
psicológica (ambas del equipo tratante) y la de enfermería (comportamiento diario). Las tres viven
en la misma tabla, con el mismo mecanismo de trazabilidad (autor + fecha + posibilidad de
corrección), formando una única línea de tiempo por internación. Es append-only: dos profesionales
pueden evolucionar a la vez sin pisarse. El servicio verifica que el `tipo` coincida con el rol del
autor.

**Consistencia y concurrencia.** La trazabilidad (autor y fecha de cada registro) permite saber
quién hizo qué y cuándo, pero no garantiza consistencia ante operaciones simultáneas. Esa
consistencia se garantiza en el backend:
- Las operaciones compuestas son transaccionales: alta de egreso + cambio de estado de la
  internación, y versionado (invalidar el registro anterior + crear el nuevo).
- Las entidades cuyo estado cambia (`internacion`, `diagnostico`, `indicacion_medica`,
  `permiso_salida`, `consulta_guardia_excepcion`) tienen una columna `version` para control de
  concurrencia optimista (`@Version` en JPA).
- Restricciones en la base: egreso único por internación, admisión única por internación y
  cadenas de versiones únicas.
- El usuario de base de datos de la aplicación no tiene permiso `DELETE`.

**Circuito de excepción guardia-enfermería.** Es un flujo distinto al de indicación normal del
equipo tratante, por eso es una entidad propia, `CONSULTA_GUARDIA_EXCEPCION`, con un ciclo
explícito: enfermería la crea en estado `SOLICITADA` (sin médico de guardia ni decisión) y el
médico de guardia la pasa a `RESUELTA` registrando su respuesta. Si decide medicar, esa consulta
genera (opcionalmente) una `INDICACION_MEDICA` con `origen = CONSULTA_GUARDIA`, así queda claro en
la auditoría que esa indicación no vino del circuito habitual del equipo tratante.

**Permiso de salida.** Distingue quién solicita (`id_profesional_solicitante`) de quién autoriza o
deniega (`id_profesional_resolutor`, nulo mientras el permiso está `SOLICITADO`).

**Egreso como entidad separada.** Podría ser solo un campo de fecha en `INTERNACION`, pero se lo
modeló como entidad con su propio autor, fecha y resumen. De esta manera se detalla el cierre de
la internación. Cada internación tiene a lo sumo un egreso, y crearlo y pasar la internación a
`DE_ALTA` es una única operación transaccional: no puede haber una internación dada de alta sin
egreso, ni un egreso asociado a una internación que sigue activa.

**Administración de medicación separada de la indicación.** `INDICACION_MEDICA` es lo que el
profesional ordena; `ADMINISTRACION_MEDICACION` es lo que enfermería efectivamente suministra.
Separarlas registra quién indicó y quién ejecutó, cada uno con su autor y timestamp.

**DNI opcional.** `PACIENTE.dni` es único pero admite nulo, porque puede no estar disponible al
momento de la admisión. La búsqueda de pacientes no debe depender exclusivamente del DNI.

**Auditoría.** En P0 la trazabilidad la dan el autor y la fecha de cada entidad. La tabla
`AUDITORIA` (bitácora transversal, que además puede registrar consultas de historiales y accesos)
queda como P1.

**Prioridades.** El núcleo del modelo es Paciente → Admisión → Internación → Evolución → Egreso →
Consulta histórica. Medicación, permisos de salida, consulta de guardia y auditoría están
modelados pero se implementan sobre ese núcleo (ver `docs/listado-modulos.md`).

## 3. Matriz de permisos

El acceso a los datos clínicos de una internación depende del rol y, para el equipo tratante, de
integrar el equipo de esa internación (lo verifica el servicio, no solo el rol). Enfermería accede
a todas las internaciones activas. El rol `ADMIN` gestiona usuarios y roles y no accede a datos
clínicos, por eso no figura en la matriz.

| Módulo / entidad | Médico de guardia | Psiquiatra (equipo) | Psicólogo (equipo) | Enfermería |
|---|---|---|---|---|
| Admisión de guardia (ingreso, entrevista, decisión) | Lee/Escribe | Lee | Lee | Lee |
| Internación (apertura y equipo inicial) | Lee/Escribe | Lee/Escribe (ajustes del equipo) | Lee/Escribe (ajustes del equipo) | Lee |
| Diagnóstico | — | Lee/Escribe | Lee/Escribe | Lee |
| Indicación médica | Escribe (solo en excepción) | Lee/Escribe | Lee | Lee |
| Administración de medicación | — | Lee | Lee | Lee/Escribe |
| Evolución psiquiátrica | — | Lee/Escribe | Lee | Lee |
| Evolución psicológica | — | Lee | Lee/Escribe | Lee |
| Evolución de enfermería (comportamiento) | — | Lee | Lee | Lee/Escribe |
| Permiso de salida | — | Lee/Escribe | Lee/Escribe | Lee |
| Egreso | — | Lee/Escribe | Lee/Escribe | Lee |
| Consulta guardia (excepción) | Lee/Escribe (responde) | Lee | Lee | Lee/Escribe (solicita) |
