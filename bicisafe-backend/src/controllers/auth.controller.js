const bcrypt = require('bcrypt');
const jwt = require('jsonwebtoken');
const pool = require('../config/db');

const OPCIONES_COOKIE = {
  httpOnly: true,
  secure: process.env.NODE_ENV === 'production',
  sameSite: 'lax',
  maxAge: 7 * 24 * 60 * 60 * 1000 // 7 días
};

function generarToken(usuario) {
  return jwt.sign(
    {
      id_usuario: usuario.id_usuario,
      correo: usuario.correo,
      id_rol: usuario.id_rol,
      primer_nombre: usuario.primer_nombre,
      primer_apellido: usuario.primer_apellido
    },
    process.env.JWT_SECRET,
    { expiresIn: '7d' }
  );
}

// POST /api/v1/auth/registro (RF-01)
const registrarUsuario = async (req, res) => {
  const { nombre, correo, password, telefono } = req.body;

  if (!nombre || !correo || !password) {
    return res.status(400).json({ error: 'Nombre, correo y contraseña obligaorios.' });
  }

  if (password.length < 8) {
    return res.status(400).json({ error: 'La contraseña debe tener al menos 8 caracteres.' });
  }

  const partesNombre = nombre.trim().split(/\s+/);
  if (partesNombre.length < 2) {
    return res.status(400).json({ error: 'Ingresa tu nombre y al menos un apellido.' });
  }

  const primerNombre = partesNombre[0];
  const segundoNombre = partesNombre.length > 2 ? partesNombre[1] : null;
  const primerApellido = partesNombre.length > 2 ? partesNombre[2] : partesNombre[1];
  const segundoApellido = partesNombre.length > 3 ? partesNombre.slice(3).join(' ') : null;
  const correoNormalizado = correo.trim().toLowerCase();

  const client = await pool.connect();

  try {
    await client.query('BEGIN');

    const existe = await client.query(
      'SELECT id_usuario FROM usuario WHERE LOWER(correo) = $1',
      [correoNormalizado]
    );

    if (existe.rows.length > 0) {
      await client.query('ROLLBACK');
      return res.status(409).json({ error: 'Este correo ya está registrado en BiciSafe.' });
    }

    const contrasenaCifrada = await bcrypt.hash(password, 12);

    const insertUsuario = await client.query(
      `INSERT INTO usuario (
        primer_nombre, segundo_nombre, primer_apellido, segundo_apellido,
        telefono, correo, contrasena_cifrada, id_rol, id_estado, fecha_ultimo_acceso
      ) VALUES ($1, $2, $3, $4, $5, $6, $7, 1, 1, CURRENT_TIMESTAMP)
      RETURNING id_usuario, primer_nombre, primer_apellido, correo, id_rol`,
      [
        primerNombre,
        segundoNombre,
        primerApellido,
        segundoApellido,
        telefono || null,
        correoNormalizado,
        contrasenaCifrada
      ]
    );

    const nuevoUsuario = insertUsuario.rows[0];

    // Inicializar gamificación y preferencias de mapa para mantener integridad en INNER JOINs
    await client.query(
      'INSERT INTO gamificacion (id_usuario) VALUES ($1)',
      [nuevoUsuario.id_usuario]
    );

    await client.query(
      'INSERT INTO preferencia_mapa (id_usuario) VALUES ($1)',
      [nuevoUsuario.id_usuario]
    );

    await client.query('COMMIT');

    const token = generarToken(nuevoUsuario);
    res.cookie('bicisafe_token', token, OPCIONES_COOKIE);

    return res.status(201).json({
      mensaje: 'Cuenta creada exitosamente.',
      usuario: nuevoUsuario
    });
  } catch (err) {
    await client.query('ROLLBACK');
    console.error('Error en registrarUsuario:', err);
    return res.status(500).json({ error: 'Error interno al registrar el usuario.' });
  } finally {
    client.release();
  }
};

