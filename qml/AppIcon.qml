// An app's own icon, from its desktop entry; a symbol when it has none.
import QtQuick
import Quickshell

Item {
    id: root
    property string key // a source's key: its desktop entry, or the player's name
    property bool browser: false
    property real size: 24
    implicitWidth: size
    implicitHeight: size
    // Looked up again once the desktop entries have been read: at the start they may not be yet.
    readonly property var entry: { DesktopEntries.applications.values; return key ? DesktopEntries.heuristicLookup(key) : null; }
    readonly property string path: entry?.icon ? Quickshell.iconPath(entry.icon, true) : ""
    Image {
        id: img
        anchors.fill: parent
        source: root.path
        sourceSize: Qt.size(root.size * 2, root.size * 2)
        visible: status === Image.Ready
        smooth: true
        mipmap: true
    }
    Rectangle {
        visible: !img.visible
        anchors.fill: parent
        radius: width / 2
        color: "#3a3a3a"
        Icon { anchors.centerIn: parent; size: root.size * 0.62; color: "#d0d0d0"; text: root.browser ? "language" : "music_note" }
    }
}
