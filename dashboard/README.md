# 🚀 Dashboard BI Bancario

Dashboard interactivo de Business Intelligence para análisis bancario con FastAPI + Chart.js + D3.js

## 📊 Características

### Backend (FastAPI)
- ✅ 15+ endpoints REST API
- ✅ Conexión asíncrona a PostgreSQL (asyncpg)
- ✅ Documentación automática (Swagger/ReDoc)
- ✅ Queries optimizadas sobre Data Warehouse

### Frontend
- ✅ **Chart.js**: Gráficos estándar (barras, líneas, donut)
- ✅ **D3.js**: Visualizaciones avanzadas (heatmaps, network graphs, treemaps)
- ✅ **Bootstrap 5**: Diseño responsive
- ✅ **DataTables**: Tablas interactivas con búsqueda y filtros

### Análisis Incluidos
1. **Resumen Ejecutivo**: KPIs principales y métricas clave
2. **Análisis de Productos**: Distribución, rentabilidad, cross-selling
3. **Análisis de Riesgo**: Matriz de riesgo, exposición, morosidad
4. **Análisis de Clientes**: Top clientes, perfil demográfico, geográfico
5. **Análisis Transaccional**: Comportamiento con tarjetas de crédito
6. **Sistema Financiero**: Endeudamiento total (RCC)
7. **Análisis Estratégicos**: Cohortes, retención, canibalización, riesgo silencioso

---

## 🛠️ Instalación

### Requisitos Previos
- Python 3.8+
- PostgreSQL 12+ con el Data Warehouse cargado
- Navegador moderno (Chrome, Firefox, Edge)

### Paso 1: Clonar/Descargar el Proyecto

```bash
cd dashboard
```

### Paso 2: Configurar Variables de Entorno

Edita el archivo `.env` con tus credenciales de PostgreSQL:

```env
DB_HOST=localhost
DB_PORT=5432
DB_NAME=DataWareHouseIntNeg
DB_USER=postgres
DB_PASSWORD=tu_password
DB_SCHEMA=bza_intelligence
```

### Paso 3: Instalar Dependencias

**Opción A: Usando el script (Windows)**
```bash
run.bat
```

**Opción B: Manual (Recomendado)**
```bash
# Crear entorno virtual
python -m venv venv

# Activar entorno virtual
# Windows:
venv\Scripts\activate
# Linux/Mac:
source venv/bin/activate

# Instalar dependencias
pip install -r requirements.txt
```

### Paso 4: Ejecutar el Servidor

```bash
uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload
```

El servidor estará disponible en:
- **Dashboard**: http://localhost:8000
- **API Docs (Swagger)**: http://localhost:8000/docs
- **API Docs (ReDoc)**: http://localhost:8000/redoc

---

## 📂 Estructura del Proyecto

```
dashboard/
│
├── app/
│   ├── __init__.py
│   ├── main.py                 # Aplicación FastAPI principal
│   ├── config.py               # Configuración y variables de entorno
│   ├── database.py             # Conexión a PostgreSQL
│   └── routers/
│       ├── __init__.py
│       ├── dashboard.py        # Endpoints de queries operacionales
│       └── estrategicos.py     # Endpoints de queries estratégicos
│
├── static/
│   ├── css/
│   │   └── style.css           # Estilos personalizados
│   └── js/
│       ├── utils.js            # Utilidades y funciones comunes
│       ├── home.js             # JavaScript para página principal
│       ├── productos.js        # (A crear) Análisis de productos
│       ├── riesgo.js           # (A crear) Análisis de riesgo
│       ├── clientes.js         # (A crear) Análisis de clientes
│       └── estrategicos.js     # (A crear) Análisis estratégicos
│
├── templates/
│   ├── index.html              # Página principal - Resumen Ejecutivo
│   ├── productos.html          # (A crear) Análisis de productos
│   ├── riesgo.html             # (A crear) Análisis de riesgo
│   ├── clientes.html           # (A crear) Análisis de clientes
│   └── estrategicos.html       # (A crear) Análisis estratégicos
│
├── .env                        # Variables de entorno (NO COMITEAR)
├── requirements.txt            # Dependencias de Python
├── run.bat                     # Script para ejecutar (Windows)
└── README.md                   # Este archivo
```

