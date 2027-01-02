pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import "NotificationMatch.mjs" as NotificationMatch

Singleton {
    id: root

    property var activeNotifications: []
    property var popups: []
    property var historyEntries: []
    property int nextHistoryKey: 0
    property var hoveredPopup: null
    property var focusedEntry: null
    property var replyingTo: null
    property var replyDrafts: ({})
    property bool drawerOpen: false
    property bool doNotDisturb: quietFile.text() === "true"
    readonly property int unreadCount: historyEntries.filter(e => !e.read).length
    readonly property var passiveCategories: [
        "device.added",
        "device.removed",
        "presence.online",
        "presence.offline",
        "transfer.progress"
    ]

    Instantiator {
        model: ScriptModel {
            values: root.activeNotifications
            comparisonMode: ObjectComparison.Identity
        }

        delegate: QtObject {
            id: tracker
            required property Notification modelData
            readonly property int lifetime: modelData.expireTimeout < 0 ? 5000
                : Math.min(modelData.expireTimeout, 2147483647)
            readonly property bool timed: lifetime > 0 && modelData.urgency !== NotificationUrgency.Critical
            readonly property bool held: root.hoveredPopup === modelData || root.focusedEntry === modelData
            readonly property var snapshot: ({
                appName: modelData.appName,
                desktopEntry: modelData.desktopEntry
                    || (typeof modelData.hints?.["desktop-entry"] === "string" ? modelData.hints["desktop-entry"] : "")
                    || (typeof modelData.hints?.["x-kde-appname"] === "string" ? modelData.hints["x-kde-appname"] : ""),
                appIcon: modelData.appIcon,
                summary: modelData.summary,
                body: modelData.body,
                urgency: modelData.urgency,
                attention: root.needsAttention(modelData)
            })
            readonly property var actions: modelData.actions
            property double timestamp: Date.now()
            property double deadline: 0
            property int remaining: 0
            property bool ready: false
            property bool archived: false
            property bool wasCritical: false
            property var popup: null

            property Timer expiry: Timer {
                onTriggered: {
                    if (tracker.archived) {
                        // Keep persistent notifications tracked so apps can still call CloseNotification later.
                        tracker.popup = null
                        if (root.popups.some(entry => entry.notification === tracker.modelData))
                            root.replacePopups(root.popups.filter(entry => entry.notification !== tracker.modelData))
                    } else {
                        tracker.modelData.expire()
                    }
                }
            }

            onHeldChanged: {
                if (expiry.running) {
                    remaining = Math.max(1, deadline - Date.now())
                    expiry.stop()
                }
                startExpiry()
            }

            onSnapshotChanged: if (ready) refresh.restart()
            onLifetimeChanged: if (ready) refresh.restart()
            onActionsChanged: if (ready) refresh.restart()

            property Timer refresh: Timer {
                interval: 0
                onTriggered: tracker.update()
            }

            Component.onCompleted: {
                ready = true
                update(true)
            }

            function update(initial = false) {
                if (!modelData.tracked)
                    return

                const critical = modelData.urgency === NotificationUrgency.Critical
                const escalated = !initial && critical && !wasCritical
                const shown = root.popups.some(entry => entry.notification === modelData)
                wasCritical = critical
                if (!critical && root.doNotDisturb && shown)
                    root.replacePopups(root.popups.filter(entry => entry.notification !== modelData))
                if (popup)
                    popup.snapshot = snapshot

                const index = root.historyEntries.findIndex(entry => entry.live === modelData)
                if (index !== -1 || (!archived && snapshot.attention)) {
                    const old = root.historyEntries[index]
                    const updated = Object.assign({}, snapshot, {
                        id: modelData.id, live: modelData, timestamp: timestamp,
                        key: old ? old.key : root.nextHistoryKey++,
                        read: old && !escalated ? old.read : root.drawerOpen
                    })
                    const entries = root.historyEntries.slice()
                    if (old)
                        entries[index] = updated
                    else
                        entries.unshift(updated)
                    archived = true
                    let evicted = null
                    if (entries.length > 100) {
                        let last = entries.length - 1
                        while (root.interactionHeld(entries[last].live))
                            last--
                        evicted = entries.splice(last, 1)[0]
                    }
                    root.historyEntries = entries
                    root.scheduleSave()
                    if (evicted?.live?.tracked)
                        evicted.live.dismiss()
                }

                if ((initial || escalated) && !shown && !root.drawerOpen
                        && (critical || (!root.doNotDisturb && !root.replyingTo))) {
                    popup = { notification: modelData, snapshot: snapshot }
                    root.offerPopup(popup)
                }
                expiry.stop()
                remaining = lifetime
                startExpiry()
                if (!timed && !archived && !root.popups.some(entry => entry.notification === modelData)) {
                    expiry.interval = 1
                    expiry.start()
                }
            }

            function startExpiry() {
                if (ready && timed && !held && modelData.tracked
                        && (!archived || root.popups.some(entry => entry.notification === modelData))) {
                    expiry.interval = Math.max(1, remaining)
                    deadline = Date.now() + expiry.interval
                    expiry.start()
                }
            }
        }
    }

    NotificationServer {
        id: server
        actionsSupported: true
        bodySupported: true
        bodyMarkupSupported: true
        imageSupported: true
        inlineReplySupported: true
        persistenceSupported: true
        keepOnReload: false

        onNotification: notif => {
            if (root.activeNotifications.length >= 100) {
                const oldest = root.activeNotifications.find(n => !root.interactionHeld(n)
                    && n.urgency !== NotificationUrgency.Critical)
                    ?? root.activeNotifications.find(n => !root.interactionHeld(n))
                oldest?.expire()
            }
            notif.tracked = true
            notif.closed.connect(reason => {
                if (root.popups.some(p => p.notification === notif))
                    root.popups = root.popups.filter(p => p.notification !== notif)
                root.activeNotifications = root.activeNotifications.filter(n => n !== notif)
                if (reason === NotificationCloseReason.CloseRequested
                        || reason === NotificationCloseReason.Dismissed) {
                    const remaining = root.historyEntries.filter(entry => entry.live !== notif)
                    if (remaining.length !== root.historyEntries.length) {
                        root.historyEntries = remaining
                        root.scheduleSave()
                    }
                }
                if (root.hoveredPopup === notif)
                    root.hoveredPopup = null
                if (root.focusedEntry === notif)
                    root.focusedEntry = null
                if (root.replyingTo === notif)
                    root.replyingTo = null
                delete root.replyDrafts[notif.id]
            })
            root.activeNotifications = [...root.activeNotifications, notif]
        }
    }

    FileView {
        id: historyFile
        path: Quickshell.env("HOME") + "/.local/share/quickshell/notifications.json"
        blockLoading: true
        printErrors: false
        onSaveFailed: error => console.warn("Could not save notification history:", error)
    }

    FileView {
        id: quietFile
        path: Quickshell.env("HOME") + "/.local/share/quickshell/notification-dnd"
        blockLoading: true
        printErrors: false
        onSaveFailed: error => console.warn("Could not save Do Not Disturb:", error)
    }

    Timer {
        id: saveTimer
        interval: 150
        onTriggered: root.saveHistory()
    }

    Component.onCompleted: root.loadHistory()
    Component.onDestruction: if (saveTimer.running) {
        historyFile.blockWrites = true
        root.saveHistory()
    }

    onDoNotDisturbChanged: if (doNotDisturb)
        replacePopups(popups.filter(p => p.notification.urgency === NotificationUrgency.Critical))
    onDrawerOpenChanged: if (drawerOpen) {
        replacePopups([])
        markAllRead()
    }

    function setDoNotDisturb(enabled) {
        root.doNotDisturb = enabled
        quietFile.setText(String(enabled))
    }

    function interactionHeld(notif) {
        return !!notif && (notif === root.focusedEntry || notif === root.hoveredPopup)
    }

    function offerPopup(popup) {
        const next = root.popups.slice()
        const heldIndex = Math.max(next.findIndex(p => p.notification === root.focusedEntry),
            next.findIndex(p => p.notification === root.hoveredPopup))
        let insertionIndex = heldIndex + 1
        if (next.length >= 3) {
            const evictable = candidate => !root.interactionHeld(candidate.notification)
            let index = next.map(candidate => evictable(candidate)
                && candidate.notification.urgency !== NotificationUrgency.Critical).lastIndexOf(true)
            if (index < 0 && popup.notification.urgency === NotificationUrgency.Critical)
                index = next.map(evictable).lastIndexOf(true)
            if (index < 0)
                return
            next.splice(index, 1)
            if (index <= heldIndex)
                insertionIndex = index
        }
        next.splice(insertionIndex, 0, popup)
        root.replacePopups(next)
    }

    function replacePopups(next) {
        const previous = root.popups
        root.popups = next
        for (const popup of previous) {
            const notif = popup.notification
            if (notif?.tracked && notif.expireTimeout === 0 && !popup.snapshot.attention && !next.includes(popup))
                Qt.callLater(() => {
                    if (notif?.tracked && notif.expireTimeout === 0
                            && !root.popups.some(entry => entry.notification === notif)
                            && !root.historyEntries.some(entry => entry.live === notif))
                        notif.expire()
                })
        }
    }

    function needsAttention(notif) {
        if (!notif)
            return false

        if (notif.urgency === NotificationUrgency.Critical)
            return true

        const hints = notif.hints || {}
        if (notif.transient || hints.transient === true || hints.transient === 1)
            return false

        if (hints["x-canonical-private-synchronous"] || hints.synchronous)
            return false

        const category = typeof hints.category === "string" ? hints.category.toLowerCase() : ""
        if (root.passiveCategories.includes(category))
            return false

        if (notif.resident || notif.hasInlineReply || notif.expireTimeout === 0)
            return true

        return notif.urgency === NotificationUrgency.Normal
    }

    function loadHistory() {
        try {
            const raw = historyFile.text()
            if (raw && raw.length > 0) {
                const parsed = JSON.parse(raw)
                if (Array.isArray(parsed)) {
                    const filtered = parsed.filter(e => e && typeof e === "object"
                        && typeof e.timestamp === "number" && (e.attention === true
                        || (e.attention === undefined && e.urgency !== NotificationUrgency.Low))).slice(0, 100)
                    root.historyEntries = filtered.map(entry => Object.assign({}, entry, { key: root.nextHistoryKey++ }))
                    if (filtered.length !== parsed.length)
                        root.scheduleSave()
                    return
                }
            }
            root.historyEntries = []
        } catch (e) {
            root.historyEntries = []
        }
    }

    function saveHistory() {
        historyFile.setText(JSON.stringify(root.historyEntries,
            (key, value) => key === "live" || key === "key" ? undefined : value, 2))
    }

    function scheduleSave() {
        if (!saveTimer.running)
            saveTimer.start()
    }

    function clearHistory() {
        const entries = root.historyEntries
        root.historyEntries = []
        root.scheduleSave()
        for (const entry of entries)
            if (entry.live?.tracked)
                entry.live.dismiss()
    }

    function markAllRead() {
        if (root.unreadCount === 0)
            return
        root.historyEntries = root.historyEntries.map(e => e.read ? e : Object.assign({}, e, { read: true }))
        root.scheduleSave()
    }

    function resolveForApp(appId, appName, launcherUrl) {
        const keys = NotificationMatch.targetKeys(appId, appName, launcherUrl)
        if (keys.length === 0)
            return

        const resolvedHistory = []
        const remainingHistory = []
        for (const entry of root.historyEntries) {
            if (!root.interactionHeld(entry.live)
                    && NotificationMatch.matchesTarget(keys, entry.desktopEntry, entry.appName))
                resolvedHistory.push(entry)
            else
                remainingHistory.push(entry)
        }
        if (resolvedHistory.length > 0) {
            root.historyEntries = remainingHistory
            root.scheduleSave()
        }

        const toDismiss = []
        for (const entry of resolvedHistory)
            if (entry.live?.tracked && !toDismiss.includes(entry.live))
                toDismiss.push(entry.live)

        for (const popup of root.popups) {
            const notif = popup.notification
            if (!notif?.tracked || root.interactionHeld(notif) || toDismiss.includes(notif))
                continue
            const desktopEntry = popup.snapshot?.desktopEntry || notif.desktopEntry || ""
            const sender = popup.snapshot?.appName || notif.appName || ""
            if (NotificationMatch.matchesTarget(keys, desktopEntry, sender))
                toDismiss.push(notif)
        }

        for (const notif of toDismiss)
            notif.dismiss()
    }

    function dismissEntry(entry) {
        root.historyEntries = root.historyEntries.filter(row => row !== entry)
        root.scheduleSave()
        if (entry.live?.tracked)
            entry.live.dismiss()
    }

    function dismissEntries(entries) {
        if (!entries || entries.length === 0)
            return
        root.historyEntries = root.historyEntries.filter(row => !entries.includes(row))
        root.scheduleSave()
        for (const entry of entries)
            if (entry.live?.tracked)
                entry.live.dismiss()
    }
}
