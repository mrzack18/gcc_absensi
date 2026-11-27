-- Add 'owner' as a valid role value in the ENUM
-- MySQL 8.0+ can alter ENUM values
ALTER TABLE users MODIFY COLUMN role ENUM('admin', 'pegawai', 'owner') NOT NULL;
