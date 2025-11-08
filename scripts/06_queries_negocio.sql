-- =====================================================
-- QUERIES DE NEGOCIO - BUSINESS INTELLIGENCE BANCARIO
-- Consultas para responder preguntas clave de negocio
-- =====================================================

SET client_encoding = 'UTF8';
SET search_path TO bza_intelligence;

-- =====================================================
-- SECCIÓN 1: ANÁLISIS DE RENTABILIDAD
-- =====================================================

-- 1. ¿Cuál es el ratio de rentabilidad promedio por segmento comercial?
SELECT
    segmento_comercial,
    descripcion_segmento,
    total_clientes,
    ratio_rentabilidad_promedio,
    margen_bruto_promedio,
    margen_financiero_promedio
FROM vw_rentabilidad_segmento
WHERE periodo = (SELECT MAX(periodo) FROM dim_tiempo)
ORDER BY ratio_rentabilidad_promedio DESC;

-- 2. ¿Qué clientes generan mayor margen bruto? (Top 20)
SELECT
    codigo_cliente,
    edad,
    genero_desc,
    segmento_comercial,
    departamento,
    margen_bruto,
    ratio_rentabilidad,
    saldo_total_general,
    cantidad_productos_activos + cantidad_productos_pasivos as total_productos
FROM vw_cliente_360
WHERE periodo = (SELECT MAX(periodo) FROM dim_tiempo)
ORDER BY margen_bruto DESC
LIMIT 20;

-- 3. ¿Cuál es la evolución mensual del margen financiero?
SELECT
    periodo,
    nombre_mes,
    anio,
    total_clientes,
    ROUND(SUM(margen_financiero), 2) as margen_financiero_total,
    ROUND(SUM(margen_bruto), 2) as margen_bruto_total,
    ROUND(SUM(comisiones), 2) as comisiones_total
FROM vw_cliente_360
GROUP BY periodo, nombre_mes, anio, total_clientes
ORDER BY periodo;

-- 4. ¿Qué segmentos tienen mayor pérdida esperada?
SELECT
    segmento_comercial,
    SUM(perdida_esperada_total) as perdida_esperada_total,
    SUM(exposicion_total) as exposicion_total,
    ROUND(100.0 * SUM(perdida_esperada_total) / NULLIF(SUM(exposicion_total), 0), 2) as porcentaje_perdida
FROM vw_matriz_riesgo
WHERE periodo = (SELECT MAX(periodo) FROM dim_tiempo)
GROUP BY segmento_comercial
ORDER BY perdida_esperada_total DESC;

-- 5. ¿Cuál es la rentabilidad por región geográfica?
SELECT
    region,
    total_clientes,
    ROUND(total_captaciones, 2) as total_captaciones,
    ROUND(total_colocaciones, 2) as total_colocaciones,
    ROUND(margen_bruto_total, 2) as margen_bruto_total,
    ROUND(ratio_rentabilidad_promedio, 4) as ratio_rentabilidad_promedio
FROM vw_analisis_geografico
WHERE periodo = (SELECT MAX(periodo) FROM dim_tiempo)
ORDER BY margen_bruto_total DESC;

-- 6. ¿Cómo evoluciona la exposición al riesgo por trimestre?
SELECT
    anio,
    trimestre,
    ROUND(SUM(exposicion_default), 2) as exposicion_total,
    ROUND(SUM(perdida_esperada), 2) as perdida_esperada_total,
    ROUND(SUM(saldo_medio_cartera_atrasada), 2) as cartera_atrasada_total,
    ROUND(AVG(porcentaje_mora), 2) as porcentaje_mora_promedio
FROM vw_cliente_360
GROUP BY anio, trimestre
ORDER BY anio, trimestre;

-- =====================================================
-- SECCIÓN 2: ANÁLISIS DE PRODUCTOS
-- =====================================================

-- 7. ¿Cuántos clientes tienen más de 3 productos activos?
SELECT
    COUNT(*) as cantidad_clientes,
    ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM vw_cliente_360 WHERE periodo = (SELECT MAX(periodo) FROM dim_tiempo)), 2) as porcentaje
FROM vw_cliente_360
WHERE periodo = (SELECT MAX(periodo) FROM dim_tiempo)
  AND cantidad_productos_activos > 3;

-- 8. ¿Cuál es el saldo promedio por tipo de producto?
SELECT
    codigo_producto,
    nombre_producto,
    tipo_producto,
    categoria_producto,
    total_clientes,
    ROUND(saldo_total, 2) as saldo_total,
    ROUND(saldo_promedio, 2) as saldo_promedio,
    ROUND(margen_bruto_total, 2) as margen_bruto_total
