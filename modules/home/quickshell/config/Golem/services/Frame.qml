pragma Singleton
import QtQuick
import Quickshell
import ".."

Singleton {
    readonly property var spec: GolemConfig.anims
    readonly property var points: spec && spec.points ? spec.points : ({})
    readonly property int size: spec ? spec.frameSize : 40
    readonly property var anchor: spec ? spec.anchor : ({ x: 20, y: 39 })
    readonly property int seatY: spec ? spec.seatY : 35
    readonly property var mon: HyprState.monitors[GolemState.monitor] || null
    readonly property real pixel: mon ? Math.max(1, Math.round(GolemConfig.pixelScale * mon.scale)) / mon.scale : GolemConfig.pixelScale

    // column to x
    function pointX(px, flipped, col) {
        return px - anchor.x * pixel + ((flipped ? size - 1 - col : col) + 0.5) * pixel
    }

    // row to y
    function pointY(py, row) {
        return py - (anchor.y + 1) * pixel + (row + 0.5) * pixel
    }
}
