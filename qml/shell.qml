import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

ShellRoot {
    id: root

    function key(s) { return s.x + "," + s.y; }
    function fit(v, low, high) { return Math.max(low, Math.min(high, v)); }

    // ---- monitors
    // The monitor a notch is on: by its name; when no monitor has that name, or for settings from
    // before names were kept, by its corner "x,y"; never dragged, the one at NOTCH_AT ("x,y", its top
    // left corner), else the first. The corner is the fallback because a reboot can rename the
    // connectors (DP-3 comes back as DP-1) while the desktop layout stays put; the saved name is
    // kept, so a monitor that only went away is the notch's home again once it is back.
    // Null while its monitor is missing (asleep, unplugged) and nothing is at its corner: the notch
    // waits, hidden, and comes back with it. Waking from sleep shows a stand-in with no name for a
    // moment, which never counts.
    function screenOf(c) {
        const all = Quickshell.screens.filter(s => s.name);
        const at = all.find(s => key(s) === c.place.monitor);
        if (c.output) return all.find(s => s.name === c.output) ?? at ?? null;
        return at ?? all.find(s => key(s) === Quickshell.env("NOTCH_AT")) ?? all[0] ?? null;
    }
    // Every notch's window, in the saved order.
    function windows() {
        const out = [], list = notches.instances;
        for (let i = 0; i < list.length; i++) out.push(list[i]);
        return out;
    }
    function windowOf(c) { return windows().find(w => w.choices === c) ?? null; }
    // Any notch open: numbers that are only read while shown are read.
    Binding { target: Info; property: "open"; value: root.windows().some(w => w.isOpen) }

    // ---- dragging. `spot` is where the notch would land: like Choices.place, plus the screen.
    property bool dragging: false
    property bool landing: false // dropped; the copy stays until the real one has moved
    property var spot: null
    property var mover: null // the window of the notch being dragged
    function dragTo(w, x, y) { // position on the whole desktop
        const s = Quickshell.screens.find(s => s.name && x >= s.x && x < s.x + s.width && y >= s.y && y < s.y + s.height);
        if (s) {
            const width = w.small.implicitWidth, h = w.small.implicitHeight;
            const left = x - s.x, top = fit(y - s.y - h / 2, 0, s.height - h - 8);
            const up = top + h / 2 > s.height / 2;
            spot = {
                screen: s,
                centre: Math.abs(left - s.width / 2) < 40 ? -1 : Math.round(fit(left, width / 2, s.width - width / 2)),
                edge: top < 28 ? 0 : Math.round(up ? top + h : top), // sticks to the top edge
                up: up
            };
        }
        if (!dragging && spot) {
            mover = w;
            w.fold();
            dragging = true;
        }
    }
    function drop() {
        if (!dragging) return;
        mover.choices.output = spot.screen.name;
        mover.choices.setPlace(key(spot.screen), spot.centre, spot.edge, spot.up);
        landing = true;
        dragging = false;
        landed.restart();
    }
    Timer { id: landed; interval: 220; onTriggered: root.landing = false }
    Theme { id: spare } // for the copy before anything was dragged

    // ---- cloning: the notch swells and splits in two, and the new half slides over to its own place
    // beside it, on the same monitor. Dragging it moves it on from there, to another monitor too.
    property var flight: null // { from: window, to: Choices, a: from's rect, b: to's rect, far: another monitor, ... }
    property real t: 0 // ms into the flight
    readonly property bool flying: !!flight
    // Where a clone of the notch in window `w` goes: one notch's width (and a gap) to the right, else
    // left, then further out, clear of the other notches on that monitor.
    function cloneSpot(w) {
        const src = w.home, p = w.choices.place, width = w.small.implicitWidth;
        if (!src) return null;
        const here = p.centre < 0 ? src.width / 2 : p.centre;
        const others = Info.notches.filter(c => c !== w.choices && screenOf(c) === src)
            .map(c => c.place.centre < 0 ? src.width / 2 : c.place.centre);
        const step = width + 24;
        for (const k of [1, -1, 2, -2, 3, -3, 4, -4]) {
            const x = here + k * step;
            if (x < width / 2 || x > src.width - width / 2) continue;
            if (others.some(o => Math.abs(o - x) < step * 0.9)) continue;
            return { screen: src, centre: Math.round(x), edge: p.edge, up: p.up };
        }
        return { screen: src, centre: Math.round(fit(here + step, width / 2, src.width - width / 2)), edge: p.edge, up: p.up };
    }
    // For the clone button's tip.
    function cloneWords(w) { return "beside this one"; }
    // A closed notch's place on the whole desktop, as its window puts it.
    function rect(s, place, width, h) {
        const centre = place.centre < 0 ? s.width / 2 : Math.min(place.centre, s.width);
        const edge = place.up ? fit(place.edge, h, s.height) : fit(place.edge, 0, s.height - h);
        return { x: s.x + fit(centre - width / 2, 0, s.width - width), y: s.y + (place.up ? edge - h : edge),
                 w: width, h: h, stuck: !place.up && edge === 0, up: place.up, screen: s };
    }
    function clone(w) {
        if (flight || !w || w.busy || !w.home) return false;
        const to = cloneSpot(w);
        const c = Info.add(Object.assign(w.choices.copy(), { output: to.screen.name, position: "" }), true);
        c.setPlace(key(to.screen), to.centre, to.edge, to.up);
        const width = w.small.implicitWidth, h = w.small.implicitHeight;
        const a = rect(w.home, w.choices.place, width, h), b = rect(to.screen, c.place, width, h);
        const far = to.screen !== w.home;
        // Which way it leaves: towards the other monitor; beside, towards its new place.
        const dx = far ? to.screen.x + to.screen.width / 2 - (a.screen.x + a.screen.width / 2) : b.x - a.x;
        const dy = far ? to.screen.y + to.screen.height / 2 - (a.screen.y + a.screen.height / 2) : 0;
        const sideways = Math.abs(dx) >= Math.abs(dy);
        flight = { from: w, to: c, a: a, b: b, far: far, sideways: sideways,
                   dir: sideways ? (dx >= 0 ? 1 : -1) : (dy >= 0 ? 1 : -1), look: w.look };
        t = 0;
        // An open notch closes first; a moment either way, for the layers that draw the copy.
        const wasOpen = w.isOpen;
        w.fold();
        liftoff.interval = wasOpen ? 300 : 90;
        liftoff.restart();
        return true;
    }
    Timer { id: liftoff; onTriggered: { root.t = 0; trip.duration = root.flight.far ? root.farEnd : root.nearEnd; trip.restart(); } }
    NumberAnimation {
        id: trip
        target: root
        property: "t"
        from: 0
        to: duration
        onFinished: {
            if (root.flight) root.flight.to.arriving = false;
            root.flight = null;
        }
    }
    // The timeline, in ms. Swelling, then: beside, sliding over; far, peeling off, leaving past
    // the edge, and dropping in from the top of the other monitor. Then wobbling still.
    readonly property int swellEnd: 240
    readonly property int nearMove: 560
    readonly property int peel: 260
    readonly property int away: 260
    readonly property int fall: 520
    readonly property int nearLand: swellEnd + nearMove
    readonly property int farLand: swellEnd + peel + away + 60 + fall
    readonly property int nearEnd: nearLand + 420
    readonly property int farEnd: farLand + 420
    readonly property int land: flight && flight.far ? farLand : nearLand
    readonly property int end: flight && flight.far ? farEnd : nearEnd
    // Landed and still: the real notch shows under the copy, which then fades.
    onTChanged: if (flight && flight.to.arriving && t >= end - 120) flight.to.arriving = false

    function clamp01(x) { return Math.max(0, Math.min(1, x)); }
    function lerp(a, b, p) { return a + (b - a) * p; }
    function outCubic(x) { x = clamp01(x); return 1 - Math.pow(1 - x, 3); }
    function inCubic(x) { x = clamp01(x); return x * x * x; }
    function outBack(x, s) { x = clamp01(x); return 1 + (s + 1) * Math.pow(x - 1, 3) + s * Math.pow(x - 1, 2); }
    function inBack(x, s) { x = clamp01(x); return (s + 1) * x * x * x - s * x * x; }
    // A wobble that dies away: `amp` at first, every `period` ms, a third left after `decay` ms.
    function spring(u, amp, decay, period) { return u < 0 ? 0 : amp * Math.exp(-u / decay) * Math.cos(2 * Math.PI * u / period); }

    // Where the copy is at time `t`, on the whole desktop, and on which monitor it shows.
    function path(t) {
        const f = flight, a = f.a, b = f.b, u = t - swellEnd;
        // It starts in the swollen part of the notch, on the side it goes.
        const x0 = a.x + (f.sideways ? f.dir * 0.3 * a.w : 0), y0 = a.y + (f.sideways ? 0 : f.dir * 0.3 * a.h);
        if (!f.far) {
            const p = outBack(u / nearMove, 1.6);
            return { x: lerp(x0, b.x, p), y: lerp(y0, b.y, p), on: a.screen, ends: a };
        }
        const s = a.screen;
        const px = x0 + (f.sideways ? f.dir * 0.9 * a.w : 0), py = y0 + (f.sideways ? 0 : f.dir * 0.9 * a.h);
        if (u < peel) {
            const p = outCubic(u / peel);
            return { x: lerp(x0, px, p), y: lerp(y0, py, p), on: s, ends: a };
        }
        if (u < peel + away) {
            const p = inCubic((u - peel) / away);
            const ex = f.sideways ? (f.dir > 0 ? s.x + s.width + 40 : s.x - a.w - 40) : px;
            const ey = f.sideways ? py : (f.dir > 0 ? s.y + s.height + 40 : s.y - a.h - 40);
            return { x: lerp(px, ex, p), y: lerp(py, ey, p), on: s, ends: a };
        }
        const p = outBack((u - peel - away - 60) / fall, 1.8);
        return { x: b.x, y: lerp(b.screen.y - b.h - 40, b.y, p), on: u < peel + away + 60 ? null : b.screen, ends: b };
    }
    // The copy as drawn: its place, how it is stretched by its speed (along the way it goes,
    // thinner across), the neck still joining it to the notch it split from, and a ripple where it lands.
    readonly property var bud: {
        if (!flight || t < swellEnd) return null;
        const f = flight, here = path(t);
        let before = path(Math.max(swellEnd, t - 12));
        if (before.on !== here.on) before = here; // just dropped in from above: not a speed
        const vx = (here.x - before.x) / 12, vy = (here.y - before.y) / 12;
        const speed = Math.sqrt(vx * vx + vy * vy);
        const stretch = Math.min(0.6, speed * 0.17);
        const across = Math.abs(vx) >= Math.abs(vy);
        const after = t - land; // the landing's squash, wobbling out
        const squash = spring(after, 0.14, 120, 260);
        let sx = across ? 1 + stretch : 1 - stretch * 0.45, sy = across ? 1 - stretch * 0.45 : 1 + stretch;
        sx *= 1 + (f.far ? squash : -squash * 0.5);
        sy *= 1 - (f.far ? squash : -squash * 0.5);
        // The neck: thick while the two overlap, thinning to nothing as they part.
        const a = f.a, gap = Math.abs(here.x + a.w / 2 - (a.x + a.w / 2)) + Math.abs(here.y + a.h / 2 - (a.y + a.h / 2));
        const apart = clamp01((gap - 0.3 * a.w) / (0.85 * (f.sideways ? a.w : a.h)));
        const neck = here.on === a.screen && apart < 1 ? Math.pow(1 - apart, 1.5) * 0.8 : 0;
        return {
            x: here.x, y: here.y, w: a.w, h: a.h, sx: sx, sy: sy, on: here.on, ends: here.ends,
            opacity: 1 - clamp01((t - end + 100) / 100), // over the real notch, once it shows
            neck: neck,
            ripple: after < 0 ? -1 : clamp01(after / 420)
        };
    }
    // The notch it came from: swelling towards where the copy goes, then wobbling back.
    readonly property var swell: {
        if (!flight) return null;
        const f = flight;
        if (t < swellEnd) {
            const e = outCubic(t / swellEnd);
            return { sx: f.sideways ? 1 + 0.3 * e : 1 + 0.1 * e, sy: f.sideways ? 1 + 0.1 * e : 1 + 0.3 * e };
        }
        const u = t - swellEnd;
        return { sx: 1 + spring(u, f.sideways ? 0.3 : 0.1, 110, 240), sy: 1 + spring(u, f.sideways ? 0.1 : 0.3, 110, 240) };
    }

    // ---- closing: a notch shrinks into its edge with a pop. The last one closes the notch itself,
    // keeping its place and look for the next start (the next login, or running `notch`).
    // Kept in the saved list, so it comes back as it was; the settings are written before it quits.
    function quitSoon() { Info.saveSoon(); quitting.restart(); }
    Timer { id: quitting; interval: 200; onTriggered: Qt.quit() }
    function closeNotch(w) {
        if (!w || w.busy) return false;
        w.goAway();
        return true;
    }

    // The copies that follow the mouse and fly when cloning, above all windows, one layer per
    // monitor. The real notch stays put until the drop: moving its window under the mouse
    // would make the mouse position jump.
    Variants {
        model: Quickshell.screens
        PanelWindow {
            id: sheet
            required property var modelData
            screen: modelData
            visible: root.dragging || root.landing || root.flying
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            // "dock": KWin animates layers with a name it doesn't know like app windows, so
            // this copy would shrink away on its own after every drop.
            WlrLayershell.namespace: "dock"
            color: "transparent"
            mask: Region {}
            Item {
                readonly property var spot: root.spot
                readonly property Theme look: root.mover ? root.mover.look : spare
                visible: (root.dragging || root.landing) && !!spot && root.key(spot.screen) === root.key(sheet.modelData)
                width: copy.implicitWidth
                height: copy.implicitHeight
                x: spot ? root.fit((spot.centre < 0 ? sheet.width / 2 : spot.centre) - width / 2, 0, sheet.width - width) : 0
                y: spot ? (spot.up ? spot.edge - height : spot.edge) : 0
                scale: root.dragging ? 1.06 : 1
                transformOrigin: spot && spot.edge === 0 ? Item.Top : Item.Center
                Behavior on x { NumberAnimation { duration: 90; easing.type: Easing.OutCubic } }
                Behavior on y { NumberAnimation { duration: 90; easing.type: Easing.OutCubic } }
                Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                Outline { anchors.fill: parent; theme: parent.look; floating: !!parent.spot && parent.spot.edge > 0 }
                Small { id: copy; theme: parent.look }
            }

            // The clone on its way.
            Item {
                id: flier
                readonly property var bud: root.bud
                readonly property Theme look: root.flight ? root.flight.look : spare
                readonly property bool here: !!bud && bud.on === sheet.modelData
                anchors.fill: parent
                visible: here
                // The neck between the notch and the copy splitting off it.
                Rectangle {
                    readonly property var a: root.flight ? root.flight.a : null
                    visible: flier.here && flier.bud.neck > 0
                    readonly property real ax: a ? a.x + a.w / 2 - sheet.modelData.x : 0
                    readonly property real bx: flier.bud ? flier.bud.x + flier.bud.w / 2 - sheet.modelData.x : 0
                    readonly property real ay: a ? a.y + a.h / 2 - sheet.modelData.y : 0
                    readonly property real by: flier.bud ? flier.bud.y + flier.bud.h / 2 - sheet.modelData.y : 0
                    readonly property real thick: flier.bud && a ? flier.bud.neck * a.h : 0
                    x: Math.min(ax, bx) - (Math.abs(bx - ax) < 1 ? thick / 2 : 0)
                    y: (ay + by) / 2 - thick / 2
                    width: Math.max(thick, Math.abs(bx - ax))
                    height: Math.max(thick, Math.abs(by - ay))
                    radius: thick / 2
                    color: flier.look.back.a > 0.5 ? flier.look.back : Qt.alpha(flier.look.accent, 0.5)
                }
                Item {
                    visible: flier.here
                    x: flier.bud ? flier.bud.x - sheet.modelData.x : 0
                    y: flier.bud ? flier.bud.y - sheet.modelData.y : 0
                    width: budFace.implicitWidth
                    height: budFace.implicitHeight
                    opacity: flier.bud ? flier.bud.opacity : 0
                    transform: Scale {
                        readonly property var ends: flier.bud ? flier.bud.ends : null
                        origin.x: budFace.implicitWidth / 2
                        // Stuck to the top edge it stays stuck as it stretches; one opening upwards, to its bottom.
                        origin.y: !ends ? 0 : ends.stuck ? 0 : ends.up ? budFace.implicitHeight : budFace.implicitHeight / 2
                        xScale: flier.bud ? flier.bud.sx : 1
                        yScale: flier.bud ? flier.bud.sy : 1
                    }
                    Outline { anchors.fill: parent; theme: flier.look; floating: !!flier.bud && !flier.bud.ends.stuck }
                    Small { id: budFace; theme: flier.look }
                }
                // Where it lands, its outline spreads out from it and fades.
                Rectangle {
                    readonly property var b: root.flight ? root.flight.b : null
                    readonly property real p: flier.bud ? flier.bud.ripple : -1
                    readonly property real out: 36 * root.outCubic(p)
                    visible: flier.here && p >= 0 && p < 1
                    width: (b ? b.w : 0) + out * 2
                    height: (b ? b.h : 0) + out
                    radius: height / 2
                    x: b ? b.x - sheet.modelData.x - out : 0
                    // from its edge: stuck to the top it spreads down, opening upwards it spreads up
                    y: b ? b.y - sheet.modelData.y - (b.stuck ? 0 : b.up ? out : out / 2) : 0
                    color: "transparent"
                    border.width: 2
                    border.color: flier.look.accent
                    opacity: 0.8 * (1 - p)
                }
            }
        }
    }

    // ---- the notches: one window each, made from Info.notches.
    Variants {
        id: notches
        model: Info.notches
        PanelWindow {
            id: win
            required property var modelData
            readonly property Choices choices: modelData
            readonly property alias look: look
            readonly property alias small: small
            readonly property alias picker: picker
            readonly property bool isOpen: notch.open
            function fold() { notch.go(false, false); }
            function unfold(picker) { if (!busy) notch.go(true, picker); }
            // In the middle of being cloned, cloned to or closed: not to be opened or moved.
            readonly property bool busy: leaving || choices.arriving || (!!root.flight && root.flight.from === win)
            readonly property var home: root.screenOf(choices)
            screen: home ?? Quickshell.screens[0]
            // Hidden while its monitor is missing. Waking from sleep removes every monitor for a
            // moment, which closes the window; shown again when its monitor is back, a new one is made.
            visible: !!home && !remaking
            // Settings from before monitors were kept by name: the name, once found by the corner.
            // A moment later: the name changes where `home` comes from.
            function adopt() { if (home && !choices.output && choices.place.monitor === root.key(home)) choices.output = home.name; }
            onHomeChanged: Qt.callLater(adopt)
            Component.onCompleted: Qt.callLater(adopt)
            // The very first start: open for a few seconds, so it is plain that it runs and where it is.
            readonly property bool greets: Info.firstRun && choices === Info.notches[0]
            Timer { id: hello; interval: 700; running: win.greets; onTriggered: { console.info("notch is running: it is at the top of your screen. Hover over it to open it."); win.unfold(false); bye.start(); } }
            Timer { id: bye; interval: 4500; onTriggered: hover.hovered || win.choices.pinned || notch.picking ? null : win.fold() }
            // Some compositors (sway) keep the layer a window was made with, so after "stay on top"
            // changes the window is made again, once the notch has closed: no flicker while it is open.
            property bool remaking: false
            property bool layerChanged: false
            readonly property bool settled: !notch.open && notch.grow === 0
            function remake() { layerChanged = false; remaking = true; remade.restart(); }
            onSettledChanged: if (settled && layerChanged) remake()
            Connections {
                target: win.choices
                function onOnTopChanged() { if (win.settled) win.remake(); else win.layerChanged = true; }
            }
            Timer { id: remade; interval: 60; onTriggered: win.remaking = false }
            // Room to open in, kept inside the monitor.
            readonly property var place: choices.place
            readonly property real centre: place.centre < 0 ? screen.width / 2 : Math.min(place.centre, screen.width)
            readonly property real edge: place.up ? root.fit(place.edge, small.implicitHeight, screen.height)
                : root.fit(place.edge, 0, screen.height - small.implicitHeight)
            anchors { top: true; left: true }
            margins.left: Math.round(root.fit(centre - implicitWidth / 2, 0, screen.width - implicitWidth))
            margins.top: Math.round(place.up ? Math.max(0, edge - implicitHeight) : Math.min(edge, screen.height - implicitHeight))
            // Against the top edge it goes below a panel there (COSMIC's, GNOME-like layouts, waybar):
            // under it, it couldn't be seen or hovered. Placed anywhere else it is placed exactly.
            exclusionMode: stuck ? ExclusionMode.Normal : ExclusionMode.Ignore
            // Closed: above the wallpaper, below every window, unless it is set to stay on top. Open, and
            // until it has shrunk back: above them all, fullscreen ones too; so too while it splits or pops.
            WlrLayershell.layer: notch.open || notch.grow > 0 || choices.onTop || busy ? WlrLayer.Overlay : WlrLayer.Bottom
            WlrLayershell.namespace: "dock" // see the drag copy above
            // The keyboard only while a preset's name is typed (Picker.naming); else keys stay with the windows.
            WlrLayershell.keyboardFocus: picker.naming ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
            color: "transparent"
            implicitWidth: 960
            // A fixed height: changing it as the picker grows made some compositors drop the window when
            // it also had to move. A picker taller than this scrolls instead (see pickerView).
            implicitHeight: Math.min(screen.height, 900)
            // The rest lets clicks through to the desktop; all of it while it is being cloned to or closed.
            mask: Region { item: win.leaving || win.choices.arriving ? null : notch }

            Theme {
                id: look
                style: picker.tryStyle || win.choices.style
                colour: picker.tryColour || win.choices.colour
                custom: picker.tryCustom || win.choices.custom
                size: win.choices.size
                show: win.choices.show
            }

            // Closing: a small swell, then it shrinks into its edge and is gone with a ripple. One that
            // isn't against the top edge has no edge to go into: it shrinks to its middle instead and
            // pops like a bubble, a ring of its own shape spreading out from it.
            readonly property bool stuck: !win.place.up && win.edge === 0
            property bool leaving: false
            property real pop: 0 // ms into it
            function goAway() {
                leaving = true;
                const wasOpen = notch.open;
                fold();
                popWait.interval = wasOpen ? 300 : 1;
                popWait.restart();
            }
            Timer { id: popWait; onTriggered: popping.restart() }
            NumberAnimation { id: popping; target: win; property: "pop"; from: 0; to: 520; duration: 520; onFinished: Info.notches.length < 2 ? root.quitSoon() : Info.remove(win.choices) }
            // How the notch is stretched now: by splitting (see root.swell) or by popping.
            readonly property real sx: leaving ? (pop < 90 ? 1 + 0.08 * root.outCubic(pop / 90)
                    : stuck ? root.lerp(1.08, 0.25, root.inCubic((pop - 90) / 210))
                    : Math.max(0, root.lerp(1.08, 0, root.inBack((pop - 90) / 210, 1.4))))
                : root.flight && root.flight.from === win && root.swell ? root.swell.sx : 1
            readonly property real sy: leaving ? (pop < 90 ? 1 + 0.08 * root.outCubic(pop / 90) : Math.max(0, root.lerp(1.08, 0, root.inBack((pop - 90) / 210, 1.4))))
                : root.flight && root.flight.from === win && root.swell ? root.swell.sy : 1

            Item {
                id: notch
                property bool open: false
                property bool picking: false
                property bool growing: false // set before `open`, so the right animation is used
                readonly property Item page: picking ? pickerView : big
                readonly property bool peek: hover.hovered && !open && !win.busy // swells a little before opening
                property real grow: open ? 1 : 0 // closed to open, for the cover
                x: root.fit(win.centre - win.margins.left - width / 2, 0, win.implicitWidth - width)
                y: win.edge - win.margins.top - (win.place.up ? height : 0)
                opacity: (root.dragging && root.mover === win) || win.choices.arriving ? 0
                    : win.leaving ? 1 - root.clamp01((win.pop - 240) / 60) : 1
                width: open ? 420 + look.ear * 2 : small.implicitWidth + (peek ? 12 : 0)
                height: open ? page.implicitHeight + 32 : small.implicitHeight + (peek ? 4 : 0)
                clip: true
                // Splitting it bulges towards the side the copy leaves from; popping, it shrinks into its edge.
                transform: Scale {
                    readonly property var f: root.flight && root.flight.from === win ? root.flight : null
                    origin.x: f && f.sideways ? (f.dir > 0 ? 0 : notch.width) : notch.width / 2
                    origin.y: f && !f.sideways ? (f.dir > 0 ? 0 : notch.height)
                        : win.leaving && !win.stuck ? notch.height / 2
                        : win.place.up ? notch.height : win.edge === 0 ? 0 : notch.height / 2
                    xScale: win.sx
                    yScale: win.sy
                }
                // Opens with a small overshoot, width slightly ahead of height; closes quickly without one.
                component Settle: NumberAnimation {
                    easing.type: notch.growing ? Easing.OutBack : Easing.OutQuint
                    easing.overshoot: 1.1
                }
                Behavior on width { Settle { duration: notch.growing ? 380 : 320 } }
                Behavior on height { Settle { duration: notch.growing ? 460 : 300 } }
                Behavior on grow { Settle { duration: notch.growing ? 460 : 300 } }

                function go(wide: bool, themes: bool): void {
                    growing = wide;
                    picking = wide && themes;
                    open = wide;
                    if (!picking) picker.stopTrying();
                }

                HoverHandler { id: hover; onHoveredChanged: hovered ? (leave.stop(), notch.open || win.choices.pinned || root.dragging || win.busy || enter.restart()) : (enter.stop(), leave.restart()) }
                Timer { id: enter; interval: 90; onTriggered: win.unfold(false) }
                Timer { id: leave; interval: 300; onTriggered: big.holding ? restart() : notch.go(false, false) }

                // Scrolling over the closed notch changes the player's volume, as over the open one.
                WheelHandler {
                    enabled: !notch.open && !root.dragging && Info.hasVolume
                    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                    onWheel: e => Info.setVolume(Info.volume + e.angleDelta.y / 120 * 0.05)
                }
                TapHandler { enabled: !notch.open && !win.busy; onTapped: { enter.stop(); win.unfold(false); } }
                DragHandler {
                    target: null
                    // Never while the seek bar or the volume is held: sliding along those must not
                    // move the notch. (They also keep the grab themselves, with preventStealing.)
                    enabled: !big.holding && !win.busy
                    dragThreshold: 8
                    grabPermissions: PointerHandler.CanTakeOverFromAnything
                    function follow() {
                        const p = centroid.scenePosition;
                        root.dragTo(win, win.screen.x + win.margins.left + p.x, win.screen.y + win.margins.top + p.y);
                    }
                    onActiveChanged: active ? follow() : root.drop()
                    onCentroidChanged: if (active) follow()
                }

                Outline {
                    id: outline
                    anchors.fill: parent
                    theme: look
                    floating: win.edge > 0
                    filling: !notch.open
                    radius: 14 + 6 * Math.max(0, notch.grow)
                    // In with the opening, a little ahead of it so the words never show without it.
                    veil: root.clamp01(notch.grow * 1.5)
                }
                Small {
                    id: small
                    theme: look
                    ownCover: false
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: notch.peek ? 2 : 0
                    Behavior on y { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                    opacity: notch.open ? 0 : 1
                    Behavior on opacity { NumberAnimation { duration: notch.open ? 90 : 220 } }
                }
                // One cover that grows from its place in the closed notch to its place in the open one.
                Cover {
                    readonly property real inset: (notch.width - small.implicitWidth) / 2 * Math.max(0, 1 - notch.grow * 3)
                    visible: Info.hasSong && opacity > 0
                    opacity: notch.picking ? 0 : look.cover ? 1 : Math.min(1, notch.grow)
                    Behavior on opacity { NumberAnimation { duration: 150 } }
                    // from its place in the closed notch, at the chosen size, to the same place as before when open
                    x: look.ear + 14 * small.k + (16 - 14 * small.k) * notch.grow + inset
                    y: small.y + 7 * small.k + (16 + big.lead - 7 * small.k) * notch.grow
                    size: 22 * small.k + (60 - 22 * small.k) * notch.grow
                }
                Big {
                    id: big
                    theme: look
                    choices: win.choices
                    width: 388
                    y: 16
                    anchors.horizontalCenter: parent.horizontalCenter
                    shown: notch.open && !notch.picking
                    visible: reveal.time > 0
                    // Only worked out while it shows: it looks at every monitor and notch.
                    cloneTo: shown ? root.cloneWords(win) : ""
                    last: Info.notches.length < 2
                    onPickTheme: notch.go(true, true)
                    onClone: root.clone(win)
                    onClose: root.closeNotch(win)
                }
                // The picker scrolls when it is taller than the room the window has past the notch's edge,
                // so nothing is lost below the open notch (or above it, when it opens upward).
                Flickable {
                    id: pickerView
                    readonly property real room: (win.place.up ? win.edge - win.margins.top
                        : win.margins.top + win.implicitHeight - win.edge) - 48
                    width: 388
                    y: 16
                    anchors.horizontalCenter: parent.horizontalCenter
                    height: Math.max(120, Math.min(picker.implicitHeight, room))
                    implicitHeight: height
                    contentWidth: width
                    contentHeight: picker.implicitHeight
                    clip: true
                    interactive: contentHeight > height
                    boundsBehavior: Flickable.StopAtBounds
                    visible: picker.reveal.time > 0
                    // Closing straight from the picker, it goes before the notch's back does: its style
                    // tiles are dark boxes of their own, which would otherwise hang on a see-through notch.
                    opacity: notch.open ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: 90 } }
                    Picker {
                        id: picker
                        theme: look
                        choices: win.choices
                        width: pickerView.width
                        scrollY: pickerView.contentY
                        shown: notch.open && notch.picking
                        onDone: notch.go(true, false)
                    }
                }
                // More below: a fade at the bottom says so.
                Rectangle {
                    visible: pickerView.visible && pickerView.interactive && !pickerView.atYEnd
                    anchors { left: pickerView.left; right: pickerView.right; bottom: pickerView.bottom }
                    height: 28
                    gradient: Gradient {
                        GradientStop { position: 0; color: "transparent" }
                        GradientStop { position: 1; color: look.back.a > 0.5 ? look.back : look.veiled ? look.veil : "#000000" }
                    }
                }
            }
            // The pop: a ring spreading from where it went into its edge.
            Rectangle {
                readonly property real p: win.leaving ? root.clamp01((win.pop - 250) / 270) : 0
                visible: p > 0 && p < 1
                // Against the top edge a flat ripple along it; floating, a pill that grows in both directions.
                width: small.implicitWidth * (win.stuck ? 0.25 + 0.55 * root.outCubic(p) : 0.3 + 0.8 * root.outCubic(p))
                height: win.stuck ? width * 0.3 : small.implicitHeight * (0.4 + 1.2 * root.outCubic(p))
                radius: height / 2
                x: notch.x + notch.width / 2 - width / 2
                y: notch.y + (win.stuck ? 0 : notch.height / 2) - height / 2
                color: "transparent"
                border.width: 2
                border.color: look.accent
                opacity: 0.8 * (1 - p)
            }
        }
    }

    // ---- for scripts: notch ipc call notch FUNCTION ARGS
    // These change every notch: style NAME; colour system|album|#rrggbb; size small|medium|large;
    // items weather,cpu,... (what the closed notch shows, comma-separated); openItems weather,cpu,...
    // (what the open notch shows below the song: weather, highlow, rain, cpu, gpu, memory, date,
    // battery:MODEL; the rest is hidden); top true|false;
    // lock true|false; preset NAME (one saved from the picker's Look tab). `theme NAME` is the older
    // name for style and colour both. presets: the saved presets' names, one a line.
    // view open|picker|sources|closed opens or closes the first notch (sources: the picker's Sources tab).
    // Players, for every notch: sources lists them with their rules; rule KEY allow|block|auto sets
    // one (KEY as in that list; a browser's site as KEY/SITE); follow KEY follows that one now, and
    // follow "" goes back to choosing by itself.
    // For one notch, by its number in `list` (from 1): at N FUNCTION VALUE, e.g. `at 2 style island`.
    // list: every notch, numbered. clone N: copies notch N, beside it on the same monitor.
    // close N: closes notch N; the last one closes the notch until it is started again.
    function apply(c, what, value) {
        const on = String(value).trim().toLowerCase() === "true";
        if (what === "view") {
            const w = windowOf(c);
            if (w && value === "closed") w.fold();
            else if (w && value === "open" && w.picker.shown) w.picker.back();
            else if (w) {
                w.unfold(value === "picker" || value === "sources");
                w.picker.tab = value === "sources" ? "sources" : "look";
            }
        } else if (what === "style" || what === "colour" || what === "color") c.pick(value);
        else if (what === "theme") {
            if (value === "album") c.pick("graphite");
            c.pick(value);
        } else if (what === "size") {
            if (["small", "medium", "large"].includes(value)) c.size = value;
        } else if (what === "items") c.show = String(value).split(",").map(i => i.trim()).filter(i => i);
        else if (what === "openItems") {
            const keep = String(value).split(",").map(i => i.trim());
            c.hide = Info.openKeys.split("\n").filter(k => !keep.includes(k));
        } else if (what === "top") c.onTop = on;
        else if (what === "lock") c.pinned = on;
        else if (what === "preset") return c.use(Info.presetNamed(value));
        else return false;
        return true;
    }
    function nth(n) { return n >= 1 && n <= Info.notches.length ? Info.notches[n - 1] : null; }
    IpcHandler {
        target: "notch"
        function view(state: string): void { if (Info.notches.length) root.apply(Info.notches[0], "view", state); }
        function style(name: string): void { for (const c of Info.notches) root.apply(c, "style", name); }
        function colour(name: string): void { for (const c of Info.notches) root.apply(c, "colour", name); }
        function theme(name: string): void { for (const c of Info.notches) root.apply(c, "theme", name); }
        function size(name: string): void { for (const c of Info.notches) root.apply(c, "size", name); }
        function items(list: string): void { for (const c of Info.notches) root.apply(c, "items", list); }
        function openItems(list: string): void { for (const c of Info.notches) root.apply(c, "openItems", list); }
        function top(on: bool): void { for (const c of Info.notches) c.onTop = on; } // e.g. from a game's launch script
        function lock(on: bool): void { for (const c of Info.notches) c.pinned = on; }
        function preset(name: string): string {
            if (!Info.presetNamed(name)) return "no preset " + name + (Info.presets.length ? "; there are: " + Info.presets.map(p => p.name).join(", ") : "; save one from the picker's Look tab");
            for (const c of Info.notches) root.apply(c, "preset", name);
            return "";
        }
        function presets(): string { return Info.presets.map(p => p.name).join("\n"); }
        function sources(): string {
            return Info.sourceRows.map(r => r.key + " " + r.rule + (r.running ? r.counted ? ", followed" : ", open" : "") + (Info.player && Info.keyOf(Info.player) === r.key ? ", shown" : "")
                + r.sites.filter(x => x.rule !== "auto" || x.running).map(x => "\n" + r.key + "/" + x.site + " " + x.rule + (x.running ? ", open" : "")).join("")).join("\n");
        }
        function rule(key: string, value: string): string {
            const at = key.indexOf("/");
            return Info.setRule(at < 0 ? key : key.slice(0, at), value, at < 0 ? "" : key.slice(at + 1)) ? "" : "rule: allow, block or auto";
        }
        function follow(key: string): string {
            if (!key) { Info.follow = ""; Info.choose(); return ""; }
            const s = Info.active.find(a => a.key === key) ?? Info.active.find(a => (a.key + " " + a.name).toLowerCase().includes(key.toLowerCase()));
            if (!s) return "no source " + key + " with a song; there are: " + Info.active.map(a => a.key).join(", ");
            Info.pickSource(s.key);
            return "";
        }
        // Plays a player from the shelf, as clicking it on the open notch does: by part of its name or
        // key (spotify, youtube), or with none the one played last. Starts it first if it is closed.
        function play(name: string): string {
            const n = name.toLowerCase();
            const s = n ? Info.shelf.find(x => (x.key + " " + x.site + " " + x.name).toLowerCase().includes(n)) : Info.shelf[0];
            if (!s) return n ? "nothing called " + name + "; there are: " + Info.shelf.map(x => x.name).join(", ") : "nothing to play";
            Info.start(s);
            return "";
        }
        function at(n: int, what: string, value: string): string {
            const c = root.nth(n);
            if (!c) return "no notch " + n + ": there are " + Info.notches.length;
            return root.apply(c, what, value) ? "" : "unknown: " + what;
        }
        function list(): string {
            return Info.notches.map((c, i) => {
                const p = c.place, s = root.screenOf(c);
                const where = (c.output || p.monitor || "first monitor")
                    + (!s ? " (missing: hidden)" : c.output && s.name !== c.output ? " (missing: on " + s.name + ", at its corner)" : "")
                    + ", " + (p.centre < 0 ? "middle" : "x " + p.centre) + ", " + (p.edge === 0 && !p.up ? "top edge" : (p.up ? "bottom " : "top ") + "at y " + p.edge);
                return (i + 1) + ": " + where + "; " + c.style + ", " + (c.colour === "custom" ? c.custom : c.colour) + ", " + c.size
                    + ", shows " + (c.show.join(",") || "nothing") + (c.onTop ? ", on top" : "") + (c.pinned ? ", locked" : "");
            }).join("\n");
        }
        function clone(n: int): string {
            const c = root.nth(n);
            if (!c) return "no notch " + n + ": there are " + Info.notches.length;
            return root.clone(root.windowOf(c)) ? "" : "not now: it is busy or hidden";
        }
        function close(n: int): string {
            const c = root.nth(n);
            if (!c) return "no notch " + n + ": there are " + Info.notches.length;
            return root.closeNotch(root.windowOf(c)) ? "" : "not now: it is busy";
        }
    }
}
