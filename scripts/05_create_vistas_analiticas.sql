-- =====================================================
-- VISTAS ANALÍTICAS - BUSINESS INTELLIGENCE BANCARIO
-- Vistas para consultas de negocio frecuentes
-- =====================================================

SET client_encoding = 'UTF8';
SET search_path TO bza_intelligence;

-- =====================================================
-- VISTA 1: CLIENTE 360
-- Vista integral del cliente con toda su información
-- =====================================================
DROP VIEW IF EXISTS vw_cliente_360 CASCADE;
CREATE VIEW vw_cliente_360 AS
SELECT
    -- Dimensión Temporal
    t.periodo,
    t.anio,
    t.mes,
    t.trimestre,
    t.nombre_mes,

    -- Datos del Cliente
    c.codigo_cliente,
    c.tipo_documento_desc,
    c.numero_documento,
    c.edad,
    c.rango_edad,
    c.genero_desc,
    c.estado_civil_desc,
    c.ingreso_mensual,
    c.rango_ingresos,
    c.afiliacion_sms,
    c.afiliacion_banca_online,
    c.es_cliente_digital,

    -- Ubicación
    u.departamento,
    u.provincia,
    u.distrito,
    u.region,
    u.macroregion_inei,

    -- Segmentación y Riesgo
    s.segmento_comercial,
    s.descripcion_segmento,
    r.grupo_riesgo,
    r.descripcion_riesgo,
    r.nivel_riesgo,

    -- Métricas de Rentabilidad
    f.ratio_rentabilidad,
    f.margen_bruto,
    f.margen_financiero,
    f.comisiones,
    f.perdida_esperada,
    f.exposicion_default,

    -- Métricas de Productos
    f.cantidad_productos_pasivos,
    f.cantidad_productos_activos,
    f.cantidad_servicios_digitales,
    f.saldo_total_pasivos,
    f.saldo_total_activos,
    (f.saldo_total_pasivos + f.saldo_total_activos) as saldo_total_general,

    -- Indicadores de Riesgo
    f.saldo_medio_cartera_atrasada,
    f.porcentaje_mora,

    -- Indicadores de Vinculación
    f.vinculacion_pn,
    f.vinculacion_empresa,

    -- Indicadores Digitales Detallados
    f.tiene_netcash,
    f.tiene_wallet,
    f.tiene_tcambio,
    f.tiene_afiliacion_digital

FROM fact_rentabilidad_cliente f
INNER JOIN dim_tiempo t ON f.fk_dim_tiempo = t.sk_tiempo
INNER JOIN dim_cliente c ON f.fk_dim_cliente = c.sk_cliente
LEFT JOIN dim_ubicacion u ON f.fk_dim_ubicacion = u.sk_ubicacion
LEFT JOIN dim_segmento s ON f.fk_dim_segmento = s.sk_segmento
LEFT JOIN dim_riesgo r ON f.fk_dim_riesgo = r.sk_riesgo;

COMMENT ON VIEW vw_cliente_360 IS 'Vista 360 del cliente: Información completa demográfica, geográfica, productos y rentabilidad';

