// The open notch: song and controls above, at-a-glance info below.
import QtQuick
import Quickshell

Column {
    id: root
    property var theme
    signal pickTheme
    property alias shown: reveal.shown
    readonly property bool holding: volumeArea.pressed // keeps the notch open while the mouse strays outside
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

    // Stay on top, lock and customize: small icons together in the middle of the top.
    Item {
        id: bar
        width: parent.width
        height: 22
        opacity: reveal.at(0)
        z: 1 // the tip hangs over the song below
        Row {
            id: tools
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 2
            RoundButton {
                id: topButton
                icon: "flip_to_front"
                size: 22
                iconColor: Info.onTop ? root.theme.accent : Qt.alpha(root.theme.soft, 0.6)
                onClicked: Info.onTop = !Info.onTop
            }
            RoundButton {
                id: lockButton
                icon: Info.pinned ? "lock" : "lock_open"
                size: 22
                iconColor: Info.pinned ? root.theme.accent : Qt.alpha(root.theme.soft, 0.6)
                onClicked: Info.pinned = !Info.pinned
            }
            RoundButton { id: themeButton; icon: "tune"; size: 22; iconColor: Qt.alpha(root.theme.soft, 0.6); onClicked: root.pickTheme() }
        }
        // What the icon under the mouse does, just under it, in the theme's colours.
        Rectangle {
            id: tip
            readonly property Item over: topButton.hovered ? topButton : lockButton.hovered ? lockButton
                : themeButton.hovered ? themeButton : null
            property Item at: themeButton // stays put while it fades out
            property bool ready: false
            onOverChanged: if (over) at = over; else ready = false
            Component.onCompleted: if (over) at = over
            readonly property string words: at === topButton ? "Stay on top, games too"
                : at === lockButton ? "Open on a click only" : "Customize"
            readonly property var on: at === topButton ? Info.onTop : at === lockButton ? Info.pinned : null
            // Shows after a moment, so passing over the icons doesn't flash it.
            Timer { interval: 250; running: !!tip.over && !tip.ready; onTriggered: tip.ready = true }
            opacity: over && ready ? 1 : 0
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: 140 } }
            // centred under the icon, kept inside the notch; moving to another icon puts it there at once
            x: Math.max(0, Math.min(bar.width - width, tools.x + at.x + at.width / 2 - width / 2))
            y: bar.height + 4
            width: tipRow.implicitWidth + 16
            height: 22
            radius: 11
            color: root.theme.back.a > 0.5 ? Qt.lighter(root.theme.back, 1.6) : "#2a2a2a"
            border.width: 1
            border.color: Qt.alpha(root.theme.accent, 0.5)
            Row {
                id: tipRow
                anchors.centerIn: parent
                spacing: 6
                Label { anchors.verticalCenter: parent.verticalCenter; text: tip.words; font.pixelSize: 11; color: root.theme.text }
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
    }

    Item {
        width: parent.width
        height: 60
        opacity: reveal.at(0)
        transform: Rise { part: reveal.at(0) }
        // The cover itself is in shell.qml, as it grows out of the closed notch.
        MouseArea { width: 60; height: 60; enabled: Info.hasSong; onClicked: if (Info.player?.canRaise) Info.player.raise() }
        // A title or artist too long to fit slides to show its end, and back.
        Column {
            anchors { left: parent.left; leftMargin: Info.hasSong ? 72 : 0; right: parent.right; verticalCenter: parent.verticalCenter }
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
                text: Info.hasSong ? Info.artist : Info.player || !Info.playerName ? "Nothing playing" : Info.playerName + " is closed"
                color: root.theme.soft
            }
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
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width
                height: 4
                radius: 2
                color: "#30ffffff"
                Rectangle { width: parent.width * Info.progress; height: 4; radius: 2; color: root.theme.accent }
            }
            MouseArea {
                anchors.fill: parent
                onClicked: e => { if (Info.player.canSeek && Info.length) Info.player.position = e.x / width * Info.length; }
            }
        }
        Item {
            width: parent.width
            height: 36
            Label { font.pixelSize: 11; color: root.theme.soft; anchors.verticalCenter: parent.verticalCenter; text: Info.length ? Info.clock(Info.progress * Info.length) + " / " + Info.clock(Info.length) : "" }
            Row {
                anchors.centerIn: parent
                spacing: 12
                RoundButton { icon: "skip_previous"; size: 36; usable: Info.player?.canGoPrevious ?? false; onClicked: Info.player.previous() }
                RoundButton { icon: Info.playing ? "pause" : "play_arrow"; size: 36; onClicked: Info.player.togglePlaying() }
                RoundButton { icon: "skip_next"; size: 36; usable: Info.player?.canGoNext ?? false; onClicked: Info.player.next() }
            }
            Row {
                visible: Info.hasVolume
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                spacing: 4
                RoundButton {
                    icon: Info.muted ? "volume_off" : Info.volume < 0.5 ? "volume_down" : "volume_up"
                    size: 26
                    iconColor: root.theme.soft
                    onClicked: Info.toggleMute()
                }
                Item {
                    width: 72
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
        visible: !Info.hasSong && (!!Info.player || !!Info.playerName) // nothing to start when following any player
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

    // ---- at a glance: three to a row, each item stacked (icon, value, what it is) and centred, so
    // a row of any length centres as it should. A last row that isn't full is centred as a group;
    // the date alone on it has the room for its long form, "Tuesday, December 15".
    readonly property var facts: Info.openKeys.split("\n").filter(k => Info.showsOpen(k))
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
