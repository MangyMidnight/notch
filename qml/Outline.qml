// The notch itself: flat against the top edge, with flared corners when the theme has them.
// In the progress fill style a tint of the colour sweeps across it as the song plays.
import QtQuick
import QtQuick.Shapes

Item {
    id: root
    property bool floating: false // dragged away from the top: a plain rounded bar
    property var theme
    property bool filling: true // the progress fill shows; the open notch hides it
    property real veil: 0 // how far the theme's veil has come in, 0 to 1: only an open notch has one
    property real radius: 14
    property real e: theme.ear
    property color back: theme.back
    property color line: theme.line
    Behavior on e { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
    Behavior on back { ColorAnimation { duration: 220 } }
    Behavior on line { ColorAnimation { duration: 220 } }
    // The veil leaves with its style as slowly as the next style's back comes, and keeps its colour
    // while it goes: gone at once, the notch would flash see-through before the new back is in.
    property real veiled: theme.veiled ? 1 : 0
    Behavior on veiled { NumberAnimation { duration: 220 } }
    property color veilFill // set, not bound: it keeps its colour while the next style comes
    Component.onCompleted: veilFill = theme.veil
    Behavior on veilFill { ColorAnimation { duration: 220 } }
    function holdVeil() { if (theme.veiled) veilFill = theme.veil; }
    Connections {
        target: root.theme
        function onVeilChanged() { root.holdVeil(); }
        function onVeiledChanged() { root.holdVeil(); }
    }
    readonly property real r: Math.min(radius, height / 2)
    readonly property real i: theme.line.a > 0 || veil > 0 ? 0.5 : 0 // keeps the line on whole pixels

    // The shape, in one colour and with or without its line.
    component Body: Item {
        id: body
        property color fill
        property color stroke: "transparent"
        Rectangle {
            visible: root.floating
            width: root.width
            height: root.height
            radius: root.r
            color: body.fill
            border.color: body.stroke
            border.width: body.stroke.a > 0 ? 1 : 0
        }
        Shape {
            visible: !root.floating
            width: root.width
            height: root.height
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                fillColor: body.fill
                strokeColor: body.stroke
                strokeWidth: body.stroke.a > 0 ? 1 : -1
                startX: root.i
                startY: 0
                PathArc { x: root.e + root.i; y: root.e; radiusX: root.e; radiusY: root.e }
                PathLine { x: root.e + root.i; y: root.height - root.r }
                PathArc { x: root.e + root.r; y: root.height - root.i; radiusX: root.r; radiusY: root.r; direction: PathArc.Counterclockwise }
                PathLine { x: root.width - root.e - root.r; y: root.height - root.i }
                PathArc { x: root.width - root.e - root.i; y: root.height - root.r; radiusX: root.r; radiusY: root.r; direction: PathArc.Counterclockwise }
                PathLine { x: root.width - root.e - root.i; y: root.e }
                PathArc { x: root.width - root.i; y: 0; radiusX: root.e; radiusY: root.e }
            }
        }
    }

    // Under the notch's own back, which is see-through in the styles that are veiled. A faint light
    // edge keeps its shape where the veil meets a dark background.
    Body {
        visible: opacity > 0
        opacity: root.veil * root.veiled
        fill: root.veilFill
        stroke: Qt.alpha("#ffffff", 0.09)
    }
    Body { fill: root.back; stroke: root.line }
    Item {
        // as far across as the song has played (a sample in previews when nothing plays). It steps once a
        // second, a pixel or two: gliding between would redraw the notch at the monitor's full rate.
        width: root.width * (Info.hasSong ? Info.progress : 0.4)
        height: root.height
        clip: true
        visible: root.theme.fill
        opacity: root.filling ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 180 } }
        Body { fill: Qt.alpha(root.theme.accent, 0.3) }
    }
}
