// One source in the Sources tab: its icon, its name, a line saying why it is or isn't followed,
// and Block | Auto | Allow. A browser opens into its sites: the open ones and the ones given a
// rule, the rest folded into one line. A source not running can be forgotten with its ×.
import QtQuick

Column {
    id: row
    property var theme
    property var s
    property bool expanded: s.running && s.sites.length > 0
    property bool allSites: false
    readonly property var shownSites: allSites ? s.sites : s.sites.filter(x => x.running || x.rule !== "auto")
    readonly property int hiddenSites: s.sites.length - shownSites.length
    width: parent ? parent.width : 388

    component Line: Rectangle {
        id: line
        property var theme
        property string icon
        property string key
        property bool browser: false
        property string name
        property string note
        property string rule
        property bool running
        property bool playing
        property bool forgettable: !running
        property real indent: 0
        signal picked(string rule)
        signal forget
        signal tapped
        width: parent ? parent.width : 388
        height: indent ? 30 : 36
        radius: 9
        color: hov.hovered ? "#14ffffff" : "transparent"
        Behavior on color { ColorAnimation { duration: 120 } }
        HoverHandler { id: hov }
        // A thread down from the browser to its sites.
        Rectangle { visible: line.indent > 0; x: 18; width: 1; height: parent.height; color: "#24ffffff" }
        Item {
            id: mark
            x: 8 + line.indent
            width: line.indent ? 16 : 22
            height: width
            anchors.verticalCenter: parent.verticalCenter
            AppIcon { visible: !line.icon; anchors.fill: parent; size: parent.width; key: line.key; browser: line.browser; opacity: line.running ? 1 : 0.6 }
            Icon { visible: !!line.icon; anchors.centerIn: parent; size: 15; text: line.icon; color: line.running ? line.theme.accent : line.theme.soft }
            // Playing now: a dot in its corner.
            Rectangle {
                visible: line.playing
                x: parent.width - 7; y: -2
                width: 9; height: 9; radius: 4.5
                color: line.theme.accent
                border.width: 2
                border.color: line.theme.back.a > 0.5 ? line.theme.back : "#141418"
            }
        }
        Row {
            x: mark.x + mark.width + 9
            width: parent.width - x - rules.width - 14 - (bin.visible ? bin.width + 4 : 0)
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6
            Label { id: label; text: line.name; font.pixelSize: line.indent ? 11 : 12; color: line.running ? line.theme.text : line.theme.soft }
            Label { width: Math.max(0, parent.width - label.width - 6); anchors.verticalCenter: parent.verticalCenter; text: line.note; font.pixelSize: 10; color: line.theme.soft }
        }
        MouseArea { anchors.fill: parent; anchors.rightMargin: rules.width + 40; onClicked: line.tapped() }
        Rectangle {
            id: bin
            visible: line.forgettable && hov.hovered
            anchors { right: rules.left; rightMargin: 4; verticalCenter: parent.verticalCenter }
            width: 22; height: 22; radius: 11
            color: ba.containsMouse ? "#40e0605a" : "#22ffffff"
            Icon { anchors.centerIn: parent; size: 14; text: "close"; color: line.theme.soft }
            MouseArea { id: ba; anchors.fill: parent; hoverEnabled: true; onClicked: line.forget() }
        }
        RuleSwitch {
            id: rules
            anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
            theme: line.theme
            rule: line.rule
            onPicked: r => line.picked(r)
        }
    }

    Line {
        theme: row.theme
        key: row.s.key
        browser: row.s.browser
        name: row.s.name
        note: row.s.sites.length ? row.s.sites.length + (row.s.sites.length === 1 ? " site" : " sites") + (row.expanded ? "" : " ›") + (row.s.running ? " · " + Info.why(row.s) : "")
            : Info.why(row.s)
        rule: row.s.rule
        running: row.s.running
        playing: row.s.playing
        onPicked: r => Info.setRule(row.s.key, r)
        onForget: Info.forget(row.s.key)
        onTapped: if (row.s.sites.length) row.expanded = !row.expanded
    }
    Repeater {
        model: row.expanded ? row.shownSites : []
        Line {
        theme: row.theme
            required property var modelData
            icon: "public"
            indent: 18
            name: modelData.site
            // On Auto a site goes with its browser's rule; say so when that is not Auto.
            note: modelData.running ? Info.why(Object.assign({}, modelData, { rule: modelData.rule === "auto" ? row.s.rule : modelData.rule }))
                : modelData.rule === "auto" && row.s.rule !== "auto" ? "as " + row.s.name : ""
            rule: modelData.rule
            running: modelData.running
            playing: modelData.playing
            onPicked: r => Info.setRule(row.s.key, r, modelData.site)
            onForget: Info.forget(row.s.key, modelData.site)
        }
    }
    // The sites on Auto and not open, folded into one line.
    Item {
        visible: row.expanded && row.hiddenSites > 0
        width: row.width
        height: 26
        Rectangle { x: 18; width: 1; height: parent.height / 2; color: "#24ffffff" }
        Row {
            x: 30
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4
            Icon { anchors.verticalCenter: parent.verticalCenter; size: 14; text: "more_horiz"; color: row.theme.soft }
            Label { anchors.verticalCenter: parent.verticalCenter; text: row.hiddenSites + " more on Auto"; font.pixelSize: 11; color: row.theme.accent }
        }
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: row.allSites = true }
    }
}
