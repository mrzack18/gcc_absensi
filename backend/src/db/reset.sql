SET FOREIGN_KEY_CHECKS = 0;
TRUNCATE TABLE attendance_checklists;
TRUNCATE TABLE attendances;
TRUNCATE TABLE schedules;
TRUNCATE TABLE checklist_items;
TRUNCATE TABLE locations;
TRUNCATE TABLE shifts;
TRUNCATE TABLE device_tokens;
TRUNCATE TABLE employees;
DELETE FROM users WHERE id NOT IN (1) AND email <> 'zkymhmmd18@gmail.com';
SET FOREIGN_KEY_CHECKS = 1;

-- Verifikasi
SELECT id, name, email, role FROM users;
