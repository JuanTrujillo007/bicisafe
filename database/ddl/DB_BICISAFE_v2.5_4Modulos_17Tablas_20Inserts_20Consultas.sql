DROP DATABASE IF EXISTS bicisafe_db;
CREATE DATABASE bicisafe_db
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;
USE bicisafe_db;

CREATE TABLE rol (
    id_rol      INT          NOT NULL AUTO_INCREMENT PRIMARY KEY,
    nombre      VARCHAR(30)  NOT NULL,
    descripcion VARCHAR(200),
    CONSTRAINT uq_rol_nombre UNIQUE (nombre)
) ENGINE=InnoDB;

CREATE TABLE estado_usuario (
    id_estado   INT          NOT NULL AUTO_INCREMENT PRIMARY KEY,
    nombre      VARCHAR(30)  NOT NULL,
    descripcion VARCHAR(200),
    CONSTRAINT uq_estado_usuario_nombre UNIQUE (nombre)
) ENGINE=InnoDB;

CREATE TABLE tipo_ruta (
    id_tipo_ruta INT          NOT NULL AUTO_INCREMENT PRIMARY KEY,
    nombre       VARCHAR(30)  NOT NULL,
    descripcion  VARCHAR(200),
    CONSTRAINT uq_tipo_ruta_nombre UNIQUE (nombre)
) ENGINE=InnoDB;

CREATE TABLE estado_trayecto (
    id_estado   INT          NOT NULL AUTO_INCREMENT PRIMARY KEY,
    nombre      VARCHAR(30)  NOT NULL,
    descripcion VARCHAR(200),
    CONSTRAINT uq_estado_trayecto_nombre UNIQUE (nombre)
) ENGINE=InnoDB;

CREATE TABLE categoria_reporte (
    id_categoria INT          NOT NULL AUTO_INCREMENT PRIMARY KEY,
    nombre       VARCHAR(50)  NOT NULL,
    url_icono    VARCHAR(500),
    descripcion  VARCHAR(200),
    CONSTRAINT uq_categoria_reporte_nombre UNIQUE (nombre)
) ENGINE=InnoDB;

CREATE TABLE estado_reporte (
    id_estado   INT          NOT NULL AUTO_INCREMENT PRIMARY KEY,
    nombre      VARCHAR(30)  NOT NULL,
    descripcion VARCHAR(200),
    CONSTRAINT uq_estado_reporte_nombre UNIQUE (nombre)
) ENGINE=InnoDB;

CREATE TABLE severidad_reporte (
    id_severidad INT          NOT NULL AUTO_INCREMENT PRIMARY KEY,
    nombre       VARCHAR(20)  NOT NULL,
    nivel_orden  SMALLINT     NOT NULL,
    descripcion  VARCHAR(200),
    CONSTRAINT uq_severidad_reporte_nombre UNIQUE (nombre),
    CONSTRAINT uq_severidad_reporte_orden  UNIQUE (nivel_orden),
    CONSTRAINT chk_severidad_reporte_orden CHECK (nivel_orden BETWEEN 1 AND 3)
) ENGINE=InnoDB;

CREATE TABLE marca_bicicleta (
    id_marca INT         NOT NULL AUTO_INCREMENT PRIMARY KEY,
    nombre   VARCHAR(80) NOT NULL,
    CONSTRAINT uq_marca_bicicleta_nombre UNIQUE (nombre)
) ENGINE=InnoDB;

CREATE TABLE tipo_via (
    id_tipo_via INT          NOT NULL AUTO_INCREMENT PRIMARY KEY,
    nombre      VARCHAR(50)  NOT NULL,
    descripcion VARCHAR(200),
    CONSTRAINT uq_tipo_via_nombre UNIQUE (nombre)
) ENGINE=InnoDB;

CREATE TABLE nivel (
    id_nivel       INT          NOT NULL AUTO_INCREMENT PRIMARY KEY,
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
) ENGINE=InnoDB;

CREATE TABLE nodo_vial (
    id_nodo   INT   NOT NULL AUTO_INCREMENT PRIMARY KEY,
    ubicacion POINT NOT NULL
) ENGINE=InnoDB;

CREATE TABLE usuario (
    id_usuario          INT          NOT NULL AUTO_INCREMENT PRIMARY KEY,
    primer_nombre       VARCHAR(50)  NOT NULL,
    segundo_nombre      VARCHAR(50),
    primer_apellido     VARCHAR(50)  NOT NULL,
    segundo_apellido    VARCHAR(50),
    telefono            VARCHAR(20),
    correo              VARCHAR(150),
    contrasena_hash     VARCHAR(255) NOT NULL,
    id_rol              INT          NOT NULL DEFAULT 1,
    id_estado           INT          NOT NULL DEFAULT 1,
    esta_verificado     BOOLEAN      NOT NULL DEFAULT FALSE,
    fecha_registro      DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    fecha_ultimo_acceso DATETIME     NULL,
    CONSTRAINT uq_usuario_telefono  UNIQUE (telefono),
    CONSTRAINT uq_usuario_correo    UNIQUE (correo),
    CONSTRAINT chk_usuario_contacto CHECK (telefono IS NOT NULL OR correo IS NOT NULL),
    CONSTRAINT fk_usuario_rol       FOREIGN KEY (id_rol)    REFERENCES rol(id_rol),
    CONSTRAINT fk_usuario_estado    FOREIGN KEY (id_estado) REFERENCES estado_usuario(id_estado)
) ENGINE=InnoDB;

CREATE TABLE gamificacion (
    id_usuario             INT           NOT NULL PRIMARY KEY,
    puntos_totales         INT           NOT NULL DEFAULT 0,
    racha_dias_actual      INT           NOT NULL DEFAULT 0,
    racha_dias_maxima      INT           NOT NULL DEFAULT 0,
    kilometros_totales     DECIMAL(12,3) NOT NULL DEFAULT 0,
    riesgo_evitado_total   DECIMAL(12,4) NOT NULL DEFAULT 0,
    fecha_ultima_actividad DATETIME      NULL,
    CONSTRAINT fk_gamificacion_usuario FOREIGN KEY (id_usuario) REFERENCES usuario(id_usuario) ON DELETE CASCADE,
    CONSTRAINT chk_gamificacion_puntos CHECK (puntos_totales     >= 0),
    CONSTRAINT chk_gamificacion_racha  CHECK (racha_dias_actual  >= 0 AND racha_dias_maxima >= 0),
    CONSTRAINT chk_gamificacion_km     CHECK (kilometros_totales >= 0)
) ENGINE=InnoDB;

CREATE TABLE bicicleta (
    id_bicicleta   INT          NOT NULL AUTO_INCREMENT PRIMARY KEY,
    id_usuario     INT          NOT NULL,
    id_marca       INT          NOT NULL,
    modelo         VARCHAR(80),
    color          VARCHAR(50),
    numero_marco   VARCHAR(100),
    url_fotografia VARCHAR(500),
    fecha_registro DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_bicicleta_numero_marco UNIQUE (numero_marco),
    CONSTRAINT fk_bicicleta_usuario FOREIGN KEY (id_usuario) REFERENCES usuario(id_usuario) ON DELETE CASCADE,
    CONSTRAINT fk_bicicleta_marca   FOREIGN KEY (id_marca)   REFERENCES marca_bicicleta(id_marca)
) ENGINE=InnoDB;

CREATE TABLE trayecto (
    id_trayecto           INT           NOT NULL AUTO_INCREMENT PRIMARY KEY,
    id_usuario            INT           NOT NULL,
    id_tipo_ruta          INT           NOT NULL DEFAULT 1,
    distancia_kilometros  DECIMAL(10,3),
    duracion_minutos      DECIMAL(10,2),
    indice_riesgo_evitado DECIMAL(10,4) DEFAULT 0,
    punto_origen          POINT         NOT NULL,
    punto_destino         POINT         NOT NULL,
    ruta_geometria        LINESTRING    NOT NULL,
    fecha_inicio          DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    fecha_fin             DATETIME      NULL,
    id_estado             INT           NOT NULL DEFAULT 1,
    valoracion            SMALLINT,
    nota_valoracion       VARCHAR(500),
    CONSTRAINT chk_trayecto_valoracion CHECK (valoracion BETWEEN 1 AND 5),
    CONSTRAINT chk_trayecto_fechas     CHECK (fecha_fin IS NULL OR fecha_fin >= fecha_inicio),
    CONSTRAINT fk_trayecto_usuario     FOREIGN KEY (id_usuario)   REFERENCES usuario(id_usuario),
    CONSTRAINT fk_trayecto_tipo_ruta   FOREIGN KEY (id_tipo_ruta) REFERENCES tipo_ruta(id_tipo_ruta),
    CONSTRAINT fk_trayecto_estado      FOREIGN KEY (id_estado)    REFERENCES estado_trayecto(id_estado)
) ENGINE=InnoDB;

CREATE TABLE tramo_vial (
    id_tramo              INT          NOT NULL AUTO_INCREMENT PRIMARY KEY,
    nombre_via            VARCHAR(200),
    id_tipo_via           INT          NOT NULL DEFAULT 1,
    iluminacion           BOOLEAN      NOT NULL DEFAULT FALSE,
    indice_riesgo         DECIMAL(5,4) NOT NULL DEFAULT 0.5,
    altitud_inicio_metros DECIMAL(8,2),
    altitud_fin_metros    DECIMAL(8,2),
    geometria             LINESTRING   NOT NULL,
    nodo_origen           INT,
    nodo_destino          INT,
    x1                    DOUBLE,
    y1                    DOUBLE,
    x2                    DOUBLE,
    y2                    DOUBLE,
    costo_base            DOUBLE       NOT NULL DEFAULT 1.0,
    costo_reverso         DOUBLE       NOT NULL DEFAULT 1.0,
    CONSTRAINT chk_tramo_vial_riesgo      CHECK (indice_riesgo BETWEEN 0 AND 1),
    CONSTRAINT fk_tramo_vial_tipo_via     FOREIGN KEY (id_tipo_via)  REFERENCES tipo_via(id_tipo_via),
    CONSTRAINT fk_tramo_vial_nodo_origen  FOREIGN KEY (nodo_origen)  REFERENCES nodo_vial(id_nodo),
    CONSTRAINT fk_tramo_vial_nodo_destino FOREIGN KEY (nodo_destino) REFERENCES nodo_vial(id_nodo)
) ENGINE=InnoDB;

CREATE TABLE reporte (
    id_reporte       INT          NOT NULL AUTO_INCREMENT PRIMARY KEY,
    id_usuario       INT          NOT NULL,
    id_categoria     INT          NOT NULL DEFAULT 1,
    id_severidad     INT          NOT NULL DEFAULT 1,
    id_bicicleta     INT          NULL,
    descripcion      VARCHAR(500),
    url_fotografia   VARCHAR(500),
    ubicacion        POINT        NOT NULL,
    id_estado        INT          NOT NULL DEFAULT 1,
    fecha_reporte    DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    fecha_expiracion DATETIME     NULL,
    fecha_moderacion DATETIME     NULL,
    id_moderador     INT          NULL,
    CONSTRAINT chk_reporte_fechas    CHECK (fecha_expiracion IS NULL OR fecha_expiracion > fecha_reporte),
    CONSTRAINT fk_reporte_usuario    FOREIGN KEY (id_usuario)   REFERENCES usuario(id_usuario),
    CONSTRAINT fk_reporte_categoria  FOREIGN KEY (id_categoria) REFERENCES categoria_reporte(id_categoria),
    CONSTRAINT fk_reporte_severidad  FOREIGN KEY (id_severidad) REFERENCES severidad_reporte(id_severidad),
    CONSTRAINT fk_reporte_bicicleta  FOREIGN KEY (id_bicicleta) REFERENCES bicicleta(id_bicicleta) ON DELETE SET NULL,
    CONSTRAINT fk_reporte_estado     FOREIGN KEY (id_estado)    REFERENCES estado_reporte(id_estado),
    CONSTRAINT fk_reporte_moderador  FOREIGN KEY (id_moderador) REFERENCES usuario(id_usuario)
) ENGINE=InnoDB;

