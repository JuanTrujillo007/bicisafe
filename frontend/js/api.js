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


// Lógica botón de Tema Claro / Oscuro en todas las páginas
document.addEventListener('DOMContentLoaded', () => {
  const btnToggleTheme = document.getElementById('btn-toggle-theme');
  const iconoTheme = document.getElementById('icono-theme');
  const htmlElement = document.documentElement;

  // Cargar tema guardado en localStorage al abrir cualquier página
  const temaGuardado = localStorage.getItem('bicisafe_theme') || 'light';
  if (temaGuardado === 'dark') {
    htmlElement.setAttribute('data-theme', 'dark');
    if (iconoTheme) {
      iconoTheme.className = 'bi bi-sun-fill text-warning';
    }
  }

  // Cambiar el tema al hacer clic en el botón de la barra de navegación
  if (btnToggleTheme) {
    btnToggleTheme.addEventListener('click', () => {
      const temaActual = htmlElement.getAttribute('data-theme');
      if (temaActual === 'dark') {
        htmlElement.removeAttribute('data-theme');
        localStorage.setItem('bicisafe_theme', 'light');
        if (iconoTheme) iconoTheme.className = 'bi bi-moon-fill';
      } else {
        htmlElement.setAttribute('data-theme', 'dark');
        localStorage.setItem('bicisafe_theme', 'dark');
        if (iconoTheme) iconoTheme.className = 'bi bi-sun-fill text-warning';
      }
    });
  }
});