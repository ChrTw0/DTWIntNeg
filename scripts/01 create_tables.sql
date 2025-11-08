-- Configuración inicial
SET client_encoding = 'UTF8';
DROP SCHEMA IF EXISTS bza_intelligence CASCADE;
CREATE SCHEMA bza_intelligence;
SET search_path TO bza_intelligence;

-- =====================================================
-- 1. TABLA: SOCIODEMOGRAFICOS (Base 01)
-- Descripción: Datos generales a nivel periodo/cliente
-- =====================================================
DROP TABLE IF EXISTS sociodemograficos CASCADE;
CREATE TABLE sociodemograficos (
    codigo_cliente VARCHAR(20) NOT NULL,
    tipo_documento SMALLINT,
    numero_documento VARCHAR(20),
    edad INTEGER,
    genero CHAR(1),
    ubigeo_direccion VARCHAR(10),
    segmento_comercial VARCHAR(20),
    estado_civil CHAR(1),
    afiliacion_sms VARCHAR(5),
    afiliacion_banca_online VARCHAR(5),
    ingreso_mensual NUMERIC(12,2),
    grupo_riesgo VARCHAR(5),
    dependientes VARCHAR(10),
    situacion_laboral CHAR(1),
    tipo_empleo CHAR(1),
    tipo_profesion CHAR(1),
    periodo VARCHAR(6) NOT NULL,
    fecha_carga TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (codigo_cliente, periodo)
);

-- Índices para mejorar performance en consultas y joins (el índice de PK se crea automáticamente)
CREATE INDEX idx_socio_periodo_documento ON sociodemograficos(periodo, tipo_documento, numero_documento);

COMMENT ON TABLE sociodemograficos IS 'Datos generales y sociodemográficos de clientes con cortes mensuales';
COMMENT ON COLUMN sociodemograficos.periodo IS 'Mes de cosecha de información (formato AAAAMM)';
COMMENT ON COLUMN sociodemograficos.codigo_cliente IS 'Identificador principal del cliente';
COMMENT ON COLUMN sociodemograficos.tipo_documento IS '1: DNI, 2: Otros';
COMMENT ON COLUMN sociodemograficos.numero_documento IS 'Número de documento del cliente';
COMMENT ON COLUMN sociodemograficos.edad IS 'Edad del cliente';
COMMENT ON COLUMN sociodemograficos.genero IS 'M: Masculino, F: Femenino';
COMMENT ON COLUMN sociodemograficos.ubigeo_direccion IS 'Ubicación geográfica del domicilio del cliente';
COMMENT ON COLUMN sociodemograficos.segmento_comercial IS 'Segmento comercial al cual pertenece un cliente (agrupación interna del banco)';
COMMENT ON COLUMN sociodemograficos.estado_civil IS 'S: Soltero, V: Viudo, D: Divorciado, C: Casado, Otros valores: Otros';
COMMENT ON COLUMN sociodemograficos.afiliacion_sms IS 'Indica si un cliente está o no afiliado a su clave SMS (SI/NO)';
COMMENT ON COLUMN sociodemograficos.afiliacion_banca_online IS 'Indica si un cliente está afiliado a la Banca por internet (SI/NO)';
COMMENT ON COLUMN sociodemograficos.ingreso_mensual IS 'Salario mensual que tiene el cliente';
COMMENT ON COLUMN sociodemograficos.grupo_riesgo IS 'Grupo de Riesgo del cliente';
COMMENT ON COLUMN sociodemograficos.dependientes IS 'Cantidad de dependientes (No se usa)';
COMMENT ON COLUMN sociodemograficos.situacion_laboral IS 'Situación laboral (No se usa)';
COMMENT ON COLUMN sociodemograficos.tipo_empleo IS 'Tipo de empleo (No se usa)';
COMMENT ON COLUMN sociodemograficos.tipo_profesion IS 'Tipo de profesión (No se usa)';

-- =====================================================
-- 2. TABLA: INFORMACION_ADICIONAL_CLIENTE (Base 02)
-- Descripción: Información de riesgos a nivel periodo/cliente
-- =====================================================
DROP TABLE IF EXISTS informacion_adicional_cliente CASCADE;
CREATE TABLE informacion_adicional_cliente (
    codigo_cliente VARCHAR(20) NOT NULL,
    tipo_documento SMALLINT,
    numero_documento VARCHAR(20),
    riesgo1 SMALLINT,
    riesgo2 SMALLINT,
    riesgo3 SMALLINT,
    linea_vigente_tc CHAR(1),
    saldo_medio_tc CHAR(1),
    periodo VARCHAR(6) NOT NULL,
    fecha_carga TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    -- PRIMARY KEY eliminada: tabla staging puede tener duplicados que se limpian en el ETL
);