---

## 🎨 Páginas del Dashboard

### 1. Home / Resumen Ejecutivo (`/`)
- **KPI Cards**: 6 métricas principales
- **Gráfico de Líneas**: Evolución mensual de captaciones y colocaciones
- **Gráfico de Barras**: Rentabilidad por segmento comercial
- **Gráfico de Barras**: Top 10 departamentos
- **Gráfico Donut**: Composición de cartera
- **Tabla**: Top 20 clientes más rentables

### 2. Análisis de Productos (🚧 En desarrollo)
- **Treemap D3**: Distribución de saldos por producto
- **Heatmap D3**: Adopción de productos por segmento
- **Sunburst D3**: Jerarquía de productos
- **Línea Chart.js**: Tendencia de cuentas de ahorro

### 3. Análisis de Riesgo (🚧 En desarrollo)
- **Heatmap D3**: Matriz de riesgo (Segmento × Grupo Riesgo)
- **Choropleth Map D3**: Mapa de morosidad por departamento
- **Barras horizontales**: Top departamentos con mayor mora
- **Bullet Chart D3**: Exposición al default

### 4. Análisis de Clientes (🚧 En desarrollo)
- **Scatter Plot D3**: Edad × Ingreso (tamaño = rentabilidad)
- **Circle Packing D3**: Distribución geográfica jerárquica
- **Barras apiladas**: Perfil demográfico
- **DataTable**: Clientes con filtros avanzados

### 5. Análisis Estratégicos (🚧 En desarrollo)
- **Heatmap D3**: Análisis de cohortes
- **Funnel Chart D3**: Retención de clientes alto valor
- **Slope Chart D3**: Eficiencia digital vs tradicional
- **Correlation Matrix D3**: Canibalización de productos
- **Bubble Chart D3**: Detección de riesgo silencioso
- **Barras**: Oportunidades de compra de deuda

---

## 🔌 API Endpoints

### Endpoints Operacionales (`/api`)

| Endpoint | Método | Descripción |
|----------|--------|-------------|
| `/resumen-ejecutivo` | GET | KPIs principales del periodo actual |
| `/rentabilidad-segmento` | GET | Rentabilidad por segmento comercial |
| `/evolucion-saldos` | GET | Evolución mensual de saldos |
| `/analisis-geografico` | GET | Distribución geográfica de clientes |
| `/matriz-riesgo` | GET | Matriz de riesgo por segmento |
| `/top-clientes?limit=20` | GET | Top clientes más rentables |
| `/rentabilidad-producto` | GET | Rentabilidad por tipo de producto |

### Endpoints Estratégicos (`/api/estrategicos`)

| Endpoint | Método | Descripción |
|----------|--------|-------------|
| `/cohortes?anio=2020` | GET | Análisis de cohortes de clientes |
| `/retencion-alto-valor?anio=2020` | GET | Tasa de retención de top 20% |
| `/eficiencia-digital` | GET | ROI de estrategia digital por segmento |
| `/canibalizacion-productos` | GET | Correlación entre productos |
| `/riesgo-silencioso?limit=100` | GET | Clientes con riesgo oculto |
| `/oportunidades-compra-deuda?umbral_deuda=20000&limit=100` | GET | Oportunidades de consolidación |
| `/resumen` | GET | Resumen de indicadores estratégicos |

---

## 📖 Uso de la API

### Ejemplo con cURL

```bash
# Obtener resumen ejecutivo
curl http://localhost:8000/api/resumen-ejecutivo

# Obtener top 10 clientes
curl http://localhost:8000/api/top-clientes?limit=10

# Obtener análisis de cohortes
curl http://localhost:8000/api/estrategicos/cohortes?anio=2020
```

### Ejemplo con Python

```python
import requests

# Obtener KPIs
response = requests.get('http://localhost:8000/api/resumen-ejecutivo')
data = response.json()

print(f"Total Clientes: {data['total_clientes']}")
print(f"Margen Bruto: {data['margen_bruto_total']}")
```

