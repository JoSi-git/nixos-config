pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property alias pebbles: adapter.pebbles
    property alias fish: adapter.fish
    property bool ready: false
    property int pendingPebbles: 0
    property var pendingFish: ({})

    // on/off switch
    function setShown(on) {
        GolemState.shown = on
        adapter.shown = on
        if (ready) file.writeAdapter()
    }

    // queued until loaded
    function addPebble() {
        pendingPebbles++
        flush()
    }

    function addFish(kind) {
        const next = Object.assign({}, pendingFish)
        next[kind] = (next[kind] || 0) + 1
        pendingFish = next
        flush()
    }

    function flush() {
        if (!ready || (pendingPebbles === 0 && Object.keys(pendingFish).length === 0)) return
        adapter.pebbles += pendingPebbles
        const next = Object.assign({}, adapter.fish)
        for (const k in pendingFish) next[k] = (next[k] || 0) + pendingFish[k]
        adapter.fish = next
        pendingPebbles = 0
        pendingFish = ({})
        file.writeAdapter()
    }

    FileView {
        id: file
        path: Quickshell.statePath("golem/state.json")
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            GolemState.shown = adapter.shown
            root.ready = true
            root.flush()
        }
        onLoadFailed: error => {
            if (error !== FileViewError.FileNotFound) return
            root.ready = true
            writeAdapter()
            root.flush()
        }

        JsonAdapter {
            id: adapter
            property bool shown: true
            property int pebbles: 0
            property var fish: ({})
        }
    }
}
