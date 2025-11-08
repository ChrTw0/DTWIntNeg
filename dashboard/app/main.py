"""
Aplicación principal FastAPI - Dashboard BI Bancario
"""
from fastapi import FastAPI
from fastapi.staticfiles import StaticFiles
from fastapi.templating import Jinja2Templates
from fastapi.requests import Request
from fastapi.responses import HTMLResponse
from fastapi.middleware.cors import CORSMiddleware

from app.config import settings
from app.database import db
from app.routers import dashboard, estrategicos

# Crear aplicación FastAPI
app = FastAPI(
    title=settings.APP_NAME,
    version=settings.APP_VERSION,
    description=settings.APP_DESCRIPTION,
    docs_url="/docs",
    redoc_url="/redoc"
)

# Configurar CORS
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Montar archivos estáticos (CSS, JS, imágenes)
app.mount("/static", StaticFiles(directory="static"), name="static")

# Configurar templates (HTML)
templates = Jinja2Templates(directory="templates")

# Incluir routers
app.include_router(dashboard.router)
app.include_router(estrategicos.router)

# =====================================================
# EVENTOS DE INICIO Y CIERRE
# =====================================================

@app.on_event("startup")
async def startup():
    """Ejecutar al iniciar la aplicación"""
    print("🚀 Iniciando Dashboard BI Bancario...")
    print(f"📊 Versión: {settings.APP_VERSION}")
    print(f"🔧 Modo Debug: {settings.DEBUG}")

    # Conectar a la base de datos
    await db.connect()

    print(f"✅ Servidor listo en http://{settings.API_HOST}:{settings.API_PORT}")
    print(f"📚 Documentación Swagger: http://{settings.API_HOST}:{settings.API_PORT}/docs")


@app.on_event("shutdown")
async def shutdown():
    """Ejecutar al cerrar la aplicación"""
    print("🛑 Cerrando Dashboard BI Bancario...")
    await db.disconnect()
    print("✅ Aplicación cerrada correctamente")


# =====================================================
# RUTAS FRONTEND
# =====================================================

@app.get("/", response_class=HTMLResponse, tags=["Frontend"])
async def home(request: Request):
    """
    Página principal del dashboard
    """
    return templates.TemplateResponse("index.html", {
        "request": request,
        "app_name": settings.APP_NAME,
        "app_version": settings.APP_VERSION
    })


# =====================================================
# HEALTH CHECK
# =====================================================

@app.get("/health", tags=["Monitoring"])
async def health_check():
    """
    Verificar estado de la aplicación y conexión a BD
    """
    try:
        # Intentar hacer una consulta simple
        result = await db.fetch_one("SELECT 1 as test")

        return {
            "status": "healthy",
            "app": settings.APP_NAME,
            "version": settings.APP_VERSION,
            "database": "connected" if result else "disconnected"
        }
    except Exception as e:
        return {
            "status": "unhealthy",
            "app": settings.APP_NAME,
            "version": settings.APP_VERSION,
            "database": "error",
            "error": str(e)
        }


# =====================================================
# INFO DE LA API
# =====================================================

@app.get("/info", tags=["Monitoring"])
async def info():
    """
    Información general de la API
    """
    return {
        "app_name": settings.APP_NAME,
        "version": settings.APP_VERSION,
        "description": settings.APP_DESCRIPTION,
        "database": settings.DB_NAME,
        "schema": settings.DB_SCHEMA,
        "endpoints": {
            "docs": "/docs",
            "redoc": "/redoc",
            "health": "/health",
            "api": "/api"
        }
    }
