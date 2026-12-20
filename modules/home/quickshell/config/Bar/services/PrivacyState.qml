pragma Singleton
import QtQuick
import Quickshell.Io
import Quickshell.Services.Pipewire

QtObject {
    id: root

    readonly property string markup: _markup
    property string _markup: ""

    function refresh() { _debounce.restart() }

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
    }

    property Timer _debounce: Timer {
        interval: 300
        onTriggered: root._probe.running ? restart() : root._probe.running = true
    }

    property Timer _fallback: Timer {
        interval: 15000
        running:  true
        repeat:   true
        onTriggered: root.refresh()
    }

    property Connections _nodes: Connections {
        target: Pipewire.nodes
        function onObjectInsertedPost(node) { if (node.isStream) root.refresh() }
        function onObjectRemovedPost(node)  { if (node.isStream) root.refresh() }
    }
}
