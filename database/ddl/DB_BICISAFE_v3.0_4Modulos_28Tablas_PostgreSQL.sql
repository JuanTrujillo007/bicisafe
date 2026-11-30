/* ============================================================================
   PROYECTO: BiciSafe - Plataforma Web Progresiva de Enrutamiento Seguro
   BASE DE DATOS: bicisafe_db (PostgreSQL 15+ con extension PostGIS)
   ESTRUCTURA: 28 Tablas distribuidas en 4 Modulos Funcionales
   ============================================================================ */

-- Nota: Si ejecutas desde pgAdmin o DBeaver dentro de una base ya creada,
-- omite las siguientes 3 lineas y comienza desde CREATE EXTENSION.
DROP DATABASE IF EXISTS bicisafe_db;
CREATE DATABASE bicisafe_db WITH ENCODING = 'UTF8';
\c bicisafe_db;

CREATE EXTENSION IF NOT EXISTS postgis;

/* ============================================================================
   MODULO 1: USUARIOS, SEGURIDAD Y AUDITORIA (7 TABLAS)
   ============================================================================ */

CREATE TABLE rol (
    id_rol      SERIAL       PRIMARY KEY,
    nombre      VARCHAR(30)  NOT NULL,
    descripcion VARCHAR(200),
    CONSTRAINT uq_rol_nombre UNIQUE (nombre)
);

CREATE TABLE estado_usuario (
    id_estado   SERIAL       PRIMARY KEY,
    nombre      VARCHAR(30)  NOT NULL,
    descripcion VARCHAR(200),
    CONSTRAINT uq_estado_usuario_nombre UNIQUE (nombre)
);

CREATE TABLE tipo_accion_log (
    id_tipo_accion SERIAL       PRIMARY KEY,
    nombre         VARCHAR(50)  NOT NULL,
    descripcion    VARCHAR(200),
    CONSTRAINT uq_tipo_accion_log_nombre UNIQUE (nombre)
);

CREATE TABLE usuario (
    id_usuario          SERIAL       PRIMARY KEY,
    primer_nombre       VARCHAR(50)  NOT NULL,
    segundo_nombre      VARCHAR(50),
    primer_apellido     VARCHAR(50)  NOT NULL,
    segundo_apellido    VARCHAR(50),
    telefono            VARCHAR(20),
    correo              VARCHAR(150),
    contrasena_cifrada  VARCHAR(255) NOT NULL,
    id_rol              INT          NOT NULL DEFAULT 1,
    id_estado           INT          NOT NULL DEFAULT 1,
    esta_verificado     BOOLEAN      NOT NULL DEFAULT FALSE,
    fecha_registro      TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    fecha_ultimo_acceso TIMESTAMP    NULL,
    CONSTRAINT uq_usuario_telefono  UNIQUE (telefono),
    CONSTRAINT uq_usuario_correo    UNIQUE (correo),
    CONSTRAINT chk_usuario_contacto CHECK (telefono IS NOT NULL OR correo IS NOT NULL),
    CONSTRAINT fk_usuario_rol       FOREIGN KEY (id_rol)    REFERENCES rol(id_rol),
    CONSTRAINT fk_usuario_estado    FOREIGN KEY (id_estado) REFERENCES estado_usuario(id_estado)
);

CREATE TABLE otp_usuario (
    id_otp           SERIAL       PRIMARY KEY,
    id_usuario       INT          NOT NULL,
    codigo_cifrado   VARCHAR(255) NOT NULL,
    proposito        VARCHAR(40)  NOT NULL,
    fecha_creacion   TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    fecha_expiracion TIMESTAMP    NOT NULL,
    usado            BOOLEAN      NOT NULL DEFAULT FALSE,
    CONSTRAINT chk_otp_fechas      CHECK (fecha_expiracion > fecha_creacion),
    CONSTRAINT fk_otp_usuario      FOREIGN KEY (id_usuario) REFERENCES usuario(id_usuario) ON DELETE CASCADE
);

CREATE TABLE suscripcion_push (
    id_suscripcion   SERIAL       PRIMARY KEY,
    id_usuario       INT          NOT NULL,
    url_destino_push VARCHAR(500) NOT NULL,
    llave_p256dh     VARCHAR(255) NOT NULL,
    llave_auth       VARCHAR(255) NOT NULL,
    dispositivo_info VARCHAR(150),
    activa           BOOLEAN      NOT NULL DEFAULT TRUE,
    fecha_registro   TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_suscripcion_destino UNIQUE (url_destino_push),
    CONSTRAINT fk_suscripcion_usuario FOREIGN KEY (id_usuario) REFERENCES usuario(id_usuario) ON DELETE CASCADE
);

CREATE TABLE log_auditoria (
    id_log               BIGSERIAL    PRIMARY KEY,
    id_usuario           INT          NULL,
    id_tipo_accion       INT          NOT NULL,
    tabla_afectada       VARCHAR(60)  NOT NULL,
    id_registro_afectado INT          NULL,
    detalle_cambio       TEXT         NULL,
    direccion_ip         VARCHAR(45)  NULL,
    fecha_evento         TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_log_usuario     FOREIGN KEY (id_usuario)     REFERENCES usuario(id_usuario) ON DELETE SET NULL,
    CONSTRAINT fk_log_tipo_accion FOREIGN KEY (id_tipo_accion) REFERENCES tipo_accion_log(id_tipo_accion)
);

/* ============================================================================
   MODULO 2: ENRUTAMIENTO, CARTOGRAFIA Y PREFERENCIAS (11 TABLAS)
   ============================================================================ */

CREATE TABLE tipo_ruta (
    id_tipo_ruta SERIAL       PRIMARY KEY,
    nombre       VARCHAR(30)  NOT NULL,
    descripcion  VARCHAR(200),
    CONSTRAINT uq_tipo_ruta_nombre UNIQUE (nombre)
);

CREATE TABLE estado_trayecto (
    id_estado   SERIAL       PRIMARY KEY,
    nombre      VARCHAR(30)  NOT NULL,
    descripcion VARCHAR(200),
    CONSTRAINT uq_estado_trayecto_nombre UNIQUE (nombre)
);

CREATE TABLE trayecto (
    id_trayecto           SERIAL                  PRIMARY KEY,
    id_usuario            INT                     NOT NULL,
    id_tipo_ruta          INT                     NOT NULL DEFAULT 1,
    distancia_kilometros  DECIMAL(10,3),
    duracion_minutos      DECIMAL(10,2),
    indice_riesgo_evitado DECIMAL(10,4)           DEFAULT 0,
    punto_origen          GEOMETRY(Point, 4326)     NOT NULL,
    punto_destino         GEOMETRY(Point, 4326)     NOT NULL,
    ruta_geometria        GEOMETRY(LineString, 4326) NOT NULL,
    fecha_inicio          TIMESTAMP               NOT NULL DEFAULT CURRENT_TIMESTAMP,
    fecha_fin             TIMESTAMP               NULL,
    id_estado             INT                     NOT NULL DEFAULT 1,
    valoracion            SMALLINT,
    nota_valoracion       VARCHAR(500),
    CONSTRAINT chk_trayecto_valoracion CHECK (valoracion BETWEEN 1 AND 5),
    CONSTRAINT chk_trayecto_fechas     CHECK (fecha_fin IS NULL OR fecha_fin >= fecha_inicio),
    CONSTRAINT fk_trayecto_usuario     FOREIGN KEY (id_usuario)   REFERENCES usuario(id_usuario),
    CONSTRAINT fk_trayecto_tipo_ruta   FOREIGN KEY (id_tipo_ruta) REFERENCES tipo_ruta(id_tipo_ruta),
    CONSTRAINT fk_trayecto_estado      FOREIGN KEY (id_estado)    REFERENCES estado_trayecto(id_estado)
);

CREATE TABLE punto_paso (
    id_punto_paso     SERIAL              PRIMARY KEY,
    id_trayecto       INT                 NOT NULL,
    orden_secuencia   SMALLINT            NOT NULL,
    nombre_referencia VARCHAR(120),
    ubicacion         GEOMETRY(Point, 4326) NOT NULL,
    CONSTRAINT uq_punto_paso_orden    UNIQUE (id_trayecto, orden_secuencia),
    CONSTRAINT chk_punto_paso_orden   CHECK (orden_secuencia >= 1),
    CONSTRAINT fk_punto_paso_trayecto FOREIGN KEY (id_trayecto) REFERENCES trayecto(id_trayecto) ON DELETE CASCADE
);

