import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: root

    property real targetHeight: 0
    property var levels: Array(13).fill(0)

    readonly property real svgW: 290.18
    readonly property real svgH: 337.02
    readonly property real dpr:  QsWindow.window?.devicePixelRatio ?? 1
    readonly property int  pxH:  Math.round(targetHeight * dpr)
    readonly property int  pxW:  Math.round(pxH * svgW / svgH)

    width:  pxW / dpr
    height: pxH / dpr
    layer.enabled: true
    layer.smooth: false

    Process {
        running: true
        command: ["bash", "-c", "cava -p ${HOME}/.config/quickshell/Bar/assets/cava.ini"]
        stdout: SplitParser {
            splitMarker: "\n"
            onRead: function(line) {
                var p = line.trim().split(";")
                if (p.length >= 13)
                    root.levels = p.slice(0, 13).map(x => Math.min(1, parseInt(x) / 100))
            }
        }
    }

    readonly property real sxP:  pxW / svgW
    readonly property real topY: 62.22 * height / svgH
    readonly property real rowY: (Math.ceil(topY * dpr) + 4.5) / dpr

    readonly property var lefts:  [60.07, 72.18, 85.58,  98.98, 112.38, 125.78, 139.19,
                                   153.34, 167.71, 182.07, 196.44, 210.80, 223.88]
    readonly property var rights: [66.30, 79.38, 93.74, 108.11, 122.47, 136.84, 150.99,
                                   164.40, 177.80, 191.20, 204.60, 218.00, 230.11]

    Image {
        id: organImg
        anchors.fill: parent
        source: "../../assets/pipe_organ_themed.svg"
        fillMode: Image.Stretch
        sourceSize: Qt.size(root.width, root.height)
        smooth: true
    }

    Repeater {
        model: 13
        delegate: Item {
            id: bar
            required property int index
            property real lvl: root.levels[index] ?? 0
            Behavior on lvl { NumberAnimation { duration: 16 } }

            readonly property int pxL: Math.floor(root.lefts[index] * root.sxP)
            readonly property int pxR: Math.ceil(root.rights[index] * root.sxP)

            x:      pxL / root.dpr
            width:  (pxR - pxL) / root.dpr
            y:      root.topY * (1 - lvl)
            height: root.topY * lvl + 1.5
            visible: lvl > 0.005
            clip:   true

            Image {
                x: -bar.x
                y: -bar.y
                width:  root.width
                height: root.height
                source:     organImg.source
                sourceSize: organImg.sourceSize
                fillMode:   Image.Stretch
                smooth:     true
                transform: Scale { origin.y: root.rowY; yScale: 1000 }
            }
        }
    }
}
