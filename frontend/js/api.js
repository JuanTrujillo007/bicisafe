// --- MOTOR DE SIMULACIÓN CON LOCALSTORAGE PARA BICISAFE ---

// Inicializar datos por defecto en localStorage si están vacíos
if (!localStorage.getItem('bicisafe_usuarios')) {
  localStorage.setItem('bicisafe_usuarios', JSON.stringify([
    { id_usuario: 1, primer_nombre: "Andrés", primer_apellido: "Pinzón", correo: "andres@bicisafe.com", password: "12345678", id_rol: 1 }
  ]));
}
if (!localStorage.getItem('bicisafe_bicicletas')) {
  localStorage.setItem('bicisafe_bicicletas', JSON.stringify([
    { id_bicicleta: 1, id_usuario: 1, id_marca: 1, modelo: "MTB Rígida", color: "Negro/Verde", numero_marco: "WTU123456", reportada_hurtada: false }
  ]));
}
if (!localStorage.getItem('bicisafe_reportes')) {
  localStorage.setItem('bicisafe_reportes', JSON.stringify([
    { id_reporte: 1, id_tipo_incidente: 2, descripcion: "Punto crítico de hurto en ciclorruta de Suba", fecha_creacion: new Date().toISOString(), tipo_incidente: "Punto crítico de inseguridad" }
  ]));
}