CREATE INDEX idx_bicicleta_usuario        ON bicicleta  (id_usuario);
CREATE INDEX idx_bicicleta_marca          ON bicicleta  (id_marca);
CREATE INDEX idx_trayecto_usuario         ON trayecto   (id_usuario);
CREATE INDEX idx_trayecto_estado          ON trayecto   (id_estado);
CREATE INDEX idx_trayecto_fecha_inicio    ON trayecto   (fecha_inicio DESC);
CREATE INDEX idx_tramo_vial_nodo_origen   ON tramo_vial (nodo_origen);
CREATE INDEX idx_tramo_vial_nodo_destino  ON tramo_vial (nodo_destino);
CREATE INDEX idx_reporte_usuario          ON reporte    (id_usuario);
CREATE INDEX idx_reporte_estado           ON reporte    (id_estado);
CREATE INDEX idx_reporte_categoria        ON reporte    (id_categoria);
CREATE INDEX idx_reporte_severidad        ON reporte    (id_severidad);
CREATE INDEX idx_reporte_fecha            ON reporte    (fecha_reporte DESC);
CREATE INDEX idx_reporte_bicicleta        ON reporte    (id_bicicleta);
CREATE INDEX idx_reporte_expiracion       ON reporte    (fecha_expiracion, id_estado);

CREATE SPATIAL INDEX idx_reporte_ubicacion       ON reporte    (ubicacion);
CREATE SPATIAL INDEX idx_trayecto_punto_origen   ON trayecto   (punto_origen);
CREATE SPATIAL INDEX idx_trayecto_punto_destino  ON trayecto   (punto_destino);
CREATE SPATIAL INDEX idx_trayecto_ruta_geometria ON trayecto   (ruta_geometria);
CREATE SPATIAL INDEX idx_tramo_vial_geometria    ON tramo_vial (geometria);
CREATE SPATIAL INDEX idx_nodo_vial_ubicacion     ON nodo_vial  (ubicacion);

DELIMITER //

CREATE TRIGGER trg_tramo_vial_extremos_insert
BEFORE INSERT ON tramo_vial
FOR EACH ROW
BEGIN
    IF NEW.geometria IS NOT NULL THEN
        SET NEW.x1 = ST_X(ST_StartPoint(NEW.geometria));
        SET NEW.y1 = ST_Y(ST_StartPoint(NEW.geometria));
        SET NEW.x2 = ST_X(ST_EndPoint(NEW.geometria));
        SET NEW.y2 = ST_Y(ST_EndPoint(NEW.geometria));
    END IF;
END //

CREATE TRIGGER trg_tramo_vial_extremos_update
BEFORE UPDATE ON tramo_vial
FOR EACH ROW
BEGIN
    IF NEW.geometria IS NOT NULL THEN
        SET NEW.x1 = ST_X(ST_StartPoint(NEW.geometria));
        SET NEW.y1 = ST_Y(ST_StartPoint(NEW.geometria));
        SET NEW.x2 = ST_X(ST_EndPoint(NEW.geometria));
        SET NEW.y2 = ST_Y(ST_EndPoint(NEW.geometria));
    END IF;
END //

DELIMITER ;

CREATE VIEW vista_trayecto_completo AS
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
    ST_AsGeoJSON(trayecto.ruta_geometria) AS ruta_geojson,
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
    CONCAT(usuario.primer_nombre, ' ', usuario.primer_apellido) AS nombre_completo_usuario
FROM trayecto
JOIN usuario         ON usuario.id_usuario        = trayecto.id_usuario
JOIN tipo_ruta       ON tipo_ruta.id_tipo_ruta    = trayecto.id_tipo_ruta
JOIN estado_trayecto ON estado_trayecto.id_estado = trayecto.id_estado;

CREATE VIEW vista_reporte_detalle AS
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
    CONCAT(usuario.primer_nombre, ' ', usuario.primer_apellido) AS nombre_completo_reportero
FROM reporte
JOIN usuario              ON usuario.id_usuario             = reporte.id_usuario
JOIN categoria_reporte    ON categoria_reporte.id_categoria = reporte.id_categoria
JOIN severidad_reporte    ON severidad_reporte.id_severidad = reporte.id_severidad
JOIN estado_reporte       ON estado_reporte.id_estado       = reporte.id_estado
LEFT JOIN bicicleta       ON bicicleta.id_bicicleta         = reporte.id_bicicleta
LEFT JOIN marca_bicicleta ON marca_bicicleta.id_marca       = bicicleta.id_marca;

CREATE VIEW vista_nivel_usuario AS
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

CREATE VIEW vista_consulta_hurto_bicicleta AS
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

DELIMITER //

CREATE PROCEDURE sp_registrar_reporte_comunitario (
    IN p_id_usuario INT,
    IN p_id_categoria INT,
    IN p_id_severidad INT,
    IN p_id_bicicleta INT,
    IN p_descripcion VARCHAR(500),
    IN p_url_fotografia VARCHAR(500),
    IN p_longitud DOUBLE,
    IN p_latitud DOUBLE
)
BEGIN
    DECLARE v_id_reporte_nuevo INT;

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
    );

    SET v_id_reporte_nuevo = LAST_INSERT_ID();

    SELECT
        reporte.id_reporte,
        CONCAT(usuario.primer_nombre, ' ', usuario.primer_apellido) AS reportero,
        categoria_reporte.nombre AS categoria,
        severidad_reporte.nombre AS severidad,
        estado_reporte.nombre AS estado,
        reporte.descripcion,
        ST_Y(reporte.ubicacion) AS latitud,
        ST_X(reporte.ubicacion) AS longitud,
        reporte.fecha_reporte
    FROM reporte
    INNER JOIN usuario ON reporte.id_usuario = usuario.id_usuario
    INNER JOIN categoria_reporte ON reporte.id_categoria = categoria_reporte.id_categoria
    INNER JOIN severidad_reporte ON reporte.id_severidad = severidad_reporte.id_severidad
    INNER JOIN estado_reporte ON reporte.id_estado = estado_reporte.id_estado
    WHERE reporte.id_reporte = v_id_reporte_nuevo;
END //

CREATE PROCEDURE sp_finalizar_trayecto_y_gamificacion (
    IN p_id_trayecto INT,
    IN p_valoracion SMALLINT,
    IN p_nota_valoracion VARCHAR(500)
)
BEGIN
    DECLARE v_id_usuario INT;
    DECLARE v_distancia DECIMAL(10,3);
    DECLARE v_riesgo DECIMAL(10,4);
    DECLARE v_puntos_ganados INT;

    SELECT
        trayecto.id_usuario,
        trayecto.distancia_kilometros,
        trayecto.indice_riesgo_evitado
    INTO
        v_id_usuario,
        v_distancia,
        v_riesgo
    FROM trayecto
    WHERE trayecto.id_trayecto = p_id_trayecto;

    SET v_puntos_ganados = ROUND((COALESCE(v_distancia, 0) * 15) + (COALESCE(v_riesgo, 0) * 100));

    UPDATE trayecto
    SET trayecto.id_estado = 2,
        trayecto.fecha_fin = CURRENT_TIMESTAMP,
        trayecto.valoracion = p_valoracion,
        trayecto.nota_valoracion = p_nota_valoracion
    WHERE trayecto.id_trayecto = p_id_trayecto;

    UPDATE gamificacion
    SET gamificacion.puntos_totales = gamificacion.puntos_totales + v_puntos_ganados,
        gamificacion.kilometros_totales = gamificacion.kilometros_totales + COALESCE(v_distancia, 0),
        gamificacion.riesgo_evitado_total = gamificacion.riesgo_evitado_total + COALESCE(v_riesgo, 0),
        gamificacion.racha_dias_actual = gamificacion.racha_dias_actual + 1,
        gamificacion.racha_dias_maxima = GREATEST(gamificacion.racha_dias_maxima, gamificacion.racha_dias_actual),
        gamificacion.fecha_ultima_actividad = CURRENT_TIMESTAMP
    WHERE gamificacion.id_usuario = v_id_usuario;

    SELECT
        usuario.id_usuario,
        CONCAT(usuario.primer_nombre, ' ', usuario.primer_apellido) AS ciclista,
        v_puntos_ganados AS puntos_obtenidos_trayecto,
        gamificacion.puntos_totales,
        gamificacion.kilometros_totales,
        gamificacion.racha_dias_actual,
        vista_nivel_usuario.nombre_nivel AS nivel_actual
    FROM usuario
    INNER JOIN gamificacion ON usuario.id_usuario = gamificacion.id_usuario
    INNER JOIN vista_nivel_usuario ON usuario.id_usuario = vista_nivel_usuario.id_usuario
    WHERE usuario.id_usuario = v_id_usuario;
END //

CREATE PROCEDURE sp_consultar_historial_ciclista (
    IN p_id_usuario INT,
    IN p_limite INT,
    IN p_desplazamiento INT
)
BEGIN
    SELECT
        trayecto.id_trayecto,
        CONCAT(usuario.primer_nombre, ' ', usuario.primer_apellido) AS ciclista,
        tipo_ruta.nombre AS tipo_ruta,
        estado_trayecto.nombre AS estado_trayecto,
        trayecto.distancia_kilometros,
        trayecto.duracion_minutos,
        trayecto.indice_riesgo_evitado,
        trayecto.valoracion,
        trayecto.fecha_inicio,
        trayecto.fecha_fin
    FROM trayecto
    INNER JOIN usuario ON trayecto.id_usuario = usuario.id_usuario
    INNER JOIN tipo_ruta ON trayecto.id_tipo_ruta = tipo_ruta.id_tipo_ruta
    INNER JOIN estado_trayecto ON trayecto.id_estado = estado_trayecto.id_estado
    WHERE trayecto.id_usuario = p_id_usuario
    ORDER BY trayecto.fecha_inicio DESC
    LIMIT p_limite OFFSET p_desplazamiento;
END //

DELIMITER ;

/* ============================================================================
   INSERCION DE DATOS (20 REGISTROS POR TABLA - 17 TABLAS)
   Nota: severidad_reporte admite maximo 3 registros por la restriccion del DDL
   UNIQUE (nivel_orden) + CHECK (nivel_orden BETWEEN 1 AND 3).
   ============================================================================ */

-- 1. Tabla rol (20 registros)
INSERT INTO rol (nombre, descripcion) VALUES
    ('ROLE_CYCLIST',            'Ciclista urbano usuario final de la PWA'),
    ('ROLE_ADMIN',              'Administrador del sistema con acceso al panel'),
    ('ROLE_MODERATOR',          'Moderador comunitario de alertas y reportes viales'),
    ('ROLE_ANALYST',            'Analista de datos de movilidad y seguridad ciclista'),
    ('ROLE_AUDITOR',            'Auditor de calidad de datos y trazabilidad del sistema'),
    ('ROLE_GIS_SPECIALIST',     'Especialista en cartografia y topologia de ciclorrutas'),
    ('ROLE_SUPPORT',            'Agente de soporte tecnico y atencion a ciclistas'),
    ('ROLE_COMMUNITY_LEADER',   'Lider de colectivos ciclistas locales en Bogota'),
    ('ROLE_MUNICIPAL_AGENT',    'Enlace institucional con Secretaria de Movilidad'),
    ('ROLE_SECURITY_OFFICER',   'Gestor de alertas de hurto y recuperacion de bicicletas'),
    ('ROLE_PARTNER_SHOP',       'Taller o tienda aliada de verificacion de marcos'),
    ('ROLE_EVENT_ORGANIZER',    'Organizador de ciclopaseos y rodadas nocturnas'),
    ('ROLE_ROUTE_PLANNER',      'Curador de rutas seguras y corredores iluminados'),
    ('ROLE_BETA_TESTER',        'Usuario evaluador de nuevas funciones de enrutamiento'),
    ('ROLE_EMERGENCY_DISPATCH', 'Operador de respuesta rapida ante incidentes criticos'),
    ('ROLE_FLEET_MANAGER',      'Coordinador de flotas de domicilios en bicicleta'),
    ('ROLE_DATA_ENGINEER',      'Encargado de integracion de capas abiertas de Bogota'),
    ('ROLE_INSURANCE_AGENT',    'Asesor aliado de polizas contra hurto de bicicletas'),
    ('ROLE_GUEST',              'Usuario invitado con consulta publica anti-hurto'),
    ('ROLE_SUPER_ADMIN',        'Superadministrador de configuracion global');

