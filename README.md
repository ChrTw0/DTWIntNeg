# Data Warehouse - Inteligencia de Negocios Bancarios

## 📊 Descripción del Proyecto

Sistema de Business Intelligence para análisis de rentabilidad, productos y riesgo de clientes bancarios. Implementa un modelo dimensional (Star Schema) optimizado para consultas OLAP y generación de reportes estratégicos.

---

## 🏗️ Arquitectura del Proyecto

### Capas del Sistema

```
┌─────────────────────────────────────────────────┐
│  CAPA 4: Consultas de Negocio                  │
│  - Queries operacionales (06)                  │
│  - Queries estratégicos (07)                   │
└─────────────────────────────────────────────────┘
                    ↑
┌─────────────────────────────────────────────────┐
│  CAPA 3: Vistas Analíticas (05)                │
│  - 10 vistas pre-construidas                   │
│  - Agregaciones y métricas calculadas          │
└─────────────────────────────────────────────────┘
                    ↑
┌─────────────────────────────────────────────────┐
│  CAPA 2: Data Warehouse - Modelo Dimensional   │
│  - 8 Dimensiones                                │
│  - 4 Tablas de Hechos                          │
│  - Star Schema (03)                            │
└─────────────────────────────────────────────────┘
                    ↑
┌─────────────────────────────────────────────────┐
│  CAPA 1: Staging (Tablas Transaccionales)      │
│  - 7 tablas de staging (01)                    │
│  - Réplica de sistemas operacionales           │
└─────────────────────────────────────────────────┘
                    ↑
┌─────────────────────────────────────────────────┐
│  CAPA 0: Sistema de Auditoría (00)             │
│  - Logs de ETL                                  │
│  - Validaciones de calidad                     │
│  - Monitoreo de procesos                       │
└─────────────────────────────────────────────────┘
```

---

## 📁 Estructura de Archivos

| Archivo | Descripción | Orden de Ejecución |
|---------|-------------|-------------------|
| `00_auditoria_logs.sql` | Sistema de auditoría y logs de ETL | 1 |
| `01 create_tables.sql` | Creación de tablas de staging | 2 |
| `02_load_data_psql_copy.sql` | Carga de datos desde CSV | 3 |
| `03_create_datawarehouse.sql` | Modelo dimensional (Star Schema) | 4 |
| `04_etl_load_datawarehouse_v2.sql` | Proceso ETL completo con auditoría | 5 |
| `05_create_vistas_analiticas.sql` | Vistas analíticas para reporting | 6 |
| `06_queries_negocio_fix.sql` | 30 queries de negocio operacionales | 7 (consulta) |
| `07_querys_estrategicos.sql` | 6 queries estratégicos avanzados | 8 (consulta) |

---

## 🎯 Modelo Dimensional

### Dimensiones

#### 1. `dim_tiempo`
- **Tipo**: Dimensión temporal
- **Jerarquía**: Año → Semestre → Trimestre → Mes
- **Granularidad**: Mensual (formato AAAAMM)
- **Registros esperados**: 12-24 (dependiendo del rango temporal)

#### 2. `dim_cliente`
- **Tipo**: SCD Tipo 1 (Slowly Changing Dimension)
- **Atributos clave**:
  - Demográficos: edad, género, estado civil
  - Financieros: ingreso mensual, rangos
  - Digitales: afiliación SMS, banca online
- **Decisión de diseño**: SCD Tipo 1 para simplicidad académica. En producción debería ser Tipo 2 para mantener historia de cambios.

#### 3. `dim_ubicacion`
- **Tipo**: Dimensión geográfica
- **Jerarquía**: Región → Departamento → Provincia → Distrito
- **Fuente**: Catálogo de ubigeos RENIEC/INEI
- **Registro especial**: 'NO_ESPECIFICADO' para clientes sin ubicación declarada

#### 4. `dim_segmento`
- **Tipo**: Dimensión de negocio
- **Contenido**: Segmentación comercial del banco (Premium, Estándar, Empresarial, etc.)
- **Uso**: Análisis de rentabilidad por segmento

#### 5. `dim_riesgo`
- **Tipo**: Dimensión de negocio
- **Atributos**: Grupo de riesgo, nivel, requerimiento de provisión
- **Valores**: NORMAL, CPP, DEF, DUD, PER (clasificación SBS)

#### 6. `dim_producto`
- **Tipo**: Dimensión de negocio
- **Categorías**:
  - **PASIVO**: Productos de captación (cuentas, ahorros, CTS, plazo fijo)
  - **ACTIVO**: Productos de colocación (préstamos, tarjetas, hipotecarios)
  - **SERVICIO**: Productos digitales (Netcash, Wallet, seguros)

