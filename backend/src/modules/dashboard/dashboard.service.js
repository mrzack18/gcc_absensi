const pool = require('../../config/db');

function todayLocal() {
  const d = new Date();
  const yyyy = d.getFullYear();
  const mm = String(d.getMonth() + 1).padStart(2, '0');
  const dd = String(d.getDate()).padStart(2, '0');
  return `${yyyy}-${mm}-${dd}`;
}

async function summary({ date, shiftId, employeeId } = {}) {
  const targetDate = date || todayLocal();
  const params = [targetDate];
  let whereExtra = '';
  if (shiftId) { whereExtra += ' AND s.shift_id = ?'; params.push(shiftId); }
  if (employeeId) { whereExtra += ' AND s.employee_id = ?'; params.push(employeeId); }

  // Total pegawai aktif (basis hitung) — bisa disaring jika employeeId diberikan
  const [employeeCountRows] = await pool.query(
    employeeId
      ? 'SELECT COUNT(*) AS n FROM employees WHERE id = ? AND status = "aktif"'
      : 'SELECT COUNT(*) AS n FROM employees WHERE status = "aktif"',
    employeeId ? [employeeId] : []
  );
  const totalEmployees = employeeCountRows[0].n;

  // Detail per pegawai pada tanggal tersebut
  const [rows] = await pool.query(
    `SELECT
       e.id AS employee_id,
       u.name AS employee_name,
       e.employee_code,
       s.id AS schedule_id,
       s.status AS schedule_status,
       sh.id AS shift_id,
       sh.name AS shift_name,
       TIME_FORMAT(sh.start_time, '%H:%i') AS shift_start,
       TIME_FORMAT(sh.end_time, '%H:%i') AS shift_end,
       a.id AS attendance_id,
       a.status AS attendance_status,
       a.check_in_at,
       a.check_out_at,
       a.overtime_minutes
     FROM employees e
     JOIN users u ON u.id = e.user_id
     LEFT JOIN schedules s ON s.employee_id = e.id AND s.date = ?
     LEFT JOIN shifts sh ON sh.id = s.shift_id
     LEFT JOIN attendances a ON a.employee_id = e.id AND a.date = ?
     WHERE e.status = 'aktif' ${whereExtra}
     ORDER BY u.name ASC`,
    [targetDate, targetDate, ...params]
  );

  // Hitung ringkasan
  const counts = {
    total_employees: totalEmployees,
    hadir: 0,
    terlambat: 0,
    belum_hadir: 0,
    sedang_kerja: 0,
    sudah_checkout: 0,
    tidak_terjadwal: 0,
  };

  for (const r of rows) {
    if (!r.schedule_id) {
      counts.tidak_terjadwal += 1;
      continue;
    }
    if (r.schedule_status !== 'terjadwal') {
      // Cuti/libur/tidak_masuk dihitung sebagai "tidak hadir"
      counts.belum_hadir += 1;
      continue;
    }
    if (!r.attendance_id || !r.check_in_at) {
      counts.belum_hadir += 1;
      continue;
    }
    if (r.attendance_status === 'terlambat') counts.terlambat += 1;
    else counts.hadir += 1;
    if (r.check_out_at) counts.sudah_checkout += 1;
    else counts.sedang_kerja += 1;
  }

  return {
    date: targetDate,
    counts,
    rows: rows.map((r) => ({
      employee_id: r.employee_id,
      employee_name: r.employee_name,
      employee_code: r.employee_code,
      schedule_status: r.schedule_status,
      shift_id: r.shift_id,
      shift_name: r.shift_name,
      shift_start: r.shift_start,
      shift_end: r.shift_end,
      attendance_id: r.attendance_id,
      attendance_status: r.attendance_status,
      check_in_at: r.check_in_at,
      check_out_at: r.check_out_at,
      overtime_minutes: r.overtime_minutes,
    })),
  };
}

module.exports = { summary, todayLocal };
