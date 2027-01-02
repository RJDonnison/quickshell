import assert from "node:assert/strict"
import { normalizeAppId, targetKeys, matchesTarget } from "../services/NotificationMatch.mjs"

const matches = (target, entry) =>
    matchesTarget(targetKeys(target.appId, target.appName, target.launcherUrl), entry.desktopEntry, entry.appName)

// Normalization & URL stripping
assert.equal(normalizeAppId("org.mozilla.firefox.desktop"), "org.mozilla.firefox")
assert.equal(normalizeAppId("applications:com.discordapp.Discord.desktop?iconData=1"), "com.discordapp.discord")
assert.equal(normalizeAppId("file:///var/lib/flatpak/exports/share/applications/com.slack.Slack.desktop"), "com.slack.slack")
assert.equal(normalizeAppId("flatpak:org.telegram.desktop"), "org.telegram.desktop")
assert.equal(normalizeAppId("applications:org.telegram.desktop.desktop"), "org.telegram.desktop")
assert.equal(normalizeAppId("preferred://browser"), "")

// Positive matches: exact, case, reverse-DNS, Flatpak, Electron, KDE x-kde-appname
assert.equal(matches({ appId: "firefox", appName: "Firefox" }, { desktopEntry: "firefox.desktop", appName: "Firefox" }), true)
assert.equal(matches({ appId: "org.mozilla.firefox", appName: "Firefox" }, { desktopEntry: "firefox", appName: "" }), true)
assert.equal(matches({ appId: "firefox", appName: "Firefox" }, { desktopEntry: "org.mozilla.firefox", appName: "" }), true)
assert.equal(matches({ appId: "com.discordapp.Discord", appName: "Discord" }, { desktopEntry: "discord", appName: "discord" }), true)
assert.equal(matches({ appId: "discord", appName: "Discord" }, { desktopEntry: "", appName: "Discord" }), true)
assert.equal(matches({ appId: "com.slack.Slack", appName: "Slack" }, { desktopEntry: "slack", appName: "" }), true)
assert.equal(matches({ appId: "org.telegram.desktop", appName: "Telegram Desktop" }, { desktopEntry: "telegram-desktop", appName: "" }), true)
assert.equal(matches({ appId: "TelegramDesktop", appName: "" }, { desktopEntry: "org.telegram.desktop", appName: "" }), true)
assert.equal(matches({ appId: "com.spotify.Client", appName: "Spotify" }, { desktopEntry: "spotify", appName: "" }), true)
assert.equal(matches({ appId: "Element", appName: "Element" }, { desktopEntry: "im.riot.Riot", appName: "Element" }), true)
assert.equal(matches({ appId: "com.google.Chrome", appName: "Google Chrome" }, { desktopEntry: "google-chrome", appName: "" }), true)
assert.equal(matches({ appId: "org.chromium.Chromium", appName: "Chromium" }, { desktopEntry: "chromium-browser", appName: "" }), true)
assert.equal(matches({ appId: "app.zen_browser.zen", appName: "Zen" }, { desktopEntry: "zen-browser", appName: "" }), true)
assert.equal(matches({ appId: "org.kde.neochat", appName: "NeoChat" }, { desktopEntry: "neochat", appName: "" }), true)
assert.equal(matches({ appId: "code", appName: "Visual Studio Code" }, { desktopEntry: "com.visualstudio.code", appName: "Code" }), true)
assert.equal(matches({ appId: "code-url-handler", appName: "" }, { desktopEntry: "code", appName: "" }), true)
assert.equal(
    matches({ appId: "", appName: "", launcherUrl: "applications:com.discordapp.Discord.desktop" }, { desktopEntry: "discord", appName: "" }),
    true
)