-- 2. Tabla estado_usuario (20 registros)
INSERT INTO estado_usuario (nombre, descripcion) VALUES
    ('ACTIVO',                 'Cuenta habilitada para iniciar sesion'),
    ('SUSPENDIDO',             'Cuenta suspendida temporalmente por el administrador'),
    ('INACTIVO',               'Cuenta inactiva por solicitud del usuario'),
    ('PENDIENTE_VERIFICACION', 'Cuenta creada pendiente de confirmacion de correo o telefono'),
    ('BLOQUEADO_INTENTOS',     'Cuenta bloqueada por multiples intentos fallidos de acceso'),
    ('EN_REVISION',            'Cuenta bajo auditoria por reportes inconsistentes'),
    ('ELIMINADO_LOGICO',       'Cuenta dada de baja conservando historial anonimizado'),
    ('VERIFICADO_KYC',         'Cuenta con identidad y bicicleta validadas documentalmente'),
    ('RESTRINGIDO_REPORTES',   'Cuenta habilitada solo para navegar sin publicar alertas'),
    ('SUSPENDIDO_SPAM',        'Cuenta suspendida por publicacion reiterada de alertas falsas'),
    ('PRUEBA_PILOTO',          'Cuenta participante en fase piloto localidad de Suba'),
    ('BANEADO_PERMANENTE',     'Cuenta bloqueada definitivamente por infraccion grave'),
    ('INACTIVO_90_DIAS',       'Cuenta marcada como inactiva tras tres meses sin actividad'),
    ('PENDIENTE_APROBACION',   'Cuenta institucional en espera de aval administrativo'),
    ('ARCHIVADO',              'Cuenta historica archivada por cierre de ciclo'),
    ('BLOQUEO_PREVENTIVO',     'Cuenta protegida preventivamente ante posible suplantacion'),
    ('ACTIVO_EMBAJADOR',       'Cuenta activa con insignia de embajador vial'),
    ('DESACTIVADO_SEGURIDAD',  'Cuenta desactivada temporalmente por perdida de dispositivo'),
    ('MIGRADO',                'Cuenta importada desde version previa del sistema'),
    ('EN_PAUSA_VOLUNTARIA',    'Cuenta pausada temporalmente por el propio ciclista');

-- 3. Tabla tipo_ruta (20 registros)
INSERT INTO tipo_ruta (nombre, descripcion) VALUES
    ('SEGURA',               'Prioriza iluminacion y ciclorrutas con riesgo minimo'),
    ('RAPIDA',               'Prioriza la menor distancia y tiempo de recorrido'),
    ('ILUMINADA',            'Prioriza corredores con alumbrado publico continuo'),
    ('SOLO_CICLORRUTA',      'Restringe el trazado exclusivamente a ciclorrutas segregadas'),
    ('PLANA_SIN_PENDIENTES', 'Evita ascensos pronunciados priorizando desnivel minimo'),
    ('NOCTURNA_SEGURA',      'Optimizacion especial para rodadas despues de las 18:00'),
    ('FAMILIAR',             'Rutas tranquilas aptas para ciclistas principiantes y ninos'),
    ('ENTRENAMIENTO',        'Recorrido continuo de media y larga distancia para fondo'),
    ('EVITAR_AVENIDAS',      'Evita arterias de alto flujo vehicular pesado'),
    ('CICLOVIA_FESTIVA',     'Integra tramos habilitados en domingos y festivos'),
    ('INTERMODAL_TM',        'Conecta con cicloparqueaderos de estaciones TransMilenio'),
    ('BAJO_TRAFICO',         'Prioriza vias locales residenciales de baja velocidad'),
    ('ALTA_VISIBILIDAD',     'Prioriza vias abiertas con presencia policial y camaras'),
    ('ECOLOGICA',            'Recorrido por parques lineales, humedales y alamedas'),
    ('CORTA_URBANA',         'Trazado directo para desplazamientos menores a 5 km'),
    ('GRUPAL_RODADA',        'Corredores amplios recomendados para pelotones urbanos'),
    ('ACCESIBLE_CARGA',      'Evita bolardos estrechos y puentes sin rampa'),
    ('EVITAR_OBRAS',         'Desvia automaticamente zonas con bloqueos por construccion'),
    ('MIXTA_EQUILIBRADA',    'Balance 50/50 entre tiempo de viaje e indice de seguridad'),
    ('TURISTICA_CULTURAL',   'Conecta ciclorrutas hacia hitos historicos de Bogota');

-- 4. Tabla estado_trayecto (20 registros)
INSERT INTO estado_trayecto (nombre, descripcion) VALUES
    ('EN_CURSO',               'Recorrido activo ciclista en movimiento'),
    ('FINALIZADO',             'Recorrido completado en el destino'),
    ('CANCELADO',              'Recorrido cancelado antes de llegar al destino'),
    ('PAUSADO',                'Recorrido pausado temporalmente por el ciclista'),
    ('DESVIADO',               'Recorrido recalculado tras salir del trazado sugerido'),
    ('INTERRUMPIDO_CLIMA',     'Recorrido detenido por lluvia fuerte o granizada'),
    ('INTERRUMPIDO_FALLA',     'Recorrido detenido por pinchazo o falla mecanica'),
    ('ALERTA_SOS',             'Recorrido con activacion de boton de emergencia'),
    ('EN_ESPERA_INICIO',       'Ruta calculada lista para iniciar navegacion'),
    ('FINALIZADO_SIN_CALIF',   'Recorrido terminado sin valoracion del usuario'),
    ('ABANDONADO_TIMEOUT',     'Recorrido cerrado automaticamente por inactividad GPS'),
    ('EN_REVISION_GPS',        'Recorrido en validacion por salto de coordenadas'),
    ('RECALCULANDO',           'Recorrido ajustando tramo por alerta comunitaria cercana'),
    ('COMPLETADO_PARCIAL',     'Recorrido finalizado en un punto intermedio valido'),
    ('DETENIDO_TRAFICO',       'Recorrido con detencion prolongada en cruce semaforico'),
    ('FINALIZADO_OFFLINE',     'Recorrido sincronizado tras recuperar conexion movil'),
    ('ANULADO_SISTEMA',        'Recorrido descartado por lectura anomala de velocidad'),
    ('SIMULADO',               'Recorrido de prueba generado en modo demostracion'),
    ('EN_PAUSA_SEGURA',        'Ciclista detenido en punto seguro verificado'),
    ('FINALIZADO_VERIFICADO',  'Recorrido validado con puntos de gamificacion acreditados');

-- 5. Tabla categoria_reporte (20 registros; id=3 se mantiene como ROBO para vista_consulta_hurto_bicicleta)
INSERT INTO categoria_reporte (nombre, url_icono, descripcion) VALUES
    ('HUECO',                  'https://cdn.bicisafe.co/icons/hueco.svg',          'Dano grave en la via que afecta al ciclista'),
    ('ZONA_OSCURA',            'https://cdn.bicisafe.co/icons/oscura.svg',         'Tramo con deficiencia de iluminacion publica'),
    ('ROBO',                   'https://cdn.bicisafe.co/icons/robo.svg',           'Punto de hurto de bicicletas o agresion'),
    ('BLOQUEO',                'https://cdn.bicisafe.co/icons/bloqueo.svg',        'Obstaculo que cierra la ciclorruta total o parcialmente'),
    ('ALCANTARILLA_SIN_TAPA',  'https://cdn.bicisafe.co/icons/alcantarilla.svg',   'Rejilla faltante o sumidero abierto peligroso'),
    ('INVASION_VEHICULAR',     'https://cdn.bicisafe.co/icons/invasion.svg',       'Automovil o motocicleta estacionado sobre ciclorruta'),
    ('INUNDACION_CHARCO',      'https://cdn.bicisafe.co/icons/inundacion.svg',     'Acumulacion de agua lluvia que cubre el carril bici'),
    ('OBRA_SIN_SENALIZAR',     'https://cdn.bicisafe.co/icons/obra.svg',           'Excavacion o escombros sin cinta ni senalizacion nocturna'),
    ('VIDRIOS_ESCOMBROS',      'https://cdn.bicisafe.co/icons/vidrios.svg',        'Material cortopunzante o gravilla suelta en la calzada'),
    ('SEMAFORO_DANADO',        'https://cdn.bicisafe.co/icons/semaforo.svg',       'Interseccion semaforica fuera de servicio o intermitente'),
    ('INTENTO_HURTO',          'https://cdn.bicisafe.co/icons/intento_hurto.svg',  'Actividad sospechosa o intimidacion sin consumo de hurto'),
    ('ACCIDENTE_VIAL',         'https://cdn.bicisafe.co/icons/accidente.svg',      'Colision o caida de ciclista que requiere atencion'),
    ('PUENTE_DETERIORADO',     'https://cdn.bicisafe.co/icons/puente.svg',         'Lamina suelta o baranda danada en puente ciclopeatonal'),
    ('BOLARDO_DANADO',         'https://cdn.bicisafe.co/icons/bolardo.svg',        'Separador vial roto o atravesado en el carril'),
    ('ARBOL_CAIDO',            'https://cdn.bicisafe.co/icons/arbol.svg',          'Ramas o arbol obstruyendo el paso ciclista'),
    ('PERROS_SUELTOS',         'https://cdn.bicisafe.co/icons/perros.svg',         'Presencia de animales sueltos agresivos en la via'),
    ('CIERRE_POLICIAL',        'https://cdn.bicisafe.co/icons/cierre.svg',         'Desvio operativo por evento o control de autoridad'),
    ('FALTA_DEMARCACION',      'https://cdn.bicisafe.co/icons/demarcacion.svg',    'Pintura y senalizacion horizontal borrada en cruce'),
    ('DESNIVEL_PELIGROSO',     'https://cdn.bicisafe.co/icons/desnivel.svg',       'Escalón o junta de dilatacion pronunciada en pavimento'),
    ('PUNTO_SEGURO_APOYO',     'https://cdn.bicisafe.co/icons/punto_seguro.svg',   'CAI, estacion o taller aliado disponible para auxilio');

-- 6. Tabla estado_reporte (20 registros; id=1 ACTIVO, id=3 MODERADO, id=4 ELIMINADO se mantienen)
INSERT INTO estado_reporte (nombre, descripcion) VALUES
    ('ACTIVO',               'Reporte publicado y visible en el mapa'),
    ('INACTIVO',             'Desactivado por revision comunitaria o administrativa'),
    ('MODERADO',             'Revisado y aprobado por el administrador'),
    ('ELIMINADO',            'Eliminado por spam o informacion falsa'),
    ('PENDIENTE_REVISION',   'Reporte recien creado en cola de verificacion'),
    ('RESUELTO',             'Incidente solucionado y confirmado por la comunidad'),
    ('EXPIRADO',             'Reporte cerrado automaticamente al cumplir su vigencia'),
    ('VERIFICADO_CAMPO',     'Confirmado presencialmente por lider ciclista o agente'),
    ('EN_INVESTIGACION',     'Alerta de hurto escalada a autoridades competentes'),
    ('DUPLICADO',            'Agrupado con otro reporte activo en el mismo punto'),
    ('ALTA_PRIORIDAD',       'Destacado en mapa por riesgo critico inmediato'),
    ('REABIERTO',            'Reactivado tras reaparecer el dano en la via'),
    ('OCULTO_TEMPORAL',      'Oculto preventivamente mientras se valida evidencia'),
    ('ARCHIVADO_HISTORICO',  'Conservado solo para analitica estadistica de calor'),
    ('RECHAZADO_EVIDENCIA',  'Descartado por fotografia ilegible o fuera de ubicacion'),
    ('EN_ATENCION_IDU',      'Trasladado a entidad distrital para mantenimiento vial'),
    ('BICICLETA_RECUPERADA', 'Caso de hurto cerrado exitosamente con recuperacion'),
    ('PENDIENTE_FOTO',       'Publicado con solicitud de evidencia fotografica adicional'),
    ('VALIDADO_COMUNIDAD',   'Aprobado por consenso de multiples ciclistas'),
    ('SUSPENDIDO_ADMIN',     'Pausado por moderador para ajuste de categoria');

-- 7. Tabla severidad_reporte (3 registros maximos permitidos por CHECK nivel_orden BETWEEN 1 AND 3 y UNIQUE)
INSERT INTO severidad_reporte (nombre, nivel_orden, descripcion) VALUES
    ('BAJA',  1, 'Incidente leve que requiere precaucion moderada sin bloquear el paso'),
    ('MEDIA', 2, 'Incidente relevante que exige desvio parcial o reduccion de velocidad'),
    ('ALTA',  3, 'Incidente critico de alto riesgo vial o de seguridad personal');

-- 8. Tabla marca_bicicleta (20 registros)
INSERT INTO marca_bicicleta (nombre) VALUES
    ('GW'), ('Trek'), ('Specialized'), ('Scott'), ('Giant'),
    ('Cannondale'), ('Bianchi'), ('Orbea'), ('Cliff'), ('Optimus'),
    ('Otra'), ('Merida'), ('Canyon'), ('BMC'), ('Pinarello'),
    ('Santa Cruz'), ('Cube'), ('GT'), ('Kona'), ('Marin');

