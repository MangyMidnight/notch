// Pick a style and a colour from live previews. Hovering one tries it on the notch itself.
import QtQuick

Column {
    id: root
    property var theme
    // What the pointer is trying on; empty when it is over nothing.
    property string tryStyle: ""
    property string tryColour: ""
    property string tryCustom: ""
    function stopTrying() { tryStyle = ""; tryColour = ""; tryCustom = ""; }
    signal done
    property alias shown: reveal.shown
    readonly property Reveal reveal: Reveal { id: reveal }
    component Rise: Translate { property real part: 1; y: (1 - part) * 14 }
    component Heading: Label { font.pixelSize: 13; color: root.theme.text }
    spacing: 10

    Item {
        width: parent.width
        height: 30
        opacity: reveal.at(0)
        Label { anchors.verticalCenter: parent.verticalCenter; text: "Style"; font.pixelSize: 15; color: root.theme.text }
        RoundButton { anchors.right: parent.right; icon: "close"; size: 30; iconColor: root.theme.soft; onClicked: { root.stopTrying(); root.done(); } }
    }
    Grid {
        columns: 2
        spacing: 8
        Repeater {
            model: root.theme.styles
            Column {
                id: tile
                required property var modelData
                required property int index
                opacity: reveal.at(1 + index)
                transform: Rise { part: reveal.at(1 + tile.index) }
                readonly property bool current: Info.style === modelData.id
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
                    // Each preview wears the colour being chosen or tried.
                    Theme { id: look; style: tile.modelData.id; colour: root.theme.colour; custom: root.theme.custom }
                    Outline { theme: look; width: face.implicitWidth; height: 36; y: box.border.width; anchors.horizontalCenter: parent.horizontalCenter }
                    Small { id: face; theme: look; sample: true; textWidth: 84; y: box.border.width; anchors.horizontalCenter: parent.horizontalCenter }
                    MouseArea {
                        id: area
                        anchors.fill: parent
                        hoverEnabled: true
                        onEntered: root.tryStyle = tile.modelData.id
                        onExited: if (root.tryStyle === tile.modelData.id) root.tryStyle = ""
                        onClicked: Info.style = tile.modelData.id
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

    // ---- colour
    Item {
        width: parent.width
        height: 28
        opacity: reveal.at(6)
        transform: Rise { part: reveal.at(6) }
        Heading { anchors.verticalCenter: parent.verticalCenter; text: "Colour" }
        Row {
            anchors.right: parent.right
            spacing: 6
            Repeater {
                model: root.theme.colours
                Chip {
                    required property var modelData
                    theme: root.theme
                    text: modelData.name
                    on: Info.colour === modelData.id
                    onClicked: Info.colour = modelData.id
                    HoverHandler {
                        onHoveredChanged: {
                            if (hovered) root.tryColour = parent.modelData.id;
                            else if (root.tryColour === parent.modelData.id) root.tryColour = "";
                        }
                    }
                }
            }
        }
    }
    // Custom: one row of the colours people pick most.
    Column {
        id: customPick
        width: parent.width
        spacing: 8
        visible: Info.colour === "custom"
        opacity: reveal.at(7)
        Row {
            // spread across the whole width
            spacing: (customPick.width - root.theme.swatches.length * 26) / Math.max(1, root.theme.swatches.length - 1)
            Repeater {
                model: root.theme.swatches
                Rectangle {
                    id: swatch
                    required property string modelData
                    readonly property bool current: Info.colour === "custom" && Qt.colorEqual(Info.custom, modelData)
                    width: 26
                    height: 26
                    radius: 13
                    color: modelData
                    border.width: current ? 2 : 0
                    border.color: "#ffffff"
                    scale: dot.pressed ? 0.85 : dot.containsMouse ? 1.15 : 1
                    Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutBack; easing.overshoot: 2.5 } }
                    MouseArea {
                        id: dot
                        anchors.fill: parent
                        hoverEnabled: true
                        onEntered: { root.tryCustom = swatch.modelData; root.tryColour = "custom"; }
                        onExited: if (root.tryCustom === swatch.modelData) { root.tryCustom = ""; root.tryColour = ""; }
                        onClicked: Info.pick(swatch.modelData)
                    }
                }
            }
        }
    }

    Item {
        width: parent.width
        height: 28
        opacity: reveal.at(7)
        Heading { anchors.verticalCenter: parent.verticalCenter; text: "Size when no music is open" }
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
    // ---- what the closed notch shows: the notch as it will look, then each choice with its value now
    Heading { text: "Show when closed"; opacity: reveal.at(8) }
    Item {
        id: closedPreview
        // the real closed notch, shrunk only as far as it must to fit
        readonly property real k: Math.min(1, width / Math.max(1, face.implicitWidth), 34 / Math.max(1, face.implicitHeight))
        width: parent.width
        height: face.implicitHeight * k
        opacity: reveal.at(8)
        Item {
            x: (closedPreview.width - width * closedPreview.k) / 2
            width: face.implicitWidth
            height: face.implicitHeight
            transform: Scale { xScale: closedPreview.k; yScale: closedPreview.k }
            Outline { anchors.fill: parent; theme: root.theme; floating: true }
            Small { id: face; theme: root.theme; textWidth: 150 }
        }
    }
    Grid {
        columns: 3
        spacing: 6
        opacity: reveal.at(8)
        transform: Rise { part: reveal.at(8) }
        Repeater {
            model: [
                { id: "time", note: "Time" }, { id: "date", note: "Date" }, { id: "weather", note: "Weather" },
                { id: "temps", note: "CPU · GPU" }, { id: "batteries", note: "Batteries" }, { id: "progress", note: "Progress bar" }
            ]
            Rectangle {
                id: opt
                required property var modelData
                readonly property string key: modelData.id
                readonly property bool on: Info.show.includes(key)
                // No battery with a reading: no tile, rather than a placeholder.
                visible: key !== "batteries" || Info.batteries.length > 0
                // Its value right now, as the closed notch would show it.
                readonly property string icon: key === "time" ? "schedule" : key === "date" ? "calendar_today"
                    : key === "weather" ? Info.weatherIcon : key === "temps" ? "memory"
                    : key === "batteries" ? (Info.batteries[0]?.icon ?? "battery_full") : "linear_scale"
                readonly property string head: key === "time" ? Info.timeText : key === "date" ? Info.shortDate
                    : key === "weather" ? (Info.weather ? Info.degrees(Info.weather.temp) + " · " + Info.weatherWord : "No weather")
                    : key === "temps" ? Info.heat(1, false) + " · " + Info.heat(4, false)
                    : key === "batteries" ? Info.batteries.slice(0, 3).map(b => b.percent + "%").join(" · ")
                    : Info.length ? Info.clock(Info.progress * Info.length) + " / " + Info.clock(Info.length) : "With music"
                // Low batteries show even when this is off; say so.
                readonly property string note: key === "batteries" && !on ? "Batteries · low only" : modelData.note
                width: (root.width - 12) / 3
                height: 44
                radius: 10
                color: on ? Qt.alpha(root.theme.accent, area.containsMouse ? 0.28 : 0.18)
                          : area.containsMouse ? "#16ffffff" : "transparent"
                border.width: 1
                border.color: on ? Qt.alpha(root.theme.accent, 0.75) : "#30ffffff"
                Behavior on color { ColorAnimation { duration: 140 } }
                scale: area.pressed ? 0.95 : 1
                Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.OutBack; easing.overshoot: 2.5 } }
                Row {
                    x: 10
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 7
                    Icon { anchors.verticalCenter: parent.verticalCenter; size: 18; text: opt.icon; color: opt.on ? root.theme.accent : root.theme.soft }
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        Label { width: opt.width - 45; text: opt.head; font.pixelSize: 13; color: opt.on ? root.theme.text : root.theme.soft }
                        Label { width: opt.width - 45; text: opt.note; font.pixelSize: 10; color: root.theme.soft; opacity: 0.85 }
                    }
                }
                // The progress choice draws its bar, too.
                Rectangle {
                    visible: opt.key === "progress"
                    anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 7; bottomMargin: 4 }
                    height: 2
                    radius: 1
                    color: "#26ffffff"
                    Rectangle { height: 2; radius: 1; width: parent.width * (Info.hasSong ? Info.progress : 0.4); color: opt.on ? root.theme.accent : root.theme.soft }
                }
                MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; onClicked: Info.toggle(opt.key) }
            }
        }
    }
}
