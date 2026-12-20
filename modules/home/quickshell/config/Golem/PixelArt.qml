import QtQuick

Item {
    id: root

    property var rows: []
    property var palette: ({})
    property real pixel: 2
    property bool flipped: false
    readonly property int cols: rows.length ? rows[0].length : 0

    width: cols * pixel
    height: rows.length * pixel

    Repeater {
        model: root.rows.length * root.cols
        Rectangle {
            readonly property int col: index % root.cols
            readonly property int row: Math.floor(index / root.cols)
            readonly property string cell: root.rows[row].charAt(col)
            visible: cell !== "."
            x: (root.flipped ? root.cols - 1 - col : col) * root.pixel
            y: row * root.pixel
            width: root.pixel
            height: root.pixel
            color: root.palette[cell] || "transparent"
        }
    }
}
