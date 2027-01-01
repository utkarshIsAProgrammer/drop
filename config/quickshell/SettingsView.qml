import QtQuick
import QtQuick.Layouts

// Velvet Settings — dedicated pill-first control panel.
// Left: sections. Right: search + grouped settings with segmented controls.
ColumnLayout {
    id: root
    width: parent ? parent.width : 570
    spacing: 8
    focus: true

    property string cat: "All"
    property string q: ""
    property int sel: 0
    property string zone: "search"          // "search" | "side"
    property int sideIdx: 0
    readonly property int catIdx: Math.max(0, cats.indexOf(cat))
    readonly property var cats: ["All", "Pill", "Items", "Motion", "Look", "Input", "Apps", "Power", "Login", "System"]
    readonly property var modeOrder: ["off", "auto", "hover", "always"]

    function modeLbl(m) { return ({ "off": "Off", "auto": "Auto", "hover": "Hover", "always": "Always" })[m] || "Off"; }

    function itemRow(k) {
        const meta = Hub.pillItemMeta[k] || { label: k, desc: "" };
        return {
            cat: "Items", type: "mode", key: k,
            title: meta.label, sub: meta.desc,
            val: modeLbl(Hub.pillMode(k)),
            step: d => Hub.cyclePillMode(k, d),
            toggle: () => Hub.cyclePillMode(k, 1)
        };
    }

    readonly property var rows: {
        const sc = [1.0, 1.25, 1.5, 1.75, 2.0];
        const cs = ["beam", "block", "underline"];
        const items = Hub.pillItemKeys.map(itemRow);
        const all = [
            // ---- ITEMS (segmented: off / auto / hover / always) ----
            ...items,
            // ---- PILL ----
            { cat: "Pill", type: "preset", title: "Pill Preset", sub: "One-tap layouts: Minimal / Balanced / Media / Everything" },
            { cat: "Pill", type: "range",  title: "Pill Motion Speed", sub: "Pill animation speed multiplier", val: Number(Hub.animSpeed).toFixed(1) + "x", step: d => Hub.setAnimSpeed(Hub.animSpeed + d * 0.1) },
            { cat: "Pill", type: "avatar", title: "Profile Picture", sub: "Upload an image or pick a solid colour" },
            { cat: "Pill", type: "choice", title: "Time Format", sub: "24h / 12h with optional seconds", val: ({ "24h": "24h", "24h_sec": "24h:ss", "12h": "12h", "12h_sec": "12h:ss" })[Hub.timeFormat] || "24h", step: d => Hub.cycleTimeFormat(d), toggle: () => Hub.cycleTimeFormat(1) },
            { cat: "Pill", type: "choice", title: "Time & Date", sub: "Show day or date beside time", val: ({ "time": "Time", "day": "Day", "date": "Date", "full": "Day+Date" })[Hub.timeDateMode] || "Time", step: d => Hub.cycleTimeDateMode(d), toggle: () => Hub.cycleTimeDateMode(1) },
            { cat: "Pill", type: "choice", title: "Workspace Apps", sub: "Dots, app icons, or clean numbers", val: Hub.wsStyle === "dots" ? "Dots" : (Hub.wsStyle === "icons" ? "Icons" : "Clean"), step: d => Hub.cycleWsStyle(), toggle: () => Hub.cycleWsStyle() },
            { cat: "Pill", type: "choice", title: "Battery Style", sub: "Segmented cells, text, or ring", val: Hub.batStyle === "cells" ? "Cells" : (Hub.batStyle === "ring" ? "Ring" : "Text"), step: d => Hub.cycleBatStyle(), toggle: () => Hub.cycleBatStyle() },
            { cat: "Pill", type: "choice", title: "Animation Style", sub: "Silk, Liquid, Spring, or Instant", val: Hub.animStyle.charAt(0).toUpperCase() + Hub.animStyle.slice(1), step: d => Hub.cycleAnimStyle(), toggle: () => Hub.cycleAnimStyle() },
            { cat: "Pill", type: "toggle", title: "Hide in Fullscreen", sub: "Auto-hide resting pill", on: Hub.hideOnFullscreen, toggle: () => Hub.setHideOnFullscreen(!Hub.hideOnFullscreen) },
            { cat: "Pill", type: "choice", title: "Theme Mode", sub: "Dark, light, or smart palette", val: Hub.themeMode === "light" ? "Light" : (Hub.themeMode === "smart" ? "Smart" : "Dark"), step: d => Hub.cycleThemeMode(d), toggle: () => Hub.cycleThemeMode(1) },
            { cat: "Pill", type: "choice", title: "Pill Font", sub: "UI typeface across pill", val: Theme.fontFamily.split(" ")[0], step: d => Hub.cyclePillFont(), toggle: () => Hub.cyclePillFont() },
            { cat: "Pill", type: "range",  title: "Pill Scale", sub: "Scale entire pill & all menus", val: Math.round(Theme.uiScale * 100) + "%", step: d => Hub.setUiScale(Theme.uiScale + d * 0.05) },
            { cat: "Pill", type: "range",  title: "Pill Font Scale", sub: "Scale pill text size", val: Math.round(Theme.fontScale * 100) + "%", step: d => Hub.setPillFontScale(Theme.fontScale + d * 0.05) },
            { cat: "Pill", type: "range",  title: "Pill Opacity", sub: "Glass translucency", val: Math.round(Theme.pillOpacity * 100) + "%", step: d => Hub.setPillOpacity(Theme.pillOpacity + d * 0.05) },
            { cat: "Pill", type: "toggle", title: "Pill Blur", sub: "Frosted glass behind the pill", on: Hub.pillBlur, toggle: () => Hub.setPillBlur(!Hub.pillBlur) },
            { cat: "Pill", type: "range",  title: "Pill Size", sub: "Resting pill thickness", val: Hub.pillHeight + "px", step: d => Hub.setPillHeight(Hub.pillHeight + d * 2) },
            { cat: "Pill", type: "range",  title: "Pill Width", sub: "Expanded capsule width", val: Hub.pillWidth + "px", step: d => Hub.setPillWidth(Hub.pillWidth + d * 12) },
            { cat: "Pill", type: "range",  title: "Top Margin", sub: "Distance from top edge", val: Hub.pillTop + "px", step: d => Hub.setPillTop(Hub.pillTop + d) },

            // ---- LOOK (Hyprland live) ----
            { cat: "Look", type: "range",  title: "Inner Gaps", sub: "Space between windows", val: Hub.hyprCfg.gaps_in + "px", step: d => Hub.setHyprOpt("gaps_in", Math.max(0, Math.min(12, Hub.hyprCfg.gaps_in + d))) },
            { cat: "Look", type: "range",  title: "Outer Gaps", sub: "Screen edge margin", val: Hub.hyprCfg.gaps_out + "px", step: d => Hub.setHyprOpt("gaps_out", Math.max(0, Math.min(16, Hub.hyprCfg.gaps_out + d))) },
            { cat: "Look", type: "range",  title: "Border Size", sub: "Active window border", val: Hub.hyprCfg.border_size + "px", step: d => Hub.setHyprOpt("border_size", Math.max(0, Math.min(4, Hub.hyprCfg.border_size + d))) },
            { cat: "Look", type: "range",  title: "Corner Radius", sub: "Window rounding", val: Hub.hyprCfg.rounding + "px", step: d => Hub.setHyprOpt("rounding", Math.max(0, Math.min(24, Hub.hyprCfg.rounding + d))) },
            { cat: "Look", type: "range",  title: "Active Opacity", sub: "Opacity of the focused window", val: Math.round((Hub.hyprCfg.active_opacity ?? 1.0) * 100) + "%", step: d => Hub.setHyprOpt("active_opacity", Math.max(0.60, Math.min(1.00, Math.round(((Hub.hyprCfg.active_opacity ?? 1.0) + d * 0.04) * 100) / 100))) },
            { cat: "Look", type: "range",  title: "Inactive Opacity", sub: "Dim unfocused windows", val: Math.round((Hub.hyprCfg.inactive_opacity || 0.96) * 100) + "%", step: d => Hub.setHyprOpt("inactive_opacity", Math.max(0.70, Math.min(1.00, Math.round(((Hub.hyprCfg.inactive_opacity || 0.96) + d * 0.04) * 100) / 100))) },
            { cat: "Look", type: "toggle", title: "Window Blur", sub: "Frosted glass backdrop", on: !!Hub.hyprCfg.blur, toggle: () => Hub.setHyprOpt("blur", !Hub.hyprCfg.blur) },
            { cat: "Look", type: "range",  title: "Blur Strength", sub: "Blur kernel radius", val: (Hub.hyprCfg.blur_size || 5) + "px", step: d => Hub.setHyprOpt("blur_size", Math.max(1, Math.min(12, (Hub.hyprCfg.blur_size || 5) + d))) },
            { cat: "Look", type: "range",  title: "Blur Passes", sub: "More passes = smoother blur", val: (Hub.hyprCfg.blur_passes || 1) + "x", step: d => Hub.setHyprOpt("blur_passes", Math.max(1, Math.min(4, (Hub.hyprCfg.blur_passes || 1) + d))) },
            { cat: "Look", type: "toggle", title: "Window Shadows", sub: "Drop shadow behind windows", on: !!Hub.hyprCfg.shadow, toggle: () => Hub.setHyprOpt("shadow", !Hub.hyprCfg.shadow) },
            { cat: "Motion", type: "toggle", title: "Animations", sub: "Master switch for all Hyprland motion", on: !!Hub.hyprCfg.animations, toggle: () => Hub.setHyprOpt("animations", !Hub.hyprCfg.animations) },
            { cat: "Motion", type: "choice", title: "System Motion", sub: "Silk, Fluid, Bounce, Snap, or Off", val: (Hub.hyprCfg.sys_anim || "silk").charAt(0).toUpperCase() + (Hub.hyprCfg.sys_anim || "silk").slice(1), step: d => { const ps = ["silk", "fluid", "bounce", "snap", "off"]; const cur = Hub.hyprCfg.sys_anim || "silk"; Hub.setSystemMotion(ps[(ps.indexOf(cur) + d + ps.length) % ps.length], Hub.hyprCfg.sys_speed || 1.0); }, toggle: () => { const ps = ["silk", "fluid", "bounce", "snap", "off"]; const cur = Hub.hyprCfg.sys_anim || "silk"; Hub.setSystemMotion(ps[(ps.indexOf(cur) + 1) % ps.length], Hub.hyprCfg.sys_speed || 1.0); } },
            { cat: "Motion", type: "range",  title: "System Motion Speed", sub: "System animation speed", val: Number(Hub.hyprCfg.sys_speed || 1.0).toFixed(1) + "x", step: d => Hub.setSystemMotion(Hub.hyprCfg.sys_anim || "silk", Math.max(0.6, Math.min(1.8, Math.round(((Hub.hyprCfg.sys_speed || 1.0) + d * 0.2) * 10) / 10))) },
            { cat: "Look", type: "choice", title: "Tile Layout", sub: "Dwindle spiral or master", val: Hub.hyprCfg.layout === "master" ? "Master" : "Dwindle", step: d => Hub.setHyprOpt("layout", Hub.hyprCfg.layout === "master" ? "dwindle" : "master"), toggle: () => Hub.setHyprOpt("layout", Hub.hyprCfg.layout === "master" ? "dwindle" : "master") },

            // ---- INPUT & DISPLAY ----
            { cat: "Input", type: "choice", title: "Display Scale", sub: "eDP-1 fractional scaling", val: (Hub.hyprCfg.scale || 1.5) + "x", step: d => { const i = Math.max(0, Math.min(sc.length - 1, sc.indexOf(Hub.hyprCfg.scale) + d)); Hub.setHyprOpt("scale", sc[i < 0 ? 2 : i]); }, toggle: () => { const i = (sc.indexOf(Hub.hyprCfg.scale) + 1) % sc.length; Hub.setHyprOpt("scale", sc[i]); } },
            { cat: "Input", type: "toggle", title: "Natural Scroll", sub: "Touchpad reverse scroll", on: !!Hub.hyprCfg.natural_scroll, toggle: () => Hub.setHyprOpt("natural_scroll", !Hub.hyprCfg.natural_scroll) },
            { cat: "Input", type: "toggle", title: "Tap to Click", sub: "Touchpad tap gesture", on: !!Hub.hyprCfg.tap_to_click, toggle: () => Hub.setHyprOpt("tap_to_click", !Hub.hyprCfg.tap_to_click) },
            { cat: "Input", type: "toggle", title: "Palm Rejection", sub: "Disable touchpad while typing", on: !!Hub.hyprCfg.disable_while_typing, toggle: () => Hub.setHyprOpt("disable_while_typing", !Hub.hyprCfg.disable_while_typing) },
            { cat: "Input", type: "range",  title: "Key Repeat Rate", sub: "Characters per second", val: Hub.hyprCfg.repeat_rate + "/s", step: d => Hub.setHyprOpt("repeat_rate", Math.max(20, Math.min(70, Hub.hyprCfg.repeat_rate + d * 5))) },
            { cat: "Input", type: "range",  title: "Key Repeat Delay", sub: "Hold delay before repeat", val: (Hub.hyprCfg.repeat_delay || 250) + "ms", step: d => Hub.setHyprOpt("repeat_delay", Math.max(150, Math.min(500, (Hub.hyprCfg.repeat_delay || 250) + d * 25))) },
            { cat: "Input", type: "range",  title: "Pointer Speed", sub: "Mouse/touchpad sensitivity", val: Number(Hub.hyprCfg.sensitivity || 0).toFixed(1), step: d => Hub.setHyprOpt("sensitivity", Math.max(-0.8, Math.min(0.8, Math.round(((Hub.hyprCfg.sensitivity || 0) + d * 0.1) * 10) / 10))) },

            // ---- APPS (Kitty + GTK + Global Font) ----
            { cat: "Apps", type: "range",  title: "Global Font Scale", sub: "Scale Pill + GTK + Kitty together", val: Math.round(Theme.fontScale * 100) + "%", step: d => Hub.setGlobalFontScale(Theme.fontScale + d * 0.05) },
            { cat: "Apps", type: "range",  title: "Terminal Font Size", sub: "Kitty font_size (live reload)", val: (Hub.hyprCfg.kitty_font_size || 10.5) + "pt", step: d => Hub.setKittyOpt("kitty_font_size", "font_size", Math.max(8, Math.min(18, Math.round(((Hub.hyprCfg.kitty_font_size || 10.5) + d * 0.5) * 10) / 10))) },
            { cat: "Apps", type: "range",  title: "Terminal Opacity", sub: "Kitty background opacity", val: Math.round((Hub.hyprCfg.kitty_opacity || 0.93) * 100) + "%", step: d => Hub.setKittyOpt("kitty_opacity", "background_opacity", Math.max(0.70, Math.min(1.00, Math.round(((Hub.hyprCfg.kitty_opacity || 0.93) + d * 0.03) * 100) / 100))) },
            { cat: "Apps", type: "choice", title: "Terminal Cursor", sub: "Beam, block, or underline", val: (Hub.hyprCfg.kitty_cursor || "beam"), step: d => Hub.setKittyOpt("kitty_cursor", "cursor_shape", cs[(cs.indexOf(Hub.hyprCfg.kitty_cursor) + d + cs.length) % cs.length]), toggle: () => Hub.setKittyOpt("kitty_cursor", "cursor_shape", cs[(cs.indexOf(Hub.hyprCfg.kitty_cursor) + 1) % cs.length]) },
            { cat: "Apps", type: "range",  title: "GTK App Font Size", sub: "GTK 3 & 4 UI font size", val: (Hub.hyprCfg.gtk_font_size || 10) + "pt", step: d => Hub.setGtkFontSize(Math.max(8, Math.min(14, (Hub.hyprCfg.gtk_font_size || 10) + d))) },

            // ---- POWER & HARDWARE ----
            { cat: "Power", type: "choice", title: "Power Mode", sub: "Saver / Balanced / Performance", val: Hub.profile === "power-saver" ? "Saver" : (Hub.profile === "performance" ? "Perf" : "Balanced"), step: d => { const ps = ["power-saver", "balanced", "performance"]; Hub.setProfile(ps[(ps.indexOf(Hub.profile) + d + ps.length) % ps.length]); }, toggle: () => { const ps = ["power-saver", "balanced", "performance"]; Hub.setProfile(ps[(ps.indexOf(Hub.profile) + 1) % ps.length]); } },
            { cat: "Power", type: "toggle", title: "Auto Power Mode", sub: "Saver on battery, Balanced on AC", on: Hub.autoPower, toggle: () => Hub.setAutoPower(!Hub.autoPower) },
            { cat: "Power", type: "range",  title: "Screen Lock Idle", sub: "Hypridle lock timeout", val: Math.round((Hub.hyprCfg.lock_timeout || 300) / 60) + "m", step: d => Hub.setIdleOpt("lock_timeout", "Lock screen", Math.max(60, Math.min(1800, (Hub.hyprCfg.lock_timeout || 300) + d * 60))) },
            { cat: "Power", type: "range",  title: "Auto Suspend", sub: "Hypridle sleep timeout", val: Math.round((Hub.hyprCfg.suspend_timeout || 900) / 60) + "m", step: d => Hub.setIdleOpt("suspend_timeout", "Suspend", Math.max(300, Math.min(3600, (Hub.hyprCfg.suspend_timeout || 900) + d * 300))) },
            // ---- LOGIN (SDDM) ----
            { cat: "Login", type: "toggle", title: "Use Profile Picture", sub: "Mirror the Control Center avatar on the login screen", on: Hub.sddmUseProfile, toggle: () => Hub.setSddmUseProfile(!Hub.sddmUseProfile) },
            { cat: "Login", type: "action", title: "Preview Login Screen", sub: "Open the theme in a test window (no logout)", label: "Test", run: () => Hub.sddmPreview() },
            { cat: "Login", type: "action", title: "Apply to Login Screen", sub: "Install theme with current wallpaper, colours and picture", label: Hub.sddmInstalling ? "..." : "Apply", run: () => Hub.sddmInstall() }
        ];
        for (const a of Hub.autostarts) {
            all.push({ cat: "System", type: "toggle", title: a.cmd.split(" ")[0], sub: "Autostart · " + a.cmd, on: a.enabled, toggle: () => Hub.setAutostart(a.cmd, !a.enabled) });
        }
        const lq = q.trim().toLowerCase();
        return all.filter(r => {
            if (cat !== "All" && r.cat !== cat) return false;
            if (!lq) return true;
            return r.title.toLowerCase().indexOf(lq) >= 0 || r.sub.toLowerCase().indexOf(lq) >= 0 || r.cat.toLowerCase().indexOf(lq) >= 0;
        });
    }

    Component.onCompleted: {
        Hub.refreshHyprSettings();
        zone = "search";
        sideIdx = catIdx;
        Qt.callLater(() => inp.forceActiveFocus());
    }
    onActiveFocusChanged: if (activeFocus && zone === "search") inp.forceActiveFocus()

    function move(d) {
        if (!rows.length) return;
        sel = (sel + d + rows.length) % rows.length;
        lv.positionViewAtIndex(sel, ListView.Contain);
        lv.targetY = lv.contentY;
    }
    function cycleCat(d) {
        const i = cats.indexOf(cat);
        cat = cats[(i + d + cats.length) % cats.length];
        sel = 0;
        sideIdx = catIdx;
        lv.targetY = 0;
        lv.positionViewAtBeginning();
    }
    function enterSide() {
        zone = "side";
        sideIdx = catIdx;
        root.forceActiveFocus();
    }
    function exitSide() {
        zone = "search";
        inp.forceActiveFocus();
    }
    function moveSide(d) {
        if (!cats.length) return;
        sideIdx = (sideIdx + d + cats.length) % cats.length;
        cat = cats[sideIdx];
        sel = 0;
        lv.targetY = 0;
        lv.positionViewAtBeginning();
    }
    function adjustRow(d) {
        const r = rows[sel];
        if (!r) return;
        if (r.step) r.step(d);
        else if (r.toggle) r.toggle();
    }
    function activateRow() {
        const r = rows[sel];
        if (!r) return;
        if (r.run) r.run();
        else if (r.toggle) r.toggle();
        else if (r.step) r.step(1);
    }

    Connections {
        target: Hub
        function onOpenChanged() { if (!Hub.open) inp.text = ""; }
    }

    Keys.onPressed: e => {
        if ((e.modifiers & Qt.ControlModifier) && e.key === Qt.Key_Tab) { Hub.cycleTab(1); e.accepted = true; return; }
        if ((e.modifiers & Qt.ControlModifier) && e.key === Qt.Key_Backtab) { Hub.cycleTab(-1); e.accepted = true; return; }
        if (zone === "side") {
            if (e.key === Qt.Key_Up) { moveSide(-1); e.accepted = true; }
            else if (e.key === Qt.Key_Down) { moveSide(1); e.accepted = true; }
            else if ((e.modifiers & Qt.ShiftModifier) && e.key === Qt.Key_Right) { exitSide(); e.accepted = true; }
            else if ((e.modifiers & Qt.ShiftModifier) && e.key === Qt.Key_Left) { e.accepted = true; }
            else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Right) {
                exitSide(); e.accepted = true;
            }
            else if (e.key === Qt.Key_Tab) { Hub.cycleTab(e.modifiers & Qt.ShiftModifier ? -1 : 1); e.accepted = true; }
            else if (e.key === Qt.Key_Escape || e.key === Qt.Key_Left) { exitSide(); e.accepted = true; }
            else if (e.key === Qt.Key_BracketLeft) { cycleCat(-1); e.accepted = true; }
            else if (e.key === Qt.Key_BracketRight) { cycleCat(1); e.accepted = true; }
        } else {
            if ((e.modifiers & Qt.ShiftModifier) && e.key === Qt.Key_Left) { enterSide(); e.accepted = true; }
            else if ((e.modifiers & Qt.ShiftModifier) && e.key === Qt.Key_Right) { e.accepted = true; }
            else if ((e.modifiers & Qt.ControlModifier) && e.key === Qt.Key_Left) { adjustRow(-1); e.accepted = true; }
            else if ((e.modifiers & Qt.ControlModifier) && e.key === Qt.Key_Right) { adjustRow(1); e.accepted = true; }
            else if (e.key === Qt.Key_Left && !inp.text) { adjustRow(-1); e.accepted = true; }
            else if (e.key === Qt.Key_Right && !inp.text) { adjustRow(1); e.accepted = true; }
            else if (e.key === Qt.Key_Space && !inp.text) { activateRow(); e.accepted = true; }
            else if (e.key === Qt.Key_Up) { move(-1); e.accepted = true; }
            else if (e.key === Qt.Key_Down) { move(1); e.accepted = true; }
            else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) { activateRow(); e.accepted = true; }
        }
    }

    // ---- Sidebar + content ----
    RowLayout {
        Layout.fillWidth: true
        Layout.preferredHeight: Theme.px(318)
        spacing: Theme.px(8)

        // Left sections
        ColumnLayout {
            id: sideCol
            Layout.preferredWidth: Theme.px(112)
            Layout.minimumWidth: Theme.px(112)
            Layout.maximumWidth: Theme.px(112)
            Layout.fillHeight: true
            Layout.fillWidth: false
            spacing: Theme.px(2)

            Text {
                Layout.leftMargin: Theme.px(4)
                Layout.bottomMargin: Theme.px(4)
                text: "SECTIONS"
                color: Theme.fgMuted
                font.family: Theme.fontFamily
                font.pixelSize: Theme.sz(8)
                font.weight: Font.Bold
                font.letterSpacing: 1.0
            }
            Repeater {
                model: root.cats
                delegate: Rectangle {
                    required property string modelData
                    readonly property bool act: root.cat === modelData
                    readonly property bool kbFocus: root.zone === "side" && act
                    Layout.fillWidth: true
                    Layout.preferredHeight: Theme.px(25)
                    radius: Theme.rItem
                    color: kbFocus ? Theme.activeBg : (act ? Theme.hoverBg : (cm.containsMouse ? Qt.rgba(0, 0, 0, 0.12) : "transparent"))
                    Behavior on color { ColorAnimation { duration: Hub.animFast } }
                    Text {
                        anchors.left: parent.left; anchors.leftMargin: 11; anchors.verticalCenter: parent.verticalCenter
                        text: modelData
                        color: kbFocus ? Theme.primary : (act ? Theme.fg : Theme.fgDim)
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.sz(10)
                        font.weight: act ? Font.DemiBold : Font.Normal
                    }
                    MouseArea {
                        id: cm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: { root.cat = modelData; root.sel = 0; root.sideIdx = root.catIdx; lv.positionViewAtBeginning(); root.exitSide(); }
                    }
                }
            }
            Item { Layout.fillHeight: true }

            Text {
                Layout.fillWidth: true
                Layout.leftMargin: Theme.px(4)
                horizontalAlignment: Text.AlignLeft
                text: root.zone === "side" ? "↑↓  ·  Shift+→ panel" : "←→ value  ·  Shift+← menu"
                color: Theme.fgMuted
                opacity: 0.7
                font.family: Theme.fontFamily
                font.pixelSize: Theme.sz(7)
                elide: Text.ElideRight
            }
        }

        // Right: search + list
        ColumnLayout {
            id: rightCol
            Layout.fillWidth: true
            Layout.preferredWidth: Theme.px(300)
            Layout.minimumWidth: Theme.px(240)
            Layout.fillHeight: true
            spacing: 7

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: Theme.px(30)
                radius: height / 2
                color: Theme.cardBg
                RowLayout {
                    anchors.fill: parent; anchors.leftMargin: 11; anchors.rightMargin: 11; spacing: 7
                    SysIcon { name: "system-search-symbolic"; size: 11; color: Theme.primary }
                    TextInput {
                        id: inp
                        Layout.fillWidth: true
                        color: Theme.fg
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.sz(10)
                        clip: true
                        focus: true
                        onTextChanged: { root.q = text; root.sel = 0; lv.positionViewAtBeginning(); }
                        Keys.onUpPressed: root.move(-1)
                        Keys.onDownPressed: root.move(1)
                        Keys.onReturnPressed: root.activateRow()
                        Keys.onEnterPressed: root.activateRow()
                        Keys.onPressed: e => {
                            if ((e.modifiers & Qt.ShiftModifier) && e.key === Qt.Key_Left) {
                                root.enterSide(); e.accepted = true;
                            } else if ((e.modifiers & Qt.ShiftModifier) && e.key === Qt.Key_Right) {
                                e.accepted = true;
                            } else if ((e.modifiers & Qt.ControlModifier) && e.key === Qt.Key_Left) {
                                root.adjustRow(-1); e.accepted = true;
                            } else if ((e.modifiers & Qt.ControlModifier) && e.key === Qt.Key_Right) {
                                root.adjustRow(1); e.accepted = true;
                            } else if (e.key === Qt.Key_Left && !inp.text) {
                                root.adjustRow(-1); e.accepted = true;
                            } else if (e.key === Qt.Key_Right && !inp.text) {
                                root.adjustRow(1); e.accepted = true;
                            } else if (e.key === Qt.Key_Space && !inp.text) {
                                root.activateRow(); e.accepted = true;
                            } else if ((e.modifiers & Qt.ControlModifier) && e.key === Qt.Key_J) { root.move(1); e.accepted = true; }
                            else if ((e.modifiers & Qt.ControlModifier) && e.key === Qt.Key_K) { root.move(-1); e.accepted = true; }
                            else if (e.key === Qt.Key_BracketLeft) { root.cycleCat(-1); e.accepted = true; }
                            else if (e.key === Qt.Key_BracketRight) { root.cycleCat(1); e.accepted = true; }
                            else if (e.key === Qt.Key_Escape && inp.text) { inp.text = ""; e.accepted = true; }
                        }
                        Text { anchors.verticalCenter: parent.verticalCenter; visible: !inp.text; text: "Search…"; color: Theme.fgMuted; font.family: Theme.fontFamily; font.pixelSize: Theme.sz(10) }
                    }
                    Text { text: root.rows.length + " options"; color: Theme.fgMuted; font.family: Theme.fontFamily; font.pixelSize: Theme.sz(8) }
                }
            }

            ListView {
                id: lv
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 4
                interactive: true
                boundsBehavior: Flickable.StopAtBounds
                property real targetY: 0
                property real keepY: 0
                property bool restoring: false
                onMovementEnded: { targetY = contentY; keepY = contentY; }
                onContentYChanged: if (!restoring && !dragging) keepY = contentY
                // Changing a setting rebuilds the rows model — restore the scroll offset instead of jumping to the top
                onModelChanged: { Qt.callLater(lv.restoreScroll); restoreTimer.restart(); }
                Timer { id: restoreTimer; interval: 70; onTriggered: lv.restoreScroll() }
                function restoreScroll() {
                    const maxY = Math.max(0, lv.contentHeight - lv.height);
                    const y = Math.max(0, Math.min(lv.keepY, maxY));
                    lv.restoring = true;
                    lv.contentY = y;
                    lv.targetY = y;
                    Qt.callLater(() => { lv.restoring = false; });
                }
                Behavior on contentY {
                    enabled: !lv.dragging && !Hub.isInstant && !lv.restoring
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
                model: root.rows

                delegate: Item {
                    id: row
                    required property var modelData
                    required property int index
                    readonly property bool active: index === root.sel
                    width: lv.width
                    height: Theme.px(42)

                    Rectangle {
                        anchors.fill: parent
                        radius: Theme.rItem
                        color: row.active ? Theme.hoverBg : (rm.containsMouse ? Qt.rgba(0, 0, 0, 0.12) : "transparent")
                    }

                    MouseArea {
                        id: rm
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            root.sel = row.index;
                            if (modelData.toggle) modelData.toggle();
                            else if (modelData.step) modelData.step(1);
                            else if (modelData.run) modelData.run();
                        }
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Theme.px(10)
                        anchors.rightMargin: Theme.px(10)
                        spacing: Theme.px(8)

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1
                            Text {
                                Layout.fillWidth: true
                                text: modelData.title
                                color: active ? Theme.fg : Theme.fgDim
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.sz(10)
                                font.weight: Font.Medium
                                elide: Text.ElideRight
                            }
                            Text {
                                Layout.fillWidth: true
                                text: modelData.sub
                                color: Theme.fgMuted
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.sz(8)
                                elide: Text.ElideRight
                            }
                        }

                        // Control slot
                        Item {
                            Layout.preferredWidth: modelData.type === "mode"
                                ? Theme.px(194)
                                : (modelData.type === "preset"
                                    ? preTrack.width
                                    : (modelData.type === "avatar" ? Theme.px(148) : Theme.px(108)))
                            Layout.minimumWidth: Layout.preferredWidth
                            Layout.maximumWidth: Layout.preferredWidth
                            Layout.preferredHeight: Theme.px(26)
                            Layout.alignment: Qt.AlignVCenter

                            // Toggle
                            Rectangle {
                                id: swTrack
                                visible: modelData.type === "toggle"
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                width: Theme.px(42); height: Theme.px(24); radius: height / 2
                                color: modelData.on ? Theme.primary : (Theme.isLight ? Qt.rgba(0, 0, 0, 0.12) : Qt.rgba(0, 0, 0, 0.34))
                                scale: swMa.pressed ? 0.94 : 1.0
                                Behavior on color { ColorAnimation { duration: Hub.animFast; easing.type: Easing.OutCubic } }
                                Behavior on scale { NumberAnimation { duration: Hub.animFast; easing.type: Easing.OutCubic } }
                                Rectangle {
                                    width: Theme.px(18); height: Theme.px(18); radius: height / 2
                                    anchors.verticalCenter: parent.verticalCenter
                                    x: modelData.on ? parent.width - width - Theme.px(3) : Theme.px(3)
                                    color: modelData.on ? Theme.primaryText : Theme.fgMuted
                                    Behavior on x { NumberAnimation { duration: Hub.animDur; easing.type: Hub.animCurveType; easing.bezierCurve: Hub.animCurve; easing.overshoot: Hub.animOver } }
                                    Behavior on color { ColorAnimation { duration: Hub.animFast; easing.type: Easing.OutCubic } }
                                }
                                MouseArea { id: swMa; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (modelData.toggle) modelData.toggle(); }
                            }

                            // Choice pill (smoked glass value chip matching segmented controls)
                            Rectangle {
                                visible: modelData.type === "choice"
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                width: Math.max(Theme.px(78), chRow.implicitWidth + Theme.px(20))
                                height: Theme.px(26)
                                radius: height / 2
                                color: chMa.containsMouse
                                    ? (Theme.isLight ? Qt.rgba(0, 0, 0, 0.14) : Qt.rgba(0, 0, 0, 0.44))
                                    : (Theme.isLight ? Qt.rgba(0, 0, 0, 0.08) : Qt.rgba(0, 0, 0, 0.30))
                                Behavior on color { ColorAnimation { duration: Hub.animFast } }
                                Row {
                                    id: chRow
                                    anchors.centerIn: parent
                                    spacing: Theme.px(5)
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: modelData.val || ""
                                        color: Theme.primary
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.sz(9)
                                        font.weight: Font.DemiBold
                                    }
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: "▾"
                                        color: Theme.fgMuted
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.sz(8)
                                    }
                                }
                                MouseArea {
                                    id: chMa
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        root.sel = row.index;
                                        if (modelData.toggle) modelData.toggle();
                                        else if (modelData.step) modelData.step(1);
                                    }
                                }
                            }

                            // Range stepper
                            Row {
                                visible: modelData.type === "range"
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: Theme.px(4)
                                Rectangle {
                                    width: Theme.px(26); height: Theme.px(26); radius: height / 2
                                    color: mM.containsMouse
                                        ? (Theme.isLight ? Qt.rgba(0, 0, 0, 0.15) : Qt.rgba(0, 0, 0, 0.46))
                                        : (Theme.isLight ? Qt.rgba(0, 0, 0, 0.08) : Qt.rgba(0, 0, 0, 0.30))
                                    scale: mM.pressed ? 0.88 : 1.0
                                    Behavior on color { ColorAnimation { duration: Hub.animFast } }
                                    Behavior on scale { NumberAnimation { duration: Hub.animFast; easing.type: Hub.animEase } }
                                    Text { anchors.centerIn: parent; text: "−"; color: Theme.fg; font.family: Theme.fontFamily; font.pixelSize: Theme.sz(10) }
                                    MouseArea { id: mM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { root.sel = row.index; modelData.step(-1); } }
                                }
                                Text {
                                    width: Theme.px(44)
                                    horizontalAlignment: Text.AlignHCenter
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: modelData.val || ""
                                    color: Theme.primary
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.sz(9)
                                    font.weight: Font.DemiBold
                                }
                                Rectangle {
                                    width: Theme.px(26); height: Theme.px(26); radius: height / 2
                                    color: pM.containsMouse
                                        ? (Theme.isLight ? Qt.rgba(0, 0, 0, 0.15) : Qt.rgba(0, 0, 0, 0.46))
                                        : (Theme.isLight ? Qt.rgba(0, 0, 0, 0.08) : Qt.rgba(0, 0, 0, 0.30))
                                    scale: pM.pressed ? 0.88 : 1.0
                                    Behavior on color { ColorAnimation { duration: Hub.animFast } }
                                    Behavior on scale { NumberAnimation { duration: Hub.animFast; easing.type: Hub.animEase } }
                                    Text { anchors.centerIn: parent; text: "+"; color: Theme.fg; font.family: Theme.fontFamily; font.pixelSize: Theme.sz(10) }
                                    MouseArea { id: pM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { root.sel = row.index; modelData.step(1); } }
                                }
                            }

                            // Avatar: Upload image | Solid colour
                            Row {
                                visible: modelData.type === "avatar"
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: Theme.px(6)
                                Rectangle {
                                    width: Theme.px(71); height: Theme.px(26); radius: height / 2
                                    color: upMa.containsMouse ? Qt.lighter(Theme.primary, 1.08) : Theme.primary
                                    Behavior on color { ColorAnimation { duration: Hub.animFast } }
                                    Text {
                                        anchors.centerIn: parent
                                        text: "Upload"
                                        color: Theme.primaryText
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.sz(9)
                                        font.weight: Font.DemiBold
                                    }
                                    MouseArea { id: upMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Hub.pickProfilePic() }
                                }
                                Rectangle {
                                    width: Theme.px(71); height: Theme.px(26); radius: height / 2
                                    color: colMa.containsMouse
                                        ? (Theme.isLight ? Qt.rgba(0, 0, 0, 0.14) : Qt.rgba(0, 0, 0, 0.44))
                                        : (Theme.isLight ? Qt.rgba(0, 0, 0, 0.08) : Qt.rgba(0, 0, 0, 0.30))
                                    Behavior on color { ColorAnimation { duration: Hub.animFast } }
                                    Row {
                                        anchors.centerIn: parent
                                        spacing: Theme.px(5)
                                        Rectangle {
                                            width: Theme.px(11); height: width; radius: width / 2
                                            color: Hub.avatarBg()
                                            anchors.verticalCenter: parent.verticalCenter
                                        }
                                        Text {
                                            text: "Color"
                                            color: Theme.fg
                                            font.family: Theme.fontFamily
                                            font.pixelSize: Theme.sz(9)
                                            font.weight: Font.DemiBold
                                            anchors.verticalCenter: parent.verticalCenter
                                        }
                                    }
                                    MouseArea { id: colMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Hub.cycleProfileColor(1) }
                                }
                            }

                            // Action pill button
                            Rectangle {
                                visible: modelData.type === "action"
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                width: Theme.px(84)
                                height: Theme.px(26)
                                radius: height / 2
                                color: actMa.containsMouse ? Qt.lighter(Theme.primary, 1.08) : Theme.primary
                                opacity: modelData.label === "..." ? 0.7 : 1.0
                                Behavior on color { ColorAnimation { duration: Hub.animFast } }
                                Text {
                                    anchors.centerIn: parent
                                    text: modelData.label || "Run"
                                    color: Theme.primaryText
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.sz(9)
                                    font.weight: Font.DemiBold
                                }
                                MouseArea { id: actMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: if (modelData.run) modelData.run() }
                            }

                            // Preset picker (full readable labels with natural spacing)
                            Rectangle {
                                id: preTrack
                                visible: modelData.type === "preset"
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                width: preRow.implicitWidth + Theme.px(6)
                                height: Theme.px(26)
                                radius: height / 2
                                color: Theme.isLight ? Qt.rgba(0, 0, 0, 0.07) : Qt.rgba(0, 0, 0, 0.24)
                                Row {
                                    id: preRow
                                    anchors.centerIn: parent
                                    spacing: Theme.px(2)
                                    Repeater {
                                        model: [
                                            { label: "Min",      key: "minimal" },
                                            { label: "Balanced", key: "balanced" },
                                            { label: "Media",    key: "media" },
                                            { label: "All",      key: "everything" }
                                        ]
                                        delegate: Rectangle {
                                            required property var modelData
                                            width: preLbl.implicitWidth + Theme.px(14)
                                            height: Theme.px(20)
                                            radius: height / 2
                                            color: preMa.containsMouse
                                                ? (Theme.isLight ? Qt.rgba(0, 0, 0, 0.14) : Qt.rgba(0, 0, 0, 0.46))
                                                : "transparent"
                                            Behavior on color { ColorAnimation { duration: Hub.animFast } }
                                            Text {
                                                id: preLbl
                                                anchors.centerIn: parent
                                                text: modelData.label
                                                color: preMa.containsMouse ? Theme.primary : Theme.fgDim
                                                font.family: Theme.fontFamily
                                                font.pixelSize: Theme.sz(9)
                                                font.weight: preMa.containsMouse ? Font.DemiBold : Font.Medium
                                            }
                                            MouseArea {
                                                id: preMa
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: {
                                                    root.sel = row.index;
                                                    Hub.applyPillPreset(modelData.key);
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            // Segmented mode control (Off / Auto / Hover / Always) with smooth sliding smoked-glass thumb
                            Rectangle {
                                id: segTrack
                                visible: modelData.type === "mode"
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                width: Theme.px(194)
                                height: Theme.px(26)
                                radius: height / 2
                                color: Theme.isLight ? Qt.rgba(0, 0, 0, 0.07) : Qt.rgba(0, 0, 0, 0.24)
                                readonly property int activeIdx: Math.max(0, root.modeOrder.indexOf(Hub.pillMode(row.modelData.key)))
                                readonly property real cellW: (width - Theme.px(6)) / root.modeOrder.length

                                // Sliding active pill
                                Rectangle {
                                    x: Theme.px(3) + segTrack.activeIdx * segTrack.cellW
                                    y: Theme.px(3)
                                    width: segTrack.cellW
                                    height: segTrack.height - Theme.px(6)
                                    radius: height / 2
                                    color: Theme.isLight ? Qt.rgba(0, 0, 0, 0.14) : Qt.rgba(0, 0, 0, 0.46)
                                    Behavior on x { NumberAnimation { duration: Hub.animDur; easing.type: Hub.animCurveType; easing.bezierCurve: Hub.animCurve; easing.overshoot: Hub.animOver } }
                                }

                                Row {
                                    anchors.fill: parent
                                    anchors.margins: Theme.px(3)
                                    spacing: 0
                                    Repeater {
                                        model: root.modeOrder
                                        delegate: Item {
                                            required property string modelData
                                            readonly property bool on: Hub.pillMode(row.modelData.key) === modelData
                                            width: segTrack.cellW
                                            height: segTrack.height - Theme.px(6)
                                            Rectangle {
                                                anchors.fill: parent
                                                radius: height / 2
                                                color: (!on && segMa.containsMouse) ? (Theme.isLight ? Qt.rgba(0, 0, 0, 0.06) : Qt.rgba(0, 0, 0, 0.20)) : "transparent"
                                                Behavior on color { ColorAnimation { duration: Hub.animFast } }
                                            }
                                            Text {
                                                anchors.centerIn: parent
                                                text: root.modeLbl(modelData)
                                                color: on ? Theme.primary : (segMa.containsMouse ? Theme.fg : Theme.fgMuted)
                                                font.family: Theme.fontFamily
                                                font.pixelSize: Theme.sz(9)
                                                font.weight: on ? Font.DemiBold : Font.Medium
                                                Behavior on color { ColorAnimation { duration: Hub.animFast } }
                                            }
                                            MouseArea {
                                                id: segMa
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: {
                                                    root.sel = row.index;
                                                    const m = Object.assign({}, Hub.pillModes);
                                                    m[row.modelData.key] = modelData;
                                                    Hub.pillModes = m;
                                                    Hub.saveSetting("pillModes", m);
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
