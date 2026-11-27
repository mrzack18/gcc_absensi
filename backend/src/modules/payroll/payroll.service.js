/**
 * Payroll service: konfigurasi gaji & perhitungan jam kerja normal + estimasi nilai kerja.
 *
 * Aturan (sesuai PRD):
 *  - Jam kerja normal = min(checkout - checkin, shift_duration - break) dalam menit.
 *  - Lembur tetap memakai field `attendances.overtime_minutes` (logic existing, tidak diubah).
 *  - Keterlambatan TIDAK memotong jam kerja normal (hanya memengaruhi badge status).
 *  - Tidak hadir / cuti / libur / belum checkout -> normal_work_minutes = 0.
 *  - Resolver settings: per-pegawai override -> global -> fallback constants hardcoded.
 */
const pool = require('../../config/db');

// Fallback terakhir jika DB belum di-seed (misal environment kosong).
const DEFAULTS = Object.freeze({
  monthly_salary: 1200000,
  work_days_per_week: 5,
  work_hours_per_day: 6,
  break_minutes: 60,
  weeks_per_month: 4,
  hourly_rate: 10000,
  overtime_multiplier: 1.5,
});

function rowToSettings(row) {
  return {
    id: row.id,
    scope: row.scope,
    employee_id: row.employee_id,
    monthly_salary: Number(row.monthly_salary),
    work_days_per_week: Number(row.work_days_per_week),
    work_hours_per_day: Number(row.work_hours_per_day),
    break_minutes: Number(row.break_minutes),
    weeks_per_month: Number(row.weeks_per_month),
    hourly_rate: Number(row.hourly_rate),
    overtime_multiplier: Number(row.overtime_multiplier ?? 1.5),
    is_active: !!row.is_active,
    notes: row.notes,
    created_at: row.created_at,
    updated_at: row.updated_at,
  };
}

/** Resolve settings untuk seorang pegawai: employee override -> global -> DEFAULTS. */
async function resolveSettings(employeeId) {
  const params = [];
  let sql = `SELECT * FROM payroll_settings WHERE is_active = 1`;
  const order = [];
  if (employeeId) {
    sql += ` AND (employee_id = ? OR scope = 'global')`;
    params.push(employeeId);
    order.push(`FIELD(scope,'employee','global')`);
  } else {
    sql += ` AND scope = 'global'`;
  }
  if (order.length) sql += ` ORDER BY ${order.join(', ')} LIMIT 1`;
  const [rows] = await pool.query(sql, params);
  if (rows[0]) return rowToSettings(rows[0]);
  return { ...DEFAULTS, scope: 'default', employee_id: employeeId || null };
}

/** Durasi shift dalam menit (handle overnight: end < start -> +24 jam). */
function shiftDurationMinutes(startTime, endTime, breakMinutes) {
  if (!startTime || !endTime) return 0;
  const [sh, sm] = String(startTime).split(':').map(Number);
  const [eh, em] = String(endTime).split(':').map(Number);
  if ([sh, sm, eh, em].some((v) => Number.isNaN(v))) return 0;
  let start = sh * 60 + sm;
  let end = eh * 60 + em;
  if (end < start) end += 24 * 60;
  const duration = end - start - (breakMinutes || 0);
  return Math.max(0, duration);
}

/**
 * Hitung menit kerja normal untuk satu attendance row.
 * Input: attendance + shift (opsional). Output: menit (>= 0).
 * Menerima `status` ATAU `attendance_status` (untuk kompatibilitas query yang pakai alias berbeda).
 */
function computeNormalWorkMinutes(attendance, shift) {
  if (!attendance) return 0;
  const status = attendance.status ?? attendance.attendance_status;
  if (!status || status === 'belum_checkout' || status === 'tidak_hadir') return 0;
  if (!attendance.check_in_at || !attendance.check_out_at) return 0;

  const shiftDuration = shift
    ? shiftDurationMinutes(shift.start_time, shift.end_time, shift.break_minutes)
    : 0;

  const checkIn = new Date(attendance.check_in_at);
  const checkOut = new Date(attendance.check_out_at);
  if (Number.isNaN(checkIn.getTime()) || Number.isNaN(checkOut.getTime())) return 0;
  const diffMs = checkOut.getTime() - checkIn.getTime();
  if (diffMs <= 0) return 0;
  const actualMinutes = Math.floor(diffMs / 60000);

  // Jika shift tersedia -> cap ke durasi shift (tidak bisa lebih dari jadwal).
  // Jika shift tidak tersedia -> pakai durasi aktual (misal shift dihapus).
  if (shiftDuration > 0) return Math.min(actualMinutes, shiftDuration);
  return actualMinutes;
}

