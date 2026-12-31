import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import qs.config
import qs.services

PanelWindow {
    id: root

    anchors { top: true; right: true }
    margins { top: 10; right: Theme.barWidth + Theme.popupGap }
    implicitWidth: Math.max(1, Math.min(360, (screen?.width ?? 0) - margins.right - 8))
    implicitHeight: popupColumn.implicitHeight
    visible: NotificationService.activeNotifications.length > 0
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore

    Column {
        id: popupColumn
        width: root.implicitWidth
        spacing: 6

        move: Transition {
            enabled: !Theme.reducedMotion
            NumberAnimation { property: "y"; duration: Theme.enterMotion; easing.type: Easing.OutCubic }
        }

        Repeater {
            model: ScriptModel {
                values: NotificationService.activeNotifications.slice(-3).reverse()
                comparisonMode: ObjectComparison.Identity
            }

            delegate: NotificationCard {
                id: card
                required property var modelData

                entry: modelData
                width: popupColumn.width
                onDismissed: entry.dismiss()

                HoverHandler {
                    onHoveredChanged: {
                        if (hovered)
                            NotificationService.hoveredPopup = card.entry
                        else if (NotificationService.hoveredPopup === card.entry)
                            NotificationService.hoveredPopup = null
                    }
                }

                Component.onDestruction: {
                    if (NotificationService.hoveredPopup === entry)
                        NotificationService.hoveredPopup = null
                }

                transform: Translate { id: slide }
                ParallelAnimation {
                    running: true
                    NumberAnimation {
                        target: card
                        property: "opacity"
                        from: 0
                        to: 1
                        duration: Theme.enterMotion
                        easing.type: Easing.OutCubic
                    }
                    NumberAnimation {
                        target: slide
                        property: "x"
                        from: Theme.reducedMotion ? 0 : 6
                        to: 0
                        duration: Theme.enterMotion
                        easing.type: Easing.OutCubic
                    }
                }

                Flow {
                    id: actions
                    visible: card.entry.actions.length > 0
                    Layout.fillWidth: true
                    spacing: 6

                    Repeater {
                        model: card.entry.actions

                        delegate: AbstractButton {
                            id: action
                            required property var modelData

                            width: Math.min(implicitWidth, actions.width)
                            implicitWidth: actionLabel.implicitWidth + 16
                            implicitHeight: 28
                            leftPadding: 8
                            rightPadding: 8
                            hoverEnabled: true
                            text: modelData.text
                            onClicked: modelData.invoke()

                            background: Rectangle {
                                radius: 8
                                color: action.hovered || action.down ? Theme.textColor : Theme.accentColor
                                border.width: action.visualFocus ? 1 : 0
                                border.color: Theme.backgroundColor
                            }

                            contentItem: Text {
                                id: actionLabel
                                text: action.text
                                textFormat: Text.PlainText
                                elide: Text.ElideRight
                                verticalAlignment: Text.AlignVCenter
                                font.pixelSize: 12
                                font.weight: Font.Medium
                                color: Theme.backgroundColor
                            }
                        }
                    }
                }

                TextField {
                    visible: card.entry.hasInlineReply
                    Layout.fillWidth: true
                    placeholderText: card.entry.inlineReplyPlaceholder || "Reply"
                    onAccepted: {
                        if (text.length > 0) {
                            card.entry.sendInlineReply(text)
                            clear()
                        }
                    }
                }
            }
        }
    }
}
