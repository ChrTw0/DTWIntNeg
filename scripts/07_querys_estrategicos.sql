-- =======================================================================================
-- SCRIPT DE CONSULTAS ESTRATÉGICAS AVANZADAS PARA EL DIRECTORIO
-- =======================================================================================
-- FECHA: 31 de octubre de 2025
-- PROPÓSITO: Este script contiene consultas diseñadas para responder preguntas de alto
--            nivel directivo. Va más allá del reporte operativo y se enfoca en detectar
--            oportunidades de crecimiento, amenazas de riesgo y medir la eficiencia de
--            la estrategia del banco.
-- =======================================================================================


-- =======================================================================================
-- PREGUNTA 1: ANÁLISIS DE COHORTES (CALIDAD DE ADQUISICIÓN DE CLIENTES)
-- =======================================================================================
-- OBJETIVO:
-- Determinar si la "calidad" de los clientes que adquirimos cada año está mejorando.
--
-- PROBLEMA A RESOLVER:
-- A menudo, el banco invierte mucho en campañas de marketing para captar nuevos clientes,
-- pero no mide si estos nuevos clientes son más rentables o se vinculan más rápido
-- que los adquiridos en años anteriores.
--
-- CÓMO SE RESUELVE:
-- Esta consulta agrupa a los clientes por su año de captación (cohorte). Luego, sigue
-- el comportamiento de cada cohorte a lo largo del tiempo (ej. durante 2020) para
-- comparar su rentabilidad y vinculación promedio mes a mes.
--
-- INSIGHT PARA EL DIRECTORIO:
-- Si la cohorte de clientes captada en 2020 muestra un margen bruto promedio más alto
-- en sus primeros meses que la cohorte de 2019, significa que nuestras estrategias de
-- captación y onboarding son más efectivas. Si no, debemos revisarlas.
-- ---------------------------------------------------------------------------------------

WITH cohortes AS (
    SELECT
        sk_cliente,
        EXTRACT(YEAR FROM fecha_primera_carga) as anio_captacion
    FROM bza_intelligence.dim_cliente
)
SELECT
    c.anio_captacion,
    t.periodo,
    COUNT(DISTINCT f.fk_dim_cliente) as clientes_activos_de_la_cohorte,
    ROUND(AVG(f.margen_bruto), 2) as margen_bruto_promedio_cohorte,
    ROUND(AVG(f.cantidad_productos_activos + f.cantidad_productos_pasivos), 2) as productos_promedio_cohorte
FROM bza_intelligence.fact_rentabilidad_cliente f
JOIN cohortes c ON f.fk_dim_cliente = c.sk_cliente
JOIN bza_intelligence.dim_tiempo t ON f.fk_dim_tiempo = t.sk_tiempo
WHERE t.anio = 2020
GROUP BY c.anio_captacion, t.periodo
ORDER BY c.anio_captacion, t.periodo;


-- =======================================================================================
-- PREGUNTA 2: RETENCIÓN DE CLIENTES DE ALTO VALOR (FUGA DE RENTABILIDAD)
-- =======================================================================================
-- OBJETIVO:
-- Medir la capacidad del banco para retener a su activo más importante: los clientes más rentables.
--
-- PROBLEMA A RESOLVER:
-- Perder un cliente promedio es un problema, pero perder un cliente del top 20% de
-- rentabilidad es una catástrofe. El directorio necesita saber si estamos protegiendo
-- nuestra principal fuente de ingresos o si se está fugando silenciosamente.
--
-- CÓMO SE RESUELVE:
-- La consulta identifica el quintil superior (top 20%) de clientes por margen bruto en el
-- primer semestre y luego verifica cuántos de esos clientes siguen activos en el segundo semestre.
--
-- INSIGHT PARA EL DIRECTORIO:
-- Una tasa de retención baja (ej. < 95%) en este segmento es una ALERTA CRÍTICA.
-- Señala problemas en el servicio a clientes premium o una ofensiva de la competencia,
-- y requiere una intervención inmediata del área comercial y de fidelización.
-- ---------------------------------------------------------------------------------------

WITH top_clientes_s1 AS (
    SELECT fk_dim_cliente
    FROM bza_intelligence.fact_rentabilidad_cliente f
    JOIN bza_intelligence.dim_tiempo t ON f.fk_dim_tiempo = t.sk_tiempo
    WHERE t.semestre = 1 AND t.anio = 2020
    ORDER BY margen_bruto DESC
    LIMIT (SELECT COUNT(DISTINCT fk_dim_cliente)/5 FROM bza_intelligence.fact_rentabilidad_cliente)
),
clientes_activos_s2 AS (
    SELECT DISTINCT fk_dim_cliente
    FROM bza_intelligence.fact_rentabilidad_cliente f
    JOIN bza_intelligence.dim_tiempo t ON f.fk_dim_tiempo = t.sk_tiempo
    WHERE t.semestre = 2 AND t.anio = 2020
)
SELECT
    COUNT(t1.fk_dim_cliente) as total_clientes_top_s1,
    COUNT(t2.fk_dim_cliente) as de_los_cuales_siguen_activos_s2,
    ROUND(100.0 * COUNT(t2.fk_dim_cliente) / COUNT(t1.fk_dim_cliente), 2) as tasa_retencion_clientes_valor
