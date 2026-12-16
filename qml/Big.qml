// The open notch: song and controls above, at-a-glance info below.
import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Services.Mpris

Column {
    id: root
    property var theme
    property Choices choices // the notch's own
    signal pickTheme
    signal clone
    signal close
    property string cloneTo: "" // where a clone would go, for the tip
    property bool last: false // the only notch: closing it closes the notch until it is started again
    property alias shown: reveal.shown
    onShownChanged: if (!shown) listing = false
    property bool listing: false // the presets' list is open, under its icon
    readonly property bool holding: volumeArea.pressed || seekArea.pressed || cloneButton.pressed || closeButton.pressed // keeps the notch open while the mouse strays outside
    readonly property Reveal reveal: Reveal { id: reveal }
    component Rise: Translate { property real part: 1; y: (1 - part) * 14 }
    spacing: 12

    WheelHandler {
        enabled: root.shown && Info.hasVolume
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: e => Info.setVolume(Info.volume + e.angleDelta.y / 120 * 0.05)
    }

    // How far the song sits below the top, so the cover in shell.qml can follow.
    readonly property real lead: bar.height + spacing

    // A tool that acts only when held: a clone or a close is too big a thing for a click that was
    // meant for the icon beside it. A ring fills around it as it is held; let go early and nothing
    // happens but a tip saying to hold.
    component HoldButton: Item {
        id: h
        property alias icon: hb.icon
        property string words // what the tip says, before holding
        property string doing // what it says while held
        property real run: 0
        property bool hinted: false // let go too early: the tip says to hold, for a moment
        readonly property bool hovered: hb.hovered || area.containsMouse
        readonly property bool pressed: area.pressed
        signal done
        width: 22
        height: 22
        RoundButton {
            id: hb
            anchors.fill: parent
            size: 22
            iconColor: h.run > 0 ? root.theme.accent : Qt.alpha(root.theme.soft, 0.6)
            scale: 1 - 0.12 * h.run
        }
        Shape {
            anchors.centerIn: parent
            width: 26
            height: 26
            visible: h.run > 0
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: "#30ffffff"
                strokeWidth: 2
                fillColor: "transparent"
                PathAngleArc { centerX: 13; centerY: 13; radiusX: 12; radiusY: 12; startAngle: 0; sweepAngle: 360 }
            }
            ShapePath {
                strokeColor: root.theme.accent
                strokeWidth: 2
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                PathAngleArc { centerX: 13; centerY: 13; radiusX: 12; radiusY: 12; startAngle: -90; sweepAngle: 360 * h.run }
            }
        }
        NumberAnimation { id: fill; target: h; property: "run"; to: 1; duration: 550 * (1 - h.run); onFinished: { h.run = 0; h.done(); } }
        NumberAnimation { id: unfill; target: h; property: "run"; to: 0; duration: 160; easing.type: Easing.OutCubic }
        Timer { id: unhint; interval: 1600; onTriggered: h.hinted = false }
        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            preventStealing: true // or holding while the mouse shakes a little would drag the notch
            onPressed: { h.hinted = false; unfill.stop(); fill.restart(); }
            onReleased: if (fill.running) { fill.stop(); unfill.restart(); h.hinted = true; unhint.restart(); }
            onCanceled: if (fill.running) { fill.stop(); unfill.restart(); }
        }
    }

    // Stay on top, lock, customize, presets, clone and close: small icons together in the middle of the top.
    Item {
        id: bar
        width: parent.width
        height: 22
        opacity: reveal.at(0)
        z: root.listing ? 3 : 1 // the tip, or the presets' list, hangs over the song below
        Row {
            id: tools
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 2
            RoundButton {
                id: topButton
                icon: "flip_to_front"
                size: 22
                iconColor: root.choices.onTop ? root.theme.accent : Qt.alpha(root.theme.soft, 0.6)
                onClicked: root.choices.onTop = !root.choices.onTop
            }
            RoundButton {
                id: lockButton
                icon: root.choices.pinned ? "lock" : "lock_open"
                size: 22
                iconColor: root.choices.pinned ? root.theme.accent : Qt.alpha(root.theme.soft, 0.6)
                onClicked: root.choices.pinned = !root.choices.pinned
            }
            RoundButton { id: themeButton; icon: "tune"; size: 22; iconColor: Qt.alpha(root.theme.soft, 0.6); onClicked: root.pickTheme() }
            RoundButton {
                id: presetsButton
                icon: "bookmarks"
                size: 22
                iconColor: root.listing ? root.theme.accent : Qt.alpha(root.theme.soft, 0.6)
                onClicked: root.listing = !root.listing
            }
            HoldButton {
                id: cloneButton
                icon: "control_point_duplicate"
                words: "Hold to clone " + root.cloneTo
                doing: "Keep holding to clone"
                onDone: root.clone()
            }
            HoldButton {
                id: closeButton
                icon: "close"
                words: root.last ? "Hold to close; it comes back next login" : "Hold to close this notch"
                doing: "Keep holding to close"
                onDone: root.close()
            }
        }
        // What the icon under the mouse does, just under it, in the theme's colours.
        Rectangle {
            id: tip
            readonly property Item over: root.listing ? null : [topButton, lockButton, themeButton, presetsButton, cloneButton, closeButton].find(b => b.hovered || b.hinted) ?? null
            // Let go of a held tool too early: the tip says so at once, in the colour.
            readonly property bool hinted: at === cloneButton || at === closeButton ? at.hinted && !at.pressed : false
            readonly property bool now: (at === cloneButton || at === closeButton) && (at.run > 0 || at.hinted)
            property Item at: themeButton // stays put while it fades out
            property bool ready: false
            onOverChanged: if (over) at = over; else ready = false
            Component.onCompleted: if (over) at = over
            readonly property string words: at === topButton ? "Stay on top, games too"
                : at === lockButton ? "Open on a click only"
                : at === presetsButton ? "Presets"
                : at === cloneButton || at === closeButton ? (at.run > 0 ? at.doing : at.hinted ? (at === cloneButton ? "Hold to clone" : "Hold to close") : at.words)
                : "Customize"
            readonly property var on: at === topButton ? root.choices.onTop : at === lockButton ? root.choices.pinned : null
            // Shows after a moment, so passing over the icons doesn't flash it.
            Timer { interval: 250; running: !!tip.over && !tip.ready; onTriggered: tip.ready = true }
            opacity: over && (ready || now) ? 1 : 0
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: 140 } }
            // centred under the icon, kept inside the notch; moving to another icon puts it there at once
            x: Math.max(0, Math.min(bar.width - width, tools.x + at.x + at.width / 2 - width / 2))
            y: bar.height + 4
            width: tipRow.implicitWidth + 16
            height: 22
            radius: 11
            color: hinted ? root.theme.accent : root.theme.raised
            Behavior on color { ColorAnimation { duration: 140 } }
            border.width: 1
            border.color: Qt.alpha(root.theme.accent, 0.5)
            Row {
                id: tipRow
                anchors.centerIn: parent
                spacing: 6
                Icon { visible: tip.hinted; anchors.verticalCenter: parent.verticalCenter; size: 13; text: "touch_app"; color: "#141414" }
                Label { anchors.verticalCenter: parent.verticalCenter; text: tip.words; font.pixelSize: 11; color: tip.hinted ? "#141414" : root.theme.text }
                Rectangle {
                    visible: tip.on !== null
                    anchors.verticalCenter: parent.verticalCenter
                    width: stateText.implicitWidth + 10
                    height: 15
                    radius: 7.5
                    color: tip.on ? root.theme.accent : "#30ffffff"
                    Label { id: stateText; anchors.centerIn: parent; text: tip.on ? "On" : "Off"; font.pixelSize: 10; color: tip.on ? "#141414" : root.theme.soft }
                }
            }
        }
        // While the presets' list is open, a click anywhere else on the open notch only closes it (the
        // icons and the song's controls included), as a menu would.
        MouseArea {
            enabled: root.listing
            visible: enabled
            x: -bar.x - 16 // the notch's edge around the open notch too
            y: -bar.y - 16
            width: root.width + 32
            height: root.height + 32
            onClicked: root.listing = false
        }
        // The presets (Info.presets), under their icon: a click puts this notch in one; the one it is in
        // now has a check, and hovering one shows an x to delete it. Saved from the picker's Look tab.
        Rectangle {
            id: list
            readonly property real rowHeight: 28
            opacity: root.listing ? 1 : 0
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: 140 } }
            scale: root.listing ? 1 : 0.94
            Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
            transformOrigin: Item.Top
            width: 190
            x: Math.max(0, Math.min(bar.width - width, tools.x + presetsButton.x + presetsButton.width / 2 - width / 2))
            y: bar.height + 6
            height: presetRows.height + 8
            radius: 12
            color: root.theme.raised
            border.width: 1
            border.color: Qt.alpha(root.theme.accent, 0.35)
            readonly property string inUse: Info.presetOf(root.choices)
            ListView {
                id: presetRows
                x: 4
                y: 4
                width: parent.width - 8
                height: Math.max(list.rowHeight, Math.min(contentHeight, 5 * list.rowHeight)) // follows a row folding away
                interactive: count > 5
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: Info.presets
                delegate: Rectangle {
                    id: row
                    required property var modelData
                    readonly property bool current: list.inUse === modelData.name
                    // A HoverHandler, not the buttons' own hover: when the x gives way to the check, neither
                    // button is hovered until the mouse moves, which took the question straight back.
                    readonly property bool over: rowHover.hovered
                    HoverHandler { id: rowHover }
                    // Deleting asks first: the x turns into a red check, and the row says what it would delete.
                    // Moving off the row, or waiting, takes the question back.
                    property bool asking: false
                    property bool going: false // deleted: folds away, then leaves the list
                    onOverChanged: if (!over && !going) asking = false
                    Timer { running: row.asking && !row.going; interval: 3000; onTriggered: row.asking = false }
                    width: presetRows.width
                    height: going ? 0 : list.rowHeight
                    Behavior on height { NumberAnimation { duration: 200; easing.type: Easing.InOutCubic } }
                    opacity: going ? 0 : 1
                    Behavior on opacity { NumberAnimation { duration: 160 } }
                    clip: true
                    radius: 8
                    color: asking ? Qt.alpha("#e24b4a", 0.22) : over ? "#22ffffff" : current ? "#14ffffff" : "transparent"
                    Behavior on color { ColorAnimation { duration: 140 } }
                    Timer { running: row.going; interval: 220; onTriggered: Info.removePreset(row.modelData.name) }
                    MouseArea {
                        id: rowArea
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: {
                            if (row.going) return;
                            if (row.asking) { row.asking = false; return; } // a click beside the check: never mind
                            root.choices.use(row.modelData);
                            root.listing = false;
                        }
                    }
                    Label {
                        anchors { left: parent.left; leftMargin: 10; right: mark.left; rightMargin: 6; verticalCenter: parent.verticalCenter }
                        text: row.asking ? "Delete " + row.modelData.name + "?" : row.modelData.name
                        color: row.asking ? "#f7c1c1" : row.current ? root.theme.text : root.theme.soft
                    }
                    Item {
                        id: mark
                        width: 22
                        height: 22
                        anchors { right: parent.right; rightMargin: 3; verticalCenter: parent.verticalCenter }
                        Icon {
                            visible: row.current && !row.over && !row.asking
                            anchors.centerIn: parent
                            text: "check"
                            size: 15
                            color: root.theme.accent
                        }
                        RoundButton {
                            id: del
                            visible: row.over && !row.asking
                            anchors.fill: parent
                            size: 22
                            icon: "close"
                            iconColor: root.theme.soft
                            onClicked: row.asking = true
                        }
                        // The check that deletes: pops in where the x was.
                        Rectangle {
                            id: yesBack
                            anchors.fill: parent
                            radius: 11
                            visible: row.asking
                            color: yes.hovered ? "#f05c5b" : "#e24b4a"
                            scale: row.asking ? 1 : 0.4
                            Behavior on scale { NumberAnimation { duration: 300; easing.type: Easing.OutBack; easing.overshoot: 2.5 } }
                            RoundButton {
                                id: yes
                                anchors.fill: parent
                                size: 22
                                icon: "check"
                                iconColor: "#1f1f1f"
                                onClicked: row.going = true
                            }
                        }
                    }
                }
            }
            // None saved yet: where to make one.
            Label {
                visible: presetRows.count === 0
                x: 14
                y: 4
                height: list.rowHeight
                width: parent.width - 28
                text: "Make your first preset"
                color: root.theme.soft
                MouseArea { anchors.fill: parent; onClicked: { root.listing = false; root.pickTheme(); } }
            }
        }
    }

    Item {
        width: parent.width
        height: 60
        z: 1 // the bubbles' tips hang over the seek bar
        opacity: reveal.at(0)
        transform: Rise { part: reveal.at(0) }
        // The cover itself is in shell.qml, as it grows out of the closed notch.
        MouseArea { width: 60; height: 60; enabled: Info.hasSong; onClicked: if (Info.player?.canRaise) Info.player.raise() }
        // A title or artist too long to fit slides to show its end, and back.
        Column {
            anchors { left: parent.left; leftMargin: Info.hasSong ? 72 : 0; right: parent.right
                      rightMargin: bubbles.item ? bubbles.item.restWidth + 10 : 0; verticalCenter: parent.verticalCenter }
            Scroll {
                width: parent.width
                running: root.shown
                font.pixelSize: 17
                text: Info.hasSong ? Info.title : Info.longDate
                color: root.theme.text
            }
            Scroll {
                width: parent.width
                running: root.shown
                font.pixelSize: 13
                text: Info.hasSong ? Info.artist : Info.starting ? "Opening " + Info.starting.name + "…"
                    : root.shelfShown ? "Play something"
                    : Info.player || !Info.playerName ? "Nothing playing" : Info.playerName + " is closed"
                color: root.theme.soft
            }
        }
        // Two or more sources with a song: one bubble each, to switch between them.
        Loader {
            id: bubbles
            active: Info.active.length > 1
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            z: 2
            sourceComponent: Bubbles { theme: root.theme }
        }
    }

    Column {
        visible: Info.hasSong
        width: parent.width
        spacing: 2
        opacity: reveal.at(1)
        transform: Rise { part: reveal.at(1) }
        Item {
            width: parent.width
            height: 12
            id: seekBar
            // While dragging, the bar and the time follow the mouse; the song jumps there on release.
            readonly property bool canSeek: (Info.player?.canSeek ?? false) && Info.length > 0
            property real scrub: 0
            // Shown a moment after the release too, until the player has said where it is now.
            readonly property real shownProgress: (seekArea.pressed || seekSettle.running) && canSeek ? scrub : Info.progress
            Timer { id: seekSettle; interval: 700 }
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width
                height: 4
                radius: 2
                color: "#30ffffff"
                Rectangle { width: parent.width * seekBar.shownProgress; height: 4; radius: 2; color: root.theme.accent }
            }
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                x: (parent.width - width) * seekBar.shownProgress
                width: 10
                height: 10
                radius: 5
                color: root.theme.text
                opacity: seekBar.canSeek && (seekArea.containsMouse || seekArea.pressed) ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 120 } }
            }
            MouseArea {
                id: seekArea
                anchors.fill: parent
                hoverEnabled: true
                preventStealing: true // or dragging here would move the whole notch
                cursorShape: seekBar.canSeek ? Qt.PointingHandCursor : Qt.ArrowCursor
                function at(e) { return Math.max(0, Math.min(1, e.x / width)); }
                onPressed: e => seekBar.scrub = at(e)
                onPositionChanged: e => { if (pressed) seekBar.scrub = at(e); }
                onReleased: e => { if (seekBar.canSeek) { Info.player.position = at(e) * Info.length; seekSettle.restart(); } }
            }
        }
        Item {
            width: parent.width
            height: 36
            Label { font.pixelSize: 11; color: root.theme.soft; anchors.verticalCenter: parent.verticalCenter; text: Info.length ? Info.clock(seekBar.shownProgress * Info.length) + " / " + Info.clock(Info.length) : "" }
            Row {
                anchors.centerIn: parent
                spacing: 8
                // Shuffle and repeat, only for players that let them be changed; lit in the accent when on.
                RoundButton {
                    visible: (Info.player?.shuffleSupported ?? false) && Info.player.canControl
                    anchors.verticalCenter: parent.verticalCenter
                    icon: "shuffle"
                    size: 24
                    iconColor: Info.player?.shuffle ? root.theme.accent : Qt.alpha(root.theme.soft, 0.6)
                    onClicked: Info.player.shuffle = !Info.player.shuffle
                }
                RoundButton { icon: "skip_previous"; size: 36; usable: Info.player?.canGoPrevious ?? false; onClicked: Info.player.previous() }
                RoundButton { icon: Info.playing ? "pause" : "play_arrow"; size: 36; onClicked: Info.player.togglePlaying() }
                RoundButton { icon: "skip_next"; size: 36; usable: Info.player?.canGoNext ?? false; onClicked: Info.player.next() }
                // Off, then the whole list, then this song.
                RoundButton {
                    readonly property int loop: Info.player?.loopState ?? MprisLoopState.None
                    visible: (Info.player?.loopSupported ?? false) && Info.player.canControl
                    anchors.verticalCenter: parent.verticalCenter
                    icon: loop === MprisLoopState.Track ? "repeat_one" : "repeat"
                    size: 24
                    iconColor: loop !== MprisLoopState.None ? root.theme.accent : Qt.alpha(root.theme.soft, 0.6)
                    onClicked: Info.player.loopState = loop === MprisLoopState.None ? MprisLoopState.Playlist
                        : loop === MprisLoopState.Playlist ? MprisLoopState.Track : MprisLoopState.None
                }
            }
            Row {
                visible: Info.hasVolume
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                spacing: 4
                RoundButton {
                    icon: Info.volumeIcon
                    size: 26
                    iconColor: root.theme.soft
                    onClicked: Info.toggleMute()
                }
                Item {
                    width: 60
                    height: 26
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width
                        height: 4
                        radius: 2
                        color: "#30ffffff"
                        Rectangle { width: parent.width * Info.volume; height: 4; radius: 2; color: root.theme.accent }
                    }
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        x: (parent.width - width) * Info.volume
                        width: 10
                        height: 10
                        radius: 5
                        color: root.theme.text
                        opacity: volumeArea.containsMouse || volumeArea.pressed ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: 120 } }
                    }
                    MouseArea {
                        id: volumeArea
                        anchors.fill: parent
                        hoverEnabled: true
                        preventStealing: true // or dragging here would move the whole notch
                        onPressed: e => Info.setVolume(e.x / width)
                        onPositionChanged: e => { if (pressed) Info.setVolume(e.x / width); }
                    }
                }
            }
        }
    }
    Rectangle {
        visible: !Info.hasSong && !root.shelfShown && (!!Info.player || !!Info.playerName) // with NOTCH_PLAYER, or no shelf
        opacity: reveal.at(1)
        transform: Rise { part: reveal.at(1) }
        width: openLabel.implicitWidth + 28
        height: 30
        radius: 15
        color: openArea.containsMouse ? "#38ffffff" : "#22ffffff"
        Label { id: openLabel; anchors.centerIn: parent; text: Info.player ? "Play" : "Open " + Info.playerName }
        MouseArea {
            id: openArea
            anchors.fill: parent
            hoverEnabled: true
            // systemd-run, so restarting the notch does not close the player
            onClicked: Info.player ? Info.player.play() : Quickshell.execDetached(["systemd-run", "--user", "--collect", Info.wanted])
        }
    }

    // ---- nothing playing: the players on the shelf (Info.shelf), most recent first; a click plays one,
    // starting it first if it is closed
    readonly property bool shelfShown: !Info.hasSong && !Info.wanted && Info.shelf.length > 0 && root.choices.showsOpen("players")
    Row {
        id: shelf
        visible: root.shelfShown
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 8
        opacity: reveal.at(1)
        transform: Rise { part: reveal.at(1) }
        Repeater {
            model: root.shelfShown ? Info.shelf : []
            Rectangle {
                id: tile
                required property var modelData
                readonly property bool busy: !!Info.starting && Info.starting.key === modelData.key && Info.starting.site === modelData.site
                // As wide as the row allows, up to 110: four fit, and "YouTube Music" fits three to a row.
                width: Math.min(110, (root.width - shelf.spacing * (Info.shelf.length - 1)) / Math.max(1, Info.shelf.length))
                height: 90
                radius: 14
                color: tileArea.containsMouse || busy ? "#1cffffff" : "#0cffffff"
                Behavior on color { ColorAnimation { duration: 120 } }
                scale: tileArea.pressed ? 0.95 : 1
                Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.OutBack; easing.overshoot: 2.5 } }
                Column {
                    anchors.centerIn: parent
                    spacing: 5
                    Item {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 36
                        height: 36
                        AppIcon { anchors.fill: parent; size: 36; key: tile.modelData.key; browser: tile.modelData.browser }
                        // A play mark on the icon's corner while hovered; turning while it starts.
                        Rectangle {
                            x: 22; y: 22
                            width: 18; height: 18; radius: 9
                            color: root.theme.accent
                            opacity: tileArea.containsMouse || tile.busy ? 1 : 0
                            Behavior on opacity { NumberAnimation { duration: 120 } }
                            Icon {
                                id: mark
                                anchors.centerIn: parent
                                size: 13
                                text: tile.busy ? "progress_activity" : "play_arrow"
                                color: "#141414"
                                RotationAnimation on rotation { running: tile.busy; from: 0; to: 360; duration: 900; loops: Animation.Infinite }
                                rotation: 0
                            }
                        }
                    }
                    Label {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: Math.min(implicitWidth, tile.width - 12)
                        text: tile.modelData.name
                        font.pixelSize: 12
                        color: root.theme.text
                    }
                    Label {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: Math.min(implicitWidth, tile.width - 12)
                        text: tile.busy ? "Opening…" : tile.modelData.last?.title ?? (tile.modelData.browser ? "Website" : "Open")
                        font.pixelSize: 10
                        color: root.theme.soft
                    }
                }
                MouseArea { id: tileArea; anchors.fill: parent; hoverEnabled: true; onClicked: Info.start(tile.modelData) }
            }
        }
    }

    // ---- at a glance: three to a row, each item stacked (icon, value, what it is) and centred, so
    // a row of any length centres as it should. A last row that isn't full is centred as a group;
    // the date alone on it has the room for its long form, "Tuesday, December 15".
    readonly property var facts: Info.openKeys.split("\n").filter(k => k !== "players" && root.choices.showsOpen(k))
    Rectangle { visible: root.facts.length > 0; width: parent.width; height: 1; color: "#24ffffff"; opacity: reveal.at(2) }
    Item {
        id: factGrid
        readonly property int n: root.facts.length
        readonly property int rows: Math.ceil(n / 3)
        readonly property real cell: (width - 16) / 3
        readonly property int tall: 52 // a stacked item
        readonly property int gap: 14
        visible: n > 0
        width: parent.width
        height: rows * tall + Math.max(0, rows - 1) * gap
        Repeater {
            model: root.facts
            Item {
                id: fact
                required property string modelData
                required property int index
                readonly property var info: Info.fact(modelData)
                readonly property int row: Math.floor(index / 3)
                readonly property int col: index % 3
                readonly property int inRow: Math.min(3, factGrid.n - row * 3) // three, or what the last row has
                readonly property bool longDate: modelData === "date" && inRow === 1
                readonly property color tint: info.warn ? root.theme.warn : root.theme.accent
                // Rows come in one after another, each from the left.
                readonly property int order: 2 + row + col
                opacity: reveal.at(order)
                transform: Rise { part: reveal.at(fact.order) }
                x: longDate ? 0 : (factGrid.width - inRow * factGrid.cell - (inRow - 1) * 8) / 2 + col * (factGrid.cell + 8)
                y: row * (factGrid.tall + factGrid.gap)
                width: longDate ? factGrid.width : factGrid.cell
                height: factGrid.tall
                Column {
                    anchors.centerIn: parent
                    spacing: 2
                    Icon { anchors.horizontalCenter: parent.horizontalCenter; size: 20; text: fact.info.icon; color: fact.tint }
                    Label { anchors.horizontalCenter: parent.horizontalCenter; text: fact.longDate ? Info.longDate : fact.info.head; font.pixelSize: 13; color: fact.info.warn ? root.theme.warn : root.theme.text }
                    Label { visible: !fact.longDate; anchors.horizontalCenter: parent.horizontalCenter; text: fact.info.note; font.pixelSize: 11; color: root.theme.soft }
                }
            }
        }
    }
}
