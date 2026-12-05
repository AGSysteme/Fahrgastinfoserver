-- =========================================================
-- Migration 002: Ausgang (GPIO 1–16) je Controller-Haltestelle
--
-- Ausführen auf der bestehenden Datenbank, z. B.:
--   mariadb -u root -p ela < db/migrations/002-controller-station-pin.sql
-- =========================================================

ALTER TABLE controller_stations
    ADD COLUMN output_pin TINYINT UNSIGNED NULL AFTER station_id,
    ADD UNIQUE KEY uq_controller_stations_pin (controller_id, output_pin),
    ADD CONSTRAINT chk_controller_stations_pin CHECK (output_pin IS NULL OR output_pin BETWEEN 1 AND 16);
