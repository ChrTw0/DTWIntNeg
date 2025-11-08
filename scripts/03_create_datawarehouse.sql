-- =====================================================
-- DATA WAREHOUSE - BUSINESS INTELLIGENCE BANCARIO
-- Modelo Dimensional (Star Schema)
-- =====================================================

SET client_encoding = 'UTF8';
SET search_path TO bza_intelligence;

-- =====================================================
-- DIMENSIONES (DIMENSION TABLES)
-- =====================================================

-- =====================================================
-- DIM_TIEMPO: Dimensión temporal
-- =====================================================
DROP TABLE IF EXISTS dim_tiempo CASCADE;
CREATE TABLE dim_tiempo (
    sk_tiempo SERIAL PRIMARY KEY,
    periodo VARCHAR(6) UNIQUE NOT NULL,
    anio INTEGER NOT NULL,
    mes INTEGER NOT NULL,
    trimestre INTEGER NOT NULL,
    semestre INTEGER NOT NULL,
    nombre_mes VARCHAR(20) NOT NULL,
    nombre_trimestre VARCHAR(20) NOT NULL,
    nombre_semestre VARCHAR(20) NOT NULL,
    fecha_inicio DATE,
    fecha_fin DATE,
    fecha_carga TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_dim_tiempo_periodo ON dim_tiempo(periodo);
CREATE INDEX idx_dim_tiempo_anio_mes ON dim_tiempo(anio, mes);

COMMENT ON TABLE dim_tiempo IS 'Dimensión temporal con jerarquías (año, semestre, trimestre, mes)';
COMMENT ON COLUMN dim_tiempo.sk_tiempo IS 'Surrogate key - Clave subrogada autoincremental';
COMMENT ON COLUMN dim_tiempo.periodo IS 'Periodo en formato AAAAMM';
COMMENT ON COLUMN dim_tiempo.trimestre IS 'Número de trimestre (1-4)';
COMMENT ON COLUMN dim_tiempo.semestre IS 'Número de semestre (1-2)';

-- =====================================================
-- DIM_CLIENTE: Dimensión de clientes
-- =====================================================
DROP TABLE IF EXISTS dim_cliente CASCADE;
CREATE TABLE dim_cliente (
    sk_cliente SERIAL PRIMARY KEY,
    codigo_cliente VARCHAR(20) UNIQUE NOT NULL,
    tipo_documento SMALLINT,
    numero_documento VARCHAR(20),
    tipo_documento_desc VARCHAR(20),
    -- Atributos demográficos actuales (SCD Tipo 1)
    edad INTEGER,
    rango_edad VARCHAR(20),
    genero CHAR(1),
    genero_desc VARCHAR(20),
    estado_civil CHAR(1),
    estado_civil_desc VARCHAR(50),
    -- Atributos financieros
    ingreso_mensual NUMERIC(12,2),
    rango_ingresos VARCHAR(30),
    -- Atributos digitales
    afiliacion_sms VARCHAR(5),
    afiliacion_banca_online VARCHAR(5),
    es_cliente_digital BOOLEAN,
    -- Metadata
    fecha_primera_carga TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    fecha_ultima_actualizacion TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_dim_cliente_codigo ON dim_cliente(codigo_cliente);
CREATE INDEX idx_dim_cliente_documento ON dim_cliente(tipo_documento, numero_documento);
CREATE INDEX idx_dim_cliente_rango_edad ON dim_cliente(rango_edad);
CREATE INDEX idx_dim_cliente_genero ON dim_cliente(genero);

COMMENT ON TABLE dim_cliente IS 'Dimensión de clientes con atributos demográficos y comportamentales';
COMMENT ON COLUMN dim_cliente.sk_cliente IS 'Surrogate key - Clave subrogada autoincremental';
COMMENT ON COLUMN dim_cliente.rango_edad IS 'Rangos: 18-25, 26-35, 36-45, 46-55, 56-65, 65+';
COMMENT ON COLUMN dim_cliente.rango_ingresos IS 'Rangos de ingresos mensuales';
COMMENT ON COLUMN dim_cliente.es_cliente_digital IS 'TRUE si tiene banca online o SMS activo';

-- =====================================================
-- DIM_UBICACION: Dimensión geográfica
-- =====================================================
DROP TABLE IF EXISTS dim_ubicacion CASCADE;
CREATE TABLE dim_ubicacion (
    sk_ubicacion SERIAL PRIMARY KEY,
    ubigeo_direccion VARCHAR(20) UNIQUE,
    ubigeo_reniec VARCHAR(20),
    ubigeo_inei VARCHAR(20),
    -- Jerarquía geográfica
    departamento VARCHAR(50),
    provincia VARCHAR(50),
    distrito VARCHAR(50),
    region VARCHAR(50),
    macroregion_inei VARCHAR(50),
    macroregion_minsa VARCHAR(50),
    -- Datos adicionales
    altitud INTEGER,
    pob_distrito INTEGER,
    pob_provincia INTEGER,
    pob_departamento INTEGER,
    fecha_carga TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_dim_ubicacion_ubigeo ON dim_ubicacion(ubigeo_direccion);
CREATE INDEX idx_dim_ubicacion_departamento ON dim_ubicacion(departamento);
CREATE INDEX idx_dim_ubicacion_region ON dim_ubicacion(region);

COMMENT ON TABLE dim_ubicacion IS 'Dimensión geográfica con jerarquías (departamento, provincia, distrito)';
COMMENT ON COLUMN dim_ubicacion.sk_ubicacion IS 'Surrogate key - Clave subrogada autoincremental';

-- =====================================================
-- DIM_SEGMENTO: Dimensión de segmentación comercial
-- =====================================================
DROP TABLE IF EXISTS dim_segmento CASCADE;
CREATE TABLE dim_segmento (
    sk_segmento SERIAL PRIMARY KEY,
    segmento_comercial VARCHAR(20) UNIQUE NOT NULL,
    descripcion_segmento VARCHAR(100),
    nivel_segmento VARCHAR(20),
    fecha_carga TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_dim_segmento_codigo ON dim_segmento(segmento_comercial);

COMMENT ON TABLE dim_segmento IS 'Dimensión de segmentación comercial del banco';
COMMENT ON COLUMN dim_segmento.nivel_segmento IS 'Nivel del segmento: Premium, Estándar, Básico, etc.';

-- =====================================================
-- DIM_RIESGO: Dimensión de grupos de riesgo
-- =====================================================
DROP TABLE IF EXISTS dim_riesgo CASCADE;
CREATE TABLE dim_riesgo (
    sk_riesgo SERIAL PRIMARY KEY,
    grupo_riesgo VARCHAR(5) UNIQUE NOT NULL,
    descripcion_riesgo VARCHAR(100),
    nivel_riesgo VARCHAR(20),
    requiere_provision BOOLEAN,
    porcentaje_provision NUMERIC(5,2),
    fecha_carga TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_dim_riesgo_grupo ON dim_riesgo(grupo_riesgo);

COMMENT ON TABLE dim_riesgo IS 'Dimensión de grupos de riesgo crediticio';
COMMENT ON COLUMN dim_riesgo.nivel_riesgo IS 'Bajo, Medio, Alto, Muy Alto';
COMMENT ON COLUMN dim_riesgo.requiere_provision IS 'Indica si requiere provisión bancaria';

-- =====================================================
-- DIM_PRODUCTO: Dimensión de productos bancarios
-- =====================================================
DROP TABLE IF EXISTS dim_producto CASCADE;
CREATE TABLE dim_producto (
    sk_producto SERIAL PRIMARY KEY,
    codigo_producto VARCHAR(50) UNIQUE NOT NULL,
    nombre_producto VARCHAR(100) NOT NULL,
    tipo_producto VARCHAR(20) NOT NULL,
    categoria_producto VARCHAR(50),
    subcategoria_producto VARCHAR(50),
    es_producto_activo BOOLEAN,
    es_producto_digital BOOLEAN,
    descripcion VARCHAR(200),
    fecha_carga TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_dim_producto_codigo ON dim_producto(codigo_producto);
CREATE INDEX idx_dim_producto_tipo ON dim_producto(tipo_producto);
CREATE INDEX idx_dim_producto_categoria ON dim_producto(categoria_producto);

COMMENT ON TABLE dim_producto IS 'Dimensión de productos y servicios bancarios';
COMMENT ON COLUMN dim_producto.tipo_producto IS 'PASIVO (captación), ACTIVO (colocación), SERVICIO';
COMMENT ON COLUMN dim_producto.categoria_producto IS 'Ahorro, Crédito, Inversión, Digital, etc.';
COMMENT ON COLUMN dim_producto.es_producto_activo IS 'TRUE para productos de colocación (préstamos)';

-- =====================================================
-- DIM_TIPO_TRANSACCION: Dimensión de tipos de transacciones TC
-- =====================================================
DROP TABLE IF EXISTS dim_tipo_transaccion CASCADE;
CREATE TABLE dim_tipo_transaccion (
    sk_tipo_transaccion SERIAL PRIMARY KEY,
    codigo_transaccion VARCHAR(5) UNIQUE NOT NULL,
    nombre_transaccion VARCHAR(100) NOT NULL,
    categoria_transaccion VARCHAR(50),
    es_ingreso BOOLEAN,
    es_egreso BOOLEAN,
    fecha_carga TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_dim_tipo_transaccion_codigo ON dim_tipo_transaccion(codigo_transaccion);

COMMENT ON TABLE dim_tipo_transaccion IS 'Catálogo de tipos de transacciones de tarjeta de crédito';
COMMENT ON COLUMN dim_tipo_transaccion.es_ingreso IS 'TRUE para pagos, abonos';
COMMENT ON COLUMN dim_tipo_transaccion.es_egreso IS 'TRUE para compras, disposiciones, cargos';

-- =====================================================
-- DIM_TIPO_TARJETA: Dimensión de tipos de tarjeta
-- =====================================================
DROP TABLE IF EXISTS dim_tipo_tarjeta CASCADE;
CREATE TABLE dim_tipo_tarjeta (
    sk_tipo_tarjeta SERIAL PRIMARY KEY,
    codigo_tarjeta VARCHAR(50) UNIQUE NOT NULL,
    nombre_tarjeta VARCHAR(100),
    categoria_tarjeta VARCHAR(50),
    fecha_carga TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_dim_tipo_tarjeta_codigo ON dim_tipo_tarjeta(codigo_tarjeta);

COMMENT ON TABLE dim_tipo_tarjeta IS 'Catálogo de tipos de tarjetas de crédito';

-- =====================================================
-- TABLAS DE HECHOS (FACT TABLES)
-- =====================================================

-- =====================================================
-- FACT_RENTABILIDAD_CLIENTE: Hechos de rentabilidad por cliente
-- Granularidad: Periodo + Cliente
-- =====================================================
DROP TABLE IF EXISTS fact_rentabilidad_cliente CASCADE;
CREATE TABLE fact_rentabilidad_cliente (
    sk_fact_rentabilidad SERIAL PRIMARY KEY,

    -- Foreign Keys (Dimensiones)
    fk_dim_tiempo INTEGER NOT NULL REFERENCES dim_tiempo(sk_tiempo),
    fk_dim_cliente INTEGER NOT NULL REFERENCES dim_cliente(sk_cliente),
    fk_dim_ubicacion INTEGER NOT NULL REFERENCES dim_ubicacion(sk_ubicacion), -- Obligatorio: usa 'NO_ESPECIFICADO' si no se conoce
    fk_dim_segmento INTEGER NOT NULL REFERENCES dim_segmento(sk_segmento), -- Obligatorio: todo cliente tiene segmento comercial
    fk_dim_riesgo INTEGER NOT NULL REFERENCES dim_riesgo(sk_riesgo), -- Obligatorio: todo cliente tiene calificación de riesgo

    -- Métricas de Rentabilidad
    saldo_puntual NUMERIC(22,10),
    margen_financiero NUMERIC(22,10),
    comisiones NUMERIC(22,10),
    margen_bruto NUMERIC(22,10),
    exposicion_default NUMERIC(22,10),
    perdida_esperada NUMERIC(22,10),
    numerador_ratio_rentabilidad NUMERIC(22,10),
    denominador_ratio_rentabilidad NUMERIC(22,10),
    ratio_rentabilidad NUMERIC(22,10),

    -- Métricas de Productos Pasivos (Captación - Ahorros del cliente)
    saldo_total_pasivos NUMERIC(22,10),
    saldo_medio_vista NUMERIC(22,10),
    saldo_medio_ahorro NUMERIC(22,10),
    saldo_medio_cts NUMERIC(22,10),
    saldo_medio_plazo NUMERIC(22,10),
    saldo_medio_fondo_mutuo NUMERIC(22,10),
    cantidad_productos_pasivos INTEGER,

    -- Métricas de Productos Activos (Colocación - Préstamos del cliente)
    saldo_total_activos NUMERIC(22,10),
    saldo_medio_autos NUMERIC(22,10),
    saldo_medio_consumo NUMERIC(22,10),
    saldo_medio_tarjetas NUMERIC(22,10),
    saldo_medio_hipotecario NUMERIC(22,10),
    saldo_medio_cartera NUMERIC(22,10),
    saldo_medio_leasing NUMERIC(22,10),
    saldo_medio_prestamos_comerciales NUMERIC(22,10),
    saldo_medio_comext NUMERIC(22,10),
    saldo_medio_tj_empresas NUMERIC(22,10),
    cantidad_productos_activos INTEGER,

    -- Métricas de Servicios Digitales
    tiene_netcash BOOLEAN,
    tiene_seguro BOOLEAN,
    tiene_wallet BOOLEAN,
    tiene_tcambio BOOLEAN,
    tiene_afiliacion_digital BOOLEAN,
    tiene_cargo_recurrente BOOLEAN,
    cantidad_servicios_digitales INTEGER,

    -- Métricas de Riesgo
    saldo_medio_inversion_rentable NUMERIC(22,10),
    saldo_medio_cartera_atrasada NUMERIC(22,10),
    porcentaje_mora NUMERIC(18,4),

    -- Indicadores de Vinculación
    vinculacion_pn BOOLEAN,
    vinculacion_empresa BOOLEAN,

    -- Métricas de Riesgo Adicional
    riesgo1 SMALLINT,
    riesgo2 SMALLINT,
    riesgo3 SMALLINT,

    -- Metadata
    fecha_carga TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    -- Constraint para evitar duplicados
    CONSTRAINT uk_fact_rentabilidad_periodo_cliente UNIQUE(fk_dim_tiempo, fk_dim_cliente)
);

-- Índices para optimizar consultas
CREATE INDEX idx_fact_rent_tiempo ON fact_rentabilidad_cliente(fk_dim_tiempo);
CREATE INDEX idx_fact_rent_cliente ON fact_rentabilidad_cliente(fk_dim_cliente);
CREATE INDEX idx_fact_rent_ubicacion ON fact_rentabilidad_cliente(fk_dim_ubicacion);
CREATE INDEX idx_fact_rent_segmento ON fact_rentabilidad_cliente(fk_dim_segmento);
CREATE INDEX idx_fact_rent_riesgo ON fact_rentabilidad_cliente(fk_dim_riesgo);
CREATE INDEX idx_fact_rent_ratio ON fact_rentabilidad_cliente(ratio_rentabilidad);
CREATE INDEX idx_fact_rent_margen_bruto ON fact_rentabilidad_cliente(margen_bruto);

COMMENT ON TABLE fact_rentabilidad_cliente IS 'Tabla de hechos principal: Rentabilidad y productos por cliente-periodo';
COMMENT ON COLUMN fact_rentabilidad_cliente.saldo_total_pasivos IS 'Suma de todos los productos de captación (ahorros)';
COMMENT ON COLUMN fact_rentabilidad_cliente.saldo_total_activos IS 'Suma de todos los productos de colocación (préstamos)';
COMMENT ON COLUMN fact_rentabilidad_cliente.porcentaje_mora IS 'Porcentaje de cartera atrasada vs total activos';
COMMENT ON COLUMN fact_rentabilidad_cliente.cantidad_servicios_digitales IS 'Cantidad de servicios digitales activos';

-- =====================================================
-- FACT_RENTABILIDAD_PRODUCTO: Hechos de rentabilidad por producto
-- Granularidad: Periodo + Cliente + Producto + Divisa
-- =====================================================
DROP TABLE IF EXISTS fact_rentabilidad_producto CASCADE;
CREATE TABLE fact_rentabilidad_producto (
    sk_fact_rentabilidad_prod SERIAL PRIMARY KEY,

    -- Foreign Keys (Dimensiones)
    fk_dim_tiempo INTEGER NOT NULL REFERENCES dim_tiempo(sk_tiempo),
    fk_dim_cliente INTEGER NOT NULL REFERENCES dim_cliente(sk_cliente),
    fk_dim_producto INTEGER NOT NULL REFERENCES dim_producto(sk_producto), -- Obligatorio: cada registro es de un producto específico

    -- Atributos degenerados
    divisa SMALLINT,
    divisa_desc VARCHAR(20),

    -- Métricas de Rentabilidad por Producto
    saldo_puntual NUMERIC(22,10),
    margen_financiero NUMERIC(22,10),
    comisiones NUMERIC(22,10),
    margen_bruto NUMERIC(22,10),
    exposicion_default NUMERIC(22,10),
    perdida_esperada NUMERIC(22,10),
    numerador_ratio_rentabilidad NUMERIC(22,10),
    denominador_ratio_rentabilidad NUMERIC(22,10),
    ratio_rentabilidad NUMERIC(22,10),

    -- Metadata
    fecha_carga TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Índices
CREATE INDEX idx_fact_rent_prod_tiempo ON fact_rentabilidad_producto(fk_dim_tiempo);
CREATE INDEX idx_fact_rent_prod_cliente ON fact_rentabilidad_producto(fk_dim_cliente);
CREATE INDEX idx_fact_rent_prod_producto ON fact_rentabilidad_producto(fk_dim_producto);
CREATE INDEX idx_fact_rent_prod_divisa ON fact_rentabilidad_producto(divisa);
CREATE INDEX idx_fact_rent_prod_ratio ON fact_rentabilidad_producto(ratio_rentabilidad);

COMMENT ON TABLE fact_rentabilidad_producto IS 'Tabla de hechos: Rentabilidad detallada por producto';
COMMENT ON COLUMN fact_rentabilidad_producto.divisa IS '1: Soles, 2: Otros';

-- =====================================================
-- FACT_TRANSACCIONES_TC: Hechos de transacciones de tarjeta de crédito
-- Granularidad: Periodo + Cliente + Tipo Transacción + Tipo Tarjeta
-- =====================================================
DROP TABLE IF EXISTS fact_transacciones_tc CASCADE;
CREATE TABLE fact_transacciones_tc (
    sk_fact_transaccion SERIAL PRIMARY KEY,

    -- Foreign Keys (Dimensiones)
    fk_dim_tiempo INTEGER NOT NULL REFERENCES dim_tiempo(sk_tiempo),
    fk_dim_cliente INTEGER NOT NULL REFERENCES dim_cliente(sk_cliente),
    fk_dim_tipo_transaccion INTEGER NOT NULL REFERENCES dim_tipo_transaccion(sk_tipo_transaccion), -- Obligatorio: cada transacción tiene un tipo
    fk_dim_tipo_tarjeta INTEGER NOT NULL REFERENCES dim_tipo_tarjeta(sk_tipo_tarjeta), -- Obligatorio: cada transacción es de una tarjeta

    -- Métricas
    cantidad_transacciones INTEGER DEFAULT 1,
    importe_transaccion NUMERIC(22,10),

    -- Atributos descriptivos
    detalle_transaccion1 VARCHAR(100),
    detalle_transaccion2 VARCHAR(100),
    detalle_transaccion3 VARCHAR(100),

    -- Metadata
    fecha_carga TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Índices
CREATE INDEX idx_fact_trans_tiempo ON fact_transacciones_tc(fk_dim_tiempo);
CREATE INDEX idx_fact_trans_cliente ON fact_transacciones_tc(fk_dim_cliente);
CREATE INDEX idx_fact_trans_tipo_transaccion ON fact_transacciones_tc(fk_dim_tipo_transaccion);
CREATE INDEX idx_fact_trans_tipo_tarjeta ON fact_transacciones_tc(fk_dim_tipo_tarjeta);
CREATE INDEX idx_fact_trans_importe ON fact_transacciones_tc(importe_transaccion);

COMMENT ON TABLE fact_transacciones_tc IS 'Tabla de hechos: Transacciones de tarjetas de crédito';
COMMENT ON COLUMN fact_transacciones_tc.cantidad_transacciones IS 'Cantidad de transacciones (para agregación)';

-- =====================================================
-- FACT_CREDITOS_SISTEMA: Hechos de créditos en el sistema financiero
-- Granularidad: Periodo + Cliente + Entidad + Producto
-- =====================================================
DROP TABLE IF EXISTS fact_creditos_sistema CASCADE;
CREATE TABLE fact_creditos_sistema (
    sk_fact_credito_sistema SERIAL PRIMARY KEY,

    -- Foreign Keys (Dimensiones)
    fk_dim_tiempo INTEGER NOT NULL REFERENCES dim_tiempo(sk_tiempo),
    fk_dim_cliente INTEGER NOT NULL REFERENCES dim_cliente(sk_cliente),
    fk_dim_producto INTEGER REFERENCES dim_producto(sk_producto), -- Opcional: algunos créditos pueden no estar catalogados en dim_producto

    -- Atributos degenerados
    entidad VARCHAR(20),
    es_bza BOOLEAN,
    tipo_movimiento VARCHAR(20),
    divisa SMALLINT,
    divisa_desc VARCHAR(20),

    -- Métricas
    saldo NUMERIC(22,10),
    dias_atraso INTEGER,
    tiene_mora BOOLEAN,

    -- Metadata
    fecha_carga TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Índices
CREATE INDEX idx_fact_cred_sist_tiempo ON fact_creditos_sistema(fk_dim_tiempo);
CREATE INDEX idx_fact_cred_sist_cliente ON fact_creditos_sistema(fk_dim_cliente);
CREATE INDEX idx_fact_cred_sist_producto ON fact_creditos_sistema(fk_dim_producto);
CREATE INDEX idx_fact_cred_sist_entidad ON fact_creditos_sistema(entidad);
CREATE INDEX idx_fact_cred_sist_dias_atraso ON fact_creditos_sistema(dias_atraso);

COMMENT ON TABLE fact_creditos_sistema IS 'Tabla de hechos: Créditos del cliente en todo el sistema financiero';
COMMENT ON COLUMN fact_creditos_sistema.es_bza IS 'TRUE si el crédito es del BZA, FALSE si es de otra entidad';
COMMENT ON COLUMN fact_creditos_sistema.tiene_mora IS 'TRUE si dias_atraso > 0';