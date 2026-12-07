let map;
let origenCoords = null;
let destinoCoords = null;
let rutaLayer = null;
let puntoSeleccionando = 'origen'; // 'origen' o 'destino'

document.addEventListener('DOMContentLoaded', async () => {
  // Inicializar mapa centrado en Suba, Bogotá
  map = L.map('map').setView([4.741, -74.084], 14);

  // CORREGIDO: Se usa .addTo(map) en lugar de .addTo(mapa)
 L.tileLayer('https://tile.openstreetmap.org/{z}/{x}/{y}.png', {
    maxZoom: 19,
    attribution: '&copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a> contributors'
  }).addTo(map);

  // Clic en el mapa para asignar origen o destino interactivamente
  map.on('click', (e) => {
    const { lat, lng } = e.latlng;
    if (puntoSeleccionando === 'origen') {
      origenCoords = [lng, lat];
      document.getElementById('input-origen').value = `${lat.toFixed(5)}, ${lng.toFixed(5)}`;
      puntoSeleccionando = 'destino';
    } else {
      destinoCoords = [lng, lat];
      document.getElementById('input-destino').value = `${lat.toFixed(5)}, ${lng.toFixed(5)}`;
      puntoSeleccionando = 'origen';
    }
  });

  // Cargar capas geográficas
  try {
    const capas = await apiFetch('/mapas/capas');
    const contenedorCapas = document.getElementById('contenedor-capas');
    if (capas && capas.length > 0) {
      contenedorCapas.innerHTML = '<legend class="h6 fw-bold mb-2">Capas del mapa</legend>';
      capas.forEach((capa, idx) => {
        contenedorCapas.innerHTML += `
          <div class="form-check">
            <input class="form-check-input" type="checkbox" id="capa-${idx}">
            <label class="form-check-label small" for="capa-${idx}">${capa.nombre || 'Capa ' + idx}</label>
          </div>`;
      });
    } else {
      contenedorCapas.innerHTML = '<p class="text-muted small mb-0">No hay capas adicionales registradas.</p>';
    }
  } catch (err) {
    console.error('Error cargando capas:', err);
  }

  // Manejar cálculo de ruta
  const formRuta = document.getElementById('form-ruta');
  if (formRuta) {
    formRuta.addEventListener('submit', async (e) => {
      e.preventDefault();
      const modo = document.getElementById('select-modo').value;

      if (!origenCoords || !destinoCoords) {
        alert('Por favor selecciona el origen y el destino haciendo clic en el mapa.');
        return;
      }

      try {
        const payload = {
          origenLon: origenCoords[0],
          origenLat: origenCoords[1],
          destinoLon: destinoCoords[0],
          destinoLat: destinoCoords[1],
          modo: modo
        };

        const resultado = await apiFetch('/rutas/calcular', {
          method: 'POST',
          body: payload
        });

        if (rutaLayer) map.removeLayer(rutaLayer);

        if (resultado.geojson) {
          rutaLayer = L.geoJSON(resultado.geojson, {
            style: { color: modo === 'SEGURA' ? '#198754' : '#0dcaf0', weight: 5 }
          }).addTo(map);

          map.fitBounds(rutaLayer.getBounds());
        }

        document.getElementById('dato-distancia').textContent = `${Number(resultado.distancia_km || 0).toFixed(2)} km`;
        document.getElementById('dato-riesgo').textContent = Number(resultado.riesgo_promedio || 0).toFixed(2);
        document.getElementById('resumen-ruta').hidden = false;

      } catch (err) {
        alert(err.message);
      }
    });
  }
});