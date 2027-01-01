import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: root
    width: parent ? parent.width : 440
    spacing: 8
    focus: true

    property string q: ""
    property string cat: "All"
    property int sel: 0
    readonly property var cats: ["All", "Text", "Links", "Colors", "Images"]

    function classify(txt) {
        const s = txt.trim();
        if (s.startsWith("[[ binary data")) return { kind: "img", cat: "Images", tag: "IMG", icon: "image-x-generic-symbolic", swatch: "", label: "Copied image" };
        if (/^#([0-9a-fA-F]{3}|[0-9a-fA-F]{6}|[0-9a-fA-F]{8})$/.test(s)) return { kind: "hex", cat: "Colors", tag: "HEX", icon: "color-select-symbolic", swatch: s, label: s.toUpperCase() };
        if (/^https?:\/\/\S+$/i.test(s)) {
            const dom = s.replace(/^https?:\/\/(www\.)?/i, "").split("/")[0];
            return { kind: "url", cat: "Links", tag: "URL", icon: "insert-link-symbolic", swatch: "", label: dom };
        }
        return { kind: "txt", cat: "Text", tag: "TXT", icon: "text-x-generic-symbolic", swatch: "", label: s.replace(/\s+/g, " ") };
    }

    readonly property var items: {
        const lq = q.trim().toLowerCase();
        const out = [];
        for (let i = 0; i < Hub.clips.length; i++) {
            const x = Hub.clips[i];
            if (lq && x.text.toLowerCase().indexOf(lq) < 0) continue;
            const meta = classify(x.text);
            if (cat !== "All" && meta.cat !== cat) continue;
            out.push({ raw: x.raw, text: x.text, idx: i + 1, meta: meta });
        }
        return out;
    }

    function move(d) { if (!items.length) return; sel = (sel + d + items.length) % items.length; lv.positionViewAtIndex(sel, ListView.Contain); lv.targetY = lv.contentY; }
    function cycleCat(d) { const i = cats.indexOf(cat); cat = cats[(i + d + cats.length) % cats.length]; sel = 0; lv.targetY = 0; lv.positionViewAtBeginning(); }
    Component.onCompleted: Qt.callLater(() => inp.forceActiveFocus())
    onActiveFocusChanged: if (activeFocus) inp.forceActiveFocus()
    Connections {
        target: Hub
        function onOpenChanged() { if (!Hub.open) inp.text = ""; }
    }

    // Category filter bar
    Rectangle {
        Layout.fillWidth: true; Layout.preferredHeight: Theme.px(28); radius: height / 2; color: Theme.cardBg
        RowLayout {
            anchors.fill: parent; anchors.margins: 3; spacing: 2
            Repeater {
                model: root.cats
                delegate: Rectangle {
                    required property string modelData
                    readonly property bool act: root.cat === modelData
                    Layout.fillWidth: true; Layout.fillHeight: true; radius: height / 2
                    color: act ? Theme.primary : (cm2.containsMouse ? Theme.hoverBg : "transparent")
                    Behavior on color { ColorAnimation { duration: Hub.animFast } }
                    Text { anchors.centerIn: parent; text: modelData; color: act ? Theme.primaryText : Theme.fgDim; font.family: Theme.fontFamily; font.pixelSize: Theme.sz(9); font.weight: act ? Font.DemiBold : Font.Normal }
                    MouseArea { id: cm2; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { root.cat = modelData; root.sel = 0; inp.forceActiveFocus(); } }
                }
            }
        }
    }

    // Search + count + wipe
    RowLayout {
        Layout.fillWidth: true; spacing: 6
        Rectangle {
            Layout.fillWidth: true; Layout.preferredHeight: Theme.px(30); radius: height / 2; color: Theme.cardBg
            RowLayout {
                anchors.fill: parent; anchors.leftMargin: 11; anchors.rightMargin: 11; spacing: 7
                SysIcon { name: "system-search-symbolic"; size: 11; color: Theme.primary }
                TextInput {
                    id: inp; Layout.fillWidth: true; color: Theme.fg; font.family: Theme.fontFamily; font.pixelSize: Theme.sz(10); clip: true; focus: true
                    Component.onCompleted: { Hub.refreshClip(); Qt.callLater(() => forceActiveFocus()); }
                    onTextChanged: { root.q = text; root.sel = 0; lv.targetY = 0; lv.positionViewAtBeginning(); }
                    Keys.onUpPressed: root.move(-1)
                    Keys.onDownPressed: root.move(1)
                    Keys.onLeftPressed: e => { if (!inp.text) { root.cycleCat(-1); e.accepted = true; } }
                    Keys.onRightPressed: e => { if (!inp.text) { root.cycleCat(1); e.accepted = true; } }
                    Keys.onReturnPressed: if (root.items.length) Hub.copyClip(root.items[root.sel].raw)
                    Keys.onEnterPressed: if (root.items.length) Hub.copyClip(root.items[root.sel].raw)
                    Keys.onEscapePressed: Hub.close()
                    Keys.onTabPressed: e => { Hub.cycleTab(1); e.accepted = true; }
                    Keys.onBacktabPressed: e => { Hub.cycleTab(-1); e.accepted = true; }
                    Keys.onDeletePressed: e => { if (e.modifiers & Qt.ControlModifier) { Hub.wipeClip(); e.accepted = true; } }
                    Keys.onPressed: e => {
                        if ((e.modifiers & Qt.ControlModifier) && e.key === Qt.Key_J) { root.move(1); e.accepted = true; }
                        else if ((e.modifiers & Qt.ControlModifier) && e.key === Qt.Key_K) { root.move(-1); e.accepted = true; }
                        else if (e.key === Qt.Key_PageDown) { root.move(4); e.accepted = true; }
                        else if (e.key === Qt.Key_PageUp) { root.move(-4); e.accepted = true; }
                    }
                    Text { anchors.verticalCenter: parent.verticalCenter; visible: !inp.text; text: "Search…"; color: Theme.fgMuted; font.family: Theme.fontFamily; font.pixelSize: Theme.sz(10) }
                }
                Text { text: root.items.length; color: Theme.fgMuted; font.family: Theme.fontFamily; font.pixelSize: Theme.sz(8) }
            }
        }
        Rectangle {
            width: Theme.px(30); height: Theme.px(30); radius: height / 2; color: wm.containsMouse ? Qt.rgba(Theme.error.r, Theme.error.g, Theme.error.b, 0.22) : Theme.cardBg
            Behavior on color { ColorAnimation { duration: Hub.animFast } }
            SysIcon { anchors.centerIn: parent; name: "edit-delete-symbolic"; size: 12; color: wm.containsMouse ? Theme.error : Theme.fgDim }
            MouseArea { id: wm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Hub.wipeClip() }
        }
    }

    // Empty state
    Item {
        visible: root.items.length === 0
        Layout.fillWidth: true; Layout.preferredHeight: Theme.px(96)
        Column {
            anchors.centerIn: parent; spacing: 4
            SysIcon { anchors.horizontalCenter: parent.horizontalCenter; name: "edit-paste-symbolic"; size: 18; color: Theme.fgMuted }
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: "Clipboard empty"; color: Theme.fgDim; font.family: Theme.fontFamily; font.pixelSize: Theme.sz(10); font.weight: Font.Medium }
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: "Colors, links, images & text appear here"; color: Theme.fgMuted; font.family: Theme.fontFamily; font.pixelSize: Theme.sz(8) }
        }
    }

    // Smart Rich Clipboard Cards
    ListView {
        id: lv; visible: root.items.length > 0
        Layout.fillWidth: true; Layout.preferredHeight: Math.min(Theme.px(220), Math.max(Theme.px(40), contentHeight))
        clip: true; spacing: Theme.px(4); boundsBehavior: Flickable.StopAtBounds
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
            required property var modelData; required property int index
            readonly property bool active: index === root.sel
            width: lv.width; height: Theme.px(40); radius: Theme.rItem
            color: active ? Theme.hoverBg : (cm.containsMouse ? Theme.activeBg : "transparent")
            scale: cm.pressed ? 0.985 : 1.0
            Behavior on scale { NumberAnimation { duration: Hub.animFast; easing.type: Hub.animEase } }

            RowLayout {
                anchors.fill: parent; anchors.leftMargin: 9; anchors.rightMargin: 10; spacing: 9

                // Live HEX Color Swatch OR Smart Icon Badge
                Rectangle {
                    Layout.preferredWidth: Theme.px(24); Layout.preferredHeight: Theme.px(24); radius: Theme.rChip
                    color: modelData.meta.swatch ? modelData.meta.swatch : Theme.hoverBg
                    SysIcon {
                        visible: !modelData.meta.swatch; anchors.centerIn: parent
                        name: modelData.meta.icon; size: 12
                        color: modelData.meta.kind === "url" ? Theme.primary : (modelData.meta.kind === "img" ? Theme.tertiary : Theme.fgDim)
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true; spacing: 1
                    Text {
                        Layout.fillWidth: true; text: modelData.meta.label
                        color: active ? Theme.fg : Theme.fgDim
                        font.family: Theme.fontFamily; font.pixelSize: Theme.sz(10); font.weight: active ? Font.Medium : Font.Normal
                        elide: Text.ElideRight
                    }
                    Text {
                        visible: modelData.meta.kind === "url"
                        Layout.fillWidth: true; text: modelData.text.replace(/\s+/g, " ")
                        color: Theme.fgMuted; font.family: Theme.fontFamily; font.pixelSize: Theme.sz(8)
                        elide: Text.ElideRight
                    }
                }

                // Micro Type Badge
                Rectangle {
                    implicitWidth: tg.implicitWidth + Theme.px(12); height: Theme.px(17); radius: Theme.px(8.5)
                    color: modelData.meta.kind === "hex" ? Qt.rgba(Theme.ok.r, Theme.ok.g, Theme.ok.b, 0.18)
                         : (modelData.meta.kind === "url" ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.18)
                         : (modelData.meta.kind === "img" ? Qt.rgba(Theme.tertiary.r, Theme.tertiary.g, Theme.tertiary.b, 0.18) : Theme.hoverBg))
                    Text {
                        id: tg; anchors.centerIn: parent; text: modelData.meta.tag
                        color: modelData.meta.kind === "hex" ? Theme.ok : (modelData.meta.kind === "url" ? Theme.primary : (modelData.meta.kind === "img" ? Theme.tertiary : Theme.fgMuted))
                        font.family: Theme.fontFamily; font.pixelSize: Theme.sz(7); font.weight: Font.Bold
                    }
                }
            }
            MouseArea { id: cm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onEntered: root.sel = index; onClicked: Hub.copyClip(modelData.raw) }
        }
    }
}
