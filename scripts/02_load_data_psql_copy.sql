-- =====================================================
-- Script para cargar datos usando \copy (psql)
-- Nota: Ejecutar desde psql, no requiere permisos del servidor
-- IMPORTANTE: Los archivos CSV deben estar en formato UTF-8
-- Si tus archivos están en LATIN1, conviértelos primero con:
-- iconv -f LATIN1 -t UTF-8 archivo_origen.csv > archivo_destino.csv
-- Comando:
-- "C:\Program Files\PostgreSQL\17\bin\psql.exe" -U postgres -d DataWareHouseIntNeg -f "C:\Users\Tekim\Documents\8vo ciclo\InteligenciaDeNegocios\datos\02_load_data_psql_copy.sql"
-- =====================================================

-- NOTA: No usar \c aquí para permitir que el script use la base especificada en el comando
-- \c IntNeg

SET client_encoding = 'UTF8';
SET search_path TO bza_intelligence;

-- Limpiar todas las tablas
TRUNCATE TABLE detalle_tarjeta_credito CASCADE;
TRUNCATE TABLE informacion_rcc CASCADE;
TRUNCATE TABLE rentabilidad_producto CASCADE;
TRUNCATE TABLE rentabilidad_cliente CASCADE;
TRUNCATE TABLE productos_bza CASCADE;
TRUNCATE TABLE informacion_adicional_cliente CASCADE;
TRUNCATE TABLE sociodemograficos CASCADE;
TRUNCATE TABLE tb_ubigeos CASCADE;

-- =====================================================
-- 1. Cargar SOCIODEMOGRAFICOS (Base 01)
-- =====================================================
\echo '>>> Cargando sociodemograficos...'
\copy sociodemograficos(codigo_cliente, tipo_documento, numero_documento, edad, genero, ubigeo_direccion, segmento_comercial, estado_civil, afiliacion_sms, afiliacion_banca_online, ingreso_mensual, grupo_riesgo, dependientes, situacion_laboral, tipo_empleo, tipo_profesion, periodo) FROM 'C:/Users/Tekim/Documents/8vo ciclo/InteligenciaDeNegocios/datos/base 01_V3.csv' WITH (FORMAT CSV, DELIMITER '|', HEADER true, ENCODING 'UTF8', NULL '');
SELECT 'Tabla sociodemograficos cargada: ' || COUNT(*) || ' registros' FROM sociodemograficos;

-- =====================================================
-- 2. Cargar INFORMACION_ADICIONAL_CLIENTE (Base 02)
-- =====================================================
\echo '>>> Cargando informacion_adicional_cliente...'
\copy informacion_adicional_cliente(codigo_cliente, tipo_documento, numero_documento, riesgo1, riesgo2, riesgo3, linea_vigente_tc, saldo_medio_tc, periodo) FROM 'C:/Users/Tekim/Documents/8vo ciclo/InteligenciaDeNegocios/datos/base 02_V3.csv' WITH (FORMAT CSV, DELIMITER '|', HEADER true, ENCODING 'UTF8', NULL '');
SELECT 'Tabla informacion_adicional_cliente cargada: ' || COUNT(*) || ' registros' FROM informacion_adicional_cliente;

-- =====================================================
-- 3. Cargar PRODUCTOS_BZA (Base 03)
-- =====================================================
\echo '>>> Cargando productos_bza...'
\copy productos_bza(codigo_cliente, tipo_documento, numero_documento, saldo_medio_vista, saldo_medio_ahorro, saldo_medio_cts, saldo_medio_plazo, saldo_medio_fondo_mutuo, saldo_medio_autos, saldo_medio_consumo, saldo_medio_tarjetas, saldo_medio_hipotecario, saldo_medio_cartera, saldo_medio_leasing, saldo_medio_prestamos_comerciales, saldo_medio_comext, saldo_medio_tj_empresas, fam_cobranzas, fam_comex, fam_pagohaberes, fam_proveedores, fam_supply, fam_visanet, t_netcash, t_seguro, t_wallet, t_tcambio, t_afiliacion_digital, t_cargo_recurrente, saldo_medio_inversion_rentable, saldo_medio_cartera_atrasada, vinculacion_pn, vinculacion_empresa, periodo) FROM 'C:/Users/Tekim/Documents/8vo ciclo/InteligenciaDeNegocios/datos/base 03_V3.csv' WITH (FORMAT CSV, DELIMITER '|', HEADER true, ENCODING 'UTF8', NULL '');
SELECT 'Tabla productos_bza cargada: ' || COUNT(*) || ' registros' FROM productos_bza;

