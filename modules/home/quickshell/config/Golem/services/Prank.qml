pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import ".."

Singleton {
    id: root

    property string mode: ""
    property string step: ""
    property string forced: ""
    property real lastRun: Date.now()
    property var last: null
    property real stillSince: 0
    property var warps: []
    property int dir: 1
    property real drop: 0
    property int wiggles: 0
    property bool spent: false
    property var plan: null

    readonly property var mon: Frame.mon
    readonly property real pixel: Frame.pixel
    readonly property var hand: Frame.points.cursorHand || ({ x: 11, y: 18 })
    readonly property var line: Frame.points.fishLine || ({ x: 1, fromY: 39 })
    readonly property bool enabled: GolemConfig.prankEnabled || GolemConfig.cursorFishEnabled
    readonly property bool watching: step === "" && enabled && Brain.active && !Brain.asleep
    readonly property bool tracking: ["travel", "sneak", "lower", "hook", "reel", "wiggle", "drop", "carry"].indexOf(step) >= 0
    readonly property bool holding: ["hook", "reel", "wiggle", "drop", "carry"].indexOf(step) >= 0

    // geometry
    function facing(d) {
        return (d > 0) === GolemConfig.walkFacesLeft
    }

    function lineTop() {
        return GolemState.py + (line.fromY - Frame.seatY) * pixel
    }

    function hookDx(flipped) {
        const h = GolemConfig.hook
        return (flipped ? 1 : -1) * (h.lineCol - h.point.x) * pixel
    }

    function hookDy() {
        return (GolemConfig.hook.point.y + 0.5) * pixel
    }

    function target() {
        if (mode === "carry") return [Frame.pointX(GolemState.px, GolemState.flipped, hand.x), Frame.pointY(GolemState.py, hand.y)]
        const x = Frame.pointX(GolemState.px, GolemState.flipped, line.x) + hookDx(GolemState.flipped)
        const y = lineTop() + GolemState.line + drop + hookDy()
        if (step !== "wiggle") return [x, y]
        const j = wiggles % 2 ? 1 : -1
        return [x + j * 3, y + j * 4]
    }

    // cursor
    function warp() {
        const t = target()
        const x = Math.round(mon.x + t[0])
        const y = Math.round(mon.y + t[1])
        Hyprland.dispatch("hl.dsp.cursor.move({ x = " + x + ", y = " + y + " })")
        warps = warps.concat([[x, y]]).slice(-6)
    }

    function moved(c) {
        if (!holding) return Math.abs(c.x - last.x) > 3 || Math.abs(c.y - last.y) > 3
        return warps.every(w => Math.abs(w[0] - c.x) > 3 || Math.abs(w[1] - c.y) > 3)
    }

    // planning
    function rangeAt(lx) {
        return Placement.walkRanges(GolemState.place).find(r => lx >= r[0] && lx <= r[1]) || null
    }

    function base() {
        const p = GolemState.place
        return mon && !mon.fullscreen && Brain.phase === "" && !Brain.asleep && p ? p : null
    }

    function carryPlan(lx, ly) {
        const p = base()
        if (!GolemConfig.prankEnabled || !p || ["bar", "top", "floor"].indexOf(p.kind) < 0) return null
        if (Math.abs(ly - GolemState.py) > GolemConfig.prankMaxDist) return null
        const range = rangeAt(lx)
        if (!range) return null
        const d = range[1] - lx >= lx - range[0] ? 1 : -1
        return { mode: "carry", dir: d, px: GolemState.px + lx - Frame.pointX(GolemState.px, facing(d), hand.x) }
    }

    function monitorAt(c) {
        return Object.values(HyprState.monitors).find(m => c.x >= m.x && c.y >= m.y && c.x < m.x + m.width && c.y < m.y + m.height) || null
    }

    function fishPlan(c) {
        if (!GolemConfig.cursorFishEnabled || Brain.phase !== "" || Brain.asleep) return null
        const m = monitorAt(c)
        if (!m || !Placement.isEligible(m.name)) return null
        const lx = c.x - m.x
        const ly = c.y - m.y
        const drop = (line.fromY - Frame.seatY) * pixel
        const margin = GolemConfig.windowMargin
        const edges = [{ kind: "bar", y: m.barEdge, ranges: [[margin, m.width - margin]] }]
        for (const w of HyprState.windows) {
            if (w.monitor !== m.name || w.y >= ly || lx < w.x || lx > w.x + w.width || !Placement.fits(w)) continue
            edges.push({ kind: "top", y: w.y, w: w, ranges: Placement.unblocked([[w.x + margin, w.x + w.width - margin]], m.name, w.y, w.address) })
        }
        const found = edges
            .map(e => Object.assign(e, { depth: ly - e.y - drop - hookDy() }))
            .filter(e => e.depth >= GolemConfig.cursorFishMinDepth)
            .sort((a, b) => a.depth - b.depth)
        for (const e of found) {
            for (const f of [Math.random() < 0.5, true, false]) {
                const px = lx - Frame.pointX(0, f, line.x) - hookDx(f)
                if (!e.ranges.some(r => px >= r[0] && px <= r[1])) continue
                const place = e.kind === "bar"
                    ? { monitor: m.name, kind: "bar", x: px / m.width }
                    : { monitor: m.name, kind: "top", address: e.w.address, offset: px - e.w.x, geom: [e.w.x, e.w.y, e.w.width, e.w.height] }
                return { mode: "fish", flipped: f, px: px, depth: e.depth, place: place }
            }
        }
        return null
    }

    function samePlace(a, b) {
        return a && b && a.monitor === b.monitor && a.kind === b.kind && (a.kind === "bar" || a.address === b.address)
    }

    // trigger
    function onCursor(c) {
        if (tracking) {
            if (moved(c)) abort(holding)
            return
        }
        const now = Date.now()
        if (!last || Math.abs(c.x - last.x) > 1 || Math.abs(c.y - last.y) > 1) {
            last = c
            stillSince = now
            spent = false
            return
        }
        if (step !== "" || spent) return
        const idle = now - stillSince
        if (Brain.phase === "fish" && Hobbies.activity === "fish") {
            if (GolemConfig.cursorFishEnabled && idle >= GolemConfig.cursorBiteIdleSec * 1000) bite(c)
            return
        }
        if (forced !== "carry" && idle >= GolemConfig.cursorFishIdleSec * 1000) {
            const fish = fishPlan(c)
            if (fish) {
                start(fish)
                return
            }
        }
        if (forced === "fish" || idle < GolemConfig.prankStillSec * 1000) return
        if (!forced && (now - lastRun < GolemConfig.prankCooldownMin * 60000 || Math.random() > GolemConfig.prankChance)) return
        if (!mon) return
        const lx = c.x - mon.x
        const ly = c.y - mon.y
        if (lx < 0 || ly < 0 || lx >= mon.width || ly >= mon.height) return
        const carry = carryPlan(lx, ly)
        if (carry) start(carry)
    }

    // sequence
    function start(plan) {
        if (plan.place && !samePlace(plan.place, GolemState.place)) {
            if (!Brain.relocate(plan.place)) return
            root.plan = plan
            mode = plan.mode
            step = "travel"
            return
        }
        if (!Brain.claim("prank")) return
        mode = plan.mode
        dir = plan.dir || 1
        warps = []
        drop = 0
        GolemState.line = 0
        step = "sneak"
        sneak.stop()
        if (Math.abs(plan.px - GolemState.px) < 1) {
            arrived(plan)
            return
        }
        GolemState.flipped = facing(plan.px >= GolemState.px ? 1 : -1)
        GolemState.play("sneak")
        sneak.plan = plan
        sneak.from = GolemState.px
        sneak.to = plan.px
        sneak.duration = Math.max(200, Math.abs(plan.px - GolemState.px) / GolemConfig.prankSneakSpeed * 1000)
        sneak.start()
    }

    function arrived(plan) {
        if (mode === "carry") {
            step = "grab"
            GolemState.flipped = facing(dir)
            GolemState.play("hop")
            warp()
            return
        }
        step = "lower"
        GolemState.flipped = plan.flipped
        GolemState.play("fish")
        reel.from = 0
        reel.to = plan.depth
        reel.duration = plan.depth / GolemConfig.fishLineSpeed * 1000
        reel.start()
    }

    function bite(c) {
        const t = target()
        if (Math.hypot(c.x - (mon.x + t[0]), c.y - (mon.y + t[1])) > GolemConfig.cursorBiteRadius) return
        Hobbies.handOver()
        Brain.phase = "prank"
        mode = "fish"
        warps = []
        drop = 0
        hooked()
    }

    function carry() {
        const range = rangeAt(GolemState.px) || [GolemState.px, GolemState.px]
        const room = dir > 0 ? range[1] - GolemState.px : GolemState.px - range[0]
        const dist = Math.max(0, Math.min(room, Placement.between(GolemConfig.prankCarryMinPx, GolemConfig.prankCarryMaxPx)))
        step = "carry"
        GolemState.play("carry")
        haul.from = GolemState.px
        haul.to = GolemState.px + dir * dist
        haul.duration = Math.max(300, dist / GolemConfig.prankCarrySpeed * 1000)
        haul.start()
        follow.start()
    }

    function hooked() {
        step = "hook"
        warp()
        pause.start()
    }

    function pull() {
        step = "reel"
        reel.from = GolemState.line
        reel.to = GolemConfig.cursorFishTopPx
        reel.duration = Math.max(300, (GolemState.line - GolemConfig.cursorFishTopPx) / GolemConfig.cursorFishReelSpeed * 1000)
        reel.start()
        follow.start()
    }

    function wiggle() {
        step = "wiggle"
        wiggles = 0
        shake.start()
    }

    function letGo() {
        shake.stop()
        step = "drop"
        drop = 0
        fall.start()
    }

    function release() {
        follow.stop()
        GolemState.line = 0
        drop = 0
        step = "release"
        GolemState.play("hop")
    }

    function finish() {
        if (mode === "fish") {
            spent = true
            if (warps.length) {
                const w = warps[warps.length - 1]
                last = { x: w[0], y: w[1] }
                stillSince = Date.now()
            }
        } else {
            lastRun = Date.now()
        }
        warps = []
        step = ""
        mode = ""
        forced = ""
        plan = null
        GolemState.line = 0
        Brain.walked()
    }

    // teardown
    function stopAll() {
        sneak.stop()
        haul.stop()
        reel.stop()
        fall.stop()
        shake.stop()
        pause.stop()
        follow.stop()
        warps = []
        drop = 0
    }

    function abort(scared) {
        stopAll()
        GolemState.line = 0
        if (step === "travel") {
            step = ""
            mode = ""
            forced = ""
            plan = null
            return
        }
        if (!scared) {
            finish()
            return
        }
        step = "shock"
        GolemState.play("shock")
    }

    function cancel() {
        stopAll()
        GolemState.line = 0
        step = ""
        mode = ""
        forced = ""
        plan = null
    }

    function arm(kind) {
        forced = kind
        spent = false
    }

    Connections {
        target: Brain
        function onArrived() {
            if (root.step !== "travel" || !root.plan) return
            const p = root.plan
            root.step = ""
            if (!Brain.claim("prank")) {
                root.cancel()
                return
            }
            root.step = "sneak"
            root.arrived(p)
        }
    }

    Connections {
        target: GolemState
        function onAnimFinished(name) {
            if (name === "hop" && root.step === "grab") root.carry()
            else if (name === "hop" && root.step === "release") root.finish()
            else if (name === "shock" && root.step === "shock") root.finish()
        }
    }

    // motion
    NumberAnimation {
        id: sneak
        property var plan: null
        target: GolemState
        property: "px"
        onFinished: if (root.step === "sneak") root.arrived(plan)
    }

    NumberAnimation {
        id: haul
        target: GolemState
        property: "px"
        onFinished: if (root.step === "carry") root.release()
    }

    NumberAnimation {
        id: reel
        target: GolemState
        property: "line"
        onFinished: {
            if (root.step === "lower") root.hooked()
            else if (root.step === "reel") root.wiggle()
        }
    }

    NumberAnimation {
        id: fall
        target: root
        property: "drop"
        from: 0
        to: GolemConfig.cursorFishDropPx
        duration: 350
        easing.type: Easing.InQuad
        onFinished: if (root.step === "drop") root.release()
    }

    // pacing
    Timer {
        id: pause
        interval: 500
        onTriggered: if (root.step === "hook") root.pull()
    }

    Timer {
        id: shake
        interval: 120
        repeat: true
        onTriggered: {
            root.wiggles++
            if (root.wiggles > 8) root.letGo()
        }
    }

    Timer {
        id: follow
        interval: GolemConfig.prankFollowMs
        repeat: true
        onTriggered: if (root.holding) root.warp()
    }

    // cursor polling
    Timer {
        interval: root.tracking ? 150 : GolemConfig.prankPollSec * 1000
        repeat: true
        running: root.tracking || root.watching
        onTriggered: if (!poll.running) poll.running = true
    }

    Process {
        id: poll
        command: ["hyprctl", "-j", "cursorpos"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.onCursor(JSON.parse(this.text))
                } catch (e) {}
            }
        }
    }
}
