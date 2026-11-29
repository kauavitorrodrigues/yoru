pragma Singleton

import Quickshell
import QtQuick
import "../../../services"
import "../SettingsRegistry.js" as Registry

// Search index for the Settings window.
//
// HOW THE INDEX IS BUILT
//   Nothing is declared per row. The index is derived from the i18n dictionaries
//   (the same strings the pages show) and the page registry:
//     * every page and subpage becomes a "page" entry (title nav.<id> / subnav.<id>),
//       searchable by its group label too, so "layout" lists the five Layout pages;
//     * every dictionary key under a registry `i18n` prefix becomes a "row" entry when
//       it is a title: <prefix>.<name>.label, <prefix>.<name>.title, <prefix>.group.<x>
//       (section legends), or an item of a subpage namespace (<ns>Page.<x>). Its
//       description is <base>.description (or <key>Description for subpage items).
//       Keys under ".sheet." are skipped (they live in dialogs, not in the page);
//     * "<base>.keywords" (row) and "search.keywords.<pageId>" (page) are extra
//       space-separated aliases, in each language.
//   A key is assigned to a page by the LONGEST matching `i18n` prefix in
//   SettingsRegistry.js, so "island.shapePage.*" goes to island/shape and the rest of
//   "island.*" to the Island page. The same text on two pages ("Hide automatically" in
//   island.autoHide.label and dock.autoHide.title) yields two results.
//   Both the current language and English are searched; accents and case are ignored.
//
// HOW A RESULT FINDS ITS ROW
//   The result carries the row's title as the page shows it (current language). When
//   it is opened, SettingsState navigates and asks the page to reveal the target whose
//   `title` equals it; SettingsRow / HeroCard / SettingsGroup register themselves in
//   SettingsState (see scaffold/RevealMark.qml). A new title key needs no registration here
//   as long as it follows the naming above and the page uses it as a row/group title.
Singleton {
    id: root

    readonly property var index: build(I18n.dictionary("en"), I18n.dictionary("current"))
    readonly property int maxResults: 60

    function fold(s) {
        // Per character, so highlight offsets from the folded text apply to the original.
        let out = "";
        const str = String(s ?? "");
        for (let i = 0; i < str.length; i++) {
            const c = str[i].normalize("NFD").replace(/[̀-ͯ]/g, "").toLowerCase();
            out += c.length === 1 ? c : str[i].toLowerCase();
        }
        return out;
    }

    function esc(s) {
        return String(s).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
    }

    function build(en, cur) {
        const entries = [];
        const curOf = k => cur[k] ?? en[k] ?? "";
        const enOf = k => en[k] ?? "";
        const groups = Registry.groups();

        const sources = [];
        for (let gi = 0; gi < groups.length; gi++) {
            const g = groups[gi];
            const gLabel = curOf(Registry.groupTitleKey(g.id));
            const gLabelEn = enOf(Registry.groupTitleKey(g.id));
            for (let pi = 0; pi < g.pages.length; pi++) {
                const p = g.pages[pi];
                const pTitle = curOf(Registry.pageTitleKey(p.id));
                const pTitleEn = enOf(Registry.pageTitleKey(p.id));
                const pKeys = curOf("search.keywords." + p.id) + " " + enOf("search.keywords." + p.id) + " " + (p.keywords || []).join(" ");
                entries.push(makeEntry({
                    kind: "page",
                    nav: p.id,
                    title: pTitle,
                    titleEn: pTitleEn,
                    desc: "",
                    descEn: "",
                    keys: pKeys,
                    context: gLabel,
                    contextFold: gLabel + " " + gLabelEn,
                    order: entries.length
                }));
                for (const pre of (p.i18n || []))
                    sources.push({ prefix: pre, nav: p.id, page: pTitle, pageEn: pTitleEn, sub: false });
                const subs = p.subpages || [];
                for (let si = 0; si < subs.length; si++) {
                    const sub = subs[si];
                    const subKey = Registry.subpageTitleKey(sub.id);
                    if (curOf(subKey).length > 0)
                        entries.push(makeEntry({
                            kind: "page",
                            nav: sub.id,
                            title: curOf(subKey),
                            titleEn: enOf(subKey),
                            desc: "",
                            descEn: "",
                            keys: "",
                            context: pTitle,
                            contextFold: pTitle + " " + pTitleEn,
                            order: entries.length
                        }));
                    for (const pre of (sub.i18n || []))
                        sources.push({ prefix: pre, nav: sub.id, page: pTitle + "  ›  " + curOf(subKey), pageEn: pTitleEn + " " + enOf(subKey), sub: true });
                }
            }
        }
        sources.sort((a, b) => b.prefix.length - a.prefix.length);

        const keys = Object.keys(en);
        for (let i = 0; i < keys.length; i++) {
            const key = keys[i];
            let src = null;
            for (let s = 0; s < sources.length; s++) {
                if (key.startsWith(sources[s].prefix + ".")) {
                    src = sources[s];
                    break;
                }
            }
            if (!src)
                continue;
            const rest = key.substring(src.prefix.length + 1).split(".");
            if (rest.indexOf("sheet") !== -1)
                continue;
            const last = rest[rest.length - 1];
            let base = "";
            let descKey = "";
            if (last === "label" || last === "title") {
                base = key.substring(0, key.length - last.length - 1);
                descKey = base + ".description";
            } else if (rest.length === 2 && rest[0] === "group") {
                base = key;
            } else if (src.sub && rest.length === 1 && !last.endsWith("Description")) {
                base = key;
                descKey = key + "Description";
            } else {
                continue;
            }
            const kw = base + ".keywords";
            entries.push(makeEntry({
                kind: "row",
                nav: src.nav,
                title: curOf(key),
                titleEn: enOf(key),
                desc: descKey ? curOf(descKey) : "",
                descEn: descKey ? enOf(descKey) : "",
                keys: curOf(kw) + " " + enOf(kw),
                context: src.page,
                contextFold: src.page + " " + src.pageEn,
                order: entries.length
            }));
        }
        return entries;
    }

    function makeEntry(e) {
        e.fTitle = fold(e.title) + " " + fold(e.titleEn);
        e.fDesc = fold(e.desc) + " " + fold(e.descEn);
        e.fKeys = fold(e.keys);
        e.fContext = fold(e.contextFold);
        return e;
    }

    // Score of one token against an entry (0 = no match).
    function scoreToken(e, t) {
        const ti = e.fTitle.indexOf(t);
        if (ti !== -1) {
            const wordStart = ti === 0 || e.fTitle[ti - 1] === " ";
            return (wordStart ? 100 : 60) + (e.kind === "page" ? 10 : 0);
        }
        if (e.fKeys.indexOf(t) !== -1)
            return 45;
        if (e.fContext.indexOf(t) !== -1)
            return e.kind === "page" ? 70 : 30;
        if (e.fDesc.indexOf(t) !== -1)
            return 20;
        return 0;
    }

    function highlight(title, tokens) {
        const f = fold(title);
        const mark = new Array(title.length).fill(false);
        for (const t of tokens) {
            if (t.length === 0)
                continue;
            let from = 0;
            for (;;) {
                const at = f.indexOf(t, from);
                if (at === -1)
                    break;
                for (let k = at; k < at + t.length && k < mark.length; k++)
                    mark[k] = true;
                from = at + t.length;
            }
        }
        let out = "";
        let open = false;
        for (let i = 0; i < title.length; i++) {
            if (mark[i] && !open) {
                out += "<b><u>";
                open = true;
            } else if (!mark[i] && open) {
                out += "</u></b>";
                open = false;
            }
            out += esc(title[i]);
        }
        return open ? out + "</u></b>" : out;
    }

    // [{ nav, kind, title, titleHtml, subtitle }] best first. Empty query -> [].
    function query(text) {
        const q = fold(String(text ?? "").trim());
        if (q.length === 0)
            return [];
        const tokens = q.split(/\s+/);
        const hits = [];
        const all = index;
        for (let i = 0; i < all.length; i++) {
            const e = all[i];
            let total = 0;
            for (const t of tokens) {
                const s = scoreToken(e, t);
                if (s === 0) {
                    total = 0;
                    break;
                }
                total += s;
            }
            if (total > 0)
                hits.push({ e: e, score: total });
        }
        hits.sort((a, b) => b.score - a.score || a.e.order - b.e.order);
        return hits.slice(0, maxResults).map(h => ({
            nav: h.e.nav,
            kind: h.e.kind,
            title: h.e.title,
            titleHtml: highlight(h.e.title, tokens),
            subtitle: h.e.context
        }));
    }
}
