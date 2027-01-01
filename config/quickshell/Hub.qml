pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import Quickshell.Services.Mpris
import Quickshell.Services.Notifications
import Quickshell.Services.UPower
import Quickshell.Hyprland

Singleton {
    id: st

    // ---- Pill UI State ----
    property bool open: false
    property string tab: "run" // run | ctrl | win | clip | emoji | notif | cal | wall | keys | settings | power
    property int tabDir: 1 // +1 forward | -1 backward for directional tab glide
    property bool dnd: false
    onDndChanged: if (settingsLoaded) saveSetting("dnd", dnd)
    property bool caffeine: false
    property bool nightLight: false
    property bool gameMode: false
    property string wsStyle: "dots" // dots | icons | clean
    property string batStyle: "cells" // cells | text | ring
    property string animStyle: "silk" // silk | liquid | spring | instant
    property real animSpeed: 1.0
    function setAnimSpeed(v) { animSpeed = Math.max(0.5, Math.min(1.8, Math.round(v * 10) / 10)); saveSetting("animSpeed", animSpeed); }
    readonly property bool isInstant: animStyle === "instant"
    // Tuned for 60Hz+ silky, fast, flowing motion with zero sluggish tails
    readonly property int animDur: isInstant ? 1 : Math.round((animStyle === "liquid" ? 155 : (animStyle === "spring" ? 150 : 125)) * animSpeed)
    readonly property int animFast: isInstant ? 1 : Math.round((animStyle === "liquid" ? 95 : (animStyle === "spring" ? 90 : 80)) * animSpeed)
    readonly property int animOpen: isInstant ? 1 : Math.round((animStyle === "liquid" ? 190 : (animStyle === "spring" ? 185 : 155)) * animSpeed)
    readonly property int animClose: isInstant ? 1 : Math.round((animStyle === "liquid" ? 135 : (animStyle === "spring" ? 125 : 110)) * animSpeed)
    // Pill item reveal/collapse: crisp, fluid hover expansion with zero lag
    readonly property int animReveal: isInstant ? 1 : Math.round((animStyle === "liquid" ? 180 : (animStyle === "spring" ? 170 : 145)) * animSpeed)
    readonly property int animEase: animStyle === "spring" ? Easing.OutBack : (isInstant ? Easing.Linear : Easing.OutQuart)
    readonly property real animOver: animStyle === "spring" ? 1.05 : 1.0
    // Signature Bezier curves for hero pill open/close/reveal (Qt 6BezierSpline: x1,y1, x2,y2, 1,1)
    readonly property int animCurveType: isInstant ? Easing.Linear : (animStyle === "spring" ? Easing.OutBack : Easing.BezierSpline)
    readonly property var animCurve: animStyle === "liquid"
        ? [0.18, 0.96, 0.28, 1.0, 1.0, 1.0]
        : [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
    readonly property var animCloseCurve: [0.28, 0.0, 0.18, 1.0, 1.0, 1.0]
    readonly property int animScrollDur: isInstant ? 1 : Math.round((animStyle === "liquid" ? 190 : (animStyle === "spring" ? 165 : 135)) * animSpeed)
    readonly property int animScrollEase: animStyle === "spring" ? Easing.OutBack : (isInstant ? Easing.Linear : Easing.OutQuart)
    property bool autoPower: false
    property bool hideOnFullscreen: true
    // ---- Pill item visibility modes ----
    // off | auto (only when it has something to say) | hover (while hovering) | always
    property var pillModes: ({ ws: "always", clock: "always", date: "hover", bat: "auto", eq: "auto", notif: "auto", scratch: "auto", vol: "hover", media: "auto", net: "hover", cpu: "off", mic: "auto", caffeine: "auto", dnd: "auto", kbd: "off", bright: "off", mem: "off" })
    readonly property var pillItemKeys: ["ws", "clock", "date", "bat", "vol", "media", "net", "cpu", "mem", "mic", "bright", "kbd", "caffeine", "dnd", "eq", "notif", "scratch"]
    readonly property var pillItemMeta: ({
        ws:      { label: "Workspaces",       desc: "Only used workspaces appear, auto-grows" },
        clock:   { label: "Clock",            desc: "Current time" },
        date:    { label: "Date",             desc: "Day and date beside the clock" },
        bat:     { label: "Battery",          desc: "Level with cells, ring or text" },
        vol:     { label: "Volume",           desc: "Output level and icon" },
        media:   { label: "Now Playing",      desc: "Track title while music plays" },
        net:     { label: "Network",          desc: "Wi-Fi status icon" },
        cpu:     { label: "CPU Load",         desc: "Live processor load percentage" },
        eq:      { label: "Media EQ",         desc: "Animated bars while playing" },
        notif:   { label: "Notification Dot", desc: "Unread indicator dot" },
        scratch: { label: "Scratchpad",       desc: "Special workspace badge" },
        mem:     { label: "Memory Load",      desc: "RAM usage percentage" },
        mic:     { label: "Mic Muted",        desc: "Shown while the microphone is muted" },
        bright:  { label: "Brightness",       desc: "Display backlight level" },
        kbd:     { label: "Keyboard Layout",  desc: "Active keymap (e.g. US / IN)" },
        caffeine:{ label: "Caffeine",         desc: "Awake badge while idle inhibit is on" },
        dnd:     { label: "Do Not Disturb",   desc: "Quiet mode badge" }
    })
    property bool pillHovered: false
    // Keyboard-driven hover (toggle via keybind / IPC)
    property bool pillKeyHovered: false
    function togglePillHover() { st.pillKeyHovered = !st.pillKeyHovered; }
    readonly property var pillModeOrder: ["off", "auto", "hover", "always"]
    function pillMode(k) { return st.pillModes[k] || "off" }
    // autoOk: whether this item currently has something to say
    function pillShow(k, autoOk) {
        const m = st.pillModes[k] || "off";
        if (m === "always") return true;
        if (m === "hover") return st.pillHovered || st.pillKeyHovered;
        if (m === "auto") return autoOk === true;
        return false;
    }
    function cyclePillMode(k, d) {
        const order = st.pillModeOrder;
        const i = Math.max(0, order.indexOf(st.pillModes[k] || "off"));
        const next = order[(i + (d || 1) + order.length) % order.length];
        const m = Object.assign({}, st.pillModes);
        m[k] = next;
        st.pillModes = m;
        saveSetting("pillModes", m);
    }
    property string timeFormat: "24h" // 24h | 24h_sec | 12h | 12h_sec
    property string timeDateMode: "time" // time | day | date | full
    property bool showWs: true
    property bool showTime: true
    property bool showBat: true
    property bool showEq: true
    property bool showNotifDot: true
    property bool showScratch: true
    property int pillTop: 3
    property int pillHeight: 30
    property int pillWidth: 440
    readonly property var tabOrder: ["run", "ctrl", "win", "clip", "emoji", "cal", "wall", "keys", "settings", "power"]

    property string pendingRefreshTab: ""
    Timer {
        id: openRefreshTimer
        interval: Math.max(120, st.animOpen + 40)
        onTriggered: {
            if (!st.open) return;
            st.runTabRefresh(st.pendingRefreshTab);
        }
    }
    function runTabRefresh(name) {
        if (name === "run") {
            if (Object.keys(st.iconFiles).length < 50 || (Date.now() - st.lastIconScanMs) > 5000) refreshIcons();
        }
        else if (name === "win") refreshWindows();
        else if (name === "ctrl") {
            refreshNetwork();
            refreshBluetooth();
            refreshBrightness();
            refreshProfile();
        } else if (name === "clip") refreshClip();
        else if (name === "cal") refreshStats();
        else if (name === "wall") refreshWalls();
        else if (name === "keys") refreshBinds();
        else if (name === "settings") {
            refreshHyprSettings();
            refreshBrightness();
            refreshProfile();
            refreshBluetooth();
            refreshWalls();
        }
    }

    function openTab(name) {
        const wasOpen = open;
        const oi = tabOrder.indexOf(tab);
        const ni = tabOrder.indexOf(name);
        if (oi >= 0 && ni >= 0 && oi !== ni) tabDir = ni > oi ? 1 : -1;
        tab = name;
        open = true;
        // Defer background polling past the open animation so frame 0..N stay 100% stutter-free!
        if (wasOpen) {
            openRefreshTimer.stop();
            runTabRefresh(name);
        } else {
            pendingRefreshTab = name;
            openRefreshTimer.restart();
        }
    }

    function toggleTab(name) {
        if (open && tab === name) open = false;
        else openTab(name);
    }

    function cycleTab(dir) {
        let i = tabOrder.indexOf(tab);
        if (i < 0) i = 0;
        openTab(tabOrder[(i + dir + tabOrder.length) % tabOrder.length]);
    }

    function close() { open = false; st.pillKeyHovered = false; }

    // ---- Clock (15s low-power tick, 1s only when seconds enabled) ----
    property string timeStr: Qt.formatTime(new Date(), "HH:mm")
    property string dateStr: Qt.formatDate(new Date(), "ddd, d MMM")
    property string pillDateStr: ""
    property string pillClockStr: timeStr
    function updateClock() {
        const d = new Date();
        const fmt = timeFormat === "12h" ? "h:mm AP" : (timeFormat === "12h_sec" ? "h:mm:ss AP" : (timeFormat === "24h_sec" ? "HH:mm:ss" : "HH:mm"));
        timeStr = Qt.formatTime(d, fmt);
        dateStr = Qt.formatDate(d, "ddd, d MMM");
        if (timeDateMode === "day") pillDateStr = Qt.formatDate(d, "ddd") + " ·";
        else if (timeDateMode === "date") pillDateStr = Qt.formatDate(d, "d MMM") + " ·";
        else if (timeDateMode === "full") pillDateStr = dateStr + " ·";
        else pillDateStr = "";
        pillClockStr = pillDateStr ? (pillDateStr + " " + timeStr) : timeStr;
    }
    Timer {
        interval: (st.timeFormat === "24h_sec" || st.timeFormat === "12h_sec") ? 1000 : 15000
        running: true
        repeat: true
        onTriggered: st.updateClock()
    }

    // ---- Inline OSD inside pill ----
    property bool osdActive: false
    property string osdIcon: ""
    property string osdLabel: ""
    property real osdVal: -1
    Timer { id: osdTimer; interval: 1600; onTriggered: st.osdActive = false }
    function showOsd(icon, label, val, ms) {
        osdIcon = icon;
        osdLabel = label;
        osdVal = val;
        osdActive = true;
        osdTimer.interval = (ms && ms > 0) ? ms : 1600;
        osdTimer.restart();
    }

    // ---- System event alerts in the pill (Wi-Fi / Bluetooth / battery / power) ----
    // Whatever changes by itself, the pill pops a short inline alert so nothing happens silently.
    property bool sysEventsOn: false        // false during startup state fill → no boot spam
    property string _wifiPrevSsid: ""
    property bool _wifiPrevOn: false
    property string _btPrevLink: ""
    property bool _btPrevOn: false
    property bool _batPrevCharging: false
    property bool _batLowSeen: false
    property bool _batCritSeen: false
    property bool _bat80Seen: false
    property bool _batFullSeen: false

    Timer {
        interval: 3200; running: true
        onTriggered: {
            st._wifiPrevSsid = st.wifiSsid;
            st._wifiPrevOn = st.wifiOn;
            st._btPrevOn = st.btOn;
            st._batPrevCharging = st.charging;
            st._batLowSeen = st.hasBat && st.batPct <= 15 && !st.charging;
            st._batCritSeen = st.hasBat && st.batPct <= 5 && !st.charging;
            st._bat80Seen = st.hasBat && st.charging && st.batPct >= 80;
            st._batFullSeen = st.hasBat && st.charging && st.batPct >= 100;
            st.sysEventsOn = true;
        }
    }

    // Wi-Fi: connect / disconnect / radio toggle (nmcli monitor wakes the state read instantly)
    onWifiSsidChanged: {
        const was = _wifiPrevSsid;
        _wifiPrevSsid = wifiSsid;
        if (!sysEventsOn || was === wifiSsid) return;
        if (wifiSsid.length > 0) showOsd(wifiIcon(), "Wi-Fi: " + wifiSsid, -1, 2400);
        else if (wifiOn) showOsd("network-wireless-offline-symbolic", "Wi-Fi disconnected", -1, 2400);
    }
    onWifiOnChanged: {
        const was = _wifiPrevOn;
        _wifiPrevOn = wifiOn;
        if (!sysEventsOn || was === wifiOn) return;
        if (!wifiOn) showOsd("network-wireless-disabled-symbolic", "Wi-Fi off", -1, 2000);
        else showOsd("network-wireless-connected-symbolic", "Wi-Fi on", -1, 1750);
    }
    Process {
        id: wMonitor
        running: true
        command: ["nmcli", "-t", "monitor"]
        environment: ({ "LC_ALL": "C" })
        stdout: SplitParser {
            onRead: line => {
                const l = (line || "").trim();
                if (!l) return;
                if (/using connection|connected|disconnected|connecting|unavailable|deactivating|Networkmanager is now|Connectivity is now/i.test(l)) wMonDelay.restart();
            }
        }
        onExited: wMonRespawn.restart()
    }
    Timer { id: wMonDelay; interval: 900; onTriggered: st.refreshNetwork() }
    Timer { id: wMonRespawn; interval: 6000; onTriggered: if (!wMonitor.running) wMonitor.running = true }

    // Bluetooth: link up / link down per device (light 3.5s poll of `devices Connected`)
    function btLinkKey() {
        const out = [];
        for (let i = 0; i < btDevices.length; i++) if (btDevices[i].connected) out.push(btDevices[i].name || btDevices[i].mac);
        return out.join("|");
    }
    Process {
        id: btLink
        command: ["bluetoothctl", "devices", "Connected"]
        stdout: StdioCollector {
            onStreamFinished: {
                const names = [];
                const ls = (text || "").split("\n");
                for (let i = 0; i < ls.length; i++) {
                    const m = ls[i].trim().match(/^Device\s+\S+\s+(.+)$/);
                    if (m && m[1].trim()) names.push(m[1].trim());
                }
                st.applyBtLink(names);
            }
        }
    }
    Timer { interval: 3500; running: true; repeat: true; triggeredOnStart: true; onTriggered: st.pollBtLink() }
    function pollBtLink() { if (!btLink.running) btLink.running = true; }
    function applyBtLink(names) {
        const key = names.join("|");
        const old = _btPrevLink;
        _btPrevLink = key;
        if (!sysEventsOn || key === old) return;
        const prev = old ? old.split("|") : [];
        for (let i = 0; i < names.length; i++)
            if (prev.indexOf(names[i]) < 0) showOsd("bluetooth-active-symbolic", "BT connected: " + names[i], -1, 2600);
        for (let i = 0; i < prev.length; i++)
            if (names.indexOf(prev[i]) < 0) showOsd("bluetooth-disconnected-symbolic", "BT disconnected: " + prev[i], -1, 2600);
        refreshBluetooth();
    }
    onBtOnChanged: {
        const was = _btPrevOn;
        _btPrevOn = btOn;
        if (!sysEventsOn || was === btOn) return;
        showOsd(btOn ? "bluetooth-active-symbolic" : "bluetooth-disabled-symbolic", btOn ? "Bluetooth on" : "Bluetooth off", -1, 1900);
    }

    // Battery: plugged in / on battery / low / full
    function notifyBatteryPlug() {
        const was = _batPrevCharging;
        _batPrevCharging = charging;
        if (!sysEventsOn || !hasBat || was === charging) return;
        if (charging) {
            _batFullSeen = false;
            _bat80Seen = batPct >= 80;
            showOsd("battery-level-80-charging-symbolic", "Charging · " + batLabel, -1, 2000);
        } else {
            _bat80Seen = false;
            showOsd("battery-level-80-symbolic", "On battery · " + batLabel, -1, 2000);
        }
    }
    onBatPctChanged: {
        if (!sysEventsOn || !hasBat) return;
        if (batPct > 20) _batLowSeen = false;
        if (batPct > 8) _batCritSeen = false;
        if (!charging || batPct < 76) _bat80Seen = false;
        if (batPct < 98) _batFullSeen = false;
        if (batPct <= 5 && !charging && !_batCritSeen) {
            _batCritSeen = true;
            _batLowSeen = true;
            showOsd("battery-caution-symbolic", "Battery critical · " + batLabel, -1, 4000);
        } else if (batPct <= 15 && !charging && !_batLowSeen) {
            _batLowSeen = true;
            showOsd("battery-low-symbolic", "Battery low · " + batLabel, -1, 3400);
        } else if (batPct >= 100 && charging && !_batFullSeen) {
            _batFullSeen = true;
            showOsd("battery-level-100-plugged-in-symbolic", "Battery full", -1, 2600);
        } else if (batPct >= 80 && batPct < 100 && charging && !_bat80Seen) {
            _bat80Seen = true;
            showOsd("battery-level-80-charging-symbolic", "80% · unplug for battery health", -1, 4200);
        }
    }

    // ---- Audio (PipeWire) ----
    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property PwNode source: Pipewire.defaultAudioSource
    readonly property real volume: sink?.audio ? sink.audio.volume : 0
    readonly property bool muted: sink?.audio ? sink.audio.muted : false
    readonly property bool micMuted: source?.audio ? source.audio.muted : false

    PwObjectTracker { objects: [st.sink, st.source] }

    function setVolume(v) {
        if (sink?.ready && sink?.audio) {
            sink.audio.volume = Math.max(0, Math.min(1, v));
            if (sink.audio.muted && v > 0) sink.audio.muted = false;
        }
    }
    function toggleMute() { if (sink?.ready && sink?.audio) sink.audio.muted = !sink.audio.muted; }
    function toggleMic() { if (source?.ready && source?.audio) source.audio.muted = !source.audio.muted; }
    function volIcon() {
        if (muted || volume <= 0.001) return "audio-volume-muted-symbolic";
        if (volume < 0.35) return "audio-volume-low-symbolic";
        if (volume < 0.7) return "audio-volume-medium-symbolic";
        return "audio-volume-high-symbolic";
    }

    // ---- Media (MPRIS) ----
    readonly property MprisPlayer player: {
        const list = Mpris.players.values;
        for (let i = 0; i < list.length; i++) if (list[i].isPlaying) return list[i];
        return list.length > 0 ? list[0] : null;
    }

    // ---- Battery (UPower, with sysfs fallback when EC omits full capacity) ----
    readonly property var bat: UPower.displayDevice
    readonly property bool hasBat: bat?.isPresent ?? false
    // Last known healthy full capacity (~29 Wh from UPower history before EC glitch)
    readonly property real batFallbackFullUWh: 29000000
    property bool batEstimated: false
    property int batFallbackPct: -1
    readonly property int batPct: !hasBat ? 100 : (batEstimated && batFallbackPct >= 0 ? batFallbackPct : Math.round((bat.percentage ?? 0) * 100))
    readonly property string batLabel: batEstimated ? ("~" + batPct + "%") : (batPct + "%")
    readonly property bool charging: hasBat && (
        bat.state === UPowerDeviceState.Charging ||
        bat.state === UPowerDeviceState.FullyCharged ||
        bat.state === UPowerDeviceState.PendingCharge
    )
    Process {
        id: batRead
        command: ["sh", "-c", "cat /sys/class/power_supply/BAT0/uevent 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                const raw = text.trim();
                if (!raw) {
                    st.batEstimated = false;
                    st.batFallbackPct = -1;
                    return;
                }
                let hasCap = false;
                let full = 0;
                let energyNow = -1;
                const lines = raw.split("\n");
                for (let i = 0; i < lines.length; i++) {
                    const line = lines[i];
                    if (line.startsWith("POWER_SUPPLY_CAPACITY=")) hasCap = true;
                    else if (line.startsWith("POWER_SUPPLY_ENERGY_FULL=") || line.startsWith("POWER_SUPPLY_CHARGE_FULL=")) {
                        const v = parseFloat(line.split("=")[1]);
                        if (!isNaN(v) && v > 0) full = v;
                    } else if (line.startsWith("POWER_SUPPLY_ENERGY_NOW=")) {
                        const v = parseFloat(line.split("=")[1]);
                        if (!isNaN(v) && v >= 0) energyNow = v;
                    }
                }
                if (!hasCap && full <= 0 && energyNow >= 0) {
                    st.batFallbackPct = Math.max(0, Math.min(100, Math.round((energyNow / st.batFallbackFullUWh) * 100)));
                    st.batEstimated = true;
                } else {
                    st.batEstimated = false;
                    st.batFallbackPct = -1;
                }
            }
        }
    }
    Timer {
        interval: 10000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: { batRead.running = false; batRead.running = true; }
    }
    onChargingChanged: {
        if (autoPower && settingsLoaded) setProfile(charging ? "balanced" : "power-saver");
        notifyBatteryPlug();
    }

    // ---- Notifications (native DBus replacement) ----
    property var notifs: []
    property var toast: null
    Timer { id: toastTimer; interval: 3800; onTriggered: st.toast = null }

    NotificationServer {
        keepOnReload: true
        actionsSupported: true
        bodySupported: true
        bodyMarkupSupported: false
        onNotification: n => {
            n.tracked = true;
            const e = {
                id: n.id,
                app: n.appName || "System",
                summary: n.summary || "",
                body: n.body || "",
                urgency: n.urgency,
                time: Qt.formatTime(new Date(), "HH:mm"),
                raw: n
            };
            st.notifs = [e].concat(st.notifs.slice(0, 49));
            if (!st.dnd && !st.open) {
                st.toast = e;
                toastTimer.restart();
            }
        }
    }
    function dismissNotif(id) {
        for (let i = 0; i < notifs.length; i++) {
            if (notifs[i].id === id) { try { notifs[i].raw?.dismiss(); } catch (e) {} break; }
        }
        notifs = notifs.filter(x => x.id !== id);
        if (toast && toast.id === id) toast = null;
    }
    function clearNotifs() {
        for (let i = 0; i < notifs.length; i++) try { notifs[i].raw?.dismiss(); } catch (e) {}
        notifs = [];
        toast = null;
    }

    // ---- Brightness ----
    property real brightness: 0.6
    Process {
        id: bRead
        command: ["sh", "-c", "brightnessctl -m 2>/dev/null | cut -d, -f4 | tr -d '%'"]
        stdout: StdioCollector {
            onStreamFinished: {
                const v = parseInt(text.trim(), 10);
                if (!isNaN(v)) st.brightness = Math.max(0.02, Math.min(1, v / 100));
            }
        }
    }
    Process { id: bSet }
    function refreshBrightness() { bRead.running = false; bRead.running = true; }
    function setBrightness(v) {
        const c = Math.max(0.02, Math.min(1, v));
        brightness = c;
        saveSetting("brightness", c);
        bSet.running = false;
        bSet.command = ["brightnessctl", "-q", "set", Math.round(c * 100) + "%"];
        bSet.running = true;
    }

    // ---- Wi-Fi (nmcli + live network scanner) ----
    property bool wifiOn: false
    property string wifiSsid: ""
    property int wifiSig: 0
    property var wifiList: []
    property bool wifiScanning: false
    property string wifiNeedPassSsid: ""
    property string wifiError: ""
    Process {
        id: wRead
        command: ["sh", "-c", "nmcli -t -f WIFI g 2>/dev/null; echo '---'; nmcli -t -f ACTIVE,SSID,SIGNAL dev wifi list --rescan no 2>/dev/null | grep '^yes:' | head -n1"]
        stdout: StdioCollector {
            onStreamFinished: {
                const p = text.split("---");
                st.wifiOn = (p[0] || "").trim() === "enabled";
                const a = (p[1] || "").trim();
                if (a.startsWith("yes:")) {
                    const f = a.split(":");
                    st.wifiSsid = f.slice(1, f.length - 1).join(":");
                    st.wifiSig = parseInt(f[f.length - 1], 10) || 0;
                } else { st.wifiSsid = ""; st.wifiSig = 0; }
            }
        }
    }
    Process {
        id: wScan
        command: ["sh", "-c", "nmcli -t -f IN-USE,SSID,SIGNAL dev wifi list --rescan auto 2>/dev/null | head -n 16"]
        stdout: StdioCollector {
            onStreamFinished: {
                const seen = {}; const out = [];
                const ls = text.split("\n");
                for (let i = 0; i < ls.length; i++) {
                    const l = ls[i].trim(); if (!l) continue;
                    const p = l.split(":"); if (p.length < 3) continue;
                    const active = p[0] === "*";
                    const sig = parseInt(p[p.length - 1], 10) || 0;
                    const ssid = p.slice(1, p.length - 1).join(":");
                    if (!ssid || seen[ssid]) continue;
                    seen[ssid] = true;
                    out.push({ active: active, ssid: ssid, signal: sig });
                }
                out.sort((a, b) => (b.active ? 1 : 0) - (a.active ? 1 : 0) || b.signal - a.signal);
                st.wifiList = out.slice(0, 6);
                st.wifiScanning = false;
            }
        }
    }
    property string lastWifiAttempt: ""
    Process {
        id: wAct
        stderr: StdioCollector {
            onStreamFinished: {
                const msg = text.trim();
                if (msg && (msg.indexOf("Secrets") >= 0 || msg.indexOf("password") >= 0 || msg.indexOf("802-11") >= 0 || msg.indexOf("key-mgmt") >= 0)) {
                    st.wifiNeedPassSsid = st.lastWifiAttempt;
                    st.wifiError = "Password required";
                } else if (msg) {
                    st.wifiError = msg.split("\n")[0];
                }
            }
        }
        onExited: code => {
            if (code === 0) { st.wifiNeedPassSsid = ""; st.wifiError = ""; }
            wRefreshDelay.restart();
            if (st.wifiOn) st.scanWifi();
            else st.wifiScanning = false;
        }
    }
    Timer { id: wRefreshDelay; interval: 220; onTriggered: st.refreshNetwork() }
    function refreshNetwork() { if (!wAct.running) { wRead.running = false; wRead.running = true; } }
    function scanWifi() { wifiScanning = true; wScan.running = false; wScan.running = true; }
    function toggleWifi() {
        const next = !wifiOn;
        wifiOn = next;
        wifiNeedPassSsid = "";
        wifiError = "";
        saveSetting("wifiOn", next);
        wAct.command = ["nmcli", "radio", "wifi", next ? "on" : "off"];
        wAct.running = false; wAct.running = true;
    }
    function connectWifi(ssid, pw) {
        if (!ssid) return;
        lastWifiAttempt = ssid;
        wifiError = "";
        wifiScanning = true;
        wAct.command = (pw && pw.length > 0)
            ? ["nmcli", "dev", "wifi", "connect", ssid, "password", pw]
            : ["nmcli", "dev", "wifi", "connect", ssid];
        wAct.running = false; wAct.running = true;
    }
    function disconnectWifi() { wAct.command = ["sh", "-c", "D=$(nmcli -t -f DEVICE,TYPE dev | grep ':wifi$' | cut -d: -f1 | head -n1); [ -n \"$D\" ] && nmcli dev disconnect \"$D\""]; wAct.running = false; wAct.running = true; }
    function wifiIcon() {
        if (!wifiOn) return "network-wireless-disabled-symbolic";
        if (!wifiSsid) return "network-wireless-offline-symbolic";
        if (wifiSig >= 75) return "network-wireless-signal-excellent-symbolic";
        if (wifiSig >= 45) return "network-wireless-signal-good-symbolic";
        return "network-wireless-signal-ok-symbolic";
    }

    // ---- Notes scratchpad (persisted cleanly) ----
    property string noteText: ""
    Process {
        id: noteLoad
        command: ["sh", "-c", "cat \"$HOME/.local/state/velvet-notes.txt\" 2>/dev/null || true"]
        stdout: StdioCollector { onStreamFinished: st.noteText = text }
    }
    Process { id: noteSave }
    function saveNote(txt) {
        noteText = txt;
        noteSave.running = false;
        noteSave.command = ["sh", "-c", "mkdir -p \"$HOME/.local/state\" && printf '%s' \"$1\" > \"$HOME/.local/state/velvet-notes.txt\"", "_", txt];
        noteSave.running = true;
    }
    // ---- Live App Icon Index (app icons only, cached to disk in Python — zero UI-thread stall!) ----
    property var iconFiles: ({})
    property real lastIconScanMs: 0
    Process {
        id: iconScan
        command: ["python3", "-c", "import json,os\nroots=['/usr/share/icons/hicolor','/usr/share/icons/Papirus/128x128/apps','/usr/share/icons/Papirus/48x48/apps','/usr/share/pixmaps','/var/lib/flatpak/exports/share/icons/hicolor',os.path.expanduser('~/.local/share/flatpak/exports/share/icons/hicolor'),os.path.expanduser('~/.local/share/icons')]\ndef rank(p):\n  if '128x128' in p: return 6\n  if '256x256' in p or 'scalable' in p: return 5\n  if '64x64' in p: return 4\n  if '48x48' in p: return 3\n  if 'Papirus' in p: return 2\n  return 1\nm={}\nfor r in roots:\n  if not os.path.isdir(r): continue\n  for d,dirs,files in os.walk(r,followlinks=True):\n    dirs[:]=[x for x in dirs if 'cursor' not in x.lower()]\n    if '/pixmaps' not in d and '/apps' not in d and 'icons/hicolor' not in d: continue\n    if 'icons/hicolor' in d and '/apps' not in d and d.count('/')-r.count('/')>1: continue\n    for f in files:\n      lf=f.lower()\n      if not lf.endswith(('.png','.svg')) or '-symbolic' in lf: continue\n      p=os.path.join(d,f)\n      if '/icons/' in p and '/apps/' not in p and '/pixmaps/' not in p: continue\n      base=os.path.splitext(f)[0]\n      if base not in m or rank(p)>rank(m[base]): m[base]='file://'+p\n      lb=base.lower()\n      if lb not in m: m[lb]='file://'+p\nout=json.dumps(m)\ncp=os.path.expanduser('~/.cache/velvet-icons.json')\nos.makedirs(os.path.dirname(cp),exist_ok=True)\nopen(cp+'.tmp','w').write(out)\nos.replace(cp+'.tmp',cp)\nprint(out)"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const map = JSON.parse(text.trim() || "{}");
                    st.lastIconScanMs = Date.now();
                    const oldKeys = Object.keys(st.iconFiles);
                    const newKeys = Object.keys(map);
                    let changed = oldKeys.length !== newKeys.length;
                    if (!changed) {
                        for (let i = 0; i < newKeys.length; i++) {
                            const k = newKeys[i];
                            if (st.iconFiles[k] !== map[k]) { changed = true; break; }
                        }
                    }
                    if (changed) st.iconFiles = map;
                } catch (e) {}
            }
        }
    }
    Process { id: iconCacheWrite }
    Process {
        id: iconCacheRead
        command: ["sh", "-c", "cat \"$HOME/.cache/velvet-icons.json\" 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                let ok = false;
                try {
                    const o = JSON.parse(text.trim() || "{}");
                    if (o && typeof o === "object" && Object.keys(o).length > 50) { st.iconFiles = o; st.lastIconScanMs = Date.now(); ok = true; }
                } catch (e) {}
                if (!ok) st.refreshIcons();
            }
        }
    }
    function loadIconCache() { iconCacheRead.running = false; iconCacheRead.running = true; }
    function refreshIcons() { if (!iconScan.running) iconScan.running = true; }
    function maybeRefreshIcons() {
        Qt.callLater(() => {
            if (!iconScan.running && (Date.now() - st.lastIconScanMs) > 5000) {
                st.lastIconScanMs = Date.now();
                iconScan.running = true;
            }
        });
    }
    // Resolve a Hyprland window class to a usable icon path (falls back to Desktop entries)
    function windowIcon(cls) {
        if (!cls) return "";
        const raw = String(cls);
        const c = raw.toLowerCase();
        if (st.iconFiles[raw]) return st.iconFiles[raw];
        if (st.iconFiles[c]) return st.iconFiles[c];
        let apps = [];
        try { apps = DesktopEntries.applications.values; } catch (e) { apps = []; }
        let hit = null;
        for (let i = 0; i < apps.length; i++) {
            const id = (apps[i].id || "").toLowerCase();
            const wm = (apps[i].startupClass || "").toLowerCase();
            if (id === c || (wm && wm === c)) { hit = apps[i]; break; }
        }
        if (!hit) {
            for (let i = 0; i < apps.length; i++) {
                const id = (apps[i].id || "").toLowerCase();
                if (id && (id.indexOf(c) >= 0 || c.indexOf(id) >= 0)) { hit = apps[i]; break; }
            }
        }
        if (hit && hit.icon) {
            const ic = String(hit.icon);
            if (ic.startsWith("file://")) return ic;
            if (ic.startsWith("/")) return "file://" + ic;
            if (st.iconFiles[ic]) return st.iconFiles[ic];
            if (st.iconFiles[ic.toLowerCase()]) return st.iconFiles[ic.toLowerCase()];
            const p = Quickshell.iconPath(ic, true);
            if (p) return p;
        }
        const qp = Quickshell.iconPath(c, true);
        if (qp) return qp;
        st.maybeRefreshIcons();
        return "";
    }
    // ---- Persistent Settings (~/.local/state/velvet-settings.json across reboots) ----
    property var savedSettings: ({})
    property bool settingsLoaded: false
    Process { id: settingsSave }
    Process {
        id: settingsLoad
        command: ["sh", "-c", "cat \"$HOME/.local/state/velvet-settings.json\" 2>/dev/null || echo '{}'"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const s = JSON.parse(text.trim() || "{}");
                    st.savedSettings = (s && typeof s === "object") ? s : {};
                } catch (e) { st.savedSettings = {}; }
                st.settingsLoaded = true;
                st.applySavedSettings();
            }
        }
    }
    Timer {
        id: btBootTimer
        interval: 1500
        onTriggered: {
            if (typeof st.savedSettings.btOn === "boolean") {
                btAct.command = ["bluetoothctl", "power", st.savedSettings.btOn ? "on" : "off"];
                btAct.running = false; btAct.running = true;
            }
        }
    }
    function saveSetting(key, val) {
        const next = Object.assign({}, savedSettings);
        next[key] = val;
        savedSettings = next;
        settingsSave.running = false;
        settingsSave.command = ["sh", "-c", "mkdir -p \"$HOME/.local/state\" && printf '%s' \"$1\" > \"$HOME/.local/state/velvet-settings.json.tmp\" && mv \"$HOME/.local/state/velvet-settings.json.tmp\" \"$HOME/.local/state/velvet-settings.json\"", "_", JSON.stringify(next)];
        settingsSave.running = true;
    }
    function applySavedSettings() {
        const s = savedSettings;
        if (typeof s.dnd === "boolean") dnd = s.dnd;
        if (typeof s.autoPower === "boolean") autoPower = s.autoPower;
        if (typeof s.wsStyle === "string" && (s.wsStyle === "dots" || s.wsStyle === "icons" || s.wsStyle === "clean")) wsStyle = s.wsStyle;
        if (typeof s.batStyle === "string" && (s.batStyle === "cells" || s.batStyle === "text" || s.batStyle === "ring")) batStyle = s.batStyle;
        if (typeof s.animSpeed === "number") animSpeed = Math.max(0.5, Math.min(1.8, s.animSpeed));
        if (typeof s.animStyle === "string") {
            const norm = s.animStyle === "venom" ? "liquid" : s.animStyle;
            if (norm === "silk" || norm === "liquid" || norm === "spring" || norm === "instant") animStyle = norm;
        }
        if (typeof s.hideOnFullscreen === "boolean") hideOnFullscreen = s.hideOnFullscreen;
        if (typeof s.timeFormat === "string" && (s.timeFormat === "24h" || s.timeFormat === "24h_sec" || s.timeFormat === "12h" || s.timeFormat === "12h_sec")) timeFormat = s.timeFormat;
        if (typeof s.timeDateMode === "string" && (s.timeDateMode === "time" || s.timeDateMode === "day" || s.timeDateMode === "date" || s.timeDateMode === "full")) timeDateMode = s.timeDateMode;
        if (s.pillModes && typeof s.pillModes === "object") {
            const base = { ws: "always", clock: "always", date: "hover", bat: "auto", eq: "auto", notif: "auto", scratch: "auto", vol: "hover", media: "auto", net: "hover", cpu: "off", mic: "auto", caffeine: "auto", dnd: "auto", kbd: "off", bright: "off", mem: "off" };
            const out = Object.assign({}, base);
            for (const k in s.pillModes) if (["off", "auto", "hover", "always"].indexOf(s.pillModes[k]) >= 0) out[k] = s.pillModes[k];
            pillModes = out;
        }
        if (typeof s.showWs === "boolean") showWs = s.showWs;
        if (typeof s.showTime === "boolean") showTime = s.showTime;
        if (typeof s.showBat === "boolean") showBat = s.showBat;
        if (typeof s.showEq === "boolean") showEq = s.showEq;
        if (typeof s.showNotifDot === "boolean") showNotifDot = s.showNotifDot;
        if (typeof s.showScratch === "boolean") showScratch = s.showScratch;
        updateClock();
        if (typeof s.pillTop === "number") pillTop = Math.max(0, Math.min(14, Math.round(s.pillTop)));
        if (typeof s.pillHeight === "number") pillHeight = Math.max(24, Math.min(52, Math.round(s.pillHeight)));
        if (typeof s.pillWidth === "number") pillWidth = Math.max(360, Math.min(620, Math.round(s.pillWidth)));
        if (typeof s.pillOpacity === "number") Theme.pillOpacity = Math.max(0.6, Math.min(1.0, s.pillOpacity));
        if (typeof s.pillBlur === "boolean") { pillBlur = s.pillBlur; setPillBlur(s.pillBlur); }
        if (typeof s.pillFont === "string" && s.pillFont) Theme.fontFamily = s.pillFont;
        if (typeof s.profilePic === "string") profilePic = s.profilePic;
        if (typeof s.profileColor === "string") profileColor = s.profileColor;
        if (typeof s.sddmUseProfile === "boolean") sddmUseProfile = s.sddmUseProfile;
        syncSddmAvatar();
        if (typeof s.pillFontScale === "number") Theme.fontScale = Math.max(0.85, Math.min(1.60, s.pillFontScale));
        if (typeof s.uiScale === "number") Theme.uiScale = Math.max(0.80, Math.min(1.60, s.uiScale));
        if (typeof s.caffeine === "boolean") { caffeine = s.caffeine; cafProc.running = caffeine; }
        if (typeof s.nightLight === "boolean") {
            nightLight = s.nightLight;
            applyNightLight();
        }
        if (typeof s.profile === "string" && s.profile) {
            profile = s.profile;
            pfSet.command = ["powerprofilesctl", "set", s.profile];
            pfSet.running = false; pfSet.running = true;
        }
        if (typeof s.brightness === "number") {
            const c = Math.max(0.02, Math.min(1, s.brightness));
            brightness = c;
            bSet.command = ["brightnessctl", "-q", "set", Math.round(c * 100) + "%"];
            bSet.running = false; bSet.running = true;
        }
        if (typeof s.wifiOn === "boolean") {
            wifiOn = s.wifiOn;
            wAct.command = ["nmcli", "radio", "wifi", s.wifiOn ? "on" : "off"];
            wAct.running = false; wAct.running = true;
        }
        if (typeof s.btOn === "boolean") {
            btOn = s.btOn;
            btAct.command = ["bluetoothctl", "power", s.btOn ? "on" : "off"];
            btAct.running = false; btAct.running = true;
            btBootTimer.restart();
        }
    }

    Component.onCompleted: { noteLoad.running = true; settingsLoad.running = true; loadIconCache(); refreshFullscreen(); kbdRead.running = true; refreshAnimLeaves(); refreshHyprConfExtras(); }

    // ---- Bluetooth (bluetoothctl + paired device picker) ----
    property bool btOn: false
    property string btName: ""
    property var btDevices: []
    Process {
        id: btRead
        command: ["sh", "-c", "echo \"P:$(bluetoothctl show 2>/dev/null | awk '/Powered:/{print $2}')\"; bluetoothctl devices Connected 2>/dev/null | head -n1 | cut -d' ' -f3-; echo '---'; CON=$(bluetoothctl devices Connected 2>/dev/null | awk '{print $2}'); bluetoothctl devices Paired 2>/dev/null | while read -r _ mac name; do c=0; printf '%s\\n' \"$CON\" | grep -qx \"$mac\" && c=1; printf '%s\\t%s\\t%s\\n' \"$c\" \"$mac\" \"$name\"; done"]
        stdout: StdioCollector {
            onStreamFinished: {
                const parts = text.split("---");
                const l = (parts[0] || "").split("\n");
                st.btOn = (l[0] || "").trim() === "P:yes";
                st.btName = (l[1] || "").trim();
                const devs = [];
                const dl = (parts[1] || "").split("\n");
                for (let i = 0; i < dl.length; i++) {
                    const row = dl[i].trim(); if (!row) continue;
                    const f = row.split("\t");
                    if (f.length >= 3) devs.push({ connected: f[0] === "1", mac: f[1], name: f.slice(2).join("\t") });
                }
                devs.sort((a, b) => (b.connected ? 1 : 0) - (a.connected ? 1 : 0));
                st.btDevices = devs;
            }
        }
    }
    Process { id: btAct; onExited: btRefreshDelay.restart() }
    Timer { id: btRefreshDelay; interval: 320; onTriggered: st.refreshBluetooth() }
    function refreshBluetooth() { if (!btAct.running) { btRead.running = false; btRead.running = true; } }
    function toggleBt() {
        const next = !btOn;
        btOn = next;
        saveSetting("btOn", next);
        btAct.command = ["bluetoothctl", "power", next ? "on" : "off"];
        btAct.running = false; btAct.running = true;
    }
    function connectBt(mac, connect) {
        if (!mac) return;
        btAct.command = ["bluetoothctl", connect ? "connect" : "disconnect", mac];
        btAct.running = false; btAct.running = true;
    }

    // ---- Night Light (Hyprland screen_shader — zero extra packages, 0% CPU) ----
    Process { id: nlProc }
    function applyNightLight() {
        nlProc.running = false;
        if (nightLight) {
            nlProc.command = ["sh", "-c", "hyprctl keyword decoration:screen_shader '' >/dev/null 2>&1 || true; pgrep -x hyprsunset >/dev/null 2>&1 || setsid -f hyprsunset -t 3800 >/dev/null 2>&1"];
        } else {
            nlProc.command = ["sh", "-c", "pkill -x hyprsunset >/dev/null 2>&1 || true; hyprctl keyword decoration:screen_shader '' >/dev/null 2>&1 || true"];
        }
        nlProc.running = true;
    }
    function toggleNightLight() {
        nightLight = !nightLight;
        saveSetting("nightLight", nightLight);
        applyNightLight();
        showOsd("weather-clear-night-symbolic", nightLight ? "Night Light On" : "Night Light Off", -1);
    }

    Process {
        id: gmRead
        command: ["velvet-gamemode", "status"]
        stdout: StdioCollector { onStreamFinished: { st.gameMode = text.trim() === "on"; } }
    }
    Process {
        id: gmSet
        stdout: StdioCollector { onStreamFinished: { st.gameMode = text.trim() === "on"; st.refreshProfile(); } }
    }
    function toggleGameMode() {
        const next = !gameMode;
        gameMode = next;
        gmSet.running = false;
        gmSet.command = ["velvet-gamemode", next ? "on" : "off"];
        gmSet.running = true;
        showOsd("input-gaming-symbolic", next ? "Game Mode On" : "Game Mode Off", -1);
    }

    function setAudioSink(node) { if (node) Pipewire.preferredDefaultAudioSink = node; }
    function setAudioSource(node) { if (node) Pipewire.preferredDefaultAudioSource = node; }

    // ---- Power Profile ----
    property string profile: "balanced"
    Process {
        id: pfRead
        command: ["powerprofilesctl", "get"]
        stdout: StdioCollector { onStreamFinished: { const s = text.trim(); if (s) st.profile = s; } }
    }
    Process { id: pfSet; onExited: pfRefreshDelay.restart() }
    Timer { id: pfRefreshDelay; interval: 200; onTriggered: st.refreshProfile() }
    function refreshProfile() { if (!pfSet.running) { pfRead.running = false; pfRead.running = true; } }
    function setProfile(p) { profile = p; saveSetting("profile", p); pfSet.command = ["powerprofilesctl", "set", p]; pfSet.running = false; pfSet.running = true; }

    // ---- Caffeine (keep-awake inhibitor via systemd-inhibit) ----
    Process {
        id: cafProc
        command: ["systemd-inhibit", "--what=idle:sleep", "--who=velvet", "--why=Caffeine", "sleep", "infinity"]
    }
    function toggleCaffeine() {
        caffeine = !caffeine;
        saveSetting("caffeine", caffeine);
        cafProc.running = caffeine;
        showOsd("display-brightness-symbolic", caffeine ? "Awake On" : "Awake Off", -1);
    }

    // ---- Open Windows & Fullscreen & Scratchpad state (Hyprland) ----
    property var windows: []
    property int scratchCount: 0
    property bool hasFullscreen: false

    // Workspaces that actually have windows right now (1..9, sorted) — the pill shows only these
    readonly property var wsUsed: {
        const seen = {}; const out = [];
        for (let i = 0; i < st.windows.length; i++) {
            const id = st.windows[i].ws;
            if (id >= 1 && id <= 9 && !seen[id]) { seen[id] = true; out.push(id); }
        }
        out.sort((a, b) => a - b);
        return out;
    }

    // Live CPU load sample (only sampled while the pill CPU item is enabled)
    property int cpuLoad: 0
    Process {
        id: cpuRead
        command: ["sh", "-c", "a=$(grep '^cpu ' /proc/stat); sleep 0.25; b=$(grep '^cpu ' /proc/stat); printf '%s|%s' \"$a\" \"$b\""]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const parts = text.trim().split("|");
                    if (parts.length === 2) {
                        const a = parts[0].trim().split(/\s+/).slice(1).map(Number);
                        const b = parts[1].trim().split(/\s+/).slice(1).map(Number);
                        let ta = 0, tb = 0;
                        for (let i = 0; i < a.length; i++) ta += a[i];
                        for (let i = 0; i < b.length; i++) tb += b[i];
                        const ia = (a[3] || 0) + (a[4] || 0), ib = (b[3] || 0) + (b[4] || 0);
                        const dt = tb - ta, di = ib - ia;
                        if (dt > 0) st.cpuLoad = Math.max(0, Math.min(100, Math.round(100 * (1 - di / dt))));
                    }
                } catch (e) {}
            }
        }
    }
    Timer {
        interval: 3000
        running: true
        repeat: true
        onTriggered: {
            if (st.pillModes.cpu && st.pillModes.cpu !== "off") { cpuRead.running = false; cpuRead.running = true; }
        }
    }

    // RAM usage sample (sampled only while the pill memory item is enabled)
    property int memPct: 0
    Process {
        id: memRead
        command: ["sh", "-c", "awk '/MemTotal/{t=$2} /MemAvailable/{a=$2} END{if (t>0) print int((t-a)*100/t)}' /proc/meminfo"]
        stdout: StdioCollector {
            onStreamFinished: {
                const v = parseInt(text.trim());
                if (!isNaN(v)) st.memPct = v;
            }
        }
    }
    Timer {
        interval: 5000
        running: true
        repeat: true
        onTriggered: {
            if (st.pillModes.mem && st.pillModes.mem !== "off") { memRead.running = false; memRead.running = true; }
        }
    }

    // Keyboard layout (Hyprland active keymap)
    property string kbdLayout: ""
    Process {
        id: kbdRead
        command: ["hyprctl", "devices", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(text);
                    const ks = d.keyboards || [];
                    for (let i = 0; i < ks.length; i++) if (ks[i].main) { st.kbdLayout = ks[i].active_keymap || ""; break; }
                } catch (e) {}
            }
        }
    }

    // One-tap pill layouts
    readonly property var pillPresets: ["Minimal", "Balanced", "Media", "Everything"]
    function applyPillPreset(name) {
        const sets = {
            minimal: { clock: "always" },
            balanced: { ws: "always", clock: "always", date: "hover", bat: "auto", vol: "hover", media: "auto", eq: "auto", notif: "auto", mic: "auto" },
            media: { ws: "always", clock: "hover", date: "hover", media: "always", eq: "always", vol: "hover", bat: "auto" },
            everything: { ws: "always", clock: "always", date: "always", bat: "always", vol: "always", media: "auto", net: "always", cpu: "always", mem: "always", mic: "auto", bright: "always", kbd: "always", caffeine: "auto", dnd: "auto", eq: "auto", notif: "always", scratch: "always" }
        };
        const src = sets[String(name || "").toLowerCase()] || {};
        const m = {};
        for (let i = 0; i < st.pillItemKeys.length; i++) m[st.pillItemKeys[i]] = "off";
        for (const k in src) m[k] = src[k];
        st.pillModes = m;
        saveSetting("pillModes", m);
        showOsd("emblem-system-symbolic", name + " pill", -1);
    }

    // Now playing title for the pill media item
    readonly property string mediaTitle: {
        const p = st.player;
        if (!p) return "";
        const t = p.trackTitle || "";
        return t.length > 0 ? t : "";
    }
    Process {
        id: fsRead
        command: ["hyprctl", "activeworkspace", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { st.hasFullscreen = !!JSON.parse(text).hasfullscreen; }
                catch (e) { st.hasFullscreen = false; }
            }
        }
    }
    function refreshFullscreen() { fsRead.running = false; fsRead.running = true; }
    function setWsStyle(m) { wsStyle = m; saveSetting("wsStyle", m); }
    function cycleWsStyle() { const ms = ["dots", "icons", "clean"]; setWsStyle(ms[(ms.indexOf(wsStyle) + 1) % ms.length]); }
    function setBatStyle(m) { batStyle = m; saveSetting("batStyle", m); }
    function cycleBatStyle() { const ms = ["cells", "text", "ring"]; setBatStyle(ms[(ms.indexOf(batStyle) + 1) % ms.length]); }
    function setAnimStyle(m) { animStyle = m; saveSetting("animStyle", m); }
    function cycleAnimStyle() { const ms = ["silk", "liquid", "spring", "instant"]; setAnimStyle(ms[(ms.indexOf(animStyle) + 1) % ms.length]); }
    function setAutoPower(v) {
        autoPower = v;
        saveSetting("autoPower", v);
        if (v) setProfile(charging ? "balanced" : "power-saver");
    }
    function setHideOnFullscreen(v) { hideOnFullscreen = v; saveSetting("hideOnFullscreen", v); }
    function cycleTimeFormat(d) {
        const ms = ["24h", "24h_sec", "12h", "12h_sec"];
        timeFormat = ms[(ms.indexOf(timeFormat) + (d || 1) + ms.length) % ms.length];
        saveSetting("timeFormat", timeFormat);
        updateClock();
    }
    function cycleTimeDateMode(d) {
        const ms = ["time", "day", "date", "full"];
        timeDateMode = ms[(ms.indexOf(timeDateMode) + (d || 1) + ms.length) % ms.length];
        saveSetting("timeDateMode", timeDateMode);
        updateClock();
    }
    function setPillPart(key, v) { st[key] = v; saveSetting(key, v); }
    function setPillTop(v) { pillTop = Math.max(0, Math.min(14, v)); saveSetting("pillTop", pillTop); }
    function setPillHeight(v) { pillHeight = Math.max(24, Math.min(52, v)); saveSetting("pillHeight", pillHeight); }
    function setPillWidth(v) { pillWidth = Math.max(360, Math.min(620, v)); saveSetting("pillWidth", pillWidth); }
    function setPillOpacity(v) { const c = Math.max(0.60, Math.min(1.0, Math.round(v * 20) / 20)); Theme.pillOpacity = c; saveSetting("pillOpacity", c); }
    function setPillBlur(v) {
        pillBlur = v;
        saveSetting("pillBlur", v);
        pillBlurProc.running = false;
        pillBlurProc.command = ["python3", "-c", "import os,re,sys\np=os.path.expanduser('~/.config/hypr/hyprland.lua')\nt=open(p).read()\nv=sys.argv[1]\nt=re.sub(r'(name\\s*=\\s*\"velvet-blur\"[\\s\\S]*?blur\\s*=\\s*)(?:true|false)', r'\\g<1>'+v, t, count=1)\nopen(p+'.tmp','w').write(t)\nos.replace(p+'.tmp',p)", v ? "true" : "false"];
        pillBlurProc.running = true;
    }
    function cyclePillFont() {
        const fs = ["Adwaita Sans", "JetBrainsMono Nerd Font", "DejaVu Sans"];
        const next = fs[(fs.indexOf(Theme.fontFamily) + 1) % fs.length];
        Theme.fontFamily = next;
        saveSetting("pillFont", next);
    }
    function setPillFontScale(v) {
        const c = Math.max(0.85, Math.min(1.60, Math.round(v * 20) / 20));
        Theme.fontScale = c;
        saveSetting("pillFontScale", c);
    }
    function setUiScale(v) {
        const c = Math.max(0.80, Math.min(1.60, Math.round(v * 20) / 20));
        Theme.uiScale = c;
        saveSetting("uiScale", c);
    }
    function setGlobalFontScale(v) {
        const c = Math.max(0.85, Math.min(1.60, Math.round(v * 20) / 20));
        Theme.fontScale = c;
        saveSetting("pillFontScale", c);
        const gtkSz = Math.max(8, Math.min(14, Math.round(10 * c)));
        const kittySz = Math.max(8, Math.min(18, Math.round(10.5 * c * 2) / 2));
        const next = Object.assign({}, hyprCfg);
        next.gtk_font_size = gtkSz;
        next.kitty_font_size = kittySz;
        hyprCfg = next;
        hyprWrite.running = false;
        hyprWrite.command = ["python3", "-c", "import os, re, subprocess, sys\ngsz, ksz = sys.argv[1], sys.argv[2]\nfor p in ('~/.config/gtk-3.0/settings.ini', '~/.config/gtk-4.0/settings.ini'):\n  fp = os.path.expanduser(p)\n  if os.path.exists(fp):\n    t = re.sub(r'^(gtk-font-name=.*?)\\d+\\s*$', r'\\g<1>' + gsz, open(fp).read(), flags=re.M)\n    open(fp, 'w').write(t)\nsubprocess.run(['gsettings', 'set', 'org.gnome.desktop.interface', 'font-name', 'Adwaita Sans ' + gsz], capture_output=True)\nkp = os.path.expanduser('~/.config/kitty/kitty.conf')\nif os.path.exists(kp):\n  kt = re.sub(r'^(font_size\\s+)\\S+', r'\\g<1>' + ksz, open(kp).read(), count=1, flags=re.M)\n  open(kp, 'w').write(kt)\n  subprocess.run(['pkill', '-USR1', '-x', 'kitty'], capture_output=True)", String(gtkSz), String(kittySz)];
        hyprWrite.running = true;
    }

    // ---- Extensive Core System Config Tweaker (Hyprland + Kitty + GTK + Hypridle) ----
    property var hyprCfg: ({
        gaps_in: 2, gaps_out: 5, border_size: 1, rounding: 12,
        active_opacity: 1.0, inactive_opacity: 0.96, blur: true, blur_size: 5, blur_passes: 1, shadow: false,
        animations: true, sys_anim: "silk", sys_speed: 1.0, layout: "dwindle", scale: 1.5,
        follow_mouse: 1, sensitivity: 0.0,
        natural_scroll: true, tap_to_click: true, disable_while_typing: true,
        repeat_rate: 40, repeat_delay: 250,
        kitty_font_size: 10.5, kitty_opacity: 0.93, kitty_cursor: "beam",
        gtk_font_size: 10, lock_timeout: 300, suspend_timeout: 900
    })
    Process {
        id: hyprRead
        command: ["python3", "-c", "import json, os, re\nht = open(os.path.expanduser('~/.config/hypr/hyprland.lua')).read()\nkt = open(os.path.expanduser('~/.config/kitty/kitty.conf')).read() if os.path.exists(os.path.expanduser('~/.config/kitty/kitty.conf')) else ''\ngt = open(os.path.expanduser('~/.config/gtk-3.0/settings.ini')).read() if os.path.exists(os.path.expanduser('~/.config/gtk-3.0/settings.ini')) else ''\nit = open(os.path.expanduser('~/.config/hypr/hypridle.conf')).read() if os.path.exists(os.path.expanduser('~/.config/hypr/hypridle.conf')) else ''\ndef num(t, k, d):\n  m = re.search(r'\\b' + k + r'\\s*=\\s*(-?\\d+(?:\\.\\d+)?)', t)\n  return float(m.group(1)) if m else d\ndef blk(t, sec, key, d):\n  m = re.search(sec + r'\\s*=\\s*\\{[^}]*?\\b' + key + r'\\s*=\\s*(true|false|\\d+)', t, re.S)\n  if not m: return d\n  v = m.group(1)\n  return (v == 'true') if v in ('true','false') else int(v)\ndef bl(t, k, d):\n  m = re.search(r'\\b' + k + r'\\s*=\\s*(true|false)', t)\n  return (m.group(1) == 'true') if m else d\ndef stv(t, k, d):\n  m = re.search(r'\\b' + k + r'\\s*=\\s*\"([^\"]+)\"', t)\n  return m.group(1) if m else d\nam = re.search(r'VELVET_ANIM_START:(\\w+):([\\d.]+)', ht)\nkm = lambda k, d: (re.search(r'^' + k + r'\\s+(\\S+)', kt, re.M).group(1)) if re.search(r'^' + k + r'\\s+(\\S+)', kt, re.M) else d\ngm = re.search(r'gtk-font-name=.*?(\\d+)\\s*$', gt, re.M)\nlm = re.search(r'# Lock screen[^\\n]*\\nlistener\\s*\\{[^}]*?timeout\\s*=\\s*(\\d+)', it, re.S)\nsm = re.search(r'# Suspend[^\\n]*\\nlistener\\s*\\{[^}]*?timeout\\s*=\\s*(\\d+)', it, re.S)\nprint(json.dumps({\n  'gaps_in': int(num(ht,'gaps_in',2)), 'gaps_out': int(num(ht,'gaps_out',5)),\n  'border_size': int(num(ht,'border_size',1)), 'rounding': int(num(ht,'rounding',12)),\n  'active_opacity': num(ht,'active_opacity',1.0), 'inactive_opacity': num(ht,'inactive_opacity',0.96), 'blur': blk(ht,'blur','enabled',True), 'blur_passes': blk(ht,'blur','passes',1),\n  'blur_size': blk(ht,'blur','size',5), 'shadow': blk(ht,'shadow','enabled',False),\n  'animations': blk(ht,'animations','enabled',True), 'sys_anim': am.group(1) if am else 'silk', 'sys_speed': float(am.group(2)) if am else 1.0, 'layout': stv(ht,'layout','dwindle'),\n  'scale': num(ht,'scale',1.5), 'follow_mouse': int(num(ht,'follow_mouse',1)),\n  'sensitivity': num(ht,'sensitivity',0.0), 'natural_scroll': bl(ht,'natural_scroll',True),\n  'tap_to_click': bl(ht,'tap_to_click',True), 'disable_while_typing': bl(ht,'disable_while_typing',True),\n  'repeat_rate': int(num(ht,'repeat_rate',40)), 'repeat_delay': int(num(ht,'repeat_delay',250)),\n  'kitty_font_size': float(km('font_size',10.5)), 'kitty_opacity': float(km('background_opacity',0.93)),\n  'kitty_cursor': str(km('cursor_shape','beam')), 'gtk_font_size': int(gm.group(1)) if gm else 10,\n  'lock_timeout': int(lm.group(1)) if lm else 300, 'suspend_timeout': int(sm.group(1)) if sm else 900\n}))"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const next = JSON.parse(text);
                    // Only assign on a real change so the settings list does not rebuild every poll
                    if (JSON.stringify(next) !== JSON.stringify(st.hyprCfg)) st.hyprCfg = next;
                } catch (e) {}
            }
        }
    }
    Process { id: hyprWrite }
    function refreshHyprSettings() { hyprRead.running = false; hyprRead.running = true; }
    function setHyprOpt(key, val) {
        const next = Object.assign({}, hyprCfg);
        next[key] = val;
        hyprCfg = next;
        hyprWrite.running = false;
        // Write to hyprland.lua for persistence AND apply live in 0ms via hl.config (zero full reload hiccup!)
        hyprWrite.command = ["python3", "-c", "import os, re, subprocess, sys\np = os.path.expanduser('~/.config/hypr/hyprland.lua')\nt = open(p).read()\nk, v = sys.argv[1], sys.argv[2]\nif k in ('blur', 'animations', 'shadow'):\n  t = re.sub(r'(' + k + r'\\s*=\\s*\\{[^}]*?enabled\\s*=\\s*)(true|false)', r'\\g<1>' + v, t, count=1, flags=re.S)\nelif k == 'blur_size':\n  t = re.sub(r'(blur\\s*=\\s*\\{[^}]*?size\\s*=\\s*)\\d+', r'\\g<1>' + v, t, count=1, flags=re.S)\nelif k == 'blur_passes':\n  t = re.sub(r'(blur\\s*=\\s*\\{[^}]*?passes\\s*=\\s*)\\d+', r'\\g<1>' + v, t, count=1, flags=re.S)\nelif k == 'layout':\n  t = re.sub(r'(\\blayout\\s*=\\s*\")([^\"]+)(\")', r'\\g<1>' + v + r'\\3', t, count=1)\nelse:\n  t = re.sub(r'(\\b' + k + r'\\s*=\\s*)(true|false|-?\\d+(?:\\.\\d+)?)', r'\\g<1>' + v, t, count=1)\nopen(p + '.tmp', 'w').write(t)\nos.replace(p + '.tmp', p)\nlive = {\n  'gaps_in': f'general = {{ gaps_in = {v} }}',\n  'gaps_out': f'general = {{ gaps_out = {v} }}',\n  'border_size': f'general = {{ border_size = {v} }}',\n  'layout': f'general = {{ layout = \"{v}\" }}',\n  'rounding': f'decoration = {{ rounding = {v} }}',\n  'inactive_opacity': f'decoration = {{ inactive_opacity = {v} }}',\n  'active_opacity': f'decoration = {{ active_opacity = {v} }}',\n  'blur_passes': f'decoration = {{ blur = {{ passes = {v} }} }}',\n  'blur': f'decoration = {{ blur = {{ enabled = {v} }} }}',\n  'blur_size': f'decoration = {{ blur = {{ size = {v} }} }}',\n  'shadow': f'decoration = {{ shadow = {{ enabled = {v} }} }}',\n  'animations': f'animations = {{ enabled = {v} }}',\n  'repeat_rate': f'input = {{ repeat_rate = {v} }}',\n  'repeat_delay': f'input = {{ repeat_delay = {v} }}',\n  'sensitivity': f'input = {{ sensitivity = {v} }}',\n  'natural_scroll': f'input = {{ touchpad = {{ natural_scroll = {v} }} }}',\n  'tap_to_click': f'input = {{ touchpad = {{ tap_to_click = {v} }} }}',\n  'disable_while_typing': f'input = {{ touchpad = {{ disable_while_typing = {v} }} }}',\n}\nif k in live:\n  subprocess.run(['hyprctl', 'dispatch', f'function() hl.config({{ {live[k]} }}) end'], capture_output=True)\nelse:\n  subprocess.run(['hyprctl', 'reload'], capture_output=True)", String(key), String(val)];
        hyprWrite.running = true;
    }
    function setSystemMotion(preset, spd) {
        const next = Object.assign({}, hyprCfg);
        next.sys_anim = preset;
        next.sys_speed = spd;
        next.animations = (preset !== "off");
        hyprCfg = next;
        hyprWrite.running = false;
        hyprWrite.command = ["python3", "-c", "import os, re, subprocess, sys\np = os.path.expanduser('~/.config/hypr/hyprland.lua')\nt = open(p).read()\npr, sp = sys.argv[1], float(sys.argv[2])\nen = 'false' if pr == 'off' else 'true'\nt = re.sub(r'(animations\\s*=\\s*\\{[^}]*?enabled\\s*=\\s*)(true|false)', r'\\g<1>' + en, t, count=1, flags=re.S)\ncfg = {\n  'silk':   ('{0.16,1.0},{0.30,1.0}', '{0.22,1.0},{0.36,1.0}', 'popin 88%', 'slidefade 14%', 'fade', 1.0),\n  'fluid':  ('{0.12,0.95},{0.25,1.0}', '{0.20,0.98},{0.32,1.0}', 'slide', 'slidefadevert 16%', 'popin 92%', 0.85),\n  'bounce': ('{0.18,0.89},{0.32,1.18}', '{0.20,1.0},{0.34,1.12}', 'popin 82%', 'slidefade 18%', 'popin 90%', 1.05),\n  'snap':   ('{0.25,1.0},{0.35,1.0}', '{0.25,1.0},{0.35,1.0}', 'popin 94%', 'slidefade 8%', 'fade', 1.6),\n}.get(pr, ('{0.16,1.0},{0.30,1.0}', '{0.22,1.0},{0.36,1.0}', 'popin 88%', 'slidefade 14%', 'fade', 1.0))\nc1, c2, wst, wsst, lst, mul = cfg\ns1 = round(2.8 * sp * mul, 2)\ns2 = round(2.2 * sp * mul, 2)\nblock = f'''-- VELVET_ANIM_START:{pr}:{sp}\nhl.curve(\"velvet\", {{ type = \"bezier\", points = {{ {c1} }} }})\nhl.curve(\"silk\",   {{ type = \"bezier\", points = {{ {c2} }} }})\nhl.curve(\"spring\", {{ type = \"bezier\", points = {{ {c1} }} }})\nhl.curve(\"quick\",  {{ type = \"bezier\", points = {{ {{0.25, 0.0}}, {{0.20, 1.0}} }} }})\nhl.curve(\"exit\",   {{ type = \"bezier\", points = {{ {{0.40, 0.0}}, {{1.00, 1.0}} }} }})\nhl.animation({{ leaf = \"global\",           enabled = {en}, speed = {s1}, bezier = \"velvet\" }})\nhl.animation({{ leaf = \"windows\",          enabled = {en}, speed = {s1}, bezier = \"spring\", style = \"{wst}\" }})\nhl.animation({{ leaf = \"windowsIn\",        enabled = {en}, speed = {s1}, bezier = \"spring\", style = \"{wst}\" }})\nhl.animation({{ leaf = \"windowsOut\",       enabled = {en}, speed = {s2}, bezier = \"exit\",   style = \"popin 92%\" }})\nhl.animation({{ leaf = \"windowsMove\",      enabled = {en}, speed = {s1}, bezier = \"silk\" }})\nhl.animation({{ leaf = \"border\",           enabled = {en}, speed = {s1}, bezier = \"silk\" }})\nhl.animation({{ leaf = \"fade\",             enabled = {en}, speed = {s2}, bezier = \"quick\" }})\nhl.animation({{ leaf = \"fadeIn\",           enabled = {en}, speed = {s2}, bezier = \"silk\" }})\nhl.animation({{ leaf = \"fadeOut\",          enabled = {en}, speed = {s2}, bezier = \"exit\" }})\nhl.animation({{ leaf = \"fadeSwitch\",       enabled = {en}, speed = {s2}, bezier = \"silk\" }})\nhl.animation({{ leaf = \"fadeDim\",          enabled = {en}, speed = {s2}, bezier = \"silk\" }})\nhl.animation({{ leaf = \"layers\",           enabled = {en}, speed = {s2}, bezier = \"velvet\", style = \"{lst}\" }})\nhl.animation({{ leaf = \"layersIn\",         enabled = {en}, speed = {s2}, bezier = \"velvet\", style = \"{lst}\" }})\nhl.animation({{ leaf = \"layersOut\",        enabled = {en}, speed = {s2}, bezier = \"exit\",   style = \"fade\" }})\nhl.animation({{ leaf = \"fadeLayers\",       enabled = {en}, speed = {s2}, bezier = \"silk\" }})\nhl.animation({{ leaf = \"workspaces\",       enabled = {en}, speed = {s1}, bezier = \"silk\",   style = \"{wsst}\" }})\nhl.animation({{ leaf = \"workspacesIn\",     enabled = {en}, speed = {s1}, bezier = \"silk\",   style = \"{wsst}\" }})\nhl.animation({{ leaf = \"workspacesOut\",    enabled = {en}, speed = {s1}, bezier = \"silk\",   style = \"{wsst}\" }})\nhl.animation({{ leaf = \"specialWorkspace\", enabled = {en}, speed = {s1}, bezier = \"velvet\", style = \"slidefadevert 18%\" }})\n-- VELVET_ANIM_END'''\nt = re.sub(r'-- VELVET_ANIM_START:.*?-- VELVET_ANIM_END', block, t, count=1, flags=re.S)\nopen(p + '.tmp', 'w').write(t)\nos.replace(p + '.tmp', p)\nsubprocess.run(['hyprctl', 'reload'], capture_output=True)", String(preset), String(spd)];
        hyprWrite.running = true;
    }
    // ---- Hyprland autostart entries + keybinds (read from hyprland.lua) ----
    property var autostarts: []
    property var keybinds: []
    Process {
        id: hyprConfRead
        command: ["sh", "-c", "cat ~/.config/hypr/hyprland.lua"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.split("\n");
                const autos = [];
                const keys = [];
                for (let i = 0; i < lines.length; i++) {
                    const l = lines[i];
                    const am = /^\s*(--\s*)?hl\.exec_cmd\("([^"]+)"\)/.exec(l);
                    if (am) {
                        autos.push({ cmd: am[2], enabled: !am[1] });
                        continue;
                    }
                    if (l.indexOf("hl.bind(") >= 0) {
                        const inner = l.slice(l.indexOf("hl.bind(") + 8).replace(/^\s*/, "");
                        const ci = inner.indexOf(",");
                        if (ci < 0) continue;
                        let combo = inner.slice(0, ci).trim();
                        combo = combo.replace(/mainMod/g, "SUPER").replace(/"/g, "").replace(/\s*\.\.\s*/g, "").replace(/\s*\+\s*/g, " + ").trim();
                        let act = inner.slice(ci + 1).trim();
                        act = act.replace(/^hl\.dsp\.exec_cmd\(/, "").replace(/\)\s*$/, "").replace(/^"/, "").replace(/"$/, "");
                        const pm = /hl\.dsp\.(\w+)\(/.exec(act);
                        if (pm && act.indexOf("exec_cmd") < 0) act = act.replace(/^hl\.dsp\.\w+\(/, "").replace(/\)\s*$/, "");
                        act = act.replace(/["')]+$/g, "").replace(/\\"/g, "");
                        keys.push({ combo: combo, action: act });
                    }
                }
                st.autostarts = autos;
                st.keybinds = keys;
            }
        }
    }
    function refreshHyprConfExtras() { hyprConfRead.running = false; hyprConfRead.running = true; }
    function setAutostart(cmd, on) {
        hyprWrite.running = false;
        hyprWrite.command = ["python3", "-c", "import os,re,subprocess,sys\np=os.path.expanduser('~/.config/hypr/hyprland.lua')\nt=open(p).read()\ncmd,mode=sys.argv[1],sys.argv[2]\npat=re.compile(r'^(\\s*)(--\\s*)?(hl\\.exec_cmd\\(\"' + re.escape(cmd) + r'\"\\))', re.M)\nt=pat.sub(lambda m: m.group(1) + ('' if mode == 'on' else '-- ') + m.group(3), t, count=1)\nopen(p+'.tmp','w').write(t)\nos.replace(p+'.tmp',p)\nsubprocess.run(['hyprctl','reload'],capture_output=True)", String(cmd), on ? "on" : "off"];
        hyprWrite.running = true;
        const n = autostarts.map(a => a.cmd === cmd ? { cmd: a.cmd, enabled: !!on } : a);
        autostarts = n;
    }

    // ---- Hyprland animation leaves (per-leaf control) ----
    property var animLeaves: ({})
    readonly property var animLeafOrder: ["windowsIn", "windowsOut", "windowsMove", "workspaces", "workspacesIn", "workspacesOut", "layers", "layersIn", "layersOut", "fade", "fadeIn", "fadeOut", "border", "specialWorkspace", "global"]
    Process {
        id: animRead
        command: ["sh", "-c", "cat ~/.config/hypr/hyprland.lua"]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = {};
                const re = /hl\.animation\(\{\s*leaf\s*=\s*"([A-Za-z]+)"([^\n]*)\}\)/g;
                let m;
                while ((m = re.exec(text)) !== null) {
                    const leaf = m[1], rest = m[2];
                    const en = /enabled\s*=\s*(true|false)/.exec(rest);
                    const sp = /speed\s*=\s*([\d.]+)/.exec(rest);
                    const bz = /bezier\s*=\s*"([^"]+)"/.exec(rest);
                    out[leaf] = {
                        enabled: en ? en[1] === "true" : true,
                        speed: sp ? parseFloat(sp[1]) : 3.0,
                        bezier: bz ? bz[1] : "silk"
                    };
                }
                st.animLeaves = out;
            }
        }
    }
    function refreshAnimLeaves() { animRead.running = false; animRead.running = true; }
    function setAnimLeafSpeed(leaf, spd) {
        const v = Math.max(1.0, Math.min(8.0, Math.round(spd * 10) / 10));
        hyprWrite.running = false;
        hyprWrite.command = ["python3", "-c", "import os,re,subprocess,sys\np=os.path.expanduser('~/.config/hypr/hyprland.lua')\nt=open(p).read()\nleaf,val=sys.argv[1],sys.argv[2]\npat=re.compile(r'(hl\\.animation\\(\\{\\s*leaf\\s*=\\s*\"' + leaf + r'\"[^\\n]*?speed\\s*=\\s*)([\\d.]+)')\nt=pat.sub(lambda m: m.group(1)+val, t, count=1)\nopen(p+'.tmp','w').write(t)\nos.replace(p+'.tmp',p)\nsubprocess.run(['hyprctl','reload'],capture_output=True)", String(leaf), String(v)];
        hyprWrite.running = true;
        const n = Object.assign({}, animLeaves);
        const cur = Object.assign({ enabled: true, speed: 3.0, bezier: "silk" }, n[leaf] || {});
        cur.speed = v;
        n[leaf] = cur;
        animLeaves = n;
    }
    function setAnimLeaf(leaf, on) {
        animRead.running = false;
        hyprWrite.running = false;
        hyprWrite.command = ["python3", "-c", "import os,re,subprocess,sys\np=os.path.expanduser('~/.config/hypr/hyprland.lua')\nt=open(p).read()\nleaf,mode,val=sys.argv[1],sys.argv[2],sys.argv[3]\npat=re.compile(r'(hl\\.animation\\(\\{\\s*leaf\\s*=\\s*\"' + leaf + r'\"[^\\n]*?' + mode + r'\\s*=\\s*)(true|false|-?[\\d.]+)')\nt=pat.sub(lambda m: m.group(1)+val, t, count=1)\nopen(p+'.tmp','w').write(t)\nos.replace(p+'.tmp',p)\nsubprocess.run(['hyprctl','reload'],capture_output=True)", String(leaf), "enabled", on ? "true" : "false"];
        hyprWrite.running = true;
        const n = Object.assign({}, animLeaves);
        const cur = Object.assign({ enabled: true, speed: 3.0, bezier: "silk" }, n[leaf] || {});
        cur.enabled = !!on;
        n[leaf] = cur;
        animLeaves = n;
    }
    function setKittyOpt(stateKey, confKey, val) {
        const next = Object.assign({}, hyprCfg);
        next[stateKey] = val;
        hyprCfg = next;
        hyprWrite.running = false;
        hyprWrite.command = ["python3", "-c", "import os, re, subprocess, sys\np = os.path.expanduser('~/.config/kitty/kitty.conf')\nt = open(p).read()\nk, v = sys.argv[1], sys.argv[2]\nt = re.sub(r'^(' + k + r'\\s+)\\S+', r'\\g<1>' + v, t, count=1, flags=re.M)\nopen(p + '.tmp', 'w').write(t)\nos.replace(p + '.tmp', p)\nsubprocess.run(['pkill', '-USR1', '-x', 'kitty'], capture_output=True)", String(confKey), String(val)];
        hyprWrite.running = true;
    }
    function setGtkFontSize(sz) {
        const next = Object.assign({}, hyprCfg);
        next.gtk_font_size = sz;
        hyprCfg = next;
        hyprWrite.running = false;
        hyprWrite.command = ["python3", "-c", "import os, re, subprocess, sys\nsz = sys.argv[1]\nfor p in ('~/.config/gtk-3.0/settings.ini', '~/.config/gtk-4.0/settings.ini'):\n  fp = os.path.expanduser(p)\n  if os.path.exists(fp):\n    t = re.sub(r'^(gtk-font-name=.*?)\\d+\\s*$', r'\\g<1>' + sz, open(fp).read(), flags=re.M)\n    open(fp, 'w').write(t)\nsubprocess.run(['gsettings', 'set', 'org.gnome.desktop.interface', 'font-name', 'Adwaita Sans ' + sz], capture_output=True)", String(sz)];
        hyprWrite.running = true;
    }
    function setIdleOpt(stateKey, commentTag, sec) {
        const next = Object.assign({}, hyprCfg);
        next[stateKey] = sec;
        hyprCfg = next;
        hyprWrite.running = false;
        hyprWrite.command = ["python3", "-c", "import os, re, subprocess, sys\np = os.path.expanduser('~/.config/hypr/hypridle.conf')\nt = open(p).read()\ntag, sec = sys.argv[1], sys.argv[2]\nt = re.sub(r'(# ' + tag + r'[^\\n]*\\nlistener\\s*\\{[^}]*?timeout\\s*=\\s*)\\d+', r'\\g<1>' + sec, t, count=1, flags=re.S)\nopen(p + '.tmp', 'w').write(t)\nos.replace(p + '.tmp', p)\nsubprocess.run(['pkill', '-x', 'hypridle'], capture_output=True)\nsubprocess.Popen(['hypridle'], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)", String(commentTag), String(sec)];
        hyprWrite.running = true;
    }

    function wsCount(wsId) {
        let n = 0;
        for (let i = 0; i < windows.length; i++) if (windows[i].ws === wsId) n++;
        return Math.min(3, n);
    }
    function wsIcons(wsId) {
        const seen = {}; const out = [];
        for (let i = 0; i < windows.length; i++) {
            const w = windows[i];
            if (w.ws !== wsId || !w.cls) continue;
            const key = w.cls.toLowerCase();
            if (seen[key]) continue;
            seen[key] = true;
            out.push(w.cls);
            if (out.length >= 2) break;
        }
        return out;
    }
    function wsHasMore(wsId) {
        const seen = {}; let n = 0;
        for (let i = 0; i < windows.length; i++) {
            const w = windows[i];
            if (w.ws !== wsId || !w.cls) continue;
            const key = w.cls.toLowerCase();
            if (seen[key]) continue;
            seen[key] = true;
            if (++n > 2) return true;
        }
        return false;
    }
    Connections {
        target: Hyprland
        function onRawEvent(e) {
            const n = e ? e.name : "";
            if (n === "fullscreen") {
                st.hasFullscreen = (String(e.data || "").trim() === "1");
            } else if (n === "activelayout") {
                const parts = String(e.data || "").split(",");
                st.kbdLayout = parts.length > 1 ? parts[1].trim() : (parts[0] || "").trim();
            } else if (n === "workspace" || n === "workspacev2" ||
                n === "focusedmon" || n === "focusedmonv2" || n === "activewindow" ||
                n === "closewindow" || n === "openwindow") {
                st.refreshFullscreen();
            }
            if (n === "openwindow" || n === "closewindow" || n === "movewindow" ||
                n === "movewindowv2" || n === "windowtitle" || n === "windowtitlev2" ||
                n === "changefloatingmode" || n === "activewindow" || n === "workspace" || n === "workspacev2") {
                winRefreshDelay.restart();
            }
        }
    }
    Process {
        id: winRead
        command: ["hyprctl", "clients", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const arr = JSON.parse(text);
                    const out = [];
                    let sc = 0;
                    for (let i = 0; i < arr.length; i++) {
                        const c = arr[i];
                        if (!c || !c.mapped) continue;
                        const wsId = c.workspace ? c.workspace.id : 0;
                        const wsName = c.workspace ? (c.workspace.name || "") : "";
                        if (wsName === "special:magic" || wsId < 0) sc++;
                        out.push({
                            addr: c.address,
                            title: c.title || c.class || "Window",
                            cls: c.class || "",
                            ws: wsId,
                            wsName: wsName,
                            special: wsName.indexOf("special") === 0 || wsId < 0,
                            floating: !!c.floating,
                            focused: c.focusHistoryID === 0,
                            hist: typeof c.focusHistoryID === "number" ? c.focusHistoryID : 999
                        });
                    }
                    out.sort((a, b) => a.ws - b.ws || a.hist - b.hist);
                    st.scratchCount = sc;
                    st.windows = out;
                } catch (e) { st.windows = []; }
            }
        }
    }
    Process {
        id: winAct
        onExited: winRefreshDelay.restart()
    }
    Timer {
        id: winRefreshDelay
        interval: 60
        onTriggered: st.refreshWindows()
    }
    function refreshWindows() { winRead.running = false; winRead.running = true; }
    function focusWindow(addr) {
        if (!addr) return;
        const safe = String(addr).replace(/[^0-9a-fA-Fx]/g, "");
        if (!safe) return;
        run("hyprctl dispatch 'hl.dsp.focus({ window = \"address:" + safe + "\" })'");
        close();
    }
    function closeWindow(addr) {
        if (!addr) return;
        const safe = String(addr).replace(/[^0-9a-fA-Fx]/g, "");
        if (!safe) return;
        st.windows = st.windows.filter(w => w.addr !== addr);
        winAct.running = false;
        winAct.command = ["hyprctl", "dispatch", "hl.dsp.window.close({ window = \"address:" + safe + "\" })"];
        winAct.running = true;
    }
    function toggleFloatWindow(addr) {
        if (!addr) return;
        const safe = String(addr).replace(/[^0-9a-fA-Fx]/g, "");
        if (!safe) return;
        st.windows = st.windows.map(w => w.addr === addr ? Object.assign({}, w, { floating: !w.floating }) : w);
        winAct.running = false;
        winAct.command = ["hyprctl", "dispatch", "hl.dsp.window.float({ action = \"toggle\", window = \"address:" + safe + "\" })"];
        winAct.running = true;
    }

    // ---- Clipboard History (cliphist) ----
    property var clips: []
    Process {
        id: clRead
        command: ["sh", "-c", "cliphist list 2>/dev/null | head -n 40"]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = [];
                const ls = text.split("\n");
                for (let i = 0; i < ls.length; i++) {
                    const t = ls[i].indexOf("\t");
                    if (t > 0) out.push({ id: ls[i].slice(0, t), text: ls[i].slice(t + 1), raw: ls[i] });
                }
                st.clips = out;
            }
        }
    }
    Process { id: clAct }
    function refreshClip() { clRead.running = false; clRead.running = true; }
    function copyClip(raw) {
        clAct.running = false;
        clAct.command = ["sh", "-c", "printf '%s' \"$1\" | cliphist decode | wl-copy", "_", raw];
        clAct.running = true;
        showOsd("edit-paste-symbolic", "Copied", -1);
        close();
    }
    function wipeClip() { clAct.running = false; clAct.command = ["cliphist", "wipe"]; clAct.running = true; clips = []; showOsd("edit-delete-symbolic", "Clipboard cleared", -1); }

    // ---- Wallpapers (awww + matugen dynamic dark/light/smart color sync) ----
    property string activeWall: ""
    property string themeMode: "dark"
    property bool pillBlur: true
    property var walls: []
    Process {
        id: wlState
        command: ["sh", "-c", "cat \"$HOME/.local/state/velvet-wallpaper\" 2>/dev/null || echo ''; echo '---'; cat \"$HOME/.local/state/velvet-mode\" 2>/dev/null || echo 'dark'"]
        stdout: StdioCollector {
            onStreamFinished: {
                const p = text.split("---");
                st.activeWall = (p[0] || "").trim();
                const m = (p[1] || "dark").trim();
                st.themeMode = (m === "light") ? "light" : "dark";
            }
        }
    }
    Process {
        id: wlScan
        command: ["sh", "-c", "$HOME/.local/bin/velvet-walls --with-thumbs"]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = [];
                const ls = text.split("\n");
                for (let i = 0; i < ls.length; i++) {
                    const line = ls[i].trim();
                    if (!line) continue;
                    const tab = line.indexOf("\t");
                    const p = tab > 0 ? line.slice(0, tab) : line;
                    const th = tab > 0 ? line.slice(tab + 1) : p;
                    const parts = p.split("/");
                    out.push({ name: parts[parts.length - 1].replace(/\.[^.]+$/, ""), path: p, thumb: th });
                }
                if (JSON.stringify(st.walls) !== JSON.stringify(out)) st.walls = out;
            }
        }
    }
    Process { id: wlApply }
    Process { id: pillBlurProc; onExited: { hyprReload.running = false; hyprReload.running = true; } }
    Process { id: hyprReload; command: ["hyprctl", "reload"] }
    function refreshWalls() { if (wlScan.running) return; wlState.running = false; wlState.running = true; wlScan.running = false; wlScan.running = true; }
    function applyWall(path) {
        activeWall = path;
        wlApply.running = false;
        wlApply.command = ["velvet-wall", path];
        wlApply.running = true;
        const parts = path.split("/");
        showOsd("image-x-generic-symbolic", parts[parts.length - 1].replace(/\.[^.]+$/, ""), -1);
    }
    function setThemeMode(m) {
        themeMode = m;
        wlApply.running = false;
        wlApply.command = ["velvet-wall", "mode", m];
        wlApply.running = true;
        const label = m === "light" ? "Light" : (m === "smart" ? "Smart" : "Dark");
        const icon = m === "light" ? "weather-clear-symbolic" : (m === "smart" ? "preferences-desktop-wallpaper-symbolic" : "weather-clear-night-symbolic");
        showOsd(icon, label + " mode", -1);
    }
    function cycleThemeMode(d) {
        const ms = ["dark", "light", "smart"];
        const i = Math.max(0, ms.indexOf(themeMode));
        setThemeMode(ms[(i + (d || 1) + ms.length) % ms.length]);
    }

    // ---- Dynamic Hyprland Shortcuts Reader & Live Rebinder ----
    property var binds: []
    Process {
        id: bindRead
        command: ["python3", "-c", "import json, os, re\np = os.path.expanduser('~/.config/hypr/hyprland.lua')\nlines = open(p).read().splitlines()\ncat = 'General'\nout = []\nlabels = {\n  'velvet toggle': ('Launcher Pill', 'Pill'),\n  'tab win': ('Windows Tab', 'Pill'),\n  'tab ctrl': ('Control Tab', 'Pill'),\n  'tab clip': ('Clipboard Tab', 'Pill'),
  'tab emoji': ('Emoji Picker', 'Pill'),
  'wipeClip': ('Clear Clipboard', 'Pill'),\n  'tab notif': ('Inbox Tab', 'Pill'),\n  'tab cal': ('System Tab', 'Pill'),\n  'tab wall': ('Wallpapers Tab', 'Pill'),\n  'tab keys': ('Shortcuts Tab', 'Pill'),\n  'tab settings': ('Settings Tab', 'Pill'),
  'tab power': ('Power Menu Tab', 'Pill'),\n  'velvet-wall next': ('Next Wallpaper', 'Pill'),\n  'exec_cmd(terminal)': ('Terminal', 'Apps'),\n  'exec_cmd(fileManager)': ('File Manager (Yazi)', 'Apps'),\n  'hoverPill': ('Hover Pill', 'Pill'),\n  'thunar': ('Thunar Files', 'Apps'),\n  '--incognito': ('Browser Incognito', 'Apps'),\n  'exec_cmd(browser)': ('Browser (Brave)', 'Apps'),\n  'velvet-sysmon': ('System Monitor (btop)', 'Apps'),\n  'velvet-pin': ('Pin Window', 'Windows'),\n  'group.toggle': ('Toggle Tab Group', 'Windows'),\n  'group.prev': ('Previous Group Tab', 'Windows'),\n  'group.next': ('Next Group Tab', 'Windows'),\n  'workspace = \"previous\"': ('Previous Workspace', 'Windows'),\n  'velvet-shot edit': ('Screenshot Annotate', 'System'),\n  'hyprlock': ('Lock Screen', 'System'),\n  'window.close': ('Close Window', 'Windows'),\n  'window.float': ('Toggle Float', 'Windows'),\n  'window.pseudo': ('Pseudo Tile', 'Windows'),\n  'togglesplit': ('Toggle Split', 'Windows'),\n  'window.fullscreen': ('Fullscreen', 'Windows'),\n  'velvet-shot region': ('Screenshot Region', 'System'),\n  'velvet-shot full': ('Screenshot Full', 'System'),\n  'hyprpicker': ('Color Picker', 'System'),\n  'toggle_special': ('Toggle Scratchpad', 'Windows'),\n  'special:magic': ('Move to Scratchpad', 'Windows'),\n  'osdVolume': ('Volume Control', 'System'),\n  'DEFAULT_AUDIO_SOURCE': ('Mic Mute', 'System'),\n  'osdBrightness': ('Brightness Control', 'System'),\n  'playerctl': ('Media Control', 'System'),\n}\nfor idx, ln in enumerate(lines, 1):\n  s = ln.strip()\n  if s.startswith('-- '):\n    h = s[3:].strip()\n    if 'pill' in h.lower(): cat = 'Pill'\n    elif 'app' in h.lower(): cat = 'Apps'\n    elif 'window' in h.lower() or 'focus' in h.lower() or 'scratch' in h.lower(): cat = 'Windows'\n    elif 'screen' in h.lower() or 'hardware' in h.lower(): cat = 'System'\n  m = re.match(r'^hl\\.bind\\((.+?),\\s*(hl\\.dsp\\..+)\\)$', s)\n  if not m: continue\n  lhs, rhs = m.group(1).strip(), m.group(2).strip()\n  if 'mouse' in lhs or '.. i' in lhs: continue\n  combo = lhs.replace('mainMod .. \"', 'Super').replace('\"', '').replace(' + ', '+').strip()\n  combo = re.sub(r'\\s*\\+\\s*', ' + ', combo)\n  combo = ' + '.join(w.capitalize() if w.lower() not in ('xf86audiomute','xf86audioraisevolume','xf86audiolowervolume','xf86audiomicmute','xf86monbrightnessup','xf86monbrightnessdown','xf86audionext','xf86audiopause','xf86audioplay','xf86audioprev') else w for w in [x.strip() for x in combo.split('+')])\n  lbl, c = None, cat\n  for k, v in labels.items():\n    if k in rhs:\n      lbl, c = v\n      break\n  if not lbl:\n    dm = re.search(r'direction\\s*=\\s*\"(\\w+)\"', rhs)\n    if dm:\n      d = dm.group(1).capitalize()\n      if 'window.move' in rhs: lbl, c = ('Move Window ' + d, 'Windows')\n      elif 'focus' in rhs: lbl, c = ('Focus ' + d, 'Windows')\n    elif 'resize' in rhs: lbl, c = ('Resize Window', 'Windows')\n    else: lbl = rhs[:28]\n  out.append({'line': idx, 'combo': combo, 'label': lbl, 'cat': c, 'rhs': rhs})\nprint(json.dumps(out))"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { st.binds = JSON.parse(text); }
                catch (e) { st.binds = []; }
            }
        }
    }
    Process { id: bindWrite; onExited: code => { if (code === 0) { st.refreshBinds(); st.showOsd("preferences-desktop-keyboard-shortcuts-symbolic", "Shortcut saved", -1); } } }
    function refreshBinds() { bindRead.running = false; bindRead.running = true; }
    function rebindKey(lineNo, newCombo) {
        if (!lineNo || !newCombo) return;
        bindWrite.running = false;
        bindWrite.command = ["python3", "-c", "import os, re, subprocess, sys\np = os.path.expanduser('~/.config/hypr/hyprland.lua')\nln_no, combo = int(sys.argv[1]), sys.argv[2]\nlines = open(p).read().splitlines(True)\ni = ln_no - 1\nif i < 0 or i >= len(lines): sys.exit(1)\nparts = [x.strip() for x in combo.split('+') if x.strip()]\nmods = []\nkey = parts[-1] if parts else ''\nfor m in parts[:-1]:\n  u = m.upper()\n  if u == 'SUPER': mods.append('SUPER')\n  elif u == 'CTRL': mods.append('CTRL')\n  elif u == 'SHIFT': mods.append('SHIFT')\n  elif u == 'ALT': mods.append('ALT')\nif mods and mods[0] == 'SUPER':\n  rest = ' + '.join(mods[1:] + [key])\n  lhs = 'mainMod .. \" + ' + rest + '\"'\nelif mods:\n  lhs = '\"' + ' + '.join(mods + [key]) + '\"'\nelse:\n  lhs = '\"' + key + '\"'\nlines[i] = re.sub(r'^(\\s*hl\\.bind\\()(.+?)(,\\s*hl\\.dsp\\.)', r'\\1' + lhs + r'\\3', lines[i])\nopen(p, 'w').writelines(lines)\nsubprocess.run(['hyprctl', 'reload'], capture_output=True)", String(lineNo), String(newCombo)];
        bindWrite.running = true;
    }

    // ---- System Stats (polled ONLY while Cal/Stats tab is open) ----
    property int cpuPct: 0
    property var cpuHist: [6, 8, 5, 10, 7, 9, 12, 8, 6, 9, 11, 7, 8, 10, 6, 8]
    property int ramPct: 0
    property string ramText: "--"
    property int diskPct: 0
    property string diskText: "--"
    property string tempText: "--"
    property string uptimeText: "--"
    property string userName: Quickshell.env("USER") || "user"
    property string hostName: ""
    // Optional profile photo shown in the Control Center header ("" = initial letter)
    property string profilePic: ""
    readonly property bool profileAnimated: /\.gif$/i.test(profilePic)
    // Solid-colour avatar background ("" = theme primary)
    property string profileColor: ""
    readonly property var profileSwatches: ["", "#f7b1de", "#ffb68f", "#9cd1c1", "#c8b6ff", "#f26d78", "#f2c96d", "#74e291", "#8ab4f8"]
    function setProfileColor(c) { profileColor = c || ""; saveSetting("profileColor", profileColor); syncSddmAvatar(); }
    function cycleProfileColor(d) {
        const sw = st.profileSwatches;
        const i = Math.max(0, sw.indexOf(profileColor || ""));
        setProfileColor(sw[(i + (d || 1) + sw.length) % sw.length]);
    }
    // Readable text colour for a given hex background
    function contrastFg(hex) {
        const c = String(hex || "").replace("#", "");
        if (c.length < 6) return Theme.primaryText;
        const r = parseInt(c.slice(0,2),16), g = parseInt(c.slice(2,4),16), b = parseInt(c.slice(4,6),16);
        return (0.299*r + 0.587*g + 0.114*b) > 150 ? "#1b1512" : "#f7eeee";
    }
    function avatarFg() { return profileColor !== "" ? st.contrastFg(profileColor) : Theme.primaryText; }
    function avatarBg() { return profileColor !== "" ? profileColor : Theme.primary; }
    function setProfilePic(p) { profilePic = (p || "").trim(); saveSetting("profilePic", profilePic); syncSddmAvatar(); }
    // Mirror the Control Center picture + solid colour onto the SDDM login screen
    property bool sddmUseProfile: true
    property bool sddmInstalling: false
    Process { id: sddmAvatarSync }
    function syncSddmAvatar() {
        const pic = sddmUseProfile ? (profilePic || "") : "";
        const col = sddmUseProfile ? (profileColor || "") : "";
        sddmAvatarSync.running = false;
        sddmAvatarSync.command = ["sh", "-c", '"$HOME/.local/bin/velvet-sddm-avatar" "$1" "$2" >/dev/null 2>&1 || true', "_", pic, col];
        sddmAvatarSync.running = true;
    }
    function setSddmUseProfile(on) {
        sddmUseProfile = !!on;
        saveSetting("sddmUseProfile", sddmUseProfile);
        syncSddmAvatar();
    }
    function sddmPreview() {
        syncSddmAvatar();
        Quickshell.execDetached(["sh", "-c", '"$HOME/bin/velvet-zephyr-sync" >/dev/null 2>&1 || true; exec env -u QT_QPA_PLATFORMTHEME QT_QPA_PLATFORM=xcb sddm-greeter --test-mode --theme "$HOME/.local/share/sddm/themes/zephyr" >/dev/null 2>&1']);
    }
    Process {
        id: sddmInstallProc
        command: ["sh", "-c", ""]
        onExited: (exitCode, exitStatus) => {
            st.sddmInstalling = false;
            if (exitCode === 0) st.run("notify-send 'Login Theme' 'SDDM theme updated with your wallpaper, colours and profile picture.'");
            else st.run("notify-send -u critical 'Login Theme' 'Installation cancelled or failed.'");
        }
    }
    function sddmInstall() {
        if (sddmInstalling) return;
        sddmInstalling = true;
        syncSddmAvatar();
        sddmInstallProc.running = false;
        sddmInstallProc.command = ["sh", "-c", '"$HOME/bin/velvet-zephyr-sync" >/dev/null 2>&1 || true; if [ -x /usr/local/bin/velvet-zephyr-sync ]; then pkexec /usr/local/bin/velvet-zephyr-sync; else pkexec bash "$HOME/.local/share/sddm/themes/zephyr/install.sh"; fi'];
        sddmInstallProc.running = true;
    }
    Process {
        id: picPick
        command: ["velvet-pick-avatar"]
        stdout: StdioCollector {
            onStreamFinished: {
                const p = text.trim();
                if (p.length > 0) st.setProfilePic(p);
            }
        }
    }
    function pickProfilePic() { picPick.running = false; picPick.running = true; }
    Process {
        id: hostProc
        command: ["sh", "-c", "cat /etc/hostname 2>/dev/null || uname -n"]
        running: true
        stdout: StdioCollector { onStreamFinished: st.hostName = text.trim() }
    }
    property real lastTot: 0
    property real lastIdl: 0

    Process {
        id: statProc
        command: ["sh", "-c", "head -n1 /proc/stat; free -m | awk '/Mem:/{print $2,$3}'; t=''; for d in /sys/class/hwmon/hwmon*; do [ \"$(cat \"$d/name\" 2>/dev/null)\" = 'k10temp' ] && t=$(cat \"$d/temp1_input\" 2>/dev/null) && break; done; echo \"${t:-0}\"; awk '{print int($1)}' /proc/uptime; df -BG / | awk 'NR==2{print $3,$2,$5}'"]
        stdout: StdioCollector {
            onStreamFinished: {
                const ls = text.trim().split("\n");
                if (ls.length < 4) return;
                const cp = ls[0].trim().split(/\s+/).slice(1).map(Number);
                if (cp.length >= 4) {
                    const idl = cp[3] + (cp[4] || 0);
                    let tot = 0; for (let i = 0; i < cp.length; i++) tot += cp[i];
                    if (st.lastTot > 0 && tot > st.lastTot) {
                        const pct = Math.round(((tot - st.lastTot) - (idl - st.lastIdl)) / (tot - st.lastTot) * 100);
                        st.cpuPct = pct;
                        st.cpuHist = st.cpuHist.slice(1).concat([pct]);
                    }
                    st.lastTot = tot; st.lastIdl = idl;
                }
                const m = ls[1].trim().split(/\s+/).map(Number);
                if (m.length >= 2 && m[0] > 0) {
                    st.ramPct = Math.round(m[1] / m[0] * 100);
                    st.ramText = (m[1] / 1024).toFixed(1) + "/" + (m[0] / 1024).toFixed(0) + "G";
                }
                const tp = parseInt(ls[2], 10);
                st.tempText = (!isNaN(tp) && tp > 0) ? (Math.round(tp / 1000) + "°C") : "--";
                const u = parseInt(ls[3], 10) || 0;
                const h = Math.floor(u / 3600);
                st.uptimeText = h > 0 ? (h + "h " + Math.floor((u % 3600) / 60) + "m") : (Math.floor(u / 60) + "m");
                if (ls.length >= 5) {
                    const dk = ls[4].trim().split(/\s+/);
                    if (dk.length >= 3) {
                        st.diskText = dk[0] + "/" + dk[1];
                        st.diskPct = parseInt(dk[2], 10) || 0;
                    }
                }
            }
        }
    }
    Timer { interval: 5000; running: st.open && st.tab === "cal"; repeat: true; onTriggered: st.refreshStats() }
    function refreshStats() { statProc.running = false; statProc.running = true; }

    // Fast live sync while pill is open (catches deleted wallpapers, external clip/settings changes)
    Timer {
        interval: 2500; running: st.open; repeat: true
        onTriggered: {
            if (st.tab === "clip") st.refreshClip();
            else if (st.tab === "keys") st.refreshBinds();
        }
    }

    // Background 30s sync
    Timer {
        interval: 60000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: { st.refreshNetwork(); st.refreshBluetooth(); st.refreshBrightness(); st.refreshProfile(); if (st.tab !== "wall") st.refreshWalls(); st.refreshWindows(); }
    }

    function run(cmd) { Quickshell.execDetached(["sh", "-c", "cd \"$HOME\" 2>/dev/null; " + cmd]); }
}
