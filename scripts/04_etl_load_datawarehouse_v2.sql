-- =====================================================
-- ETL - CARGA DEL DATA WAREHOUSE (VERSION 2 - CORREGIDA)
-- Script mejorado para manejar duplicados y valores NULL
-- INCLUYE: Sistema de auditoría y logs
-- =====================================================

SET client_encoding = 'UTF8';
SET search_path TO bza_intelligence;

-- =====================================================
-- INICIALIZACIÓN DEL PROCESO ETL
-- =====================================================
DO $$
DECLARE
    v_id_log_etl INTEGER;
BEGIN
    -- Registrar inicio del ETL completo
    v_id_log_etl := fn_iniciar_proceso_etl('ETL_COMPLETO_DW', 'TODAS');

    -- Guardar el ID en una variable de sesión para usarlo en todo el script
    PERFORM set_config('my.id_log_etl', v_id_log_etl::text, false);

    RAISE NOTICE '=================================================';
    RAISE NOTICE 'INICIO DE CARGA DEL DATA WAREHOUSE';
    RAISE NOTICE 'ID Log ETL: %', v_id_log_etl;
    RAISE NOTICE 'Fecha: %', CURRENT_TIMESTAMP;
    RAISE NOTICE 'Usuario: %', CURRENT_USER;
    RAISE NOTICE '=================================================';
END $$;

-- =====================================================
-- PASO 1: CARGA DE DIMENSIONES (igual que antes)
-- =====================================================

-- =====================================================
-- 1.1. CARGA DIM_TIEMPO
-- =====================================================
TRUNCATE TABLE dim_tiempo CASCADE;

INSERT INTO dim_tiempo (
    periodo,
    anio,
    mes,
    trimestre,
    semestre,
    nombre_mes,
    nombre_trimestre,
    nombre_semestre,
    fecha_inicio,
    fecha_fin
)
SELECT DISTINCT
    periodo,
    CAST(SUBSTRING(periodo, 1, 4) AS INTEGER) as anio,
    CAST(SUBSTRING(periodo, 5, 2) AS INTEGER) as mes,
    CASE
        WHEN CAST(SUBSTRING(periodo, 5, 2) AS INTEGER) BETWEEN 1 AND 3 THEN 1
        WHEN CAST(SUBSTRING(periodo, 5, 2) AS INTEGER) BETWEEN 4 AND 6 THEN 2
        WHEN CAST(SUBSTRING(periodo, 5, 2) AS INTEGER) BETWEEN 7 AND 9 THEN 3
        ELSE 4
    END as trimestre,
    CASE
        WHEN CAST(SUBSTRING(periodo, 5, 2) AS INTEGER) <= 6 THEN 1
        ELSE 2
    END as semestre,
    CASE CAST(SUBSTRING(periodo, 5, 2) AS INTEGER)
        WHEN 1 THEN 'Enero'
        WHEN 2 THEN 'Febrero'
        WHEN 3 THEN 'Marzo'
        WHEN 4 THEN 'Abril'
        WHEN 5 THEN 'Mayo'
        WHEN 6 THEN 'Junio'
        WHEN 7 THEN 'Julio'
        WHEN 8 THEN 'Agosto'
        WHEN 9 THEN 'Septiembre'
        WHEN 10 THEN 'Octubre'
        WHEN 11 THEN 'Noviembre'
        WHEN 12 THEN 'Diciembre'
    END as nombre_mes,
    'Q' || CASE
        WHEN CAST(SUBSTRING(periodo, 5, 2) AS INTEGER) BETWEEN 1 AND 3 THEN '1'
        WHEN CAST(SUBSTRING(periodo, 5, 2) AS INTEGER) BETWEEN 4 AND 6 THEN '2'
        WHEN CAST(SUBSTRING(periodo, 5, 2) AS INTEGER) BETWEEN 7 AND 9 THEN '3'
        ELSE '4'
    END as nombre_trimestre,
    'S' || CASE
        WHEN CAST(SUBSTRING(periodo, 5, 2) AS INTEGER) <= 6 THEN '1'
        ELSE '2'
    END as nombre_semestre,
    TO_DATE(periodo || '01', 'YYYYMMDD') as fecha_inicio,
    (TO_DATE(periodo || '01', 'YYYYMMDD') + INTERVAL '1 month - 1 day')::DATE as fecha_fin
FROM sociodemograficos
ORDER BY periodo;

SELECT 'DIM_TIEMPO cargada: ' || COUNT(*) || ' registros' FROM dim_tiempo;

-- =====================================================
-- 1.2. CARGA DIM_CLIENTE
-- =====================================================
TRUNCATE TABLE dim_cliente CASCADE;