FROM vw_rentabilidad_producto
WHERE periodo = (SELECT MAX(periodo) FROM dim_tiempo)
  AND divisa_desc = 'Soles'
ORDER BY saldo_total DESC;

-- 9. ¿Qué productos tienen mayor adopción por segmento?
WITH productos_por_cliente AS (
    SELECT
        f.fk_dim_tiempo,
        s.segmento_comercial,
        CASE WHEN f.saldo_medio_vista > 0 THEN 'Cuenta Corriente' END as producto_1,
        CASE WHEN f.saldo_medio_ahorro > 0 THEN 'Cuenta Ahorro' END as producto_2,
        CASE WHEN f.saldo_medio_consumo > 0 THEN 'Préstamo Personal' END as producto_3,
        CASE WHEN f.saldo_medio_tarjetas > 0 THEN 'Tarjeta Crédito' END as producto_4,
        CASE WHEN f.saldo_medio_hipotecario > 0 THEN 'Hipotecario' END as producto_5
    FROM fact_rentabilidad_cliente f
    LEFT JOIN dim_segmento s ON f.fk_dim_segmento = s.sk_segmento
    WHERE f.fk_dim_tiempo = (SELECT sk_tiempo FROM dim_tiempo WHERE periodo = (SELECT MAX(periodo) FROM dim_tiempo))
)
SELECT
    segmento_comercial,
    'Cuenta Corriente' as producto,
    COUNT(producto_1) as cantidad_clientes
FROM productos_por_cliente
GROUP BY segmento_comercial
UNION ALL
SELECT segmento_comercial, 'Cuenta Ahorro', COUNT(producto_2) FROM productos_por_cliente GROUP BY segmento_comercial
UNION ALL
SELECT segmento_comercial, 'Préstamo Personal', COUNT(producto_3) FROM productos_por_cliente GROUP BY segmento_comercial
UNION ALL
SELECT segmento_comercial, 'Tarjeta Crédito', COUNT(producto_4) FROM productos_por_cliente GROUP BY segmento_comercial
UNION ALL
SELECT segmento_comercial, 'Hipotecario', COUNT(producto_5) FROM productos_por_cliente GROUP BY segmento_comercial
ORDER BY segmento_comercial, cantidad_clientes DESC;

-- 10. ¿Cuál es la tendencia de crecimiento de saldos en cuentas de ahorro?
SELECT
    periodo,
    nombre_mes,
    anio,
    ROUND(total_cuentas_ahorro, 2) as saldo_ahorro,
    ROUND(total_cuentas_ahorro - LAG(total_cuentas_ahorro) OVER (ORDER BY periodo), 2) as variacion_absoluta,
    ROUND(100.0 * (total_cuentas_ahorro - LAG(total_cuentas_ahorro) OVER (ORDER BY periodo)) /
          NULLIF(LAG(total_cuentas_ahorro) OVER (ORDER BY periodo), 0), 2) as variacion_porcentual
FROM vw_evolucion_saldos
ORDER BY periodo;

-- 11. ¿Qué porcentaje de clientes tiene productos digitales?
SELECT
    periodo,
    total_clientes,
    SUM(CASE WHEN tiene_wallet THEN 1 ELSE 0 END) as clientes_wallet,
    SUM(CASE WHEN tiene_netcash THEN 1 ELSE 0 END) as clientes_netcash,
    SUM(CASE WHEN tiene_tcambio THEN 1 ELSE 0 END) as clientes_tcambio,
    ROUND(100.0 * SUM(CASE WHEN tiene_wallet THEN 1 ELSE 0 END) / total_clientes, 2) as porcentaje_wallet,
    ROUND(100.0 * SUM(CASE WHEN tiene_netcash THEN 1 ELSE 0 END) / total_clientes, 2) as porcentaje_netcash,
    ROUND(100.0 * SUM(CASE WHEN tiene_tcambio THEN 1 ELSE 0 END) / total_clientes, 2) as porcentaje_tcambio
FROM vw_cliente_360
WHERE periodo = (SELECT MAX(periodo) FROM dim_tiempo)
GROUP BY periodo, total_clientes;

-- =====================================================
-- SECCIÓN 3: ANÁLISIS DE RIESGO
-- =====================================================

-- 12. ¿Cuál es el saldo de cartera atrasada por grupo de riesgo?
SELECT
    grupo_riesgo,
    descripcion_riesgo,
    nivel_riesgo,
    cantidad_clientes,
    ROUND(total_mora, 2) as cartera_atrasada,
    ROUND(total_colocaciones, 2) as total_colocaciones,
    ROUND(porcentaje_mora, 2) as porcentaje_mora