CREATE TABLE tipo_via (
    id_tipo_via SERIAL       PRIMARY KEY,
    nombre      VARCHAR(50)  NOT NULL,
    descripcion VARCHAR(200),
    CONSTRAINT uq_tipo_via_nombre UNIQUE (nombre)
);

CREATE TABLE nodo_vial (
    id_nodo   SERIAL              PRIMARY KEY,
    ubicacion GEOMETRY(Point, 4326) NOT NULL
);

CREATE TABLE tramo_vial (
    id_tramo              SERIAL                   PRIMARY KEY,
    nombre_via            VARCHAR(200),
    id_tipo_via           INT                      NOT NULL DEFAULT 1,
    iluminacion           BOOLEAN                  NOT NULL DEFAULT FALSE,
    indice_riesgo         DECIMAL(5,4)             NOT NULL DEFAULT 0.5,
    altitud_inicio_metros DECIMAL(8,2),
    altitud_fin_metros    DECIMAL(8,2),
    geometria             GEOMETRY(LineString, 4326) NOT NULL,
    nodo_origen           INT,
    nodo_destino          INT,
    x1                    DOUBLE PRECISION,
    y1                    DOUBLE PRECISION,
    x2                    DOUBLE PRECISION,
    y2                    DOUBLE PRECISION,
    costo_base            DOUBLE PRECISION         NOT NULL DEFAULT 1.0,
    costo_reverso         DOUBLE PRECISION         NOT NULL DEFAULT 1.0,
    CONSTRAINT chk_tramo_vial_riesgo      CHECK (indice_riesgo BETWEEN 0 AND 1),
    CONSTRAINT fk_tramo_vial_tipo_via     FOREIGN KEY (id_tipo_via)  REFERENCES tipo_via(id_tipo_via),
    CONSTRAINT fk_tramo_vial_nodo_origen  FOREIGN KEY (nodo_origen)  REFERENCES nodo_vial(id_nodo),
    CONSTRAINT fk_tramo_vial_nodo_destino FOREIGN KEY (nodo_destino) REFERENCES nodo_vial(id_nodo)
);

CREATE TABLE tipo_capa (
    id_tipo_capa SERIAL       PRIMARY KEY,
    nombre       VARCHAR(50)  NOT NULL,
    descripcion  VARCHAR(200),
    CONSTRAINT uq_tipo_capa_nombre UNIQUE (nombre)
);

CREATE TABLE capa_geografica (
    id_capa                SERIAL       PRIMARY KEY,
    nombre                 VARCHAR(100) NOT NULL,
    id_tipo_capa           INT          NOT NULL,
    fuente_datos           VARCHAR(150),
    url_archivo_geografico VARCHAR(500),
    activa                 BOOLEAN      NOT NULL DEFAULT TRUE,
    fecha_actualizacion    TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_capa_tipo_capa FOREIGN KEY (id_tipo_capa) REFERENCES tipo_capa(id_tipo_capa)
);

CREATE TABLE estilo_mapa (
    id_estilo_mapa SERIAL       PRIMARY KEY,
    nombre         VARCHAR(40)  NOT NULL,
    url_mosaicos   VARCHAR(500),
    descripcion    VARCHAR(200),
    CONSTRAINT uq_estilo_mapa_nombre UNIQUE (nombre)
);

CREATE TABLE preferencia_mapa (
    id_usuario                INT     PRIMARY KEY,
    id_estilo_mapa            INT     NOT NULL DEFAULT 1,
    alertas_sonoras           BOOLEAN NOT NULL DEFAULT TRUE,
    radio_alerta_metros       INT     NOT NULL DEFAULT 250,
    mostrar_capa_criminalidad BOOLEAN NOT NULL DEFAULT TRUE,
    mostrar_capa_iluminacion  BOOLEAN NOT NULL DEFAULT TRUE,
    CONSTRAINT chk_preferencia_radio      CHECK (radio_alerta_metros BETWEEN 50 AND 2000),
    CONSTRAINT fk_preferencia_usuario     FOREIGN KEY (id_usuario)     REFERENCES usuario(id_usuario) ON DELETE CASCADE,
    CONSTRAINT fk_preferencia_estilo_mapa FOREIGN KEY (id_estilo_mapa) REFERENCES estilo_mapa(id_estilo_mapa)
);

/* ============================================================================
   MODULO 3: REPORTES COMUNITARIOS, VALIDACION Y BICICLETAS (8 TABLAS)
   ============================================================================ */

CREATE TABLE categoria_reporte (
    id_categoria SERIAL       PRIMARY KEY,
    nombre       VARCHAR(50)  NOT NULL,
    url_icono    VARCHAR(500),
    descripcion  VARCHAR(200),
    CONSTRAINT uq_categoria_reporte_nombre UNIQUE (nombre)
);

CREATE TABLE severidad_reporte (
    id_severidad SERIAL       PRIMARY KEY,
    nombre       VARCHAR(20)  NOT NULL,
    nivel_orden  SMALLINT     NOT NULL,
    descripcion  VARCHAR(200),
    CONSTRAINT uq_severidad_reporte_nombre UNIQUE (nombre),
    CONSTRAINT uq_severidad_reporte_orden  UNIQUE (nivel_orden),
    CONSTRAINT chk_severidad_reporte_orden CHECK (nivel_orden BETWEEN 1 AND 3)
);

CREATE TABLE estado_reporte (
    id_estado   SERIAL       PRIMARY KEY,
    nombre      VARCHAR(30)  NOT NULL,
    descripcion VARCHAR(200),
    CONSTRAINT uq_estado_reporte_nombre UNIQUE (nombre)
);

CREATE TABLE marca_bicicleta (
    id_marca SERIAL      PRIMARY KEY,
    nombre   VARCHAR(80) NOT NULL,
    CONSTRAINT uq_marca_bicicleta_nombre UNIQUE (nombre)
);

CREATE TABLE bicicleta (
    id_bicicleta   SERIAL       PRIMARY KEY,
    id_usuario     INT          NOT NULL,
    id_marca       INT          NOT NULL,
    modelo         VARCHAR(80),
    color          VARCHAR(50),
    numero_marco   VARCHAR(100),
    url_fotografia VARCHAR(500),
    fecha_registro TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_bicicleta_numero_marco UNIQUE (numero_marco),
    CONSTRAINT fk_bicicleta_usuario FOREIGN KEY (id_usuario) REFERENCES usuario(id_usuario) ON DELETE CASCADE,
    CONSTRAINT fk_bicicleta_marca   FOREIGN KEY (id_marca)   REFERENCES marca_bicicleta(id_marca)
);

CREATE TABLE reporte (
    id_reporte       SERIAL              PRIMARY KEY,
    id_usuario       INT                 NOT NULL,
    id_categoria     INT                 NOT NULL DEFAULT 1,
    id_severidad     INT                 NOT NULL DEFAULT 1,
    id_bicicleta     INT                 NULL,
    descripcion      VARCHAR(500),
    url_fotografia   VARCHAR(500),
    ubicacion        GEOMETRY(Point, 4326) NOT NULL,
    id_estado        INT                 NOT NULL DEFAULT 1,
    fecha_reporte    TIMESTAMP           NOT NULL DEFAULT CURRENT_TIMESTAMP,
    fecha_expiracion TIMESTAMP           NULL,
    fecha_moderacion TIMESTAMP           NULL,
    id_moderador     INT                 NULL,
    CONSTRAINT chk_reporte_fechas    CHECK (fecha_expiracion IS NULL OR fecha_expiracion > fecha_reporte),
    CONSTRAINT fk_reporte_usuario    FOREIGN KEY (id_usuario)   REFERENCES usuario(id_usuario),
    CONSTRAINT fk_reporte_categoria  FOREIGN KEY (id_categoria) REFERENCES categoria_reporte(id_categoria),
    CONSTRAINT fk_reporte_severidad  FOREIGN KEY (id_severidad) REFERENCES severidad_reporte(id_severidad),
    CONSTRAINT fk_reporte_bicicleta  FOREIGN KEY (id_bicicleta) REFERENCES bicicleta(id_bicicleta) ON DELETE SET NULL,
    CONSTRAINT fk_reporte_estado     FOREIGN KEY (id_estado)    REFERENCES estado_reporte(id_estado),
    CONSTRAINT fk_reporte_moderador  FOREIGN KEY (id_moderador) REFERENCES usuario(id_usuario)
);

