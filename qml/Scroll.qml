// A line of text that, when it doesn't fit, slides to show its end, waits, and slides back.
// The side that runs on past the edge fades out.
import QtQuick
import QtQuick.Effects

Item {
    id: root
    property alias text: line.text
    property alias color: line.color
    property alias font: line.font
    property bool running: true
    readonly property real over: Math.max(0, line.implicitWidth - width)
    implicitHeight: line.implicitHeight
    clip: true
    Item {
        id: body
        anchors.fill: parent
        layer.enabled: root.over > 0
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: mask
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1.0
        }
        Label { id: line; elide: Text.ElideNone; x: 0; height: parent.height }
    }
    // Where the text goes on past an edge, that edge fades.
    Item {
        id: mask
        anchors.fill: parent
        visible: false
        layer.enabled: true
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: line.x < -1 ? "transparent" : "white" }
                GradientStop { position: Math.min(0.5, 18 / Math.max(1, root.width)); color: "white" }
                GradientStop { position: 1 - Math.min(0.5, 18 / Math.max(1, root.width)); color: "white" }
                GradientStop { position: 1; color: line.x > -root.over + 1 ? "transparent" : "white" }
            }
        }
    }
    function sync() {
        slide.stop();
        line.x = 0;
        if (over > 0 && running) slide.restart();
    }
    onOverChanged: sync()
    onRunningChanged: sync()
    Connections { target: line; function onTextChanged() { root.sync(); } }
    SequentialAnimation {
        id: slide
        loops: Animation.Infinite
        PauseAnimation { duration: 1800 }
        NumberAnimation { target: line; property: "x"; to: -root.over; duration: Math.max(600, root.over * 28); easing.type: Easing.InOutSine }
        PauseAnimation { duration: 1800 }
        NumberAnimation { target: line; property: "x"; to: 0; duration: Math.max(600, root.over * 28); easing.type: Easing.InOutSine }
    }
}
