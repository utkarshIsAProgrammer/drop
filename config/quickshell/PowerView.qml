import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: root
    width: parent ? parent.width : 340
    spacing: 6
    focus: true

    property int sel: 0
    property int confirmIdx: -1
    property bool ready: false
    Timer { id: animReady; interval: 60; onTriggered: root.ready = true }
    Timer { id: confirmTimer; interval: 3000; onTriggered: root.confirmIdx = -1 }

    readonly property var actions: [
        { icon: "system-lock-screen-symbolic",  label: "Lock",      cmd: "hyprlock",                           danger: false, confirm: false },
        { icon: "weather-clear-night-symbolic", label: "Sleep",     cmd: "systemctl suspend",                  danger: false, confirm: false },
        { icon: "system-log-out-symbolic",      label: "Exit",      cmd: "hyprctl dispatch 'hl.dsp.exit()'", danger: false, confirm: true },
        { icon: "system-reboot-symbolic",       label: "Reboot",    cmd: "systemctl reboot",                   danger: false, confirm: true },
        { icon: "system-shutdown-symbolic",     label: "Power Off", cmd: "systemctl poweroff",                 danger: true,  confirm: true }
    ]

    // Shortest signed distance between two carousel slots (wraps like the wallpapers ring)
    function ringOffset(i, cur, n) {
        let d = i - cur;
        if (n > 2) {
            if (d > n / 2) d -= n;
            if (d < -n / 2) d += n;
        }
        return d;
    }

    function trigger(idx) {
        const a = actions[idx];
        if (!a) return;
        sel = idx;
        if (a.confirm && confirmIdx !== idx) {
            confirmIdx = idx;
            confirmTimer.restart();
            return;
        }
        confirmIdx = -1;
        Hub.close();
        Hub.run(a.cmd);
    }

    Component.onCompleted: {
        Qt.callLater(() => forceActiveFocus());
        if (Hub.isInstant) root.ready = true;
        else animReady.restart();
    }
    Keys.onLeftPressed: sel = (sel + actions.length - 1) % actions.length
    Keys.onRightPressed: sel = (sel + 1) % actions.length
    Keys.onUpPressed: sel = (sel + actions.length - 1) % actions.length
    Keys.onDownPressed: sel = (sel + 1) % actions.length
    Keys.onReturnPressed: trigger(sel)
    Keys.onEnterPressed: trigger(sel)
    Keys.onSpacePressed: trigger(sel)
    Keys.onEscapePressed: { if (confirmIdx >= 0) confirmIdx = -1; else Hub.close(); }
    Keys.onTabPressed: e => { Hub.cycleTab(1); e.accepted = true; }
    Keys.onBacktabPressed: e => { Hub.cycleTab(-1); e.accepted = true; }
    Keys.onPressed: e => {
        if (e.key === Qt.Key_H || e.key === Qt.Key_K) { sel = (sel + actions.length - 1) % actions.length; e.accepted = true; }
        else if (e.key === Qt.Key_L && (e.modifiers & Qt.ShiftModifier)) { trigger(0); e.accepted = true; }
        else if (e.key === Qt.Key_L || e.key === Qt.Key_J) { sel = (sel + 1) % actions.length; e.accepted = true; }
        else if (e.key >= Qt.Key_1 && e.key <= Qt.Key_5) { trigger(e.key - Qt.Key_1); e.accepted = true; }
    }

    // ---- Carousel stage (same coverflow motion as the wallpaper selector) ----
    Item {
        id: stage
        Layout.fillWidth: true
        Layout.preferredHeight: Theme.px(96)

        readonly property real cardW: Theme.px(92)
        readonly property real cardH: Theme.px(88)
        readonly property int n: root.actions.length

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.NoButton
            property real accum: 0
            onWheel: w => {
                accum += w.angleDelta.y !== 0 ? w.angleDelta.y : w.angleDelta.x;
                if (accum >= 90) { root.sel = (root.sel + stage.n - 1) % stage.n; accum = 0; }
                else if (accum <= -90) { root.sel = (root.sel + 1) % stage.n; accum = 0; }
            }
        }

        Repeater {
            model: root.actions
            delegate: Item {
                id: card
                required property var modelData
                required property int index

                readonly property int off: root.ringOffset(index, root.sel, stage.n)
                readonly property int absOff: Math.abs(off)
                readonly property bool isCenter: off === 0
                readonly property bool armed: index === root.confirmIdx

                width: stage.cardW
                height: stage.cardH
                anchors.verticalCenter: parent.verticalCenter
                x: (stage.width - width) * 0.5 + off * Theme.px(96)
                scale: isCenter ? 1.0 : (absOff === 1 ? 0.76 : 0.54)
                opacity: isCenter ? 1.0 : (absOff === 1 ? 0.78 : 0.0)
                z: 10 - absOff
                visible: absOff <= 1 || opacity > 0.01

                Behavior on x       { enabled: root.ready; NumberAnimation { duration: Hub.isInstant ? 1 : (Hub.animDur + 80); easing.type: Hub.animEase; easing.overshoot: Hub.animOver } }
                Behavior on scale   { enabled: root.ready; NumberAnimation { duration: Hub.isInstant ? 1 : (Hub.animDur + 80); easing.type: Hub.animEase; easing.overshoot: Hub.animOver } }
                Behavior on opacity { enabled: root.ready; NumberAnimation { duration: Hub.isInstant ? 1 : Hub.animFast; easing.type: Easing.OutCubic } }

                Rectangle {
                    id: face
                    anchors.fill: parent
                    radius: Theme.rCard
                    color: card.armed
                        ? Theme.error
                        : (card.modelData.danger
                            ? Qt.rgba(Theme.error.r, Theme.error.g, Theme.error.b, 0.18)
                            : Theme.cardBg)
                    scale: pma.pressed ? 0.95 : (card.isCenter ? 1.0 : 0.98)
                    Behavior on color { ColorAnimation { duration: Hub.animFast } }
                    Behavior on scale { NumberAnimation { duration: Hub.animFast; easing.type: Hub.animEase; easing.overshoot: Hub.animOver } }

                    Column {
                        anchors.centerIn: parent
                        spacing: Theme.px(4)

                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: Theme.px(32)
                            height: Theme.px(32)
                            radius: height / 2
                            scale: card.armed ? 1.12 : (card.isCenter || pma.containsMouse ? 1.06 : 1.0)
                            color: card.armed
                                ? Qt.rgba(Theme.primaryText.r, Theme.primaryText.g, Theme.primaryText.b, 0.16)
                                : (card.modelData.danger
                                    ? Qt.rgba(Theme.error.r, Theme.error.g, Theme.error.b, 0.16)
                                    : (card.isCenter ? Theme.activeBg : Theme.hoverBg))
                            Behavior on color { ColorAnimation { duration: Hub.animFast } }
                            Behavior on scale { NumberAnimation { duration: Hub.animFast; easing.type: Hub.animEase; easing.overshoot: Hub.animOver } }

                            SysIcon {
                                anchors.centerIn: parent
                                name: card.modelData.icon
                                size: 14
                                color: card.armed ? Theme.primaryText : (card.modelData.danger ? Theme.error : (card.isCenter ? Theme.primary : Theme.fg))
                            }
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: card.armed ? "Confirm?" : card.modelData.label
                            color: card.armed ? Theme.primaryText : (card.modelData.danger ? Theme.error : (card.isCenter ? Theme.fg : Theme.fgDim))
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.sz(9)
                            font.weight: (card.isCenter || card.armed) ? Font.Bold : Font.DemiBold
                        }
                    }

                    MouseArea {
                        id: pma
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (card.isCenter) root.trigger(card.index);
                            else root.sel = card.index;
                        }
                    }
                }
            }
        }
    }

    // Morphing pagination dots
    Row {
        Layout.alignment: Qt.AlignHCenter
        spacing: 5
        Repeater {
            model: root.actions.length
            delegate: Rectangle {
                required property int index
                readonly property bool act: index === root.sel
                height: 4
                width: act ? 16 : 4
                radius: 2
                y: -2
                color: act ? Theme.primary : Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.22)
                Behavior on width { NumberAnimation { duration: Hub.animDur; easing.type: Hub.animEase; easing.overshoot: Hub.animOver } }
                Behavior on color { ColorAnimation { duration: Hub.animFast } }
                MouseArea {
                    anchors.fill: parent
                    anchors.margins: -4
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.sel = index
                }
            }
        }
    }
}
