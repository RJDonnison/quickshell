pragma Singleton
pragma ComponentBehavior: Bound

import Quickshell
import QtQuick

Singleton {
  id: root

  // Geometry & spacing
  readonly property int barWidth: 46
  readonly property int barSlot: 34
  readonly property int barIconSize: 20
  readonly property int popupGap: 4
  readonly property int popupPadding: 12
  readonly property int popupRadius: 14
  readonly property int cardRadius: 10
  readonly property int controlRadius: 8

  // Motion
  readonly property bool reducedMotion: Quickshell.env("QS_REDUCED_MOTION") === "1"
      || Qt.styleHints.accessibility?.motionPreference === 1
  readonly property int microMotion: reducedMotion ? 0 : 85
  readonly property int fastMotion: reducedMotion ? 0 : 110
  readonly property int exitMotion: reducedMotion ? 0 : 140
  readonly property int popupMotion: reducedMotion ? 0 : 170
  readonly property int enterMotion: reducedMotion ? 0 : 210
  readonly property int panelMotion: reducedMotion ? 0 : 240
  readonly property int enterCurve: Easing.OutCubic
  readonly property int exitCurve: Easing.InQuad
  readonly property int settleCurve: Easing.OutQuart

  // Surface hierarchy: base (bar) -> elevated (popups/toasts) -> interactive (pills/controls/cards)
  property color backgroundColor: "#1F2023"
  readonly property color surfaceBase: backgroundColor
  property color surfaceElevated: "#2A2C30"
  property color surfaceInteractive: "#35383E"
  readonly property color foregroundColor: surfaceInteractive
  readonly property color surfaceHover: "#3F434B"
  readonly property color surfacePressed: "#4A4F58"
  readonly property color surfaceActive: Qt.alpha(accentColor, 0.16)
  readonly property color surfaceUrgent: Qt.alpha(redColor, 0.16)

  // Text & accents
  property color textColor: "#DCDDE0"
  property color textMuted: "#9FA4AC"
  property color textSubtle: "#6E737B"
  property color textOnAccent: "#181A1D"
  property color redColor: "#D16B64"
  property color accentColor: "#88C0FF"

  // Selective borders (floating separation, focus & urgency)
  readonly property color surfaceOutline: Qt.alpha("#FFFFFF", 0.08)
  readonly property color focusOutline: accentColor
  readonly property color urgentOutline: Qt.alpha(redColor, 0.72)

  // Typography scale
  readonly property string monoFont: "JetBrains Mono"
  readonly property int textTitle: 15
  readonly property int textBody: 13
  readonly property int textMeta: 12
  readonly property int textCaption: 11
  readonly property int weightTitle: Font.DemiBold
  readonly property int weightMedium: Font.Medium
  readonly property int weightBody: Font.Normal
}