INSERT INTO dim_cliente (
    codigo_cliente,
    tipo_documento,
    numero_documento,
    tipo_documento_desc,
    edad,
    rango_edad,
    genero,
    genero_desc,
    estado_civil,
    estado_civil_desc,
    ingreso_mensual,
    rango_ingresos,
    afiliacion_sms,
    afiliacion_banca_online,
    es_cliente_digital
)
SELECT DISTINCT ON (s.codigo_cliente)
    s.codigo_cliente,
    s.tipo_documento,
    s.numero_documento,
    CASE s.tipo_documento
        WHEN 1 THEN 'DNI'
        WHEN 2 THEN 'Otros'
        ELSE 'No especificado'
    END as tipo_documento_desc,
    s.edad,
    CASE
        WHEN s.edad < 18 THEN 'Menor de 18'
        WHEN s.edad BETWEEN 18 AND 25 THEN '18-25'
        WHEN s.edad BETWEEN 26 AND 35 THEN '26-35'
        WHEN s.edad BETWEEN 36 AND 45 THEN '36-45'
        WHEN s.edad BETWEEN 46 AND 55 THEN '46-55'
        WHEN s.edad BETWEEN 56 AND 65 THEN '56-65'
        WHEN s.edad > 65 THEN '65+'
        ELSE 'No especificado'
    END as rango_edad,
    s.genero,
    CASE s.genero
        WHEN 'M' THEN 'Masculino'
        WHEN 'F' THEN 'Femenino'
        ELSE 'No especificado'
    END as genero_desc,
    s.estado_civil,
    CASE s.estado_civil
        WHEN 'S' THEN 'Soltero'
        WHEN 'C' THEN 'Casado'
        WHEN 'V' THEN 'Viudo'
        WHEN 'D' THEN 'Divorciado'
        ELSE 'Otros'
    END as estado_civil_desc,
    s.ingreso_mensual,
    CASE
        WHEN s.ingreso_mensual < 1000 THEN 'Menos de S/1,000'
        WHEN s.ingreso_mensual BETWEEN 1000 AND 2999 THEN 'S/1,000 - S/2,999'
        WHEN s.ingreso_mensual BETWEEN 3000 AND 4999 THEN 'S/3,000 - S/4,999'
        WHEN s.ingreso_mensual BETWEEN 5000 AND 9999 THEN 'S/5,000 - S/9,999'
        WHEN s.ingreso_mensual BETWEEN 10000 AND 19999 THEN 'S/10,000 - S/19,999'
        WHEN s.ingreso_mensual >= 20000 THEN 'S/20,000 o más'
        ELSE 'No especificado'
    END as rango_ingresos,
    s.afiliacion_sms,
    s.afiliacion_banca_online,
    CASE
        WHEN s.afiliacion_banca_online = 'SI' OR s.afiliacion_sms = 'SI' THEN TRUE
        ELSE FALSE
    END as es_cliente_digital
FROM sociodemograficos s
ORDER BY s.codigo_cliente, s.periodo DESC;

SELECT 'DIM_CLIENTE cargada: ' || COUNT(*) || ' registros' FROM dim_cliente;

-- =====================================================
-- 1.3. CARGA DIM_UBICACION (con VARCHAR(20))
-- =====================================================
TRUNCATE TABLE dim_ubicacion CASCADE;

INSERT INTO dim_ubicacion (
    ubigeo_direccion,
    ubigeo_reniec,
    ubigeo_inei,
    departamento,
    provincia,
    distrito,
    region,
    macroregion_inei,
    macroregion_minsa,
    altitud,
    pob_distrito,
    pob_provincia,
    pob_departamento
)
SELECT DISTINCT
    u.ubigeo_reniec as ubigeo_direccion,
    u.ubigeo_reniec,
    u.ubigeo_inei,
    u.departamento,
    u.provincia,
    u.distrito,
    u.region,
    u.macroregion_inei,
    u.macroregion_minsa,
    u.altitud,
    u.pob_distrito,
    u.pob_provincia,
    u.pob_departamento
FROM tb_ubigeos u;

-- Insertar registro para ubigeos no encontrados
INSERT INTO dim_ubicacion (ubigeo_direccion, departamento, provincia, distrito, region)
VALUES ('NO_ESPECIFICADO', 'No Especificado', 'No Especificado', 'No Especificado', 'No Especificado');

SELECT 'DIM_UBICACION cargada: ' || COUNT(*) || ' registros' FROM dim_ubicacion;

-- =====================================================
-- 1.4. CARGA DIM_SEGMENTO
-- =====================================================
TRUNCATE TABLE dim_segmento CASCADE;

INSERT INTO dim_segmento (
    segmento_comercial,
    descripcion_segmento,
    nivel_segmento
)
SELECT DISTINCT
    segmento_comercial,
    'Segmento ' || segmento_comercial as descripcion_segmento,
    CASE
        WHEN segmento_comercial LIKE '%PREMIUM%' THEN 'Premium'
        WHEN segmento_comercial LIKE '%VIP%' THEN 'Premium'
        WHEN segmento_comercial LIKE '%EMPRESA%' THEN 'Empresarial'
        WHEN segmento_comercial LIKE '%PERSONAL%' THEN 'Personal'
        ELSE 'Estándar'
    END as nivel_segmento
FROM sociodemograficos
WHERE segmento_comercial IS NOT NULL;

SELECT 'DIM_SEGMENTO cargada: ' || COUNT(*) || ' registros' FROM dim_segmento;

-- =====================================================
-- 1.5. CARGA DIM_RIESGO
-- =====================================================
TRUNCATE TABLE dim_riesgo CASCADE;

INSERT INTO dim_riesgo (
    grupo_riesgo,
    descripcion_riesgo,
    nivel_riesgo,
    requiere_provision,
    porcentaje_provision
)
SELECT DISTINCT
    grupo_riesgo,
    'Grupo de Riesgo ' || grupo_riesgo as descripcion_riesgo,
    CASE
        WHEN grupo_riesgo IN ('CPP', 'NOR', 'NORMAL') THEN 'Bajo'
        WHEN grupo_riesgo IN ('CPP1', 'CPP2') THEN 'Medio'
        WHEN grupo_riesgo IN ('DEF', 'DUD') THEN 'Alto'
        WHEN grupo_riesgo IN ('PER', 'PERDIDA') THEN 'Muy Alto'
        ELSE 'No Especificado'
    END as nivel_riesgo,
    CASE
        WHEN grupo_riesgo IN ('CPP', 'NOR', 'NORMAL') THEN FALSE
        ELSE TRUE
    END as requiere_provision,
    CASE
        WHEN grupo_riesgo IN ('CPP', 'NOR', 'NORMAL') THEN 1.00
        WHEN grupo_riesgo IN ('CPP1', 'CPP2') THEN 5.00
        WHEN grupo_riesgo IN ('DEF', 'DUD') THEN 25.00
        WHEN grupo_riesgo IN ('PER', 'PERDIDA') THEN 100.00
        ELSE 0.00
    END as porcentaje_provision
