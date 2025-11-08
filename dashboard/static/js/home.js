// =====================================================
// HOME - RESUMEN EJECUTIVO
// =====================================================

// Importar funciones de utils
const utils = window.dashboardUtils;

// =====================================================
// CARGAR DATOS AL INICIAR
// =====================================================

document.addEventListener('DOMContentLoaded', async () => {
    try {
        await Promise.all([
            loadKPICards(),
            loadEvolucionSaldos(),
            loadRentabilidadSegmento(),
            loadDistribucionGeografica(),
            loadComposicionCartera(),
            loadTopClientes()
        ]);
    } catch (error) {
        console.error('Error loading dashboard:', error);
    }
});

// =====================================================
// KPI CARDS
// =====================================================

async function loadKPICards() {
    try {
        const data = await utils.fetchAPI('/resumen-ejecutivo');

        const kpiCardsHTML = `
            <!-- Total Clientes -->
            <div class="col-lg-2 col-md-4 col-sm-6">
                <div class="kpi-card info">
                    <i class="fas fa-users kpi-icon"></i>
                    <div class="kpi-label">Total Clientes</div>
                    <div class="kpi-value">${utils.formatNumber(data.total_clientes)}</div>
                    <div class="kpi-change positive">
                        <i class="fas fa-arrow-up"></i> Activos
                    </div>
                </div>
            </div>

            <!-- Margen Bruto -->
            <div class="col-lg-2 col-md-4 col-sm-6">
                <div class="kpi-card success">
                    <i class="fas fa-dollar-sign kpi-icon"></i>
                    <div class="kpi-label">Margen Bruto</div>
                    <div class="kpi-value">${utils.formatCompactNumber(data.margen_bruto_total)}</div>
                    <div class="kpi-change positive">
                        ${utils.formatCurrency(data.margen_bruto_total, 0)}
                    </div>
                </div>
            </div>

            <!-- Ratio Rentabilidad -->
            <div class="col-lg-2 col-md-4 col-sm-6">
                <div class="kpi-card info">
                    <i class="fas fa-percentage kpi-icon"></i>
                    <div class="kpi-label">Rentabilidad</div>
                    <div class="kpi-value">${utils.formatNumber(data.ratio_rentabilidad_promedio * 100, 2)}%</div>
                    <div class="kpi-change positive">
                        <i class="fas fa-arrow-up"></i> Ratio promedio
                    </div>
                </div>
            </div>

            <!-- Morosidad -->
            <div class="col-lg-2 col-md-4 col-sm-6">
                <div class="kpi-card ${data.porcentaje_mora_cartera > 5 ? 'danger' : 'warning'}">
                    <i class="fas fa-exclamation-circle kpi-icon"></i>
                    <div class="kpi-label">Morosidad</div>
                    <div class="kpi-value">${utils.formatPercentage(data.porcentaje_mora_cartera, 2)}</div>
                    <div class="kpi-change ${data.porcentaje_mora_cartera < 5 ? 'positive' : 'negative'}">
                        <i class="fas fa-${data.porcentaje_mora_cartera < 5 ? 'arrow-down' : 'arrow-up'}"></i>
                        ${utils.formatNumber(data.clientes_con_mora)} clientes
                    </div>
                </div>
            </div>

            <!-- Digitalización -->
            <div class="col-lg-2 col-md-4 col-sm-6">
                <div class="kpi-card success">
                    <i class="fas fa-mobile-alt kpi-icon"></i>
                    <div class="kpi-label">Digitalización</div>
                    <div class="kpi-value">${utils.formatPercentage(data.porcentaje_digitalizacion, 1)}</div>
                    <div class="kpi-change positive">
                        <i class="fas fa-arrow-up"></i> ${utils.formatNumber(data.clientes_digitales)} clientes
                    </div>
                </div>
            </div>

            <!-- Saldo Total -->
            <div class="col-lg-2 col-md-4 col-sm-6">
                <div class="kpi-card info">
                    <i class="fas fa-wallet kpi-icon"></i>
                    <div class="kpi-label">Saldo Total</div>
                    <div class="kpi-value">${utils.formatCompactNumber(data.saldo_total_general)}</div>
                    <div class="kpi-change positive">
                        ${utils.formatCurrency(data.saldo_total_general, 0)}
                    </div>
                </div>
            </div>
        `;

        document.getElementById('kpi-cards').innerHTML = kpiCardsHTML;
    } catch (error) {
        console.error('Error loading KPI cards:', error);
    }
}

