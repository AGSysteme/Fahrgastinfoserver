-- =========================================================
-- ELA – Schema für MariaDB / MySQL (utf8mb4, InnoDB)
--
-- Zeiten: created_at, updated_at und last_seen sind UTC (Session-Zeitzone +00:00).
-- start_at und end_at der Maßnahmen sind Wandzeit in Europe/Berlin
-- (so, wie der Nutzer sie eingibt; PHP interpretiert sie in derselben Zeitzone).
--
-- Schema der Anwendung. Ausführen als Benutzer mit CREATE-Rechten, z. B.:
--   mariadb -u root -p ela < db/schema-mariadb.sql
-- =========================================================

SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;

CREATE TABLE IF NOT EXISTS stations (
    id INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    short_name VARCHAR(255),
    station_code VARCHAR(255) UNIQUE,
    latitude DOUBLE,
    longitude DOUBLE,
    active TINYINT(1) NOT NULL DEFAULT 1 CHECK (active IN (0, 1)),
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    INDEX idx_stations_name (name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `lines` (
    id INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    number VARCHAR(255) NOT NULL UNIQUE,
    name VARCHAR(255),
    description TEXT,
    active TINYINT(1) NOT NULL DEFAULT 1 CHECK (active IN (0, 1)),
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS line_stations (
    id INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    line_id INT UNSIGNED NOT NULL,
    station_id INT UNSIGNED NOT NULL,
    sequence INT NOT NULL,
    UNIQUE KEY uq_line_stations_line_station (line_id, station_id),
    UNIQUE KEY uq_line_stations_line_sequence (line_id, sequence),
    INDEX idx_line_stations_station (station_id),
    CONSTRAINT fk_line_stations_line FOREIGN KEY (line_id) REFERENCES `lines`(id) ON DELETE CASCADE,
    CONSTRAINT fk_line_stations_station FOREIGN KEY (station_id) REFERENCES stations(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS com_servers (
    id INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(255) NOT NULL UNIQUE,
    host VARCHAR(255) NOT NULL UNIQUE,
    tcp_port INT NOT NULL DEFAULT 8000,
    enabled TINYINT(1) NOT NULL DEFAULT 1 CHECK (enabled IN (0, 1)),
    last_seen DATETIME,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS controllers (
    id INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(255) NOT NULL UNIQUE,
    device_id VARCHAR(255) UNIQUE,
    mqtt_client_id VARCHAR(255) UNIQUE,
    mqtt_topic VARCHAR(255),
    ip_address VARCHAR(64),
    com_server_id INT UNSIGNED,
    serial_port INT,
    rs485_address INT,
    transport VARCHAR(8) NOT NULL DEFAULT 'lan' CHECK (transport IN ('lan', 'rs485')),
    enabled TINYINT(1) NOT NULL DEFAULT 1 CHECK (enabled IN (0, 1)),
    last_seen DATETIME,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    UNIQUE KEY uq_controllers_port (com_server_id, serial_port, rs485_address),
    CONSTRAINT fk_controllers_com_server FOREIGN KEY (com_server_id) REFERENCES com_servers(id) ON DELETE SET NULL,
    CHECK (serial_port IS NULL OR serial_port > 0),
    CHECK (rs485_address IS NULL OR (rs485_address >= 1 AND rs485_address <= 247))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS controller_stations (
    id INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    controller_id INT UNSIGNED NOT NULL,
    station_id INT UNSIGNED NOT NULL,
    output_pin TINYINT UNSIGNED NULL,
    UNIQUE KEY uq_controller_stations (controller_id, station_id),
    UNIQUE KEY uq_controller_stations_pin (controller_id, output_pin),
    CHECK (output_pin IS NULL OR output_pin BETWEEN 1 AND 16),
    CONSTRAINT fk_controller_stations_controller FOREIGN KEY (controller_id) REFERENCES controllers(id) ON DELETE CASCADE,
    CONSTRAINT fk_controller_stations_station FOREIGN KEY (station_id) REFERENCES stations(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS pronunciations (
    id INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    station_id INT UNSIGNED,
    original_text VARCHAR(255) NOT NULL,
    tts_text TEXT NOT NULL,
    UNIQUE KEY uq_pronunciations (station_id, original_text),
    INDEX idx_pronunciations_station (station_id),
    CONSTRAINT fk_pronunciations_station FOREIGN KEY (station_id) REFERENCES stations(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS audio_files (
    id INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    text TEXT NOT NULL,
    tts_text TEXT,
    voice VARCHAR(255) NOT NULL,
    format VARCHAR(16) NOT NULL DEFAULT 'wav',
    sample_rate INT NOT NULL DEFAULT 16000,
    channels INT NOT NULL DEFAULT 1,
    bit_depth INT NOT NULL DEFAULT 16,
    filename VARCHAR(255) NOT NULL UNIQUE,
    duration DOUBLE,
    file_size BIGINT,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS audio_templates (
    id INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(255) NOT NULL UNIQUE,
    template TEXT NOT NULL,
    description TEXT,
    active TINYINT(1) NOT NULL DEFAULT 1 CHECK (active IN (0, 1)),
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- "key" ist in MySQL/MariaDB ein reserviertes Wort -> Backticks
CREATE TABLE IF NOT EXISTS settings (
    `key` VARCHAR(255) NOT NULL PRIMARY KEY,
    value TEXT,
    description TEXT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- start_at / end_at bleiben VARCHAR: die App speichert 'YYYY-MM-DDTHH:MM'
CREATE TABLE IF NOT EXISTS measures (
    id INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    audio_id INT UNSIGNED NOT NULL,
    start_at VARCHAR(32) NOT NULL,
    end_at VARCHAR(32),
    repeat_type VARCHAR(32) NOT NULL DEFAULT 'once',
    repeat_interval INT NOT NULL DEFAULT 1,
    active TINYINT(1) NOT NULL DEFAULT 1 CHECK (active IN (0, 1)),
    disable_night TINYINT(1) NOT NULL DEFAULT 0 CHECK (disable_night IN (0, 1)),
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    INDEX idx_measures_audio (audio_id),
    INDEX idx_measures_start (start_at),
    INDEX idx_measures_end (end_at),
    CONSTRAINT fk_measures_audio FOREIGN KEY (audio_id) REFERENCES audio_files(id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS measure_targets (
    id INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    measure_id INT UNSIGNED NOT NULL,
    station_id INT UNSIGNED NOT NULL,
    UNIQUE KEY uq_measure_targets (measure_id, station_id),
    INDEX idx_measure_targets_station (station_id),
    CONSTRAINT fk_measure_targets_measure FOREIGN KEY (measure_id) REFERENCES measures(id) ON DELETE CASCADE,
    CONSTRAINT fk_measure_targets_station FOREIGN KEY (station_id) REFERENCES stations(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Befehlswarteschlange (Oberfläche -> Bridge -> Controller)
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

-- Protokoll der Maßnahmen-Läufe (Bridge-Scheduler). slot_at ist Berlin-Wandzeit.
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

SET FOREIGN_KEY_CHECKS = 1;
