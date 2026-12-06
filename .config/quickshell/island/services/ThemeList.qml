// ThemeList.qml - talks to ~/.config/color-schemes (palettes/*.sh, current, apply-theme.sh).
pragma Singleton
import QtQuick
import Quickshell
import qs

Singleton {
    id: root
    property var themes: []          // [{ name, bg0, blue, cyan, red }]
    property string current: ""
    property string _sig: ""

    function init() { refresh() }
    function refresh() {
        const d = Config.themeDir
        lister.run(["sh", "-c",
            "d='" + d + "'; for p in \"$d\"/palettes/*.sh; do [ -f \"$p\" ] || continue; n=$(basename \"$p\" .sh); " +
            "(. \"$p\"; echo \"$n #$BG0 #$BLUE #$CYAN #$RED\"); done; echo \"@current $(cat \"$d/current\" 2>/dev/null)\""])
    }
    function apply(name) {
        current = name
        Quickshell.execDetached([Config.themeDir + "/apply-theme.sh", name])
        settle.restart()
    }

    Run {
        id: lister
        onDone: text => {
            const out = []
            for (const line of text.split("\n")) {
                if (line.startsWith("@current")) { root.current = line.slice(8).trim(); continue }
                const f = line.trim().split(" ")
                if (f.length >= 5) out.push({ name: f[0], bg0: f[1], blue: f[2], cyan: f[3], red: f[4] })
            }
            const sig = JSON.stringify(out)
            if (sig !== root._sig) { root._sig = sig; root.themes = out }   // unchanged -> don't rebuild the list
        }
    }
    Timer { id: settle; interval: 1200; onTriggered: { root.refresh(); ThemeStore.reload() } }
}
