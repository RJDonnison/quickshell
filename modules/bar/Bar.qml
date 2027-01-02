import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import qs.config
import qs.services
import "components"

PanelWindow {
  id: sidebar

  anchors {
    top: true
    bottom: true
    right: true
  }

  color: Theme.surfaceBase
  exclusionMode: Qt.platform.pluginName === "xcb" && Quickshell.screens.length > 1
    ? ExclusionMode.Ignore : ExclusionMode.Auto

  implicitWidth: Theme.barWidth

  // Dismiss any open bar popup when clicking empty background space on the bar.
  MouseArea {
    anchors.fill: parent
    z: -1
    enabled: PopupState.activeMenu !== null
    onClicked: PopupState.closeAll()
  }

  Text {
    id: icon
    anchors {
      top: parent.top
      topMargin: 10
      horizontalCenter: parent.horizontalCenter
    }
    text: "\udb82\udcc7"
    font.family: "JetBrainsMono Nerd Font"
    font.pixelSize: Theme.barIconSize
    color: Theme.textMuted
  }

  RunningApps {
    anchors {
      top: icon.bottom
      topMargin: 10
      bottom: notificationTray.top
      bottomMargin: 10
      horizontalCenter: parent.horizontalCenter
    }
  }

  NotificationTray {
    id: notificationTray
    anchors {
      bottom: battery.top
      bottomMargin: 10
      horizontalCenter: parent.horizontalCenter
    }
  }

  Battery {
    id: battery
    anchors {
      bottom: clock.top
      bottomMargin: visible ? 10 : 0
      horizontalCenter: parent.horizontalCenter
    }
  }

  Clock {
    id: clock

     anchors {
      bottom: pill.top
      bottomMargin: 10
      horizontalCenter: parent.horizontalCenter
    }
  }

  Rectangle {
    id: pill
    anchors {
        bottom: powerMenu.top
        bottomMargin: 10
        horizontalCenter: parent.horizontalCenter
    }
    property real itemSpacing: 4
    property real padding: 3
    property real iconSlot: 28
    default property alias content: column.children
    implicitWidth: Theme.barSlot
    implicitHeight: column.implicitHeight + padding * 2
    radius: implicitWidth / 2
    color: Theme.surfaceElevated

    Column {
        id: column
        anchors.centerIn: parent
        spacing: pill.itemSpacing

        Item {
            width: pill.iconSlot
            height: pill.iconSlot
            WifiMenu {
                anchors.centerIn: parent
            }
        }
        Item {
            width: pill.iconSlot
            height: pill.iconSlot
            BluetoothMenu {
                anchors.centerIn: parent
            }
        }
        Item {
            width: pill.iconSlot
            height: pill.iconSlot
            VolumeSlider {
                anchors.centerIn: parent
            }
        }
    }
  }

  PowerMenu {
    id: powerMenu
    anchors {
      bottom: parent.bottom
      bottomMargin: 8
      horizontalCenter: parent.horizontalCenter
    }
  }

  // Concave fillets soften the bar's inner top/bottom edges without adding a screen border.
  BarCorner { topEdge: true; screen: sidebar.screen }
  BarCorner { topEdge: false; screen: sidebar.screen }

  // Single shared overlay host for all bar popups (replaces per-menu PopupWindow + catcher windows).
  PanelWindow {
    id: popupHost

    property var displayMenu: null
    property Item activeContent: null
    property real anchorCenterY: 0
    property real openProgress: 0
    property int animDuration: Theme.popupMotion
    property int animCurve: Theme.enterCurve

    readonly property bool menuOpen: PopupState.activeMenu !== null
    readonly property bool hostActive: menuOpen || openProgress > 0

    function syncMenu() {
      const next = PopupState.activeMenu
      if (next) {
        const isSwitch = displayMenu !== null && displayMenu !== next
        if (activeContent && activeContent !== next._cachedContent)
          activeContent.visible = false
        displayMenu = next
        const item = next.ensureContent(contentSlot)
        if (item)
          item.visible = true
        activeContent = item
        updateAnchor()
        animDuration = next.enterDuration ?? Theme.popupMotion
        animCurve = Theme.enterCurve
        if (isSwitch && !Theme.reducedMotion) {
          // Reset without animating so switching menus slides out fresh from the bar edge.
          openBehavior.enabled = false
          openProgress = 0
          openBehavior.enabled = true
        }
        openProgress = 1
        Qt.callLater(() => popupScope.forceActiveFocus())
      } else {
        animDuration = displayMenu?.exitDuration ?? Theme.exitMotion
        animCurve = Theme.exitCurve
        openProgress = 0
      }
    }

    Behavior on openProgress {
      id: openBehavior
      NumberAnimation {
        duration: popupHost.animDuration
        easing.type: popupHost.animCurve
      }
    }

    function updateAnchor() {
      const anchor = displayMenu?.anchorItem
      if (!anchor) return
      anchorCenterY = anchor.mapToItem(sidebar.contentItem, 0, anchor.height / 2).y
    }

    screen: sidebar.screen
    // Stay mapped permanently so KWin's ScaleEffect (which animates new layer-shell surfaces
    // as normalWindow) never zooms the 1874px overlay from screen center when opening popups.
    visible: true
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: menuOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    color: "transparent"
    anchors { top: true; bottom: true; left: true; right: true }
    margins.right: Theme.barWidth
    mask: Region {
      width: popupHost.hostActive ? popupHost.width : 0
      height: popupHost.hostActive ? popupHost.height : 0
    }

    Binding {
      when: Qt.platform.pluginName === "xcb"
      target: popupHost
      property: "focusable"
      value: popupHost.menuOpen
    }

    Connections {
      target: PopupState
      function onActiveMenuChanged() { popupHost.syncMenu() }
    }

    onHostActiveChanged: {
      if (hostActive) {
        updateAnchor()
        Qt.callLater(() => popupScope.forceActiveFocus())
      } else if (!menuOpen) {
        if (activeContent) {
          activeContent.visible = false
          activeContent = null
        }
        displayMenu = null
      }
    }

    onHeightChanged: updateAnchor()

    Shortcut {
      sequences: [StandardKey.Cancel]
      context: Qt.WindowShortcut
      enabled: popupHost.menuOpen
      onActivated: PopupState.closeAll()
    }

    FocusScope {
      id: popupScope
      anchors.fill: parent
      focus: true
      Keys.onEscapePressed: event => {
        PopupState.closeAll()
        event.accepted = true
      }

      MouseArea {
        anchors.fill: parent
        enabled: popupHost.menuOpen
        onClicked: PopupState.closeAll()
      }

      Item {
        id: popupCard
        visible: popupHost.hostActive
        readonly property real pad: popupHost.displayMenu ? popupHost.displayMenu.padding : Theme.popupPadding
        readonly property int gap: popupHost.displayMenu ? popupHost.displayMenu.gap : 0
        readonly property bool docked: gap === 0
        readonly property real bodyR: popupHost.displayMenu ? popupHost.displayMenu.cornerRadius : Theme.popupRadius
        readonly property real contentW: (popupHost.activeContent ? Math.max(popupHost.activeContent.width, popupHost.activeContent.implicitWidth) : 0) + pad * 2
        readonly property real contentH: (popupHost.activeContent ? Math.max(popupHost.activeContent.height, popupHost.activeContent.implicitHeight) : 0) + pad * 2
        readonly property real maxWinH: popupHost.height > 0 ? popupHost.height : (sidebar.screen?.height ?? 0)
        readonly property real idealBodyY: Math.max(0, Math.min(maxWinH - contentH, Math.round(popupHost.anchorCenterY - contentH / 2)))
        readonly property real topFillet: docked && idealBodyY >= 2 ? Math.min(bodyR, idealBodyY) : 0
        readonly property real bottomFillet: docked && (maxWinH - (idealBodyY + contentH)) >= 2 ? Math.min(bodyR, maxWinH - (idealBodyY + contentH)) : 0
        // Fallback to screen width before Wayland configures popupHost so x never jumps to 0.
        readonly property real hostW: popupHost.width > 0 ? popupHost.width : Math.max(0, (sidebar.screen?.width ?? 0) - Theme.barWidth)
        readonly property real restX: Math.max(0, hostW - contentW - gap)

        width: contentW
        height: contentH + topFillet + bottomFillet
        x: Theme.reducedMotion ? restX : hostW + (restX - hostW) * popupHost.openProgress
        y: idealBodyY - topFillet
        opacity: Theme.reducedMotion ? (popupHost.menuOpen ? 1 : 0) : 1
        enabled: popupHost.menuOpen

        Canvas {
          id: bgCanvas
          anchors.fill: parent
          antialiasing: true
          renderTarget: Canvas.Image
          renderStrategy: Canvas.Immediate

          readonly property string drawKey: [
            popupHost.hostActive, Math.round(width), Math.round(height),
            popupCard.topFillet, popupCard.bottomFillet, popupCard.bodyR,
            popupCard.docked, Theme.surfaceBase, Theme.surfaceOutline
          ].join("|")

          onDrawKeyChanged: {
            if (popupHost.hostActive && width > 0 && height > 0)
              requestPaint()
          }

          onPaint: {
            if (width <= 0 || height <= 0)
              return
            const ctx = getContext("2d")
            ctx.reset()
            const w = width
            const y0 = popupCard.topFillet
            const y1 = y0 + popupCard.contentH
            const rL = Math.min(popupCard.bodyR, w / 2, popupCard.contentH / 2)
            const rT = popupCard.docked ? popupCard.topFillet : 0
            const rB = popupCard.docked ? popupCard.bottomFillet : 0

            function trace(inset, closed) {
              const r = Math.max(0, rL - inset)
              ctx.beginPath()
              if (!popupCard.docked) {
                ctx.moveTo(w - rL, y0 + inset)
                ctx.lineTo(rL, y0 + inset)
                ctx.arc(rL, y0 + rL, r, -Math.PI / 2, Math.PI, true)
                ctx.lineTo(inset, y1 - rL)
                ctx.arc(rL, y1 - rL, r, Math.PI, Math.PI / 2, true)
                ctx.lineTo(w - rL, y1 - inset)
                ctx.arc(w - rL, y1 - rL, r, Math.PI / 2, 0, true)
                ctx.lineTo(w - inset, y0 + rL)
                ctx.arc(w - rL, y0 + rL, r, 0, -Math.PI / 2, true)
                if (closed) ctx.closePath()
                return
              }

              if (rT > 0)
                ctx.arc(w - rT, 0, rT + inset, 0, Math.PI / 2, false)
              else
                ctx.moveTo(w, y0 + inset)

              ctx.lineTo(rL, y0 + inset)
              ctx.arc(rL, y0 + rL, r, -Math.PI / 2, Math.PI, true)
              ctx.lineTo(inset, y1 - rL)
              ctx.arc(rL, y1 - rL, r, Math.PI, Math.PI / 2, true)

              if (rB > 0) {
                ctx.lineTo(w - rB, y1 - inset)
                ctx.arc(w - rB, y1 + rB, rB + inset, -Math.PI / 2, 0, false)
              } else {
                ctx.lineTo(w, y1 - inset)
              }

              if (closed) {
                ctx.lineTo(w, rT > 0 ? 0 : y0 + inset)
                ctx.closePath()
              }
            }

            // Fill with bar's surfaceBase so bar + docked popup merge into one seamless silhouette.
            trace(0, true)
            ctx.fillStyle = Theme.surfaceBase
            ctx.fill()

            trace(0.5, false)
            ctx.strokeStyle = Theme.surfaceOutline
            ctx.lineWidth = 1
            ctx.lineCap = "butt"
            ctx.stroke()
          }
        }

        // Absorb clicks on non-interactive card body padding so they don't dismiss the popup.
        MouseArea {
          x: 0
          y: popupCard.topFillet
          width: popupCard.contentW
          height: popupCard.contentH
        }

        Item {
          id: contentSlot
          width: popupCard.contentW - popupCard.pad * 2
          height: popupCard.contentH - popupCard.pad * 2
          x: popupCard.pad
          y: popupCard.topFillet + popupCard.pad
        }
      }
    }
  }
}
