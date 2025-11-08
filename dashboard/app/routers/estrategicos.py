"""
Router para queries estratégicos avanzados (archivo 07)
"""
from fastapi import APIRouter, HTTPException
from typing import List, Dict, Any
from app.database import db

router = APIRouter(prefix="/api/estrategicos", tags=["Análisis Estratégicos"])

# =====================================================
# QUERY 1: ANÁLISIS DE COHORTES
# =====================================================

@router.get("/cohortes", summary="Análisis de Cohortes - Calidad de Adquisición")
async def get_analisis_cohortes(anio: int = 2020) -> List[Dict[str, Any]]:
    """
    Análisis de cohortes para evaluar la calidad de adquisición de clientes.

    Mide cómo evoluciona la rentabilidad de clientes según su año de captación.

    Parámetros:
    - anio: Año a analizar (default: 2020)

    Insight de negocio:
    Si la cohorte de 2020 tiene mayor margen bruto promedio en sus primeros meses
    que la cohorte de 2019, significa que las estrategias de captación mejoraron.
    """
    query = f"""
    WITH cohortes AS (
        SELECT
            sk_cliente,
            EXTRACT(YEAR FROM fecha_primera_carga) as anio_captacion
        FROM dim_cliente
    )
    SELECT
        c.anio_captacion,
        t.periodo,
        COUNT(DISTINCT f.fk_dim_cliente) as clientes_activos_de_la_cohorte,
        ROUND(AVG(f.margen_bruto), 2) as margen_bruto_promedio_cohorte,
        ROUND(AVG(f.cantidad_productos_activos + f.cantidad_productos_pasivos), 2) as productos_promedio_cohorte
    FROM fact_rentabilidad_cliente f
    JOIN cohortes c ON f.fk_dim_cliente = c.sk_cliente
    JOIN dim_tiempo t ON f.fk_dim_tiempo = t.sk_tiempo
    WHERE t.anio = {anio}
    GROUP BY c.anio_captacion, t.periodo
    ORDER BY c.anio_captacion, t.periodo
    """

    results = await db.fetch_all(query)

    if not results:
        raise HTTPException(status_code=404, detail=f"No se encontraron datos de cohortes para el año {anio}")

    return results


# =====================================================
# QUERY 2: RETENCIÓN DE CLIENTES DE ALTO VALOR
# =====================================================

@router.get("/retencion-alto-valor", summary="Retención de Clientes Top 20%")
async def get_retencion_alto_valor(anio: int = 2020) -> Dict[str, Any]:
    """
    Mide la tasa de retención de clientes del quintil superior (top 20%) por rentabilidad.

    Compara cuántos clientes top del S1 siguen activos en el S2.

    Parámetros:
    - anio: Año a analizar (default: 2020)

    ALERTA CRÍTICA si tasa < 95%:
    Indica problemas en servicio premium o competencia agresiva.
    """
    query = f"""
    WITH top_clientes_s1 AS (
        SELECT fk_dim_cliente
        FROM fact_rentabilidad_cliente f
        JOIN dim_tiempo t ON f.fk_dim_tiempo = t.sk_tiempo
        WHERE t.semestre = 1 AND t.anio = {anio}
        ORDER BY margen_bruto DESC
        LIMIT (SELECT COUNT(DISTINCT fk_dim_cliente)/5 FROM fact_rentabilidad_cliente)::INTEGER
    ),
    clientes_activos_s2 AS (
        SELECT DISTINCT fk_dim_cliente
        FROM fact_rentabilidad_cliente f
        JOIN dim_tiempo t ON f.fk_dim_tiempo = t.sk_tiempo
        WHERE t.semestre = 2 AND t.anio = {anio}
    )
    SELECT
        COUNT(t1.fk_dim_cliente) as total_clientes_top_s1,
        COUNT(t2.fk_dim_cliente) as de_los_cuales_siguen_activos_s2,
        ROUND(100.0 * COUNT(t2.fk_dim_cliente) / COUNT(t1.fk_dim_cliente), 2) as tasa_retencion_clientes_valor,
        CASE
            WHEN ROUND(100.0 * COUNT(t2.fk_dim_cliente) / COUNT(t1.fk_dim_cliente), 2) < 95 THEN 'CRITICO'
            WHEN ROUND(100.0 * COUNT(t2.fk_dim_cliente) / COUNT(t1.fk_dim_cliente), 2) < 98 THEN 'NORMAL'
            ELSE 'EXCELENTE'
        END as estado_retencion
    FROM top_clientes_s1 t1
    LEFT JOIN clientes_activos_s2 t2 ON t1.fk_dim_cliente = t2.fk_dim_cliente
    """

    result = await db.fetch_one(query)

    if not result:
        raise HTTPException(status_code=404, detail=f"No se encontraron datos de retención para el año {anio}")

    return result


