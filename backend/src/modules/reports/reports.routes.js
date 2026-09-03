const express = require('express');
const { ok } = require('../../utils/response');
const { badRequest } = require('../../utils/errors');
const { authMiddleware, requireRole } = require('../../middlewares/auth');
const service = require('./reports.service');

const router = express.Router();
router.use(authMiddleware, requireRole('admin'));

router.get('/', async (req, res, next) => {
  try {
    const rows = await service.list({
      dateFrom: req.query.date_from,
      dateTo: req.query.date_to,
      employeeId: req.query.employee_id ? parseInt(req.query.employee_id, 10) : undefined,
      shiftId: req.query.shift_id ? parseInt(req.query.shift_id, 10) : undefined,
      status: req.query.status || undefined,
      limit: Math.min(2000, parseInt(req.query.limit || '500', 10)),
    });
    return ok(res, rows);
  } catch (e) { next(e); }
});

router.get('/export', async (req, res, next) => {
  try {
    const format = (req.query.format || 'csv').toLowerCase();
    if (format !== 'csv') throw badRequest('Format belum didukung. Gunakan format=csv.', 'BAD_FORMAT');

    const rows = await service.list({
      dateFrom: req.query.date_from,
      dateTo: req.query.date_to,
      employeeId: req.query.employee_id ? parseInt(req.query.employee_id, 10) : undefined,
      shiftId: req.query.shift_id ? parseInt(req.query.shift_id, 10) : undefined,
      status: req.query.status || undefined,
      limit: 5000,
    });

    const csv = service.rowsToCsv(rows);
    const filename = `laporan-absensi_${new Date().toISOString().slice(0, 10)}.csv`;
    res.setHeader('Content-Type', 'text/csv; charset=utf-8');
    res.setHeader('Content-Disposition', `attachment; filename="${filename}"`);
    return res.send(csv);
  } catch (e) { next(e); }
});

module.exports = router;
