import QtQuick
import Quickshell
import Quickshell.Wayland

// Temporary preview shell for LockView (run with: quickshell -p ~/.config/quickshell/LockPreview.qml)
ShellRoot {
    PanelWindow {
        anchors { top: true; left: true; right: true; bottom: true }
        color: "transparent"
        LockView { anchors.fill: parent; preview: true }
    }
}
