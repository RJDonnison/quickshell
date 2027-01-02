import Quickshell
import QtQuick
import qs.modules
import qs.modules.bar

ShellRoot {
    function rightmostScreen(screens) {
        let best = null
        for (const screen of screens) {
            if (!screen)
                continue
            if (!best) {
                best = screen
                continue
            }
            const rightEdge = screen.x + screen.width
            const bestRightEdge = best.x + best.width
            if (rightEdge > bestRightEdge
                    || (rightEdge === bestRightEdge && (
                        screen.y < best.y
                        || (screen.y === best.y && screen.width > best.width)
                        || (screen.y === best.y && screen.width === best.width && screen.name < best.name)
                    ))) {
                best = screen
            }
        }
        return best
    }

    readonly property ShellScreen targetScreen: rightmostScreen(Quickshell.screens)

    Loader {
        active: targetScreen !== null
        sourceComponent: Component {
            Bar { screen: targetScreen }
        }
    }

    Loader {
        active: targetScreen !== null
        sourceComponent: Component {
            Notifications { screen: targetScreen }
        }
    }
}
