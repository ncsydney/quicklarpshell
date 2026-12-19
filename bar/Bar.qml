import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import "../theme"
import "../mediaplayer"
import "../settings"
import "../state"
import "../applets"
import "../path"

PanelWindow {
    id: root

    property bool peripheralsOpen: false
    property real peripheralsAnchorX: 0
    signal peripheralsToggled(real anchorX)

    Process {
        id: quickSettingsProcess
        command: ["qs", "ipc", "call", "quicksettings", "toggle"]
    }

    Process {
        id: mediaPlayerProcess
        command: ["qs", "ipc", "call", "mediaplayer", "toggle"]
    }

    Process {
        id: powerMenuProcess
        command: ["qs", "ipc", "call", "powermenu", "toggle"]
    }

    anchors {
        top: SettingsState.barPosition === "top"
        bottom: SettingsState.barPosition === "bottom"
        left: true
        right: true
    }
    implicitHeight: SettingsState.barHeight
    color: "transparent"

    // Config options (live gekoppeld aan SettingsState)
    readonly property string fontFamily: "JetBrainsMono Nerd Font"
    readonly property int fontSize: 14
    readonly property real pillRadius: SettingsState.cornerRadius
    readonly property color pillBg: Qt.alpha(MatuColors.md3.surface, 0.86)

    Item {
        id: barContent
        anchors.fill: parent
        anchors.margins: SettingsState.barMargin

        RowLayout {
            anchors.fill: parent
            spacing: 8

            // Left Section: Logo, Workspaces
            Rectangle {
                Layout.fillHeight: true
                color: root.pillBg
                radius: root.pillRadius
                implicitWidth: leftRow.implicitWidth + 16

                RowLayout {
                    id: leftRow
                    anchors.centerIn: parent
                    spacing: 8

                    // Logo
                    Rectangle {
                        id: logoContainer
                        Layout.preferredWidth: 32
                        Layout.preferredHeight: 32
                        color: "transparent" // Geen achtergrondvierkant dat kleurt!

                        Text {
                            anchors.centerIn: parent
                            text: "󰣇" // Of je logo-teken/glyph
                            font {
                                family: Paths.usedFontFamily
                                pixelSize: 20
                                bold: true
                            }

                            color: mouseArea.containsMouse ? MatuColors.md3.primary : MatuColors.md3.on_surface

                            Behavior on color {
                                ColorAnimation { duration: 150 }
                            }
                        }

                        MouseArea {
                            id: mouseArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                powerMenuProcess.running = true;
                            }
                        }
                    }

                    Separator { visible: SettingsState.showSeparators }

                    Workspaces {
                        fontFamily: Paths.usedFontFamily
                        fontSize: root.fontSize
                    }

                    Separator { visible: SettingsState.showSeparators }
                }
            }

            Item {
                Layout.fillWidth: true
            }

            Rectangle {
                Layout.fillHeight: true
                implicitWidth: statusRow.implicitWidth + 24
                color: root.pillBg
                radius: root.pillRadius

                RowLayout {
                    id: statusRow
                    anchors.centerIn: parent
                    spacing: 8

                    Network {}
                    // Bluetooth{}
                    Separator { visible: SettingsState.showSeparators }
                    Battery {}
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        quickSettingsProcess.running = false;
                        quickSettingsProcess.running = true;
                    }
                }
            }
        }

        // Midden: Klok-pill + losstaande PeripheralsBattery-knop
        RowLayout {
            anchors.centerIn: parent
            height: parent.height
            spacing: 8

            Rectangle {
                Layout.fillHeight: true
                color: root.pillBg
                radius: root.pillRadius
                implicitWidth: mediaRow.implicitWidth + (SettingsState.showSeparators ? 0 : 24)

                RowLayout {
                    id: mediaRow
                    anchors.centerIn: parent

                    Separator { visible: SettingsState.showSeparators }

                    Clock {
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                mediaPlayerProcess.running = false;
                                mediaPlayerProcess.running = true;
                            }
                        }
                    }

                    Separator { visible: SettingsState.showSeparators }
                }
            }

            PeripheralsBattery {
                id: peripheralsBattery
                Layout.preferredWidth: barContent.height
                Layout.preferredHeight: barContent.height
                pillSize: barContent.height
            }
        }
    }
}
