import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Mpris
import Quickshell.Io
import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import "../theme"
import "../state"
import "../selector"
import "../path"

PanelWindow {
    id: root
    property var screen

    readonly property bool isOpenForScreen: MediaPlayerState.playerVisible &&
        (!MediaPlayerState.targetScreen || MediaPlayerState.targetScreen === root.screen)

    property bool showOutputMenu: false
    property string selectedBusName: ""
    property string lastActiveBusName: ""

    // ── IPC Handler voor het openen/sluiten via shortcuts of de balk ──
    IpcHandler {
        target: "mediaplayer"
        enabled: root.screen === Quickshell.screens[0]

        function toggle() {
            MediaPlayerState.toggle();
            if (!MediaPlayerState.playerVisible) {
                root.showOutputMenu = false;
            }
        }
    }

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: root.isOpenForScreen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.namespace: "quickshell-mediaplayer"

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    visible: root.isOpenForScreen || panel.opacity > 0.01

    mask: Region {
        item: root.isOpenForScreen ? maskCover : null
    }

    Item {
        id: maskCover
        anchors.fill: parent
    }

    color: "transparent"

    readonly property var playersList: Mpris.players ? (Mpris.players.values || []) : []

    function findPlayerIndexByBus(busName) {
        if (!busName) return -1;
        var list = root.playersList;
        for (var i = 0; i < list.length; i++) {
            if (list[i] && list[i].dbusName === busName) return i;
        }
        return -1;
    }

    function cyclePlayerSource() {
        var list = root.playersList;
        if (!list || list.length <= 1) return;

        var currentIdx = root.findPlayerIndexByBus(root.selectedBusName);
        if (currentIdx === -1 && root.activePlayer) {
            for (var i = 0; i < list.length; i++) {
                if (list[i] === root.activePlayer) {
                    currentIdx = i;
                    break;
                }
            }
        }

        var nextIdx = (currentIdx + 1) % list.length;
        root.selectedBusName = list[nextIdx] ? (list[nextIdx].dbusName || "") : "";
    }

    Connections {
        target: Mpris.players
        function onValuesChanged() {
            var list = root.playersList;
            var stillExists = false;
            var anyPlaying = null;

            for (var i = 0; i < list.length; i++) {
                var p = list[i];
                if (!p) continue;
                if (p.dbusName === root.lastActiveBusName) {
                    stillExists = true;
                }
                if (p.isPlaying && !anyPlaying) {
                    anyPlaying = p;
                }
            }

            if (anyPlaying && anyPlaying.dbusName) {
                root.lastActiveBusName = anyPlaying.dbusName;
            } else if (!stillExists) {
                root.lastActiveBusName = "";
            }

            if (root.selectedBusName && root.findPlayerIndexByBus(root.selectedBusName) === -1) {
                root.selectedBusName = "";
            }
        }
    }

    Instantiator {
        model: root.playersList
        delegate: Connections {
            target: modelData
            function onIsPlayingChanged() {
                if (modelData && modelData.isPlaying && modelData.dbusName) {
                    root.lastActiveBusName = modelData.dbusName;
                }
            }
        }
    }

    // ── Actieve MPRIS Speler (handmatige keuze, anders spelend -> laatst actief -> spotify -> eerste) ──
    readonly property MprisPlayer activePlayer: {
        var players = root.playersList;
        if (!players || players.length === 0) return null;

        // 0. Handmatig geselecteerde speler
        if (root.selectedBusName) {
            var manualIdx = root.findPlayerIndexByBus(root.selectedBusName);
            if (manualIdx !== -1) return players[manualIdx];
        }

        // 1. Speler die nu echt speelt
        for (var i = 0; i < players.length; i++) {
            if (players[i] && players[i].isPlaying) {
                return players[i];
            }
        }

        // 2. Laatst spelende speler vasthouden (ook al staat die nu gepauzeerd)
        if (root.lastActiveBusName) {
            var stickyIdx = root.findPlayerIndexByBus(root.lastActiveBusName);
            if (stickyIdx !== -1) return players[stickyIdx];
        }

        // 3. Fallback: Spotify indien aanwezig
        for (var j = 0; j < players.length; j++) {
            var name = (players[j].identity || "").toLowerCase();
            if (name.indexOf("spotify") !== -1)
                return players[j];
        }

        // 4. Anders eerste speler
        return players[0];
    }

    readonly property bool isPlaying: Boolean(root.activePlayer && root.activePlayer.isPlaying)
    readonly property bool isShuffling: Boolean(root.activePlayer && root.activePlayer.shuffle)
    readonly property bool isRepeating: Boolean(
        root.activePlayer &&
        root.activePlayer.loopStatus &&
        root.activePlayer.loopStatus !== "None"
    )
    readonly property bool isRepeatTrack: Boolean(
        root.activePlayer && root.activePlayer.loopStatus === "Track"
    )

    // ── Dynamisch Systeemicoon via DesktopEntries + Quickshell.iconPath ────
    readonly property var activeDesktopEntry: {
        var p = root.activePlayer;
        if (!p) return null;
        if (p.desktopEntry) {
            var exact = DesktopEntries.byId(p.desktopEntry);
            if (exact) return exact;
        }
        return p.identity ? DesktopEntries.heuristicLookup(p.identity) : null;
    }

    readonly property string activeIconSource: {
        var iconName = activeDesktopEntry ? activeDesktopEntry.icon : "";
        return iconName ? Quickshell.iconPath(iconName, true) : "";
    }

    // ── Live positie bijhouden via een Timer ────────────────────────────────
    property real livePosition: 0

    onActivePlayerChanged: {
        root.livePosition = root.activePlayer ? (root.activePlayer.position || 0) : 0;
        if (root.activePlayer && root.activePlayer.isPlaying && root.activePlayer.dbusName) {
            root.lastActiveBusName = root.activePlayer.dbusName;
        }
    }

    Timer {
        interval: 200
        running: root.isOpenForScreen && !root.showOutputMenu
        repeat: true
        onTriggered: {
            if (root.activePlayer && root.activePlayer.isPlaying && root.activePlayer.dbusName) {
                root.lastActiveBusName = root.activePlayer.dbusName;
            }
            if (root.isPlaying && root.activePlayer) {
                root.livePosition = root.activePlayer.position || 0;
            }
        }
    }

    function formatTime(seconds) {
        if (isNaN(seconds) || seconds < 0) return "0:00";
        var m = Math.floor(seconds / 60);
        var s = Math.floor(seconds % 60);
        return m + ":" + (s < 10 ? "0" : "") + s;
    }

    // Herbruikbare control-knop via Component + Loader
    Component {
        id: controlButtonTemplate

        Rectangle {
            id: ctrlBtn
            property string glyph: ""
            property int glyphSize: 16
            property bool activeState: false
            property bool showBorder: true
            property color activeColor: MatuColors.md3.primary
            property color activeFill: Qt.rgba(MatuColors.md3.primary.r, MatuColors.md3.primary.g, MatuColors.md3.primary.b, 0.18)
            property color activeBorder: Qt.alpha(activeColor, 0.45)
            property real baseOpacity: 0.85
            signal triggered()

            radius: height / 2
            color: activeState
                ? activeFill
                : (ctrlArea.containsMouse ? Qt.rgba(1, 1, 1, 0.10) : "transparent")
            border.color: (activeState && showBorder) ? activeBorder : "transparent"
            border.width: (activeState && showBorder) ? 1 : 0

            scale: ctrlArea.pressed ? 0.90 : (ctrlArea.containsMouse ? 1.06 : 1.0)

            Behavior on color { ColorAnimation { duration: 150 } }
            Behavior on border.color { ColorAnimation { duration: 150 } }
            Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

            Text {
                anchors.centerIn: parent
                text: ctrlBtn.glyph
                color: ctrlArea.containsMouse
                    ? MatuColors.md3.primary
                    : (ctrlBtn.activeState ? ctrlBtn.activeColor : Colors.colFg)
                opacity: (ctrlArea.containsMouse || ctrlBtn.activeState) ? 1.0 : ctrlBtn.baseOpacity
                font {
                    family: Paths.usedFontFamily
                    pixelSize: ctrlBtn.glyphSize
                }

                Behavior on color { ColorAnimation { duration: 150 } }
                Behavior on opacity { NumberAnimation { duration: 150 } }
            }

            MouseArea {
                id: ctrlArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: ctrlBtn.triggered()
            }
        }
    }

    // Sluiten bij klikken buiten het paneel
    MouseArea {
        anchors.fill: parent
        enabled: root.isOpenForScreen
        onClicked: {
            MediaPlayerState.hide();
            root.showOutputMenu = false;
        }
    }

    // ── Panel Geometry & Styling ──────────────────────────────────────────
    readonly property int panelW: 396
    readonly property int panelH: 214

    Rectangle {
        id: panel
        width: root.panelW
        height: root.panelH
        clip: true

        focus: true
        Keys.onPressed: function(event) {
            if (event.key === Qt.Key_Escape) {
                if (root.showOutputMenu) {
                    root.showOutputMenu = false;
                } else {
                    MediaPlayerState.hide();
                }
                event.accepted = true;
            }
        }

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: 12

        color: Qt.rgba(Colors.colBg.r, Colors.colBg.g, Colors.colBg.b, 0.86)
        radius: 32
        border.color: Qt.alpha(Colors.colFg, 0.14)
        border.width: 1

        transform: Translate {
            y: root.isOpenForScreen ? 0 : -root.panelH - 20
            Behavior on y {
                NumberAnimation {
                    duration: 380
                    easing.type: Easing.OutCubic
                }
            }
        }
        opacity: root.isOpenForScreen ? 1.0 : 0.0
        Behavior on opacity {
            NumberAnimation { duration: 260 }
        }

        // ── OneUI 8 Album Art Achtergrond (Netjes afgerond via OpacityMask) ──
        Item {
            anchors.fill: parent
            layer.enabled: true
            layer.effect: OpacityMask {
                maskSource: Rectangle {
                    width: panel.width
                    height: panel.height
                    radius: panel.radius
                }
            }

            Image {
                id: bgArtSource
                anchors.fill: parent
                source: root.activePlayer ? root.activePlayer.trackArtUrl : ""
                fillMode: Image.PreserveAspectCrop
                visible: false
                smooth: true
            }

            FastBlur {
                anchors.fill: parent
                source: bgArtSource
                radius: 42
                visible: root.activePlayer !== null && bgArtSource.status === Image.Ready
                opacity: 0.68
            }

            Rectangle {
                anchors.fill: parent
                color: Qt.rgba(0, 0, 0, 0.48)
                visible: root.activePlayer !== null && bgArtSource.status === Image.Ready
            }
        }

        Item {
            anchors.fill: parent
            anchors.margins: 16

            // Empty state
            ColumnLayout {
                anchors.centerIn: parent
                spacing: 6
                visible: !root.activePlayer && !root.showOutputMenu

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: "󰝚"
                    color: Colors.colFg
                    opacity: 0.45
                    font {
                        pixelSize: 22
                        family: Paths.usedFontFamily
                    }
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: "No active media"
                    color: Colors.colFg
                    opacity: 0.55
                    font {
                        pixelSize: 13
                        family: Paths.usedFontFamily
                        weight: Font.Medium
                    }
                }
            }

            // ────────────────────────────────────────────────────────
            // VIEW 1: STANDAARD MEDIA PLAYER VIEW
            // ────────────────────────────────────────────────────────
            ColumnLayout {
                anchors.fill: parent
                spacing: 11
                visible: !root.showOutputMenu && root.activePlayer !== null

                // ── Bovenste rij: Bron-switcher + Media output ──
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Rectangle {
                        id: sourceSwitcherBtn
                        readonly property bool hasMultiple: root.playersList.length > 1
                        height: 28
                        width: sourceRow.implicitWidth + 18
                        radius: 14
                        color: hasMultiple && sourceMouse.containsMouse
                            ? Qt.rgba(1, 1, 1, 0.16)
                            : Qt.rgba(1, 1, 1, 0.08)
                        border.color: hasMultiple && sourceMouse.containsMouse
                            ? Qt.alpha(MatuColors.md3.primary, 0.45)
                            : Qt.rgba(1, 1, 1, 0.08)
                        border.width: 1

                        Behavior on color { ColorAnimation { duration: 150 } }
                        Behavior on border.color { ColorAnimation { duration: 150 } }

                        RowLayout {
                            id: sourceRow
                            anchors.centerIn: parent
                            spacing: 6

                            IconImage {
                                visible: root.activeIconSource !== ""
                                source: root.activeIconSource
                                implicitSize: 15
                            }

                            Text {
                                text: root.activePlayer ? (root.activePlayer.identity || "Media") : ""
                                color: Colors.colFg
                                opacity: 0.9
                                elide: Text.ElideRight
                                font {
                                    pixelSize: 12
                                    family: Paths.usedFontFamily
                                    weight: Font.Medium
                                }

                                Behavior on color { ColorAnimation { duration: 150 } }
                            }

                            Rectangle {
                                width: 6
                                height: 6
                                radius: 3
                                visible: root.isPlaying
                                color: MatuColors.md3.primary
                                opacity: 0.9
                            }

                            Text {
                                visible: sourceSwitcherBtn.hasMultiple
                                text: ""
                                color: sourceMouse.containsMouse ? MatuColors.md3.primary : Colors.colFg
                                // opacity: sourceMouse.containsMouse ? 1.0 : 0.65
                                font {
                                    pixelSize: 12
                                    family: Paths.usedFontFamily
                                }

                                Behavior on color { ColorAnimation { duration: 150 } }
                            }
                        }

                        MouseArea {
                            id: sourceMouse
                            anchors.fill: parent
                            enabled: sourceSwitcherBtn.hasMultiple
                            hoverEnabled: true
                            cursorShape: sourceSwitcherBtn.hasMultiple ? Qt.PointingHandCursor : Qt.ArrowCursor
                            onClicked: root.cyclePlayerSource()
                        }
                    }

                    Item { Layout.fillWidth: true }

                    // Media Output Pill Button
                    Rectangle {
                        height: 28
                        width: outputText.implicitWidth + 24
                        radius: 14
                        color: outputMouse.containsMouse
                            ? Qt.rgba(1, 1, 1, 0.22)
                            : Qt.rgba(1, 1, 1, 0.14)
                        border.color: outputMouse.containsMouse
                            ? Qt.alpha(MatuColors.md3.primary, 0.5)
                            : Qt.rgba(1, 1, 1, 0.12)
                        border.width: 1
                        scale: outputMouse.pressed ? 0.96 : 1.0

                        Behavior on color { ColorAnimation { duration: 150 } }
                        Behavior on border.color { ColorAnimation { duration: 150 } }
                        Behavior on scale { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }

                        Text {
                            id: outputText
                            anchors.centerIn: parent
                            text: "Media output"
                            color: outputMouse.containsMouse ? MatuColors.md3.primary : Colors.colFg
                            font {
                                pixelSize: 11
                                family: Paths.usedFontFamily
                                weight: Font.Medium
                            }

                            Behavior on color { ColorAnimation { duration: 150 } }
                        }

                        MouseArea {
                            id: outputMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.showOutputMenu = true
                        }
                    }
                }

                // ── Middelste sectie: Titel & Artiest ──
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2

                    Text {
                        Layout.fillWidth: true
                        text: root.activePlayer ? (root.activePlayer.trackTitle || "Unknown song") : ""
                        elide: Text.ElideRight
                        color: Colors.colFg
                        font {
                            pixelSize: 15
                            family: Paths.usedFontFamily
                            bold: true
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        text: root.activePlayer ? (root.activePlayer.trackArtist || "Unknown artist") : ""
                        elide: Text.ElideRight
                        color: Colors.colFg
                        opacity: 0.72
                        font {
                            pixelSize: 12
                            family: Paths.usedFontFamily
                        }
                    }
                }

                // ── Voortgangsbalk & Tijdweergave ──
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 5

                    Item {
                        id: progressTrack
                        Layout.fillWidth: true
                        height: 12

                        readonly property real lengthSec: root.activePlayer ? (root.activePlayer.length || 0) : 0
                        readonly property real ratio: lengthSec > 0
                            ? Math.max(0, Math.min(1.0, root.livePosition / lengthSec))
                            : 0

                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width
                            height: progressMouse.containsMouse ? 6 : 4
                            radius: height / 2
                            color: Qt.rgba(1, 1, 1, 0.20)

                            Behavior on height { NumberAnimation { duration: 130; easing.type: Easing.OutCubic } }

                            Rectangle {
                                height: parent.height
                                radius: parent.radius
                                color: MatuColors.md3.primary
                                width: parent.width * progressTrack.ratio
                            }
                        }

                        MouseArea {
                            id: progressMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: progressTrack.lengthSec > 0 ? Qt.PointingHandCursor : Qt.ArrowCursor
                            onClicked: function(mouse) {
                                if (!root.activePlayer || progressTrack.lengthSec <= 0) return;
                                var clamped = Math.max(0, Math.min(1.0, mouse.x / width));
                                var targetSec = clamped * progressTrack.lengthSec;
                                root.livePosition = targetSec;
                                if (typeof root.activePlayer.position === "number") {
                                    root.activePlayer.position = targetSec;
                                }
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true

                        Text {
                            text: root.formatTime(root.livePosition)
                            color: Colors.colFg
                            opacity: 0.62
                            font {
                                pixelSize: 10
                                family: Paths.usedFontFamily
                            }
                        }

                        Item { Layout.fillWidth: true }

                        Text {
                            text: root.formatTime(root.activePlayer ? root.activePlayer.length : 0)
                            color: Colors.colFg
                            opacity: 0.62
                            font {
                                pixelSize: 10
                                family: Paths.usedFontFamily
                            }
                        }
                    }
                }

                // ── Onderste rij: Volledige set Mediacontrols ──
                RowLayout {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignHCenter
                    spacing: 14

                    Loader {
                        width: 32
                        height: 32
                        sourceComponent: controlButtonTemplate
                        onLoaded: {
                            item.glyph = "󰒟";
                            item.glyphSize = 14;
                            item.showBorder = false;
                            item.activeState = Qt.binding(function() { return root.isShuffling; });
                            item.triggered.connect(function() {
                                MediaPlayerState.toggleShuffle(root.activePlayer);
                            });
                        }
                    }

                    Loader {
                        width: 32
                        height: 32
                        sourceComponent: controlButtonTemplate
                        onLoaded: {
                            item.glyph = "󰒮";
                            item.glyphSize = 16;
                            item.triggered.connect(function() {
                                if (root.activePlayer) root.activePlayer.previous();
                            });
                        }
                    }

                    Loader {
                        width: 44
                        height: 44
                        sourceComponent: controlButtonTemplate
                        onLoaded: {
                            item.glyph = Qt.binding(function() { return root.isPlaying ? "󰏤" : "󰐊"; });
                            item.glyphSize = 19;
                            item.activeState = Qt.binding(function() { return root.isPlaying; });
                            item.activeColor = Colors.colFg;
                            item.activeFill = Qt.rgba(1, 1, 1, 0.14);
                            item.activeBorder = Qt.rgba(1, 1, 1, 0.18);
                            item.baseOpacity = 0.95;
                            item.triggered.connect(function() {
                                if (root.activePlayer) root.activePlayer.togglePlaying();
                            });
                        }
                    }

                    Loader {
                        width: 32
                        height: 32
                        sourceComponent: controlButtonTemplate
                        onLoaded: {
                            item.glyph = "󰒭";
                            item.glyphSize = 16;
                            item.triggered.connect(function() {
                                if (root.activePlayer) root.activePlayer.next();
                            });
                        }
                    }

                    Loader {
                        width: 32
                        height: 32
                        sourceComponent: controlButtonTemplate
                        onLoaded: {
                            item.glyph = Qt.binding(function() { return root.isRepeatTrack ? "󰑘" : "󰑖"; });
                            item.glyphSize = 16;
                            item.activeState = Qt.binding(function() { return root.isRepeating; });
                            item.activeColor = Colors.colBlue;
                            item.activeFill = Qt.rgba(Colors.colBlue.r, Colors.colBlue.g, Colors.colBlue.b, 0.24);
                            item.activeBorder = Qt.alpha(Colors.colBlue, 0.5);
                            item.triggered.connect(function() {
                                MediaPlayerState.toggleRepeat(root.activePlayer);
                            });
                        }
                    }
                }
            }

            // ────────────────────────────────────────────────────────
            // VIEW 2: MEDIA OUTPUT SELECTION MENU (Aparte Component)
            // ────────────────────────────────────────────────────────
            MediaOutputSelector {
                anchors.fill: parent
                visible: root.showOutputMenu
                onCloseRequested: root.showOutputMenu = false
            }
        }
    }
}
