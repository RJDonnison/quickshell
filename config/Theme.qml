pragma Singleton
pragma ComponentBehavior: Bound

import Quickshell
import QtQuick

Singleton {
  id: root

  readonly property int barWidth: 46
  readonly property int popupGap: 4
  readonly property int popupRadius: 14
  readonly property int fastMotion: 110
  readonly property int enterMotion: 190
  readonly property bool reducedMotion: Quickshell.env("QS_REDUCED_MOTION") === "1"
      || Qt.styleHints.accessibility?.motionPreference === 1

  property color backgroundColor: "#262626"
  property color foregroundColor: "#55595A"
  property color textColor: "#AFAFAD"
  property color redColor: "#D16B64"
  property color accentColor: "#88C0FF"
}
