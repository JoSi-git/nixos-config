pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import ".."

Singleton {
    id: root

    property string phase: ""
    property var target: null
    property bool asleep: false
    property real tickledAt: 0
    readonly property bool active: GolemState.shown && GolemState.monitor !== ""
    readonly property bool seated: !Placement.isPeek(GolemState.kind)
    readonly property var interruptible: ["dance", "sweat", "fish", "pebble", "rappel"]

    signal arrived()

    // helpers

    function hideNow() {
        leave.stop()
        enter.stop()
        GolemState.alpha = 0
        GolemState.lift = 0
    }

    function hopMs() {
        const hop = GolemConfig.anims ? GolemConfig.anims.animations.hop : null
        return hop ? hop.frames * hop.ms : 560
    }

    // activities
    function busy() {
        return phase !== "" && interruptible.indexOf(phase) < 0
    }

    function endActivity() {
        if (interruptible.indexOf(phase) < 0) return
        danceEnd.stop()
        Hobbies.cancel()
        phase = ""
    }

    function release() {
        phase = ""
        rest()
        resume()
        check()
    }

    function react() {
        if (!active || asleep || !seated || busy() || phase === "rappel") return
        if (Sensors.hot && phase !== "sweat") {
            endActivity()
            stopRoutine()
            phase = "sweat"
            GolemState.play("sweat")
        } else if (phase === "fish" || phase === "pebble" || phase === "rappel") {
            return
        } else if ((phase === "sweat" && !Sensors.hot) || (phase === "dance" && !Sensors.playing)) {
            endActivity()
            rest()
            resume()
        }
    }

    function sneeze() {
        if (!active || phase !== "" || asleep || !seated) return false
        GolemState.play("sneeze")
        const spec = GolemConfig.anims.animations.sneeze
        stand.interval = spec.frames * spec.ms + Placement.ms(GolemConfig.standMinSec, GolemConfig.standMaxSec)
        stand.restart()
        return true
    }

    function tickle() {
        if (!GolemConfig.tickleEnabled || !active || !seated || phase === "rappel") return
        if (phase === "tickle") {
            giggle.stop()
            phase = "tumble"
            GolemState.play("tumble")
            return
        }
        if (Date.now() - tickledAt < GolemConfig.tickleCooldownSec * 1000) return
        if (asleep) {
            wake()
            return
        }
        if (!claim("tickle")) return
        GolemState.play("tickle")
        giggle.interval = Placement.ms(GolemConfig.tickleMinSec, GolemConfig.tickleMaxSec)
        giggle.restart()
    }

    function tickled() {
        tickledAt = Date.now()
        release()
    }

    function claim(name) {
        if (!active || busy() || asleep) return false
        endActivity()
        stopRoutine()
        phase = name
        return true
    }

    function arm(timer, ms) {
        if (timer.running) return
        timer.interval = ms
        timer.start()
    }

    function dance() {
        groove.stop()
        mood.stop()
        drowsy.stop()
        phase = "dance"
        GolemState.play("dance")
        danceEnd.interval = Placement.ms(GolemConfig.danceMinSec, GolemConfig.danceMaxSec)
        danceEnd.restart()
    }

    // routine
    function stopRoutine() {
        groove.stop()
        stay.stop()
        drowsy.stop()
        mood.stop()
        nap.stop()
        stand.stop()
        sneezy.stop()
        giggle.stop()
        walkAnim.stop()
        Hobbies.pause()
    }

    function resume() {
        if (!active || phase !== "" || asleep) return
        arm(stay, Placement.stayMs(GolemState.monitor))
        arm(drowsy, Placement.ms(GolemConfig.sleepAfterMinSec, GolemConfig.sleepAfterMaxSec))
        arm(mood, Placement.ms(GolemConfig.walkEveryMinSec, GolemConfig.walkEveryMaxSec))
        arm(groove, Placement.ms(GolemConfig.danceEveryMinSec, GolemConfig.danceEveryMaxSec))
        Hobbies.arm()
        if (GolemConfig.sneezeEnabled) arm(sneezy, Placement.ms(GolemConfig.sneezeEveryMinMin * 60, GolemConfig.sneezeEveryMaxMin * 60))
        if (Sensors.hot) react()
    }

    function rest() {
        GolemState.play(seated ? "sit" : "peek_idle")
    }

    // places
    function locate(place) {
        const m = place ? HyprState.monitors[place.monitor] : null
        if (!m) return null
        if (place.kind === "bar") return { x: place.x * m.width, y: m.barEdge }
        if (!Placement.onWindow(place.kind)) return { x: place.x * m.width, y: m.height }
        const w = HyprState.windowByAddress(place.address)
        if (!w || w.monitor !== place.monitor || !Placement.fits(w)) return null
        return { x: w.x + place.offset, y: place.kind === "top" ? w.y : w.y + w.height }
    }

    function apply(place) {
        const p = locate(place)
        if (!p) return false
        GolemState.px = p.x
        GolemState.py = p.y
        return true
    }

    function arrive(place) {
        hideNow()
        stopRoutine()
        asleep = false
        GolemState.place = place
        GolemState.monitor = place.monitor
        apply(place)
        GolemState.flipped = Math.random() < 0.5
        const peek = Placement.isPeek(place.kind)
        enterLift.from = peek ? 0 : -GolemConfig.enterLiftPx
        enterLift.duration = peek ? 1 : hopMs() * 0.5
        enterFade.duration = GolemConfig.fadeInMs
        GolemState.lift = enterLift.from
        enter.start()
        phase = "in"
        GolemState.play(peek ? "peek" : "hop")
    }

    function relocate(place) {
        if (busy() || !place || !place.monitor) return false
        endActivity()
        stopRoutine()
        asleep = false
        target = place
        phase = "out"
        const peek = Placement.isPeek(GolemState.kind)
        const ms = peek ? GolemConfig.fadeOutMs : hopMs()
        leaveLift.to = peek ? 0 : -GolemConfig.leaveLiftPx
        leaveLift.duration = ms
        leaveWait.duration = peek ? 0 : ms * 0.4
        leaveFade.duration = peek ? ms : ms * 0.6
        leave.start()
        if (!peek) GolemState.play("hop")
        return true
    }

    function departed() {
        phase = ""
        arrive(locate(target) ? target : Placement.pickPlace(target.monitor))
    }

    function ensureMonitor() {
        const cur = GolemState.monitor
        if (cur && Placement.isEligible(cur)) return
        const next = Placement.pickMonitor(cur)
        phase = ""
        stopRoutine()
        leave.stop()
        Prank.cancel()
        Hobbies.cancel()
        if (!next) {
            hideNow()
            GolemState.monitor = ""
            return
        }
        arrive(Placement.pickPlace(next))
    }

    function moved(p, w) {
        const g = p.geom
        return !g || g[0] !== w.x || g[1] !== w.y || g[2] !== w.width || g[3] !== w.height
    }

    function check() {
        if (!active || busy()) return
        const p = GolemState.place
        if (!p) return
        if (!Placement.onWindow(p.kind)) {
            apply(p)
            return
        }
        const w = HyprState.windowByAddress(p.address)
        if (!HyprState.exists(p.address) || (w && !Placement.fits(w))) {
            endActivity()
            stopRoutine()
            asleep = false
            phase = "shock"
            GolemState.play("shock")
        } else if (!w || moved(p, w)) {
            relocate(Placement.pickPlace(Placement.pickMonitor("")))
        }
    }

    // actions
    function reroll() {
        if (!active) return
        if (!relocate(Placement.pickPlace(Placement.pickMonitor("")))) {
            stay.interval = 5000
            stay.restart()
        }
    }

    function summon() {
        const m = Hyprland.focusedMonitor
        if (!m || !Placement.isEligible(m.name)) return false
        if (!active) arrive(Placement.pickPlace(m.name))
        else relocate(Placement.pickPlace(m.name))
        return true
    }

    function shoo() {
        if (!active || busy()) return false
        const next = Placement.pickMonitor(GolemState.monitor)
        return relocate(Placement.pickPlace(next || GolemState.monitor))
    }

    function sleep() {
        if (!active || busy() || asleep || phase === "rappel") return
        endActivity()
        if (!seated) {
            reroll()
            return
        }
        stopRoutine()
        asleep = true
        GolemState.play("sleep")
        nap.interval = Placement.ms(GolemConfig.napMinSec, GolemConfig.napMaxSec)
        nap.restart()
    }

    function wake() {
        if (!asleep || phase !== "") return
        nap.stop()
        asleep = false
        phase = "wake"
        GolemState.play("wake")
    }

    function click(button) {
        if (!active || busy()) return
        if (phase === "rappel") {
            Hobbies.climb()
            return
        }
        endActivity()
        if (button === Qt.RightButton) {
            sleep()
            return
        }
        if (asleep) {
            wake()
            return
        }
        stopRoutine()
        phase = "poke"
        GolemState.play(seated ? "hop" : "peek")
    }

    function walk() {
        const p = GolemState.place
        const range = Placement.walkRanges(p).find(r => GolemState.px >= r[0] - 1 && GolemState.px <= r[1] + 1)
        if (!range) return false
        const room = [GolemState.px - range[0], range[1] - GolemState.px]
        const dir = room[0] > room[1] ? (Math.random() < 0.7 ? -1 : 1) : (Math.random() < 0.7 ? 1 : -1)
        const dist = Math.min(room[dir < 0 ? 0 : 1], Placement.between(GolemConfig.walkMinPx, GolemConfig.walkMaxPx))
        if (dist < GolemConfig.walkMinPx) return false
        mood.stop()
        stand.stop()
        phase = "walk"
        GolemState.flipped = (dir > 0) === GolemConfig.walkFacesLeft
        GolemState.play("walk")
        walkAnim.from = GolemState.px
        walkAnim.to = GolemState.px + dir * dist
        walkAnim.duration = dist / GolemConfig.walkSpeed * 1000
        walkAnim.start()
        return true
    }

    function walked() {
        const p = Object.assign({}, GolemState.place)
        const m = HyprState.monitors[p.monitor]
        if (!Placement.onWindow(p.kind) && m) p.x = GolemState.px / m.width
        else {
            const w = HyprState.windowByAddress(p.address)
            if (w) p.offset = GolemState.px - w.x
        }
        GolemState.place = p
        phase = ""
        GolemState.play("idle")
        stand.interval = Placement.ms(GolemConfig.standMinSec, GolemConfig.standMaxSec)
        stand.restart()
        check()
    }

    onActiveChanged: {
        if (!active) {
            stopRoutine()
            Prank.cancel()
            Hobbies.cancel()
            if (phase === "prank" || interruptible.indexOf(phase) >= 0) phase = ""
        }
        else resume()
    }

    Connections {
        target: HyprState
        function onMonitorsChanged() {
            root.ensureMonitor()
            root.check()
        }
        function onWindowsChanged() { root.check() }
    }

    Connections {
        target: Sensors
        function onHotChanged() { root.react() }
        function onPlayingChanged() {
            root.react()
            if (Sensors.playing) {
                groove.interval = Placement.ms(GolemConfig.danceStartMinSec, GolemConfig.danceStartMaxSec)
                groove.restart()
            }
        }
    }

    Connections {
        target: GolemState
        function onAnimFinished(name) {
            if ((name === "hop" || name === "peek") && (root.phase === "in" || root.phase === "poke")) {
                const arrived = root.phase === "in"
                root.phase = ""
                if (name === "hop") GolemState.play("sit")
                if (arrived && Sensors.playing) root.arm(groove, Placement.ms(GolemConfig.danceStartMinSec, GolemConfig.danceStartMaxSec))
                root.resume()
                if (arrived) root.arrived()
                root.check()
            } else if (name === "wake" && root.phase === "wake") {
                root.phase = ""
                root.resume()
                root.check()
            } else if (name === "tumble" && root.phase === "tumble") {
                root.tickled()
            } else if (name === "shock" && root.phase === "shock") {
                root.phase = ""
                root.relocate(Placement.pickPlace(Placement.pickMonitor("")))
            }
        }
    }

    // user idle
    IdleMonitor {
        id: idle
        enabled: root.active
        respectInhibitors: true
        timeout: GolemConfig.userIdleSec
        onIsIdleChanged: if (isIdle) root.sleep()
    }

    // timers
    NumberAnimation {
        id: walkAnim
        target: GolemState
        property: "px"
        onFinished: {
            root.walked()
            Hobbies.afterWalk()
        }
    }

    // leave and enter
    ParallelAnimation {
        id: leave
        NumberAnimation { id: leaveLift; target: GolemState; property: "lift"; from: 0; easing.type: Easing.OutQuad }
        SequentialAnimation {
            PauseAnimation { id: leaveWait }
            NumberAnimation { id: leaveFade; target: GolemState; property: "alpha"; to: 0 }
        }
        onFinished: root.departed()
    }

    ParallelAnimation {
        id: enter
        NumberAnimation { id: enterLift; target: GolemState; property: "lift"; to: 0; easing.type: Easing.InQuad }
        NumberAnimation { id: enterFade; target: GolemState; property: "alpha"; from: 0; to: 1 }
    }

    Timer {
        id: groove
        onTriggered: {
            if (root.phase === "" && root.seated && !root.asleep && Sensors.playing && Math.random() < GolemConfig.danceChance) {
                root.dance()
                return
            }
            groove.interval = Placement.ms(GolemConfig.danceEveryMinSec, GolemConfig.danceEveryMaxSec)
            groove.restart()
        }
    }

    Timer {
        id: danceEnd
        onTriggered: {
            root.phase = ""
            root.rest()
            root.resume()
        }
    }

    Timer {
        id: stay
        onTriggered: root.reroll()
    }

    Timer {
        id: drowsy
        onTriggered: {
            if (root.seated && root.phase === "" && GolemState.anim === "sit" && !Sensors.playing) root.sleep()
            else root.arm(drowsy, Placement.ms(GolemConfig.sleepAfterMinSec, GolemConfig.sleepAfterMaxSec))
        }
    }

    Timer {
        id: mood
        onTriggered: {
            if (root.phase === "" && root.seated && Math.random() < GolemConfig.walkChance) {
                if (root.walk()) return
                if (GolemState.anim === "sit") {
                    GolemState.play("idle")
                    stand.interval = Placement.ms(GolemConfig.standMinSec, GolemConfig.standMaxSec)
                    stand.restart()
                    return
                }
            }
            mood.interval = Placement.ms(GolemConfig.walkEveryMinSec, GolemConfig.walkEveryMaxSec)
            mood.restart()
        }
    }

    Timer {
        id: sneezy
        onTriggered: {
            if (!root.sneeze()) root.arm(sneezy, Placement.ms(60, 300))
        }
    }

    Timer {
        id: giggle
        onTriggered: if (root.phase === "tickle") root.tickled()
    }

    Timer {
        id: stand
        onTriggered: {
            if (root.phase === "" && GolemState.anim === "idle") GolemState.play("sit")
            root.resume()
        }
    }

    Timer {
        id: nap
        onTriggered: {
            if (idle.isIdle) nap.restart()
            else root.wake()
        }
    }
}
