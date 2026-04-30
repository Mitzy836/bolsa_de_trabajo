-- =============================================
-- BOLSA DE TRABAJO UT DE LA COSTA
-- Esquema de Base de Datos (PostgreSQL 16)
-- =============================================

-- -----------------------------------------------
-- 1. TABLA DE USUARIOS (Acceso común)
-- Modificación: fecha/hora separados
-- -----------------------------------------------
CREATE TABLE usuarios (
    id_usuario      SERIAL PRIMARY KEY,
    email           VARCHAR(100) UNIQUE NOT NULL,
    password_hash   VARCHAR(255) NOT NULL,
    rol             VARCHAR(20) NOT NULL CHECK (rol IN ('egresado','empresa','admin')),
    activo          BOOLEAN DEFAULT true,
    fecha_registro  DATE DEFAULT CURRENT_DATE,   -- Fecha de creación
    hora_registro   TIME DEFAULT CURRENT_TIME    -- Hora de creación
);

-- -----------------------------------------------
-- 2. TABLA DE EGRESADOS
-- Modificaciones:
--   - Nombre desglosado (nombre, apellido_paterno, apellido_materno)
--   - Campo contratado (booleano)
--   - Relación con tabla certificación (no se requiere campo extra)
-- -----------------------------------------------
CREATE TABLE egresados (
    id_egresado         SERIAL PRIMARY KEY,
    id_usuario          INT NOT NULL REFERENCES usuarios(id_usuario) ON DELETE CASCADE,
    matricula           VARCHAR(20) UNIQUE NOT NULL,
    nombre              VARCHAR(80) NOT NULL,                -- Nombre(s)
    apellido_paterno    VARCHAR(80) NOT NULL,                -- Apellido paterno
    apellido_materno    VARCHAR(80),                         -- Apellido materno (opcional)
    carrera             VARCHAR(100) NOT NULL,
    anio_egreso         INT,
    promedio_general    DECIMAL(4,2),
    cv_url              TEXT,                                -- Ruta al archivo CV (PDF)
    habilidades_tecnicas TEXT[],                              -- Arreglo de habilidades (ej. {'Python','SQL'})
    ubicacion           VARCHAR(100),
    disponible          BOOLEAN DEFAULT true,
    contratado          BOOLEAN DEFAULT false                -- Indica si actualmente tiene empleo
);

-- -----------------------------------------------
-- 3. TABLA DE EMPRESAS
-- Los campos de fecha no tienen hora (solo fechas)
-- -----------------------------------------------
CREATE TABLE empresas (
    id_empresa          SERIAL PRIMARY KEY,
    id_usuario          INT NOT NULL REFERENCES usuarios(id_usuario) ON DELETE CASCADE,
    razon_social        VARCHAR(200) NOT NULL,
    rfc                 VARCHAR(13) UNIQUE,
    sector              VARCHAR(100),
    ubicacion_empresa   VARCHAR(150),
    convenio_activo     BOOLEAN DEFAULT false,
    fecha_convenio      DATE,                               -- Fecha de firma del convenio
    vigencia_convenio   DATE,                               -- Fecha de vencimiento
    telefono_contacto   VARCHAR(20)
);

-- -----------------------------------------------
-- 4. TABLA DE ADMINISTRADORES (UT)
-- -----------------------------------------------
CREATE TABLE administradores (
    id_admin        SERIAL PRIMARY KEY,
    id_usuario      INT NOT NULL REFERENCES usuarios(id_usuario) ON DELETE CASCADE,
    nombre          VARCHAR(100),
    departamento    VARCHAR(80)
);

