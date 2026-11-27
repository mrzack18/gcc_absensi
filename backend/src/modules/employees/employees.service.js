const bcrypt = require('bcryptjs');
const pool = require('../../config/db');
const { conflict } = require('../../utils/errors');

async function list({ q, status, page = 1, limit = 20 } = {}) {
  const offset = (page - 1) * limit;
  const where = [];
  const params = [];

  if (q) {
    where.push('(u.name LIKE ? OR u.email LIKE ? OR e.employee_code LIKE ?)');
    const like = `%${q}%`;
    params.push(like, like, like);
  }
  if (status) {
    where.push('e.status = ?');
    params.push(status);
  }
  const whereSql = where.length ? `WHERE ${where.join(' AND ')}` : '';

  const [rows] = await pool.query(
    `SELECT e.id, e.employee_code, e.phone, e.position, e.payday, e.hire_date, e.status,
            u.id AS user_id, u.name, u.email, u.role
       FROM employees e
       JOIN users u ON u.id = e.user_id
       ${whereSql}
       ORDER BY u.name ASC
       LIMIT ? OFFSET ?`,
    [...params, limit, offset]
  );

  const [countRows] = await pool.query(
    `SELECT COUNT(*) AS total
       FROM employees e
       JOIN users u ON u.id = e.user_id
       ${whereSql}`,
    params
  );

  return { rows, total: countRows[0].total, page, limit };
}

async function getById(id) {
  const [rows] = await pool.query(
    `SELECT e.id, e.employee_code, e.phone, e.position, e.payday, e.hire_date, e.status,
            u.id AS user_id, u.name, u.email, u.role
       FROM employees e
       JOIN users u ON u.id = e.user_id
      WHERE e.id = ? LIMIT 1`,
    [id]
  );
  return rows[0] || null;
}

async function create(data) {
  const conn = await pool.getConnection();
  try {
    await conn.beginTransaction();

    // Cek duplikat email / employee_code
    const [dupEmail] = await conn.query('SELECT id FROM users WHERE email = ?', [data.email]);
    if (dupEmail.length > 0) throw conflict('Email sudah digunakan', 'EMAIL_TAKEN');
    const [dupCode] = await conn.query(
      'SELECT id FROM employees WHERE employee_code = ?',
      [data.employee_code]
    );
    if (dupCode.length > 0) throw conflict('Kode pegawai sudah digunakan', 'CODE_TAKEN');

    const hash = await bcrypt.hash(data.password, 10);
    const [u] = await conn.query(
      `INSERT INTO users (name, email, password_hash, role)
       VALUES (?, ?, ?, 'pegawai')`,
      [data.name, data.email, hash]
    );
    const hireDate = data.hire_date ? data.hire_date.toISOString().slice(0, 10) : null;
    const [e] = await conn.query(
      `INSERT INTO employees (user_id, employee_code, phone, position, payday, hire_date, status)
       VALUES (?, ?, ?, ?, ?, ?, ?)`,
      [u.insertId, data.employee_code, data.phone || null, data.position || null,
       data.payday ?? null, hireDate, data.status || 'aktif']
    );

    await conn.commit();
    return getById(e.insertId);
  } catch (err) {
    await conn.rollback();
    throw err;
  } finally {
    conn.release();
  }
}

async function update(id, data) {
  // Update user.name + employees.{phone,position,payday,hire_date,status} berdasarkan id employee
  const conn = await pool.getConnection();
  try {
    await conn.beginTransaction();
    const [empRows] = await conn.query(
      'SELECT e.id, e.user_id FROM employees e WHERE e.id = ? LIMIT 1',
      [id]
    );
    if (empRows.length === 0) return null;
    const userId = empRows[0].user_id;

    if (data.name !== undefined) {
      await conn.query('UPDATE users SET name = ? WHERE id = ?', [data.name, userId]);
    }
    const fields = [];
    const params = [];
    if (data.phone !== undefined) { fields.push('phone = ?'); params.push(data.phone || null); }
    if (data.position !== undefined) { fields.push('position = ?'); params.push(data.position || null); }
    if (data.payday !== undefined) { fields.push('payday = ?'); params.push(data.payday); }
    if (data.hire_date !== undefined) {
      const hireDate = data.hire_date
        ? (data.hire_date instanceof Date ? data.hire_date.toISOString().slice(0, 10) : data.hire_date)
        : null;
      fields.push('hire_date = ?'); params.push(hireDate);
    }
    if (data.status !== undefined) { fields.push('status = ?'); params.push(data.status); }
    if (fields.length > 0) {
      params.push(id);
      await conn.query(`UPDATE employees SET ${fields.join(', ')} WHERE id = ?`, params);
    }
    await conn.commit();
    return getById(id);
  } catch (err) {
    await conn.rollback();
    throw err;
  } finally {
    conn.release();
  }
}

async function remove(id) {
  const conn = await pool.getConnection();
  try {
    await conn.beginTransaction();
    const [empRows] = await conn.query('SELECT user_id FROM employees WHERE id = ?', [id]);
    if (empRows.length === 0) return false;
    const userId = empRows[0].user_id;
    await conn.query('DELETE FROM employees WHERE id = ?', [id]);
    await conn.query('DELETE FROM users WHERE id = ?', [userId]);
    await conn.commit();
    return true;
  } catch (err) {
    await conn.rollback();
    throw err;
  } finally {
    conn.release();
  }
}

module.exports = { list, getById, create, update, remove };
