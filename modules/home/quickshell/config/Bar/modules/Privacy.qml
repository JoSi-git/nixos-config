import QtQuick
import "../components"
import "../services"
import "../.."

HexPanel {
    id: privacyRoot
    visible: PrivacyState.markup !== ""

    Row {
        leftPadding: 1
        rightPadding: 1

        Text {
            textFormat: Text.StyledText
            text: PrivacyState.markup
            font.bold: true
        }
    }
}
