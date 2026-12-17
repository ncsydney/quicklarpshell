import Quickshell
import QtQuick
import QtQuick.Layouts
import Quickshell.Services.UPower
import "../theme"
import "../settings"
import "../state"
import "../path"
RowLayout {
    id: root
    spacing: SettingsState.showBatteryPercentage ? 6 : 0

    property var battery: UPower.displayDevice
    property bool charging: battery.state === UPowerDeviceState.Charging

    readonly property int level: Math.round(battery.percentage * 100)

    readonly property string icon: {
        if (charging) return String.fromCodePoint(0xF0084)
        if (level >= 100) return String.fromCodePoint(0xF0079)
        if (level < 10) return String.fromCodePoint(0xF0083)
        return String.fromCodePoint(0xF007A + (Math.floor(level / 10) - 1))
    }

    Text {
        text: root.icon
        color: root.charging ? Colors.colPurple : Colors.colFg

        font {
            family:Paths.usedFontFamily
            pixelSize: 16
            bold: true
        }
    }

    Text {
        visible: SettingsState.showBatteryPercentage
        text: root.level + "%"
        color: root.charging ? MatuColors.md3.tertiary : Colors.colFg

        font {
            family: "SF Pro Display"
            pixelSize: 16
            bold: true
        }
    }
}
