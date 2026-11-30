JavaScript
const API_URL = `http://${window.location.hostname}:3000/api/v1`;

function mostrarAlertaBici(mensaje, tipo = 'success') {
  const form = document.getElementById('form-bicicleta');
  const previa = form.querySelector('.alert');
  if (previa) previa.remove();

  const alerta = document.createElement('div');
  alerta.className = `alert alert-${tipo} py-2 small mt-3 mb-0`;
  alerta.textContent = mensaje;
  form.appendChild(alerta);
}

function renderizarBicicletas(bicicletas) {
  const lista = document.getElementById('lista-bicicletas');
  if (!bicicletas || bicicletas.length === 0) {
    lista.innerHTML = '<li class="list-group-item bg-transparent text-muted px-0">Aún no tienes bicicletas registradas.</li>';
    return;
  }

  lista.innerHTML = bicicletas
    .map(
      (b) => `
      <li class="list-group-item d-flex justify-content-between align-items-center bg-transparent px-0">
        <div>
          <strong>${b.nombre_marca || 'Bicicleta'} ${b.modelo || ''}</strong>
          <div class="text-muted">Color: ${b.color || 'N/A'} · Marco: <code>${b.numero_marco}</code></div>
        </div>
        <span class="badge bg-success-subtle text-success border border-success-subtle">Activa</span>
      </li>`
    )
    .join('');
}

function renderizarRutas(rutas) {
  const lista = document.getElementById('lista-rutas');
  if (!rutas || rutas.length === 0) return;

  lista.innerHTML = rutas
    .map((r, idx) => {
      const distanciaKm = r.distancia_metros ? (Number(r.distancia_metros) / 1000).toFixed(1) : '0.0';
      return `
        <li class="list-group-item d-flex justify-content-between align-items-center bg-transparent px-0">
          <span>Trayecto #${r.id_trayecto || idx + 1}</span>
          <span class="badge badge-esmeralda">${distanciaKm} km</span>
        </li>`;
    })
    .join('');
}

async function cargarPerfil() {
  try {
    const respuesta = await fetch(`${API_URL}/perfil`, {
      method: 'GET',
      credentials: 'include'
    });

    if (respuesta.status === 401) {
      localStorage.removeItem('bicisafe_usuario');
      window.location.href = 'login.html';
      return;
    }

    const data = await respuesta.json();
    if (!respuesta.ok) return;

    const u = data.usuario || {};
    const g = data.gamificacion || {};

    const nombreCompleto = [u.primer_nombre, u.segundo_nombre, u.primer_apellido, u.segundo_apellido]
      .filter(Boolean)
      .join(' ');

    document.getElementById('perfil-nombre').textContent = nombreCompleto || 'Ciclista';
    document.getElementById('perfil-correo').textContent = u.correo || '';

    const puntos = g.puntos_totales ?? g.puntos_acumulados ?? 0;
    const nivel = g.nombre_nivel || g.nivel || 'Ciclista Novato';
    const racha = g.racha_actual ?? g.racha_dias ?? 0;

    document.getElementById('perfil-puntos').textContent = `${puntos} pts`;
    document.getElementById('perfil-nivel').textContent = nivel;
    document.getElementById('perfil-racha-numero').textContent = `${racha} ${racha === 1 ? 'Día' : 'Días'}`;
    document.getElementById('perfil-racha-texto').textContent =
      racha > 0
        ? `Has completado ${racha} días seguidos usando ciclorrutas verificadas.`
        : 'Completa tu primer recorrido verificado para iniciar tu racha.';

    const selectMarca = document.getElementById('bici-marca');
    if (data.marcas && data.marcas.length > 0) {
      selectMarca.innerHTML =
        '<option value="">Selecciona una marca...</option>' +
        data.marcas
          .map((m) => `<option value="${m.id_marca}">${m.nombre_marca || m.nombre}</option>`)
          .join('');
    }

    renderizarBicicletas(data.bicicletas);
    renderizarRutas(data.rutas);
  } catch (error) {
    console.error('Error al cargar el perfil:', error);
  }
}

document.getElementById('form-bicicleta').addEventListener('submit', async (e) => {
  e.preventDefault();

  const id_marca = document.getElementById('bici-marca').value;
  const modelo = document.getElementById('bici-modelo').value.trim();
  const color = document.getElementById('bici-color').value.trim();
  const numero_marco = document.getElementById('bici-serial').value.trim().toUpperCase();

  try {
    const respuesta = await fetch(`${API_URL}/bicicletas`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      credentials: 'include',
      body: JSON.stringify({ id_marca, modelo, color, numero_marco })
    });

    const data = await respuesta.json();

    if (!respuesta.ok) {
      mostrarAlertaBici(data.error || 'No se pudo registrar la bicicleta.', 'danger');
      return;
    }

    mostrarAlertaBici('Bicicleta registrada y vinculada a tu perfil.', 'success');
    e.target.reset();
    cargarPerfil();
  } catch (error) {
    mostrarAlertaBici('Error de conexión con el servidor.', 'danger');
  }
});

document.getElementById('btn-salir').addEventListener('click', async () => {
  try {
    await fetch(`${API_URL}/auth/logout`, {
      method: 'POST',
      credentials: 'include'
    });
  } finally {
    localStorage.removeItem('bicisafe_usuario');
    window.location.href = 'login.html';
  }
});

cargarPerfil();