# =====================================================
# QUERY 3: EFICIENCIA ESTRATEGIA DIGITAL (ROI)
# =====================================================

@router.get("/eficiencia-digital", summary="ROI de Estrategia Digital por Segmento")
async def get_eficiencia_digital() -> List[Dict[str, Any]]:
    """
    Evalúa si la inversión en transformación digital genera retorno medible.

    Compara rentabilidad de clientes digitales vs no digitales por segmento y edad.

    Insight de negocio:
    Identifica en qué segmentos la estrategia digital es más efectiva para
    enfocar presupuesto de marketing digital.
    """
    query = """
    SELECT
        s.segmento_comercial,
        c.rango_edad,
        c.es_cliente_digital,
        COUNT(*) as cantidad_clientes,
        ROUND(AVG(f.ratio_rentabilidad), 4) as ratio_rentabilidad_promedio,
        ROUND(AVG(f.margen_bruto), 2) as margen_bruto_promedio,
        ROUND(AVG(f.cantidad_servicios_digitales), 1) as promedio_servicios_digitales
    FROM fact_rentabilidad_cliente f
    JOIN dim_cliente c ON f.fk_dim_cliente = c.sk_cliente
    JOIN dim_segmento s ON f.fk_dim_segmento = s.sk_segmento
    WHERE f.fk_dim_tiempo = (SELECT MAX(sk_tiempo) FROM dim_tiempo)
    GROUP BY s.segmento_comercial, c.rango_edad, c.es_cliente_digital
    ORDER BY s.segmento_comercial, c.rango_edad, c.es_cliente_digital DESC
    """

    results = await db.fetch_all(query)

    if not results:
        raise HTTPException(status_code=404, detail="No se encontraron datos de eficiencia digital")

    return results


# =====================================================
# QUERY 4: CANIBALIZACIÓN DE PRODUCTOS
# =====================================================

@router.get("/canibalizacion-productos", summary="Análisis de Canibalización entre Productos")
async def get_canibalizacion_productos() -> Dict[str, Any]:
    """
    Detecta si productos del banco compiten entre sí en lugar de complementarse.

    Calcula correlación entre saldos de tarjetas de crédito y préstamos de consumo.

    Insight de negocio:
    - Correlación cercana a -1 (ej: -0.8): ALERTA - Hay canibalización
    - Correlación cercana a 0 o positiva: Conviven saludablemente
    """
    query = """
    SELECT
        ROUND(CORR(saldo_medio_tarjetas, saldo_medio_consumo)::NUMERIC, 4) as correlacion_tc_vs_consumo,
        ROUND(CORR(saldo_medio_tarjetas, saldo_medio_hipotecario)::NUMERIC, 4) as correlacion_tc_vs_hipotecario,
        ROUND(CORR(saldo_medio_consumo, saldo_medio_hipotecario)::NUMERIC, 4) as correlacion_consumo_vs_hipotecario,
        ROUND(CORR(saldo_medio_ahorro, saldo_medio_plazo)::NUMERIC, 4) as correlacion_ahorro_vs_plazo,
        COUNT(*) as total_clientes_analizados,
        CASE
            WHEN ABS(CORR(saldo_medio_tarjetas, saldo_medio_consumo)) > 0.7 THEN 'ALERTA_CANIBALIZACION'
            WHEN ABS(CORR(saldo_medio_tarjetas, saldo_medio_consumo)) > 0.4 THEN 'REVISAR'
            ELSE 'SALUDABLE'
        END as diagnostico
    FROM fact_rentabilidad_cliente
    WHERE saldo_medio_tarjetas > 0 AND saldo_medio_consumo > 0
    """

    result = await db.fetch_one(query)

    if not result:
        raise HTTPException(status_code=404, detail="No se encontraron datos para análisis de canibalización")

    return result


# =====================================================
# QUERY 5: DETECCIÓN DE RIESGO SILENCIOSO
# =====================================================

