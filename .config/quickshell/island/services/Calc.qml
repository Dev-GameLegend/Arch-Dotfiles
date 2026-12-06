pragma Singleton
// Calc.qml - small, safe expression evaluator for the launcher (no eval()).
// NOTE: keep "pragma Singleton" on line 1 and no braces in the header comments:
// Quickshell scans only the top of each file to register singletons.
//   operators: + - * / % ^ **  ( )      implicit multiply: 2pi, 3(4+1)
//   constants: pi e tau phi
//   functions: sqrt cbrt abs sign sin cos tan asin acos atan atan2 sinh cosh tanh ln log log2 exp
//              round floor ceil trunc min max pow hypot deg rad
// evaluate(text) returns an object with: ok, value, text, error
import QtQuick
import Quickshell

Singleton {
    id: root

    readonly property var consts: ({ pi: Math.PI, e: Math.E, tau: 2 * Math.PI, phi: (1 + Math.sqrt(5)) / 2 })
    readonly property var funcs: ({
        sqrt: Math.sqrt, cbrt: Math.cbrt, abs: Math.abs, sign: Math.sign,
        sin: Math.sin, cos: Math.cos, tan: Math.tan,
        asin: Math.asin, acos: Math.acos, atan: Math.atan, atan2: Math.atan2,
        sinh: Math.sinh, cosh: Math.cosh, tanh: Math.tanh,
        ln: Math.log, log: Math.log10, log2: Math.log2, exp: Math.exp,
        round: Math.round, floor: Math.floor, ceil: Math.ceil, trunc: Math.trunc,
        min: Math.min, max: Math.max, pow: Math.pow, hypot: Math.hypot,
        deg: function (x) { return x * 180 / Math.PI },
        rad: function (x) { return x * Math.PI / 180 }
    })

    function has(obj, key) { return Object.prototype.hasOwnProperty.call(obj, key) }

    function tokenize(s) {
        const out = []
        const ops = { "×": "*", "÷": "/", "−": "-" }
        let i = 0
        while (i < s.length) {
            const c = s.charAt(i)
            if (c === " " || c === "\t") { i++; continue }
            if ((c >= "0" && c <= "9") || c === ".") {
                let j = i
                while (j < s.length && ((s.charAt(j) >= "0" && s.charAt(j) <= "9") || s.charAt(j) === "." || s.charAt(j) === "_")) j++
                const m = /^[eE][+-]?[0-9]+/.exec(s.slice(j))     // 1e3 is a number, but "2e" is 2 * e
                if (m) j += m[0].length
                const v = Number(s.slice(i, j).replace(/_/g, ""))
                if (isNaN(v)) throw new Error("bad number")
                out.push({ t: "num", v: v })
                i = j
                continue
            }
            if (/[A-Za-z]/.test(c)) {
                let j = i
                while (j < s.length && /[A-Za-z0-9]/.test(s.charAt(j))) j++
                out.push({ t: "id", v: s.slice(i, j).toLowerCase() })
                i = j
                continue
            }
            if (c === "*" && s.charAt(i + 1) === "*") { out.push({ t: "op", v: "^" }); i += 2; continue }
            const o = has(ops, c) ? ops[c] : c
            if ("+-*/^%(),".indexOf(o) >= 0) { out.push({ t: "op", v: o }); i++; continue }
            throw new Error("unexpected '" + c + "'")
        }
        return out
    }

    function fmt(v) {
        if (Number.isInteger(v) && Math.abs(v) < 1e15) return String(v)
        const a = Math.abs(v)
        if (a !== 0 && (a >= 1e15 || a < 1e-6)) return v.toExponential(8).replace(/\.?0+e/, "e")
        return String(parseFloat(v.toPrecision(12)))
    }

    function evaluate(src) {
        const s = String(src).trim()
        if (s === "") return { ok: false, value: 0, text: "", error: "" }

        let toks = []
        let p = 0
        function peek() { return p < toks.length ? toks[p] : null }
        function isOp(v) { const t = peek(); return t !== null && t.t === "op" && t.v === v }

        function expr() {
            let v = term()
            while (isOp("+") || isOp("-")) {
                const o = toks[p++].v
                const r = term()
                v = (o === "+") ? v + r : v - r
            }
            return v
        }
        function term() {
            let v = unary()
            for (;;) {
                if (isOp("*") || isOp("/") || isOp("%")) {
                    const o = toks[p++].v
                    const r = unary()
                    v = (o === "*") ? v * r : ((o === "/") ? v / r : v % r)
                } else {
                    const t = peek()
                    if (t !== null && (t.t === "num" || t.t === "id" || (t.t === "op" && t.v === "(")))
                        v = v * unary()                       // implicit multiplication
                    else break
                }
            }
            return v
        }
        function unary() {
            if (isOp("-")) { p++; return -unary() }
            if (isOp("+")) { p++; return unary() }
            return power()
        }
        function power() {
            const b = atom()
            if (isOp("^")) { p++; return Math.pow(b, unary()) }   // right associative, -2^2 = -4
            return b
        }
        function atom() {
            const t = peek()
            if (t === null) throw new Error("unexpected end")
            p++
            if (t.t === "num") return t.v
            if (t.t === "id") {
                if (isOp("(")) {
                    p++
                    const args = []
                    if (!isOp(")")) {
                        args.push(expr())
                        while (isOp(",")) { p++; args.push(expr()) }
                    }
                    if (!isOp(")")) throw new Error("missing )")
                    p++
                    if (!root.has(root.funcs, t.v)) throw new Error("unknown function " + t.v)
                    return root.funcs[t.v].apply(null, args)
                }
                if (root.has(root.consts, t.v)) return root.consts[t.v]
                throw new Error("unknown name " + t.v)
            }
            if (t.t === "op" && t.v === "(") {
                const v = expr()
                if (!isOp(")")) throw new Error("missing )")
                p++
                return v
            }
            throw new Error("unexpected '" + t.v + "'")
        }

        try {
            toks = tokenize(s)
            const v = expr()
            if (p < toks.length) throw new Error("unexpected '" + toks[p].v + "'")
            if (typeof v !== "number" || isNaN(v)) throw new Error("not a number")
            if (!isFinite(v)) throw new Error("overflow or divide by zero")
            return { ok: true, value: v, text: fmt(v), error: "" }
        } catch (e) {
            return { ok: false, value: 0, text: "", error: String(e.message || e) }
        }
    }
}