CREATE TABLE tipo_voto (
    id_tipo_voto       SERIAL       PRIMARY KEY,
    nombre             VARCHAR(30)  NOT NULL,
    peso_confiabilidad SMALLINT     NOT NULL DEFAULT 1,
    descripcion        VARCHAR(200),
    CONSTRAINT uq_tipo_voto_nombre UNIQUE (nombre)
);

CREATE TABLE voto_reporte (
    id_voto      SERIAL    PRIMARY KEY,
    id_reporte   INT       NOT NULL,
    id_usuario   INT       NOT NULL,
    id_tipo_voto INT       NOT NULL,
    fecha_voto   TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_voto_reporte_usuario UNIQUE (id_reporte, id_usuario),
    CONSTRAINT fk_voto_reporte         FOREIGN KEY (id_reporte)   REFERENCES reporte(id_reporte) ON DELETE CASCADE,
    CONSTRAINT fk_voto_usuario         FOREIGN KEY (id_usuario)   REFERENCES usuario(id_usuario) ON DELETE CASCADE,
    CONSTRAINT fk_voto_tipo_voto       FOREIGN KEY (id_tipo_voto) REFERENCES tipo_voto(id_tipo_voto)
);

/* ============================================================================
   MODULO 4: GAMIFICACION Y RECOMPENSAS (2 TABLAS)
   ============================================================================ */

CREATE TABLE nivel (
    id_nivel       SERIAL       PRIMARY KEY,
    nombre         VARCHAR(80)  NOT NULL,
    descripcion    TEXT,
    puntos_minimos INT          NOT NULL DEFAULT 0,
    puntos_maximos INT,
    url_icono      VARCHAR(500),
    CONSTRAINT uq_nivel_nombre UNIQUE (nombre),
    CONSTRAINT chk_nivel_puntos
        CHECK (puntos_minimos >= 0
           AND (puntos_maximos IS NULL
                OR puntos_maximos > puntos_minimos))
);

CREATE TABLE gamificacion (
    id_usuario             INT           PRIMARY KEY,
    puntos_totales         INT           NOT NULL DEFAULT 0,
    racha_dias_actual      INT           NOT NULL DEFAULT 0,
    racha_dias_maxima      INT           NOT NULL DEFAULT 0,
    kilometros_totales     DECIMAL(12,3) NOT NULL DEFAULT 0,
    riesgo_evitado_total   DECIMAL(12,4) NOT NULL DEFAULT 0,
    fecha_ultima_actividad TIMESTAMP     NULL,
    CONSTRAINT fk_gamificacion_usuario FOREIGN KEY (id_usuario) REFERENCES usuario(id_usuario) ON DELETE CASCADE,
    CONSTRAINT chk_gamificacion_puntos CHECK (puntos_totales     >= 0),
    CONSTRAINT chk_gamificacion_racha  CHECK (racha_dias_actual  >= 0 AND racha_dias_maxima >= 0),
    CONSTRAINT chk_gamificacion_km     CHECK (kilometros_totales >= 0)
);

/* ============================================================================
   INDICES DE RENDIMIENTO E INDICES ESPACIALES (GiST)
   ============================================================================ */

CREATE INDEX idx_otp_usuario              ON otp_usuario      (id_usuario, usado);
CREATE INDEX idx_suscripcion_usuario      ON suscripcion_push (id_usuario, activa);
CREATE INDEX idx_log_auditoria_usuario    ON log_auditoria    (id_usuario);
CREATE INDEX idx_log_auditoria_accion     ON log_auditoria    (id_tipo_accion);
CREATE INDEX idx_log_auditoria_fecha      ON log_auditoria    (fecha_evento DESC);
CREATE INDEX idx_bicicleta_usuario        ON bicicleta        (id_usuario);
CREATE INDEX idx_bicicleta_marca          ON bicicleta        (id_marca);
CREATE INDEX idx_trayecto_usuario         ON trayecto         (id_usuario);
CREATE INDEX idx_trayecto_estado          ON trayecto         (id_estado);
CREATE INDEX idx_trayecto_fecha_inicio    ON trayecto         (fecha_inicio DESC);
CREATE INDEX idx_punto_paso_trayecto      ON punto_paso       (id_trayecto);
CREATE INDEX idx_tramo_vial_nodo_origen   ON tramo_vial       (nodo_origen);
CREATE INDEX idx_tramo_vial_nodo_destino  ON tramo_vial       (nodo_destino);
CREATE INDEX idx_capa_geografica_tipo     ON capa_geografica  (id_tipo_capa, activa);
CREATE INDEX idx_reporte_usuario          ON reporte          (id_usuario);
CREATE INDEX idx_reporte_estado           ON reporte          (id_estado);
CREATE INDEX idx_reporte_categoria        ON reporte          (id_categoria);
CREATE INDEX idx_reporte_severidad        ON reporte          (id_severidad);
CREATE INDEX idx_reporte_fecha            ON reporte          (fecha_reporte DESC);
CREATE INDEX idx_reporte_bicicleta        ON reporte          (id_bicicleta);
CREATE INDEX idx_reporte_expiracion       ON reporte          (fecha_expiracion, id_estado);
CREATE INDEX idx_voto_reporte_reporte     ON voto_reporte     (id_reporte);
CREATE INDEX idx_voto_reporte_usuario     ON voto_reporte     (id_usuario);

CREATE INDEX idx_reporte_ubicacion       ON reporte    USING GIST (ubicacion);
CREATE INDEX idx_trayecto_punto_origen   ON trayecto   USING GIST (punto_origen);
CREATE INDEX idx_trayecto_punto_destino  ON trayecto   USING GIST (punto_destino);
CREATE INDEX idx_trayecto_ruta_geometria ON trayecto   USING GIST (ruta_geometria);
CREATE INDEX idx_punto_paso_ubicacion    ON punto_paso USING GIST (ubicacion);
CREATE INDEX idx_tramo_vial_geometria    ON tramo_vial USING GIST (geometria);
CREATE INDEX idx_nodo_vial_ubicacion     ON nodo_vial  USING GIST (ubicacion);

/* ============================================================================
   FUNCION Y DISPARADORES DE TOPOLOGIA ESPACIAL EN TRAMO_VIAL (PL/pgSQL)
   ============================================================================ */

CREATE OR REPLACE FUNCTION fn_tramo_vial_extremos()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.geometria IS NOT NULL THEN
        NEW.x1 := ST_X(ST_StartPoint(NEW.geometria));
        NEW.y1 := ST_Y(ST_StartPoint(NEW.geometria));
        NEW.x2 := ST_X(ST_EndPoint(NEW.geometria));
        NEW.y2 := ST_Y(ST_EndPoint(NEW.geometria));
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_tramo_vial_extremos_insert
BEFORE INSERT ON tramo_vial
FOR EACH ROW
EXECUTE FUNCTION fn_tramo_vial_extremos();

CREATE TRIGGER trg_tramo_vial_extremos_update
BEFORE UPDATE ON tramo_vial
FOR EACH ROW
EXECUTE FUNCTION fn_tramo_vial_extremos();

/* ============================================================================
   VISTAS ANALITICAS
   ============================================================================ */

