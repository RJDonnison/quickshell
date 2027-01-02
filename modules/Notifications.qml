import QtQuick
import QtQuick.Controls
import Quickshell
import qs.config
import qs.services

PanelWindow {
    id: root

    readonly property int barGap: Theme.popupGap + 6
    readonly property real slideOriginX: stack.width > 0 ? stack.width : implicitWidth
    readonly property bool hasPopups: NotificationService.popups.length > 0 || stack.contentHeight > 0

    anchors { top: true; bottom: true; right: true }
    margins { top: 12; bottom: 8; right: Theme.barWidth }
    implicitWidth: Math.max(1, Math.min(360, (screen?.width ?? 0) - Theme.barWidth - barGap - 8)) + barGap
    // Stay mapped permanently so KWin's ScaleEffect never zooms/fades incoming toasts.
    visible: true
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    focusable: stack.replyAvailable
    // Keep both the 10px barGap gutter and empty space below the stack click-through.
    mask: Region {
        width: root.hasPopups ? Math.max(0, root.width - root.barGap) : 0
        height: root.hasPopups ? Math.min(stack.contentHeight, root.height) : 0
    }

    property var displayedPopups: []

    Timer {
        id: renderBatch
        interval: 64
        onTriggered: root.displayedPopups = NotificationService.popups
    }

    Connections {
        target: NotificationService
        function onPopupsChanged() {
            const next = NotificationService.popups
            if (root.displayedPopups.length === 0 || next.length === 0
                    || next.every(popup => root.displayedPopups.includes(popup))) {
                renderBatch.stop()
                root.displayedPopups = next
            } else if (!renderBatch.running) {
                renderBatch.start()
            }
        }
    }

    ListView {
        id: stack
        readonly property bool replyAvailable: NotificationService.popups.some(p => p.notification.hasInlineReply)
        anchors.fill: parent
        clip: true
        spacing: 10
        boundsBehavior: Flickable.StopAtBounds
        interactive: contentHeight > height
        keyNavigationEnabled: false

        ScrollBar.vertical: vbar

        model: ScriptModel {
            values: root.displayedPopups
            comparisonMode: ObjectComparison.Identity
        }

        add: Transition {
            NumberAnimation { property: "x"; from: Theme.reducedMotion ? 0 : root.slideOriginX; to: 0; duration: Theme.enterMotion; easing.type: Theme.enterCurve }
        }

        displaced: Transition {
            NumberAnimation { property: "y"; duration: Theme.enterMotion; easing.type: Theme.settleCurve }
        }

        delegate: Item {
            id: slot
            required property var modelData
            property bool leaving: false
            width: stack.width - root.barGap - (stack.interactive ? 10 : 0)
            height: card.implicitHeight
            enabled: !leaving && !!modelData.notification?.tracked

            ListView.onRemove: {
                if (Theme.reducedMotion || (slot.modelData.notification?.tracked && stack.count >= 3))
                    return
                slot.height = slot.height
                slot.ListView.delayRemove = true
                slot.leaving = true
                exitMotion.start()
            }

            SequentialAnimation {
                id: exitMotion
                NumberAnimation { target: slot; property: "x"; to: root.slideOriginX; duration: Theme.exitMotion; easing.type: Theme.exitCurve }
                ScriptAction { script: slot.ListView.delayRemove = false }
            }

            NotificationCard {
                id: card
                width: parent.width
                height: parent.height
                liveNotification: slot.modelData.notification
                entry: liveNotification?.tracked ? liveNotification : slot.modelData.snapshot
                onDismissed: liveNotification?.dismiss()
            }

            HoverHandler {
                onHoveredChanged: {
                    if (hovered && !slot.leaving)
                        NotificationService.hoveredPopup = card.liveNotification
                    else if (NotificationService.hoveredPopup === card.liveNotification)
                        NotificationService.hoveredPopup = null
                }
            }

            Component.onDestruction: {
                if (NotificationService.hoveredPopup === card.liveNotification)
                    NotificationService.hoveredPopup = null
            }
        }
    }

    ScrollBar {
        id: vbar
        anchors { top: parent.top; bottom: parent.bottom; right: parent.right; rightMargin: root.barGap }
        policy: stack.interactive ? ScrollBar.AsNeeded : ScrollBar.AlwaysOff
    }
}