FROM vw_matriz_riesgo
WHERE periodo = (SELECT MAX(periodo) FROM dim_tiempo)
ORDER BY total_mora DESC;

-- 13. ¿Qué porcentaje de clientes en mora por región?
SELECT
    region,
    departamento,
    total_clientes,
    ROUND(total_mora, 2) as total_mora,
    ROUND(porcentaje_clientes_mora, 2) as porcentaje_clientes_mora
FROM vw_analisis_geografico
WHERE periodo = (SELECT MAX(periodo) FROM dim_tiempo)
ORDER BY porcentaje_clientes_mora DESC;

-- 14. ¿Cuál es la exposición al default por segmento comercial?
SELECT
    segmento_comercial,
    SUM(cantidad_clientes) as total_clientes,
    ROUND(SUM(exposicion_total), 2) as exposicion_default_total,
    ROUND(SUM(perdida_esperada_total), 2) as perdida_esperada_total,
    ROUND(AVG(promedio_colocaciones), 2) as promedio_colocaciones_cliente
FROM vw_matriz_riesgo
WHERE periodo = (SELECT MAX(periodo) FROM dim_tiempo)
GROUP BY segmento_comercial
ORDER BY exposicion_default_total DESC;

-- 15. ¿Cómo se distribuye el riesgo por rango de edad?
SELECT
    rango_edad,
    COUNT(*) as cantidad_clientes,
    SUM(CASE WHEN saldo_medio_cartera_atrasada > 0 THEN 1 ELSE 0 END) as clientes_con_mora,
    ROUND(100.0 * SUM(CASE WHEN saldo_medio_cartera_atrasada > 0 THEN 1 ELSE 0 END) / COUNT(*), 2) as porcentaje_mora,
    ROUND(AVG(saldo_medio_cartera_atrasada), 2) as promedio_cartera_atrasada,
    ROUND(AVG(exposicion_default), 2) as promedio_exposicion
FROM vw_cliente_360
WHERE periodo = (SELECT MAX(periodo) FROM dim_tiempo)
GROUP BY rango_edad
ORDER BY cantidad_clientes DESC;

-- =====================================================
-- SECCIÓN 4: ANÁLISIS DE CLIENTES
-- =====================================================

-- 16. ¿Cuál es el perfil demográfico de los clientes más rentables?
WITH top_rentables AS (
    SELECT *
    FROM vw_top_clientes_rentabilidad
    WHERE periodo = (SELECT MAX(periodo) FROM dim_tiempo)
      AND ranking_margen_bruto <= 100
)
SELECT
    rango_edad,
    genero_desc,
    COUNT(*) as cantidad_clientes,
    ROUND(AVG(margen_bruto), 2) as margen_bruto_promedio,
    ROUND(AVG(saldo_total_general), 2) as saldo_promedio,
    ROUND(AVG(cantidad_productos_activos + cantidad_productos_pasivos), 2) as promedio_productos
FROM top_rentables
GROUP BY rango_edad, genero_desc
ORDER BY cantidad_clientes DESC;

-- 17. ¿Qué segmentos de edad tienen mayor ingreso mensual?
SELECT
    rango_edad,
    COUNT(*) as cantidad_clientes,
    ROUND(AVG(ingreso_mensual), 2) as ingreso_promedio,
    ROUND(MIN(ingreso_mensual), 2) as ingreso_minimo,
    ROUND(MAX(ingreso_mensual), 2) as ingreso_maximo
FROM vw_cliente_360
WHERE periodo = (SELECT MAX(periodo) FROM dim_tiempo)
  AND ingreso_mensual > 0
GROUP BY rango_edad
ORDER BY ingreso_promedio DESC;

-- 18. ¿Cuál es la distribución geográfica de clientes?
SELECT
    region,
    departamento,
    total_clientes,
    ROUND(100.0 * total_clientes / SUM(total_clientes) OVER (), 2) as porcentaje_clientes,
    ROUND(total_captaciones + total_colocaciones, 2) as saldo_total
FROM vw_analisis_geografico
WHERE periodo = (SELECT MAX(periodo) FROM dim_tiempo)
ORDER BY total_clientes DESC;

