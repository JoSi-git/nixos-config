pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import ".."

Singleton {
    id: root

    readonly property bool playing: Array.from(Mpris.players.values ?? []).some(p => p.playbackState === MprisPlaybackState.Playing && isMusic(p))
    property real cpu: 0
    property bool hot: false
    property real hotSince: 0
    property var last: null

    // music
    function isMusic(player) {
        const ids = [player.identity, player.desktopEntry, player.dbusName].map(v => (v || "").toLowerCase())
        return GolemConfig.musicPlayers.some(name => ids.some(id => id.indexOf(name.toLowerCase()) >= 0))
    }

    // cpu load
    function sample(text) {
        const f = text.split("\n")[0].trim().split(/\s+/).slice(1).map(Number)
        const idle = f[3] + (f[4] || 0)
        const total = f.reduce((a, b) => a + b, 0)
        if (last && total > last.total) cpu = 1 - (idle - last.idle) / (total - last.total)
        last = { total: total, idle: idle }

        const now = Date.now()
        if (cpu * 100 >= GolemConfig.cpuHotPercent) {
            if (!hotSince) hotSince = now
            if (now - hotSince >= GolemConfig.cpuHotSec * 1000) hot = true
        } else {
            hotSince = 0
            hot = false
        }
    }

    FileView {
        id: stat
        path: "/proc/stat"
        onLoaded: root.sample(text())
    }

    Timer {
        interval: GolemConfig.cpuPollMs
        repeat: true
        running: Brain.active
        onTriggered: stat.reload()
        onRunningChanged: if (!running) {
            root.last = null
            root.hotSince = 0
            root.hot = false
        }
    }
}
