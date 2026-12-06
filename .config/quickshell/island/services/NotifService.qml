// NotifService.qml - the island's notification daemon + history for the notification center.
// Only ONE daemon can own org.freedesktop.Notifications. Set Config.enableNotifications = false
// if you run swaync/mako instead.
pragma Singleton
import QtQuick
import QtQml
import Quickshell
import Quickshell.Services.Notifications
import qs

Singleton {
    id: root
    // latest notification (used by the pop inside the pill)
    property string appName: ""
    property string summary: ""
    property string body: ""
    // history for the notification center, newest first: { id, app, summary, body, icon, urgency, time }
    property var history: []
    property int unread: 0
    property int _seq: 0
    signal arrived()

    function init() {}
    function remove(id) { history = history.filter(h => h.id !== id) }
    function clear() { history = []; unread = 0 }
    function markRead() { unread = 0 }

    Instantiator {
        model: Config.enableNotifications ? 1 : 0
        delegate: NotificationServer {
            bodySupported: true
            bodyMarkupSupported: false
            actionsSupported: false
            imageSupported: false
            keepOnReload: false
            onNotification: n => {
                root.appName = n.appName
                root.summary = n.summary
                root.body = n.body
                const item = {
                    id: ++root._seq, app: n.appName, summary: n.summary, body: n.body,
                    icon: n.appIcon || "", urgency: n.urgency, time: Date.now()
                }
                root.history = [item].concat(root.history).slice(0, 100)     // always recorded, even in DND
                if (!ShellState.notifOpen) root.unread++
                if (!ShellState.dnd && !ShellState.notifOpen) root.arrived()  // no pill pop while the center is open
            }
        }
    }
}
