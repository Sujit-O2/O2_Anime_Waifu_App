#!/usr/bin/env python3
"""Translate fallback (hi == en) strings in app_hi.arb to Hindi.

Loads lib/l10n/app_en.arb and lib/l10n/app_hi.arb, finds keys where the
Hindi value still equals the English value, translates each English value to
natural Hindi (Devanagari) via the Google Translate endpoint, and writes
tool/i18n_hi_translations.json mapping key -> Hindi text.

Rules enforced:
  * {p0}, {p1}, ... placeholders are protected with opaque tokens during
    translation and restored afterwards (same names, same count).
  * Emoji are preserved as-is (verified after translation).
  * Brand names (Zero Two, Anime Waifu, O2-WAIFU) are kept as-is.
  * Pure-symbol strings (no letters at all: emoji-only, '??', numbers,
    placeholder/symbol-only) are kept unchanged.

After writing, the script re-verifies: every fallback key is present in the
output, and every output value differs from English unless the English
value is pure-symbol (or contains only brands/placeholders/units, i.e. no
translatable words).
"""
import json
import re
import sys
import time
import urllib.parse
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
EN_PATH = ROOT / "lib" / "l10n" / "app_en.arb"
HI_PATH = ROOT / "lib" / "l10n" / "app_hi.arb"
OUT_PATH = ROOT / "tool" / "i18n_hi_translations.json"

BRANDS = ["Zero Two", "Anime Waifu", "O2-WAIFU"]
PH_RE = re.compile(r"\{p\d+\}")
DELIM = "@@@SPLIT@@@"
MAX_BATCH_CHARS = 3000
MAX_BATCH_ITEMS = 15
# Small manual overrides for strings Google Translate leaves unchanged or
# mangles (units expanded to natural Hindi).
OVERRIDES = {
    "{p0}px": "{p0} पिक्सेल",
}
# Key-based overrides for unit/abbreviation-only strings whose translation
# would otherwise come back identical to English.
KEY_OVERRIDES = {
    "pPPH": "{p0} • {p1} • {p2} घंटे",
    "pMs": "{p0} मि.से.",
    "lP": "लेवल {p0}",
    "pX": "{p0} गुना",
    "f": "डिग्री फ़ारेनहाइट",
}


def load_arb(path):
    with open(path, encoding="utf-8") as fh:
        return json.load(fh)


def is_pure_symbol(s: str) -> bool:
    """True when the string has no Latin letters at all."""
    return not any(("a" <= c <= "z") or ("A" <= c <= "Z") for c in s)


def has_translatable_words(s: str) -> bool:
    """True when, after removing placeholders and brand names, letters remain."""
    t = PH_RE.sub("", s)
    for b in BRANDS:
        t = t.replace(b, "")
    return any(("a" <= c <= "z") or ("A" <= c <= "Z") for c in t)


def protect(s: str):
    """Replace placeholders and brand names with opaque tokens."""
    tokens = {}

    def stash(value, template):
        token = f"ZZTOK{len(tokens)}ZZ"
        tokens[token] = template.format(value)
        return token

    def ph_sub(m):
        return stash(m.group(0), "{0}")

    s2 = PH_RE.sub(ph_sub, s)
    for b in BRANDS:
        if b in s2:
            s2 = s2.replace(b, stash(b, "{0}"))
    return s2, tokens


def unprotect(s: str, tokens: dict) -> str:
    for token, value in tokens.items():
        s = s.replace(token, value)
    return s


def translate_batch(texts):
    """Translate a list of strings in one request; returns list of Hindi texts."""
    joined = f"\n{DELIM}\n".join(texts)
    params = [("client", "gtx"), ("sl", "en"), ("tl", "hi"), ("dt", "t"), ("q", joined)]
    url = "https://translate.googleapis.com/translate_a/single?" + urllib.parse.urlencode(params)
    req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0"})
    last_err = None
    for attempt in range(4):
        try:
            with urllib.request.urlopen(req, timeout=30) as resp:
                data = resp.read().decode("utf-8")
            payload = json.loads(data)
            out = "".join(seg[0] for seg in payload[0] if seg[0])
            parts = out.split(DELIM)
            if len(parts) != len(texts):
                raise ValueError(f"split mismatch: got {len(parts)} parts for {len(texts)} texts")
            return [p.strip("\n").strip() for p in parts]
        except Exception as exc:  # noqa: BLE001 - retry on any transient failure
            last_err = exc
            time.sleep(1 + attempt * 2)
    raise RuntimeError(f"translation request failed: {last_err}")


def placeholders_ok(en: str, hi: str) -> bool:
    # Same placeholder names, same count (order may differ: Hindi word order
    # legitimately reorders e.g. "{p0} of {p1}" -> "{p1} में से {p0}").
    return sorted(PH_RE.findall(en)) == sorted(PH_RE.findall(hi))


def emojis_ok(en: str, hi: str) -> bool:
    emoji = [c for c in en if ord(c) > 0x2500]
    return all(c in hi for c in emoji)


