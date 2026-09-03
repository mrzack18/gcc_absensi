const Joi = require('joi');

const timePattern = /^([01]\d|2[0-3]):[0-5]\d(:[0-5]\d)?$/;

const createSchema = Joi.object({
  name: Joi.string().min(2).max(128).required(),
  start_time: Joi.string().pattern(timePattern).required(),
  end_time: Joi.string().pattern(timePattern).required(),
  late_tolerance_min: Joi.number().integer().min(0).max(180).default(15),
  is_active: Joi.boolean().default(true),
});

const updateSchema = Joi.object({
  name: Joi.string().min(2).max(128),
  start_time: Joi.string().pattern(timePattern),
  end_time: Joi.string().pattern(timePattern),
  late_tolerance_min: Joi.number().integer().min(0).max(180),
  is_active: Joi.boolean(),
}).min(1);

module.exports = { createSchema, updateSchema };
