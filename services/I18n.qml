pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

// UI strings. Dictionaries live in i18n/<code>.json (nested JSON, dotted keys).
// English is always loaded and is the fallback; a missing key returns the key itself.
Singleton {
    id: root

    readonly property string defaultLanguage: "en"

    // Available languages, parsed from i18n/index.json: [{ code, name }]
    property var languages: []

    // Current language code; falls back to "en" when empty/unknown/settings not ready.
    readonly property string language: {
        const wanted = Settings.general?.language ?? "";
        if (!wanted || wanted === defaultLanguage)
            return defaultLanguage;
        for (let i = 0; i < languages.length; i++) {
            if (languages[i].code === wanted)
                return wanted;
        }
        return defaultLanguage;
    }

    // Dictionaries are flattened ("a.b.c" -> string) and always REASSIGNED, never mutated.
    property var _en: ({})
    property var _current: ({})

    readonly property string localeName: language.replace("-", "_") === "en" ? "en_US" : language.replace("-", "_")

    function _flatten(obj, prefix, out) {
        for (const k in obj) {
            const v = obj[k];
            const key = prefix ? prefix + "." + k : k;
            if (v !== null && typeof v === "object")
                _flatten(v, key, out);
            else
                out[key] = String(v);
        }
        return out;
    }

    function _parse(text, label) {
        try {
            return _flatten(JSON.parse(text), "", {});
        } catch (e) {
            console.warn("I18n: failed to parse " + label + ": " + e);
            return null;
        }
    }

    function _fill(str, args) {
        if (!args)
            return str;
        return str.replace(/\{(\w+)\}/g, (m, name) => args[name] !== undefined ? String(args[name]) : m);
    }

    function tr(key, args) {
        const cur = _current;
        const en = _en;
        const s = cur[key] ?? en[key] ?? key;
        return _fill(s, args);
    }

    function trn(key, count, args) {
        const a = Object.assign({}, args ?? {}, { "count": count });
        return tr(key + (count === 1 ? "_one" : "_other"), a);
    }

    // Raw strings for the settings search: one language's dictionary, no fallback.
    // `lang` is "en" or "current" (the selected language; same as "en" when English).
    // Reading these inside a binding re-evaluates it when the language changes.
    function dictionary(which) {
        return which === "en" ? _en : (language === defaultLanguage ? _en : _current);
    }

    function formatNumber(value, decimals) {
        return Number(value).toLocaleString(Qt.locale(localeName), "f", decimals ?? 0);
    }

    function _loadIndex() {
        const parsed = _parseRaw(indexFile.text(), "index.json");
        if (Array.isArray(parsed))
            languages = parsed;
    }

    function _parseRaw(text, label) {
        try {
            return JSON.parse(text);
        } catch (e) {
            console.warn("I18n: failed to parse " + label + ": " + e);
            return null;
        }
    }

    function _loadEn() {
        const d = _parse(enFile.text(), "en.json");
        if (d)
            _en = d;
    }

    function _loadCurrent() {
        if (language === defaultLanguage) {
            _current = ({});
            return;
        }
        const d = _parse(langFile.text(), language + ".json");
        if (d)
            _current = d;
    }

    onLanguageChanged: _current = ({})

    Component.onCompleted: {
        _loadIndex();
        _loadEn();
        _loadCurrent();
    }

    FileView {
        id: indexFile
        path: Quickshell.shellPath("i18n/index.json")
        blockLoading: true
        onLoaded: root._loadIndex()
    }

    FileView {
        id: enFile
        path: Quickshell.shellPath("i18n/en.json")
        blockLoading: true
        onLoaded: root._loadEn()
    }

    FileView {
        id: langFile
        path: root.language === root.defaultLanguage ? "" : Quickshell.shellPath("i18n/" + root.language + ".json")
        blockLoading: true
        onLoaded: root._loadCurrent()
    }
}
