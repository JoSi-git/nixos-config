import QtQuick
import QtQuick.Layouts
import "../.."
import "Performance"

Item {
    id: categoryPerformance
    anchors.fill: parent

    RowLayout {
        anchors.fill: parent
        spacing: 8

        Item {
            id: leftArea
            Layout.fillWidth: true
            Layout.fillHeight: true

            Rectangle {
                id: topTile
                anchors { top: parent.top; left: parent.left; right: parent.right }
                height: Math.round((parent.height - 8) * 0.58)
                color: Style.colBg02
                radius: 8
            }

            RowLayout {
                anchors { top: topTile.bottom; topMargin: 8; left: parent.left; right: parent.right; bottom: parent.bottom }
                spacing: 8

                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.preferredWidth: 1
                    color: Style.colBg02
                    radius: 8
                }
                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.preferredWidth: 1
                    color: Style.colBg02
                    radius: 8
                }
            }
        }

        Rectangle {
            Layout.preferredWidth: 280
            Layout.minimumWidth: 280
            Layout.maximumWidth: 280
            Layout.fillHeight: true
            color: Style.colBg02
            radius: 8
            GolemCard {}
        }
    }
}
