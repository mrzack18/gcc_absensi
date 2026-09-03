const multer = require('multer');
const path = require('path');
const fs = require('fs');
const crypto = require('crypto');
const env = require('../config/env');
const { badRequest } = require('../utils/errors');

const UPLOAD_ROOT = path.resolve(process.cwd(), env.upload.dir, 'attendance');

function ensureDir(dir) {
  if (!fs.existsSync(dir)) fs.mkdirSync(dir, { recursive: true });
}

function todayLocal() {
  const d = new Date();
  const yyyy = d.getFullYear();
  const mm = String(d.getMonth() + 1).padStart(2, '0');
  const dd = String(d.getDate()).padStart(2, '0');
  return `${yyyy}-${mm}-${dd}`;
}

const storage = multer.diskStorage({
  destination(_req, _file, cb) {
    const dateDir = todayLocal(); // Use local date to match attendance.service.js
    const full = path.join(UPLOAD_ROOT, dateDir);
    ensureDir(full);
    cb(null, full);
  },
  filename(_req, file, cb) {
    const ext = file.mimetype === 'image/png' ? '.png' : '.jpg';
    const rand = crypto.randomBytes(6).toString('hex');
    const stamp = Date.now();
    cb(null, `${stamp}-${rand}${ext}`);
  },
});

function fileFilter(_req, file, cb) {
  if (file.mimetype === 'image/jpeg' || file.mimetype === 'image/png') {
    cb(null, true);
  } else {
    cb(badRequest(`Tipe file ${file.mimetype} tidak didukung. Hanya JPEG/PNG.`, 'BAD_MIME'));
  }
}

const uploadAttendance = multer({
  storage,
  fileFilter,
  limits: { fileSize: env.upload.maxSizeMb * 1024 * 1024 },
});

module.exports = { uploadAttendance, UPLOAD_ROOT };