-- Índices para mejorar performance en consultas y joins
CREATE INDEX idx_info_adicional_pk ON informacion_adicional_cliente(codigo_cliente, periodo);
CREATE INDEX idx_info_adicional_periodo_documento ON informacion_adicional_cliente(periodo, tipo_documento, numero_documento);

COMMENT ON TABLE informacion_adicional_cliente IS 'Información de grupos de riesgo por cliente con cortes mensuales';
COMMENT ON COLUMN informacion_adicional_cliente.codigo_cliente IS 'Identificador principal del cliente';
COMMENT ON COLUMN informacion_adicional_cliente.tipo_documento IS '1: DNI, 2: Otros';
COMMENT ON COLUMN informacion_adicional_cliente.numero_documento IS 'Número de documento del cliente';
COMMENT ON COLUMN informacion_adicional_cliente.riesgo1 IS 'Grupo de Riesgo Tipo 1';
COMMENT ON COLUMN informacion_adicional_cliente.riesgo2 IS 'Grupo de Riesgo Tipo 2';
COMMENT ON COLUMN informacion_adicional_cliente.riesgo3 IS 'Grupo de Riesgo Tipo 3';
COMMENT ON COLUMN informacion_adicional_cliente.linea_vigente_tc IS 'Línea de tarjeta de crédito (No se usa)';
COMMENT ON COLUMN informacion_adicional_cliente.saldo_medio_tc IS 'Saldo de tarjeta de crédito (No se usa)';
COMMENT ON COLUMN informacion_adicional_cliente.periodo IS 'Mes de cosecha de información (formato AAAAMM)';

-- =====================================================
-- 3. TABLA: PRODUCTOS_BZA (Base 03)
-- Descripción: Tenencia de productos a nivel periodo/cliente
-- =====================================================
DROP TABLE IF EXISTS productos_bza CASCADE;
CREATE TABLE productos_bza (
    codigo_cliente VARCHAR(20) NOT NULL,
    tipo_documento SMALLINT,
    numero_documento VARCHAR(20),
    saldo_medio_vista NUMERIC(22,10),
    saldo_medio_ahorro NUMERIC(22,10),
    saldo_medio_cts NUMERIC(22,10),
    saldo_medio_plazo NUMERIC(22,10),
    saldo_medio_fondo_mutuo NUMERIC(22,10),
    saldo_medio_autos NUMERIC(22,10),
    saldo_medio_consumo NUMERIC(22,10),
    saldo_medio_tarjetas NUMERIC(22,10),
    saldo_medio_hipotecario NUMERIC(22,10),
    saldo_medio_cartera NUMERIC(22,10),
    saldo_medio_leasing NUMERIC(22,10),
    saldo_medio_prestamos_comerciales NUMERIC(22,10),
    saldo_medio_comext NUMERIC(22,10),
    saldo_medio_tj_empresas NUMERIC(22,10),
    fam_cobranzas INTEGER,
    fam_comex INTEGER,
    fam_pagohaberes INTEGER,
    fam_proveedores INTEGER,
    fam_supply INTEGER,
    fam_visanet INTEGER,
    t_netcash SMALLINT,
    t_seguro SMALLINT,
    t_wallet SMALLINT,
    t_tcambio SMALLINT,
    t_afiliacion_digital SMALLINT,
    t_cargo_recurrente SMALLINT,
    saldo_medio_inversion_rentable NUMERIC(22,10),
    saldo_medio_cartera_atrasada NUMERIC(22,10),
    vinculacion_pn SMALLINT,
    vinculacion_empresa SMALLINT,
    periodo VARCHAR(6) NOT NULL,
    fecha_carga TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    -- PRIMARY KEY eliminada: tabla staging puede tener duplicados que se limpian en el ETL
);

-- Índices para mejorar performance en consultas y joins
CREATE INDEX idx_productos_pk ON productos_bza(codigo_cliente, periodo);
CREATE INDEX idx_productos_periodo_documento ON productos_bza(periodo, tipo_documento, numero_documento);

