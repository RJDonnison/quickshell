pragma Singleton
import QtQuick
import QtQml.Models
import Quickshell
import Quickshell.Networking as QsNet

Singleton {
    id: root
    property var wifiDevice: null
    property var wifiNetwork: null
    property bool scanEnabled: false

    readonly property real signalStrength:
        wifiNetwork ? wifiNetwork.signalStrength * 100 : 0
    readonly property bool secure:
        wifiNetwork
            ? wifiNetwork.security !== QsNet.WifiSecurityType.Open
            : false
    readonly property bool connected:
        wifiNetwork !== null

    readonly property var availableNetworks:
        wifiDevice ? wifiDevice.networks.values : []

    property string lastError: ""

    function isSecure(network) {
        return network.security !== QsNet.WifiSecurityType.Open
    }

    function needsPassword(network) {
        return !network.known && (network.security === QsNet.WifiSecurityType.WpaPsk
            || network.security === QsNet.WifiSecurityType.Wpa2Psk
            || network.security === QsNet.WifiSecurityType.Sae)
    }

    function connectToNetwork(network, password) {
      if (network.stateChanging) return
      lastError = ""

      try {
          if (password) network.connectWithPsk(password)
          else network.connect()
      } catch (e) {
          lastError = e.toString()
      }
    }

    function disconnectNetwork(network) {
        network.disconnect()
    }

    function update() {
        let newDevice = null
        let newNetwork = null
        for (const device of QsNet.Networking.devices.values) {
            if (device.type === QsNet.DeviceType.Wifi) {
                newDevice = device
                for (const network of device.networks.values) {
                    if (network.connected) {
                        newNetwork = network
                        break
                    }
                }
                break
            }
        }
        wifiDevice = newDevice
        wifiNetwork = newNetwork
    }

    Binding {
        target: root.wifiDevice
        property: "scannerEnabled"
        value: root.scanEnabled
        when: root.wifiDevice !== null
    }

    Connections {
        target: QsNet.Networking.devices
        function onObjectInsertedPost() { root.update() }
        function onObjectRemovedPost() { root.update() }
    }

    // Listen to the *model's* insert/remove, not a "networksChanged" signal —
    // ObjectModel's own reference never changes, only its contents
    Connections {
        target: root.wifiDevice ? root.wifiDevice.networks : null
        enabled: root.wifiDevice !== null
        function onObjectInsertedPost() { root.update() }
        function onObjectRemovedPost() { root.update() }
      }

    Instantiator {
        model: root.wifiDevice ? root.wifiDevice.networks.values : []
        Connections {
            required property var modelData
            target: modelData
            function onConnectedChanged() { root.update() }
            function onConnectionFailed(reason) {
                root.lastError = modelData.name + ": "
                    + QsNet.ConnectionFailReason.toString(reason)
            }
        }
    }

    Component.onCompleted: update()
}
