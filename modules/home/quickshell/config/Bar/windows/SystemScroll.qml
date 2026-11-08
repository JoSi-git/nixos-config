pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import "../services"
import "../.."

// A scroll that unrolls upward off the bottom edge. It is a layer surface, not
// a window: it stays docked to the bottom and takes keyboard focus so the
// filter works and Escape closes it.
PanelWindow {
    id: scroll

    readonly property bool shown: SysInfoState.open
    readonly property string mono: "JetBrains Mono Nerd Font"

    screen: {
        const want = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : ""
        for (const s of Quickshell.screens) if (s.name === want) return s
        return Quickshell.screens.length > 0 ? Quickshell.screens[0] : null
    }

    anchors.bottom: true
    implicitWidth: 940
    implicitHeight: Math.min(paper.wanted + scroll.rodH, (scroll.screen ? scroll.screen.height : 1080) - 80)
    color: "transparent"
    exclusiveZone: 0
    visible: scroll.paperH > 1

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-scroll"
    WlrLayershell.keyboardFocus: scroll.shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    // how much of the scroll has been pulled out; the body rides on it
    property real paperH: scroll.shown ? body.height : 0
    Behavior on paperH {
        NumberAnimation { duration: 560; easing.type: Easing.OutCubic }
    }

    mask: Region {
        x: 0
        y: scroll.height - scroll.paperH
        width: scroll.width
        height: scroll.paperH
    }

    // ---------------------------------------------------------------- fetch --

    property string fetchText: ""
    property string logoText:  ""

    Process {
        running: scroll.shown
        command: ["fastfetch", "--logo", "none", "--pipe"]
        stdout: StdioCollector {
            onStreamFinished: {
                const shell = (Quickshell.env("SHELL") || "").split("/").pop()
                const keep = []
                for (let line of this.text.replace(/\s+$/, "").split("\n")) {
                    if (line.indexOf(" term ") >= 0) continue
                    if (line.indexOf(" shell ") >= 0 && shell !== "") {
                        const bar = line.lastIndexOf("\u2502")
                        if (bar >= 0) line = line.slice(0, bar + 1) + "  " + shell
                    }
                    keep.push(line)
                }
                scroll.fetchText = keep.join("\n")
            }
        }
    }

    FileView {
        path: Quickshell.env("HOME") + "/.config/fastfetch/ascii.txt"
        onLoaded: scroll.logoText = this.text().replace(/\s+$/, "")
    }

    // Colour the verbatim fastfetch output by column: the frame is wood, the
    // key between the pipes is soft ink with a coloured glyph, the value is ink.
    readonly property var dotInks: ["#8f2f22", "#6b6a2a", "#7a5a1f", "#4a5f46", "#3f5668", "#5c4566", "#45625e", "#6d5938"]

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
                col = scroll.dotInks[dot % scroll.dotInks.length]
                dot++
            } else if (pipes >= 2) {
                col = Style.colInk
            } else if (pipes === 1 && c !== " " && !glyphDone) {
                col = Style.colSeal       // the nerd font glyph of the row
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

    // ------------------------------------------------------------- keybinds --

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
        "equal": "=", "minus": "-", "bracketleft": "[", "bracketright": "]"
    })

    readonly property var keyOrder: ["H", "J", "K", "L", "←", "↓", "↑", "→"]

    function prettyKey(k) {
        if (scroll.keyNames[k] !== undefined) return scroll.keyNames[k]
        if (k.startsWith("XF86")) return k.slice(4)
        if (k.length === 1)       return k.toUpperCase()
        return k
    }

    function keyRank(k) {
        const at = scroll.keyOrder.indexOf(k)
        return at < 0 ? 100 : at
    }

    function parseBinds(out) {
        let list = []
        try { list = JSON.parse(out) } catch (e) { return }
        scroll.rawBindCount = list.length

        // one entry per modifier set and description, so the four direction
        // keys collapse into a single line
        const byDesc = {}
        for (const b of list) {
            if (b.submap !== "") continue

            const mods = scroll.modBits
                .filter(m => (b.modmask & m.b) !== 0)
                .map(m => m.n)
                .join(" + ")

            let desc = b.has_description && b.description !== "" ? b.description : ""
            if (desc === "" && b.dispatcher !== "__lua")
                desc = (b.dispatcher + " " + b.arg).trim()
            if (desc === "") continue

            const id = mods + "\u0000" + desc
            if (!byDesc[id]) byDesc[id] = { mods: mods, desc: desc, keys: [] }
            const key = scroll.prettyKey(b.key)
            if (byDesc[id].keys.indexOf(key) < 0) byDesc[id].keys.push(key)
        }

        const rows = Object.keys(byDesc).map(k => byDesc[k])
        for (const row of rows) {
            const reported = row.keys.slice()
            row.keys.sort((a, b) => {
                const byRank = scroll.keyRank(a) - scroll.keyRank(b)
                return byRank !== 0 ? byRank : reported.indexOf(a) - reported.indexOf(b)
            })
        }
        rows.sort((a, b) => {
            const ra = scroll.modRank(a.mods), rb = scroll.modRank(b.mods)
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
        scroll.bindGroups = groups
    }

    function modRank(mods) {
        if (mods === "SUPER")         return 0
        if (mods.startsWith("SUPER")) return 1
        if (mods === "")              return 9
        return 5
    }

    readonly property var visibleGroups: {
        const q = scroll.query.trim().toLowerCase()
        if (q === "") return scroll.bindGroups
        const out = []
        for (const group of scroll.bindGroups) {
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
        for (const group of scroll.visibleGroups) n += group.rows.length
        return n
    }

    Process {
        running: scroll.shown
        command: ["hyprctl", "binds", "-j"]
        stdout: StdioCollector { onStreamFinished: scroll.parseBinds(this.text) }
    }

    // ---------------------------------------------------------------- paper --

    readonly property int rodH:     24
    readonly property int overlap:  9    // how far the paper disappears under the rod
    readonly property int sideInset: 40

    Item {
        id: rolled
        anchors.fill: parent
        clip: true

        // the whole scroll slides up as one piece, so nothing has to be
        // redrawn while it unrolls
        Item {
            id: body
            width: parent.width
            height: paper.height + scroll.rodH - scroll.overlap
            y: rolled.height - scroll.paperH

            Canvas {
                id: paper

                readonly property real wanted: content.implicitHeight + 50
                readonly property var ink: ({
                    paper:     Style.colPaper.toString(),
                    warm:      Style.colPaperWarm.toString(),
                    edge:      Style.colPaperEdge.toString()
                })

                x: scroll.sideInset
                y: scroll.rodH - scroll.overlap
                width: parent.width - scroll.sideInset * 2
                height: Math.min(paper.wanted, rolled.height - scroll.rodH)

                onHeightChanged: paper.requestPaint()
                onWidthChanged:  paper.requestPaint()

                // the cut edges of a hand trimmed sheet
                readonly property real amp: 3.0
                readonly property real per: 150

                function edgeX(side, y) {
                    const w = Math.sin((y / paper.per) * Math.PI * 2 + (side < 0 ? 0 : 1.9)) * paper.amp
                             + Math.sin((y / (paper.per * 0.37)) * Math.PI * 2 + (side < 0 ? 2.3 : 0.6)) * (paper.amp * 0.35)
                    return side < 0 ? paper.amp + 1 + w : paper.width - paper.amp - 1 + w
                }

                function sheetPath(ctx) {
                    ctx.beginPath()
                    ctx.moveTo(paper.edgeX(-1, 0), 0)
                    for (let y = 0; y <= paper.height; y += 5) ctx.lineTo(paper.edgeX(-1, y), y)
                    ctx.lineTo(paper.edgeX(-1, paper.height), paper.height)
                    ctx.lineTo(paper.edgeX(1, paper.height), paper.height)
                    for (let y = paper.height; y >= 0; y -= 5) ctx.lineTo(paper.edgeX(1, y), y)
                    ctx.closePath()
                }

                onPaint: {
                    const ctx = getContext("2d")
                    ctx.clearRect(0, 0, width, height)
                    const w = paper.width, h = paper.height

                    // a soft shadow onto the desktop, stroked outwards
                    paper.sheetPath(ctx)
                    for (let i = 7; i >= 1; i--) {
                        ctx.strokeStyle = Qt.rgba(0, 0, 0, 0.055)
                        ctx.lineWidth = i * 2.4
                        ctx.stroke()
                    }

                    paper.sheetPath(ctx)
                    ctx.save()
                    ctx.clip()

                    const base = ctx.createLinearGradient(0, 0, 0, h)
                    base.addColorStop(0.00, paper.ink.warm)
                    base.addColorStop(0.10, paper.ink.paper)
                    base.addColorStop(0.80, paper.ink.paper)
                    base.addColorStop(1.00, paper.ink.warm)
                    ctx.fillStyle = base
                    ctx.fillRect(0, 0, w, h)

                    // age spots from a fixed seed
                    let s = 24601
                    const rng = () => {
                        s = ((s * 1664525) + 1013904223) & 0xffffffff
                        return (s >>> 0) / 0xffffffff
                    }
                    for (let i = 0; i < 30; i++) {
                        const cx = rng() * w, cy = rng() * h, r = 16 + rng() * 78
                        const g = ctx.createRadialGradient(cx, cy, 0, cx, cy, r)
                        g.addColorStop(0.0, Qt.rgba(0.61, 0.49, 0.26, 0.07 + rng() * 0.07))
                        g.addColorStop(1.0, Qt.rgba(0.61, 0.49, 0.26, 0.0))
                        ctx.fillStyle = g
                        ctx.beginPath()
                        ctx.ellipse(cx - r, cy - r * 0.78, r * 2, r * 1.56)
                        ctx.fill()
                    }

                    // fibres
                    ctx.lineWidth = 1
                    for (let i = 0; i < 16; i++) {
                        const y = rng() * h
                        ctx.strokeStyle = Qt.rgba(0.55, 0.44, 0.24, 0.05 + rng() * 0.05)
                        ctx.beginPath()
                        ctx.moveTo(rng() * w * 0.4, y)
                        ctx.lineTo(w * (0.5 + rng() * 0.5), y + (rng() - 0.5) * 3)
                        ctx.stroke()
                    }

                    // the sheet curls away along both long edges
                    const curl = 26
                    const lg = ctx.createLinearGradient(0, 0, curl, 0)
                    lg.addColorStop(0.0, Qt.rgba(0.40, 0.30, 0.13, 0.34))
                    lg.addColorStop(1.0, Qt.rgba(0.40, 0.30, 0.13, 0.0))
                    ctx.fillStyle = lg
                    ctx.fillRect(0, 0, curl, h)

                    const rg = ctx.createLinearGradient(w - curl, 0, w, 0)
                    rg.addColorStop(0.0, Qt.rgba(0.40, 0.30, 0.13, 0.0))
                    rg.addColorStop(1.0, Qt.rgba(0.40, 0.30, 0.13, 0.34))
                    ctx.fillStyle = rg
                    ctx.fillRect(w - curl, 0, curl, h)

                    // the shadow the rod casts where the sheet comes out
                    const sg = ctx.createLinearGradient(0, 0, 0, 30)
                    sg.addColorStop(0.0, Qt.rgba(0.30, 0.22, 0.10, 0.50))
                    sg.addColorStop(1.0, Qt.rgba(0.30, 0.22, 0.10, 0.0))
                    ctx.fillStyle = sg
                    ctx.fillRect(0, 0, w, 30)

                    ctx.restore()

                    paper.sheetPath(ctx)
                    ctx.strokeStyle = paper.ink.edge
                    ctx.lineWidth = 1.2
                    ctx.stroke()
                }
            }

            // ------------------------------------------------------------ rod --

            Item {
                id: rod
                height: scroll.rodH
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: scroll.sideInset - 26
                anchors.rightMargin: scroll.sideInset - 26

                // grabbing the rod rolls the scroll back up; this always works,
                // unlike Escape it does not depend on where the focus sits
                HoverHandler { id: rodHover; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: SysInfoState.open = false }

                property real glow: rodHover.hovered ? 1.16 : 1.0
                Behavior on glow { NumberAnimation { duration: 140 } }

                // the turned shaft, lit from above
                Rectangle {
                    anchors.fill: parent
                    anchors.leftMargin: 13
                    anchors.rightMargin: 13
                    radius: 3
                    gradient: Gradient {
                        GradientStop { position: 0.00; color: Qt.darker(Style.colWood, 1.5) }
                        GradientStop { position: 0.22; color: Qt.lighter(Style.colWoodLight, rod.glow) }
                        GradientStop { position: 0.52; color: Qt.lighter(Style.colWood, rod.glow) }
                        GradientStop { position: 1.00; color: Style.colWoodDark }
                    }
                }

                // the two turned ends, drawn as discs so the shaft reads round
                Repeater {
                    model: [0, 1]
                    delegate: Item {
                        required property int modelData
                        width: 30; height: scroll.rodH + 8
                        x: modelData === 0 ? 0 : rod.width - width
                        anchors.verticalCenter: parent.verticalCenter

                        Rectangle {
                            anchors.fill: parent
                            radius: width / 2
                            gradient: Gradient {
                                GradientStop { position: 0.00; color: Qt.lighter(Style.colWoodLight, 1.1) }
                                GradientStop { position: 0.55; color: Style.colWood }
                                GradientStop { position: 1.00; color: Style.colWoodDark }
                            }
                        }
                        Rectangle {
                            anchors.centerIn: parent
                            width: parent.width * 0.42
                            height: parent.height * 0.42
                            radius: width / 2
                            color: Qt.darker(Style.colWoodDark, 1.25)
                            opacity: 0.8
                        }
                    }
                }

                // highlight along the top of the shaft
                Rectangle {
                    anchors { left: parent.left; right: parent.right; top: parent.top }
                    anchors.leftMargin: 20
                    anchors.rightMargin: 20
                    anchors.topMargin: 4
                    height: 2
                    radius: 1
                    color: Qt.lighter(Style.colWoodLight, 1.35)
                    opacity: 0.55
                }
            }

            // -------------------------------------------------------- content --

            Item {
                id: content
                anchors.fill: paper
                anchors.topMargin: 27
                anchors.leftMargin: 40
                anchors.rightMargin: 40
                anchors.bottomMargin: 18

                // what the sheet would need; paper.height grants it or clamps it
                implicitHeight: fetchBlock.height + 20 + rule.height + 14
                                + listHeader.height + 10 + bindColumn.implicitHeight

                // ------------------------------------------------------ fetch --

                Row {
                    id: fetchBlock
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 18
                    height: Math.max(logoText.height, fetchLines.height)

                    Text {
                        id: logoText
                        text: scroll.logoText
                        font.family: scroll.mono
                        font.pixelSize: 13
                        lineHeight: 1.08
                        color: Style.colInkSoft
                        textFormat: Text.PlainText
                    }

                    Column {
                        id: fetchLines
                        spacing: 0

                        Repeater {
                            model: scroll.fetchText === "" ? [] : scroll.fetchText.split("\n")

                            delegate: Text {
                                required property var modelData
                                text: scroll.inkLine(modelData)
                                font.family: scroll.mono
                                font.pixelSize: 13
                                lineHeight: 1.08
                                textFormat: Text.StyledText
                            }
                        }
                    }
                }

                // ----------------------------------------------- the rule line --

                Item {
                    id: rule
                    anchors.top: fetchBlock.bottom
                    anchors.topMargin: 20
                    width: parent.width
                    height: 12

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.right: diamond.left
                        anchors.rightMargin: 9
                        height: 1
                        color: Style.colInkFaint
                    }
                    Rectangle {
                        id: diamond
                        width: 7; height: 7
                        rotation: 45
                        color: Style.colSeal
                        anchors.centerIn: parent
                    }
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: diamond.right
                        anchors.leftMargin: 9
                        anchors.right: parent.right
                        height: 1
                        color: Style.colInkFaint
                    }
                }

                // ---------------------------------------------------- the list --

                Item {
                    id: listHeader
                    anchors.top: rule.bottom
                    anchors.topMargin: 14
                    width: parent.width
                    height: 26

                    Text {
                        id: listTitle
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Tastenkürzel"
                        font.family: scroll.mono
                        font.pixelSize: 15
                        font.bold: true
                        font.letterSpacing: 2
                        color: Style.colInk
                    }

                    Text {
                        anchors.left: listTitle.right
                        anchors.leftMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        text: scroll.visibleCount
                        font.family: scroll.mono
                        font.pixelSize: 13
                        color: Style.colInkFaint
                    }

                    Item {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        width: 230
                        height: 22

                        TextInput {
                            id: filter
                            anchors.fill: parent
                            anchors.bottomMargin: 3
                            focus: true
                            color: Style.colInk
                            font.family: scroll.mono
                            font.pixelSize: 13
                            selectByMouse: true
                            selectionColor: Style.colInkFaint
                            verticalAlignment: Text.AlignVCenter
                            onTextChanged: scroll.query = text
                            Keys.onEscapePressed: {
                                if (filter.text !== "") filter.text = ""
                                else SysInfoState.open = false
                            }

                            Text {
                                anchors.fill: parent
                                visible: filter.text === ""
                                text: "suchen"
                                font: filter.font
                                color: Style.colInkFaint
                                verticalAlignment: Text.AlignVCenter
                            }
                        }

                        Rectangle {
                            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                            height: 1
                            color: Style.colInkFaint
                        }
                    }
                }

                Flickable {
                    id: listView
                    anchors.top: listHeader.bottom
                    anchors.topMargin: 10
                    anchors.bottom: parent.bottom
                    width: parent.width
                    clip: true
                    contentHeight: bindColumn.height
                    contentWidth: width
                    boundsBehavior: Flickable.StopAtBounds

                    // the scroll stays loaded between openings, so the list
                    // would otherwise reopen where it was left
                    Connections {
                        target: scroll
                        function onShownChanged() { if (scroll.shown) listView.contentY = 0 }
                        function onQueryChanged() { listView.contentY = 0 }
                    }

                    Column {
                        id: bindColumn
                        width: parent.width
                        spacing: 12

                        // nothing to show is a state worth naming
                        Text {
                            visible: scroll.visibleGroups.length === 0
                            width: parent.width
                            wrapMode: Text.WordWrap
                            font.family: scroll.mono
                            font.pixelSize: 13
                            color: Style.colInkSoft
                            text: scroll.query !== ""
                                  ? "Nichts gefunden."
                                  : (scroll.rawBindCount > 0
                                     ? "Hyprland meldet " + scroll.rawBindCount
                                       + " Binds, aber keine Beschreibungen.\nDie Lua-Binds tragen sie erst nach einem nixos-rebuild switch."
                                     : "Keine Binds von hyprctl erhalten.")
                        }

                        Repeater {
                            model: scroll.visibleGroups

                            delegate: Column {
                                id: groupBlock
                                required property var modelData
                                width: bindColumn.width
                                spacing: 3

                                Row {
                                    spacing: 9

                                    Text {
                                        text: groupBlock.modelData.mods === ""
                                              ? "ohne Modifier"
                                              : groupBlock.modelData.mods
                                        font.family: scroll.mono
                                        font.pixelSize: 12
                                        font.bold: true
                                        font.letterSpacing: 1.5
                                        color: Style.colSeal
                                    }
                                    Rectangle {
                                        width: 1; height: 12
                                        color: Style.colInkFaint
                                        anchors.verticalCenter: parent.verticalCenter
                                    }
                                    Text {
                                        text: groupBlock.modelData.rows.length
                                        font.family: scroll.mono
                                        font.pixelSize: 12
                                        color: Style.colInkFaint
                                        anchors.verticalCenter: parent.verticalCenter
                                    }
                                }

                                Repeater {
                                    model: groupBlock.modelData.rows

                                    delegate: Item {
                                        id: bindRow
                                        required property var modelData
                                        width: groupBlock.width
                                        height: 25

                                        Rectangle {
                                            anchors.fill: parent
                                            anchors.rightMargin: 4
                                            radius: 3
                                            color: rowHover.hovered
                                                   ? Qt.rgba(0.44, 0.34, 0.16, 0.13)
                                                   : "transparent"
                                            Behavior on color { ColorAnimation { duration: 120 } }
                                        }

                                        HoverHandler { id: rowHover }

                                        Item {
                                            id: capColumn
                                            anchors.left: parent.left
                                            anchors.leftMargin: 6
                                            anchors.verticalCenter: parent.verticalCenter
                                            height: capRow.height
                                            width: Math.max(248, capRow.width)

                                            Row {
                                                id: capRow
                                                spacing: 4

                                                Repeater {
                                                    model: bindRow.modelData.keys

                                                    delegate: Rectangle {
                                                        id: cap
                                                        required property var modelData
                                                        implicitWidth: capText.implicitWidth + 11
                                                        implicitHeight: 19
                                                        radius: 3
                                                        color: Qt.rgba(0.44, 0.34, 0.16, 0.10)
                                                        border.color: Style.colInkSoft
                                                        border.width: 1

                                                        Text {
                                                            id: capText
                                                            anchors.centerIn: parent
                                                            text: cap.modelData
                                                            font.family: scroll.mono
                                                            font.pixelSize: 12
                                                            font.bold: true
                                                            color: Style.colInk
                                                        }
                                                    }
                                                }
                                            }
                                        }

                                        Text {
                                            anchors.left: capColumn.right
                                            anchors.leftMargin: 10
                                            anchors.right: parent.right
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: bindRow.modelData.desc
                                            font.family: scroll.mono
                                            font.pixelSize: 13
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
        }
    }
}