// POST /api/v1/auth/login (RF-02)
const iniciarSesion = async (req, res) => {
  const { correo, password } = req.body;

  if (!correo || !password) {
    return res.status(400).json({ error: 'Ingresa tu correo y contraseña.' });
  }

  try {
    const resultado = await pool.query(
      `SELECT id_usuario, primer_nombre, primer_apellido, correo,
              contrasena_cifrada, id_rol, id_estado
       FROM usuario
       WHERE LOWER(correo) = $1`,
      [correo.trim().toLowerCase()]
    );

    if (resultado.rows.length === 0) {
      return res.status(401).json({ error: 'Correo o contraseña incorrectos.' });
    }

    const usuario = resultado.rows[0];

    if (usuario.id_estado !== 1) {
      return res.status(403).json({ error: 'Tu cuenta se encuentra suspendida o inactiva.' });
    }

    const passwordValida = await bcrypt.compare(password, usuario.contrasena_cifrada);
    if (!passwordValida) {
      return res.status(401).json({ error: 'Correo o contraseña incorrectos.' });
    }

    await pool.query(
      'UPDATE usuario SET fecha_ultimo_acceso = CURRENT_TIMESTAMP WHERE id_usuario = $1',
      [usuario.id_usuario]
    );

    await pool.query(
      `INSERT INTO log_auditoria (id_usuario, id_tipo_accion, tabla_afectada, id_registro_afectado, detalle_cambio, direccion_ip)
       VALUES ($1, 1, 'usuario', $1, 'Inicio de sesion exitoso', $2)`,
      [usuario.id_usuario, req.ip || null]
    );

    const token = generarToken(usuario);
    res.cookie('bicisafe_token', token, OPCIONES_COOKIE);

    return res.json({
      mensaje: 'Sesión iniciada correctamente.',
      usuario: {
        id_usuario: usuario.id_usuario,
        primer_nombre: usuario.primer_nombre,
        primer_apellido: usuario.primer_apellido,
        correo: usuario.correo,
        id_rol: usuario.id_rol
      }
    });
  } catch (err) {
    console.error('Error en iniciarSesion:', err);
    return res.status(500).json({ error: 'Error interno al iniciar sesión.' });
  }
};

// POST /api/v1/bicicletas (RF-03 - Protegida con verificarSesion)
// POST /api/v1/bicicletas (RF-03 - Protegida con verificarSesion)
const registrarBicicleta = async (req, res) => {
  const idUsuario = req.usuario.id_usuario;
  const { id_marca, modelo, color, numero_marco, url_fotografia } = req.body;

  if (!id_marca || !numero_marco) {
    return res.status(400).json({ error: 'La marca y el número de marco son obligatorios.' });
  }

  try {
    const resultado = await pool.query(
      `INSERT INTO bicicleta (id_usuario, id_marca, modelo, color, numero_marco, url_fotografia)
       VALUES ($1, $2, $3, $4, UPPER(TRIM($5)), $6)
       RETURNING *`,
      [
        idUsuario,
        Number(id_marca),
        modelo || null,
        color || null,
        numero_marco,
        url_fotografia || null
      ]
    );

    return res.status(201).json({
      mensaje: 'Bicicleta registrada exitosamente.',
      bicicleta: resultado.rows[0]
    });
  } catch (err) {
    if (err.code === '23505') {
      return res.status(409).json({ error: 'Ese número de marco ya está registrado.' });
    }
    if (err.code === '23503') {
      return res.status(400).json({ error: 'La marca seleccionada no es válida.' });
    }
    console.error('Error en registrarBicicleta:', err);
    return res.status(500).json({ error: 'Error interno al registrar la bicicleta.' });
  }
};
const cerrarSesion = (req, res) => {
  res.clearCookie('bicisafe_token', {
    httpOnly: true,
    secure: process.env.NODE_ENV === 'production',
    sameSite: 'lax'
  });
  return res.json({ mensaje: 'Sesión cerrada correctamente.' });
};
module.exports = { registrarUsuario, iniciarSesion, cerrarSesion, registrarBicicleta };