FROM sociodemograficos
WHERE grupo_riesgo IS NOT NULL;

SELECT 'DIM_RIESGO cargada: ' || COUNT(*) || ' registros' FROM dim_riesgo;

-- =====================================================
-- 1.6. CARGA DIM_PRODUCTO
-- =====================================================
TRUNCATE TABLE dim_producto CASCADE;

INSERT INTO dim_producto (
    codigo_producto,
    nombre_producto,
    tipo_producto,
    categoria_producto,
    subcategoria_producto,
    es_producto_activo,
    es_producto_digital,
    descripcion
)
VALUES
    -- Productos Pasivos (Captación)
    ('VISTA', 'Cuenta Corriente', 'PASIVO', 'Cuenta', 'Transaccional', FALSE, FALSE, 'Cuentas corrientes para operaciones diarias'),
    ('AHORRO', 'Cuenta de Ahorro', 'PASIVO', 'Cuenta', 'Ahorro', FALSE, FALSE, 'Cuentas de ahorro con intereses'),
    ('CTS', 'CTS', 'PASIVO', 'Cuenta', 'Ahorro', FALSE, FALSE, 'Compensación por Tiempo de Servicios'),
    ('PLAZO', 'Depósito a Plazo Fijo', 'PASIVO', 'Inversión', 'Plazo Fijo', FALSE, FALSE, 'Depósitos a plazo fijo con tasa garantizada'),
    ('FONDO_MUTUO', 'Fondo Mutuo', 'PASIVO', 'Inversión', 'Fondos', FALSE, FALSE, 'Fondos mutuos de inversión'),

    -- Productos Activos (Colocación - Créditos)
    ('CONSUMO', 'Préstamo Personal', 'ACTIVO', 'Crédito', 'Consumo', TRUE, FALSE, 'Préstamos personales para consumo'),
    ('AUTOS', 'Préstamo Vehicular', 'ACTIVO', 'Crédito', 'Consumo', TRUE, FALSE, 'Financiamiento de vehículos'),
    ('HIPOTECARIO', 'Crédito Hipotecario', 'ACTIVO', 'Crédito', 'Hipotecario', TRUE, FALSE, 'Créditos para vivienda con garantía hipotecaria'),
    ('TARJETAS', 'Tarjeta de Crédito', 'ACTIVO', 'Crédito', 'Revolving', TRUE, FALSE, 'Tarjetas de crédito personales'),
    ('CARTERA', 'Descuento de Facturas', 'ACTIVO', 'Crédito', 'Comercial', TRUE, FALSE, 'Factoring - Descuento de facturas'),
    ('LEASING', 'Leasing', 'ACTIVO', 'Crédito', 'Comercial', TRUE, FALSE, 'Arrendamiento financiero'),
    ('PRESTAMOS_COMERCIALES', 'Préstamo Comercial', 'ACTIVO', 'Crédito', 'Comercial', TRUE, FALSE, 'Préstamos para empresas'),
    ('COMEXT', 'Comercio Exterior', 'ACTIVO', 'Crédito', 'Comercial', TRUE, FALSE, 'Financiamiento de comercio exterior'),
    ('TJ_EMPRESAS', 'Tarjeta Crédito Empresarial', 'ACTIVO', 'Crédito', 'Comercial', TRUE, FALSE, 'Tarjetas de crédito para empresas'),

    -- Servicios Digitales
    ('NETCASH', 'Netcash', 'SERVICIO', 'Digital', 'Banca Empresas', FALSE, TRUE, 'Plataforma de banca online empresarial'),
    ('WALLET', 'Wallet', 'SERVICIO', 'Digital', 'Pagos Móviles', FALSE, TRUE, 'Billetera digital móvil'),
    ('TCAMBIO', 'Tipo de Cambio', 'SERVICIO', 'Digital', 'Divisas', FALSE, TRUE, 'Plataforma de cambio de divisas'),
    ('AFILIACION_DIGITAL', 'Afiliación Digital', 'SERVICIO', 'Digital', 'Onboarding', FALSE, TRUE, 'Servicio de afiliación digital'),
    ('CARGO_RECURRENTE', 'Cargo Recurrente', 'SERVICIO', 'Digital', 'Pagos', FALSE, TRUE, 'Servicio de pagos recurrentes automáticos'),
    ('SEGURO', 'Seguros', 'SERVICIO', 'Seguro', 'Protección', FALSE, FALSE, 'Productos de seguros');

SELECT 'DIM_PRODUCTO cargada: ' || COUNT(*) || ' registros' FROM dim_producto;

-- =====================================================
-- 1.7. CARGA DIM_TIPO_TRANSACCION (con tipo 99)
-- =====================================================
TRUNCATE TABLE dim_tipo_transaccion CASCADE;

INSERT INTO dim_tipo_transaccion (
    codigo_transaccion,
    nombre_transaccion,
    categoria_transaccion,
    es_ingreso,
    es_egreso
)
VALUES
    ('00', 'Compras', 'Consumo', FALSE, TRUE),
    ('01', 'Disposición Efectivo Cajero', 'Disposición', FALSE, TRUE),
    ('02', 'Disposición Efectivo Oficina', 'Disposición', FALSE, TRUE),
    ('20', 'Devoluciones', 'Ajuste', TRUE, FALSE),
    ('22', 'Anula Compra', 'Ajuste', TRUE, FALSE),
    ('27', 'Pago a Cuenta', 'Pago', TRUE, FALSE),
    ('36', 'Otros Gastos', 'Cargo', FALSE, TRUE),
    ('60', 'Nota de Cargo', 'Cargo', FALSE, TRUE),
    ('66', 'Sobregiro', 'Cargo', FALSE, TRUE),
    ('77', 'Cuota Anual Mantenimiento', 'Cargo', FALSE, TRUE),
    ('79', 'Nota de Abono', 'Ajuste', TRUE, FALSE),
    ('87', 'Fondo Desgravamen', 'Seguro', FALSE, TRUE),
    ('89', 'Comisión por Sobregiro', 'Comisión', FALSE, TRUE),
    ('90', 'Cuota de Mantenimiento', 'Cargo', FALSE, TRUE),
    ('95', 'Gasto Cobranza', 'Cargo', FALSE, TRUE),
    ('99', 'No Especificado', 'Otros', FALSE, FALSE);  -- ← NUEVO

