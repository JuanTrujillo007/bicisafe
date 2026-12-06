let mapReporte;
let markerReporte = null;
let coordsReporte = null;

document.addEventListener('DOMContentLoaded', async () => {
  // 1. Inicializar mini mapa de reportes
  const mapaElem = document.getElementById('map-reporte');
  if (mapaElem) {
    mapaElem.style.height = '200px';
    mapReporte = L.map('map-reporte').setView([4.741, -74.084], 13);
    L.tileLayer('https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png', { maxZoom: 19 }).addTo(mapReporte);

    mapReporte.on('click', (e) => {
      const { lat, lng } = e.latlng;
      coordsReporte = [lng, lat];
      document.getElementById('input-lat').value = lat.toFixed(6);
      document.getElementById('input-lon').value = lng.toFixed(6);

      if (markerReporte) mapReporte.removeLayer(markerReporte);
      markerReporte = L.marker([lat, lng]).addTo(mapReporte);
    });
  }

  // 2. Verificador de Hurto por Marco
  const formHurto = document.getElementById('form-consulta-hurto');
  if (formHurto) {
    formHurto.addEventListener('submit', async (e) => {
      e.preventDefault();
      const marco = document.getElementById('input-marco').value.trim();
      const resultadoDiv = document.getElementById('resultado-hurto');

      try {
        const res = await apiFetch(`/bicicletas/verificar/${encodeURIComponent(marco)}`);
        resultadoDiv.hidden = false;
        if (res.hurtada) {
          resultadoDiv.className = 'alert alert-danger small mb-0';
          resultadoDiv.innerHTML = `<i class="bi bi-exclamation-octagon-fill me-1"></i><strong>¡Alerta!</strong> Esta bicicleta está reportada como HURTADA.`;
        } else {
          resultadoDiv.className = 'alert alert-success small mb-0';
          resultadoDiv.innerHTML = `<i class="bi bi-check-circle-fill me-1"></i>Sin reportes de hurto activos en el sistema.`;
        }
      } catch (err) {
        resultadoDiv.hidden = false;
        resultadoDiv.className = 'alert alert-warning small mb-0';
        resultadoDiv.textContent = err.message;
      }
    });
  }

  // 3. Enviar nuevo reporte ciudadano
  const formReporte = document.getElementById('form-reporte');
  if (formReporte) {
    formReporte.addEventListener('submit', async (e) => {
      e.preventDefault();
      if (!coordsReporte) {
        alert('Por favor haz clic en el mini mapa para marcar la ubicación del incidente.');
        return;
      }

      const payload = {
        id_tipo_incidente: parseInt(document.getElementById('select-tipo-incidente').value),
        descripcion: document.getElementById('input-descripcion').value.trim(),
        latitud: coordsReporte[1],
        longitud: coordsReporte[0]
      };

      try {
        await apiFetch('/reportes', { method: 'POST', body: payload });
        alert('Reporte publicado exitosamente.');
        formReporte.reset();
        if (markerReporte) mapReporte.removeLayer(markerReporte);
        coordsReporte = null;
        cargarReportes();
      } catch (err) {
        alert(err.message);
      }
    });
  }

  cargarReportes();
});

async function cargarReportes() {
  const lista = document.getElementById('lista-reportes');
  if (!lista) return;

  try {
    const reportes = await apiFetch('/reportes');
    if (!reportes || reportes.length === 0) {
      lista.innerHTML = '<p class="text-muted small">No hay reportes activos en este momento.</p>';
      return;
    }

    lista.innerHTML = reportes.map(r => `
      <div class="list-group-item px-0 py-3">
        <div class="d-flex w-100 justify-content-between">
          <h5 class="mb-1 h6 fw-bold text-danger"><i class="bi bi-exclamation-triangle-fill me-1"></i>${r.tipo_incidente || 'Incidente vial'}</h5>
          <small class="text-muted">${new Date(r.fecha_creacion).toLocaleDateString()}</small>
        </div>
        <p class="mb-1 small">${r.descripcion}</p>
      </div>
    `).join('');
  } catch (err) {
    lista.innerHTML = '<p class="text-danger small">Error cargando reportes recientes.</p>';
  }
}