// =====================================================
// EVOLUCIÓN MENSUAL DE SALDOS
// =====================================================

async function loadEvolucionSaldos() {
    try {
        const data = await utils.fetchAPI('/evolucion-saldos');

        const labels = data.map(item => utils.formatPeriodo(item.periodo));
        const captaciones = data.map(item => item.total_pasivos / 1000000); // Millones
        const colocaciones = data.map(item => item.total_activos / 1000000); // Millones

        const ctx = document.getElementById('chartEvolucionSaldos');

        new Chart(ctx, {
            type: 'line',
            data: {
                labels: labels,
                datasets: [
                    {
                        label: 'Captaciones (Millones)',
                        data: captaciones,
                        borderColor: utils.CHART_COLORS.success,
                        backgroundColor: 'rgba(22, 163, 74, 0.1)',
                        borderWidth: 3,
                        fill: true,
                        tension: 0.4
                    },
                    {
                        label: 'Colocaciones (Millones)',
                        data: colocaciones,
                        borderColor: utils.CHART_COLORS.primary,
                        backgroundColor: 'rgba(30, 58, 138, 0.1)',
                        borderWidth: 3,
                        fill: true,
                        tension: 0.4
                    }
                ]
            },
            options: {
                ...utils.CHART_OPTIONS_BASE,
                scales: {
                    y: {
                        beginAtZero: true,
                        ticks: {
                            callback: function(value) {
                                return 'S/ ' + value.toFixed(1) + 'M';
                            }
                        }
                    }
                },
                plugins: {
                    ...utils.CHART_OPTIONS_BASE.plugins,
                    tooltip: {
                        ...utils.CHART_OPTIONS_BASE.plugins.tooltip,
                        callbacks: {
                            label: function(context) {
                                return context.dataset.label + ': S/ ' + context.parsed.y.toFixed(2) + 'M';
                            }
                        }
                    }
                }
            }
        });
    } catch (error) {
        console.error('Error loading evolución saldos:', error);
    }
}

// =====================================================
// RENTABILIDAD POR SEGMENTO
// =====================================================

async function loadRentabilidadSegmento() {
    try {
        const data = await utils.fetchAPI('/rentabilidad-segmento');

        const labels = data.map(item => item.descripcion_segmento || `Segmento ${item.segmento_comercial}`);
        const valores = data.map(item => item.margen_bruto_total / 1000); // Miles

        const ctx = document.getElementById('chartRentabilidadSegmento');

        new Chart(ctx, {
            type: 'bar',
            data: {
                labels: labels,
                datasets: [{
                    label: 'Margen Bruto (Miles)',
                    data: valores,
                    backgroundColor: utils.generateColorPalette(data.length),
                    borderWidth: 0
                }]
            },
            options: {
                ...utils.CHART_OPTIONS_BASE,
                indexAxis: 'y', // Barras horizontales
                plugins: {
                    ...utils.CHART_OPTIONS_BASE.plugins,
                    legend: {
                        display: false
                    },
                    tooltip: {
                        ...utils.CHART_OPTIONS_BASE.plugins.tooltip,
                        callbacks: {
                            label: function(context) {
                                return 'S/ ' + context.parsed.x.toFixed(2) + 'K';
                            }
                        }
                    }
                },
                scales: {
                    x: {
                        beginAtZero: true,
                        ticks: {
                            callback: function(value) {
                                return 'S/ ' + value + 'K';
                            }
                        }
                    }
                }
            }
        });
    } catch (error) {
        console.error('Error loading rentabilidad segmento:', error);
    }
}

// =====================================================
// DISTRIBUCIÓN GEOGRÁFICA
// =====================================================

