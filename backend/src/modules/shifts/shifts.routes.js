const express = require('express');
const { ok, created, fail } = require('../../utils/response');
const { notFound, badRequest } = require('../../utils/errors');
const { authMiddleware, requireAdminOnly } = require('../../middlewares/auth');
const service = require('./shifts.service');
const { createSchema, updateSchema } = require('./shifts.validation');

const router = express.Router();

router.use(authMiddleware, requireAdminOnly);

router.get('/', async (req, res, next) => {
  try {
    const isActive =
      req.query.is_active === undefined
        ? undefined
        : req.query.is_active === 'true' || req.query.is_active === '1';
    const rows = await service.list({ isActive });
    return ok(res, rows);
  } catch (e) { next(e); }
});

router.get('/:id', async (req, res, next) => {
  try {
    const row = await service.getById(parseInt(req.params.id, 10));
    if (!row) throw notFound('Shift tidak ditemukan');
    return ok(res, row);
  } catch (e) { next(e); }
});

router.post('/', async (req, res, next) => {
  try {
    const { value, error } = createSchema.validate(req.body);
    if (error) throw error;
    const row = await service.create(value);
    return created(res, row, 'Shift berhasil dibuat');
  } catch (e) { next(e); }
});

router.put('/:id', async (req, res, next) => {
  try {
    const { value, error } = updateSchema.validate(req.body);
    if (error) throw error;
    const id = parseInt(req.params.id, 10);
    const existing = await service.getById(id);
    if (!existing) throw notFound('Shift tidak ditemukan');
    const row = await service.update(id, value);
    return ok(res, row, 'Shift berhasil diperbarui');
  } catch (e) { next(e); }
});

router.delete('/:id', async (req, res, next) => {
  try {
    const id = parseInt(req.params.id, 10);
    const ok2 = await service.remove(id);
    if (!ok2) throw notFound('Shift tidak ditemukan');
    return ok(res, null, 'Shift berhasil dihapus');
  } catch (e) { next(e); }
});

module.exports = router;
