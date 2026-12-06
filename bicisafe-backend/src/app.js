const pool = require('../config/db');
const { calcularRutaOptima } = require('../services/routing.service');

const obtenerRuta = async (req, res) => {
  try {
    const { origenLon, origenLat, destinoLon, destinoLat, modo } = req.body;

    if (!Number.isFinite(origenLon) || !Number.isFinite(origenLat) || !Number.isFinite(destinoLon) || !Number.isFinite(destinoLat)) {
      return res.status(400).json({ error: 'Las coordenadas de origen y destino deben ser numéricas válidas.' });
    }

    const ruta = await calcularRutaOptima({ origenLon, origenLat, destinoLon, destinoLat, modo });
    res.json(ruta);
  } catch (error) {
    res.status(400).json({ error: error.message });
  }
};

const listarCapas = async (req, res, next) => {
  try {
    const { rows } = await pool.query('SELECT * FROM capa_geografica WHERE esta_activo = TRUE');
    res.json(rows);
  } catch (err) {
    next(err);
  }
};

module.exports = { obtenerRuta, listarCapas };