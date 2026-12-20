pragma ComponentBehavior: Bound
import QtQuick

Item {
    id: root

    property string text:      ""
    property int    cellCount: 12
    property int    duration:  260
    property color  color:     "white"
    property font   font

    property var rolling: []

    readonly property string staticText: {
        let out = ""
        for (let i = 0; i < root.text.length; i++)
            out += root.rolling[i] ? " " : root.text.charAt(i)
        return out
    }

    implicitWidth:  staticLabel.implicitWidth
    implicitHeight: metrics.height

    FontMetrics { id: metrics; font: root.font }

    function setRolling(i, on) {
        const r = root.rolling.slice()
        r[i] = on
        root.rolling = r
    }

    Text {
        id: staticLabel
        height: root.height
        verticalAlignment: Text.AlignVCenter
        text:  root.staticText
        font:  root.font
        renderType: Text.NativeRendering
        color: root.color
    }

    Repeater {
        model: root.cellCount

        delegate: Item {
            id: cell

            required property int index

            readonly property string ch: root.text.charAt(cell.index)

            property string cur:  ""
            property string prev: ""
            property real   progress: 1
            property bool   ready: false

            x:       metrics.advanceWidth(root.text.substring(0, cell.index))
            width:   metrics.advanceWidth(cell.cur)
            height:  root.height
            clip:    true
            visible: slide.running

            NumberAnimation {
                id: slide
                target: cell
                property: "progress"
                from: 0
                to: 1
                duration: root.duration
                easing.type: Easing.OutCubic
                onRunningChanged: root.setRolling(cell.index, slide.running)
            }

            onChChanged: {
                if (cell.ch === cell.cur) return
                if (!cell.ready || cell.cur === "" || cell.ch === "") {
                    slide.stop()
                    cell.cur = cell.ch
                    return
                }
                cell.prev = cell.cur
                cell.cur  = cell.ch
                slide.restart()
            }

            Component.onCompleted: {
                cell.cur   = cell.ch
                cell.ready = true
            }

            Text {
                width:  cell.width
                height: root.height
                y:      Math.round(-cell.progress * root.height)
                verticalAlignment: Text.AlignVCenter
                text:  cell.prev
                font:  root.font
                renderType: Text.NativeRendering
                color: root.color
            }

            Text {
                width:  cell.width
                height: root.height
                y:      Math.round((1 - cell.progress) * root.height)
                verticalAlignment: Text.AlignVCenter
                text:  cell.cur
                font:  root.font
                renderType: Text.NativeRendering
                color: root.color
            }
        }
    }
}