-- 19. ¿Qué porcentaje de clientes tiene afiliación digital?
SELECT
    periodo,
    COUNT(*) as total_clientes,
    SUM(CASE WHEN es_cliente_digital THEN 1 ELSE 0 END) as clientes_digitales,
    ROUND(100.0 * SUM(CASE WHEN es_cliente_digital THEN 1 ELSE 0 END) / COUNT(*), 2) as porcentaje_digitalizacion,
    ROUND(AVG(CASE WHEN es_cliente_digital THEN margen_bruto ELSE 0 END), 2) as margen_promedio_digitales,
    ROUND(AVG(CASE WHEN NOT es_cliente_digital THEN margen_bruto ELSE 0 END), 2) as margen_promedio_no_digitales
FROM vw_cliente_360
WHERE periodo = (SELECT MAX(periodo) FROM dim_tiempo)
GROUP BY periodo;

-- =====================================================
-- SECCIÓN 5: ANÁLISIS DE TARJETAS DE CRÉDITO
-- =====================================================

-- 20. ¿Cuál es el tipo de transacción más frecuente?
SELECT
    t.nombre_mes,
    tt.nombre_transaccion,
    tt.categoria_transaccion,
    COUNT(*) as cantidad_transacciones,
    ROUND(SUM(f.importe_transaccion), 2) as importe_total,
    ROUND(AVG(f.importe_transaccion), 2) as importe_promedio
FROM fact_transacciones_tc f
INNER JOIN dim_tiempo t ON f.fk_dim_tiempo = t.sk_tiempo
INNER JOIN dim_tipo_transaccion tt ON f.fk_dim_tipo_transaccion = tt.sk_tipo_transaccion
WHERE t.periodo = (SELECT MAX(periodo) FROM dim_tiempo)
GROUP BY t.nombre_mes, tt.nombre_transaccion, tt.categoria_transaccion
ORDER BY cantidad_transacciones DESC;

-- 21. ¿Cuál es el importe promedio de compras por segmento?
SELECT
    segmento_comercial,
    COUNT(DISTINCT codigo_cliente) as total_clientes,
    ROUND(AVG(total_compras), 2) as promedio_compras,
    ROUND(AVG(cant_compras), 1) as promedio_cantidad_compras
FROM vw_comportamiento_tc
WHERE periodo = (SELECT MAX(periodo) FROM dim_tiempo)
GROUP BY segmento_comercial
ORDER BY promedio_compras DESC;

-- 22. ¿Qué clientes tienen mayor consumo en cajeros automáticos?
SELECT
    c.codigo_cliente,
    c.genero_desc,
    c.rango_edad,
    s.segmento_comercial,
    COUNT(*) as cantidad_disposiciones,
    ROUND(SUM(f.importe_transaccion), 2) as total_disposiciones
FROM fact_transacciones_tc f
INNER JOIN dim_tiempo t ON f.fk_dim_tiempo = t.sk_tiempo
INNER JOIN dim_cliente c ON f.fk_dim_cliente = c.sk_cliente
INNER JOIN dim_tipo_transaccion tt ON f.fk_dim_tipo_transaccion = tt.sk_tipo_transaccion
LEFT JOIN fact_rentabilidad_cliente frc ON f.fk_dim_tiempo = frc.fk_dim_tiempo AND f.fk_dim_cliente = frc.fk_dim_cliente
LEFT JOIN dim_segmento s ON frc.fk_dim_segmento = s.sk_segmento
WHERE t.periodo = (SELECT MAX(periodo) FROM dim_tiempo)
  AND tt.codigo_transaccion IN ('01', '02')
GROUP BY c.codigo_cliente, c.genero_desc, c.rango_edad, s.segmento_comercial
ORDER BY total_disposiciones DESC
LIMIT 50;

-- 23. ¿Cuál es la evolución de pagos a cuenta por mes?
SELECT
    t.periodo,
    t.nombre_mes,
    COUNT(*) as cantidad_pagos,
    ROUND(SUM(f.importe_transaccion), 2) as total_pagos,
    ROUND(AVG(f.importe_transaccion), 2) as promedio_pago
FROM fact_transacciones_tc f
INNER JOIN dim_tiempo t ON f.fk_dim_tiempo = t.sk_tiempo
INNER JOIN dim_tipo_transaccion tt ON f.fk_dim_tipo_transaccion = tt.sk_tipo_transaccion
WHERE tt.codigo_transaccion = '27'
GROUP BY t.periodo, t.nombre_mes
ORDER BY t.periodo;

-- =====================================================
-- SECCIÓN 6: ANÁLISIS DEL SISTEMA FINANCIERO (RCC)
-- =====================================================

