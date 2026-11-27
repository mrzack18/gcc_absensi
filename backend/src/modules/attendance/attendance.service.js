const path = require('path');
const fs = require('fs');
const pool = require('../../config/db');
const { badRequest, conflict, notFound, forbidden } = require('../../utils/errors');
const { findNearestWithinRadius } = require('../../utils/geo');
const env = require('../../config/env');
const payroll = require('../payroll/payroll.service');

function todayLocal() {
  const d = new Date();
  const yyyy = d.getFullYear();
  const mm = String(d.getMonth() + 1).padStart(2, '0');
  const dd = String(d.getDate()).padStart(2, '0');
  return `${yyyy}-${mm}-${dd}`;
}

function parseShiftTime(dateStr, timeStr) {
  // timeStr: HH:MM:SS atau HH:MM
  const [hh, mm, ss] = timeStr.split(':').map((s) => parseInt(s, 10));
  return new Date(
    `${dateStr}T${String(hh).padStart(2, '0')}:${String(mm).padStart(2, '0')}:${String(ss || 0).padStart(2, '0')}`
  );
}

async function getActiveLocations() {
  const [rows] = await pool.query(
    `SELECT id, name, latitude, longitude, radius_meter FROM locations WHERE is_active = 1`
  );
  return rows;
}

async function getActiveChecklistItems() {
  const [rows] = await pool.query(
    `SELECT id, title, order_index FROM checklist_items WHERE is_active = 1 ORDER BY order_index ASC, id ASC`
  );
  return rows;
}

async function getTodayBundle(employeeId, { upcomingDays = 7 } = {}) {
  const today = todayLocal();
  const [schedRows] = await pool.query(
    `SELECT s.id AS schedule_id, s.status AS schedule_status,
            sh.id AS shift_id, sh.name AS shift_name, sh.start_time, sh.end_time, sh.late_tolerance_min
       FROM schedules s
       LEFT JOIN shifts sh ON sh.id = s.shift_id
      WHERE s.employee_id = ? AND s.date = ?
      LIMIT 1`,
    [employeeId, today]
  );

  const [attRows] = await pool.query(
    `SELECT id, check_in_at, check_out_at,
            DATE_FORMAT(date, '%Y-%m-%d') AS date, status, overtime_minutes
       FROM attendances
      WHERE employee_id = ? AND date = ?
      LIMIT 1`,
    [employeeId, today]
  );

  // Jadwal 7 hari ke depan (exclude hari ini)
  const [upcomingRows] = await pool.query(
    `SELECT s.id AS schedule_id, s.status AS schedule_status,
            DATE_FORMAT(s.date, '%Y-%m-%d') AS date,
            sh.id AS shift_id, sh.name AS shift_name,
            TIME_FORMAT(sh.start_time, '%H:%i') AS start_time,
            TIME_FORMAT(sh.end_time, '%H:%i') AS end_time
       FROM schedules s
       LEFT JOIN shifts sh ON sh.id = s.shift_id
      WHERE s.employee_id = ?
        AND s.date > ?
        AND s.date <= DATE_ADD(?, INTERVAL ? DAY)
      ORDER BY s.date ASC
      LIMIT ?`,
    [employeeId, today, today, upcomingDays, upcomingDays]
  );

  return {
    date: today,
    schedule: schedRows[0] || null,
    attendance: attRows[0] || null,
    upcoming_schedule: upcomingRows,
  };
}

