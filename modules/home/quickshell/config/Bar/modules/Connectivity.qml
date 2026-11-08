import QtQuick
import Quickshell
import "../components"
import "../services"
import "../.."

HexPanel {

    function wifiIconChar() {
        if (ConnectivityState.ethernetActive)      return "󰈀"
        if (!ConnectivityState.wifiConnected)      return "󰤭"
        if (ConnectivityState.wifiStrength >= 75)  return "󰤨"
        if (ConnectivityState.wifiStrength >= 50)  return "󰤥"
        if (ConnectivityState.wifiStrength >= 25)  return "󰤢"
        return "󰤟"
    }

    function wifiColor() {
        if (!ConnectivityState.ethernetActive && !ConnectivityState.wifiConnected) return Style.colGray
        return Style.colBlue
    }

    function btIconChar() {
        if (!ConnectivityState.btPowered)  return "󰂲"
        if (ConnectivityState.btConnected) return "󰂱"
        return "󰂯"
    }

    function btColor() {
        if (ConnectivityState.btConnected) return Style.colBlue
        return Style.colGray
    }

    Row {
        id: statusIcons
        spacing: 10

        Item {
            width:  wifiIconText.width
            height: wifiIconText.height

            Text {
                id: wifiIconText
                text:           wifiIconChar()
                font.family:    "Symbols Nerd Font Mono"
                font.pixelSize: 17
                color:          wifiColor()
            }

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.RightButton
                onPressed: function(mouse) {
                    if (mouse.button === Qt.RightButton)
                        Quickshell.execDetached("iwgtk")
                }
            }
        }

        Item {
            width:  btIconText.width
            height: btIconText.height

            Text {
                id: btIconText
                text:           btIconChar()
                font.family:    "Symbols Nerd Font Mono"
                font.pixelSize: 17
                color:          btColor()
            }

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.RightButton
                onPressed: function(mouse) {
                    if (mouse.button === Qt.RightButton)
                        Quickshell.execDetached("blueman-manager")
                }
            }
        }
    }
}
