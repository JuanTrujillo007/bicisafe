document.addEventListener('DOMContentLoaded', async () => {
  // 1. Cargar datos del perfil y bicicletas desde el LocalStorage a través de apiFetch
  try {
    const data = await apiFetch('/perfil', { method: 'GET' });
    
    // Rellenar datos del usuario
    if (data.usuario) {
      const nombreElem = document.getElementById('nombre-usuario');
      const correoElem = document.getElementById('correo-usuario');
      if (nombreElem) nombreElem.textContent = `${data.usuario.primer_nombre} ${data.usuario.primer_apellido}`;
      if (correoElem) correoElem.textContent = data.usuario.correo;
    }

    // Rellenar estadísticas o racha si existen en la vista
    if (data.gamificacion) {
      const rachaElem = document.getElementById('racha-numero');
      if (rachaElem) rachaElem.textContent = data.gamificacion.racha_actual || 0;
    }

    // Rellenar listado de bicicletas registradas
    const contenedorBicis = document.getElementById('lista-bicicletas');
    if (contenedorBicis) {
      if (data.bicicletas && data.bicicletas.length > 0) {
        contenedorBicis.innerHTML = data.bicicletas.map(b => `
          <div class="card mb-3 bicisafe-card p-3">
            <div class="d-flex justify-content-between align-items-center">
              <div>
                <h5 class="h6 fw-bold mb-1"><i class="bi bi-bicycle text-success me-2"></i>${b.modelo || 'Bicicleta'}</h5>
                <p class="small text-muted mb-0">Marco: <strong>${b.numero_marco}</strong> | Color: ${b.color || 'No especificado'}</p>
              </div>
              <span class="badge ${b.reportada_hurtada ? 'bg-danger' : 'bg-success'}">
                ${b.reportada_hurtada ? 'Reportada Hurtada' : 'Segura'}
              </span>
            </div>
          </div>
        `).join('');
      } else {
        contenedorBicis.innerHTML = '<p class="text-muted small">No tienes bicicletas registradas todavía.</p>';
      }
    }

  } catch (err) {
    console.error('Error cargando perfil:', err);
    // Si no hay sesión activa, redirigir al login
    window.location.href = 'login.html';
  }

  // 2. Cargar marcas en el selector del formulario de registro de bicicletas
  const selectMarca = document.getElementById('select-marca');
  if (selectMarca) {
    // Marcas simuladas locales para evitar que se quede cargando infinito
    const marcasLocales = [
      { id_marca: 1, nombre: 'Specialized' },
      { id_marca: 2, nombre: 'Trek' },
      { id_marca: 3, nombre: 'Giant' },
      { id_marca: 4, nombre: 'Scott' },
      { id_marca: 5, nombre: 'Cannondale' },
      { id_marca: 6, nombre: 'Otra / Genérica' }
    ];

    selectMarca.innerHTML = '<option value="" selected disabled>Selecciona una marca...</option>' + 
      marcasLocales.map(m => `<option value="${m.id_marca}">${m.nombre}</option>`).join('');
  }

  // 3. Manejar el formulario de registrar nueva bicicleta
  const formBici = document.getElementById('form-registrar-bicicleta');
  if (formBici) {
    formBici.addEventListener('submit', async (e) => {
      e.preventDefault();
      
      const payload = {
        id_marca: document.getElementById('select-marca').value,
        modelo: document.getElementById('input-modelo').value.trim(),
        color: document.getElementById('input-color').value.trim(),
        numero_marco: document.getElementById('input-marco').value.trim()
      };

      try {
        await apiFetch('/bicicletas', {
          method: 'POST',
          body: JSON.stringify(payload)
        });
        alert('¡Bicicleta registrada exitosamente!');
        location.reload(); // Recargar para verla en la lista
      } catch (err) {
        alert(err.message || 'Error al registrar la bicicleta.');
      }
    });
  }

  // 4. Botón Cerrar Sesión
  const btnLogout = document.getElementById('btn-logout');
  if (btnLogout) {
    btnLogout.addEventListener('click', async () => {
      await apiFetch('/auth/logout', { method: 'POST' });
      localStorage.removeItem('bicisafe_usuario');
      window.location.href = 'login.html';
    });
  }
});