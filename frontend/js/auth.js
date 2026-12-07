const formLogin = document.getElementById('form-login');
const formRegistro = document.getElementById('form-registro');

function mostrarAlerta(formulario, mensaje, tipo = 'danger') {
  const alertaPrevia = formulario.querySelector('.alert');
  if (alertaPrevia) alertaPrevia.remove();

  const alerta = document.createElement('div');
  alerta.className = `alert alert-${tipo} py-2 small mt-3 mb-0`;
  alerta.textContent = mensaje;
  formulario.appendChild(alerta);
}

// 1. Iniciar Sesión usando apiFetch (LocalStorage)
if (formLogin) {
  formLogin.addEventListener('submit', async (e) => {
    e.preventDefault();

    const correo = document.getElementById('login-correo').value.trim();
    const password = document.getElementById('login-password').value;

    try {
      const data = await apiFetch('/auth/login', {
        method: 'POST',
        body: JSON.stringify({ correo, password })
      });

      if (data.usuario) {
        localStorage.setItem('bicisafe_usuario', JSON.stringify(data.usuario));
      }

      window.location.href = 'perfil.html';
    } catch (error) {
      mostrarAlerta(formLogin, error.message || 'Credenciales incorrectas');
    }
  });
}

// 2. Registro de Ciclista usando apiFetch (LocalStorage)
if (formRegistro) {
  formRegistro.addEventListener('submit', async (e) => {
    e.preventDefault();

    const nombre = document.getElementById('reg-nombre').value.trim();
    const correo = document.getElementById('reg-correo').value.trim();
    const password = document.getElementById('reg-password').value;

    if (password.length < 8) {
      mostrarAlerta(formRegistro, 'La contraseña debe tener al menos 8 caracteres.');
      return;
    }

    try {
      const data = await apiFetch('/auth/registro', {
        method: 'POST',
        body: JSON.stringify({ nombre, correo, password })
      });

      if (data.usuario) {
        localStorage.setItem('bicisafe_usuario', JSON.stringify(data.usuario));
      }

      window.location.href = 'perfil.html';
    } catch (error) {
      mostrarAlerta(formRegistro, error.message || 'Error al registrar el usuario');
    }
  });
}