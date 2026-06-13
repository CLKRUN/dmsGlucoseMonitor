import QtQuick
import Quickshell
import qs.Common
import qs.Services
import qs.Widgets
import qs.Modules.Plugins

PluginComponent {
    id: root

    // ---- Konfiguration (aus den Plugin-Einstellungen) ----------------------
    readonly property string source: pluginData.source || "nightscout"
    readonly property string nsUrl: (pluginData.nsUrl || "").replace(/\/+$/, "")
    readonly property string nsToken: pluginData.nsToken || ""
    readonly property string dexUser: pluginData.dexUser || ""
    readonly property string dexPassword: pluginData.dexPassword || ""
    readonly property string dexRegion: pluginData.dexRegion || "ous"
    readonly property string unitsSetting: pluginData.units || "auto"
    readonly property int lowThreshold: pluginData.lowThreshold || 70
    readonly property int highThreshold: pluginData.highThreshold || 180
    readonly property int urgentLow: pluginData.urgentLow || 55
    readonly property int urgentHigh: pluginData.urgentHigh || 250
    readonly property int pollInterval: pluginData.pollInterval || 60
    readonly property bool showDelta: pluginData.showDelta !== undefined ? pluginData.showDelta : true
    readonly property int staleMinutes: pluginData.staleMinutes || 15

    // ---- Laufzeit-Zustand --------------------------------------------------
    property real value: NaN          // letzter Wert in mg/dL
    property real prevValue: NaN       // vorheriger Wert in mg/dL (für Delta)
    property string trend: "None"      // normalisierter Trend-Schlüssel
    property var lastReading: null     // Date des letzten Messwerts
    property string errorText: ""
    property string nsUnits: "mgdl"    // aus Nightscout-Status (nur bei units=auto)
    property string dexSession: ""     // gecachte Dexcom-Session-ID
    property bool dexRetrying: false   // verhindert Re-Login-Endlosschleife
    property int ageTick: 0            // erzwingt Neuberechnung der Altersangabe

    // ---- Abgeleitete Werte -------------------------------------------------
    readonly property string effectiveUnits: {
        if (unitsSetting === "mgdl" || unitsSetting === "mmol")
            return unitsSetting;
        return source === "nightscout" ? nsUnits : "mgdl";
    }
    readonly property bool hasValue: !isNaN(value)
    readonly property real deltaMgdl: (!isNaN(value) && !isNaN(prevValue)) ? (value - prevValue) : NaN
    readonly property bool isStale: {
        ageTick; // Abhängigkeit, damit Timer neu auswertet
        return lastReading ? ((Date.now() - lastReading.getTime()) / 60000 > staleMinutes) : false;
    }
    readonly property string displayValue: hasValue ? root.formatValue(value, effectiveUnits) : "--"
    readonly property string deltaText: showDelta ? root.formatDelta(deltaMgdl, effectiveUnits) : ""
    readonly property string trendIconName: root.trendIcon(trend)
    readonly property color valueColor: {
        if (!hasValue || isStale)
            return Theme.surfaceVariantText;
        if (value <= urgentLow || value >= urgentHigh)
            return Theme.error;
        if (value < lowThreshold || value > highThreshold)
            return "#f5a623"; // amber: außerhalb Zielbereich
        return Theme.surfaceText; // im Zielbereich
    }

    // =======================================================================
    //  Helfer (inline, damit kein externer JS-Import nötig ist)
    // =======================================================================
    function dexAppId(region) {
        return region === "jp" ? "d8665ade-9673-4e27-9ff6-92db4ce13d13"
                               : "d89443d2-327c-4a6f-89e5-496bbb0317db";
    }

    function dexBaseUrl(region) {
        if (region === "us")
            return "https://share2.dexcom.com/ShareWebServices/Services";
        if (region === "jp")
            return "https://share.dexcom.jp/ShareWebServices/Services";
        return "https://shareous1.dexcom.com/ShareWebServices/Services";
    }

    function canonicalTrend(s) {
        var key = String(s).replace(/[\s_]/g, "").toLowerCase();
        switch (key) {
        case "doubleup":      return "DoubleUp";
        case "singleup":      return "SingleUp";
        case "fortyfiveup":   return "FortyFiveUp";
        case "flat":          return "Flat";
        case "fortyfivedown": return "FortyFiveDown";
        case "singledown":    return "SingleDown";
        case "doubledown":    return "DoubleDown";
        default:              return "None";
        }
    }

    function normalizeTrend(raw) {
        if (raw === undefined || raw === null)
            return "None";
        if (typeof raw === "number") {
            var byNum = ["None", "DoubleUp", "SingleUp", "FortyFiveUp", "Flat",
                         "FortyFiveDown", "SingleDown", "DoubleDown",
                         "NotComputable", "RateOutOfRange"];
            return canonicalTrend(byNum[raw] || "None");
        }
        return canonicalTrend(raw);
    }

    function trendIcon(trend) {
        switch (trend) {
        case "DoubleUp":      return "keyboard_double_arrow_up";
        case "SingleUp":      return "north";
        case "FortyFiveUp":   return "north_east";
        case "Flat":          return "trending_flat";
        case "FortyFiveDown": return "south_east";
        case "SingleDown":    return "south";
        case "DoubleDown":    return "keyboard_double_arrow_down";
        default:              return "help";
        }
    }

    function normUnits(u) {
        if (!u)
            return "mgdl";
        return String(u).toLowerCase().indexOf("mmol") >= 0 ? "mmol" : "mgdl";
    }

    function formatValue(mgdl, units) {
        if (mgdl === undefined || mgdl === null || isNaN(mgdl))
            return "--";
        if (units === "mmol")
            return (mgdl / 18.0).toFixed(1);
        return String(Math.round(mgdl));
    }

    function formatDelta(deltaMgdl, units) {
        if (deltaMgdl === undefined || deltaMgdl === null || isNaN(deltaMgdl))
            return "";
        var sign = deltaMgdl > 0 ? "+" : (deltaMgdl < 0 ? "-" : "±");
        var mag = Math.abs(deltaMgdl);
        if (units === "mmol")
            return sign + (mag / 18.0).toFixed(1);
        return sign + String(Math.round(mag));
    }

    function unitLabel(units) {
        return units === "mmol" ? "mmol/L" : "mg/dL";
    }

    function parseDexcomDate(s) {
        if (!s)
            return NaN;
        var m = /\/Date\((\d+)/.exec(String(s));
        return m ? parseInt(m[1], 10) : NaN;
    }

    function stripQuotes(s) {
        if (!s)
            return "";
        return String(s).replace(/^\s*"|"\s*$/g, "");
    }

    function ageText(date) {
        if (!date)
            return "";
        var mins = Math.floor((Date.now() - date.getTime()) / 60000);
        if (mins < 1)
            return "gerade eben";
        if (mins === 1)
            return "vor 1 Min";
        if (mins < 60)
            return "vor " + mins + " Min";
        var h = Math.floor(mins / 60);
        return "vor " + h + " Std " + (mins % 60) + " Min";
    }

    // =======================================================================
    //  Polling
    // =======================================================================
    Timer {
        id: pollTimer
        interval: Math.max(30, root.pollInterval) * 1000
        running: true
        repeat: true
        onTriggered: root.refresh()
    }

    Timer {
        interval: 30000
        running: true
        repeat: true
        onTriggered: root.ageTick++
    }

    Component.onCompleted: refresh()
    onSourceChanged: { dexSession = ""; refresh(); }
    onNsUrlChanged: refresh()
    onNsTokenChanged: refresh()
    onDexUserChanged: { dexSession = ""; refresh(); }
    onDexPasswordChanged: { dexSession = ""; refresh(); }
    onDexRegionChanged: { dexSession = ""; refresh(); }

    function refresh() {
        if (source === "dexcom")
            refreshDexcom();
        else
            refreshNightscout();
    }

    function applyReading(mgdl, prevMgdl, rawTrend, dateMs) {
        root.value = mgdl;
        root.prevValue = (prevMgdl === undefined || prevMgdl === null) ? NaN : prevMgdl;
        root.trend = normalizeTrend(rawTrend);
        root.lastReading = (dateMs && !isNaN(dateMs)) ? new Date(dateMs) : new Date();
        root.errorText = "";
        root.ageTick++;
    }

    function fail(msg) {
        root.errorText = msg;
        console.warn("[GlucoseMonitor] " + msg);
    }

    // -- HTTP-Helfer ---------------------------------------------------------
    function httpGet(url, onOk, onErr) {
        var xhr = new XMLHttpRequest();
        xhr.open("GET", url);
        xhr.setRequestHeader("Accept", "application/json");
        xhr.onreadystatechange = function () {
            if (xhr.readyState !== XMLHttpRequest.DONE)
                return;
            if (xhr.status >= 200 && xhr.status < 300)
                onOk(xhr.responseText);
            else
                onErr(xhr.status, xhr.responseText);
        };
        xhr.send();
    }

    function httpPostJson(url, bodyObj, onOk, onErr) {
        var xhr = new XMLHttpRequest();
        xhr.open("POST", url);
        xhr.setRequestHeader("Content-Type", "application/json");
        xhr.setRequestHeader("Accept", "application/json");
        xhr.onreadystatechange = function () {
            if (xhr.readyState !== XMLHttpRequest.DONE)
                return;
            if (xhr.status >= 200 && xhr.status < 300)
                onOk(xhr.responseText);
            else
                onErr(xhr.status, xhr.responseText);
        };
        xhr.send(JSON.stringify(bodyObj));
    }

    // =======================================================================
    //  Nightscout
    // =======================================================================
    function refreshNightscout() {
        if (!nsUrl) {
            fail("Keine Nightscout-URL konfiguriert");
            return;
        }
        if (unitsSetting === "auto")
            fetchNsStatus(fetchNsEntries);
        else
            fetchNsEntries();
    }

    function fetchNsStatus(next) {
        var url = nsUrl + "/api/v1/status.json" + (nsToken ? ("?token=" + encodeURIComponent(nsToken)) : "");
        httpGet(url, function (txt) {
            try {
                var st = JSON.parse(txt);
                if (st && st.settings && st.settings.units)
                    root.nsUnits = normUnits(st.settings.units);
            } catch (e) {}
            next();
        }, function () { next(); });
    }

    function fetchNsEntries() {
        var url = nsUrl + "/api/v1/entries.json?count=2"
                + (nsToken ? ("&token=" + encodeURIComponent(nsToken)) : "");
        httpGet(url, function (txt) {
            try {
                var arr = JSON.parse(txt);
                if (!arr || arr.length === 0) {
                    fail("Keine Nightscout-Werte erhalten");
                    return;
                }
                var cur = arr[0];
                var prev = arr.length > 1 ? arr[1] : null;
                applyReading(Number(cur.sgv),
                             prev ? Number(prev.sgv) : null,
                             cur.direction,
                             cur.date);
            } catch (e) {
                fail("Nightscout-Antwort ungültig: " + e);
            }
        }, function (status) {
            fail("Nightscout HTTP " + status + (status === 401 ? " (Token prüfen)" : ""));
        });
    }

    // =======================================================================
    //  Dexcom Share
    // =======================================================================
    function refreshDexcom() {
        if (!dexUser || !dexPassword) {
            fail("Dexcom-Zugangsdaten fehlen");
            return;
        }
        if (dexSession)
            dexRead();
        else
            dexAuthenticate();
    }

    function dexAuthenticate() {
        var base = dexBaseUrl(dexRegion);
        var appId = dexAppId(dexRegion);
        httpPostJson(base + "/General/AuthenticatePublisherAccount",
                     { accountName: dexUser, password: dexPassword, applicationId: appId },
                     function (txt) {
                         var accountId = stripQuotes(txt);
                         if (!accountId || accountId === "00000000-0000-0000-0000-000000000000") {
                             fail("Dexcom-Login fehlgeschlagen (Account)");
                             return;
                         }
                         dexLogin(accountId);
                     },
                     function (status) {
                         fail("Dexcom Auth HTTP " + status);
                     });
    }

    function dexLogin(accountId) {
        var base = dexBaseUrl(dexRegion);
        var appId = dexAppId(dexRegion);
        httpPostJson(base + "/General/LoginPublisherAccountById",
                     { accountId: accountId, password: dexPassword, applicationId: appId },
                     function (txt) {
                         var sid = stripQuotes(txt);
                         if (!sid || sid === "00000000-0000-0000-0000-000000000000") {
                             fail("Dexcom-Login fehlgeschlagen (Session)");
                             return;
                         }
                         root.dexSession = sid;
                         root.dexRetrying = false;
                         dexRead();
                     },
                     function (status) {
                         fail("Dexcom Login HTTP " + status + (status === 500 ? " (Zugangsdaten prüfen)" : ""));
                     });
    }

    function dexRead() {
        var base = dexBaseUrl(dexRegion);
        var url = base + "/Publisher/ReadPublisherLatestGlucoseValues"
                + "?sessionId=" + encodeURIComponent(dexSession)
                + "&minutes=1440&maxCount=2";
        httpPostJson(url, {}, function (txt) {
            try {
                var arr = JSON.parse(txt);
                if (!arr || arr.length === 0) {
                    fail("Keine Dexcom-Werte erhalten");
                    return;
                }
                var cur = arr[0];
                var prev = arr.length > 1 ? arr[1] : null;
                applyReading(Number(cur.Value),
                             prev ? Number(prev.Value) : null,
                             cur.Trend,
                             parseDexcomDate(cur.WT));
            } catch (e) {
                fail("Dexcom-Antwort ungültig: " + e);
            }
        }, function (status, body) {
            var invalid = status === 500 || (body && body.indexOf("SessionId") >= 0);
            if (invalid && !dexRetrying) {
                dexRetrying = true;
                root.dexSession = "";
                dexAuthenticate();
            } else {
                fail("Dexcom Read HTTP " + status);
            }
        });
    }

    // =======================================================================
    //  Bar-Pills
    // =======================================================================
    horizontalBarPill: Component {
        Row {
            spacing: Theme.spacingXS

            StyledText {
                text: root.displayValue
                color: root.valueColor
                font.pixelSize: Theme.fontSizeMedium
                font.weight: Font.Bold
                anchors.verticalCenter: parent.verticalCenter
            }

            DankIcon {
                name: root.trendIconName
                color: root.valueColor
                size: Theme.iconSize - 6
                anchors.verticalCenter: parent.verticalCenter
                visible: root.hasValue
            }

            StyledText {
                text: root.deltaText
                color: Theme.surfaceVariantText
                font.pixelSize: Theme.fontSizeSmall
                anchors.verticalCenter: parent.verticalCenter
                visible: root.showDelta && root.deltaText.length > 0 && root.hasValue
            }
        }
    }

    verticalBarPill: Component {
        Column {
            spacing: 0

            StyledText {
                text: root.displayValue
                color: root.valueColor
                font.pixelSize: Theme.fontSizeSmall
                font.weight: Font.Bold
                anchors.horizontalCenter: parent.horizontalCenter
            }

            DankIcon {
                name: root.trendIconName
                color: root.valueColor
                size: Theme.iconSize - 8
                anchors.horizontalCenter: parent.horizontalCenter
                visible: root.hasValue
            }
        }
    }

    // =======================================================================
    //  Detail-Popout
    // =======================================================================
    popoutWidth: 320
    popoutHeight: 260

    popoutContent: Component {
        PopoutComponent {
            id: popout
            headerText: "Blutzucker"
            detailsText: root.source === "dexcom" ? "Quelle: Dexcom Share" : "Quelle: Nightscout"
            showCloseButton: true

            Column {
                width: parent.width
                spacing: Theme.spacingS

                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: Theme.spacingS

                    StyledText {
                        text: root.displayValue
                        color: root.valueColor
                        font.pixelSize: Theme.fontSizeXLarge * 1.6
                        font.weight: Font.Bold
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    DankIcon {
                        name: root.trendIconName
                        color: root.valueColor
                        size: Theme.iconSize + 8
                        anchors.verticalCenter: parent.verticalCenter
                        visible: root.hasValue
                    }
                }

                StyledText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: root.unitLabel(root.effectiveUnits)
                        + (root.deltaText.length > 0 ? ("   Δ " + root.deltaText) : "")
                    color: Theme.surfaceVariantText
                    font.pixelSize: Theme.fontSizeMedium
                }

                Rectangle {
                    width: parent.width
                    height: 1
                    color: Theme.surfaceContainerHighest
                }

                StyledText {
                    width: parent.width
                    text: root.lastReading
                        ? ("Letzter Wert: " + root.ageText(root.lastReading)
                           + "  ·  " + Qt.formatTime(root.lastReading, "hh:mm"))
                        : "Noch keine Daten"
                    color: root.isStale ? "#f5a623" : Theme.surfaceText
                    font.pixelSize: Theme.fontSizeMedium
                    wrapMode: Text.WordWrap
                }

                StyledText {
                    width: parent.width
                    text: "Zielbereich: " + root.lowThreshold + "–" + root.highThreshold + " mg/dL"
                    color: Theme.surfaceVariantText
                    font.pixelSize: Theme.fontSizeSmall
                    wrapMode: Text.WordWrap
                }

                StyledText {
                    width: parent.width
                    text: root.errorText
                    color: Theme.error
                    font.pixelSize: Theme.fontSizeSmall
                    wrapMode: Text.WordWrap
                    visible: root.errorText.length > 0
                }
            }
        }
    }
}