-- 24. ¿Cuántos clientes tienen créditos en otras entidades?
SELECT
    COUNT(DISTINCT codigo_cliente) as clientes_con_creditos_externos,
    ROUND(100.0 * COUNT(DISTINCT codigo_cliente) /
          (SELECT COUNT(DISTINCT codigo_cliente) FROM vw_cliente_360
           WHERE periodo = (SELECT MAX(periodo) FROM dim_tiempo)), 2) as porcentaje
FROM vw_creditos_sistema
WHERE periodo = (SELECT MAX(periodo) FROM dim_tiempo)
  AND cantidad_creditos_otras_entidades > 0;

-- 25. ¿Cuál es el saldo total de deuda del sistema financiero por cliente? (Top 20)
SELECT
    codigo_cliente,
    segmento_comercial,
    grupo_riesgo,
    cantidad_creditos_total,
    cantidad_creditos_bza,
    cantidad_creditos_otras_entidades,
    ROUND(saldo_total_sistema, 2) as saldo_total_sistema,
    ROUND(saldo_bza, 2) as saldo_bza,
    ROUND(saldo_otras_entidades, 2) as saldo_otras_entidades,
    ROUND(porcentaje_concentracion_bza, 2) as porcentaje_concentracion_bza
FROM vw_creditos_sistema
WHERE periodo = (SELECT MAX(periodo) FROM dim_tiempo)
ORDER BY saldo_total_sistema DESC
LIMIT 20;

-- 26. ¿Qué porcentaje de clientes con mora en otras entidades?
SELECT
    COUNT(DISTINCT CASE WHEN cantidad_creditos_mora > 0 THEN codigo_cliente END) as clientes_con_mora,
    COUNT(DISTINCT codigo_cliente) as total_clientes,
    ROUND(100.0 * COUNT(DISTINCT CASE WHEN cantidad_creditos_mora > 0 THEN codigo_cliente END) /
          COUNT(DISTINCT codigo_cliente), 2) as porcentaje_mora,
    ROUND(AVG(max_dias_atraso), 1) as promedio_max_dias_atraso
FROM vw_creditos_sistema
WHERE periodo = (SELECT MAX(periodo) FROM dim_tiempo);

-- 27. ¿Cuál es la distribución de productos en el sistema financiero?
SELECT
    p.nombre_producto,
    p.categoria_producto,
    COUNT(*) as cantidad_creditos,
    COUNT(DISTINCT f.fk_dim_cliente) as cantidad_clientes,
    ROUND(SUM(f.saldo), 2) as saldo_total,
    ROUND(AVG(f.saldo), 2) as saldo_promedio
FROM fact_creditos_sistema f
INNER JOIN dim_tiempo t ON f.fk_dim_tiempo = t.sk_tiempo
LEFT JOIN dim_producto p ON f.fk_dim_producto = p.sk_producto
WHERE t.periodo = (SELECT MAX(periodo) FROM dim_tiempo)
GROUP BY p.nombre_producto, p.categoria_producto
ORDER BY saldo_total DESC;

-- =====================================================
-- SECCIÓN 7: DASHBOARDS Y KPIs EJECUTIVOS
-- =====================================================

-- 28. Dashboard Ejecutivo - Periodo Actual
SELECT * FROM vw_resumen_ejecutivo
WHERE periodo = (SELECT MAX(periodo) FROM dim_tiempo);

-- 29. Comparación Mensual de KPIs
SELECT
    periodo,
    nombre_mes,
    margen_bruto_total,
    margen_bruto_total - LAG(margen_bruto_total) OVER (ORDER BY periodo) as variacion_margen_bruto,
    total_captaciones,
    total_captaciones - LAG(total_captaciones) OVER (ORDER BY periodo) as variacion_captaciones,
    total_colocaciones,
    total_colocaciones - LAG(total_colocaciones) OVER (ORDER BY periodo) as variacion_colocaciones,
    porcentaje_mora_cartera,
    porcentaje_digitalizacion
FROM vw_resumen_ejecutivo
ORDER BY periodo;

-- 30. Análisis de Cross-Selling (Productos Complementarios)
SELECT
    cantidad_productos_activos + cantidad_productos_pasivos as total_productos,
    COUNT(*) as cantidad_clientes,
    ROUND(AVG(margen_bruto), 2) as margen_bruto_promedio,
    ROUND(AVG(ratio_rentabilidad), 4) as ratio_rentabilidad_promedio,
    ROUND(AVG(saldo_total_general), 2) as saldo_promedio
FROM vw_cliente_360
WHERE periodo = (SELECT MAX(periodo) FROM dim_tiempo)
GROUP BY total_productos
ORDER BY total_productos;