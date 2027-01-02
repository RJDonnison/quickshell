import Quickshell
import Quickshell.Io
import QtQuick
import qs.config
import qs.utils
import qs.services

Item {
    id: root
    width: Theme.barSlot
    height: column.implicitHeight + 12

    Rectangle {
        anchors.fill: parent
        radius: Theme.cardRadius
        color: clockMouse.pressed ? Theme.surfacePressed
            : calendarPopup.menuVisible ? Theme.surfaceActive
            : clockMouse.containsMouse ? Theme.surfaceHover
            : "transparent"
        Behavior on color { ColorAnimation { duration: Theme.microMotion } }
    }

    Column {
        id: column
        anchors.centerIn: parent
        width: parent.width
        spacing: 3
        scale: Theme.reducedMotion ? 1 : (clockMouse.pressed ? 0.94 : clockMouse.containsMouse ? 1.03 : 1.0)
        Behavior on scale { NumberAnimation { duration: Theme.microMotion; easing.type: Theme.enterCurve } }

        MaterialIcon {
            anchors.horizontalCenter: parent.horizontalCenter
            icon: "calendar_month"
            size: 18
            color: calendarPopup.menuVisible ? Theme.accentColor : Theme.textMuted
            Behavior on color { ColorAnimation { duration: Theme.microMotion } }
        }

        Text {
            id: clock
            width: parent.width
            color: calendarPopup.menuVisible ? Theme.accentColor : Theme.textColor
            font.family: Theme.monoFont
            font.pixelSize: 14
            font.weight: Theme.weightTitle
            lineHeight: 0.95
            horizontalAlignment: Text.AlignHCenter
            text: String(Time.hours).padStart(2, "0") + "\n" + String(Time.minutes).padStart(2, "0")
            Behavior on color { ColorAnimation { duration: Theme.microMotion } }
        }
    }

    MouseArea {
        id: clockMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: calendarPopup.menuVisible = !calendarPopup.menuVisible
    }

    PopupMenu {
        id: calendarPopup
        anchorItem: root

        Calendar {}
    }
}
