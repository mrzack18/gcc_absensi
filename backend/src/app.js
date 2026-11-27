const express = require('express');
const cors = require('cors');
const helmet = require('helmet');
const pinoHttp = require('pino-http');
const path = require('path');
const env = require('./config/env');
const logger = require('./utils/logger');
const errorMiddleware = require('./middlewares/error');

const authRoutes = require('./modules/auth/auth.routes');
const shiftsRoutes = require('./modules/shifts/shifts.routes');
const locationsRoutes = require('./modules/locations/locations.routes');
const checklistsRoutes = require('./modules/checklists/checklists.routes');
const employeesRoutes = require('./modules/employees/employees.routes');
const ownersRoutes = require('./modules/owners/owners.routes');
const schedulesRoutes = require('./modules/schedules/schedules.routes');
const attendanceRoutes = require('./modules/attendance/attendance.routes');
const adminAttendanceRoutes = require('./modules/attendance/admin_attendance.routes');
const notificationsRoutes = require('./modules/notifications/notifications.routes');
const dashboardRoutes = require('./modules/dashboard/dashboard.routes');
const reportsRoutes = require('./modules/reports/reports.routes');
const payrollRoutes = require('./modules/payroll/payroll.routes');

const app = express();

app.use(helmet());
app.use(cors());
app.use(express.json({ limit: '1mb' }));
app.use(express.urlencoded({ extended: true }));
app.use(pinoHttp({ logger }));

// Serve uploaded files statically
app.use('/uploads', express.static(path.resolve(process.cwd(), env.upload.dir)));

app.get('/health', (_req, res) =>
  res.json({ success: true, message: 'OK', data: { status: 'up' } })
);

app.use('/api/auth', authRoutes);
app.use('/api/admin/shifts', shiftsRoutes);
app.use('/api/admin/locations', locationsRoutes);
app.use('/api/admin/checklists', checklistsRoutes);
app.use('/api/admin/employees', employeesRoutes);
app.use('/api/admin/owners', ownersRoutes);
app.use('/api/admin/schedules', schedulesRoutes);
app.use('/api/me', notificationsRoutes); // /me/fcm-token (auth only)
app.use('/api/me', attendanceRoutes);     // /me/today + /me/attendance/* (pegawai)
app.use('/api/admin/attendances', adminAttendanceRoutes); // /admin/attendances/:id
app.use('/api/admin/dashboard', dashboardRoutes);
app.use('/api/admin/reports', reportsRoutes);
app.use('/api/admin/payroll', payrollRoutes);

app.use((req, res) => {
  res
    .status(404)
    .json({ success: false, message: `Route ${req.method} ${req.path} not found` });
});

app.use(errorMiddleware);

module.exports = app;
