const express = require('express');
const { ok } = require('../../utils/response');
const { notFound } = require('../../utils/errors');
const { authMiddleware, requireRole } = require('../../middlewares/auth');
const service = require('./attendance.service');

const router = express.Router();
router.use(authMiddleware, requireRole('admin'));

// GET /api/admin/attendances/:id — admin bisa lihat detail absensi siapa pun.
router.get('/:id', async (req, res, next) => {
  try {
    const id = parseInt(req.params.id, 10);
    if (isNaN(id)) throw notFound('ID absensi tidak valid');
    const att = await service.getAttendanceById(id, null);
    if (!att) throw notFound('Absensi tidak ditemukan');
    return ok(res, att);
  } catch (e) { next(e); }
});

module.exports = router;
