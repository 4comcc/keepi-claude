"""يولّد lib/l10n_more.dart من tool/i18n/<lang>.txt (سطر مقابل كل سطر في en.txt).

الاستخدام: python3 tool/i18n/extract.py && python3 tool/i18n/gen.py
--check: يفشل إن كانت ترجمة ناقصة أو غير متطابقة مع en.txt الحالي.
"""
import pathlib, re, sys

HERE = pathlib.Path(__file__).resolve().parent
ROOT = HERE.parents[1]
LANGS = ["fr", "es", "pt", "id", "tr"]


def lines(p):
    return p.read_text(encoding="utf-8").rstrip("\n").split("\n")


def esc(t):
    return t.replace("\\", "\\\\").replace("'", "\\'").replace("$", "\\$")


def build():
    en = lines(HERE / "en.txt")
    errors, maps = [], {}
    for lang in LANGS:
        tl = lines(HERE / f"{lang}.txt")
        if len(tl) != len(en):
            errors.append(f"{lang}: {len(tl)} سطر بدل {len(en)}")
            continue
        m = {}
        for i, (e, t) in enumerate(zip(en, tl), 1):
            if not t.strip():
                errors.append(f"{lang}:{i} فارغ")
            if sorted(re.findall(r"\{\w+\}", e)) != sorted(re.findall(r"\{\w+\}", t)):
                errors.append(f"{lang}:{i} placeholder: {t}")
            if "Keepi" in e and "Keepi" not in t:
                errors.append(f"{lang}:{i} Keepi مفقود: {t}")
            m[e] = t
        maps[lang] = m
    return en, maps, errors


def render(maps):
    out = ["// مولَّد تلقائياً من tool/i18n بواسطة gen.py — لا تعدّله يدوياً.",
           "// ignore_for_file: lines_longer_than_80_chars", "",
           "/// ترجمات اللغات الإضافية، مفتاحها النص الإنجليزي.",
           "const Map<String, Map<String, String>> kMore = {"]
    for lang, m in maps.items():
        out.append(f"  '{lang}': {{")
        for e, t in m.items():
            out.append(f"    '{esc(e)}': '{esc(t)}',")
        out.append("  },")
    out.append("};")
    return "\n".join(out) + "\n"


if __name__ == "__main__":
    en, maps, errors = build()
    if errors:
        print("\n".join(errors))
        sys.exit(1)
    target = ROOT / "lib/l10n_more.dart"
    text = render(maps)
    if "--check" in sys.argv:
        if target.read_text(encoding="utf-8") != text:
            print("lib/l10n_more.dart قديم: شغّل extract.py ثم gen.py")
            sys.exit(1)
        print(f"i18n OK ({len(en)} نص × {len(LANGS)} لغات)")
    else:
        target.write_text(text, encoding="utf-8")
        print(f"wrote {target} ({len(en)} × {len(LANGS)})")