### Ejemplo con JavaScript (fetch)

```javascript
// Obtener rentabilidad por segmento
fetch('http://localhost:8000/api/rentabilidad-segmento')
    .then(response => response.json())
    .then(data => {
        console.log('Segmentos:', data);
        // Procesar datos...
    });
```

---

## 🎨 Personalización

### Cambiar Colores

Edita `/static/css/style.css`:

```css
:root {
    --primary: #1e3a8a;     /* Tu color corporativo */
    --success: #16a34a;
    --danger: #dc2626;
    --warning: #f59e0b;
}
```

### Agregar Nuevos Gráficos

1. Agregar endpoint en `app/routers/dashboard.py`:
```python
@router.get("/mi-nuevo-analisis")
async def get_mi_analisis():
    query = "SELECT ..."
    return await db.fetch_all(query)
```

2. Agregar función en `/static/js/home.js`:
```javascript
async function loadMiAnalisis() {
    const data = await fetchAPI('/mi-nuevo-analisis');
    // Crear gráfico con Chart.js o D3.js
}
```

3. Llamar la función en `DOMContentLoaded`

---

## 🐛 Troubleshooting

### Error: "Connection refused" o "Cannot connect to database"
**Solución**: Verifica que PostgreSQL esté corriendo y que las credenciales en `.env` sean correctas.

```bash
# Verificar estado de PostgreSQL (Windows)
sc query postgresql-x64-17

# Conectar manualmente para probar
psql -U postgres -d DataWareHouseIntNeg
```

### Error: "ModuleNotFoundError: No module named 'fastapi'"
**Solución**: Activa el entorno virtual e instala dependencias:

```bash
venv\Scripts\activate
pip install -r requirements.txt
```

### Los gráficos no se muestran
**Solución**: Abre la consola del navegador (F12) y verifica errores. Asegúrate de que:
- El servidor FastAPI esté corriendo
- La URL de la API en `/static/js/utils.js` sea correcta
- No haya errores de CORS

### Error: "CORS policy blocked"
**Solución**: Ya está configurado en `app/main.py`. Si persiste, verifica que el frontend y backend estén en el mismo dominio o ajusta `allow_origins`.

---

## 📚 Tecnologías Utilizadas

### Backend
- **FastAPI**: Framework web moderno para Python
- **asyncpg**: Driver asíncrono para PostgreSQL
- **Uvicorn**: Servidor ASGI
- **Pydantic**: Validación de datos

### Frontend
- **Bootstrap 5**: Framework CSS responsive
- **Chart.js 4**: Librería de gráficos estándar
- **D3.js 7**: Visualizaciones avanzadas interactivas
- **DataTables**: Tablas interactivas con jQuery
- **Font Awesome**: Iconos

### Base de Datos
- **PostgreSQL 17**: Data Warehouse dimensional

---

## 📝 Siguientes Pasos (Roadmap)

- [ ] Completar páginas faltantes (Productos, Riesgo, Clientes)
- [ ] Implementar visualizaciones D3.js avanzadas
- [ ] Agregar filtros interactivos (por periodo, segmento, región)
- [ ] Implementar exportación a PDF/Excel
- [ ] Agregar autenticación de usuarios
- [ ] Implementar caché de Redis para mejorar performance
- [ ] Agregar tests unitarios y de integración
- [ ] Dockerizar la aplicación

---

## 👥 Contribución

Este es un proyecto académico. Para sugerencias o mejoras:
1. Revisa los endpoints en `/docs`
2. Consulta la estructura del Data Warehouse en `../README.md`
3. Propón cambios documentados

---

## 📄 Licencia

Proyecto Académico - Universidad [Nombre] - 2025

---

## 📞 Soporte

Para dudas sobre:
- **Data Warehouse**: Revisa `../README.md` y los archivos SQL (01-07)
- **API**: Consulta http://localhost:8000/docs
- **Frontend**: Revisa el código en `/static/js/` y `/templates/`

**¡Disfruta explorando los datos!** 📊🚀
