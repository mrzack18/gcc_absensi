require('dotenv').config();

const required = (name, fallback) => {
  const v = process.env[name];
  if (v === undefined || v === '') {
    if (fallback !== undefined) return fallback;
    throw new Error(`Missing required env: ${name}`);
  }
  return v;
};

module.exports = {
  env: process.env.NODE_ENV || 'development',
  port: parseInt(process.env.PORT || '3000', 10),

  db: {
    host: required('DB_HOST'),
    port: parseInt(process.env.DB_PORT || '3306', 10),
    user: required('DB_USER'),
    password: process.env.DB_PASSWORD || '',
    database: required('DB_NAME'),
  },

  jwt: {
    secret: required('JWT_SECRET'),
    expiresIn: process.env.JWT_EXPIRES_IN || '7d',
  },

  upload: {
    dir: process.env.UPLOAD_DIR || 'uploads',
    maxSizeMb: parseInt(process.env.MAX_UPLOAD_SIZE_MB || '5', 10),
  },

  cleanup: {
    photoRetentionDays: parseInt(process.env.ATTENDANCE_PHOTO_RETENTION_DAYS || '30', 10),
  },

  app: {
    baseUrl: process.env.APP_BASE_URL || 'http://localhost:3000',
    defaultLocationRadiusM: parseInt(process.env.DEFAULT_LOCATION_RADIUS_M || '50', 10),
    defaultLateToleranceMin: parseInt(process.env.DEFAULT_LATE_TOLERANCE_MIN || '15', 10),
  },
};
