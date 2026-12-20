pragma Singleton
import QtQuick

QtObject {
    property bool shown: true
    property string monitor: ""
    property var place: null
    readonly property string kind: place ? place.kind : "bar"
    property real px: 0
    property real py: 0
    property string anim: "sit"
    property bool flipped: false
    property real line: 0
    property real hang: 0
    property real ropeTop: 0
    property real lift: 0
    property real alpha: 0

    signal playRequested(string name)
    signal animFinished(string name)

    function play(name) {
        anim = name
        playRequested(name)
    }
}
