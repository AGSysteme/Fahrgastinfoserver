-- =========================================================
-- Migration 001: Anbindung der Controller (LAN oder RS485)
--
-- Ausführen auf der bestehenden Datenbank, z. B.:
--   mariadb -u root -p ela < db/migrations/001-controller-transport.sql
-- =========================================================

ALTER TABLE controllers
    ADD COLUMN transport VARCHAR(8) NOT NULL DEFAULT 'lan' AFTER rs485_address,
    ADD CONSTRAINT chk_controllers_transport CHECK (transport IN ('lan', 'rs485'));

-- Bestehende Controller mit COM-Server sind RS485-Controller
UPDATE controllers
SET transport = 'rs485'
WHERE com_server_id IS NOT NULL;