-- =====================================================
-- VISTA 2: RENTABILIDAD POR SEGMENTO
-- Análisis de rentabilidad agregado por segmento comercial
-- =====================================================
DROP VIEW IF EXISTS vw_rentabilidad_segmento CASCADE;
CREATE VIEW vw_rentabilidad_segmento AS
SELECT
    t.periodo,
    t.anio,
    t.mes,
    t.nombre_mes,
    t.trimestre,
    s.segmento_comercial,
    s.descripcion_segmento,

    -- Métricas de Clientes
    COUNT(DISTINCT f.fk_dim_cliente) as total_clientes,

    -- Métricas de Rentabilidad Promedio
    ROUND(AVG(f.ratio_rentabilidad), 4) as ratio_rentabilidad_promedio,
    ROUND(AVG(f.margen_bruto), 2) as margen_bruto_promedio,
    ROUND(AVG(f.margen_financiero), 2) as margen_financiero_promedio,
    ROUND(AVG(f.comisiones), 2) as comisiones_promedio,

    -- Métricas de Rentabilidad Total
    ROUND(SUM(f.margen_bruto), 2) as margen_bruto_total,
    ROUND(SUM(f.margen_financiero), 2) as margen_financiero_total,
    ROUND(SUM(f.comisiones), 2) as comisiones_total,
    ROUND(SUM(f.perdida_esperada), 2) as perdida_esperada_total,

    -- Métricas de Saldos
    ROUND(SUM(f.saldo_total_pasivos), 2) as saldo_total_pasivos,
    ROUND(SUM(f.saldo_total_activos), 2) as saldo_total_activos,
    ROUND(SUM(f.saldo_medio_cartera_atrasada), 2) as cartera_atrasada_total,

    -- Indicadores
    ROUND(AVG(f.cantidad_productos_pasivos), 2) as promedio_productos_pasivos,
    ROUND(AVG(f.cantidad_productos_activos), 2) as promedio_productos_activos,
    ROUND(AVG(f.cantidad_servicios_digitales), 2) as promedio_servicios_digitales,

    -- Porcentajes
    ROUND(100.0 * SUM(CASE WHEN f.tiene_afiliacion_digital THEN 1 ELSE 0 END) / COUNT(*), 2) as porcentaje_digitales,
    ROUND(100.0 * SUM(CASE WHEN f.saldo_medio_cartera_atrasada > 0 THEN 1 ELSE 0 END) / COUNT(*), 2) as porcentaje_con_mora

FROM fact_rentabilidad_cliente f
INNER JOIN dim_tiempo t ON f.fk_dim_tiempo = t.sk_tiempo
INNER JOIN dim_segmento s ON f.fk_dim_segmento = s.sk_segmento
GROUP BY t.periodo, t.anio, t.mes, t.nombre_mes, t.trimestre, s.segmento_comercial, s.descripcion_segmento
ORDER BY t.periodo, s.segmento_comercial;

COMMENT ON VIEW vw_rentabilidad_segmento IS 'Análisis de rentabilidad y KPIs por segmento comercial';

-- =====================================================
-- VISTA 3: EVOLUCIÓN TEMPORAL DE SALDOS
-- Tendencias de saldos por producto a lo largo del tiempo
-- =====================================================
DROP VIEW IF EXISTS vw_evolucion_saldos CASCADE;
CREATE VIEW vw_evolucion_saldos AS
SELECT
    t.periodo,
    t.anio,
    t.mes,
    t.trimestre,
    t.nombre_mes,

    -- Conteo de clientes
    COUNT(DISTINCT f.fk_dim_cliente) as total_clientes,

    -- Productos Pasivos (Captación - Ahorros)
    ROUND(SUM(f.saldo_medio_vista), 2) as total_cuentas_corrientes,
    ROUND(SUM(f.saldo_medio_ahorro), 2) as total_cuentas_ahorro,
    ROUND(SUM(f.saldo_medio_cts), 2) as total_cts,
    ROUND(SUM(f.saldo_medio_plazo), 2) as total_plazo_fijo,
    ROUND(SUM(f.saldo_medio_fondo_mutuo), 2) as total_fondos_mutuos,
    ROUND(SUM(f.saldo_total_pasivos), 2) as total_pasivos,

    -- Productos Activos (Colocación - Préstamos)
    ROUND(SUM(f.saldo_medio_consumo), 2) as total_prestamos_consumo,
    ROUND(SUM(f.saldo_medio_autos), 2) as total_prestamos_vehicular,
    ROUND(SUM(f.saldo_medio_hipotecario), 2) as total_prestamos_hipotecario,
    ROUND(SUM(f.saldo_medio_tarjetas), 2) as total_tarjetas_credito,
    ROUND(SUM(f.saldo_medio_cartera), 2) as total_descuento_facturas,
    ROUND(SUM(f.saldo_medio_leasing), 2) as total_leasing,
    ROUND(SUM(f.saldo_medio_prestamos_comerciales), 2) as total_prestamos_comerciales,
    ROUND(SUM(f.saldo_medio_comext), 2) as total_comercio_exterior,
    ROUND(SUM(f.saldo_total_activos), 2) as total_activos,

    -- Cartera Atrasada
    ROUND(SUM(f.saldo_medio_cartera_atrasada), 2) as total_cartera_atrasada,
    ROUND(100.0 * SUM(f.saldo_medio_cartera_atrasada) / NULLIF(SUM(f.saldo_total_activos), 0), 2) as porcentaje_mora_total,

    -- Totales Generales
    ROUND(SUM(f.saldo_total_pasivos) + SUM(f.saldo_total_activos), 2) as saldo_total_general

