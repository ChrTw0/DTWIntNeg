"""
Router principal del dashboard con queries de negocio
"""
from fastapi import APIRouter, HTTPException
from typing import List, Dict, Any
from app.database import db

router = APIRouter(prefix="/api", tags=["Dashboard"])

# =====================================================
# RESUMEN EJECUTIVO
# =====================================================

@router.get("/resumen-ejecutivo", summary="Dashboard Ejecutivo - KPIs Principales")
async def get_resumen_ejecutivo() -> Dict[str, Any]:
    """
    Retorna los KPIs principales del periodo actual para el dashboard ejecutivo.

    Métricas incluidas:
    - Total de clientes
    - Clientes digitales y porcentaje de digitalización
    - Margen bruto, financiero y comisiones totales
    - Total de captaciones y colocaciones
    - Indicadores de mora y riesgo
    """
    query = """
    SELECT
        periodo,
        nombre_mes,
        anio,
        total_clientes,
        clientes_digitales,
        porcentaje_digitalizacion,
        margen_bruto_total,
        margen_financiero_total,
        comisiones_total,
        ratio_rentabilidad_promedio,
        total_captaciones,
        total_colocaciones,
        saldo_total_general,
        promedio_productos_pasivos_por_cliente,
        promedio_productos_activos_por_cliente,
        promedio_servicios_digitales_por_cliente,
        cartera_atrasada_total,
        exposicion_default_total,
        perdida_esperada_total,
        porcentaje_mora_cartera,
        clientes_con_mora,
        porcentaje_clientes_mora
    FROM vw_resumen_ejecutivo
    WHERE periodo = (
        SELECT MAX(periodo)
        FROM vw_resumen_ejecutivo
        WHERE margen_bruto_total IS NOT NULL AND margen_bruto_total > 0
    )
    """

    result = await db.fetch_one(query)

    if not result:
        raise HTTPException(status_code=404, detail="No se encontraron datos")

    return result


# =====================================================
# RENTABILIDAD POR SEGMENTO
# =====================================================

@router.get("/rentabilidad-segmento", summary="Rentabilidad por Segmento Comercial")
async def get_rentabilidad_segmento() -> List[Dict[str, Any]]:
    """
    Análisis de rentabilidad por segmento comercial del periodo actual.

    Incluye:
    - Total de clientes por segmento
    - Ratios de rentabilidad
    - Márgenes brutos y financieros
    - Totales de captaciones y colocaciones
    """
    query = """
    SELECT
        segmento_comercial,
        descripcion_segmento,
        total_clientes,
        ratio_rentabilidad_promedio,
        margen_bruto_promedio,
        margen_financiero_promedio,
        comisiones_promedio,
        margen_bruto_total,
        saldo_total_pasivos,
        saldo_total_activos,
        cartera_atrasada_total,
        promedio_productos_pasivos,
        promedio_productos_activos,
        porcentaje_digitales,
        porcentaje_con_mora
    FROM vw_rentabilidad_segmento
    WHERE periodo = (
        SELECT MAX(periodo)
        FROM vw_resumen_ejecutivo
        WHERE margen_bruto_total IS NOT NULL AND margen_bruto_total > 0
    )
    ORDER BY margen_bruto_total DESC
    """

    results = await db.fetch_all(query)

    if not results:
        raise HTTPException(status_code=404, detail="No se encontraron datos de segmentos")

    return results


# =====================================================
# EVOLUCIÓN TEMPORAL
# =====================================================

@router.get("/evolucion-saldos", summary="Evolución Mensual de Saldos")
async def get_evolucion_saldos() -> List[Dict[str, Any]]:
    """
    Tendencias mensuales de saldos por tipo de producto.

    Incluye:
    - Saldos de productos pasivos (captación)
    - Saldos de productos activos (colocación)
    - Cartera atrasada
    - Porcentaje de mora
    """
    query = """
    SELECT
        periodo,
        anio,
        mes,
        nombre_mes,
        total_clientes,
        total_cuentas_corrientes,
        total_cuentas_ahorro,
        total_cts,
        total_plazo_fijo,
        total_pasivos,
        total_prestamos_consumo,
        total_prestamos_vehicular,
        total_prestamos_hipotecario,
        total_tarjetas_credito,
        total_prestamos_comerciales,
        total_activos,
        total_cartera_atrasada,
        porcentaje_mora_total,
        saldo_total_general
    FROM vw_evolucion_saldos
    ORDER BY periodo
    """

    results = await db.fetch_all(query)

    if not results:
        raise HTTPException(status_code=404, detail="No se encontraron datos de evolución")

    return results


# =====================================================
# ANÁLISIS GEOGRÁFICO
# =====================================================

