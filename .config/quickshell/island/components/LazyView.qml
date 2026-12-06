// LazyView.qml - builds a panel only while it is wanted, then frees it.
//
//   LazyView {
//       id: cc
//       want: win.mode === "cc"
//       anchors.horizontalCenter: parent.horizontalCenter
//       anchors.top: parent.top
//       sourceComponent: ControlCenter { onCloseRequested: win.closeUser() }
//   }
//
// - want    : true while the panel should be shown. The panel is created when this turns true and
//             destroyed `linger` ms after it turns false (long enough for the fade-out to finish).
// - shown   : driven for you (item.shown follows `want`), so do NOT set `shown:` in the component.
//             The panel is created hidden and switched on a tick later, so it still fades in.
// - itemW/H : the panel's size, remembered after it is destroyed (use these in geometry()).
// - call()  : call a function on the panel. If the panel is not built yet the call is queued
//             and runs as soon as it loads, so `launcher.call("open")` is always safe.
import QtQuick
import qs

Loader {
    id: lv

    property bool want: false
    property int linger: Theme.durFade + 120

    property bool _hold: false
    property var _pending: null          // [functionName, arg] waiting for the panel to load

    active: want || _hold

    // ---- size proxies (the Loader's own size is 0 while nothing is loaded)
    property real itemW: item ? item.width : _lastW
    property real itemH: item ? item.height : _lastH
    property real _lastW: 0
    property real _lastH: 0
    onItemWChanged: if (item) _lastW = itemW
    onItemHChanged: if (item) _lastH = itemH

    function call(name, arg) {
        if (item) {
            if (typeof item[name] === "function") item[name](arg)
        } else {
            _pending = [name, arg]
        }
    }

    onWantChanged: {
        if (want) { _hold = true; drop.stop() }
        else drop.restart()
    }
    Timer {
        id: drop
        interval: lv.linger
        onTriggered: { lv._hold = false; lv._pending = null }
    }

    onLoaded: {
        if (!item) return
        // start hidden, then follow `want`, so the first open still cross-fades in
        item.shown = false
        Qt.callLater(() => {
            if (lv.item) lv.item.shown = Qt.binding(() => lv.want)
        })
        if (_pending) {
            const p = _pending
            _pending = null
            call(p[0], p[1])
        }
    }
}
