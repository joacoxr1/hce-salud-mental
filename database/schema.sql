-- BASE DE DATOS Demo
-- Requiere MySQL 8.0.16+ (las restricciones CHECK no se aplican en versiones anteriores).
-- Las columnas `version` son para el control de concurrencia optimista (@Version en JPA).
-- Las tablas marcadas como P1 forman parte del modelo pero no del primer corte vertical.

CREATE TABLE paciente (
    id_paciente INT AUTO_INCREMENT PRIMARY KEY,
    nombre VARCHAR(100) NOT NULL,
    apellido VARCHAR(100) NOT NULL,
    dni VARCHAR(20) UNIQUE NULL,               -- opcional: puede no estar disponible al momento de la admisión
    fecha_nacimiento DATE NOT NULL,
    sexo VARCHAR(50),
    contacto_familiar VARCHAR(255),
    fecha_alta_registro DATETIME DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE rol (
    id_rol INT AUTO_INCREMENT PRIMARY KEY,
    nombre_rol ENUM('MEDICO_GUARDIA', 'PSIQUIATRA', 'PSICOLOGO', 'ENFERMERIA', 'ADMIN') NOT NULL,
    descripcion VARCHAR(255)
);

CREATE TABLE profesional (
    id_profesional INT AUTO_INCREMENT PRIMARY KEY,
    nombre VARCHAR(100) NOT NULL,
    apellido VARCHAR(100) NOT NULL,
    matricula VARCHAR(50) UNIQUE,
    id_rol INT NOT NULL,
    usuario VARCHAR(50) UNIQUE NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    activo BOOLEAN DEFAULT TRUE,
    FOREIGN KEY (id_rol) REFERENCES rol(id_rol)
);

-- Atención en guardia: ocurre antes de la internación y puede no derivar en una.
CREATE TABLE admision_guardia (
    id_admision INT AUTO_INCREMENT PRIMARY KEY,
    id_paciente INT NOT NULL,
    id_profesional INT NOT NULL,               -- médico de guardia que realiza la entrevista
    fecha_hora DATETIME DEFAULT CURRENT_TIMESTAMP,
    motivo_consulta TEXT,
    resumen_entrevista TEXT,
    decision ENUM('INTERNAR', 'NO_INTERNAR') NOT NULL,
    FOREIGN KEY (id_paciente) REFERENCES paciente(id_paciente),
    FOREIGN KEY (id_profesional) REFERENCES profesional(id_profesional)
);

-- Solo existe si la admisión decidió internar. Una admisión da lugar a lo sumo a una internación.
CREATE TABLE internacion (
    id_internacion INT AUTO_INCREMENT PRIMARY KEY,
    id_admision INT NOT NULL UNIQUE,
    fecha_ingreso DATETIME DEFAULT CURRENT_TIMESTAMP,
    estado ENUM('INTERNADO', 'DE_ALTA') NOT NULL DEFAULT 'INTERNADO',
    version INT NOT NULL DEFAULT 0,
    FOREIGN KEY (id_admision) REFERENCES admision_guardia(id_admision)
);

-- Equipo tratante de cada internación (psiquiatras y psicólogos).
-- Cambios de integrantes: se cierra fecha_hasta y se agrega una fila nueva; no se borra.
-- El servicio valida que id_profesional tenga rol PSIQUIATRA o PSICOLOGO.
CREATE TABLE equipo_tratante (
    id_equipo_tratante INT AUTO_INCREMENT PRIMARY KEY,
    id_internacion INT NOT NULL,
    id_profesional INT NOT NULL,
    fecha_desde DATETIME DEFAULT CURRENT_TIMESTAMP,
    fecha_hasta DATETIME NULL,
    FOREIGN KEY (id_internacion) REFERENCES internacion(id_internacion),
    FOREIGN KEY (id_profesional) REFERENCES profesional(id_profesional)
);

CREATE TABLE diagnostico (
    id_diagnostico INT AUTO_INCREMENT PRIMARY KEY,
    id_internacion INT NOT NULL,
    id_profesional INT NOT NULL,
    fecha DATETIME DEFAULT CURRENT_TIMESTAMP,
    descripcion TEXT NOT NULL,
    vigente BOOLEAN DEFAULT TRUE,
    id_diagnostico_anterior INT NULL UNIQUE,   -- UNIQUE: la cadena de versiones es lineal
    motivo_correccion TEXT NULL,               -- obligatorio cuando reemplaza a un diagnóstico anterior
    version INT NOT NULL DEFAULT 0,
    FOREIGN KEY (id_internacion) REFERENCES internacion(id_internacion),
    FOREIGN KEY (id_profesional) REFERENCES profesional(id_profesional),
    FOREIGN KEY (id_diagnostico_anterior) REFERENCES diagnostico(id_diagnostico),
    CHECK (id_diagnostico_anterior IS NULL OR motivo_correccion IS NOT NULL)
);

-- P1
CREATE TABLE indicacion_medica (
    id_indicacion INT AUTO_INCREMENT PRIMARY KEY,
    id_internacion INT NOT NULL,
    id_profesional INT NOT NULL,
    fecha_indicacion DATETIME DEFAULT CURRENT_TIMESTAMP,
    droga VARCHAR(100) NOT NULL,
    dosis VARCHAR(100) NOT NULL,
    frecuencia VARCHAR(100) NOT NULL,
    via_administracion VARCHAR(100),
    estado ENUM('ACTIVA', 'MODIFICADA', 'SUSPENDIDA') DEFAULT 'ACTIVA',
    id_indicacion_anterior INT NULL UNIQUE,    -- UNIQUE: la cadena de versiones es lineal
    motivo_correccion TEXT NULL,               -- obligatorio al modificar (nuevo registro) o suspender
    origen ENUM('EQUIPO_TRATANTE', 'CONSULTA_GUARDIA') NOT NULL,
    version INT NOT NULL DEFAULT 0,
    FOREIGN KEY (id_internacion) REFERENCES internacion(id_internacion),
    FOREIGN KEY (id_profesional) REFERENCES profesional(id_profesional),
    FOREIGN KEY (id_indicacion_anterior) REFERENCES indicacion_medica(id_indicacion),
    CHECK (id_indicacion_anterior IS NULL OR motivo_correccion IS NOT NULL)
);

-- P1
CREATE TABLE administracion_medicacion (
    id_administracion INT AUTO_INCREMENT PRIMARY KEY,
    id_indicacion INT NOT NULL,
    id_profesional INT NOT NULL,               -- enfermería
    fecha_hora DATETIME DEFAULT CURRENT_TIMESTAMP,
    administrada BOOLEAN NOT NULL,
    observaciones TEXT,
    FOREIGN KEY (id_indicacion) REFERENCES indicacion_medica(id_indicacion),
    FOREIGN KEY (id_profesional) REFERENCES profesional(id_profesional)
);

-- Registro append-only: una corrección es una evolución nueva que apunta a la anterior.
CREATE TABLE evolucion (
    id_evolucion INT AUTO_INCREMENT PRIMARY KEY,
    id_internacion INT NOT NULL,
    id_profesional INT NOT NULL,
    tipo ENUM('PSIQUIATRICA', 'PSICOLOGICA', 'ENFERMERIA') NOT NULL,
    fecha_hora DATETIME DEFAULT CURRENT_TIMESTAMP,
    contenido TEXT NOT NULL,
    id_evolucion_corregida INT NULL UNIQUE,    -- UNIQUE: una evolución se corrige a lo sumo una vez
    motivo_correccion TEXT NULL,               -- obligatorio cuando corrige una evolución anterior
    FOREIGN KEY (id_internacion) REFERENCES internacion(id_internacion),
    FOREIGN KEY (id_profesional) REFERENCES profesional(id_profesional),
    FOREIGN KEY (id_evolucion_corregida) REFERENCES evolucion(id_evolucion),
    CHECK (id_evolucion_corregida IS NULL OR motivo_correccion IS NOT NULL)
);

-- P1
CREATE TABLE permiso_salida (
    id_permiso INT AUTO_INCREMENT PRIMARY KEY,
    id_internacion INT NOT NULL,
    id_profesional_solicitante INT NOT NULL,
    id_profesional_resolutor INT NULL,         -- quien autoriza o deniega; NULL mientras está SOLICITADO
    fecha_solicitud DATETIME DEFAULT CURRENT_TIMESTAMP,
    fecha_resolucion DATETIME NULL,
    condiciones TEXT,
    estado ENUM('SOLICITADO', 'AUTORIZADO', 'DENEGADO', 'USADO') NOT NULL DEFAULT 'SOLICITADO',
    version INT NOT NULL DEFAULT 0,
    FOREIGN KEY (id_internacion) REFERENCES internacion(id_internacion),
    FOREIGN KEY (id_profesional_solicitante) REFERENCES profesional(id_profesional),
    FOREIGN KEY (id_profesional_resolutor) REFERENCES profesional(id_profesional),
    CHECK (estado = 'SOLICITADO' OR (id_profesional_resolutor IS NOT NULL AND fecha_resolucion IS NOT NULL))
);

-- P1
-- Ciclo: enfermería solicita (SOLICITADA) y el médico de guardia responde (RESUELTA).
CREATE TABLE consulta_guardia_excepcion (
    id_consulta INT AUTO_INCREMENT PRIMARY KEY,
    id_internacion INT NOT NULL,
    id_profesional_enfermeria INT NOT NULL,
    id_profesional_guardia INT NULL,           -- NULL hasta que la consulta se resuelve
    fecha_hora_solicitud DATETIME DEFAULT CURRENT_TIMESTAMP,
    fecha_hora_respuesta DATETIME NULL,
    motivo TEXT NOT NULL,
    decision TEXT NULL,
    estado ENUM('SOLICITADA', 'RESUELTA') NOT NULL DEFAULT 'SOLICITADA',
    id_indicacion_generada INT NULL,
    version INT NOT NULL DEFAULT 0,
    FOREIGN KEY (id_internacion) REFERENCES internacion(id_internacion),
    FOREIGN KEY (id_profesional_enfermeria) REFERENCES profesional(id_profesional),
    FOREIGN KEY (id_profesional_guardia) REFERENCES profesional(id_profesional),
    FOREIGN KEY (id_indicacion_generada) REFERENCES indicacion_medica(id_indicacion),
    CHECK (
        (estado = 'SOLICITADA' AND id_profesional_guardia IS NULL AND decision IS NULL AND fecha_hora_respuesta IS NULL)
        OR
        (estado = 'RESUELTA' AND id_profesional_guardia IS NOT NULL AND decision IS NOT NULL AND fecha_hora_respuesta IS NOT NULL)
    )
);

-- Una internación tiene a lo sumo un egreso.
-- Crear el egreso y pasar internacion.estado a 'DE_ALTA' se hace en una única transacción.
CREATE TABLE egreso (
    id_egreso INT AUTO_INCREMENT PRIMARY KEY,
    id_internacion INT NOT NULL UNIQUE,
    id_profesional INT NOT NULL,
    fecha_egreso DATETIME DEFAULT CURRENT_TIMESTAMP,
    motivo_egreso TEXT NOT NULL,
    indicaciones_post_alta TEXT,
    FOREIGN KEY (id_internacion) REFERENCES internacion(id_internacion),
    FOREIGN KEY (id_profesional) REFERENCES profesional(id_profesional)
);

-- P1: bitácora transversal. En P0 la trazabilidad la dan el autor y la fecha de cada entidad.
CREATE TABLE auditoria (
    id_auditoria INT AUTO_INCREMENT PRIMARY KEY,
    id_profesional INT NULL,                   -- NULL para eventos sin usuario (p. ej. login fallido)
    entidad VARCHAR(50) NOT NULL,
    id_entidad INT NULL,
    accion ENUM('CREATE', 'UPDATE_LOGICO', 'CONSULTA', 'LOGIN', 'LOGIN_FALLIDO') NOT NULL,
    fecha_hora DATETIME DEFAULT CURRENT_TIMESTAMP,
    detalle TEXT,
    FOREIGN KEY (id_profesional) REFERENCES profesional(id_profesional)
);