CREATE OR REPLACE VIEW vista_trayecto_completo AS
SELECT
    trayecto.id_trayecto,
    trayecto.id_usuario,
    trayecto.id_tipo_ruta,
    trayecto.distancia_kilometros,
    trayecto.duracion_minutos,
    trayecto.indice_riesgo_evitado,
    ST_Y(trayecto.punto_origen)           AS origen_latitud,
    ST_X(trayecto.punto_origen)           AS origen_longitud,
    ST_Y(trayecto.punto_destino)          AS destino_latitud,
    ST_X(trayecto.punto_destino)          AS destino_longitud,
    ST_AsGeoJSON(trayecto.ruta_geometria) AS ruta_formato_geografico,
    trayecto.fecha_inicio,
    trayecto.fecha_fin,
    trayecto.id_estado,
    trayecto.valoracion,
    trayecto.nota_valoracion,
    CASE
        WHEN trayecto.duracion_minutos > 0
        THEN ROUND((trayecto.distancia_kilometros / (trayecto.duracion_minutos / 60.0)), 2)
        ELSE 0
    END                                   AS velocidad_promedio_kmh,
    tipo_ruta.nombre                      AS nombre_tipo_ruta,
    estado_trayecto.nombre                AS nombre_estado_trayecto,
    CONCAT(usuario.primer_nombre, ' ', usuario.primer_apellido) AS nombre_completo_usuario,
    COUNT(punto_paso.id_punto_paso)       AS total_paradas_intermedias
FROM trayecto
JOIN usuario         ON usuario.id_usuario        = trayecto.id_usuario
JOIN tipo_ruta       ON tipo_ruta.id_tipo_ruta    = trayecto.id_tipo_ruta
JOIN estado_trayecto ON estado_trayecto.id_estado = trayecto.id_estado
LEFT JOIN punto_paso ON punto_paso.id_trayecto    = trayecto.id_trayecto
GROUP BY
    trayecto.id_trayecto,
    trayecto.id_usuario,
    trayecto.id_tipo_ruta,
    trayecto.distancia_kilometros,
    trayecto.duracion_minutos,
    trayecto.indice_riesgo_evitado,
    trayecto.punto_origen,
    trayecto.punto_destino,
    trayecto.ruta_geometria,
    trayecto.fecha_inicio,
    trayecto.fecha_fin,
    trayecto.id_estado,
    trayecto.valoracion,
    trayecto.nota_valoracion,
    tipo_ruta.nombre,
    estado_trayecto.nombre,
    usuario.primer_nombre,
    usuario.primer_apellido;

CREATE OR REPLACE VIEW vista_reporte_detalle AS
SELECT
    reporte.id_reporte,
    reporte.id_usuario,
    reporte.id_categoria,
    reporte.id_severidad,
    reporte.id_bicicleta,
    reporte.descripcion,
    reporte.url_fotografia,
    ST_Y(reporte.ubicacion)       AS latitud,
    ST_X(reporte.ubicacion)       AS longitud,
    reporte.id_estado,
    reporte.fecha_reporte,
    reporte.fecha_expiracion,
    reporte.fecha_moderacion,
    reporte.id_moderador,
    categoria_reporte.nombre      AS nombre_categoria,
    categoria_reporte.url_icono   AS url_icono_categoria,
    severidad_reporte.nombre      AS nombre_severidad,
    severidad_reporte.nivel_orden AS orden_severidad,
    estado_reporte.nombre         AS nombre_estado_reporte,
    bicicleta.numero_marco        AS numero_marco_bicicleta,
    marca_bicicleta.nombre        AS marca_bicicleta,
    CONCAT(usuario.primer_nombre, ' ', usuario.primer_apellido) AS nombre_completo_reportero,
    COALESCE(SUM(tipo_voto.peso_confiabilidad), 0)              AS puntaje_validacion_comunitaria,
    COUNT(voto_reporte.id_voto)                                 AS total_votos
FROM reporte
JOIN usuario              ON usuario.id_usuario             = reporte.id_usuario
JOIN categoria_reporte    ON categoria_reporte.id_categoria = reporte.id_categoria
JOIN severidad_reporte    ON severidad_reporte.id_severidad = reporte.id_severidad
JOIN estado_reporte       ON estado_reporte.id_estado       = reporte.id_estado
LEFT JOIN bicicleta       ON bicicleta.id_bicicleta         = reporte.id_bicicleta
LEFT JOIN marca_bicicleta ON marca_bicicleta.id_marca       = bicicleta.id_marca
LEFT JOIN voto_reporte    ON voto_reporte.id_reporte        = reporte.id_reporte
LEFT JOIN tipo_voto       ON tipo_voto.id_tipo_voto         = voto_reporte.id_tipo_voto
GROUP BY
    reporte.id_reporte,
    reporte.id_usuario,
    reporte.id_categoria,
    reporte.id_severidad,
    reporte.id_bicicleta,
    reporte.descripcion,
    reporte.url_fotografia,
    reporte.ubicacion,
    reporte.id_estado,
    reporte.fecha_reporte,
    reporte.fecha_expiracion,
    reporte.fecha_moderacion,
    reporte.id_moderador,
    categoria_reporte.nombre,
    categoria_reporte.url_icono,
    severidad_reporte.nombre,
    severidad_reporte.nivel_orden,
    estado_reporte.nombre,
    bicicleta.numero_marco,
    marca_bicicleta.nombre,
    usuario.primer_nombre,
    usuario.primer_apellido;

CREATE OR REPLACE VIEW vista_nivel_usuario AS
SELECT
    gamificacion.id_usuario,
    gamificacion.puntos_totales,
    nivel.id_nivel,
    nivel.nombre    AS nombre_nivel,
    nivel.url_icono
FROM gamificacion
JOIN nivel
    ON gamificacion.puntos_totales
       BETWEEN nivel.puntos_minimos
       AND COALESCE(nivel.puntos_maximos, 2147483647);

CREATE OR REPLACE VIEW vista_consulta_hurto_bicicleta AS
SELECT
    bicicleta.id_bicicleta,
    bicicleta.numero_marco,
    marca_bicicleta.nombre  AS marca,
    bicicleta.modelo,
    bicicleta.color,
    bicicleta.url_fotografia  AS foto_bicicleta,
    CASE
        WHEN reporte.id_reporte IS NOT NULL THEN TRUE
        ELSE FALSE
    END                     AS tiene_alerta_hurto_activa,
    reporte.id_reporte      AS id_reporte_hurto,
    reporte.fecha_reporte   AS fecha_alerta_hurto,
    ST_Y(reporte.ubicacion) AS latitud_incidente,
    ST_X(reporte.ubicacion) AS longitud_incidente,
    reporte.descripcion     AS detalle_incidente
FROM bicicleta
JOIN marca_bicicleta
    ON marca_bicicleta.id_marca = bicicleta.id_marca
LEFT JOIN reporte
    ON reporte.id_bicicleta = bicicleta.id_bicicleta
   AND reporte.id_categoria = 3
   AND reporte.id_estado IN (1, 3);

/* ============================================================================
   FUNCIONES ALMACENADAS (EQUIVALENTE A STORED PROCEDURES CON RETORNO TABULAR)
   ============================================================================ */

CREATE OR REPLACE FUNCTION sp_registrar_reporte_comunitario (
    p_id_usuario INT,
    p_id_categoria INT,
    p_id_severidad INT,
    p_id_bicicleta INT,
    p_descripcion VARCHAR(500),
    p_url_fotografia VARCHAR(500),
    p_longitud DOUBLE PRECISION,
    p_latitud DOUBLE PRECISION
)
RETURNS TABLE (
    id_reporte INT,
    reportero TEXT,
    categoria VARCHAR(50),
    severidad VARCHAR(20),
    estado VARCHAR(30),
    descripcion VARCHAR(500),
    latitud DOUBLE PRECISION,
    longitud DOUBLE PRECISION,
    fecha_reporte TIMESTAMP
) AS $$
DECLARE
    v_id_reporte_nuevo INT;
