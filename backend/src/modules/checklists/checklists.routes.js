const express = require('express');
const { ok, created } = require('../../utils/response');
const { notFound } = require('../../utils/errors');
const { authMiddleware, requireRole } = require('../../middlewares/auth');
const service = require('./checklists.service');
const { createSchema, updateSchema } = require('./checklists.validation');

const router = express.Router();

router.use(authMiddleware, requireRole('admin'));

router.get('/', async (req, res, next) => {
  try {
    return ok(res, await service.list());
  } catch (e) { next(e); }
});

router.get('/:id', async (req, res, next) => {
  try {
    const row = await service.getById(parseInt(req.params.id, 10));
    if (!row) throw notFound('Checklist tidak ditemukan');
    return ok(res, row);
  } catch (e) { next(e); }
});

router.post('/', async (req, res, next) => {
  try {
    const { value, error } = createSchema.validate(req.body);
    if (error) throw error;
    return created(res, await service.create(value), 'Checklist berhasil dibuat');
  } catch (e) { next(e); }
});

router.put('/:id', async (req, res, next) => {
  try {
    const { value, error } = updateSchema.validate(req.body);
    if (error) throw error;
    const id = parseInt(req.params.id, 10);
    const existing = await service.getById(id);
    if (!existing) throw notFound('Checklist tidak ditemukan');
    return ok(res, await service.update(id, value), 'Checklist berhasil diperbarui');
  } catch (e) { next(e); }
});

router.patch('/:id/toggle', async (req, res, next) => {
  try {
    const id = parseInt(req.params.id, 10);
    const row = await service.toggle(id);
    if (!row) throw notFound('Checklist tidak ditemukan');
    return ok(res, row, `Checklist di-${row.is_active ? 'aktifkan' : 'nonaktifkan'}`);
  } catch (e) { next(e); }
});

router.delete('/:id', async (req, res, next) => {
  try {
    const id = parseInt(req.params.id, 10);
    const ok2 = await service.remove(id);
    if (!ok2) throw notFound('Checklist tidak ditemukan');
    return ok(res, null, 'Checklist berhasil dihapus');
  } catch (e) { next(e); }
});

module.exports = router;
