// Launcher.qml - app launcher with calculator and web search, built on Quickshell's DesktopEntries.
//   type to filter | Up/Down select | Enter launch | Esc close
//   hop to another panel: Backspace on an empty box = control center, or type a letter and a space:
//   "c " control center  "t " theme  "w " wallpaper  "p " power  "s " sound  "b " bluetooth  "a " tray  "n " notifications
//   modes:   =expr    calculator (also automatic when you type e.g. 12*7)   Enter copies the result
//            ?text    web search     ?yt text / ?gh text / ?w text ...  site shortcuts (Config.searchEngines)
//            ?github.com  opens the link directly
import QtQuick
import Quickshell
import qs
import qs.services

FadeItem {
    id: root
    width: Theme.launcherW

    readonly property int rowH: 40
    readonly property int maxRows: 7
    readonly property int footH: 0
    property int current: 0
    property var appIndex: []                 // precomputed lowercase fields + a fixed alphabetical rank
    readonly property var results: filter(input.text, appIndex)
    readonly property int contentH: 12 + 44 + (results.length > 0 ? 8 + Math.min(results.length, maxRows) * rowH : 0) + 12
    height: contentH

    // which prefix the user typed (drives the badge on the right of the prompt)
    readonly property string mode: {
        const t = input.text.trim()
        if (t.startsWith("=")) return "calc"
        if (t.startsWith("?")) return "web"
        return "app"
    }
    readonly property string badge: {
        const k = results.length > 0 ? results[0].kind : ""
        if (k === "calc") return "CALC"
        if (mode === "web") return "WEB"
        return ""
    }

    property real _mx: -1                     // last real pointer position (see row MouseArea)
    property real _my: -1

    signal closeRequested()
    signal switchRequested(string target)     // keyboard hop to another panel
    readonly property var hops: ({ c: "cc", t: "theme", w: "wallpaper", p: "power", s: "audio", b: "bluetooth", a: "tray", n: "notifications" })

    onResultsChanged: current = 0

    function open() {
        input.text = ""
        current = 0
        Qt.callLater(() => input.forceActiveFocus())
    }

    // built once per app-list change (not per keystroke): lowercase strings + alphabetical rank
    function rebuildIndex() {
        const apps = DesktopEntries.applications.values
        const list = []
        for (let i = 0; i < apps.length; i++) {
            const a = apps[i]
            if (a.noDisplay) continue
            list.push({ e: a, id: a.id, name: a.name || "", lname: (a.name || "").toLowerCase(),
                        lgen: (a.genericName || "").toLowerCase(), lcom: (a.comment || "").toLowerCase(), rank: 0 })
        }
        list.sort((x, y) => x.name.localeCompare(y.name))
        for (let i = 0; i < list.length; i++) list[i].rank = i
        appIndex = list
    }
    Component.onCompleted: rebuildIndex()
    Connections {
        target: DesktopEntries.applications
        function onValuesChanged() { root.rebuildIndex() }
    }

    // ---------------------------------------------------------------- result items
    // every row is { kind: app|calc|web|hint, name, sub, glyph, payload, icon, entry }
    function mk(kind, name, sub, glyph, payload) {
        return { kind: kind, name: name, sub: sub, glyph: glyph, payload: payload, icon: "", entry: null }
    }
    function hint(name, sub, glyph) { return mk("hint", name, sub, glyph, "") }

    function webItems(q) {
        if (q === "")
            return [hint("search the web", "?text   ?yt text   ?gh text   ?w text", "search")]
        // direct link:  ?github.com/foo
        if (/^(https?:\/\/)?[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)+(:[0-9]+)?(\/\S*)?$/.test(q))
            return [mk("web", q, "open link", "search", /^https?:\/\//.test(q) ? q : "https://" + q)]
        let url = Config.searchUrl
        let term = q
        let label = "search the web"
        const sp = q.indexOf(" ")
        if (sp > 0) {
            const key = q.slice(0, sp).toLowerCase()
            const engines = Config.searchEngines
            if (Object.prototype.hasOwnProperty.call(engines, key) && engines[key].url) {
                url = engines[key].url
                label = engines[key].name
                term = q.slice(sp + 1).trim()
            }
        }
        if (term === "") return [hint(label, "type something to search for", "search")]
        return [mk("web", term, label, "search", url + encodeURIComponent(term))]
    }

    // any error while building the rows is shown in the list instead of silently freezing it
    function filter(q, idx) {
        try { return doFilter(q, idx) }
        catch (e) { return [hint("error: " + (e.message || e), "run qs -c island in a terminal", "terminal")] }
    }

    function doFilter(q, idx) {
        const t = q.trim()

        // ---- explicit modes
        if (t.startsWith("=")) {
            const ex = t.slice(1).trim()
            if (ex === "") return [hint("calculator", "e.g.  =2^10/3   =sqrt(144)   =sin(pi/2)", "calc")]
            const r = Calc.evaluate(ex)
            if (!r.ok) return [hint(r.error, ex, "calc")]
            return [mk("calc", "= " + r.text, "enter to copy", "calc", r.text)]
        }
        if (t.startsWith("?")) return webItems(t.slice(1).trim())

        // ---- apps
        const s = t.toLowerCase()
        const found = []
        for (let i = 0; i < idx.length; i++) {
            const a = idx[i]
            let score = -1
            if (s === "") score = 0
            else if (a.lname.startsWith(s)) score = 3
            else if (a.lname.indexOf(s) >= 0) score = 2
            else if (a.lgen.indexOf(s) >= 0 || a.lcom.indexOf(s) >= 0) score = 1
            if (score >= 0) found.push({ a: a, s: score })
        }
        // best match tier first, then most-launched, then alphabetical (all numeric compares)
        const stats = LaunchStats.counts
        found.sort((x, y) => (y.s - x.s) || ((stats[y.a.id] || 0) - (stats[x.a.id] || 0)) || (x.a.rank - y.a.rank))
        const n = Math.min(found.length, 40)
        const out = []
        for (let i = 0; i < n; i++) {
            const e = found[i].a.e
            out.push({ kind: "app", name: e.name || "", sub: e.genericName || "", glyph: "", payload: "", icon: e.icon || "", entry: e })
        }

        // ---- automatic calculator: "12*7", "(3+4)^2", "100/8" ... shown above the apps
        if (s !== "" && /[0-9]/.test(s) && /[-+*\/^%×÷(]/.test(s)) {
            const r = Calc.evaluate(s)
            if (r.ok) out.unshift(mk("calc", "= " + r.text, "enter to copy", "calc", r.text))
        }
        return out
    }

    function launch() {
        const it = results[current]
        if (!it || it.kind === "hint") return
        switch (it.kind) {
        case "app": {
            const e = it.entry
            LaunchStats.record(e.id)
            if (e.runInTerminal) Quickshell.execDetached([Config.terminal, "-e"].concat(e.command))
            else e.execute()
            break
        }
        case "calc":
            Quickshell.execDetached(["sh", "-c", "printf %s \"$1\" | " + Config.clipboardCmd, "sh", it.payload])
            break
        case "web":
            Quickshell.execDetached(["sh", "-c", Config.opener + " \"$1\"", "sh", it.payload])
            break
        }
        closeRequested()
    }

    // ---------------------------------------------------------------- prompt line
    Rectangle {
        id: search
        x: 12; y: 12
        width: parent.width - 24; height: 44
        radius: Theme.tileR
        color: Theme.panel
        border.width: 1
        border.color: Theme.alpha(Theme.accent, 0.7)

        Txt {
            id: prompt
            anchors { left: parent.left; leftMargin: 14; verticalCenter: parent.verticalCenter }
            text: "❯"
            mono: true
            font.pixelSize: 16
            color: Theme.accent
            elide: Text.ElideNone
        }
        Key {                                    // mode badge: CALC / WEB
            id: badgeKey
            anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
            visible: root.badge !== ""
            label: root.badge
            lit: true
        }
        TextInput {
            id: input
            anchors {
                left: prompt.right; right: badgeKey.visible ? badgeKey.left : parent.right
                verticalCenter: parent.verticalCenter; leftMargin: 12; rightMargin: 12
            }
            color: Theme.text
            selectionColor: Theme.accent
            selectedTextColor: Theme.bg
            font.family: Theme.fontMono
            font.pixelSize: 15
            clip: true
            onTextChanged: {
                const t = text.toLowerCase()
                if (t.length === 2 && t.charAt(1) === " " && root.hops[t.charAt(0)] !== undefined) {
                    text = ""
                    root.switchRequested(root.hops[t.charAt(0)])
                }
            }
            Keys.onPressed: event => {
                if (event.key === Qt.Key_Backspace && input.text === "" && !event.isAutoRepeat) { root.switchRequested("cc"); event.accepted = true }
                else if (event.key === Qt.Key_Down) { root.current = Math.min(root.current + 1, root.results.length - 1); event.accepted = true }
                else if (event.key === Qt.Key_Up) { root.current = Math.max(root.current - 1, 0); event.accepted = true }
                else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) { root.launch(); event.accepted = true }
            }
        }
        Txt {
            anchors { left: prompt.right; leftMargin: 12; verticalCenter: parent.verticalCenter }
            visible: input.text === ""
            text: "apps   =calc   ?web"
            mono: true
            color: Theme.subtext
            font.pixelSize: 14
            elide: Text.ElideNone
        }
    }

    // ---------------------------------------------------------------- results
    ListView {
        id: list
        visible: root.results.length > 0
        x: 8; y: search.y + search.height + 8
        width: parent.width - 16
        height: Math.min(root.results.length, root.maxRows) * root.rowH
        clip: true
        model: root.results
        reuseItems: true
        currentIndex: root.current
        onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Contain)
        delegate: Rectangle {
            id: rowItem
            required property var modelData
            required property int index
            readonly property bool sel: index === root.current
            readonly property bool isApp: modelData.kind === "app"
            readonly property bool isHint: modelData.kind === "hint"
            width: ListView.view.width
            height: root.rowH
            radius: Theme.tileR
            color: sel ? Theme.alpha(Theme.accent, 0.13) : "transparent"
            // iconPath(..., true) returns "" when the theme has no such icon (instead of the magenta placeholder)
            readonly property string iconSrc: {
                if (!isApp) return ""
                const p = Quickshell.iconPath(modelData.icon || "", true)
                return p !== "" ? p : Quickshell.iconPath("application-x-executable", true)
            }
            Rectangle {                              // selection rail
                anchors.verticalCenter: parent.verticalCenter
                x: 0; width: 3; radius: 1.5
                height: rowItem.sel ? parent.height - 14 : 0
                color: Theme.accent
                Behavior on height { enabled: Theme.animationsEnabled; NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }
            }
            Image {
                x: 14
                anchors.verticalCenter: parent.verticalCenter
                width: 24; height: 24
                visible: rowItem.isApp && rowItem.iconSrc !== ""
                sourceSize: Qt.size(48, 48)
                source: rowItem.iconSrc
            }
            Rectangle {                              // letter tile when an app has no icon at all
                x: 14
                anchors.verticalCenter: parent.verticalCenter
                width: 24; height: 24; radius: 4
                visible: rowItem.isApp && rowItem.iconSrc === ""
                color: Theme.border
                Txt { anchors.centerIn: parent; text: (modelData.name || "?").charAt(0).toUpperCase(); font.weight: Font.DemiBold }
            }
            Rectangle {                              // glyph tile for calc / run / web rows
                x: 14
                anchors.verticalCenter: parent.verticalCenter
                width: 24; height: 24; radius: 4
                visible: !rowItem.isApp
                color: Theme.alpha(Theme.accent, 0.15)
                Glyph { anchors.centerIn: parent; width: 14; height: 14; kind: modelData.glyph; tint: Theme.accent }
            }
            Txt {
                x: 50
                width: parent.width - 50 - 130
                anchors.verticalCenter: parent.verticalCenter
                text: modelData.name
                mono: !rowItem.isApp
                color: rowItem.isHint ? Theme.subtext : Theme.text
                font.pixelSize: modelData.kind === "calc" ? 15 : 13
                font.weight: (rowItem.sel || modelData.kind === "calc") ? Font.DemiBold : Font.Normal
            }
            Txt {
                anchors { right: enterKey.visible ? enterKey.left : parent.right; rightMargin: enterKey.visible ? 10 : 14; verticalCenter: parent.verticalCenter }
                width: 120
                horizontalAlignment: Text.AlignRight
                text: modelData.sub || ""
                visible: text !== ""
                mono: true; font.pixelSize: 10
                color: Theme.subtext
            }
            Key {
                id: enterKey
                anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                label: "⏎"
                lit: true
                visible: rowItem.sel && !rowItem.isHint
            }
            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                // Select on hover only when the pointer really moved. Plain onEntered also fires when the list
                // scrolls under a resting pointer, which used to yank the selection back while using the arrow keys.
                onPositionChanged: mouse => {
                    const p = mapToItem(null, mouse.x, mouse.y)
                    if (Math.abs(p.x - root._mx) > 1 || Math.abs(p.y - root._my) > 1) {
                        root._mx = p.x; root._my = p.y
                        root.current = index
                    }
                }
                onClicked: { root.current = index; root.launch() }
            }
        }
    }
}
