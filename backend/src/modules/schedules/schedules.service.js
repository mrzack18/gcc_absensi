const pool = require('../../config/db');
const { badRequest } = require('../../utils/errors');

function eachDate(start, end, skipWeekends) {
  const out = [];
  const d = new Date(start + 'T00:00:00Z');
  const last = new Date(end + 'T00:00:00Z');
  if (isNaN(d.getTime()) || isNaN(last.getTime()) || d > last) {
    throw badRequest('Rentang tanggal tidak valid', 'INVALID_DATE_RANGE');
  }
  while (d <= last) {
    const dow = d.getUTCDay(); // 0=Sun, 6=Sat
    if (!skipWeekends || (dow !== 0 && dow !== 6)) {
      const yyyy = d.getUTCFullYear();
      const mm = String(d.getUTCMonth() + 1).padStart(2, '0');
      const dd = String(d.getUTCDate()).padStart(2, '0');
      out.push(`${yyyy}-${mm}-${dd}`);
    }
    d.setUTCDate(d.getUTCDate() + 1);
  }
  return out;
}

async function list({
  date_from, date_to, employee_id, shift_id, status,
} = {}) {
  const where = [];
  const params = [];

  if (date_from) { where.push('s.date >= ?'); params.push(date_from); }
  if (date_to) { where.push('s.date <= ?'); params.push(date_to); }
  if (employee_id) { where.push('s.employee_id = ?'); params.push(employee_id); }
  if (shift_id) { where.push('s.shift_id = ?'); params.push(shift_id); }
  if (status) { where.push('s.status = ?'); params.push(status); }

  const whereSql = where.length ? `WHERE ${where.join(' AND ')}` : '';

  const [rows] = await pool.query(
    `SELECT s.id, s.employee_id, s.shift_id, DATE_FORMAT(s.date, '%Y-%m-%d') AS date, s.status,
            u.name AS employee_name, e.employee_code,
            sh.name AS shift_name,
            TIME_FORMAT(sh.start_time, '%H:%i') AS shift_start,
            TIME_FORMAT(sh.end_time, '%H:%i') AS shift_end
       FROM schedules s
       JOIN employees e ON e.id = s.employee_id
       JOIN users u ON u.id = e.user_id
       LEFT JOIN shifts sh ON sh.id = s.shift_id
       ${whereSql}
       ORDER BY s.date DESC, u.name ASC
       LIMIT 500`,
    params
  );
  return rows;
}

async function getById(id) {
  const [rows] = await pool.query(
    `SELECT s.id, s.employee_id, s.shift_id, DATE_FORMAT(s.date, '%Y-%m-%d') AS date, s.status,
            u.name AS employee_name, e.employee_code
       FROM schedules s
       JOIN employees e ON e.id = s.employee_id
       JOIN users u ON u.id = e.user_id
      WHERE s.id = ? LIMIT 1`,
    [id]
  );
  return rows[0] || null;
}

async function create(data) {
  // Upsert: kalau (employee_id, date) sudah ada, update; kalau belum, insert.
  await pool.query(
    `INSERT INTO schedules (employee_id, date, shift_id, status)
     VALUES (?, ?, ?, ?)
     ON DUPLICATE KEY UPDATE
       shift_id = VALUES(shift_id),
       status = VALUES(status)`,
    [data.employee_id, data.date, data.shift_id || null, data.status || 'terjadwal']
  );
  const [rows] = await pool.query(
    'SELECT id FROM schedules WHERE employee_id = ? AND date = ? LIMIT 1',
    [data.employee_id, data.date]
  );
  return getById(rows[0].id);
}

async function update(id, data) {
  const fields = [];
  const params = [];
  if (data.shift_id !== undefined) { fields.push('shift_id = ?'); params.push(data.shift_id); }
  if (data.status !== undefined) { fields.push('status = ?'); params.push(data.status); }
  if (fields.length === 0) return getById(id);
  params.push(id);
  await pool.query(`UPDATE schedules SET ${fields.join(', ')} WHERE id = ?`, params);
  return getById(id);
}

async function remove(id) {
  const [res] = await pool.query('DELETE FROM schedules WHERE id = ?', [id]);
  return res.affectedRows > 0;
}

async function bulk(data) {
  const dates = eachDate(data.start_date, data.end_date, !!data.skip_weekends);
  const conn = await pool.getConnection();
  let inserted = 0;
  let updated = 0;
  try {
    await conn.beginTransaction();
    for (const empId of data.employee_ids) {
      for (const date of dates) {
        const [res] = await conn.query(
          `INSERT INTO schedules (employee_id, date, shift_id, status)
           VALUES (?, ?, ?, 'terjadwal')
           ON DUPLICATE KEY UPDATE shift_id = VALUES(shift_id)`,
          [empId, date, data.shift_id]
        );
        if (res.affectedRows === 1) inserted += 1;
        else if (res.affectedRows === 2) updated += 1;
      }
    }
    await conn.commit();
  } catch (e) {
    await conn.rollback();
    throw e;
  } finally {
    conn.release();
  }
  return { inserted, updated, dates: dates.length, employees: data.employee_ids.length };
}

module.exports = { list, getById, create, update, remove, bulk };
