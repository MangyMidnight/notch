// One notch's own choices: where it is and how it looks. Info keeps one for each notch and
// saves them all to ~/.local/state/notchd/settings.json.
import QtQuick

QtObject {
    id: root
    property string style: "graphite" // the shape: graphite, outline, transparent, bare (Glass), progress, island
    property string colour: "system" // system, album or custom
    property string custom: "#b763cb" // the custom colour, "#rrggbb"
    property var show: ["weather"] // what the closed notch shows; see shows()
    // What the open notch leaves out of Info.openKeys. Hidden rather than shown is saved, so a new
    // battery, or an item added later, shows by itself.
    property var hide: []
    property string size: "small" // of the closed notch: small, medium or large
    property bool pinned: false // the lock: opens on a click only, not on hover
    property bool onTop: false // closed, too, it stays above every window, full-screen games too
    // Where it was dragged to. `edge` is its top, or its bottom when `up` (it then opens
    // upwards). `centre` -1 is the middle; the monitor is "x,y", empty for the main one.
    property string position: ""
    // The monitor by its name (DP-1, HDMI-A-1), which stays the same when monitors are moved
    // around; the "x,y" in `position` is only used while there is no name yet.
    property string output: ""
    // Not saved: a clone stays unseen until the copy flying to it has landed.
    property bool arriving: false

    readonly property var place: {
        const p = position.split(" ");
        const ok = p.length === 4 && isFinite(p[1]) && isFinite(p[2]);
        return ok ? { monitor: p[0], centre: Number(p[1]), edge: Number(p[2]), up: p[3] === "up" }
                  : { monitor: "", centre: -1, edge: 0, up: false };
    }
    // One value on purpose: as separate ones, some were lost when several changed at once.
    function setPlace(monitor, centre, edge, up) { position = [monitor, centre, edge, up ? "up" : "down"].join(" "); }
    readonly property real scale: ({ small: 1, medium: 1.35, large: 1.75 })[size] ?? 1

    // A style's name, a colour's (system, album, custom) or a colour itself ("#rrggbb").
    // The old one-word themes work too: "album" is graphite in the cover's colour.
    function pick(name) {
        name = String(name).trim().toLowerCase();
        if (name === "glass") name = "bare"; // its name in the picker
        if (/^#[0-9a-f]{6}$/.test(name)) { custom = name; colour = "custom"; }
        else if (name === "system" || name === "album" || name === "custom") colour = name;
        else if (Info.styles.includes(name)) style = name;
    }
    // What the closed notch shows: "time", "date", "weather", "cpu", "gpu", "progress", and each
    // battery by its key ("battery:" and its model). "batteries" is every battery, as it was before
    // they could be chosen one by one; choosing one turns it into the batteries it stood for.
    function shows(id) {
        return show.includes(id) || (id.startsWith("battery:") && show.includes("batteries"));
    }
    function toggle(id) {
        let list = show;
        if (id.startsWith("battery:") && list.includes("batteries"))
            list = [...list.filter(x => x !== "batteries"), ...Info.batteries.map(b => b.key)];
        show = list.includes(id) ? list.filter(x => x !== id) : [...list, id];
    }

    // A preset (Info.presets): its look and what it shows, all at once.
    function use(p) {
        if (!p) return false;
        style = p.style; colour = p.colour; custom = p.custom; size = p.size; show = [...p.show]; hide = [...p.hide];
        return true;
    }

    function showsOpen(id) { return !hide.includes(id); }
    function toggleOpen(id) { hide = hide.includes(id) ? hide.filter(x => x !== id) : [...hide, id]; }

    // As saved; a change to any of them saves them all, a moment later.
    readonly property var saved: ({ style: style, colour: colour, custom: custom, show: show, hide: hide, size: size,
        pinned: pinned, onTop: onTop, position: position, output: output })
    onSavedChanged: Info.saveSoon()
    // A copy for a clone: the same look, in a place still to be chosen.
    function copy() { return Object.assign({}, saved, { show: [...show], hide: [...hide] }); }
}
