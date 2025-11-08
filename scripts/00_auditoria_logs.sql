-- =====================================================
-- SISTEMA DE AUDITORÍA Y LOGS PARA ETL
-- =====================================================
-- Descripción: Este script crea las tablas necesarias para
--              auditar y monitorear los procesos ETL del DW
-- Autor: Sistema de Business Intelligence
-- Fecha: 2025
-- =====================================================

SET client_encoding = 'UTF8';
SET search_path TO bza_intelligence;

-- =====================================================
-- TABLA: LOG_ETL
-- Descripción: Registra cada ejecución de proceso ETL
-- =====================================================
DROP TABLE IF EXISTS log_etl CASCADE;
CREATE TABLE log_etl (
    id_log SERIAL PRIMARY KEY,
    proceso VARCHAR(100) NOT NULL,
    tabla_destino VARCHAR(100),
    registros_procesados INTEGER DEFAULT 0,
    registros_exitosos INTEGER DEFAULT 0,
    registros_fallidos INTEGER DEFAULT 0,
    fecha_inicio TIMESTAMP NOT NULL,
    fecha_fin TIMESTAMP,
    duracion_segundos NUMERIC(10,2),
    estado VARCHAR(20) NOT NULL CHECK (estado IN ('EN_PROCESO', 'EXITOSO', 'FALLIDO', 'PARCIAL')),
    mensaje_error TEXT,
    usuario VARCHAR(50) DEFAULT CURRENT_USER,
    fecha_registro TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_log_etl_proceso ON log_etl(proceso);
CREATE INDEX idx_log_etl_fecha_inicio ON log_etl(fecha_inicio);
CREATE INDEX idx_log_etl_estado ON log_etl(estado);

COMMENT ON TABLE log_etl IS 'Registro de auditoría de procesos ETL';
COMMENT ON COLUMN log_etl.proceso IS 'Nombre del proceso ETL ejecutado (ej: CARGA_DIM_CLIENTE, ETL_COMPLETO)';
COMMENT ON COLUMN log_etl.estado IS 'EXITOSO: sin errores, FALLIDO: abortado por error, PARCIAL: completado con algunos errores';
COMMENT ON COLUMN log_etl.duracion_segundos IS 'Tiempo de ejecución del proceso en segundos';

-- =====================================================
-- TABLA: LOG_VALIDACIONES_DQ
-- Descripción: Registra validaciones de calidad de datos
-- =====================================================
DROP TABLE IF EXISTS log_validaciones_dq CASCADE;
CREATE TABLE log_validaciones_dq (
    id_validacion SERIAL PRIMARY KEY,
    fk_log_etl INTEGER REFERENCES log_etl(id_log),
    tipo_validacion VARCHAR(50) NOT NULL,
    tabla_validada VARCHAR(100),
    regla_validacion TEXT NOT NULL,
    registros_afectados INTEGER DEFAULT 0,
    severidad VARCHAR(20) CHECK (severidad IN ('INFO', 'ADVERTENCIA', 'ERROR', 'CRITICO')),
    resultado VARCHAR(20) CHECK (resultado IN ('APROBADO', 'RECHAZADO')),
    mensaje TEXT,
    fecha_validacion TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_validaciones_log_etl ON log_validaciones_dq(fk_log_etl);
CREATE INDEX idx_validaciones_severidad ON log_validaciones_dq(severidad);
CREATE INDEX idx_validaciones_resultado ON log_validaciones_dq(resultado);

COMMENT ON TABLE log_validaciones_dq IS 'Registro de validaciones de calidad de datos (Data Quality)';
COMMENT ON COLUMN log_validaciones_dq.tipo_validacion IS 'Tipo de validación: INTEGRIDAD, COMPLETITUD, CONSISTENCIA, UNICIDAD, etc.';
COMMENT ON COLUMN log_validaciones_dq.severidad IS 'Nivel de importancia del hallazgo';

-- =====================================================
-- TABLA: LOG_ERRORES_CARGA
-- Descripción: Registra errores individuales en la carga
-- =====================================================
DROP TABLE IF EXISTS log_errores_carga CASCADE;
CREATE TABLE log_errores_carga (
    id_error SERIAL PRIMARY KEY,
    fk_log_etl INTEGER REFERENCES log_etl(id_log),
    tabla_origen VARCHAR(100),
    tabla_destino VARCHAR(100),
    numero_linea INTEGER,
    registro_problematico TEXT,
    codigo_error VARCHAR(50),
    mensaje_error TEXT NOT NULL,
    fecha_error TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_errores_log_etl ON log_errores_carga(fk_log_etl);
CREATE INDEX idx_errores_tabla_destino ON log_errores_carga(tabla_destino);

COMMENT ON TABLE log_errores_carga IS 'Registro detallado de errores durante la carga de datos';
COMMENT ON COLUMN log_errores_carga.numero_linea IS 'Número de línea del archivo CSV que causó el error';

-- =====================================================
-- FUNCIONES AUXILIARES PARA AUDITORÍA
-- =====================================================

-- Función para iniciar un proceso ETL
CREATE OR REPLACE FUNCTION fn_iniciar_proceso_etl(
    p_proceso VARCHAR(100),
    p_tabla_destino VARCHAR(100) DEFAULT NULL
) RETURNS INTEGER AS $$
DECLARE
    v_id_log INTEGER;
BEGIN
    INSERT INTO log_etl (proceso, tabla_destino, fecha_inicio, estado)
    VALUES (p_proceso, p_tabla_destino, CURRENT_TIMESTAMP, 'EN_PROCESO')
    RETURNING id_log INTO v_id_log;

    RAISE NOTICE '[ETL] Iniciando proceso: % (ID Log: %)', p_proceso, v_id_log;

    RETURN v_id_log;
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION fn_iniciar_proceso_etl IS 'Registra el inicio de un proceso ETL y retorna el ID del log';

-- Función para finalizar un proceso ETL exitoso
CREATE OR REPLACE FUNCTION fn_finalizar_proceso_etl(
    p_id_log INTEGER,
    p_registros_procesados INTEGER DEFAULT 0,
    p_registros_exitosos INTEGER DEFAULT 0,
    p_registros_fallidos INTEGER DEFAULT 0
) RETURNS VOID AS $$
DECLARE
    v_duracion NUMERIC(10,2);
BEGIN
    UPDATE log_etl
    SET fecha_fin = CURRENT_TIMESTAMP,
        duracion_segundos = EXTRACT(EPOCH FROM (CURRENT_TIMESTAMP - fecha_inicio)),
        registros_procesados = p_registros_procesados,
        registros_exitosos = p_registros_exitosos,
        registros_fallidos = p_registros_fallidos,
        estado = CASE
            WHEN p_registros_fallidos = 0 THEN 'EXITOSO'
            WHEN p_registros_exitosos > 0 THEN 'PARCIAL'
            ELSE 'FALLIDO'
        END
    WHERE id_log = p_id_log
    RETURNING duracion_segundos INTO v_duracion;

    RAISE NOTICE '[ETL] Proceso finalizado (ID Log: %) - Duración: % seg - Procesados: % | Exitosos: % | Fallidos: %',
                 p_id_log, v_duracion, p_registros_procesados, p_registros_exitosos, p_registros_fallidos;
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION fn_finalizar_proceso_etl IS 'Registra la finalización de un proceso ETL con sus métricas';

-- Función para registrar error en proceso ETL
CREATE OR REPLACE FUNCTION fn_registrar_error_etl(
    p_id_log INTEGER,
    p_mensaje_error TEXT
) RETURNS VOID AS $$
BEGIN
    UPDATE log_etl
    SET fecha_fin = CURRENT_TIMESTAMP,
        duracion_segundos = EXTRACT(EPOCH FROM (CURRENT_TIMESTAMP - fecha_inicio)),
        estado = 'FALLIDO',
        mensaje_error = p_mensaje_error
    WHERE id_log = p_id_log;

    RAISE WARNING '[ETL] Proceso FALLIDO (ID Log: %): %', p_id_log, p_mensaje_error;
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION fn_registrar_error_etl IS 'Registra un error crítico que detiene el proceso ETL';

-- Función para registrar validación de calidad
CREATE OR REPLACE FUNCTION fn_registrar_validacion_dq(
    p_id_log INTEGER,
    p_tipo_validacion VARCHAR(50),
    p_tabla_validada VARCHAR(100),
    p_regla_validacion TEXT,
    p_registros_afectados INTEGER,
    p_severidad VARCHAR(20),
    p_resultado VARCHAR(20),
    p_mensaje TEXT DEFAULT NULL
) RETURNS VOID AS $$
BEGIN
    INSERT INTO log_validaciones_dq (
        fk_log_etl, tipo_validacion, tabla_validada, regla_validacion,
        registros_afectados, severidad, resultado, mensaje
    ) VALUES (
        p_id_log, p_tipo_validacion, p_tabla_validada, p_regla_validacion,
        p_registros_afectados, p_severidad, p_resultado, p_mensaje
    );

    IF p_resultado = 'RECHAZADO' THEN
        RAISE WARNING '[DQ] Validación RECHAZADA: % - % registros afectados - %',
                     p_tipo_validacion, p_registros_afectados, p_mensaje;
    ELSE
        RAISE NOTICE '[DQ] Validación APROBADA: % - %', p_tipo_validacion, p_mensaje;
    END IF;
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION fn_registrar_validacion_dq IS 'Registra el resultado de una validación de calidad de datos';

-- =====================================================
-- VISTAS DE MONITOREO
-- =====================================================

-- Vista: Resumen de ejecuciones ETL
CREATE OR REPLACE VIEW vw_monitor_etl AS
SELECT
    proceso,
    tabla_destino,
    estado,
    COUNT(*) as cantidad_ejecuciones,
    ROUND(AVG(duracion_segundos), 2) as duracion_promedio_seg,
    MAX(fecha_inicio) as ultima_ejecucion,
    SUM(registros_procesados) as total_registros_procesados,
    SUM(registros_exitosos) as total_registros_exitosos,
    SUM(registros_fallidos) as total_registros_fallidos,
    ROUND(100.0 * SUM(registros_exitosos) / NULLIF(SUM(registros_procesados), 0), 2) as tasa_exito_pct
FROM log_etl
GROUP BY proceso, tabla_destino, estado
ORDER BY ultima_ejecucion DESC;

COMMENT ON VIEW vw_monitor_etl IS 'Vista de monitoreo: Resumen de ejecuciones de procesos ETL';

-- Vista: Últimas ejecuciones
CREATE OR REPLACE VIEW vw_ultimas_ejecuciones AS
SELECT
    id_log,
    proceso,
    tabla_destino,
    estado,
    fecha_inicio,
    fecha_fin,
    duracion_segundos,
    registros_procesados,
    registros_exitosos,
    registros_fallidos,
    mensaje_error,
    usuario
FROM log_etl
ORDER BY fecha_inicio DESC
LIMIT 50;

COMMENT ON VIEW vw_ultimas_ejecuciones IS 'Vista de monitoreo: Últimas 50 ejecuciones de ETL';

-- Vista: Validaciones fallidas recientes
CREATE OR REPLACE VIEW vw_validaciones_fallidas AS
SELECT
    v.id_validacion,
    l.proceso,
    v.tipo_validacion,
    v.tabla_validada,
    v.regla_validacion,
    v.registros_afectados,
    v.severidad,
    v.mensaje,
    v.fecha_validacion
FROM log_validaciones_dq v
INNER JOIN log_etl l ON v.fk_log_etl = l.id_log
WHERE v.resultado = 'RECHAZADO'
ORDER BY v.fecha_validacion DESC
LIMIT 100;

COMMENT ON VIEW vw_validaciones_fallidas IS 'Vista de monitoreo: Últimas 100 validaciones de calidad rechazadas';

-- =====================================================
-- DATOS INICIALES
-- =====================================================

-- Registrar que el sistema de auditoría fue creado
INSERT INTO log_etl (proceso, fecha_inicio, fecha_fin, estado, registros_exitosos, duracion_segundos)
VALUES ('CREACION_SISTEMA_AUDITORIA', CURRENT_TIMESTAMP, CURRENT_TIMESTAMP, 'EXITOSO', 1, 0);

-- =====================================================
-- FINALIZACIÓN
-- =====================================================

SELECT '========================================' as mensaje
UNION ALL SELECT 'SISTEMA DE AUDITORÍA CREADO EXITOSAMENTE'
UNION ALL SELECT '========================================'
UNION ALL SELECT 'Tablas creadas:'
UNION ALL SELECT '  - log_etl: Registro de procesos ETL'
UNION ALL SELECT '  - log_validaciones_dq: Validaciones de calidad'
UNION ALL SELECT '  - log_errores_carga: Errores detallados'
UNION ALL SELECT ''
UNION ALL SELECT 'Funciones creadas:'
UNION ALL SELECT '  - fn_iniciar_proceso_etl()'
UNION ALL SELECT '  - fn_finalizar_proceso_etl()'
UNION ALL SELECT '  - fn_registrar_error_etl()'
UNION ALL SELECT '  - fn_registrar_validacion_dq()'
UNION ALL SELECT ''
UNION ALL SELECT 'Vistas de monitoreo:'
UNION ALL SELECT '  - vw_monitor_etl'
UNION ALL SELECT '  - vw_ultimas_ejecuciones'
UNION ALL SELECT '  - vw_validaciones_fallidas'
UNION ALL SELECT '========================================';