-- -----------------------------------------------
-- 5. TABLA DE VACANTES
-- Modificación: fecha/hora de publicación separados
--   fecha_cierre permanece como solo fecha
-- -----------------------------------------------
CREATE TABLE vacantes (
    id_vacante          SERIAL PRIMARY KEY,
    id_empresa          INT REFERENCES empresas(id_empresa), -- NULL si es vacante externa
    titulo_puesto       VARCHAR(150) NOT NULL,
    descripcion         TEXT,
    area_especialidad   VARCHAR(100),
    ubicacion_vacante   VARCHAR(150),
    tipo_contrato       VARCHAR(50),
    salario_min         DECIMAL(10,2),
    salario_max         DECIMAL(10,2),
    fecha_publicacion   DATE DEFAULT CURRENT_DATE,          -- Día de publicación
    hora_publicacion    TIME DEFAULT CURRENT_TIME,          -- Hora de publicación
    fecha_cierre        DATE,                               -- Fecha límite (sin hora)
    estatus             VARCHAR(20) DEFAULT 'activa',
    origen              VARCHAR(20) DEFAULT 'interna',
    id_externo          VARCHAR(50)                         -- ID en sistema externo (API)
);

-- -----------------------------------------------
-- 6. PERFIL IDEAL DE LA VACANTE (Benchmark)
-- -----------------------------------------------
CREATE TABLE perfil_ideal_vacante (
    id_perfil_ideal         SERIAL PRIMARY KEY,
    id_vacante              INT UNIQUE NOT NULL REFERENCES vacantes(id_vacante) ON DELETE CASCADE,
    puntaje_psicometrico_min INT CHECK (puntaje_psicometrico_min BETWEEN 0 AND 100),
    puntaje_cognitivo_min   INT CHECK (puntaje_cognitivo_min BETWEEN 0 AND 100),
    puntaje_tecnico_min     INT CHECK (puntaje_tecnico_min BETWEEN 0 AND 100),
    puntaje_proyectivo_min  INT CHECK (puntaje_proyectivo_min BETWEEN 0 AND 100),
    habilidades_requeridas  TEXT[],                          -- Habilidades específicas requeridas
    anios_experiencia       INT
);

-- -----------------------------------------------
-- 7. CATEGORÍAS DE PRUEBA (4 dimensiones fijas)
-- -----------------------------------------------
CREATE TABLE categorias_prueba (
    id_categoria    SERIAL PRIMARY KEY,
    nombre          VARCHAR(50) UNIQUE NOT NULL,   -- Psicométricas, Cognitivas, Técnicas, Proyectivas
    descripcion     TEXT
);

-- -----------------------------------------------
-- 8. PRUEBAS (Exámenes estandarizados)
-- -----------------------------------------------
CREATE TABLE pruebas (
    id_prueba           SERIAL PRIMARY KEY,
    id_categoria        INT NOT NULL REFERENCES categorias_prueba(id_categoria),
    titulo              VARCHAR(150) NOT NULL,
    creado_por          INT REFERENCES usuarios(id_usuario),  -- Admin o empresa que la diseñó
    tiempo_limite_min   INT,                                  -- Minutos para completarla
    activo              BOOLEAN DEFAULT true
);

-- -----------------------------------------------
-- 9. PREGUNTAS DE LAS PRUEBAS
-- -----------------------------------------------
CREATE TABLE preguntas (
    id_pregunta         SERIAL PRIMARY KEY,
    id_prueba           INT NOT NULL REFERENCES pruebas(id_prueba) ON DELETE CASCADE,
    enunciado           TEXT NOT NULL,
    tipo_pregunta       VARCHAR(20) CHECK (tipo_pregunta IN ('opcion_multiple','verdadero_falso','escala')),
    opciones            JSONB,                                -- Opciones si aplica
    respuesta_correcta  VARCHAR(5),                           -- Clave de la opción correcta
    peso                DECIMAL(3,2) DEFAULT 1.00
);

