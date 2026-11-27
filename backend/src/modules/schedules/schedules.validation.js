const Joi = require('joi');

const dateOnly = /^\d{4}-\d{2}-\d{2}$/;

const createSchema = Joi.object({
  employee_id: Joi.number().integer().required(),
  date: Joi.string().pattern(dateOnly).required(),
  shift_id: Joi.number().integer().allow(null),
  status: Joi.string()
    .valid('terjadwal', 'libur', 'cuti', 'tidak_masuk')
    .default('terjadwal'),
});

const updateSchema = Joi.object({
  shift_id: Joi.number().integer().allow(null),
  status: Joi.string().valid('terjadwal', 'libur', 'cuti', 'tidak_masuk'),
}).min(1);

const bulkSchema = Joi.object({
  start_date: Joi.string().pattern(dateOnly).required(),
  end_date: Joi.string().pattern(dateOnly).required(),
  employee_ids: Joi.array().items(Joi.number().integer()).min(1).required(),
  shift_id: Joi.number().integer().allow(null).required(),
  skip_weekends: Joi.boolean().default(false),
});

module.exports = { createSchema, updateSchema, bulkSchema };