COMMENT ON TABLE productos_bza IS 'Información de productos y servicios contratados por clientes con cortes mensuales';
COMMENT ON COLUMN productos_bza.codigo_cliente IS 'Identificador principal del cliente';
COMMENT ON COLUMN productos_bza.tipo_documento IS '1: DNI, 2: Otros';
COMMENT ON COLUMN productos_bza.numero_documento IS 'Número de documento del cliente';
COMMENT ON COLUMN productos_bza.saldo_medio_vista IS 'Saldo vigente de cuentas corrientes';
COMMENT ON COLUMN productos_bza.saldo_medio_ahorro IS 'Saldo vigente de cuentas de ahorro';
COMMENT ON COLUMN productos_bza.saldo_medio_cts IS 'Saldo vigente de CTS';
COMMENT ON COLUMN productos_bza.saldo_medio_plazo IS 'Saldo vigente de Plazo Fijo';
COMMENT ON COLUMN productos_bza.saldo_medio_fondo_mutuo IS 'Saldo vigente de Fondos mutuos';
COMMENT ON COLUMN productos_bza.saldo_medio_autos IS 'Saldo vigente (por pagar) de préstamos vehiculares';
COMMENT ON COLUMN productos_bza.saldo_medio_consumo IS 'Saldo vigente (por pagar) de préstamos personales';
COMMENT ON COLUMN productos_bza.saldo_medio_tarjetas IS 'Saldo vigente (por pagar) de tarjetas de crédito';
COMMENT ON COLUMN productos_bza.saldo_medio_hipotecario IS 'Saldo vigente (por pagar) de préstamos hipotecarios';
COMMENT ON COLUMN productos_bza.saldo_medio_cartera IS 'Saldo vigente (por pagar) de descuento de facturas';
COMMENT ON COLUMN productos_bza.saldo_medio_leasing IS 'Saldo vigente (por pagar) de leasing';
COMMENT ON COLUMN productos_bza.saldo_medio_prestamos_comerciales IS 'Saldo vigente (por pagar) de préstamos comerciales';
COMMENT ON COLUMN productos_bza.saldo_medio_comext IS 'Saldo vigente (por pagar) de comercio exterior';
COMMENT ON COLUMN productos_bza.saldo_medio_tj_empresas IS 'Saldo vigente (por pagar) de tarjetas de crédito empresariales';
COMMENT ON COLUMN productos_bza.fam_cobranzas IS 'Cantidad de meses con operaciones de Cobranzas (últimos 3 meses)';
COMMENT ON COLUMN productos_bza.fam_comex IS 'Cantidad de meses con operaciones de Comercio exterior (últimos 3 meses)';
COMMENT ON COLUMN productos_bza.fam_pagohaberes IS 'Cantidad de meses con operaciones de Pago de haberes (últimos 3 meses)';
COMMENT ON COLUMN productos_bza.fam_proveedores IS 'Cantidad de meses con operaciones de Proveedores (últimos 3 meses)';
COMMENT ON COLUMN productos_bza.fam_supply IS 'Cantidad de meses con operaciones de Supply (últimos 3 meses)';
COMMENT ON COLUMN productos_bza.fam_visanet IS 'Cantidad de meses con operaciones de Visanet (últimos 3 meses)';
COMMENT ON COLUMN productos_bza.t_netcash IS 'Uso del aplicativo Netcash: 0=No usa/No tiene, 1=Si Usa/Si tiene';
COMMENT ON COLUMN productos_bza.t_seguro IS 'Tenencia de algún seguro: 0=No usa/No tiene, 1=Si Usa/Si tiene';
COMMENT ON COLUMN productos_bza.t_wallet IS 'Uso del aplicativo Wallet: 0=No usa/No tiene, 1=Si Usa/Si tiene';
COMMENT ON COLUMN productos_bza.t_tcambio IS 'Uso de plataforma Tcambio (cambio de divisas): 0=No usa/No tiene, 1=Si Usa/Si tiene';
COMMENT ON COLUMN productos_bza.t_afiliacion_digital IS 'Afiliación digital: 0=No usa/No tiene, 1=Si Usa/Si tiene';
COMMENT ON COLUMN productos_bza.t_cargo_recurrente IS 'Afiliación a cargos recurrentes: 0=No usa/No tiene, 1=Si Usa/Si tiene';
COMMENT ON COLUMN productos_bza.saldo_medio_inversion_rentable IS 'Saldo total de los créditos que maneja el cliente';
COMMENT ON COLUMN productos_bza.saldo_medio_cartera_atrasada IS 'Saldo total de los créditos en condición de mora';
COMMENT ON COLUMN productos_bza.vinculacion_pn IS 'Indicador de vinculación como Persona Natural: 0=No vinculado, 1=Vinculado';
COMMENT ON COLUMN productos_bza.vinculacion_empresa IS 'Indicador de vinculación como Persona Jurídica: 0=No vinculado, 1=Vinculado';
COMMENT ON COLUMN productos_bza.periodo IS 'Mes de cosecha de información (formato AAAAMM)';