@router.get("/riesgo-silencioso", summary="Detección de Clientes con Riesgo Oculto")
async def get_riesgo_silencioso(limit: int = 100) -> List[Dict[str, Any]]:
    """
    Identifica clientes con alto riesgo futuro aunque actualmente cumplan con pagos.

    Busca clientes con grupo_riesgo = NORMAL pero con ratio deuda/ingreso peligroso (>7x).

    Insight de negocio:
    Estos clientes son "bombas de tiempo" que pueden explotar ante crisis económica.
    Se recomienda restringir líneas de crédito proactivamente.

    Parámetros:
    - limit: Cantidad de clientes a retornar (default: 100)
    """
    if limit > 500:
        limit = 500

    query = f"""
    SELECT
        c.codigo_cliente,
        r.grupo_riesgo,
        c.ingreso_mensual,
        cs.saldo_bza,
        cs.saldo_otras_entidades,
        cs.saldo_total_sistema,
        ROUND((cs.saldo_total_sistema / NULLIF(c.ingreso_mensual, 0))::NUMERIC, 2) as ratio_deuda_ingreso,
        CASE
            WHEN (cs.saldo_total_sistema / NULLIF(c.ingreso_mensual, 0)) > 10 THEN 'CRITICO'
            WHEN (cs.saldo_total_sistema / NULLIF(c.ingreso_mensual, 0)) > 7 THEN 'ALTO'
            ELSE 'MODERADO'
        END as nivel_alerta
    FROM vw_creditos_sistema cs
    JOIN dim_cliente c ON cs.codigo_cliente = c.codigo_cliente
    JOIN vw_cliente_360 r ON cs.codigo_cliente = r.codigo_cliente AND cs.periodo = r.periodo
    WHERE cs.periodo = (SELECT MAX(periodo) FROM dim_tiempo)
      AND r.grupo_riesgo = 'NOR'
      AND c.ingreso_mensual > 0
      AND (cs.saldo_total_sistema / NULLIF(c.ingreso_mensual, 0)) > 7
    ORDER BY ratio_deuda_ingreso DESC
    LIMIT {limit}
    """

    results = await db.fetch_all(query)

    if not results:
        return []  # Retornar lista vacía si no hay clientes en riesgo silencioso

    return results


# =====================================================
# QUERY 6: OPORTUNIDADES DE COMPRA DE DEUDA
# =====================================================

@router.get("/oportunidades-compra-deuda", summary="Oportunidades de Compra de Deuda")
async def get_oportunidades_compra_deuda(umbral_deuda: float = 20000, limit: int = 100) -> List[Dict[str, Any]]:
    """
    Identifica oportunidades de crecimiento seguro comprando deuda de competencia.

    Lista clientes rentables con excelente comportamiento (riesgo NORMAL)
    que mantienen deuda significativa en otros bancos.

    Parámetros:
    - umbral_deuda: Saldo mínimo en otras entidades (default: 20000)
    - limit: Cantidad de oportunidades a retornar (default: 100)

    Insight de negocio:
    Esta es una lista de leads de alta calidad para campañas de consolidación de deuda.
    El área comercial puede ofrecer tasas preferenciales para transferir su deuda al banco.
    """
    if limit > 200:
        limit = 200

    query = f"""
    SELECT
        c.codigo_cliente,
        r.segmento_comercial,
        r.edad,
        r.rango_edad,
        r.departamento,
        ROUND(r.margen_bruto, 2) as margen_bruto_cliente,
        ROUND(cs.saldo_bza, 2) as deuda_actual_bza,
        ROUND(cs.saldo_otras_entidades, 2) as deuda_con_competencia,
        ROUND(cs.saldo_total_sistema, 2) as deuda_total_sistema,
        ROUND((cs.saldo_otras_entidades / NULLIF(cs.saldo_total_sistema, 0)) * 100, 2) as porcentaje_deuda_externa,
        cs.cantidad_creditos_otras_entidades,
        ROUND(cs.saldo_otras_entidades / NULLIF(cs.cantidad_creditos_otras_entidades, 0), 2) as promedio_por_credito_externo,
        r.ratio_rentabilidad,
        r.cantidad_productos_activos + r.cantidad_productos_pasivos as total_productos_bza
    FROM vw_creditos_sistema cs
    JOIN vw_cliente_360 r ON cs.codigo_cliente = r.codigo_cliente AND cs.periodo = r.periodo
    JOIN dim_cliente c ON cs.codigo_cliente = c.codigo_cliente
    WHERE cs.periodo = (SELECT MAX(periodo) FROM dim_tiempo)
      AND r.grupo_riesgo = 'NOR'
      AND r.margen_bruto > (SELECT AVG(margen_bruto) FROM vw_cliente_360 WHERE periodo = (SELECT MAX(periodo) FROM dim_tiempo))
      AND cs.saldo_otras_entidades > {umbral_deuda}
    ORDER BY cs.saldo_otras_entidades DESC
    LIMIT {limit}
    """

    results = await db.fetch_all(query)

    if not results:
        raise HTTPException(status_code=404, detail="No se encontraron oportunidades de compra de deuda")

    return results


