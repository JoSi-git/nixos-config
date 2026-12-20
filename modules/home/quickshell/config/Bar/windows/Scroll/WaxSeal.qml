import QtQuick
import "../../.."

Rectangle {
    id: seal

    property string text: ""

    implicitHeight: 24
    implicitWidth: Math.max(24, label.implicitWidth + 16)
    radius: height / 2
    color: Style.colSeal

    TextMetrics {
        id: capMetrics
        font: label.font
        text: "H"
    }

    Text {
        id: label
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.baseline: parent.top
        anchors.baselineOffset: (seal.height + capMetrics.tightBoundingRect.height) / 2
        text: seal.text
        font { family: Style.fontSerif; pixelSize: 13; bold: true }
        color: Style.colPaperLight
    }
}
