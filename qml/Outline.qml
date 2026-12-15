// The notch itself: flat against the top edge, with flared corners when the theme has them.
import QtQuick
import QtQuick.Shapes

Item {
    id: root
    property bool floating: false // dragged away from the top: a plain rounded bar
    property var theme
    property real radius: 14
    property real e: theme.ear
    property color back: theme.back
    property color line: theme.line
    Behavior on e { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
    Behavior on back { ColorAnimation { duration: 220 } }
    Behavior on line { ColorAnimation { duration: 220 } }
    readonly property real r: Math.min(radius, height / 2)
    readonly property real i: theme.line.a > 0 ? 0.5 : 0 // keeps the line on whole pixels

    Rectangle {
        visible: root.floating
        anchors.fill: parent
        radius: root.r
        color: root.back
        border.color: root.line
        border.width: root.theme.line.a > 0 ? 1 : 0
    }
    Shape {
        visible: !root.floating
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: root.back
            strokeColor: root.line
            strokeWidth: root.theme.line.a > 0 ? 1 : -1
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