-- 9. Tabla tipo_via (20 registros)
INSERT INTO tipo_via (nombre, descripcion) VALUES
    ('CICLORRUTA',            'Via exclusiva para bicicletas con senalizacion oficial'),
    ('CARRIL_MIXTO',          'Carril compartido con vehiculos motorizados'),
    ('CICLOVIA_DOMINICAL',    'Habilitada para ciclistas domingos y festivos'),
    ('VIA_NORMAL',            'Via vehicular sin infraestructura ciclista'),
    ('BICICARRIL_SEGREGADO',  'Carril sobre calzada delimitado con tachones y bolardos'),
    ('ALAMEDA_CICLOPEATONAL', 'Corredor verde compartido de baja velocidad'),
    ('PUENTE_CICLOPEATONAL',  'Paso elevado exclusivo para peatones y ciclistas'),
    ('AVENIDA_ARTERIAL',      'Corredor vial principal de alto flujo vehicular'),
    ('VIA_LOCAL_BARRIAL',     'Calle residencial secundaria con trafico calmado'),
    ('CARRIL_PREFERENCIAL',   'Carril derecho con prioridad ciclista demarcada'),
    ('SENDEROS_HUMEDAL',      'Camino ecologico autorizado en ronda de humedal'),
    ('PARQUE_LINEAL',         'Trazado recreativo y de conexion dentro de parque'),
    ('GLORIETA_CON_PASO',     'Interseccion circular con demarcacion ciclista'),
    ('TUNEL_CICLISTA',        'Paso deprimido iluminado para cruce de autopista'),
    ('ZONA_30',               'Area urbana con limite de velocidad de 30 km/h'),
    ('VIA_PEATONAL_COMPART',  'Paseo peatonal con circulacion ciclista permitida'),
    ('BERMA_INTERMUNICIPAL',  'Corredor de conexion hacia municipios vecinos'),
    ('CARRIL_BUS_BICI',       'Carril compartido entre transporte publico y bicicletas'),
    ('CICLOPUENTE_METALICO',  'Estructura metalica temporal o modular para ciclistas'),
    ('CAMINO_RURAL_VEREDAL',  'Via destapada o placa huella en bordes de ciudad');

-- 10. Tabla nivel (20 registros progresivos sin traslape de puntos)
INSERT INTO nivel (nombre, puntos_minimos, puntos_maximos, url_icono, descripcion) VALUES
    ('Explorador Novato',     0,     249,   'https://cdn.bicisafe.co/levels/nivel_01.png', 'Primeros pedaleos registrados en BiciSafe'),
    ('Explorador Urbano',     250,   499,   'https://cdn.bicisafe.co/levels/nivel_02.png', 'Ciclista que inicia sus rutas seguras diarias'),
    ('Ciclista Bronce I',     500,   999,   'https://cdn.bicisafe.co/levels/nivel_03.png', 'Usuario constante en corredores de Bogota'),
    ('Ciclista Bronce II',    1000,  1499,  'https://cdn.bicisafe.co/levels/nivel_04.png', 'Aportante de primeros reportes comunitarios'),
    ('Ciclista Plata I',      1500,  2249,  'https://cdn.bicisafe.co/levels/nivel_05.png', 'Contribuidor activo de rutas y alertas viales'),
    ('Ciclista Plata II',     2250,  2999,  'https://cdn.bicisafe.co/levels/nivel_06.png', 'Referente de movilidad segura en su localidad'),
    ('Ciclista Plata III',    3000,  3999,  'https://cdn.bicisafe.co/levels/nivel_07.png', 'Navegante experimentado en horarios mixtos'),
    ('Ciclista Oro I',        4000,  4999,  'https://cdn.bicisafe.co/levels/nivel_08.png', 'Embajador de la movilidad sostenible en Bogota'),
    ('Ciclista Oro II',       5000,  6249,  'https://cdn.bicisafe.co/levels/nivel_09.png', 'Protector activo de la red de ciclorrutas'),
    ('Ciclista Oro III',      6250,  7499,  'https://cdn.bicisafe.co/levels/nivel_10.png', 'Lider comunitario con alta racha de seguridad'),
    ('Ciclista Platino I',    7500,  8749,  'https://cdn.bicisafe.co/levels/nivel_11.png', 'Especialista en prevencion de puntos criticos'),
    ('Ciclista Platino II',   8750,  9999,  'https://cdn.bicisafe.co/levels/nivel_12.png', 'Veterano de miles de kilometros seguros'),
    ('BiciSafe Pro I',        10000, 12499, 'https://cdn.bicisafe.co/levels/nivel_13.png', 'Nivel profesional reconocido por la comunidad'),
    ('BiciSafe Pro II',       12500, 14999, 'https://cdn.bicisafe.co/levels/nivel_14.png', 'Mentor de nuevos ciclistas urbanos'),
    ('Guardian Vial I',       15000, 17999, 'https://cdn.bicisafe.co/levels/nivel_15.png', 'Centinela de seguridad en corredores nocturnos'),
    ('Guardian Vial II',      18000, 21999, 'https://cdn.bicisafe.co/levels/nivel_16.png', 'Colaborador estrella en alertas tempranas'),
    ('Maestro de Ruta I',     22000, 26999, 'https://cdn.bicisafe.co/levels/nivel_17.png', 'Dominio total de la red cicloinclusiva'),
    ('Maestro de Ruta II',    27000, 32999, 'https://cdn.bicisafe.co/levels/nivel_18.png', 'Pionero de enrutamiento seguro en Bogota'),
    ('Leyenda Ciclista',      33000, 39999, 'https://cdn.bicisafe.co/levels/nivel_19.png', 'Insignia honorifica por trayectoria ejemplar'),
    ('Leyenda BiciSafe Max',  40000, NULL,  'https://cdn.bicisafe.co/levels/nivel_20.png', 'Maximo rango historico dentro de BiciSafe');

-- 11. Tabla nodo_vial (20 nodos geograficos reales en Bogota, SRID 4326)
INSERT INTO nodo_vial (ubicacion) VALUES
    (ST_GeomFromText('POINT(-74.0636 4.6682)', 4326)), -- 1: Chapinero Calle 63
    (ST_GeomFromText('POINT(-74.0678 4.6534)', 4326)), -- 2: Calle 45 / Carrera 13
    (ST_GeomFromText('POINT(-74.0836 4.6368)', 4326)), -- 3: NQS Calle 26
    (ST_GeomFromText('POINT(-74.0945 4.6489)', 4326)), -- 4: Calle 26 Universidad Nacional
    (ST_GeomFromText('POINT(-74.0721 4.7110)', 4326)), -- 5: Suba Av Boyaca Calle 127
    (ST_GeomFromText('POINT(-74.0452 4.7235)', 4326)), -- 6: Calle 127 Autopista Norte
    (ST_GeomFromText('POINT(-74.0854 4.7382)', 4326)), -- 7: Portal Suba Av Ciudad de Cali
    (ST_GeomFromText('POINT(-74.0928 4.7495)', 4326)), -- 8: Suba Tibabuyes / Lisboa
    (ST_GeomFromText('POINT(-74.0548 4.6765)', 4326)), -- 9: Zona T / Calle 85
    (ST_GeomFromText('POINT(-74.0489 4.6942)', 4326)), -- 10: Calle 100 Carrera 15
    (ST_GeomFromText('POINT(-74.0762 4.6145)', 4326)), -- 11: Centro Internacional / Calle 19
    (ST_GeomFromText('POINT(-74.0985 4.6280)', 4326)), -- 12: Puente Aranda / Calle 13
    (ST_GeomFromText('POINT(-74.1142 4.6615)', 4326)), -- 13: Salitre / Av Boyaca Calle 26
    (ST_GeomFromText('POINT(-74.1024 4.6912)', 4326)), -- 14: Calle 80 / Av Boyaca
    (ST_GeomFromText('POINT(-74.1210 4.7085)', 4326)), -- 15: Portal 80 / Engativa
    (ST_GeomFromText('POINT(-74.1355 4.6310)', 4326)), -- 16: Kennedy / Av Americas
    (ST_GeomFromText('POINT(-74.1480 4.6155)', 4326)), -- 17: Banderas / Av Primero de Mayo
    (ST_GeomFromText('POINT(-74.0885 4.5940)', 4326)), -- 18: Restrepo / Calle 17 Sur
    (ST_GeomFromText('POINT(-74.0790 4.5785)', 4326)), -- 19: San Cristobal / Parque Velodromo
    (ST_GeomFromText('POINT(-74.0320 4.7480)', 4326)); -- 20: Usaquen / Calle 170

-- 12. Tabla usuario (20 registros)
INSERT INTO usuario (primer_nombre, segundo_nombre, primer_apellido, segundo_apellido, telefono, correo, contrasena_hash, id_rol, id_estado, esta_verificado, fecha_ultimo_acceso) VALUES
    ('Juan',      'Esteban',   'Trujillo',   'Ceron',     '3104567890', 'juan.trujillo@bicisafe.co',     '$2b$12$KIX9v8mQ1z7L0pR4wE2nUe9H7sT3vB5cX1aZ8yM6qW4rP0oI2uY7a', 2,  1, TRUE,  '2026-12-03 06:45:00'),
    ('Hernando',  NULL,        'Luengas',    'Mora',      '3119876543', 'hernando.luengas@bicisafe.co',  '$2b$12$8aB2cD4eF6gH8iJ0kL2mNe4O6pQ8rS0tU2vW4xY6zA8bC0dE2fG4h', 1,  1, TRUE,  '2026-12-02 19:45:00'),
    ('Alan',      NULL,        'Romero',     'Diaz',      '3123456789', 'alan.romero@bicisafe.co',       '$2b$12$1qW2eR3tY4uI5oP6aS7dFe8G9hJ0kL1zX2cV3bN4mQ5wE6rT7yU8i', 1,  1, TRUE,  '2026-12-02 18:20:00'),
    ('Andres',    'Felipe',    'Pinzon',     'Rojas',     '3156789012', 'andres.pinzon@bicisafe.co',     '$2b$12$9zX8cV7bN6mA5sD4fG3hJe2K1lP0oI9uY8tR7eW6qQ5wE4rT3yU2i', 3,  1, TRUE,  '2026-12-03 06:50:00'),
    ('Camila',    'Andrea',    'Rodriguez',  'Gomez',     '3201122334', 'camila.rodriguez@bicisafe.co',  '$2b$12$5tG6yH7uJ8iK9oL0pZ1xCe2V3bN4mQ5wE6rT7yU8iO9pA0sD1fG2h', 1,  1, TRUE,  '2026-12-01 18:10:00'),
    ('Santiago',  NULL,        'Gomez',      'Pardo',     '3009988776', 'santiago.gomez@bicisafe.co',    '$2b$12$3eD4rF5tG6yH7uJ8iK9oLe0P1aS2dF3gH4jK5lZ6xC7vB8nM9qW0e', 1,  2, FALSE, NULL),
    ('Valentina', 'Sofia',     'Martinez',   'Vargas',    '3132233445', 'valentina.martinez@bicisafe.co','$2b$12$A1b2C3d4E5f6G7h8I9j0Kl1M2n3O4p5Q6r7S8t9U0v1W2x3Y4z5A6', 1,  1, TRUE,  '2026-12-02 21:05:00'),
    ('Mateo',     'Alejandro', 'Castillo',   'Ruiz',      '3145566778', 'mateo.castillo@bicisafe.co',    '$2b$12$B2c3D4e5F6g7H8i9J0k1Lm2N3o4P5q6R7s8T9u0V1w2X3y4Z5a6B7', 4,  1, TRUE,  '2026-12-02 15:30:00'),
    ('Laura',     'Natalia',   'Fernandez',  'Ortiz',     '3167788990', 'laura.fernandez@bicisafe.co',   '$2b$12$C3d4E5f6G7h8I9j0K1l2Mn3O4p5Q6r7S8t9U0v1W2x3Y4z5A6b7C8', 1,  1, TRUE,  '2026-12-03 05:55:00'),
    ('Daniel',    'Mauricio',  'Herrera',    'Salazar',   '3178899001', 'daniel.herrera@bicisafe.co',    '$2b$12$D4e5F6g7H8i9J0k1L2m3No4P5q6R7s8T9u0V1w2X3y4Z5a6B7c8D9', 8,  1, TRUE,  '2026-12-01 20:40:00'),
    ('Paula',     'Jimena',    'Rios',       'Cardona',   '3189900112', 'paula.rios@bicisafe.co',        '$2b$12$E5f6G7h8I9j0K1l2M3n4Op5Q6r7S8t9U0v1W2x3Y4z5A6b7C8d9E0', 1,  8, TRUE,  '2026-12-02 17:15:00'),
    ('Sebastian', NULL,        'Moreno',     'Pena',      '3191011121', 'sebastian.moreno@bicisafe.co',  '$2b$12$F6g7H8i9J0k1L2m3N4o5Pq6R7s8T9u0V1w2X3y4Z5a6B7c8D9e0F1', 1,  1, TRUE,  '2026-11-30 14:22:00'),
    ('Natalia',   'Carolina',  'Suarez',     'Beltran',   '3212123242', 'natalia.suarez@bicisafe.co',    '$2b$12$G7h8I9j0K1l2M3n4O5p6Qr7S8t9U0v1W2x3Y4z5A6b7C8d9E0f1G2', 6,  1, TRUE,  '2026-12-02 11:40:00'),
    ('Camilo',    'Andres',    'Vargas',     'Quintero',  '3223234353', 'camilo.vargas@bicisafe.co',     '$2b$12$H8i9J0k1L2m3N4o5P6q7Rs8T9u0V1w2X3y4Z5a6B7c8D9e0F1g2H3', 1,  4, FALSE, NULL),
    ('Mariana',   NULL,        'Torres',     'Arias',     '3234345464', 'mariana.torres@bicisafe.co',    '$2b$12$I9j0K1l2M3n4O5p6Q7r8St9U0v1W2x3Y4z5A6b7C8d9E0f1G2h3I4', 1,  1, TRUE,  '2026-12-02 22:10:00'),
    ('Nicolas',   'Eduardo',   'Ramirez',    'Acosta',   '3015456575', 'nicolas.ramirez@bicisafe.co',   '$2b$12$J0k1L2m3N4o5P6q7R8s9Tu0V1w2X3y4Z5a6B7c8D9e0F1g2H3i4J5', 10, 1, TRUE,  '2026-12-03 06:12:00'),
    ('Gabriela',  'Alejandra', 'Mendoza',    'Castro',    '3026567686', 'gabriela.mendoza@bicisafe.co',  '$2b$12$K1l2M3n4O5p6Q7r8S9t0Uv1W2x3Y4z5A6b7C8d9E0f1G2h3I4j5K6', 1,  1, TRUE,  '2026-11-29 16:05:00'),
    ('Felipe',    'Antonio',   'Jimenez',    'Navarro',   '3047678797', 'felipe.jimenez@bicisafe.co',    '$2b$12$L2m3N4o5P6q7R8s9T0u1Vw2X3y4Z5a6B7c8D9e0F1g2H3i4J5k6L7', 1,  3, TRUE,  '2026-10-15 09:30:00'),
    ('Diana',     'Marcela',   'Ortiz',      'Pacheco',   '3058789808', 'diana.ortiz@bicisafe.co',       '$2b$12$M3n4O5p6Q7r8S9t0U1v2Wx3Y4z5A6b7C8d9E0f1G2h3I4j5K6l7M8', 12, 17, TRUE, '2026-12-02 20:00:00'),
    ('Jairo',     'Alonso',    'Cardenas',   'Medina',    '3109890919', 'jairo.cardenas@bicisafe.co',    '$2b$12$N4o5P6q7R8s9T0u1V2w3Xy4Z5a6B7c8D9e0F1g2H3i4J5k6L7m8N9', 5,  1, TRUE,  '2026-12-03 06:30:00');

