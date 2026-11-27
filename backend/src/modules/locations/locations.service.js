const pool = require('../../config/db');

async function list({ isActive } = {}) {
  const params = [];
  let where = '';
  if (isActive !== undefined) {
    where = 'WHERE is_active = ?';
    params.push(isActive ? 1 : 0);
  }
  const [rows] = await pool.query(
    `SELECT id, name, latitude, longitude, radius_meter, is_active,
            created_at, updated_at
       FROM locations
       ${where}
       ORDER BY name ASC`,
    params
  );
  return rows;
}

async function getById(id) {
  const [rows] = await pool.query(
    `SELECT id, name, latitude, longitude, radius_meter, is_active,
            created_at, updated_at
       FROM locations WHERE id = ? LIMIT 1`,
    [id]
  );
  return rows[0] || null;
}

async function create(data) {
  const [res] = await pool.query(
    `INSERT INTO locations (name, latitude, longitude, radius_meter, is_active)
     VALUES (?, ?, ?, ?, ?)`,
    [
      data.name,
      data.latitude,
      data.longitude,
      data.radius_meter ?? 50,
      data.is_active === false ? 0 : 1,
    ]
  );
  return getById(res.insertId);
}

async function update(id, data) {
  const fields = [];
  const params = [];
  if (data.name !== undefined) { fields.push('name = ?'); params.push(data.name); }
  if (data.latitude !== undefined) { fields.push('latitude = ?'); params.push(data.latitude); }
  if (data.longitude !== undefined) { fields.push('longitude = ?'); params.push(data.longitude); }
  if (data.radius_meter !== undefined) { fields.push('radius_meter = ?'); params.push(data.radius_meter); }
  if (data.is_active !== undefined) { fields.push('is_active = ?'); params.push(data.is_active ? 1 : 0); }
  if (fields.length === 0) return getById(id);
  params.push(id);
  await pool.query(`UPDATE locations SET ${fields.join(', ')} WHERE id = ?`, params);
  return getById(id);
}

async function remove(id) {
  const [res] = await pool.query('DELETE FROM locations WHERE id = ?', [id]);
  return res.affectedRows > 0;
}

module.exports = { list, getById, create, update, remove };
