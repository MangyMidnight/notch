import QtQuick

Rectangle {
    id: root
    property alias icon: glyph.text
    property alias iconColor: glyph.color
    property int size: 32
    property bool usable: true
    signal clicked
    readonly property alias hovered: area.containsMouse
    implicitWidth: size
    implicitHeight: size
    radius: size / 2
    opacity: usable ? 1 : 0.35
    color: area.containsMouse && usable ? (area.pressed ? "#38ffffff" : "#22ffffff") : "transparent"
    Behavior on color { ColorAnimation { duration: 120 } }
    // Dips when pressed, springs back when released.
    scale: area.pressed && usable ? 0.82 : 1
    Behavior on scale { NumberAnimation { duration: area.pressed ? 70 : 320; easing.type: area.pressed ? Easing.OutQuad : Easing.OutBack; easing.overshoot: 2.5 } }
    Icon {
        id: glyph
        anchors.centerIn: parent
        size: root.size * 0.7
        onTextChanged: pop.restart() // play turning into pause
        NumberAnimation { id: pop; target: glyph; property: "scale"; from: 0.5; to: 1; duration: 300; easing.type: Easing.OutBack; easing.overshoot: 2 }
    }
    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; onClicked: if (root.usable) root.clicked() }
}
