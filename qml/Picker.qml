// Pick a theme from live previews. Hovering one tries it on the notch itself.
import QtQuick

Column {
    id: root
    property var theme
    property string trying: ""
    signal done
    property alias shown: reveal.shown
    readonly property Reveal reveal: Reveal { id: reveal }
    component Rise: Translate { property real part: 1; y: (1 - part) * 14 }
    spacing: 10

    Item {
        width: parent.width
        height: 30
        opacity: reveal.at(0)
        Label { anchors.verticalCenter: parent.verticalCenter; text: "Theme"; font.pixelSize: 15; color: root.theme.text }
        RoundButton { anchors.right: parent.right; icon: "close"; size: 30; iconColor: root.theme.soft; onClicked: { root.trying = ""; root.done(); } }
    }
    Grid {
        columns: 2
        spacing: 8
        Repeater {
            model: root.theme.all
            Column {
                id: tile
                required property var modelData
                required property int index
                opacity: reveal.at(1 + index)
                transform: Rise { part: reveal.at(1 + tile.index) }
                readonly property bool current: Info.theme === modelData.id
                spacing: 4
                Rectangle {
                    id: box
                    width: (root.width - 8) / 2
                    height: 58
                    radius: 8
                    scale: area.pressed ? 0.96 : area.containsMouse ? 1.03 : 1
                    Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.OutBack; easing.overshoot: 2 } }
                    color: "#000000"
                    border.width: tile.current ? 2 : 1
                    border.color: tile.current ? root.theme.accent : area.containsMouse ? "#80ffffff" : "#38ffffff"
                    Theme { id: look; name: tile.modelData.id }
                    Outline { theme: look; width: face.implicitWidth; height: 36; y: box.border.width; anchors.horizontalCenter: parent.horizontalCenter }
                    Small { id: face; theme: look; sample: true; textWidth: 84; y: box.border.width; anchors.horizontalCenter: parent.horizontalCenter }
                    MouseArea {
                        id: area
                        anchors.fill: parent
                        hoverEnabled: true
                        onEntered: root.trying = tile.modelData.id
                        onExited: if (root.trying === tile.modelData.id) root.trying = ""
                        onClicked: Info.theme = tile.modelData.id
                    }
                }
                Row {
                    spacing: 4
                    Label { text: tile.modelData.name; color: tile.current ? root.theme.text : root.theme.soft }
                    Icon { visible: tile.current; text: "check"; size: 15; color: root.theme.accent }
                }
            }
        }
    }
    Item {
        width: parent.width
        height: 28
        opacity: reveal.at(7)
        Label { anchors.verticalCenter: parent.verticalCenter; text: "Size when no music is open"; font.pixelSize: 13; color: root.theme.text }
        Row {
            anchors.right: parent.right
            spacing: 6
            Repeater {
                model: ["small", "medium", "large"]
                Chip {
                    required property string modelData
                    theme: root.theme
                    text: modelData[0].toUpperCase() + modelData.slice(1)
                    on: Info.size === modelData
                    onClicked: Info.size = modelData
                }
            }
        }
    }
    Label { text: "Show when closed"; font.pixelSize: 13; color: root.theme.text; opacity: reveal.at(7) }
    Flow {
        opacity: reveal.at(8)
        width: parent.width
        spacing: 6
        Repeater {
            model: [
                { id: "time", name: "Time" }, { id: "weather", name: "Weather" }, { id: "date", name: "Date" }, { id: "temps", name: "CPU and GPU" },
                { id: "batteries", name: "Batteries" }, { id: "progress", name: "Progress bar" }
            ]
            Chip {
                required property var modelData
                theme: root.theme
                text: modelData.name
                on: Info.show.includes(modelData.id)
                onClicked: Info.toggle(modelData.id)
            }
        }
    }
}
