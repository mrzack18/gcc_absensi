-- Add work_report column for employee daily work report during check-out
ALTER TABLE attendances
  ADD COLUMN work_report TEXT NULL
  AFTER overtime_minutes;
