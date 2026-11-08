pragma Singleton
import QtQuick

QtObject {
    // the system window is a real toplevel, so it is opened from here and
    // closed either from here or by the compositor killing the window
    property bool open: false
}
