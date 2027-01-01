pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications

Singleton {
    id: root

    property var activeNotifications: []
    property var historyEntries: []
    property var hoveredPopup: null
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

        delegate: Timer {
            required property Notification modelData

            interval: modelData.expireTimeout > 0 ? modelData.expireTimeout : 5000
            running: modelData.tracked && modelData.urgency !== NotificationUrgency.Critical
                && modelData.expireTimeout !== 0 && root.hoveredPopup !== modelData
            onTriggered: modelData.expire()
        }
    }

    NotificationServer {
        id: server
        actionsSupported: true
        bodySupported: true
        bodyMarkupSupported: true
        imageSupported: true
        persistenceSupported: true
        keepOnReload: false

        onNotification: notif => {
            notif.tracked = true
            root.activeNotifications = [...root.activeNotifications, notif]

            if (root.needsAttention(notif)) {
                const entry = {
                    id: notif.id,
                    appName: notif.appName,
                    desktopEntry: notif.desktopEntry,
                    appIcon: notif.appIcon,
                    summary: notif.summary,
                    body: notif.body,
                    image: notif.image,
                    urgency: notif.urgency,
                    timestamp: Date.now(),
                    read: false,
                    attention: true
                }
                root.historyEntries = [entry, ...root.historyEntries].slice(0, 100)
                root.saveHistory()
            }

            notif.closed.connect(function (reason) {
                root.activeNotifications = root.activeNotifications.filter(n => n !== notif)
            })
        }
    }

    FileView {
        id: historyFile
        path: Quickshell.env("HOME") + "/.local/share/quickshell/notifications.json"
        blockLoading: true
        blockWrites: false
    }

    Component.onCompleted: root.loadHistory()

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
                    const filtered = parsed.filter(e => e && (e.attention === true
                        || (e.attention === undefined && e.urgency !== NotificationUrgency.Low)))
                    root.historyEntries = filtered
                    if (filtered.length !== parsed.length)
                        root.saveHistory()
                    return
                }
            }
            root.historyEntries = []
        } catch (e) {
            root.historyEntries = []
        }
    }

    function saveHistory() {
        historyFile.setText(JSON.stringify(root.historyEntries, null, 2))
    }

    function clearHistory() {
        root.historyEntries = []
        root.saveHistory()
    }

    function markAllRead() {
        root.historyEntries = root.historyEntries.map(e => Object.assign({}, e, { read: true }))
        root.saveHistory()
    }

    function resolveForApp(appId, appName) {
        const id = (appId || "").trim().toLowerCase().replace(/\.desktop$/, "")
        const name = (appName || "").trim().toLowerCase()
        const remaining = root.historyEntries.filter(entry => {
            const desktopEntry = (entry.desktopEntry || "").trim().toLowerCase().replace(/\.desktop$/, "")
            if (desktopEntry)
                return desktopEntry !== id

            const sender = (entry.appName || "").trim().toLowerCase()
            return !sender || (sender !== name && sender !== id)
        })
        if (remaining.length !== root.historyEntries.length) {
            root.historyEntries = remaining
            root.saveHistory()
        }
    }

    function dismissEntry(index) {
        root.historyEntries = root.historyEntries.filter((_, row) => row !== index)
        root.saveHistory()
    }
}
