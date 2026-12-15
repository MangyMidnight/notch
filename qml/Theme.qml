// The six looks. `name` picks one; everything else follows from it.
import QtQuick

QtObject {
    property string name: "graphite"
    readonly property bool album: name === "album" || name === "island"

    readonly property color back: album ? Info.shade(0.24, 0.6) : name === "outline" ? "#000000" : name === "bare" ? "transparent" : "#1f1f1f"
    readonly property color line: name === "outline" ? "#8e3aa7" : "transparent"
    readonly property color accent: album ? Info.shade(0.76, 0.8) : name === "bare" ? "#ffffff" : "#b763cb"
    readonly property color text: "#ffffff"
    readonly property color soft: album ? Info.shade(0.84, 0.35) : "#b4b4b4"
    readonly property color warn: "#ffb454"

    readonly property int ear: name === "bare" || name === "outline" ? 0 : 10
    readonly property bool cover: name !== "progress"
    readonly property bool words: name !== "island"
    readonly property int bars: name === "island" ? 7 : name === "bare" || name === "progress" ? 0 : 4
    readonly property bool edge: name === "progress" || Info.show.includes("progress") // a choice for every theme

    readonly property var all: [
        { id: "graphite", name: "Graphite" },
        { id: "outline", name: "Purple outline" },
        { id: "bare", name: "No shape" },
        { id: "album", name: "Album colour" },
        { id: "progress", name: "Progress edge" },
        { id: "island", name: "Tiny island" }
    ]
}
