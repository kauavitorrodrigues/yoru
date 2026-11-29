.pragma library

// Accent colors and text scales for the Appearance page. Themes themselves are
// files (see services/ThemeService.qml).

// Accent circles. "mono" is the default (value read from the defaults).
var accents = [
    { id: "blue", color: "#0a84ff" },
    { id: "purple", color: "#bf5af2" },
    { id: "pink", color: "#ff375f" },
    { id: "red", color: "#ff453a" },
    { id: "orange", color: "#ff9f0a" },
    { id: "yellow", color: "#ffd60a" },
    { id: "green", color: "#30d158" }
];

// Text size presets: multiplier applied to the default font sizes.
var textScales = { small: 0.9, normal: 1, large: 1.15 };
