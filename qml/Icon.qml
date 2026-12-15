import QtQuick

Text {
    property int size: 18
    font.family: symbols.name
    font.pixelSize: size
    font.variableAxes: ({ FILL: 1 })
    renderType: Text.NativeRendering // the default one leaves specks where shapes overlap
    color: "white"
    verticalAlignment: Text.AlignVCenter
    FontLoader { id: symbols; source: "icons.ttf" }
}