# =====================================================
# RESUMEN DE ANÁLISIS ESTRATÉGICOS
# =====================================================

@router.get("/resumen", summary="Resumen de Indicadores Estratégicos")
async def get_resumen_estrategico() -> Dict[str, Any]:
    """
    Resumen ejecutivo de todos los análisis estratégicos en un solo endpoint.

    Retorna métricas clave de cada análisis para un dashboard de alto nivel.
    """
    # Retención
    retencion = await db.fetch_one("""
        WITH top_clientes_s1 AS (
            SELECT fk_dim_cliente
            FROM fact_rentabilidad_cliente f
            JOIN dim_tiempo t ON f.fk_dim_tiempo = t.sk_tiempo
            WHERE t.semestre = 1 AND t.anio = 2020
            ORDER BY margen_bruto DESC
            LIMIT (SELECT COUNT(DISTINCT fk_dim_cliente)/5 FROM fact_rentabilidad_cliente)::INTEGER
        ),
        clientes_activos_s2 AS (
            SELECT DISTINCT fk_dim_cliente
            FROM fact_rentabilidad_cliente f
            JOIN dim_tiempo t ON f.fk_dim_tiempo = t.sk_tiempo
            WHERE t.semestre = 2 AND t.anio = 2020
        )
        SELECT ROUND(100.0 * COUNT(t2.fk_dim_cliente) / COUNT(t1.fk_dim_cliente), 2) as tasa_retencion
        FROM top_clientes_s1 t1
        LEFT JOIN clientes_activos_s2 t2 ON t1.fk_dim_cliente = t2.fk_dim_cliente
    """)

    # Canibalización
    canibalizacion = await db.fetch_one("""
        SELECT ROUND(CORR(saldo_medio_tarjetas, saldo_medio_consumo)::NUMERIC, 4) as correlacion_productos
        FROM fact_rentabilidad_cliente
        WHERE saldo_medio_tarjetas > 0 AND saldo_medio_consumo > 0
    """)

    # Riesgo Silencioso
    riesgo_silencioso = await db.fetch_one("""
        SELECT COUNT(*) as clientes_riesgo_silencioso
        FROM vw_creditos_sistema cs
        JOIN dim_cliente c ON cs.codigo_cliente = c.codigo_cliente
        JOIN vw_cliente_360 r ON cs.codigo_cliente = r.codigo_cliente AND cs.periodo = r.periodo
        WHERE cs.periodo = (SELECT MAX(periodo) FROM dim_tiempo)
          AND r.grupo_riesgo = 'NOR'
          AND c.ingreso_mensual > 0
          AND (cs.saldo_total_sistema / NULLIF(c.ingreso_mensual, 0)) > 7
    """)

    # Oportunidades
    oportunidades = await db.fetch_one("""
        SELECT
            COUNT(*) as cantidad_oportunidades,
            ROUND(SUM(cs.saldo_otras_entidades), 2) as potencial_compra_deuda
        FROM vw_creditos_sistema cs
        JOIN vw_cliente_360 r ON cs.codigo_cliente = r.codigo_cliente AND cs.periodo = r.periodo
        WHERE cs.periodo = (SELECT MAX(periodo) FROM dim_tiempo)
          AND r.grupo_riesgo = 'NOR'
          AND r.margen_bruto > (SELECT AVG(margen_bruto) FROM vw_cliente_360 WHERE periodo = (SELECT MAX(periodo) FROM dim_tiempo))
          AND cs.saldo_otras_entidades > 20000
    """)

    return {
        "tasa_retencion_top_clientes": retencion["tasa_retencion"] if retencion else 0,
        "correlacion_productos": canibalizacion["correlacion_productos"] if canibalizacion else 0,
        "clientes_riesgo_silencioso": riesgo_silencioso["clientes_riesgo_silencioso"] if riesgo_silencioso else 0,
        "oportunidades_compra_deuda": oportunidades["cantidad_oportunidades"] if oportunidades else 0,
        "potencial_compra_deuda": oportunidades["potencial_compra_deuda"] if oportunidades else 0
    }