SELECT 'DIM_TIPO_TRANSACCION cargada: ' || COUNT(*) || ' registros' FROM dim_tipo_transaccion;

-- =====================================================
-- 1.8. CARGA DIM_TIPO_TARJETA
-- =====================================================
TRUNCATE TABLE dim_tipo_tarjeta CASCADE;

INSERT INTO dim_tipo_tarjeta (
    codigo_tarjeta,
    nombre_tarjeta,
    categoria_tarjeta
)
SELECT DISTINCT
    COALESCE(tipo_tarjeta, 'NO_ESPECIFICADO') as codigo_tarjeta,
    'Tarjeta ' || COALESCE(tipo_tarjeta, 'No Especificado') as nombre_tarjeta,
    CASE
        WHEN tipo_tarjeta LIKE '%GOLD%' THEN 'Gold'
        WHEN tipo_tarjeta LIKE '%PLATINUM%' THEN 'Platinum'
        WHEN tipo_tarjeta LIKE '%BLACK%' THEN 'Black'
        WHEN tipo_tarjeta LIKE '%CLASICA%' THEN 'Clásica'
        ELSE 'Estándar'
    END as categoria_tarjeta
FROM detalle_tarjeta_credito;

SELECT 'DIM_TIPO_TARJETA cargada: ' || COUNT(*) || ' registros' FROM dim_tipo_tarjeta;

-- =====================================================
-- PASO 2: CARGA DE TABLAS DE HECHOS (CORREGIDAS)
-- =====================================================

-- =====================================================
-- 2.1. CARGA FACT_RENTABILIDAD_CLIENTE (manejando duplicados)
-- =====================================================
TRUNCATE TABLE fact_rentabilidad_cliente CASCADE;

-- Crear tabla temporal para consolidar duplicados
DROP TABLE IF EXISTS temp_consolidado_cliente;
CREATE TEMP TABLE temp_consolidado_cliente AS
SELECT
    sd.periodo,
    sd.codigo_cliente,
    -- Tomar el primer registro encontrado para datos demográficos
    MAX(sd.ubigeo_direccion) as ubigeo_direccion,
    MAX(sd.segmento_comercial) as segmento_comercial,
    MAX(sd.grupo_riesgo) as grupo_riesgo,
    -- Promediar o sumar métricas numéricas según corresponda
    AVG(rc.saldo_puntual) as saldo_puntual,
    AVG(rc.margen_financiero) as margen_financiero,
    AVG(rc.comisiones) as comisiones,
    AVG(rc.margen_bruto) as margen_bruto,
    AVG(rc.exposicion_default) as exposicion_default,
    AVG(rc.perdida_esperada) as perdida_esperada,
    AVG(rc.numerador_ratio_rentabilidad) as numerador_ratio_rentabilidad,
    AVG(rc.denominador_ratio_rentabilidad) as denominador_ratio_rentabilidad,
    AVG(rc.ratio_rentabilidad) as ratio_rentabilidad,
    -- Productos (tomar máximos para evitar perder datos)
    MAX(pb.saldo_medio_vista) as saldo_medio_vista,
    MAX(pb.saldo_medio_ahorro) as saldo_medio_ahorro,
    MAX(pb.saldo_medio_cts) as saldo_medio_cts,
    MAX(pb.saldo_medio_plazo) as saldo_medio_plazo,
    MAX(pb.saldo_medio_fondo_mutuo) as saldo_medio_fondo_mutuo,
    MAX(pb.saldo_medio_autos) as saldo_medio_autos,
    MAX(pb.saldo_medio_consumo) as saldo_medio_consumo,
    MAX(pb.saldo_medio_tarjetas) as saldo_medio_tarjetas,
    MAX(pb.saldo_medio_hipotecario) as saldo_medio_hipotecario,
    MAX(pb.saldo_medio_cartera) as saldo_medio_cartera,
    MAX(pb.saldo_medio_leasing) as saldo_medio_leasing,
    MAX(pb.saldo_medio_prestamos_comerciales) as saldo_medio_prestamos_comerciales,
    MAX(pb.saldo_medio_comext) as saldo_medio_comext,
    MAX(pb.saldo_medio_tj_empresas) as saldo_medio_tj_empresas,
    MAX(pb.t_netcash) as t_netcash,
    MAX(pb.t_seguro) as t_seguro,
    MAX(pb.t_wallet) as t_wallet,
    MAX(pb.t_tcambio) as t_tcambio,
    MAX(pb.t_afiliacion_digital) as t_afiliacion_digital,
    MAX(pb.t_cargo_recurrente) as t_cargo_recurrente,
    MAX(pb.saldo_medio_inversion_rentable) as saldo_medio_inversion_rentable,
    MAX(pb.saldo_medio_cartera_atrasada) as saldo_medio_cartera_atrasada,
    MAX(pb.vinculacion_pn) as vinculacion_pn,
    MAX(pb.vinculacion_empresa) as vinculacion_empresa,
    MAX(iac.riesgo1) as riesgo1,
    MAX(iac.riesgo2) as riesgo2,
    MAX(iac.riesgo3) as riesgo3
