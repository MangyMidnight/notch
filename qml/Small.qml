// The closed notch. Also drawn as the previews in the theme picker.
import QtQuick

Item {
    id: root
    property var theme
    property real textWidth: 260
    property bool ownCover: true // the real notch draws one that grows as it opens
    property bool sample: false // previews need something to show when no music is open
    readonly property bool song: Info.hasSong || sample
    readonly property real k: sample ? 1 : theme.scale // the chosen size; previews stay small to fit their tiles
    implicitWidth: row.implicitWidth + 28 * k + theme.ear * 2
    implicitHeight: Math.round(36 * k)

    Row {
        id: row
        anchors.centerIn: parent
        height: parent.height
        spacing: (root.song ? 9 : 14) * root.k

        Cover {
            size: 22 * root.k
            visible: root.song && root.theme.cover
            opacity: root.ownCover ? 1 : 0
            anchors.verticalCenter: parent.verticalCenter
        }
        Row {
            visible: root.song && root.theme.words
            height: parent.height
            spacing: 5 * root.k
            Label {
                id: title
                height: parent.height
                font.pixelSize: Math.round(12 * root.k)
                width: Math.min(implicitWidth, root.textWidth * root.k * (root.sample ? 1 : 0.65))
                text: Info.hasSong ? Info.title : "Song title"
                color: root.theme.text
            }
            Label {
                height: parent.height
                font.pixelSize: Math.round(12 * root.k)
                width: Math.min(implicitWidth, root.textWidth * root.k - title.width)
                visible: text !== "" && !root.sample
                text: Info.artist ? "· " + Info.artist : ""
                color: root.theme.soft
            }
        }
        Row {
            visible: root.song && root.theme.bars > 0
            anchors.verticalCenter: parent.verticalCenter
            height: 16 * root.k
            spacing: 2 * root.k
            Repeater {
                model: root.theme.bars
                Rectangle {
                    required property int index
                    // fewer bars than bands: spread over them, low notes to high
                    readonly property int band: Math.round(index * 6 / Math.max(1, root.theme.bars - 1))
                    anchors.verticalCenter: parent.verticalCenter
                    width: 3 * root.k
                    // No animation between frames: cava's frames are smooth already, and one would redraw
                    // the notch at the monitor's full rate (160 times a second on a fast one) while
                    // music plays, over games too. This way it is drawn only when a frame comes.
                    height: Math.max(3, 16 * root.k * Info.bars[band])
                    radius: width / 2
                    color: root.theme.accent
                }
            }
        }
        Rectangle {
            visible: root.song && chips.count > 0
            anchors.verticalCenter: parent.verticalCenter
            width: 1
            height: 14 * root.k
            color: "#40ffffff"
        }
        Repeater {
            id: chips
            model: root.sample ? [] : root.theme.chips
            Row {
                id: chip
                required property var modelData
                height: row.height
                spacing: 4 * root.k
                Icon { height: parent.height; size: Math.round(15 * root.k); text: chip.modelData.icon; color: chip.modelData.warn ? root.theme.warn : root.theme.accent }
                Label { height: parent.height; font.pixelSize: Math.round(12 * root.k); text: chip.modelData.text; color: chip.modelData.warn ? root.theme.warn : root.theme.text }
            }
        }
    }
    Rectangle {
        visible: root.theme.edge && root.song
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: root.theme.ear + 14; rightMargin: root.theme.ear + 14 }
        height: 2
        color: "#30ffffff"
        Rectangle { height: 2; width: parent.width * (Info.hasSong ? Info.progress : 0.4); color: root.theme.accent }
    }
}
