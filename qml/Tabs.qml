// The picker's tabs, grown out of the open notch's row of small icons: the customize icon it was
// opened from splits into Look and Sources, while the other icons fold away; going back unfolds
// them again before the open notch returns. Sits where that row was, so the two read as one.
import QtQuick

Item {
    id: root
    property var theme
    property Choices choices
    property bool shown: false
    property string current: "look"
    signal picked(string id)
    signal back
    height: 22

    // 0: the open notch's row, 1: the tabs.
    property bool folded: false
    property real fold: folded ? 1 : 0
    // Icons are drawn snapped to whole pixels (Icon.qml), so while they slide and grow each would jump
    // on its own, a pixel at a time, and the row would shake. Moving, they are drawn as images, which
    // move smoothly between pixels; still, sharp again.
    readonly property bool moving: fold > 0.001 && fold < 0.999
    // Unfolding into the tabs it springs; folding back it settles without going past, or the icons
    // would spread wider than the open notch's and snap back.
    Behavior on fold { NumberAnimation { duration: 420; easing.type: root.folded ? Easing.OutBack : Easing.OutCubic; easing.overshoot: 1.2 } }
    onShownChanged: if (shown) unfoldSoon.restart(); else { unfoldSoon.stop(); folded = false; }
    Timer { id: unfoldSoon; interval: 60; onTriggered: root.folded = true }
    // Back: the row comes back first, then the open notch.
    function goBack() { folded = false; leave.restart(); }
    Timer { id: leave; interval: 220; onTriggered: root.back() }

    readonly property var tabs: [
        { id: "look", icon: "palette", name: "Look" },
        { id: "sources", icon: Info.sourcesIcon, name: "Sources" }
    ]

    RoundButton {
        anchors.verticalCenter: parent.verticalCenter
        x: -8 + 8 * root.fold
        opacity: Math.min(1, root.fold)
        visible: opacity > 0
        icon: "arrow_back"
        size: 24
        iconColor: root.theme.soft
        onClicked: root.goBack()
    }

    // One of the open notch's own icons, shrinking away as the tabs come.
    component Tool: Item {
        property alias icon: glyph.text
        property bool lit: false
        width: 22 * (1 - Math.min(1, root.fold)) // as wide as the open notch's buttons
        height: 22
        clip: true
        opacity: 1 - Math.min(1, root.fold * 1.6)
        Icon {
            id: glyph
            anchors.centerIn: parent
            size: 15
            scale: 1 - 0.5 * Math.min(1, root.fold)
            color: parent.lit ? root.theme.accent : Qt.alpha(root.theme.soft, 0.6)
            layer.enabled: root.moving
            layer.smooth: true
        }
    }

    Row {
        anchors.centerIn: parent
        // Folded back, the icons stand exactly where the open notch's own stand (22 apart by 2), so
        // nothing moves when that row takes over.
        spacing: 2 * (1 - Math.min(1, Math.max(0, root.fold)))
        Tool { icon: "flip_to_front"; lit: root.choices?.onTop ?? false }
        Tool { icon: root.choices?.pinned ? "lock" : "lock_open"; lit: root.choices?.pinned ?? false }
        Row {
            spacing: 4 * root.fold
            Repeater {
                model: root.tabs
                Rectangle {
                    id: tab
                    required property var modelData
                    required property int index
                    readonly property bool on: root.current === modelData.id
                    // Look starts as the customize icon itself; Sources grows out of its side.
                    readonly property real full: 26 + (on ? name.implicitWidth + 8 : 0)
                    anchors.verticalCenter: parent.verticalCenter
                    width: index === 0 ? 22 + (full - 22) * root.fold : full * Math.max(0, root.fold)
                    height: 22
                    radius: 11
                    clip: true
                    color: on && root.fold > 0.3 ? Qt.alpha(root.theme.accent, Math.min(1, root.fold)) : area.containsMouse ? "#22ffffff" : "transparent"
                    Behavior on color { ColorAnimation { duration: 180 } }
                    Behavior on width { enabled: root.fold === 1; NumberAnimation { duration: 300; easing.type: Easing.OutBack; easing.overshoot: 1.5 } }
                    scale: area.pressed ? 0.9 : 1
                    Behavior on scale { NumberAnimation { duration: 240; easing.type: Easing.OutBack; easing.overshoot: 2.5 } }
                    Icon {
                        x: index === 0 ? 3 + 2 * root.fold : 5
                        layer.enabled: root.moving
                        layer.smooth: true
                        anchors.verticalCenter: parent.verticalCenter
                        size: 15
                        text: tab.index === 0 && root.fold < 0.5 ? "tune" : tab.modelData.icon
                        color: tab.on && root.fold > 0.3 ? "#141414" : root.fold < 0.5 ? Qt.alpha(root.theme.soft, 0.6) : root.theme.text
                    }
                    Label { id: name; x: 25; anchors.verticalCenter: parent.verticalCenter; text: tab.modelData.name; color: "#141414"; opacity: tab.on ? root.fold : 0 }
                    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.picked(tab.modelData.id) }
                }
            }
        }
        Tool { icon: "bookmarks" }
        Tool { icon: "control_point_duplicate" }
        Tool { icon: "close" }
    }
}
