.pragma library

// Page metadata. Titles come from the I18n key "nav.<id>"; group labels from
// "groups.<id>". Icons are JetBrains Mono Nerd Font glyphs.
//
// Search (see state/SettingsSearch.qml): `i18n` lists the i18n key prefixes whose
// strings belong to that page or subpage (longest prefix wins, so "island.shapePage"
// goes to island/shape and the rest of "island" to the Island page). `keywords` are
// extra static aliases; translatable aliases go in the dictionaries as
// "search.keywords.<pageId>" (pages) or "<rowKeyBase>.keywords" (one row).
var _groups = [
    { id: "account", pages: [
        { id: "profile", icon: "", tint: "#8e8e93", keywords: [], i18n: ["profile"], paths: ["profile"], source: "pages/ProfilePage.qml" }
    ] },
    { id: "shell", pages: [
        { id: "general", icon: "", tint: "#6e6a6a", keywords: [], i18n: ["general"], paths: ["general"], source: "pages/GeneralPage.qml" },
        { id: "appearance", icon: "", tint: "#3478f6", keywords: [], i18n: ["appearance"], paths: ["appearance.theme", "appearance.colors", "appearance.fonts"], source: "pages/AppearancePage.qml", subpages: [{ id: "appearance/customize", i18n: ["appearance.customize"], source: "pages/AppearanceCustomizePage.qml", paths: ["appearance.colors", "appearance.fonts"] }, { id: "appearance/themes", i18n: ["themes"], source: "pages/ThemesPage.qml", paths: ["appearance.theme"] }] },
        { id: "motion", icon: "", tint: "#e0457b", keywords: [], i18n: ["motion"], paths: ["appearance.motion", "appearance.animation", "appearance.animationCurves"], source: "pages/MotionPage.qml", subpages: [{ id: "motion/timing", i18n: ["motion.duration", "motion.curveSlot"], source: "pages/MotionTimingPage.qml", paths: ["appearance.animation", "appearance.animationCurves"] }] },
        { id: "shortcuts", icon: "󰌌", tint: "#8e8e93", keywords: [], i18n: ["shortcuts"], paths: [], source: "pages/ShortcutsPage.qml" },
    ] },
    { id: "layout", pages: [
        { id: "topbar", icon: "", tint: "#5856d6", keywords: [], i18n: ["topbar"], paths: ["layout.topbar", "appearance.sizing.topbar"], source: "pages/TopBarPage.qml", subpages: [{ id: "topbar/size", i18n: ["topbar.sizePage"], source: "pages/TopBarSizePage.qml", paths: ["appearance.sizing.topbar"] }] },
        { id: "island", icon: "", tint: "#2c2c2e", keywords: [], i18n: ["island"], paths: ["modules.island", "appearance.sizing.island", "layout.topbar.mode"], source: "pages/IslandPage.qml", subpages: [{ id: "island/shape", i18n: ["island.shapePage"], source: "pages/IslandShapePage.qml", paths: ["appearance.sizing.island"] }] },
        { id: "dock", icon: "", tint: "#0a84ff", keywords: [], i18n: ["dock"], paths: ["layout.dock", "appearance.sizing.dock"], source: "pages/DockPage.qml", subpages: [{ id: "dock/size", i18n: ["dock.sizePage"], source: "pages/DockSizePage.qml", paths: ["appearance.sizing.dock"] }] },
        { id: "workspaces", icon: "", tint: "#30b0c7", keywords: [], i18n: ["workspaces"], paths: ["modules.workspaces"], source: "pages/WorkspacesPage.qml" },
        { id: "displays", icon: "", tint: "#8e8e93", keywords: [], i18n: ["displays"], paths: ["performance.screens", "modules.island.monitor", "display.nightLight"], source: "pages/DisplaysPage.qml" }
    ] },
    { id: "modules", pages: [
        { id: "player", icon: "", tint: "#1db954", iconColor: "#000000", keywords: [], i18n: ["player"], paths: ["modules.player"], source: "pages/PlayerPage.qml" },
        { id: "wallpapers", icon: "", tint: "#ff9f0a", keywords: [], i18n: ["wallpapers"], paths: ["modules.wallpaper", "appearance.sizing.wallpaper"], source: "pages/WallpapersPage.qml", subpages: [{ id: "wallpapers/size", i18n: ["wallpapers.sizePage"], source: "pages/WallpapersSizePage.qml", paths: ["appearance.sizing.wallpaper"] }] },
        { id: "dictation", icon: "", tint: "#ff375f", keywords: [], i18n: ["dictation"], paths: ["modules.speech"], source: "pages/DictationPage.qml" }
    ] },
    { id: "system", pages: [
        { id: "sound", icon: "󰕾", tint: "#ff2d55", keywords: [], i18n: ["sound"], paths: [], source: "pages/SoundPage.qml" },
        { id: "network", icon: "󰖩", tint: "#0a84ff", keywords: [], i18n: ["network"], paths: [], source: "pages/NetworkPage.qml" },
        { id: "bluetooth", icon: "󰂯", tint: "#0a84ff", keywords: [], i18n: ["bluetooth"], paths: [], source: "pages/BluetoothPage.qml" },
        { id: "performance", icon: "", tint: "#34c759", keywords: [], i18n: ["performance"], paths: ["performance"], source: "pages/PerformancePage.qml" },
        { id: "advanced", icon: "", tint: "#48484a", keywords: [], i18n: ["advanced"], paths: [], source: "pages/AdvancedPage.qml" }
    ] }
];

