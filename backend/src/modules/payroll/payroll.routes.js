const express = require('express');
const { ok, fail } = require('../../utils/response');
const { notFound, badRequest } = require('../../utils/errors');
const { authMiddleware, requireAdmin } = require('../../middlewares/auth');
const pool = require('../../config/db');
const service = require('./payroll.service');
const { settingsSchema } = require('./payroll.validation');

const router = express.Router();
router.use(authMiddleware, requireAdmin);

// ====== READ ======

/** GET /admin/payroll/settings?employee_id=X
 *  Mengembalikan effective settings untuk pegawai (override->global->default). */
router.get('/settings', async (req, res, next) => {
  try {
    const empId = req.query.employee_id ? parseInt(req.query.employee_id, 10) : null;
    const settings = await service.resolveSettings(empId);
    return ok(res, { ...service.summarizeSettings(settings), scope: settings.scope, employee_id: settings.employee_id });
  } catch (e) { next(e); }
});

/** GET /admin/payroll/settings/list
 *  Mengembalikan semua row (global + overrides) untuk admin panel. */
router.get('/settings/list', async (_req, res, next) => {
  try {
    const [globalRows] = await pool.query(
      `SELECT * FROM payroll_settings WHERE scope = 'global' ORDER BY id ASC LIMIT 1`
    );
    const [overrides] = await pool.query(
      `SELECT ps.*, u.name AS employee_name, e.employee_code
         FROM payroll_settings ps
         LEFT JOIN employees e ON e.id = ps.employee_id
         LEFT JOIN users u ON u.id = e.user_id
        WHERE ps.scope = 'employee'
        ORDER BY u.name ASC`
    );
    return ok(res, {
      global: globalRows[0]
        ? { ...service.summarizeSettings(service.DEFAULTS && globalRows[0]), ...globalRows[0] }
        : null,
      overrides,
    });
  } catch (e) { next(e); }
});

// ====== WRITE ======