-- 13. Tabla gamificacion (20 registros, 1 por usuario)
INSERT INTO gamificacion (id_usuario, puntos_totales, racha_dias_actual, racha_dias_maxima, kilometros_totales, riesgo_evitado_total, fecha_ultima_actividad) VALUES
    (1,  11250, 14, 21, 642.500, 34.4500, '2026-12-03 06:45:00'),
    (2,  4320,   7, 12, 285.200, 15.8000, '2026-12-02 19:45:00'),
    (3,  1880,   4,  9, 134.800,  7.1200, '2026-12-02 18:20:00'),
    (4,  6490,  11, 16, 418.900, 22.6000, '2026-12-03 06:50:00'),
    (5,  810,    2,  5,  59.400,  3.5000, '2026-12-01 18:10:00'),
    (6,  120,    0,  2,  11.000,  0.4000, '2026-11-10 10:00:00'),
    (7,  3250,   6, 11, 215.750, 11.9000, '2026-12-02 21:05:00'),
    (8,  5410,   8, 15, 360.100, 18.7500, '2026-12-02 15:30:00'),
    (9,  9120,  13, 19, 530.400, 29.3000, '2026-12-03 05:55:00'),
    (10, 15800, 18, 25, 890.600, 48.2000, '2026-12-01 20:40:00'),
    (11, 2670,   5,  8, 178.300,  9.4500, '2026-12-02 17:15:00'),
    (12, 410,    1,  4,  34.900,  1.8500, '2026-11-30 14:22:00'),
    (13, 7890,  10, 14, 475.000, 25.1000, '2026-12-02 11:40:00'),
    (14, 0,      0,  0,   0.000,  0.0000, NULL),
    (15, 1340,   3,  6,  92.150,  5.1000, '2026-12-02 22:10:00'),
    (16, 13200, 15, 22, 745.800, 41.0500, '2026-12-03 06:12:00'),
    (17, 690,    2,  5,  48.600,  2.7500, '2026-11-29 16:05:00'),
    (18, 210,    0,  3,  19.200,  0.9500, '2026-10-15 09:30:00'),
    (19, 23400, 22, 30, 1240.500, 67.8000,'2026-12-02 20:00:00'),
    (20, 4890,   9, 13, 312.400, 16.9000, '2026-12-03 06:30:00');

-- 14. Tabla bicicleta (20 registros)
INSERT INTO bicicleta (id_usuario, id_marca, modelo, color, numero_marco, url_fotografia) VALUES
    (1,  1,  'Hyena Pro 29',        'Negro Mate / Rojo',  'GW-2026-8841',  'https://cdn.bicisafe.co/bikes/bici_01.jpg'),
    (2,  2,  'Marlin 7 Gen 3',      'Azul Marino',        'TRK-9920-BG',   'https://cdn.bicisafe.co/bikes/bici_02.jpg'),
    (3,  3,  'Rockhopper Sport',    'Gris Titanio',       'SPC-4410-CO',   'https://cdn.bicisafe.co/bikes/bici_03.jpg'),
    (4,  4,  'Aspect 950',          'Verde Oliva',        'SCT-7731-BG',   'https://cdn.bicisafe.co/bikes/bici_04.jpg'),
    (5,  5,  'Talon 2',             'Blanco Perla',       'GNT-3109-CO',   'https://cdn.bicisafe.co/bikes/bici_05.jpg'),
    (6,  6,  'Trail 5',             'Naranja Neon',       'CNN-5521-BG',   'https://cdn.bicisafe.co/bikes/bici_06.jpg'),
    (7,  7,  'Duel 29S',            'Celeste Bianchi',    'BNC-6632-CO',   'https://cdn.bicisafe.co/bikes/bici_07.jpg'),
    (8,  8,  'Alma H30',            'Negro / Dorado',     'ORB-7743-BG',   'https://cdn.bicisafe.co/bikes/bici_08.jpg'),
    (9,  9,  'Muddy 29',            'Rojo Carmesi',       'CLF-8854-CO',   'https://cdn.bicisafe.co/bikes/bici_09.jpg'),
    (10, 10, 'Tucana 29',           'Azul Electrico',     'OPT-9965-BG',   'https://cdn.bicisafe.co/bikes/bici_10.jpg'),
    (11, 12, 'Big Nine 300',        'Verde Esmeralda',    'MRD-1076-CO',   'https://cdn.bicisafe.co/bikes/bici_11.jpg'),
    (12, 13, 'Grand Canyon 6',      'Gris Grafito',       'CYN-2187-BG',   'https://cdn.bicisafe.co/bikes/bici_12.jpg'),
    (13, 14, 'Twostroke AL Five',   'Blanco / Negro',     'BMC-3298-CO',   'https://cdn.bicisafe.co/bikes/bici_13.jpg'),
    (14, 15, 'Dogma X Ruta',        'Rojo Ferrari',       'PNR-4309-BG',   'https://cdn.bicisafe.co/bikes/bici_14.jpg'),
    (15, 16, 'Chameleon AL',        'Amarillo Mostaza',   'SCZ-5410-CO',   'https://cdn.bicisafe.co/bikes/bici_15.jpg'),
    (16, 17, 'Attention SLX',       'Azul Petroleo',      'CUB-6521-BG',   'https://cdn.bicisafe.co/bikes/bici_16.jpg'),
    (17, 18, 'Avalanche Comp',      'Morado Oscuro',      'GTT-7632-CO',   'https://cdn.bicisafe.co/bikes/bici_17.jpg'),
    (18, 19, 'Lana i 29',           'Verde Bosque',       'KON-8743-BG',   'https://cdn.bicisafe.co/bikes/bici_18.jpg'),
    (19, 20, 'Bobcat Trail 4',      'Plata Metalizado',   'MRN-9854-CO',   'https://cdn.bicisafe.co/bikes/bici_19.jpg'),
    (20, 1,  'Sacramento Gravel',   'Arena / Negro',      'GW-2026-9902',  'https://cdn.bicisafe.co/bikes/bici_20.jpg');

