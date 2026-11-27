const pool = require('../../config/db');

async function list() {
  const [rows] = await pool.query(
    `SELECT id, title, is_active, order_index, created_at, updated_at
       FROM checklist_items
       ORDER BY order_index ASC, id ASC`
  );
  return rows;
}

async function getById(id) {
  const [rows] = await pool.query(
    `SELECT id, title, is_active, order_index, created_at, updated_at
       FROM checklist_items WHERE id = ? LIMIT 1`,
    [id]
  );
  return rows[0] || null;
}

async function create(data) {
  const [res] = await pool.query(
    `INSERT INTO checklist_items (title, is_active, order_index)
     VALUES (?, ?, ?)`,
    [data.title, data.is_active === false ? 0 : 1, data.order_index ?? 0]
  );
  return getById(res.insertId);
}

async function update(id, data) {
  const fields = [];
  const params = [];
  if (data.title !== undefined) { fields.push('title = ?'); params.push(data.title); }
  if (data.is_active !== undefined) { fields.push('is_active = ?'); params.push(data.is_active ? 1 : 0); }
  if (data.order_index !== undefined) { fields.push('order_index = ?'); params.push(data.order_index); }
  if (fields.length === 0) return getById(id);
  params.push(id);
  await pool.query(`UPDATE checklist_items SET ${fields.join(', ')} WHERE id = ?`, params);
  return getById(id);
}

async function toggle(id) {
  const current = await getById(id);
  if (!current) return null;
  const next = !current.is_active;
  await pool.query('UPDATE checklist_items SET is_active = ? WHERE id = ?', [next ? 1 : 0, id]);
  return getById(id);
}

async function remove(id) {
  const [res] = await pool.query('DELETE FROM checklist_items WHERE id = ?', [id]);
  return res.affectedRows > 0;
}

module.exports = { list, getById, create, update, toggle, remove };
