import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../theme"
import "../state"
import "../path"

Item {
    id: root

    property int pillSize: 34

    function getDeviceIcon(device) {
        if (!device) return "  ";

        // Combineer naam en eventueel type/icon-veld uit PeripheralsBatteryState
        const info = [
            device.name || "",
            device.type || "",
            device.icon || "",
            device.iconName || ""
        ].join(" ").toLowerCase();

        // Headset / Audio
        if (/(headset|headphone|arctis|cloud|wh-1000|airpods|buds|audio)/.test(info)) {
            return "󰋋";
        }
        // Muis
        if (/(mouse|pro x|superlight|g502|g305|viper|deathadder|mx master|mx anywhere|basilisk|model o)/.test(info)) {
            return "󰍽";
        }
        // Toetsenbord
        if (/(keyboard|keychron|wooting|g915|g pro|kbd|ducky|anne pro)/.test(info)) {
            return "󰌌";
        }
        // Controller / Gamepad
        if (/(controller|gamepad|dualsense|dualshock|xbox|8bitdo|gaming-input)/.test(info)) {
            return "󰊴";
        }
        // Tekentablet / Pen
        if (/(tablet|stylus|wacom|huion|pen)/.test(info)) {
            return "󰓶";
        }

        // Fallback voor onbekende randapparatuur
        return "󰍛";
    }

    implicitWidth: pillSize
    implicitHeight: pillSize

    Rectangle {
        id: pill
        anchors.fill: parent
        radius: height / 2
        color: MatuColors.md3.surface

        Text {
            anchors.centerIn: parent
            text: "󱇰"
            color: (PeripheralsBatteryState.lowestCapacity >= 0 && PeripheralsBatteryState.lowestCapacity <= 20)
                ? MatuColors.md3.error
                : (PeripheralsBatteryState.open || ma.containsMouse ? MatuColors.md3.primary : Colors.colFg)
            font {
                family: Paths.usedFontFamily
                pixelSize: 16
            }
        }

        MouseArea {
            id: ma
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                const mapped = pill.mapToItem(null, pill.width / 2, pill.height);
                const xPos = mapped ? mapped.x : 0;
                PeripheralsBatteryState.toggle(xPos);
            }
        }
    }

    PanelWindow {
        id: overlay
        visible: PeripheralsBatteryState.open
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: PeripheralsBatteryState.open
            ? WlrKeyboardFocus.Exclusive
            : WlrKeyboardFocus.None
        WlrLayershell.namespace: "quickshell-peripherals"

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        onVisibleChanged: {
            if (visible) {
                panel.forceActiveFocus();
            }
        }

        MouseArea {
            anchors.fill: parent
            onClicked: PeripheralsBatteryState.hide()
        }

        Rectangle {
            id: panel
            width: 312
            implicitHeight: col.implicitHeight + 28
            radius: 16
            color: MatuColors.md3.surface
            focus: true

            x: Math.max(
                12,
                Math.min(
                    overlay.width - width - 12,
                    (PeripheralsBatteryState.anchorX > 0 ? PeripheralsBatteryState.anchorX : overlay.width / 2) - width / 2
                )
            )
            y: pill.mapToItem(null, 0, pill.height).y + 8

            Keys.onEscapePressed: function(event) {
                PeripheralsBatteryState.hide();
                event.accepted = true;
            }

            MouseArea {
                anchors.fill: parent
                onClicked: {}
            }

            ColumnLayout {
                id: col
                anchors {
                    top: parent.top
                    left: parent.left
                    right: parent.right
                    margins: 14
                }
                spacing: 10

                RowLayout {
                    Layout.fillWidth: true

                    Text {
                        text: "Peripherals"
                        color: Colors.colFg
                        font {
                            pixelSize: 14
                            family: Paths.usedFontFamily
                            bold: true
                        }
                        Layout.fillWidth: true
                    }

                    Rectangle {
                        width: 26
                        height: 26
                        radius: 13
                        color: refreshMa.containsMouse
                            ? Qt.rgba(Colors.colFg.r, Colors.colFg.g, Colors.colFg.b, 0.10)
                            : "transparent"

                        Text {
                            anchors.centerIn: parent
                            text: ""
                            color: refreshMa.containsMouse ? MatuColors.md3.primary : Colors.colFg
                            font {
                                family: Paths.usedFontFamily
                                pixelSize: 13
                            }
                        }

                        MouseArea {
                            id: refreshMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: PeripheralsBatteryState.refresh()
                        }
                    }
                }

                Text {
                    visible: PeripheralsBatteryState.devices.length === 0
                    text: "No external devices found."
                    color: Qt.alpha(Colors.colFg, 0.65)
                    font {
                        pixelSize: 12
                        family: Paths.usedFontFamily
                    }
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                }

                Repeater {
                    model: PeripheralsBatteryState.devices

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 38
                        radius: 10
                        color: Qt.alpha(MatuColors.md3.on_surface, 0.06)

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            spacing: 8

                            // Dynamisch apparaat-icoon
                            Text {
                                text: root.getDeviceIcon(modelData)
                                color: MatuColors.md3.primary
                                font {
                                    pixelSize: 14
                                    family: Paths.usedFontFamily
                                }
                            }

                            Text {
                                text: modelData.name
                                color: Colors.colFg
                                font {
                                    pixelSize: 12
                                    family: Paths.usedFontFamily
                                    weight: Font.Medium
                                }
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }

                            Text {
                                text: modelData.status
                                color: Qt.alpha(Colors.colFg, 0.60)
                                font {
                                    pixelSize: 11
                                    family: Paths.usedFontFamily
                                }
                            }

                            Text {
                                text: modelData.capacity >= 0 ? modelData.capacity + "%" : "n/a"
                                color: (modelData.capacity >= 0 && modelData.capacity <= 20)
                                    ? MatuColors.md3.error
                                    : MatuColors.md3.primary
                                font {
                                    pixelSize: 12
                                    family: Paths.usedFontFamily
                                    bold: true
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
