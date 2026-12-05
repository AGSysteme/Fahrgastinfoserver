-- =========================================================
-- Migration 004: Protokoll der Maßnahmen-Läufe
--
-- Die Bridge trägt jeden fälligen Termin einer Maßnahme ein. Der eindeutige
-- Schlüssel verhindert doppelte Auslösungen.
-- slot_at ist Berlin-Wandzeit (wie start_at der Maßnahmen).
--
-- Ausführen als root:
--   mariadb ela < db/migrations/004-measure-runs.sql
--
-- Rechte für den Bridge-Benutzer:
--   GRANT SELECT ON ela.measures TO 'ela_bridge'@'localhost';
--   GRANT SELECT ON ela.measure_targets TO 'ela_bridge'@'localhost';
--   GRANT SELECT ON ela.stations TO 'ela_bridge'@'localhost';
--   GRANT SELECT ON ela.controller_stations TO 'ela_bridge'@'localhost';
--   GRANT SELECT ON ela.audio_files TO 'ela_bridge'@'localhost';
--   GRANT SELECT, INSERT, UPDATE ON ela.measure_runs TO 'ela_bridge'@'localhost';
--   GRANT INSERT, UPDATE ON ela.device_commands TO 'ela_bridge'@'localhost';
--   (jeweils zusätzlich für 'ela_bridge'@'127.0.0.1')
-- =========================================================

CREATE TABLE IF NOT EXISTS measure_runs (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    measure_id INT UNSIGNED NOT NULL,
    slot_at DATETIME NOT NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    detail TEXT NULL,
    UNIQUE KEY uq_measure_runs (measure_id, slot_at),
    CONSTRAINT fk_measure_runs_measure FOREIGN KEY (measure_id)
        REFERENCES measures(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
