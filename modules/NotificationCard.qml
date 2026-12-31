import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Notifications
import Quickshell.Widgets
import qs.config
import qs.utils

Rectangle {
    id: card
    required property var entry
    property bool inHistory: false
    readonly property bool critical: entry.urgency === NotificationUrgency.Critical
    signal dismissed()
    default property alias details: content.data

    implicitHeight: content.implicitHeight + 24
    radius: Theme.popupRadius
    color: inHistory ? Qt.darker(Theme.backgroundColor, 1.1) : Theme.backgroundColor
    border.width: critical ? 2 : 0
    border.color: Theme.accentColor

    ColumnLayout {
        id: content
        anchors.fill: parent
        anchors.margins: 12
        spacing: 6

        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            Rectangle {
                Layout.preferredWidth: 32
                Layout.preferredHeight: 32
                radius: 9
                color: Theme.foregroundColor

                IconImage {
                    anchors.centerIn: parent
                    implicitSize: 20
                    source: Quickshell.iconPath(card.entry.appIcon || "dialog-information", "dialog-information")
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                Text {
                    Layout.fillWidth: true
                    text: (card.critical ? "Urgent · " : "") + (card.entry.appName || "Notification")
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: card.critical ? Theme.accentColor : Theme.textColor
                    font.pixelSize: 11
                    font.weight: Font.Medium
                }

                Text {
                    Layout.fillWidth: true
                    visible: text.length > 0
                    text: card.entry.summary || ""
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: Theme.textColor
                    font.pixelSize: 14
                    font.weight: Font.DemiBold
                }
            }

            Text {
                visible: card.inHistory && !!card.entry.timestamp
                text: visible ? new Date(card.entry.timestamp).toLocaleTimeString(Qt.locale(), Locale.ShortFormat) : ""
                color: Theme.textColor
                font.pixelSize: 11
            }

            AbstractButton {
                id: dismissButton
                padding: 0
                implicitWidth: 28
                implicitHeight: 28
                hoverEnabled: true
                Accessible.name: card.inHistory ? "Remove from history" : "Dismiss notification"
                onClicked: card.dismissed()

                background: Rectangle {
                    radius: 8
                    color: dismissButton.down || dismissButton.hovered ? Theme.foregroundColor : "transparent"
                    border.width: dismissButton.visualFocus ? 1 : 0
                    border.color: Theme.accentColor
                }

                contentItem: MaterialIcon {
                    icon: "close"
                    size: 16
                    color: Theme.textColor
                }
            }
        }

        Text {
            visible: text.length > 0
            Layout.fillWidth: true
            text: card.entry.body || ""
            textFormat: Text.StyledText
            color: Theme.textColor
            font.pixelSize: 13
            wrapMode: Text.Wrap
            maximumLineCount: 4
            elide: Text.ElideRight
        }
    }
}
