const pino = require('pino');
const env = require('../config/env');

const logger = pino({
  level: env.env === 'production' ? 'info' : 'debug',
  transport:
    env.env === 'production'
      ? undefined
      : { target: 'pino/file', options: { destination: 1 } },
});

module.exports = logger;