-- =====================================================
-- 4. TABLA: RENTABILIDAD_CLIENTE (Base 04)
-- Descripción: Métricas de rentabilidad a nivel periodo/cliente
-- =====================================================
DROP TABLE IF EXISTS rentabilidad_cliente CASCADE;
CREATE TABLE rentabilidad_cliente (
    codigo_cliente VARCHAR(20) NOT NULL,
    saldo_puntual NUMERIC(18,10),
    margen_financiero NUMERIC(18,10),
    comisiones NUMERIC(18,10),
    margen_bruto NUMERIC(18,10),
    exposicion_default NUMERIC(18,10),
    perdida_esperada NUMERIC(18,10),
    numerador_ratio_rentabilidad NUMERIC(18,10),
    denominador_ratio_rentabilidad NUMERIC(18,10),
    ratio_rentabilidad NUMERIC(18,10),
    periodo VARCHAR(6) NOT NULL,
    fecha_carga TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (codigo_cliente, periodo)
);

-- Índices para mejorar performance en consultas y joins (el índice de PK se crea automáticamente)

COMMENT ON TABLE rentabilidad_cliente IS 'Estado de resultados y métricas de rentabilidad por cliente con cortes mensuales';
COMMENT ON COLUMN rentabilidad_cliente.codigo_cliente IS 'Identificador principal del cliente';
COMMENT ON COLUMN rentabilidad_cliente.saldo_puntual IS 'Saldo total de todos los contratos que maneja el cliente';
COMMENT ON COLUMN rentabilidad_cliente.margen_financiero IS 'Margen Financiero (importe por concepto de intereses) generado por los contratos';
COMMENT ON COLUMN rentabilidad_cliente.comisiones IS 'Comisiones generadas por los contratos del cliente';
COMMENT ON COLUMN rentabilidad_cliente.margen_bruto IS 'Margen Bruto (importe por concepto de intereses y otros ingresos)';
COMMENT ON COLUMN rentabilidad_cliente.exposicion_default IS 'Importe expuesto a Riesgo asociado a los contratos de crédito';
COMMENT ON COLUMN rentabilidad_cliente.perdida_esperada IS 'Pérdida esperada (costo de riesgo) asociada a los contratos de crédito';
COMMENT ON COLUMN rentabilidad_cliente.numerador_ratio_rentabilidad IS 'Beneficio monetario total generado con los contratos del cliente';
COMMENT ON COLUMN rentabilidad_cliente.denominador_ratio_rentabilidad IS 'Inversión total realizada para firmar los contratos del cliente';
COMMENT ON COLUMN rentabilidad_cliente.ratio_rentabilidad IS 'Ratio de rentabilidad a nivel cliente (numerador/denominador) - Métrica a maximizar';
COMMENT ON COLUMN rentabilidad_cliente.periodo IS 'Mes de cosecha de información (formato AAAAMM)';

-- =====================================================
-- 5. TABLA: RENTABILIDAD_PRODUCTO (Base 05)
-- Descripción: Métricas de rentabilidad a nivel periodo/cliente/producto
-- =====================================================
DROP TABLE IF EXISTS rentabilidad_producto CASCADE;
CREATE TABLE rentabilidad_producto (
    codigo_cliente VARCHAR(20) NOT NULL,
    producto VARCHAR(50),
    divisa SMALLINT,
    saldo_puntual NUMERIC(18,10),
    margen_financiero NUMERIC(18,10),
    comisiones NUMERIC(18,10),
    margen_bruto NUMERIC(18,10),
    exposicion_default NUMERIC(18,10),
    perdida_esperada NUMERIC(18,10),
    numerador_ratio_rentabilidad NUMERIC(18,10),
    denominador_ratio_rentabilidad NUMERIC(18,10),
    ratio_rentabilidad NUMERIC(18,10),
    periodo VARCHAR(6) NOT NULL,
    fecha_carga TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    -- PRIMARY KEY eliminada: tabla staging puede tener duplicados que se limpian en el ETL
);