FROM top_clientes_s1 t1
LEFT JOIN clientes_activos_s2 t2 ON t1.fk_dim_cliente = t2.fk_dim_cliente;


-- =======================================================================================
-- PREGUNTA 3: EFICIENCIA DE LA ESTRATEGIA DIGITAL (ROI POR SEGMENTO)
-- =======================================================================================
-- OBJETIVO:
-- Evaluar si la inversión en transformación digital está generando un retorno medible
-- y en qué segmentos de clientes es más efectiva.
--
-- PROBLEMA A RESOLVER:
-- El banco invierte millones en su app, web y canales digitales, pero el directorio
-- necesita saber si esto se traduce en mayor rentabilidad. ¿Es una estrategia rentable
-- para todos o solo para ciertos nichos (ej. jóvenes)?
--
-- CÓMO SE RESUELVE:
-- Se segmenta la base de clientes no solo por su segmento comercial y edad, sino también
-- por si son digitales o no. Luego se compara la rentabilidad promedio de cada grupo.
--
-- INSIGHT PARA EL DIRECTORIO:
-- Permite tomar decisiones de inversión informadas. Si descubrimos que los clientes
-- digitales del segmento "Premium" son un 50% más rentables que los no digitales, pero
-- en el segmento "Básico" la diferencia es mínima, podemos enfocar el presupuesto de
-- marketing digital en el segmento con mayor retorno.
-- ---------------------------------------------------------------------------------------

SELECT
    s.segmento_comercial,
    c.rango_edad,
    c.es_cliente_digital,
    COUNT(*) as cantidad_clientes,
    ROUND(AVG(f.ratio_rentabilidad), 4) as ratio_rentabilidad_promedio,
    ROUND(AVG(f.margen_bruto), 2) as margen_bruto_promedio
FROM bza_intelligence.fact_rentabilidad_cliente f
JOIN bza_intelligence.dim_cliente c ON f.fk_dim_cliente = c.sk_cliente
JOIN bza_intelligence.dim_segmento s ON f.fk_dim_segmento = s.sk_segmento
WHERE f.fk_dim_tiempo = (SELECT MAX(sk_tiempo) FROM bza_intelligence.dim_tiempo)
GROUP BY s.segmento_comercial, c.rango_edad, c.es_cliente_digital
ORDER BY s.segmento_comercial, c.rango_edad, c.es_cliente_digital;


-- =======================================================================================
-- PREGUNTA 4: ANÁLISIS DE CANIBALIZACIÓN DE PRODUCTOS
-- =======================================================================================
-- OBJETIVO:
-- Detectar si nuestros productos compiten entre sí en lugar de complementarse.
--
-- PROBLEMA A RESOLVER:
-- El lanzamiento de una campaña agresiva de tarjetas de crédito podría aumentar los
-- saldos de ese producto, pero ¿a costa de reducir la demanda de préstamos de consumo?
-- Si hay canibalización, el crecimiento de un producto es una ilusión, ya que solo
-- estamos moviendo la deuda del cliente de un bolsillo a otro sin aumentar el negocio total.
--
-- CÓMO SE RESUELVE:
-- Se calcula la correlación estadística entre los saldos de los dos productos. Una
-- correlación fuertemente negativa indica posible canibalización.
--
-- INSIGHT PARA EL DIRECTORIO:
-- Un resultado de correlación cercano a -1 (ej. -0.8) es una señal de alerta de que
-- la estrategia de producto y precios debe ser revisada para que los productos se
-- complementen. Un valor cercano a 0 o positivo sugiere que conviven saludablemente.
-- ---------------------------------------------------------------------------------------

SELECT
    CORR(saldo_medio_tarjetas, saldo_medio_consumo) as correlacion_saldos_tc_vs_consumo
FROM bza_intelligence.fact_rentabilidad_cliente
WHERE saldo_medio_tarjetas > 0 AND saldo_medio_consumo > 0;


