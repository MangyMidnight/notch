// Pick a style and a colour from live previews. Hovering one tries it on the notch itself.
import QtQuick

Column {
    id: root
    property var theme
    property Choices choices // the notch's own, which the picker changes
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

    // Two pages, behind tabs that stay at the top while the picker scrolls (shell.qml says how far).
    property string tab: "look"
    // The batteries' keys as one string: it only changes when a device comes or goes.
    readonly property string batteryKeys: Info.batteries.map(b => b.key).join("\n")
    property bool editingOpen: false // the Show choices being made: the open notch's, else the closed one's
    property real scrollY: 0
    onShownChanged: if (!shown) { tab = "look"; naming = false; }
    // ---- presets: the name being typed for this look. Only while it is typed does the notch take the
    // keyboard (shell.qml); Enter saves, Esc cancels, and closing the notch cancels too.
    property bool naming: false
    property string savedAs: "" // said for a moment after saving
    readonly property string inUse: Info.presetOf(root.choices)
    readonly property bool updating: naming && !!Info.presetNamed(nameInput.text)
    function startNaming() {
        stopTrying();
        nameInput.text = inUse;
        naming = true;
        nameInput.selectAll();
        nameInput.forceActiveFocus();
    }
    function saveName() {
        const name = nameInput.text.trim();
        if (!Info.savePreset(name, root.choices)) return;
        naming = false;
        savedAs = name;
        unsay.restart();
    }
    Timer { id: unsay; interval: 1800; onTriggered: root.savedAs = "" }
    // Back to the open notch as its back arrow goes: the tools unfold first.
    function back() { tabs.goBack(); }
    Rectangle {
        id: head
        z: 10
        width: parent.width
        height: 30
        // the notch's own colour behind, once the page scrolls under it, so the page scrolls away under
        // it; with no shape, the veil's colour. Nothing at the top of the page: there it would only be a
        // band of its own, which shows while a style is tried and the notch's back is still turning.
        readonly property bool bare: root.theme.back.a <= 0.5 && root.theme.veiled
        readonly property real under: Math.min(1, root.scrollY / 24)
        color: bare ? Qt.alpha(root.theme.veilTint, 0.9 * under)
            : Qt.alpha(root.theme.back.a > 0.5 ? root.theme.back : "#000000", under)
        transform: Translate { y: Math.max(0, root.scrollY - head.y) }
        Tabs {
            id: tabs
            width: parent.width
            theme: root.theme
            choices: root.choices
            shown: root.shown
            current: root.tab
            onPicked: id => { root.stopTrying(); root.tab = id; }
            onBack: { root.stopTrying(); root.done(); }
        }
    }
    Loader {
        active: root.tab === "sources"
        visible: active
        width: parent.width
        sourceComponent: Sources { theme: root.theme; reveal: root.reveal }
    }
    Column {
        width: parent.width
        spacing: 10
        topPadding: -6 // the tiles' names sit above them now: the heading moves up to make room
        visible: root.tab === "look"
        // ---- presets: save this look under a name, to switch to from the open notch's bookmarks icon
        Item {
            width: parent.width
            height: root.naming ? nameBox.implicitHeight : 28
            opacity: reveal.at(0)
            Row {
                visible: !root.naming
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6
                Heading { anchors.verticalCenter: parent.verticalCenter; text: "Presets" }
                Label {
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.inUse
                    font.pixelSize: 11
                    color: root.theme.soft
                }
            }
            Chip {
                visible: !root.naming
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                theme: root.theme
                on: !!root.savedAs
                text: root.savedAs ? "Saved" : "Save as preset"
                onClicked: root.startNaming()
            }
            Column {
                id: nameBox
                visible: root.naming
                width: parent.width
                spacing: 5
                Row {
                    width: parent.width
                    spacing: 6
                    Rectangle {
                        width: parent.width - saveChip.width - 6
                        height: 28
                        radius: 14
                        color: "#22ffffff"
                        border.width: 1
                        border.color: root.theme.accent
                        TextInput {
                            id: nameInput
                            anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                            verticalAlignment: TextInput.AlignVCenter
                            font.family: Info.font
                            font.pixelSize: 12
                            color: root.theme.text
                            selectionColor: root.theme.accent
                            selectedTextColor: "#141414"
                            maximumLength: 24
                            clip: true
                            onAccepted: root.saveName()
                            Keys.onEscapePressed: root.naming = false
                        }
                        Label {
                            visible: !nameInput.text
                            anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
                            text: "Name, like Gaming"
                            color: Qt.alpha(root.theme.soft, 0.7)
                        }
                    }
                    Chip { id: saveChip; theme: root.theme; on: true; text: root.updating ? "Update" : "Save"; onClicked: root.saveName() }
                }
                Label {
                    text: root.updating ? "Replaces the preset " + Info.presetNamed(nameInput.text).name + " · Esc cancels"
                        : "Enter saves · Esc cancels"
                    font.pixelSize: 10
                    color: Qt.alpha(root.theme.soft, 0.85)
                }
            }
        }
        // ---- what the notch shows, closed or open: for closed, the notch as it will look, then each
        // choice with its value now
        Item {
            width: parent.width
            height: 28
            opacity: reveal.at(1)
            Heading { anchors.verticalCenter: parent.verticalCenter; text: "Modules" }
            Row {
                anchors.right: parent.right
                spacing: 6
                Chip { theme: root.theme; text: "Closed"; on: !root.editingOpen; onClicked: root.editingOpen = false }
                Chip { theme: root.theme; text: "Open"; on: root.editingOpen; onClicked: root.editingOpen = true }
            }
        }
        Item {
            id: closedPreview
            visible: !root.editingOpen
            // the real closed notch, shrunk only as far as it must to fit
            readonly property real k: Math.min(1, width / Math.max(1, face.implicitWidth), 34 / Math.max(1, face.implicitHeight))
            width: parent.width
            height: face.implicitHeight * k
            opacity: reveal.at(1)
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
            opacity: reveal.at(1)
            transform: Rise { part: reveal.at(1) }
            Repeater {
                // One tile each, batteries one per device (only those with a reading). Rebuilt only when
                // a device comes or goes, not when a level changes, so hovering doesn't flicker.
                // Open: the open notch's items, as it shows them.
                model: root.editingOpen ? Info.openKeys.split("\n")
                    : ["time", "date", "weather", "cpu", "gpu", "progress"].concat(root.batteryKeys ? root.batteryKeys.split("\n") : [])
                Rectangle {
                    id: opt
                    required property string modelData
                    readonly property string key: modelData
                    readonly property bool open: root.editingOpen
                    readonly property var fact: open ? Info.fact(key) : null
                    readonly property var battery: key.startsWith("battery:") ? Info.batteries.find(b => b.key === key) ?? null : null
                    readonly property bool on: open ? root.choices.showsOpen(key) : root.choices.shows(key)
                    readonly property bool warn: open ? fact.warn ?? false : !!battery && Info.low(battery)
                    // Its value right now, as the notch would show it.
                    readonly property string icon: open ? fact.icon : battery ? battery.icon : key === "time" ? "schedule" : key === "date" ? "calendar_today"
                        : key === "weather" ? Info.weatherIcon : key === "cpu" ? "memory" : key === "gpu" ? "developer_board" : "linear_scale"
                    readonly property string head: open ? fact.head : battery ? battery.percent + "%" + (battery.charging ? " · charging" : "")
                        : key === "time" ? Info.timeText : key === "date" ? Info.shortDate
                        : key === "weather" ? (Info.weather ? Info.degrees(Info.weather.temp) + " · " + Info.weatherWord : "No weather")
                        : key === "cpu" ? Info.heat(1, false) : key === "gpu" ? Info.heat(4, false)
                        : Info.length ? Info.clock(Info.progress * Info.length) + " / " + Info.clock(Info.length) : "With music"
                    readonly property string note: open ? fact.note : battery ? battery.name
                        : ({ time: "Time", date: "Date", weather: "Weather", cpu: "CPU · " + Info.unit(0, "%"),
                             gpu: "GPU · " + Info.unit(3, "%"), progress: "Progress bar" })[key] ?? ""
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
                        Icon { anchors.verticalCenter: parent.verticalCenter; size: 18; text: opt.icon; color: opt.warn ? root.theme.warn : opt.on ? root.theme.accent : root.theme.soft }
                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            Label { width: opt.width - 45; text: opt.head; font.pixelSize: 13; color: opt.on ? root.theme.text : root.theme.soft }
                            Label { width: opt.width - 45; text: opt.note; font.pixelSize: 10; color: root.theme.soft; opacity: 0.85 }
                        }
                    }
                    // The progress choice draws its bar, too.
                    Rectangle {
                        visible: !opt.open && opt.key === "progress"
                        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 7; bottomMargin: 4 }
                        height: 2
                        radius: 1
                        color: "#26ffffff"
                        Rectangle { height: 2; radius: 1; width: parent.width * (Info.hasSong ? Info.progress : 0.4); color: opt.on ? root.theme.accent : root.theme.soft }
                    }
                    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; onClicked: opt.open ? root.choices.toggleOpen(opt.key) : root.choices.toggle(opt.key) }
                }
            }
        }
        Label {
            visible: !root.editingOpen && Info.batteries.length > 0
            opacity: reveal.at(1)
            text: "A battery running low shows either way."
            font.pixelSize: 11
            color: root.theme.soft
        }
        Label { text: "Style"; font.pixelSize: 15; color: root.theme.text; opacity: reveal.at(2) }
        Grid {
            columns: 2
            spacing: 8
            Repeater {
                model: root.theme.styles
                Column {
                    id: tile
                    required property var modelData
                    required property int index
                    opacity: reveal.at(3 + index)
                    transform: Rise { part: reveal.at(3 + tile.index) }
                    readonly property bool current: root.choices.style === modelData.id
                    spacing: 4
                    // The name on top, the preview under it.
                    Row {
                        spacing: 4
                        Label { id: styleName; text: tile.modelData.name; color: tile.current ? root.theme.text : root.theme.soft }
                        Icon { visible: tile.current; text: "check"; size: 15; color: root.theme.accent }
                        // The see-through styles look alike closed, as the previews show them; the note
                        // says how they differ open (and trying one shows it on the notch itself).
                        Label {
                            visible: !!tile.modelData.note
                            text: tile.modelData.note ?? ""
                            font.pixelSize: 10
                            color: Qt.alpha(root.theme.soft, 0.75)
                            anchors.baseline: styleName.baseline
                        }
                    }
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
                        Theme { id: look; style: tile.modelData.id; colour: root.theme.colour; custom: root.theme.custom; show: root.theme.show }
                        Outline { theme: look; width: face.implicitWidth; height: 36; y: box.border.width; anchors.horizontalCenter: parent.horizontalCenter }
                        Small { id: face; theme: look; sample: true; textWidth: 84; y: box.border.width; anchors.horizontalCenter: parent.horizontalCenter }
                        MouseArea {
                            id: area
                            anchors.fill: parent
                            hoverEnabled: true
                            onEntered: root.tryStyle = tile.modelData.id
                            onExited: if (root.tryStyle === tile.modelData.id) root.tryStyle = ""
                            onClicked: root.choices.style = tile.modelData.id
                        }
                    }
                }
            }
        }

        // ---- colour
        Item {
            width: parent.width
            height: 28
            opacity: reveal.at(8)
            transform: Rise { part: reveal.at(8) }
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
                        on: root.choices.colour === modelData.id
                        onClicked: root.choices.colour = modelData.id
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
            visible: root.choices.colour === "custom"
            opacity: reveal.at(8)
            Row {
                // spread across the whole width
                spacing: (customPick.width - root.theme.swatches.length * 26) / Math.max(1, root.theme.swatches.length - 1)
                Repeater {
                    model: root.theme.swatches
                    Rectangle {
                        id: swatch
                        required property string modelData
                        readonly property bool current: root.choices.colour === "custom" && Qt.colorEqual(root.choices.custom, modelData)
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
                            onClicked: root.choices.pick(swatch.modelData)
                        }
                    }
                }
            }
        }

        Item {
            width: parent.width
            height: 28
            opacity: reveal.at(8)
            Heading { anchors.verticalCenter: parent.verticalCenter; text: "Size when closed" }
            Row {
                anchors.right: parent.right
                spacing: 6
                Repeater {
                    model: ["small", "medium", "large"]
                    Chip {
                        required property string modelData
                        theme: root.theme
                        text: modelData[0].toUpperCase() + modelData.slice(1)
                        on: root.choices.size === modelData
                        onClicked: root.choices.size = modelData
                    }
                }
            }
        }
    }
}
