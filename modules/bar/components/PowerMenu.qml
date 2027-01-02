import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.config
import qs.utils

Item {
  id: root
  implicitWidth: Theme.barSlot
  implicitHeight: Theme.barSlot

  property string pendingAction: ""

  AbstractButton {
    id: powerButton
    anchors.fill: parent
    padding: 0
    hoverEnabled: true
    Accessible.name: "Power menu"
    onClicked: popup.menuVisible = !popup.menuVisible

    background: Rectangle {
      radius: Theme.cardRadius
      color: powerButton.down ? Qt.alpha(Theme.redColor, 0.26)
        : (popup.menuVisible || powerButton.hovered) ? Theme.surfaceUrgent
        : "transparent"
      border.width: powerButton.visualFocus ? 1 : 0
      border.color: Theme.redColor
      Behavior on color { ColorAnimation { duration: Theme.microMotion } }
    }

    contentItem: Item {
      MaterialIcon {
        id: powerIcon
        anchors.centerIn: parent
        icon: "power_settings_new"
        size: Theme.barIconSize
        weight: 500
        grade: 0
        color: powerButton.down || powerButton.hovered || popup.menuVisible ? Qt.lighter(Theme.redColor, 1.15) : Theme.redColor
        scale: Theme.reducedMotion ? 1 : (powerButton.down ? 0.88 : powerButton.hovered ? 1.08 : 1.0)
        Behavior on color { ColorAnimation { duration: Theme.microMotion } }
        Behavior on scale { NumberAnimation { duration: Theme.microMotion; easing.type: Theme.enterCurve } }
      }
    }
  }

  function runConfirmedAction() {
    const action = root.pendingAction
    root.pendingAction = ""
    popup.menuVisible = false
    if (action === "poweroff") {
      shutdownProc.running = true
    } else if (action === "restart") {
      restartProc.running = true
    }
  }

  PopupMenu {
    id: popup
    anchorItem: powerButton
    onMenuVisibleChanged: {
      if (!menuVisible)
        root.pendingAction = ""
    }

    Column {
      width: 184
      spacing: 4

      Column {
        width: parent.width
        spacing: 4
        visible: root.pendingAction === ""

        Repeater {
          model: [
            { iconName: "bedtime", label: "Sleep", action: "sleep", destructive: false },
            { iconName: "restart_alt", label: "Restart", action: "restart", destructive: false },
            { iconName: "power_settings_new", label: "Power Off", action: "poweroff", destructive: true }
          ]

          delegate: AbstractButton {
            id: actionBtn
            required property var modelData

            width: parent.width
            implicitHeight: 34
            hoverEnabled: true
            Accessible.name: modelData.label
            onClicked: {
              if (modelData.action === "sleep") {
                popup.menuVisible = false
                sleepProc.running = true
              } else {
                root.pendingAction = modelData.action
              }
            }

            background: Rectangle {
              radius: Theme.controlRadius
              color: actionBtn.down
                ? (actionBtn.modelData.destructive ? Qt.alpha(Theme.redColor, 0.26) : Theme.surfacePressed)
                : actionBtn.hovered
                  ? (actionBtn.modelData.destructive ? Theme.surfaceUrgent : Theme.surfaceHover)
                  : "transparent"
              border.width: actionBtn.visualFocus ? 1 : 0
              border.color: actionBtn.modelData.destructive ? Theme.redColor : Theme.focusOutline
              Behavior on color { ColorAnimation { duration: Theme.microMotion } }
            }

            contentItem: RowLayout {
              spacing: 10
              Item { width: 2 }
              MaterialIcon {
                icon: actionBtn.modelData.iconName
                size: Theme.barIconSize
                color: actionBtn.modelData.destructive ? Theme.redColor : Theme.textColor
                scale: Theme.reducedMotion ? 1 : (actionBtn.down ? 0.90 : actionBtn.hovered ? 1.06 : 1.0)
                Behavior on scale { NumberAnimation { duration: Theme.microMotion; easing.type: Theme.enterCurve } }
              }
              Text {
                Layout.fillWidth: true
                text: actionBtn.modelData.label
                color: actionBtn.modelData.destructive ? Theme.redColor : Theme.textColor
                font.pixelSize: Theme.textBody
                font.weight: Theme.weightMedium
              }
            }
          }
        }
      }

      Column {
        width: parent.width
        spacing: 8
        visible: root.pendingAction !== ""

        Text {
          width: parent.width
          leftPadding: 4
          rightPadding: 4
          text: root.pendingAction === "poweroff" ? "Power off now?" : "Restart now?"
          color: Theme.textColor
          font.pixelSize: Theme.textBody
          font.weight: Theme.weightTitle
          wrapMode: Text.WordWrap
        }

        RowLayout {
          width: parent.width
          spacing: 6

          AbstractButton {
            id: cancelBtn
            Layout.fillWidth: true
            implicitHeight: 32
            hoverEnabled: true
            Accessible.name: "Cancel"
            onClicked: root.pendingAction = ""

            background: Rectangle {
              radius: Theme.controlRadius
              color: cancelBtn.down ? Theme.surfacePressed
                : cancelBtn.hovered ? Theme.surfaceHover
                : Theme.surfaceInteractive
              border.width: cancelBtn.visualFocus ? 1 : 0
              border.color: Theme.focusOutline
              Behavior on color { ColorAnimation { duration: Theme.microMotion } }
            }

            contentItem: Text {
              text: "Cancel"
              color: Theme.textColor
              font.pixelSize: Theme.textMeta
              font.weight: Theme.weightMedium
              horizontalAlignment: Text.AlignHCenter
              verticalAlignment: Text.AlignVCenter
            }
          }

          AbstractButton {
            id: confirmBtn
            Layout.fillWidth: true
            implicitHeight: 32
            hoverEnabled: true
            Accessible.name: root.pendingAction === "poweroff" ? "Confirm Power Off" : "Confirm Restart"
            onClicked: root.runConfirmedAction()

            background: Rectangle {
              radius: Theme.controlRadius
              color: confirmBtn.down
                ? Qt.darker(Theme.redColor, 1.15)
                : confirmBtn.hovered ? Qt.lighter(Theme.redColor, 1.08) : Theme.redColor
              border.width: confirmBtn.visualFocus ? 1 : 0
              border.color: Theme.textColor
              Behavior on color { ColorAnimation { duration: Theme.microMotion } }
            }

            contentItem: Text {
              text: root.pendingAction === "poweroff" ? "Power Off" : "Restart"
              color: Theme.textOnAccent
              font.pixelSize: Theme.textMeta
              font.weight: Theme.weightTitle
              horizontalAlignment: Text.AlignHCenter
              verticalAlignment: Text.AlignVCenter
            }
          }
        }
      }
    }
  }

  Process { id: shutdownProc; command: ["systemctl", "poweroff"] }
  Process { id: restartProc; command: ["systemctl", "reboot"] }
  Process { id: sleepProc; command: ["systemctl", "suspend"] }
}
