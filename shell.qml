import Quickshell
import QtQuick
import qs.modules
import qs.modules.bar

ShellRoot {
    readonly property ShellScreen targetScreen: Quickshell.screens.reduce(
        (rightmost, screen) => !rightmost || screen.x >= rightmost.x ? screen : rightmost, null)

    Loader {
        active: targetScreen !== null
        sourceComponent: Component {
            Bar { screen: targetScreen }
        }
    }

    Notifications {
        screen: targetScreen
    }
}
