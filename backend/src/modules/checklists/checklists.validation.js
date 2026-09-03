const Joi = require('joi');

const createSchema = Joi.object({
  title: Joi.string().min(2).max(255).required(),
  is_active: Joi.boolean().default(true),
  order_index: Joi.number().integer().default(0),
});

const updateSchema = Joi.object({
  title: Joi.string().min(2).max(255),
  is_active: Joi.boolean(),
  order_index: Joi.number().integer(),
}).min(1);

module.exports = { createSchema, updateSchema };