BEGIN
    INSERT INTO reporte (
        id_usuario,
        id_categoria,
        id_severidad,
        id_bicicleta,
        descripcion,
        url_fotografia,
        ubicacion,
        id_estado
    ) VALUES (
        p_id_usuario,
        p_id_categoria,
        p_id_severidad,
        p_id_bicicleta,
        p_descripcion,
        p_url_fotografia,
        ST_GeomFromText(CONCAT('POINT(', p_longitud, ' ', p_latitud, ')'), 4326),
        1
    )
    RETURNING reporte.id_reporte INTO v_id_reporte_nuevo;

    INSERT INTO log_auditoria (
        id_usuario,
        id_tipo_accion,
        tabla_afectada,
        id_registro_afectado,
        detalle_cambio
    ) VALUES (
        p_id_usuario,
        2,
        'reporte',
        v_id_reporte_nuevo,
        CONCAT('Registro de reporte comunitario categoria=', p_id_categoria, ', severidad=', p_id_severidad)
    );

    RETURN QUERY
    SELECT
        r.id_reporte,
        CONCAT(u.primer_nombre, ' ', u.primer_apellido) AS reportero,
        cr.nombre AS categoria,
        sr.nombre AS severidad,
        er.nombre AS estado,
        r.descripcion,
        ST_Y(r.ubicacion) AS latitud,
        ST_X(r.ubicacion) AS longitud,
        r.fecha_reporte
    FROM reporte r
    INNER JOIN usuario u ON r.id_usuario = u.id_usuario
    INNER JOIN categoria_reporte cr ON r.id_categoria = cr.id_categoria
    INNER JOIN severidad_reporte sr ON r.id_severidad = sr.id_severidad
    INNER JOIN estado_reporte er ON r.id_estado = er.id_estado
    WHERE r.id_reporte = v_id_reporte_nuevo;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION sp_finalizar_trayecto_y_gamificacion (
    p_id_trayecto INT,
    p_valoracion SMALLINT,
    p_nota_valoracion VARCHAR(500)
)
RETURNS TABLE (
    id_usuario INT,
    ciclista TEXT,
    puntos_obtenidos_trayecto INT,
    puntos_totales INT,
    kilometros_totales DECIMAL(12,3),
    racha_dias_actual INT,
    nivel_actual VARCHAR(80)
) AS $$
DECLARE
    v_id_usuario INT;
    v_distancia DECIMAL(10,3);
    v_riesgo DECIMAL(10,4);
    v_puntos_ganados INT;
BEGIN
    SELECT
        t.id_usuario,
        t.distancia_kilometros,
        t.indice_riesgo_evitado
    INTO
        v_id_usuario,
        v_distancia,
        v_riesgo
    FROM trayecto t
    WHERE t.id_trayecto = p_id_trayecto;

    v_puntos_ganados := ROUND((COALESCE(v_distancia, 0) * 15) + (COALESCE(v_riesgo, 0) * 100))::INT;

    UPDATE trayecto
    SET id_estado = 2,
        fecha_fin = CURRENT_TIMESTAMP,
        valoracion = p_valoracion,
        nota_valoracion = p_nota_valoracion
    WHERE trayecto.id_trayecto = p_id_trayecto;

    UPDATE gamificacion
    SET puntos_totales = gamificacion.puntos_totales + v_puntos_ganados,
        kilometros_totales = gamificacion.kilometros_totales + COALESCE(v_distancia, 0),
        riesgo_evitado_total = gamificacion.riesgo_evitado_total + COALESCE(v_riesgo, 0),
        racha_dias_actual = gamificacion.racha_dias_actual + 1,
        racha_dias_maxima = GREATEST(gamificacion.racha_dias_maxima, gamificacion.racha_dias_actual + 1),
        fecha_ultima_actividad = CURRENT_TIMESTAMP
    WHERE gamificacion.id_usuario = v_id_usuario;

    RETURN QUERY
    SELECT
        u.id_usuario,
        CONCAT(u.primer_nombre, ' ', u.primer_apellido) AS ciclista,
        v_puntos_ganados AS puntos_obtenidos_trayecto,
        g.puntos_totales,
        g.kilometros_totales,
        g.racha_dias_actual,
        vnu.nombre_nivel AS nivel_actual
    FROM usuario u
    INNER JOIN gamificacion g ON u.id_usuario = g.id_usuario
    INNER JOIN vista_nivel_usuario vnu ON u.id_usuario = vnu.id_usuario
    WHERE u.id_usuario = v_id_usuario;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION sp_consultar_historial_ciclista (
    p_id_usuario INT,
    p_limite INT,
    p_desplazamiento INT
)
RETURNS TABLE (
    id_trayecto INT,
    ciclista TEXT,
    tipo_ruta VARCHAR(30),
    estado_trayecto VARCHAR(30),
    distancia_kilometros DECIMAL(10,3),
    duracion_minutos DECIMAL(10,2),
    indice_riesgo_evitado DECIMAL(10,4),
    valoracion SMALLINT,
    fecha_inicio TIMESTAMP,
    fecha_fin TIMESTAMP
) AS $$
BEGIN
    RETURN QUERY
    SELECT
        t.id_trayecto,
        CONCAT(u.primer_nombre, ' ', u.primer_apellido) AS ciclista,
        tr.nombre AS tipo_ruta,
        et.nombre AS estado_trayecto,
        t.distancia_kilometros,
        t.duracion_minutos,
        t.indice_riesgo_evitado,
        t.valoracion,
        t.fecha_inicio,
        t.fecha_fin
    FROM trayecto t
    INNER JOIN usuario u ON t.id_usuario = u.id_usuario
    INNER JOIN tipo_ruta tr ON t.id_tipo_ruta = tr.id_tipo_ruta
    INNER JOIN estado_trayecto et ON t.id_estado = et.id_estado
    WHERE t.id_usuario = p_id_usuario
    ORDER BY t.fecha_inicio DESC
    LIMIT p_limite OFFSET p_desplazamiento;
END;
$$ LANGUAGE plpgsql;

/* ============================================================================
   DATOS INICIALES DE CATALOGOS Y REGISTROS DE PRUEBA
   ============================================================================ */

INSERT INTO rol (nombre, descripcion) VALUES
    ('ROL_CICLISTA',      'Ciclista urbano usuario final de la aplicacion'),
    ('ROL_ADMINISTRADOR', 'Administrador del sistema con acceso al panel de control');

INSERT INTO estado_usuario (nombre, descripcion) VALUES
    ('ACTIVO',     'Cuenta habilitada para iniciar sesion'),
    ('SUSPENDIDO', 'Cuenta suspendida temporalmente por el administrador'),
    ('INACTIVO',   'Cuenta inactiva por solicitud del usuario');

INSERT INTO tipo_accion_log (nombre, descripcion) VALUES
    ('INICIO_SESION_EXITOSO', 'Inicio de sesion verificado correctamente'),
    ('CREACION_REPORTE',      'Publicacion de un nuevo incidente vial o alerta'),
    ('MODERACION_REPORTE',    'Revision y cambio de estado de reporte por administrador'),
    ('CAMBIO_CLAVE',          'Actualizacion de contrasena mediante codigo temporal'),
    ('ALERTA_HURTO',          'Activacion de alerta publica por robo de bicicleta');

INSERT INTO usuario (primer_nombre, segundo_nombre, primer_apellido, segundo_apellido, telefono, correo, contrasena_cifrada, id_rol, id_estado, esta_verificado, fecha_ultimo_acceso) VALUES
    ('Juan',     'Esteban', 'Trujillo',  'Ceron',    '3104567890', 'juan.trujillo@bicisafe.co',   '$2b$12$KIX9v8mQ1z7L0pR4wE2nUe9H7sT3vB5cX1aZ8yM6qW4rP0oI2uY7a', 2, 1, TRUE, '2026-11-17 08:15:00'),
    ('Hernando', NULL,      'Luengas',   'Mora',     '3119876543', 'hernando.luengas@bicisafe.co','$2b$12$8aB2cD4eF6gH8iJ0kL2mNe4O6pQ8rS0tU2vW4xY6zA8bC0dE2fG4h', 1, 1, TRUE, '2026-11-17 07:45:00'),
    ('Alan',     NULL,      'Romero',    'Diaz',     '3123456789', 'alan.romero@bicisafe.co',     '$2b$12$1qW2eR3tY4uI5oP6aS7dFe8G9hJ0kL1zX2cV3bN4mQ5wE6rT7yU8i', 1, 1, TRUE, '2026-11-16 19:20:00'),
    ('Andres',   'Felipe',  'Pinzon',    'Rojas',    '3156789012', 'andres.pinzon@bicisafe.co',   '$2b$12$9zX8cV7bN6mA5sD4fG3hJe2K1lP0oI9uY8tR7eW6qQ5wE4rT3yU2i', 1, 1, TRUE, '2026-11-17 06:50:00'),
    ('Camila',   'Andrea',  'Rodriguez', 'Gomez',    '3201122334', 'camila.rodriguez@bicisafe.co','$2b$12$5tG6yH7uJ8iK9oL0pZ1xCe2V3bN4mQ5wE6rT7yU8iO9pA0sD1fG2h', 1, 1, TRUE, '2026-11-15 18:10:00'),
    ('Santiago', NULL,      'Gomez',     'Pardo',    '3009988776', 'santiago.gomez@bicisafe.co',  '$2b$12$3eD4rF5tG6yH7uJ8iK9oLe0P1aS2dF3gH4jK5lZ6xC7vB8nM9qW0e', 1, 2, FALSE, NULL);

