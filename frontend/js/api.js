const API_BASE = `http://${window.location.hostname}:3000/api/v1`;

async function apiFetch(endpoint, options = {}) {
  const defaultOptions = {
    credentials: 'include',
    headers: { 'Content-Type': 'application/json' },
    ...options
  };
  if (options.body && typeof options.body === 'object') {
    defaultOptions.body = JSON.stringify(options.body);
  }
  const response = await fetch(`${API_BASE}${endpoint}`, defaultOptions);
  const data = await response.json().catch(() => ({}));
  if (!response.ok) throw new Error(data.error || 'Error en la petición al servidor.');
  return data;
}

// Actualizar botón de login si existe sesión guardada en localStorage
document.addEventListener('DOMContentLoaded', () => {
  const usuario = localStorage.getItem('bicisafe_usuario');
  const btnLogin = document.getElementById('btn-nav-login');
  if (usuario && btnLogin) {
    btnLogin.textContent = 'Mi Perfil';
    btnLogin.href = 'perfil.html';
    btnLogin.classList.replace('btn-success', 'btn-outline-light');
  }
});