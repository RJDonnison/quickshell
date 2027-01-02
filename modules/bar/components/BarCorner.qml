import Quickshell
import QtQuick
import qs.config

PanelWindow {
  id: corner
  required property bool topEdge
  readonly property int r: Theme.popupRadius

  anchors {
    top: topEdge
    bottom: !topEdge
    right: true
  }
  margins.right: Theme.barWidth
  implicitWidth: r
  implicitHeight: r
  color: "transparent"
  exclusionMode: ExclusionMode.Ignore
  mask: Region {}

  Canvas {
    anchors.fill: parent
    antialiasing: true
    renderTarget: Canvas.Image
    renderStrategy: Canvas.Immediate

    readonly property string drawKey: `${corner.topEdge}|${corner.r}|${Theme.surfaceBase}`
    onDrawKeyChanged: requestPaint()
    Component.onCompleted: requestPaint()

    onPaint: {
      const ctx = getContext("2d")
      ctx.reset()
      ctx.fillStyle = Theme.surfaceBase
      ctx.beginPath()
      if (corner.topEdge) {
        ctx.moveTo(0, 0)
        ctx.lineTo(corner.r, 0)
        ctx.lineTo(corner.r, corner.r)
        ctx.arc(0, corner.r, corner.r, 0, -Math.PI / 2, true)
      } else {
        ctx.moveTo(corner.r, 0)
        ctx.lineTo(corner.r, corner.r)
        ctx.lineTo(0, corner.r)
        ctx.arc(0, 0, corner.r, Math.PI / 2, 0, true)
      }
      ctx.closePath()
      ctx.fill()
    }
  }
}