-- Índices para mejorar performance en consultas y joins
CREATE INDEX idx_rentabilidad_producto_pk ON rentabilidad_producto(codigo_cliente, producto, divisa, periodo);

COMMENT ON TABLE rentabilidad_producto IS 'Estado de resultados por producto de cada cliente con cortes mensuales';
COMMENT ON COLUMN rentabilidad_producto.codigo_cliente IS 'Identificador principal del cliente';
COMMENT ON COLUMN rentabilidad_producto.producto IS 'Tipo de producto de crédito (ej: CONSUMO, TARJETAS, COMEXT)';
COMMENT ON COLUMN rentabilidad_producto.divisa IS '1: Soles, 2: Otros';
COMMENT ON COLUMN rentabilidad_producto.saldo_puntual IS 'Saldo total del producto específico del cliente';
COMMENT ON COLUMN rentabilidad_producto.margen_financiero IS 'Margen Financiero (importe por concepto de intereses) del producto';
COMMENT ON COLUMN rentabilidad_producto.comisiones IS 'Comisiones generadas por el producto';
COMMENT ON COLUMN rentabilidad_producto.margen_bruto IS 'Margen Bruto (importe por concepto de intereses y otros ingresos) del producto';
COMMENT ON COLUMN rentabilidad_producto.exposicion_default IS 'Importe expuesto a Riesgo asociado al producto de crédito';
COMMENT ON COLUMN rentabilidad_producto.perdida_esperada IS 'Pérdida esperada (costo de riesgo) asociada al producto de crédito';
COMMENT ON COLUMN rentabilidad_producto.numerador_ratio_rentabilidad IS 'Beneficio monetario generado con el producto';
COMMENT ON COLUMN rentabilidad_producto.denominador_ratio_rentabilidad IS 'Inversión realizada para el producto';
COMMENT ON COLUMN rentabilidad_producto.ratio_rentabilidad IS 'Ratio de rentabilidad del producto (numerador/denominador)';
COMMENT ON COLUMN rentabilidad_producto.periodo IS 'Mes de cosecha de información (formato AAAAMM)';

-- =====================================================
-- 6. TABLA: DETALLE_TARJETA_CREDITO (Base 06)
-- Descripción: Movimientos de tarjeta de crédito a nivel periodo/cliente/producto
-- =====================================================
DROP TABLE IF EXISTS detalle_tarjeta_credito CASCADE;
CREATE TABLE detalle_tarjeta_credito (
    id_transaccion SERIAL,
    codigo_cliente VARCHAR(20) NOT NULL,
    tipo_transaccion VARCHAR(5),
    tipo_tarjeta VARCHAR(10),
    importe_transaccion NUMERIC(18,10),
    detalle_transaccion1 VARCHAR(100),
    detalle_transaccion2 VARCHAR(100),
    detalle_transaccion3 VARCHAR(100),
    periodo VARCHAR(6) NOT NULL,
    fecha_carga TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id_transaccion)
);

-- Índices para mejorar performance en consultas y joins
CREATE INDEX idx_tc_periodo_cliente ON detalle_tarjeta_credito(periodo, codigo_cliente);
CREATE INDEX idx_tc_tipo_transaccion ON detalle_tarjeta_credito(tipo_transaccion);

COMMENT ON TABLE detalle_tarjeta_credito IS 'Movimientos transaccionales de tarjetas de crédito por cliente';
COMMENT ON COLUMN detalle_tarjeta_credito.codigo_cliente IS 'Identificador principal del cliente';
COMMENT ON COLUMN detalle_tarjeta_credito.tipo_transaccion IS '00:COMPRAS, 01:DISPOSICION EFECTIVO CAJERO, 02:DISPOSICION EFECTIVO OFICINA, 20:DEVOLUCIONES, 22:ANULA COMPRA, 27:PAGO A CUENTA, 36:OTROS GASTOS, 60:NOTA DE CARGO, 66:SOBREGIRO, 77:CUOTA ANUAL MANTENIMIENTO, 79:NOTA DE ABONO, 87:FONDO DESGRAVAMEN, 89:COMISION POR SOBREGIRO, 90:CUOTA DE MANTENIMIENTO, 95:GAST.COBRANZA';
COMMENT ON COLUMN detalle_tarjeta_credito.tipo_tarjeta IS 'Tipo de tarjeta que usa el cliente (Clasificación interna)';
COMMENT ON COLUMN detalle_tarjeta_credito.importe_transaccion IS 'Importe del movimiento realizado con la tarjeta de crédito';
COMMENT ON COLUMN detalle_tarjeta_credito.detalle_transaccion1 IS 'Nivel 1 de detalle de la operación';
COMMENT ON COLUMN detalle_tarjeta_credito.detalle_transaccion2 IS 'Nivel 2 de detalle de la operación';
COMMENT ON COLUMN detalle_tarjeta_credito.detalle_transaccion3 IS 'Nivel 3 de detalle de la operación';
COMMENT ON COLUMN detalle_tarjeta_credito.periodo IS 'Mes de cosecha de información (formato AAAAMM)';

