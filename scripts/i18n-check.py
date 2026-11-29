#!/usr/bin/env python3
"""Checks i18n dictionaries and hardcoded UI text. Run from the repo root."""
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
I18N = ROOT / "i18n"
problems = []


def load(path):
    try:
        return json.loads(path.read_text(encoding="utf-8"))
    except Exception as e:
        problems.append(f"{path.relative_to(ROOT)}: invalid JSON ({e})")
        return None


def flatten(obj, prefix=""):
    out = {}
    for k, v in obj.items():
        key = f"{prefix}.{k}" if prefix else k
        if isinstance(v, dict):
            out.update(flatten(v, key))
        else:
            out[key] = v
    return out


index = load(I18N / "index.json") or []
en_raw = load(I18N / "en.json")
en = flatten(en_raw) if isinstance(en_raw, dict) else {}

for lang in index:
    code = lang.get("code")
    if not code or code == "en":
        continue
    path = I18N / f"{code}.json"
    if not path.exists():
        problems.append(f"i18n/{code}.json: listed in index.json but missing")
        continue
    raw = load(path)
    if not isinstance(raw, dict):
        continue
    flat = flatten(raw)
    for k in sorted(en.keys() - flat.keys()):
        problems.append(f"{code}: missing key {k}")
    for k in sorted(flat.keys() - en.keys()):
        problems.append(f"{code}: extra key {k}")

# Hardcoded text in settings UI
hard = re.compile(r'text:\s*"[^"]*[A-Za-z]{2,}')
settings_dir = ROOT / "modules" / "settings"
if settings_dir.is_dir():
    for f in sorted(settings_dir.rglob("*.qml")):
        for n, line in enumerate(f.read_text(encoding="utf-8").splitlines(), 1):
            if line.lstrip().startswith("//"):
                continue
            if hard.search(line):
                problems.append(f"{f.relative_to(ROOT)}:{n}: hardcoded text: {line.strip()}")

# Used keys exist in en.json
used = re.compile(r'I18n\.trn?\(\s*"([^"]+)"')
for d in ("modules", "controllers"):
    base = ROOT / d
    if not base.is_dir():
        continue
    for f in sorted(base.rglob("*.qml")):
        text = f.read_text(encoding="utf-8")
        for n, line in enumerate(text.splitlines(), 1):
            for m in used.finditer(line):
                key = m.group(1)
                is_plural = "I18n.trn(" in line[m.start():m.start() + 10]
                if key.endswith("."):
                    # Dynamic key like I18n.tr("nav." + id): the prefix must exist.
                    ok = any(k.startswith(key) for k in en)
                else:
                    ok = (key + "_one" in en and key + "_other" in en) if is_plural else key in en
                if not ok:
                    problems.append(f"{f.relative_to(ROOT)}:{n}: unknown key {key}")

for p in problems:
    print(p)
print(f"i18n-check: {len(en)} English keys, {len(index)} language(s), {len(problems)} problem(s)")
sys.exit(1 if problems else 0)
