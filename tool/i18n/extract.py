"""يستخرج كل النصوص الإنجليزية من الكود إلى tool/i18n/en.txt (سطر لكل نص).

النصوص: قيم _en في l10n.dart، والوسيط الثاني في tx(...)، ونصوص help.dart
الإنجليزية (_Line/_Sec والأسئلة الشائعة).
"""
import pathlib, re, sys

ROOT = pathlib.Path(__file__).resolve().parents[2]
S = r"'((?:[^'\\\n]|\\.)*)'"
W = r"\s*"


def unesc(t):
    return t.replace("\\'", "'").replace("\\\\", "\\").replace("\\n", "\n")


def strings():
    out = []
    l10n = (ROOT / "lib/l10n.dart").read_text()
    body = l10n[l10n.index("const _en = <String, String>{"):]
    body = body[: body.index("\n};")]
    for m in re.finditer(S + W + ":" + W + S + W + ",", body):
        out.append(unesc(m.group(2)))
    for p in sorted((ROOT / "lib").glob("*.dart")):
        src = p.read_text()
        for m in re.finditer(r"\btx\(" + W + S + W + "," + W + S + W + r"\)", src):
            out.append(unesc(m.group(2)))
    help_src = (ROOT / "lib/help.dart").read_text()
    for m in re.finditer(r"_Line\(" + W + S + W + "," + W + S, help_src):
        out.append(unesc(m.group(2)))
    for m in re.finditer(r"_Sec\(" + W + r"[\w.]+" + W + "," + W + S + W + "," + W + S, help_src):
        out.append(unesc(m.group(2)))
    faq = help_src[help_src.index("const _faq"):]
    faq = faq[: faq.index("\n];")]
    for blk in re.finditer(r"\[\s*" + S + W + "," + W + S + W + "," + W + S + W + "," + W + S + W + r",?\s*\]", faq):
        out += [unesc(blk.group(2)), unesc(blk.group(4))]
    seen, res = set(), []
    for t in out:
        if t not in seen and re.search(r"[A-Za-z]", t):
            seen.add(t)
            res.append(t)
    return res


if __name__ == "__main__":
    res = strings()
    for t in res:
        assert "\n" not in t, t
    (ROOT / "tool/i18n/en.txt").write_text("\n".join(res) + "\n")
    print(len(res), "strings", file=sys.stderr)