FROM fact_rentabilidad_cliente f
INNER JOIN dim_tiempo t ON f.fk_dim_tiempo = t.sk_tiempo
GROUP BY t.periodo, t.anio, t.mes, t.trimestre, t.nombre_mes
ORDER BY t.periodo;

COMMENT ON VIEW vw_evolucion_saldos IS 'Evolución temporal de saldos por tipo de producto';

-- =====================================================
-- VISTA 4: MATRIZ DE RIESGO
-- Análisis de cartera por grupo de riesgo y segmento
-- =====================================================
DROP VIEW IF EXISTS vw_matriz_riesgo CASCADE;
CREATE VIEW vw_matriz_riesgo AS
SELECT
    t.periodo,
    t.anio,
    t.mes,
    r.grupo_riesgo,
    r.descripcion_riesgo,
    r.nivel_riesgo,
    s.segmento_comercial,
    s.descripcion_segmento,

    -- Conteo de clientes
    COUNT(*) as cantidad_clientes,

    -- Métricas de Riesgo
    ROUND(AVG(f.saldo_medio_cartera_atrasada), 2) as promedio_mora,
    ROUND(SUM(f.saldo_medio_cartera_atrasada), 2) as total_mora,
    ROUND(SUM(f.exposicion_default), 2) as exposicion_total,
    ROUND(SUM(f.perdida_esperada), 2) as perdida_esperada_total,

    -- Métricas de Saldos
    ROUND(SUM(f.saldo_total_activos), 2) as total_colocaciones,
    ROUND(AVG(f.saldo_total_activos), 2) as promedio_colocaciones,

    -- Indicadores
    ROUND(100.0 * SUM(CASE WHEN f.saldo_medio_cartera_atrasada > 0 THEN 1 ELSE 0 END) / COUNT(*), 2) as porcentaje_clientes_mora,
    ROUND(100.0 * SUM(f.saldo_medio_cartera_atrasada) / NULLIF(SUM(f.saldo_total_activos), 0), 2) as porcentaje_mora,

    -- Rentabilidad
    ROUND(AVG(f.ratio_rentabilidad), 4) as ratio_rentabilidad_promedio,
    ROUND(SUM(f.margen_bruto), 2) as margen_bruto_total

FROM fact_rentabilidad_cliente f
INNER JOIN dim_tiempo t ON f.fk_dim_tiempo = t.sk_tiempo
INNER JOIN dim_riesgo r ON f.fk_dim_riesgo = r.sk_riesgo
INNER JOIN dim_segmento s ON f.fk_dim_segmento = s.sk_segmento
GROUP BY t.periodo, t.anio, t.mes, r.grupo_riesgo, r.descripcion_riesgo, r.nivel_riesgo,
         s.segmento_comercial, s.descripcion_segmento
ORDER BY t.periodo, r.grupo_riesgo, s.segmento_comercial;

COMMENT ON VIEW vw_matriz_riesgo IS 'Matriz de riesgo: Análisis de cartera por grupo de riesgo y segmento';