/** PUT /admin/payroll/settings/global */
router.put('/settings/global', async (req, res, next) => {
  try {
    const { value, error } = settingsSchema.validate(req.body);
    if (error) throw error;

    const [existing] = await pool.query(
      `SELECT id FROM payroll_settings WHERE scope = 'global' LIMIT 1`
    );
    if (existing[0]) {
      await pool.query(
        `UPDATE payroll_settings SET
            monthly_salary = ?, work_days_per_week = ?, work_hours_per_day = ?,
            break_minutes = ?, weeks_per_month = ?, hourly_rate = ?,
            overtime_multiplier = ?, is_active = ?, notes = ?
          WHERE id = ?`,
        [
          value.monthly_salary, value.work_days_per_week, value.work_hours_per_day,
          value.break_minutes, value.weeks_per_month, value.hourly_rate,
          value.overtime_multiplier, value.is_active ? 1 : 0, value.notes || null,
          existing[0].id,
        ]
      );
    } else {
      await pool.query(
        `INSERT INTO payroll_settings
          (scope, employee_id, monthly_salary, work_days_per_week, work_hours_per_day,
           break_minutes, weeks_per_month, hourly_rate, overtime_multiplier, is_active, notes)
         VALUES ('global', NULL, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
        [
          value.monthly_salary, value.work_days_per_week, value.work_hours_per_day,
          value.break_minutes, value.weeks_per_month, value.hourly_rate,
          value.overtime_multiplier, value.is_active ? 1 : 0, value.notes || null,
        ]
      );
    }

    const settings = await service.resolveSettings(null);
    return ok(res, service.summarizeSettings(settings), 'Pengaturan global berhasil diperbarui');
  } catch (e) { next(e); }
});

/** PUT /admin/payroll/settings/employee/:id (upsert) */
router.put('/settings/employee/:id', async (req, res, next) => {
  try {
    const empId = parseInt(req.params.id, 10);
    if (Number.isNaN(empId)) throw badRequest('ID pegawai tidak valid');

    const [empRows] = await pool.query('SELECT id FROM employees WHERE id = ? LIMIT 1', [empId]);
    if (!empRows[0]) throw notFound('Pegawai tidak ditemukan');

    const { value, error } = settingsSchema.validate(req.body);
    if (error) throw error;

    const [existing] = await pool.query(
      `SELECT id FROM payroll_settings WHERE scope = 'employee' AND employee_id = ? LIMIT 1`,
      [empId]
    );
    if (existing[0]) {
      await pool.query(
        `UPDATE payroll_settings SET
            monthly_salary = ?, work_days_per_week = ?, work_hours_per_day = ?,
            break_minutes = ?, weeks_per_month = ?, hourly_rate = ?,
            overtime_multiplier = ?, is_active = ?, notes = ?
          WHERE id = ?`,
        [
          value.monthly_salary, value.work_days_per_week, value.work_hours_per_day,
          value.break_minutes, value.weeks_per_month, value.hourly_rate,
          value.overtime_multiplier, value.is_active ? 1 : 0, value.notes || null,
          existing[0].id,
        ]
      );
    } else {
      await pool.query(
        `INSERT INTO payroll_settings
          (scope, employee_id, monthly_salary, work_days_per_week, work_hours_per_day,
           break_minutes, weeks_per_month, hourly_rate, overtime_multiplier, is_active, notes)
         VALUES ('employee', ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
        [
          empId, value.monthly_salary, value.work_days_per_week, value.work_hours_per_day,
          value.break_minutes, value.weeks_per_month, value.hourly_rate,
          value.overtime_multiplier, value.is_active ? 1 : 0, value.notes || null,
        ]
      );
    }

    const settings = await service.resolveSettings(empId);
    return ok(res, { ...service.summarizeSettings(settings), employee_id: empId }, 'Pengaturan pegawai berhasil diperbarui');
  } catch (e) { next(e); }
});

/** DELETE /admin/payroll/settings/employee/:id - hapus override */
router.delete('/settings/employee/:id', async (req, res, next) => {
  try {
    const empId = parseInt(req.params.id, 10);
    if (Number.isNaN(empId)) throw badRequest('ID pegawai tidak valid');
    const [res] = await pool.query(
      `DELETE FROM payroll_settings WHERE scope = 'employee' AND employee_id = ?`,
      [empId]
    );
    if (res.affectedRows === 0) return fail(res, 404, 'Tidak ada override untuk pegawai ini.', 'NO_OVERRIDE');
    return ok(res, null, 'Override pegawai dihapus, kembali ke pengaturan global.');
  } catch (e) { next(e); }
});

/**
 * GET /api/admin/payroll/summary?employee_id=X
 * Ringkasan gaji & jam kerja untuk pay period seorang pegawai.
 * Pegawai hanya boleh akses employee_id miliknya sendiri (auth.employee_id).
 * Admin/owner bebas akses siapa saja.
 */
router.get('/summary', async (req, res, next) => {
  try {
    let empId = parseInt(req.query.employee_id, 10);
    if (Number.isNaN(empId)) {
      // Default ke employee.id user yang sedang login
      if (!req.user.employee_id) {
        throw badRequest('Parameter employee_id wajib diisi untuk akun non-pegawai.', 'EMPLOYEE_ID_REQUIRED');
      }
      empId = req.user.employee_id;
    }
    // Pegawai biasa hanya boleh akses employee_id sendiri
    if (req.user.role === 'pegawai' && req.user.employee_id !== empId) {
      return forbidden('Anda hanya dapat melihat ringkasan gaji sendiri.');
    }

    const [empRows] = await pool.query(
      `SELECT e.id, e.employee_code, e.payday, e.hire_date, u.name
         FROM employees e JOIN users u ON u.id = e.user_id
        WHERE e.id = ? LIMIT 1`,
      [empId]
    );
    if (!empRows[0]) throw notFound('Pegawai tidak ditemukan');

    const summary = await service.summarizeForEmployee(empRows[0]);
    return ok(res, summary);
  } catch (e) { next(e); }
});

/**
 * GET /api/admin/payroll/summary/me — shortcut untuk akun pegawai.
 */
router.get('/summary/me', async (req, res, next) => {
  try {
    if (!req.user.employee_id) {
      return fail(res, 400, 'Akun ini tidak terkait dengan pegawai.', 'NOT_AN_EMPLOYEE');
    }
    const [empRows] = await pool.query(
      `SELECT e.id, e.employee_code, e.payday, e.hire_date, u.name
         FROM employees e JOIN users u ON u.id = e.user_id
        WHERE e.id = ? LIMIT 1`,
      [req.user.employee_id]
    );
    if (!empRows[0]) throw notFound('Pegawai tidak ditemukan');
    const summary = await service.summarizeForEmployee(empRows[0]);
    return ok(res, summary);
  } catch (e) { next(e); }
});

module.exports = router;
