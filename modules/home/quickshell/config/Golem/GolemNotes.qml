import QtQuick
import ".."

Item {
    id: root

    property real pixel: 2
    property bool running: false
    property real originX: 0
    property real originY: 0
    property int next: 0
    property int side: 1

    readonly property var shapes: [
        ["..##.", "..#.#", "..#..", "..#..", "###..", "###.."],
        ["..#####", "..#...#", "..#...#", "..#...#", "###.###", "###.###"]
    ]
    readonly property var tints: [Style.colYellow, Style.colPaperLight, Style.colOrange]

    function launch() {
        notes.itemAt(next).launch(side)
        next = (next + 1) % notes.count
        side = -side
    }

    // spawn rhythm
    Timer {
        interval: 650
        repeat: true
        running: root.running
        triggeredOnStart: true
        onTriggered: root.launch()
    }

    // note pool
    Repeater {
        id: notes
        model: 4

        Item {
            id: note

            property var shape: root.shapes[0]
            property color tint: root.tints[0]

            width: shape[0].length * root.pixel
            height: shape.length * root.pixel
            opacity: 0

            function launch(side) {
                shape = root.shapes[Math.floor(Math.random() * root.shapes.length)]
                tint = root.tints[Math.floor(Math.random() * root.tints.length)]
                const startX = root.originX + side * (12 + Math.random() * 6) * root.pixel - width / 2
                const rise = (18 + Math.random() * 8) * root.pixel
                const up = root.originY - rise > 0
                driftX.from = startX
                driftX.to = startX + side * (4 + Math.random() * 6) * root.pixel
                lift.from = root.originY
                lift.to = up ? root.originY - rise : root.originY + rise * 0.6
                fly.restart()
            }

            PixelArt {
                rows: note.shape
                palette: ({ "#": note.tint })
                pixel: root.pixel
            }

            ParallelAnimation {
                id: fly
                NumberAnimation { id: driftX; target: note; property: "x"; duration: 1800 }
                NumberAnimation { id: lift; target: note; property: "y"; duration: 1800; easing.type: Easing.OutQuad }
                SequentialAnimation {
                    NumberAnimation { target: note; property: "opacity"; to: 1; duration: 200 }
                    PauseAnimation { duration: 900 }
                    NumberAnimation { target: note; property: "opacity"; to: 0; duration: 700 }
                }
            }
        }
    }
}
