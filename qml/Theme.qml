// How the notch looks: a style (its shape) and, apart from it, a colour; for one notch also its
// size and what it shows. Everything else follows from those.
import QtQuick

QtObject {
    property string style: "graphite"
    // "system": the desktop's accent. "album": the cover's colour. "custom": `custom`.
    property string colour: "system"
    property color custom: "#b763cb"
    property string size: "small" // of the closed notch
    property var show: [] // what the closed notch shows, as in Choices
    readonly property real scale: ({ small: 1, medium: 1.35, large: 1.75 })[size] ?? 1
    readonly property var chips: Info.chipsFor(show)

    readonly property bool album: colour === "album"
    // The desktop's background and text are used too while they are dark; a light scheme
    // keeps graphite's, since the notch's hover shades are made for dark.
    readonly property var desk: colour === "system" ? Info.desk : null
    readonly property bool deskDark: !!desk && !!desk.back && !!desk.text && desk.back.hslLightness < 0.4
    // The two styles with no shape of their own: Transparent, and Glass ("bare", the older and fainter).
    readonly property bool clear: style === "transparent" || style === "bare"
    readonly property bool filled: style !== "outline" && !clear

    // The colour in two tones: `accent` for marks on a dark background, `deep` for the outline.
    readonly property color accent: album ? Info.shade(0.76, 0.8) : colour === "custom" ? custom
        : desk ? desk.accent : "#b763cb"
    readonly property color deep: album ? Info.shade(0.5, 0.8) : colour === "custom" ? Qt.darker(custom, 1.35)
        : desk ? desk.deep : "#8e3aa7"

    // Graphite's back: the colour, dark. The filled styles are this; the others borrow it where they
    // need a back (the open Transparent notch, tips and badges).
    readonly property color graphite: album ? Info.shade(0.24, 0.6) : deskDark ? desk.back : "#1f1f1f"
    // See-through: the veil's colour with nothing of it, so a change to or from a filled style fades
    // through that colour rather than through black.
    readonly property color back: clear ? Qt.alpha(veilTint, 0) : style === "outline" ? "#000000" : graphite
    readonly property color line: style === "outline" ? deep : "transparent"
    // With no shape of its own the notch is see-through, which is the point while it is closed. Open, or
    // in its settings, its words would sit on whatever is behind it, so it gets a veil. Transparent's is
    // graphite's back, see-through enough to show what is behind and dark enough to read on a white
    // window. Glass's is fainter on purpose, only taking the edge off a bright window: a dark tint with
    // a breath of the colour in it.
    readonly property bool veiled: clear
    readonly property color veilTint: style === "bare" ? Qt.tint("#101014", Qt.alpha(accent, 0.1)) : graphite
    readonly property color veil: Qt.alpha(veilTint, style === "bare" ? 0.34 : 0.7)
    // What small things are drawn on (badges, bubbles, tips): the notch's own back, else the veil's
    // colour, solid; `raised` is a step lighter, for tips.
    readonly property color paper: back.a > 0.5 ? back : style === "bare" ? "#141418" : graphite
    readonly property color raised: back.a > 0.5 || style !== "bare" ? Qt.lighter(paper, 1.6) : "#2a2a2a"
    readonly property color text: deskDark && filled ? desk.text : "#ffffff"
    readonly property color soft: album ? Info.shade(0.84, 0.35) : deskDark && filled && desk.soft ? desk.soft : "#b4b4b4"
    readonly property color warn: "#ffb454"

    readonly property int ear: clear || style === "outline" ? 0 : 10
    readonly property bool words: style !== "island"
    readonly property bool cover: true
    readonly property int bars: style === "island" ? 7 : 4
    // A tint of the colour fills the notch from the left as the song plays.
    readonly property bool fill: style === "progress"
    readonly property bool edge: show.includes("progress") // the thin line: a choice for every style

    readonly property var styles: [
        { id: "graphite", name: "Graphite" },
        { id: "outline", name: "Outline" },
        { id: "transparent", name: "Transparent", note: "70% when open" },
        { id: "bare", name: "Glass", note: "faint when open" }, // "bare" in settings and scripts, as it always was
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
