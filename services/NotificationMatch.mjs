const GENERIC_TOKENS = new Set([
    "app", "application", "browser", "chat", "client", "desktop", "gui",
    "linux", "mail", "main", "messenger", "notification", "notifications",
    "player", "shell", "ui", "viewer", "web", "window"
])

const GENERIC_VENDORS = new Set([
    "com", "org", "net", "io", "im", "me", "app", "dev", "co", "de", "fr",
    "uk", "eu", "ch", "nl", "be", "gg", "tv", "md", "xyz", "one", "page",
    "github", "gitlab", "codeberg", "sourceforge", "freedesktop", "gnome",
    "kde", "mozilla", "google", "microsoft", "apple", "canonical", "ubuntu",
    "redhat", "fedora", "archlinux", "flatpak", "snap"
])

const WRAPPER_SUFFIX = /(?:[-_.](?:desktop|bin|wayland|x11|url-handler|browser))+$/

function addDerived(keys, token) {
    if (!token || token.length < 3 || GENERIC_TOKENS.has(token) || GENERIC_VENDORS.has(token))
        return
    keys.add(token)
}

export function normalizeAppId(raw) {
    let value = String(raw ?? "").trim().toLowerCase()
    if (!value || value.startsWith("preferred:"))
        return ""
    value = value.replace(/[?#].*$/, "")
    value = value.replace(/^(?:applications|flatpak):/, "")
    if (value.includes("/"))
        value = value.slice(value.lastIndexOf("/") + 1)
    if (value.endsWith(".desktop")) {
        const parts = value.split(".")
        if (!(parts.length === 3 && GENERIC_VENDORS.has(parts[0])))
            value = value.slice(0, -".desktop".length)
    }
    return value.trim()
}

export function idKeys(raw) {
    const keys = new Set()
    const id = normalizeAppId(raw)
    if (!id)
        return keys

    if (!GENERIC_TOKENS.has(id))
        keys.add(id)

    const dashed = id.replace(/[_\s]+/g, "-")
    if (!GENERIC_TOKENS.has(dashed))
        keys.add(dashed)

    const stripped = dashed.replace(WRAPPER_SUFFIX, "")
    if (stripped !== dashed)
        addDerived(keys, stripped)

    const parts = id.split(".").filter(Boolean)
    if (parts.length >= 3) {
        const last = parts[parts.length - 1].replace(/_/g, "-")
        const prev = parts[parts.length - 2].replace(/_/g, "-")
        if (!GENERIC_TOKENS.has(last)) {
            addDerived(keys, last)
            const strippedLast = last.replace(WRAPPER_SUFFIX, "")
            if (strippedLast !== last)
                addDerived(keys, strippedLast)
        } else if (!GENERIC_TOKENS.has(prev) && !GENERIC_VENDORS.has(prev)) {
            addDerived(keys, prev)
        }
        if (prev !== last) {
            const pair = prev + "-" + last
            if (!GENERIC_TOKENS.has(pair))
                keys.add(pair)
            const compactPair = pair.replace(/-/g, "")
            if (compactPair.length >= 5 && !GENERIC_TOKENS.has(compactPair))
                keys.add(compactPair)
        }
    }

    return keys
}

export function nameKeys(raw) {
    const keys = new Set()
    const name = String(raw ?? "").trim().toLowerCase().replace(/\s+/g, " ")
    if (!name || name.length < 3 || GENERIC_TOKENS.has(name))
        return keys

    keys.add(name)
    const dashed = name.replace(/[\s_]+/g, "-")
    if (!GENERIC_TOKENS.has(dashed))
        keys.add(dashed)

    const stripped = dashed.replace(WRAPPER_SUFFIX, "")
    if (stripped !== dashed)
        addDerived(keys, stripped)

    const compact = dashed.replace(/-/g, "")
    if (compact.length >= 5 && !GENERIC_TOKENS.has(compact))
        keys.add(compact)

    return keys
}

export function targetKeys(appId, appName, launcherUrl) {
    const keys = new Set()
    for (const k of idKeys(appId))
        keys.add(k)
    for (const k of idKeys(launcherUrl))
        keys.add(k)
    for (const k of nameKeys(appName))
        keys.add(k)
    return Array.from(keys)
}

export function matchesTarget(keys, desktopEntry, appName) {
    if (!keys || keys.length === 0)
        return false
    for (const k of idKeys(desktopEntry))
        if (keys.includes(k))
            return true
    for (const k of nameKeys(appName))
        if (keys.includes(k))
            return true
    return false
}
