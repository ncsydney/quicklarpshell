import Quickshell
import Quickshell.Io
import QtQuick
import "../theme"
import "../path"

Rectangle {
    id: root
    width: 157
    height: 44
    radius: 10

    property bool isMuted: false

    Component.onCompleted: {
        checkMuteProcess.running = true
    }

    color: isMuted
        ? Qt.alpha(MatuColors.md3.primary, 0.25)
        : Qt.rgba(1, 1, 1, 0.07)

    border.color: Qt.alpha(Colors.colFg, 0.15)
    border.width: 1

    Behavior on color { ColorAnimation { duration: 150 } }

    // Proces om de huidige mute-status te controleren
    Process {
        id: checkMuteProcess
        command: ["wpctl", "get-volume", "@DEFAULT_AUDIO_SOURCE@"]
        stdout: SplitParser {
            onRead: data => {
                isMuted = data.includes("[MUTED]")
            }
        }
    }

    // Proces om te toggelen en direct de status te verversen
    Process {
        id: toggleProcess
        command: ["wpctl", "set-mute", "@DEFAULT_AUDIO_SOURCE@", "toggle"]
        onExited: {
            checkMuteProcess.running = true
        }
    }

    Row {
        anchors.centerIn: parent
        spacing: 8

        Text {
            text: "󰍭"
            font {
                family: Paths.usedFontFamily
                pixelSize: 16
                bold: true
            }
            readonly property color baseColor: isMuted ? MatuColors.md3.error : Colors.colFg
            color: mouseArea.containsMouse ? MatuColors.md3.primary : baseColor

            Behavior on color { ColorAnimation { duration: 150 } }
        }

        Text {
            text: isMuted ? "Muted" : "Mic Mute"
            font {
                family: Paths.usedFontFamily
                pixelSize: 16
                bold: true
            }
            color: mouseArea.containsMouse ? MatuColors.md3.primary : Colors.colFg

            Behavior on color { ColorAnimation { duration: 150 } }
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            toggleProcess.running = true
        }
    }
}
