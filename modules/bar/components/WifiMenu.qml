import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell.Widgets
import qs.config
import qs.modules
import qs.utils
import qs.services

Item {
    id: root

    implicitWidth: 28
    implicitHeight: 28

    Rectangle {
        id: trigger
        anchors.fill: parent
        radius: width / 2
        color: triggerMouse.pressed ? Theme.surfacePressed
            : popup.menuVisible ? Theme.surfaceActive
            : triggerMouse.containsMouse ? Theme.surfaceHover
            : "transparent"
        Behavior on color { ColorAnimation { duration: Theme.microMotion } }

        MaterialIcon {
            id: icon
            anchors.centerIn: parent
            icon: Icons.getNetworkIcon(
                Network.signalStrength,
                Network.secure
            )
            size: Theme.barIconSize
            color: popup.menuVisible ? Theme.accentColor : Theme.textColor
            scale: Theme.reducedMotion ? 1 : (triggerMouse.pressed ? 0.88 : triggerMouse.containsMouse ? 1.08 : 1.0)
            Behavior on color { ColorAnimation { duration: Theme.microMotion } }
            Behavior on scale { NumberAnimation { duration: Theme.microMotion; easing.type: Theme.enterCurve } }
        }

        MouseArea {
            id: triggerMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: popup.menuVisible = !popup.menuVisible
        }
    }

    PopupMenu {
        id: popup

        anchorItem: trigger
        grabFocus: true

        onMenuVisibleChanged: {
            Network.scanEnabled = menuVisible
        }

        Column {
            id: wifiContent
            width: 232
            property var passwordNetwork: null

            function submitPassword() {
                if (!passwordNetwork || passwordField.text.length === 0) return
                Network.connectToNetwork(passwordNetwork, passwordField.text)
                passwordField.clear()
                passwordNetwork = null
            }

            Connections {
                target: popup
                function onMenuVisibleChanged() {
                    if (!popup.menuVisible) {
                        passwordField.clear()
                        wifiContent.passwordNetwork = null
                    }
                }
            }

            spacing: 10

            Text {
                text: "Wi-Fi"
                color: Theme.textColor
                font.pixelSize: Theme.textTitle
                font.weight: Theme.weightTitle
            }

            Column {
                width: parent.width
                spacing: 4

                ListView {
                    width: parent.width
                    height: Math.max(0, Math.min(count * 40 - 4, 236, (trigger.QsWindow.window?.screen?.height ?? 600) - 180))
                    visible: count > 0
                    spacing: 4
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    model: popup.menuVisible ? Network.availableNetworks : []
                    ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

                    delegate: Rectangle {
                        required property var modelData

                        width: ListView.view.width - 8
                        height: 36
                        radius: Theme.controlRadius

                        color: rowMouse.pressed ? Theme.surfacePressed
                            : modelData.connected ? Theme.surfaceActive
                            : rowMouse.containsMouse ? Theme.surfaceHover
                            : "transparent"
                        Behavior on color { ColorAnimation { duration: Theme.microMotion } }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            spacing: 8

                            Text {
                                text: modelData.name
                                color: modelData.connected ? Theme.accentColor : Theme.textColor
                                font.pixelSize: Theme.textBody
                                font.weight: modelData.connected ? Theme.weightMedium : Theme.weightBody
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                            }

                            Text {
                                text: modelData.stateChanging ? "Connecting…"
                                    : modelData.connected ? "Connected" : ""
                                color: modelData.connected ? Theme.accentColor : Theme.textMuted
                                font.pixelSize: Theme.textCaption
                                font.weight: Theme.weightMedium
                            }
                        }

                        MouseArea {
                            id: rowMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            enabled: !modelData.stateChanging
                            cursorShape: Qt.PointingHandCursor

                            onClicked: {
                                if (modelData.connected) {
                                    Network.disconnectNetwork(modelData)
                                } else if (Network.needsPassword(modelData)) {
                                    wifiContent.passwordNetwork = modelData
                                    passwordField.clear()
                                    passwordField.forceActiveFocus()
                                } else if (!modelData.known && Network.isSecure(modelData)) {
                                    Quickshell.execDetached(["systemsettings", "kcm_networkmanagement"])
                                } else {
                                    Network.connectToNetwork(modelData)
                                }
                            }
                        }
                    }
                }

                Text {
                    visible: Network.availableNetworks.length === 0
                    text: "No networks found"
                    color: Theme.textMuted
                    font.pixelSize: Theme.textMeta
                }
            }

            Column {
                visible: wifiContent.passwordNetwork !== null
                width: parent.width
                spacing: 6

                Text {
                    width: parent.width
                    text: wifiContent.passwordNetwork ? wifiContent.passwordNetwork.name : ""
                    color: Theme.textColor
                    font.pixelSize: Theme.textMeta
                    font.weight: Theme.weightMedium
                    elide: Text.ElideRight
                }

                TextField {
                    id: passwordField
                    width: parent.width
                    implicitHeight: 32
                    leftPadding: 10
                    rightPadding: 10
                    color: Theme.textColor
                    placeholderTextColor: Theme.textMuted
                    selectionColor: Theme.accentColor
                    selectedTextColor: Theme.textOnAccent
                    font.pixelSize: Theme.textBody
                    placeholderText: "Wi-Fi password"
                    echoMode: TextInput.Password
                    onAccepted: wifiContent.submitPassword()

                    background: Rectangle {
                        radius: Theme.controlRadius
                        color: Theme.surfaceBase
                        border.width: 1
                        border.color: passwordField.activeFocus ? Theme.focusOutline : Theme.surfaceOutline
                    }
                }

                NotificationButton {
                    text: "Connect"
                    enabled: passwordField.text.length > 0
                    onClicked: wifiContent.submitPassword()
                }
            }

            Text {
                visible: Network.lastError.length > 0
                width: parent.width
                text: Network.lastError
                color: Theme.redColor
                wrapMode: Text.WordWrap
                font.pixelSize: Theme.textMeta
            }

            NotificationButton {
                width: parent.width
                text: "Edit connections…"
                onClicked: Quickshell.execDetached(["systemsettings", "kcm_networkmanagement"])
            }
        }
    }
}
