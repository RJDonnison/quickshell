pragma Singleton
import QtQuick

QtObject {
    property var activeMenu: null
    property var switchingOutMenu: null
    property var lastClosedMenu: null
    property real lastClosedY: NaN
    property double lastClosedAt: 0

    function open(menu) {
        if (activeMenu === menu) return

        const prev = activeMenu
        const nextY = menu?.anchorCenterY ? menu.anchorCenterY() : NaN
        let prevY = NaN
        let isSwitch = false

        if (prev) {
            prevY = prev.anchorCenterY ? prev.anchorCenterY() : NaN
            isSwitch = true
        } else if (lastClosedMenu && lastClosedMenu !== menu && (Date.now() - lastClosedAt) < 220) {
            // Grab-focus popups can be dismissed by the compositor just before another bar icon is clicked.
            prevY = lastClosedY
            isSwitch = true
        }

        const dir = isSwitch && !isNaN(prevY) && !isNaN(nextY) ? Math.sign(nextY - prevY) : 0
        if (menu?.prepareSwitch) {
            if (isSwitch)
                menu.prepareSwitch(dir, true)
            else
                menu.clearSwitch()
        }

        // Swap activeMenu first so switching never briefly drops to null.
        activeMenu = menu

        if (prev) {
            switchingOutMenu = prev
            if (prev.prepareSwitch) prev.prepareSwitch(dir, false)
            prev.menuVisible = false
            switchingOutMenu = null
        }
    }

    function close(menu) {
        const y = menu?.anchorCenterY ? menu.anchorCenterY() : NaN
        lastClosedMenu = menu
        lastClosedY = y
        lastClosedAt = Date.now()

        if (switchingOutMenu === menu)
            return true
        if (activeMenu === menu)
            activeMenu = null
        return false
    }

    function closeAll() {
        if (activeMenu) {
            activeMenu.menuVisible = false
        }
    }
}
