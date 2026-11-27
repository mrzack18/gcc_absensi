const pool = require('../../config/db');

async function list({ isActive } = {}) {
  const params = [];
  let where = '';
  if (isActive !== undefined) {
    where = 'WHERE is_active = ?';
    params.push(isActive ? 1 : 0);
  }
  const [rows] = await pool.query(
    `SELECT id, name, TIME_FORMAT(start_time, '%H:%i') AS start_time,
            TIME_FORMAT(end_time, '%H:%i') AS end_time,
            late_tolerance_min, is_active, created_at, updated_at
       FROM shifts
       ${where}
       ORDER BY start_time ASC, id ASC`,
    params
  );
  return rows;
}

async function getById(id) {
  const [rows] = await pool.query(
    `SELECT id, name, TIME_FORMAT(start_time, '%H:%i') AS start_time,
            TIME_FORMAT(end_time, '%H:%i') AS end_time,
            late_tolerance_min, is_active, created_at, updated_at
       FROM shifts WHERE id = ? LIMIT 1`,
    [id]
  );
  return rows[0] || null;
}

async function create(data) {
  const [res] = await pool.query(
    `INSERT INTO shifts (name, start_time, end_time, late_tolerance_min, is_active)
     VALUES (?, ?, ?, ?, ?)`,
    [
      data.name,
      data.start_time,
      data.end_time,
      data.late_tolerance_min ?? 15,
      data.is_active === false ? 0 : 1,
    ]
  );
  return getById(res.insertId);
}

async function update(id, data) {
  const fields = [];
  const params = [];
  if (data.name !== undefined) { fields.push('name = ?'); params.push(data.name); }
  if (data.start_time !== undefined) { fields.push('start_time = ?'); params.push(data.start_time); }
  if (data.end_time !== undefined) { fields.push('end_time = ?'); params.push(data.end_time); }
  if (data.late_tolerance_min !== undefined) { fields.push('late_tolerance_min = ?'); params.push(data.late_tolerance_min); }
  if (data.is_active !== undefined) { fields.push('is_active = ?'); params.push(data.is_active ? 1 : 0); }
  if (fields.length === 0) return getById(id);
  params.push(id);
  await pool.query(`UPDATE shifts SET ${fields.join(', ')} WHERE id = ?`, params);
  return getById(id);
}

async function remove(id) {
  const [res] = await pool.query('DELETE FROM shifts WHERE id = ?', [id]);
  return res.affectedRows > 0;
}

module.exports = { list, getById, create, update, remove };
