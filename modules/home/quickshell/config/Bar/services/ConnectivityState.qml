pragma Singleton
import QtQuick
import Quickshell.Networking
import Quickshell.Bluetooth

QtObject {
    id: root

    readonly property var _wifiNetwork: {
        for (const dev of Networking.devices.values) {
            if (dev.type !== DeviceType.Wifi || !dev.connected) continue
            for (const net of dev.networks.values)
                if (net.connected) return net
        }
        return null
    }

    readonly property bool ethernetActive: Networking.devices.values
        .some(dev => dev.type === DeviceType.Wired && dev.connected)
    readonly property bool wifiConnected: _wifiNetwork !== null
    readonly property int  wifiStrength:  _wifiNetwork ? Math.round(_wifiNetwork.signalStrength * 100) : -1

    readonly property bool btPowered:   Bluetooth.defaultAdapter?.enabled ?? false
    readonly property bool btConnected: Bluetooth.devices.values.some(dev => dev.connected)
}
