const bcrypt = require('bcryptjs');
const pool = require('../../config/db');
const { sign } = require('../../utils/jwt');
const { unauthorized } = require('../../utils/errors');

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
    `SELECT u.id, u.name, u.email, u.role, e.id AS employee_id, e.employee_code, e.status AS employee_status
       FROM users u
       LEFT JOIN employees e ON e.user_id = u.id
      WHERE u.id = ?
      LIMIT 1`,
    [userId]
  );
  if (rows.length === 0) return null;
  return rows[0];
}

module.exports = { login, me };
