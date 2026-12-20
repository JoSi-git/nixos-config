import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import "../../components"
import "../../.."
import "../../../Golem"
import "../../../Golem/services"

Item {
    id: root
    anchors.fill: parent

    readonly property bool on: GolemState.shown
    property string notice: ""

    readonly property string status: {
        if (notice !== "") return notice
        if (!on) return "Turned off"
        if (GolemState.monitor === "") return "Looking for a spot"
        if (Brain.asleep) return "Sleeping"
        const hobby = ({
            fish: "Fishing", catch: "Landing a catch", pebble: "Searching pebbles",
            found: "Found a pebble", rappel: "Rappelling", climb: "Climbing up"
        })[Hobbies.activity]
        if (hobby) return hobby
        if (Prank.step !== "") return "Up to mischief"
        const anim = GolemState.anim
        if (anim.indexOf("dance") === 0) return "Dancing"
        if (anim === "walk") return "Walking"
        if (anim === "sweat") return "Sweating"
        return "Resting"
    }

    function act(ok, why) {
        notice = ok ? "" : why
        if (!ok) noticeTimer.restart()
    }

    Timer {
        id: noticeTimer
        interval: 2500
        onTriggered: root.notice = ""
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 10
        spacing: 8

        // card header
        RowLayout {
            Layout.fillWidth: true

            Text {
                text: "GOLEM"
                color: Style.colYellow
                font { pixelSize: 13; family: "Courier New"; bold: true; letterSpacing: 2 }
            }
            Item { Layout.fillWidth: true }
            Text {
                text: "HP"
                color: Style.colBorder
                opacity: 0.55
                font { pixelSize: 8; letterSpacing: 1.3; weight: Font.Light }
                Layout.alignment: Qt.AlignBaseline
            }
            Text {
                text: "120"
                color: Style.colWhite
                opacity: 0.85
                font { pixelSize: 13; weight: Font.Medium; letterSpacing: 0.5 }
                Layout.alignment: Qt.AlignBaseline
            }
        }

        // portrait window
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: 120
            color: Style.colBg03
            radius: 7
            border { color: Style.colHighlight; width: 1 }
            clip: true

            Item {
                anchors.fill: parent
                layer.enabled: true
                layer.effect: MultiEffect {
                    saturation: root.on ? 0 : -1
                    brightness: root.on ? 0 : -0.3
                }

                GolemSprite {
                    id: sprite
                    pixel: 4
                    active: root.visible && root.on
                    flipped: GolemState.flipped
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.verticalCenter: parent.verticalCenter
                    Component.onCompleted: play(GolemState.anim)
                }

                Connections {
                    target: GolemState
                    function onAnimChanged() {
                        if (sprite.anim !== GolemState.anim) sprite.play(GolemState.anim)
                    }
                }
            }
        }

        // status line
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 44
            color: Style.colBg03
            radius: 7
            border { color: Style.colHighlight; width: 1 }

            ColumnLayout {
                anchors.centerIn: parent
                spacing: 3

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: "STATUS"
                    color: Style.colBorder
                    opacity: 0.55
                    font { pixelSize: 8; letterSpacing: 1.3; weight: Font.Light }
                }
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: root.status
                    color: root.notice !== "" ? Style.colRed : Style.colWhite
                    opacity: 0.85
                    font { pixelSize: 13; weight: Font.Medium; letterSpacing: 0.5 }
                }
            }
        }

        // hobby buttons
        Row {
            Layout.alignment: Qt.AlignHCenter
            spacing: 10

            HexActionBtn {
                icon: "󰈺"
                label: "FISH"
                enabled: root.on
                onClicked: root.act(Hobbies.fish(true), "Needs a window edge")
            }
            HexActionBtn {
                icon: "󰇈"
                label: "PEBBLE"
                enabled: root.on
                onClicked: root.act(Hobbies.pebble(), "Busy right now")
            }
            HexActionBtn {
                icon: "󰁅"
                label: "RAPPEL"
                enabled: root.on
                onClicked: root.act(Hobbies.rappel(true), "No room to rappel")
            }
        }

        // card footer
        RowLayout {
            Layout.fillWidth: true

            Text {
                text: root.on ? "ON DESK" : "STORED"
                color: Style.colBorder
                opacity: 0.55
                font { pixelSize: 9; family: "Courier New"; letterSpacing: 1 }
                Layout.fillWidth: true
            }

            Rectangle {
                width: 40; height: 20
                radius: 10
                color: root.on ? Qt.darker(Style.colYellow, 2.2) : "transparent"
                border { color: root.on ? Style.colYellow : Style.colBorder; width: 1.5 }
                Behavior on color { ColorAnimation { duration: 150 } }

                Rectangle {
                    width: 14; height: 14
                    radius: 7
                    y: 3
                    x: root.on ? parent.width - width - 3 : 3
                    color: root.on ? Style.colYellow : Style.colBorder
                    Behavior on x { NumberAnimation { duration: 150; easing.type: Easing.OutQuad } }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Stash.setShown(!root.on)
                }
            }
        }
    }

    component HexActionBtn: Item {
        id: btn
        property string icon: ""
        property string label: ""
        property color accentColor: Style.colYellow
        signal clicked()

        width: 72; height: 62

        HoverHandler { id: btnHover; cursorShape: Qt.PointingHandCursor }
        TapHandler { onTapped: if (btn.enabled) btn.clicked() }

        HexShape {
            anchors.fill: parent
            filled: true
            fillColor: btnHover.hovered && btn.enabled ? Qt.darker(btn.accentColor, 1.6) : "transparent"
            strokeColor: btn.accentColor
            strokeWidth: 1.5
            padding: 2
            opacity: btn.enabled ? 1.0 : 0.3
            Behavior on fillColor { ColorAnimation { duration: 120 } }
        }

        Column {
            anchors.centerIn: parent
            spacing: 2

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: btn.icon
                font { family: "Hack Nerd Font"; pixelSize: 18 }
                color: btnHover.hovered && btn.enabled ? Style.colWhite : btn.accentColor
                opacity: btn.enabled ? 1.0 : 0.3
                Behavior on color { ColorAnimation { duration: 120 } }
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: btn.label
                font { pixelSize: 9; family: "Courier New"; letterSpacing: 1 }
                color: btnHover.hovered && btn.enabled ? Style.colWhite : btn.accentColor
                opacity: btn.enabled ? 0.85 : 0.3
                Behavior on color { ColorAnimation { duration: 120 } }
            }
        }
    }
}
