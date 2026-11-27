const Joi = require('joi');

const settingsSchema = Joi.object({
  monthly_salary: Joi.number().min(0).max(9999999999.99).required(),
  work_days_per_week: Joi.number().integer().min(1).max(7).required(),
  work_hours_per_day: Joi.number().min(0).max(24).required(),
  break_minutes: Joi.number().integer().min(0).max(720).required(),
  weeks_per_month: Joi.number().integer().min(1).max(6).required(),
  hourly_rate: Joi.number().min(0).max(9999999999.99).required(),
  overtime_multiplier: Joi.number().min(1).max(5).precision(2).default(1.5),
  is_active: Joi.boolean().default(true),
  notes: Joi.string().max(255).allow('', null),
}).custom((v, helpers) => {
  const workMin = v.work_hours_per_day * 60;
  if (v.break_minutes >= workMin) {
    return helpers.error('any.invalid', { message: 'break_minutes harus lebih kecil dari total menit kerja per hari' });
  }
  return v;
});

module.exports = { settingsSchema };
