import Quickshell
import Quickshell.Services.UPower
import QtQuick
import qs.config
import qs.utils

Item {
    id: root

    readonly property var device: UPower.displayDevice
    readonly property bool isLaptop: !!device && device.isLaptopBattery && device.isPresent
    readonly property real percentage: isLaptop ? Math.max(0, Math.min(1, device.percentage)) : 0
    readonly property int percentInt: Math.round(percentage * 100)
    readonly property bool charging: isLaptop && (
        device.state === UPowerDeviceState.Charging
        || device.state === UPowerDeviceState.PendingCharge
    )
    readonly property bool fullyCharged: isLaptop && device.state === UPowerDeviceState.FullyCharged
    readonly property bool low: isLaptop && !charging && !fullyCharged && percentage <= 0.2

    readonly property string iconName: {
        if (charging) {
            if (percentInt >= 95) return "battery_charging_full"
            if (percentInt >= 80) return "battery_charging_90"
            if (percentInt >= 65) return "battery_charging_80"
            if (percentInt >= 50) return "battery_charging_60"
            if (percentInt >= 35) return "battery_charging_50"
            if (percentInt >= 20) return "battery_charging_30"
            return "battery_charging_20"
        }
        if (fullyCharged || percentInt >= 95) return "battery_full"
        if (percentInt >= 80) return "battery_6_bar"
        if (percentInt >= 65) return "battery_5_bar"
        if (percentInt >= 50) return "battery_4_bar"
        if (percentInt >= 35) return "battery_3_bar"
        if (percentInt >= 20) return "battery_2_bar"
        if (percentInt >= 10) return "battery_1_bar"
        return "battery_0_bar"
    }

    readonly property string stateLabel: {
        if (!isLaptop) return ""
        switch (device.state) {
        case UPowerDeviceState.Charging: return "Charging"
        case UPowerDeviceState.Discharging: return "Discharging"
        case UPowerDeviceState.FullyCharged: return "Full"
        case UPowerDeviceState.PendingCharge: return "Plugged in"
        case UPowerDeviceState.PendingDischarge: return "On battery"
        case UPowerDeviceState.Empty: return "Empty"
        default: return "Battery"
        }
    }

    function formatDuration(seconds) {
        if (!seconds || seconds <= 0) return ""
        const totalMinutes = Math.round(seconds / 60)
        const hours = Math.floor(totalMinutes / 60)
        const minutes = totalMinutes % 60
        if (hours > 0) return `${hours}h ${minutes}m`
        return `${minutes}m`
    }

    readonly property string timeText: {
        if (!isLaptop) return ""
        if (charging) return formatDuration(device.timeToFull)
        if (device.state === UPowerDeviceState.Discharging) return formatDuration(device.timeToEmpty)
        return ""
    }

    visible: isLaptop
    width: parent ? parent.width : 0
    implicitHeight: isLaptop ? content.implicitHeight : 0
    height: isLaptop ? content.implicitHeight : 0

    Column {
        id: content
        anchors.fill: parent
        spacing: 1

        MaterialIcon {
            width: parent.width
            icon: root.iconName
            size: 22
            color: root.low ? Theme.redColor : (root.charging ? Theme.accentColor : Theme.textColor)
        }

        Text {
            width: parent.width
            text: root.percentInt + "%"
            color: root.low ? Theme.redColor : Theme.textColor
            font.family: "JetBrains Mono"
            font.pixelSize: 11
            font.weight: Font.Medium
            horizontalAlignment: Text.AlignHCenter
        }
    }

    MouseArea {
        anchors.fill: parent
        enabled: root.isLaptop
        cursorShape: Qt.PointingHandCursor
        onClicked: batteryPopup.menuVisible = !batteryPopup.menuVisible
    }

    PopupMenu {
        id: batteryPopup
        anchorItem: root

        Column {
            spacing: 4

            Text {
                text: `Battery · ${root.percentInt}%`
                color: Theme.textColor
                font.pixelSize: 14
                font.weight: Font.DemiBold
            }

            Text {
                text: root.timeText ? `${root.stateLabel} · ${root.timeText}` : root.stateLabel
                color: root.low ? Theme.redColor : Qt.alpha(Theme.textColor, 0.8)
                font.pixelSize: 12
            }

            Text {
                visible: root.isLaptop && root.device.healthSupported
                text: `Health ${Math.round(root.device.healthPercentage)}%`
                color: Qt.alpha(Theme.textColor, 0.7)
                font.pixelSize: 11
            }
        }
    }
}