#### 7. `dim_tipo_transaccion`
- **Tipo**: Dimensión de negocio
- **Uso**: Clasificación de transacciones de tarjetas de crédito
- **Atributos**: código, nombre, categoría, es_ingreso, es_egreso

#### 8. `dim_tipo_tarjeta`
- **Tipo**: Dimensión de negocio
- **Uso**: Clasificación de tipos de tarjetas de crédito
- **Categorías**: Gold, Platinum, Black, Clásica, Estándar

### Tablas de Hechos

#### 1. `fact_rentabilidad_cliente`
- **Granularidad**: Cliente + Periodo
- **Métricas principales**:
  - Rentabilidad: margen_bruto, margen_financiero, comisiones, ratio_rentabilidad
  - Productos pasivos: saldos por tipo (vista, ahorro, CTS, plazo, fondos)
  - Productos activos: saldos por tipo (consumo, autos, hipotecario, tarjetas, etc.)
  - Servicios digitales: indicadores booleanos de tenencia
  - Riesgo: cartera atrasada, exposición, pérdida esperada
- **Registros esperados**: N_clientes × N_periodos
- **Constraint**: UNIQUE(fk_dim_tiempo, fk_dim_cliente)

#### 2. `fact_rentabilidad_producto`
- **Granularidad**: Cliente + Producto + Periodo + Divisa
- **Uso**: Análisis detallado de rentabilidad por producto específico
- **Métricas**: Similar a fact_rentabilidad_cliente pero a nivel producto
- **Registros esperados**: N_clientes × N_productos_contratados × N_periodos

#### 3. `fact_transacciones_tc`
- **Granularidad**: Transacción individual de tarjeta de crédito
- **Uso**: Análisis de comportamiento transaccional
- **Métricas**: importe, cantidad, detalles de la transacción
- **Volumen**: Alto (múltiples transacciones por cliente por mes)

#### 4. `fact_creditos_sistema`
- **Granularidad**: Cliente + Entidad + Producto + Periodo
- **Uso**: Análisis de endeudamiento total del cliente en el sistema financiero
- **Fuente**: Información de Central de Riesgos (RCC)
- **Métricas**: saldo, días de atraso, indicador de mora

---

## 🔐 Decisiones de Diseño

### ¿Por qué SCD Tipo 1 en dim_cliente?
**Decisión**: Para simplicidad en proyecto académico.
**Implicación**: No se mantiene historia de cambios (ej: cambio de segmento, estado civil).
**En producción**: Debería ser SCD Tipo 2 con campos `fecha_vigencia_desde`, `fecha_vigencia_hasta`, `es_actual`, `version`.

### ¿Por qué FKs opcionales en fact_creditos_sistema.fk_dim_producto?
**Razón**: Algunos créditos del sistema financiero pueden no estar catalogados en nuestra dim_producto (productos de otros bancos).
**Solución**: FK opcional permite cargar todos los créditos, clasificando solo los conocidos.

### ¿Por qué FKs obligatorias en fact_rentabilidad_cliente (ubicación, segmento, riesgo)?
**Decisión**: Todos los clientes del banco DEBEN tener estos atributos para operar.
**Implementación**:
- Si no se conoce ubicación → se asigna 'NO_ESPECIFICADO'
- Segmento y riesgo son obligatorios por regulación bancaria

### ¿Por qué métricas pre-calculadas (saldo_total_pasivos, saldo_total_activos)?
**Trade-off**: Espacio de almacenamiento vs. velocidad de consulta.
**Justificación**: En volúmenes < 1M registros, el beneficio en performance justifica la redundancia.
**Alternativa**: En producción con volúmenes masivos, calcular en tiempo de consulta o usar vistas materializadas.

### ¿Por qué encoding UTF-8?
**Razón**: Soporte completo para caracteres especiales, tildes, ñ (común en nombres y direcciones en Perú).
**Importante**: Los archivos CSV deben estar en UTF-8. Si están en LATIN1, convertir con:
```bash
iconv -f LATIN1 -t UTF-8 archivo_origen.csv > archivo_destino.csv
```

---

## 🚀 Orden de Ejecución

### Ejecución Completa (Primera Vez)