/** Rate per menit & per detik dari hourly_rate (untuk display). */
function deriveRates(hourlyRate) {
  const rate = Number(hourlyRate) || 0;
  return {
    per_minute: rate / 60,
    per_second: rate / 3600,
  };
}

/**
 * Hitung nilai kerja (gaji normal) untuk seorang pegawai dalam 1 pay period.
 * Sesuai aturan: gaji bulanan FLAT (monthly_salary), tidak dipotong meskipun ada alpha/cuti.
 * Tarif per jam (hourly_rate) TIDAK dipakai untuk gaji normal — hanya untuk hitung lembur.
 */
function computeWorkValue(normalMinutes, settings) {
  return Number(settings?.monthly_salary) || 0;
}

/** Hitung nilai lembur: overtime_minutes * (hourly_rate * multiplier / 60). */
function computeOvertimeValue(overtimeMinutes, settings) {
  const minutes = Math.max(0, Number(overtimeMinutes) || 0);
  const rate = Number(settings?.hourly_rate) || 0;
  const multiplier = Number(settings?.overtime_multiplier) || 1.5;
  return Math.round(minutes * (rate * multiplier / 60));
}

/** Total yang wajib dibayar owner: gaji normal + lembur (dalam IDR). */
function computeTotalPayable(workValue, overtimeValue) {
  return Math.round((Number(workValue) || 0) + (Number(overtimeValue) || 0));
}

/**
 * Bangun payload ringkasan per-attendance: normal_work_minutes, work_value,
 * overtime_minutes (dari field existing), settings ringkas.
 * Shift opsional: jika tidak diberikan, pakai shift_start/shift_end dari row.
 */
function annotateAttendance(row, settings, { shift = null } = {}) {
  const effectiveShift = shift || (row && row.shift_start && row.shift_end
    ? {
        start_time: row.shift_start,
        end_time: row.shift_end,
        break_minutes: settings?.break_minutes || 0,
      }
    : null);
  const normal = computeNormalWorkMinutes(row, effectiveShift);
  const overtime = Math.max(0, Number(row?.overtime_minutes) || 0);
  const workValue = computeWorkValue(normal, settings);
  const overtimeValue = computeOvertimeValue(overtime, settings);
  const rates = deriveRates(settings?.hourly_rate);
  return {
    normal_work_minutes: normal,
    normal_work_hours: Math.round((normal / 60) * 100) / 100,
    work_value: workValue,
    overtime_minutes: overtime,
    overtime_value: overtimeValue,
    total_payable: computeTotalPayable(workValue, overtimeValue),
    hourly_rate: settings?.hourly_rate || 0,
    overtime_multiplier: Number(settings?.overtime_multiplier) || 1.5,
    rate_per_minute: Math.round(rates.per_minute * 100) / 100,
    rate_per_second: Math.round(rates.per_second * 10000) / 10000,
  };
}

/**
 * Hitung periode gaji untuk seorang pegawai berdasarkan hire_date + payday.
 *
 * Aturan:
 * - Hari pertama kerja = hire_date (contoh: 10 Agt 2026)
 * - Pembayaran gaji = tanggal `payday` setiap bulan (contoh: tanggal 9)
 * - Periode berjalan diakhiri TEPAT di tanggal payday (inclusive).
 * - Untuk periode PERTAMA, periodStart = hire_date.
 * - Untuk periode SELANJUTNYA, periodStart = hari setelah payday periode sebelumnya.
 *
 * Contoh: hire_date=10 Agt 2026, payday=9, hari ini=5 Sept 2026
 *   - Periode berjalan: 10 Agt 2026 → 9 Sept 2026 (31 hari, dibayar tgl 9 Sept)
 * Contoh: hire_date=10 Agt 2026, payday=9, hari ini=12 Sept 2026
 *   - Sudah masuk periode baru: 10 Sept 2026 → 9 Okt 2026 (dibayar tgl 9 Okt)
 *
 * Untuk tanggal 29-31 di bulan yang lebih pendek, fallback ke hari terakhir bulan tersebut.
 * Jika payday null, return null (belum diatur).
 */
