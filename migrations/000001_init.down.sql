-- 000001_init (down): полный откат базовой схемы.
-- Порядок обратный созданию: сначала зависимые таблицы, затем справочники.
-- Расширение btree_gist не удаляем: оно может использоваться другими базами.

DROP TABLE IF EXISTS settings;
DROP TABLE IF EXISTS audit_log;
DROP TABLE IF EXISTS payments;
DROP TABLE IF EXISTS visit_services;
DROP TABLE IF EXISTS visits;
DROP TABLE IF EXISTS reservations;
DROP TABLE IF EXISTS shifts;
DROP TABLE IF EXISTS services;
DROP TABLE IF EXISTS rooms;
DROP TABLE IF EXISTS cards;
DROP TABLE IF EXISTS clients;
DROP TABLE IF EXISTS discounts;
DROP TABLE IF EXISTS users;
DROP TABLE IF EXISTS employees;
DROP TABLE IF EXISTS professions;
DROP TABLE IF EXISTS roles;
