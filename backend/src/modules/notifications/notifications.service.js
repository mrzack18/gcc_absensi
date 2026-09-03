/**
 * Modul notifikasi. FCM (Firebase Cloud Messaging) diinisialisasi secara
 * OPTIONAL: jika FIREBASE_SERVICE_ACCOUNT_PATH atau FIREBASE_SERVICE_ACCOUNT_JSON
 * tersedia di env, firebase-admin akan diinisialisasi. Jika tidak, modul
 * tetap hidup tetapi sendToUser() menjadi no-op (cocok untuk development).
 */
const fs = require('fs');
const logger = require('../../utils/logger');

let admin = null;
let initialized = false;
let disabledReason = null;

function init() {
  if (initialized) return;
  initialized = true;
  try {
    const path = process.env.FIREBASE_SERVICE_ACCOUNT_PATH;
    const inline = process.env.FIREBASE_SERVICE_ACCOUNT_JSON;
    if (!path && !inline) {
      disabledReason = 'FIREBASE_SERVICE_ACCOUNT tidak diset';
      logger.warn({ reason: disabledReason }, 'FCM disabled');
      return;
    }
    // eslint-disable-next-line global-require
    admin = require('firebase-admin');
    let credential;
    if (path) {
      const json = JSON.parse(fs.readFileSync(path, 'utf8'));
      credential = admin.credential.cert(json);
    } else {
      credential = admin.credential.cert(JSON.parse(inline));
    }
    if (!admin.apps.length) {
      admin.initializeApp({ credential });
    }
    logger.info('FCM initialized');
  } catch (e) {
    logger.error({ err: e }, 'FCM init failed');
    admin = null;
  }
}

init();

function isEnabled() {
  return admin != null;
}

async function sendToUser({ token, title, body, data }) {
  if (!isEnabled()) return { skipped: true, reason: disabledReason };
  if (!token) return { skipped: true, reason: 'no_token' };
  try {
    const messageId = await admin.messaging().send({
      token,
      notification: { title, body },
      data: data || {},
      android: { priority: 'high' },
    });
    return { ok: true, messageId };
  } catch (e) {
    logger.error({ err: e, tokenPrefix: token.slice(0, 8) }, 'FCM send failed');
    return { ok: false, error: e.message };
  }
}

module.exports = { init, isEnabled, sendToUser };