function getPayPeriod(employee, today = new Date()) {
  if (!employee || !employee.payday) return null;
  const payday = Number(employee.payday);
  if (payday < 1 || payday > 31) return null;

  const t = new Date(today);
  const todayYear = t.getFullYear();
  const todayMonth = t.getMonth();

  // Hire date (nullable) → default ke tanggal attendance pertama via query caller
  const hireDate = employee.hire_date
    ? parseDateOnly(employee.hire_date)
    : null;

  // Payday di bulan & tahun hari ini
  const payThisMonth = new Date(todayYear, todayMonth, payday);

  // Tentukan "periode berjalan" berdasarkan apakah hari ini sudah lewat payday bulan ini.
  let periodEnd; // inclusive — hari terakhir periode (= tanggal pembayaran)
  let periodStart;
  let nextPay;

  if (t.getTime() < payThisMonth.getTime()) {
    // Hari ini masih sebelum payday bulan ini: masih dalam periode berjalan.
    // Periode akan dibayar payday bulan ini.
    periodEnd = payThisMonth;
    nextPay = payThisMonth;
  } else {
    // Hari ini >= payday bulan ini: sudah masuk periode baru.
    // Periode akan dibayar payday bulan depan.
    periodEnd = new Date(todayYear, todayMonth + 1, payday);
    nextPay = periodEnd;
  }

  // Period start = hari setelah payday 1 periode sebelumnya,
  // KECUALI hire_date lebih baru dari itu (untuk periode pertama).
  const paydayLastCycle = new Date(periodEnd);
  paydayLastCycle.setMonth(paydayLastCycle.getMonth() - 1);
  const dayAfterLastPay = new Date(paydayLastCycle);
  dayAfterLastPay.setDate(dayAfterLastPay.getDate() + 1);

  if (hireDate && hireDate.getTime() > dayAfterLastPay.getTime()) {
    periodStart = hireDate;
  } else {
    periodStart = dayAfterLastPay;
  }

  const daysUntilNextPay = Math.max(
    0,
    Math.ceil((nextPay.getTime() - t.getTime()) / (24 * 60 * 60 * 1000))
  );

  const daysInPeriod = Math.floor(
    (periodEnd.getTime() - periodStart.getTime()) / (24 * 60 * 60 * 1000)
  ) + 1;

  return {
    from: formatIsoDate(periodStart),
    to: formatIsoDate(periodEnd),
    next_payday: formatIsoDate(nextPay),
    days_until_payday: daysUntilNextPay,
    days_in_period: daysInPeriod,
    today: formatIsoDate(t),
  };
}

/** Parse "YYYY-MM-DD" → Date di local time midnight. */
function parseDateOnly(s) {
  if (s instanceof Date) {
    return new Date(s.getFullYear(), s.getMonth(), s.getDate());
  }
  const [y, m, d] = String(s).slice(0, 10).split('-').map(Number);
  if (!y || !m || !d) return null;
  return new Date(y, m - 1, d);
}

function formatIsoDate(d) {
  const yyyy = d.getFullYear();
  const mm = String(d.getMonth() + 1).padStart(2, '0');
  const dd = String(d.getDate()).padStart(2, '0');
  return `${yyyy}-${mm}-${dd}`;
}

/** Ringkas settings untuk response API (numeric, ringan). */
function summarizeSettings(s) {
  return {
    monthly_salary: s.monthly_salary,
    work_days_per_week: s.work_days_per_week,
    work_hours_per_day: s.work_hours_per_day,
    break_minutes: s.break_minutes,
    weeks_per_month: s.weeks_per_month,
    hourly_rate: s.hourly_rate,
    overtime_multiplier: Number(s.overtime_multiplier) || 1.5,
    overtime_rate:
      Math.round((Number(s.hourly_rate) || 0) * (Number(s.overtime_multiplier) || 1.5)),
    total_work_minutes_per_month:
      s.work_days_per_week *
      s.weeks_per_month *
      Math.max(0, s.work_hours_per_day * 60 - s.break_minutes),
  };
}