-- =======================================================================================
-- PREGUNTA 5: DETECCIÓN DE "RIESGO SILENCIOSO"
-- =======================================================================================
-- OBJETIVO:
-- Identificar proactivamente a los clientes que representan un alto riesgo futuro,
-- aunque actualmente estén cumpliendo con sus pagos.
--
-- PROBLEMA A RESOLVER:
-- El mayor riesgo no siempre es el cliente que ya está en mora, sino el que parece
-- saludable pero está sobreendeudado con todo el sistema financiero. Son una "bomba
-- de tiempo" que puede explotar ante cualquier crisis económica.
--
-- CÓMO SE RESUELVE:
-- Se busca a clientes calificados como 'NORMAL' en nuestro banco, pero cuyo ratio de
-- deuda total (BZA + otros bancos) sobre su ingreso mensual es peligrosamente alto.
--
-- INSIGHT PARA EL DIRECTORIO:
-- Esta consulta genera una lista priorizada para el departamento de Riesgos. A estos
-- clientes se les puede restringir proactivamente el aumento de líneas de crédito o
-- incluso contactarlos para ofrecerles una consolidación de deuda que nos dé mayor
-- control, antes de que entren en default.
-- ---------------------------------------------------------------------------------------

SELECT
    c.codigo_cliente,
    r.grupo_riesgo,
    c.ingreso_mensual,
    cs.saldo_bza,
    cs.saldo_otras_entidades,
    cs.saldo_total_sistema,
    ROUND( (cs.saldo_total_sistema / NULLIF(c.ingreso_mensual, 0))::numeric , 2) as ratio_deuda_ingreso
FROM bza_intelligence.vw_creditos_sistema cs
JOIN bza_intelligence.dim_cliente c ON cs.codigo_cliente = c.codigo_cliente
JOIN bza_intelligence.vw_cliente_360 r ON cs.codigo_cliente = r.codigo_cliente AND cs.periodo = r.periodo
WHERE cs.periodo = (SELECT MAX(periodo) FROM bza_intelligence.dim_tiempo)
  AND r.grupo_riesgo = 'NOR' -- Están al día con nosotros
  AND c.ingreso_mensual > 0
  AND (cs.saldo_total_sistema / NULLIF(c.ingreso_mensual, 0)) > 7 -- Ratio Deuda/Ingreso peligroso (ej. > 7 veces el sueldo)
ORDER BY ratio_deuda_ingreso DESC
LIMIT 100;


-- =======================================================================================
-- PREGUNTA 6: OPORTUNIDADES DE "COMPRA DE DEUDA" (CRECIMIENTO SEGURO)
-- =======================================================================================
-- OBJETIVO:
-- Identificar las oportunidades de crecimiento de cartera de menor riesgo y mayor
-- probabilidad de éxito.
--
-- PROBLEMA A RESOLVER:
-- ¿Cómo podemos crecer nuestra cartera de créditos de manera rápida y segura? En lugar
-- de buscar clientes nuevos (con riesgo desconocido), podemos crecer con nuestros
-- mejores clientes actuales que tienen deuda con la competencia.
--
-- CÓMO SE RESUELVE:
-- Se genera una lista de nuestros clientes más rentables y con excelente comportamiento
-- de pago (`grupo_riesgo` = 'NORMAL') que, sin embargo, mantienen saldos de deuda
-- significativos en otros bancos.
--
-- INSIGHT PARA EL DIRECTORIO:
-- Esta no es una simple consulta, es una lista de leads de altísima calidad para una
-- campaña de "compra de deuda". El área comercial puede contactar a estos clientes
-- con una oferta preferencial para transferir su deuda a nuestro banco, aumentando
-- así nuestra cartera con clientes de probado bajo riesgo.
-- ---------------------------------------------------------------------------------------

SELECT
    c.codigo_cliente,
    ROUND(r.margen_bruto, 2) as margen_bruto_cliente,
    ROUND(cs.saldo_otras_entidades, 2) as deuda_con_competencia
FROM bza_intelligence.vw_creditos_sistema cs
JOIN bza_intelligence.vw_cliente_360 r ON cs.codigo_cliente = r.codigo_cliente AND cs.periodo = r.periodo
JOIN bza_intelligence.dim_cliente c ON cs.codigo_cliente = c.codigo_cliente
WHERE cs.periodo = (SELECT MAX(periodo) FROM bza_intelligence.dim_tiempo)
  AND r.grupo_riesgo = 'NOR'
  AND r.margen_bruto > (SELECT AVG(margen_bruto) FROM bza_intelligence.vw_cliente_360 WHERE periodo = (SELECT MAX(periodo) FROM bza_intelligence.dim_tiempo))
  AND cs.saldo_otras_entidades > 20000 -- Umbral de deuda significativa (ej. > S/ 20,000)
ORDER BY cs.saldo_otras_entidades DESC
LIMIT 100;