pragma Singleton
import QtQuick
import Quickshell
import ".."

Singleton {
    id: root

    property string activity: ""
    property var pending: null
    readonly property real seatTop: -(Frame.seatY + 1) * Frame.pixel
    readonly property var fishTypes: (GolemConfig.anims && GolemConfig.anims.fishTypes) || ({})

    // scheduling
    function arm() {
        if (GolemConfig.fishEnabled && !fishTimer.running) {
            fishTimer.interval = Placement.ms(GolemConfig.fishEveryMinMin * 60, GolemConfig.fishEveryMaxMin * 60)
            fishTimer.start()
        }
        if (GolemConfig.rappelEnabled && !rappelTimer.running) {
            rappelTimer.interval = Placement.ms(GolemConfig.rappelEveryMinMin * 60, GolemConfig.rappelEveryMaxMin * 60)
            rappelTimer.start()
        }
    }

    function pause() {
        fishTimer.stop()
        rappelTimer.stop()
    }

    function done() {
        const standing = activity === "pebble" || activity === "found"
        cancel()
        if (standing) Brain.walked()
        else Brain.release()
    }

    function cancel() {
        pending = null
        lower.stop()
        session.stop()
        search.stop()
        rope.stop()
        hangOn.stop()
        GolemState.line = 0
        GolemState.hang = 0
        activity = ""
    }

    // fishing
    function fishWindow() {
        const p = GolemState.place
        return p && p.kind === "top" ? HyprState.windowByAddress(p.address) : null
    }

    function fishSide(w) {
        for (const f of [GolemState.flipped, !GolemState.flipped]) {
            const x = Frame.pointX(GolemState.px, f, Prank.line.x)
            if (x > w.x + 8 && x < w.x + w.width - 8) return f
        }
        return null
    }

    function fish(forced) {
        if (!forced && !GolemConfig.fishEnabled) return false
        const w = fishWindow()
        const side = w ? fishSide(w) : null
        if (side === null || !Brain.claim("fish")) return false
        activity = "fish"
        GolemState.flipped = side
        GolemState.line = 0
        GolemState.play("fish")
        lower.to = Math.min(Placement.between(GolemConfig.fishLineMinPx, GolemConfig.fishLineMaxPx), w.height - 40)
        lower.duration = lower.to / GolemConfig.fishLineSpeed * 1000
        lower.start()
        session.interval = forced ? 15000 : Placement.ms(GolemConfig.fishMinSec, GolemConfig.fishMaxSec)
        session.restart()
        return true
    }

    function pickFish() {
        return Placement.weighted(Object.keys(fishTypes).map(k => ({ value: k, weight: GolemConfig.fishWeights[k] || 0 })))
    }

    function land(kind) {
        if (!fishTypes[kind]) return false
        lower.stop()
        session.stop()
        GolemState.line = 0
        activity = "catch"
        GolemState.play(fishTypes[kind].animation)
        return true
    }

    function reelIn() {
        if (Math.random() < GolemConfig.fishBiteChance) {
            const kind = pickFish()
            if (kind && land(kind)) {
                Stash.addFish(kind)
                return
            }
        }
        done()
    }

    function handOver() {
        lower.stop()
        session.stop()
        activity = ""
    }

    // pebbles
    function afterWalk() {
        if (!GolemConfig.pebbleEnabled || Math.random() >= GolemConfig.pebbleChance) return false
        return pebble()
    }

    function pebble() {
        if (!Brain.claim("pebble")) return false
        activity = "pebble"
        GolemState.play("pebble_search")
        search.interval = Placement.ms(GolemConfig.pebbleMinSec, GolemConfig.pebbleMaxSec)
        search.restart()
        return true
    }

    // rappel planning
    function ropeX(px, flipped) {
        return Frame.pointX(px, flipped, (Frame.points.rope || { x: 30 }).x)
    }

    function depth(room) {
        return Math.min(room, Placement.between(GolemConfig.rappelMinPx, GolemConfig.rappelMaxPx))
    }

    function free(top, x, self) {
        return !top.some(o => o !== self && x >= o.x && x <= o.x + o.width)
    }

    function sides(m) {
        const top = HyprState.windows.filter(w => w.monitor === m.name && !w.floating && Placement.fits(w) && w.y - m.barEdge <= GolemConfig.rappelTopRowPx)
        const out = []
        for (const w of top) {
            const right = top.find(o => o !== w && o.x >= w.x + w.width && o.x - (w.x + w.width) <= GolemConfig.rappelGapMaxPx)
            if (right) {
                out.push({ x: (w.x + w.width + right.x) / 2, bottom: Math.min(w.y + w.height, right.y + right.height), weight: 3 })
                continue
            }
            const r = w.x + w.width + GolemConfig.rappelSidePx
            const l = w.x - GolemConfig.rappelSidePx
            if (r < m.width - 4 && free(top, r, w)) out.push({ x: r, bottom: w.y + w.height, weight: 1 })
            if (l > 4 && free(top, l, w)) out.push({ x: l, bottom: w.y + w.height, weight: 1 })
        }
        return out
    }

    function barOptions(m, size) {
        const margin = GolemConfig.windowMargin
        const edge = Placement.unblocked([[margin, m.width - margin]], m.name, m.barEdge, "")
        const out = []
        for (const s of sides(m)) {
            const room = s.bottom - m.barEdge - size - 10
            if (room < GolemConfig.rappelMinPx / 2) continue
            for (const f of [false, true]) {
                const px = s.x - ropeX(0, f)
                if (!edge.some(r => px >= r[0] && px <= r[1])) continue
                const place = { monitor: m.name, kind: "bar", x: px / m.width }
                out.push({ value: { px: px, flipped: f, depth: depth(room), place: place }, weight: s.weight })
            }
        }
        return out
    }

    function windowOptions(m, size) {
        const out = []
        for (const w of HyprState.windows) {
            if (w.monitor !== m.name || !Placement.fits(w)) continue
            const room = w.height - size - 10
            const px = Placement.pickIn(Placement.windowRanges(m, w, "top"))
            if (room < GolemConfig.rappelMinPx / 2 || px === null) continue
            const place = { monitor: m.name, kind: "top", address: w.address, offset: px - w.x, geom: [w.x, w.y, w.width, w.height] }
            out.push({ value: { px: px, flipped: Math.random() < 0.5, depth: depth(room), place: place }, weight: 1 })
        }
        return out
    }

    function rappelPlan(name) {
        const m = HyprState.monitors[name]
        if (!m || m.fullscreen || m.special) return null
        const size = Frame.size * Frame.pixel
        const bar = barOptions(m, size)
        const options = bar.length ? bar : windowOptions(m, size)
        return options.length ? Placement.weighted(options) : null
    }

    // rappelling
    function rappel(forced) {
        if (!forced && !GolemConfig.rappelEnabled) return false
        if (Brain.phase !== "" || Brain.asleep || !Brain.active) return false
        const side = Object.keys(HyprState.monitors).filter(n => n !== HyprState.mainMonitor && Placement.isEligible(n))
        const order = side.indexOf(GolemState.monitor) >= 0 ? [GolemState.monitor] : side.sort(() => Math.random() - 0.5)
        for (const name of order) {
            const plan = rappelPlan(name)
            if (!plan) continue
            if (GolemState.monitor === name && GolemState.kind === plan.place.kind && Math.abs(GolemState.px - plan.px) < 1) return descend(plan)
            if (!Brain.relocate(plan.place)) return false
            pending = plan
            return true
        }
        return false
    }

    function descend(plan) {
        if (!Brain.claim("rappel")) return false
        GolemState.place = plan.place
        GolemState.px = plan.px
        GolemState.flipped = plan.flipped
        const m = HyprState.monitors[plan.place.monitor]
        const topRow = plan.place.kind === "bar" || (m && GolemState.py - m.barEdge <= GolemConfig.rappelTopRowPx)
        GolemState.ropeTop = topRow ? 0 : GolemState.py
        activity = "rappel"
        GolemState.hang = seatTop
        GolemState.play("rappel")
        slide(plan.depth, GolemConfig.rappelSpeed)
        return true
    }

    function climb() {
        if (activity !== "rappel") return
        activity = "climb"
        hangOn.stop()
        GolemState.play("climb")
        slide(seatTop, GolemConfig.rappelClimbSpeed)
    }

    function slide(to, speed) {
        rope.stop()
        rope.from = GolemState.hang
        rope.to = to
        rope.duration = Math.abs(to - GolemState.hang) / speed * 1000
        rope.start()
    }

    Connections {
        target: Brain
        function onArrived() {
            const plan = root.pending
            root.pending = null
            if (plan && GolemState.monitor === plan.place.monitor && GolemState.kind === plan.place.kind) root.descend(plan)
        }
    }

    Connections {
        target: GolemState
        function onAnimFinished(name) {
            if (root.activity === "catch" && name.indexOf("fish_catch") === 0) root.done()
            else if (root.activity === "found" && name === "pebble_found") root.done()
        }
    }

    // fishing timers
    Timer {
        id: fishTimer
        onTriggered: {
            if (Brain.phase === "" && !Brain.asleep && root.fish(false)) return
            fishTimer.interval = Placement.ms(Math.min(120, GolemConfig.fishEveryMinMin * 60), Math.min(300, GolemConfig.fishEveryMaxMin * 60))
            fishTimer.start()
        }
    }

    NumberAnimation {
        id: lower
        target: GolemState
        property: "line"
        from: 0
    }

    Timer {
        id: session
        onTriggered: if (root.activity === "fish") root.reelIn()
    }

    // pebble search
    Timer {
        id: search
        onTriggered: {
            if (root.activity !== "pebble") return
            if (Math.random() < GolemConfig.pebbleFoundChance) {
                root.activity = "found"
                Stash.addPebble()
                GolemState.play("pebble_found")
            } else {
                root.done()
            }
        }
    }

    // rappel timers
    Timer {
        id: rappelTimer
        onTriggered: {
            if (root.rappel(false)) return
            rappelTimer.interval = Placement.ms(Math.min(300, GolemConfig.rappelEveryMinMin * 60), Math.min(900, GolemConfig.rappelEveryMaxMin * 60))
            rappelTimer.start()
        }
    }

    NumberAnimation {
        id: rope
        target: GolemState
        property: "hang"
        onFinished: {
            if (root.activity === "rappel") {
                hangOn.interval = Placement.ms(GolemConfig.rappelHangMinSec, GolemConfig.rappelHangMaxSec)
                hangOn.start()
            } else if (root.activity === "climb") {
                root.activity = ""
                GolemState.hang = 0
                Brain.release()
            }
        }
    }

    Timer {
        id: hangOn
        onTriggered: root.climb()
    }
}
