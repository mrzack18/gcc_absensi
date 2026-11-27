const Joi = require('joi');

const createSchema = Joi.object({
  name: Joi.string().min(2).max(191).required(),
  latitude: Joi.number().min(-90).max(90).required(),
  longitude: Joi.number().min(-180).max(180).required(),
  radius_meter: Joi.number().integer().min(1).max(10000).default(50),
  is_active: Joi.boolean().default(true),
});

const updateSchema = Joi.object({
  name: Joi.string().min(2).max(191),
  latitude: Joi.number().min(-90).max(90),
  longitude: Joi.number().min(-180).max(180),
  radius_meter: Joi.number().integer().min(1).max(10000),
  is_active: Joi.boolean(),
}).min(1);

module.exports = { createSchema, updateSchema };
