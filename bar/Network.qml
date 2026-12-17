import Quickshell
import QtQuick
import Quickshell.Io
import QtQuick.Layouts
import Quickshell.Networking
import "../quicksettings"
import "../settings"
import "../theme"
import "../state"
import "../path"

Rectangle {
    id: root
    readonly property bool showLabel: root.showBorder || SettingsState.showNetworkName
    implicitWidth: root.showBorder ? 157 : (contentRow.implicitWidth + 8)
    implicitHeight: 44
    Layout.preferredWidth: implicitWidth
    Layout.preferredHeight: implicitHeight
    radius: 10

    property bool showBorder: false

    property var wifiDevice: Networking.devices.values.find(d => d.type === DeviceType.Wifi)
    property var ethernetDevice: Networking.devices.values.find(d => d.type === DeviceType.Ethernet)
    property var active: wifiDevice ? wifiDevice.networks.values.find(n => n.connected) : null

    property bool ethActive: false
    property string ethName: "Ethernet"
    property bool _ethFoundInCycle: false

    readonly property bool ethernetConnected: Boolean(
        root.ethActive ||
        (ethernetDevice && (
            ethernetDevice.connected === true ||
            ethernetDevice.active === true ||
            String(ethernetDevice.state ?? "").toLowerCase().indexOf("connected") !== -1
        ))
    )
    readonly property real signal: active ? active.signalStrength : 0

    Process {
        id: ethCheckProc
        command: ["nmcli", "-t", "-f", "NAME,TYPE,DEVICE", "connection", "show", "--active"]
        stdout: SplitParser {
            onRead: data => {
                const lines = data.split("\n");
                for (let i = 0; i < lines.length; i++) {
                    const line = lines[i].trim();
                    if (!line) continue;
                    const parts = line.split(":");
                    if (parts.length >= 2 && (parts[1] === "802-3-ethernet" || parts[1] === "ethernet")) {
                        root._ethFoundInCycle = true;
                        root.ethName = parts[0] || "Ethernet";
                        root.ethActive = true;
                    }
                }
            }
        }
        onExited: {
            if (!root._ethFoundInCycle) {
                root.ethActive = false;
                root.ethName = "Ethernet";
            }
        }
    }

    Timer {
        interval: 3000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (!ethCheckProc.running) {
                root._ethFoundInCycle = false;
                ethCheckProc.running = true;
            }
        }
    }

    readonly property string icon: {
        if (root.ethernetConnected) return String.fromCodePoint(0xF0318) // Nerd Font ethernet/LAN icoon
        if (!Networking.wifiEnabled) return String.fromCodePoint(0xF05AA)
        if (!active) return String.fromCodePoint(0xF092D)

        let tier = signal >= 0.75 ? 4
            : signal >= 0.5 ? 3
            : signal >= 0.25 ? 2
            : 1

        return String.fromCodePoint(0xF091F + (tier - 1) * 3)
    }

    // Achtergrond blijft stabiel (geen rare kleurverandering van het hele blok bij hover)
    color: showBorder ? Qt.rgba(1, 1, 1, 0.07) : "transparent"
    border.color: showBorder ? Qt.alpha(Colors.colFg, 0.15) : "transparent"
    border.width: showBorder ? 1 : 0

    Row {
        id: contentRow
        anchors.centerIn: parent
        spacing: root.showLabel ? 8 : 0

        Text {
            text: root.icon
            font {
                family: Paths.usedFontFamily
                pixelSize: 16
                bold: true
            }
            // Kleur verandert op basis van hover over de gehele component
            color: mouseArea.containsMouse ? MatuColors.md3.primary : Colors.colFg

            Behavior on color {
                ColorAnimation { duration: 150 }
            }
        }

        Text {
            visible: root.showLabel
            text: {
                if (root.ethernetConnected) {
                    return root.ethName || ethernetDevice?.name || ethernetDevice?.interfaceName || "Ethernet"
                }
                if (!Networking.wifiEnabled) return "WiFi Off"
                if (!root.active) return "WiFi"
                return root.active.name
            }
            font {
                family: Paths.usedFontFamily
                pixelSize: 16
                bold: true
            }
            // Zelfde hover-kleur voor de netwerknaam
            color: mouseArea.containsMouse ? MatuColors.md3.primary : Colors.colFg
            elide: Text.ElideRight
            width: Math.min(implicitWidth, 95)

            Behavior on color {
                ColorAnimation { duration: 150 }
            }
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            if (!QuickSettingsState.settingsVisible) {
                QuickSettingsState.show();
            }
            QuickSettingsState.toggleNetworkMenu();
        }
    }
}
