pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import ".."

Singleton {
    id: root

    property var monitors: ({})
    property var windows: []
    property var addresses: ({})
    readonly property string mainMonitor: monitors[GolemConfig.mainMonitor] ? GolemConfig.mainMonitor : (Object.keys(monitors)[0] || "")

    function windowByAddress(address) {
        return windows.find(w => w.address === address) || null
    }

    function exists(address) {
        return addresses[address] === true
    }

    function refresh() {
        Hyprland.refreshMonitors()
        Hyprland.refreshWorkspaces()
        Hyprland.refreshToplevels()
        collect.restart()
    }

    function rebuild() {
        // fullscreen workspaces
        const full = {}
        const maxed = {}
        for (const t of Hyprland.toplevels.values) {
            const o = t.lastIpcObject
            if (!o || !o.workspace) continue
            if (o.fullscreen >= 2) full[o.workspace.id] = true
            else if (o.fullscreen === 1) maxed[o.workspace.id] = true
        }
        for (const w of Hyprland.workspaces.values) {
            const o = w.lastIpcObject
            if (o && o.hasfullscreen && !maxed[o.id]) full[o.id] = true
        }

        // monitors
        const out = {}
        const byId = {}
        for (const m of Hyprland.monitors.values) {
            const o = m.lastIpcObject
            if (!o || !o.name || o.disabled) continue
            const ws = o.activeWorkspace ? o.activeWorkspace.id : 0
            const special = o.specialWorkspace && o.specialWorkspace.name ? o.specialWorkspace.id : 0
            out[o.name] = {
                name: o.name,
                x: o.x,
                y: o.y,
                width: Math.round((o.transform % 2 ? o.height : o.width) / o.scale),
                height: Math.round((o.transform % 2 ? o.width : o.height) / o.scale),
                scale: o.scale,
                barEdge: o.reserved && o.reserved[1] > 0 ? o.reserved[1] : GolemConfig.barHeightFallback,
                workspace: ws,
                special: special !== 0,
                fullscreen: !!(full[ws] || (special && full[special]))
            }
            byId[o.id] = out[o.name]
        }

        // visible windows
        const wins = []
        const addr = {}
        for (const t of Hyprland.toplevels.values) {
            const o = t.lastIpcObject
            if (!o || !o.address) continue
            addr[o.address] = true
            const mon = byId[o.monitor]
            if (!mon || mon.special || !o.workspace || o.workspace.id !== mon.workspace) continue
            if ((o.floating && !GolemConfig.allowFloating) || o.hidden || o.mapped === false || o.fullscreen > 0 || !o.at || !o.size) continue
            wins.push({
                address: o.address,
                monitor: mon.name,
                x: o.at[0] - mon.x,
                y: o.at[1] - mon.y,
                width: o.size[0],
                height: o.size[1],
                floating: !!o.floating
            })
        }

        if (JSON.stringify(out) !== JSON.stringify(monitors)) monitors = out
        if (JSON.stringify(wins) !== JSON.stringify(windows)) windows = wins
        if (JSON.stringify(addr) !== JSON.stringify(addresses)) addresses = addr
    }

    Component.onCompleted: refresh()

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "fullscreen") root.refresh()
            else debounce.restart()
        }
    }

    Timer {
        id: debounce
        interval: 50
        onTriggered: root.refresh()
    }

    Timer {
        id: collect
        interval: 80
        onTriggered: root.rebuild()
    }

    // fallback poll
    Timer {
        interval: Placement.onWindow(GolemState.kind) ? GolemConfig.windowPollMs : 1000
        repeat: true
        running: GolemState.shown
        onTriggered: root.refresh()
    }
}
