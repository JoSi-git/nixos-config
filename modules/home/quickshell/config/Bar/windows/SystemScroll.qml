pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import "../services"
import "../.."
import "Scroll"

PanelWindow {
    id: root

    readonly property bool shown: SysInfoState.open

    property var targetScreen: Quickshell.screens.length > 0 ? Quickshell.screens[0] : null
    screen: root.targetScreen

    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    visible: root.shown || root.rise > 0

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-scroll"
    WlrLayershell.keyboardFocus: root.shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    mask: Region {
        width: root.shown ? root.width : 0
        height: root.shown ? root.height : 0
    }

    function pickScreen() {
        const want = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : ""
        for (const s of Quickshell.screens) if (s.name === want) { root.targetScreen = s; return }
    }

    onShownChanged: {
        if (!root.shown) {
            showAnim.stop()
            hideAnim.start()
            return
        }
        hideAnim.stop()
        showAnim.start()
        root.pickScreen()
        filter.text = ""
        listView.contentY = 0
        Qt.callLater(() => filter.forceActiveFocus())
    }

    property real rise: 0
    property real openness: 0

    SequentialAnimation {
        id: showAnim
        NumberAnimation { target: root; property: "rise"; to: 1; duration: 320; easing.type: Easing.OutCubic }
        NumberAnimation { target: root; property: "openness"; to: 1; duration: 1000; easing.type: Easing.OutCubic }
    }
    SequentialAnimation {
        id: hideAnim
        NumberAnimation { target: root; property: "openness"; to: 0; duration: 600; easing.type: Easing.InOutCubic }
        NumberAnimation { target: root; property: "rise"; to: 0; duration: 260; easing.type: Easing.InCubic }
    }

    property string fetchText: ""
    property string logoText: ""

    readonly property string hostName: {
        for (const line of root.fetchText.split("\n")) {
            if (line.indexOf(" hname ") < 0) continue
            return line.slice(line.lastIndexOf("│") + 1).trim()
        }
        return "System"
    }

    Process {
        running: root.shown
        command: ["fastfetch", "--logo", "none", "--pipe"]
        stdout: StdioCollector {
            onStreamFinished: {
                const shell = (Quickshell.env("SHELL") || "").split("/").pop()
                const keep = []
                for (let line of this.text.replace(/\s+$/, "").split("\n")) {
                    if (line.indexOf(" term ") >= 0) continue
                    if (line.indexOf(" shell ") >= 0 && shell !== "") {
                        const bar = line.lastIndexOf("│")
                        if (bar >= 0) line = line.slice(0, bar + 1) + "  " + shell
                    }
                    keep.push(line)
                }
                root.fetchText = keep.join("\n")
            }
        }
    }

    FileView {
        path: Quickshell.env("HOME") + "/.config/fastfetch/ascii.txt"
        onLoaded: root.logoText = this.text().replace(/\s+$/, "")
    }

    function inkLine(line) {
        const frame = "─│┌┐└┘├┤┬┴┼╭╮╯╰"
        let out = ""
        let pipes = 0
        let glyphDone = false
        let dot = 0

        for (let i = 0; i < line.length; i++) {
            let c = line.charAt(i)
            const unit = line.charCodeAt(i)
            if (unit >= 0xd800 && unit <= 0xdbff && i + 1 < line.length) {
                c = line.substr(i, 2)
                i++
            }
            let col

            if (frame.indexOf(c) >= 0) {
                if (c === "│") pipes++
                col = Style.colPaperEdge
            } else if (c === "●") {
                col = Style.colInkDots[dot % Style.colInkDots.length]
                dot++
            } else if (pipes >= 2) {
                col = Style.colInk
            } else if (pipes === 1 && c !== " " && !glyphDone) {
                col = Style.colSeal
                glyphDone = true
            } else {
                col = Style.colInkSoft
            }

            out += c === " "
                ? "&nbsp;"
                : "<font color=\"" + col + "\">" + c + "</font>"
        }
        return out
    }

    property var bindGroups: []
    property string query: ""
    property int rawBindCount: 0

    readonly property var modBits: [
        { b: 64, n: "SUPER" }, { b: 4, n: "CTRL" }, { b: 8, n: "ALT" },
        { b: 1,  n: "SHIFT" }, { b: 2, n: "CAPS" }
    ]

    readonly property var keyNames: ({
        "mouse:272": "LMB",  "mouse:273": "RMB",
        "mouse_up":  "Wheel ↑", "mouse_down": "Wheel ↓",
        "left": "←", "down": "↓", "up": "↑", "right": "→",
        "equal": "=", "minus": "-", "bracketleft": "[", "bracketright": "]",
        "escape": "Esc", "tab": "Tab", "space": "Space", "print": "Print",
        "caps_lock": "Caps", "scroll_lock": "ScrLk", "num_lock": "NumLk",
        "xf86audioraisevolume": "Vol +", "xf86audiolowervolume": "Vol −",
        "xf86audiomute": "Mute", "xf86audioplay": "Play", "xf86audiostop": "Stop",
        "xf86audionext": "Next", "xf86audioprev": "Prev",
        "xf86monbrightnessup": "Bright +", "xf86monbrightnessdown": "Bright −"
    })

    readonly property var keyOrder: ["H", "J", "K", "L", "←", "↓", "↑", "→"]

    readonly property var keySets: [
        { keys: ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"], label: "1 – 0" },
        { keys: ["H", "J", "K", "L"], label: "HJKL" },
        { keys: ["←", "↓", "↑", "→"], label: "←↓↑→" }
    ]

    function prettyKey(k) {
        const named = root.keyNames[k.toLowerCase()]
        if (named !== undefined)  return named
        if (/^f\d+$/i.test(k))    return k.toUpperCase()
        if (k.startsWith("XF86")) return k.slice(4)
        if (k.length === 1)       return k.toUpperCase()
        return k
    }

    function keyRank(k) {
        const at = root.keyOrder.indexOf(k)
        return at < 0 ? 100 : at
    }

    function compactKeys(keys) {
        const full = root.keySets.filter(s => s.keys.every(k => keys.indexOf(k) >= 0))
        const out = []
        for (const k of keys) {
            const set = full.find(s => s.keys.indexOf(k) >= 0)
            if (!set) out.push(k)
            else if (out.indexOf(set.label) < 0) out.push(set.label)
        }
        return out
    }

    function modRank(mods) {
        if (mods === "SUPER")         return 0
        if (mods.startsWith("SUPER")) return 1
        if (mods === "")              return 9
        return 5
    }

    function titleCase(mods) {
        return mods.toLowerCase().replace(/\b[a-z]/g, c => c.toUpperCase())
    }

    function parseBinds(out) {
        let list = []
        try { list = JSON.parse(out) } catch (e) { return }
        root.rawBindCount = list.length

        const byDesc = {}
        for (const b of list) {
            if (b.submap !== "") continue

            const mods = root.modBits
                .filter(m => (b.modmask & m.b) !== 0)
                .map(m => m.n)
                .join(" + ")

            let desc = b.has_description && b.description !== "" ? b.description : ""
            if (desc === "" && !b.dispatcher.startsWith("HL.") && b.dispatcher !== "__lua")
                desc = (b.dispatcher + " " + b.arg).trim()
            if (desc === "") continue

            const id = mods + "\u0000" + desc
            if (!byDesc[id]) byDesc[id] = { mods: mods, desc: desc, keys: [] }
            const key = root.prettyKey(b.key)
            if (byDesc[id].keys.indexOf(key) < 0) byDesc[id].keys.push(key)
        }

        const rows = Object.keys(byDesc).map(k => byDesc[k])
        for (const row of rows) {
            const reported = row.keys.slice()
            row.keys.sort((a, b) => {
                const byRank = root.keyRank(a) - root.keyRank(b)
                return byRank !== 0 ? byRank : reported.indexOf(a) - reported.indexOf(b)
            })
            row.keys = root.compactKeys(row.keys)
        }
        rows.sort((a, b) => {
            const ra = root.modRank(a.mods), rb = root.modRank(b.mods)
            if (ra !== rb) return ra - rb
            if (a.mods !== b.mods) return a.mods < b.mods ? -1 : 1
            return a.desc < b.desc ? -1 : 1
        })

        const groups = []
        for (const row of rows) {
            let group = groups.length > 0 ? groups[groups.length - 1] : null
            if (!group || group.mods !== row.mods) {
                group = { mods: row.mods, rows: [] }
                groups.push(group)
            }
            group.rows.push(row)
        }
        root.bindGroups = groups
    }

    readonly property var visibleGroups: {
        const q = root.query.trim().toLowerCase()
        if (q === "") return root.bindGroups
        const out = []
        for (const group of root.bindGroups) {
            const rows = group.rows.filter(r =>
                r.desc.toLowerCase().indexOf(q) >= 0
                || r.keys.join(" ").toLowerCase().indexOf(q) >= 0
                || r.mods.toLowerCase().indexOf(q) >= 0)
            if (rows.length > 0) out.push({ mods: group.mods, rows: rows })
        }
        return out
    }

    readonly property int visibleCount: {
        let n = 0
        for (const group of root.visibleGroups) n += group.rows.length
        return n
    }

    Process {
        running: root.shown
        command: ["hyprctl", "binds", "-j"]
        stdout: StdioCollector { onStreamFinished: root.parseBinds(this.text) }
    }

    readonly property int sheetW:     900
    readonly property int sidePad:    36
    readonly property int vPad:       18
    readonly property int bottomGap:  0
    readonly property int topGap:     72
    readonly property int rowH:       30
    readonly property int groupHeadH: 54
    readonly property int groupGap:   28
    readonly property int colGap:     44

    readonly property real fullListH: {
        let h = 0
        for (const g of root.bindGroups)
            h += root.groupHeadH + 4 + Math.ceil(g.rows.length / 2) * root.rowH
        h += Math.max(0, root.bindGroups.length - 1) * root.groupGap
        return Math.max(h, 60)
    }

    MouseArea {
        anchors.fill: parent
        onClicked: mouse => {
            const p = mapToItem(paper, mouse.x, mouse.y)
            if (p.x < 0 || p.y < 0 || p.x > paper.width || p.y > paper.height)
                SysInfoState.open = false
            else
                filter.forceActiveFocus()
        }
    }

    ParchmentScroll {
        id: paper

        readonly property real wanted: paper.d * 2 + root.vPad * 2 + body.wanted

        width: root.sheetW + paper.inset * 2
        height: Math.min(paper.wanted, root.height - root.topGap - root.bottomGap)
        x: Math.round((root.width - width) / 2)
        y: root.height - root.bottomGap - height + (1 - root.rise) * (paper.d * 2 + root.bottomGap + 12)
        open: root.openness

        onTopRollClicked: SysInfoState.open = false

        Item {
            id: body
            anchors.fill: parent
            anchors.leftMargin: root.sidePad
            anchors.rightMargin: root.sidePad
            anchors.topMargin: root.vPad
            anchors.bottomMargin: root.vPad

            readonly property real wanted: plate.y + plate.height + 26 + searchRow.height + 22 + root.fullListH

            MouseArea { anchors.fill: parent; onClicked: filter.forceActiveFocus() }

            Item {
                id: plate
                anchors.horizontalCenter: parent.horizontalCenter
                y: 12
                width: parent.width - 40
                height: fetchRow.height + 64

                Rectangle {
                    anchors.fill: parent
                    color: "transparent"
                    border { color: Style.colGold; width: 2 }
                }
                Rectangle {
                    anchors { fill: parent; margins: 6 }
                    color: "transparent"
                    border { color: Style.colGold; width: 1 }
                }

                Repeater {
                    model: 4
                    delegate: Rectangle {
                        required property int index
                        width: 9; height: 9
                        rotation: 45
                        color: Style.colGold
                        x: (index % 2 === 0 ? 0 : plate.width) - width / 2
                        y: (index < 2 ? 0 : plate.height) - height / 2
                    }
                }

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.verticalCenter: parent.top
                    width: plateTitle.implicitWidth + 24
                    height: plateTitle.implicitHeight
                    color: Style.colPaper

                    Text {
                        id: plateTitle
                        anchors.centerIn: parent
                        text: root.hostName
                        font { family: Style.fontScript; pixelSize: 30 }
                        color: Style.colSeal
                    }
                }

                Row {
                    id: fetchRow
                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: 4
                    spacing: 28

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.logoText
                        font { family: Style.fontMono; pixelSize: 13 }
                        lineHeight: 1.08
                        color: Style.colInkSoft
                        textFormat: Text.PlainText
                    }

                    Column {
                        anchors.verticalCenter: parent.verticalCenter

                        Repeater {
                            model: root.fetchText === "" ? [] : root.fetchText.split("\n")

                            delegate: Text {
                                required property var modelData
                                text: root.inkLine(modelData)
                                font { family: Style.fontMono; pixelSize: 13 }
                                lineHeight: 1.08
                                textFormat: Text.StyledText
                            }
                        }
                    }
                }
            }

            Item {
                id: searchRow
                anchors.top: plate.bottom
                anchors.topMargin: 26
                width: parent.width
                height: 30

                Item {
                    anchors.centerIn: parent
                    width: 320
                    height: 26

                    Text {
                        anchors { left: parent.left; verticalCenter: parent.verticalCenter; verticalCenterOffset: -1 }
                        text: ""
                        font { family: Style.fontMono; pixelSize: 12 }
                        color: filter.text === "" ? Style.colInkFaint : Style.colSeal
                    }

                    TextInput {
                        id: filter
                        anchors { fill: parent; leftMargin: 22; bottomMargin: 3 }
                        focus: true
                        clip: true
                        color: Style.colInk
                        font { family: Style.fontSerif; pixelSize: 16; italic: true }
                        selectByMouse: true
                        selectionColor: Style.colInkFaint
                        verticalAlignment: Text.AlignVCenter
                        onTextChanged: root.query = text
                        onActiveFocusChanged: if (!activeFocus && root.shown) Qt.callLater(() => filter.forceActiveFocus())

                        Keys.onEscapePressed: {
                            if (filter.text !== "") filter.text = ""
                            else SysInfoState.open = false
                        }
                        Keys.onPressed: event => {
                            const page = listView.height - root.rowH
                            let dy = 0
                            if (event.key === Qt.Key_Down)          dy = root.rowH * 2
                            else if (event.key === Qt.Key_Up)       dy = -root.rowH * 2
                            else if (event.key === Qt.Key_PageDown) dy = page
                            else if (event.key === Qt.Key_PageUp)   dy = -page
                            else return
                            const maxY = Math.max(0, listView.contentHeight - listView.height)
                            listView.contentY = Math.max(0, Math.min(maxY, listView.contentY + dy))
                            event.accepted = true
                        }

                        Text {
                            anchors.fill: parent
                            visible: filter.text === ""
                            text: "search the grimoire…"
                            font: filter.font
                            color: Style.colInkFaint
                            verticalAlignment: Text.AlignVCenter
                        }
                    }

                    Rectangle {
                        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                        height: 1
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0.0; color: Qt.rgba(Style.colGold.r, Style.colGold.g, Style.colGold.b, 0) }
                            GradientStop { position: 0.5; color: Style.colGold }
                            GradientStop { position: 1.0; color: Qt.rgba(Style.colGold.r, Style.colGold.g, Style.colGold.b, 0) }
                        }
                    }
                }

                Text {
                    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                    text: root.visibleCount + (root.visibleCount === 1 ? " spell" : " spells")
                    font { family: Style.fontSerif; pixelSize: 14; italic: true }
                    color: Style.colInkFaint
                }
            }

            Flickable {
                id: listView
                anchors { top: searchRow.bottom; topMargin: 22; bottom: parent.bottom }
                width: parent.width
                clip: true
                contentHeight: bindColumn.height
                contentWidth: width
                boundsBehavior: Flickable.StopAtBounds

                Connections {
                    target: root
                    function onQueryChanged() { listView.contentY = 0 }
                }

                Column {
                    id: bindColumn
                    width: parent.width
                    spacing: root.groupGap

                    Text {
                        visible: root.visibleGroups.length === 0
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WordWrap
                        font { family: Style.fontSerif; pixelSize: 16; italic: true }
                        color: Style.colInkSoft
                        text: root.query !== ""
                              ? "No such spell in this book."
                              : (root.rawBindCount > 0
                                 ? "Hyprland reports " + root.rawBindCount + " binds, but none carry a description."
                                 : "No binds from hyprctl.")
                    }

                    Repeater {
                        model: root.visibleGroups

                        delegate: Column {
                            id: group
                            required property var modelData
                            width: bindColumn.width
                            spacing: 4

                            readonly property string title: modelData.mods === "" ? "Without Modifier" : root.titleCase(modelData.mods)

                            Item {
                                width: parent.width
                                height: root.groupHeadH

                                Rectangle {
                                    id: dropCap
                                    width: 44; height: 44
                                    radius: 3
                                    color: Style.colSeal

                                    Rectangle {
                                        anchors { fill: parent; margins: 3 }
                                        color: "transparent"
                                        border { color: Style.colGold; width: 1 }
                                        radius: 2
                                    }
                                }

                                TextMetrics {
                                    id: letterMetrics
                                    font: dropLetter.font
                                    text: dropLetter.text
                                }

                                Text {
                                    id: dropLetter
                                    readonly property rect glyph: letterMetrics.tightBoundingRect
                                    x: dropCap.x + (dropCap.width - glyph.width) / 2 - glyph.x
                                    y: dropCap.y + (dropCap.height - glyph.height) / 2 - glyph.y - baselineOffset
                                    text: group.title.charAt(0)
                                    font { family: Style.fontScript; pixelSize: 36 }
                                    color: Style.colPaperLight
                                }

                                Text {
                                    id: titleRest
                                    anchors { left: dropCap.right; leftMargin: 2; baseline: dropLetter.baseline }
                                    text: group.title.slice(1)
                                    font { family: Style.fontSerif; pixelSize: 26 }
                                    color: Style.colInk
                                }

                                Rectangle {
                                    anchors { left: titleRest.right; leftMargin: 16; right: parent.right }
                                    y: dropLetter.y + dropLetter.baselineOffset - 6
                                    height: 1
                                    color: Style.colGold
                                }
                            }

                            Grid {
                                id: cells
                                width: parent.width
                                flow: Grid.TopToBottom
                                rows: Math.ceil(group.modelData.rows.length / 2)
                                columnSpacing: root.colGap

                                Repeater {
                                    model: group.modelData.rows

                                    delegate: Item {
                                        id: bindRow
                                        required property var modelData
                                        width: (cells.width - root.colGap) / 2
                                        height: root.rowH

                                        HoverHandler { id: rowHover }

                                        Rectangle {
                                            anchors { fill: parent; leftMargin: -6; rightMargin: -6 }
                                            radius: 3
                                            color: Qt.rgba(Style.colPaperDeep.r, Style.colPaperDeep.g, Style.colPaperDeep.b, 0.2)
                                            opacity: rowHover.hovered ? 1 : 0
                                            Behavior on opacity { NumberAnimation { duration: 120 } }
                                        }

                                        Item {
                                            id: sealSlot
                                            width: 122
                                            height: parent.height

                                            Row {
                                                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                                                spacing: 4

                                                Repeater {
                                                    model: bindRow.modelData.keys
                                                    delegate: WaxSeal {
                                                        required property var modelData
                                                        text: modelData
                                                    }
                                                }
                                            }
                                        }

                                        Text {
                                            anchors { left: sealSlot.right; leftMargin: 12; right: parent.right
                                                      verticalCenter: parent.verticalCenter }
                                            text: bindRow.modelData.desc
                                            font { family: Style.fontSerif; pixelSize: 16 }
                                            color: Style.colInk
                                            elide: Text.ElideRight
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            Rectangle {
                anchors { left: listView.left; right: listView.right; top: listView.top }
                height: 18
                visible: listView.contentY > 1
                gradient: Gradient {
                    GradientStop { position: 0.0; color: Style.colPaper }
                    GradientStop { position: 1.0; color: Qt.rgba(Style.colPaper.r, Style.colPaper.g, Style.colPaper.b, 0) }
                }
            }
            Rectangle {
                anchors { left: listView.left; right: listView.right; bottom: listView.bottom }
                height: 28
                visible: listView.contentY < listView.contentHeight - listView.height - 1
                gradient: Gradient {
                    GradientStop { position: 0.0; color: Qt.rgba(Style.colPaper.r, Style.colPaper.g, Style.colPaper.b, 0) }
                    GradientStop { position: 1.0; color: Style.colPaper }
                }
            }
        }
    }
}
