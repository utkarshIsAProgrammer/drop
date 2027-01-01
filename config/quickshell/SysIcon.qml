import QtQuick
import QtQuick.Effects
import Quickshell

Item {
    id: root
    property string name: ""
    property int size: 13
    property color color: Theme.fg
    property bool symbolic: true
    readonly property int scaledSize: Theme.px(size)

    implicitWidth: scaledSize
    implicitHeight: scaledSize
    width: scaledSize
    height: scaledSize

    // Direct verified Adwaita symbolic SVG map (works regardless of QT_QPA_PLATFORMTHEME!)
    readonly property var svgMap: ({
        "avatar-default-symbolic": "file:///usr/share/icons/Adwaita/symbolic/status/avatar-default-symbolic.svg",
        "system-lock-screen-symbolic": "file:///usr/share/icons/Adwaita/symbolic/status/system-lock-screen-symbolic.svg",
        "system-shutdown-symbolic": "file:///usr/share/icons/Adwaita/symbolic/actions/system-shutdown-symbolic.svg",
        "system-reboot-symbolic": "file:///usr/share/icons/Adwaita/symbolic/actions/system-reboot-symbolic.svg",
        "system-log-out-symbolic": "file:///usr/share/icons/Adwaita/symbolic/actions/system-log-out-symbolic.svg",
        "weather-clear-night-symbolic": "file:///usr/share/icons/Adwaita/symbolic/status/weather-clear-night-symbolic.svg",
        "weather-clear-symbolic": "file:///usr/share/icons/Adwaita/symbolic/status/weather-clear-symbolic.svg",
        "window-close-symbolic": "file:///usr/share/icons/Adwaita/symbolic/ui/window-close-symbolic.svg",
        "view-restore-symbolic": "file:///usr/share/icons/Adwaita/symbolic/actions/view-restore-symbolic.svg",
        "system-search-symbolic": "file:///usr/share/icons/Adwaita/symbolic/actions/system-search-symbolic.svg",
        "pan-start-symbolic": "file:///usr/share/icons/Adwaita/symbolic/ui/pan-start-symbolic.svg",
        "pan-end-symbolic": "file:///usr/share/icons/Adwaita/symbolic/ui/pan-end-symbolic.svg",
        "pan-down-symbolic": "file:///usr/share/icons/Adwaita/symbolic/ui/pan-down-symbolic.svg",
        "view-refresh-symbolic": "file:///usr/share/icons/Adwaita/symbolic/actions/view-refresh-symbolic.svg",
        "camera-photo-symbolic": "file:///usr/share/icons/Adwaita/symbolic/devices/camera-photo-symbolic.svg",
        "color-select-symbolic": "file:///usr/share/icons/Adwaita/symbolic/actions/color-select-symbolic.svg",
        "folder-symbolic": "file:///usr/share/icons/Adwaita/symbolic/places/folder-symbolic.svg",
        "utilities-terminal-symbolic": "file:///usr/share/icons/Adwaita/symbolic/legacy/utilities-terminal-symbolic.svg",
        "display-brightness-symbolic": "file:///usr/share/icons/Adwaita/symbolic/status/display-brightness-symbolic.svg",
        "audio-volume-muted-symbolic": "file:///usr/share/icons/Adwaita/symbolic/status/audio-volume-muted-symbolic.svg",
        "audio-volume-low-symbolic": "file:///usr/share/icons/Adwaita/symbolic/status/audio-volume-low-symbolic.svg",
        "audio-volume-medium-symbolic": "file:///usr/share/icons/Adwaita/symbolic/status/audio-volume-medium-symbolic.svg",
        "audio-volume-high-symbolic": "file:///usr/share/icons/Adwaita/symbolic/status/audio-volume-high-symbolic.svg",
        "audio-x-generic-symbolic": "file:///usr/share/icons/Adwaita/symbolic/mimetypes/audio-x-generic-symbolic.svg",
        "media-skip-backward-symbolic": "file:///usr/share/icons/Adwaita/symbolic/actions/media-skip-backward-symbolic.svg",
        "media-playback-start-symbolic": "file:///usr/share/icons/Adwaita/symbolic/actions/media-playback-start-symbolic.svg",
        "media-playback-pause-symbolic": "file:///usr/share/icons/Adwaita/symbolic/actions/media-playback-pause-symbolic.svg",
        "media-skip-forward-symbolic": "file:///usr/share/icons/Adwaita/symbolic/actions/media-skip-forward-symbolic.svg",
        "network-wireless-disabled-symbolic": "file:///usr/share/icons/Adwaita/symbolic/status/network-wireless-disabled-symbolic.svg",
        "network-wireless-offline-symbolic": "file:///usr/share/icons/Adwaita/symbolic/status/network-wireless-offline-symbolic.svg",
        "network-wireless-signal-excellent-symbolic": "file:///usr/share/icons/Adwaita/symbolic/status/network-wireless-signal-excellent-symbolic.svg",
        "network-wireless-signal-good-symbolic": "file:///usr/share/icons/Adwaita/symbolic/status/network-wireless-signal-good-symbolic.svg",
        "network-wireless-signal-ok-symbolic": "file:///usr/share/icons/Adwaita/symbolic/status/network-wireless-signal-ok-symbolic.svg",
        "bluetooth-active-symbolic": "file:///usr/share/icons/Adwaita/symbolic/status/bluetooth-active-symbolic.svg",
        "bluetooth-disabled-symbolic": "file:///usr/share/icons/Adwaita/symbolic/status/bluetooth-disabled-symbolic.svg",
        "bluetooth-disconnected-symbolic": "file:///usr/share/icons/Adwaita/symbolic/status/bluetooth-disconnected-symbolic.svg",
        "network-wireless-connected-symbolic": "file:///usr/share/icons/Adwaita/symbolic/status/network-wireless-connected-symbolic.svg",
        "battery-low-symbolic": "file:///usr/share/icons/Adwaita/symbolic/status/battery-low-symbolic.svg",
        "battery-caution-symbolic": "file:///usr/share/icons/Adwaita/symbolic/status/battery-caution-symbolic.svg",
        "battery-level-80-symbolic": "file:///usr/share/icons/Adwaita/symbolic/status/battery-level-80-symbolic.svg",
        "battery-level-80-charging-symbolic": "file:///usr/share/icons/Adwaita/symbolic/status/battery-level-80-charging-symbolic.svg",
        "battery-level-100-plugged-in-symbolic": "file:///usr/share/icons/Adwaita/symbolic/status/battery-level-100-plugged-in-symbolic.svg",
        "microphone-sensitivity-muted-symbolic": "file:///usr/share/icons/Adwaita/symbolic/status/microphone-sensitivity-muted-symbolic.svg",
        "microphone-sensitivity-high-symbolic": "file:///usr/share/icons/Adwaita/symbolic/status/microphone-sensitivity-high-symbolic.svg",
        "preferences-system-notifications-symbolic": "file:///usr/share/icons/Adwaita/symbolic/legacy/preferences-system-notifications-symbolic.svg",
        "preferences-desktop-keyboard-shortcuts-symbolic": "file:///usr/share/icons/Adwaita/symbolic/legacy/preferences-desktop-keyboard-shortcuts-symbolic.svg",
        "preferences-other-symbolic": "file:///usr/share/icons/Adwaita/symbolic/categories/preferences-other-symbolic.svg",
        "preferences-system-symbolic": "file:///usr/share/icons/Adwaita/symbolic/categories/preferences-system-symbolic.svg",
        "notifications-disabled-symbolic": "file:///usr/share/icons/Adwaita/symbolic/status/notifications-disabled-symbolic.svg",
        "image-x-generic-symbolic": "file:///usr/share/icons/Adwaita/symbolic/mimetypes/image-x-generic-symbolic.svg",
        "accessories-calculator-symbolic": "file:///usr/share/icons/Adwaita/symbolic/legacy/accessories-calculator-symbolic.svg",
        "edit-paste-symbolic": "file:///usr/share/icons/Adwaita/symbolic/actions/edit-paste-symbolic.svg",
        "edit-delete-symbolic": "file:///usr/share/icons/Adwaita/symbolic/places/user-trash-symbolic.svg",
        "emblem-system-symbolic": "file:///usr/share/icons/Adwaita/symbolic/legacy/emblem-system-symbolic.svg",
        "user-trash-symbolic": "file:///usr/share/icons/Adwaita/symbolic/places/user-trash-symbolic.svg",
        "text-x-generic-symbolic": "file:///usr/share/icons/Adwaita/symbolic/mimetypes/text-x-generic-symbolic.svg",
        "computer-symbolic": "file:///usr/share/icons/Adwaita/symbolic/devices/computer-symbolic.svg",
        "insert-link-symbolic": "file:///usr/share/icons/Adwaita/symbolic/actions/insert-link-symbolic.svg",
        "power-profile-performance-symbolic": "file:///usr/share/icons/Adwaita/symbolic/status/power-profile-performance-symbolic.svg",
        "face-smile-symbolic": "file:///usr/share/icons/Adwaita/symbolic/emotes/face-smile-symbolic.svg"
    })

    readonly property string resolved: {
        if (!name) return "";
        if (name.startsWith("file://")) return name;
        if (name.startsWith("/")) return "file://" + name;
        if (symbolic && svgMap[name]) return svgMap[name];
        if (!symbolic && Hub.iconFiles[name]) return Hub.iconFiles[name];
        const qp = Quickshell.iconPath(name, true);
        if (qp) return qp;
        return Hub.iconFiles[name] || "";
    }

    Image {
        id: img
        anchors.fill: parent
        source: root.resolved
        sourceSize: Qt.size(Math.round(root.size * 3), Math.round(root.size * 3))
        fillMode: Image.PreserveAspectFit
        smooth: true
        mipmap: true
        visible: status === Image.Ready
        layer.enabled: root.symbolic && status === Image.Ready
        layer.smooth: true
        layer.textureSize: Qt.size(Math.round(root.size * 3), Math.round(root.size * 3))
        layer.effect: MultiEffect {
            brightness: 1.0
            colorization: 1.0
            colorizationColor: root.color
        }
    }
}
