const bcrypt = require('bcryptjs');
const pool = require('../../config/db');
const { conflict, notFound } = require('../../utils/errors');

async function list({ q, page = 1, limit = 20 } = {}) {
  const offset = (page - 1) * limit;
  const where = ['u.role = ?'];
  const params = ['owner'];

  if (q) {
    where.push('(u.name LIKE ? OR u.email LIKE ?)');
    const like = `%${q}%`;
    params.push(like, like);
  }

  const [rows] = await pool.query(
    `SELECT u.id, u.name, u.email, u.role, u.created_at
       FROM users u
       WHERE ${where.join(' AND ')}
       ORDER BY u.name ASC
       LIMIT ? OFFSET ?`,
    [...params, limit, offset]
  );

  const [countRows] = await pool.query(
    `SELECT COUNT(*) AS total FROM users u WHERE ${where.join(' AND ')}`,
    params
  );

  return { rows, total: countRows[0].total, page, limit };
}

async function getById(id) {
  const [rows] = await pool.query(
    `SELECT id, name, email, role, created_at
       FROM users
      WHERE id = ? AND role = 'owner' LIMIT 1`,
    [id]
  );
  return rows[0] || null;
}

async function create(data) {
  // Cek duplikat email
  const [dupEmail] = await pool.query('SELECT id FROM users WHERE email = ?', [data.email]);
  if (dupEmail.length > 0) throw conflict('Email sudah digunakan', 'EMAIL_TAKEN');

  const hash = await bcrypt.hash(data.password, 10);
  const [result] = await pool.query(
    `INSERT INTO users (name, email, password_hash, role)
     VALUES (?, ?, ?, 'owner')`,
    [data.name, data.email, hash]
  );

  return getById(result.insertId);
}

async function update(id, data) {
  const owner = await getById(id);
  if (!owner) throw notFound('Owner tidak ditemukan');

  const fields = [];
  const params = [];

  if (data.name !== undefined) {
    fields.push('name = ?');
    params.push(data.name);
  }
  if (data.email !== undefined && data.email !== owner.email) {
    // Cek email baru tidak duplikat
    const [dup] = await pool.query('SELECT id FROM users WHERE email = ? AND id != ?', [data.email, id]);
    if (dup.length > 0) throw conflict('Email sudah digunakan', 'EMAIL_TAKEN');
    fields.push('email = ?');
    params.push(data.email);
  }
  if (data.password && data.password.trim() !== '') {
    const hash = await bcrypt.hash(data.password, 10);
    fields.push('password_hash = ?');
    params.push(hash);
  }

  if (fields.length > 0) {
    params.push(id);
    await pool.query(`UPDATE users SET ${fields.join(', ')} WHERE id = ?`, params);
  }

  return getById(id);
}

async function remove(id) {
  const owner = await getById(id);
  if (!owner) throw notFound('Owner tidak ditemukan');

  await pool.query('DELETE FROM users WHERE id = ?', [id]);
  return true;
}

module.exports = { list, getById, create, update, remove };
