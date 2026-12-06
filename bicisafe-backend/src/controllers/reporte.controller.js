const pool = require('../config/db');

const verificarHurtoMarco = async (req, res, next) => {
  try {
    const { marco } = req.params;
    const { rows } = await pool.query(
      'SELECT * FROM vista_consulta_hurto_bicicleta WHERE UPPER(TRIM(numero_marco)) = UPPER(TRIM($1))',
      [marco]
    );
    res.json(rows[0] || { mensaje: 'Bicicleta sin registros o sin alerta activa' });
  } catch (err) {
    next(err);
  }
};

const listarReportes = async (req, res, next) => {
  try {
    const { rows } = await pool.query(
      'SELECT * FROM vista_reporte_votos ORDER BY fecha_reporte DESC LIMIT 100'
    );
    res.json(rows);
  } catch (err) {
    next(err);
  }
};

const crearReporte = async (req, res, next) => {
  try {
    const { id_tipo_incidente, descripcion, latitud, longitud } = req.body;
    const id_usuario = req.usuario.id_usuario;

    if (!id_tipo_incidente || !descripcion || !Number.isFinite(Number(latitud)) || !Number.isFinite(Number(longitud))) {
      return res.status(400).json({ error: 'Todos los campos y coordenadas son obligatorios.' });
    }

    const query = `
      INSERT INTO reporte (id_tipo_incidente, id_usuario, descripcion, ubicacion, id_estado, fecha_reporte)
      VALUES ($1, $2, $3, ST_SetSRID(ST_MakePoint($4, $5), 4326), 1, NOW())
      RETURNING *;
    `;
    const values = [Number(id_tipo_incidente), id_usuario, descripcion.trim(), Number(longitud), Number(latitud)];
    const { rows } = await pool.query(query, values);
    res.status(201).json(rows[0]);
  } catch (err) {
    next(err);
  }
};

module.exports = { verificarHurtoMarco, listarReportes, crearReporte };