async function getAttendanceById(id, employeeId) {
  const [rows] = await pool.query(
    `SELECT a.id, a.employee_id, a.schedule_id,
            DATE_FORMAT(a.date, '%Y-%m-%d') AS date,
            a.check_in_at, a.check_in_photo_path, a.check_in_lat, a.check_in_lng,
            a.check_out_at, a.check_out_photo_path, a.check_out_lat, a.check_out_lng,
            a.overtime_minutes, a.work_report, a.status,
            u.name AS employee_name, e.employee_code,
            sh.id AS shift_id, sh.name AS shift_name,
            TIME_FORMAT(sh.start_time, '%H:%i') AS shift_start,
            TIME_FORMAT(sh.end_time, '%H:%i') AS shift_end
       FROM attendances a
       JOIN employees e ON e.id = a.employee_id
       JOIN users u ON u.id = e.user_id
       LEFT JOIN schedules s ON s.id = a.schedule_id
       LEFT JOIN shifts sh ON sh.id = s.shift_id
      WHERE a.id = ? LIMIT 1`,
    [id]
  );
  const att = rows[0];
  if (!att) return null;
  if (employeeId != null && att.employee_id !== employeeId) return null;

  const [checklists] = await pool.query(
    `SELECT ac.checklist_item_id, ac.is_checked, ci.title, ci.order_index
       FROM attendance_checklists ac
       JOIN checklist_items ci ON ci.id = ac.checklist_item_id
      WHERE ac.attendance_id = ?
      ORDER BY ci.order_index ASC, ci.id ASC`,
    [id]
  );
  att.checklists = checklists;

  // Lampirkan data payroll (jam kerja & lembur). Nominal gaji TIDAK ditampilkan
  // di endpoint publik — tersedia hanya di /admin/payroll/summary.
  const settings = await payroll.resolveSettings(att.employee_id);
  const calc = payroll.annotateAttendance(att, settings);
  Object.assign(att, {
    normal_work_minutes: calc.normal_work_minutes,
    normal_work_hours: calc.normal_work_hours,
    overtime_minutes: calc.overtime_minutes,
    hourly_rate: calc.hourly_rate,
    overtime_multiplier: calc.overtime_multiplier,
    rate_per_minute: calc.rate_per_minute,
    rate_per_second: calc.rate_per_second,
  });
  return att;
}

async function listAttendanceForEmployee(employeeId, { from, to, limit = 50, offset = 0 } = {}) {
  const where = ['a.employee_id = ?'];
  const params = [employeeId];
  if (from) { where.push('a.date >= ?'); params.push(from); }
  if (to) { where.push('a.date <= ?'); params.push(to); }
  const sql = `
    SELECT a.id, DATE_FORMAT(a.date, '%Y-%m-%d') AS date,
           a.check_in_at, a.check_out_at, a.status, a.overtime_minutes,
           sh.name AS shift_name,
           TIME_FORMAT(sh.start_time, '%H:%i') AS shift_start,
           TIME_FORMAT(sh.end_time, '%H:%i') AS shift_end
      FROM attendances a
      LEFT JOIN schedules s ON s.id = a.schedule_id
      LEFT JOIN shifts sh ON sh.id = s.shift_id
     WHERE ${where.join(' AND ')}
     ORDER BY a.date DESC
     LIMIT ? OFFSET ?`;
  const [rows] = await pool.query(sql, [...params, limit, offset]);
  return rows;
}

