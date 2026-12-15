// The closed notch. Also drawn as the previews in the theme picker.
import QtQuick

Item {
    id: root
    property var theme
    property real textWidth: 260
    property bool ownCover: true // the real notch draws one that grows as it opens
    property bool sample: false // previews need something to show when no music is open
    readonly property bool song: Info.hasSong || sample
    readonly property real k: song ? 1 : Info.scale // easier to hit when there is no song to show
    implicitWidth: row.implicitWidth + 28 * k + theme.ear * 2
    implicitHeight: Math.round(36 * k)

    Row {
        id: row
        anchors.centerIn: parent
        height: parent.height
        spacing: root.song ? 9 : 14 * root.k

        Cover {
            visible: root.song && root.theme.cover
            opacity: root.ownCover ? 1 : 0
            anchors.verticalCenter: parent.verticalCenter
        }
        Row {
            visible: root.song && root.theme.words
            height: parent.height
            spacing: 5
            Label {
                id: title
                height: parent.height
                width: Math.min(implicitWidth, root.textWidth * (root.sample ? 1 : 0.65))
                text: Info.hasSong ? Info.title : "Song title"
                color: root.theme.text
            }
            Label {
                height: parent.height
                width: Math.min(implicitWidth, root.textWidth - title.width)
                visible: text !== "" && !root.sample
                text: Info.artist ? "· " + Info.artist : ""
                color: root.theme.soft
            }
        }
        Row {
            visible: root.song && root.theme.bars > 0
            anchors.verticalCenter: parent.verticalCenter
            height: 16
            spacing: 2
            Repeater {
                model: root.theme.bars
                Rectangle {
                    required property int index
                    // fewer bars than bands: spread over them, low notes to high
                    readonly property int band: Math.round(index * 6 / Math.max(1, root.theme.bars - 1))
                    anchors.verticalCenter: parent.verticalCenter
                    width: 3
                    height: Math.max(3, 16 * Info.bars[band])
                    Behavior on height { NumberAnimation { duration: 70 } }
                    radius: 1.5
                    color: root.theme.accent
                }
            }
        }
        Rectangle {
            visible: root.song && chips.count > 0
            anchors.verticalCenter: parent.verticalCenter
            width: 1
            height: 14
            color: "#40ffffff"
        }
        Repeater {
            id: chips
            model: root.sample ? [] : Info.chips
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