INSERT INTO otp_usuario (id_usuario, codigo_cifrado, proposito, fecha_creacion, fecha_expiracion, usado) VALUES
    (1, '$2b$10$codigoCifradoEjemploVerificacionCuenta001', 'VERIFICACION_CUENTA', '2026-11-17 07:00:00', '2026-11-17 07:15:00', TRUE),
    (6, '$2b$10$codigoCifradoEjemploVerificacionCuenta006', 'VERIFICACION_CUENTA', '2026-11-19 20:00:00', '2026-11-19 20:15:00', FALSE);

INSERT INTO suscripcion_push (id_usuario, url_destino_push, llave_p256dh, llave_auth, dispositivo_info, activa) VALUES
    (1, 'https://notificaciones.bicisafe.co/envio/dispositivo-juan-001',     'BNcRdreALRFXTkOOUHK1EtK2wtaz5Ry4YfYCA_0QTpQtUbVlUls0VJXg7A8u-Ts1XbjhazAkj7I99e8QcYP7DkM', 'tBHItJI5svbpez7KI4CCXg', 'Navegador movil Android - Bogota', TRUE),
    (2, 'https://notificaciones.bicisafe.co/envio/dispositivo-hernando-002', 'BEl62iUYgUivxIkv69yViEuiBIa-Ib9-SkvMeAtA3LFgDzkrxZJjSgSnfckjBJuBkr3qBUYIHBQFLXYp5Nksh8U', 'UUxI4O8-FbRouAevSmBQ6o', 'Navegador de escritorio Windows',  TRUE);

INSERT INTO log_auditoria (id_usuario, id_tipo_accion, tabla_afectada, id_registro_afectado, detalle_cambio, direccion_ip) VALUES
    (1, 1, 'usuario', 1, 'Inicio de sesion exitoso desde aplicacion movil', '190.24.112.45'),
    (1, 3, 'reporte', 2, 'Moderacion y aprobacion de alerta de hurto id_reporte=2', '190.24.112.45');

INSERT INTO tipo_ruta (nombre, descripcion) VALUES
    ('SEGURA', 'Prioriza iluminacion y ciclorrutas con riesgo minimo'),
    ('RAPIDA', 'Prioriza la menor distancia y tiempo de recorrido');

INSERT INTO estado_trayecto (nombre, descripcion) VALUES
    ('EN_CURSO',   'Recorrido activo ciclista en movimiento'),
    ('FINALIZADO', 'Recorrido completado en el destino'),
    ('CANCELADO',  'Recorrido cancelado antes de llegar al destino');

INSERT INTO trayecto (id_usuario, id_tipo_ruta, distancia_kilometros, duracion_minutos, indice_riesgo_evitado, punto_origen, punto_destino, ruta_geometria, fecha_inicio, fecha_fin, id_estado, valoracion, nota_valoracion) VALUES
    (1, 1, 6.450, 22.50, 0.8200,
        ST_GeomFromText('POINT(-74.0836 4.6368)', 4326),
        ST_GeomFromText('POINT(-74.0678 4.6534)', 4326),
        ST_GeomFromText('LINESTRING(-74.0836 4.6368, -74.0750 4.6450, -74.0678 4.6534)', 4326),
        '2026-11-17 07:30:00', '2026-11-17 07:52:30', 2, 5, 'Ciclorruta de la NQS muy fluida e iluminada'),
    (2, 1, 8.120, 29.00, 0.7600,
        ST_GeomFromText('POINT(-74.0678 4.6534)', 4326),
        ST_GeomFromText('POINT(-74.0636 4.6682)', 4326),
        ST_GeomFromText('LINESTRING(-74.0678 4.6534, -74.0655 4.6608, -74.0636 4.6682)', 4326),
        '2026-11-17 07:05:00', '2026-11-17 07:34:00', 2, 4, 'Buen trazado evitando tramos oscuros'),
    (3, 2, 5.300, 17.00, 0.4100,
        ST_GeomFromText('POINT(-74.0945 4.6489)', 4326),
        ST_GeomFromText('POINT(-74.0836 4.6368)', 4326),
        ST_GeomFromText('LINESTRING(-74.0945 4.6489, -74.0890 4.6420, -74.0836 4.6368)', 4326),
        '2026-11-16 18:45:00', '2026-11-16 19:02:00', 2, 4, 'Ruta rapida sin novedades'),
    (4, 1, 9.800, 35.00, 0.8900,
        ST_GeomFromText('POINT(-74.0721 4.7110)', 4326),
        ST_GeomFromText('POINT(-74.0452 4.7235)', 4326),
        ST_GeomFromText('LINESTRING(-74.0721 4.7110, -74.0580 4.7175, -74.0452 4.7235)', 4326),
        '2026-11-17 06:10:00', '2026-11-17 06:45:00', 2, 5, 'Excelente alternativa por ciclorruta'),
    (5, 1, 3.200, 14.00, 0.6500,
        ST_GeomFromText('POINT(-74.0636 4.6682)', 4326),
        ST_GeomFromText('POINT(-74.0678 4.6534)', 4326),
        ST_GeomFromText('LINESTRING(-74.0636 4.6682, -74.0657 4.6600, -74.0678 4.6534)', 4326),
        '2026-11-17 09:00:00', NULL, 1, NULL, NULL);

INSERT INTO punto_paso (id_trayecto, orden_secuencia, nombre_referencia, ubicacion) VALUES
    (1, 1, 'Estacion NQS Calle 30',     ST_GeomFromText('POINT(-74.0750 4.6450)', 4326)),
    (2, 1, 'Parque Hippies Chapinero', ST_GeomFromText('POINT(-74.0655 4.6608)', 4326));

INSERT INTO tipo_via (nombre, descripcion) VALUES
    ('CICLORRUTA',         'Via exclusiva para bicicletas con senalizacion oficial'),
    ('CARRIL_MIXTO',       'Carril compartido con vehiculos motorizados'),
    ('CICLOVIA_DOMINICAL', 'Habilitada para ciclistas domingos y festivos'),
    ('VIA_NORMAL',         'Via vehicular sin infraestructura ciclista');

INSERT INTO nodo_vial (ubicacion) VALUES
    (ST_GeomFromText('POINT(-74.0636 4.6682)', 4326)),
    (ST_GeomFromText('POINT(-74.0678 4.6534)', 4326)),
    (ST_GeomFromText('POINT(-74.0836 4.6368)', 4326)),
    (ST_GeomFromText('POINT(-74.0945 4.6489)', 4326)),
    (ST_GeomFromText('POINT(-74.0721 4.7110)', 4326)),
    (ST_GeomFromText('POINT(-74.0452 4.7235)', 4326));

INSERT INTO tramo_vial (nombre_via, id_tipo_via, iluminacion, indice_riesgo, altitud_inicio_metros, altitud_fin_metros, geometria, nodo_origen, nodo_destino, costo_base, costo_reverso) VALUES
    ('Ciclorruta Carrera 30 NQS',   1, TRUE,  0.1800, 2560.00, 2568.50, ST_GeomFromText('LINESTRING(-74.0836 4.6368, -74.0678 4.6534)', 4326), 3, 2, 1.25, 1.30),
    ('Ciclorruta Carrera 13',       1, TRUE,  0.2400, 2568.50, 2580.00, ST_GeomFromText('LINESTRING(-74.0678 4.6534, -74.0636 4.6682)', 4326), 2, 1, 1.15, 1.15),
    ('Avenida Calle 26 El Dorado',  1, TRUE,  0.2100, 2555.00, 2560.00, ST_GeomFromText('LINESTRING(-74.0945 4.6489, -74.0836 4.6368)', 4326), 4, 3, 1.40, 1.40),
    ('Avenida Calle 127 Suba',      2, FALSE, 0.6200, 2572.00, 2590.00, ST_GeomFromText('LINESTRING(-74.0721 4.7110, -74.0452 4.7235)', 4326), 5, 6, 2.10, 2.25);

