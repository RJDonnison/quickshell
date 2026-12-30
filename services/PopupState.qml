pragma Singleton
import QtQuick

QtObject {
    property var activeMenu: null

    function open(menu) {
        if (activeMenu === menu) return
        if (activeMenu) activeMenu.menuVisible = false
        activeMenu = menu
    }

    function close(menu) {
        if (activeMenu === menu) {
            activeMenu = null
        }
    }
}
