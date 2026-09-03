-- 005_users_phone.sql
-- Tambahkan kolom phone ke tabel users agar Admin & Owner bisa punya no HP

ALTER TABLE users ADD COLUMN phone VARCHAR(32) NULL AFTER email;

-- Pindahkan data phone dari employees ke users (jika ada)
UPDATE users u
JOIN employees e ON e.user_id = u.id
SET u.phone = e.phone;
