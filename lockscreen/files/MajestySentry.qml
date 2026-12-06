import QtQuick

// Majesty sentry: a wireframe 3D turret on the lockscreen that tracks the
// cursor with a laser, locks onto the password field while typing and fires
// when a password is rejected. Pure QML: the model is built from boxes and
// cylinders and drawn with hidden-line removal on a Canvas.
Item {
    id: sentry

    // ── inputs from LockScreenUi ──
    property real targetX: width / 2
    property real targetY: height / 2
    property bool active: false          // lockscreen UI visible
    property bool typing: false          // something typed in the password box
    property Item lockTarget: null       // the password box

    // only on wide screens, where there is room next to the login form
    readonly property bool wide: width / Math.max(1, height) >= 2.0
    visible: wide
    opacity: active ? 1.0 : 0.55
    Behavior on opacity { NumberAnimation { duration: 600 } }

    readonly property color lineColor: "#ece7e3"
    readonly property color red: "#ff2d2d"

    // ── layout ──
    readonly property real u: height / 1080 * 1.35
    readonly property real originX: width * 0.775
    readonly property real originY: height * 0.84
    readonly property real camAz: -0.62     // 3/4 view
    readonly property real camEl: 0.30      // looking slightly down
    readonly property real focal: 1500

    // ── animated state ──
    property real yaw: -0.8
    property real pitch: 0.12
    property real recoil: 0
    property real flash: 0
    property real denied: 0
    property real shake: 0
    property real laser: 0
    property real idleTime: 99
    property real timeScale: 1.0      // debug: slow motion
    property real scanPhase: 0
    property real tracerAlpha: 0
    property point tracerTo: Qt.point(0, 0)
    property string status: "SENTRY SCANNING"
    property bool firedRight: false

    onTargetXChanged: idleTime = 0
    onTargetYChanged: idleTime = 0

    // called when a password is rejected: snap onto the field, then shoot
    property real fireDelay: 0
    function fire() {
        denied = 1.0
        fireDelay = 0.28
    }
    function shoot() {
        recoil = 1.0
        flash = 1.0
        shake = 1.0
        tracerAlpha = 1.0
        firedRight = !firedRight
    }

    function lockTargetPoint() {
        if (!lockTarget)
            return null
        return lockTarget.mapToItem(sentry, lockTarget.width / 2, lockTarget.height / 2)
    }

    // ── 3D math ──
    readonly property real pivotY: 200

    function rotY(p, a) {
        const c = Math.cos(a), s = Math.sin(a)
        return [p[0] * c + p[2] * s, p[1], -p[0] * s + p[2] * c]
    }
    function rotX(p, a) {
        const c = Math.cos(a), s = Math.sin(a)
        return [p[0], p[1] * c - p[2] * s, p[1] * s + p[2] * c]
    }
    // model -> view space for a part of the given group
    function toView(p, group) {
        let q = p
        if (group === 2) {
            q = [q[0], q[1] - pivotY, q[2] - recoilZ]
            q = rotX(q, -pitch)
            q = [q[0], q[1] + pivotY, q[2]]
        }
        if (group >= 1)
            q = rotY(q, yaw)
        q = rotY(q, camAz)
        return rotX(q, camEl)
    }
    property real recoilZ: 0
    function project(v) {
        const s = focal / (focal - v[2])
        return [originX + v[0] * s * u + shakeX, originY - v[1] * s * u + shakeY]
    }
    property real shakeX: 0
    property real shakeY: 0

    function aimAt(tx, ty) {
        const pv = project(rotX(rotY([0, pivotY, 0], camAz), camEl))
        let v = [(tx - pv[0]) / u, -(ty - pv[1]) / u, 420]
        v = rotX(v, -camEl)
        v = rotY(v, -camAz)
        const y = Math.atan2(v[0], v[2])
        const p = Math.atan2(v[1], Math.sqrt(v[0] * v[0] + v[2] * v[2]))
        return [y, Math.max(-0.30, Math.min(0.95, p))]
    }

    // ── model ──
    property var parts: []

    function box(g, x0, x1, y0, y1, z0, z1, rot, col) {
        let P = [[x0, y0, z0], [x1, y0, z0], [x1, y1, z0], [x0, y1, z0],
                 [x0, y0, z1], [x1, y0, z1], [x1, y1, z1], [x0, y1, z1]]
        if (rot)
            P = P.map(p => rotY(p, rot))
        const F = [[0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], [3, 2, 6, 7], [0, 3, 7, 4], [1, 2, 6, 5]]
        const faces = F.map(f => ({ idx: f, hard: [true, true, true, true], nb: [-1, -1, -1, -1] }))
        let c = [(x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2]
        if (rot)
            c = rotY(c, rot)
        return { group: g, V: P, faces: faces, center: c, color: col || "" }
    }

    // cylinder along axis ('x'|'y'|'z') starting at point a, length len (may be negative)
    function cyl(g, axis, a, len, r0, r1, n, facet, col) {
        const ring = (r, d) => {
            const out = []
            for (let i = 0; i < n; i++) {
                const t = (i / n) * Math.PI * 2 + (facet ? Math.PI / n : 0)
                const c = Math.cos(t) * r, s = Math.sin(t) * r
                if (axis === "y") out.push([a[0] + c, a[1] + d, a[2] + s])
                else if (axis === "x") out.push([a[0] + d, a[1] + c, a[2] + s])
                else out.push([a[0] + c, a[1] + s, a[2] + d])
            }
            return out
        }
        const V = ring(r0, 0).concat(ring(r1, len))
        const faces = []
        const capA = [], capB = []
        for (let i = 0; i < n; i++) {
            const j = (i + 1) % n
            faces.push({ idx: [i, j, n + j, n + i],
                         hard: [true, !!facet, true, !!facet],
                         nb: [-1, j, -1, (i + n - 1) % n] })
            capA.push(n - 1 - i)
            capB.push(n + i)
        }
        faces.push({ idx: capA, hard: capA.map(() => true), nb: capA.map(() => -1) })
        faces.push({ idx: capB, hard: capB.map(() => true), nb: capB.map(() => -1) })
        const c = axis === "y" ? [a[0], a[1] + len / 2, a[2]]
                : axis === "x" ? [a[0] + len / 2, a[1], a[2]] : [a[0], a[1], a[2] + len / 2]
        return { group: g, V: V, faces: faces, center: c, color: col || "" }
    }

    function line(g, p0, p1) {
        return { group: g, line: [p0, p1], center: [(p0[0] + p1[0]) / 2, (p0[1] + p1[1]) / 2, (p0[2] + p1[2]) / 2] }
    }

    function buildModel() {
        const m = []
        // static base
        for (let k = 0; k < 4; k++)
            m.push(box(0, 70, 118, 0, 8, -12, 12, Math.PI / 4 + k * Math.PI / 2))
        m.push(cyl(0, "y", [0, 0, 0], 10, 88, 88, 8, true))
        m.push(cyl(0, "y", [0, 10, 0], 20, 62, 58, 24, false))
        m.push(cyl(0, "y", [0, 30, 0], 80, 50, 34, 24, false))
        m.push(cyl(0, "y", [0, 110, 0], 14, 46, 46, 24, false))
        // yaw assembly
        m.push(cyl(1, "y", [0, 124, 0], 12, 54, 54, 28, false))
        m.push(box(1, -42, 42, 136, 150, -36, 30))
        m.push(box(1, 30, 42, 150, 224, -30, 26))
        m.push(box(1, -42, -30, 150, 224, -30, 26))
        m.push(cyl(1, "x", [42, pivotY, 0], 9, 17, 17, 16, false))
        m.push(cyl(1, "x", [-42, pivotY, 0], -9, 17, 17, 16, false))
        m.push(box(1, 42, 50, 138, 160, -16, 4))       // cable box
        // pitch assembly (gun)
        m.push(box(2, -28, 28, 182, 218, -60, 54))
        m.push(box(2, -22, 22, 186, 214, -80, -60))
        m.push(box(2, -18, 10, 218, 232, -52, -18))    // feed cover
        for (let k = 0; k < 5; k++)
            m.push(box(2, 8, 24, 218, 226, -10 + k * 12, -4 + k * 12))   // rail teeth
        m.push(box(2, -12, 2, 218, 236, 4, 18))        // scope mount
        m.push(cyl(2, "z", [-5, 244, -34], 74, 7, 7, 16, false))
        m.push(cyl(2, "z", [-5, 244, 38], 10, 9.5, 9.5, 16, false, "red"))
        m.push(line(2, [-15, 232, -44], [-15, 292, -52]))
        for (const sx of [-11, 11]) {
            m.push(cyl(2, "z", [sx, pivotY, 54], 40, 9.5, 9.5, 16, false))
            m.push(cyl(2, "z", [sx, pivotY, 94], 112, 5.5, 5.5, 12, false))
            m.push(cyl(2, "z", [sx, pivotY, 206], 16, 8, 8, 8, true, "red"))
        }
        parts = m
    }

    Component.onCompleted: buildModel()

    // ── animation ──
    FrameAnimation {
        running: sentry.visible
        onTriggered: {
            const dt = Math.min(0.05, frameTime) * sentry.timeScale
            sentry.step(dt)
            const key = [sentry.yaw, sentry.pitch, sentry.recoilZ, sentry.flash, sentry.shakeX, sentry.shakeY]
            const last = sentry.lastKey
            let dirty = !last
            for (let i = 0; !dirty && i < key.length; i++)
                dirty = Math.abs(key[i] - last[i]) > 0.0004
            if (dirty) {
                sentry.lastKey = key
                canvas.requestPaint()
            }
            sentry.updateOverlay()
        }
    }

    function angleTo(cur, want) {
        let d = want - cur
        while (d > Math.PI) d -= Math.PI * 2
        while (d < -Math.PI) d += Math.PI * 2
        return d
    }

    function step(dt) {
        idleTime += dt
        let want = null, k = 7, laserOn = false
        const box = lockTargetPoint()
        if (denied > 0 && box) {
            want = aimAt(box.x, box.y); k = 18; status = "ACCESS DENIED"
        } else if (typing && box) {
            want = aimAt(box.x, box.y); k = 9; laserOn = true; status = "TARGET LOCKED"
        } else if (active && idleTime < 6) {
            want = aimAt(targetX, targetY); laserOn = true; status = "SENTRY TRACKING"
        } else {
            scanPhase += dt * 0.55
            want = [-0.75 + Math.sin(scanPhase) * 0.85, 0.10 + Math.sin(scanPhase * 0.63) * 0.10]
            k = 2.2; status = "SENTRY SCANNING"
        }
        const a = 1 - Math.exp(-dt * k)
        yaw += angleTo(yaw, want[0]) * a
        pitch += (want[1] - pitch) * a
        laser += ((laserOn ? 1 : 0) - laser) * (1 - Math.exp(-dt * 6))

        if (fireDelay > 0) {
            fireDelay -= dt
            if (fireDelay <= 0)
                shoot()
        }
        if (tracerAlpha > 0)
            tracerTo = box ? box : Qt.point(targetX, targetY)
        recoil = Math.max(0, recoil - dt * 3)
        recoilZ = -14 * Math.sin(recoil * Math.PI / 2)
        flash = Math.max(0, flash - dt * 4)
        tracerAlpha = Math.max(0, tracerAlpha - dt * 1.8)
        denied = Math.max(0, denied - dt / 2.4)
        shake = Math.max(0, shake - dt * 4)
        shakeX = (Math.random() - 0.5) * 10 * shake * u
        shakeY = (Math.random() - 0.5) * 6 * shake * u
        yawDeg = ((yaw * 180 / Math.PI) % 360 + 540) % 360 - 180
        pitchDeg = pitch * 180 / Math.PI
    }
    property real yawDeg: 0
    property real pitchDeg: 0
    property var lastKey: null

    // GPU-drawn overlay (laser, tracer, impact): just positions, no painting
    property point scopePt: Qt.point(0, 0)
    property point muzzlePt: Qt.point(0, 0)
    property point laserTo: Qt.point(0, 0)
    function updateOverlay() {
        const sc = project(toView([-5, 244, 48], 2))
        scopePt = Qt.point(sc[0], sc[1])
        const mz = project(toView([firedRight ? 11 : -11, pivotY, 224], 2))
        muzzlePt = Qt.point(mz[0], mz[1])
        const bp = typing ? lockTargetPoint() : null
        laserTo = bp ? bp : Qt.point(targetX, targetY)
    }

    // screen anchor points used by the labels (updated while painting)
    property point pitchAnchor: Qt.point(0, 0)
    property point yawAnchor: Qt.point(0, 0)

    Canvas {
        id: canvas
        x: Math.round(sentry.originX - 330 * sentry.u)
        y: Math.round(sentry.originY - 540 * sentry.u)
        width: Math.round(700 * sentry.u)
        height: Math.round(630 * sentry.u)
        renderStrategy: Canvas.Threaded

        onPaint: {
            const ctx = getContext("2d")
            ctx.reset()
            ctx.clearRect(0, 0, width, height)
            ctx.translate(-x, -y)
            const S = sentry, u = S.u
            ctx.lineJoin = "round"
            ctx.lineCap = "round"

            // ground rings
            const ringPts = (r) => {
                const out = []
                for (let i = 0; i <= 72; i++) {
                    const t = i / 72 * Math.PI * 2
                    out.push(S.project(S.toView([Math.cos(t) * r, 0, Math.sin(t) * r], 0)))
                }
                return out
            }
            ctx.strokeStyle = Qt.rgba(0.93, 0.9, 0.89, 0.35)
            ctx.lineWidth = 1
            ctx.setLineDash([2, 6])
            for (const r of [138, 172]) {
                const rp = ringPts(r)
                ctx.beginPath()
                ctx.moveTo(rp[0][0], rp[0][1])
                for (let i = 1; i < rp.length; i++) ctx.lineTo(rp[i][0], rp[i][1])
                ctx.stroke()
            }
            ctx.setLineDash([])

            // transform + sort parts
            const camPos = [0, 0, S.focal]
            const list = []
            for (const part of S.parts) {
                const cv = S.toView(part.center, part.group)
                list.push({ part: part, z: cv[2] })
            }
            list.sort((a, b) => a.z - b.z)

            for (const it of list) {
                const part = it.part
                if (part.line) {
                    const a = S.project(S.toView(part.line[0], part.group))
                    const b = S.project(S.toView(part.line[1], part.group))
                    ctx.strokeStyle = S.lineColor
                    ctx.lineWidth = 1.1
                    ctx.beginPath(); ctx.moveTo(a[0], a[1]); ctx.lineTo(b[0], b[1]); ctx.stroke()
                    continue
                }
                const TV = part.V.map(p => S.toView(p, part.group))
                const TP = TV.map(v => S.project(v))
                const pc = S.toView(part.center, part.group)
                const fv = part.faces.map(f => f.idx.map(i => TV[i]))
                const front = fv.map(vs => {
                    // outward normal from part center, facing test against the camera
                    let cx = 0, cy = 0, cz = 0
                    for (const v of vs) { cx += v[0]; cy += v[1]; cz += v[2] }
                    cx /= vs.length; cy /= vs.length; cz /= vs.length
                    const e1 = [vs[1][0] - vs[0][0], vs[1][1] - vs[0][1], vs[1][2] - vs[0][2]]
                    const e2 = [vs[2][0] - vs[0][0], vs[2][1] - vs[0][1], vs[2][2] - vs[0][2]]
                    let n = [e1[1] * e2[2] - e1[2] * e2[1], e1[2] * e2[0] - e1[0] * e2[2], e1[0] * e2[1] - e1[1] * e2[0]]
                    if (n[0] * (cx - pc[0]) + n[1] * (cy - pc[1]) + n[2] * (cz - pc[2]) < 0)
                        n = [-n[0], -n[1], -n[2]]
                    return n[0] * (camPos[0] - cx) + n[1] * (camPos[1] - cy) + n[2] * (camPos[2] - cz) > 0
                })
                const isRed = part.color === "red"
                for (let i = 0; i < fv.length; i++) {
                    if (!front[i]) continue
                    const pts = part.faces[i].idx.map(k => TP[k])
                    ctx.beginPath()
                    ctx.moveTo(pts[0][0], pts[0][1])
                    for (let j = 1; j < pts.length; j++) ctx.lineTo(pts[j][0], pts[j][1])
                    ctx.closePath()
                    ctx.fillStyle = isRed ? "#2a0606" : "#060606"
                    ctx.fill()
                    ctx.strokeStyle = isRed ? S.red : S.lineColor
                    ctx.lineWidth = 1.15
                    const f = part.faces[i]
                    ctx.beginPath()
                    for (let j = 0; j < pts.length; j++) {
                        const draw = f.hard[j] || (f.nb[j] >= 0 && !front[f.nb[j]])
                        if (!draw) continue
                        const k = (j + 1) % pts.length
                        ctx.moveTo(pts[j][0], pts[j][1])
                        ctx.lineTo(pts[k][0], pts[k][1])
                    }
                    ctx.stroke()
                }
            }

            const sx = S.firedRight ? 11 : -11
            const muzzle = S.project(S.toView([sx, S.pivotY, 224], 2))
            if (S.flash > 0) {
                const r = 26 * u * S.flash
                const g = ctx.createRadialGradient(muzzle[0], muzzle[1], 0, muzzle[0], muzzle[1], r)
                g.addColorStop(0, Qt.rgba(1, 1, 1, S.flash))
                g.addColorStop(0.35, Qt.rgba(1, 0.35, 0.3, 0.85 * S.flash))
                g.addColorStop(1, Qt.rgba(1, 0.1, 0.1, 0))
                ctx.fillStyle = g
                ctx.beginPath(); ctx.arc(muzzle[0], muzzle[1], r, 0, Math.PI * 2); ctx.fill()
            }

            // label leader lines
            const pa = S.project(S.toView([42, S.pivotY, 0], 1))
            const ya = S.project(S.toView([0, 130, 54], 1))
            const lx = S.originX + 250 * u
            const pl = [lx, S.originY - 300 * u]
            const yl = [lx, S.originY - 150 * u]
            ctx.strokeStyle = Qt.rgba(0.93, 0.9, 0.89, 0.55)
            ctx.lineWidth = 1
            for (const pr of [[pa, pl], [ya, yl]]) {
                ctx.beginPath()
                ctx.moveTo(pr[0][0], pr[0][1])
                ctx.lineTo(pr[1][0] - 40 * u, pr[1][1])
                ctx.lineTo(pr[1][0] + 90 * u, pr[1][1])
                ctx.stroke()
                ctx.beginPath(); ctx.arc(pr[0][0], pr[0][1], 2.2, 0, Math.PI * 2); ctx.stroke()
            }
            S.pitchAnchor = Qt.point(pl[0], pl[1])
            S.yawAnchor = Qt.point(yl[0], yl[1])
        }
    }

    // ── overlay: laser, tracer, impact (scene-graph items, no repaint) ──
    component Beam: Rectangle {
        property point from
        property point to
        x: from.x
        y: from.y - height / 2
        width: Math.hypot(to.x - from.x, to.y - from.y)
        transformOrigin: Item.Left
        rotation: Math.atan2(to.y - from.y, to.x - from.x) * 180 / Math.PI
        antialiasing: true
    }
    Beam { from: sentry.scopePt; to: sentry.laserTo; height: 5; color: sentry.red
           opacity: 0.18 * sentry.laser; visible: sentry.laser > 0.02 && sentry.denied <= 0 }
    Beam { from: sentry.scopePt; to: sentry.laserTo; height: 1.4; color: "#ff3333"
           opacity: 0.9 * sentry.laser; visible: sentry.laser > 0.02 && sentry.denied <= 0 }
    Rectangle {
        visible: sentry.laser > 0.02 && sentry.denied <= 0
        x: sentry.laserTo.x - 3; y: sentry.laserTo.y - 3; width: 6; height: 6; radius: 3
        color: "#ff4040"; opacity: sentry.laser
    }
    Beam { from: sentry.muzzlePt; to: sentry.tracerTo; height: 8; color: sentry.red
           opacity: 0.35 * sentry.tracerAlpha; visible: sentry.tracerAlpha > 0 }
    Beam { from: sentry.muzzlePt; to: sentry.tracerTo; height: 2.2; color: "#ffd9cc"
           opacity: sentry.tracerAlpha; visible: sentry.tracerAlpha > 0 }
    Rectangle {
        readonly property real r: 6 + (1 - sentry.tracerAlpha) * 26
        visible: sentry.tracerAlpha > 0
        x: sentry.tracerTo.x - r; y: sentry.tracerTo.y - r; width: 2 * r; height: 2 * r; radius: r
        color: "transparent"; border.color: "#ff4d4d"; border.width: 2
        opacity: sentry.tracerAlpha
    }

    // ── readouts ──
    readonly property string mono: "DejaVu Sans Mono"
    readonly property real fs: Math.round(11 * u)

    Text {
        x: sentry.pitchAnchor.x
        y: sentry.pitchAnchor.y - height - 3
        text: "PITCH " + sentry.pitchDeg.toFixed(1) + "°"
        color: sentry.lineColor; font.family: sentry.mono; font.pixelSize: sentry.fs; font.letterSpacing: 2
    }
    Text {
        x: sentry.yawAnchor.x
        y: sentry.yawAnchor.y - height - 3
        text: "YAW " + sentry.yawDeg.toFixed(1) + "°"
        color: sentry.lineColor; font.family: sentry.mono; font.pixelSize: sentry.fs; font.letterSpacing: 2
    }
    Text {
        x: sentry.yawAnchor.x
        y: sentry.yawAnchor.y + 8
        text: sentry.status
        color: sentry.red; font.family: sentry.mono; font.pixelSize: sentry.fs; font.letterSpacing: 2
        opacity: sentry.status === "SENTRY SCANNING" ? 0.55 + 0.45 * Math.abs(Math.sin(sentry.scanPhase * 3)) : 1
    }

    // big ACCESS DENIED stamp above the turret
    Rectangle {
        visible: sentry.denied > 0
        opacity: Math.min(1, sentry.denied * 3)
        color: sentry.red
        x: sentry.originX - width / 2 + sentry.shakeX
        y: sentry.originY - 430 * sentry.u + sentry.shakeY
        width: deniedText.implicitWidth + 28 * sentry.u
        height: deniedText.implicitHeight + 10 * sentry.u
        Text {
            id: deniedText
            anchors.centerIn: parent
            text: "ACCESS DENIED"
            color: "#0a0a0a"
            font.family: sentry.mono
            font.bold: true
            font.pixelSize: Math.round(26 * sentry.u)
            font.letterSpacing: 4
        }
    }
}
