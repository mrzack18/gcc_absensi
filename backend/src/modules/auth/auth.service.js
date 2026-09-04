const bcrypt = require('bcryptjs');
const pool = require('../../config/db');
const { sign } = require('../../utils/jwt');
const { conflict, unauthorized } = require('../../utils/errors');

async function login({ email, password }) {
  const [rows] = await pool.query(
    `SELECT u.id, u.name, u.email, u.password_hash, u.role, e.id AS employee_id
       FROM users u
       LEFT JOIN employees e ON e.user_id = u.id
      WHERE u.email = ?
      LIMIT 1`,
    [email]
  );

  if (rows.length === 0) throw unauthorized('Email atau password salah');

  const user = rows[0];
  const matched = await bcrypt.compare(password, user.password_hash);
  if (!matched) throw unauthorized('Email atau password salah');

  const token = sign({
    id: user.id,
    role: user.role,
    employee_id: user.employee_id,
  });

  return {
    token,
    user: {
      id: user.id,
      name: user.name,
      email: user.email,
      role: user.role,
      employee_id: user.employee_id,
    },
  };
}

async function me(userId) {
  const [rows] = await pool.query(
    `SELECT u.id, u.name, u.email, u.phone, u.role, e.id AS employee_id, e.employee_code, e.status AS employee_status
       FROM users u
       LEFT JOIN employees e ON e.user_id = u.id
      WHERE u.id = ?
      LIMIT 1`,
    [userId]
  );
  if (rows.length === 0) return null;
  return rows[0];
}

async function updatePassword(userId, oldPassword, newPassword) {
  const [rows] = await pool.query('SELECT password_hash FROM users WHERE id = ? LIMIT 1', [userId]);
  if (rows.length === 0) throw unauthorized('User tidak ditemukan');

  const matched = await bcrypt.compare(oldPassword, rows[0].password_hash);
  if (!matched) throw unauthorized('Password lama salah');

  const hashed = await bcrypt.hash(newPassword, 10);
  await pool.query('UPDATE users SET password_hash = ? WHERE id = ?', [hashed, userId]);
}

async function updateProfile(userId, { name, email, phone }) {
  const fields = [];
  const params = [];

  if (name !== undefined) {
    fields.push('name = ?');
    params.push(name);
  }
  if (email !== undefined) {
    const [dup] = await pool.query(
      'SELECT id FROM users WHERE email = ? AND id <> ? LIMIT 1',
      [email, userId]
    );
    if (dup.length > 0) throw conflict('Email sudah digunakan', 'EMAIL_TAKEN');
    fields.push('email = ?');
    params.push(email);
  }
  if (phone !== undefined) {
    fields.push('phone = ?');
    params.push(phone || null);
  }

  if (fields.length > 0) {
    params.push(userId);
    await pool.query(`UPDATE users SET ${fields.join(', ')} WHERE id = ?`, params);
  }

  // Update juga ke tabel employees agar tersinkronisasi jika ini adalah pegawai
  if (phone !== undefined) {
    await pool.query('UPDATE employees SET phone = ? WHERE user_id = ?', [phone || null, userId]);
  }
}

module.exports = { login, me, updatePassword, updateProfile };
