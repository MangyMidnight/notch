import QtQuick
import Quickshell.Widgets

ClippingRectangle {
    id: root
    property real size: 22
    implicitWidth: size
    implicitHeight: size
    radius: Math.max(4, size / 9)
    color: "#3a3a3a"
    Icon { anchors.centerIn: parent; text: "music_note"; size: root.size * 0.6; color: "#b4b4b4" }
    Image {
        id: picture
        anchors.fill: parent
        source: Info.cover
        sourceSize: Qt.size(160, 160)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        // A new cover settles into place.
        onStatusChanged: if (status === Image.Ready) settle.restart()
        ParallelAnimation {
            id: settle
            NumberAnimation { target: picture; property: "scale"; from: 1.25; to: 1; duration: 450; easing.type: Easing.OutCubic }
            NumberAnimation { target: picture; property: "opacity"; from: 0; to: 1; duration: 250 }
        }
    }
}
