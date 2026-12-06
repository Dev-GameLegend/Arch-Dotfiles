// WallpaperService.qml - lists your wallpaper folder and applies a choice through
// ~/.config/hypr/scripts/wallpaper-switcher.sh --set FILE (same backend as before: hyprpaper).
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    id: root
    readonly property string home: Quickshell.env("HOME")
    property string dir: Quickshell.env("WALL_DIR") || (home + "/Pictures/walls")
    property int depth: 1                                  // 2 = include one level of subfolders
    property string script: home + "/.config/hypr/scripts/wallpaper-switcher.sh"
    property string stateFile: home + "/.config/hypr/hyprpaper.conf"      // wallpaper-switcher.sh writes the active path here

    property var files: []
    property string current: ""
    readonly property int currentIndex: files.indexOf(current)

    function init() {}
    function refresh() {
        lister.run(["sh", "-c",
            "find \"$1\" -maxdepth \"$2\" -type f \\( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' \\) | sort",
            "sh", dir, String(depth)])
        reader.run(["sh", "-c", "sed -n 's/^[[:space:]]*path[[:space:]]*=[[:space:]]*//p' \"$1\" 2>/dev/null | head -n1", "sh", stateFile])
    }
    function apply(path) {
        current = path
        Quickshell.execDetached([script, "--set", path])
    }
    function random() {
        if (files.length === 0) return
        apply(files[Math.floor(Math.random() * files.length)])
    }
    function nameOf(path) {
        const n = path.split("/").pop()
        const i = n.lastIndexOf(".")
        return i > 0 ? n.slice(0, i) : n
    }

    Run {
        id: lister
        onDone: text => {
            const next = text.split("\n").filter(l => l.trim() !== "")
            // same list -> keep the old array, so the thumbnail grid is not torn down and rebuilt
            if (next.length !== root.files.length || next.join("\n") !== root.files.join("\n")) root.files = next
        }
    }
    Run { id: reader; onDone: text => root.current = text.trim() }
}
