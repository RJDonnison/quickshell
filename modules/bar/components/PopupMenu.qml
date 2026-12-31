import Quickshell
import QtQuick
import qs.config
import qs.services
Item {
  id: root
  required property Item anchorItem
  property bool menuVisible: false
  property alias grabFocus: popup.grabFocus
  property int gap: Theme.popupGap
  property real cornerRadius: Theme.popupRadius
  property real padding: 10
  signal closeRequested()
  default property alias content: contentRow.data

  onMenuVisibleChanged: {
      if (root.menuVisible) {
          PopupState.open(root)
          popupContent.forceActiveFocus()
      } else {
          PopupState.close(root)
          root.closeRequested()
      }
  }

  PanelWindow {
    id: catcher
    visible: root.menuVisible
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    anchors { top: true; bottom: true; left: true; right: true }
    screen: root.anchorItem.QsWindow.window?.screen ?? null
    margins.right: Theme.barWidth

    MouseArea {
      anchors.fill: parent
      onClicked: root.menuVisible = false
    }
  }
  PopupWindow {
    id: popup
    visible: root.menuVisible || (!grabFocus && popupContent.opacity > 0)
    anchor.window: root.anchorItem.QsWindow.window
    anchor.edges: Edges.Left
    anchor.gravity: Edges.Left
    anchor.rect.x: -root.gap
    anchor.onAnchoring: {
      const center = root.anchorItem.mapToItem(anchor.window.contentItem, 0, root.anchorItem.height / 2)
      anchor.rect.y = Math.round(center.y)
    }
    implicitWidth: contentRow.implicitWidth + root.padding * 2
    implicitHeight: contentRow.implicitHeight + root.padding * 2
    color: "transparent"

    onVisibleChanged: {
      if (!visible && root.menuVisible)
        root.menuVisible = false
    }

    Rectangle {
      id: popupContent
      anchors.fill: parent
      color: Theme.backgroundColor
      radius: root.cornerRadius
      opacity: root.menuVisible ? 1 : 0
      scale: root.menuVisible || Theme.reducedMotion ? 1 : 0.98
      transformOrigin: Item.Right
      enabled: root.menuVisible

      focus: true
      Keys.onEscapePressed: root.menuVisible = false

      Behavior on opacity {
        NumberAnimation {
          duration: root.menuVisible ? Theme.enterMotion : Theme.fastMotion
          easing.type: Easing.OutCubic
        }
      }
      Behavior on scale {
        NumberAnimation {
          duration: root.menuVisible ? Theme.enterMotion : Theme.fastMotion
          easing.type: Easing.OutCubic
        }
      }

      Row {
        id: contentRow
        anchors.centerIn: parent
      }
    }
  }
}
