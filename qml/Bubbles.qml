// The sources playing or paused, as little bubbles at the end of the song. At rest
// they huddle together, the followed one in front; hovered, they spread out leftwards over the
// title, each named in a tip. A click follows that source until it goes away or another is picked.
import QtQuick
import Quickshell.Io
import Quickshell.Widgets

Item {
    id: root
    property var theme
    readonly property int n: Info.active.length
    // What they are drawn on: the notch's own colour, or graphite's without one.
    readonly property color paper: theme.paper
    readonly property real d: 30 // one bubble
    readonly property real restStep: 14 // huddled: mostly behind each other
    readonly property real openStep: d + 6
    // Spread while the pointer is over them, or near: the hover area grows with them (and covers
    // the tips below), and they wait a moment before huddling again, so slipping off by a few
    // pixels doesn't fold them away.
    readonly property bool spread: hover.hovered || linger.running
    readonly property real restWidth: d + (n - 1) * restStep
    readonly property real openWidth: d + (n - 1) * openStep
    width: restWidth
    height: d + 4

    Item {
        id: zone
        z: 100 // over the bubbles, but it doesn't take the pointer from them: see `blocking`
        anchors { right: parent.right; rightMargin: -8; top: parent.top; topMargin: root.spread ? -12 : 0 }
        width: (root.spread ? root.openWidth + 32 : root.restWidth) + 8
        height: root.spread ? root.height + 12 + 56 : root.height
        HoverHandler {
            id: hover
            blocking: false
            onHoveredChanged: if (!hovered) linger.restart()
        }
    }
    Timer { id: linger; interval: 450 }
    // The one bubble under the pointer, by where it sits once spread, while spread: one tip at a
    // time, even while they slide over each other, and none left on by a bubble that slid away.
    readonly property int overIndex: {
        if (!spread || !hover.hovered) return -1;
        const at = zone.mapToItem(root, hover.point.position);
        if (at.y < (height - d) / 2 || at.y > (height + d) / 2) return -1;
        for (let i = 0; i < n; i++) {
            const left = width - d - (n - 1 - i) * openStep;
            if (at.x >= left && at.x < left + d) return i;
        }
        return -1;
    }

    // Spread out, they lie over the end of the title: a soft backdrop keeps them readable.
    Rectangle {
        anchors { right: parent.right; verticalCenter: parent.verticalCenter; rightMargin: -4 }
        height: root.d + 10
        radius: height / 2
        width: (root.spread ? root.openWidth : root.restWidth) + 8 + (root.spread ? 24 : 0)
        opacity: root.spread ? 1 : 0
        Behavior on width { NumberAnimation { duration: 320; easing.type: Easing.OutBack; easing.overshoot: 1.2 } }
        Behavior on opacity { NumberAnimation { duration: 160 } }
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: "transparent" }
            GradientStop { position: 0.12; color: root.paper }
        }
    }

    Repeater {
        model: Info.active
        Item {
            id: bubble
            required property var modelData
            required property int index
            readonly property var p: modelData.player
            readonly property bool current: Info.player === p
            readonly property bool pinned: Info.follow === modelData.key
            readonly property bool over: root.overIndex === index
            // Laid out from the right: the last one sits at the right edge.
            readonly property int fromRight: root.n - 1 - index
            // Its cover, saved by notch-art as the big one is: players give web addresses too.
            property string art: ""
            readonly property string url: p?.trackArtUrl ?? ""
            onUrlChanged: fetchArt()
            Component.onCompleted: fetchArt()
            function fetchArt() {
                fetch.running = false;
                if (url) {
                    fetch.command = ["notch-art", url];
                    fetch.running = true;
                } else art = "";
            }
            Process {
                id: fetch
                stdout: StdioCollector { onStreamFinished: bubble.art = text.trim() ? "file://" + text.trim() : "" }
            }
            width: root.d
            height: root.d
            anchors.verticalCenter: parent.verticalCenter
            x: root.width - root.d - fromRight * (root.spread ? root.openStep : root.restStep)
            // Huddled, the followed one is in front; spread, they sit side by side.
            z: current ? 10 : index
            Behavior on x { NumberAnimation { duration: 340 + bubble.fromRight * 40; easing.type: Easing.OutBack; easing.overshoot: 1.6 } }
            scale: area.pressed ? 0.86 : over ? 1.14 : current || root.spread ? 1 : 0.88
            Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.OutBack; easing.overshoot: 2.4 } }

            // A soft halo breathes around the ones playing.
            Rectangle {
                anchors.centerIn: parent
                width: parent.width + 8
                height: width
                radius: width / 2
                color: "transparent"
                border.width: 2
                border.color: root.theme.accent
                visible: bubble.p?.isPlaying && !bubble.current
                SequentialAnimation on opacity {
                    running: parent.visible
                    loops: Animation.Infinite
                    NumberAnimation { from: 0.05; to: 0.45; duration: 900; easing.type: Easing.InOutSine }
                    NumberAnimation { from: 0.45; to: 0.05; duration: 900; easing.type: Easing.InOutSine }
                }
            }
            // A ring in the theme's colour for the one followed; a dark one parts the others.
            Rectangle {
                anchors.centerIn: parent
                width: parent.width + 4
                height: width
                radius: width / 2
                color: bubble.current ? root.theme.accent : root.paper
                Behavior on color { ColorAnimation { duration: 200 } }
            }
            ClippingRectangle {
                anchors.fill: parent
                radius: width / 2
                color: "#3a3a3a"
                AppIcon { anchors.centerIn: parent; visible: !bubble.art; size: 18; key: bubble.modelData.key; browser: Info.isBrowser(bubble.p) }
                Image {
                    anchors.fill: parent
                    source: bubble.art
                    sourceSize: Qt.size(96, 96)
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    opacity: bubble.current || bubble.over ? 1 : 0.72
                    Behavior on opacity { NumberAnimation { duration: 160 } }
                }
            }
            // The app, as a small badge.
            Rectangle {
                x: parent.width - width + 3
                y: parent.height - height + 3
                width: 15
                height: 15
                radius: 7.5
                color: root.paper
                AppIcon { anchors.centerIn: parent; size: 12; key: bubble.modelData.key; browser: Info.isBrowser(bubble.p) }
            }
            // Picked by hand: a pin, so it is clear why the notch stays with it.
            Rectangle {
                visible: bubble.pinned
                x: -3
                y: -3
                width: 14
                height: 14
                radius: 7
                color: root.theme.accent
                Icon { anchors.centerIn: parent; size: 10; text: "push_pin"; color: "#141414" }
            }
            MouseArea {
                id: area
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Info.pickSource(bubble.modelData.key)
            }

            // Its name, state and song, just under it.
            Rectangle {
                id: tip
                opacity: bubble.over ? 1 : 0
                visible: opacity > 0
                Behavior on opacity { NumberAnimation { duration: 140 } }
                // kept inside the notch: the right edge of the song row at most
                x: Math.min(parent.width / 2 - width / 2, root.width - bubble.x - width + 4)
                y: parent.height + 8
                z: 20
                width: tipCol.implicitWidth + 18
                height: tipCol.implicitHeight + 10
                radius: 10
                color: root.theme.raised
                border.width: 1
                border.color: Qt.alpha(root.theme.accent, 0.5)
                Column {
                    id: tipCol
                    anchors.centerIn: parent
                    spacing: 1
                    Row {
                        spacing: 6
                        Label { text: bubble.modelData.name; font.pixelSize: 12; color: root.theme.text }
                        Label {
                            text: bubble.pinned ? "Following" : bubble.p?.isPlaying ? "Playing" : "Paused"
                            font.pixelSize: 10
                            color: bubble.pinned || bubble.p?.isPlaying ? root.theme.accent : root.theme.soft
                        }
                    }
                    Label { text: bubble.p?.trackTitle ?? ""; font.pixelSize: 11; color: root.theme.soft; width: Math.min(implicitWidth, 240); elide: Text.ElideRight }
                }
            }
        }
    }
}
