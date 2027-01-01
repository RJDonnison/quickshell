import QtQuick
import QtQuick.Controls
import qs.config
import qs.modules
import qs.services
import qs.utils

AbstractButton {
    id: root

    readonly property int unread: NotificationService.unreadCount
    property real clearedViewportHeight: 0

    width: 32
    height: 32
    padding: 0
    hoverEnabled: true
    Accessible.name: root.unread > 0 ? "Notifications, " + root.unread + " unread" : "Notifications"
    onClicked: {
        popupMenu.menuVisible = !popupMenu.menuVisible
        if (popupMenu.menuVisible)
            NotificationService.markAllRead()
    }

    background: Rectangle {
        radius: 10
        color: root.down || root.hovered ? Theme.foregroundColor : "transparent"
        border.width: root.visualFocus ? 1 : 0
        border.color: Theme.accentColor
        Behavior on color { ColorAnimation { duration: Theme.fastMotion } }
    }

    contentItem: Item {
        MaterialIcon {
            anchors.centerIn: parent
            icon: "notifications"
            size: 21
            color: root.unread > 0 ? Theme.accentColor : Theme.textColor
        }

        Rectangle {
            visible: root.unread > 0
            width: 15
            height: 15
            radius: 8
            color: Theme.accentColor
            anchors.top: parent.top
            anchors.right: parent.right

            Text {
                anchors.centerIn: parent
                text: root.unread > 9 ? "9+" : root.unread
                color: Theme.backgroundColor
                font.pixelSize: 8
                font.bold: true
            }
        }
    }

    PopupMenu {
        id: popupMenu
        anchorItem: root
        onMenuVisibleChanged: {
            if (menuVisible)
                root.clearedViewportHeight = 0
        }

        Column {
            spacing: 8
            width: 320

            Item {
                width: parent.width
                height: 30

                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: 4
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Notifications"
                    color: Theme.textColor
                    font.pixelSize: 16
                    font.weight: Font.DemiBold
                }

                AbstractButton {
                    id: clearButton
                    anchors.right: parent.right
                    height: parent.height
                    leftPadding: 10
                    rightPadding: 10
                    visible: NotificationService.historyEntries.length > 0
                    hoverEnabled: true
                    text: "Clear all"
                    onClicked: {
                        root.clearedViewportHeight = historyView.height
                        historyView.cancelFlick()
                        historyView.contentY = 0
                        NotificationService.clearHistory()
                    }

                    background: Rectangle {
                        radius: 8
                        color: clearButton.hovered || clearButton.down ? Theme.foregroundColor : "transparent"
                        border.width: clearButton.visualFocus ? 1 : 0
                        border.color: Theme.accentColor
                    }

                    contentItem: Text {
                        text: clearButton.text
                        color: Theme.accentColor
                        font.pixelSize: 12
                        verticalAlignment: Text.AlignVCenter
                    }
                }
            }

            Flickable {
                id: historyView
                width: parent.width
                implicitHeight: Math.max(root.clearedViewportHeight, Math.min(historyColumn.implicitHeight, 400))
                contentWidth: width
                contentHeight: historyColumn.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                Column {
                    id: historyColumn
                    width: parent.width
                    spacing: 6

                    Repeater {
                        model: NotificationService.historyEntries

                        delegate: NotificationCard {
                            required property int index
                            required property var modelData

                            entry: modelData
                            width: historyColumn.width
                            inHistory: true
                            onDismissed: NotificationService.dismissEntry(index)
                        }
                    }

                    Text {
                        width: parent.width
                        height: visible ? Math.max(50, root.clearedViewportHeight) : 0
                        visible: NotificationService.historyEntries.length === 0
                        verticalAlignment: Text.AlignVCenter
                        horizontalAlignment: Text.AlignHCenter
                        text: "Nothing needs attention"
                        color: Theme.textColor
                        font.pixelSize: 13
                    }
                }
            }
        }
    }
}
