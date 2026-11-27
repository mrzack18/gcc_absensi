const Joi = require('joi');

const loginSchema = Joi.object({
  email: Joi.string().email().required(),
  password: Joi.string().min(6).max(100).required(),
});

const profileSchema = Joi.object({
  name: Joi.string().min(2).max(191),
  email: Joi.string().email().max(191),
  phone: Joi.string().max(32).allow('', null),
}).min(1);

module.exports = { loginSchema, profileSchema };
