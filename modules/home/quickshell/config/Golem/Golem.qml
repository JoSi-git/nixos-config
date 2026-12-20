import QtQuick
import Quickshell
import Quickshell.Io
import "services"

Scope {
    id: root

    readonly property var animNames: GolemConfig.anims ? Object.keys(GolemConfig.anims.animations) : []

    function result(ok, why) {
        return ok ? "ok" : why
    }

    Component.onCompleted: Brain.ensureMonitor()

    Variants {
        model: Quickshell.screens
        GolemWindow {}
    }

    IpcHandler {
        target: "golem"

        // visibility
        function toggle(): void { Stash.setShown(!GolemState.shown) }
        function show(): void { Stash.setShown(true) }
        function hide(): void { Stash.setShown(false) }
        function status(): string {
            return JSON.stringify({
                shown: GolemState.shown,
                active: Brain.active,
                monitor: GolemState.monitor,
                place: GolemState.place,
                px: GolemState.px,
                py: GolemState.py,
                anim: GolemState.anim,
                phase: Brain.phase,
                asleep: Brain.asleep,
                hobby: Hobbies.activity,
                prank: Prank.step,
                prankMode: Prank.mode,
                prankArmed: Prank.forced,
                line: GolemState.line,
                hang: GolemState.hang,
                cpu: Sensors.cpu,
                hot: Sensors.hot,
                playing: Sensors.playing,
                monitors: HyprState.monitors,
                windows: HyprState.windows
            })
        }

        // movement
        function reroll(): void { Brain.reroll() }
        function summon(): string { return root.result(Brain.summon(), "focused monitor not available") }
        function shoo(): string { return root.result(Brain.shoo(), "busy") }
        function walk(): string { return root.result(Brain.phase === "" && Brain.walk(), "no room or busy") }
        function place(kind: string): string {
            for (let i = 0; i < 40; i++) {
                const p = Placement.pickPlace(GolemState.monitor)
                if (p.kind === kind) return root.result(Brain.relocate(p), "busy")
            }
            return "no such place"
        }

        // moods
        function sleep(): void { Brain.sleep() }
        function wake(): void { Brain.wake() }
        function dance(): string {
            if (Brain.busy() || Brain.asleep || !Brain.seated) return "busy"
            Brain.dance()
            return "ok"
        }
        function sneeze(): string { return root.result(Brain.sneeze(), "busy") }
        function tickle(): void { Brain.tickle() }

        // hobbies
        function fish(): string { return root.result(Hobbies.fish(true), "needs a free golem on a window top edge") }
        function catchfish(kind: string): string { return root.result(Hobbies.land(kind), "unknown: " + Object.keys(Hobbies.fishTypes).join(" ")) }
        function pebble(): string { return root.result(Hobbies.pebble(), "busy") }
        function rappel(): string { return root.result(Hobbies.rappel(true), "busy or no room on a side monitor") }
        function stash(): string { return JSON.stringify({ pebbles: Stash.pebbles, fish: Stash.fish }) }

        // cursor pranks
        function fishcursor(): string {
            Prank.arm("fish")
            return "armed: keep the mouse still below any edge for " + GolemConfig.cursorFishIdleSec + " s"
        }
        function prank(): string {
            Prank.arm("carry")
            return "armed: keep the mouse still for " + GolemConfig.prankStillSec + " s on his monitor, within " + GolemConfig.prankMaxDist + " px of his edge"
        }

        function disarm(): void { Prank.forced = "" }

        // debugging
        function play(name: string): string {
            if (root.animNames.indexOf(name) < 0) return "unknown: " + name + " (" + root.animNames.join(" ") + ")"
            GolemState.play(name)
            return "ok"
        }
    }
}
