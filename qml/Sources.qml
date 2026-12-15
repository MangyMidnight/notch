// The picker's Sources tab: every player the notch has seen, grouped by kind, each with its rule.
// A group is one line until opened, and says enough to stay shut: how many, how many are open,
// what is allowed or blocked, and the first few icons.
import QtQuick

Column {
    id: root
    property var theme
    property var reveal
    component Rise: Translate { property real part: 1; y: (1 - part) * 14 }
    spacing: 4
    readonly property color paper: theme.back.a > 0.5 ? theme.back : "#141418"
    readonly property var groups: [
        { id: "music", name: "Music apps", icon: "library_music" },
        { id: "browser", name: "Browsers", icon: "language" },
        { id: "video", name: "Video & pictures", icon: "movie" },
        { id: "other", name: "Other", icon: "apps" }
    ]
    // Groups opened by hand, by id; one with something playing opens by itself the first time.
    property var opened: ({})

    Label {
        width: parent.width
        bottomPadding: 6
        wrapMode: Text.WordWrap
        text: Info.wanted ? "NOTCH_PLAYER is set: only " + Info.wanted + " is followed, whatever these say."
            : "Auto follows music apps and music sites, and skips videos and pictures. Allow or block a source to decide for it."
        font.pixelSize: 11
        color: Info.wanted ? root.theme.warn : root.theme.soft
        opacity: root.reveal.at(1)
    }

    Repeater {
        model: root.groups
        Column {
            id: g
            required property var modelData
            required property int index
            readonly property var members: Info.sourceRows.filter(r => r.kind === modelData.id)
            readonly property int open: members.filter(r => r.running).length
            readonly property int allowed: members.reduce((n, r) => n + (r.rule === "allow") + r.sites.filter(x => x.rule === "allow").length, 0)
            readonly property int blocked: members.reduce((n, r) => n + (r.rule === "block") + r.sites.filter(x => x.rule === "block").length, 0)
            readonly property bool expanded: root.opened[modelData.id] ?? members.some(r => r.playing)
            visible: members.length > 0
            width: root.width
            opacity: root.reveal.at(2 + index)
            transform: Rise { part: root.reveal.at(2 + g.index) }
            Rectangle {
                width: parent.width
                height: 46
                radius: 12
                color: ha.containsMouse ? "#18ffffff" : "#0cffffff"
                Behavior on color { ColorAnimation { duration: 120 } }
                scale: ha.pressed ? 0.98 : 1
                Behavior on scale { NumberAnimation { duration: 240; easing.type: Easing.OutBack; easing.overshoot: 2 } }
                Rectangle {
                    x: 9
                    anchors.verticalCenter: parent.verticalCenter
                    width: 28; height: 28; radius: 9
                    color: Qt.alpha(root.theme.accent, 0.16)
                    Icon { anchors.centerIn: parent; size: 17; text: g.modelData.icon; color: root.theme.accent }
                }
                Column {
                    x: 46
                    anchors.verticalCenter: parent.verticalCenter
                    Row {
                        spacing: 6
                        Label { text: g.modelData.name; font.pixelSize: 13; color: root.theme.text }
                        Label { anchors.bottom: parent.bottom; text: g.members.length; font.pixelSize: 11; color: root.theme.soft }
                    }
                    Row {
                        spacing: 8
                        Label { visible: g.open > 0; text: g.open + " open"; font.pixelSize: 10; color: root.theme.accent }
                        Label { visible: g.allowed > 0; text: g.allowed + " allowed"; font.pixelSize: 10; color: root.theme.soft }
                        Label { visible: g.blocked > 0; text: g.blocked + " blocked"; font.pixelSize: 10; color: "#e0807a" }
                        Label { visible: !g.open && !g.allowed && !g.blocked; text: "All on Auto"; font.pixelSize: 10; color: root.theme.soft }
                    }
                }
                // Shut: the first members' icons, so it is clear what is inside.
                Row {
                    anchors { right: chevron.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                    spacing: -6
                    opacity: g.expanded ? 0 : 1
                    Behavior on opacity { NumberAnimation { duration: 160 } }
                    Repeater {
                        model: g.members.slice(0, 5)
                        Rectangle {
                            required property var modelData
                            width: 22; height: 22; radius: 11
                            color: root.paper
                            AppIcon { anchors.centerIn: parent; size: 18; key: parent.modelData.key; browser: parent.modelData.browser }
                        }
                    }
                    Label { visible: g.members.length > 5; leftPadding: 10; anchors.verticalCenter: parent.verticalCenter; text: "+" + (g.members.length - 5); font.pixelSize: 10; color: root.theme.soft }
                }
                Icon {
                    id: chevron
                    anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                    size: 20
                    text: "expand_more"
                    color: root.theme.soft
                    rotation: g.expanded ? 180 : 0
                    Behavior on rotation { NumberAnimation { duration: 280; easing.type: Easing.OutBack } }
                }
                MouseArea {
                    id: ha
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.opened = Object.assign({}, root.opened, { [g.modelData.id]: !g.expanded })
                }
            }
            // Opened: the members, sliding in one after another.
            Column {
                visible: g.expanded
                width: parent.width
                topPadding: 2
                bottomPadding: 6
                Repeater {
                    model: g.expanded ? g.members : []
                    SourceRow {
                        id: member
                        required property var modelData
                        required property int index
                        theme: root.theme
                        s: modelData
                        opacity: 0
                        transform: Translate { id: slide; y: -6 }
                        Component.onCompleted: arrive.start()
                        SequentialAnimation {
                            id: arrive
                            PauseAnimation { duration: Math.min(member.index, 8) * 25 }
                            ParallelAnimation {
                                NumberAnimation { target: member; property: "opacity"; to: 1; duration: 200 }
                                NumberAnimation { target: slide; property: "y"; to: 0; duration: 260; easing.type: Easing.OutCubic }
                            }
                        }
                    }
                }
            }
        }
    }

    // Nothing seen yet: how the list fills itself.
    Column {
        visible: Info.sourceRows.length === 0
        width: parent.width
        topPadding: 14
        bottomPadding: 14
        spacing: 8
        opacity: root.reveal.at(2)
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 52; height: 52; radius: 26
            color: Qt.alpha(root.theme.accent, 0.16)
            Icon { anchors.centerIn: parent; size: 28; text: Info.sourcesIcon; color: root.theme.accent }
        }
        Label { anchors.horizontalCenter: parent.horizontalCenter; text: "Nothing has played yet"; font.pixelSize: 14; color: root.theme.text }
        Label {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: "Apps and sites show up here the first time they play, and stay listed after they close."
            font.pixelSize: 11
            color: root.theme.soft
        }
    }
    Label {
        visible: Info.sourceRows.length > 0
        topPadding: 4
        width: parent.width
        wrapMode: Text.WordWrap
        text: "Sources on Auto that haven't played for " + Info.forgetDays + " days are forgotten; ones you gave a rule stay."
        font.pixelSize: 10
        color: root.theme.soft
        opacity: root.reveal.at(6)
    }
}
