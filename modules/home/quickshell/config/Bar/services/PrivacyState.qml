pragma Singleton
import QtQuick
import Quickshell.Io

QtObject {
    id: root

    readonly property string markup: _markup
    property string _markup: ""

    property Process _probe: Process {
        running: true
        command: ["bash", "-c", "~/nixos-config/modules/home/scripts/privacy_dots.sh"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const raw = JSON.parse(this.text).text
                    root._markup = raw.replace(/foreground/g, "color").replace(/span/g, "font")
                } catch (e) {}
            }
        }
        onRunningChanged: if (!running) root._reload.start()
    }

    property Timer _reload: Timer {
        interval: 5000
        onTriggered: root._probe.running = true
    }
}
