pragma Singleton
import QtQuick
import Quickshell.Io

QtObject {
    id: root

    property int  wifiStrength:   -1
    property bool wifiConnected:  false
    property bool ethernetActive: false
    property bool btPowered:      false
    property bool btConnected:    false

    property Process _statusProc: Process {
        command: ["bash", "-c", `
            eth=$(ip link show | grep -E '^[0-9]+: e[nt]' | grep -c 'state UP')
            echo "ETH:$eth"
            station=$(iwctl station list 2>/dev/null \
                | sed 's/\x1b\[[0-9;]*m//g' \
                | awk '/connected/{print $1; exit}')
            if [ -z "$station" ]; then
                echo "WIFI:none"
            else
                rssi=$(iwctl station "$station" show 2>/dev/null \
                    | sed 's/\x1b\[[0-9;]*m//g' \
                    | grep 'RSSI' | grep -v 'Average' \
                    | grep -oP '[-]?[0-9]+(?= dBm)')
                echo "WIFI:\${rssi:-none}"
            fi
            echo "BTPOWERED:$(bluetoothctl show 2>/dev/null | grep 'Powered' | grep -c 'yes')"
            echo "BTCONNECTED:$(bluetoothctl info 2>/dev/null | grep -E '^	Connected: yes' | grep -c 'yes')"
        `]
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                var lines = text.trim().split("\n")
                for (var i = 0; i < lines.length; i++) {
                    var parts = lines[i].split(":")
                    var key = parts[0], val = parts[1]
                    if (key === "ETH") {
                        root.ethernetActive = (val !== "0" && val !== "")
                    } else if (key === "WIFI") {
                        if (val === "none" || val === "") {
                            root.wifiConnected = false; root.wifiStrength = -1
                        } else {
                            var dbm = parseFloat(val)
                            if (isNaN(dbm)) { root.wifiConnected = false; root.wifiStrength = -1 }
                            else {
                                root.wifiConnected = true
                                if (dbm <= -100)     root.wifiStrength = 0
                                else if (dbm >= -50) root.wifiStrength = 100
                                else                 root.wifiStrength = Math.round((dbm + 100) * 2)
                            }
                        }
                    } else if (key === "BTPOWERED") {
                        root.btPowered = (val === "1")
                    } else if (key === "BTCONNECTED") {
                        root.btConnected = (val === "1")
                    }
                }
            }
        }
    }

    property Timer _pollTimer: Timer {
        interval: 3000
        running:  true
        repeat:   true
        triggeredOnStart: true
        onTriggered: {
            root._statusProc.running = false; root._statusProc.running = true
        }
    }
}
