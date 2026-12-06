// shell.qml - entry point. Start with:  qs -c island
import Quickshell
import qs

ShellRoot {
    // Which screen the island lives on: Config.monitor (e.g. "eDP-1"), else the first screen.
    function pickScreen() {
        const all = Quickshell.screens
        for (let i = 0; i < all.length; i++)
            if (all[i].name === Config.monitor) return all[i]
        return all[0]
    }

    Island { screen: pickScreen() }
}
