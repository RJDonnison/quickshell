import Quickshell
import QtQuick
import QtQuick.Controls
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
      icon: Icons.getVolumeIcon(Volume.level, Volume.muted)
      size: Theme.barIconSize
      color: popup.menuVisible ? Theme.accentColor
        : Volume.muted ? Theme.textMuted : Theme.textColor
      scale: Theme.reducedMotion ? 1 : (triggerMouse.pressed ? 0.88 : triggerMouse.containsMouse ? 1.08 : 1.0)
      Behavior on color { ColorAnimation { duration: Theme.microMotion } }
      Behavior on scale { NumberAnimation { duration: Theme.microMotion; easing.type: Theme.enterCurve } }
    }

    MouseArea {
      id: triggerMouse
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: {
        if (popup.menuVisible)
          Volume.toggleMute()
        else
          popup.menuVisible = true
      }
    }

    WheelHandler {
      target: null
      onWheel: event => {
        if (event.angleDelta.y)
          Volume.setVolume(Volume.level + event.angleDelta.y / 120 * 0.05)
      }
    }
  }

  PopupMenu {
    id: popup
    anchorItem: trigger

    Column {
      spacing: 10

      Slider {
        id: slider
        anchors.horizontalCenter: parent.horizontalCenter
        width: 36
        height: 140
        padding: 0
        orientation: Qt.Vertical
        value: Volume.level
        stepSize: 0.05
        enabled: Volume.available
        hoverEnabled: true
        Accessible.name: "Volume"
        onMoved: Volume.setVolume(value)

        background: Rectangle {
          x: (slider.width - width) / 2
          width: 6
          height: slider.height
          radius: 3
          color: Theme.surfaceInteractive

          Rectangle {
            width: parent.width
            height: parent.height * slider.position
            radius: parent.radius
            color: Volume.muted ? Theme.textMuted : Theme.accentColor
            anchors.bottom: parent.bottom
          }
        }

        handle: Rectangle {
          width: 14
          height: 14
          radius: 7
          color: !slider.enabled ? Theme.textSubtle
            : slider.pressed ? Theme.accentColor : Theme.textColor
          scale: Theme.reducedMotion ? 1 : (slider.pressed ? 1.18 : slider.hovered ? 1.08 : 1.0)
          border.width: slider.visualFocus ? 2 : 0
          border.color: Theme.focusOutline
          x: (slider.width - width) / 2
          y: slider.visualPosition * (slider.height - height)
          Behavior on color { ColorAnimation { duration: Theme.microMotion } }
          Behavior on scale { NumberAnimation { duration: Theme.microMotion; easing.type: Theme.enterCurve } }
        }
      }

      Text {
        width: 48
        horizontalAlignment: Text.AlignHCenter
        anchors.horizontalCenter: parent.horizontalCenter
        text: !Volume.available ? "–" : Volume.muted ? "Muted" : Math.round(Volume.level * 100) + "%"
        color: !Volume.available || Volume.muted ? Theme.textMuted : Theme.textColor
        font.family: Theme.monoFont
        font.pixelSize: Theme.textMeta
        font.weight: Theme.weightMedium
      }
    }
  }
}
