import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

ShellRoot {
    id: root

    function key(s) { return s.x + "," + s.y; }
    function fit(v, low, high) { return Math.max(low, Math.min(high, v)); }

    // While dragging. `spot` is where the notch would land: like Info.place, plus the screen.
    property bool dragging: false
    property bool landing: false // dropped; the copy stays until the real one has moved
    property var spot: null
    function dragTo(x, y) { // position on the whole desktop
        const s = Quickshell.screens.find(s => x >= s.x && x < s.x + s.width && y >= s.y && y < s.y + s.height);
        if (s) {
            const w = small.implicitWidth, h = small.implicitHeight;
            const left = x - s.x, top = fit(y - s.y - h / 2, 0, s.height - h - 8);
            const up = top + h / 2 > s.height / 2;
            spot = {
                screen: s,
                centre: Math.abs(left - s.width / 2) < 40 ? -1 : Math.round(fit(left, w / 2, s.width - w / 2)),
                edge: top < 28 ? 0 : Math.round(up ? top + h : top), // sticks to the top edge
                up: up
            };
        }
        if (!dragging && spot) {
            notch.go(false, false);
            dragging = true;
        }
    }
    function drop() {
        if (!dragging) return;
        Info.setPlace(key(spot.screen), spot.centre, spot.edge, spot.up);
        landing = true;
        dragging = false;
        landed.restart();
    }
    Timer { id: landed; interval: 220; onTriggered: root.landing = false }

    // The copy that follows the mouse, above all windows. The real notch stays put until the
    // drop: moving its window under the mouse would make the mouse position jump.
    Variants {
        model: Quickshell.screens
        PanelWindow {
            id: sheet
            required property var modelData
            screen: modelData
            visible: root.dragging || root.landing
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
                visible: !!spot && root.key(spot.screen) === root.key(sheet.modelData)
                width: copy.implicitWidth
                height: copy.implicitHeight
                x: spot ? root.fit((spot.centre < 0 ? sheet.width / 2 : spot.centre) - width / 2, 0, sheet.width - width) : 0
                y: spot ? (spot.up ? spot.edge - height : spot.edge) : 0
                scale: root.dragging ? 1.06 : 1
                transformOrigin: spot && spot.edge === 0 ? Item.Top : Item.Center
                Behavior on x { NumberAnimation { duration: 90; easing.type: Easing.OutCubic } }
                Behavior on y { NumberAnimation { duration: 90; easing.type: Easing.OutCubic } }
                Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                Outline { anchors.fill: parent; theme: look; floating: !!parent.spot && parent.spot.edge > 0 }
                Small { id: copy; theme: look }
            }
        }
    }

    PanelWindow {
        id: win
        // Until it is dragged somewhere: the monitor at NOTCH_AT ("x,y", its top left corner), else the first.
        screen: Quickshell.screens.find(s => root.key(s) === Info.place.monitor)
            ?? Quickshell.screens.find(s => root.key(s) === Quickshell.env("NOTCH_AT")) ?? Quickshell.screens[0]
        // Waking from sleep removes every monitor for a moment, which closes the window. Hide it
        // until a real one is back (the stand-in has no name), so that a new window is made.
        visible: Quickshell.screens.some(s => s.name) && !remaking
        // Some compositors (sway) keep the layer a window was made with, so after "stay on top"
        // changes the window is made again, once the notch has closed: no flicker while it is open.
        property bool remaking: false
        property bool layerChanged: false
        readonly property bool settled: !notch.open && notch.grow === 0
        function remake() { layerChanged = false; remaking = true; remade.restart(); }
        onSettledChanged: if (settled && layerChanged) remake()
        Connections {
            target: Info
            function onOnTopChanged() { if (win.settled) win.remake(); else win.layerChanged = true; }
        }
        Timer { id: remade; interval: 60; onTriggered: win.remaking = false }
        // Room to open in, kept inside the monitor.
        readonly property real centre: Info.place.centre < 0 ? screen.width / 2 : Math.min(Info.place.centre, screen.width)
        readonly property real edge: Info.place.up ? root.fit(Info.place.edge, small.implicitHeight, screen.height)
            : root.fit(Info.place.edge, 0, screen.height - small.implicitHeight)
        anchors { top: true; left: true }
        margins.left: Math.round(root.fit(centre - implicitWidth / 2, 0, screen.width - implicitWidth))
        margins.top: Math.round(Info.place.up ? Math.max(0, edge - implicitHeight) : Math.min(edge, screen.height - implicitHeight))
        exclusionMode: ExclusionMode.Ignore
        // Closed: above the wallpaper, below every window, unless it is set to stay on top. Open, and
        // until it has shrunk back: above them all, fullscreen ones too.
        WlrLayershell.layer: notch.open || notch.grow > 0 || Info.onTop ? WlrLayer.Overlay : WlrLayer.Bottom
        WlrLayershell.namespace: "dock" // see the drag copy above
        color: "transparent"
        implicitWidth: 960
        // A fixed height: changing it as the picker grows made some compositors drop the window when
        // it also had to move. A picker taller than this scrolls instead (see pickerView).
        implicitHeight: Math.min(screen.height, 900)
        mask: Region { item: notch } // the rest lets clicks through to the desktop

        Theme { id: look; style: picker.tryStyle || Info.style; colour: picker.tryColour || Info.colour; custom: picker.tryCustom || Info.custom }

        Item {
            id: notch
            property bool open: false
            property bool picking: false
            property bool growing: false // set before `open`, so the right animation is used
            readonly property Item page: picking ? pickerView : big
            readonly property bool peek: hover.hovered && !open // swells a little before opening
            property real grow: open ? 1 : 0 // closed to open, for the cover
            x: root.fit(win.centre - win.margins.left - width / 2, 0, win.implicitWidth - width)
            y: win.edge - win.margins.top - (Info.place.up ? height : 0)
            opacity: root.dragging ? 0 : 1
            width: open ? 420 + look.ear * 2 : small.implicitWidth + (peek ? 12 : 0)
            height: open ? page.implicitHeight + 32 : small.implicitHeight + (peek ? 4 : 0)
            clip: true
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
                Info.open = wide;
                if (!picking) picker.stopTrying();
            }

            HoverHandler { id: hover; onHoveredChanged: hovered ? (leave.stop(), notch.open || Info.pinned || root.dragging || enter.restart()) : (enter.stop(), leave.restart()) }
            Timer { id: enter; interval: 90; onTriggered: notch.go(true, false) }
            Timer { id: leave; interval: 300; onTriggered: big.holding ? restart() : notch.go(false, false) }

            TapHandler { enabled: !notch.open; onTapped: { enter.stop(); notch.go(true, false); } }
            DragHandler {
                target: null
                dragThreshold: 8
                grabPermissions: PointerHandler.CanTakeOverFromAnything
                function follow() {
                    const p = centroid.scenePosition;
                    root.dragTo(win.screen.x + win.margins.left + p.x, win.screen.y + win.margins.top + p.y);
                }
                onActiveChanged: active ? follow() : root.drop()
                onCentroidChanged: if (active) follow()
            }

            Outline {
                anchors.fill: parent
                theme: look
                floating: win.edge > 0
                filling: !notch.open
                radius: 14 + 6 * Math.max(0, notch.grow)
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
                width: 388
                y: 16
                anchors.horizontalCenter: parent.horizontalCenter
                shown: notch.open && !notch.picking
                visible: reveal.time > 0
                onPickTheme: notch.go(true, true)
            }
            // The picker scrolls when it is taller than the room the window has past the notch's edge,
            // so nothing is lost below the open notch (or above it, when it opens upward).
            Flickable {
                id: pickerView
                readonly property real room: (Info.place.up ? win.edge - win.margins.top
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
                Picker {
                    id: picker
                    theme: look
                    width: pickerView.width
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
                    GradientStop { position: 1; color: look.back.a > 0.5 ? look.back : "#000000" }
                }
            }
        }
        // For scripts: notch ipc call notch view open|picker|closed; style NAME; colour system|album|#rrggbb;
        // size small|medium|large; items weather,cpu,... (what the closed notch shows, comma-separated);
        // openItems weather,cpu,... (what the open notch shows below the song: weather, highlow, rain,
        // cpu, gpu, memory, date, battery:MODEL; the rest is hidden);
        // top true|false; lock true|false. `theme NAME` is the older name for style and colour both.
        IpcHandler {
            target: "notch"
            function view(state: string): void {
                notch.go(state !== "closed", state === "picker");
            }
            function style(name: string): void { Info.pick(name); }
            function colour(name: string): void { Info.pick(name); }
            function theme(name: string): void {
                if (name === "album") Info.pick("graphite");
                Info.pick(name);
            }
            function size(name: string): void {
                if (["small", "medium", "large"].includes(name)) Info.size = name;
            }
            function items(list: string): void { Info.show = list.split(",").map(i => i.trim()).filter(i => i); }
            function openItems(list: string): void {
                const keep = list.split(",").map(i => i.trim());
                Info.hide = Info.openKeys.split("\n").filter(k => !keep.includes(k));
            }
            function top(on: bool): void { Info.onTop = on; } // e.g. from a game's launch script
            function lock(on: bool): void { Info.pinned = on; }
        }
    }
}
