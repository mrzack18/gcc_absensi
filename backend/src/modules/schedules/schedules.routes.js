const express = require('express');
const { ok, created } = require('../../utils/response');
const { notFound } = require('../../utils/errors');
const { authMiddleware, requireAdminOnly } = require('../../middlewares/auth');
const service = require('./schedules.service');
const { createSchema, updateSchema, bulkSchema } = require('./schedules.validation');

const router = express.Router();

router.use(authMiddleware, requireAdminOnly);

router.get('/', async (req, res, next) => {
  try {
    const rows = await service.list({
      date_from: req.query.date_from,
      date_to: req.query.date_to,
      employee_id: req.query.employee_id ? parseInt(req.query.employee_id, 10) : undefined,
      shift_id: req.query.shift_id ? parseInt(req.query.shift_id, 10) : undefined,
      status: req.query.status || undefined,
    });
    return ok(res, rows);
  } catch (e) { next(e); }
});

router.get('/:id', async (req, res, next) => {
  try {
    const row = await service.getById(parseInt(req.params.id, 10));
    if (!row) throw notFound('Jadwal tidak ditemukan');
    return ok(res, row);
  } catch (e) { next(e); }
});

router.post('/', async (req, res, next) => {
  try {
    const { value, error } = createSchema.validate(req.body);
    if (error) throw error;
    const row = await service.create(value);
    return created(res, row, 'Jadwal berhasil dibuat');
  } catch (e) { next(e); }
});

router.post('/bulk', async (req, res, next) => {
  try {
    const { value, error } = bulkSchema.validate(req.body);
    if (error) throw error;
    const result = await service.bulk(value);
    return ok(res, result, `Bulk jadwal selesai: ${result.inserted} baru, ${result.updated} diperbarui`);
  } catch (e) { next(e); }
});

router.put('/:id', async (req, res, next) => {
  try {
    const { value, error } = updateSchema.validate(req.body);
    if (error) throw error;
    const id = parseInt(req.params.id, 10);
    const existing = await service.getById(id);
    if (!existing) throw notFound('Jadwal tidak ditemukan');
    const row = await service.update(id, value);
    return ok(res, row, 'Jadwal berhasil diperbarui');
  } catch (e) { next(e); }
});

router.delete('/:id', async (req, res, next) => {
  try {
    const id = parseInt(req.params.id, 10);
    const ok2 = await service.remove(id);
    if (!ok2) throw notFound('Jadwal tidak ditemukan');
    return ok(res, null, 'Jadwal berhasil dihapus');
  } catch (e) { next(e); }
});

module.exports = router;
