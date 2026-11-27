const Joi = require('joi');

const STATUS = ['aktif', 'nonaktif'];

const createSchema = Joi.object({
  name: Joi.string().min(2).max(191).required(),
  email: Joi.string().email().required(),
  password: Joi.string().min(6).max(100).required(),
  employee_code: Joi.string().min(1).max(64).required(),
  phone: Joi.string().max(32).allow('', null),
  position: Joi.string().max(128).allow('', null),
  payday: Joi.number().integer().min(1).max(31),
  hire_date: Joi.date().iso(),
  status: Joi.string().valid(...STATUS).default('aktif'),
});

const updateSchema = Joi.object({
  name: Joi.string().min(2).max(191),
  phone: Joi.string().max(32).allow('', null),
  position: Joi.string().max(128).allow('', null),
  payday: Joi.number().integer().min(1).max(31).allow(null),
  hire_date: Joi.date().iso().allow(null),
  status: Joi.string().valid(...STATUS),
}).min(1);

module.exports = { createSchema, updateSchema, STATUS };
