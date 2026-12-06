// WifiService.qml - scan / connect / disconnect through nmcli (no dependency on nm-applet).
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    id: root
    property var networks: []            // [{ ssid, signal, secure, active, saved }]
    property bool scanning: false
    property bool busy: false
    property string message: ""
    property string activeSsid: ""
    property string target: ""
    property string _sig: ""

    function split(line) {               // nmcli -t escapes ":" inside values as "\:"
        return line.replace(/\\:/g, "\u0001").split(":").map(x => x.replace(/\u0001/g, ":"))
    }

    function scan() {
        if (scanning) return
        scanning = true
        lister.run(["sh", "-c",
            "nmcli -t -f IN-USE,SSID,SIGNAL,SECURITY dev wifi list --rescan yes 2>/dev/null; echo '@@'; " +
            "nmcli -t -f NAME,TYPE connection show 2>/dev/null"])
    }

    function connect(ssid, password) {
        if (busy) return
        let net = null
        for (const n of networks) if (n.ssid === ssid) net = n
        busy = true
        target = ssid
        message = "Connecting to " + ssid + "…"
        let args
        if ((!password || password === "") && net && net.saved) args = ["connection", "up", "id", ssid]
        else { args = ["dev", "wifi", "connect", ssid]; if (password) args = args.concat(["password", password]) }
        conn.run(["sh", "-c", "nmcli \"$@\" 2>&1", "sh"].concat(args))
    }

    function disconnect() {
        if (busy || activeSsid === "") return
        busy = true
        message = "Disconnecting…"
        conn.run(["sh", "-c", "nmcli \"$@\" 2>&1", "sh", "connection", "down", "id", activeSsid])
    }

    Run {
        id: lister
        onDone: text => {
            const parts = text.split("@@")
            const saved = {}
            for (const l of (parts[1] || "").split("\n")) {
                const f = root.split(l)
                if (f.length >= 2 && f[1] === "802-11-wireless") saved[f[0]] = true
            }
            const best = {}
            for (const l of (parts[0] || "").split("\n")) {
                if (l.trim() === "") continue
                const f = root.split(l)                       // IN-USE, SSID, SIGNAL, SECURITY
                const ssid = f[1]
                if (!ssid) continue
                const n = { ssid: ssid, signal: parseInt(f[2]) || 0,
                            secure: (f[3] || "") !== "" && f[3] !== "--",
                            active: f[0] === "*", saved: !!saved[ssid] }
                const p = best[ssid]
                if (!p || n.active || (!p.active && n.signal > p.signal)) best[ssid] = n
            }
            const out = Object.keys(best).map(k => best[k])
            out.sort((a, b) => (b.active - a.active) || (b.signal - a.signal))
            const sig = JSON.stringify(out)
            if (sig !== root._sig) { root._sig = sig; root.networks = out }
            root.activeSsid = ""
            for (const n of out) if (n.active) root.activeSsid = n.ssid
            root.scanning = false
        }
    }

    Run {
        id: conn
        onDone: text => {
            root.busy = false
            const ok = /successfully/i.test(text)
            root.message = ok ? "Done" : (text.split("\n")[0] || "Failed")
            NetworkService.poll()
            after.restart()
        }
    }
    Timer { id: after; interval: 900; onTriggered: root.scan() }
}
