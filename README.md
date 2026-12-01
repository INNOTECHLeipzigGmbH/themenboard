# Themenboard

Themenregister je Projekt (Themenlandkarte, Themenakte, Wochenrunde, Protokollpunkte, Rückmeldungen, externe Zugänge).

- Projekt wählen: Auswahlfeld oben oder direkt `index.html?p=<projekt_id>` (z. B. `?p=proj-rbl-keller`) – als Lesezeichen pro Projekt nutzbar.
- Projekte stammen aus `kaufland_status` (Statusboard). Neue Projekte erscheinen dort automatisch.
- „⚙ Projekt“: Protokoll-Ordner und Handlungsfelder des Projekts festlegen (Tabelle `themen_projekt`). Ohne Eintrag wird der Ordner automatisch erkannt, Handlungsfeld = „Allgemein“.
- `extern.html?t=<token>`: persönliche Ansicht für externe Personen; zeigt alle für sie freigegebenen Themen, bei mehreren Projekten mit Projektname.
- Zeitstrahl je Thema (Themenakte): Grafik mit Meilensteinen und Tabelle „Datum / Wer → an wen / Quelle / Wortlaut“, Einträge über „+ Eintrag“ und ✎ pflegbar (Tabelle `thema_zeitstrahl`; SQL-Skript `zeitstrahl_awo.sql` legt sie an und befüllt „Bauheizung“ bei AWO).
- Supabase: `themen`, `thema_*`, `themen_projekt`, RPC `thema_ext_laden` (liefert `projekt_id`/`projekt`).
- Geschäftsführung (`index.html?p=gf`): Button „🔒 GF-Anmeldung“ oben rechts (Supabase-Login der GF). Danach erscheint „🔒 Geschäftsführung“ in der Projektauswahl mit Themenlandkarte, Themenakte (inkl. Zeitstrahl) und Wochenrunde. Daten in eigenen Tabellen `gf_tb_themen`, `gf_tb_ap`, `gf_tb_beteiligte`, `gf_tb_verlauf`, `gf_tb_zeitstrahl` – nur für angemeldete GF lesbar (RLS, anon ohne Rechte), nie in Freigabelinks. Protokollpunkte, ToDos, Rückmeldungen und externe Zugänge gibt es dort nicht. Struktur: `sql/gf_bereich.sql`.