-- =====================================================
-- VISTA 5: COMPORTAMIENTO TRANSACCIONAL - TARJETAS DE CRÉDITO
-- Análisis de transacciones de tarjetas de crédito por cliente
-- =====================================================
DROP VIEW IF EXISTS vw_comportamiento_tc CASCADE;
CREATE VIEW vw_comportamiento_tc AS
SELECT
    t.periodo,
    t.anio,
    t.mes,
    t.nombre_mes,
    c.codigo_cliente,
    c.genero_desc,
    c.rango_edad,
    s.segmento_comercial,

    -- Cantidad de transacciones por tipo
    COUNT(*) as cantidad_transacciones_total,
    SUM(CASE WHEN tt.codigo_transaccion = '00' THEN 1 ELSE 0 END) as cant_compras,
    SUM(CASE WHEN tt.codigo_transaccion IN ('01', '02') THEN 1 ELSE 0 END) as cant_disposiciones_efectivo,
    SUM(CASE WHEN tt.codigo_transaccion = '27' THEN 1 ELSE 0 END) as cant_pagos,

    -- Importes por tipo de transacción
    ROUND(SUM(f.importe_transaccion), 2) as importe_total_transacciones,
    ROUND(SUM(CASE WHEN tt.codigo_transaccion = '00' THEN f.importe_transaccion ELSE 0 END), 2) as total_compras,
    ROUND(SUM(CASE WHEN tt.codigo_transaccion IN ('01', '02') THEN f.importe_transaccion ELSE 0 END), 2) as total_disposiciones,
    ROUND(SUM(CASE WHEN tt.codigo_transaccion = '27' THEN f.importe_transaccion ELSE 0 END), 2) as total_pagos,
    ROUND(SUM(CASE WHEN tt.es_egreso THEN f.importe_transaccion ELSE 0 END), 2) as total_egresos,
    ROUND(SUM(CASE WHEN tt.es_ingreso THEN f.importe_transaccion ELSE 0 END), 2) as total_ingresos,

    -- Promedios
    ROUND(AVG(f.importe_transaccion), 2) as importe_promedio_transaccion,

    -- Indicadores de comportamiento
    CASE
        WHEN SUM(CASE WHEN tt.codigo_transaccion = '27' THEN f.importe_transaccion ELSE 0 END) >=
             SUM(CASE WHEN tt.es_egreso THEN f.importe_transaccion ELSE 0 END)
        THEN 'BUEN_PAGADOR'
        ELSE 'REVISAR'
    END as categoria_pagador

FROM fact_transacciones_tc f
INNER JOIN dim_tiempo t ON f.fk_dim_tiempo = t.sk_tiempo
INNER JOIN dim_cliente c ON f.fk_dim_cliente = c.sk_cliente
INNER JOIN dim_tipo_transaccion tt ON f.fk_dim_tipo_transaccion = tt.sk_tipo_transaccion
LEFT JOIN fact_rentabilidad_cliente frc ON f.fk_dim_tiempo = frc.fk_dim_tiempo AND f.fk_dim_cliente = frc.fk_dim_cliente
LEFT JOIN dim_segmento s ON frc.fk_dim_segmento = s.sk_segmento
GROUP BY t.periodo, t.anio, t.mes, t.nombre_mes, c.codigo_cliente, c.genero_desc,
         c.rango_edad, s.segmento_comercial
ORDER BY t.periodo, c.codigo_cliente;

COMMENT ON VIEW vw_comportamiento_tc IS 'Análisis de comportamiento transaccional con tarjetas de crédito';

-- =====================================================
-- VISTA 6: ANÁLISIS GEOGRÁFICO
-- Distribución de clientes y métricas por ubicación
-- =====================================================
DROP VIEW IF EXISTS vw_analisis_geografico CASCADE;
CREATE VIEW vw_analisis_geografico AS
SELECT
    t.periodo,
    t.anio,
    t.mes,
    u.departamento,
    u.provincia,
    u.region,
    u.macroregion_inei,

    -- Conteo de clientes
    COUNT(DISTINCT f.fk_dim_cliente) as total_clientes,

    -- Métricas demográficas
    ROUND(AVG(c.edad), 1) as edad_promedio,
    ROUND(100.0 * SUM(CASE WHEN c.genero = 'M' THEN 1 ELSE 0 END) / COUNT(*), 2) as porcentaje_masculino,
    ROUND(100.0 * SUM(CASE WHEN c.genero = 'F' THEN 1 ELSE 0 END) / COUNT(*), 2) as porcentaje_femenino,

    -- Métricas de negocio
    ROUND(SUM(f.saldo_total_pasivos), 2) as total_captaciones,
    ROUND(SUM(f.saldo_total_activos), 2) as total_colocaciones,
    ROUND(SUM(f.margen_bruto), 2) as margen_bruto_total,
    ROUND(AVG(f.ratio_rentabilidad), 4) as ratio_rentabilidad_promedio,

    -- Métricas de penetración digital
    ROUND(100.0 * SUM(CASE WHEN c.es_cliente_digital THEN 1 ELSE 0 END) / COUNT(*), 2) as porcentaje_digitales,
    ROUND(AVG(f.cantidad_servicios_digitales), 2) as promedio_servicios_digitales,

    -- Métricas de riesgo
    ROUND(SUM(f.saldo_medio_cartera_atrasada), 2) as total_mora,
    ROUND(100.0 * SUM(CASE WHEN f.saldo_medio_cartera_atrasada > 0 THEN 1 ELSE 0 END) / COUNT(*), 2) as porcentaje_clientes_mora

