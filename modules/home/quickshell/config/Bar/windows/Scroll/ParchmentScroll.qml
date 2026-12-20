import QtQuick
import QtQuick.Shapes
import "../../.."

Item {
    id: root

    property real open: 1
    property real feather: 3.5
    readonly property real d: 36
    readonly property real inset: 12
    readonly property real travel: height - d * 2
    readonly property real sheetW: width - inset * 2

    default property alias content: contentArea.data
    signal topRollClicked()

    readonly property real topY: travel * (1 - open)
    readonly property real spin: -(open * travel) / (d / 2) * 180 / Math.PI

    readonly property color shade: Qt.rgba(Style.colPaperDeep.r, Style.colPaperDeep.g, Style.colPaperDeep.b, 0.4)
    readonly property color clear: Qt.rgba(Style.colPaperDeep.r, Style.colPaperDeep.g, Style.colPaperDeep.b, 0)

    readonly property var leftBumps:  [[0, 0], [0.16, -5], [0.3, 2], [0.52, -6], [0.68, 1], [0.86, -4], [1, 0]]
    readonly property var rightBumps: [[0, 0], [0.12, 4], [0.34, -2], [0.47, 5], [0.7, -3], [0.82, 3], [1, 0]]

    function edge(pts, t) {
        for (let i = 1; i < pts.length; i++) {
            if (t <= pts[i][0]) {
                const a = pts[i - 1], b = pts[i]
                const k = (t - a[0]) / (b[0] - a[0])
                return a[1] + (b[1] - a[1]) * (1 - Math.cos(k * Math.PI)) / 2
            }
        }
        return pts[pts.length - 1][1]
    }

    function sheetPath(w, h) {
        let p = ""
        for (let y = 0; y <= h; y += 6)
            p += (y === 0 ? "M " : " L ") + edge(leftBumps, y / h) + " " + y
        p += " L " + edge(leftBumps, 1) + " " + h
        for (let y = h; y >= 0; y -= 6)
            p += " L " + (w + edge(rightBumps, y / h)) + " " + y
        return p + " Z"
    }

    function capsule(w, h) {
        const r = h / 2
        return "M " + r + " 0 L " + (w - r) + " 0 A " + r + " " + r + " 0 0 1 " + (w - r) + " " + h
             + " L " + r + " " + h + " A " + r + " " + r + " 0 0 1 " + r + " 0 Z"
    }

    function spiral(cx, cy, rMax, turns, rot) {
        let p = ""
        const end = turns * Math.PI * 2
        for (let a = 0.8; a <= end; a += 0.18) {
            const r = rMax * a / end
            p += (p === "" ? "M " : " L ") + (cx + r * Math.cos(a + rot)) + " " + (cy + r * Math.sin(a + rot))
        }
        return p
    }

    Item {
        x: root.inset
        width: root.sheetW
        height: root.height - root.d / 2
        clip: true

        Item {
            id: sheet
            width: parent.width
            height: root.travel + root.d
            y: root.topY + root.d / 2

            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeColor: "transparent"
                    fillColor: "transparent"
                    fillGradient: sheetGrad
                    PathSvg { path: root.sheetPath(sheet.width, sheet.height) }
                }
            }
            LinearGradient {
                id: sheetGrad
                readonly property real f: root.feather / sheet.width
                readonly property real lit: 6 / sheet.width
                readonly property real mid: 1 - 20 / sheet.width
                readonly property real shd: 1 - 7 / sheet.width
                x1: -6; y1: 0; x2: sheet.width + 6; y2: 0
                GradientStop { position: 0.0;                         color: Style.colPaperLight }
                GradientStop { position: sheetGrad.lit - sheetGrad.f; color: Style.colPaperLight }
                GradientStop { position: sheetGrad.lit + sheetGrad.f; color: Style.colPaper }
                GradientStop { position: sheetGrad.mid - sheetGrad.f; color: Style.colPaper }
                GradientStop { position: sheetGrad.mid + sheetGrad.f; color: Style.colPaperWarm }
                GradientStop { position: sheetGrad.shd - sheetGrad.f; color: Style.colPaperWarm }
                GradientStop { position: sheetGrad.shd + sheetGrad.f; color: Style.colPaperShade }
                GradientStop { position: 1.0;                         color: Style.colPaperShade }
            }

            Item {
                id: contentArea
                anchors.fill: parent
                anchors.topMargin: root.d / 2
                anchors.bottomMargin: root.d / 2
            }
        }

        Rectangle {
            width: parent.width
            y: root.topY + root.d - 2
            height: 10
            gradient: Gradient {
                GradientStop { position: 0.0; color: root.shade }
                GradientStop { position: 0.6 - root.feather / 20; color: root.shade }
                GradientStop { position: 0.6 + root.feather / 20; color: root.clear }
                GradientStop { position: 1.0; color: root.clear }
            }
        }

        Rectangle {
            width: parent.width
            y: parent.height - Math.min(12, root.travel * root.open)
            height: 12
            gradient: Gradient {
                GradientStop { position: 0.0; color: root.clear }
                GradientStop { position: 0.45 - root.feather / 24; color: root.clear }
                GradientStop { position: 0.45 + root.feather / 24; color: root.shade }
                GradientStop { position: 1.0; color: root.shade }
            }
        }
    }

    component Roll: Item {
        id: roll
        property bool spiralLeft: true
        property real turn: 0
        width: root.width
        height: root.d

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: "transparent"
                fillColor: "transparent"
                fillGradient: rollGrad
                PathSvg { path: root.capsule(roll.width, roll.height) }
            }
        }
        LinearGradient {
            id: rollGrad
            readonly property real f: root.feather / roll.height / 2
            x1: 0; y1: 0; x2: 0; y2: roll.height
            GradientStop { position: 0.0;               color: Style.colPaper }
            GradientStop { position: 0.12 - rollGrad.f; color: Style.colPaper }
            GradientStop { position: 0.12 + rollGrad.f; color: Style.colPaperLight }
            GradientStop { position: 0.36 - rollGrad.f; color: Style.colPaperLight }
            GradientStop { position: 0.36 + rollGrad.f; color: Style.colPaper }
            GradientStop { position: 0.58 - rollGrad.f; color: Style.colPaper }
            GradientStop { position: 0.58 + rollGrad.f; color: Style.colPaperWarm }
            GradientStop { position: 0.78 - rollGrad.f; color: Style.colPaperWarm }
            GradientStop { position: 0.78 + rollGrad.f; color: Style.colPaperShade }
            GradientStop { position: 0.92 - rollGrad.f; color: Style.colPaperShade }
            GradientStop { position: 0.92 + rollGrad.f; color: Style.colPaperDeep }
            GradientStop { position: 1.0;               color: Style.colPaperDeep }
        }

        Item {
            id: endFace
            width: root.d + 6
            height: root.d + 6
            anchors.verticalCenter: parent.verticalCenter
            x: roll.spiralLeft ? -3 : roll.width - width + 3

            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeColor: "transparent"
                    fillColor: Style.colPaper
                    PathSvg {
                        path: {
                            const r = endFace.width / 2
                            return "M 0 " + r + " A " + r + " " + r + " 0 1 1 " + (r * 2) + " " + r
                                 + " A " + r + " " + r + " 0 1 1 0 " + r + " Z"
                        }
                    }
                }
                ShapePath {
                    strokeColor: "transparent"
                    fillColor: Style.colPaperWarm
                    PathSvg {
                        path: {
                            const r = endFace.width / 2
                            return "M 0 " + r + " A " + r + " " + r + " 0 0 0 " + (r * 2) + " " + r
                                 + " A " + (r * 1.15) + " " + (r * 0.75) + " 0 0 1 0 " + r + " Z"
                        }
                    }
                }
                ShapePath {
                    strokeColor: Style.colPaperDeep
                    strokeWidth: 2.2
                    fillColor: "transparent"
                    capStyle: ShapePath.RoundCap
                    joinStyle: ShapePath.RoundJoin
                    PathSvg {
                        path: root.spiral(endFace.width / 2, endFace.height / 2, endFace.width / 2 - 5, 2.6,
                                          roll.turn * Math.PI / 180)
                    }
                }
            }
        }
    }

    Roll {
        y: root.height - root.d
        spiralLeft: false
    }

    Roll {
        y: root.topY
        spiralLeft: true
        turn: root.spin

        HoverHandler { cursorShape: Qt.PointingHandCursor }
        TapHandler { onTapped: root.topRollClicked() }
    }
}
