const cron = require('node-cron');
const pool = require('../../config/db');
const logger = require('../../utils/logger');
const notifications = require('../notifications/notifications.service');

function todayLocal() {
  const d = new Date();
  const yyyy = d.getFullYear();
  const mm = String(d.getMonth() + 1).padStart(2, '0');
  const dd = String(d.getDate()).padStart(2, '0');
  return `${yyyy}-${mm}-${dd}`;
}

function todayMinutesNow() {
  const d = new Date();
  return d.getHours() * 60 + d.getMinutes();
}

function hhmmToMinutes(s) {
  const [h, m] = s.split(':').map((n) => parseInt(n, 10));
  return h * 60 + (m || 0);
}

/** Ambil pegawai yang punya jadwal hari ini status 'terjadwal', sudah waktunya
 *  check-in (shift.start_time + tolerance < now), tapi belum check_in. */
async function fetchCheckInReminderTargets(nowMin) {
  const today = todayLocal();
  const [rows] = await pool.query(
    `SELECT a.id AS attendance_id, a.employee_id, a.date,
            s.shift_id, sh.start_time, sh.late_tolerance_min,
            u.id AS user_id, e.employee_code, u.name
       FROM schedules s
       JOIN employees e ON e.id = s.employee_id
       JOIN users u ON u.id = e.user_id
       LEFT JOIN shifts sh ON sh.id = s.shift_id
       LEFT JOIN attendances a ON a.employee_id = s.employee_id AND a.date = s.date
      WHERE s.date = ?
        AND s.status = 'terjadwal'
        AND sh.id IS NOT NULL
        AND (a.id IS NULL OR a.check_in_at IS NULL)`,
    [today]
  );
  return rows.filter((r) => {
    if (!r.start_time) return false;
    const startMin = hhmmToMinutes(r.start_time);
    const lateThreshold = startMin + (r.late_tolerance_min || 0);
    return nowMin >= lateThreshold + 30; // 30 menit setelah lewat toleransi
  });
}

/** Ambil pegawai yang sudah check-in tapi belum check-out, dan shift end dalam
 *  30 menit ke depan (atau sudah lewat 30 menit). */
async function fetchCheckOutReminderTargets(nowMin) {
  const today = todayLocal();
  const [rows] = await pool.query(
    `SELECT a.id AS attendance_id, a.employee_id, a.date,
            s.shift_id, sh.end_time,
            u.id AS user_id, e.employee_code, u.name
       FROM attendances a
       JOIN employees e ON e.id = a.employee_id
       JOIN users u ON u.id = e.user_id
       LEFT JOIN schedules s ON s.id = a.schedule_id
       LEFT JOIN shifts sh ON sh.id = s.shift_id
      WHERE a.date = ?
        AND a.check_in_at IS NOT NULL
        AND a.check_out_at IS NULL
        AND s.shift_id IS NOT NULL`,
    [today]
  );
  return rows.filter((r) => {
    if (!r.end_time) return false;
    const endMin = hhmmToMinutes(r.end_time);
    // Kirim reminder jika waktu pulang sudah dekat (±30 menit) atau sudah lewat.
    return nowMin >= endMin - 30;
  });
}

async function sendRemindersForUsers(userIds, title, body, data) {
  if (!notifications.isEnabled()) {
    logger.debug({ count: userIds.length }, 'FCM disabled — skip batch');
    return { skipped: true, count: userIds.length };
  }
  if (userIds.length === 0) return { sent: 0 };
  const [tokens] = await pool.query(
    `SELECT user_id, fcm_token FROM device_tokens WHERE user_id IN (?)`,
    [userIds]
  );
  let sent = 0;
  let failed = 0;
  for (const t of tokens) {
    const res = await notifications.sendToUser({
      token: t.fcm_token,
      title,
      body,
      data,
    });
    if (res.ok) sent += 1;
    else failed += 1;
  }
  return { sent, failed, tokens: tokens.length };
}

async function tick() {
  if (!notifications.isEnabled()) return; // skip kalau FCM off (dev)
  const nowMin = todayMinutesNow();
  try {
    const inTargets = await fetchCheckInReminderTargets(nowMin);
    if (inTargets.length > 0) {
      const ids = inTargets.map((r) => r.user_id);
      const res = await sendRemindersForUsers(
        ids,
        'Pengingat Check-in',
        'Anda belum check-in hari ini. Segera lakukan absensi.',
        { kind: 'checkin_reminder' }
      );
      logger.info({ targets: inTargets.length, ...res }, 'check-in reminders');
    }
    const outTargets = await fetchCheckOutReminderTargets(nowMin);
    if (outTargets.length > 0) {
      const ids = outTargets.map((r) => r.user_id);
      const res = await sendRemindersForUsers(
        ids,
        'Pengingat Check-out',
        'Jangan lupa check-out di akhir shift Anda.',
        { kind: 'checkout_reminder' }
      );
      logger.info({ targets: outTargets.length, ...res }, 'check-out reminders');
    }
  } catch (e) {
    logger.error({ err: e }, 'reminder tick failed');
  }
}

function start() {
  // Setiap 5 menit. Cron pattern: "*/5 * * * *".
  cron.schedule('*/5 * * * *', tick);
  logger.info('Reminder cron started (every 5 min)');
}

module.exports = { start, tick };
