const app = require('./app');
const env = require('./config/env');
const logger = require('./utils/logger');
const notifications = require('./modules/notifications/notifications.service');
const reminders = require('./modules/notifications/reminders.cron');

app.listen(env.port, () => {
  logger.info(`Server running at http://localhost:${env.port} (env=${env.env})`);
  logger.info(`FCM enabled: ${notifications.isEnabled()}`);
  if (notifications.isEnabled()) {
    reminders.start();
  }
});
