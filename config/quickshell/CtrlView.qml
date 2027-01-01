import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Pipewire

ColumnLayout {
    id: root
    width: parent ? parent.width : 410
    spacing: Theme.px(7)
    focus: true

    property bool showWifiList: false
    property bool showBtList: false
    property bool showAudioList: false
    property bool showShotModes: false
    // Keyboard grid focus: 0..5 = tiles (2×3), 6 = brightness, 7 = volume
    property int focusIdx: -1
    property int wifiIdx: 0

    Component.onCompleted: {
        Hub.refreshNetwork();
        Hub.refreshBluetooth();
        Hub.refreshBrightness();
        Hub.refreshProfile();
        Qt.callLater(() => forceActiveFocus());
    }

    function closeDrawers() {
        showWifiList = false;
        showBtList = false;
        showAudioList = false;
        showShotModes = false;
    }

    function activateFocus() {
        switch (focusIdx) {
            case 0: Hub.toggleWifi(); break;
            case 1: Hub.toggleBt(); break;
            case 2: Hub.toggleCaffeine(); break;
            case 3: Hub.toggleMic(); break;
            case 4: Hub.dnd = !Hub.dnd; break;
            case 5: { const ps = ["power-saver", "balanced", "performance"]; Hub.setProfile(ps[(ps.indexOf(Hub.profile) + 1) % ps.length]); break; }
            case 6: Hub.setBrightness(Hub.brightness + 0.05); break;
            case 7: Hub.toggleMute(); break;
        }
    }

    function moveFocus(dir) {
        if (focusIdx < 0) { focusIdx = 0; return; }
        const map = {
            0: { r: 1, l: 7, d: 2, u: 4 },
            1: { r: 6, l: 0, d: 3, u: 5 },
            2: { r: 3, l: 7, d: 4, u: 0 },
            3: { r: 6, l: 2, d: 5, u: 1 },
            4: { r: 5, l: 7, d: 0, u: 2 },
            5: { r: 6, l: 4, d: 1, u: 3 },
            6: { r: 7, l: 1, d: 6, u: 6 },
            7: { r: 0, l: 6, d: 7, u: 7 }
        };
        if (map[focusIdx] && map[focusIdx][dir] !== undefined) focusIdx = map[focusIdx][dir];
    }

    Keys.onPressed: e => {
        if (showWifiList && Hub.wifiList.length > 0) {
            if (e.key === Qt.Key_Down || e.key === Qt.Key_J) { wifiIdx = (wifiIdx + 1) % Hub.wifiList.length; e.accepted = true; return; }
            if (e.key === Qt.Key_Up || e.key === Qt.Key_K) { wifiIdx = (wifiIdx - 1 + Hub.wifiList.length) % Hub.wifiList.length; e.accepted = true; return; }
            if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) {
                const net = Hub.wifiList[wifiIdx];
                if (net) net.active ? Hub.disconnectWifi() : Hub.connectWifi(net.ssid);
                e.accepted = true; return;
            }
            if (e.key === Qt.Key_R) { Hub.scanWifi(); e.accepted = true; return; }
        }

        if (e.key === Qt.Key_Right || e.key === Qt.Key_L) {
            if (focusIdx === 6) Hub.setBrightness(Hub.brightness + 0.05);
            else if (focusIdx === 7) Hub.setVolume(Hub.volume + 0.05);
            else moveFocus("r");
            e.accepted = true; return;
        }
        if (e.key === Qt.Key_Left || e.key === Qt.Key_H) {
            if (focusIdx === 6) Hub.setBrightness(Hub.brightness - 0.05);
            else if (focusIdx === 7) Hub.setVolume(Hub.volume - 0.05);
            else moveFocus("l");
            e.accepted = true; return;
        }
        if (e.key === Qt.Key_Down || e.key === Qt.Key_J) {
            if (focusIdx === 6) Hub.setBrightness(Hub.brightness - 0.05);
            else if (focusIdx === 7) Hub.setVolume(Hub.volume - 0.05);
            else moveFocus("d");
            e.accepted = true; return;
        }
        if (e.key === Qt.Key_Up || e.key === Qt.Key_K) {
            if (focusIdx === 6) Hub.setBrightness(Hub.brightness + 0.05);
            else if (focusIdx === 7) Hub.setVolume(Hub.volume + 0.05);
            else moveFocus("u");
            e.accepted = true; return;
        }
        if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) {
            if (focusIdx >= 0) { activateFocus(); e.accepted = true; return; }
            if (Hub.player) { Hub.player.togglePlaying(); e.accepted = true; return; }
        }

        if (e.key === Qt.Key_W && (e.modifiers & Qt.ShiftModifier)) { Hub.toggleWifi(); e.accepted = true; }
        else if (e.key === Qt.Key_W) { const n = !showWifiList; closeDrawers(); showWifiList = n; wifiIdx = 0; if (showWifiList && Hub.wifiOn) Hub.scanWifi(); e.accepted = true; }
        else if (e.key === Qt.Key_B && (e.modifiers & Qt.ShiftModifier)) { const n = !showBtList; closeDrawers(); showBtList = n; if (showBtList) Hub.refreshBluetooth(); e.accepted = true; }
        else if (e.key === Qt.Key_B) { Hub.toggleBt(); e.accepted = true; }
        else if (e.key === Qt.Key_A) { const n = !showAudioList; closeDrawers(); showAudioList = n; e.accepted = true; }
        else if (e.key === Qt.Key_N) { Hub.toggleNightLight(); e.accepted = true; }
        else if (e.key === Qt.Key_C) { Hub.toggleCaffeine(); e.accepted = true; }
        else if (e.key === Qt.Key_M) { Hub.toggleMic(); e.accepted = true; }
        else if (e.key === Qt.Key_D) { Hub.dnd = !Hub.dnd; e.accepted = true; }
        else if (e.key === Qt.Key_P) { const ps = ["power-saver", "balanced", "performance"]; Hub.setProfile(ps[(ps.indexOf(Hub.profile) + 1) % ps.length]); e.accepted = true; }
        else if (e.key === Qt.Key_Minus) { Hub.setVolume(Hub.volume - 0.05); Hub.showOsd(Hub.volIcon(), Hub.muted ? "Mute" : Math.round(Hub.volume * 100) + "%", Hub.muted ? 0 : Hub.volume); e.accepted = true; }
        else if (e.key === Qt.Key_Equal || e.key === Qt.Key_Plus) { Hub.setVolume(Hub.volume + 0.05); Hub.showOsd(Hub.volIcon(), Hub.muted ? "Mute" : Math.round(Hub.volume * 100) + "%", Hub.muted ? 0 : Hub.volume); e.accepted = true; }
        else if (e.key === Qt.Key_BracketLeft) { Hub.setBrightness(Hub.brightness - 0.05); Hub.showOsd("display-brightness-symbolic", Math.round(Hub.brightness * 100) + "%", Hub.brightness); e.accepted = true; }
        else if (e.key === Qt.Key_BracketRight) { Hub.setBrightness(Hub.brightness + 0.05); Hub.showOsd("display-brightness-symbolic", Math.round(Hub.brightness * 100) + "%", Hub.brightness); e.accepted = true; }
        else if (e.key === Qt.Key_Comma) { Hub.player?.previous(); e.accepted = true; }
        else if (e.key === Qt.Key_Period) { Hub.player?.next(); e.accepted = true; }
        else if (e.key === Qt.Key_S) { Hub.close(); Hub.run("sleep 0.12 && velvet-shot region"); e.accepted = true; }
        else if (e.key === Qt.Key_X) { Hub.close(); Hub.run("sleep 0.12 && hyprpicker -a"); e.accepted = true; }
        else if (e.key === Qt.Key_G) { Hub.cycleThemeMode(); e.accepted = true; }
        else if (e.key === Qt.Key_R) { Hub.refreshNetwork(); Hub.refreshBluetooth(); Hub.refreshBrightness(); Hub.refreshProfile(); e.accepted = true; }
    }
    Keys.onEscapePressed: {
        if (showWifiList || showBtList || showAudioList || showShotModes) closeDrawers();
        else if (focusIdx >= 0) focusIdx = -1;
        else Hub.close();
    }
    Keys.onTabPressed: e => { Hub.cycleTab(1); e.accepted = true; }
    Keys.onBacktabPressed: e => { Hub.cycleTab(-1); e.accepted = true; }

    // Slim Pill Tile
    component PillTile: Rectangle {
        id: pillTile
        property string icon: ""
        property string title: ""
        property string sub: ""
        property bool on: false
        property bool showChevron: false
        property bool focused: false
        property color accentCol: Theme.primary
        property int enterDelay: 0
        property real enterScale: 1.0
        signal clicked()
        signal rightClicked()
        signal chevronClicked()

        Layout.fillWidth: true
        Layout.preferredHeight: Theme.px(36)
        radius: Theme.rItem
        color: on ? accentCol : (tm.containsMouse ? Theme.hoverBg : Theme.cardBg)
        scale: enterScale * (tm.pressed ? 0.965 : 1.0)
        opacity: 0.0
        Component.onCompleted: {
            if (Hub.isInstant) { opacity = 1.0; return; }
            enterAnim.start();
        }
        SequentialAnimation {
            id: enterAnim
            PauseAnimation { duration: enterDelay }
            ParallelAnimation {
                NumberAnimation { target: pillTile; property: "opacity"; to: 1.0; duration: Hub.animFast; easing.type: Easing.OutCubic }
                NumberAnimation { target: pillTile; property: "enterScale"; from: 0.94; to: 1.0; duration: Hub.animDur; easing.type: Hub.animEase; easing.overshoot: Hub.animOver }
            }
        }
        Behavior on color { ColorAnimation { duration: Hub.animFast } }
        Behavior on scale { NumberAnimation { duration: Hub.animFast; easing.type: Hub.animEase; easing.overshoot: Hub.animOver } }

        MouseArea {
            id: tm
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: m => { if (m.button === Qt.RightButton) parent.rightClicked(); else parent.clicked(); }
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Theme.px(10)
            anchors.rightMargin: Theme.px(8)
            spacing: Theme.px(7)

            SysIcon { name: icon; size: 12; color: on ? Theme.primaryText : Theme.fgDim }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                Text {
                    Layout.fillWidth: true
                    text: title
                    color: on ? Theme.primaryText : Theme.fg
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.sz(9)
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }
                Text {
                    visible: !!sub
                    Layout.fillWidth: true
                    text: sub
                    color: on ? Qt.rgba(Theme.primaryText.r, Theme.primaryText.g, Theme.primaryText.b, 0.72) : Theme.fgMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.sz(8)
                    elide: Text.ElideRight
                }
            }

            SysIcon {
                visible: showChevron
                name: "pan-down-symbolic"
                size: 9
                color: on ? Theme.primaryText : Theme.fgMuted
                MouseArea { anchors.fill: parent; anchors.margins: -5; cursorShape: Qt.PointingHandCursor; onClicked: chevronClicked() }
            }
        }
    }

    // Slim Vertical Slider
    component SlimVSlider: Item {
        property string icon: ""
        property real val: 0
        property string pctText: ""
        property bool muted: false
        property bool focused: false
        signal moved(real v)

        Layout.preferredWidth: Theme.px(42)
        Layout.minimumWidth: Theme.px(42)
        Layout.maximumWidth: Theme.px(42)
        Layout.fillWidth: false
        Layout.fillHeight: true

        ColumnLayout {
            anchors.fill: parent
            spacing: 4
            Text {
                Layout.alignment: Qt.AlignHCenter
                text: pctText
                color: focused ? Theme.primary : Theme.fgDim
                font.family: Theme.fontFamily
                font.pixelSize: Theme.sz(8)
                font.weight: focused ? Font.Bold : Font.Medium
            }
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: Theme.rCard
                color: Theme.cardBg
                clip: true

                Rectangle {
                    anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
                    height: Math.max(0, Math.min(parent.height, parent.height * val))
                    radius: Theme.rCard
                    color: muted ? Theme.hoverBg : Theme.primary
                    Behavior on height { NumberAnimation { duration: Hub.isInstant ? 1 : 70; easing.type: Easing.OutCubic } }
                }
                SysIcon {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: Theme.px(8)
                    name: icon
                    size: 12
                    color: (!muted && val > 0.28) ? Theme.primaryText : Theme.fgDim
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    function apply(y) { moved(Math.max(0, Math.min(1, 1 - y / height))); }
                    onPressed: m => apply(m.y)
                    onPositionChanged: m => { if (pressed) apply(m.y); }
                    onWheel: w => moved(Math.max(0, Math.min(1, val + (w.angleDelta.y > 0 ? 0.05 : -0.05))))
                }
            }
        }
    }

    // ---- User profile strip (borderless: avatar + name left, clock + date right) ----
    Item {
        Layout.fillWidth: true
        Layout.preferredHeight: Theme.px(38)
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Theme.px(4)
            anchors.rightMargin: Theme.px(4)
            spacing: Theme.px(9)
            // Circular avatar: still image, animated GIF, or letter fallback
            CircleAvatar {
                Layout.preferredWidth: Theme.px(32)
                Layout.preferredHeight: Theme.px(32)
                src: Hub.profilePic !== "" ? "file://" + Hub.profilePic : ""
                animated: Hub.profileAnimated
                bgColor: Hub.avatarBg()
                fgColor: Hub.avatarFg()
                initial: (Hub.userName || "U").slice(0, 1).toUpperCase()
            }

            // name block hugs the avatar
            ColumnLayout {
                Layout.alignment: Qt.AlignLeft | Qt.AlignVCenter
                spacing: 0
                Text {
                    Layout.alignment: Qt.AlignLeft
                    text: Hub.userName
                    color: Theme.fg
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.sz(11)
                    font.weight: Font.DemiBold
                }
                Text {
                    Layout.alignment: Qt.AlignLeft
                    text: (Hub.hostName.length > 0 ? Hub.hostName : "local") + (Hub.uptimeText !== "--" ? " · up " + Hub.uptimeText : "")
                    color: Theme.fgMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.sz(8)
                }
            }
            // spacer pushes the clock to the far right edge
            Item { Layout.fillWidth: true }
            Column {
                Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                spacing: 0
                Text {
                    anchors.right: parent.right
                    text: Hub.timeStr
                    color: Theme.fg
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.sz(11)
                    font.weight: Font.DemiBold
                }
                Text {
                    anchors.right: parent.right
                    text: Hub.dateStr
                    color: Theme.fgMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.sz(8)
                }
            }
        }
    }

    // ---- Main Bento Grid (2×3 Tiles + Brightness & Volume Sliders) ----
    RowLayout {
        Layout.fillWidth: true
        Layout.preferredHeight: Theme.px(118)
        spacing: Theme.px(6)

        ColumnLayout {
            Layout.fillWidth: true
            Layout.minimumWidth: Theme.px(230)
            Layout.fillHeight: true
            spacing: Theme.px(5)

            RowLayout {
                Layout.fillWidth: true; spacing: Theme.px(5)
                PillTile {
                    icon: Hub.wifiIcon(); title: "Wi-Fi"; sub: Hub.wifiOn ? (Hub.wifiSsid || "On") : "Off"
                    on: Hub.wifiOn; showChevron: true; focused: root.focusIdx === 0; enterDelay: Hub.isInstant ? 0 : 0
                    onClicked: { const n = !root.showWifiList; root.closeDrawers(); root.showWifiList = n; root.wifiIdx = 0; if (root.showWifiList && Hub.wifiOn) Hub.scanWifi(); }
                    onRightClicked: Hub.toggleWifi()
                    onChevronClicked: { const n = !root.showWifiList; root.closeDrawers(); root.showWifiList = n; }
                }
                PillTile {
                    icon: Hub.btOn ? "bluetooth-active-symbolic" : "bluetooth-disabled-symbolic"
                    title: "Bluetooth"; sub: Hub.btOn ? (Hub.btName || "On") : "Off"
                    on: Hub.btOn; showChevron: true; focused: root.focusIdx === 1; enterDelay: Hub.isInstant ? 0 : 28
                    onClicked: { const n = !root.showBtList; root.closeDrawers(); root.showBtList = n; if (root.showBtList) Hub.refreshBluetooth(); }
                    onRightClicked: Hub.toggleBt()
                    onChevronClicked: { const n = !root.showBtList; root.closeDrawers(); root.showBtList = n; }
                }
            }

            RowLayout {
                Layout.fillWidth: true; spacing: Theme.px(5)
                PillTile {
                    icon: "weather-clear-symbolic"; title: "Caffeine"; sub: Hub.caffeine ? "Awake" : "Idle"
                    on: Hub.caffeine; focused: root.focusIdx === 2; enterDelay: Hub.isInstant ? 0 : 56
                    onClicked: Hub.toggleCaffeine()
                }
                PillTile {
                    icon: Hub.micMuted ? "microphone-sensitivity-muted-symbolic" : "microphone-sensitivity-high-symbolic"
                    title: "Audio & Mic"; sub: Hub.micMuted ? "Mic muted" : "Devices"
                    on: !Hub.micMuted; showChevron: true; focused: root.focusIdx === 3; enterDelay: Hub.isInstant ? 0 : 84
                    onClicked: Hub.toggleMic()
                    onRightClicked: { const n = !root.showAudioList; root.closeDrawers(); root.showAudioList = n; }
                    onChevronClicked: { const n = !root.showAudioList; root.closeDrawers(); root.showAudioList = n; }
                }
            }

            RowLayout {
                Layout.fillWidth: true; spacing: Theme.px(5)
                PillTile {
                    icon: Hub.dnd ? "notifications-disabled-symbolic" : "preferences-system-notifications-symbolic"
                    title: "DND"; sub: Hub.dnd ? "Quiet" : "Off"
                    on: Hub.dnd; focused: root.focusIdx === 4; enterDelay: Hub.isInstant ? 0 : 112
                    onClicked: { Hub.dnd = !Hub.dnd; }
                }
                PillTile {
                    icon: "power-profile-performance-symbolic"
                    title: Hub.profile === "power-saver" ? "Power Saver" : (Hub.profile === "performance" ? "Performance" : "Balanced")
                    sub: "Power mode"
                    on: Hub.profile !== "balanced"
                    accentCol: Hub.profile === "power-saver" ? "#f2c96d" : "#f26d78"
                    focused: root.focusIdx === 5
                    enterDelay: Hub.isInstant ? 0 : 140
                    onClicked: { const ps = ["power-saver", "balanced", "performance"]; Hub.setProfile(ps[(ps.indexOf(Hub.profile) + 1) % ps.length]); }
                }
            }
        }

        SlimVSlider { icon: "display-brightness-symbolic"; val: Hub.brightness; focused: root.focusIdx === 6; pctText: Math.round(Hub.brightness * 100) + "%"; onMoved: v => Hub.setBrightness(v) }
        SlimVSlider { icon: Hub.volIcon(); val: Hub.muted ? 0 : Hub.volume; muted: Hub.muted; focused: root.focusIdx === 7; pctText: Hub.muted ? "Mute" : Math.round(Hub.volume * 100) + "%"; onMoved: v => Hub.setVolume(v) }
    }

    // ---- Inline Wi-Fi Drawer ----
    Rectangle {
        visible: opacity > 0.01
        opacity: root.showWifiList ? 1.0 : 0.0
        Behavior on opacity { NumberAnimation { duration: Hub.animFast; easing.type: Easing.OutCubic } }
        Layout.fillWidth: true; implicitHeight: root.showWifiList ? (wc.implicitHeight + Theme.px(14)) : 0; radius: Theme.rCard; color: Theme.cardBg
        clip: true
        Behavior on implicitHeight { NumberAnimation { duration: root.showWifiList ? Hub.animOpen : Hub.animClose; easing.type: Hub.animCurveType; easing.bezierCurve: root.showWifiList ? Hub.animCurve : Hub.animCloseCurve; easing.overshoot: Hub.animOver } }
        ColumnLayout {
            id: wc; anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top; anchors.margins: 7; spacing: 4
            RowLayout {
                Layout.fillWidth: true; spacing: 6
                Text { Layout.fillWidth: true; text: !Hub.wifiOn ? "Wi-Fi Off" : (Hub.wifiScanning ? "Scanning…" : "Networks"); color: Theme.fgMuted; font.family: Theme.fontFamily; font.pixelSize: Theme.sz(9) }
                Rectangle {
                    implicitWidth: 34; height: 17; radius: 8.5
                    color: Hub.wifiOn ? Theme.primary : Theme.hoverBg
                    Text { anchors.centerIn: parent; text: Hub.wifiOn ? "On" : "Off"; color: Hub.wifiOn ? Theme.primaryText : Theme.fgDim; font.family: Theme.fontFamily; font.pixelSize: Theme.sz(8); font.weight: Font.Bold }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Hub.toggleWifi() }
                }
                SysIcon { visible: Hub.wifiOn; name: "view-refresh-symbolic"; size: 10; color: Theme.fgDim; MouseArea { anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor; onClicked: Hub.scanWifi() } }
            }
            Text {
                visible: !!Hub.wifiError
                Layout.fillWidth: true
                text: Hub.wifiError
                color: Theme.error
                font.family: Theme.fontFamily
                font.pixelSize: Theme.sz(8)
                elide: Text.ElideRight
            }
            Rectangle {
                visible: !!Hub.wifiNeedPassSsid
                Layout.fillWidth: true; Layout.preferredHeight: Theme.px(26); radius: Theme.rChip; color: Theme.hoverBg
                onVisibleChanged: if (visible) Qt.callLater(() => wifiPw.forceActiveFocus())
                RowLayout {
                    anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 8; spacing: 6
                    Text { text: Hub.wifiNeedPassSsid; color: Theme.primary; font.family: Theme.fontFamily; font.pixelSize: Theme.sz(8); font.weight: Font.DemiBold; elide: Text.ElideRight; Layout.maximumWidth: 90 }
                    TextInput {
                        id: wifiPw; Layout.fillWidth: true; color: Theme.fg; font.family: Theme.fontFamily; font.pixelSize: Theme.sz(9)
                        echoMode: TextInput.Password; clip: true
                        Keys.onReturnPressed: { Hub.connectWifi(Hub.wifiNeedPassSsid, text); text = ""; root.forceActiveFocus(); }
                        Keys.onEscapePressed: { text = ""; Hub.wifiNeedPassSsid = ""; Hub.wifiError = ""; root.forceActiveFocus(); }
                        Text { anchors.verticalCenter: parent.verticalCenter; visible: !wifiPw.text; text: "Password…"; color: Theme.fgMuted; font.family: Theme.fontFamily; font.pixelSize: Theme.sz(9) }
                    }
                }
            }
            Repeater {
                model: Hub.wifiOn ? Hub.wifiList : []
                delegate: Rectangle {
                    required property var modelData
                    required property int index
                    readonly property bool act: index === root.wifiIdx
                    Layout.fillWidth: true; Layout.preferredHeight: Theme.px(22); radius: Theme.rChip; color: (act || wm.containsMouse) ? Theme.hoverBg : "transparent"
                    RowLayout {
                        anchors.fill: parent; anchors.leftMargin: 6; anchors.rightMargin: 6; spacing: 6
                        Rectangle { width: 4; height: 4; radius: 2; color: modelData.active ? Theme.ok : Theme.fgMuted }
                        Text { Layout.fillWidth: true; text: modelData.ssid; color: (modelData.active || act) ? Theme.fg : Theme.fgDim; font.family: Theme.fontFamily; font.pixelSize: Theme.sz(9); elide: Text.ElideRight }
                        Text { text: modelData.signal + "%"; color: Theme.fgMuted; font.family: Theme.fontFamily; font.pixelSize: Theme.sz(8) }
                    }
                    MouseArea { id: wm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onEntered: root.wifiIdx = index; onClicked: modelData.active ? Hub.disconnectWifi() : Hub.connectWifi(modelData.ssid) }
                }
            }
        }
    }

    // ---- Inline Bluetooth Device Picker ----
    Rectangle {
        visible: opacity > 0.01
        opacity: root.showBtList ? 1.0 : 0.0
        Behavior on opacity { NumberAnimation { duration: Hub.animFast; easing.type: Easing.OutCubic } }
        Layout.fillWidth: true; implicitHeight: root.showBtList ? (btc.implicitHeight + Theme.px(14)) : 0; radius: Theme.rCard; color: Theme.cardBg
        clip: true
        Behavior on implicitHeight { NumberAnimation { duration: root.showBtList ? Hub.animOpen : Hub.animClose; easing.type: Hub.animCurveType; easing.bezierCurve: root.showBtList ? Hub.animCurve : Hub.animCloseCurve; easing.overshoot: Hub.animOver } }
        ColumnLayout {
            id: btc; anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top; anchors.margins: Theme.px(7); spacing: Theme.px(4)
            RowLayout {
                Layout.fillWidth: true; spacing: Theme.px(6)
                Text { Layout.fillWidth: true; text: !Hub.btOn ? "Bluetooth Off" : (Hub.btDevices.length ? "Paired Devices" : "No paired devices"); color: Theme.fgMuted; font.family: Theme.fontFamily; font.pixelSize: Theme.sz(9) }
                Rectangle {
                    implicitWidth: Theme.px(34); height: Theme.px(17); radius: height / 2
                    color: Hub.btOn ? Theme.primary : Theme.hoverBg
                    Text { anchors.centerIn: parent; text: Hub.btOn ? "On" : "Off"; color: Hub.btOn ? Theme.primaryText : Theme.fgDim; font.family: Theme.fontFamily; font.pixelSize: Theme.sz(8); font.weight: Font.Bold }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Hub.toggleBt() }
                }
                SysIcon { visible: Hub.btOn; name: "view-refresh-symbolic"; size: 10; color: Theme.fgDim; MouseArea { anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor; onClicked: Hub.refreshBluetooth() } }
            }
            Repeater {
                model: Hub.btOn ? Hub.btDevices : []
                delegate: Rectangle {
                    required property var modelData
                    Layout.fillWidth: true; Layout.preferredHeight: Theme.px(22); radius: Theme.rChip
                    color: btm.containsMouse ? Theme.hoverBg : "transparent"
                    RowLayout {
                        anchors.fill: parent; anchors.leftMargin: Theme.px(6); anchors.rightMargin: Theme.px(6); spacing: Theme.px(6)
                        Rectangle { width: Theme.px(4); height: width; radius: width / 2; color: modelData.connected ? Theme.ok : Theme.fgMuted }
                        Text { Layout.fillWidth: true; text: modelData.name; color: modelData.connected ? Theme.fg : Theme.fgDim; font.family: Theme.fontFamily; font.pixelSize: Theme.sz(9); elide: Text.ElideRight }
                        Text { text: modelData.connected ? "Connected" : "Connect"; color: modelData.connected ? Theme.ok : Theme.primary; font.family: Theme.fontFamily; font.pixelSize: Theme.sz(8) }
                    }
                    MouseArea { id: btm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Hub.connectBt(modelData.mac, !modelData.connected) }
                }
            }
        }
    }

    // ---- Inline Audio Output & Mic Switcher (PipeWire) ----
    Rectangle {
        visible: opacity > 0.01
        opacity: root.showAudioList ? 1.0 : 0.0
        Behavior on opacity { NumberAnimation { duration: Hub.animFast; easing.type: Easing.OutCubic } }
        Layout.fillWidth: true; implicitHeight: root.showAudioList ? (auc.implicitHeight + Theme.px(14)) : 0; radius: Theme.rCard; color: Theme.cardBg
        clip: true
        Behavior on implicitHeight { NumberAnimation { duration: root.showAudioList ? Hub.animOpen : Hub.animClose; easing.type: Hub.animCurveType; easing.bezierCurve: root.showAudioList ? Hub.animCurve : Hub.animCloseCurve; easing.overshoot: Hub.animOver } }
        ColumnLayout {
            id: auc; anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top; anchors.margins: Theme.px(7); spacing: Theme.px(4)
            Text { text: "Output Devices"; color: Theme.fgMuted; font.family: Theme.fontFamily; font.pixelSize: Theme.sz(8); font.weight: Font.Bold }
            Repeater {
                model: {
                    const out = [];
                    const ns = Pipewire.nodes.values;
                    for (let i = 0; i < ns.length; i++) {
                        const n = ns[i];
                        if (n && n.isSink && n.audio && !n.isStream) out.push(n);
                    }
                    return out.slice(0, 4);
                }
                delegate: Rectangle {
                    required property PwNode modelData
                    readonly property bool act: Hub.sink === modelData
                    Layout.fillWidth: true; Layout.preferredHeight: Theme.px(22); radius: Theme.rChip
                    color: skm.containsMouse ? Theme.hoverBg : "transparent"
                    RowLayout {
                        anchors.fill: parent; anchors.leftMargin: Theme.px(6); anchors.rightMargin: Theme.px(6); spacing: Theme.px(6)
                        Rectangle { width: Theme.px(4); height: width; radius: width / 2; color: act ? Theme.primary : Theme.fgMuted }
                        Text { Layout.fillWidth: true; text: modelData.description || modelData.nickname || modelData.name || "Output"; color: act ? Theme.fg : Theme.fgDim; font.family: Theme.fontFamily; font.pixelSize: Theme.sz(9); elide: Text.ElideRight }
                    }
                    MouseArea { id: skm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Hub.setAudioSink(modelData) }
                }
            }
            Text { text: "Input (Mic)"; color: Theme.fgMuted; font.family: Theme.fontFamily; font.pixelSize: Theme.sz(8); font.weight: Font.Bold }
            Repeater {
                model: {
                    const out = [];
                    const ns = Pipewire.nodes.values;
                    for (let i = 0; i < ns.length; i++) {
                        const n = ns[i];
                        if (n && !n.isSink && n.audio && !n.isStream) out.push(n);
                    }
                    return out.slice(0, 3);
                }
                delegate: Rectangle {
                    required property PwNode modelData
                    readonly property bool act: Hub.source === modelData
                    Layout.fillWidth: true; Layout.preferredHeight: Theme.px(22); radius: Theme.rChip
                    color: srm.containsMouse ? Theme.hoverBg : "transparent"
                    RowLayout {
                        anchors.fill: parent; anchors.leftMargin: Theme.px(6); anchors.rightMargin: Theme.px(6); spacing: Theme.px(6)
                        Rectangle { width: Theme.px(4); height: width; radius: width / 2; color: act ? Theme.primary : Theme.fgMuted }
                        Text { Layout.fillWidth: true; text: modelData.description || modelData.nickname || modelData.name || "Mic"; color: act ? Theme.fg : Theme.fgDim; font.family: Theme.fontFamily; font.pixelSize: Theme.sz(9); elide: Text.ElideRight }
                    }
                    MouseArea { id: srm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Hub.setAudioSource(modelData) }
                }
            }
        }
    }

    // ---- Compact Now Playing Card (only when a media player is active) ----
    Rectangle {
        visible: !!Hub.player
        Layout.fillWidth: true
        implicitHeight: mc.implicitHeight + Theme.px(14)
        radius: Theme.rCard
        color: Theme.cardBg

        ColumnLayout {
            id: mc
            anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
            anchors.margins: Theme.px(7)
            spacing: Theme.px(6)

            property real mediaPos: Hub.player?.position ?? 0
            readonly property real mediaLen: Hub.player?.length ?? 0
            function fmtTime(sec) {
                const s = Math.max(0, Math.floor(sec));
                return Math.floor(s / 60) + ":" + (s % 60 < 10 ? "0" : "") + (s % 60);
            }
            Timer {
                interval: 1000
                running: !!Hub.player && (Hub.player?.isPlaying ?? false)
                repeat: true
                onTriggered: mc.mediaPos = Hub.player?.position ?? 0
            }

            RowLayout {
                Layout.fillWidth: true; Layout.preferredHeight: Theme.px(34); spacing: Theme.px(8)
                Rectangle {
                    Layout.preferredWidth: Theme.px(34); Layout.preferredHeight: Theme.px(34); radius: Theme.rChip; color: Theme.hoverBg; clip: true
                    Image { anchors.fill: parent; source: Hub.player?.trackArtUrl || ""; fillMode: Image.PreserveAspectCrop; visible: status === Image.Ready }
                    SysIcon { anchors.centerIn: parent; visible: !(Hub.player?.trackArtUrl); name: "audio-x-generic-symbolic"; size: 13; color: Theme.primary }
                }
                ColumnLayout {
                    Layout.fillWidth: true; spacing: 0
                    Text { Layout.fillWidth: true; text: Hub.player?.trackTitle || "Nothing playing"; color: Theme.fg; font.family: Theme.fontFamily; font.pixelSize: Theme.sz(9); font.weight: Font.DemiBold; elide: Text.ElideRight }
                    Text { Layout.fillWidth: true; text: Hub.player?.trackArtist || ""; color: Theme.fgMuted; font.family: Theme.fontFamily; font.pixelSize: Theme.sz(8); elide: Text.ElideRight }
                }
                Row {
                    spacing: 2
                    Repeater {
                        model: [
                            { icon: "media-skip-backward-symbolic", p: false, fn: () => Hub.player?.previous() },
                            { icon: (Hub.player?.isPlaying ?? false) ? "media-playback-pause-symbolic" : "media-playback-start-symbolic", p: true, fn: () => Hub.player?.togglePlaying() },
                            { icon: "media-skip-forward-symbolic", p: false, fn: () => Hub.player?.next() }
                        ]
                        delegate: Rectangle {
                            required property var modelData
                            width: modelData.p ? Theme.px(26) : Theme.px(20); height: width; radius: width / 2; anchors.verticalCenter: parent.verticalCenter
                            color: modelData.p ? Theme.primary : (mm.containsMouse ? Theme.hoverBg : "transparent")
                            SysIcon { anchors.centerIn: parent; name: modelData.icon; size: 10; color: modelData.p ? Theme.primaryText : Theme.fg }
                            MouseArea { id: mm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: modelData.fn() }
                        }
                    }
                }
            }

            RowLayout {
                visible: mc.mediaLen > 0
                Layout.fillWidth: true; spacing: 6
                Text { text: mc.fmtTime(mc.mediaPos); color: Theme.fgMuted; font.family: Theme.fontFamily; font.pixelSize: Theme.sz(7) }
                Rectangle {
                    Layout.fillWidth: true; Layout.preferredHeight: 4; radius: 2; color: Theme.hoverBg
                    Rectangle {
                        width: parent.width * Math.max(0, Math.min(1, mc.mediaPos / Math.max(1, mc.mediaLen)))
                        height: parent.height; radius: 2; color: Theme.primary
                    }
                    MouseArea {
                        anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor
                        onClicked: m => {
                            if (Hub.player && Hub.player.canSeek && mc.mediaLen > 0) {
                                const pos = Math.max(0, Math.min(1, m.x / width)) * mc.mediaLen;
                                Hub.player.position = pos;
                                mc.mediaPos = pos;
                            }
                        }
                    }
                }
                Text { text: mc.fmtTime(mc.mediaLen); color: Theme.fgMuted; font.family: Theme.fontFamily; font.pixelSize: Theme.sz(7) }
            }

            Repeater {
                model: {
                    const out = [];
                    const ns = Pipewire.nodes.values;
                    for (let i = 0; i < ns.length; i++) {
                        const n = ns[i];
                        if (n && n.isStream && n.audio && !n.isSink) out.push(n);
                    }
                    return out.slice(0, 3);
                }
                delegate: RowLayout {
                    required property PwNode modelData
                    Layout.fillWidth: true; spacing: 6
                    PwObjectTracker { objects: [modelData] }
                    Text { Layout.preferredWidth: 72; text: modelData.nickname || modelData.name || "App"; color: Theme.fgDim; font.family: Theme.fontFamily; font.pixelSize: Theme.sz(8); elide: Text.ElideRight }
                    Rectangle {
                        Layout.fillWidth: true; Layout.preferredHeight: 4; radius: 2; color: Theme.hoverBg
                        Rectangle {
                            width: parent.width * Math.max(0, Math.min(1, modelData.audio ? modelData.audio.volume : 0))
                            height: parent.height; radius: 2; color: Theme.secondary
                        }
                        MouseArea {
                            anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor
                            onPressed: m => { if (modelData.audio) modelData.audio.volume = Math.max(0, Math.min(1, m.x / width)); }
                            onPositionChanged: m => { if (pressed && modelData.audio) modelData.audio.volume = Math.max(0, Math.min(1, m.x / width)); }
                        }
                    }
                    Text { width: 24; horizontalAlignment: Text.AlignRight; text: Math.round((modelData.audio ? modelData.audio.volume : 0) * 100) + "%"; color: Theme.fgMuted; font.family: Theme.fontFamily; font.pixelSize: Theme.sz(7) }
                }
            }
        }
    }

    // Quick Capture Modes Strip (only when Shot is toggled)
    RowLayout {
        visible: root.showShotModes
        Layout.fillWidth: true
        spacing: Theme.px(5)
        Repeater {
            model: [
                { label: "Region", mode: "region" },
                { label: "Window", mode: "window" },
                { label: "Full Screen", mode: "full" }
            ]
            delegate: Rectangle {
                required property var modelData
                Layout.fillWidth: true
                Layout.preferredHeight: Theme.px(23)
                radius: height / 2
                color: sm.containsMouse ? Theme.primary : Theme.cardBg
                scale: sm.pressed ? 0.96 : 1.0
                Behavior on color { ColorAnimation { duration: Hub.animFast } }
                Behavior on scale { NumberAnimation { duration: Hub.animFast; easing.type: Hub.animEase } }
                Text {
                    anchors.centerIn: parent
                    text: modelData.label
                    color: sm.containsMouse ? Theme.primaryText : Theme.fgDim
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.sz(8)
                    font.weight: Font.Medium
                }
                MouseArea {
                    id: sm
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: { root.showShotModes = false; Hub.close(); Hub.run("sleep 0.14 && velvet-shot " + modelData.mode); }
                }
            }
        }
    }

    // ---- Compact Utility Bar (Theme Mode + Night Light + Shot + Pick, just above dock tabs) ----
    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.px(5)

        Repeater {
            model: [
                {
                    // One cycling button; the color shows the active mode
                    icon: Hub.themeMode === "light" ? "weather-clear-symbolic" : (Hub.themeMode === "dark" ? "weather-clear-night-symbolic" : "emblem-system-symbolic"),
                    label: Hub.themeMode === "light" ? "Light" : (Hub.themeMode === "dark" ? "Dark" : "Auto"),
                    on: true,
                    bgCol: Hub.themeMode === "light" ? "#f2c96d" : (Hub.themeMode === "dark" ? "#8f8cf5" : "#7fd3a8"),
                    fgCol: Hub.themeMode === "light" ? "#2a2205" : (Hub.themeMode === "dark" ? "#14102e" : "#0d2418"),
                    fn: () => Hub.cycleThemeMode()
                },
                {
                    icon: "weather-clear-night-symbolic",
                    label: "Night",
                    on: Hub.nightLight,
                    fn: () => Hub.toggleNightLight()
                },
                {
                    icon: "input-gaming-symbolic",
                    label: "Game",
                    on: Hub.gameMode,
                    fn: () => Hub.toggleGameMode()
                },
                {
                    icon: "camera-photo-symbolic",
                    label: "Shot",
                    on: root.showShotModes,
                    fn: () => { const n = !root.showShotModes; root.closeDrawers(); root.showShotModes = n; }
                },
                {
                    icon: "color-select-symbolic",
                    label: "Pick",
                    on: false,
                    fn: () => { Hub.close(); Hub.run("sleep 0.12 && hyprpicker -a"); }
                }
            ]
            delegate: Rectangle {
                id: chip
                required property var modelData
                readonly property color onBg: modelData.bgCol !== undefined ? modelData.bgCol : Theme.primary
                readonly property color onFg: modelData.fgCol !== undefined ? modelData.fgCol : Theme.primaryText
                readonly property bool themed: modelData.bgCol !== undefined
                property real popScale: 1.0
                Layout.fillWidth: true
                Layout.preferredHeight: Theme.px(25)
                radius: height / 2
                color: modelData.on ? onBg : (um.containsMouse ? Theme.hoverBg : Theme.cardBg)
                scale: popScale * (um.pressed ? 0.94 : 1.0)
                Behavior on color { ColorAnimation { duration: Hub.animFast; easing.type: Easing.OutCubic } }
                Behavior on scale { NumberAnimation { duration: Hub.animFast; easing.type: Hub.animEase } }

                // Small pop each time the mode changes
                Connections {
                    target: Hub
                    function onThemeModeChanged() { if (chip.themed) popAnim.restart(); }
                }
                SequentialAnimation {
                    id: popAnim
                    NumberAnimation { target: chip; property: "popScale"; from: 1.0; to: 0.9; duration: Hub.isInstant ? 1 : 70; easing.type: Easing.OutCubic }
                    NumberAnimation { target: chip; property: "popScale"; from: 0.9; to: 1.0; duration: Hub.isInstant ? 1 : 220; easing.type: Easing.OutBack; easing.overshoot: 2.1 }
                }

                Row {
                    anchors.centerIn: parent
                    spacing: Theme.px(4)
                    SysIcon {
                        name: modelData.icon; size: 10
                        color: modelData.on ? onFg : Theme.primary
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    Text {
                        text: modelData.label
                        color: modelData.on ? onFg : Theme.fgDim
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.sz(9)
                        font.weight: modelData.on ? Font.Bold : Font.Medium
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }
                MouseArea {
                    id: um
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: modelData.fn()
                }
            }
        }
    }
}
