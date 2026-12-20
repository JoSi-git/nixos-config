pragma Singleton
import QtQuick
import Quickshell
import ".."

Singleton {
    // monitors
    function eligible() {
        return Object.values(HyprState.monitors).filter(m => !m.fullscreen).map(m => m.name)
    }

    function isEligible(name) {
        return eligible().indexOf(name) >= 0
    }

    function weightOf(name) {
        return name === HyprState.mainMonitor ? GolemConfig.mainWeight : GolemConfig.sideWeight
    }

    function pickMonitor(exclude) {
        const pool = eligible().filter(n => n !== exclude)
        if (pool.length === 0) return isEligible(exclude) ? exclude : ""
        return weighted(pool.map(n => ({ value: n, weight: weightOf(n) })))
    }

    function weighted(items) {
        const total = items.reduce((s, i) => s + i.weight, 0)
        let r = Math.random() * total
        for (const i of items) {
            r -= i.weight
            if (r < 0) return i.value
        }
        return items.length ? items[items.length - 1].value : null
    }

    // place kinds
    function isPeek(kind) {
        return kind === "bottom" || kind === "floorpeek"
    }

    function onWindow(kind) {
        return kind === "top" || kind === "bottom"
    }

    // edge ranges
    function floorRanges(m) {
        return [[GolemConfig.windowMargin, m.width - GolemConfig.windowMargin]].filter(r => r[1] > r[0])
    }

    function fits(w) {
        return w.width >= GolemConfig.minWindowWidth && w.height >= GolemConfig.minWindowHeight
    }

    function barRanges(m) {
        const mid = m.width / 2
        return [
            [GolemConfig.barAvoidLeft, mid - GolemConfig.barAvoidCenter],
            [mid + GolemConfig.barAvoidCenter, m.width - GolemConfig.barAvoidRight]
        ].filter(r => r[1] > r[0])
    }

    function clip(ranges, lo, hi) {
        return ranges.map(r => [Math.max(r[0], lo), Math.min(r[1], hi)]).filter(r => r[1] > r[0])
    }

    function subtract(ranges, lo, hi) {
        const out = []
        for (const r of ranges) {
            if (hi <= r[0] || lo >= r[1]) {
                out.push(r)
                continue
            }
            if (lo > r[0]) out.push([r[0], lo])
            if (hi < r[1]) out.push([hi, r[1]])
        }
        return out
    }

    function unblocked(ranges, monitor, edgeY, self) {
        const half = 20 * GolemConfig.pixelScale
        const top = edgeY - 40 * GolemConfig.pixelScale
        const bottom = edgeY + 8 * GolemConfig.pixelScale
        let out = ranges
        for (const w of HyprState.windows) {
            if (w.monitor !== monitor || !w.floating || w.address === self) continue
            if (w.y >= bottom || w.y + w.height <= top) continue
            out = subtract(out, w.x - half, w.x + w.width + half)
        }
        return out.filter(r => r[1] - r[0] > 1)
    }

    function pickIn(ranges) {
        const total = ranges.reduce((s, r) => s + r[1] - r[0], 0)
        if (total <= 0) return null
        let r = Math.random() * total
        for (const range of ranges) {
            if (r < range[1] - range[0]) return range[0] + r
            r -= range[1] - range[0]
        }
        return ranges[0][0]
    }

    function windowRanges(m, w, kind) {
        const lo = w.x + GolemConfig.windowMargin
        const hi = w.x + w.width - GolemConfig.windowMargin
        const underBar = kind === "top" && w.y < m.barEdge + 40
        const ranges = underBar ? clip(barRanges(m), lo, hi) : [[lo, hi]].filter(r => r[1] > r[0])
        return unblocked(ranges, m.name, kind === "top" ? w.y : w.y + w.height, w.address)
    }

    // picking
    function candidates(monitor) {
        const m = HyprState.monitors[monitor]
        if (!m) return []
        const out = []
        const bar = barRanges(m)
        if (bar.length) out.push({ weight: GolemConfig.weightBar, value: { kind: "bar", ranges: bar } })
        const floor = unblocked(floorRanges(m), monitor, m.height, "")
        if (floor.length) {
            out.push({ weight: GolemConfig.weightFloor, value: { kind: "floor", ranges: floor } })
            out.push({ weight: GolemConfig.weightFloorPeek, value: { kind: "floorpeek", ranges: floor } })
        }
        const wins = HyprState.windows.filter(w => w.monitor === monitor && fits(w))
        for (const kind of ["top", "bottom"]) {
            const opts = wins.map(w => ({ w: w, ranges: windowRanges(m, w, kind) })).filter(o => o.ranges.length)
            if (!opts.length) continue
            const weight = kind === "top" ? GolemConfig.weightTop : GolemConfig.weightBottom
            out.push({ weight: weight, value: { kind: kind, options: opts } })
        }
        return out
    }

    function pickPlace(monitor) {
        const m = HyprState.monitors[monitor]
        const c = weighted(candidates(monitor))
        if (!m || !c) return { monitor: monitor, kind: "bar", x: 0.5 }
        if (!onWindow(c.kind)) return { monitor: monitor, kind: c.kind, x: pickIn(c.ranges) / m.width }
        const o = c.options[Math.floor(Math.random() * c.options.length)]
        return {
            monitor: monitor,
            kind: c.kind,
            address: o.w.address,
            offset: pickIn(o.ranges) - o.w.x,
            geom: [o.w.x, o.w.y, o.w.width, o.w.height]
        }
    }

    function walkRanges(place) {
        const m = place ? HyprState.monitors[place.monitor] : null
        if (!m || isPeek(place.kind)) return []
        if (place.kind === "bar") return barRanges(m)
        if (place.kind === "floor") return unblocked(floorRanges(m), m.name, m.height, "")
        const w = HyprState.windowByAddress(place.address)
        return w ? windowRanges(m, w, "top") : []
    }

    // randomness
    function between(min, max) {
        return min + Math.random() * (max - min)
    }

    function ms(minSec, maxSec) {
        return between(minSec, maxSec) * 1000
    }

    function stayMs(monitor) {
        const sec = between(GolemConfig.stayMinSec, GolemConfig.stayMaxSec)
        return sec * 1000 * (monitor === HyprState.mainMonitor ? GolemConfig.mainStayFactor : 1)
    }
}