```bash
# 1. Crear sistema de auditoría
psql -U postgres -d DataWareHouseIntNeg -f "00_auditoria_logs.sql"

# 2. Crear tablas de staging
psql -U postgres -d DataWareHouseIntNeg -f "01 create_tables.sql"

# 3. Cargar datos desde CSV
psql -U postgres -d DataWareHouseIntNeg -f "02_load_data_psql_copy.sql"

# 4. Crear modelo dimensional
psql -U postgres -d DataWareHouseIntNeg -f "03_create_datawarehouse.sql"

# 5. Ejecutar ETL (con auditoría incluida)
psql -U postgres -d DataWareHouseIntNeg -f "04_etl_load_datawarehouse_v2.sql"

# 6. Crear vistas analíticas
psql -U postgres -d DataWareHouseIntNeg -f "05_create_vistas_analiticas.sql"
```

### Re-Ejecución de ETL (Actualizaciones)

```bash
# Solo ejecutar desde el paso 3
psql -U postgres -d DataWareHouseIntNeg -f "02_load_data_psql_copy.sql"
psql -U postgres -d DataWareHouseIntNeg -f "04_etl_load_datawarehouse_v2.sql"
```

---

## 📊 Sistema de Auditoría

### Tablas de Auditoría

#### `log_etl`
Registra cada ejecución de proceso ETL:
- Proceso ejecutado
- Tabla destino
- Registros procesados/exitosos/fallidos
- Timestamps de inicio y fin
- Estado: EN_PROCESO, EXITOSO, FALLIDO, PARCIAL
- Duración en segundos

#### `log_validaciones_dq`
Registra validaciones de calidad de datos:
- Tipo de validación (INTEGRIDAD, CONSISTENCIA, RECONCILIACION)
- Tabla validada
- Regla de validación aplicada
- Registros afectados
- Severidad (INFO, ADVERTENCIA, ERROR, CRITICO)
- Resultado (APROBADO, RECHAZADO)

#### `log_errores_carga`
Registra errores individuales durante la carga (preparado para uso futuro).

### Funciones de Auditoría

```sql
-- Iniciar proceso ETL
SELECT fn_iniciar_proceso_etl('NOMBRE_PROCESO', 'tabla_destino');
-- Retorna: ID del log

-- Finalizar proceso exitoso
SELECT fn_finalizar_proceso_etl(id_log, registros_procesados, exitosos, fallidos);

-- Registrar error
SELECT fn_registrar_error_etl(id_log, 'mensaje de error');

-- Registrar validación
SELECT fn_registrar_validacion_dq(
    id_log,
    'TIPO_VALIDACION',
    'tabla',
    'regla',
    registros_afectados,
    'SEVERIDAD',
    'APROBADO/RECHAZADO',
    'mensaje'
);
```

### Vistas de Monitoreo

```sql
-- Resumen de ejecuciones
SELECT * FROM vw_monitor_etl;

-- Últimas 50 ejecuciones
SELECT * FROM vw_ultimas_ejecuciones;

-- Validaciones fallidas
SELECT * FROM vw_validaciones_fallidas;
```

### Validaciones de Calidad Implementadas

1. **Integridad Referencial**: Clientes sin segmento comercial
2. **Consistencia**: Saldos negativos (imposible en banca)
3. **Consistencia**: Clientes con >15 productos (sospechoso)
4. **Reconciliación**: Totales entre fact_rentabilidad_cliente y fact_rentabilidad_producto

---

## 📈 Vistas Analíticas Disponibles

| Vista | Descripción | Uso Principal |
|-------|-------------|---------------|
| `vw_cliente_360` | Vista integral del cliente | Análisis individual |
| `vw_rentabilidad_segmento` | KPIs por segmento comercial | Estrategia comercial |
| `vw_evolucion_saldos` | Tendencias temporales de saldos | Análisis de crecimiento |
| `vw_matriz_riesgo` | Análisis por riesgo y segmento | Gestión de riesgo |
| `vw_comportamiento_tc` | Transacciones de tarjetas | Análisis de uso |
| `vw_analisis_geografico` | Distribución por ubicación | Expansión territorial |
| `vw_rentabilidad_producto` | Rentabilidad por producto | Estrategia de productos |
| `vw_creditos_sistema` | Endeudamiento total del cliente | Evaluación crediticia |
| `vw_top_clientes_rentabilidad` | Ranking de mejores clientes | Fidelización |
| `vw_resumen_ejecutivo` | Dashboard de KPIs principales | Reporte directorio |

---

## 🔍 Queries de Negocio

### Operacionales (06_queries_negocio_fix.sql)
30 queries organizadas en 7 secciones:
1. **Análisis de Rentabilidad** (6 queries)
   - Ratio por segmento
   - Top clientes rentables
   - Evolución temporal
   - Pérdida esperada

