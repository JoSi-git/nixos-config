//@ pragma UseQApplication
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import "Bar/services"
import "Bar/eastereggs"
import "Bar/windows"

ShellRoot {
    id: rootqs
    property ListModel notifications: ListModel {}

    NotificationServer {
        keepOnReload: false
        onNotification: notif => {
            notif.tracked = true
            notifPopup.notify(notif.summary, notif.body, notif.appName, notif.appId)
            rootqs.notifications.append({ "notif": notif })
            notif.closed.connect(() => {
                for (let i = 0; i < rootqs.notifications.count; i++) {
                    if (rootqs.notifications.get(i).notif === notif) {
                        rootqs.notifications.remove(i)
                        break
                    }
                }
            })
        }
    }

    Instantiator {
        model: Quickshell.screens
        delegate: Loader {
            active: true
            source: "./Bar/Bar.qml"
            onLoaded: item.targetScreen = modelData
        }
    }

    NotifPopup { id: notifPopup }
    ActivateLinux {}

    // always loaded so it can animate shut; its processes only run while open
    SystemScroll {}

    IpcHandler {
        target: "sysinfo"

        function toggle(): void { SysInfoState.open = !SysInfoState.open }
        function open(): void   { SysInfoState.open = true }
        function close(): void  { SysInfoState.open = false }
    }
}
