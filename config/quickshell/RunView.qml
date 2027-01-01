import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

ColumnLayout {
    id: root
    width: parent ? parent.width : 420
    spacing: 8
    focus: true

    property string query: ""
    property int sel: 0

    // Fast home file + folder index for `/` or `~` search (loaded on open, 0% idle CPU)
    property var fileHits: []
    Process {
        id: fileScan
        command: ["sh", "-c", "find \"$HOME\" -maxdepth 3 -not -path '*/.*' -printf '%y\\t%p\\n' 2>/dev/null | head -n 350"]
        stdout: StdioCollector {
            onStreamFinished: {
                const home = Quickshell.env("HOME") || "";
                const ls = text.split("\n");
                const out = [];
                for (let i = 0; i < ls.length; i++) {
                    const tab = ls[i].indexOf("\t");
                    if (tab < 0) continue;
                    const t = ls[i].slice(0, tab);
                    const p = ls[i].slice(tab + 1).trim();
                    if (!p || p === home) continue;
                    const name = p.split("/").pop();
                    out.push({ isDir: t === "d", path: p, shortPath: home && p.startsWith(home) ? ("~" + p.slice(home.length)) : p, name: name });
                }
                root.fileHits = out;
            }
        }
    }

    function evalMath(s) {
        let c = s.trim(); if (c.startsWith("=")) c = c.slice(1).trim();
        if (!c || !/^[0-9+\-*/().%\s^]+$/.test(c) || !/[+\-*/%^]/.test(c)) return null;
        try {
            const v = Function("\"use strict\";return(" + c.replace(/\^/g, "**") + ")")();
            if (typeof v === "number" && isFinite(v)) return Number.isInteger(v) ? String(v) : String(Math.round(v * 1e6) / 1e6);
        } catch (e) {}
        return null;
    }

    function score(h, n) {
        if (!n) return 0;
        const lh = h.toLowerCase(); const i = lh.indexOf(n);
        if (i === 0) return 0; if (i > 0) return 10 + i;
        let ni = 0; for (let hi = 0; hi < lh.length && ni < n.length; hi++) if (lh[hi] === n[ni]) ni++;
        return ni === n.length ? 100 : -1;
    }

    readonly property var items: {
        const q = query.trim(); const ql = q.toLowerCase(); const out = [];
        const calc = evalMath(q);
        if (calc !== null) out.push({ kind: "calc", icon: "accessories-calculator-symbolic", sym: true, title: calc, sub: "Press Enter to copy result", val: calc, ok: true });
        if (q.startsWith(">") && q.length > 1) return [{ kind: "sh", icon: "utilities-terminal-symbolic", sym: true, title: q.slice(1).trim(), sub: "Run shell command", val: q.slice(1).trim() }];
        if (q.startsWith("!") && q.length > 1) return [{ kind: "term", icon: "utilities-terminal-symbolic", sym: true, title: q.slice(1).trim(), sub: "Run inside Kitty", val: q.slice(1).trim() }];
        if (q.startsWith("?") && q.length > 1) {
            const sq = q.slice(1).trim();
            return [{ kind: "open", icon: "system-search-symbolic", sym: true, title: "Search \"" + sq + "\"", sub: "Open in default browser", val: "https://www.google.com/search?q=" + encodeURIComponent(sq) }];
        }
        if (q.startsWith("~") || q.startsWith("/")) {
            const fq = q.slice(1).trim().toLowerCase();
            const fOut = [];
            for (let i = 0; i < fileHits.length; i++) {
                const f = fileHits[i];
                const sc = fq ? score(f.shortPath, fq) : 0;
                if (sc >= 0) fOut.push({ kind: f.isDir ? "dir" : "file", icon: f.isDir ? "folder-symbolic" : "text-x-generic-symbolic", sym: true, title: f.name, sub: f.shortPath, val: f.path, sc: sc });
            }
            fOut.sort((a, b) => a.sc - b.sc || a.title.localeCompare(b.title));
            if (fOut.length > 0) return fOut.slice(0, 30);
        }
        if (/^(https?:\/\/|\/)/.test(q)) out.push({ kind: "open", icon: "insert-link-symbolic", sym: true, title: q, sub: "Open URL or path", val: q });

        const hideRe = /^(qv4l2|qvidcap|uuctl|xfce|gcr-|kitty-open|org\.freedesktop\.Xwayland|org\.gnupg|org\.kde\.polkit|org\.quickshell|qt5ct|qt6ct|thunar-bulk-rename|thunar-settings|thunar-volman|xdg-desktop-portal|cmake-gui|lstopo)/i;
        const apps = DesktopEntries.applications.values; const hits = [];
        for (let i = 0; i < apps.length; i++) {
            const a = apps[i]; if (!a || a.noDisplay || hideRe.test(a.id || "")) continue;
            const sc = score((a.name || "") + " " + (a.execString || ""), ql);
            if (sc >= 0) hits.push({ kind: "app", icon: a.icon || "application-x-executable-symbolic", sym: !a.icon, title: a.name, sub: a.genericName || a.comment || "", entry: a, sc: sc });
        }
        hits.sort((a, b) => a.sc - b.sc || a.title.localeCompare(b.title));
        for (let i = 0; i < hits.length; i++) out.push(hits[i]);

        const cmds = [
            { kind: "tab", val: "wall", icon: "image-x-generic-symbolic", title: "Wallpapers", sub: "Switch desktop wallpaper" },
            { kind: "tab", val: "ctrl", icon: "emblem-system-symbolic", title: "Controls", sub: "Wi-Fi, Bluetooth, audio & power" },
            { kind: "tab", val: "cal",  icon: "power-profile-performance-symbolic", title: "System & Power", sub: "Stats, calendar & notes" },
            { kind: "tab", val: "keys", icon: "preferences-desktop-keyboard-shortcuts-symbolic", title: "Shortcuts", sub: "View & rebind hotkeys" },
            { kind: "tab", val: "settings", icon: "preferences-other-symbolic", title: "Settings", sub: "Core pill & system tweaks" },
            { kind: "tab", val: "power", icon: "system-shutdown-symbolic", title: "Power Menu", sub: "Lock, sleep, exit, reboot & shut down" },
            { kind: "tab", val: "emoji", icon: "face-smile-symbolic", title: "Emoji Picker", sub: "Search & copy emojis" },
            { kind: "nl",  val: "night", icon: "weather-clear-night-symbolic", title: "Night Light", sub: Hub.nightLight ? "Disable blue-light filter" : "Enable warm blue-light filter" }
        ];
        for (let i = 0; i < cmds.length; i++) {
            if (ql && score(cmds[i].title, ql) >= 0) {
                out.push({ kind: cmds[i].kind, icon: cmds[i].icon, sym: true, title: cmds[i].title, sub: cmds[i].sub, val: cmds[i].val });
            }
        }
        if (q && !/^(https?:\/\/|\/)/.test(q) && calc === null) {
            out.push({ kind: "open", icon: "system-search-symbolic", sym: true, title: "Search \"" + q + "\"", sub: "Web search in default browser", val: "https://www.google.com/search?q=" + encodeURIComponent(q) });
        }
        return out;
    }

    function activate(it) {
        if (!it) return;
        if (it.kind === "tab") { Hub.openTab(it.val); return; }
        if (it.kind === "nl") { Hub.toggleNightLight(); Hub.close(); return; }
        if (it.kind === "dir") Hub.run("kitty -e yazi " + JSON.stringify(it.val));
        else if (it.kind === "file") Hub.run("xdg-open " + JSON.stringify(it.val));
        else if (it.kind === "calc") { Hub.run("printf '%s' " + JSON.stringify(it.val) + " | wl-copy"); Hub.showOsd("accessories-calculator-symbolic", "= " + it.val, -1); }
        else if (it.kind === "sh") Hub.run(it.val);
        else if (it.kind === "term") Hub.run("kitty -e sh -c " + JSON.stringify(it.val + "; echo; read -r -p 'Enter...' _"));
        else if (it.kind === "open") Hub.run("xdg-open " + JSON.stringify(it.val));
        else if (it.kind === "app") {
            if ((it.entry.id || "").toLowerCase() === "minimal") Hub.run("minimal --gui");
            else if (it.entry.runInTerminal) {
                const c = (it.entry.execString || "").replace(/%[fFuUdDnNickvm]/g, "").trim();
                if (c) Hub.run("kitty -e sh -c " + JSON.stringify("exec " + c));
            } else it.entry.execute();
        }
        Hub.close();
    }

    function move(d) {
        if (!items.length) return;
        sel = (sel + d + items.length) % items.length;
        const rowH = Theme.px(38) + Theme.px(4);
        const itemY = sel * rowH;
        const maxY = Math.max(0, lv.contentHeight - lv.height);
        if (itemY < lv.targetY) lv.targetY = Math.max(0, itemY);
        else if (itemY + Theme.px(38) > lv.targetY + lv.height) lv.targetY = Math.min(maxY, itemY + Theme.px(38) - lv.height);
        lv.contentY = lv.targetY;
    }
    property bool fileScanDone: false
    Component.onCompleted: { Qt.callLater(() => inp.forceActiveFocus()); }
    onActiveFocusChanged: if (activeFocus) inp.forceActiveFocus()
    Connections {
        target: Hub
        function onOpenChanged() { if (!Hub.open) inp.text = ""; }
    }

    // Sleek omnibox search
    Rectangle {
        Layout.fillWidth: true; Layout.preferredHeight: Theme.px(32); radius: height / 2; color: Theme.cardBg
        RowLayout {
            anchors.fill: parent; anchors.leftMargin: Theme.px(12); anchors.rightMargin: Theme.px(12); spacing: Theme.px(8)
            SysIcon { name: root.query.startsWith("=") ? "accessories-calculator-symbolic" : (root.query.startsWith(">") || root.query.startsWith("!") ? "utilities-terminal-symbolic" : "system-search-symbolic"); size: 13; color: Theme.primary }
            TextInput {
                id: inp; Layout.fillWidth: true; color: Theme.fg; font.family: Theme.fontFamily; font.pixelSize: Theme.sz(11)
                selectionColor: Theme.activeBg; selectedTextColor: Theme.fg; clip: true; focus: true
                Component.onCompleted: Qt.callLater(() => forceActiveFocus())
                onTextChanged: {
                    root.query = text; root.sel = 0; lv.targetY = 0; lv.contentY = 0;
                    if (!root.fileScanDone && (text.startsWith("~") || text.startsWith("/"))) {
                        root.fileScanDone = true;
                        fileScan.running = true;
                    }
                }
                Keys.onUpPressed: root.move(-1)
                Keys.onDownPressed: root.move(1)
                Keys.onReturnPressed: if (root.items.length) root.activate(root.items[root.sel])
                Keys.onEnterPressed: if (root.items.length) root.activate(root.items[root.sel])
                Keys.onEscapePressed: Hub.close()
                Keys.onTabPressed: e => { Hub.cycleTab(1); e.accepted = true; }
                Keys.onBacktabPressed: e => { Hub.cycleTab(-1); e.accepted = true; }
                Keys.onPressed: e => {
                    if ((e.modifiers & Qt.ControlModifier) && e.key === Qt.Key_J) { root.move(1); e.accepted = true; }
                    else if ((e.modifiers & Qt.ControlModifier) && e.key === Qt.Key_K) { root.move(-1); e.accepted = true; }
                    else if (e.key === Qt.Key_PageDown) { root.move(3); e.accepted = true; }
                    else if (e.key === Qt.Key_PageUp) { root.move(-3); e.accepted = true; }
                }
                Text { anchors.verticalCenter: parent.verticalCenter; visible: !inp.text; text: "Search…"; color: Theme.fgMuted; font.family: Theme.fontFamily; font.pixelSize: Theme.sz(10) }
            }
            Text { text: root.items.length; color: Theme.fgMuted; font.family: Theme.fontFamily; font.pixelSize: Theme.sz(8) }
        }
    }

    // Spacious card-style app list (scrollable via wheel & keys, zero scrollbar)
    Item {
        Layout.fillWidth: true
        Layout.preferredHeight: Math.min(Theme.px(182), Math.max(Theme.px(38), lv.contentHeight))

        ListView {
            id: lv
            anchors.fill: parent
            clip: true
            spacing: Theme.px(4)
            interactive: true
            boundsBehavior: Flickable.StopAtBounds
            flickDeceleration: 1800
            maximumFlickVelocity: 2400
            property real targetY: 0
            onMovementEnded: targetY = contentY
            Behavior on contentY {
                enabled: !lv.dragging && !Hub.isInstant
                NumberAnimation {
                    duration: Hub.animScrollDur
                    easing.type: Hub.animScrollEase
                    easing.overshoot: 0.75
                }
            }
            WheelHandler {
                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                onWheel: e => {
                    const maxY = Math.max(0, lv.contentHeight - lv.height);
                    lv.targetY = Math.max(0, Math.min(maxY, lv.targetY - e.angleDelta.y * 0.85));
                    lv.contentY = lv.targetY;
                }
            }
            model: root.items
            delegate: Rectangle {
                required property var modelData
                required property int index
                readonly property bool active: index === root.sel
                width: lv.width
                height: Theme.px(38)
                radius: Theme.rItem
                color: active ? Theme.hoverBg : "transparent"
                scale: rM.pressed ? 0.985 : 1.0
                Behavior on scale { NumberAnimation { duration: Hub.animFast; easing.type: Hub.animEase } }

                RowLayout {
                    anchors.fill: parent; anchors.leftMargin: Theme.px(9); anchors.rightMargin: Theme.px(10); spacing: Theme.px(10)
                    Rectangle {
                        Layout.preferredWidth: Theme.px(26); Layout.preferredHeight: Theme.px(26); radius: Theme.rChip
                        color: active ? Theme.activeBg : "transparent"
                        SysIcon {
                            anchors.centerIn: parent
                            name: modelData.icon
                            size: modelData.sym ? 13 : 18
                            symbolic: modelData.sym
                            color: modelData.danger ? Theme.error : (modelData.ok ? Theme.ok : (active ? Theme.primary : Theme.fgDim))
                        }
                    }
                    ColumnLayout {
                        Layout.fillWidth: true; spacing: 0
                        Text {
                            Layout.fillWidth: true
                            text: modelData.title
                            color: modelData.ok ? Theme.ok : (active ? Theme.fg : Theme.fgDim)
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.sz(modelData.ok ? 13 : 10)
                            font.weight: (active || modelData.ok) ? Font.DemiBold : Font.Normal
                            elide: Text.ElideRight
                        }
                        Text {
                            visible: !!modelData.sub
                            Layout.fillWidth: true
                            text: modelData.sub
                            color: Theme.fgMuted
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.sz(8)
                            elide: Text.ElideRight
                        }
                    }
                }
                MouseArea {
                    id: rM
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onEntered: root.sel = index
                    onClicked: root.activate(modelData)
                }
            }
        }

        Text {
            visible: root.items.length === 0
            anchors.centerIn: parent
            text: "No matches"
            color: Theme.fgMuted
            font.family: Theme.fontFamily
            font.pixelSize: Theme.sz(10)
        }
    }
}