/**
 * Hitung ringkasan gaji untuk seorang pegawai dalam pay period tertentu.
 * Return: { employee, pay_period, totals: { normal_minutes, normal_hours,
 *   overtime_minutes, work_value, overtime_value, total_payable, workdays_count } }
 * Pegawai yang mengakses endpoint ini hanya boleh akses employee_id miliknya.
 */
async function summarizeForEmployee(employee, { today = new Date(), poolClient = pool } = {}) {
  if (!employee) return null;
  const period = getPayPeriod(employee, today);
  const settings = await resolveSettings(employee.id);
  if (!period) {
    return {
      employee: {
        id: employee.id,
        name: employee.name,
        employee_code: employee.employee_code,
        payday: employee.payday ?? null,
        hire_date: employee.hire_date ?? null,
      },
      pay_period: null,
      totals: null,
      settings: summarizeSettings(settings),
      message: 'Payday belum diatur. Atur tanggal gaji di menu Pegawai atau Pengaturan Gaji.',
    };
  }

  const [rows] = await poolClient.query(
    `SELECT a.id, a.employee_id, DATE_FORMAT(a.date, '%Y-%m-%d') AS date, a.status,
            a.check_in_at, a.check_out_at, a.overtime_minutes,
            TIME_FORMAT(sh.start_time, '%H:%i') AS shift_start,
            TIME_FORMAT(sh.end_time, '%H:%i') AS shift_end
       FROM attendances a
       LEFT JOIN schedules s ON s.id = a.schedule_id
       LEFT JOIN shifts sh ON sh.id = s.shift_id
      WHERE a.employee_id = ?
        AND a.date BETWEEN ? AND ?
      ORDER BY a.date ASC`,
    [employee.id, period.from, period.to]
  );

  const cache = new Map();
  let totalNormalMinutes = 0;
  let totalOvertimeMinutes = 0;
  let totalOvertimeValue = 0;
  let workdaysCount = 0;
  const annotated = [];

  for (const r of rows) {
    let s = cache.get(r.employee_id);
    if (!s) {
      s = settings;
      cache.set(r.employee_id, s);
    }
    const calc = annotateAttendance(r, s);
    totalNormalMinutes += calc.normal_work_minutes;
    totalOvertimeMinutes += calc.overtime_minutes;
    totalOvertimeValue += calc.overtime_value;
    if (calc.normal_work_minutes > 0 || calc.overtime_minutes > 0) workdaysCount += 1;
    annotated.push({
      date: r.date,
      status: r.status,
      check_in_at: r.check_in_at,
      check_out_at: r.check_out_at,
      normal_work_minutes: calc.normal_work_minutes,
      normal_work_hours: calc.normal_work_hours,
      overtime_minutes: calc.overtime_minutes,
      overtime_value: calc.overtime_value,
    });
  }

  // Gaji bulanan flat: ambil dari settings, TIDAK diakumulasi per attendance.
  // (computeWorkValue sudah return monthly_salary flat, tapi kalau diakumulasi
  // dari 17 row attendance akan jadi 17× gaji = salah.)
  const totalWorkValue = computeWorkValue(null, settings);
  const totalPayable = computeTotalPayable(totalWorkValue, totalOvertimeValue);

  return {
    employee: {
      id: employee.id,
      name: employee.name,
      employee_code: employee.employee_code,
      payday: employee.payday ?? null,
      hire_date: employee.hire_date ?? null,
    },
    pay_period: period,
    settings: summarizeSettings(settings),
    totals: {
      workdays_count: workdaysCount,
      normal_minutes: totalNormalMinutes,
      normal_hours: Math.round((totalNormalMinutes / 60) * 100) / 100,
      overtime_minutes: totalOvertimeMinutes,
      overtime_hours: Math.round((totalOvertimeMinutes / 60) * 100) / 100,
      work_value: totalWorkValue,
      overtime_value: totalOvertimeValue,
      total_payable: totalPayable,
    },
    attendances: annotated,
  };
}

module.exports = {
  DEFAULTS,
  resolveSettings,
  shiftDurationMinutes,
  computeNormalWorkMinutes,
  deriveRates,
  computeWorkValue,
  computeOvertimeValue,
  computeTotalPayable,
  annotateAttendance,
  summarizeSettings,
  getPayPeriod,
  summarizeForEmployee,
};
