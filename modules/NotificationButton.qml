import QtQuick
import QtQuick.Controls
import qs.config
import qs.utils

AbstractButton {
    id: button
    property string iconName: ""
    property bool subtle: false
    property bool destructive: false
    property real iconRotation: 0
    implicitWidth: iconName ? 30 : textLabel.implicitWidth + 20
    implicitHeight: 30
    leftPadding: iconName ? 0 : 10
    rightPadding: leftPadding
    topPadding: 0
    bottomPadding: 0
    hoverEnabled: true
    scale: Theme.reducedMotion ? 1 : (button.down ? 0.93 : 1.0)
    Behavior on scale { NumberAnimation { duration: Theme.microMotion; easing.type: Theme.enterCurve } }

    background: Rectangle {
        radius: Theme.controlRadius
        color: !button.enabled ? Theme.surfaceBase
            : button.down
                ? (button.destructive ? Theme.redColor : Theme.surfacePressed)
                : button.hovered
                    ? (button.destructive ? Theme.surfaceUrgent : Theme.surfaceHover)
                    : (button.subtle || !button.iconName ? Theme.surfaceInteractive : "transparent")
        border.width: button.visualFocus ? 1 : 0
        border.color: Theme.focusOutline
        Behavior on color { ColorAnimation { duration: Theme.microMotion } }
    }

    contentItem: Item {
        MaterialIcon {
            visible: !!button.iconName
            anchors.centerIn: parent
            icon: button.iconName
            size: 17
            color: !button.enabled ? Theme.textSubtle
                : button.down
                    ? (button.destructive ? Theme.textOnAccent : Theme.textColor)
                    : button.hovered
                        ? (button.destructive ? Theme.redColor : Theme.textColor)
                        : (button.subtle ? Theme.textColor : Theme.textMuted)
            rotation: button.iconRotation
            Behavior on color { ColorAnimation { duration: Theme.microMotion } }
            Behavior on rotation { NumberAnimation { duration: Theme.popupMotion; easing.type: Theme.settleCurve } }
        }

        Text {
            id: textLabel
            visible: !button.iconName
            anchors.fill: parent
            text: button.text
            textFormat: Text.PlainText
            font.pixelSize: Theme.textMeta
            font.weight: Theme.weightMedium
            color: !button.enabled ? Theme.textSubtle
                : button.down ? Theme.textColor
                : button.hovered ? Theme.accentColor : Theme.textColor
            elide: Text.ElideRight
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
    }
}
