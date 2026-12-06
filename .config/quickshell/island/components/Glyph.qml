// Glyph.qml - small vector icons drawn on a Canvas (24x24 design grid), tinted with `tint`.
// kinds: lock logout suspend reboot shutdown wifi bluetooth sun cup dnd theme image apps bell trash volume mute battery
//        mic micmute headphones keyboard mouse phone calc terminal search music
import QtQuick

Canvas {
    id: root
    property string kind: ""
    property color tint: "white"
    property real stroke: 2
    implicitWidth: 22
    implicitHeight: 22

    onTintChanged: requestPaint()
    onKindChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
    onVisibleChanged: if (visible) requestPaint()     // hidden panels never paint their icons

    function rr(ctx, x, y, w, h, r) {
        ctx.moveTo(x + r, y)
        ctx.lineTo(x + w - r, y); ctx.arcTo(x + w, y, x + w, y + r, r)
        ctx.lineTo(x + w, y + h - r); ctx.arcTo(x + w, y + h, x + w - r, y + h, r)
        ctx.lineTo(x + r, y + h); ctx.arcTo(x, y + h, x, y + h - r, r)
        ctx.lineTo(x, y + r); ctx.arcTo(x, y, x + r, y, r)
        ctx.closePath()
    }

    onPaint: {
        if (!visible || width < 1 || height < 1 || kind === "") return
        const ctx = getContext("2d")
        ctx.setTransform(1, 0, 0, 1, 0, 0)
        ctx.clearRect(0, 0, width, height)
        const k = width / 24
        ctx.scale(k, k)
        ctx.strokeStyle = tint
        ctx.fillStyle = tint
        ctx.lineWidth = stroke
        ctx.lineCap = "round"
        ctx.lineJoin = "round"
        const PI = Math.PI

        switch (kind) {
        case "lock":
            ctx.beginPath(); rr(ctx, 5, 11, 14, 10, 2.5); ctx.stroke()
            ctx.beginPath(); ctx.moveTo(8.5, 11); ctx.lineTo(8.5, 8)
            ctx.arc(12, 8, 3.5, PI, 0, false); ctx.lineTo(15.5, 11); ctx.stroke()
            ctx.beginPath(); ctx.arc(12, 16, 1.4, 0, 2 * PI); ctx.fill()
            break
        case "logout":
            ctx.beginPath(); ctx.moveTo(10, 4); ctx.lineTo(5, 4); ctx.lineTo(5, 20); ctx.lineTo(10, 20); ctx.stroke()
            ctx.beginPath(); ctx.moveTo(9, 12); ctx.lineTo(20, 12)
            ctx.moveTo(16, 8); ctx.lineTo(20, 12); ctx.lineTo(16, 16); ctx.stroke()
            break
        case "suspend":                          // crescent moon
            ctx.beginPath()
            ctx.arc(11, 12, 8, -1.2217, 0.8727, true)
            ctx.arc(18.88, 10.6, 8, 1.92, 4.0, false)
            ctx.closePath(); ctx.fill()
            break
        case "reboot":
            ctx.beginPath(); ctx.arc(12, 12, 7.5, -1.0, 4.4, false); ctx.stroke()
            ctx.beginPath(); ctx.moveTo(13.03, 3.8); ctx.lineTo(10.56, 7.53); ctx.lineTo(8.84, 2.2); ctx.closePath(); ctx.fill()
            break
        case "shutdown":
            ctx.beginPath(); ctx.arc(12, 12.5, 7.5, -0.97, 4.11, false); ctx.stroke()
            ctx.beginPath(); ctx.moveTo(12, 3); ctx.lineTo(12, 11.5); ctx.stroke()
            break
        case "wifi":
            ctx.beginPath(); ctx.arc(12, 19, 1.6, 0, 2 * PI); ctx.fill()
            for (const r of [5.5, 9.5, 13.5]) { ctx.beginPath(); ctx.arc(12, 19, r, -2.36, -0.785, false); ctx.stroke() }
            break
        case "bluetooth":
            ctx.beginPath()
            ctx.moveTo(7, 8); ctx.lineTo(17, 16); ctx.lineTo(12, 20); ctx.lineTo(12, 4); ctx.lineTo(17, 8); ctx.lineTo(7, 16)
            ctx.stroke()
            break
        case "sun":
            ctx.beginPath(); ctx.arc(12, 12, 4, 0, 2 * PI); ctx.stroke()
            for (let i = 0; i < 8; i++) {
                const a = i * PI / 4
                ctx.beginPath()
                ctx.moveTo(12 + 7 * Math.cos(a), 12 + 7 * Math.sin(a))
                ctx.lineTo(12 + 10 * Math.cos(a), 12 + 10 * Math.sin(a))
                ctx.stroke()
            }
            break
        case "cup":
            ctx.beginPath()
            ctx.moveTo(5, 9); ctx.lineTo(5, 15); ctx.quadraticCurveTo(5, 19, 9, 19)
            ctx.lineTo(11, 19); ctx.quadraticCurveTo(15, 19, 15, 15); ctx.lineTo(15, 9); ctx.closePath(); ctx.stroke()
            ctx.beginPath(); ctx.arc(16, 12.5, 3, -PI / 2, PI / 2, false); ctx.stroke()
            ctx.beginPath()
            ctx.moveTo(8, 2.5); ctx.quadraticCurveTo(6.5, 4.5, 8, 6.5)
            ctx.moveTo(12, 2.5); ctx.quadraticCurveTo(10.5, 4.5, 12, 6.5)
            ctx.stroke()
            break
        case "dnd":
            ctx.beginPath(); ctx.arc(12, 12, 9, 0, 2 * PI); ctx.stroke()
            ctx.beginPath(); ctx.moveTo(7.5, 12); ctx.lineTo(16.5, 12); ctx.stroke()
            break
        case "bell":
            ctx.beginPath()
            ctx.moveTo(5.5, 17.5); ctx.lineTo(7, 15.5); ctx.lineTo(7, 10.5)
            ctx.arc(12, 10.5, 5, PI, 2 * PI, false)
            ctx.lineTo(17, 15.5); ctx.lineTo(18.5, 17.5); ctx.closePath(); ctx.stroke()
            ctx.beginPath(); ctx.arc(12, 20, 1.6, 0, PI, false); ctx.stroke()
            break
        case "trash":
            ctx.beginPath(); ctx.moveTo(5, 7); ctx.lineTo(19, 7)
            ctx.moveTo(10, 7); ctx.lineTo(10, 4.5); ctx.lineTo(14, 4.5); ctx.lineTo(14, 7); ctx.stroke()
            ctx.beginPath(); ctx.moveTo(6.5, 7); ctx.lineTo(7.5, 20); ctx.lineTo(16.5, 20); ctx.lineTo(17.5, 7); ctx.stroke()
            ctx.beginPath(); ctx.moveTo(10.5, 11); ctx.lineTo(10.5, 16); ctx.moveTo(13.5, 11); ctx.lineTo(13.5, 16); ctx.stroke()
            break
        case "image":
            ctx.beginPath(); rr(ctx, 3, 4, 18, 16, 3); ctx.stroke()
            ctx.beginPath(); ctx.arc(8.5, 9.5, 1.8, 0, 2 * PI); ctx.fill()
            ctx.beginPath(); ctx.moveTo(3.5, 17); ctx.lineTo(9, 12); ctx.lineTo(13, 16); ctx.lineTo(16, 13); ctx.lineTo(20.5, 17.5); ctx.stroke()
            break
        case "apps":
            for (const o of [[4, 4], [13.5, 4], [4, 13.5], [13.5, 13.5]]) { ctx.beginPath(); rr(ctx, o[0], o[1], 6.5, 6.5, 1.6); ctx.stroke() }
            break
        case "volume":
            ctx.beginPath(); ctx.moveTo(4, 9.5); ctx.lineTo(8, 9.5); ctx.lineTo(13, 5); ctx.lineTo(13, 19); ctx.lineTo(8, 14.5); ctx.lineTo(4, 14.5); ctx.closePath(); ctx.stroke()
            ctx.beginPath(); ctx.arc(13, 12, 4.5, -0.9, 0.9, false); ctx.stroke()
            ctx.beginPath(); ctx.arc(13, 12, 8.5, -0.9, 0.9, false); ctx.stroke()
            break
        case "mute":
            ctx.beginPath(); ctx.moveTo(4, 9.5); ctx.lineTo(8, 9.5); ctx.lineTo(13, 5); ctx.lineTo(13, 19); ctx.lineTo(8, 14.5); ctx.lineTo(4, 14.5); ctx.closePath(); ctx.stroke()
            ctx.beginPath(); ctx.moveTo(17, 9.5); ctx.lineTo(22, 14.5); ctx.moveTo(22, 9.5); ctx.lineTo(17, 14.5); ctx.stroke()
            break
        case "battery":
            ctx.beginPath(); rr(ctx, 3, 7, 16, 10, 2.2); ctx.stroke()
            ctx.beginPath(); ctx.moveTo(21.5, 10.5); ctx.lineTo(21.5, 13.5); ctx.stroke()
            ctx.beginPath(); rr(ctx, 5.5, 9.5, 8, 5, 0.8); ctx.fill()
            break
        case "mic":
            ctx.beginPath(); rr(ctx, 9, 3, 6, 11, 3); ctx.stroke()
            ctx.beginPath(); ctx.arc(12, 11, 6.5, 0, PI, false); ctx.stroke()
            ctx.beginPath(); ctx.moveTo(12, 17.5); ctx.lineTo(12, 21); ctx.moveTo(8.5, 21); ctx.lineTo(15.5, 21); ctx.stroke()
            break
        case "micmute":
            ctx.beginPath(); rr(ctx, 9, 3, 6, 11, 3); ctx.stroke()
            ctx.beginPath(); ctx.arc(12, 11, 6.5, 0, PI, false); ctx.stroke()
            ctx.beginPath(); ctx.moveTo(12, 17.5); ctx.lineTo(12, 21); ctx.moveTo(8.5, 21); ctx.lineTo(15.5, 21); ctx.stroke()
            ctx.beginPath(); ctx.moveTo(4, 4); ctx.lineTo(20, 20); ctx.stroke()
            break
        case "headphones":
            ctx.beginPath(); ctx.arc(12, 13, 7.5, PI, 2 * PI, false); ctx.stroke()
            ctx.beginPath(); rr(ctx, 4.5, 13, 4, 7, 1.5); ctx.stroke()
            ctx.beginPath(); rr(ctx, 15.5, 13, 4, 7, 1.5); ctx.stroke()
            break
        case "keyboard":
            ctx.beginPath(); rr(ctx, 3, 6.5, 18, 11, 2.5); ctx.stroke()
            for (const k of [[6.5, 9.5], [10, 9.5], [13.5, 9.5], [17, 9.5]]) ctx.fillRect(k[0], k[1], 1.8, 1.6)
            ctx.fillRect(8, 13.5, 8, 1.6)
            break
        case "mouse":
            ctx.beginPath(); rr(ctx, 7, 3, 10, 18, 5); ctx.stroke()
            ctx.beginPath(); ctx.moveTo(12, 3.5); ctx.lineTo(12, 9.5); ctx.stroke()
            break
        case "phone":
            ctx.beginPath(); rr(ctx, 7, 3, 10, 18, 2.5); ctx.stroke()
            ctx.beginPath(); ctx.arc(12, 18, 1, 0, 2 * PI); ctx.fill()
            break
        case "calc":
            ctx.beginPath(); rr(ctx, 5, 3, 14, 18, 2.5); ctx.stroke()
            ctx.beginPath(); rr(ctx, 8, 6, 8, 4, 1); ctx.stroke()
            for (const r of [14, 17.5]) for (const c of [9, 12, 15]) { ctx.beginPath(); ctx.arc(c, r, 1, 0, 2 * PI); ctx.fill() }
            break
        case "terminal":
            ctx.beginPath(); rr(ctx, 3, 5, 18, 14, 2.5); ctx.stroke()
            ctx.beginPath(); ctx.moveTo(7, 10); ctx.lineTo(10, 12.5); ctx.lineTo(7, 15); ctx.stroke()
            ctx.beginPath(); ctx.moveTo(12, 15); ctx.lineTo(17, 15); ctx.stroke()
            break
        case "search":
            ctx.beginPath(); ctx.arc(10.5, 10.5, 6.5, 0, 2 * PI); ctx.stroke()
            ctx.beginPath(); ctx.moveTo(15.5, 15.5); ctx.lineTo(20, 20); ctx.stroke()
            break
        case "music":
            ctx.beginPath(); ctx.arc(8, 17, 3, 0, 2 * PI); ctx.fill()
            ctx.beginPath(); ctx.arc(17, 15, 3, 0, 2 * PI); ctx.fill()
            ctx.beginPath(); ctx.moveTo(11, 17); ctx.lineTo(11, 6); ctx.lineTo(20, 4); ctx.lineTo(20, 15); ctx.stroke()
            break
        case "theme":                            // half-filled circle
            ctx.beginPath(); ctx.arc(12, 12, 9, 0, 2 * PI); ctx.stroke()
            ctx.beginPath(); ctx.arc(12, 12, 9, -PI / 2, PI / 2, false); ctx.closePath(); ctx.fill()
            break
        }
    }
}