-- =====================================================
-- 4. Cargar RENTABILIDAD_CLIENTE (Base 04)
-- =====================================================
\echo '>>> Cargando rentabilidad_cliente...'
\copy rentabilidad_cliente(codigo_cliente, saldo_puntual, margen_financiero, comisiones, margen_bruto, exposicion_default, perdida_esperada, numerador_ratio_rentabilidad, denominador_ratio_rentabilidad, ratio_rentabilidad, periodo) FROM 'C:/Users/Tekim/Documents/8vo ciclo/InteligenciaDeNegocios/datos/base 04_V3.csv' WITH (FORMAT CSV, DELIMITER '|', HEADER true, ENCODING 'UTF8', NULL '');
SELECT 'Tabla rentabilidad_cliente cargada: ' || COUNT(*) || ' registros' FROM rentabilidad_cliente;

-- =====================================================
-- 5. Cargar RENTABILIDAD_PRODUCTO (Base 05)
-- =====================================================
\echo '>>> Cargando rentabilidad_producto...'
\copy rentabilidad_producto(codigo_cliente, producto, divisa, saldo_puntual, margen_financiero, comisiones, margen_bruto, exposicion_default, perdida_esperada, numerador_ratio_rentabilidad, denominador_ratio_rentabilidad, ratio_rentabilidad, periodo) FROM 'C:/Users/Tekim/Documents/8vo ciclo/InteligenciaDeNegocios/datos/base 05_V3.csv' WITH (FORMAT CSV, DELIMITER '|', HEADER true, ENCODING 'UTF8', NULL '');
SELECT 'Tabla rentabilidad_producto cargada: ' || COUNT(*) || ' registros' FROM rentabilidad_producto;

-- =====================================================
-- 6. Cargar DETALLE_TARJETA_CREDITO (Base 06)
-- =====================================================
\echo '>>> Cargando detalle_tarjeta_credito...'
\copy detalle_tarjeta_credito(codigo_cliente, tipo_transaccion, tipo_tarjeta, importe_transaccion, detalle_transaccion1, detalle_transaccion2, detalle_transaccion3, periodo) FROM 'C:/Users/Tekim/Documents/8vo ciclo/InteligenciaDeNegocios/datos/base 06_V3.csv' WITH (FORMAT CSV, DELIMITER '|', HEADER true, ENCODING 'UTF8', NULL '');
SELECT 'Tabla detalle_tarjeta_credito cargada: ' || COUNT(*) || ' registros' FROM detalle_tarjeta_credito;

-- =====================================================
-- 7. Cargar INFORMACION_RCC (Base 07)
-- =====================================================
\echo '>>> Cargando informacion_rcc...'
\copy informacion_rcc(codigo_cliente, tipo_documento, numero_documento, entidad, tipo_movimiento, producto, detalle_producto, divisa, saldo, dias_atraso, periodo) FROM 'C:/Users/Tekim/Documents/8vo ciclo/InteligenciaDeNegocios/datos/base 07_V3.csv' WITH (FORMAT CSV, DELIMITER '|', HEADER true, ENCODING 'UTF8', NULL '');
SELECT 'Tabla informacion_rcc cargada: ' || COUNT(*) || ' registros' FROM informacion_rcc;

-- =====================================================
-- 8. Cargar TB_UBIGEOS
-- =====================================================
\echo '>>> Cargando tb_ubigeos...'
\copy tb_ubigeos(id_ubigeo, ubigeo_reniec, ubigeo_inei, departamento_inei, departamento, provincia_inei, provincia, distrito, region, macroregion_inei, macroregion_minsa, iso_3166_2, fips, superficie, altitud, latitud, longitud, pob_distrito, pob_provincia, pob_departamento, diresa) FROM 'C:/Users/Tekim/Documents/8vo ciclo/InteligenciaDeNegocios/datos/TB_UBIGEOS.csv' WITH (FORMAT CSV, DELIMITER ',', HEADER true, ENCODING 'UTF8', NULL '');
SELECT 'Tabla tb_ubigeos cargada: ' || COUNT(*) || ' registros' FROM tb_ubigeos;

-- =====================================================
-- Resumen final
-- =====================================================
\echo ''
\echo '=========================================='
\echo 'RESUMEN DE CARGA COMPLETADA'
\echo '=========================================='
SELECT 'sociodemograficos: ' || COUNT(*) || ' registros' FROM sociodemograficos
UNION ALL
SELECT 'informacion_adicional_cliente: ' || COUNT(*) || ' registros' FROM informacion_adicional_cliente
UNION ALL
SELECT 'productos_bza: ' || COUNT(*) || ' registros' FROM productos_bza
UNION ALL
SELECT 'rentabilidad_cliente: ' || COUNT(*) || ' registros' FROM rentabilidad_cliente
UNION ALL
SELECT 'rentabilidad_producto: ' || COUNT(*) || ' registros' FROM rentabilidad_producto
UNION ALL
SELECT 'detalle_tarjeta_credito: ' || COUNT(*) || ' registros' FROM detalle_tarjeta_credito
UNION ALL
SELECT 'informacion_rcc: ' || COUNT(*) || ' registros' FROM informacion_rcc
UNION ALL
SELECT 'tb_ubigeos: ' || COUNT(*) || ' registros' FROM tb_ubigeos;

