const cron = require('node-cron');
const logger = require('../../utils/logger');
const { purgeOldAttendancePhotos } = require('./cleanup.service');

async function tick() {
  try {
    await purgeOldAttendancePhotos();
  } catch (e) {
    logger.error({ err: e }, 'photo cleanup tick failed');
  }
}

function start() {
  // Setiap hari jam 02:00 — saat traffic rendah di shared hosting.
  cron.schedule('0 2 * * *', tick);
  logger.info('Photo cleanup cron started (daily at 02:00)');
}

// Ekspos juga untuk dijalankan manual via `node -e "require('./cleanup.cron').tick()"`
module.exports = { start, tick };
