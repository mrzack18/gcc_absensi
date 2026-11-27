const pool = require('../../config/db');
const payroll = require('../payroll/payroll.service');

const STATUS = ['hadir', 'terlambat', 'tidak_hadir', 'belum_checkout'];

async function list({
  dateFrom, dateTo, employeeId, shiftId, status, limit = 500,
} = {}) {
  const where = [];
  const params = [];
  if (dateFrom) { where.push('a.date >= ?'); params.push(dateFrom); }
  if (dateTo) { where.push('a.date <= ?'); params.push(dateTo); }
  if (employeeId) { where.push('a.employee_id = ?'); params.push(employeeId); }
  if (shiftId) { where.push('s.shift_id = ?'); params.push(shiftId); }
  if (status) { where.push('a.status = ?'); params.push(status); }

  const whereSql = where.length ? `WHERE ${where.join(' AND ')}` : '';
  const [rows] = await pool.query(
    `SELECT
       a.id,
       a.employee_id,
       DATE_FORMAT(a.date, '%Y-%m-%d') AS date,
       a.status,
       a.check_in_at,
       a.check_out_at,
       a.overtime_minutes,
       sh.id AS shift_id,
       sh.name AS shift_name,
       TIME_FORMAT(sh.start_time, '%H:%i') AS shift_start,
       TIME_FORMAT(sh.end_time, '%H:%i') AS shift_end,
       u.name AS employee_name,
       e.employee_code
     FROM attendances a
     JOIN employees e ON e.id = a.employee_id
     JOIN users u ON u.id = e.user_id
     LEFT JOIN schedules s ON s.id = a.schedule_id
     LEFT JOIN shifts sh ON sh.id = s.shift_id
     ${whereSql}
     ORDER BY a.date DESC, u.name ASC
     LIMIT ?`,
    [...params, limit]
  );

  // Hitung settings per-row (cache per employee untuk efisiensi).
  const cache = new Map();
  return Promise.all(rows.map(async (r) => {
    let settings = cache.get(r.employee_id);
    if (!settings) {
      settings = await payroll.resolveSettings(r.employee_id);
      cache.set(r.employee_id, settings);
    }
    const calc = payroll.annotateAttendance(r, settings);
    // Laporan publik: hanya tampilkan menit (jam kerja & lembur). Nominal gaji
    // disembunyikan — hanya tersedia di endpoint payroll summary (admin/owner).
    return {
      ...r,
      normal_work_minutes: calc.normal_work_minutes,
      normal_work_hours: calc.normal_work_hours,
      overtime_minutes: calc.overtime_minutes,
      hourly_rate: calc.hourly_rate,
      overtime_multiplier: calc.overtime_multiplier,
    };
  }));
}

/** List pegawai yang punya jadwal pada tanggal tertentu tapi tidak hadir (untuk follow-up). */
async function absentEmployees(date, shiftId) {
  const params = [date];
  let extra = '';
  if (shiftId) { extra = ' AND s.shift_id = ?'; params.push(shiftId); }
  const [rows] = await pool.query(
    `SELECT e.id AS employee_id, u.name, e.employee_code, s.status AS schedule_status
       FROM schedules s
       JOIN employees e ON e.id = s.employee_id
       JOIN users u ON u.id = e.user_id
       LEFT JOIN attendances a ON a.employee_id = s.employee_id AND a.date = s.date
      WHERE s.date = ?
        AND (s.status <> 'terjadwal' OR a.id IS NULL)
        ${extra}
      ORDER BY u.name ASC`,
    params
  );
  return rows;
}

function csvEscape(value) {
  if (value === null || value === undefined) return '';
  const s = String(value);
  if (/[",\n\r]/.test(s)) {
    return `"${s.replace(/"/g, '""')}"`;
  }
  return s;
}

function fmtIsoToLocal(iso) {
  if (!iso) return '';
  const d = new Date(iso);
  if (isNaN(d.getTime())) return '';
  const pad = (n) => String(n).padStart(2, '0');
  return `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())} `
       + `${pad(d.getHours())}:${pad(d.getMinutes())}:${pad(d.getSeconds())}`;
}

function rowsToCsv(rows) {
  const header = [
    'Tanggal', 'Kode Pegawai', 'Nama', 'Shift', 'Jam Masuk', 'Jam Pulang',
    'Check-in', 'Check-out', 'Status',
    'Jam Kerja Normal (menit)', 'Jam Kerja Normal (jam)',
    'Lembur (menit)',
  ];
  const lines = [header.map(csvEscape).join(',')];
  for (const r of rows) {
    const line = [
      r.date,
      r.employee_code,
      r.employee_name,
      r.shift_name || '',
      r.shift_start || '',
      r.shift_end || '',
      fmtIsoToLocal(r.check_in_at),
      fmtIsoToLocal(r.check_out_at),
      r.status,
      r.normal_work_minutes || 0,
      r.normal_work_hours || 0,
      r.overtime_minutes || 0,
    ];
    lines.push(line.map(csvEscape).join(','));
  }
  return lines.join('\r\n') + '\r\n';
}

module.exports = { list, absentEmployees, rowsToCsv, STATUS };