INSERT INTO tipo_capa (nombre, descripcion) VALUES
    ('CRIMINALIDAD',         'Mapa de calor de hurtos e incidentes de seguridad en Bogota'),
    ('ILUMINACION',          'Cobertura de alumbrado publico en corredores viales'),
    ('CICLOINFRAESTRUCTURA', 'Red oficial de ciclorrutas y bicicarriles de la ciudad');

INSERT INTO capa_geografica (nombre, id_tipo_capa, fuente_datos, url_archivo_geografico, activa) VALUES
    ('Hurtos Bicicletas Bogota 2026', 1, 'Datos Abiertos Bogota / Policia', 'https://datos.bicisafe.co/capas/hurtos_2026.json', TRUE),
    ('Red Ciclorrutas IDU',           3, 'IDU Bogota',                      'https://datos.bicisafe.co/capas/ciclorrutas.json', TRUE);

INSERT INTO estilo_mapa (nombre, url_mosaicos, descripcion) VALUES
    ('NOCTURNO_OSCURO', 'https://mapas.bicisafe.co/oscuro/{z}/{x}/{y}.png',    'Tema oscuro de bajo deslumbramiento para rodadas nocturnas'),
    ('DIURNO_CLARO',    'https://mapas.bicisafe.co/claro/{z}/{x}/{y}.png',     'Tema claro de alta visibilidad bajo luz solar'),
    ('ALTO_CONTRASTE',  'https://mapas.bicisafe.co/contraste/{z}/{x}/{y}.png', 'Tema accesible de alto contraste para lectura rapida');

INSERT INTO preferencia_mapa (id_usuario, id_estilo_mapa, alertas_sonoras, radio_alerta_metros, mostrar_capa_criminalidad, mostrar_capa_iluminacion) VALUES
    (1, 1, TRUE,  300, TRUE, TRUE),
    (2, 2, TRUE,  250, TRUE, TRUE),
    (3, 1, FALSE, 200, TRUE, FALSE),
    (4, 3, TRUE,  350, TRUE, TRUE),
    (5, 2, TRUE,  250, TRUE, TRUE);

INSERT INTO categoria_reporte (nombre, url_icono, descripcion) VALUES
    ('HUECO',       'https://recursos.bicisafe.co/iconos/hueco.svg',   'Dano grave en la via que afecta al ciclista'),
    ('ZONA_OSCURA', 'https://recursos.bicisafe.co/iconos/oscura.svg',  'Tramo con deficiencia de iluminacion publica'),
    ('ROBO',        'https://recursos.bicisafe.co/iconos/robo.svg',    'Punto de hurto de bicicletas o agresion'),
    ('BLOQUEO',     'https://recursos.bicisafe.co/iconos/bloqueo.svg', 'Obstaculo que cierra la ciclorruta total o parcialmente');

INSERT INTO severidad_reporte (nombre, nivel_orden, descripcion) VALUES
    ('BAJA',  1, 'Incidente leve que requiere precaucion moderada sin bloquear el paso'),
    ('MEDIA', 2, 'Incidente relevante que exige desvio parcial o reduccion de velocidad'),
    ('ALTA',  3, 'Incidente critico de alto riesgo vial o de seguridad personal');

INSERT INTO estado_reporte (nombre, descripcion) VALUES
    ('ACTIVO',    'Reporte publicado y visible en el mapa'),
    ('INACTIVO',  'Desactivado por revision comunitaria o administrativa'),
    ('MODERADO',  'Revisado y aprobado por el administrador'),
    ('ELIMINADO', 'Eliminado por publicidad no deseada o informacion falsa');

INSERT INTO marca_bicicleta (nombre) VALUES
    ('GW'), ('Trek'), ('Specialized'), ('Scott'), ('Giant'),
    ('Cannondale'), ('Bianchi'), ('Orbea'), ('Cliff'), ('Optimus'), ('Otra');

INSERT INTO bicicleta (id_usuario, id_marca, modelo, color, numero_marco, url_fotografia) VALUES
    (1, 1, 'Hyena Pro 29',      'Negro Mate / Rojo', 'GW-2026-8841', 'https://recursos.bicisafe.co/bicicletas/bici_1.jpg'),
    (2, 2, 'Marlin 7 Gen 3',    'Azul Marino',       'TRK-9920-BG',  'https://recursos.bicisafe.co/bicicletas/bici_2.jpg'),
    (3, 3, 'Rockhopper Sport',  'Gris Titanio',      'SPC-4410-CO',  'https://recursos.bicisafe.co/bicicletas/bici_3.jpg'),
    (4, 4, 'Aspect 950',        'Verde Oliva',       'SCT-7731-BG',  'https://recursos.bicisafe.co/bicicletas/bici_4.jpg'),
    (5, 5, 'Talon 2',           'Blanco Perla',      'GNT-3109-CO',  'https://recursos.bicisafe.co/bicicletas/bici_5.jpg');

INSERT INTO reporte (id_usuario, id_categoria, id_severidad, id_bicicleta, descripcion, url_fotografia, ubicacion, id_estado, fecha_reporte, fecha_expiracion, fecha_moderacion, id_moderador) VALUES
    (2, 1, 2, NULL, 'Hueco profundo en el carril bici frente a la estacion Calle 45', 'https://recursos.bicisafe.co/reportes/rep_1.jpg', ST_GeomFromText('POINT(-74.0675 4.6539)', 4326), 1, '2026-11-16 14:10:00', NULL, NULL, NULL),
    (3, 3, 3, 3,    'Hurto de bicicleta Specialized Rockhopper en semaforo de la Calle 26', 'https://recursos.bicisafe.co/reportes/rep_2.jpg', ST_GeomFromText('POINT(-74.0910 4.6455)', 4326), 3, '2026-11-16 19:30:00', NULL, '2026-11-16 20:00:00', 1),
    (4, 4, 1, NULL, 'Bloqueo temporal por obra de mantenimiento en ciclorruta Calle 127', 'https://recursos.bicisafe.co/reportes/rep_3.jpg', ST_GeomFromText('POINT(-74.0610 4.7150)', 4326), 1, '2026-11-17 07:00:00', '2026-11-19 07:00:00', NULL, NULL),
    (5, 2, 2, NULL, 'Luminarias apagadas en tramo de ciclorruta sector Chapinero', 'https://recursos.bicisafe.co/reportes/rep_4.jpg', ST_GeomFromText('POINT(-74.0642 4.6650)', 4326), 1, '2026-11-15 21:15:00', NULL, NULL, NULL);

INSERT INTO tipo_voto (nombre, peso_confiabilidad, descripcion) VALUES
    ('CONFIRMACION',       1,  'El ciclista confirma que el incidente sigue presente en la via'),
    ('DESMENTIDO',        -1,  'El ciclista reporta que la alerta no corresponde a la realidad'),
    ('INCIDENTE_RESUELTO', 0,  'El ciclista informa que el obstaculo o hueco ya fue reparado');

INSERT INTO voto_reporte (id_reporte, id_usuario, id_tipo_voto) VALUES
    (1, 1, 1),
    (1, 4, 1),
    (2, 1, 1),
    (4, 2, 1);

INSERT INTO nivel (nombre, puntos_minimos, puntos_maximos, url_icono, descripcion) VALUES
    ('Explorador',      0,     499,  'https://recursos.bicisafe.co/niveles/explorador.png', 'Nivel inicial primeros kilometros en BiciSafe'),
    ('Ciclista Bronce', 500,   1499, 'https://recursos.bicisafe.co/niveles/bronce.png',     'Usuario comprometido con la comunidad ciclista'),
    ('Ciclista Plata',  1500,  3999, 'https://recursos.bicisafe.co/niveles/plata.png',      'Contribuidor activo de reportes y rutas'),
    ('Ciclista Oro',    4000,  9999, 'https://recursos.bicisafe.co/niveles/oro.png',        'Embajador de la movilidad sostenible en Bogota'),
    ('BiciSafe Pro',    10000, NULL, 'https://recursos.bicisafe.co/niveles/pro.png',        'Nivel maximo lider reconocido de la comunidad');

