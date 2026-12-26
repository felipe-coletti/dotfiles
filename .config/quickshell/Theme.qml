pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

// Colors from .config/colors/dark.css and light.css (keep them in sync). The
// mode comes from ~/.config/colors/mode, written by theme.sh (SUPER + T):
// it's followed, so everything changes as soon as the theme is switched
Singleton {
    id: theme

    property bool light: false

    readonly property color bg: light ? "#f3f3f3" : "#1e1e1e"
    readonly property color bgAlt: light ? "#e8e8e8" : "#2a2a2a"
    readonly property color bgHover: light ? "#dcdcdc" : "#3a3a3a"
    readonly property color text: light ? "#1e1e1e" : "#d4d4d4"
    readonly property color textDim: light ? "#6e6e6e" : "#808080"
    readonly property color negative: "#c0392b"
    readonly property color border: light ? "#cfcfcf" : "#3a3a3a"
    // Shadows under the bar, menus and notifications
    readonly property color shadow: Qt.rgba(0, 0, 0, light ? 0.2 : 0.4)

    readonly property string font: "JetBrainsMono Nerd Font Propo"
    readonly property int fontSize: 12

    FileView {
        path: Quickshell.env("HOME") + "/.config/colors/mode"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: theme.light = text().trim() === "light"
        onLoadFailed: theme.light = false
    }
}
