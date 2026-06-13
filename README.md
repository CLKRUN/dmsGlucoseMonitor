# Glucose Monitor – DankMaterialShell Plugin

Ein Bar-Widget für [DankMaterialShell](https://danklinux.com/docs/dankmaterialshell/plugins-overview)
(Dank Linux), das den aktuellen **Blutzuckerwert mit Trendpfeil** in der DankBar anzeigt.

Datenquellen:

- **Nightscout** – über die REST-API deiner eigenen Instanz
- **Dexcom Share** – Echtzeitwerte direkt von Dexcom (Login mit Account-Daten)

## Funktionen

- Aktueller Wert + Trendpfeil (↗ → ↘ usw.) als Material-Symbol
- Farbliche Hervorhebung nach konfigurierbaren Schwellen
  (Zielbereich / hoch-niedrig / dringend hoch-niedrig)
- Delta zum vorherigen Wert (z. B. `+3`)
- Einheit `mg/dL` oder `mmol/L` (automatisch aus Nightscout oder manuell)
- Detail-Popup beim Klick: großer Wert, Alter des Werts, Quelle, Einheit, Fehler
- Erkennung veralteter Werte (ausgegraut)

## Installation

DankMaterialShell lädt Plugins aus `~/.config/DankMaterialShell/plugins/`.

```bash
# Variante A: kopieren
cp -r GlucoseMonitor ~/.config/DankMaterialShell/plugins/GlucoseMonitor

# Variante B: Symlink (praktisch für Entwicklung / Live-Reload)
ln -sf "$(pwd)/GlucoseMonitor" ~/.config/DankMaterialShell/plugins/GlucoseMonitor
```

Danach in DankMaterialShell:

1. **Settings → Plugins → „Scan for Plugins“**
2. *Glucose Monitor* aktivieren
3. Widget zur DankBar-Anordnung hinzufügen
4. Shell neu laden: `dms restart` (oder `dms ipc call plugins reload glucoseMonitor`)

## Konfiguration

In **Settings → Plugins → Glucose Monitor**:

### Nightscout
- **Server-URL** – z. B. `https://meine-instanz.example.com` (ohne abschließenden `/`)
- **Access-Token** – aus Nightscout (*Admin Tools → Subjects*). Bei öffentlich lesbarer
  Instanz kann das Feld leer bleiben.

### Dexcom Share
- **Region** – `Außerhalb USA` (EU u. a.), `USA` oder `Japan`
- **Benutzername / Passwort** – dein Dexcom-Account

> **Voraussetzung:** „Share“ muss in der Dexcom-App aktiviert sein (mindestens ein Follower
> eingerichtet), sonst liefert die Schnittstelle keine Werte.
>
> **Sicherheitshinweis:** Das Passwort wird unverschlüsselt in der Plugin-Konfiguration
> (`~/.config/DankMaterialShell/`) gespeichert, da DankMaterialShell keine Secret-Storage-API
> bereitstellt.

### Anzeige & Schwellen
Einheit, Delta-Anzeige, Zielbereich (niedrig/hoch), dringende Grenzwerte, Aktualisierungs­intervall
und „veraltet ab“ sind frei einstellbar. Schwellenwerte werden immer in **mg/dL** angegeben
(auch bei mmol/L-Anzeige).

## Dateien

| Datei | Zweck |
|-------|-------|
| `plugin.json` | Manifest |
| `GlucoseWidget.qml` | Haupt-Widget: Polling, Pills, Detail-Popout, Helfer |
| `GlucoseSettings.qml` | Einstellungs-UI |

## Hinweise

- Die Dexcom-Share-Schnittstelle ist **inoffiziell** und kann sich seitens Dexcom ändern.
- Die offizielle Dexcom-API (developer.dexcom.com) liefert nur verzögerte Werte und wird
  hier bewusst nicht verwendet.
- Dieses Plugin dient der Anzeige und ist **kein Medizinprodukt** – triff keine
  Therapieentscheidungen allein auf Basis dieser Anzeige.

## Lizenz

[MIT](LICENSE) © 2026 CLKRUN
