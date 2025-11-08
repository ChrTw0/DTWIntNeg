@echo off
REM =====================================================
REM Script Maestro de Ejecución - Data Warehouse BI
REM Ejecuta todos los scripts SQL en el orden correcto
REM =====================================================

echo.
echo ===================================================
echo   DATA WAREHOUSE - BUSINESS INTELLIGENCE BANCARIO
echo   Script de Ejecucion Completa
echo ===================================================
echo.

REM Configuración
set PSQL_PATH=C:\Program Files\PostgreSQL\17\bin\psql.exe
set DB_NAME=IntNeg
set DB_USER=postgres
set BASE_PATH=C:\Users\Tekim\Documents\8vo ciclo\InteligenciaDeNegocios\datos

echo [INFO] Configuracion:
echo   - Base de datos: %DB_NAME%
echo   - Usuario: %DB_USER%
echo   - Ruta base: %BASE_PATH%
echo.

REM Verificar si psql existe
if not exist "%PSQL_PATH%" (
    echo [ERROR] No se encontro psql.exe en: %PSQL_PATH%
    echo [ERROR] Por favor, actualiza la variable PSQL_PATH en este script
    pause
    exit /b 1
)

echo [1/8] Creando sistema de auditoria y logs...
"%PSQL_PATH%" -U %DB_USER% -d %DB_NAME% -f "%BASE_PATH%\00_auditoria_logs.sql"
if errorlevel 1 (
    echo [ERROR] Fallo al crear sistema de auditoria
    pause
    exit /b 1
)
echo [OK] Sistema de auditoria creado exitosamente
echo.

echo [2/8] Creando tablas de staging...
"%PSQL_PATH%" -U %DB_USER% -d %DB_NAME% -f "%BASE_PATH%\01 create_tables.sql"
if errorlevel 1 (
    echo [ERROR] Fallo al crear tablas de staging
    pause
    exit /b 1
)
echo [OK] Tablas de staging creadas exitosamente
echo.

echo [3/8] Cargando datos desde archivos CSV...
"%PSQL_PATH%" -U %DB_USER% -d %DB_NAME% -f "%BASE_PATH%\02_load_data_psql_copy.sql"
if errorlevel 1 (
    echo [ERROR] Fallo al cargar datos desde CSV
    pause
    exit /b 1
)
echo [OK] Datos cargados exitosamente
echo.

echo [4/8] Creando modelo dimensional (Data Warehouse)...
"%PSQL_PATH%" -U %DB_USER% -d %DB_NAME% -f "%BASE_PATH%\03_create_datawarehouse.sql"
if errorlevel 1 (
    echo [ERROR] Fallo al crear modelo dimensional
    pause
    exit /b 1
)
echo [OK] Modelo dimensional creado exitosamente
echo.

echo [5/8] Ejecutando proceso ETL (con auditoria)...
"%PSQL_PATH%" -U %DB_USER% -d %DB_NAME% -f "%BASE_PATH%\04_etl_load_datawarehouse_v2.sql"
if errorlevel 1 (
    echo [ERROR] Fallo al ejecutar ETL
    pause
    exit /b 1
)
echo [OK] ETL ejecutado exitosamente
echo.

echo [6/8] Creando vistas analiticas...
"%PSQL_PATH%" -U %DB_USER% -d %DB_NAME% -f "%BASE_PATH%\05_create_vistas_analiticas.sql"
if errorlevel 1 (
    echo [ERROR] Fallo al crear vistas analiticas
    pause
    exit /b 1
)
echo [OK] Vistas analiticas creadas exitosamente
echo.

echo ===================================================
echo   EJECUCION COMPLETADA EXITOSAMENTE
echo ===================================================
echo.
echo El Data Warehouse esta listo para usar!
echo.
echo Scripts de consulta disponibles:
echo   - 06_queries_negocio_fix.sql (30 queries operacionales)
echo   - 07_querys_estrategicos.sql (6 queries estrategicos)
echo.
echo Para ver el log de ejecucion:
echo   SELECT * FROM bza_intelligence.vw_ultimas_ejecuciones;
echo.
echo Para ver validaciones de calidad:
echo   SELECT * FROM bza_intelligence.vw_validaciones_fallidas;
echo.
pause
