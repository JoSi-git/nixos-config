pragma Singleton
import QtQuick
import Quickshell.Hyprland

QtObject {
    function activate(notif) {
        if (!notif) return
        const actions = notif.actions
        for (let i = 0; i < actions.length; i++) {
            if (actions[i].identifier === "default") {
                actions[i].invoke()
                return
            }
        }
        const name   = (notif.desktopEntry || "").split(".").pop() || notif.appName || ""
        const target = name.replace(/[^A-Za-z0-9_-]/g, ".")
        if (target) Hyprland.dispatch(`hl.dsp.focus({ window = "class:(?i)${target}" })`)
    }
}
