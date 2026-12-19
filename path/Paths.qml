pragma Singleton

import QtQuick
import Quickshell

Singleton {
    id: root

    readonly property string usedFontFamily: "JetBrainsMono Nerd Font"

    readonly property string curwallConfPath: Quickshell.env("HOME") + "/.config/hypr/curwall.conf"     // /themeswitcher/ThemeSwitcher.qml
    readonly property string wallpaperBaseDir: Quickshell.env("HOME") + "/Pictures/backgrounds"         // /themeswitcher/ThemeSwitcher.qml
    readonly property string matugenConfigPath: Quickshell.env("HOME") + "/.config/matugen/config.toml" // /themeswitcher/ThemeSwitcher.qml

    readonly property string hyprlandConfigPath: Quickshell.env("HOME") + "/.config/hypr/hyprland.lua"  // /settings/Settings.qml
    readonly property string hyprlandConfigDir: Quickshell.env("HOME") + "/.config/hypr/luaconfs/"       // /settings/Settings.qml
    readonly property string hyprDir: Quickshell.env("HOME") + "/.config/hypr/"                         // /state/SettingsState.qml

}
