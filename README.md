# Fahrgastinfoserver

Ein Server für akustische und dynamische Fahrgastinformation: Haltestellen, Linien, Controller, Ansagen und Maßnahmen verwalten. Maßnahmen lösen Ansagen auf den Controllern aus.

## Komponenten

| Komponente | Ort | Aufgabe |
|---|---|---|
| Weboberfläche | `public/`, `src/Web/`, `templates/` | Verwaltung, Wizard, Dashboard, Protokolle |
| Repositories | `src/` | Datenbankzugriff (Stations, Lines, Controllers, Audio, Measures, DeviceCommands, ComServers, Dispatch) |
| Bridge | `bridge/` | MQTT ↔ Datenbank: Status, Befehle, Quittungen, Maßnahmen-Scheduler |
| Datenbank | `db/` | Schema und Migrationen |
| Protokolle | `docs/` | MQTT-Vertrag (`docs/mqtt.md`), offene Punkte (`docs/TODO.md`) |

## Konfiguration der Weboberfläche

`src/Config.php` liest jeden Wert aus einer Umgebungsvariable, mit Standardwerten:

- Datenbank: `ELA_DB_HOST`, `ELA_DB_PORT`, `ELA_DB_NAME`, `ELA_DB_USER`, `ELA_DB_PASSWORD`
- Ansagen: `ELA_AUDIO_DIR` (Standard `/opt/ela/audio/announcements`), `ELA_SYSTEM_AUDIO_DIR`
- Piper: `ELA_PIPER_BIN`, `ELA_MODELS_DIR`

Webserver und PHP-FPM müssen diese Variablen sehen. Das Passwort gehört nicht ins Repo.

## Datenbank

MariaDB, utf8mb4. Standardwerte: Host `127.0.0.1`, Port `3306`, Datenbank `ela`, Benutzer `ela`.

- Neuinstallation: `mariadb -u root -p ela < db/schema-mariadb.sql`
- Bestehende Datenbank: die Migrationen aus `db/migrations/` der Reihe nach einspielen (001 bis 004).

Die Migrationen tragen nur Änderungen nach, sie sind nicht idempotent. Jede nur einmal einspielen.

| Migration | Inhalt |
|---|---|
| `001-controller-transport.sql` | Anbindung der Controller (LAN oder RS485) |
| `002-controller-station-pin.sql` | Ausgang 1–16 je Controller-Haltestelle |
| `003-device-commands.sql` | Befehlswarteschlange für Controller |
| `004-measure-runs.sql` | Protokoll der Maßnahmen-Läufe |

Zeitangaben: `created_at`, `updated_at` und `last_seen` sind UTC. `start_at` und `end_at` der Maßnahmen sind Berlin-Wandzeit (siehe Kommentar im Schema).

Rechte für den Bridge-Benutzer `ela_bridge`: Die Befehle stehen in `db/migrations/004-measure-runs.sql`.

## Bridge

Siehe `bridge/README.md` für die Einrichtung. Die Bridge macht drei Dinge:

- **Status:** empfängt `ela/<device_id>/status` und setzt `last_seen` des Controllers.
- **Befehle:** sendet wartende Befehle aus `device_commands` an `ela/<device_id>/cmd` bzw. `stop` und trägt die Quittungen (`ack`) ein.
- **Scheduler:** löst fällige Maßnahmen aus. Einmalige Maßnahmen zum Startzeitpunkt, wiederholte im Intervall bis zum Ende. „Nachts deaktivieren“ sperrt 22 bis 6 Uhr. Jeder Termin wird genau einmal ausgelöst (`measure_runs`).

Ansagen liegen als eine Datei pro Ansage im Format der Controller vor (16 kHz, 16 Bit, mono). Die Controller laden sie über `ELA_AUDIO_BASE_URL/announcements/<Datei>`.

Nur LAN-Controller bekommen Befehle. RS485 ist noch nicht angebunden.

## Weboberfläche: wichtige Seiten

- **Dashboard:** Zähler für Haltestellen, Linien, Controller (online, offline, inaktiv) und Maßnahmen.
- **Controller:** Anbindung, Ausgänge, Befehle, Logfile des Controllers (per HTTP `/log`), Online-Anzeige aus `last_seen` (120 s).
- **Maßnahmen:** Liste, Wizard und das Bridge-Protokoll am Ende der Seite.
- **Ansagen:** Erzeugen per Piper oder Aufnahme. Die Datei wird direkt im Controller-Format gespeichert.

## Entwicklung

- PHP-Dateien sind sofort wirksam, es ist kein Build nötig.
- Offene Punkte: `docs/TODO.md`.
