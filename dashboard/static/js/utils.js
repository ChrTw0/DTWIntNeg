// =====================================================
// UTILIDADES GENERALES
// =====================================================

// URLs relativas para que funcione desde cualquier IP (localhost o red externa)
const API_BASE_URL = '/api';
const API_ESTRATEGICOS_URL = '/api/estrategicos';

// =====================================================
// FETCH CON MANEJO DE ERRORES
// =====================================================

async function fetchAPI(endpoint) {
    try {
        showLoader();
        const response = await fetch(`${API_BASE_URL}${endpoint}`);

        if (!response.ok) {
            throw new Error(`HTTP error! status: ${response.status}`);
        }

        const data = await response.json();
        hideLoader();
        return data;
    } catch (error) {
        hideLoader();
        console.error('Error fetching data:', error);
        showError('Error al cargar los datos. Por favor, verifica que el servidor esté corriendo.');
        throw error;
    }
}

async function fetchEstrategicosAPI(endpoint) {
    try {
        showLoader();
        const response = await fetch(`${API_ESTRATEGICOS_URL}${endpoint}`);

        if (!response.ok) {
            throw new Error(`HTTP error! status: ${response.status}`);
        }

        const data = await response.json();
        hideLoader();
        return data;
    } catch (error) {
        hideLoader();
        console.error('Error fetching data:', error);
        showError('Error al cargar los datos estratégicos.');
        throw error;
    }
}

// =====================================================
// LOADERS Y MENSAJES
// =====================================================

function showLoader() {
    // Puedes personalizar esto con un spinner más elegante
    console.log('Loading...');
}

function hideLoader() {
    console.log('Loaded!');
}

function showError(message) {
    // Mostrar alerta de error
    const alertDiv = document.createElement('div');
    alertDiv.className = 'alert alert-danger alert-dismissible fade show';
    alertDiv.setAttribute('role', 'alert');
    alertDiv.innerHTML = `
        <strong>Error:</strong> ${message}
        <button type="button" class="btn-close" data-bs-dismiss="alert"></button>
    `;

    const container = document.querySelector('.container');
    if (container) {
        container.insertBefore(alertDiv, container.firstChild);

        // Auto-hide después de 5 segundos
        setTimeout(() => {
            alertDiv.remove();
        }, 5000);
    }
}

// =====================================================
// FORMATEO DE NÚMEROS
// =====================================================

function formatNumber(number, decimals = 0) {
    if (number === null || number === undefined) return '-';
    return new Intl.NumberFormat('es-PE', {
        minimumFractionDigits: decimals,
        maximumFractionDigits: decimals
    }).format(number);
}

function formatCurrency(number, decimals = 2) {
    if (number === null || number === undefined) return '-';
    return new Intl.NumberFormat('es-PE', {
        style: 'currency',
        currency: 'PEN',
        minimumFractionDigits: decimals,
        maximumFractionDigits: decimals
    }).format(number);
}

function formatPercentage(number, decimals = 2) {
    if (number === null || number === undefined) return '-';
    return `${formatNumber(number, decimals)}%`;
}

function formatCompactNumber(number) {
    if (number === null || number === undefined) return '-';

    if (Math.abs(number) >= 1000000) {
        return `${(number / 1000000).toFixed(1)}M`;
    } else if (Math.abs(number) >= 1000) {
        return `${(number / 1000).toFixed(1)}K`;
    }
    return formatNumber(number);
}

// =====================================================
// COLORES PARA GRÁFICOS
// =====================================================

const CHART_COLORS = {
    primary: '#1e3a8a',
    primaryLight: '#3b82f6',
    success: '#16a34a',
    successLight: '#22c55e',
    danger: '#dc2626',
    dangerLight: '#ef4444',
    warning: '#f59e0b',
    warningLight: '#fbbf24',
    info: '#0ea5e9',
    infoLight: '#38bdf8',
    gray: '#6b7280',
    dark: '#1f2937',
    light: '#f9fafb'
};

const CHART_PALETTE = [
    '#1e3a8a', // primary
    '#16a34a', // success
    '#f59e0b', // warning
    '#dc2626', // danger
    '#0ea5e9', // info
    '#8b5cf6', // purple
    '#ec4899', // pink
    '#14b8a6', // teal
    '#f97316', // orange
    '#06b6d4'  // cyan
];

function getColorByIndex(index) {
    return CHART_PALETTE[index % CHART_PALETTE.length];
}

function generateColorPalette(count) {
    const colors = [];
    for (let i = 0; i < count; i++) {
        colors.push(getColorByIndex(i));
    }
    return colors;
}

// =====================================================
// CONFIGURACIÓN COMÚN DE CHART.JS
// =====================================================

const CHART_OPTIONS_BASE = {
    responsive: true,
    maintainAspectRatio: false,
    plugins: {
        legend: {
            display: true,
            position: 'bottom',
            labels: {
                padding: 15,
                font: {
                    size: 12,
                    family: 'Inter'
                }
            }
        },
        tooltip: {
            backgroundColor: 'rgba(31, 41, 55, 0.95)',
            padding: 12,
            titleFont: {
                size: 14,
                weight: 'bold'
            },
            bodyFont: {
                size: 13
            },
            borderColor: 'rgba(255, 255, 255, 0.1)',
            borderWidth: 1
        }
    }
};

// =====================================================
// UTILIDADES DE FECHA
// =====================================================

function formatPeriodo(periodo) {
    if (!periodo || periodo.length !== 6) return periodo;

    const year = periodo.substring(0, 4);
    const month = parseInt(periodo.substring(4, 6));

    const monthNames = [
        'Enero', 'Febrero', 'Marzo', 'Abril', 'Mayo', 'Junio',
        'Julio', 'Agosto', 'Septiembre', 'Octubre', 'Noviembre', 'Diciembre'
    ];

    return `${monthNames[month - 1]} ${year}`;
}

// =====================================================
// UTILIDADES DE TABLA
// =====================================================

function initDataTable(tableId, options = {}) {
    const defaultOptions = {
        language: {
            url: '//cdn.datatables.net/plug-ins/1.13.7/i18n/es-ES.json'
        },
        pageLength: 10,
        order: [[0, 'asc']],
        responsive: true,
        dom: '<"row"<"col-sm-12 col-md-6"l><"col-sm-12 col-md-6"f>>rtip'
    };

    return $(`#${tableId}`).DataTable({
        ...defaultOptions,
        ...options
    });
}

// =====================================================
// UTILIDADES DE ANIMACIÓN
// =====================================================

function animateValue(element, start, end, duration = 1000) {
    const range = end - start;
    const increment = range / (duration / 16); // 60 FPS
    let current = start;

    const timer = setInterval(() => {
        current += increment;
        if ((increment > 0 && current >= end) || (increment < 0 && current <= end)) {
            current = end;
            clearInterval(timer);
        }
        element.textContent = formatNumber(current, 0);
    }, 16);
}

// =====================================================
// EXPORTAR FUNCIONES GLOBALES
// =====================================================

window.dashboardUtils = {
    fetchAPI,
    fetchEstrategicosAPI,
    formatNumber,
    formatCurrency,
    formatPercentage,
    formatCompactNumber,
    formatPeriodo,
    initDataTable,
    animateValue,
    CHART_COLORS,
    CHART_PALETTE,
    generateColorPalette,
    getColorByIndex,
    CHART_OPTIONS_BASE
};