-- =====================================================
-- 7. TABLA: INFORMACION_RCC (Base 07)
-- Descripción: Saldo de productos en Sistema Financiero por entidad
-- =====================================================
DROP TABLE IF EXISTS informacion_rcc CASCADE;
CREATE TABLE informacion_rcc (
    id_credito_rcc SERIAL,
    codigo_cliente VARCHAR(20) NOT NULL,
    tipo_documento SMALLINT,
    numero_documento VARCHAR(20),
    entidad VARCHAR(20),
    tipo_movimiento VARCHAR(20),
    producto VARCHAR(50),
    detalle_producto VARCHAR(50),
    divisa SMALLINT,
    saldo NUMERIC(18,10),
    dias_atraso INTEGER,
    periodo VARCHAR(6) NOT NULL,
    fecha_carga TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id_credito_rcc)
);

-- Índices para mejorar performance en consultas y joins
CREATE INDEX idx_rcc_periodo_cliente ON informacion_rcc(periodo, codigo_cliente);
CREATE INDEX idx_rcc_entidad ON informacion_rcc(entidad);
CREATE INDEX idx_rcc_producto ON informacion_rcc(producto);

COMMENT ON TABLE informacion_rcc IS 'Préstamos del cliente en todas las entidades del Sistema Financiero';
COMMENT ON COLUMN informacion_rcc.codigo_cliente IS 'Identificador principal del cliente';
COMMENT ON COLUMN informacion_rcc.tipo_documento IS '1: DNI, 2: Otros';
COMMENT ON COLUMN informacion_rcc.numero_documento IS 'Número de documento del cliente';
COMMENT ON COLUMN informacion_rcc.entidad IS 'BZA: Crédito en BZA, OTRO: Crédito en otra entidad';
COMMENT ON COLUMN informacion_rcc.tipo_movimiento IS 'Tipología interna del crédito (no requiere detalle de clasificación)';
COMMENT ON COLUMN informacion_rcc.producto IS 'Tipo de producto del crédito según clasificación SBS';
COMMENT ON COLUMN informacion_rcc.detalle_producto IS 'Detalle del tipo de producto del crédito (ej: CONSUMO, COMEXT)';
COMMENT ON COLUMN informacion_rcc.divisa IS '1: Soles, 2: Otros';
COMMENT ON COLUMN informacion_rcc.saldo IS 'Saldo restante en moneda nacional (importe que falta pagar) del crédito';
COMMENT ON COLUMN informacion_rcc.dias_atraso IS 'Número de días de atraso - Mayor cantidad indica peor perfil de riesgo';
COMMENT ON COLUMN informacion_rcc.periodo IS 'Mes de cosecha de información (formato AAAAMM)';

-- =====================================================
-- 8. TABLA: TB_UBIGEOS (Tabla auxiliar)
-- Descripción: Catálogo de ubigeos de Perú
-- =====================================================
DROP TABLE IF EXISTS tb_ubigeos CASCADE;
CREATE TABLE tb_ubigeos (
    id_ubigeo INTEGER PRIMARY KEY,
    ubigeo_reniec VARCHAR(10),
    ubigeo_inei VARCHAR(10),
    departamento_inei VARCHAR(5),
    departamento VARCHAR(50),
    provincia_inei VARCHAR(10),
    provincia VARCHAR(50),
    distrito VARCHAR(50),
    region VARCHAR(50),
    macroregion_inei VARCHAR(50),
    macroregion_minsa VARCHAR(50),
    iso_3166_2 VARCHAR(10),
    fips VARCHAR(10),
    superficie INTEGER,
    altitud INTEGER,
    latitud NUMERIC(10,6),
    longitud NUMERIC(10,6),
    pob_distrito INTEGER,
    pob_provincia INTEGER,
    pob_departamento INTEGER,
    diresa VARCHAR(50)
);

COMMENT ON TABLE tb_ubigeos IS 'Catálogo de ubicaciones geográficas de Perú';