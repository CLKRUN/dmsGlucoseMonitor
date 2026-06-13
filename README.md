# Glucose Monitor – DankMaterialShell Plugin

A bar widget for [DankMaterialShell](https://danklinux.com/docs/dankmaterialshell/plugins-overview)
(Dank Linux) that shows your **current blood glucose value with a trend arrow** in the DankBar.

Data sources:

- **Nightscout** – via the REST API of your own instance
- **Dexcom Share** – real-time values straight from Dexcom (login with your account)

## Features

- Current value + trend arrow (↗ → ↘ etc.) rendered as a Material symbol
- Color-coded thresholds (in-range / high-low / urgent high-low), all configurable
- Delta to the previous value (e.g. `+3`)
- Unit `mg/dL` or `mmol/L` (auto-detected from Nightscout, or set manually)
- Detail popout on click: large value, reading age, source, unit, errors
- Stale-data detection (greyed out)

## Installation

DankMaterialShell loads plugins from `~/.config/DankMaterialShell/plugins/`.

```bash
# Option A: copy
cp -r GlucoseMonitor ~/.config/DankMaterialShell/plugins/GlucoseMonitor

# Option B: symlink (handy for development / live reload)
ln -sf "$(pwd)/GlucoseMonitor" ~/.config/DankMaterialShell/plugins/GlucoseMonitor
```

Then, in DankMaterialShell:

1. **Settings → Plugins → "Scan for Plugins"**
2. Enable *Glucose Monitor*
3. Add the widget to your DankBar layout
4. Reload the shell: `dms restart`

> **Note:** `dms ipc call plugins reload` / "Scan" does **not** pick up changes to QML files
> (the compiled component is cached). After editing any plugin file, run a full `dms restart`.

## Configuration

In **Settings → Plugins → Glucose Monitor**:

### Nightscout
- **Server URL** – e.g. `https://my-instance.example.com` (no trailing `/`)
- **Access token** – from Nightscout (*Admin Tools → Subjects*). Can be left empty for a
  publicly readable instance.

### Dexcom Share
- **Region** – `Outside US` (EU and others), `US`, or `Japan`
- **Username / password** – your Dexcom account

> **Requirement:** "Share" must be enabled in the Dexcom app (at least one follower set up),
> otherwise the API returns no values.
>
> **Security note:** The password is stored unencrypted in the plugin configuration
> (`~/.config/DankMaterialShell/`), because DankMaterialShell does not provide a secret-storage API.

### Display & thresholds
Unit, delta display, target range (low/high), urgent limits, refresh interval and the
"stale after" threshold are all configurable. Threshold values are always entered in **mg/dL**
(even when the display uses mmol/L).

## Files

| File | Purpose |
|------|---------|
| `plugin.json` | Manifest |
| `GlucoseWidget.qml` | Main widget: polling, pills, detail popout, helpers |
| `GlucoseSettings.qml` | Settings UI |

## Notes

- The Dexcom Share endpoint is **unofficial** and may change on Dexcom's side.
- The official Dexcom API (developer.dexcom.com) only provides delayed values and is
  intentionally not used here.
- This plugin is for display only and is **not a medical device** – do not make
  therapy decisions based on this display alone.

## License

[MIT](LICENSE) © 2026 CLKRUN
