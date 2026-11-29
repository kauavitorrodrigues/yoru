.pragma library
.import "../consts/network.js" as NetworkConsts

// Wi-Fi glyph with as many bars as the signal percent deserves.
function signalGlyph(signal) {
    if (signal >= NetworkConsts.Signal.STRONG)
        return "󰤨";
    if (signal >= NetworkConsts.Signal.GOOD)
        return "󰤥";
    if (signal >= NetworkConsts.Signal.FAIR)
        return "󰤢";
    return "󰤟";
}

// Actions that try to bring a Wi-Fi connection up (from a row or from the sheet).
function isConnectAction(kind) {
    const a = NetworkConsts.Action;
    return kind === a.CONNECT || kind === a.CONNECT_PSK || kind === a.JOIN;
}