FROM fact_rentabilidad_cliente f
INNER JOIN dim_tiempo t ON f.fk_dim_tiempo = t.sk_tiempo
INNER JOIN dim_cliente c ON f.fk_dim_cliente = c.sk_cliente
INNER JOIN dim_ubicacion u ON f.fk_dim_ubicacion = u.sk_ubicacion
GROUP BY t.periodo, t.anio, t.mes, u.departamento, u.provincia, u.region, u.macroregion_inei
ORDER BY t.periodo, u.departamento, u.provincia;

COMMENT ON VIEW vw_analisis_geografico IS 'Análisis geográfico: Distribución y métricas por ubicación';

-- =====================================================
-- VISTA 7: RENTABILIDAD POR PRODUCTO
-- Análisis detallado de rentabilidad por tipo de producto
-- =====================================================
DROP VIEW IF EXISTS vw_rentabilidad_producto CASCADE;
CREATE VIEW vw_rentabilidad_producto AS
SELECT
    t.periodo,
    t.anio,
    t.mes,
    t.trimestre,
    p.codigo_producto,
    p.nombre_producto,
    p.tipo_producto,
    p.categoria_producto,
    f.divisa_desc,

    -- Conteo de clientes
    COUNT(DISTINCT f.fk_dim_cliente) as total_clientes,

    -- Métricas de saldo
    ROUND(SUM(f.saldo_puntual), 2) as saldo_total,
    ROUND(AVG(f.saldo_puntual), 2) as saldo_promedio,

    -- Métricas de rentabilidad
    ROUND(SUM(f.margen_financiero), 2) as margen_financiero_total,
    ROUND(SUM(f.comisiones), 2) as comisiones_total,
    ROUND(SUM(f.margen_bruto), 2) as margen_bruto_total,
    ROUND(AVG(f.margen_bruto), 2) as margen_bruto_promedio,

    -- Métricas de riesgo
    ROUND(SUM(f.exposicion_default), 2) as exposicion_default_total,
    ROUND(SUM(f.perdida_esperada), 2) as perdida_esperada_total,

    -- Ratio de rentabilidad
    ROUND(AVG(f.ratio_rentabilidad), 4) as ratio_rentabilidad_promedio,
    ROUND(SUM(f.numerador_ratio_rentabilidad), 2) as numerador_total,
    ROUND(SUM(f.denominador_ratio_rentabilidad), 2) as denominador_total

FROM fact_rentabilidad_producto f
INNER JOIN dim_tiempo t ON f.fk_dim_tiempo = t.sk_tiempo
INNER JOIN dim_producto p ON f.fk_dim_producto = p.sk_producto
GROUP BY t.periodo, t.anio, t.mes, t.trimestre, p.codigo_producto, p.nombre_producto,
         p.tipo_producto, p.categoria_producto, f.divisa_desc
ORDER BY t.periodo, p.tipo_producto, p.codigo_producto;

COMMENT ON VIEW vw_rentabilidad_producto IS 'Análisis de rentabilidad por producto y divisa';