def translate_all(fb_items):
    """fb_items: list of (key, english). Returns dict key -> Hindi."""
    results = {}
    todo = []
    for key, en in fb_items:
        if is_pure_symbol(en) or not has_translatable_words(en):
            results[key] = en  # kept unchanged per rules
        elif en in OVERRIDES:
            results[key] = OVERRIDES[en]
        else:
            todo.append((key, en))

    # Build batches of protected texts.
    batches = []
    cur_keys, cur_texts, cur_tokens = [], [], []
    cur_len = 0
    for key, en in todo:
        protected, tokens = protect(en)
        if cur_keys and (len(cur_keys) >= MAX_BATCH_ITEMS or cur_len + len(protected) > MAX_BATCH_CHARS):
            batches.append((cur_keys, cur_texts, cur_tokens))
            cur_keys, cur_texts, cur_tokens, cur_len = [], [], [], 0
        cur_keys.append(key)
        cur_texts.append(protected)
        cur_tokens.append(tokens)
        cur_len += len(protected) + len(DELIM) + 2
    if cur_keys:
        batches.append((cur_keys, cur_texts, cur_tokens))

    total = 0
    for bidx, (keys, texts, tokens_list) in enumerate(batches):
        hindi = translate_batch(texts)
        for key, en, hi, tokens in zip(keys, [e for k, e in todo if k in set(keys)], hindi, tokens_list):
            pass  # replaced below (explicit loop keeps en aligned)
        for i, (key, hi, tokens) in enumerate(zip(keys, hindi, tokens_list)):
            en = dict(todo)[key]
            hi = unprotect(hi, tokens)
            if not placeholders_ok(en, hi) or not emojis_ok(en, hi):
                # Retry this one individually.
                single = translate_batch([texts[i]])
                hi = unprotect(single[0], tokens)
            if not placeholders_ok(en, hi):
                raise RuntimeError(f"placeholder mismatch for {key!r}: {en!r} -> {hi!r}")
            results[key] = hi
        total += len(keys)
        print(f"batch {bidx + 1}/{len(batches)}: {total}/{len(todo)} translated", flush=True)
        time.sleep(0.2)
    return results


def main():
    en = load_arb(EN_PATH)
    hi = load_arb(HI_PATH)
    fb_items = [(k, en[k]) for k in en
                if not k.startswith("@") and isinstance(en[k], str) and en.get(k) == hi.get(k)]
    print(f"fallback keys (hi == en): {len(fb_items)}")

    if OUT_PATH.exists():
        try:
            cached = json.loads(OUT_PATH.read_text(encoding="utf-8"))
            done = {k: v for k, v in cached.items() if k in dict(fb_items)}
            print(f"resuming: {len(done)} already in output file")
            remaining = [(k, v) for k, v in fb_items if k not in done]
            fresh = translate_all(remaining)
            results = {**done, **fresh}
        except Exception as exc:  # noqa: BLE001
            print(f"cached output unusable ({exc}); translating all", file=sys.stderr)
            results = translate_all(fb_items)
    else:
        results = translate_all(fb_items)

    # Apply key-based overrides unconditionally (also fixes a cached run).
    for k, v in KEY_OVERRIDES.items():
        if k in results:
            results[k] = v

    # Order output like the English file.
    ordered = {k: results[k] for k, _ in fb_items}
    OUT_PATH.write_text(json.dumps(ordered, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"wrote {OUT_PATH} with {len(ordered)} entries")

    # ---- Verification pass (re-reads the file from disk) ----
    written = json.loads(OUT_PATH.read_text(encoding="utf-8"))
    missing = [k for k, _ in fb_items if k not in written]
    same = [k for k, v in fb_items if k in written and written[k] == v
            and not is_pure_symbol(v) and has_translatable_words(v)]
    bad_ph = [k for k, v in fb_items if k in written and not placeholders_ok(v, written[k])]
    bad_emoji = [k for k, v in fb_items if k in written and not emojis_ok(v, written[k])]
    kept_symbol = [k for k, v in fb_items if is_pure_symbol(v) or not has_translatable_words(v)]
    changed = [k for k, v in fb_items if k in written and written[k] != v]
    print(f"verify: total={len(written)} missing={len(missing)} identical_non_symbol={len(same)} "
          f"placeholder_mismatches={len(bad_ph)} emoji_mismatches={len(bad_emoji)}")
    print(f"verify: kept-unchanged (pure-symbol/brand-only)={len(kept_symbol)} changed={len(changed)}")
    if missing:
        print(f"  missing: {missing[:20]}")
    if same:
        print(f"  identical non-symbol keys: {same[:20]}")
    if bad_ph:
        print(f"  placeholder issues: {bad_ph[:20]}")
    if bad_emoji:
        print(f"  emoji issues: {bad_emoji[:20]}")
    assert not missing and not bad_ph and not bad_emoji, "verification failed"
    assert not same, f"{len(same)} non-symbol keys identical to English"
    print("verification PASSED")


if __name__ == "__main__":
    main()
