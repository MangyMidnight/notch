// Block, Auto or Allow for one source: three marks with a thumb that slides between them, red
// for block, grey for auto, the theme's colour for allow.
import QtQuick

Item {
    id: root
    property var theme
    property string rule: "auto"
    signal picked(string rule)
    readonly property var rules: [
        { id: "block", icon: "block", name: "Block" },
        { id: "auto", icon: "hdr_auto", name: "Auto" },
        { id: "allow", icon: "check", name: "Allow" }
    ]
    readonly property real cell: 26
    readonly property int at: rules.findIndex(r => r.id === rule)
    property int over: -1 // the mark under the mouse
    width: cell * 3 + 4
    height: 24
    Rectangle { anchors.fill: parent; radius: height / 2; color: "#12ffffff"; border.width: 1; border.color: "#22ffffff" }
    Rectangle {
        x: 2 + root.at * root.cell
        y: 2
        width: root.cell
        height: root.height - 4
        radius: height / 2
        color: root.rule === "block" ? "#e0605a" : root.rule === "allow" ? root.theme.accent : "#5a5a5a"
        Behavior on x { NumberAnimation { duration: 300; easing.type: Easing.OutBack; easing.overshoot: 1.5 } }
        Behavior on color { ColorAnimation { duration: 200 } }
    }
    Row {
        x: 2
        y: 2
        Repeater {
            model: root.rules
            Item {
                id: c
                required property var modelData
                required property int index
                readonly property bool on: root.rule === modelData.id
                width: root.cell
                height: root.height - 4
                Icon { anchors.centerIn: parent; size: 13; text: c.modelData.icon; color: c.on ? "#141414" : a.containsMouse ? root.theme.text : root.theme.soft }
                MouseArea {
                    id: a
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onContainsMouseChanged: if (containsMouse) root.over = c.index; else if (root.over === c.index) root.over = -1
                    onClicked: root.picked(c.modelData.id)
                }
                scale: a.pressed ? 0.85 : 1
                Behavior on scale { NumberAnimation { duration: 240; easing.type: Easing.OutBack; easing.overshoot: 2.5 } }
            }
        }
    }
    // The word for the mark under the mouse, above it, since the marks alone are small.
    Rectangle {
        visible: root.over >= 0
        x: 2 + root.over * root.cell + root.cell / 2 - width / 2
        y: -height - 4
        z: 5
        width: word.implicitWidth + 12
        height: 18
        radius: 9
        color: root.theme.back.a > 0.5 ? Qt.lighter(root.theme.back, 1.6) : "#2a2a2a"
        Label { id: word; anchors.centerIn: parent; text: root.over >= 0 ? root.rules[root.over].name : ""; font.pixelSize: 10; color: root.theme.text }
    }
}
