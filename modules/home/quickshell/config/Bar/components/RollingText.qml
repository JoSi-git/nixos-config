pragma ComponentBehavior: Bound
import QtQuick

// Odometer-style text: digits roll vertically to their new value, every other
// character is drawn as-is. Cells are addressed by index and persist, so an
// updating string animates instead of being rebuilt.
Item {
    id: root

    property string text:      ""
    property int    cellCount: 12
    property int    duration:  320
    property color  color:     "white"
    property font   font

    implicitWidth:  cellRow.implicitWidth
    implicitHeight: metrics.height

    FontMetrics { id: metrics; font: root.font }

    // widest digit, so a cell keeps its size while its value changes
    readonly property real digitWidth: {
        const _ = metrics.font
        let w = 0
        for (let i = 0; i < 10; i++) w = Math.max(w, metrics.advanceWidth(String(i)))
        return Math.ceil(w)
    }

    Row {
        id: cellRow
        height: root.height

        Repeater {
            model: root.cellCount

            delegate: Item {
                id: cell

                required property int index

                readonly property string ch: root.text.charAt(cell.index)

                // the glyph being rendered: holds the last non-empty character
                // so a cell slides out instead of blinking away
                property string shown: ""
                readonly property bool isDigit: cell.shown >= "0" && cell.shown <= "9"
                readonly property real fullWidth: cell.isDigit
                    ? root.digitWidth
                    : (cell.shown === "" ? 0 : Math.ceil(metrics.advanceWidth(cell.shown)))

                // 0-9 followed by a repeated 0, so 9 -> 0 keeps rolling in the
                // same direction instead of spinning back up
                property int  slot:     0
                property bool animated: true
                property bool ready:    false

                height: cellRow.height
                width:  cell.ch === "" ? 0 : cell.fullWidth
                clip:   true

                Behavior on width {
                    NumberAnimation { duration: root.duration; easing.type: Easing.OutCubic }
                }
                Behavior on slot {
                    enabled: cell.ready && cell.animated
                    NumberAnimation { duration: root.duration; easing.type: Easing.OutCubic }
                }

                function roll() {
                    const target = parseInt(cell.shown)
                    const from   = cell.slot % 10
                    if (isNaN(target) || target === from) return
                    if (target < from) {
                        cell.slot = 10          // roll across the repeated zero
                        wrapBack.restart()
                    } else {
                        cell.slot = target
                    }
                }

                onChChanged:    if (cell.ch !== "") cell.shown = cell.ch
                onShownChanged: if (cell.ready && cell.isDigit) cell.roll()

                // the first value is placed, not rolled: animating it here
                // would be cut short by the rest of the component loading
                Component.onCompleted: {
                    cell.shown = cell.ch
                    cell.slot  = cell.isDigit ? parseInt(cell.shown) : 0
                    cell.ready = true
                }

                Timer {
                    id: wrapBack
                    interval: root.duration + 30
                    onTriggered: {
                        cell.animated = false
                        cell.slot     = 0
                        cell.animated = true
                        cell.roll()
                    }
                }

                Column {
                    visible: cell.isDigit
                    y: -cell.slot * cellRow.height

                    Repeater {
                        model: 11
                        delegate: Text {
                            required property int index
                            width:  root.digitWidth
                            height: cellRow.height
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment:   Text.AlignVCenter
                            text:  index % 10
                            font:  root.font
                            color: root.color
                        }
                    }
                }

                Text {
                    visible: !cell.isDigit
                    width:   cell.fullWidth
                    height:  cellRow.height
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment:   Text.AlignVCenter
                    text:  cell.shown
                    font:  root.font
                    color: root.color
                }
            }
        }
    }
}