2. **Análisis de Productos** (5 queries)
   - Adopción por segmento
   - Saldos promedio
   - Productos digitales
   - Tendencias de crecimiento

3. **Análisis de Riesgo** (4 queries)
   - Cartera atrasada por grupo
   - Morosidad por región
   - Exposición al default
   - Riesgo por edad

4. **Análisis de Clientes** (4 queries)
   - Perfil demográfico
   - Distribución geográfica
   - Digitalización
   - Segmentación por ingresos

5. **Análisis de Tarjetas de Crédito** (4 queries)
   - Tipos de transacciones
   - Compras por segmento
   - Uso de cajeros
   - Evolución de pagos

6. **Análisis del Sistema Financiero** (4 queries)
   - Créditos en otras entidades
   - Endeudamiento total
   - Morosidad externa
   - Distribución de productos

7. **Dashboards Ejecutivos** (3 queries)
   - KPIs principales
   - Comparación mensual
   - Cross-selling

### Estratégicos (07_querys_estrategicos.sql)
6 queries avanzadas para decisiones de directorio:

1. **Análisis de Cohortes**: Calidad de adquisición de clientes
2. **Retención de Alto Valor**: Fuga de clientes rentables
3. **ROI Digital**: Eficiencia de inversión en transformación digital
4. **Canibalización de Productos**: Competencia entre productos propios
5. **Riesgo Silencioso**: Clientes sobreendeudados con bajo perfil de riesgo aparente
6. **Oportunidades de Compra de Deuda**: Leads para campañas de consolidación

---

## 🎓 Notas para Presentación Académica

### Conceptos Clave a Mencionar

- **Star Schema**: Modelo dimensional con tabla de hechos central y dimensiones alrededor
- **Slowly Changing Dimensions (SCD)**: Manejo de cambios en dimensiones a lo largo del tiempo
- **Surrogate Keys**: Claves subrogadas auto-incrementales vs. claves de negocio
- **Granularidad**: Nivel de detalle de las tablas de hechos
- **ETL (Extract, Transform, Load)**: Proceso de extracción, transformación y carga
- **OLAP vs OLTP**: Online Analytical Processing vs. Online Transaction Processing
- **Data Quality**: Validaciones de calidad, consistencia e integridad de datos

### Métricas del Proyecto

- **Tablas de Staging**: 7
- **Dimensiones**: 8
- **Tablas de Hechos**: 4
- **Vistas Analíticas**: 10
- **Queries de Negocio**: 36 (30 operacionales + 6 estratégicos)
- **Sistema de Auditoría**: 3 tablas + 4 funciones + 3 vistas

### Fortalezas a Destacar

✅ Modelo dimensional completo (Star Schema)
✅ Separación clara de capas (Staging → DW → Vistas → Queries)
✅ Sistema de auditoría y logs integrado
✅ Validaciones de calidad de datos
✅ Queries realistas de negocio bancario
✅ Documentación completa
✅ Primary Keys en todas las tablas
✅ Foreign Keys documentadas (obligatorias vs opcionales)
✅ Encoding consistente (UTF-8)

---

## 🐛 Troubleshooting

### Error: "encoding UTF8 does not match locale"
**Solución**: Al crear la BD, especificar encoding:
```sql
CREATE DATABASE DataWareHouseIntNeg
    WITH ENCODING 'UTF8'
    LC_COLLATE='Spanish_Peru.1252'
    LC_CTYPE='Spanish_Peru.1252';
```

### Error: "relation does not exist"
**Causa**: No se ejecutó el script anterior en el orden correcto.
**Solución**: Verificar que el `search_path` esté configurado:
```sql
SET search_path TO bza_intelligence;
```

### Error: "duplicate key value violates unique constraint"
**Causa**: Intentando cargar datos duplicados.
**Solución**: Truncar tablas antes de recargar:
```sql
TRUNCATE TABLE nombre_tabla CASCADE;
```

### Archivos CSV no cargan correctamente
**Causa**: Encoding incorrecto (LATIN1 vs UTF-8).
**Solución**: Convertir archivos a UTF-8 o cambiar el parámetro ENCODING en 02_load_data_psql_copy.sql

---

## 📞 Soporte

Para consultas sobre el proyecto:
- Revisar comentarios en los archivos SQL
- Consultar las vistas de auditoría: `vw_monitor_etl`, `vw_ultimas_ejecuciones`
- Verificar logs de ejecución en tabla `log_etl`

---

## 📝 Licencia

Proyecto académico - Universidad Nacional de Ingeniería - Curso de Inteligencia de Negocios - 2025