-- 15. Tabla trayecto (20 registros en corredores reales de Bogota)
INSERT INTO trayecto (id_usuario, id_tipo_ruta, distancia_kilometros, duracion_minutos, indice_riesgo_evitado, punto_origen, punto_destino, ruta_geometria, fecha_inicio, fecha_fin, id_estado, valoracion, nota_valoracion) VALUES
    (1,  1, 6.450,  22.50, 0.8200, ST_GeomFromText('POINT(-74.0836 4.6368)', 4326), ST_GeomFromText('POINT(-74.0678 4.6534)', 4326), ST_GeomFromText('LINESTRING(-74.0836 4.6368, -74.0750 4.6450, -74.0678 4.6534)', 4326), '2026-11-28 07:30:00', '2026-11-28 07:52:30', 2,  5, 'Ciclorruta de la NQS muy fluida e iluminada'),
    (2,  1, 8.120,  29.00, 0.7600, ST_GeomFromText('POINT(-74.0678 4.6534)', 4326), ST_GeomFromText('POINT(-74.0636 4.6682)', 4326), ST_GeomFromText('LINESTRING(-74.0678 4.6534, -74.0655 4.6608, -74.0636 4.6682)', 4326), '2026-11-28 07:05:00', '2026-11-28 07:34:00', 2,  4, 'Buen trazado evitando tramos oscuros'),
    (3,  2, 5.300,  17.00, 0.4100, ST_GeomFromText('POINT(-74.0945 4.6489)', 4326), ST_GeomFromText('POINT(-74.0836 4.6368)', 4326), ST_GeomFromText('LINESTRING(-74.0945 4.6489, -74.0890 4.6420, -74.0836 4.6368)', 4326), '2026-11-28 18:45:00', '2026-11-28 19:02:00', 2,  4, 'Ruta rapida sin novedades'),
    (4,  1, 9.800,  35.00, 0.8900, ST_GeomFromText('POINT(-74.0721 4.7110)', 4326), ST_GeomFromText('POINT(-74.0452 4.7235)', 4326), ST_GeomFromText('LINESTRING(-74.0721 4.7110, -74.0580 4.7175, -74.0452 4.7235)', 4326), '2026-11-29 06:10:00', '2026-11-29 06:45:00', 2,  5, 'Excelente alternativa por ciclorruta Calle 127'),
    (5,  3, 3.200,  14.00, 0.6500, ST_GeomFromText('POINT(-74.0636 4.6682)', 4326), ST_GeomFromText('POINT(-74.0678 4.6534)', 4326), ST_GeomFromText('LINESTRING(-74.0636 4.6682, -74.0657 4.6600, -74.0678 4.6534)', 4326), '2026-12-03 06:55:00', NULL,                  1,  NULL, NULL),
    (7,  6, 7.600,  26.00, 0.8800, ST_GeomFromText('POINT(-74.0548 4.6765)', 4326), ST_GeomFromText('POINT(-74.0489 4.6942)', 4326), ST_GeomFromText('LINESTRING(-74.0548 4.6765, -74.0518 4.6850, -74.0489 4.6942)', 4326), '2026-11-29 20:15:00', '2026-11-29 20:41:00', 2,  5, 'Muy buena iluminacion en Carrera 15 de noche'),
    (8,  4, 11.400, 38.50, 0.9100, ST_GeomFromText('POINT(-74.0854 4.7382)', 4326), ST_GeomFromText('POINT(-74.0721 4.7110)', 4326), ST_GeomFromText('LINESTRING(-74.0854 4.7382, -74.0790 4.7245, -74.0721 4.7110)', 4326), '2026-11-30 06:30:00', '2026-11-30 07:08:30', 2,  5, 'Conexion directa desde Portal Suba'),
    (9,  1, 14.200, 48.00, 0.8700, ST_GeomFromText('POINT(-74.0928 4.7495)', 4326), ST_GeomFromText('POINT(-74.0636 4.6682)', 4326), ST_GeomFromText('LINESTRING(-74.0928 4.7495, -74.0780 4.7090, -74.0636 4.6682)', 4326), '2026-11-30 05:45:00', '2026-11-30 06:33:00', 2,  5, 'Trayecto largo sin incidentes'),
    (10, 8, 18.500, 52.00, 0.7900, ST_GeomFromText('POINT(-74.1142 4.6615)', 4326), ST_GeomFromText('POINT(-74.0320 4.7480)', 4326), ST_GeomFromText('LINESTRING(-74.1142 4.6615, -74.0730 4.7045, -74.0320 4.7480)', 4326), '2026-12-01 06:00:00', '2026-12-01 06:52:00', 2,  4, 'Excelente ritmo por Av Boyaca'),
    (11, 11, 4.850, 18.00, 0.7400, ST_GeomFromText('POINT(-74.1210 4.7085)', 4326), ST_GeomFromText('POINT(-74.1024 4.6912)', 4326), ST_GeomFromText('LINESTRING(-74.1210 4.7085, -74.1115 4.6998, -74.1024 4.6912)', 4326), '2026-12-01 07:15:00', '2026-12-01 07:33:00', 2,  4, 'Ciclorruta Calle 80 despejada'),
    (12, 2, 6.100,  21.00, 0.3500, ST_GeomFromText('POINT(-74.0985 4.6280)', 4326), ST_GeomFromText('POINT(-74.0762 4.6145)', 4326), ST_GeomFromText('LINESTRING(-74.0985 4.6280, -74.0870 4.6210, -74.0762 4.6145)', 4326), '2026-12-01 12:10:00', '2026-12-01 12:31:00', 2,  3, 'Algo de congestion vehicular en Calle 13'),
    (13, 1, 7.950,  27.50, 0.8500, ST_GeomFromText('POINT(-74.0489 4.6942)', 4326), ST_GeomFromText('POINT(-74.0636 4.6682)', 4326), ST_GeomFromText('LINESTRING(-74.0489 4.6942, -74.0560 4.6810, -74.0636 4.6682)', 4326), '2026-12-01 17:40:00', '2026-12-01 18:07:30', 2,  5, 'Regreso seguro hora pico'),
    (15, 6, 5.400,  20.00, 0.8100, ST_GeomFromText('POINT(-74.0762 4.6145)', 4326), ST_GeomFromText('POINT(-74.0885 4.5940)', 4326), ST_GeomFromText('LINESTRING(-74.0762 4.6145, -74.0820 4.6042, -74.0885 4.5940)', 4326), '2026-12-01 21:10:00', '2026-12-01 21:30:00', 2,  4, 'Buen acompanamiento de alertas nocturnas'),
    (16, 13, 10.300,34.00, 0.9200, ST_GeomFromText('POINT(-74.1355 4.6310)', 4326), ST_GeomFromText('POINT(-74.0945 4.6489)', 4326), ST_GeomFromText('LINESTRING(-74.1355 4.6310, -74.1150 4.6400, -74.0945 4.6489)', 4326), '2026-12-02 06:20:00', '2026-12-02 06:54:00', 2,  5, 'Corredor Av Americas muy seguro en la manana'),
    (17, 7, 4.100,  16.50, 0.7200, ST_GeomFromText('POINT(-74.1480 4.6155)', 4326), ST_GeomFromText('POINT(-74.1355 4.6310)', 4326), ST_GeomFromText('LINESTRING(-74.1480 4.6155, -74.1415 4.6230, -74.1355 4.6310)', 4326), '2026-12-02 09:15:00', '2026-12-02 09:31:30', 3,  2, 'Cancelado por lluvia fuerte en Banderas'),
    (19, 16, 15.600,46.00, 0.9000, ST_GeomFromText('POINT(-74.0790 4.5785)', 4326), ST_GeomFromText('POINT(-74.0548 4.6765)', 4326), ST_GeomFromText('LINESTRING(-74.0790 4.5785, -74.0670 4.6275, -74.0548 4.6765)', 4326), '2026-12-02 19:00:00', '2026-12-02 19:46:00', 2,  5, 'Rodada grupal nocturna impecable'),
    (20, 1, 6.800,  23.00, 0.8400, ST_GeomFromText('POINT(-74.0885 4.5940)', 4326), ST_GeomFromText('POINT(-74.0836 4.6368)', 4326), ST_GeomFromText('LINESTRING(-74.0885 4.5940, -74.0860 4.6150, -74.0836 4.6368)', 4326), '2026-12-03 06:05:00', '2026-12-03 06:28:00', 2,  5, 'Excelente trazado hacia el CEET Carrera 30'),
    (1,  19, 12.100,40.00, 0.8600, ST_GeomFromText('POINT(-74.0836 4.6368)', 4326), ST_GeomFromText('POINT(-74.0721 4.7110)', 4326), ST_GeomFromText('LINESTRING(-74.0836 4.6368, -74.0780 4.6740, -74.0721 4.7110)', 4326), '2026-12-02 17:10:00', '2026-12-02 17:50:00', 2,  5, 'Ruta equilibrada NQS hacia Suba'),
    (4,  18, 8.400,  30.00, 0.8300, ST_GeomFromText('POINT(-74.0452 4.7235)', 4326), ST_GeomFromText('POINT(-74.0854 4.7382)', 4326), ST_GeomFromText('LINESTRING(-74.0452 4.7235, -74.0650 4.7310, -74.0854 4.7382)', 4326), '2026-12-03 06:40:00', NULL,                  1,  NULL, NULL),
    (9,  1, 9.250,  31.50, 0.8800, ST_GeomFromText('POINT(-74.0636 4.6682)', 4326), ST_GeomFromText('POINT(-74.0928 4.7495)', 4326), ST_GeomFromText('LINESTRING(-74.0636 4.6682, -74.0782 4.7088, -74.0928 4.7495)', 4326), '2026-12-02 18:15:00', '2026-12-02 18:46:30', 2,  5, 'Retorno seguro hacia Suba Tibabuyes');

-- 16. Tabla tramo_vial (20 tramos conectando los 20 nodos viales; trigger calcula x1,y1,x2,y2)
INSERT INTO tramo_vial (nombre_via, id_tipo_via, iluminacion, indice_riesgo, altitud_inicio_metros, altitud_fin_metros, geometria, nodo_origen, nodo_destino, costo_base, costo_reverso) VALUES
    ('Ciclorruta Carrera 30 NQS',         1,  TRUE,  0.1800, 2560.00, 2568.50, ST_GeomFromText('LINESTRING(-74.0836 4.6368, -74.0678 4.6534)', 4326), 3,  2,  1.25, 1.30),
    ('Ciclorruta Carrera 13',             1,  TRUE,  0.2400, 2568.50, 2580.00, ST_GeomFromText('LINESTRING(-74.0678 4.6534, -74.0636 4.6682)', 4326), 2,  1,  1.15, 1.15),
    ('Avenida Calle 26 El Dorado',        1,  TRUE,  0.2100, 2555.00, 2560.00, ST_GeomFromText('LINESTRING(-74.0945 4.6489, -74.0836 4.6368)', 4326), 4,  3,  1.40, 1.40),
    ('Avenida Calle 127 Suba',            2,  FALSE, 0.6200, 2572.00, 2590.00, ST_GeomFromText('LINESTRING(-74.0721 4.7110, -74.0452 4.7235)', 4326), 5,  6,  2.10, 2.25),
    ('Ciclorruta Av Suba Portal',         1,  TRUE,  0.2900, 2565.00, 2572.00, ST_GeomFromText('LINESTRING(-74.0854 4.7382, -74.0721 4.7110)', 4326), 7,  5,  1.50, 1.55),
    ('Alameda Suba Tibabuyes',            6,  FALSE, 0.6800, 2558.00, 2565.00, ST_GeomFromText('LINESTRING(-74.0928 4.7495, -74.0854 4.7382)', 4326), 8,  7,  2.30, 2.35),
    ('Bicicarril Carrera 11 Zona T',      5,  TRUE,  0.1900, 2580.00, 2588.00, ST_GeomFromText('LINESTRING(-74.0636 4.6682, -74.0548 4.6765)', 4326), 1,  9,  1.20, 1.20),
    ('Ciclorruta Carrera 15 Calle 100',   1,  TRUE,  0.2200, 2588.00, 2595.00, ST_GeomFromText('LINESTRING(-74.0548 4.6765, -74.0489 4.6942)', 4326), 9,  10, 1.35, 1.35),
    ('Ciclorruta Carrera 7 Centro',       10, TRUE,  0.3400, 2600.00, 2568.50, ST_GeomFromText('LINESTRING(-74.0762 4.6145, -74.0678 4.6534)', 4326), 11, 2,  1.65, 1.70),
    ('Avenida Calle 13 Puente Aranda',    8,  FALSE, 0.7800, 2552.00, 2600.00, ST_GeomFromText('LINESTRING(-74.0985 4.6280, -74.0762 4.6145)', 4326), 12, 11, 2.85, 2.90),
    ('Ciclorruta Salitre Calle 26',       1,  TRUE,  0.1600, 2548.00, 2555.00, ST_GeomFromText('LINESTRING(-74.1142 4.6615, -74.0945 4.6489)', 4326), 13, 4,  1.10, 1.15),
    ('Ciclorruta Av Boyaca Calle 80',     1,  TRUE,  0.3100, 2548.00, 2554.00, ST_GeomFromText('LINESTRING(-74.1142 4.6615, -74.1024 4.6912)', 4326), 13, 14, 1.55, 1.55),
    ('Ciclorruta Calle 80 Portal',        1,  TRUE,  0.3600, 2554.00, 2550.00, ST_GeomFromText('LINESTRING(-74.1024 4.6912, -74.1210 4.7085)', 4326), 14, 15, 1.70, 1.75),
    ('Ciclorruta Av Americas Kennedy',    1,  TRUE,  0.3300, 2545.00, 2552.00, ST_GeomFromText('LINESTRING(-74.1355 4.6310, -74.0985 4.6280)', 4326), 16, 12, 1.60, 1.65),
    ('Bicicarril Banderas Primero Mayo',  5,  FALSE, 0.5900, 2543.00, 2545.00, ST_GeomFromText('LINESTRING(-74.1480 4.6155, -74.1355 4.6310)', 4326), 17, 16, 2.05, 2.10),
    ('Ciclorruta Restrepo Calle 17 Sur',  1,  TRUE,  0.4200, 2575.00, 2560.00, ST_GeomFromText('LINESTRING(-74.0885 4.5940, -74.0836 4.6368)', 4326), 18, 3,  1.80, 1.85),
    ('Via San Cristobal Velodromo',       9,  FALSE, 0.5400, 2635.00, 2575.00, ST_GeomFromText('LINESTRING(-74.0790 4.5785, -74.0885 4.5940)', 4326), 19, 18, 1.95, 2.40),
    ('Ciclorruta Autopista Norte 170',    1,  TRUE,  0.2700, 2590.00, 2582.00, ST_GeomFromText('LINESTRING(-74.0452 4.7235, -74.0320 4.7480)', 4326), 6,  20, 1.45, 1.45),
    ('Conexion Calle 100 Suba',           1,  TRUE,  0.2500, 2595.00, 2572.00, ST_GeomFromText('LINESTRING(-74.0489 4.6942, -74.0721 4.7110)', 4326), 10, 5,  1.38, 1.42),
    ('Ciclorruta NQS Calle 19 Centro',    1,  TRUE,  0.3000, 2600.00, 2560.00, ST_GeomFromText('LINESTRING(-74.0762 4.6145, -74.0836 4.6368)', 4326), 11, 3,  1.50, 1.50);

