const express = require('express');
const { ok } = require('../../utils/response');
const { authMiddleware, requireRole } = require('../../middlewares/auth');
const { uploadAttendance } = require('../../middlewares/upload');
const { attendanceLimiter } = require('../../middlewares/rate_limit');
const { validatePhotoExif } = require('../../utils/exif');
const { badRequest } = require('../../utils/errors');
const service = require('./attendance.service');
const locationsService = require('../locations/locations.service');
const { latLngSchema } = require('./attendance.validation');

const router = express.Router();

// Semua endpoint di sini khusus pegawai (yang terikat employees.id).
function requireEmployee(req, _res, next) {
  if (!req.user || !req.user.employee_id) {
    return next(badRequest('Akun ini tidak terikat dengan pegawai', 'NO_EMPLOYEE'));
  }
  return next();
}

router.use(authMiddleware, requireRole('pegawai'), requireEmployee);

// GET /api/me/locations — daftar lokasi kantor aktif (untuk validasi absensi)
router.get('/locations', async (req, res, next) => {
  try {
    const rows = await locationsService.list({ isActive: true });
    return ok(res, rows);
  } catch (e) { next(e); }
});

// GET /api/me/today — schedule + attendance untuk hari ini
router.get('/today', async (req, res, next) => {
  try {
    const days = Math.min(30, Math.max(1, parseInt(req.query.upcoming_days || '7', 10)));
    const bundle = await service.getTodayBundle(req.user.employee_id, { upcomingDays: days });
    const checklists = await service.getActiveChecklistItems();
    return ok(res, { ...bundle, active_checklists: checklists });
  } catch (e) { next(e); }
});

// GET /api/me/attendance — riwayat
router.get('/attendance', async (req, res, next) => {
  try {
    const limit = Math.min(100, Math.max(1, parseInt(req.query.limit || '50', 10)));
    const offset = Math.max(0, parseInt(req.query.offset || '0', 10));
    const rows = await service.listAttendanceForEmployee(req.user.employee_id, {
      from: req.query.from,
      to: req.query.to,
      limit,
      offset,
    });
    return ok(res, rows);
  } catch (e) { next(e); }
});

// GET /api/me/attendance/:id — detail
router.get('/attendance/:id', async (req, res, next) => {
  try {
    const id = parseInt(req.params.id, 10);
    if (isNaN(id)) return ok(res, null);
    const att = await service.getAttendanceById(id, req.user.employee_id);
    if (!att) return ok(res, null);
    return ok(res, att);
  } catch (e) { next(e); }
});

// POST /api/me/attendance/check-in (multipart: photo, lat, lng)
router.post(
  '/attendance/check-in',
  attendanceLimiter,
  uploadAttendance.single('photo'),
  async (req, res, next) => {
    try {
      const { value, error } = latLngSchema.validate({
        lat: parseFloat(req.body.lat),
        lng: parseFloat(req.body.lng),
      });
      if (error) throw error;
      if (!req.file) throw badRequest('Foto wajib diunggah', 'PHOTO_REQUIRED');
      const fs = require('fs');
      const buf = fs.readFileSync(req.file.path);
      try {
        await validatePhotoExif(buf);
      } catch (err) {
        try { fs.unlinkSync(req.file.path); } catch (_) {}
        throw err;
      }
      try {
        const result = await service.checkIn({
          employeeId: req.user.employee_id,
          lat: value.lat,
          lng: value.lng,
          photoFile: req.file,
        });
        return ok(res, result, 'Check-in berhasil');
      } catch (svcErr) {
        // Hapus file jika service menolak (mis. radius / schedule) agar tidak menumpuk.
        try { fs.unlinkSync(req.file.path); } catch (_) {}
        throw svcErr;
      }
    } catch (e) { next(e); }
  }
);

// POST /api/me/attendance/check-out (multipart: photo, lat, lng, checklist_item_ids, work_report)
router.post(
  '/attendance/check-out',
  attendanceLimiter,
  uploadAttendance.single('photo'),
  async (req, res, next) => {
    try {
      const { value, error } = latLngSchema.validate({
        lat: parseFloat(req.body.lat),
        lng: parseFloat(req.body.lng),
      });
      if (error) throw error;
      if (!req.file) throw badRequest('Foto wajib diunggah', 'PHOTO_REQUIRED');

      // checklist_item_ids bisa datang sebagai JSON string "[1,2,3]" atau multiple fields.
      let ids = [];
      const raw = req.body.checklist_item_ids;
      if (Array.isArray(raw)) {
        ids = raw.map((v) => parseInt(v, 10)).filter((n) => !isNaN(n));
      } else if (typeof raw === 'string' && raw.trim().startsWith('[')) {
        try { ids = JSON.parse(raw).map((v) => parseInt(v, 10)).filter((n) => !isNaN(n)); } catch (_) {}
      } else if (typeof raw === 'string' && raw.trim() !== '') {
        ids = raw.split(',').map((v) => parseInt(v.trim(), 10)).filter((n) => !isNaN(n));
      }

      // work_report: free text laporan kerja
      const workReport = typeof req.body.work_report === 'string' ? req.body.work_report.trim() : '';

      const fs = require('fs');
      const buf = fs.readFileSync(req.file.path);
      try {
        await validatePhotoExif(buf);
      } catch (err) {
        try { fs.unlinkSync(req.file.path); } catch (_) {}
        throw err;
      }
      try {
        const result = await service.checkOut({
          employeeId: req.user.employee_id,
          lat: value.lat,
          lng: value.lng,
          photoFile: req.file,
          checkedItemIds: ids,
          workReport,
        });
        return ok(res, result, 'Check-out berhasil');
      } catch (svcErr) {
        try { fs.unlinkSync(req.file.path); } catch (_) {}
        throw svcErr;
      }
    } catch (e) { next(e); }
  }
);

module.exports = router;
