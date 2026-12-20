import QtQuick
import "../components"
import "../.."

HexPanel {
    id: clockModuleContainer
    onHoverChanged: (hovered) => { qsbar.clockHovered = hovered }
    onClicked: clockModuleContainer.showDate = !clockModuleContainer.showDate

    property bool showDate: false
    property date currentTime: new Date()
    property real swap: showDate ? 1 : 0

    Behavior on swap {
        NumberAnimation { duration: 300; easing.type: Easing.OutCubic }
    }

    Timer {
        id: tick
        interval: 1000 - new Date().getMilliseconds() + 5
        running: true
        onTriggered: {
            const now = new Date()
            clockModuleContainer.currentTime = now
            tick.interval = 1000 - now.getMilliseconds() + 5
            tick.restart()
        }
    }

    Item {
        id: viewport
        clip: clockModuleContainer.swap > 0 && clockModuleContainer.swap < 1
        implicitHeight: timeText.implicitHeight
        implicitWidth: Math.ceil((timeText.implicitWidth + (dateText.implicitWidth - timeText.implicitWidth) * clockModuleContainer.swap) / 2) * 2

        RollingText {
            id: timeText
            cellCount: 8
            x: Math.round((viewport.width - width) / 2)
            y: Math.round(-clockModuleContainer.swap * viewport.height)
            opacity: 1 - clockModuleContainer.swap
            color: Style.colWhite
            font.pixelSize: 18
            font.bold: true
            text: clockModuleContainer.currentTime.toLocaleTimeString(Qt.locale("de_DE"), "HH:mm:ss")
        }

        RollingText {
            id: dateText
            cellCount: 10
            x: Math.round((viewport.width - width) / 2)
            y: Math.round((1 - clockModuleContainer.swap) * viewport.height)
            opacity: clockModuleContainer.swap
            color: Style.colWhite
            font.pixelSize: 18
            font.bold: true
            text: clockModuleContainer.currentTime.toLocaleDateString(Qt.locale("de_DE"), "dd.MM.yyyy")
        }
    }
}
