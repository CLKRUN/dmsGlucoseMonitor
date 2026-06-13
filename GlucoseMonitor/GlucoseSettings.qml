import QtQuick
import qs.Common
import qs.Widgets
import qs.Modules.Plugins

PluginSettings {
    id: root
    pluginId: "glucoseMonitor"

    StyledText {
        width: parent.width
        text: "Datenquelle"
        font.pixelSize: Theme.fontSizeLarge
        font.weight: Font.Bold
        color: Theme.surfaceText
    }

    SelectionSetting {
        settingKey: "source"
        label: "Quelle"
        description: "Woher die Blutzuckerwerte geholt werden"
        options: [
            { label: "Nightscout", value: "nightscout" },
            { label: "Dexcom Share", value: "dexcom" }
        ]
        defaultValue: "nightscout"
    }

    // ---- Nightscout --------------------------------------------------------
    StyledText {
        width: parent.width
        text: "Nightscout"
        font.pixelSize: Theme.fontSizeLarge
        font.weight: Font.Bold
        color: Theme.surfaceText
    }

    StringSetting {
        settingKey: "nsUrl"
        label: "Server-URL"
        description: "Basis-URL deiner Nightscout-Instanz (ohne abschließenden /)"
        placeholder: "https://meine-instanz.herokuapp.com"
        defaultValue: ""
    }

    StringSetting {
        settingKey: "nsToken"
        label: "Access-Token"
        description: "Token aus Nightscout (Admin Tools → Subjects). Bei öffentlicher Instanz leer lassen."
        placeholder: "name-0123456789abcdef"
        defaultValue: ""
    }

    // ---- Dexcom Share ------------------------------------------------------
    StyledText {
        width: parent.width
        text: "Dexcom Share"
        font.pixelSize: Theme.fontSizeLarge
        font.weight: Font.Bold
        color: Theme.surfaceText
    }

    StyledText {
        width: parent.width
        text: "Hinweis: Das Passwort wird unverschlüsselt in der Plugin-Konfiguration gespeichert. "
            + "Dexcom Share muss in der Dexcom-App aktiviert sein (mind. ein Follower)."
        font.pixelSize: Theme.fontSizeSmall
        color: Theme.surfaceVariantText
        wrapMode: Text.WordWrap
    }

    SelectionSetting {
        settingKey: "dexRegion"
        label: "Region"
        description: "Server-Region des Dexcom-Kontos"
        options: [
            { label: "Außerhalb USA (EU u.a.)", value: "ous" },
            { label: "USA", value: "us" },
            { label: "Japan", value: "jp" }
        ]
        defaultValue: "ous"
    }

    StringSetting {
        settingKey: "dexUser"
        label: "Benutzername / E-Mail"
        description: "Dexcom-Account (oder Telefonnummer mit +Ländervorwahl)"
        placeholder: "name@example.com"
        defaultValue: ""
    }

    StringSetting {
        settingKey: "dexPassword"
        label: "Passwort"
        description: "Passwort des Dexcom-Accounts (Klartext-Speicherung, siehe Hinweis)"
        placeholder: "••••••••"
        defaultValue: ""
    }

    // ---- Anzeige -----------------------------------------------------------
    StyledText {
        width: parent.width
        text: "Anzeige"
        font.pixelSize: Theme.fontSizeLarge
        font.weight: Font.Bold
        color: Theme.surfaceText
    }

    SelectionSetting {
        settingKey: "units"
        label: "Einheit"
        description: "Automatisch übernimmt die Einheit aus Nightscout (Dexcom ist immer mg/dL)"
        options: [
            { label: "Automatisch", value: "auto" },
            { label: "mg/dL", value: "mgdl" },
            { label: "mmol/L", value: "mmol" }
        ]
        defaultValue: "auto"
    }

    ToggleSetting {
        settingKey: "showDelta"
        label: "Delta anzeigen"
        description: "Veränderung zum vorherigen Wert (z.B. +3) anzeigen"
        defaultValue: true
    }

    // ---- Schwellenwerte (immer in mg/dL) -----------------------------------
    StyledText {
        width: parent.width
        text: "Schwellenwerte (mg/dL)"
        font.pixelSize: Theme.fontSizeLarge
        font.weight: Font.Bold
        color: Theme.surfaceText
    }

    SliderSetting {
        settingKey: "urgentLow"
        label: "Dringend niedrig"
        description: "Wert ≤ diesem Grenzwert wird rot dargestellt"
        defaultValue: 55
        minimum: 40
        maximum: 90
        unit: "mg/dL"
        leftIcon: "arrow_downward"
    }

    SliderSetting {
        settingKey: "lowThreshold"
        label: "Niedrig"
        description: "Untere Grenze des Zielbereichs"
        defaultValue: 70
        minimum: 50
        maximum: 120
        unit: "mg/dL"
    }

    SliderSetting {
        settingKey: "highThreshold"
        label: "Hoch"
        description: "Obere Grenze des Zielbereichs"
        defaultValue: 180
        minimum: 120
        maximum: 300
        unit: "mg/dL"
    }

    SliderSetting {
        settingKey: "urgentHigh"
        label: "Dringend hoch"
        description: "Wert ≥ diesem Grenzwert wird rot dargestellt"
        defaultValue: 250
        minimum: 180
        maximum: 400
        unit: "mg/dL"
        rightIcon: "arrow_upward"
    }

    // ---- Verhalten ---------------------------------------------------------
    StyledText {
        width: parent.width
        text: "Verhalten"
        font.pixelSize: Theme.fontSizeLarge
        font.weight: Font.Bold
        color: Theme.surfaceText
    }

    SliderSetting {
        settingKey: "pollInterval"
        label: "Aktualisierungsintervall"
        description: "Wie oft neue Werte abgerufen werden"
        defaultValue: 60
        minimum: 30
        maximum: 300
        unit: "s"
        leftIcon: "schedule"
    }

    SliderSetting {
        settingKey: "staleMinutes"
        label: "Veraltet ab"
        description: "Ab diesem Alter gilt der Wert als veraltet und wird ausgegraut"
        defaultValue: 15
        minimum: 5
        maximum: 60
        unit: "min"
    }
}
