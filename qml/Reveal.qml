// Brings the parts of a page in one after another: each fades in while sliding up.
// `at(i)` is how far part i is, 0 to 1.
import QtQuick

QtObject {
    id: root
    property bool shown: false
    property real time: shown ? 1 : 0
    Behavior on time { NumberAnimation { duration: root.shown ? 520 : 110 } }
    function at(i) {
        if (!shown) return time; // leaves all at once
        const x = Math.max(0, Math.min(1, (time - 0.1 - Math.min(i, 8) * 0.055) / 0.45));
        return 1 - Math.pow(1 - x, 3);
    }
}
