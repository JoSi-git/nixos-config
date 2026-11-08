import QtQuick
import "../components"
import "../.."

HexPanel {
    id: clockModuleContainer
    onHoverChanged: (hovered) => { qsbar.clockHovered = hovered }
    onClicked: clockModuleContainer.showDate = !clockModuleContainer.showDate

    property bool showDate: false
    property date currentTime: new Date()

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: clockModuleContainer.currentTime = new Date()
    }

    // HH:mm:ss and dd/MM/yyyy share their first eight cells, so switching only
    // rolls the digits and grows the two extra year cells in
    RollingText {
        cellCount: 10
        color: Style.colWhite
        font.pixelSize: 18
        font.bold: true
        text: clockModuleContainer.showDate
              ? clockModuleContainer.currentTime.toLocaleDateString(Qt.locale("de_DE"), "dd/MM/yyyy")
              : clockModuleContainer.currentTime.toLocaleTimeString(Qt.locale("de_DE"), "HH:mm:ss")
    }
}