-- -----------------------------------------------
-- 10. EVALUACIONES (Asignación de una prueba a un egresado)
-- Modificación: fechas/horas separadas en asignación, inicio y fin
-- -----------------------------------------------
CREATE TABLE evaluaciones (
    id_evaluacion       SERIAL PRIMARY KEY,
    id_egresado         INT NOT NULL REFERENCES egresados(id_egresado),
    id_prueba           INT NOT NULL REFERENCES pruebas(id_prueba),
    id_vacante          INT REFERENCES vacantes(id_vacante),   -- Si fue por postulación
    fecha_asignacion    DATE DEFAULT CURRENT_DATE,            -- Día en que se asignó
    hora_asignacion     TIME DEFAULT CURRENT_TIME,            -- Hora de asignación
    fecha_inicio        DATE,                                 -- Día en que el egresado comenzó
    hora_inicio         TIME,                                 -- Hora de inicio
    fecha_fin           DATE,                                 -- Día de finalización
    hora_fin            TIME,                                 -- Hora de finalización
    puntaje_total       DECIMAL(5,2),                         -- Puntaje obtenido (0-100)
    percentil           INT,                                  -- Percentil respecto al grupo
    estatus             VARCHAR(20) DEFAULT 'pendiente' CHECK (estatus IN ('pendiente','en_progreso','completada'))
);

-- -----------------------------------------------
-- 11. RESPUESTAS DE EVALUACIÓN
-- -----------------------------------------------
CREATE TABLE respuestas_evaluacion (
    id_respuesta    SERIAL PRIMARY KEY,
    id_evaluacion   INT NOT NULL REFERENCES evaluaciones(id_evaluacion) ON DELETE CASCADE,
    id_pregunta     INT NOT NULL REFERENCES preguntas(id_pregunta),
    respuesta_dada  VARCHAR(255),
    es_correcta     BOOLEAN,
    puntaje_obtenido DECIMAL(4,2)
);

-- -----------------------------------------------
-- 12. POSTULACIONES (Candidaturas a vacantes)
-- Modificación: fecha/hora de postulación separados
-- -----------------------------------------------
CREATE TABLE postulaciones (
    id_postulacion          SERIAL PRIMARY KEY,
    id_egresado             INT NOT NULL REFERENCES egresados(id_egresado),
    id_vacante              INT NOT NULL REFERENCES vacantes(id_vacante),
    fecha_postulacion       DATE DEFAULT CURRENT_DATE,
    hora_postulacion        TIME DEFAULT CURRENT_TIME,
    estatus                 VARCHAR(20) DEFAULT 'pendiente' CHECK (estatus IN ('pendiente','revisado','entrevista','contratado','rechazado')),
    porcentaje_coincidencia DECIMAL(5,2),                     -- Calculado por el sistema
    id_evaluacion_asociada  INT REFERENCES evaluaciones(id_evaluacion)  -- Evaluación requerida (opcional)
);

-- -----------------------------------------------
-- 13. RESULTADOS AGREGADOS POR DIMENSIÓN (por egresado)
-- Modificación: fecha/hora de última actualización separados
-- -----------------------------------------------
CREATE TABLE resultados_dimensiones (
    id_resultado        SERIAL PRIMARY KEY,
    id_egresado         INT NOT NULL REFERENCES egresados(id_egresado),
    id_categoria        INT NOT NULL REFERENCES categorias_prueba(id_categoria),
    puntaje_promedio    DECIMAL(5,2),                         -- Promedio en esa dimensión
    fecha_actualizacion DATE DEFAULT CURRENT_DATE,
    hora_actualizacion  TIME DEFAULT CURRENT_TIME
);

-- -----------------------------------------------
-- 14. TABLA DE CERTIFICACIONES (Nueva)
-- Guarda las certificaciones externas del egresado.
-- El archivo se almacena en Google Drive y aquí solo la URL.
-- -----------------------------------------------
CREATE TABLE certificacion (
    id_certificado  SERIAL PRIMARY KEY,
    id_egresado     INT NOT NULL REFERENCES egresados(id_egresado) ON DELETE CASCADE,
    url_certificado TEXT NOT NULL                           -- Enlace público/privado al archivo en Drive
);

-- =============================================
-- COMENTARIOS FINALES
-- =============================================
-- - Todas las fechas y horas están en columnas independientes (DATE y TIME).
-- - La tabla certificacion puede extenderse con campos como nombre, institución, fecha,
--   pero con estos tres cumple el requisito mínimo solicitado.
-- - El campo contratado en egresados se activa al alcanzar el estatus 'contratado'
--   en una postulación (puede ser mediante trigger o lógica de aplicación).