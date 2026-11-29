.pragma library

// Values of a known device's overflow menu.
var DeviceAction = {
    TRUST: "trust",
    UNTRUST: "untrust",
    FORGET: "forget"
};

// A pair or connect attempt that takes longer than this fails with an error.
var ATTEMPT_TIMEOUT_MS = 30000;
