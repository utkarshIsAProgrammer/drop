import QtQuick
import QtQuick.Layouts
import "EmojiData.js" as EmojiData

ColumnLayout {
    id: root
    width: parent ? parent.width : 420
    spacing: 8
    focus: true

    property string q: ""
    property string cat: "All"
    property int sel: 0
    readonly property var cats: ["All", "Smileys", "People", "Nature", "Food", "Activity", "Travel", "Objects", "Symbols", "Flags"]

    readonly property var allEmojis: EmojiData.allEmojis

    readonly property var items: {
        const lq = q.trim().toLowerCase();
        if (!lq) return cat === "All" ? allEmojis : allEmojis.filter(x => x.c === cat);
        const exact = [], prefix = [], word = [], sub = [];
        const terms = lq.split(/\s+/);
        for (let i = 0; i < allEmojis.length; i++) {
            const x = allEmojis[i];
            if (cat !== "All" && x.c !== cat) continue;
            if (x.e === lq) { exact.push(x); continue; }
            const k = x.k;
            let ok = true;
            for (let t = 0; t < terms.length; t++) {
                if (k.indexOf(terms[t]) < 0 && x.c.toLowerCase().indexOf(terms[t]) < 0) { ok = false; break; }
            }
            if (!ok) continue;
            if (k.indexOf(lq) === 0) prefix.push(x);
            else if (k.indexOf(" " + lq) >= 0) word.push(x);
            else sub.push(x);
        }
        return exact.concat(prefix, word, sub);
    }

    readonly property int cols: Math.max(1, Math.floor(gv.width / Theme.px(44)))

    function pick(item) {
        if (!item) return;
        Hub.run("printf '%s' " + JSON.stringify(item.e) + " | wl-copy");
        Hub.showOsd("face-smile-symbolic", "Copied " + item.e, -1);
        Hub.close();
    }

    function move(d) {
        if (!items.length) return;
        sel = (sel + d + items.length) % items.length;
        gv.positionViewAtIndex(sel, GridView.Contain);
        gv.targetY = gv.contentY;
    }

    function cycleCat(d) {
        const i = cats.indexOf(cat);
        cat = cats[(i + d + cats.length) % cats.length];
        sel = 0;
        gv.targetY = 0;
        gv.positionViewAtBeginning();
    }

    Component.onCompleted: Qt.callLater(() => inp.forceActiveFocus())
    onActiveFocusChanged: if (activeFocus) inp.forceActiveFocus()
    Connections {
        target: Hub
        function onOpenChanged() { if (!Hub.open) inp.text = ""; }
    }

    // Category bar
    Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: Theme.px(28)
        radius: height / 2
        color: Theme.cardBg

        RowLayout {
            anchors.fill: parent
            anchors.margins: 3
            spacing: 2
            Repeater {
                model: root.cats
                delegate: Rectangle {
                    required property string modelData
                    readonly property bool act: root.cat === modelData
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: height / 2
                    color: act ? Theme.primary : (cm.containsMouse ? Theme.hoverBg : "transparent")
                    Behavior on color { ColorAnimation { duration: Hub.animFast } }
                    Text {
                        anchors.centerIn: parent
                        anchors.leftMargin: 2; anchors.rightMargin: 2
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideRight
                        text: modelData
                        color: act ? Theme.primaryText : Theme.fgDim
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.sz(8)
                        font.weight: act ? Font.DemiBold : Font.Normal
                    }
                    MouseArea {
                        id: cm
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: { root.cat = modelData; root.sel = 0; gv.targetY = 0; gv.positionViewAtBeginning(); inp.forceActiveFocus(); }
                    }
                }
            }
        }
    }

    // Search bar
    Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: Theme.px(30)
        radius: height / 2
        color: Theme.cardBg

        RowLayout {
            anchors.fill: parent; anchors.leftMargin: 11; anchors.rightMargin: 11; spacing: 7
            SysIcon { name: "face-smile-symbolic"; size: 12; color: Theme.primary }
            TextInput {
                id: inp
                Layout.fillWidth: true
                color: Theme.fg
                font.family: Theme.fontFamily
                font.pixelSize: Theme.sz(10)
                clip: true
                focus: true
                onTextChanged: { root.q = text; root.sel = 0; gv.targetY = 0; gv.positionViewAtBeginning(); }
                Keys.onUpPressed: root.move(-root.cols)
                Keys.onDownPressed: root.move(root.cols)
                Keys.onLeftPressed: e => { if (!inp.text) { root.move(-1); e.accepted = true; } }
                Keys.onRightPressed: e => { if (!inp.text) { root.move(1); e.accepted = true; } }
                Keys.onReturnPressed: if (root.items.length) root.pick(root.items[root.sel])
                Keys.onEnterPressed: if (root.items.length) root.pick(root.items[root.sel])
                Keys.onEscapePressed: Hub.close()
                Keys.onTabPressed: e => { Hub.cycleTab(1); e.accepted = true; }
                Keys.onBacktabPressed: e => { Hub.cycleTab(-1); e.accepted = true; }
                Keys.onPressed: e => {
                    if ((e.modifiers & Qt.ControlModifier) && e.key === Qt.Key_J) { root.move(root.cols); e.accepted = true; }
                    else if ((e.modifiers & Qt.ControlModifier) && e.key === Qt.Key_K) { root.move(-root.cols); e.accepted = true; }
                    else if ((e.modifiers & Qt.ControlModifier) && e.key === Qt.Key_H) { root.move(-1); e.accepted = true; }
                    else if ((e.modifiers & Qt.ControlModifier) && e.key === Qt.Key_L) { root.move(1); e.accepted = true; }
                    else if (e.key === Qt.Key_BracketLeft) { root.cycleCat(-1); e.accepted = true; }
                    else if (e.key === Qt.Key_BracketRight) { root.cycleCat(1); e.accepted = true; }
                }
                Text { anchors.verticalCenter: parent.verticalCenter; visible: !inp.text; text: "Search emoji…"; color: Theme.fgMuted; font.family: Theme.fontFamily; font.pixelSize: Theme.sz(10) }
            }
            Text { text: root.items.length; color: Theme.fgMuted; font.family: Theme.fontFamily; font.pixelSize: Theme.sz(8) }
        }
    }

    // Empty state
    Item {
        visible: root.items.length === 0
        Layout.fillWidth: true
        Layout.preferredHeight: Theme.px(110)
        Text {
            anchors.centerIn: parent
            text: "No matching emojis"
            color: Theme.fgMuted
            font.family: Theme.fontFamily
            font.pixelSize: Theme.sz(10)
        }
    }

    // Mobile-style Emoji Grid
    GridView {
        id: gv
        visible: root.items.length > 0
        Layout.fillWidth: true
        Layout.preferredHeight: Theme.px(210)
        clip: true
        cellWidth: width / Math.max(1, Math.floor(width / Theme.px(44)))
        cellHeight: Theme.px(42)
        interactive: true
        boundsBehavior: Flickable.StopAtBounds
        property real targetY: 0
        onMovementEnded: targetY = contentY
        Behavior on contentY {
            enabled: !gv.dragging && !Hub.isInstant
            NumberAnimation {
                duration: Hub.animScrollDur
                easing.type: Hub.animScrollEase
                easing.overshoot: 0.75
            }
        }
        WheelHandler {
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: e => {
                const maxY = Math.max(0, gv.contentHeight - gv.height);
                gv.targetY = Math.max(0, Math.min(maxY, gv.targetY - e.angleDelta.y * 0.85));
                gv.contentY = gv.targetY;
            }
        }
        model: root.items
        onCountChanged: if (!Hub.isInstant) gridPop.restart()
        SequentialAnimation {
            id: gridPop
            NumberAnimation { target: gv; property: "opacity"; to: 0.35; duration: 1 }
            NumberAnimation { target: gv; property: "opacity"; to: 1.0; duration: Hub.animFast; easing.type: Easing.OutCubic }
        }
        delegate: Item {
            required property var modelData
            required property int index
            readonly property bool active: index === root.sel
            width: gv.cellWidth
            height: gv.cellHeight

            Rectangle {
                anchors.fill: parent
                anchors.margins: 2
                radius: Theme.rItem
                color: active ? Theme.hoverBg : (em.containsMouse ? Theme.activeBg : "transparent")
                scale: em.pressed ? 0.88 : (active || em.containsMouse ? 1.06 : 1.0)
                Behavior on color { ColorAnimation { duration: Hub.animFast } }
                Behavior on scale { NumberAnimation { duration: Hub.animFast; easing.type: Hub.animEase; easing.overshoot: Hub.animOver } }

                Text {
                    anchors.centerIn: parent
                    text: modelData.e
                    font.pixelSize: Theme.sz(19)
                }

                MouseArea {
                    id: em
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onEntered: root.sel = index
                    onClicked: root.pick(modelData)
                }
            }
        }
    }
}
