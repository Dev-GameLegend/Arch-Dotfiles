// HyprService.qml - Hyprland backend (replaces the niri one): workspaces + focused window.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland

Singleton {
    id: root

    property var workspaces: []          // [{ id, name }] sorted, normal workspaces only
    property int focusedId: 1
    property string focusedTitle: ""
    property string focusedClass: ""
    property string _lastAddr: ""
    property var windowsByWs: ({})       // { wsId: [{ cls, title }] }
    property bool watchClients: false    // true while the workspace island is expanded

    signal workspaceSwitched()
    signal windowFocused()

    function init() { rebuild(); refreshClients() }
    function refreshClients() { clientsRun.run(["hyprctl", "clients", "-j"]) }

    function rebuild() {
        const vals = Hyprland.workspaces.values
        const out = []
        for (let i = 0; i < vals.length; i++)
            if (vals[i].id > 0) out.push({ id: vals[i].id, name: vals[i].name })   // id < 0 = special workspace
        out.sort((a, b) => a.id - b.id)
        workspaces = out
        if (Hyprland.focusedWorkspace) focusedId = Hyprland.focusedWorkspace.id
    }

    Run {
        id: clientsRun
        onDone: text => {
            try {
                const arr = JSON.parse(text)
                const m = {}
                for (const c of arr) {
                    if (c.mapped === false) continue
                    const id = c.workspace ? c.workspace.id : 0
                    if (id <= 0) continue                       // skip special workspaces
                    if (!m[id]) m[id] = []
                    m[id].push({ cls: c.class || c.initialClass || "?", title: c.title || "" })
                }
                root.windowsByWs = m
            } catch (e) {}
        }
    }
    Timer {
        id: clientsDebounce
        interval: 150
        onTriggered: { if (!root.watchClients) return; if (clientsRun.running) restart(); else root.refreshClients() }
    }

    Connections {
        target: Hyprland.workspaces
        function onValuesChanged() { root.rebuild() }
    }

    Connections {
        target: Hyprland
        function onFocusedWorkspaceChanged() {
            const f = Hyprland.focusedWorkspace
            if (!f || f.id <= 0 || f.id === root.focusedId) return
            root.focusedId = f.id
            root.workspaceSwitched()
        }
        function onRawEvent(event) {
            if (event.name === "openwindow" || event.name === "closewindow"
                || event.name === "movewindow" || event.name === "movewindowv2")
                clientsDebounce.restart()
            if (event.name === "activewindow") {
                const d = event.data
                const i = d.indexOf(",")
                root.focusedClass = i >= 0 ? d.slice(0, i) : d
                const t = i >= 0 ? d.slice(i + 1) : ""
                root.focusedTitle = t !== "" ? t : root.focusedClass
            } else if (event.name === "activewindowv2") {
                // only a *focus change* pops the title (not every title change inside a terminal)
                if (event.data !== root._lastAddr) {
                    root._lastAddr = event.data
                    if (root.focusedTitle !== "") root.windowFocused()
                }
            }
        }
    }
}