// Negative matches: avoid false positives on similar/generic names or empty fields
assert.equal(matches({ appId: "google-chrome", appName: "Google Chrome" }, { desktopEntry: "chromium", appName: "Chromium" }), false)
assert.equal(matches({ appId: "com.google.Chrome", appName: "Google Chrome" }, { desktopEntry: "org.chromium.Chromium", appName: "Chromium" }), false)
assert.equal(matches({ appId: "com.spotify.Client", appName: "Spotify" }, { desktopEntry: "com.other.Client", appName: "Other" }), false)
assert.equal(matches({ appId: "org.telegram.desktop", appName: "Telegram Desktop" }, { desktopEntry: "com.mattermost.desktop", appName: "Mattermost" }), false)
assert.equal(matches({ appId: "org.gnome.App", appName: "App" }, { desktopEntry: "org.kde.App", appName: "App" }), false)
assert.equal(matches({ appId: "app", appName: "App" }, { desktopEntry: "org.example.app", appName: "Example" }), false)
assert.equal(matches({ appId: "code", appName: "Visual Studio Code" }, { desktopEntry: "codeblocks", appName: "Code::Blocks" }), false)
assert.equal(matches({ appId: "code", appName: "Visual Studio Code" }, { desktopEntry: "codex", appName: "Codex" }), false)
assert.equal(matches({ appId: "code", appName: "Visual Studio Code" }, { desktopEntry: "code-oss", appName: "Code - OSS" }), false)
assert.equal(matches({ appId: "firefox", appName: "Firefox" }, { desktopEntry: "firefox-nightly", appName: "Firefox Nightly" }), false)
assert.equal(matches({ appId: "org.mozilla.firefox", appName: "Firefox" }, { desktopEntry: "org.mozilla.thunderbird", appName: "Thunderbird" }), false)
assert.equal(matches({ appId: "", appName: "" }, { desktopEntry: "", appName: "" }), false)
assert.equal(matches({ appId: "", appName: "Notification" }, { desktopEntry: "", appName: "Notification" }), false)
assert.equal(matches({ appId: "", appName: "", launcherUrl: "preferred://browser" }, { desktopEntry: "firefox", appName: "Firefox" }), false)

// Simulated resolveForApp behavior: history + active popups + persisted entries + held guard
function makeNotif(id, desktopEntry, appName) {
    return { id, desktopEntry, appName, tracked: true, dismissed: 0, dismiss() { this.dismissed++; this.tracked = false } }
}

const discordLive = makeNotif(1, "discord", "Discord")
const discordHeld = makeNotif(2, "discord", "Discord")
const discordTransient = makeNotif(3, "com.discordapp.Discord", "Discord")
const firefoxLive = makeNotif(4, "firefox", "Firefox")

const state = {
    historyEntries: [
        { desktopEntry: "discord", appName: "Discord", live: discordLive },
        { desktopEntry: "discord", appName: "Discord", live: discordHeld },
        { desktopEntry: "", appName: "Discord", live: undefined }, // persisted from previous session
        { desktopEntry: "firefox", appName: "Firefox", live: firefoxLive },
    ],
    popups: [
        { notification: discordLive, snapshot: { desktopEntry: "discord", appName: "Discord" } },
        { notification: discordHeld, snapshot: { desktopEntry: "discord", appName: "Discord" } },
        { notification: discordTransient, snapshot: { desktopEntry: "com.discordapp.Discord", appName: "Discord" } },
        { notification: firefoxLive, snapshot: { desktopEntry: "firefox", appName: "Firefox" } },
    ],
    hoveredPopup: discordHeld,
}

const keys = targetKeys("com.discordapp.Discord", "Discord", "")
const resolved = []
const remaining = []
for (const entry of state.historyEntries) {
    if (entry.live !== state.hoveredPopup && matchesTarget(keys, entry.desktopEntry, entry.appName))
        resolved.push(entry)
    else
        remaining.push(entry)
}
const toDismiss = []
for (const entry of resolved)
    if (entry.live?.tracked && !toDismiss.includes(entry.live))
        toDismiss.push(entry.live)
for (const popup of state.popups) {
    const n = popup.notification
    if (!n?.tracked || n === state.hoveredPopup || toDismiss.includes(n))
        continue
    if (matchesTarget(keys, popup.snapshot.desktopEntry, popup.snapshot.appName))
        toDismiss.push(n)
}
for (const n of toDismiss)
    n.dismiss()

assert.equal(remaining.length, 2) // discordHeld + firefoxLive remain
assert.equal(discordLive.dismissed, 1) // dismissed once despite being in both history and popups
assert.equal(discordTransient.dismissed, 1) // active transient popup dismissed too
assert.equal(discordHeld.dismissed, 0) // hovered notification protected
assert.equal(firefoxLive.dismissed, 0) // unrelated app untouched

console.log("All NotificationMatch tests passed.")
