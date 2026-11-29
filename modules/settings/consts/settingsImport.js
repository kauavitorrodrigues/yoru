.pragma library
.import "layout.js" as LayoutConsts

// What an imported settings.json value may be (Advanced page, import).

// String settings with a fixed set of values.
var enums = {
    "layout.topbar.mode": [LayoutConsts.TopbarMode.BAR, LayoutConsts.TopbarMode.ISLAND],
    "layout.dock.preview": ["live", "static", "off"],
    "performance.profile": ["full", "balanced", "lite"],
    "performance.dockPreview": ["live", "static", "off"],
    "modules.player.variant": ["full", "compact", "minimal"]
};

// Bounds for the nullable performance overrides: [min, max].
var perfNumbers = {
    "performance.dockPreviewMaxWindows": [1, 50],
    "performance.wallpaper.thumbWorkers": [1, 16],
    "performance.topbar.memoryPollMs": [500, 600000],
    "performance.wallpaper.maxSourcePixels": [1000000, 1000000000]
};

var perfBooleans = ["performance.player.visualizer", "performance.wallpaper.animatedPreview"];

// Upper bound for any other number.
var MAX_NUMBER = 100000;

// Narrower ranges for a few numbers: [min, max].
var MOTION_SPEED_RANGE = [0.5, 2];
var CURVE_MAX = 40;
var MIN_POSITIVE_FRACTION = 0.01;
