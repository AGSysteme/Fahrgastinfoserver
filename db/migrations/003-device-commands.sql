-- =========================================================
-- Migration 003: Befehlswarteschlange für Controller
--
-- Die Oberfläche schreibt Befehle hierher, die Bridge sendet sie per MQTT
-- und trägt die Quittungen ein. Ausführen als root:
--   mariadb -u root ela < db/migrations/003-device-commands.sql
--
-- Danach dem Bridge-Benutzer Rechte geben:
--   GRANT SELECT, UPDATE ON ela.device_commands TO 'ela_bridge'@'localhost';
--   GRANT SELECT, UPDATE ON ela.device_commands TO 'ela_bridge'@'127.0.0.1';
-- =========================================================

CREATE TABLE IF NOT EXISTS device_commands (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    controller_id INT UNSIGNED NOT NULL,
    command VARCHAR(16) NOT NULL CHECK (command IN ('play', 'stop')),
    payload TEXT NOT NULL,
    status VARCHAR(16) NOT NULL DEFAULT 'pending'
        CHECK (status IN ('pending', 'sent', 'started', 'done', 'error')),
    detail TEXT NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    sent_at DATETIME NULL,
    acked_at DATETIME NULL,
    INDEX idx_device_commands_status (status),
    INDEX idx_device_commands_controller (controller_id),
    CONSTRAINT fk_device_commands_controller FOREIGN KEY (controller_id)
        REFERENCES controllers(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