FROM sociodemograficos sd
LEFT JOIN rentabilidad_cliente rc ON sd.periodo = rc.periodo AND sd.codigo_cliente = rc.codigo_cliente
LEFT JOIN productos_bza pb ON sd.periodo = pb.periodo AND sd.codigo_cliente = pb.codigo_cliente
LEFT JOIN informacion_adicional_cliente iac ON sd.periodo = iac.periodo AND sd.codigo_cliente = iac.codigo_cliente
GROUP BY sd.periodo, sd.codigo_cliente;

-- Insertar desde la tabla temporal consolidada
INSERT INTO fact_rentabilidad_cliente (
    fk_dim_tiempo,
    fk_dim_cliente,
    fk_dim_ubicacion,
    fk_dim_segmento,
    fk_dim_riesgo,
    saldo_puntual,
    margen_financiero,
    comisiones,
    margen_bruto,
    exposicion_default,
    perdida_esperada,
    numerador_ratio_rentabilidad,
    denominador_ratio_rentabilidad,
    ratio_rentabilidad,
    saldo_total_pasivos,
    saldo_medio_vista,
    saldo_medio_ahorro,
    saldo_medio_cts,
    saldo_medio_plazo,
    saldo_medio_fondo_mutuo,
    cantidad_productos_pasivos,
    saldo_total_activos,
    saldo_medio_autos,
    saldo_medio_consumo,
    saldo_medio_tarjetas,
    saldo_medio_hipotecario,
    saldo_medio_cartera,
    saldo_medio_leasing,
    saldo_medio_prestamos_comerciales,
    saldo_medio_comext,
    saldo_medio_tj_empresas,
    cantidad_productos_activos,
    tiene_netcash,
    tiene_seguro,
    tiene_wallet,
    tiene_tcambio,
    tiene_afiliacion_digital,
    tiene_cargo_recurrente,
    cantidad_servicios_digitales,
    saldo_medio_inversion_rentable,
    saldo_medio_cartera_atrasada,
    porcentaje_mora,
    vinculacion_pn,
    vinculacion_empresa,
    riesgo1,
    riesgo2,
    riesgo3
)
SELECT
    t.sk_tiempo,
    c.sk_cliente,
    COALESCE(u.sk_ubicacion, (SELECT sk_ubicacion FROM dim_ubicacion WHERE ubigeo_direccion = 'NO_ESPECIFICADO')),
    s.sk_segmento,
    r.sk_riesgo,
    tmp.saldo_puntual,
    tmp.margen_financiero,
    tmp.comisiones,
    tmp.margen_bruto,
    tmp.exposicion_default,
    tmp.perdida_esperada,
    tmp.numerador_ratio_rentabilidad,
    tmp.denominador_ratio_rentabilidad,
    tmp.ratio_rentabilidad,
    COALESCE(tmp.saldo_medio_vista, 0) + COALESCE(tmp.saldo_medio_ahorro, 0) +
    COALESCE(tmp.saldo_medio_cts, 0) + COALESCE(tmp.saldo_medio_plazo, 0) +
    COALESCE(tmp.saldo_medio_fondo_mutuo, 0) as saldo_total_pasivos,
    tmp.saldo_medio_vista,
    tmp.saldo_medio_ahorro,
    tmp.saldo_medio_cts,
    tmp.saldo_medio_plazo,
    tmp.saldo_medio_fondo_mutuo,
    (CASE WHEN tmp.saldo_medio_vista > 0 THEN 1 ELSE 0 END +
     CASE WHEN tmp.saldo_medio_ahorro > 0 THEN 1 ELSE 0 END +
     CASE WHEN tmp.saldo_medio_cts > 0 THEN 1 ELSE 0 END +
     CASE WHEN tmp.saldo_medio_plazo > 0 THEN 1 ELSE 0 END +
     CASE WHEN tmp.saldo_medio_fondo_mutuo > 0 THEN 1 ELSE 0 END) as cantidad_productos_pasivos,
    COALESCE(tmp.saldo_medio_autos, 0) + COALESCE(tmp.saldo_medio_consumo, 0) +
    COALESCE(tmp.saldo_medio_tarjetas, 0) + COALESCE(tmp.saldo_medio_hipotecario, 0) +
    COALESCE(tmp.saldo_medio_cartera, 0) + COALESCE(tmp.saldo_medio_leasing, 0) +
    COALESCE(tmp.saldo_medio_prestamos_comerciales, 0) + COALESCE(tmp.saldo_medio_comext, 0) +
    COALESCE(tmp.saldo_medio_tj_empresas, 0) as saldo_total_activos,
    tmp.saldo_medio_autos,
    tmp.saldo_medio_consumo,
    tmp.saldo_medio_tarjetas,
    tmp.saldo_medio_hipotecario,
    tmp.saldo_medio_cartera,
    tmp.saldo_medio_leasing,
    tmp.saldo_medio_prestamos_comerciales,
    tmp.saldo_medio_comext,
    tmp.saldo_medio_tj_empresas,
    (CASE WHEN tmp.saldo_medio_autos > 0 THEN 1 ELSE 0 END +
     CASE WHEN tmp.saldo_medio_consumo > 0 THEN 1 ELSE 0 END +
     CASE WHEN tmp.saldo_medio_tarjetas > 0 THEN 1 ELSE 0 END +
     CASE WHEN tmp.saldo_medio_hipotecario > 0 THEN 1 ELSE 0 END +
     CASE WHEN tmp.saldo_medio_cartera > 0 THEN 1 ELSE 0 END +
     CASE WHEN tmp.saldo_medio_leasing > 0 THEN 1 ELSE 0 END +
     CASE WHEN tmp.saldo_medio_prestamos_comerciales > 0 THEN 1 ELSE 0 END +
     CASE WHEN tmp.saldo_medio_comext > 0 THEN 1 ELSE 0 END +
     CASE WHEN tmp.saldo_medio_tj_empresas > 0 THEN 1 ELSE 0 END) as cantidad_productos_activos,
    CASE WHEN tmp.t_netcash = 1 THEN TRUE ELSE FALSE END,
    CASE WHEN tmp.t_seguro = 1 THEN TRUE ELSE FALSE END,
    CASE WHEN tmp.t_wallet = 1 THEN TRUE ELSE FALSE END,
    CASE WHEN tmp.t_tcambio = 1 THEN TRUE ELSE FALSE END,
    CASE WHEN tmp.t_afiliacion_digital = 1 THEN TRUE ELSE FALSE END,
    CASE WHEN tmp.t_cargo_recurrente = 1 THEN TRUE ELSE FALSE END,
    (COALESCE(tmp.t_netcash, 0) + COALESCE(tmp.t_seguro, 0) + COALESCE(tmp.t_wallet, 0) +
     COALESCE(tmp.t_tcambio, 0) + COALESCE(tmp.t_afiliacion_digital, 0) + COALESCE(tmp.t_cargo_recurrente, 0)) as cantidad_servicios_digitales,
    tmp.saldo_medio_inversion_rentable,
    tmp.saldo_medio_cartera_atrasada,
    CASE
        WHEN (COALESCE(tmp.saldo_medio_autos, 0) + COALESCE(tmp.saldo_medio_consumo, 0) +
              COALESCE(tmp.saldo_medio_tarjetas, 0) + COALESCE(tmp.saldo_medio_hipotecario, 0) +
              COALESCE(tmp.saldo_medio_cartera, 0) + COALESCE(tmp.saldo_medio_leasing, 0) +
              COALESCE(tmp.saldo_medio_prestamos_comerciales, 0) + COALESCE(tmp.saldo_medio_comext, 0) +
              COALESCE(tmp.saldo_medio_tj_empresas, 0)) > 0
        THEN ROUND(100.0 * COALESCE(tmp.saldo_medio_cartera_atrasada, 0) /
             (COALESCE(tmp.saldo_medio_autos, 0) + COALESCE(tmp.saldo_medio_consumo, 0) +
              COALESCE(tmp.saldo_medio_tarjetas, 0) + COALESCE(tmp.saldo_medio_hipotecario, 0) +
              COALESCE(tmp.saldo_medio_cartera, 0) + COALESCE(tmp.saldo_medio_leasing, 0) +
              COALESCE(tmp.saldo_medio_prestamos_comerciales, 0) + COALESCE(tmp.saldo_medio_comext, 0) +
              COALESCE(tmp.saldo_medio_tj_empresas, 0)), 4)
        ELSE 0
    END as porcentaje_mora,
    CASE WHEN tmp.vinculacion_pn = 1 THEN TRUE ELSE FALSE END,
    CASE WHEN tmp.vinculacion_empresa = 1 THEN TRUE ELSE FALSE END,
    tmp.riesgo1,
    tmp.riesgo2,
    tmp.riesgo3
