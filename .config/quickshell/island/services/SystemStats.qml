// SystemStats.qml - CPU (total + per core), RAM, disk, temperatures, GPU, network speed and uptime,
// sampled only while the control center is showing.
// Everything is read straight from /proc and /sys through FileView (no process spawn per tick).
// `df` runs when the card opens and then every ~30 s. Sensors are discovered once per session by a tiny
// shell probe. NVIDIA GPU stats use `nvidia-smi` and are opt-in (Config.statsNvidia) because polling it
// keeps a sleeping hybrid-laptop dGPU awake.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs

Singleton {
    id: root
    property bool active: false

    // ---- cpu / memory / disk
    property real cpu: 0
    property var cores: []               // per-core percent, index = core number
    readonly property int coreCount: cores.length
    property real mem: 0
    property real memTotal: 0            // bytes
    property real memUsed: 0             // bytes
    property string diskPath: "/"        // which mount to report, like waybar's disk module
    property real diskTotal: 0           // bytes
    property real diskUsed: 0            // bytes
    readonly property real disk: diskTotal > 0 ? 100 * diskUsed / diskTotal : 0

    // ---- sensors (-1 = not available on this machine)
    property real cpuTemp: -1            // deg C
    property real gpuTemp: -1
    property real gpuUse: -1             // percent
    property string cpuTempPath: ""
    property string gpuTempPath: ""
    property string gpuBusyPath: ""
    property bool nvidia: false
    readonly property bool hot: Math.max(cpuTemp, gpuTemp) >= 80

    // ---- network (bytes per second, all real interfaces summed) and uptime
    property real netDown: 0
    property real netUp: 0
    property real uptime: 0              // seconds

    readonly property string tempText: {
        const p = []
        if (cpuTemp >= 0) p.push("cpu " + Math.round(cpuTemp) + "°")
        if (gpuTemp >= 0) p.push("gpu " + Math.round(gpuTemp) + "°")
        return p.join("   ")
    }
    readonly property string netText: "↓ " + fmtRate(netDown) + "   ↑ " + fmtRate(netUp)
    readonly property string uptimeText: {
        const s = Math.floor(uptime)
        const d = Math.floor(s / 86400), h = Math.floor((s % 86400) / 3600), m = Math.floor((s % 3600) / 60)
        return d > 0 ? d + "d " + h + "h" : (h > 0 ? h + "h " + m + "m" : m + "m")
    }

    function fmtRate(b) {
        if (b >= 1048576) return (b / 1048576).toFixed(1) + " MB/s"
        if (b >= 1024) return Math.round(b / 1024) + " KB/s"
        return Math.round(b) + " B/s"
    }

    // ---- private state
    property real _idle: 0
    property real _total: 0
    property var _cIdle: []
    property var _cTotal: []
    property real _rx: 0
    property real _tx: 0
    property real _netT: 0
    property int _tick: 0
    property bool _probed: false

    function parseStat(text) {
        const lines = text.split("\n")
        const next = []
        for (let i = 0; i < lines.length; i++) {
            const l = lines[i]
            if (!l.startsWith("cpu")) break
            const f = l.trim().split(/\s+/)
            const c = f.slice(1).map(Number)
            if (c.length < 4) continue
            const idle = c[3] + (c[4] || 0)
            const total = c.reduce((a, b) => a + b, 0)
            if (f[0] === "cpu") {
                if (_total > 0 && total > _total) cpu = 100 * (1 - (idle - _idle) / (total - _total))
                _idle = idle; _total = total
            } else {
                const n = parseInt(f[0].slice(3))
                const pi = _cIdle[n], pt = _cTotal[n]
                next[n] = (pt !== undefined && total > pt) ? 100 * (1 - (idle - pi) / (total - pt)) : 0
                _cIdle[n] = idle; _cTotal[n] = total
            }
        }
        cores = next
    }
    function parseMem(text) {
        let mt = 0, ma = 0
        const lines = text.split("\n")
        for (let i = 0; i < lines.length && (mt === 0 || ma === 0); i++) {
            const l = lines[i]
            if (l.startsWith("MemTotal")) mt = parseInt(l.split(/\s+/)[1])
            else if (l.startsWith("MemAvailable")) ma = parseInt(l.split(/\s+/)[1])
        }
        if (mt > 0) { mem = 100 * (1 - ma / mt); memTotal = mt * 1024; memUsed = (mt - ma) * 1024 }
    }
    function parseNet(text) {
        const lines = text.split("\n")
        let rx = 0, tx = 0
        for (let i = 2; i < lines.length; i++) {
            const l = lines[i]
            const c = l.indexOf(":")
            if (c < 0) continue
            const name = l.slice(0, c).trim()
            if (name === "lo" || /^(veth|docker|br-|virbr|tun|tap)/.test(name)) continue
            const f = l.slice(c + 1).trim().split(/\s+/)
            rx += Number(f[0]) || 0
            tx += Number(f[8]) || 0
        }
        const now = Date.now()
        if (_netT > 0 && now > _netT) {
            const dt = (now - _netT) / 1000
            netDown = rx >= _rx ? (rx - _rx) / dt : 0      // counter reset (interface came and went) -> 0
            netUp = tx >= _tx ? (tx - _tx) / dt : 0
        }
        _rx = rx; _tx = tx; _netT = now
    }
    function parseProbe(text) {
        const prio = { coretemp: 0, k10temp: 0, zenpower: 0, cpu_thermal: 1, acpitz: 2 }
        let best = 99
        const lines = text.split("\n")
        for (let i = 0; i < lines.length; i++) {
            const f = lines[i].trim().split(" ")
            if (f[0] === "cpu" && f.length >= 3 && prio[f[1]] !== undefined && prio[f[1]] < best) { best = prio[f[1]]; cpuTempPath = f[2] }
            else if (f[0] === "gputemp" && f.length >= 3 && gpuTempPath === "") gpuTempPath = f[2]
            else if (f[0] === "gpubusy" && f.length >= 2) gpuBusyPath = f[1]
            else if (f[0] === "nvidia" && Config.statsNvidia) nvidia = true
        }
    }

    FileView { id: statFile; path: "/proc/stat"; printErrors: false; onLoaded: root.parseStat(text()) }
    FileView { id: memFile; path: "/proc/meminfo"; printErrors: false; onLoaded: root.parseMem(text()) }
    FileView { id: netFile; path: "/proc/net/dev"; printErrors: false; onLoaded: root.parseNet(text()) }
    FileView { id: upFile; path: "/proc/uptime"; printErrors: false; onLoaded: root.uptime = parseFloat(text().split(" ")[0]) || 0 }
    FileView { id: cpuTempFile; path: root.cpuTempPath; printErrors: false; onLoaded: root.cpuTemp = (parseInt(text()) || 0) / 1000 }
    FileView { id: gpuTempFile; path: root.gpuTempPath; printErrors: false; onLoaded: root.gpuTemp = (parseInt(text()) || 0) / 1000 }
    FileView { id: gpuBusyFile; path: root.gpuBusyPath; printErrors: false; onLoaded: root.gpuUse = parseInt(text()) }

    Run {
        id: diskRun
        onDone: text => {
            // `df -B1 -P <path>`: filesystem total used available capacity mount
            const lines = text.split("\n")
            for (let i = lines.length - 1; i >= 0; i--) {
                const f = lines[i].trim().split(/\s+/)
                if (f.length >= 6 && !isNaN(parseFloat(f[1]))) {
                    root.diskTotal = parseFloat(f[1]); root.diskUsed = parseFloat(f[2])
                    break
                }
            }
        }
    }

    // one-off sensor discovery: lines of  "cpu <hwmon name> <temp file>", "gputemp ...", "gpubusy <file>", "nvidia"
    Run {
        id: probe
        onDone: text => root.parseProbe(text)
    }
    Run {
        id: nvRun
        onDone: text => {
            const f = text.split(",")
            if (f.length >= 2) { root.gpuUse = parseInt(f[0]); root.gpuTemp = parseInt(f[1]) }
        }
    }

    Timer {
        interval: 1500; repeat: true; running: root.active; triggeredOnStart: true
        onTriggered: {
            statFile.reload()
            memFile.reload()
            netFile.reload()
            upFile.reload()
            if (root.cpuTempPath !== "") cpuTempFile.reload()
            if (root.gpuTempPath !== "") gpuTempFile.reload()
            if (root.gpuBusyPath !== "") gpuBusyFile.reload()
            if (root.nvidia && root._tick % 2 === 0)
                nvRun.run(["nvidia-smi", "--query-gpu=utilization.gpu,temperature.gpu", "--format=csv,noheader,nounits"])
            if (root._tick % 20 === 0)
                diskRun.run(["sh", "-c", "df -B1 -P \"$1\" 2>/dev/null | tail -n1", "sh", root.diskPath])
            root._tick++
        }
    }
    onActiveChanged: {
        _total = 0; _tick = 0; _netT = 0; _cIdle = []; _cTotal = []
        if (active && !_probed) {
            _probed = true
            probe.run(["sh", "-c",
                "for d in /sys/class/hwmon/hwmon*; do n=$(cat \"$d/name\" 2>/dev/null); " +
                "case \"$n\" in " +
                "coretemp|k10temp|zenpower|cpu_thermal|acpitz) [ -f \"$d/temp1_input\" ] && echo \"cpu $n $d/temp1_input\";; " +
                "amdgpu|radeon|nouveau) [ -f \"$d/temp1_input\" ] && echo \"gputemp $n $d/temp1_input\";; " +
                "esac; done; " +
                "for g in /sys/class/drm/card*/device/gpu_busy_percent; do [ -f \"$g\" ] && { echo \"gpubusy $g\"; break; }; done; " +
                "command -v nvidia-smi >/dev/null 2>&1 && echo nvidia; exit 0"])
        }
    }
}