-- 17. Tabla reporte (20 registros comunitarios en Bogota)
INSERT INTO reporte (id_usuario, id_categoria, id_severidad, id_bicicleta, descripcion, url_fotografia, ubicacion, id_estado, fecha_reporte, fecha_expiracion, fecha_moderacion, id_moderador) VALUES
    (2,  1,  2, NULL, 'Hueco profundo en el carril bici frente a la estacion Calle 45',                  'https://cdn.bicisafe.co/reports/rep_01.jpg', ST_GeomFromText('POINT(-74.0675 4.6539)', 4326), 1, '2026-11-28 14:10:00', NULL,                  NULL,                  NULL),
    (3,  3,  3, 3,    'Hurto de bicicleta Specialized Rockhopper en semaforo de la Calle 26',         'https://cdn.bicisafe.co/reports/rep_02.jpg', ST_GeomFromText('POINT(-74.0910 4.6455)', 4326), 3, '2026-11-28 19:30:00', NULL,                  '2026-11-28 20:00:00', 1),
    (4,  4,  1, NULL, 'Bloqueo temporal por obra de mantenimiento en ciclorruta Calle 127',           'https://cdn.bicisafe.co/reports/rep_03.jpg', ST_GeomFromText('POINT(-74.0610 4.7150)', 4326), 1, '2026-11-29 07:00:00', '2026-12-10 07:00:00', NULL,                  NULL),
    (5,  2,  2, NULL, 'Luminarias apagadas en tramo de ciclorruta sector Chapinero',                   'https://cdn.bicisafe.co/reports/rep_04.jpg', ST_GeomFromText('POINT(-74.0642 4.6650)', 4326), 1, '2026-11-29 21:15:00', NULL,                  NULL,                  NULL),
    (7,  5,  3, NULL, 'Alcantarilla sin tapa en costado occidental de la NQS con Calle 30',           'https://cdn.bicisafe.co/reports/rep_05.jpg', ST_GeomFromText('POINT(-74.0820 4.6395)', 4326), 3, '2026-11-30 08:20:00', NULL,                  '2026-11-30 08:45:00', 4),
    (8,  6,  2, NULL, 'Camionetas invadiendo bicicarril de la Carrera 11 frente a centro comercial',    'https://cdn.bicisafe.co/reports/rep_06.jpg', ST_GeomFromText('POINT(-74.0552 4.6770)', 4326), 1, '2026-11-30 13:10:00', '2026-12-05 13:10:00', NULL,                  NULL),
    (9,  3,  3, 9,    'Robo de bicicleta Cliff Muddy 29 cerca al humedal Tibabuyes en Suba',          'https://cdn.bicisafe.co/reports/rep_07.jpg', ST_GeomFromText('POINT(-74.0920 4.7485)', 4326), 1, '2026-11-30 19:50:00', NULL,                  NULL,                  NULL),
    (10, 7,  2, NULL, 'Inundacion severa bajo puente de la Avenida Boyaca con Calle 80',              'https://cdn.bicisafe.co/reports/rep_08.jpg', ST_GeomFromText('POINT(-74.1028 4.6915)', 4326), 6, '2026-12-01 15:40:00', NULL,                  '2026-12-01 18:00:00', 1),
    (11, 8,  3, NULL, 'Obra de acueducto sin cinta reflectiva en ciclorruta Calle 80',                'https://cdn.bicisafe.co/reports/rep_09.jpg', ST_GeomFromText('POINT(-74.1130 4.7020)', 4326), 3, '2026-12-01 18:30:00', '2026-12-12 18:30:00', '2026-12-01 19:00:00', 4),
    (12, 9,  1, NULL, 'Botellas rotas y gravilla suelta en descenso de Calle 13',                     'https://cdn.bicisafe.co/reports/rep_10.jpg', ST_GeomFromText('POINT(-74.0950 4.6260)', 4326), 1, '2026-12-01 11:25:00', NULL,                  NULL,                  NULL),
    (13, 10, 2, NULL, 'Semaforo ciclista apagado en interseccion Calle 100 con Carrera 15',            'https://cdn.bicisafe.co/reports/rep_11.jpg', ST_GeomFromText('POINT(-74.0490 4.6940)', 4326), 1, '2026-12-02 07:50:00', NULL,                  NULL,                  NULL),
    (15, 11, 3, NULL, 'Intento de hurto por dos sujetos en puente peatonal NQS Calle 19',             'https://cdn.bicisafe.co/reports/rep_12.jpg', ST_GeomFromText('POINT(-74.0775 4.6180)', 4326), 3, '2026-12-02 20:45:00', NULL,                  '2026-12-02 21:00:00', 1),
    (16, 3,  3, 16,   'Hurto de bicicleta Cube Attention SLX en corredor Av Americas',                 'https://cdn.bicisafe.co/reports/rep_13.jpg', ST_GeomFromText('POINT(-74.1320 4.6305)', 4326), 3, '2026-12-02 06:40:00', NULL,                  '2026-12-02 07:10:00', 16),
    (17, 13, 2, NULL, 'Lamina metalica levantada en puente ciclopeatonal de Banderas',                'https://cdn.bicisafe.co/reports/rep_14.jpg', ST_GeomFromText('POINT(-74.1465 4.6170)', 4326), 1, '2026-12-02 09:40:00', NULL,                  NULL,                  NULL),
    (19, 20, 1, NULL, 'Punto seguro CAI Chapinero activo con vigilancia nocturna para ciclistas',     'https://cdn.bicisafe.co/reports/rep_15.jpg', ST_GeomFromText('POINT(-74.0630 4.6675)', 4326), 3, '2026-12-02 19:20:00', NULL,                  '2026-12-02 19:35:00', 4),
    (20, 14, 2, NULL, 'Tres bolardos arrancados invadiendo el carril bici frente al SENA CEET',      'https://cdn.bicisafe.co/reports/rep_16.jpg', ST_GeomFromText('POINT(-74.0842 4.6345)', 4326), 1, '2026-12-03 06:15:00', NULL,                  NULL,                  NULL),
    (1,  15, 2, NULL, 'Rama grande caida bloqueando medio carril en ciclorruta Salitre',             'https://cdn.bicisafe.co/reports/rep_17.jpg', ST_GeomFromText('POINT(-74.1110 4.6590)', 4326), 1, '2026-12-03 06:35:00', '2026-12-06 06:35:00', NULL,                  NULL),
    (6,  1,  1, NULL, 'Publicidad falsa reportando hueco inexistente para desviar trafico',          'https://cdn.bicisafe.co/reports/rep_18.jpg', ST_GeomFromText('POINT(-74.0700 4.6600)', 4326), 4, '2026-11-25 10:00:00', NULL,                  '2026-11-25 10:30:00', 1),
    (10, 3,  3, 10,   'Hurto reportado de bicicleta Optimus Tucana en Portal Suba',                 'https://cdn.bicisafe.co/reports/rep_19.jpg', ST_GeomFromText('POINT(-74.0850 4.7378)', 4326), 17,'2026-11-20 18:00:00', NULL,                  '2026-11-22 14:00:00', 1),
    (13, 19, 2, NULL, 'Desnivel pronunciado en junta de puente ciclorruta Calle 170',               'https://cdn.bicisafe.co/reports/rep_20.jpg', ST_GeomFromText('POINT(-74.0340 4.7465)', 4326), 1, '2026-12-03 06:50:00', NULL,                  NULL,                  NULL);

/* ============================================================================
   20 CONSULTAS JUSTIFICABLES PARA ANALITICA, SEGURIDAD Y OPERACION DE BICISAFE
   ============================================================================ */

-- 1. Justificacion: Listar los ciclistas activos con su rol, estado de cuenta, kilometros acumulados y nivel actual de gamificacion para el panel de comunidad.
SELECT
    usuario.id_usuario,
    CONCAT(usuario.primer_nombre, ' ', usuario.primer_apellido) AS ciclista,
    usuario.correo,
    rol.nombre AS rol_sistema,
    estado_usuario.nombre AS estado_cuenta,
    gamificacion.puntos_totales,
    gamificacion.kilometros_totales,
    vista_nivel_usuario.nombre_nivel AS nivel_actual
FROM usuario
INNER JOIN rol ON usuario.id_rol = rol.id_rol
INNER JOIN estado_usuario ON usuario.id_estado = estado_usuario.id_estado
INNER JOIN gamificacion ON usuario.id_usuario = gamificacion.id_usuario
INNER JOIN vista_nivel_usuario ON usuario.id_usuario = vista_nivel_usuario.id_usuario
WHERE estado_usuario.nombre = 'ACTIVO'
ORDER BY gamificacion.puntos_totales DESC;

-- 2. Justificacion: Consultar el inventario completo de bicicletas registradas con su marca normalizada y propietario para control de propiedad.
SELECT
    bicicleta.id_bicicleta,
    bicicleta.numero_marco,
    marca_bicicleta.nombre AS marca,
    bicicleta.modelo,
    bicicleta.color,
    CONCAT(usuario.primer_nombre, ' ', usuario.primer_apellido) AS propietario,
    usuario.telefono AS contacto_propietario
FROM bicicleta
INNER JOIN marca_bicicleta ON bicicleta.id_marca = marca_bicicleta.id_marca
INNER JOIN usuario ON bicicleta.id_usuario = usuario.id_usuario
ORDER BY marca_bicicleta.nombre ASC, bicicleta.id_bicicleta ASC;

-- 3. Justificacion: Visualizar todos los reportes comunitarios con su categoria, severidad, estado y bicicleta vinculada (LEFT JOIN) en caso de tratarse de un hurto.
SELECT
    reporte.id_reporte,
    categoria_reporte.nombre AS categoria,
    severidad_reporte.nombre AS severidad,
    estado_reporte.nombre AS estado,
    reporte.descripcion,
    COALESCE(bicicleta.numero_marco, 'No aplica') AS marco_bicicleta_asociada,
    reporte.fecha_reporte
FROM reporte
INNER JOIN categoria_reporte ON reporte.id_categoria = categoria_reporte.id_categoria
INNER JOIN severidad_reporte ON reporte.id_severidad = severidad_reporte.id_severidad
INNER JOIN estado_reporte ON reporte.id_estado = estado_reporte.id_estado
LEFT JOIN bicicleta ON reporte.id_bicicleta = bicicleta.id_bicicleta
ORDER BY severidad_reporte.nivel_orden DESC, reporte.fecha_reporte DESC;

-- 4. Justificacion: Auditar todas las marcas del catalogo (RIGHT JOIN) para identificar cuantas bicicletas registradas tiene cada marca e impulsar alianzas comerciales.
SELECT
    marca_bicicleta.id_marca,
    marca_bicicleta.nombre AS marca_catalogo,
    COUNT(bicicleta.id_bicicleta) AS total_bicicletas_registradas
FROM bicicleta
RIGHT JOIN marca_bicicleta ON bicicleta.id_marca = marca_bicicleta.id_marca
GROUP BY marca_bicicleta.id_marca, marca_bicicleta.nombre
ORDER BY total_bicicletas_registradas DESC, marca_bicicleta.nombre ASC;

-- 5. Justificacion: Calcular estadisticas de movilidad (total de viajes, kilometros recorridos, velocidad promedio y riesgo evitado) agrupadas por tipo de ruta.
SELECT
    tipo_ruta.nombre AS tipo_ruta,
    COUNT(trayecto.id_trayecto) AS total_trayectos,
    ROUND(SUM(trayecto.distancia_kilometros), 2) AS kilometros_acumulados,
    ROUND(AVG(trayecto.duracion_minutos), 2) AS duracion_promedio_min,
    ROUND(AVG(trayecto.indice_riesgo_evitado), 4) AS promedio_riesgo_evitado
FROM trayecto
INNER JOIN tipo_ruta ON trayecto.id_tipo_ruta = tipo_ruta.id_tipo_ruta
WHERE trayecto.id_estado = 2
GROUP BY tipo_ruta.id_tipo_ruta, tipo_ruta.nombre
ORDER BY kilometros_acumulados DESC;

-- 6. Justificacion: Identificar las categorias de incidentes con mayor recurrencia y severidad promedio (GROUP BY + HAVING) para priorizar alertas en el mapa.
SELECT
    categoria_reporte.nombre AS categoria_incidente,
    COUNT(reporte.id_reporte) AS cantidad_reportes,
    ROUND(AVG(severidad_reporte.nivel_orden), 2) AS severidad_promedio
FROM reporte
INNER JOIN categoria_reporte ON reporte.id_categoria = categoria_reporte.id_categoria
INNER JOIN severidad_reporte ON reporte.id_severidad = severidad_reporte.id_severidad
GROUP BY categoria_reporte.id_categoria, categoria_reporte.nombre
HAVING COUNT(reporte.id_reporte) >= 1
ORDER BY cantidad_reportes DESC, severidad_promedio DESC;

-- 7. Justificacion: Detectar tramos viales criticos sin iluminacion publica y con indice de riesgo superior a 0.50 para que el motor de enrutamiento los penalice en horario nocturno.
SELECT
    tramo_vial.id_tramo,
    tramo_vial.nombre_via,
    tipo_via.nombre AS tipo_infraestructura,
    tramo_vial.iluminacion,
    tramo_vial.indice_riesgo,
    tramo_vial.costo_base,
    tramo_vial.x1 AS longitud_inicio,
    tramo_vial.y1 AS latitud_inicio,
    tramo_vial.x2 AS longitud_fin,
    tramo_vial.y2 AS latitud_fin