async function loadDistribucionGeografica() {
    try {
        const data = await utils.fetchAPI('/analisis-geografico');
        const top10 = data.slice(0, 10);

        const labels = top10.map(item => item.departamento);
        const valores = top10.map(item => item.total_clientes);

        const ctx = document.getElementById('chartDistribucionGeo');

        new Chart(ctx, {
            type: 'bar',
            data: {
                labels: labels,
                datasets: [{
                    label: 'Número de Clientes',
                    data: valores,
                    backgroundColor: utils.CHART_COLORS.info,
                    borderWidth: 0
                }]
            },
            options: {
                ...utils.CHART_OPTIONS_BASE,
                plugins: {
                    ...utils.CHART_OPTIONS_BASE.plugins,
                    legend: {
                        display: false
                    }
                },
                scales: {
                    y: {
                        beginAtZero: true
                    }
                }
            }
        });
    } catch (error) {
        console.error('Error loading distribución geográfica:', error);
    }
}

// =====================================================
// COMPOSICIÓN DE CARTERA
// =====================================================

async function loadComposicionCartera() {
    try {
        const data = await utils.fetchAPI('/evolucion-saldos');
        const ultimoPeriodo = data[data.length - 1];

        const labels = ['Préstamos Consumo', 'Tarjetas Crédito', 'Hipotecarios', 'Comerciales', 'Otros'];
        const valores = [
            (ultimoPeriodo.total_prestamos_consumo || 0) / 1000000,
            (ultimoPeriodo.total_tarjetas_credito || 0) / 1000000,
            (ultimoPeriodo.total_prestamos_hipotecario || 0) / 1000000,
            (ultimoPeriodo.total_prestamos_comerciales || 0) / 1000000,
            ((ultimoPeriodo.total_prestamos_vehicular || 0) + (ultimoPeriodo.total_activos || 0) * 0.1) / 1000000
        ];

        const ctx = document.getElementById('chartComposicionCartera');

        new Chart(ctx, {
            type: 'doughnut',
            data: {
                labels: labels,
                datasets: [{
                    data: valores,
                    backgroundColor: utils.generateColorPalette(5),
                    borderWidth: 2,
                    borderColor: '#fff'
                }]
            },
            options: {
                ...utils.CHART_OPTIONS_BASE,
                plugins: {
                    ...utils.CHART_OPTIONS_BASE.plugins,
                    tooltip: {
                        ...utils.CHART_OPTIONS_BASE.plugins.tooltip,
                        callbacks: {
                            label: function(context) {
                                const total = context.dataset.data.reduce((a, b) => a + b, 0);
                                const percentage = ((context.parsed / total) * 100).toFixed(1);
                                return context.label + ': S/ ' + context.parsed.toFixed(2) + 'M (' + percentage + '%)';
                            }
                        }
                    }
                }
            }
        });
    } catch (error) {
        console.error('Error loading composición cartera:', error);
    }
}

// =====================================================
// TOP CLIENTES
// =====================================================

async function loadTopClientes() {
    try {
        const data = await utils.fetchAPI('/top-clientes?limit=20');

        const tbody = document.querySelector('#tableTopClientes tbody');
        tbody.innerHTML = '';

        data.forEach((cliente, index) => {
            const row = `
                <tr>
                    <td>${index + 1}</td>
                    <td><strong>${cliente.codigo_cliente}</strong></td>
                    <td><span class="badge-custom badge-info">${cliente.segmento_comercial}</span></td>
                    <td>${cliente.edad} años</td>
                    <td>${cliente.departamento || '-'}</td>
                    <td><strong>${utils.formatCurrency(cliente.margen_bruto)}</strong></td>
                    <td>${utils.formatCurrency(cliente.saldo_total_general, 0)}</td>
                    <td>${cliente.cantidad_productos_pasivos + cliente.cantidad_productos_activos}</td>
                    <td><span class="badge-custom ${cliente.grupo_riesgo === 'NOR' ? 'badge-success' : 'badge-warning'}">${cliente.grupo_riesgo}</span></td>
                </tr>
            `;
            tbody.innerHTML += row;
        });

        // Inicializar DataTable
        utils.initDataTable('tableTopClientes', {
            order: [[5, 'desc']], // Ordenar por margen bruto descendente
            pageLength: 10
        });
    } catch (error) {
        console.error('Error loading top clientes:', error);
    }
}
