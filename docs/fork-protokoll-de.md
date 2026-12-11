# Fork-Protokoll: CleanFrame auf einem Samsung QE55Q80B

Dieser Fork von [nthnclrk/CleanFrame](https://github.com/nthnclrk/CleanFrame) wird als Startoberfläche
für einen Samsung-Fernseher genutzt, der **keine** The Frame ist. Diese Datei protokolliert jeden Schritt,
der am Fork und für die Installation gemacht wurde – in der Reihenfolge, in der er passiert ist.

Private Werte (IP-Adressen, DUID, Zertifikate, Passwörter) stehen bewusst **nicht** hier, weil das
Repo öffentlich ist. Das entspricht den Regeln in `AGENTS.md` des Originalprojekts.

## Ausgangslage (11.12.2026)

| Punkt | Wert |
| --- | --- |
| Fernseher | Samsung **QE55Q80BATXXH** (Q80B, Modelljahr 2022) |
| Firmware | **T-PTMDEUC-1722.1**, BT-S |
| Erwartete Tizen-Version | 6.5 (Modelljahr 2022) – über dem Installationsminimum 5.0 von CleanFrame. Noch nicht am Gerät ausgelesen. |
| PC | Linux, im selben Netz wie der TV |
| Developer Mode | Am TV bereits aktiv, Host-PC-IP = IP des Linux-PCs |
| Vorhandene Sideload-App | **Vetro**, früher mit **Apps2Samsung** installiert – soll sauber entfernt werden |
| Signier-Werkzeug | Apps2Samsung (erstellt Samsung-Zertifikate selbst, unterstützt „Custom WGT“) |

Der Referenz-TV des Originalprojekts ist eine The Frame LS03D mit Tizen 9.0. Der Q80B ist ein anderes Gerät;
alles Gerätespezifische gilt hier als **ungetestet**, bis es am Bildschirm bestätigt ist.

## Schritt 0 – Fork angelegt

- Fork `Zogl/CleanFrame` von `nthnclrk/CleanFrame` (nur `main`) über die GitHub-Weboberfläche erstellt.
- Änderungen werden als einzelne Commits über den GitHub-Web-Editor eingespielt, damit jede Änderung
  in der Commit-Historie nachvollziehbar bleibt.

## Schritt 1 – Repo geklont und geprüft (Cloud-Arbeitsumgebung, kein TV-Kontakt)

- Upstream-Stand geklont (Version 0.7.0 laut `package.json`).
- Gelesen: `README.md`, `AGENTS.md`, `docs/for-agents.md`, `docs/agent-tv-setup-guide.md`.
- `npm ci` und `npm run check` ausgeführt: Lint, Quellprüfungen und 10/10 synthetische Geräte-Tests bestanden.
- `npm run check:public`: keine proprietären Schriften im Repo.

## Schritt 2 – Eigene App-Identität

Die Upstream-Identität `nClrkHome1.FrameHome` gehört dem ursprünglichen Autor und wird **nicht** verwendet.
Für diesen Fork wurde eine eigene, zufällige Identität erzeugt:

| Feld | Wert |
| --- | --- |
| Package-ID | `Du3XNYXC92` |
| App-ID | `Du3XNYXC92.CleanFrame` |

Die Quell-`app/config.xml` bleibt unverändert (die Upstream-Prüfungen in `scripts/check.py` erwarten das).
Die eigene Identität wird erst beim Paketieren in das Manifest geschrieben – derselbe Mechanismus
(`override_identity`), den auch das offizielle `scripts/package.py` nutzt. Zur Laufzeit liest die App ihre
eigene ID über Tizen aus (`app/device.js`), deshalb blendet sie sich auch mit der neuen ID korrekt aus der
App-Liste aus.

## Schritt 3 – Neues Skript `scripts/export-personal.py`

Das Upstream-Skript `scripts/package.py` signiert über eine lokale Tizen-Studio-Installation. Hier signiert
Apps2Samsung, deshalb wird ein **unsigniertes** Paket mit eigener Identität gebraucht. Das neue Skript:

```sh
npm ci
python3 scripts/export-personal.py Du3XNYXC92
# -> dist/CleanFrame-Du3XNYXC92-unsigned.wgt
```

- nimmt nur die freien Schriften (Manrope, Geist, Newsreader),
- setzt Package- und App-ID im Manifest und prüft das Ergebnis,
- legt `LICENSE` und `THIRD_PARTY_NOTICES.md` bei,
- verbindet sich mit keinem TV und braucht keine Zugangsdaten.

`.wgt`-Dateien sind per `.gitignore` vom Repo ausgeschlossen; das Paket wird jedes Mal neu gebaut.
Erster Build am 11.12.2026: `CleanFrame-Du3XNYXC92-unsigned.wgt`, ca. 15,8 MB.

## Schritt 4 – Vetro entfernen (am Fernseher, manuell)

1. Home-Taste → **Apps** → oben rechts das **Zahnrad** (App-Einstellungen).
2. **Vetro** auswählen → **Löschen** → bestätigen.
3. Prüfen, dass Vetro nicht mehr unter Apps erscheint.

Status: _offen – wird nach der Durchführung hier eingetragen._

## Schritt 5 – CleanFrame mit Apps2Samsung installieren

1. PC und TV eingeschaltet, TV im Developer Mode (Host-PC-IP = dieser PC).
2. Apps2Samsung (aktuelle Version) starten, den Fernseher auswählen.
3. Als App **Custom WGT File** wählen und `CleanFrame-Du3XNYXC92-unsigned.wgt` auswählen.
4. **Install**. Apps2Samsung signiert mit seinem Samsung-Zertifikat für diesen TV.
5. Am TV: **Apps** → CleanFrame öffnen.

Status: _offen._

## Schritt 6 – Sichtprüfung am TV

Mit der Fernbedienung prüfen und hier eintragen:

- [ ] App startet, Hintergrundbild und Uhr erscheinen
- [ ] Pfeiltasten, OK und Zurück funktionieren
- [ ] Einstellungen → Apps: installierte Apps werden gefunden
- [ ] Eine App (z. B. Netflix oder YouTube) startet aus CleanFrame heraus
- [ ] Einstellungen → Samsung → Inputs: HDMI-Quellen werden gefunden

## Bewusst nicht gemacht

- **Keine Änderung der nativen Home-Taste / des Startverhaltens.** Der Helfer in `scripts/native-home/`
  ist an das Referenzgerät (The Frame, Tizen 9) gebunden, undokumentiert und kann das normale
  Home-Verhalten beschädigen. Das wäre ein eigener, separat freizugebender Schritt.
- Keine Werkseinstellungen, kein Firmware-Downgrade, kein Root.
