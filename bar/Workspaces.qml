import QtQuick
import QtQuick.Layouts
import Quickshell.Hyprland
import "../theme"
import "../settings"
import "../state"
import "../path"

Item {
    property string fontFamily
    property int fontSize

    // Dynamische breedte: gekozen aantal workspaces + 1 scratchpad ("S")
    implicitWidth: (SettingsState.activeWorkspacesCount + 1) * 20
    implicitHeight: 30
    Layout.preferredWidth: implicitWidth
    Layout.preferredHeight: implicitHeight

    RowLayout {
        anchors.fill: parent
        spacing: 0

        Repeater {
            model: SettingsState.activeWorkspacesCount
            Rectangle {
                id: wsItem
                Layout.preferredWidth: 20
                Layout.preferredHeight: parent.height
                color: "transparent"

                property int wsId: index + 1
                property var workspace: Hyprland.workspaces.values.find(ws => ws.id === wsId) ?? null
                property bool isActive: Hyprland.focusedWorkspace?.id === wsId
                property bool hasWindows: (workspace?.toplevels?.values?.length ?? 0) > 0
                property bool isHovered: wsMouseArea.containsMouse

                Text {
                    text: wsItem.wsId
                    color: {
                        if (wsItem.isHovered) return MatuColors.md3.primary;
                        if (wsItem.isActive || wsItem.hasWindows) return Colors.colFg;
                        return Colors.colBrightBlack;
                    }
                    font {
                       family: Paths.usedFontFamily
                       pixelSize: 14
                       bold: true
                    }
                    anchors.centerIn: parent

                    Behavior on color {
                        ColorAnimation { duration: 150 }
                    }
                }

                Rectangle {
                    width: 20
                    height: 3
                    color: wsItem.isActive ? MatuColors.md3.error : (wsItem.isHovered ? MatuColors.md3.primary : Colors.colBg)
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    Behavior on color { ColorAnimation { duration: 300 } }
                }

                MouseArea {
                    id: wsMouseArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor

                    onClicked: Hyprland.dispatch("hl.dsp.focus({ workspace = " + wsItem.wsId + " })")
                }
            }
        }

        // Extra element voor de Scratchpad (Special Workspace)
        Rectangle {
            id: scratchItem
            Layout.preferredWidth: 20
            Layout.preferredHeight: parent.height
            color: "transparent"

            property var scratchpadWs: Hyprland.workspaces.values.find(ws => ws.name.startsWith("special")) ?? null
            property bool isScratchpadActive: Hyprland.focusedWorkspace?.name?.startsWith("special") ?? false
            property bool scratchpadHasWindows: (scratchpadWs?.toplevels?.values?.length ?? 0) > 0
            property bool isHovered: scratchMouseArea.containsMouse

            Rectangle {
                anchors.fill: parent
                radius: 4
                color: scratchItem.isHovered ? MatuColors.md3.surfaceContainerHigh : "transparent"
                opacity: scratchItem.isHovered ? 0.6 : 0.0
                Behavior on opacity { NumberAnimation { duration: 150 } }
            }

            Text {
                text: "S"
                color: {
                    if (scratchItem.isHovered) return MatuColors.md3.primary;
                    if (scratchItem.isScratchpadActive || scratchItem.scratchpadHasWindows) return MatuColors.md3.secondary;
                    return Colors.colBrightBlack;
                }
                font {
                    family: Paths.usedFontFamily
                    pixelSize: 14
                    bold: true
                }
                anchors.centerIn: parent

                Behavior on color {
                    ColorAnimation { duration: 150 }
                }
            }

            Rectangle {
                width: 20
                height: 3
                color: scratchItem.isScratchpadActive ? Colors.colPurple : (scratchItem.isHovered ? MatuColors.md3.primary : Colors.colBg)
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                Behavior on color { ColorAnimation { duration: 300 } }
            }

            MouseArea {
                id: scratchMouseArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor

                onClicked: Hyprland.dispatch("togglespecialworkspace kitty-scratchpad")
            }
        }
    }
}
