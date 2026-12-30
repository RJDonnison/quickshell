import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell.Widgets
import qs.config
import qs.utils
import qs.services

Item {
    id: root
    property var passwordNetwork: null

    function submitPassword() {
        if (!passwordNetwork || passwordField.text.length === 0) return
        Network.connectToNetwork(passwordNetwork, passwordField.text)
        passwordField.clear()
        passwordNetwork = null
    }

    implicitWidth: icon.implicitWidth
    implicitHeight: icon.implicitHeight

    MaterialIcon {
        id: icon

        icon: Icons.getNetworkIcon(
            Network.signalStrength,
            Network.secure
        )

        size: 20

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor

            onClicked: popup.menuVisible = !popup.menuVisible
        }
    }

    PopupMenu {
        id: popup

        anchorItem: icon
        grabFocus: true

        onMenuVisibleChanged: {
            Network.scanEnabled = menuVisible
            if (!menuVisible) {
                passwordField.clear()
                root.passwordNetwork = null
            }
        }

        onCloseRequested: {
            menuVisible = false
        }

        Column {
            spacing: 10
            padding: 6

            Text {
                text: "Wi-Fi"
                color: Theme.textColor
                font.pixelSize: 14
            }

            Column {
                width: 220
                spacing: 4

                Repeater {
                    model: Network.availableNetworks

                    Rectangle {
                        required property var modelData

                        width: 220
                        height: 36
                        radius: 6

                        color: modelData.connected
                            ? Theme.foregroundColor
                            : "transparent"

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 8
                            anchors.rightMargin: 8

                            spacing: 8

                            Text {
                                text: modelData.name
                                color: Theme.textColor
                                font.pixelSize: 13

                                Layout.fillWidth: true

                                elide: Text.ElideRight
                            }

                            Text {
                                text: modelData.stateChanging ? "Connecting…"
                                    : modelData.connected ? "Connected" : ""

                                color: Theme.textColor
                                font.pixelSize: 11
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            enabled: !modelData.stateChanging
                            cursorShape: Qt.PointingHandCursor

                            onClicked: {
                                if (modelData.connected) {
                                    Network.disconnectNetwork(modelData)
                                } else if (Network.needsPassword(modelData)) {
                                    root.passwordNetwork = modelData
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

                    color: Theme.textColor
                    opacity: 0.6
                    font.pixelSize: 12
                }
            }

            Column {
                visible: root.passwordNetwork !== null
                width: 220
                spacing: 4

                Text {
                    width: parent.width
                    text: root.passwordNetwork ? root.passwordNetwork.name : ""
                    color: Theme.textColor
                    elide: Text.ElideRight
                }

                TextField {
                    id: passwordField
                    width: parent.width
                    placeholderText: "Wi-Fi password"
                    echoMode: TextInput.Password
                    onAccepted: root.submitPassword()
                }

                Button {
                    text: "Connect"
                    enabled: passwordField.text.length > 0
                    onClicked: root.submitPassword()
                }
            }

            Text {
                visible: Network.lastError.length > 0
                width: 220
                text: Network.lastError
                color: Theme.textColor
                wrapMode: Text.WordWrap
                font.pixelSize: 12
            }

            Button {
                text: "Edit connections…"
                onClicked: Quickshell.execDetached(["systemsettings", "kcm_networkmanagement"])
            }
        }
    }
}
