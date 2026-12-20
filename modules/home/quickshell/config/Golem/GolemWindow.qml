import QtQuick
import Quickshell
import Quickshell.Wayland
import "services"

PanelWindow {
    id: root

    property var modelData
    property bool mapped: false
    readonly property string name: modelData ? modelData.name : ""
    readonly property bool home: name !== "" && name === GolemState.monitor
    readonly property var mon: HyprState.monitors[name] || null
    readonly property real dpr: modelData ? modelData.devicePixelRatio : 1
    readonly property real pixel: Math.max(1, Math.round(GolemConfig.pixelScale * dpr)) / dpr

    function snap(v) { return Math.round(v * dpr) / dpr }

    screen: modelData
    visible: home && mapped && GolemState.shown && mon !== null && !mon.fullscreen
    color: "transparent"
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    focusable: false
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "quickshell-golem"
    mask: Region { item: golem }

    // map above bar
    Timer {
        running: true
        interval: GolemConfig.mapDelayMs
        onTriggered: root.mapped = true
    }

    // music notes
    GolemNotes {
        pixel: root.pixel
        running: root.visible && GolemState.anim === "dance"
        originX: golem.x + golem.anchorX
        originY: golem.y + 12 * root.pixel
    }

    GolemSprite {
        id: golem
        active: root.visible
        pixel: root.pixel
        x: root.snap(GolemState.px - anchorX)
        opacity: GolemState.alpha
        y: root.snap((GolemState.hang !== 0 ? GolemState.py + GolemState.hang : GolemState.py - edgeOffset) + GolemState.lift)
        lineLength: root.snap(GolemState.line)
        ropeLength: root.snap(GolemState.py + GolemState.hang - GolemState.ropeTop)
        flipped: GolemState.flipped
        Component.onCompleted: play(GolemState.anim)
        onAnimChanged: if (root.home) GolemState.anim = anim
        onFinished: name => { if (root.home) GolemState.animFinished(name) }

        // clicks and tickles
        MouseArea {
            property var swipes: []
            property point lastPos: Qt.point(0, 0)
            property real lastTime: 0
            property bool fastPass: false

            function swipe() {
                const now = Date.now()
                swipes = swipes.filter(t => now - t < GolemConfig.tickleWindowMs).concat([now])
                if (swipes.length >= GolemConfig.tickleSwipes) {
                    swipes = []
                    Brain.tickle()
                }
            }

            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: Qt.PointingHandCursor
            onEntered: {
                fastPass = false
                swipe()
            }
            onExited: swipe()
            onPositionChanged: mouse => {
                const now = Date.now()
                const dt = now - lastTime
                const speed = dt > 0 ? Math.hypot(mouse.x - lastPos.x, mouse.y - lastPos.y) / dt * 1000 : 0
                lastPos = Qt.point(mouse.x, mouse.y)
                lastTime = now
                if (!fastPass && dt > 0 && dt < 100 && speed > GolemConfig.tickleSpeed) {
                    fastPass = true
                    swipe()
                }
            }
            onClicked: mouse => {
                if (mouse.button === Qt.LeftButton) singleClick.restart()
                else Brain.click(mouse.button)
            }
            onDoubleClicked: mouse => {
                if (mouse.button !== Qt.LeftButton) return
                singleClick.stop()
                Brain.shoo()
            }

            // wait for double
            Timer {
                id: singleClick
                interval: Qt.styleHints.mouseDoubleClickInterval
                onTriggered: Brain.click(Qt.LeftButton)
            }
        }

        Connections {
            target: GolemState
            function onPlayRequested(name) { golem.play(name) }
        }
    }
}
