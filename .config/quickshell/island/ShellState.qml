// ShellState.qml - small runtime toggles shared between panels.
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    property bool caffeine: false   // inhibit idle / screen lock
    property bool dnd: false        // do not disturb: notifications don't pop
    property bool notifOpen: false  // set by Island while the notification panel is showing (read-only elsewhere)
}
