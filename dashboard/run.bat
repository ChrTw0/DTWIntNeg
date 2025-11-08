@echo off
REM =====================================================
REM Script para ejecutar el Dashboard BI Bancario
REM =====================================================

echo.
echo ===================================================
echo   DASHBOARD BI BANCARIO - INICIO DEL SERVIDOR
echo ===================================================
echo.

REM Verificar si existe el entorno virtual
if not exist "venv" (
    echo [INFO] No se encontro entorno virtual. Creando...
    python -m venv venv
    echo [OK] Entorno virtual creado
    echo.
)

REM Activar entorno virtual
echo [INFO] Activando entorno virtual...
call venv\Scripts\activate

REM Instalar dependencias
echo [INFO] Instalando/actualizando dependencias...
pip install -r requirements.txt --quiet
echo [OK] Dependencias instaladas
echo.

REM Verificar archivo .env
if not exist ".env" (
    echo [WARNING] No se encontro archivo .env
    echo [INFO] Por favor, copia .env.example a .env y configura tus credenciales
    pause
    exit /b 1
)

REM Iniciar servidor
echo ===================================================
echo   INICIANDO SERVIDOR FASTAPI
echo ===================================================
echo.
echo [INFO] URL: http://localhost:8000
echo [INFO] Documentacion API: http://localhost:8000/docs
echo [INFO] Dashboard: http://localhost:8000
echo.
echo Presiona CTRL+C para detener el servidor
echo ===================================================
echo.

uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload
