// How the notch looks: a style (its shape) and, apart from it, a colour.
// `style` and `colour` pick them; everything else follows from those.
import QtQuick

QtObject {
    property string style: "graphite"
    // "system": the desktop's accent. "album": the cover's colour. "custom": `custom`.
    property string colour: "system"
    property color custom: "#b763cb"

    readonly property bool album: colour === "album"
    // The desktop's background and text are used too while they are dark; a light scheme
    // keeps graphite's, since the notch's hover shades are made for dark.
    readonly property var desk: colour === "system" ? Info.desk : null
    readonly property bool deskDark: !!desk && !!desk.back && !!desk.text && desk.back.hslLightness < 0.4
    readonly property bool filled: style !== "outline" && style !== "bare"

    // The colour in two tones: `accent` for marks on a dark background, `deep` for the outline.
    readonly property color accent: album ? Info.shade(0.76, 0.8) : colour === "custom" ? custom
        : desk ? desk.accent : "#b763cb"
    readonly property color deep: album ? Info.shade(0.5, 0.8) : colour === "custom" ? Qt.darker(custom, 1.35)
        : desk ? desk.deep : "#8e3aa7"

    readonly property color back: style === "bare" ? "transparent" : style === "outline" ? "#000000"
        : album ? Info.shade(0.24, 0.6) : deskDark ? desk.back : "#1f1f1f"
    readonly property color line: style === "outline" ? deep : "transparent"
    readonly property color text: deskDark && filled ? desk.text : "#ffffff"
    readonly property color soft: album ? Info.shade(0.84, 0.35) : deskDark && filled && desk.soft ? desk.soft : "#b4b4b4"
    readonly property color warn: "#ffb454"

    readonly property int ear: style === "bare" || style === "outline" ? 0 : 10
    readonly property bool words: style !== "island"
    readonly property bool cover: true
    readonly property int bars: style === "island" ? 7 : style === "bare" ? 0 : 4
    // A tint of the colour fills the notch from the left as the song plays.
    readonly property bool fill: style === "progress"
    readonly property bool edge: Info.show.includes("progress") // the thin line: a choice for every style

    readonly property var styles: [
        { id: "graphite", name: "Graphite" },
        { id: "outline", name: "Outline" },
        { id: "bare", name: "No shape" },
        { id: "progress", name: "Progress fill" },
        { id: "island", name: "Tiny island" }
    ]
    readonly property var colours: [
        { id: "system", name: "System" },
        { id: "album", name: "Album art" },
        { id: "custom", name: "Custom" }
    ]
    // The custom colours: the ones people pick most, each light enough to read on the dark notch.
    readonly property var swatches: ["#ff6b6b", "#ff9f5a", "#f2c94c", "#5fd38d", "#3cc8c8", "#4fb3ff",
        "#7c8cff", "#b763cb", "#ff7ac6", "#e8e8e8"]
}