FROM temp_consolidado_cliente tmp
INNER JOIN dim_tiempo t ON tmp.periodo = t.periodo
INNER JOIN dim_cliente c ON tmp.codigo_cliente = c.codigo_cliente
LEFT JOIN dim_ubicacion u ON LEFT(tmp.ubigeo_direccion, 6) = u.ubigeo_inei
LEFT JOIN dim_segmento s ON tmp.segmento_comercial = s.segmento_comercial
LEFT JOIN dim_riesgo r ON tmp.grupo_riesgo = r.grupo_riesgo;

SELECT 'FACT_RENTABILIDAD_CLIENTE cargada: ' || COUNT(*) || ' registros' FROM fact_rentabilidad_cliente;

-- =====================================================
-- 2.2. CARGA FACT_RENTABILIDAD_PRODUCTO
-- =====================================================
TRUNCATE TABLE fact_rentabilidad_producto CASCADE;

INSERT INTO fact_rentabilidad_producto (
    fk_dim_tiempo,
    fk_dim_cliente,
    fk_dim_producto,
    divisa,
    divisa_desc,
    saldo_puntual,
    margen_financiero,
    comisiones,
    margen_bruto,
    exposicion_default,
    perdida_esperada,
    numerador_ratio_rentabilidad,
    denominador_ratio_rentabilidad,
    ratio_rentabilidad
)
SELECT
    t.sk_tiempo,
    c.sk_cliente,
    p.sk_producto,
    rp.divisa,
    CASE rp.divisa
        WHEN 1 THEN 'Soles'
        WHEN 2 THEN 'Dólares'
        ELSE 'Otros'
    END as divisa_desc,
    rp.saldo_puntual,
    rp.margen_financiero,
    rp.comisiones,
    rp.margen_bruto,
    rp.exposicion_default,
    rp.perdida_esperada,
    rp.numerador_ratio_rentabilidad,
    rp.denominador_ratio_rentabilidad,
    rp.ratio_rentabilidad
FROM rentabilidad_producto rp
INNER JOIN dim_tiempo t ON rp.periodo = t.periodo
INNER JOIN dim_cliente c ON rp.codigo_cliente = c.codigo_cliente
LEFT JOIN dim_producto p ON rp.producto = p.codigo_producto;

SELECT 'FACT_RENTABILIDAD_PRODUCTO cargada: ' || COUNT(*) || ' registros' FROM fact_rentabilidad_producto;

-- =====================================================
-- 2.3. CARGA FACT_TRANSACCIONES_TC (con tipo 99 para NULL)
-- =====================================================
TRUNCATE TABLE fact_transacciones_tc CASCADE;

