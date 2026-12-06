-- 000001_init (down): полный откат схемы timecafeschema.
-- Порядок обратный созданию: сначала зависимые таблицы, затем справочники.

DROP TABLE IF EXISTS timecafeschema.visits_extraservices;
DROP TABLE IF EXISTS timecafeschema.visits;
DROP TABLE IF EXISTS timecafeschema.reservations;
DROP TABLE IF EXISTS timecafeschema.shifts;
DROP TABLE IF EXISTS timecafeschema.users;
DROP TABLE IF EXISTS timecafeschema.employees;
DROP TABLE IF EXISTS timecafeschema.cards;
DROP TABLE IF EXISTS timecafeschema.extraservices;
DROP TABLE IF EXISTS timecafeschema.rooms;
DROP TABLE IF EXISTS timecafeschema.professions;
DROP TABLE IF EXISTS timecafeschema.statuses;
DROP TABLE IF EXISTS timecafeschema.discounts;
DROP TABLE IF EXISTS timecafeschema.roles;

DROP SCHEMA IF EXISTS timecafeschema;
