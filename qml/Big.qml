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
            // centred under the icon, kept inside the notch; slides along from one icon to the next
            x: Math.max(0, Math.min(bar.width - width, tools.x + at.x + at.width / 2 - width / 2))
            y: bar.height + 4
            Behavior on x { enabled: tip.opacity > 0; NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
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

    Rectangle { width: parent.width; height: 1; color: "#24ffffff"; opacity: reveal.at(2) }

    component Fact: Row {
        id: fact
        property string icon
        property string head
        property string note
        property bool warn: false
        property int order: 0
        opacity: reveal.at(order)
        transform: Rise { part: reveal.at(fact.order) }
        width: (root.width - 16) / 3
        height: 36
        spacing: 8
        Icon { anchors.verticalCenter: parent.verticalCenter; size: 20; text: fact.icon; color: fact.warn ? root.theme.warn : root.theme.accent }
        Column {
            anchors.verticalCenter: parent.verticalCenter
            Label { text: fact.head; font.pixelSize: 13; color: fact.warn ? root.theme.warn : root.theme.text }
            Label { text: fact.note; font.pixelSize: 11; color: root.theme.soft }
        }
    }
    Grid {
        columns: 3
        columnSpacing: 8
        rowSpacing: 8
        Fact { order: 2; icon: Info.weatherIcon; head: Info.degrees(Info.weather?.temp); note: Info.weatherWord }
        Fact { order: 3; icon: "device_thermostat"; head: Info.degrees(Info.weather?.high) + " / " + Info.degrees(Info.weather?.low); note: "High / low" }
        Fact { order: 4; icon: "water_drop"; head: Info.weather ? (Info.weather.rain ?? 0) + "%" : "–"; note: "Rain today" }
        Fact { order: 3; icon: "memory"; head: Info.heat(1, true); note: "CPU " + Info.unit(0, "%") }
        Fact { order: 4; icon: "developer_board"; head: Info.heat(4, true); note: "GPU " + Info.unit(3, "%") }
        Fact { order: 5; icon: "storage"; head: Info.unit(2, "%"); note: "Memory" }
        Repeater {
            model: Info.batteries
            Fact {
                required property var modelData
                required property int index
                order: 4 + Math.min(index, 3)
                icon: modelData.icon
                head: modelData.percent + "%"
                note: modelData.charging ? modelData.name + ", charging" : modelData.name
                warn: Info.low(modelData)
            }
        }
        Fact { order: 6; icon: "calendar_today"; head: Info.dayMonth; note: Info.weekday }
    }
}