async function checkIn({ employeeId, lat, lng, photoFile }) {
  if (!employeeId) throw forbidden('Akun ini tidak terikat dengan pegawai');
  if (!photoFile) throw badRequest('Foto absensi wajib diunggah', 'PHOTO_REQUIRED');

  const today = todayLocal();

  // 1. Check if employee has schedule today
  const [schedRows] = await pool.query(
    `SELECT s.id AS schedule_id, s.status AS schedule_status,
            sh.start_time, sh.late_tolerance_min
       FROM schedules s
       LEFT JOIN shifts sh ON sh.id = s.shift_id
      WHERE s.employee_id = ? AND s.date = ?
      LIMIT 1`,
    [employeeId, today]
  );
  const sched = schedRows[0];
  if (!sched) throw badRequest('Belum ada jadwal untuk hari ini', 'NO_SCHEDULE');

  // 2. Upsert attendance record so user cannot check in twice
  const [existingRows] = await pool.query(
    `SELECT id FROM attendances WHERE employee_id = ? AND date = ? LIMIT 1`,
    [employeeId, today]
  );

  // 3. Location check
  const locations = await getActiveLocations();
  console.log('[CHECK_IN] locations:', locations.map(l => `${l.name} (${l.latitude},${l.longitude}) r=${l.radius_meter}m`));
  console.log('[CHECK_IN] received coords:', { lat, lng });
  if (locations.length === 0) {
    throw badRequest('Belum ada lokasi kantor aktif', 'NO_LOCATIONS');
  }
  const nearest = findNearestWithinRadius(locations, lat, lng);
  console.log('[CHECK_IN] nearest:', nearest);
  if (!nearest) {
    let closestDist = Infinity;
    let closestLoc = null;
    for (const loc of locations) {
      const dist = require('../../utils/geo').haversineMeters(
        lat, lng, parseFloat(loc.latitude), parseFloat(loc.longitude)
      );
      if (dist < closestDist) {
        closestDist = dist;
        closestLoc = loc;
      }
    }
    console.log(`[CHECK_IN] OUT_OF_RANGE: distance to "${closestLoc?.name}" = ${Math.round(closestDist)}m (radius ${closestLoc?.radius_meter}m)`);
    throw badRequest(
      `Anda berada di luar area absensi (jarak ${Math.round(closestDist)}m dari ${closestLoc?.name || 'lokasi kantor'}).`,
      'OUT_OF_RANGE'
    );
  }

  // 4. Save photo (already uploaded by multer). Build relative path.
  const relPath = path.posix.join(
    'attendance',
    today,
    path.basename(photoFile.path)
  );

  // 5. Determine status (terlambat vs hadir) based on shift start_time + tolerance
  const now = new Date();
  const shiftStart = parseShiftTime(today, sched.start_time);
  const lateThresholdMs = (sched.late_tolerance_min || 0) * 60 * 1000;
  const lateThreshold = new Date(shiftStart.getTime() + lateThresholdMs);
  const status = now > lateThreshold ? 'terlambat' : 'hadir';

  // 6. Upsert attendance row (preserves if user retries after schedule precheck)
  const attendanceId = existingRows[0]?.id;
  if (attendanceId) {
    await pool.query(
      `UPDATE attendances SET schedule_id = ?, check_in_at = ?, check_in_photo_path = ?,
              check_in_lat = ?, check_in_lng = ?, status = ?
        WHERE id = ?`,
      [sched.schedule_id, now, relPath, lat, lng, status, attendanceId]
    );
  } else {
    await pool.query(
      `INSERT INTO attendances (employee_id, schedule_id, date,
                                check_in_at, check_in_photo_path, check_in_lat, check_in_lng,
                                status)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?)`,
      [employeeId, sched.schedule_id, today, now, relPath, lat, lng, status]
    );
  }

  return getAttendanceById(
    (await pool.query('SELECT id FROM attendances WHERE employee_id = ? AND date = ?', [employeeId, today]))[0][0].id,
    employeeId
  );
}