FROM tramo_vial
INNER JOIN tipo_via ON tramo_vial.id_tipo_via = tipo_via.id_tipo_via
WHERE tramo_vial.iluminacion = FALSE
  AND tramo_vial.indice_riesgo > 0.50
ORDER BY tramo_vial.indice_riesgo DESC;

-- 8. Justificacion: Calcular la pendiente y ganancia de altitud (metros) de cada tramo vial para advertir esfuerzo fisico en ciclistas que eligen rutas planas.
SELECT
    tramo_vial.id_tramo,
    tramo_vial.nombre_via,
    tramo_vial.altitud_inicio_metros,
    tramo_vial.altitud_fin_metros,
    (tramo_vial.altitud_fin_metros - tramo_vial.altitud_inicio_metros) AS diferencia_altitud_metros,
    CASE
        WHEN (tramo_vial.altitud_fin_metros - tramo_vial.altitud_inicio_metros) > 10 THEN 'ASCENSO_EXIGENTE'
        WHEN (tramo_vial.altitud_fin_metros - tramo_vial.altitud_inicio_metros) < -10 THEN 'DESCENSO_RAPIDO'
        ELSE 'TRAMO_PLANO'
    END AS perfil_topografico
FROM tramo_vial
ORDER BY diferencia_altitud_metros DESC;

-- 9. Justificacion: Obtener el Top 5 de ciclistas lideres en puntos de gamificacion y racha activa para la tabla de posiciones semanal de la PWA.
SELECT
    CONCAT(usuario.primer_nombre, ' ', usuario.primer_apellido) AS ciclista,
    gamificacion.puntos_totales,
    gamificacion.racha_dias_actual,
    gamificacion.racha_dias_maxima,
    gamificacion.kilometros_totales,
    vista_nivel_usuario.nombre_nivel AS rango_actual
FROM gamificacion
INNER JOIN usuario ON gamificacion.id_usuario = usuario.id_usuario
INNER JOIN vista_nivel_usuario ON gamificacion.id_usuario = vista_nivel_usuario.id_usuario
ORDER BY gamificacion.puntos_totales DESC, gamificacion.racha_dias_actual DESC
LIMIT 5;

-- 10. Justificacion: Consultar reportes activos o moderados de severidad ALTA junto con el moderador responsable para auditoria de respuesta rapida.
SELECT
    vista_reporte_detalle.id_reporte,
    vista_reporte_detalle.nombre_categoria,
    vista_reporte_detalle.nombre_severidad,
    vista_reporte_detalle.nombre_estado_reporte,
    vista_reporte_detalle.descripcion,
    vista_reporte_detalle.latitud,
    vista_reporte_detalle.longitud,
    vista_reporte_detalle.nombre_completo_reportero,
    COALESCE(CONCAT(moderador.primer_nombre, ' ', moderador.primer_apellido), 'Sin moderar') AS moderador_asignado
FROM vista_reporte_detalle
LEFT JOIN usuario AS moderador ON vista_reporte_detalle.id_moderador = moderador.id_usuario
WHERE vista_reporte_detalle.orden_severidad = 3
  AND vista_reporte_detalle.nombre_estado_reporte IN ('ACTIVO', 'MODERADO')
ORDER BY vista_reporte_detalle.fecha_reporte DESC;

-- 11. Justificacion: Consulta geoespacial usando ST_Distance_Sphere para encontrar reportes activos dentro de un radio de 3 km alrededor del SENA CEET (Carrera 30, -74.0836 4.6368).
SELECT
    reporte.id_reporte,
    categoria_reporte.nombre AS categoria,
    severidad_reporte.nombre AS severidad,
    reporte.descripcion,
    ROUND(ST_Distance_Sphere(reporte.ubicacion, ST_GeomFromText('POINT(-74.0836 4.6368)', 4326)), 1) AS distancia_metros_ceet
FROM reporte
INNER JOIN categoria_reporte ON reporte.id_categoria = categoria_reporte.id_categoria
INNER JOIN severidad_reporte ON reporte.id_severidad = severidad_reporte.id_severidad
WHERE reporte.id_estado IN (1, 3)
  AND ST_Distance_Sphere(reporte.ubicacion, ST_GeomFromText('POINT(-74.0836 4.6368)', 4326)) <= 3000
ORDER BY distancia_metros_ceet ASC;

-- 12. Justificacion: Verificar el estado de alerta anti-hurto de una bicicleta especifica por numero de marco mediante la vista publica vista_consulta_hurto_bicicleta.
SELECT
    vista_consulta_hurto_bicicleta.numero_marco,
    vista_consulta_hurto_bicicleta.marca,
    vista_consulta_hurto_bicicleta.modelo,
    vista_consulta_hurto_bicicleta.color,
    vista_consulta_hurto_bicicleta.tiene_alerta_hurto_activa,
    vista_consulta_hurto_bicicleta.fecha_alerta_hurto,
    vista_consulta_hurto_bicicleta.latitud_incidente,
    vista_consulta_hurto_bicicleta.longitud_incidente,
    vista_consulta_hurto_bicicleta.detalle_incidente
FROM vista_consulta_hurto_bicicleta
WHERE UPPER(TRIM(vista_consulta_hurto_bicicleta.numero_marco)) IN ('SPC-4410-CO', 'CLF-8854-CO', 'CUB-6521-BG');

-- 13. Justificacion: Paginar el historial de trayectos finalizados usando vista_trayecto_completo con LIMIT y OFFSET para la vista de historial en dispositivos moviles.
SELECT
    vista_trayecto_completo.id_trayecto,
    vista_trayecto_completo.nombre_completo_usuario,
    vista_trayecto_completo.nombre_tipo_ruta,
    vista_trayecto_completo.distancia_kilometros,
    vista_trayecto_completo.duracion_minutos,
    vista_trayecto_completo.velocidad_promedio_kmh,
    vista_trayecto_completo.valoracion,
    vista_trayecto_completo.fecha_inicio
FROM vista_trayecto_completo
WHERE vista_trayecto_completo.nombre_estado_trayecto = 'FINALIZADO'
ORDER BY vista_trayecto_completo.fecha_inicio DESC
LIMIT 5 OFFSET 5;

-- 14. Justificacion: Identificar usuarios que tienen bicicleta registrada pero aun no han iniciado ningun trayecto (subconsulta con NOT EXISTS) para enviarles notificaciones de activacion.
SELECT
    usuario.id_usuario,
    CONCAT(usuario.primer_nombre, ' ', usuario.primer_apellido) AS usuario_sin_recorridos,
    usuario.correo,
    bicicleta.numero_marco,
    marca_bicicleta.nombre AS marca_bicicleta
FROM usuario
INNER JOIN bicicleta ON usuario.id_usuario = bicicleta.id_usuario
INNER JOIN marca_bicicleta ON bicicleta.id_marca = marca_bicicleta.id_marca
WHERE NOT EXISTS (
    SELECT 1
    FROM trayecto
    WHERE trayecto.id_usuario = usuario.id_usuario
)
ORDER BY usuario.id_usuario ASC;

-- 15. Justificacion: Calcular el promedio de valoracion ciudadana por tipo de ruta para evaluar la satisfaccion de los ciclistas con el algoritmo de enrutamiento.
SELECT
    tipo_ruta.nombre AS tipo_ruta,
    COUNT(trayecto.valoracion) AS trayectos_calificados,
    ROUND(AVG(trayecto.valoracion), 2) AS calificacion_promedio,
    MIN(trayecto.valoracion) AS calificacion_minima,
    MAX(trayecto.valoracion) AS calificacion_maxima
FROM tipo_ruta
LEFT JOIN trayecto ON tipo_ruta.id_tipo_ruta = trayecto.id_tipo_ruta
  AND trayecto.valoracion IS NOT NULL
GROUP BY tipo_ruta.id_tipo_ruta, tipo_ruta.nombre
HAVING COUNT(trayecto.valoracion) > 0
ORDER BY calificacion_promedio DESC;

-- 16. Justificacion: Monitorear trayectos actualmente EN_CURSO para supervisar ciclistas activos en tiempo real y detectar posibles demoras.
SELECT
    trayecto.id_trayecto,
    CONCAT(usuario.primer_nombre, ' ', usuario.primer_apellido) AS ciclista_en_ruta,
    usuario.telefono,
    tipo_ruta.nombre AS modalidad_ruta,
    trayecto.distancia_kilometros AS distancia_estimada_km,
    ST_Y(trayecto.punto_origen) AS lat_origen,
    ST_X(trayecto.punto_origen) AS lon_origen,
    ST_Y(trayecto.punto_destino) AS lat_destino,
    ST_X(trayecto.punto_destino) AS lon_destino,
    trayecto.fecha_inicio
FROM trayecto
INNER JOIN usuario ON trayecto.id_usuario = usuario.id_usuario
INNER JOIN tipo_ruta ON trayecto.id_tipo_ruta = tipo_ruta.id_tipo_ruta
INNER JOIN estado_trayecto ON trayecto.id_estado = estado_trayecto.id_estado
WHERE estado_trayecto.nombre = 'EN_CURSO'
ORDER BY trayecto.fecha_inicio DESC;

-- 17. Justificacion: Auditar la productividad de los moderadores contando cuantos reportes ha revisado cada administrador o moderador del sistema.
SELECT
    moderador.id_usuario AS id_moderador,
    CONCAT(moderador.primer_nombre, ' ', moderador.primer_apellido) AS nombre_moderador,
    rol.nombre AS rol,
    COUNT(reporte.id_reporte) AS total_reportes_moderados,
    MAX(reporte.fecha_moderacion) AS ultima_moderacion
FROM usuario AS moderador
INNER JOIN rol ON moderador.id_rol = rol.id_rol
INNER JOIN reporte ON reporte.id_moderador = moderador.id_usuario
GROUP BY moderador.id_usuario, moderador.primer_nombre, moderador.primer_apellido, rol.nombre
ORDER BY total_reportes_moderados DESC;

-- 18. Justificacion: Listar reportes temporales que tienen fecha de expiracion definida y clasificar si siguen vigentes o ya vencieron para mantenimiento automatico.
SELECT
    reporte.id_reporte,
    categoria_reporte.nombre AS categoria,
    reporte.descripcion,
    reporte.fecha_reporte,
    reporte.fecha_expiracion,
    CASE
        WHEN reporte.fecha_expiracion >= CURRENT_TIMESTAMP THEN 'VIGENTE'
        ELSE 'EXPIRADO_POR_DEPURAR'
    END AS vigencia_temporal
FROM reporte
INNER JOIN categoria_reporte ON reporte.id_categoria = categoria_reporte.id_categoria
WHERE reporte.fecha_expiracion IS NOT NULL
ORDER BY reporte.fecha_expiracion ASC;

-- 19. Justificacion: Analizar la distribucion de usuarios por nivel de gamificacion para medir la retencion y progresion de la comunidad ciclista.
SELECT
    nivel.id_nivel,
    nivel.nombre AS nombre_nivel,
    nivel.puntos_minimos,
    COALESCE(CAST(nivel.puntos_maximos AS CHAR), 'Sin limite') AS puntos_maximos,
    COUNT(vista_nivel_usuario.id_usuario) AS cantidad_ciclistas_en_nivel
FROM nivel
LEFT JOIN vista_nivel_usuario ON nivel.id_nivel = vista_nivel_usuario.id_nivel
GROUP BY nivel.id_nivel, nivel.nombre, nivel.puntos_minimos, nivel.puntos_maximos
ORDER BY nivel.id_nivel ASC;

-- 20. Justificacion: Comparar los ciclistas cuyo kilometraje total supera el promedio general de todos los usuarios (subconsulta escalar) para otorgar insignias de movilidad sostenible.
SELECT
    usuario.id_usuario,
    CONCAT(usuario.primer_nombre, ' ', usuario.primer_apellido) AS ciclista_destacado,
    gamificacion.kilometros_totales,
    gamificacion.riesgo_evitado_total,
    (SELECT ROUND(AVG(kilometros_totales), 2) FROM gamificacion) AS promedio_general_km
FROM usuario
INNER JOIN gamificacion ON usuario.id_usuario = gamificacion.id_usuario
WHERE gamificacion.kilometros_totales > (
    SELECT AVG(kilometros_totales)
    FROM gamificacion
)
ORDER BY gamificacion.kilometros_totales DESC;