for (var i = 0; i < _groups.length; i++)
    for (var j = 0; j < _groups[i].pages.length; j++)
        _groups[i].pages[j].group = _groups[i].id;

function groups() {
    return _groups;
}

function pages() {
    var out = [];
    for (var i = 0; i < _groups.length; i++)
        out = out.concat(_groups[i].pages);
    return out;
}

function page(id) {
    var all = pages();
    for (var i = 0; i < all.length; i++)
        if (all[i].id === id)
            return all[i];
    return null;
}

// Resolves a navigation id ("island" or "island/shape") to
// { page, sub, parent, source, paths }. `source` is relative to modules/settings
// and falls back to the placeholder page. To add a page, set `source` on its
// entry above (and `subpages` for nested ids).
function resolve(navId) {
    var id = String(navId || "");
    var p = page(pageOf(id));
    if (!p)
        return { page: null, sub: null, parent: null, source: "pages/PlaceholderPage.qml", paths: [] };
    var subs = p.subpages || [];
    for (var i = 0; i < subs.length; i++) {
        if (subs[i].id === id)
            return { page: p, sub: subs[i], parent: p.id, source: subs[i].source, paths: subs[i].paths };
    }
    return { page: p, sub: null, parent: null, source: p.source || "pages/PlaceholderPage.qml", paths: p.paths || [] };
}

// Separator between a page id and its subpage ("island/shape").
var SUBPAGE_SEPARATOR = "/";

// The top-level page id of a navigation id ("island/shape" -> "island").
function pageOf(navId) {
    var id = String(navId || "");
    var slash = id.indexOf(SUBPAGE_SEPARATOR);
    return slash === -1 ? id : id.substring(0, slash);
}

// True for a subpage navigation id ("island/shape").
function isSubpage(navId) {
    return String(navId || "").indexOf(SUBPAGE_SEPARATOR) >= 0;
}

// I18n keys of the labels: "groups.<id>", "nav.<pageId>", "subnav.<page>.<sub>".
function groupTitleKey(groupId) {
    return "groups." + groupId;
}

function pageTitleKey(pageId) {
    return "nav." + pageId;
}

function subpageTitleKey(navId) {
    return "subnav." + String(navId).replace(SUBPAGE_SEPARATOR, ".");
}
