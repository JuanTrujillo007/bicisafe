const pool = require('../config/db');

const obtenerProgreso = async (req, res) => {
  const { id_usuario } = req.usuario;
  try {
    const { rows } = await pool.query(
      'SELECT * FROM vista_nivel_usuario WHERE id_usuario = $1',
      [id_usuario]
    );
    return res.json(rows[0] || {});
  } catch (err) {
    console.error('Error en obtenerProgreso:', err);
    return res.status(500).json({ error: 'Error al consultar el progreso de gamificación.' });
  }
};

// GET /api/v1/perfil
const obtenerPerfilCompleto = async (req, res) => {
  const { id_usuario } = req.usuario;

  try {
    const [usuarioRes, gamifRes, bicisRes, marcasRes] = await Promise.all([
      pool.query(
        `SELECT id_usuario, primer_nombre, segundo_nombre, primer_apellido,
                segundo_apellido, correo, telefono, fecha_registro
         FROM usuario
         WHERE id_usuario = $1`,
        [id_usuario]
      ),
      pool.query(
        'SELECT * FROM vista_nivel_usuario WHERE id_usuario = $1',
        [id_usuario]
      ),
      pool.query(
        `SELECT b.*, m.nombre_marca
         FROM bicicleta b
         LEFT JOIN catalogo_marca_bicicleta m ON b.id_marca = m.id_marca
         WHERE b.id_usuario = $1
         ORDER BY b.id_bicicleta DESC`,
        [id_usuario]
      ),
      pool.query('SELECT * FROM catalogo_marca_bicicleta ORDER BY id_marca ASC')
    ]);

    if (usuarioRes.rows.length === 0) {
      return res.status(404).json({ error: 'Usuario no encontrado.' });
    }

    let rutasRecientes = [];
    try {
      const rutasRes = await pool.query(
        'SELECT * FROM trayecto WHERE id_usuario = $1 ORDER BY id_trayecto DESC LIMIT 5',
        [id_usuario]
      );
      rutasRecientes = rutasRes.rows;
    } catch (_) {
      rutasRecientes = [];
    }

    return res.json({
      usuario: usuarioRes.rows[0],
      gamificacion: gamifRes.rows[0] || {},
      bicicletas: bicisRes.rows,
      marcas: marcasRes.rows,
      rutas: rutasRecientes
    });
  } catch (err) {
    console.error('Error en obtenerPerfilCompleto:', err);
    return res.status(500).json({ error: 'Error interno al cargar el perfil del ciclista.' });
  }
};

const guardarSuscripcionPush = async (req, res) => {
  res.status(501).json({ mensaje: 'Endpoint RF-25 listo para implementación' });
};

module.exports = { obtenerProgreso, obtenerPerfilCompleto, guardarSuscripcionPush };