@router.get("/analisis-geografico", summary="Distribución Geográfica de Clientes")
async def get_analisis_geografico() -> List[Dict[str, Any]]:
    """
    Análisis de clientes y métricas por ubicación geográfica.

    Incluye:
    - Distribución por región/departamento
    - Métricas de negocio por zona
    - Penetración digital
    - Indicadores de riesgo
    """
    query = """
    SELECT
        region,
        departamento,
        total_clientes,
        edad_promedio,
        porcentaje_masculino,
        porcentaje_femenino,
        total_captaciones,
        total_colocaciones,
        margen_bruto_total,
        ratio_rentabilidad_promedio,
        porcentaje_digitales,
        promedio_servicios_digitales,
        total_mora,
        porcentaje_clientes_mora
    FROM vw_analisis_geografico
    WHERE periodo = (
        SELECT MAX(periodo)
        FROM vw_resumen_ejecutivo
        WHERE margen_bruto_total IS NOT NULL AND margen_bruto_total > 0
    )
    ORDER BY total_clientes DESC
    LIMIT 20
    """

    results = await db.fetch_all(query)

    if not results:
        raise HTTPException(status_code=404, detail="No se encontraron datos geográficos")

    return results


# =====================================================
# ANÁLISIS DE RIESGO
# =====================================================

@router.get("/matriz-riesgo", summary="Matriz de Riesgo por Segmento")
async def get_matriz_riesgo() -> List[Dict[str, Any]]:
    """
    Análisis de cartera por grupo de riesgo y segmento comercial.

    Incluye:
    - Clasificación por grupo de riesgo
    - Exposición y pérdida esperada
    - Cartera atrasada
    - Indicadores de mora
    """
    query = """
    SELECT
        grupo_riesgo,
        descripcion_riesgo,
        nivel_riesgo,
        segmento_comercial,
        cantidad_clientes,
        promedio_mora,
        total_mora,
        exposicion_total,
        perdida_esperada_total,
        total_colocaciones,
        promedio_colocaciones,
        porcentaje_clientes_mora,
        porcentaje_mora,
        ratio_rentabilidad_promedio,
        margen_bruto_total
    FROM vw_matriz_riesgo
    WHERE periodo = (
        SELECT MAX(periodo)
        FROM vw_resumen_ejecutivo
        WHERE margen_bruto_total IS NOT NULL AND margen_bruto_total > 0
    )
    ORDER BY total_colocaciones DESC
    """

    results = await db.fetch_all(query)

    if not results:
        raise HTTPException(status_code=404, detail="No se encontraron datos de riesgo")

    return results


# =====================================================
# TOP CLIENTES
# =====================================================

@router.get("/top-clientes", summary="Top 20 Clientes Más Rentables")
async def get_top_clientes(limit: int = 20) -> List[Dict[str, Any]]:
    """
    Ranking de clientes más rentables del banco.

    Parámetros:
    - limit: Cantidad de clientes a retornar (default: 20, max: 100)

    Incluye:
    - Ranking por margen bruto
    - Métricas de rentabilidad
    - Productos contratados
    - Perfil de riesgo
    """
    if limit > 100:
        limit = 100

    query = f"""
    SELECT
        codigo_cliente,
        edad,
        genero_desc,
        rango_edad,
        departamento,
        segmento_comercial,
        grupo_riesgo,
        ratio_rentabilidad,
        margen_bruto,
        margen_financiero,
        comisiones,
        saldo_total_pasivos,
        saldo_total_activos,
        saldo_total_general,
        cantidad_productos_pasivos,
        cantidad_productos_activos,
        cantidad_servicios_digitales,
        cartera_atrasada,
        porcentaje_mora,
        ranking_margen_bruto
    FROM vw_top_clientes_rentabilidad
    WHERE periodo = (
        SELECT MAX(periodo)
        FROM vw_resumen_ejecutivo
        WHERE margen_bruto_total IS NOT NULL AND margen_bruto_total > 0
    )
    ORDER BY ranking_margen_bruto
    LIMIT {limit}
    """

    results = await db.fetch_all(query)

    if not results:
        raise HTTPException(status_code=404, detail="No se encontraron datos de clientes")

    return results


# =====================================================
# RENTABILIDAD POR PRODUCTO
# =====================================================

@router.get("/rentabilidad-producto", summary="Rentabilidad por Tipo de Producto")
async def get_rentabilidad_producto() -> List[Dict[str, Any]]:
    """
    Análisis detallado de rentabilidad por tipo de producto bancario.

    Incluye:
    - Productos pasivos (ahorro, CTS, plazo fijo, etc.)
    - Productos activos (préstamos, tarjetas, etc.)
    - Métricas de saldo y rentabilidad
    - Cantidad de clientes por producto
    """
    query = """
    SELECT
        codigo_producto,
        nombre_producto,
        tipo_producto,
        categoria_producto,
        divisa_desc,
        total_clientes,
        saldo_total,
        saldo_promedio,
        margen_financiero_total,
        comisiones_total,
        margen_bruto_total,
        margen_bruto_promedio,
        exposicion_default_total,
        perdida_esperada_total,
        ratio_rentabilidad_promedio
    FROM vw_rentabilidad_producto
    WHERE periodo = (
        SELECT MAX(periodo)
        FROM vw_resumen_ejecutivo
        WHERE margen_bruto_total IS NOT NULL AND margen_bruto_total > 0
    )
      AND divisa_desc = 'Soles'
    ORDER BY margen_bruto_total DESC
    """

    results = await db.fetch_all(query)

    if not results:
        raise HTTPException(status_code=404, detail="No se encontraron datos de productos")

    return results