INSERT INTO fact_transacciones_tc (
    fk_dim_tiempo,
    fk_dim_cliente,
    fk_dim_tipo_transaccion,
    fk_dim_tipo_tarjeta,
    cantidad_transacciones,
    importe_transaccion,
    detalle_transaccion1,
    detalle_transaccion2,
    detalle_transaccion3
)
SELECT
    t.sk_tiempo,
    c.sk_cliente,
    COALESCE(tt.sk_tipo_transaccion, (SELECT sk_tipo_transaccion FROM dim_tipo_transaccion WHERE codigo_transaccion = '99')) as fk_dim_tipo_transaccion,
    COALESCE(tar.sk_tipo_tarjeta, (SELECT sk_tipo_tarjeta FROM dim_tipo_tarjeta WHERE codigo_tarjeta = 'NO_ESPECIFICADO')) as fk_dim_tipo_tarjeta,
    1 as cantidad_transacciones,
    tc.importe_transaccion,
    tc.detalle_transaccion1,
    tc.detalle_transaccion2,
    tc.detalle_transaccion3
FROM detalle_tarjeta_credito tc
INNER JOIN dim_tiempo t ON tc.periodo = t.periodo
INNER JOIN dim_cliente c ON tc.codigo_cliente = c.codigo_cliente
LEFT JOIN dim_tipo_transaccion tt ON tc.tipo_transaccion = tt.codigo_transaccion
LEFT JOIN dim_tipo_tarjeta tar ON COALESCE(tc.tipo_tarjeta, 'NO_ESPECIFICADO') = tar.codigo_tarjeta;

SELECT 'FACT_TRANSACCIONES_TC cargada: ' || COUNT(*) || ' registros' FROM fact_transacciones_tc;

-- =====================================================
-- 2.4. CARGA FACT_CREDITOS_SISTEMA
-- =====================================================
TRUNCATE TABLE fact_creditos_sistema CASCADE;

INSERT INTO fact_creditos_sistema (
    fk_dim_tiempo,
    fk_dim_cliente,
    fk_dim_producto,
    entidad,
    es_bza,
    tipo_movimiento,
    divisa,
    divisa_desc,
    saldo,
    dias_atraso,
    tiene_mora
)
SELECT
    t.sk_tiempo,
    c.sk_cliente,
    p.sk_producto,
    rcc.entidad,
    CASE WHEN UPPER(rcc.entidad) = 'BZA' THEN TRUE ELSE FALSE END as es_bza,
    rcc.tipo_movimiento,
    rcc.divisa,
    CASE rcc.divisa
        WHEN 1 THEN 'Soles'
        WHEN 2 THEN 'Dólares'
        ELSE 'Otros'
    END as divisa_desc,
    rcc.saldo,
    rcc.dias_atraso,
    CASE WHEN rcc.dias_atraso > 0 THEN TRUE ELSE FALSE END as tiene_mora
FROM informacion_rcc rcc
INNER JOIN dim_tiempo t ON rcc.periodo = t.periodo
INNER JOIN dim_cliente c ON rcc.codigo_cliente = c.codigo_cliente
LEFT JOIN dim_producto p ON rcc.detalle_producto = p.codigo_producto;

SELECT 'FACT_CREDITOS_SISTEMA cargada: ' || COUNT(*) || ' registros' FROM fact_creditos_sistema;

-- =====================================================
-- RESUMEN DE CARGA
-- =====================================================
SELECT '========================================' as mensaje
UNION ALL SELECT 'RESUMEN DE CARGA DEL DATA WAREHOUSE'
UNION ALL SELECT '========================================'
UNION ALL SELECT 'DIMENSIONES:'
UNION ALL SELECT 'DIM_TIEMPO: ' || COUNT(*) || ' registros' FROM dim_tiempo
UNION ALL SELECT 'DIM_CLIENTE: ' || COUNT(*) || ' registros' FROM dim_cliente
UNION ALL SELECT 'DIM_UBICACION: ' || COUNT(*) || ' registros' FROM dim_ubicacion
UNION ALL SELECT 'DIM_SEGMENTO: ' || COUNT(*) || ' registros' FROM dim_segmento
UNION ALL SELECT 'DIM_RIESGO: ' || COUNT(*) || ' registros' FROM dim_riesgo
UNION ALL SELECT 'DIM_PRODUCTO: ' || COUNT(*) || ' registros' FROM dim_producto
UNION ALL SELECT 'DIM_TIPO_TRANSACCION: ' || COUNT(*) || ' registros' FROM dim_tipo_transaccion
UNION ALL SELECT 'DIM_TIPO_TARJETA: ' || COUNT(*) || ' registros' FROM dim_tipo_tarjeta
UNION ALL SELECT '========================================'
UNION ALL SELECT 'TABLAS DE HECHOS:'
UNION ALL SELECT 'FACT_RENTABILIDAD_CLIENTE: ' || COUNT(*) || ' registros' FROM fact_rentabilidad_cliente
UNION ALL SELECT 'FACT_RENTABILIDAD_PRODUCTO: ' || COUNT(*) || ' registros' FROM fact_rentabilidad_producto
UNION ALL SELECT 'FACT_TRANSACCIONES_TC: ' || COUNT(*) || ' registros' FROM fact_transacciones_tc
UNION ALL SELECT 'FACT_CREDITOS_SISTEMA: ' || COUNT(*) || ' registros' FROM fact_creditos_sistema
UNION ALL SELECT '========================================';

SELECT '¡Data Warehouse cargado exitosamente!' as mensaje;

-- =====================================================
-- VALIDACIONES DE CALIDAD DE DATOS (DATA QUALITY)
-- =====================================================
DO $$
DECLARE
    v_id_log INTEGER;
    v_count INTEGER;
