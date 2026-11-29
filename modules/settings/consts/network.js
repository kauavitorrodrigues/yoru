.pragma library

// Kinds of the single nmcli action NetworkPage runs at a time (`runAct`), also the
// values of a Wi-Fi row's overflow menu.
var Action = {
    CONNECT: "connect",
    CONNECT_PSK: "connectPsk",
    JOIN: "join",
    FORGET: "forget",
    RADIO: "radio",
    DISCONNECT: "disconnect"
};

// Signal strength (percent) at which the Wi-Fi glyph gains a bar.
var Signal = {
    STRONG: 75,
    GOOD: 50,
    FAIR: 25
};
