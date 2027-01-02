import Quickshell
import QtQuick
import qs.config
import qs.services

Item {
  id: root
  required property Item anchorItem
  property bool menuVisible: false
  property bool grabFocus: false
  property int gap: 0
  property real cornerRadius: Theme.popupRadius
  property real padding: Theme.popupPadding
  property int enterDuration: Theme.popupMotion
  property int exitDuration: Theme.exitMotion
  property bool switching: false
  property real switchOffsetY: 0
  signal closeRequested()
  default property Component content

  property Item _cachedContent: null

  visible: false
  width: 0
  height: 0

  function ensureContent(parentItem) {
    if (!_cachedContent && content) {
      _cachedContent = content.createObject(parentItem)
    } else if (_cachedContent && _cachedContent.parent !== parentItem) {
      _cachedContent.parent = parentItem
    }
    return _cachedContent
  }

  function anchorCenterY() {
    const win = root.anchorItem?.QsWindow?.window
    if (!win?.contentItem) return NaN
    return root.anchorItem.mapToItem(win.contentItem, 0, root.anchorItem.height / 2).y
  }

  function prepareSwitch(direction, incoming) {
    root.switching = true
    root.switchOffsetY = incoming ? -direction * 6 : direction * 6
  }

  function clearSwitch() {
    root.switching = false
    root.switchOffsetY = 0
  }

  onMenuVisibleChanged: {
    if (root.menuVisible) {
      PopupState.open(root)
    } else {
      const switched = PopupState.close(root)
      if (!switched)
        root.clearSwitch()
      root.closeRequested()
    }
  }

  Component.onDestruction: {
    PopupState.close(root)
    if (_cachedContent) {
      _cachedContent.destroy()
      _cachedContent = null
    }
  }
}
