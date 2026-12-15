// A rounded on/off choice in the theme picker.
import QtQuick

Rectangle {
    id: root
    property var theme
    property alias text: label.text
    property bool on: false
    signal clicked
    width: label.implicitWidth + 20
    height: 28
    radius: 14
    color: on ? theme.accent : area.containsMouse ? "#22ffffff" : "transparent"
    border.width: on ? 0 : 1
    border.color: "#50ffffff"
    scale: area.pressed ? 0.92 : 1
    Behavior on color { ColorAnimation { duration: 140 } }
    Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.OutBack; easing.overshoot: 2.5 } }
    Label { id: label; anchors.centerIn: parent; color: root.on ? "#141414" : root.theme.text }
    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; onClicked: root.clicked() }
}
