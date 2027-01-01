import QtQuick
import QtQuick.Layouts

// PillItem — a pill-bar item that smoothly reveals/collapses instead of popping.
// Put the real content inside; set `shown` to the visibility rule.
Item {
    id: root
    property bool shown: true
    // Smooth horizontal gap contributed to a parent RowLayout (use spacing: 0 on the row)
    property real gap: 0
    property real leftGap: gap * 0.5
    property real rightGap: gap * 0.5

    // 0 = collapsed, 1 = fully shown (animated, honours the active animation style)
    property real reveal: shown ? 1 : 0
    Behavior on reveal {
        NumberAnimation {
            duration: root.shown ? Hub.animReveal : Math.max(1, Math.round(Hub.animReveal * 0.80))
            easing.type: Hub.animCurveType
            easing.bezierCurve: root.shown ? Hub.animCurve : Hub.animCloseCurve
            easing.overshoot: Hub.animOver
        }
    }

    clip: true
    Layout.alignment: Qt.AlignVCenter
    Layout.leftMargin: leftGap * Math.max(0, reveal)
    Layout.rightMargin: rightGap * Math.max(0, reveal)
    implicitWidth: Math.max(0, inner.implicitWidth * Math.max(0, Math.min(1.06, reveal)))
    implicitHeight: inner.implicitHeight
    // Fade in right after a sliver opens; fade out cleanly before clipping eats glyphs
    opacity: Math.max(0, Math.min(1, (reveal - 0.08) / 0.72))
    visible: reveal > 0.004
    scale: 0.92 + 0.08 * Math.min(1.04, Math.max(0, reveal))
    transformOrigin: Item.Center

    default property alias content: inner.data

    Item {
        id: inner
        anchors.verticalCenter: parent.verticalCenter
        anchors.horizontalCenter: parent.horizontalCenter
        readonly property Item child: children.length > 0 ? children[0] : null
        implicitWidth: child ? (child.implicitWidth > 0 ? child.implicitWidth : child.width) : 0
        implicitHeight: child ? (child.implicitHeight > 0 ? child.implicitHeight : child.height) : 0
    }
}
