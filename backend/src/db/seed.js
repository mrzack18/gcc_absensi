/**
 * Seed minimum data: 1 admin user, 1 sample pegawai user, 1 sample shift.
 * Idempotent: uses INSERT ... ON DUPLICATE KEY UPDATE for safe re-runs.
 */
const bcrypt = require('bcryptjs');
const mysql = require('mysql2/promise');
const env = require('../config/env');
const logger = require('../utils/logger');

const DEFAULT_PASSWORD = 'password123';

async function run() {
  const conn = await mysql.createConnection({
    host: env.db.host,
    port: env.db.port,
    user: env.db.user,
    password: env.db.password,
    database: env.db.database,
  });

  const adminHash = await bcrypt.hash(DEFAULT_PASSWORD, 10);
  const employeeHash = await bcrypt.hash(DEFAULT_PASSWORD, 10);

  // Admin user
  await conn.query(
    `INSERT INTO users (name, email, password_hash, role)
     VALUES (?, ?, ?, 'admin')
     ON DUPLICATE KEY UPDATE name=VALUES(name), role=VALUES(role)`,
    ['Admin', 'admin@example.com', adminHash]
  );

  // Sample pegawai user + employee row
  await conn.query(
    `INSERT INTO users (name, email, password_hash, role)
     VALUES (?, ?, ?, 'pegawai')
     ON DUPLICATE KEY UPDATE name=VALUES(name), role=VALUES(role)`,
    ['Pegawai Contoh', 'pegawai@example.com', employeeHash]
  );

  const [pegawaiUser] = await conn.query(
    'SELECT id FROM users WHERE email = ?',
    ['pegawai@example.com']
  );
  if (pegawaiUser.length > 0) {
    const userId = pegawaiUser[0].id;
    await conn.query(
      `INSERT INTO employees (user_id, employee_code, phone, position, status)
       VALUES (?, 'EMP001', '081234567890', 'Staff Operasional', 'aktif')
       ON DUPLICATE KEY UPDATE phone=VALUES(phone), position=VALUES(position)`,
      [userId]
    );
  }

  // Sample shift: Shift Pagi 08:00 - 16:00
  await conn.query(
    `INSERT INTO shifts (name, start_time, end_time, late_tolerance_min, is_active)
     VALUES ('Shift Pagi', '08:00:00', '16:00:00', 15, 1)
     ON DUPLICATE KEY UPDATE start_time=VALUES(start_time), end_time=VALUES(end_time)`
  );

  await conn.end();
  logger.info(
    { admin: 'admin@example.com', employee: 'pegawai@example.com', password: DEFAULT_PASSWORD },
    'Seed selesai'
  );
}

if (require.main === module) {
  run().catch((e) => {
    logger.error({ err: e }, 'Seed failed');
    process.exit(1);
  });
}

module.exports = { run };
