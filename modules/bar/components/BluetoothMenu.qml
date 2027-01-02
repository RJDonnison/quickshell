import Quickshell
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell.Bluetooth as QsBt
import qs.config
import qs.utils
import qs.services

Item {
  id: root
  implicitWidth: 28
  implicitHeight: 28

  Rectangle {
    id: trigger
    anchors.fill: parent
    radius: width / 2
    color: triggerMouse.pressed ? Theme.surfacePressed
      : popup.menuVisible ? Theme.surfaceActive
      : triggerMouse.containsMouse ? Theme.surfaceHover
      : "transparent"
    Behavior on color { ColorAnimation { duration: Theme.microMotion } }

    MaterialIcon {
      id: icon
      anchors.centerIn: parent
      icon: Icons.getBluetoothIcon(Bluetooth.connected, Bluetooth.enabled)
      size: Theme.barIconSize
      color: popup.menuVisible ? Theme.accentColor : Theme.textColor
      scale: Theme.reducedMotion ? 1 : (triggerMouse.pressed ? 0.88 : triggerMouse.containsMouse ? 1.08 : 1.0)
      Behavior on color { ColorAnimation { duration: Theme.microMotion } }
      Behavior on scale { NumberAnimation { duration: Theme.microMotion; easing.type: Theme.enterCurve } }
    }

    MouseArea {
      id: triggerMouse
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: popup.menuVisible = !popup.menuVisible
    }
  }

  PopupMenu {
    id: popup
    anchorItem: trigger
    Column {
      width: 232
      spacing: 10

      Item {
        width: parent.width
        height: 24

        Text {
          text: "Bluetooth"
          color: Theme.textColor
          font.pixelSize: Theme.textTitle
          font.weight: Theme.weightTitle
          anchors.verticalCenter: parent.verticalCenter
          anchors.left: parent.left
        }

        Rectangle {
          id: toggle
          width: 34
          height: 18
          radius: 9
          anchors.verticalCenter: parent.verticalCenter
          anchors.right: parent.right
          color: Bluetooth.enabled ? Theme.accentColor
            : toggleMouse.containsMouse ? Theme.surfaceHover : Theme.surfaceInteractive
          Behavior on color { ColorAnimation { duration: Theme.microMotion } }
          Rectangle {
            width: 12
            height: 12
            radius: 6
            color: Bluetooth.enabled ? Theme.textOnAccent : Theme.textColor
            y: (parent.height - height) / 2
            x: Bluetooth.enabled ? parent.width - width - 3 : 3
            Behavior on x { NumberAnimation { duration: Theme.fastMotion; easing.type: Theme.enterCurve } }
          }

          MouseArea {
            id: toggleMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: Bluetooth.toggleEnabled()
          }
        }
      }

      Column {
        width: parent.width
        spacing: 4
        visible: Bluetooth.enabled

        ListView {
          width: parent.width
          height: Math.max(0, Math.min(count * 40 - 4, 236, (trigger.QsWindow.window?.screen?.height ?? 600) - 100))
          visible: count > 0
          spacing: 4
          clip: true
          boundsBehavior: Flickable.StopAtBounds
          model: popup.menuVisible && Bluetooth.enabled ? Bluetooth.knownDevices : []
          ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

          delegate: Rectangle {
            required property var modelData
            readonly property bool connected: modelData.state === QsBt.BluetoothDeviceState.Connected
            width: ListView.view.width - 8
            height: 36
            radius: Theme.controlRadius
            color: rowMouse.pressed ? Theme.surfacePressed
              : connected ? Theme.surfaceActive
              : rowMouse.containsMouse ? Theme.surfaceHover
              : "transparent"
            Behavior on color { ColorAnimation { duration: Theme.microMotion } }
            RowLayout {
              anchors.fill: parent
              anchors.leftMargin: 10
              anchors.rightMargin: 10
              spacing: 8

              Text {
                text: modelData.name
                color: connected ? Theme.accentColor : Theme.textColor
                font.pixelSize: Theme.textBody
                font.weight: connected ? Theme.weightMedium : Theme.weightBody
                Layout.fillWidth: true
                elide: Text.ElideRight
              }

              Text {
                text: modelData.state === QsBt.BluetoothDeviceState.Connecting
                      || modelData.state === QsBt.BluetoothDeviceState.Disconnecting
                      ? "…"
                      : (connected ? "Connected" : "Connect")
                color: connected ? Theme.accentColor : Theme.textMuted
                font.pixelSize: Theme.textCaption
                font.weight: Theme.weightMedium
              }
            }

            MouseArea {
              id: rowMouse
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              onClicked: {
                if (connected)
                  modelData.disconnect()
                else
                  modelData.connect()
              }
            }
          }
        }

        Text {
          visible: Bluetooth.knownDevices.length === 0
          text: "No paired devices"
          color: Theme.textMuted
          font.pixelSize: Theme.textMeta
        }
      }
    }
  }
}