async function checkOut({ employeeId, lat, lng, photoFile, checkedItemIds, workReport }) {
  if (!employeeId) throw forbidden('Akun ini tidak terikat dengan pegawai');
  if (!photoFile) throw badRequest('Foto absensi wajib diunggah', 'PHOTO_REQUIRED');

  const today = todayLocal();

  // 1. Must have existing check-in for today
  const [attRows] = await pool.query(
    `SELECT a.id, a.check_in_at, a.check_out_at,
            s.shift_id, sh.start_time, sh.end_time
       FROM attendances a
       LEFT JOIN schedules s ON s.id = a.schedule_id
       LEFT JOIN shifts sh ON sh.id = s.shift_id
      WHERE a.employee_id = ? AND a.date = ?
      LIMIT 1`,
    [employeeId, today]
  );
  const att = attRows[0];
  if (!att) throw badRequest('Anda belum check-in hari ini', 'NOT_CHECKED_IN');
  if (!att.check_in_at) throw badRequest('Data check-in tidak lengkap', 'CHECKIN_DATA_INVALID');
  if (att.check_out_at) throw conflict('Anda sudah check-out hari ini', 'ALREADY_CHECKED_OUT');

  // 2. Checklist completeness
  const activeItems = await getActiveChecklistItems();
  const submitted = new Set(Array.isArray(checkedItemIds) ? checkedItemIds : []);
  const missing = activeItems.filter((it) => !submitted.has(it.id)).map((it) => it.id);
  if (missing.length > 0) {
    throw badRequest(
      `Checklist belum lengkap. Item yang belum dicentang: ${missing.join(', ')}`,
      'CHECKLIST_INCOMPLETE'
    );
  }

  // 3. Location check
  const locations = await getActiveLocations();
  console.log('[CHECK_OUT] locations:', locations.map(l => `${l.name} (${l.latitude},${l.longitude}) r=${l.radius_meter}m`));
  console.log('[CHECK_OUT] received coords:', { lat, lng });
  if (locations.length === 0) {
    throw badRequest('Belum ada lokasi kantor aktif', 'NO_LOCATIONS');
  }
  const nearest = findNearestWithinRadius(locations, lat, lng);
  console.log('[CHECK_OUT] nearest:', nearest);
  if (!nearest) {
    let closestDist = Infinity;
    let closestLoc = null;
    for (const loc of locations) {
      const dist = require('../../utils/geo').haversineMeters(
        lat, lng, parseFloat(loc.latitude), parseFloat(loc.longitude)
      );
      if (dist < closestDist) {
        closestDist = dist;
        closestLoc = loc;
      }
    }
    console.log(`[CHECK_OUT] OUT_OF_RANGE: distance to "${closestLoc?.name}" = ${Math.round(closestDist)}m (radius ${closestLoc?.radius_meter}m)`);
    throw badRequest(
      `Anda berada di luar area absensi (jarak ${Math.round(closestDist)}m dari ${closestLoc?.name || 'lokasi kantor'}).`,
      'OUT_OF_RANGE'
    );
  }

  // 4. Save photo
  const relPath = path.posix.join(
    'attendance',
    today,
    path.basename(photoFile.path)
  );

  // 5. Compute overtime
  const now = new Date();
  let overtimeMinutes = 0;
  if (att.end_time) {
    let shiftEnd = parseShiftTime(today, att.end_time);
    // Overnight shift (end_time < start_time) → tambahkan 24 jam
    if (att.start_time && att.end_time < att.start_time) {
      shiftEnd = new Date(shiftEnd.getTime() + 24 * 60 * 60 * 1000);
    }
    const diffMs = now.getTime() - shiftEnd.getTime();
    overtimeMinutes = diffMs > 0 ? Math.floor(diffMs / 60000) : 0;
  }

  // 6. Update attendance (include work_report)
  await pool.query(
    `UPDATE attendances SET check_out_at = ?, check_out_photo_path = ?,
            check_out_lat = ?, check_out_lng = ?, overtime_minutes = ?,
            work_report = ?
      WHERE id = ?`,
    [now, relPath, lat, lng, overtimeMinutes, workReport || null, att.id]
  );

  // 7. Save checklists (delete + insert agar idempotent untuk retry)
  await pool.query('DELETE FROM attendance_checklists WHERE attendance_id = ?', [att.id]);
  if (activeItems.length > 0) {
    const values = activeItems.map((it) => [att.id, it.id, 1]);
    await pool.query(
      `INSERT INTO attendance_checklists (attendance_id, checklist_item_id, is_checked) VALUES ?`,
      [values]
    );
  }

  return getAttendanceById(att.id, employeeId);
}

module.exports = {
  todayLocal,
  getTodayBundle,
  getAttendanceById,
  listAttendanceForEmployee,
  checkIn,
  checkOut,
  getActiveChecklistItems,
};
