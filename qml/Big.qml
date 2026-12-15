// The open notch: song and controls above, at-a-glance info below.
import QtQuick
import Quickshell

Column {
    id: root
    property var theme
    signal pickTheme
    // A few words in place of the artist after a button is pressed, saying what it changed.
    property string hint: ""
    function say(text) { hint = text; hintTime.restart(); }
    Timer { id: hintTime; interval: 1800; onTriggered: root.hint = "" }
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

    Item {
        width: parent.width
        height: 60
        opacity: reveal.at(0)
        transform: Rise { part: reveal.at(0) }
        // The cover itself is in shell.qml, as it grows out of the closed notch.
        MouseArea { width: 60; height: 60; enabled: Info.hasSong; onClicked: if (Info.player?.canRaise) Info.player.raise() }
        Column {
            anchors { left: parent.left; leftMargin: Info.hasSong ? 72 : 0; right: top.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
            Label {
                width: parent.width
                font.pixelSize: 17
                text: Info.hasSong ? Info.title : Qt.formatDate(Info.now, "dddd, MMMM d")
                color: root.theme.text
            }
            Label {
                width: parent.width
                font.pixelSize: 13
                text: root.hint || (Info.hasSong ? Info.artist : Info.player || !Info.playerName ? "Nothing playing" : Info.playerName + " is closed")
                color: root.hint ? root.theme.accent : root.theme.soft
            }
        }
        RoundButton {
            id: top
            anchors { right: lock.left; rightMargin: 2 }
            icon: "flip_to_front"
            size: 30
            iconColor: Info.onTop ? root.theme.accent : root.theme.soft
            onClicked: {
                Info.onTop = !Info.onTop;
                root.say(Info.onTop ? "Stays on top of everything, games too" : "Stays behind your windows");
            }
        }
        RoundButton {
            id: lock
            anchors { right: palette.left; rightMargin: 2 }
            icon: Info.pinned ? "lock" : "lock_open"
            size: 30
            iconColor: Info.pinned ? root.theme.accent : root.theme.soft
            onClicked: {
                Info.pinned = !Info.pinned;
                root.say(Info.pinned ? "Opens on a click only" : "Opens when you hover");
            }
        }
        RoundButton { id: palette; anchors.right: parent.right; icon: "palette"; size: 30; iconColor: root.theme.soft; onClicked: root.pickTheme() }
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
        Fact { order: 3; icon: "memory"; head: Info.unit(1, "°C"); note: "CPU " + Info.unit(0, "%") }
        Fact { order: 4; icon: "developer_board"; head: Info.unit(4, "°C"); note: "GPU " + Info.unit(3, "%") }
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
        Fact { order: 6; icon: "calendar_today"; head: Qt.formatDate(Info.now, "MMM d"); note: Qt.formatDate(Info.now, "dddd") }
    }
}