BEGIN
    v_id_log := current_setting('my.id_log_etl')::INTEGER;

    RAISE NOTICE '';
    RAISE NOTICE '=================================================';
    RAISE NOTICE 'EJECUTANDO VALIDACIONES DE CALIDAD DE DATOS';
    RAISE NOTICE '=================================================';

    -- Validación 1: Clientes sin segmento
    SELECT COUNT(*) INTO v_count
    FROM fact_rentabilidad_cliente
    WHERE fk_dim_segmento IS NULL;

    PERFORM fn_registrar_validacion_dq(
        v_id_log,
        'INTEGRIDAD_REFERENCIAL',
        'fact_rentabilidad_cliente',
        'Todos los clientes deben tener segmento comercial asignado',
        v_count,
        CASE WHEN v_count > 0 THEN 'ERROR' ELSE 'INFO' END,
        CASE WHEN v_count = 0 THEN 'APROBADO' ELSE 'RECHAZADO' END,
        'Clientes sin segmento: ' || v_count
    );

    -- Validación 2: Saldos negativos
    SELECT COUNT(*) INTO v_count
    FROM fact_rentabilidad_cliente
    WHERE saldo_total_activos < 0 OR saldo_total_pasivos < 0;

    PERFORM fn_registrar_validacion_dq(
        v_id_log,
        'CONSISTENCIA',
        'fact_rentabilidad_cliente',
        'Los saldos no pueden ser negativos',
        v_count,
        CASE WHEN v_count > 0 THEN 'ADVERTENCIA' ELSE 'INFO' END,
        CASE WHEN v_count = 0 THEN 'APROBADO' ELSE 'RECHAZADO' END,
        'Registros con saldos negativos: ' || v_count
    );

    -- Validación 3: Clientes con demasiados productos (sospechoso)
    SELECT COUNT(*) INTO v_count
    FROM fact_rentabilidad_cliente
    WHERE cantidad_productos_activos + cantidad_productos_pasivos > 15;

    PERFORM fn_registrar_validacion_dq(
        v_id_log,
        'CONSISTENCIA',
        'fact_rentabilidad_cliente',
        'Detectar clientes con cantidad anormal de productos (>15)',
        v_count,
        'ADVERTENCIA',
        CASE WHEN v_count = 0 THEN 'APROBADO' ELSE 'RECHAZADO' END,
        'Clientes con >15 productos: ' || v_count || ' (revisar posibles errores de carga)'
    );

    -- Validación 4: Reconciliación de totales entre fact_rentabilidad_cliente y fact_rentabilidad_producto
    WITH totales AS (
        SELECT
            ABS(
                (SELECT SUM(margen_bruto) FROM fact_rentabilidad_cliente WHERE fk_dim_tiempo = (SELECT MAX(sk_tiempo) FROM dim_tiempo)) -
                (SELECT SUM(margen_bruto) FROM fact_rentabilidad_producto WHERE fk_dim_tiempo = (SELECT MAX(sk_tiempo) FROM dim_tiempo))
            ) as diferencia
    )
    SELECT CASE WHEN diferencia < 100 THEN 0 ELSE 1 END INTO v_count FROM totales;

    PERFORM fn_registrar_validacion_dq(
        v_id_log,
        'RECONCILIACION',
        'fact_rentabilidad_cliente vs fact_rentabilidad_producto',
        'El margen_bruto total debe ser similar en ambas tablas de hechos',
        v_count,
        CASE WHEN v_count > 0 THEN 'ERROR' ELSE 'INFO' END,
        CASE WHEN v_count = 0 THEN 'APROBADO' ELSE 'RECHAZADO' END,
        CASE WHEN v_count = 0 THEN 'Totales reconcilian correctamente' ELSE 'Diferencia significativa detectada' END
    );

    RAISE NOTICE '=================================================';
    RAISE NOTICE 'VALIDACIONES DE CALIDAD COMPLETADAS';
    RAISE NOTICE '=================================================';
    RAISE NOTICE '';
END $$;

-- =====================================================
-- FINALIZACIÓN DEL PROCESO ETL
-- =====================================================
DO $$
DECLARE
    v_id_log INTEGER;
    v_total_registros INTEGER;
BEGIN
    v_id_log := current_setting('my.id_log_etl')::INTEGER;

    -- Contar total de registros procesados
    SELECT
        (SELECT COUNT(*) FROM dim_tiempo) +
        (SELECT COUNT(*) FROM dim_cliente) +
        (SELECT COUNT(*) FROM dim_ubicacion) +
        (SELECT COUNT(*) FROM dim_segmento) +
        (SELECT COUNT(*) FROM dim_riesgo) +
        (SELECT COUNT(*) FROM dim_producto) +
        (SELECT COUNT(*) FROM dim_tipo_transaccion) +
        (SELECT COUNT(*) FROM dim_tipo_tarjeta) +
        (SELECT COUNT(*) FROM fact_rentabilidad_cliente) +
        (SELECT COUNT(*) FROM fact_rentabilidad_producto) +
        (SELECT COUNT(*) FROM fact_transacciones_tc) +
        (SELECT COUNT(*) FROM fact_creditos_sistema)
    INTO v_total_registros;

    -- Finalizar el proceso ETL
    PERFORM fn_finalizar_proceso_etl(
        v_id_log,
        v_total_registros,
        v_total_registros,
        0
    );

    RAISE NOTICE '';
    RAISE NOTICE '=================================================';
    RAISE NOTICE 'ETL FINALIZADO EXITOSAMENTE';
    RAISE NOTICE 'Total de registros cargados: %', v_total_registros;
    RAISE NOTICE 'ID Log ETL: %', v_id_log;
    RAISE NOTICE '=================================================';
    RAISE NOTICE '';
    RAISE NOTICE 'Para ver el resumen de la ejecución:';
    RAISE NOTICE '  SELECT * FROM vw_ultimas_ejecuciones WHERE id_log = %;', v_id_log;
    RAISE NOTICE '';
    RAISE NOTICE 'Para ver validaciones de calidad:';
    RAISE NOTICE '  SELECT * FROM log_validaciones_dq WHERE fk_log_etl = %;', v_id_log;
    RAISE NOTICE '';
END $$;