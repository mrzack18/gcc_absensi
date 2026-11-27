const pool = require('../../config/db');
const payroll = require('../payroll/payroll.service');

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

  // Hitung payroll per-row (cache settings per employee).
  // Dashboard publik: hanya kembalikan menit kerja & lembur (tanpa nominal).
  // Nominal gaji tersedia hanya di endpoint /admin/payroll/summary.
  const settingsCache = new Map();
  let totalNormalMinutes = 0;
  let totalOvertimeMinutes = 0;

  const annotatedRows = await Promise.all(rows.map(async (r) => {
    if (!counts._first) counts._first = true;
    if (!r.schedule_id) {
      counts.tidak_terjadwal += 1;
    } else if (r.schedule_status !== 'terjadwal') {
      // Cuti/libur/tidak_masuk dihitung sebagai "tidak hadir"
      counts.belum_hadir += 1;
    } else if (!r.attendance_id || !r.check_in_at) {
      counts.belum_hadir += 1;
    } else {
      if (r.attendance_status === 'terlambat') counts.terlambat += 1;
      else counts.hadir += 1;
      if (r.check_out_at) counts.sudah_checkout += 1;
      else counts.sedang_kerja += 1;
    }

    let settings = settingsCache.get(r.employee_id);
    if (!settings) {
      settings = await payroll.resolveSettings(r.employee_id);
      settingsCache.set(r.employee_id, settings);
    }
    const calc = payroll.annotateAttendance(r, settings);
    totalNormalMinutes += calc.normal_work_minutes;
    totalOvertimeMinutes += calc.overtime_minutes;

    return {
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
      normal_work_minutes: calc.normal_work_minutes,
      normal_work_hours: calc.normal_work_hours,
      hourly_rate: calc.hourly_rate,
      overtime_multiplier: calc.overtime_multiplier,
    };
  }));

  return {
    date: targetDate,
    counts,
    payroll: {
      total_normal_minutes: totalNormalMinutes,
      total_normal_hours: Math.round((totalNormalMinutes / 60) * 100) / 100,
      total_overtime_minutes: totalOvertimeMinutes,
    },
    rows: annotatedRows,
  };
}

module.exports = { summary, todayLocal };