// Función helper que reemplaza al fetch real y procesa todo con localStorage
async function apiFetch(endpoint, options = {}) {
  const method = options.method || 'GET';
  let body = null;
  
  if (options.body) {
    try {
      body = typeof options.body === 'string' ? JSON.parse(options.body) : options.body;
    } catch (e) {
      body = options.body;
    }
  }

  // Simular pequeña pausa de red (100ms) para realismo
  await new Promise(resolve => setTimeout(resolve, 100));

  // 1. AUTENTICACIÓN: REGISTRO
  if (endpoint === '/auth/registro' && method === 'POST') {
    const usuarios = JSON.parse(localStorage.getItem('bicisafe_usuarios'));
    const existe = usuarios.find(u => u.correo.toLowerCase() === body.correo.trim().toLowerCase());
    if (existe) throw new Error('Este correo ya está registrado en BiciSafe.');

    const nuevoUsuario = {
      id_usuario: usuarios.length + 1,
      primer_nombre: body.nombre.split(' ')[0],
      primer_apellido: body.nombre.split(' ')[1] || 'Usuario',
      correo: body.correo.trim().toLowerCase(),
      password: body.password,
      id_rol: 1
    };
    usuarios.push(nuevoUsuario);
    localStorage.setItem('bicisafe_usuarios', JSON.stringify(usuarios));
    localStorage.setItem('bicisafe_sesion', JSON.stringify(nuevoUsuario));
    return { mensaje: 'Cuenta creada exitosamente.', usuario: nuevoUsuario };
  }

  // 2. AUTENTICACIÓN: LOGIN
  if (endpoint === '/auth/login' && method === 'POST') {
    const usuarios = JSON.parse(localStorage.getItem('bicisafe_usuarios'));
    const usuario = usuarios.find(u => u.correo.toLowerCase() === body.correo.trim().toLowerCase() && u.password === body.password);
    if (!usuario) throw new Error('Correo o contraseña incorrectos.');

    localStorage.setItem('bicisafe_sesion', JSON.stringify(usuario));
    return { mensaje: 'Sesión iniciada correctamente.', usuario };
  }

  // 3. CERRAR SESIÓN
  if (endpoint === '/auth/logout' && method === 'POST') {
    localStorage.removeItem('bicisafe_sesion');
    return { mensaje: 'Sesión cerrada correctamente.' };
  }

  // 4. OBTENER PERFIL
  if (endpoint === '/perfil' && method === 'GET') {
    const sesion = JSON.parse(localStorage.getItem('bicisafe_sesion'));
    if (!sesion) throw new Error('No hay sesión activa.');
    const bicicletas = JSON.parse(localStorage.getItem('bicisafe_bicicletas')).filter(b => b.id_usuario === sesion.id_usuario);
    return { usuario: sesion, bicicletas, gamificacion: { racha_actual: 5, puntos: 120 } };
  }

  // 5. REGISTRAR BICICLETA
  if (endpoint === '/bicicletas' && method === 'POST') {
    const sesion = JSON.parse(localStorage.getItem('bicisafe_sesion'));
    if (!sesion) throw new Error('Inicia sesión para registrar una bicicleta.');
    const bicis = JSON.parse(localStorage.getItem('bicisafe_bicicletas'));
    
    const marcoLimpio = body.numero_marco.trim().toUpperCase();
    if (bicis.some(b => b.numero_marco === marcoLimpio)) {
      throw new Error('Ese número de marco ya está registrado.');
    }

    const nuevaBici = {
      id_bicicleta: bicis.length + 1,
      id_usuario: sesion.id_usuario,
      id_marca: Number(body.id_marca),
      modelo: body.modelo || 'Genérico',
      color: body.color || 'No especificado',
      numero_marco: marcoLimpio,
      reportada_hurtada: false
    };
    bicis.push(nuevaBici);
    localStorage.setItem('bicisafe_bicicletas', JSON.stringify(bicis));
    return { mensaje: 'Bicicleta registrada exitosamente.', bicicleta: nuevaBici };
  }

  // 6. VERIFICAR HURTO DE MARCO
  if (endpoint.startsWith('/bicicletas/verificar/') && method === 'GET') {
    const marco = endpoint.split('/').pop().trim().toUpperCase();
    const bicis = JSON.parse(localStorage.getItem('bicisafe_bicicletas'));
    const encontrada = bicis.find(b => b.numero_marco === marco);
    if (encontrada && encontrada.reportada_hurtada) {
      return { hurtada: true, numero_marco: encontrada.numero_marco };
    }
    return { hurtada: false };
  }

  // 7. LISTAR REPORTES
  if (endpoint === '/reportes' && method === 'GET') {
    return JSON.parse(localStorage.getItem('bicisafe_reportes'));
  }

  // 8. CREAR REPORTE
  if (endpoint === '/reportes' && method === 'POST') {
    const reportes = JSON.parse(localStorage.getItem('bicisafe_reportes'));
    
    const tipos = { 1: "Hueco o daño vial", 2: "Punto crítico de inseguridad", 3: "Iluminación deficiente", 4: "Obstrucción" };
    
    const nuevoReporte = {
      id_reporte: reportes.length + 1,
      id_tipo_incidente: body.id_tipo_incidente,
      tipo_incidente: tipos[body.id_tipo_incidente] || "Novedad vial",
      descripcion: body.descripcion,
      latitud: body.latitud,
      longitud: body.longitud,
      fecha_creacion: new Date().toISOString()
    };
    reportes.unshift(nuevoReporte);
    localStorage.setItem('bicisafe_reportes', JSON.stringify(reportes));
    return nuevoReporte;
  }

  // 9. MAPAS: CAPAS
  if (endpoint === '/mapas/capas' && method === 'GET') {
    return [
      { id_capa: 1, nombre: "Ciclorrutas Principales", tipo: "LineString" },
      { id_capa: 2, nombre: "Puntos de Atención Vial", tipo: "Point" }
    ];
  }

  // 10. CALCULAR RUTA (Simulación geométrica GeoJSON)
  if (endpoint === '/rutas/calcular' && method === 'POST') {
    return {
      distancia_km: 4.85,
      riesgo_promedio: body.modo === 'SEGURA' ? 0.12 : 0.85,
      geojson: {
        type: "Feature",
        geometry: {
          type: "LineString",
          coordinates: [
            [body.origenLon, body.origenLat],
            [(body.origenLon + body.destinoLon) / 2, (body.origenLat + body.destinoLat) / 2],
            [body.destinoLon, body.destinoLat]
          ]
        }
      }
    };
  }

  throw new Error(`Endpoint no simulado: ${endpoint}`);
}

// Actualizar botón de navegación según la sesión en localStorage
document.addEventListener('DOMContentLoaded', () => {
  const usuarioSesion = localStorage.getItem('bicisafe_sesion');
  const btnLogin = document.getElementById('btn-nav-login');
  if (usuarioSesion && btnLogin) {
    btnLogin.textContent = 'Mi Perfil';
    btnLogin.href = 'perfil.html';
    btnLogin.classList.replace('btn-success', 'btn-outline-light');
  }

  // Lógica global del botón de Tema Claro / Oscuro
  const btnToggleTheme = document.getElementById('btn-toggle-theme');
  const iconoTheme = document.getElementById('icono-theme');
  const htmlElement = document.documentElement;

  const temaGuardado = localStorage.getItem('bicisafe_theme') || 'light';
  if (temaGuardado === 'dark') {
    htmlElement.setAttribute('data-theme', 'dark');
    if (iconoTheme) iconoTheme.className = 'bi bi-sun-fill text-warning';
  }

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