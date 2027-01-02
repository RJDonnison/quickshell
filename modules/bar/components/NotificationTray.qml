import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Notifications
import Quickshell.Widgets
import qs.config
import qs.modules
import qs.services
import qs.utils

AbstractButton {
    id: root

    readonly property int unread: NotificationService.unreadCount
    readonly property bool quiet: NotificationService.doNotDisturb
    readonly property var screen: root.QsWindow.window?.screen
    property var expandedGroups: ({})

    readonly property var groupedHistory: {
        if (!popupMenu.menuVisible)
            return []
        const byKey = {}
        const groups = []
        for (const entry of NotificationService.historyEntries) {
            const gKey = root.appGroupKey(entry)
            let group = byKey[gKey]
            if (!group) {
                group = {
                    groupKey: gKey,
                    appName: entry.appName || "Notification",
                    latest: entry,
                    latestCritical: null,
                    criticalEntries: [],
                    normalEntries: [],
                    entries: [],
                    hasCritical: false,
                    criticalCount: 0,
                    timestamp: entry.timestamp
                }
                byKey[gKey] = group
                groups.push(group)
            }
            if (entry.urgency === NotificationUrgency.Critical) {
                group.hasCritical = true
                group.criticalCount++
                if (!group.latestCritical)
                    group.latestCritical = entry
                group.criticalEntries.push(entry)
            } else {
                group.normalEntries.push(entry)
            }
        }
        for (const group of groups) {
            group.entries = group.criticalEntries.concat(group.normalEntries)
            group.preview = group.latestCritical || group.latest
        }
        return groups
    }

    function appGroupKey(entry) {
        const de = String(entry?.desktopEntry || "").trim().toLowerCase().replace(/\.desktop$/, "")
        const name = String(entry?.appName || "").trim().toLowerCase()
        return de || name || ("id:" + (entry?.key ?? ""))
    }

    function isGroupExpanded(key) {
        return !!root.expandedGroups[key]
    }

    function toggleGroup(key) {
        const next = Object.assign({}, root.expandedGroups)
        if (next[key])
            delete next[key]
        else
            next[key] = true
        root.expandedGroups = next
    }

    function dismissGroup(group) {
        if (root.expandedGroups[group.groupKey]) {
            const next = Object.assign({}, root.expandedGroups)
            delete next[group.groupKey]
            root.expandedGroups = next
        }
        NotificationService.dismissEntries(group.entries)
    }

    function plainPreview(text) {
        return String(text || "").replace(/<[^>]*>/g, " ").replace(/\s+/g, " ").trim()
    }

    width: Theme.barSlot
    height: Theme.barSlot
    padding: 0
    hoverEnabled: true
    Accessible.name: "Notifications" + (unread ? ", " + unread + " unread" : "")
        + (quiet ? ", Do Not Disturb on" : "")
    onClicked: popupMenu.menuVisible = !popupMenu.menuVisible

    background: Rectangle {
        radius: Theme.cardRadius
        color: root.down ? Theme.surfacePressed
            : popupMenu.menuVisible ? Theme.surfaceActive
            : root.hovered ? Theme.surfaceHover
            : "transparent"
        border.width: root.visualFocus ? 1 : 0
        border.color: Theme.focusOutline
        Behavior on color { ColorAnimation { duration: Theme.microMotion } }
    }

    contentItem: Item {
        scale: Theme.reducedMotion ? 1 : (root.down ? 0.90 : root.hovered ? 1.06 : 1.0)
        Behavior on scale { NumberAnimation { duration: Theme.microMotion; easing.type: Theme.enterCurve } }

        MaterialIcon {
            anchors.centerIn: parent
            icon: root.quiet ? "notifications_off" : "notifications"
            size: Theme.barIconSize
            color: root.unread > 0 || popupMenu.menuVisible ? Theme.accentColor
                : root.quiet ? Theme.textMuted : Theme.textColor
            Behavior on color { ColorAnimation { duration: Theme.microMotion } }
        }

        Rectangle {
            width: 15
            height: 15
            radius: 8
            color: Theme.accentColor
            anchors.top: parent.top
            anchors.right: parent.right
            opacity: root.unread > 0 ? 1 : 0
            scale: root.unread > 0 || Theme.reducedMotion ? 1 : 0.65
            visible: opacity > 0

            Behavior on opacity { NumberAnimation { duration: Theme.fastMotion } }
            Behavior on scale { NumberAnimation { duration: Theme.enterMotion; easing.type: Theme.enterCurve } }

            Text {
                anchors.centerIn: parent
                text: root.unread > 9 ? "9+" : root.unread || ""
                color: Theme.textOnAccent
                font.pixelSize: 9
                font.weight: Theme.weightTitle
            }
        }
    }

    PopupMenu {
        id: popupMenu
        anchorItem: root
        grabFocus: true
        enterDuration: Theme.panelMotion
        exitDuration: Theme.popupMotion
        onMenuVisibleChanged: NotificationService.drawerOpen = menuVisible
        Component.onDestruction: if (menuVisible) NotificationService.drawerOpen = false

        Column {
            id: drawer
            width: Math.max(1, Math.min(360, (root.screen?.width ?? 430) - Theme.barWidth - Theme.popupGap - 2 * popupMenu.padding - 8))
            spacing: 10

            RowLayout {
                width: parent.width
                height: 34
                spacing: 6

                Text {
                    Layout.fillWidth: true
                    Layout.leftMargin: 2
                    text: "Notifications"
                    color: Theme.textColor
                    font.pixelSize: Theme.textTitle
                    font.weight: Theme.weightTitle
                    elide: Text.ElideRight
                }

                NotificationButton {
                    Layout.alignment: Qt.AlignVCenter
                    visible: historyView.count > 0
                    text: "Clear all"
                    onClicked: {
                        root.expandedGroups = ({})
                        historyView.cancelFlick()
                        historyView.positionViewAtBeginning()
                        NotificationService.clearHistory()
                    }
                }
            }

            Switch {
                id: quietSwitch
                width: parent.width
                implicitHeight: 36
                padding: 8
                rightPadding: 10
                text: "Do Not Disturb"
                checked: root.quiet
                hoverEnabled: true
                onToggled: NotificationService.setDoNotDisturb(checked)

                background: Rectangle {
                    radius: Theme.controlRadius
                    color: quietSwitch.down ? Theme.surfacePressed
                        : quietSwitch.hovered ? Theme.surfaceHover
                        : Theme.surfaceElevated
                    border.width: quietSwitch.visualFocus ? 1 : 0
                    border.color: Theme.focusOutline
                    Behavior on color { ColorAnimation { duration: Theme.fastMotion } }
                }

                contentItem: Text {
                    leftPadding: 4
                    rightPadding: quietSwitch.indicator.width + 8
                    text: quietSwitch.text
                    color: Theme.textColor
                    font.pixelSize: Theme.textBody
                    font.weight: Theme.weightMedium
                    verticalAlignment: Text.AlignVCenter
                    elide: Text.ElideRight
                }

                indicator: Rectangle {
                    x: quietSwitch.width - width - quietSwitch.rightPadding
                    y: (quietSwitch.height - height) / 2
                    width: 34
                    height: 18
                    radius: 9
                    color: quietSwitch.checked ? Theme.accentColor : Theme.surfaceInteractive
                    Behavior on color { ColorAnimation { duration: Theme.fastMotion } }

                    Rectangle {
                        x: quietSwitch.checked ? parent.width - width - 3 : 3
                        anchors.verticalCenter: parent.verticalCenter
                        width: 12
                        height: 12
                        radius: 6
                        color: quietSwitch.checked ? Theme.textOnAccent : Theme.textColor
                        Behavior on x { NumberAnimation { duration: Theme.fastMotion; easing.type: Theme.enterCurve } }
                    }
                }
            }

            Item {
                width: parent.width
                height: Math.max(72, Math.min(440, (root.screen?.height ?? 580) - 140))
                clip: true

                Column {
                    anchors.centerIn: parent
                    width: parent.width
                    spacing: 6
                    opacity: historyView.count === 0 ? 1 : 0
                    visible: opacity > 0
                    Behavior on opacity { NumberAnimation { duration: Theme.fastMotion } }

                    MaterialIcon {
                        anchors.horizontalCenter: parent.horizontalCenter
                        icon: "notifications_none"
                        size: 22
                        color: Theme.textSubtle
                    }

                    Text {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        text: "Nothing needs attention"
                        color: Theme.textMuted
                        font.pixelSize: Theme.textMeta
                        elide: Text.ElideRight
                    }
                }

                ListView {
                    id: historyView
                    anchors.fill: parent
                    spacing: 8
                    clip: true
                    cacheBuffer: 140
                    boundsBehavior: Flickable.StopAtBounds
                    ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

                    model: ScriptModel {
                        values: root.groupedHistory
                        objectProp: "groupKey"
                    }

                    add: Transition {
                        NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.enterMotion; easing.type: Theme.settleCurve }
                        NumberAnimation { property: "x"; from: Theme.reducedMotion ? 0 : 12; to: 0; duration: Theme.enterMotion; easing.type: Theme.settleCurve }
                    }
                    remove: Transition {
                        NumberAnimation { property: "opacity"; to: 0; duration: Theme.fastMotion; easing.type: Theme.exitCurve }
                        NumberAnimation { property: "x"; to: Theme.reducedMotion ? 0 : 12; duration: Theme.fastMotion; easing.type: Theme.exitCurve }
                    }
                    displaced: Transition {
                        NumberAnimation { property: "y"; duration: Theme.enterMotion; easing.type: Theme.settleCurve }
                    }

                    delegate: Column {
                        id: row
                        required property int index
                        required property var modelData
                        readonly property var group: modelData
                        readonly property bool isGroup: (group?.entries?.length ?? 0) > 1
                        readonly property bool groupExpanded: isGroup && root.isGroupExpanded(group.groupKey)
                        readonly property string day: new Date(group.timestamp).toDateString()
                        width: Math.max(1, historyView.width - 10)
                        height: implicitHeight
                        spacing: 5

                        Text {
                            width: parent.width
                            leftPadding: 4
                            topPadding: row.index === 0 ? 2 : 6
                            visible: row.index === 0 || row.day !== new Date(root.groupedHistory[row.index - 1]?.timestamp).toDateString()
                            text: row.day === Time.date.toDateString() ? "Today"
                                : new Date(row.group.timestamp).toLocaleDateString(Qt.locale(), Locale.ShortFormat)
                            color: Theme.textMuted
                            font.pixelSize: Theme.textCaption
                            font.weight: Theme.weightTitle
                        }

                        Loader {
                            active: !row.isGroup
                            visible: active
                            width: row.width
                            height: active && item ? item.implicitHeight : 0
                            sourceComponent: Component {
                                NotificationCard {
                                    width: row.width
                                    height: implicitHeight
                                    entry: row.group.latest
                                    liveNotification: entry.live
                                    inHistory: true
                                    onDismissed: NotificationService.dismissEntry(entry)
                                }
                            }
                        }

                        Column {
                            visible: row.isGroup
                            width: row.width
                            height: visible ? implicitHeight : 0
                            spacing: 0

                            Rectangle {
                                id: groupCard
                                width: parent.width
                                implicitHeight: groupContent.implicitHeight + 28
                                height: implicitHeight
                                radius: Theme.popupRadius
                                color: row.group.hasCritical
                                    ? Qt.tint(Theme.backgroundColor, Qt.alpha(Theme.redColor, 0.08))
                                    : Qt.tint(Theme.backgroundColor, Qt.alpha(Theme.foregroundColor, 0.20))
                                border.width: row.group.hasCritical ? 1 : 0
                                border.color: Theme.redColor

                                ColumnLayout {
                                    id: groupContent
                                    anchors {
                                        top: parent.top
                                        left: parent.left
                                        right: parent.right
                                        margins: 14
                                    }
                                    spacing: 0

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 11

                                        RowLayout {
                                            id: headerBody
                                            Layout.fillWidth: true
                                            spacing: 11

                                            TapHandler {
                                                onTapped: root.toggleGroup(row.group.groupKey)
                                            }

                                            HoverHandler {
                                                cursorShape: Qt.PointingHandCursor
                                            }

                                                Rectangle {
                                                    Layout.alignment: Qt.AlignTop
                                                    Layout.preferredWidth: 36
                                                    Layout.preferredHeight: 36
                                                    radius: 10
                                                    readonly property string resolvedIcon: Icons.resolveNotificationIcon(row.group.preview)
                                                    readonly property bool hasIcon: resolvedIcon.length > 0
                                                    readonly property string initial: Icons.appInitial(row.group.appName)
                                                    color: row.group.hasCritical
                                                        ? Qt.tint(Theme.backgroundColor, Qt.alpha(Theme.redColor, 0.22))
                                                        : Qt.tint(Theme.backgroundColor, Qt.alpha(Theme.accentColor, hasIcon ? 0.12 : 0.18))

                                                    MaterialIcon {
                                                        visible: !parent.hasIcon && (row.group.hasCritical || parent.initial.length === 0)
                                                        anchors.centerIn: parent
                                                        icon: row.group.hasCritical ? "priority_high" : "notifications"
                                                        size: 20
                                                        color: row.group.hasCritical ? Theme.redColor : Theme.accentColor
                                                    }

                                                    Text {
                                                        id: groupMonogram
                                                        visible: !row.group.hasCritical && !parent.hasIcon && parent.initial.length > 0
                                                        anchors.centerIn: parent
                                                        text: parent.initial
                                                        color: Theme.accentColor
                                                        font.pixelSize: 15
                                                        font.weight: Font.Bold
                                                    }

                                                    IconImage {
                                                        id: groupIcon
                                                        anchors.centerIn: parent
                                                        implicitSize: 24
                                                        visible: parent.hasIcon
                                                        source: parent.resolvedIcon
                                                    }
                                                }

                                                ColumnLayout {
                                                    Layout.fillWidth: true
                                                    spacing: 4

                                                    Item {
                                                        Layout.fillWidth: true
                                                        implicitHeight: Math.max(groupAppLabel.implicitHeight, countBadge.implicitHeight)

                                                        Text {
                                                            id: groupAppLabel
                                                            anchors.left: parent.left
                                                            anchors.verticalCenter: parent.verticalCenter
                                                            width: Math.min(implicitWidth, Math.max(40, parent.width - countBadge.implicitWidth - groupTime.implicitWidth - 12))
                                                            text: (row.group.hasCritical ? "Urgent · " : "") + row.group.appName
                                                            textFormat: Text.PlainText
                                                            elide: Text.ElideRight
                                                            color: row.group.hasCritical ? Theme.redColor : Qt.alpha(Theme.textColor, 0.78)
                                                            font.pixelSize: 12
                                                            font.weight: Font.DemiBold
                                                        }

                                                        Rectangle {
                                                            id: countBadge
                                                            anchors.left: groupAppLabel.right
                                                            anchors.leftMargin: 6
                                                            anchors.verticalCenter: parent.verticalCenter
                                                            implicitWidth: Math.max(20, countText.implicitWidth + 10)
                                                            implicitHeight: 18
                                                            radius: 9
                                                            color: Qt.alpha(row.group.hasCritical ? Theme.redColor : Theme.accentColor, 0.20)

                                                            Text {
                                                                id: countText
                                                                anchors.centerIn: parent
                                                                text: String(row.group.entries.length)
                                                                color: row.group.hasCritical ? Theme.redColor : Theme.accentColor
                                                                font.pixelSize: 11
                                                                font.weight: Font.Bold
                                                            }
                                                        }

                                                        Text {
                                                            id: groupTime
                                                            anchors.left: countBadge.right
                                                            anchors.leftMargin: 6
                                                            anchors.verticalCenter: parent.verticalCenter
                                                            text: new Date(row.group.timestamp).toLocaleTimeString(Qt.locale(), Locale.ShortFormat)
                                                            color: Qt.alpha(Theme.textColor, 0.68)
                                                            font.pixelSize: 11
                                                        }
                                                    }

                                                    Text {
                                                        Layout.fillWidth: true
                                                        visible: !row.groupExpanded && text.length > 0
                                                        text: row.group.preview?.summary || ""
                                                        textFormat: Text.PlainText
                                                        elide: Text.ElideRight
                                                        maximumLineCount: 1
                                                        color: Qt.lighter(Theme.textColor, 1.32)
                                                        font.pixelSize: 14
                                                        font.weight: Font.DemiBold
                                                    }

                                                    Text {
                                                        Layout.fillWidth: true
                                                        visible: !row.groupExpanded && text.length > 0
                                                        text: root.plainPreview(row.group.preview?.body)
                                                        textFormat: Text.PlainText
                                                        wrapMode: Text.Wrap
                                                        maximumLineCount: 2
                                                        elide: Text.ElideRight
                                                        color: Qt.alpha(Qt.lighter(Theme.textColor, 1.12), 0.90)
                                                        font.pixelSize: 13
                                                        lineHeight: 1.28
                                                    }

                                                    Text {
                                                        Layout.fillWidth: true
                                                        text: row.groupExpanded
                                                            ? (row.group.hasCritical
                                                                ? row.group.criticalCount + " urgent · " + row.group.entries.length + " notifications"
                                                                : row.group.entries.length + " notifications")
                                                            : (row.group.hasCritical && row.group.criticalCount > 1
                                                                ? row.group.criticalCount + " urgent · +" + (row.group.entries.length - 1) + " more"
                                                                : "+" + (row.group.entries.length - 1) + " more · Expand")
                                                        color: row.group.hasCritical && !row.groupExpanded
                                                            ? Theme.redColor
                                                            : (row.groupExpanded ? Qt.alpha(Theme.textColor, 0.72) : Theme.accentColor)
                                                        font.pixelSize: 12
                                                        font.weight: Font.Medium
                                                        elide: Text.ElideRight
                                                    }
                                                }
                                            }

                                        Row {
                                            Layout.alignment: Qt.AlignTop
                                            spacing: 4

                                            NotificationButton {
                                                iconName: row.groupExpanded ? "expand_less" : "expand_more"
                                                subtle: true
                                                Accessible.name: (row.groupExpanded ? "Collapse " : "Expand ") + row.group.appName + " notifications"
                                                onClicked: root.toggleGroup(row.group.groupKey)
                                            }

                                            NotificationButton {
                                                iconName: "close"
                                                subtle: true
                                                destructive: true
                                                Accessible.name: "Dismiss all notifications from " + row.group.appName
                                                onClicked: root.dismissGroup(row.group)
                                            }
                                        }
                                    }

                                    Item {
                                        Layout.fillWidth: true
                                        clip: true
                                        implicitHeight: row.groupExpanded ? childStack.implicitHeight : 0

                                        Behavior on implicitHeight {
                                            enabled: !Theme.reducedMotion
                                            NumberAnimation {
                                                id: groupExpandAnim
                                                duration: Theme.enterMotion
                                                easing.type: Theme.enterCurve
                                            }
                                        }

                                        Column {
                                            id: childStack
                                            width: parent.width
                                            topPadding: 10
                                            spacing: 8

                                            Repeater {
                                                model: row.groupExpanded || groupExpandAnim.running ? row.group.entries : []

                                                delegate: NotificationCard {
                                                    required property var modelData
                                                    width: childStack.width
                                                    entry: modelData
                                                    liveNotification: modelData.live
                                                    inHistory: true
                                                    grouped: true
                                                    onDismissed: NotificationService.dismissEntry(modelData)
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            Rectangle {
                                visible: !row.groupExpanded
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: Math.max(0, parent.width - 28)
                                height: 4
                                bottomLeftRadius: 6
                                bottomRightRadius: 6
                                color: row.group.hasCritical
                                    ? Qt.alpha(Theme.redColor, 0.35)
                                    : Qt.alpha(Theme.foregroundColor, 0.34)
                            }
                        }
                    }
                }
            }
        }
    }
}
