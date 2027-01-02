import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Notifications
import Quickshell.Widgets
import qs.config
import qs.services
import qs.utils

Rectangle {
    id: card
    required property var entry
    property var liveNotification: null
    property bool inHistory: false
    property bool grouped: false
    property bool expanded: false
    property bool ready: false
    property bool keepFullBody: false
    property real collapsedBodyHeight: 0
    readonly property bool critical: entry?.urgency === NotificationUrgency.Critical
    readonly property bool held: reply.activeFocus || expansionButton.activeFocus || actionFocus.activeFocus
    readonly property string resolvedIcon: Icons.resolveNotificationIcon(entry)
    readonly property string fallbackInitial: Icons.appInitial(entry?.appName)
    readonly property bool showSender: !grouped || critical
    readonly property bool showTime: inHistory && !!entry?.timestamp
    readonly property bool hasAvatarImage: avatarImage.status === Image.Ready
    readonly property bool hasAvatarIcon: !grouped && resolvedIcon.length > 0 && !hasAvatarImage
    readonly property int progress: {
        const value = liveNotification?.hints?.value
        return typeof value === "number" && value >= 0 && value <= 100 ? value : -1
    }
    readonly property color baseSurface: grouped
        ? Theme.surfaceBase
        : (inHistory ? Theme.surfaceInteractive : Theme.surfaceElevated)
    signal dismissed()

    implicitHeight: content.implicitHeight + (grouped ? 22 : 28)
    radius: grouped ? Theme.controlRadius : (inHistory ? Theme.cardRadius : Theme.popupRadius)
    color: critical ? Qt.tint(baseSurface, Qt.alpha(Theme.redColor, 0.08)) : baseSurface
    border.width: !inHistory || critical ? 1 : 0
    border.color: critical ? Theme.urgentOutline : Theme.surfaceOutline

    Component.onCompleted: Qt.callLater(() => card.ready = true)

    onExpandedChanged: {
        bodyView.contentY = 0
        if (expanded) {
            keepFullBody = true
        } else if (Theme.reducedMotion || !ready) {
            keepFullBody = false
        }
    }

    onHeldChanged: {
        if (held && liveNotification)
            NotificationService.focusedEntry = liveNotification
        else if (NotificationService.focusedEntry === liveNotification)
            NotificationService.focusedEntry = null
    }

    Component.onDestruction: {
        if (NotificationService.focusedEntry === liveNotification)
            NotificationService.focusedEntry = null
        if (NotificationService.replyingTo === liveNotification)
            NotificationService.replyingTo = null
    }

    ColumnLayout {
        id: content
        anchors {
            top: parent.top
            left: parent.left
            right: parent.right
            margins: card.grouped ? 11 : 14
        }
        spacing: card.grouped ? 8 : 10

        RowLayout {
            Layout.fillWidth: true
            spacing: 11

            Rectangle {
                visible: !card.grouped || card.hasAvatarImage || card.critical
                Layout.alignment: Qt.AlignTop
                Layout.preferredWidth: card.grouped ? 28 : 36
                Layout.preferredHeight: card.grouped ? 28 : 36
                radius: card.grouped ? Theme.controlRadius : Theme.cardRadius
                color: card.critical ? Theme.surfaceUrgent : Theme.surfaceActive

                MaterialIcon {
                    visible: !card.hasAvatarIcon && !card.hasAvatarImage && (card.critical || card.fallbackInitial.length === 0)
                    anchors.centerIn: parent
                    icon: card.critical ? "priority_high" : "notifications"
                    size: card.grouped ? 17 : 20
                    color: card.critical ? Theme.redColor : Theme.accentColor
                }

                Text {
                    id: monogram
                    visible: !card.critical && !card.hasAvatarIcon && !card.hasAvatarImage && card.fallbackInitial.length > 0
                    anchors.centerIn: parent
                    text: card.fallbackInitial
                    color: Theme.accentColor
                    font.pixelSize: card.grouped ? 13 : 15
                    font.weight: Font.Bold
                }

                IconImage {
                    id: avatarIcon
                    anchors.centerIn: parent
                    implicitSize: card.grouped ? 18 : 24
                    visible: card.hasAvatarIcon
                    source: card.resolvedIcon
                }

                Image {
                    id: avatarImage
                    anchors.fill: parent
                    anchors.margins: 3
                    source: card.liveNotification?.tracked ? card.liveNotification.image : ""
                    sourceSize.width: 56
                    sourceSize.height: 56
                    fillMode: Image.PreserveAspectFit
                    visible: card.hasAvatarImage
                    cache: false
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 4

                Item {
                    Layout.fillWidth: true
                    implicitHeight: Math.max(senderLabel.implicitHeight, timeLabel.implicitHeight)
                    visible: card.showSender || card.showTime

                    Text {
                        id: senderLabel
                        visible: card.showSender
                        width: Math.min(implicitWidth, Math.max(0, parent.width - (card.showTime ? timeLabel.implicitWidth + 6 : 0)))
                        text: card.grouped
                            ? "Urgent"
                            : ((card.critical ? "Urgent · " : "") + (card.entry?.appName || "Notification"))
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        color: card.critical ? Theme.redColor : Theme.textMuted
                        font.pixelSize: Theme.textCaption
                        font.weight: card.critical ? Theme.weightTitle : Theme.weightMedium
                    }

                    Text {
                        id: timeLabel
                        anchors.left: card.showSender ? senderLabel.right : parent.left
                        anchors.leftMargin: card.showSender ? 6 : 0
                        anchors.verticalCenter: parent.verticalCenter
                        visible: card.showTime
                        text: card.showTime
                            ? (card.showSender ? "·  " : "") + new Date(card.entry.timestamp).toLocaleTimeString(Qt.locale(), Locale.ShortFormat)
                            : ""
                        color: Theme.textMuted
                        font.pixelSize: Theme.textCaption
                    }
                }

                Text {
                    id: summary
                    Layout.fillWidth: true
                    visible: text.length > 0
                    text: card.entry?.summary || ""
                    textFormat: Text.PlainText
                    wrapMode: Text.Wrap
                    maximumLineCount: card.expanded ? 6 : 2
                    elide: Text.ElideRight
                    color: Theme.textColor
                    font.pixelSize: card.grouped ? Theme.textBody : Theme.textBody + 1
                    font.weight: Theme.weightTitle
                    lineHeight: 1.18
                }
            }

            NotificationButton {
                Layout.alignment: Qt.AlignTop
                iconName: "close"
                subtle: true
                destructive: true
                Accessible.name: card.inHistory ? "Remove from history" : "Dismiss notification"
                onClicked: card.dismissed()
            }
        }

        Flickable {
            id: bodyView
            visible: bodyText.text.length > 0
            Layout.fillWidth: true
            readonly property int maxBodyHeight: 180
            implicitHeight: card.expanded
                ? Math.min(bodyText.implicitHeight, maxBodyHeight)
                : (card.keepFullBody && card.collapsedBodyHeight > 0
                    ? Math.min(bodyText.implicitHeight, card.collapsedBodyHeight)
                    : bodyText.implicitHeight)
            contentWidth: width
            contentHeight: bodyText.implicitHeight
            interactive: card.expanded && contentHeight > maxBodyHeight
            boundsBehavior: Flickable.StopAtBounds
            clip: true

            Behavior on implicitHeight {
                enabled: card.ready && !Theme.reducedMotion
                NumberAnimation {
                    id: bodyHeightAnim
                    duration: card.expanded ? Theme.panelMotion : Theme.popupMotion
                    easing.type: card.expanded ? Theme.settleCurve : Theme.enterCurve
                    onRunningChanged: if (!running && !card.expanded) card.keepFullBody = false
                }
            }

            ScrollBar.vertical: ScrollBar { policy: bodyView.interactive ? ScrollBar.AlwaysOn : ScrollBar.AlwaysOff }

            Text {
                id: bodyText
                width: bodyView.width - (bodyView.interactive ? 10 : 0)
                text: String(card.entry?.body || "")
                    .replace(/&(?!(?:amp|lt|gt|quot|apos|#[0-9]+|#x[0-9a-f]+);)/gi, "&amp;")
                    .replace(/</g, "&lt;").replace(/>/g, "&gt;")
                    .replace(/&lt;(\/?(?:b|i|u)|br\s*\/?)&gt;/gi, "<$1>")
                textFormat: Text.StyledText
                color: Theme.textMuted
                font.pixelSize: Theme.textBody
                lineHeight: 1.32
                wrapMode: Text.Wrap
                maximumLineCount: card.keepFullBody ? 2147483647 : 3
                elide: Text.ElideRight
                onImplicitHeightChanged: if (!card.keepFullBody && implicitHeight > 0) card.collapsedBodyHeight = implicitHeight
            }
        }

        AbstractButton {
            id: expansionButton
            visible: card.expanded || card.keepFullBody || summary.truncated || bodyText.truncated
            Layout.alignment: Qt.AlignLeft
            implicitWidth: expandRow.implicitWidth + 14
            implicitHeight: 26
            padding: 0
            hoverEnabled: true
            Accessible.name: card.expanded ? "Show less" : "Show full notification"
            onClicked: card.expanded = !card.expanded

            background: Rectangle {
                radius: 7
                color: expansionButton.down
                    ? Qt.alpha(Theme.accentColor, 0.26)
                    : expansionButton.hovered
                        ? Qt.alpha(Theme.accentColor, 0.16)
                        : Qt.alpha(Theme.accentColor, 0.08)
                border.width: expansionButton.visualFocus ? 1 : 0
                border.color: Theme.accentColor
                Behavior on color { ColorAnimation { duration: Theme.fastMotion } }
            }

            contentItem: Item {
                Row {
                    id: expandRow
                    anchors.centerIn: parent
                    spacing: 4

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: card.expanded ? "Show less" : "Show more"
                        color: Theme.accentColor
                        font.pixelSize: 12
                        font.weight: Font.Medium
                    }

                    MaterialIcon {
                        anchors.verticalCenter: parent.verticalCenter
                        icon: card.expanded ? "expand_less" : "expand_more"
                        size: 16
                        color: Theme.accentColor
                    }
                }
            }
        }

        Rectangle {
            visible: card.progress >= 0
            Layout.fillWidth: true
            implicitHeight: 3
            radius: 2
            color: Theme.surfaceBase
            Accessible.role: Accessible.ProgressBar
            Accessible.name: Math.max(0, card.progress) + "%"

            Rectangle {
                width: parent.width * Math.max(0, card.progress) / 100
                height: parent.height
                radius: parent.radius
                color: Theme.accentColor
                Behavior on width {
                    NumberAnimation { duration: Theme.fastMotion; easing.type: Theme.enterCurve }
                }
            }
        }

        FocusScope {
            id: actionFocus
            visible: actionRepeater.count > 0
            Layout.fillWidth: true
            implicitHeight: actions.implicitHeight

            Flow {
                id: actions
                width: parent.width
                visible: actionRepeater.count > 0
                spacing: 6

                Repeater {
                    id: actionRepeater
                    model: card.liveNotification?.tracked ? card.liveNotification.actions : []

                    delegate: NotificationButton {
                        required property var modelData
                        width: Math.min(implicitWidth, actions.width)
                        text: modelData.text || (modelData.identifier === "default" ? "Open" : modelData.identifier)
                        onClicked: modelData.invoke()
                    }
                }
            }
        }

        TextField {
            id: reply
            visible: !!card.liveNotification?.tracked && card.liveNotification.hasInlineReply
            Layout.fillWidth: true
            implicitHeight: 34
            leftPadding: 10
            rightPadding: 10
            color: Theme.textColor
            placeholderTextColor: Theme.textMuted
            selectionColor: Theme.accentColor
            selectedTextColor: Theme.textOnAccent
            font.pixelSize: Theme.textBody
            placeholderText: card.liveNotification?.inlineReplyPlaceholder || "Reply"
            Accessible.name: placeholderText
            text: NotificationService.replyDrafts[card.liveNotification?.id] || ""
            onTextEdited: if (card.liveNotification?.tracked)
                NotificationService.replyDrafts[card.liveNotification.id] = text
            onActiveFocusChanged: {
                if (activeFocus && card.liveNotification)
                    NotificationService.replyingTo = card.liveNotification
                else if (NotificationService.replyingTo === card.liveNotification)
                    NotificationService.replyingTo = null
            }
            onAccepted: {
                if (text.trim() && card.liveNotification?.tracked) {
                    delete NotificationService.replyDrafts[card.liveNotification.id]
                    card.liveNotification.sendInlineReply(text)
                    clear()
                }
            }

            background: Rectangle {
                radius: Theme.controlRadius
                color: Theme.surfaceBase
                border.width: 1
                border.color: reply.activeFocus ? Theme.focusOutline : Theme.surfaceOutline
                Behavior on border.color { ColorAnimation { duration: Theme.microMotion } }
            }
        }
    }
}
