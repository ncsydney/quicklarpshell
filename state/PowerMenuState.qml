pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland

QtObject {
    id: root

    property bool powerVisible: false
    property var targetScreen: null

    function resolveScreen(scr) {
        if (scr) return scr;
        var focused = Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name);
        return focused ?? (Quickshell.screens.length > 0 ? Quickshell.screens[0] : null);
    }

    function toggle(scr) {
        if (!powerVisible) {
            targetScreen = resolveScreen(scr);
            powerVisible = true;
        } else {
            powerVisible = false;
        }
    }

    function show(scr) {
        targetScreen = resolveScreen(scr);
        powerVisible = true;
    }

    function hide() {
        powerVisible = false;
    }
}
