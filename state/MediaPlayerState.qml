pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

QtObject {
    id: root

    property bool playerVisible: false
    property var targetScreen: null

    function resolveScreen(scr) {
        if (scr) return scr;
        var focused = Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name);
        return focused ?? (Quickshell.screens.length > 0 ? Quickshell.screens[0] : null);
    }

    function toggle(scr) {
        if (!playerVisible) {
            targetScreen = resolveScreen(scr);
            playerVisible = true;
        } else {
            playerVisible = false;
        }
    }

    function show(scr) {
        targetScreen = resolveScreen(scr);
        playerVisible = true;
    }

    function hide() {
        playerVisible = false;
    }

    // Functie om shuffle te toggelen op de actieve speler
    function toggleShuffle(player) {
        if (player && typeof player.shuffle !== "undefined") {
            player.shuffle = !player.shuffle;
        }
    }

    // Functie om repeat te toggelen (cyclisch: None -> Track -> Playlist -> None, of aan/uit afhankelijk van de speler)
    function toggleRepeat(player) {
        if (player && typeof player.loopStatus !== "undefined") {
            // Mpris loopStatus ondersteunt typisch: "None", "Track", "Playlist"
            if (player.loopStatus === "None") {
                player.loopStatus = "Playlist";
            } else if (player.loopStatus === "Playlist") {
                player.loopStatus = "Track";
            } else {
                player.loopStatus = "None";
            }
        }
    }
}
