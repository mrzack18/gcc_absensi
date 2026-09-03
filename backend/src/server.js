const app = require('./app');
const env = require('./config/env');
const logger = require('./utils/logger');
const notifications = require('./modules/notifications/notifications.service');
const reminders = require('./modules/notifications/reminders.cron');
const cleanup = require('./modules/cleanup/cleanup.cron');

app.listen(env.port, () => {
  logger.info(`Server running at http://localhost:${env.port} (env=${env.env})`);
  logger.info(`FCM enabled: ${notifications.isEnabled()}`);
  logger.info(
    `Photo retention: ${env.cleanup.photoRetentionDays} hari ` +
    `(cleanup harian jam 02:00)`
  );
  if (notifications.isEnabled()) {
    reminders.start();
  }
  cleanup.start();
});
