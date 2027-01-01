import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland

ShellRoot {
    id: root
    Component.onCompleted: Quickshell.inhibitReloadPopup()

    // Default opens App Launcher ("run")!
    IpcHandler {
        target: "velvet"
        function toggle(): void { Hub.toggleTab("run"); }
        function open(): void { Hub.openTab("run"); }
        function close(): void { Hub.close(); }
        function hoverPill(): void { Hub.togglePillHover(); }
        function tab(name: string): void { Hub.toggleTab(name); }
        function wipeClip(): void { Hub.wipeClip(); }
        function reloadTheme(): void { Theme.reload(); }
        function lock(): void { Hub.close(); sessionLock.locked = true; }
        function osdVolume(): void {
            Qt.callLater(() => Hub.showOsd(Hub.volIcon(), Hub.muted ? "Mute" : Math.round(Hub.volume * 100) + "%", Hub.muted ? 0 : Hub.volume));
        }
        function osdBrightness(): void {
            Hub.refreshBrightness();
            brightOsd.restart();
        }
    }
    Timer {
        id: brightOsd; interval: 70
        onTriggered: Hub.showOsd("display-brightness-symbolic", Math.round(Hub.brightness * 100) + "%", Hub.brightness)
    }

    // Outside-click dismiss scrim (invisible, so apps stay visible)
    PanelWindow {
        visible: Hub.open
        color: "transparent"
        anchors { top: true; bottom: true; left: true; right: true }
        WlrLayershell.namespace: "velvet-scrim"
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        exclusionMode: ExclusionMode.Ignore
        MouseArea { anchors.fill: parent; onClicked: Hub.close() }
    }

    // Fixed-size borderless Wayland surface (zero buffer realloc -> 60fps!)
    PanelWindow {
        id: win
        visible: win.pillVisible
        color: "transparent"
        anchors { top: true }
        margins { top: Hub.pillTop }
        exclusiveZone: (Hub.hasFullscreen && Hub.hideOnFullscreen) ? 0 : Theme.px(Hub.pillHeight)

        implicitWidth: Math.max(Theme.px(680), Math.ceil(pill.openWidth) + Theme.px(56))
        implicitHeight: Math.max(Theme.px(600), Math.ceil(openCol.implicitHeight) + Theme.px(60))

        WlrLayershell.namespace: "velvet"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: Hub.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    readonly property bool showToast: !Hub.open && Hub.toast !== null && Hub.toast.urgency === 2
    readonly property bool pillVisible: !(Hub.hasFullscreen && Hub.hideOnFullscreen) || Hub.open || Hub.osdActive || win.showToast || (!Hub.open && Hub.toast !== null)
    Item { id: emptyMask; width: 0; height: 0; visible: false }
    mask: Region {
        item: win.pillVisible ? pill : emptyMask
        regions: Region {
            item: toastCard
        }
    }

    // ---- Floating Velvet Notification Popup (matches pill & Inbox design!) ----
    RectangularShadow {
        id: toastShadow
        visible: toastCard.visible && toastCard.height > 2
        opacity: toastCard.opacity
        scale: toastCard.scale
        transformOrigin: Item.Top
        z: toastCard.z - 1
        anchors.fill: toastCard
        offset: Qt.vector2d(0, 6)
        radius: toastCard.radius
        blur: 28
        spread: 1
        color: Theme.waterShadow
        cached: false
    }

    Rectangle {
        id: toastCard
        anchors.top: pill.bottom
        anchors.topMargin: Theme.px(8)
        anchors.horizontalCenter: parent.horizontalCenter
        width: Theme.px(320)
        height: win.showToast ? (tCol.implicitHeight + Theme.px(20)) : 0
        radius: Theme.rOuter
        color: Theme.pillBg
        clip: true
        opacity: win.showToast ? 1.0 : 0.0
        scale: win.showToast ? 1.0 : 0.94
        transformOrigin: Item.Top
        visible: opacity > 0.01

        Behavior on height  { NumberAnimation { duration: win.showToast ? pill.openDur : pill.closeDur; easing.type: Hub.animCurveType; easing.bezierCurve: win.showToast ? Hub.animCurve : Hub.animCloseCurve; easing.overshoot: Hub.animOver } }
        Behavior on opacity { NumberAnimation { duration: Hub.animFast; easing.type: Easing.OutCubic } }
        Behavior on scale   { NumberAnimation { duration: win.showToast ? pill.openDur : pill.closeDur; easing.type: Hub.animCurveType; easing.bezierCurve: win.showToast ? Hub.animCurve : Hub.animCloseCurve; easing.overshoot: Hub.animOver } }
        Behavior on color   { ColorAnimation { duration: Hub.animFast; easing.type: Easing.OutCubic } }

        // Subtle glass depth inside toastCard (no border, no milky shade, no harsh bands)
        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            z: -10
            antialiasing: true
            gradient: Gradient {
                GradientStop { position: 0.0; color: Theme.waterTop }
                GradientStop { position: 0.5; color: "transparent" }
                GradientStop { position: 1.0; color: Theme.waterDepth }
            }
        }


        // Countdown progress bar (tracks 3.8s toastTimer cleanly)
        Rectangle {
            id: toastBar
            anchors.left: parent.left
            anchors.bottom: parent.bottom
            height: 2
            radius: 1
            color: Hub.toast?.urgency === 2 ? Theme.error : Theme.primary
            width: parent.width
            Connections {
                target: Hub
                function onToastChanged() {
                    toastAnim.stop();
                    if (Hub.toast !== null) {
                        toastBar.width = toastCard.width;
                        toastAnim.start();
                    }
                }
            }
            NumberAnimation {
                id: toastAnim
                target: toastBar
                property: "width"
                from: toastCard.width
                to: 0
                duration: 3800
            }
        }

        RowLayout {
            id: tCol
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.leftMargin: 12
            anchors.rightMargin: 12
            spacing: 10

            // Circular soft icon badge (matches NotifView Inbox!)
            Rectangle {
                Layout.preferredWidth: Theme.px(32)
                Layout.preferredHeight: Theme.px(32)
                radius: Theme.px(16)
                Layout.alignment: Qt.AlignTop
                color: Hub.toast?.urgency === 2
                    ? Qt.rgba(Theme.error.r, Theme.error.g, Theme.error.b, 0.16)
                    : Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.14)
                SysIcon {
                    anchors.centerIn: parent
                    name: "preferences-system-notifications-symbolic"
                    size: 14
                    color: Hub.toast?.urgency === 2 ? Theme.error : Theme.primary
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6
                    Text {
                        text: Hub.toast ? (Hub.toast.app || "System").toUpperCase() : ""
                        color: Hub.toast?.urgency === 2 ? Theme.error : Theme.primary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.sz(8)
                        font.weight: Font.Bold
                        font.letterSpacing: 0.4
                    }
                    Item { Layout.fillWidth: true }
                    Text {
                        text: Hub.toast ? Hub.toast.time : ""
                        color: Theme.fgMuted
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.sz(8)
                    }
                }

                Text {
                    Layout.fillWidth: true
                    text: Hub.toast ? Hub.toast.summary : ""
                    color: Theme.fg
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.sz(10)
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }

                Text {
                    visible: !!(Hub.toast && Hub.toast.body)
                    Layout.fillWidth: true
                    text: Hub.toast ? Hub.toast.body : ""
                    color: Theme.fgDim
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.sz(9)
                    wrapMode: Text.WordWrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                }
            }
        }

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: Qt.PointingHandCursor
            onClicked: m => {
                if (m.button === Qt.RightButton) { if (Hub.toast) Hub.dismissNotif(Hub.toast.id); }
                else { Hub.toast = null; Hub.openTab("notif"); }
            }
        }
    }

        // True GPU-smooth SDF Gaussian drop shadow behind pill (max alpha 0.16 < 0.17 ignore_alpha -> zero blur smudge, zero stepped rings!)
        RectangularShadow {
            id: pillShadow
            visible: win.pillVisible
            z: pill.z - 1
            anchors.fill: pill
            offset: Qt.vector2d(0, 5)
            radius: pill.radius
            blur: 28
            spread: 1
            color: Theme.waterShadow
            cached: false
        }

        Rectangle {
            id: pill
            visible: win.pillVisible
            anchors.top: parent.top
            anchors.horizontalCenter: parent.horizontalCenter

            // Minimal clean glass depth (crystal-clear center, zero border, zero stripes, zero white haze)
            Rectangle {
                id: waterGlassBg
                anchors.fill: parent
                radius: pill.radius
                z: -10
                antialiasing: true
                gradient: Gradient {
                    GradientStop { position: 0.0; color: Theme.waterTop }
                    GradientStop { position: 0.5; color: "transparent" }
                    GradientStop { position: 1.0; color: Theme.waterDepth }
                }
            }

            // Background thumbnail preloader inside active PanelWindow scene graph (0ms Wallpapers tab!)
            Item {
                width: 1; height: 1; opacity: 0.001; visible: true
                Repeater {
                    model: Hub.walls
                    delegate: Image {
                        required property var modelData
                        width: 1; height: 1
                        source: "file://" + modelData.path
                        sourceSize: Qt.size(340, 200)
                        asynchronous: true
                        cache: true
                    }
                }
            }

            readonly property int animDur: Hub.animDur
            readonly property int animEase: Hub.animEase
            readonly property real animOver: Hub.animOver

            // Single seamless glossy waterdrop / liquid jelly blob (conserves area while stretching!)
            readonly property real ps: Hub.pillHeight / 30.0
            readonly property bool alert: !Hub.open && Hub.osdActive
            readonly property bool notifInline: !Hub.open && !alert && Hub.toast !== null && Hub.toast.urgency !== 2
            readonly property real openWidth: {
                const delta = Hub.pillWidth - 440;
                let base = Hub.pillWidth;
                switch (Hub.tab) {
                    case "run":
                    case "emoji":    base = Math.max(340, 440 + delta); break;
                    case "power":    base = Math.max(300, 360 + delta); break;
                    case "ctrl":     base = Math.max(340, 430 + delta); break;
                    case "clip":     base = Math.max(340, 460 + delta); break;
                    case "win":      base = Math.max(340, 456 + delta); break;
                    case "cal":      base = Math.max(380, 520 + delta); break;
                    case "wall":     base = Math.max(400, 560 + delta); break;
                    case "keys":
                    case "settings": base = Math.max(420, 590 + delta); break;
                }
                return Math.max(Theme.px(base), dockBg.implicitWidth + Theme.px(28));
            }
            // Pill grows / shrinks to whatever is currently shown; a bare pill becomes a slim search bar
            readonly property real itemGap: Theme.px(Math.round(9 * ps))
            readonly property real restPadX: Theme.px(Math.round(22 * ps))
            readonly property real emptyBarW: Theme.px(Math.round(104 * ps))
            readonly property bool anyRestShown:
                (Hub.showWs && Hub.pillShow("ws", true) && Hub.wsUsed.length > 0) ||
                (Hub.showScratch && Hub.scratchCount > 0 && Hub.pillShow("scratch", true)) ||
                (Hub.showEq && Hub.pillShow("eq", !!(Hub.player && Hub.player.isPlaying))) ||
                (Hub.showNotifDot && Hub.pillShow("notif", Hub.notifs.length > 0 && !Hub.dnd)) ||
                (Hub.showTime && Hub.pillShow("clock", true)) ||
                (Hub.showTime && Hub.pillDateStr !== "" && Hub.pillShow("date", false)) ||
                Hub.pillShow("vol", Hub.volume > 0.001 && !Hub.muted) ||
                Hub.pillShow("media", !!(Hub.player && Hub.player.isPlaying && Hub.mediaTitle.length > 0)) ||
                Hub.pillShow("net", !!(Hub.wifiOn && (Hub.wifiSsid || "").length > 0)) ||
                Hub.pillShow("cpu", Hub.cpuLoad > 25) ||
                Hub.pillShow("mic", Hub.micMuted) ||
                Hub.pillShow("caffeine", Hub.caffeine) ||
                Hub.pillShow("dnd", Hub.dnd) ||
                Hub.pillShow("kbd", Hub.kbdLayout.length > 0) ||
                Hub.pillShow("bright", Hub.brightness < 0.995) ||
                Hub.pillShow("mem", Hub.memPct > 65) ||
                (Hub.showBat && Hub.hasBat && Hub.pillShow("bat", Hub.charging || Hub.batPct <= 20))
            // restRow already contributes 0.5*itemGap on each outer end via PillItem margins
            readonly property real restContentW: Math.max(Theme.px(Math.round(52 * ps)), restRow.implicitWidth + Math.max(Theme.px(10), restPadX - itemGap))
            readonly property real restW: alert
                ? Math.max(Theme.px(Math.round(48 * ps)), osdRow.implicitWidth + Theme.px(Math.round(26 * ps)))
                : (notifInline ? Theme.px(Math.round(310 * ps))
                   : (anyRestShown ? restContentW : emptyBarW))
            width: Hub.open ? openWidth : restW
            height: Hub.open ? (openCol.implicitHeight + Theme.px(12)) : Theme.px(Hub.pillHeight)
            radius: Math.min(width / 2, height / 2, Hub.open ? Theme.rOuter : height / 2)
            antialiasing: true
            color: Theme.pillBg
            clip: true



            // Unified open/close/morph timing: width, height & radius move in exact lockstep.
            // During steady-state hover reveals, morphActive is false so pill.width tracks
            // PillItem.reveal 1:1 with zero double-easing lag or end-of-close snap!
            readonly property int openDur: Hub.animOpen
            readonly property int closeDur: Hub.animClose
            readonly property int morphDur: Hub.open ? openDur : closeDur
            readonly property var morphCurve: Hub.open ? Hub.animCurve : Hub.animCloseCurve
            property bool morphActive: false
            property bool wasOpen: false

            Timer {
                id: morphTimer
                interval: Math.max(pill.openDur, pill.closeDur, Hub.animReveal) + 45
                onTriggered: pill.morphActive = false
            }
            Timer {
                id: wasOpenTimer
                interval: 20
                onTriggered: if (Hub.open) pill.wasOpen = true
            }
            function triggerMorph() {
                pill.morphActive = true;
                morphTimer.restart();
            }
            onAlertChanged: triggerMorph()
            onNotifInlineChanged: triggerMorph()
            onAnyRestShownChanged: triggerMorph()
            Connections {
                target: Hub
                function onOpenChanged() {
                    pill.triggerMorph();
                    if (Hub.open) wasOpenTimer.restart();
                    else { wasOpenTimer.stop(); pill.wasOpen = false; }
                }
                function onTabChanged() {
                    if (Hub.open) pill.triggerMorph();
                }
            }

            Behavior on width  {
                enabled: Hub.open || pill.morphActive || pill.alert || pill.notifInline || pill.height > Theme.px(Hub.pillHeight + 1)
                NumberAnimation { duration: pill.morphDur; easing.type: Hub.animCurveType; easing.bezierCurve: pill.morphCurve; easing.overshoot: Hub.animOver }
            }
            Behavior on height { NumberAnimation { duration: pill.morphDur; easing.type: Hub.animCurveType; easing.bezierCurve: pill.morphCurve; easing.overshoot: Hub.animOver } }
            Behavior on color  { ColorAnimation { duration: Hub.isInstant ? 1 : 180; easing.type: Easing.OutCubic } }

            // Hover sentinel: transparent, accepts no clicks, only tracks the pointer
            MouseArea {
                id: pillHover
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.NoButton
                z: 9999
                onContainsMouseChanged: Hub.pillHovered = containsMouse
            }

            Keys.onEscapePressed: e => { if (Hub.open) { Hub.close(); e.accepted = true; } }
            Keys.onTabPressed: e => { if (Hub.open) { Hub.cycleTab(1); e.accepted = true; } }
            Keys.onBacktabPressed: e => { if (Hub.open) { Hub.cycleTab(-1); e.accepted = true; } }
            Keys.onPressed: e => {
                if (Hub.open && (e.modifiers & Qt.AltModifier) && e.key >= Qt.Key_1 && e.key <= Qt.Key_9) {
                    const tabs = ["run", "ctrl", "win", "clip", "cal", "wall", "keys", "settings", "power"];
                    Hub.openTab(tabs[e.key - Qt.Key_1]);
                    e.accepted = true;
                }
            }

            // ---- RESTING 32PX SCULPTED PILL ----
            Item {
                id: restLayer
                anchors.fill: parent
                readonly property real closeProgress: Hub.open ? 0 : Math.max(0, Math.min(1, 1 - (pill.height - Theme.px(Hub.pillHeight)) / Math.max(1, Theme.px(44))))
                visible: opacity > 0.01
                // resting content glides back in lockstep as the capsule lands (zero blank pause!)
                opacity: Hub.open ? 0 : closeProgress
                scale: Hub.open ? 0.94 : (0.94 + 0.06 * closeProgress)
                transformOrigin: Item.Center

                RowLayout {
                    id: restRow
                    anchors.centerIn: parent
                    height: Theme.px(Hub.pillHeight)
                    spacing: 0
                    visible: opacity > 0.01
                    opacity: (!pill.alert && !pill.notifInline) ? 1 : 0
                    scale: (!pill.alert && !pill.notifInline) ? 1.0 : 0.95
                    transformOrigin: Item.Center
                    Behavior on opacity { NumberAnimation { duration: Hub.animFast; easing.type: Easing.OutCubic } }
                    Behavior on scale   { NumberAnimation { duration: Hub.animFast; easing.type: Easing.OutCubic } }

                    // Workspaces container — only workspaces that actually hold windows
                    PillItem {
                        gap: pill.itemGap
                        shown: Hub.showWs && Hub.pillShow("ws", true) && Hub.wsUsed.length > 0
                        Item {
                        readonly property int wsH: {
                            const raw = Math.max(Theme.px(18), Theme.px(Hub.pillHeight) - Theme.px(Math.round(8 * pill.ps)));
                            return raw % 2 === 0 ? raw : raw - 1;
                        }
                        Layout.alignment: Qt.AlignVCenter
                        implicitWidth: wsRow.implicitWidth + 2
                        implicitHeight: wsH

                        Row {
                            id: wsRow
                            anchors.centerIn: parent
                            spacing: Math.max(2, Theme.px(Math.round(3 * pill.ps)))
                            Repeater {
                                model: Hub.wsUsed
                                delegate: Rectangle {
                                    required property int modelData
                                    readonly property bool active: Hyprland.focusedWorkspace?.id === modelData
                                    readonly property int dots: Hub.wsCount(modelData)
                                    readonly property string style: Hub.wsStyle
                                    readonly property var icons: style === "icons" ? Hub.wsIcons(modelData) : []
                                    readonly property bool hasMore: style === "icons" ? Hub.wsHasMore(modelData) : false
                                    readonly property bool occ: dots > 0 || (function() {
                                        const ls = Hyprland.workspaces.values;
                                        for (let i = 0; i < ls.length; i++) if (ls[i].id === modelData) return true;
                                        return false;
                                    })()
                                    height: {
                                        const raw = Math.max(Theme.px(18), Theme.px(Hub.pillHeight) - Theme.px(Math.round(8 * pill.ps)));
                                        return raw % 2 === 0 ? raw : raw - 1;
                                    }
                                    width: style === "icons"
                                        ? Math.max(height, wsIconRow.implicitWidth + Theme.px(Math.round((icons.length > 0 ? 12 : 8) * pill.ps)))
                                        : height
                                    radius: height / 2
                                    antialiasing: true
                                    color: active ? Theme.primary : (((style === "icons" && icons.length > 0) || wsM.containsMouse) ? Theme.hoverBg : "transparent")
                                    Behavior on width { NumberAnimation { duration: Hub.animDur; easing.type: Hub.animCurveType; easing.bezierCurve: Hub.animCurve; easing.overshoot: Hub.animOver } }
                                    Behavior on color { ColorAnimation { duration: Hub.isInstant ? 1 : 150; easing.type: Easing.OutCubic } }

                                // Dots / Clean mode
                                Column {
                                    visible: style !== "icons"
                                    anchors.centerIn: parent
                                    spacing: 1
                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: modelData
                                        color: active ? Theme.primaryText : (occ ? Theme.fg : Theme.fgMuted)
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Math.round(Theme.sz(9) * pill.ps)
                                        font.weight: (active || dots > 0) ? Font.Bold : Font.Normal
                                    }
                                    Row {
                                        visible: style === "dots" && dots > 0
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        spacing: Math.max(1.5, 2 * pill.ps)
                                        Repeater {
                                            model: dots
                                            delegate: Rectangle {
                                                width: Math.max(2, 2.5 * pill.ps); height: width; radius: width / 2
                                                color: active ? Theme.primaryText : Theme.primary
                                                opacity: active ? 0.78 : 0.90
                                            }
                                        }
                                    }
                                }

                                // App Icons mode
                                Row {
                                    id: wsIconRow
                                    visible: style === "icons"
                                    anchors.centerIn: parent
                                    spacing: Math.round(3 * pill.ps)
                                    Text {
                                        text: modelData
                                        color: active ? Theme.primaryText : (occ ? Theme.fg : Theme.fgMuted)
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Math.round(Theme.sz(9) * pill.ps)
                                        font.weight: (active || icons.length > 0) ? Font.Bold : Font.Normal
                                        anchors.verticalCenter: parent.verticalCenter
                                    }
                                    Repeater {
                                        model: icons
                                        delegate: SysIcon {
                                            required property string modelData
                                            readonly property string ico: Hub.windowIcon(modelData)
                                            visible: ico !== ""
                                            name: ico
                                            size: Math.round(11 * pill.ps)
                                            symbolic: false
                                            anchors.verticalCenter: parent.verticalCenter
                                        }
                                    }
                                    Rectangle {
                                        visible: hasMore
                                        width: Math.max(2.5, 3 * pill.ps); height: width; radius: width / 2
                                        color: active ? Theme.primaryText : Theme.fgMuted
                                        anchors.verticalCenter: parent.verticalCenter
                                    }
                                }

                                MouseArea {
                                    id: wsM
                                    anchors.fill: parent; anchors.margins: -2; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: Hub.run("hyprctl dispatch 'hl.dsp.focus({ workspace = " + modelData + " })'")
                                }
                            }
                        }
                    }
                    }
                    }

                    // Scratchpad badge (visible only when special:magic has windows)
                    PillItem {
                        gap: pill.itemGap
                        shown: Hub.showScratch && Hub.scratchCount > 0 && Hub.pillShow("scratch", true)
                        Rectangle {
                        Layout.alignment: Qt.AlignVCenter
                        implicitWidth: scRow.implicitWidth + Theme.px(8)
                        height: Theme.px(Math.round(16 * pill.ps))
                        radius: height / 2
                        color: Qt.rgba(Theme.secondary.r, Theme.secondary.g, Theme.secondary.b, 0.18)
                        Row {
                            id: scRow; anchors.centerIn: parent; spacing: Theme.px(3)
                            Rectangle { width: Theme.px(4); height: width; radius: width / 2; color: Theme.secondary; anchors.verticalCenter: parent.verticalCenter }
                            Text { text: Hub.scratchCount; color: Theme.secondary; font.family: Theme.fontFamily; font.pixelSize: Math.round(Theme.sz(8) * pill.ps); font.weight: Font.Bold; anchors.verticalCenter: parent.verticalCenter }
                        }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Hub.run("hyprctl dispatch 'hl.dsp.workspace.toggle_special(\"magic\")'") }
                    }
                    }

                    // Live Audio Visualizer (4-bar micro-EQ, 0% CPU when paused/stopped!)
                    PillItem {
                        id: eqPill
                        gap: pill.itemGap
                        shown: Hub.showEq && Hub.pillShow("eq", !!(Hub.player && Hub.player.isPlaying))
                        Item {
                        Layout.alignment: Qt.AlignVCenter
                        implicitWidth: eqRow.implicitWidth
                        implicitHeight: Theme.px(Math.round(12 * pill.ps))
                        Row {
                            id: eqRow
                            anchors.centerIn: parent
                            spacing: Math.max(1.5, Theme.px(2))
                            Repeater {
                                model: [0, 1, 2, 3]
                                delegate: Rectangle {
                                    required property int index
                                    width: Math.max(2, Theme.px(2))
                                    height: Theme.px(Math.round(4 * pill.ps))
                                    radius: width / 2
                                    color: Theme.primary
                                    anchors.verticalCenter: parent.verticalCenter
                                    SequentialAnimation on height {
                                        running: eqPill.shown && !Hub.open && !pill.alert && !pill.notifInline
                                        loops: Animation.Infinite
                                        PauseAnimation { duration: index * 95 }
                                        NumberAnimation { to: Theme.px(Math.round(11 * pill.ps)); duration: 240 + index * 40; easing.type: Easing.InOutSine }
                                        NumberAnimation { to: Theme.px(Math.round(4 * pill.ps)); duration: 240 + index * 40; easing.type: Easing.InOutSine }
                                    }
                                }
                            }
                        }
                        MouseArea { anchors.fill: parent; anchors.margins: -3; cursorShape: Qt.PointingHandCursor; onClicked: Hub.openTab("ctrl") }
                    }
                    }

                    PillItem {
                        gap: pill.itemGap
                        shown: Hub.showNotifDot && Hub.pillShow("notif", Hub.notifs.length > 0 && !Hub.dnd)
                        Rectangle { visible: Hub.showNotifDot && Hub.pillShow("notif", Hub.notifs.length > 0 && !Hub.dnd); width: Math.max(2.5, Theme.px(3) * pill.ps); height: width; radius: width / 2; color: Hub.notifs.length > 0 && !Hub.dnd ? Theme.tertiary : Theme.fgMuted; Layout.alignment: Qt.AlignVCenter }
                    }
                    PillItem {
                        gap: pill.itemGap
                        shown: (Hub.showTime && Hub.pillShow("clock", true)) || (Hub.showTime && Hub.pillDateStr !== "" && Hub.pillShow("date", false))
                        RowLayout {
                            spacing: 0
                            PillItem {
                                leftGap: 0
                                rightGap: Theme.px(Math.round(4 * pill.ps))
                                shown: Hub.showTime && Hub.pillDateStr !== "" && Hub.pillShow("date", false)
                                Text {
                                    text: Hub.pillDateStr
                                    color: Theme.fgDim
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Math.round(Theme.sz(11) * pill.ps)
                                    font.weight: Font.Medium
                                }
                            }
                            PillItem {
                                gap: 0
                                shown: Hub.showTime && Hub.pillShow("clock", true)
                                Text {
                                    id: clockText
                                    text: Hub.timeStr
                                    color: Theme.fg
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Math.round(Theme.sz(11) * pill.ps)
                                    font.weight: Font.DemiBold
                                }
                            }
                        }
                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -3
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Hub.openTab("cal")
                        }
                    }

                    // Volume indicator (mode-driven: off / auto / hover / always)
                    PillItem {
                        gap: pill.itemGap
                        shown: Hub.pillShow("vol", Hub.volume > 0.001 && !Hub.muted)
                        Row {
                        Layout.alignment: Qt.AlignVCenter
                        spacing: Theme.px(Math.round(3 * pill.ps))
                        SysIcon {
                            name: Hub.volIcon()
                            size: Math.round(11 * pill.ps)
                            color: Hub.muted ? Theme.fgMuted : Theme.fg
                            anchors.verticalCenter: parent.verticalCenter
                        }
                        Text {
                            text: Math.round(Hub.volume * 100) + "%"
                            color: Theme.fg
                            font.family: Theme.fontFamily
                            font.pixelSize: Math.round(Theme.sz(9) * pill.ps)
                            font.weight: Font.DemiBold
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }
                    }

                    // Now playing (mode-driven) with compact inline controls
                    PillItem {
                        gap: pill.itemGap
                        shown: Hub.pillShow("media", Hub.player && Hub.player.isPlaying && Hub.mediaTitle.length > 0)
                        Row {
                            spacing: Theme.px(Math.round(4 * pill.ps))
                            SysIcon {
                                name: "media-skip-backward-symbolic"
                                size: Math.round(9 * pill.ps)
                                color: prevM.containsMouse ? Theme.primary : Theme.fgDim
                                anchors.verticalCenter: parent.verticalCenter
                                MouseArea { id: prevM; anchors.fill: parent; anchors.margins: -3; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Hub.run("playerctl previous") }
                            }
                            SysIcon {
                                name: (Hub.player && Hub.player.isPlaying) ? "media-playback-pause-symbolic" : "media-playback-start-symbolic"
                                size: Math.round(9 * pill.ps)
                                color: Theme.primary
                                anchors.verticalCenter: parent.verticalCenter
                                MouseArea { anchors.fill: parent; anchors.margins: -3; cursorShape: Qt.PointingHandCursor; onClicked: Hub.run("playerctl play-pause") }
                            }
                            Text {
                                text: Hub.mediaTitle
                                color: Theme.fg
                                font.family: Theme.fontFamily
                                font.pixelSize: Math.round(Theme.sz(9) * pill.ps)
                                font.weight: Font.Medium
                                elide: Text.ElideRight
                                width: Math.min(implicitWidth, Theme.px(Math.round(136 * pill.ps)))
                                anchors.verticalCenter: parent.verticalCenter
                                MouseArea { anchors.fill: parent; anchors.margins: -3; cursorShape: Qt.PointingHandCursor; onClicked: Hub.openTab("ctrl") }
                            }
                            SysIcon {
                                name: "media-skip-forward-symbolic"
                                size: Math.round(9 * pill.ps)
                                color: nextM.containsMouse ? Theme.primary : Theme.fgDim
                                anchors.verticalCenter: parent.verticalCenter
                                MouseArea { id: nextM; anchors.fill: parent; anchors.margins: -3; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Hub.run("playerctl next") }
                            }
                        }
                    }

                    // Network status
                    PillItem {
                        gap: pill.itemGap
                        shown: Hub.pillShow("net", Hub.wifiOn && (Hub.wifiSsid || "").length > 0)
                        Row {
                            spacing: Theme.px(Math.round(3 * pill.ps))
                            SysIcon {
                                name: Hub.wifiIcon()
                                size: Math.round(11 * pill.ps)
                                color: Theme.fg
                                anchors.verticalCenter: parent.verticalCenter
                            }
                            Text {
                                text: Hub.wifiSsid
                                color: Theme.fg
                                font.family: Theme.fontFamily
                                font.pixelSize: Math.round(Theme.sz(9) * pill.ps)
                                font.weight: Font.Medium
                                elide: Text.ElideRight
                                width: Math.min(implicitWidth, Theme.px(Math.round(96 * pill.ps)))
                                anchors.verticalCenter: parent.verticalCenter
                            }
                        }
                        MouseArea { anchors.fill: parent; anchors.margins: -3; cursorShape: Qt.PointingHandCursor; onClicked: Hub.openTab("ctrl") }
                    }

                    // CPU load
                    PillItem {
                        gap: pill.itemGap
                        shown: Hub.pillShow("cpu", Hub.cpuLoad > 25)
                        Row {
                            spacing: Theme.px(Math.round(3 * pill.ps))
                            SysIcon {
                                name: "power-profile-performance-symbolic"
                                size: Math.round(10 * pill.ps)
                                color: Hub.cpuLoad > 80 ? Theme.error : Theme.fg
                                anchors.verticalCenter: parent.verticalCenter
                            }
                            Text {
                                text: Hub.cpuLoad + "%"
                                color: Hub.cpuLoad > 80 ? Theme.error : Theme.fg
                                font.family: Theme.fontFamily
                                font.pixelSize: Math.round(Theme.sz(9) * pill.ps)
                                font.weight: Font.DemiBold
                                anchors.verticalCenter: parent.verticalCenter
                            }
                        }
                        MouseArea { anchors.fill: parent; anchors.margins: -3; cursorShape: Qt.PointingHandCursor; onClicked: Hub.openTab("cal") }
                    }

                    // Mic muted badge
                    PillItem {
                        gap: pill.itemGap
                        shown: Hub.pillShow("mic", Hub.micMuted)
                        Row {
                            spacing: Theme.px(Math.round(3 * pill.ps))
                            SysIcon {
                                name: "microphone-sensitivity-muted-symbolic"
                                size: Math.round(11 * pill.ps)
                                color: Theme.error
                                anchors.verticalCenter: parent.verticalCenter
                            }
                            Text {
                                text: "Muted"
                                color: Theme.error
                                font.family: Theme.fontFamily
                                font.pixelSize: Math.round(Theme.sz(9) * pill.ps)
                                font.weight: Font.DemiBold
                                anchors.verticalCenter: parent.verticalCenter
                            }
                        }
                        MouseArea { anchors.fill: parent; anchors.margins: -3; cursorShape: Qt.PointingHandCursor; onClicked: Hub.toggleMic() }
                    }

                    // Caffeine (awake) badge
                    PillItem {
                        gap: pill.itemGap
                        shown: Hub.pillShow("caffeine", Hub.caffeine)
                        SysIcon {
                            name: "weather-clear-symbolic"
                            size: Math.round(12 * pill.ps)
                            color: Theme.primary
                            MouseArea { anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor; onClicked: Hub.toggleCaffeine() }
                        }
                    }

                    // Do Not Disturb badge
                    PillItem {
                        gap: pill.itemGap
                        shown: Hub.pillShow("dnd", Hub.dnd)
                        SysIcon {
                            name: "notifications-disabled-symbolic"
                            size: Math.round(11 * pill.ps)
                            color: Theme.fgDim
                            MouseArea { anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor; onClicked: { Hub.dnd = false; } }
                        }
                    }

                    // Keyboard layout
                    PillItem {
                        gap: pill.itemGap
                        shown: Hub.pillShow("kbd", Hub.kbdLayout.length > 0)
                        Text {
                            text: Hub.kbdLayout.length > 8 ? Hub.kbdLayout.slice(0, 2).toUpperCase() : Hub.kbdLayout
                            color: Theme.fgDim
                            font.family: Theme.fontFamily
                            font.pixelSize: Math.round(Theme.sz(9) * pill.ps)
                            font.weight: Font.DemiBold
                        }
                    }

                    // Brightness
                    PillItem {
                        gap: pill.itemGap
                        shown: Hub.pillShow("bright", Hub.brightness < 0.995)
                        Row {
                            spacing: Theme.px(Math.round(3 * pill.ps))
                            SysIcon {
                                name: "display-brightness-symbolic"
                                size: Math.round(11 * pill.ps)
                                color: Theme.fg
                                anchors.verticalCenter: parent.verticalCenter
                            }
                            Text {
                                text: Math.round(Hub.brightness * 100) + "%"
                                color: Theme.fg
                                font.family: Theme.fontFamily
                                font.pixelSize: Math.round(Theme.sz(9) * pill.ps)
                                font.weight: Font.DemiBold
                                anchors.verticalCenter: parent.verticalCenter
                            }
                        }
                        MouseArea { anchors.fill: parent; anchors.margins: -3; cursorShape: Qt.PointingHandCursor; onClicked: Hub.openTab("ctrl") }
                    }

                    // Memory load
                    PillItem {
                        gap: pill.itemGap
                        shown: Hub.pillShow("mem", Hub.memPct > 65)
                        Text {
                            text: "RAM " + Hub.memPct + "%"
                            color: Hub.memPct > 85 ? Theme.error : Theme.fg
                            font.family: Theme.fontFamily
                            font.pixelSize: Math.round(Theme.sz(9) * pill.ps)
                            font.weight: Font.DemiBold
                        }
                    }

                    // Battery indicator: static 4-cell meter, pure text, or circular ring (zero animation!)
                    PillItem {
                        gap: pill.itemGap
                        shown: Hub.showBat && Hub.hasBat && Hub.pillShow("bat", Hub.charging || Hub.batPct <= 20)
                        Row {
                        id: batCap
                        Layout.alignment: Qt.AlignVCenter
                        spacing: Theme.px(Math.round(4 * pill.ps))

                        readonly property bool isLow: Hub.batPct <= 15 && !Hub.charging
                        readonly property color stateCol: Hub.charging
                            ? "#74e291"
                            : (isLow ? "#f26d78" : (Hub.profile === "power-saver" ? "#f2c96d" : (Hub.profile === "performance" ? "#f26d78" : Theme.primary)))
                        readonly property int litCells: Math.max(1, Math.ceil(Hub.batPct / 25))

                        // Crisp vector lightning bolt when plugged in
                        Canvas {
                            visible: Hub.charging
                            width: Theme.px(Math.round(7 * pill.ps)); height: Theme.px(Math.round(10 * pill.ps))
                            anchors.verticalCenter: parent.verticalCenter
                            property color c: "#74e291"
                            onCChanged: requestPaint()
                            onWidthChanged: requestPaint()
                            onPaint: {
                                const ctx = getContext("2d"); ctx.reset();
                                ctx.scale(width / 7, height / 10);
                                ctx.fillStyle = c;
                                ctx.beginPath();
                                ctx.moveTo(4.6, 0.4);
                                ctx.lineTo(1.0, 5.4);
                                ctx.lineTo(3.6, 5.4);
                                ctx.lineTo(2.4, 9.6);
                                ctx.lineTo(6.3, 4.4);
                                ctx.lineTo(3.7, 4.4);
                                ctx.closePath();
                                ctx.fill();
                            }
                        }

                        // Style 1: 4 crisp segmented micro-cells
                        Row {
                            visible: Hub.batStyle === "cells"
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: Math.max(1.5, 1.5 * Theme.uiScale * pill.ps)
                            Repeater {
                                model: 4
                                delegate: Rectangle {
                                    required property int index
                                    readonly property bool lit: (index + 1) <= batCap.litCells
                                    width: Math.max(2.5, 3 * Theme.uiScale * pill.ps)
                                    height: Theme.px(Math.round(8 * pill.ps))
                                    radius: width / 2
                                    color: lit ? batCap.stateCol : Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.14)
                                }
                            }
                        }

                        // Style 2: Minimal static circular arc ring
                        Canvas {
                            visible: Hub.batStyle === "ring"
                            width: Theme.px(Math.round(12 * pill.ps)); height: width
                            anchors.verticalCenter: parent.verticalCenter
                            property real pct: Hub.batPct / 100
                            property color col: batCap.stateCol
                            property color bgc: Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.16)
                            onPctChanged: requestPaint()
                            onColChanged: requestPaint()
                            onBgcChanged: requestPaint()
                            onWidthChanged: requestPaint()
                            onPaint: {
                                const ctx = getContext("2d"); ctx.reset();
                                const cx = width * 0.5, cy = height * 0.5, r = width * 0.36;
                                ctx.lineWidth = Math.max(1.5, 1.8 * pill.ps);
                                ctx.lineCap = "round";
                                ctx.beginPath();
                                ctx.arc(cx, cy, r, 0, Math.PI * 2);
                                ctx.strokeStyle = bgc;
                                ctx.stroke();
                                ctx.beginPath();
                                ctx.arc(cx, cy, r, -Math.PI / 2, -Math.PI / 2 + Math.PI * 2 * Math.max(0.03, pct));
                                ctx.strokeStyle = col;
                                ctx.stroke();
                            }
                        }

                        Text {
                            text: Hub.batLabel
                            color: Hub.charging || batCap.isLow || Hub.profile !== "balanced" ? batCap.stateCol : Theme.fg
                            font.family: Theme.fontFamily
                            font.pixelSize: Math.round(Theme.sz(9) * pill.ps)
                            font.weight: Font.DemiBold
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }
                    }
                }

                // Nothing selected → the pill becomes a slim search bar
                Row {
                    id: emptyBar
                    anchors.centerIn: parent
                    spacing: Theme.px(Math.round(6 * pill.ps))
                    visible: opacity > 0.01
                    opacity: (!pill.alert && !pill.notifInline && !Hub.open && !pill.anyRestShown) ? 1 : 0
                    scale: opacity > 0.5 ? 1.0 : 0.94
                    transformOrigin: Item.Center
                    Behavior on opacity { NumberAnimation { duration: Hub.animFast; easing.type: Easing.OutCubic } }
                    Behavior on scale   { NumberAnimation { duration: Hub.animFast; easing.type: Easing.OutCubic } }
                    SysIcon {
                        name: "system-search-symbolic"
                        size: Math.round(11 * pill.ps)
                        color: Theme.fgMuted
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    Text {
                        text: "Search…"
                        color: Theme.fgMuted
                        font.family: Theme.fontFamily
                        font.pixelSize: Math.round(Theme.sz(10) * pill.ps)
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }
                MouseArea {
                    anchors.fill: emptyBar
                    anchors.margins: -4
                    enabled: emptyBar.visible
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Hub.openTab("run")
                }

                // Inline OSD — a tiny pill that hugs its icon + label, centred as one unit
                RowLayout {
                    id: osdRow
                    anchors.centerIn: parent
                    spacing: Theme.px(Math.round(6 * pill.ps))

                    // Content is tied to the capsule's real width: while the pill morphs open/closed
                    // (or between two messages) the icon + label fade & scale with it — never clipped.
                    readonly property real targetW: Math.max(1, osdRow.implicitWidth + Theme.px(Math.round(26 * pill.ps)))
                    readonly property real fit: Math.max(0, Math.min(1, pill.width / targetW))
                    visible: opacity > 0.005
                    opacity: Hub.osdActive ? fit : 0
                    scale: Hub.osdActive ? (0.92 + 0.08 * fit) : 0.9
                    transformOrigin: Item.Center
                    Behavior on opacity { NumberAnimation { duration: Hub.animClose; easing.type: Hub.animCurveType; easing.bezierCurve: Hub.animCloseCurve } }

                    // Content swap: icon + label breathe out and back in whenever the alert text changes,
                    // so the pill's width morph and the new message always move together.
                    property bool swapPulse: true
                    Connections {
                        target: Hub
                        function onOsdLabelChanged() { osdRow.swapPulse = false; osdSwapTimer.restart(); }
                    }
                    Timer { id: osdSwapTimer; interval: 18; onTriggered: osdRow.swapPulse = true }

                    SysIcon {
                        name: Hub.osdIcon; size: Math.round(12 * pill.ps); color: Theme.primary
                        Layout.alignment: Qt.AlignVCenter
                        opacity: osdRow.swapPulse ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: Hub.isInstant ? 1 : 110; easing.type: Easing.OutCubic } }
                    }
                    Rectangle {
                        visible: Hub.osdVal >= 0
                        Layout.alignment: Qt.AlignVCenter
                        Layout.preferredWidth: Theme.px(Math.round(54 * pill.ps))
                        Layout.preferredHeight: Math.max(3, Theme.px(Math.round(3 * pill.ps)))
                        radius: height / 2
                        color: Theme.hoverBg
                        Rectangle {
                            width: parent.width * Math.max(0, Math.min(1, Hub.osdVal)); height: parent.height; radius: height / 2; color: Theme.primary
                            Behavior on width { NumberAnimation { duration: Hub.isInstant ? 1 : 85; easing.type: Easing.OutCubic } }
                        }
                    }
                    Text {
                        Layout.alignment: Qt.AlignVCenter
                        Layout.maximumWidth: Theme.px(Math.round(210 * pill.ps))
                        opacity: osdRow.swapPulse ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: Hub.isInstant ? 1 : 110; easing.type: Easing.OutCubic } }
                        text: Hub.osdLabel
                        color: Theme.fg
                        font.family: Theme.fontFamily
                        font.pixelSize: Math.round(Theme.sz(9) * pill.ps)
                        font.weight: Font.Medium
                        elide: Text.ElideRight
                        maximumLineCount: 1
                    }
                }

                // Inline Smooth Morph Notification Ticker (normal/low urgency)
                Item {
                    anchors.centerIn: parent
                    width: pill.restW - Theme.px(20)
                    height: parent.height
                    visible: opacity > 0.01
                    opacity: pill.notifInline ? 1 : 0
                    scale: pill.notifInline ? 1.0 : 0.95
                    transformOrigin: Item.Center
                    Behavior on opacity { NumberAnimation { duration: Hub.animFast; easing.type: Easing.OutCubic } }
                    Behavior on scale   { NumberAnimation { duration: Hub.animFast; easing.type: Easing.OutCubic } }
                    RowLayout {
                        anchors.fill: parent
                        spacing: Theme.px(7)
                        Rectangle {
                            width: Theme.px(6); height: width; radius: width / 2
                            color: Theme.primary
                        }
                        Text {
                            text: Hub.toast ? (Hub.toast.app || "System") : ""
                            color: Theme.primary
                            font.family: Theme.fontFamily
                            font.pixelSize: Math.round(Theme.sz(9) * pill.ps)
                            font.weight: Font.Bold
                        }
                        Text {
                            Layout.fillWidth: true
                            text: Hub.toast ? (Hub.toast.summary || Hub.toast.body || "") : ""
                            color: Theme.fg
                            font.family: Theme.fontFamily
                            font.pixelSize: Math.round(Theme.sz(9) * pill.ps)
                            elide: Text.ElideRight
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        cursorShape: Qt.PointingHandCursor
                        onClicked: m => {
                            if (m.button === Qt.RightButton) { if (Hub.toast) Hub.dismissNotif(Hub.toast.id); }
                            else { Hub.toast = null; Hub.openTab("notif"); }
                        }
                    }
                }

                // Bottom micro track progress hairline when playing
                Rectangle {
                    visible: Hub.showEq && Hub.pillShow("eq", !!(Hub.player && Hub.player.isPlaying)) && !!(Hub.player && Hub.player.isPlaying && Hub.player.length > 0 && !pill.alert && !pill.notifInline)
                    anchors.left: parent.left; anchors.bottom: parent.bottom
                    anchors.leftMargin: Theme.px(14)
                    height: 1.5; radius: 0.75
                    color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.75)
                    width: Math.max(0, (parent.width - Theme.px(28)) * Math.min(1, (Hub.player?.position ?? 0) / Math.max(1, Hub.player?.length ?? 1)))
                }

                // Clicks no longer open the pill; middle click = play/pause, scroll = volume
                MouseArea {
                    anchors.fill: parent; z: -1
                    acceptedButtons: Qt.MiddleButton
                    cursorShape: Qt.ArrowCursor
                    onClicked: mouse => {
                        if (mouse.button === Qt.MiddleButton) Hub.player?.togglePlaying();
                    }
                    onWheel: wheel => {
                        const d = wheel.angleDelta.y > 0 ? 0.05 : -0.05;
                        Hub.setVolume(Hub.volume + d);
                        Hub.showOsd(Hub.volIcon(), Hub.muted ? "Mute" : Math.round(Hub.volume * 100) + "%", Hub.muted ? 0 : Hub.volume);
                    }
                }
            }

            // ---- EXPANDED SLIM VELVET CAPSULE ----
            // Laid out at the exact final openWidth so opening/closing NEVER triggers per-frame
            // relayout, text re-eliding, or ListView thrashing — the rounded capsule smoothly reveals it!
            ColumnLayout {
                id: openCol
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.top: parent.top
                anchors.topMargin: Theme.px(8)
                width: pill.openWidth - Theme.px(20)
                spacing: Theme.px(6)
                visible: Hub.open || pill.height > Theme.px(Hub.pillHeight + 1)
                opacity: Hub.open ? 1 : 0
                scale: Hub.open ? 1.0 : 0.965
                transformOrigin: Item.Top
                transform: Translate {
                    y: Hub.open ? 0 : Theme.px(-6)
                    Behavior on y { NumberAnimation { duration: pill.morphDur; easing.type: Hub.animCurveType; easing.bezierCurve: pill.morphCurve; easing.overshoot: Hub.animOver } }
                }
                Behavior on opacity { NumberAnimation { duration: Hub.isInstant ? 1 : (Hub.open ? Hub.animFast : Math.max(1, Math.round(Hub.animClose * 0.55))); easing.type: Hub.open ? Easing.OutCubic : Easing.InCubic } }
                Behavior on scale   { NumberAnimation { duration: pill.morphDur; easing.type: Hub.animCurveType; easing.bezierCurve: pill.morphCurve; easing.overshoot: Hub.animOver } }

                // Active View Loader (single-pass pill.height animation — zero double-Behavior stutter!)
                Item {
                    Layout.fillWidth: true
                    implicitHeight: Hub.tab === "wall" ? wallLoader.implicitHeight : (Hub.tab === "run" ? runLoader.implicitHeight : loader.implicitHeight)

                    Timer {
                        id: focusTimer
                        interval: 35
                        onTriggered: {
                            if (!Hub.open) return;
                            if (Hub.tab === "wall" && wallLoader.item) wallLoader.item.forceActiveFocus();
                            else if (Hub.tab === "run" && runLoader.item) runLoader.item.forceActiveFocus();
                            else if (loader.item) loader.item.forceActiveFocus();
                        }
                    }
                    Timer {
                        id: unloadTimer
                        interval: 4000
                        // keep the last view loaded: reopening is instant and the height animation never restarts
                        onTriggered: { /* no unload */ }
                    }
                    Connections {
                        target: Hub
                        function onOpenChanged() {
                            if (Hub.open) { unloadTimer.stop(); loader.unloaded = false; focusTimer.restart(); }
                            else unloadTimer.restart();
                        }
                    }

                    // Pre-warmed RunView Loader (0ms launcher open no matter which tab was used last!)
                    Loader {
                        id: runLoader
                        width: parent.width
                        source: "RunView.qml"
                        active: true
                        asynchronous: false
                        visible: Hub.tab === "run"
                        onVisibleChanged: if (visible && Hub.open && item) {
                            runAnim.restart();
                            Qt.callLater(() => item.forceActiveFocus());
                            focusTimer.restart();
                        }
                        ParallelAnimation {
                            id: runAnim
                            NumberAnimation { target: runLoader; property: "opacity"; from: Hub.isInstant ? 1.0 : 0.0; to: 1.0; duration: Hub.animFast; easing.type: Easing.OutCubic }
                            NumberAnimation { target: runLoader; property: "scale"; from: Hub.isInstant ? 1.0 : 0.98; to: 1.0; duration: Hub.animDur; easing.type: Hub.animCurveType; easing.bezierCurve: Hub.animCurve; easing.overshoot: Hub.animOver }
                            NumberAnimation { target: runLoader; property: "y"; from: Hub.isInstant ? 0 : 4; to: 0; duration: Hub.animDur; easing.type: Hub.animCurveType; easing.bezierCurve: Hub.animCurve; easing.overshoot: Hub.animOver }
                            NumberAnimation { target: runLoader; property: "x"; from: (Hub.isInstant || !pill.wasOpen) ? 0 : Hub.tabDir * 10; to: 0; duration: Hub.animDur; easing.type: Hub.animCurveType; easing.bezierCurve: Hub.animCurve }
                        }
                    }

                    // Lazy-loaded WallView Loader (frees thumbnail textures when closed; velvet-walls is ~40ms!)
                    Loader {
                        id: wallLoader
                        width: parent.width
                        source: "WallView.qml"
                        active: Hub.open && Hub.tab === "wall"
                        asynchronous: false
                        visible: Hub.tab === "wall"
                        onLoaded: {
                            wallAnim.restart();
                            Qt.callLater(() => { if (item) item.forceActiveFocus(); });
                            focusTimer.restart();
                        }
                        onVisibleChanged: if (visible && Hub.open && item) {
                            wallAnim.restart();
                            Qt.callLater(() => item.forceActiveFocus());
                            focusTimer.restart();
                        }
                        ParallelAnimation {
                            id: wallAnim
                            NumberAnimation { target: wallLoader; property: "opacity"; from: Hub.isInstant ? 1.0 : 0.0; to: 1.0; duration: Hub.animFast; easing.type: Easing.OutCubic }
                            NumberAnimation { target: wallLoader; property: "scale"; from: Hub.isInstant ? 1.0 : 0.98; to: 1.0; duration: Hub.animDur; easing.type: Hub.animCurveType; easing.bezierCurve: Hub.animCurve; easing.overshoot: Hub.animOver }
                            NumberAnimation { target: wallLoader; property: "y"; from: Hub.isInstant ? 0 : 4; to: 0; duration: Hub.animDur; easing.type: Hub.animCurveType; easing.bezierCurve: Hub.animCurve; easing.overshoot: Hub.animOver }
                            NumberAnimation { target: wallLoader; property: "x"; from: (Hub.isInstant || !pill.wasOpen) ? 0 : Hub.tabDir * 10; to: 0; duration: Hub.animDur; easing.type: Hub.animCurveType; easing.bezierCurve: Hub.animCurve }
                        }
                    }

                    Loader {
                        id: loader
                        property bool unloaded: false
                        width: parent.width
                        visible: Hub.tab !== "wall" && Hub.tab !== "run"
                        onLoaded: {
                            tabAnim.restart();
                            Qt.callLater(() => { if (item) item.forceActiveFocus(); });
                            focusTimer.restart();
                        }
                        source: {
                            if (Hub.tab === "wall" || Hub.tab === "run" || loader.unloaded) return "";
                            switch (Hub.tab) {
                                case "ctrl":     return "CtrlView.qml";
                                case "win":      return "WinView.qml";
                                case "clip":     return "ClipView.qml";
                                case "emoji":    return "EmojiView.qml";
                                case "notif":    return "NotifView.qml";
                                case "cal":      return "CalView.qml";
                                case "keys":     return "KeysView.qml";
                                case "settings": return "SettingsView.qml";
                                case "power":    return "PowerView.qml";
                                default:         return "";
                            }
                        }
                        ParallelAnimation {
                            id: tabAnim
                            NumberAnimation { target: loader; property: "opacity"; from: Hub.isInstant ? 1.0 : 0.0; to: 1.0; duration: Hub.animFast; easing.type: Easing.OutCubic }
                            NumberAnimation { target: loader; property: "scale"; from: Hub.isInstant ? 1.0 : 0.98; to: 1.0; duration: Hub.animDur; easing.type: Hub.animCurveType; easing.bezierCurve: Hub.animCurve; easing.overshoot: Hub.animOver }
                            NumberAnimation { target: loader; property: "y"; from: Hub.isInstant ? 0 : 4; to: 0; duration: Hub.animDur; easing.type: Hub.animCurveType; easing.bezierCurve: Hub.animCurve; easing.overshoot: Hub.animOver }
                            NumberAnimation { target: loader; property: "x"; from: (Hub.isInstant || !pill.wasOpen) ? 0 : Hub.tabDir * 10; to: 0; duration: Hub.animDur; easing.type: Hub.animCurveType; easing.bezierCurve: Hub.animCurve }
                        }
                    }
                }

                // ---- FOOTER TAB RAIL (active tab expands with its label; grouped tabs) ----
                Rectangle {
                    id: dockBg
                    Layout.alignment: Qt.AlignHCenter
                    Layout.preferredHeight: Theme.px(30)
                    implicitWidth: dockRow.implicitWidth + Theme.px(8)
                    radius: height / 2
                    color: Theme.cardBg

                    readonly property var tabs: [
                        { id: "run",   icon: "system-search-symbolic", label: "Launcher" },
                        { id: "ctrl",  icon: "preferences-system-symbolic", label: "Control" },
                        { id: "win",   icon: "computer-symbolic", label: "Windows" },
                        { id: "clip",  icon: "edit-paste-symbolic", label: "Clipboard" },
                        { id: "emoji", icon: "face-smile-symbolic", label: "Emoji" },
                        { id: "cal",   icon: "power-profile-performance-symbolic", label: "System" },
                        { id: "wall",  icon: "image-x-generic-symbolic", label: "Wallpapers" },
                        { id: "keys",  icon: "preferences-desktop-keyboard-shortcuts-symbolic", label: "Shortcuts" },
                        { id: "settings", icon: "preferences-other-symbolic", label: "Settings" },
                        { id: "power", icon: "system-shutdown-symbolic", label: "Power" }
                    ]

                    Row {
                        id: dockRow
                        anchors.centerIn: parent
                        spacing: Theme.px(1)

                        Repeater {
                            model: dockBg.tabs
                            delegate: Rectangle {
                                id: slot
                                required property var modelData
                                readonly property bool active: Hub.tab === modelData.id
                                width: active ? (slotIn.implicitWidth + Theme.px(18)) : Theme.px(25)
                                height: Theme.px(26)
                                radius: height / 2
                                color: active ? Theme.primary : (dkM.containsMouse ? Theme.hoverBg : "transparent")
                                scale: dkM.pressed ? 0.93 : 1.0
                                Behavior on width { NumberAnimation { duration: Hub.animDur; easing.type: Hub.animCurveType; easing.bezierCurve: Hub.animCurve; easing.overshoot: Hub.animOver } }
                                Behavior on color { ColorAnimation { duration: Hub.animFast; easing.type: Easing.OutCubic } }
                                Behavior on scale { NumberAnimation { duration: Hub.animFast; easing.type: Easing.OutCubic } }

                                Item {
                                    anchors.fill: parent
                                    clip: true

                                    Row {
                                        id: slotIn
                                        anchors.centerIn: parent
                                        spacing: Theme.px(5)

                                        SysIcon {
                                            anchors.verticalCenter: parent.verticalCenter
                                            name: slot.modelData.icon
                                            size: 12
                                            color: slot.active ? Theme.primaryText : (dkM.containsMouse ? Theme.fg : Theme.fgDim)
                                            Behavior on color { ColorAnimation { duration: Hub.animFast; easing.type: Easing.OutCubic } }
                                        }
                                        Text {
                                            visible: slot.active || opacity > 0.01
                                            opacity: slot.active ? 1.0 : 0.0
                                            Behavior on opacity { NumberAnimation { duration: Hub.isInstant ? 1 : (slot.active ? Hub.animFast : Math.max(1, Math.round(Hub.animFast * 0.65))); easing.type: Easing.OutCubic } }
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: slot.modelData.label
                                            color: Theme.primaryText
                                            font.family: Theme.fontFamily
                                            font.pixelSize: Theme.sz(9)
                                            font.weight: Font.DemiBold
                                        }
                                    }
                                }

                                // Hover label for the compact inactive tabs
                                Rectangle {
                                    visible: opacity > 0.01
                                    opacity: (dkM.containsMouse && !slot.active) ? 1.0 : 0.0
                                    z: 20
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    y: (dkM.containsMouse && !slot.active) ? -Theme.px(28) : -Theme.px(24)
                                    width: tipTxt.implicitWidth + Theme.px(14)
                                    height: Theme.px(20)
                                    radius: height / 2
                                    color: Qt.rgba(Theme.bgBase.r, Theme.bgBase.g, Theme.bgBase.b, 0.68)
                                    Behavior on opacity { NumberAnimation { duration: Hub.animFast; easing.type: Easing.OutCubic } }
                                    Behavior on y { NumberAnimation { duration: Hub.animFast; easing.type: Easing.OutCubic } }
                                    Text {
                                        id: tipTxt
                                        anchors.centerIn: parent
                                        text: slot.modelData.label
                                        color: Theme.fg
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.sz(8)
                                        font.weight: Font.DemiBold
                                    }
                                }

                                MouseArea {
                                    id: dkM; anchors.fill: parent; hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: Hub.openTab(slot.modelData.id)
                                }
                            }
                        }
                    }
                }
            }
        }
    }
    // ---- Velvet session lock: blurred wallpaper, animated avatar, PAM unlock ----
    WlSessionLock {
        id: sessionLock
        locked: false
        surface: Component {
            WlSessionLockSurface {
                LockView {
                    anchors.fill: parent
                    lockTarget: sessionLock
                }
            }
        }
    }

}
