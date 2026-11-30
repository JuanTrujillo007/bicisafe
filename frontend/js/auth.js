const API_URL = `http://${window.location.hostname}:3000/api/v1`;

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

// 1. Iniciar Sesión -> POST /api/v1/auth/login
if (formLogin) {
  formLogin.addEventListener('submit', async (e) => {
    e.preventDefault();

    const correo = document.getElementById('login-correo').value.trim();
    const password = document.getElementById('login-password').value;

    try {
      const respuesta = await fetch(`${API_URL}/auth/login`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        credentials: 'include',
        body: JSON.stringify({ correo, password })
      });

      const data = await respuesta.json();

      if (!respuesta.ok) {
        mostrarAlerta(formLogin, data.error || 'Credenciales incorrectas');
        return;
      }

      if (data.usuario) {
        localStorage.setItem('bicisafe_usuario', JSON.stringify(data.usuario));
      }

      window.location.href = 'perfil.html';
    } catch (error) {
      mostrarAlerta(formLogin, 'No se pudo conectar con el servidor de BiciSafe.');
    }
  });
}

// 2. Registro de Ciclista -> POST /api/v1/auth/registro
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
      const respuesta = await fetch(`${API_URL}/auth/registro`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        credentials: 'include',
        body: JSON.stringify({ nombre, correo, password })
      });

      const data = await respuesta.json();

      if (!respuesta.ok) {
        mostrarAlerta(formRegistro, data.error || 'Error al registrar el usuario');
        return;
      }

      if (data.usuario) {
        localStorage.setItem('bicisafe_usuario', JSON.stringify(data.usuario));
      }

      window.location.href = 'perfil.html';
    } catch (error) {
      mostrarAlerta(formRegistro, 'No se pudo conectar con el servidor de BiciSafe.');
    }
  });
}