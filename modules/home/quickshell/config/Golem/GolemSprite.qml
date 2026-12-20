import QtQuick

Item {
    id: root

    property bool active: true
    property real pixel: 2
    property string anim: "idle"
    property bool flipped: false
    readonly property var spec: GolemConfig.anims
    property int frame: 0
    property bool ended: false
    property int generation: 0
    property real lineLength: 0
    property real ropeLength: 0

    readonly property int frameSize: spec ? spec.frameSize : 40
    readonly property var current: spec ? spec.animations[anim] || null : null
    readonly property int edgeRow: {
        if (!spec) return 39
        if (seated) return spec.seatY
        if (anim === "peek" || anim === "peek_idle") return spec.peekEdgeY
        return spec.anchor.y
    }
    readonly property bool seated: anim === "sit" || anim === "sleep" || anim === "wake" || anim.indexOf("fish") === 0
    readonly property var points: spec && spec.points ? spec.points : ({})
    readonly property bool showLine: anim === "fish" && lineLength > 0 && points.fishLine !== undefined
    readonly property bool showRope: (anim === "rappel" || anim === "climb") && ropeLength > 0 && points.rope !== undefined
    readonly property real anchorX: (spec ? spec.anchor.x : 20) * pixel
    readonly property real edgeOffset: (edgeRow + 1) * pixel
    readonly property bool clipBelowEdge: anim === "peek" || anim === "peek_idle"

    signal finished(string name)

    function column(x) {
        return (flipped ? frameSize - 1 - x : x) * pixel
    }

    function play(name) {
        if (spec && !spec.animations[name]) return false
        anim = name
        frame = 0
        ended = false
        generation++
        return true
    }

    function step() {
        if (!current) return
        if (frame + 1 < current.frames) {
            frame++
            return
        }
        if (current.loop) {
            frame = 0
            return
        }
        const gen = generation
        const next = current.next
        ended = true
        finished(anim)
        if (next && generation === gen) play(next)
    }

    width: frameSize * pixel
    height: (clipBelowEdge ? edgeRow + 1 : frameSize) * pixel
    clip: clipBelowEdge

    onSpecChanged: play(anim)

    // frame clock
    Timer {
        interval: root.current ? root.current.ms : 100
        repeat: true
        running: root.active && root.current !== null && !root.ended
        onTriggered: root.step()
    }

    // fishing line
    Rectangle {
        visible: root.showLine
        x: root.showLine ? root.column(root.points.fishLine.x) : 0
        y: root.showLine ? (root.points.fishLine.fromY + 1) * root.pixel : 0
        width: root.pixel
        height: root.lineLength
        color: "#aaaab4"
    }

    // hook
    PixelArt {
        readonly property var hook: GolemConfig.hook
        visible: root.showLine
        rows: hook.rows
        palette: GolemConfig.metal
        pixel: root.pixel
        flipped: root.flipped
        x: root.showLine ? root.column(root.points.fishLine.x) - (root.flipped ? cols - 1 - hook.lineCol : hook.lineCol) * root.pixel : 0
        y: root.showLine ? (root.points.fishLine.fromY + 1) * root.pixel + root.lineLength : 0
    }

    // rope
    Item {
        visible: root.showRope
        x: root.showRope ? root.column(root.points.rope.x) : 0
        y: root.showRope ? root.points.rope.toY * root.pixel - root.ropeLength : 0
        width: root.pixel
        height: root.ropeLength

        Repeater {
            model: root.showRope ? Math.ceil(root.ropeLength / root.pixel) : 0
            Rectangle {
                y: index * root.pixel
                width: root.pixel
                height: Math.min(root.pixel, root.ropeLength - index * root.pixel)
                color: index % 2 ? "#6e5032" : "#96704a"
            }
        }
    }

    // rope anchor
    PixelArt {
        visible: root.showRope
        rows: GolemConfig.anchor.rows
        palette: GolemConfig.metal
        pixel: root.pixel
        x: root.showRope ? root.column(root.points.rope.x) - GolemConfig.anchor.ropeCol * root.pixel : 0
        y: root.showRope ? root.points.rope.toY * root.pixel - root.ropeLength : 0
    }

    // sheet window
    Item {
        width: root.frameSize * root.pixel
        height: root.frameSize * root.pixel
        clip: true
        transform: Scale {
            origin.x: root.anchorX
            xScale: root.flipped ? -1 : 1
        }

        Image {
            source: "assets/golem.png"
            cache: false
            smooth: false
            mipmap: false
            width: sourceSize.width * root.pixel
            height: sourceSize.height * root.pixel
            x: -root.frame * root.frameSize * root.pixel
            y: -(root.current ? root.current.row : 0) * root.frameSize * root.pixel
            visible: root.current !== null
        }
    }
}