-- =====================================================
-- VISTA 8: ANÁLISIS DE CRÉDITOS EN EL SISTEMA FINANCIERO
-- Endeudamiento total del cliente en el sistema financiero
-- =====================================================
DROP VIEW IF EXISTS vw_creditos_sistema CASCADE;
CREATE VIEW vw_creditos_sistema AS
SELECT
    t.periodo,
    t.anio,
    t.mes,
    c.codigo_cliente,
    c.tipo_documento_desc,
    c.numero_documento,
    s.segmento_comercial,
    r.grupo_riesgo,

    -- Resumen de créditos
    COUNT(*) as cantidad_creditos_total,
    SUM(CASE WHEN f.es_bza THEN 1 ELSE 0 END) as cantidad_creditos_bza,
    SUM(CASE WHEN NOT f.es_bza THEN 1 ELSE 0 END) as cantidad_creditos_otras_entidades,

    -- Saldos por entidad
    ROUND(SUM(f.saldo), 2) as saldo_total_sistema,
    ROUND(SUM(CASE WHEN f.es_bza THEN f.saldo ELSE 0 END), 2) as saldo_bza,
    ROUND(SUM(CASE WHEN NOT f.es_bza THEN f.saldo ELSE 0 END), 2) as saldo_otras_entidades,

    -- Análisis de mora
    SUM(CASE WHEN f.tiene_mora THEN 1 ELSE 0 END) as cantidad_creditos_mora,
    ROUND(SUM(CASE WHEN f.tiene_mora THEN f.saldo ELSE 0 END), 2) as saldo_con_mora,
    MAX(f.dias_atraso) as max_dias_atraso,
    ROUND(AVG(f.dias_atraso), 1) as promedio_dias_atraso,

    -- Porcentajes
    ROUND(100.0 * SUM(CASE WHEN f.tiene_mora THEN 1 ELSE 0 END) / COUNT(*), 2) as porcentaje_creditos_mora,
    ROUND(100.0 * SUM(CASE WHEN f.es_bza THEN f.saldo ELSE 0 END) / NULLIF(SUM(f.saldo), 0), 2) as porcentaje_concentracion_bza,

    -- Indicador de riesgo
    CASE
        WHEN MAX(f.dias_atraso) > 90 THEN 'ALTO_RIESGO'
        WHEN MAX(f.dias_atraso) > 30 THEN 'RIESGO_MEDIO'
        WHEN MAX(f.dias_atraso) > 0 THEN 'RIESGO_BAJO'
        ELSE 'SIN_MORA'
    END as categoria_riesgo_sistema

FROM fact_creditos_sistema f
INNER JOIN dim_tiempo t ON f.fk_dim_tiempo = t.sk_tiempo
INNER JOIN dim_cliente c ON f.fk_dim_cliente = c.sk_cliente
LEFT JOIN fact_rentabilidad_cliente frc ON f.fk_dim_tiempo = frc.fk_dim_tiempo AND f.fk_dim_cliente = frc.fk_dim_cliente
LEFT JOIN dim_segmento s ON frc.fk_dim_segmento = s.sk_segmento
LEFT JOIN dim_riesgo r ON frc.fk_dim_riesgo = r.sk_riesgo
GROUP BY t.periodo, t.anio, t.mes, c.codigo_cliente, c.tipo_documento_desc, c.numero_documento,
         s.segmento_comercial, r.grupo_riesgo
ORDER BY t.periodo, saldo_total_sistema DESC;

COMMENT ON VIEW vw_creditos_sistema IS 'Análisis de endeudamiento del cliente en todo el sistema financiero';

-- =====================================================
-- VISTA 9: TOP CLIENTES POR RENTABILIDAD
-- Clientes más rentables del banco
-- =====================================================
DROP VIEW IF EXISTS vw_top_clientes_rentabilidad CASCADE;
CREATE VIEW vw_top_clientes_rentabilidad AS
SELECT
    t.periodo,
    t.anio,
    t.mes,
    c.codigo_cliente,
    c.edad,
    c.genero_desc,
    c.rango_edad,
    u.departamento,
    u.provincia,
    s.segmento_comercial,
    r.grupo_riesgo,

    -- Métricas de rentabilidad
    ROUND(f.ratio_rentabilidad, 4) as ratio_rentabilidad,
    ROUND(f.margen_bruto, 2) as margen_bruto,
    ROUND(f.margen_financiero, 2) as margen_financiero,
    ROUND(f.comisiones, 2) as comisiones,

    -- Métricas de saldo
    ROUND(f.saldo_total_pasivos, 2) as saldo_total_pasivos,
    ROUND(f.saldo_total_activos, 2) as saldo_total_activos,
    ROUND(f.saldo_total_pasivos + f.saldo_total_activos, 2) as saldo_total_general,

    -- Productos y servicios
    f.cantidad_productos_pasivos,
    f.cantidad_productos_activos,
    f.cantidad_servicios_digitales,

    -- Riesgo
    ROUND(f.saldo_medio_cartera_atrasada, 2) as cartera_atrasada,
    ROUND(f.porcentaje_mora, 2) as porcentaje_mora,

    -- Ranking
    RANK() OVER (PARTITION BY t.periodo ORDER BY f.margen_bruto DESC) as ranking_margen_bruto,
    RANK() OVER (PARTITION BY t.periodo ORDER BY f.ratio_rentabilidad DESC) as ranking_ratio_rentabilidad

