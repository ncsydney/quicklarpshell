import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../theme"
import "../path"

Slider {
    id: root
    width: parent ? parent.width : 200
    height: 44
    from: 0
    to: 100
    value: 50

    // Proces om het volume in te stellen via de slider
    Process {
        id: setVolProcess
    }

    onMoved: {
        setVolProcess.command = ["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", Math.round(value) + "%"]
        if (!setVolProcess.running) setVolProcess.running = true;
    }

    // Proces om periodiek het werkelijke systeemvolume op te halen
    Process {
        id: getVolProcess
        running: true
        command: ["sh", "-c", "wpctl get-volume @DEFAULT_AUDIO_SINK@"]
        stdout: SplitParser {
            onRead: data => {
                var match = data.match(/([0-9]*\.?[0-9]+)/);
                if (match) {
                    var vol = parseFloat(match[1]) * 100;
                    if (!root.pressed) {
                        root.value = vol;
                    }
                }
            }
        }
    }

    // Timer om te controleren of het volume elders is gewijzigd
    Timer {
        interval: 100
        running: true
        repeat: true
        onTriggered: {
            if (!getVolProcess.running) getVolProcess.running = true;
        }
    }

    handle: Item {}

    background: Rectangle {
            implicitWidth: 200
            implicitHeight: 44
            radius: 12
            color: Qt.rgba(1, 1, 1, 0.07)
            border.color: Qt.alpha(MatuColors.md3.on_background, 0.2)
            border.width: 1
            clip: true

        Rectangle {
            width: root.visualPosition * parent.width
            height: parent.height
            color: Qt.alpha(MatuColors.md3.primary, 0.25)
            radius: parent.radius
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 14
            anchors.rightMargin: 14

            Row {
                spacing: 8
                Layout.alignment: Qt.AlignVCenter // Gecorrigeerd naar Qt.AlignVCenter
                Text {
                    text: ""
                    font {
                        family: Paths.usedFontFamily
                        pixelSize: 16
                        bold: true
                    }
                    color: Colors.colFg
                }
                Text {
                    text: "Volume"
                    font {
                        family: Paths.usedFontFamily
                        pixelSize: 16
                        bold: true
                    }
                    color: Colors.colFg
                }
            }

            Item { Layout.fillWidth: true }

            Text {
                text: Math.round(root.value) + "%"
                font {
                    family: Paths.usedFontFamily
                    pixelSize: 12
                }
                color: MatuColors.md3.on_background
                opacity: 0.7
                Layout.alignment: Qt.AlignVCenter // Gecorrigeerd naar Qt.AlignVCenter
            }
        }
    }
}