INSERT INTO gamificacion (id_usuario, puntos_totales, racha_dias_actual, racha_dias_maxima, kilometros_totales, riesgo_evitado_total, fecha_ultima_actividad) VALUES
    (1, 4350, 12, 18, 342.500, 19.4500, '2026-11-17 08:15:00'),
    (2, 1820,  6, 10, 165.200,  9.8000, '2026-11-17 07:45:00'),
    (3,  680,  3,  7,  74.800,  4.1200, '2026-11-16 19:20:00'),
    (4, 2490,  9, 14, 218.900, 12.6000, '2026-11-17 06:50:00'),
    (5,  310,  1,  4,  29.400,  1.5000, '2026-11-15 18:10:00');

/* ============================================================================
   CONSULTAS Y FUNCIONES DE VERIFICACION
   ============================================================================ */

-- 1. Consulta con union interna para listar ciclistas activos, rol, estado, preferencias de mapa y nivel actual
SELECT
    usuario.id_usuario,
    CONCAT(usuario.primer_nombre, ' ', usuario.primer_apellido) AS ciclista,
    usuario.correo,
    rol.nombre AS rol,
    estado_usuario.nombre AS estado_cuenta,
    estilo_mapa.nombre AS tema_mapa,
    gamificacion.puntos_totales,
    vista_nivel_usuario.nombre_nivel
FROM usuario
INNER JOIN rol ON usuario.id_rol = rol.id_rol
INNER JOIN estado_usuario ON usuario.id_estado = estado_usuario.id_estado
INNER JOIN preferencia_mapa ON usuario.id_usuario = preferencia_mapa.id_usuario
INNER JOIN estilo_mapa ON preferencia_mapa.id_estilo_mapa = estilo_mapa.id_estilo_mapa
INNER JOIN gamificacion ON usuario.id_usuario = gamificacion.id_usuario
INNER JOIN vista_nivel_usuario ON usuario.id_usuario = vista_nivel_usuario.id_usuario
WHERE estado_usuario.nombre = 'ACTIVO';

-- 2. Consulta con union para listar bicicletas registradas con marca normalizada y propietario
SELECT
    bicicleta.id_bicicleta,
    bicicleta.numero_marco,
    marca_bicicleta.nombre AS marca,
    bicicleta.modelo,
    bicicleta.color,
    CONCAT(usuario.primer_nombre, ' ', usuario.primer_apellido) AS propietario
FROM bicicleta
JOIN marca_bicicleta ON bicicleta.id_marca = marca_bicicleta.id_marca
JOIN usuario ON bicicleta.id_usuario = usuario.id_usuario;

-- 3. Consulta con union izquierda para visualizar reportes comunitarios, votos recibidos y bicicleta vinculada
SELECT
    reporte.id_reporte,
    categoria_reporte.nombre AS categoria,
    severidad_reporte.nombre AS severidad,
    estado_reporte.nombre AS estado,
    reporte.descripcion,
    bicicleta.numero_marco AS marco_bicicleta_hurtada,
    COUNT(voto_reporte.id_voto) AS votos_comunidad
FROM reporte
INNER JOIN categoria_reporte ON reporte.id_categoria = categoria_reporte.id_categoria
INNER JOIN severidad_reporte ON reporte.id_severidad = severidad_reporte.id_severidad
INNER JOIN estado_reporte ON reporte.id_estado = estado_reporte.id_estado
LEFT JOIN bicicleta ON reporte.id_bicicleta = bicicleta.id_bicicleta
LEFT JOIN voto_reporte ON reporte.id_reporte = voto_reporte.id_reporte
GROUP BY
    reporte.id_reporte,
    categoria_reporte.nombre,
    severidad_reporte.nombre,
    estado_reporte.nombre,
    reporte.descripcion,
    bicicleta.numero_marco;

-- 4. Consulta con union derecha para auditar todas las marcas del catalogo aunque aun no tengan bicicletas registradas
SELECT
    marca_bicicleta.id_marca,
    marca_bicicleta.nombre AS marca_catalogo,
    COUNT(bicicleta.id_bicicleta) AS bicicletas_registradas
FROM bicicleta
RIGHT JOIN marca_bicicleta ON bicicleta.id_marca = marca_bicicleta.id_marca
GROUP BY
    marca_bicicleta.id_marca,
    marca_bicicleta.nombre
ORDER BY
    bicicletas_registradas DESC,
    marca_bicicleta.nombre ASC;

-- 5. Consulta paginada con limite y desplazamiento sobre vista_trayecto_completo para el historial finalizado
SELECT
    vista_trayecto_completo.id_trayecto,
    vista_trayecto_completo.nombre_completo_usuario,
    vista_trayecto_completo.nombre_tipo_ruta,
    vista_trayecto_completo.distancia_kilometros,
    vista_trayecto_completo.total_paradas_intermedias,
    vista_trayecto_completo.velocidad_promedio_kmh,
    vista_trayecto_completo.fecha_inicio
FROM vista_trayecto_completo
WHERE vista_trayecto_completo.nombre_estado_trayecto = 'FINALIZADO'
ORDER BY vista_trayecto_completo.fecha_inicio DESC
LIMIT 2 OFFSET 2;

-- 6. Actualizacion para moderar un reporte activo, acreditar puntos y registrar trazabilidad en log_auditoria
UPDATE reporte
SET id_estado = 3,
    fecha_moderacion = CURRENT_TIMESTAMP,
    id_moderador = 1
WHERE id_reporte = 1;

UPDATE gamificacion
SET puntos_totales = puntos_totales + 50,
    fecha_ultima_actividad = CURRENT_TIMESTAMP
WHERE id_usuario = 2;

INSERT INTO log_auditoria (id_usuario, id_tipo_accion, tabla_afectada, id_registro_afectado, detalle_cambio)
VALUES (1, 3, 'reporte', 1, 'Moderacion aprobada y +50 puntos acreditados al usuario 2');

-- 7. Modificacion de tabla para agregar columna opcional de contacto de emergencia en usuario
ALTER TABLE usuario
    ADD COLUMN contacto_emergencia VARCHAR(20) NULL;

-- 8. Eliminacion para depurar reportes eliminados o cuya vigencia temporal ya expiro
DELETE FROM reporte
WHERE id_estado = 4
   OR (fecha_expiracion IS NOT NULL AND fecha_expiracion < CURRENT_TIMESTAMP);

-- 9. Llamada a la funcion sp_registrar_reporte_comunitario
SELECT * FROM sp_registrar_reporte_comunitario(
    1,
    1,
    2,
    NULL,
    'Rejilla de alcantarilla hundida en la ciclorruta de la Avenida Calle 26',
    'https://recursos.bicisafe.co/reportes/rep_5.jpg',
    -74.0880,
    4.6435
);

-- 10. Llamada a la funcion sp_finalizar_trayecto_y_gamificacion
SELECT * FROM sp_finalizar_trayecto_y_gamificacion(
    5,
    5::SMALLINT,
    'Recorrido nocturno seguro con excelente iluminacion'
);

-- 11. Llamada a la funcion sp_consultar_historial_ciclista
SELECT * FROM sp_consultar_historial_ciclista(1, 5, 0);

-- 12. Consulta final sobre la vista publica contra hurto por numero de marco
SELECT
    vista_consulta_hurto_bicicleta.numero_marco,
    vista_consulta_hurto_bicicleta.marca,
    vista_consulta_hurto_bicicleta.modelo,
    vista_consulta_hurto_bicicleta.color,
    vista_consulta_hurto_bicicleta.tiene_alerta_hurto_activa,
    vista_consulta_hurto_bicicleta.detalle_incidente
FROM vista_consulta_hurto_bicicleta
WHERE UPPER(TRIM(vista_consulta_hurto_bicicleta.numero_marco)) = UPPER(TRIM('spc-4410-co'));