FROM fact_rentabilidad_cliente f
INNER JOIN dim_tiempo t ON f.fk_dim_tiempo = t.sk_tiempo
INNER JOIN dim_cliente c ON f.fk_dim_cliente = c.sk_cliente
LEFT JOIN dim_ubicacion u ON f.fk_dim_ubicacion = u.sk_ubicacion
LEFT JOIN dim_segmento s ON f.fk_dim_segmento = s.sk_segmento
LEFT JOIN dim_riesgo r ON f.fk_dim_riesgo = r.sk_riesgo
WHERE f.margen_bruto > 0
ORDER BY t.periodo, f.margen_bruto DESC;

COMMENT ON VIEW vw_top_clientes_rentabilidad IS 'Ranking de clientes por rentabilidad con métricas clave';

-- =====================================================
-- VISTA 10: RESUMEN EJECUTIVO POR PERIODO
-- Dashboard ejecutivo con KPIs principales
-- =====================================================
DROP VIEW IF EXISTS vw_resumen_ejecutivo CASCADE;
CREATE VIEW vw_resumen_ejecutivo AS
SELECT
    t.periodo,
    t.anio,
    t.mes,
    t.trimestre,
    t.nombre_mes,

    -- KPIs de Clientes
    COUNT(DISTINCT f.fk_dim_cliente) as total_clientes,
    SUM(CASE WHEN c.es_cliente_digital THEN 1 ELSE 0 END) as clientes_digitales,
    ROUND(100.0 * SUM(CASE WHEN c.es_cliente_digital THEN 1 ELSE 0 END) / COUNT(*), 2) as porcentaje_digitalizacion,

    -- KPIs Financieros
    ROUND(SUM(f.margen_bruto), 2) as margen_bruto_total,
    ROUND(SUM(f.margen_financiero), 2) as margen_financiero_total,
    ROUND(SUM(f.comisiones), 2) as comisiones_total,
    ROUND(AVG(f.ratio_rentabilidad), 4) as ratio_rentabilidad_promedio,

    -- KPIs de Saldos
    ROUND(SUM(f.saldo_total_pasivos), 2) as total_captaciones,
    ROUND(SUM(f.saldo_total_activos), 2) as total_colocaciones,
    ROUND(SUM(f.saldo_total_pasivos) + SUM(f.saldo_total_activos), 2) as saldo_total_general,

    -- KPIs de Productos
    ROUND(AVG(f.cantidad_productos_pasivos), 2) as promedio_productos_pasivos_por_cliente,
    ROUND(AVG(f.cantidad_productos_activos), 2) as promedio_productos_activos_por_cliente,
    ROUND(AVG(f.cantidad_servicios_digitales), 2) as promedio_servicios_digitales_por_cliente,

    -- KPIs de Riesgo
    ROUND(SUM(f.saldo_medio_cartera_atrasada), 2) as cartera_atrasada_total,
    ROUND(SUM(f.exposicion_default), 2) as exposicion_default_total,
    ROUND(SUM(f.perdida_esperada), 2) as perdida_esperada_total,
    ROUND(100.0 * SUM(f.saldo_medio_cartera_atrasada) / NULLIF(SUM(f.saldo_total_activos), 0), 2) as porcentaje_mora_cartera,
    SUM(CASE WHEN f.saldo_medio_cartera_atrasada > 0 THEN 1 ELSE 0 END) as clientes_con_mora,
    ROUND(100.0 * SUM(CASE WHEN f.saldo_medio_cartera_atrasada > 0 THEN 1 ELSE 0 END) / COUNT(*), 2) as porcentaje_clientes_mora

FROM fact_rentabilidad_cliente f
INNER JOIN dim_tiempo t ON f.fk_dim_tiempo = t.sk_tiempo
INNER JOIN dim_cliente c ON f.fk_dim_cliente = c.sk_cliente
GROUP BY t.periodo, t.anio, t.mes, t.trimestre, t.nombre_mes
ORDER BY t.periodo;

COMMENT ON VIEW vw_resumen_ejecutivo IS 'Dashboard ejecutivo: KPIs principales por periodo';