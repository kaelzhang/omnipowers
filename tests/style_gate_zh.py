"""Chinese style gate: narrative markers, modal words, and mid-sentence wraps.

Fenced code (tracking fence char and length >= 3), inline code, quoted text,
and the 1-line BCP 14 note blockquote are exempt. Unquoted prose inside
frontmatter `description:` is also scanned for banned Chinese modal words.

    python3 style_gate_zh.py [path ...]  # default: skills/zh-CN/**/*.md
"""
import pathlib
import re
import sys

from style_gate import EXEMPT, ROOT, match_fence_toggle

MODALS = re.compile(
    r"必须|务必|应该|应当|不应|不得|禁止|严禁|不宜|可以|允许|不必|无须|无需"
)
MARKERS = re.compile(
    r"因为|所以|其实|通常|往往|比如|例如|换句话说|值得注意|需要注意|实际上|事实上|总之"
    r"|必须|务必|应该|应当|不应|不得|禁止|严禁|不宜|可以|允许|不必|无须|无需"
)
CJK = r"[\u3400-\u4dbf\u4e00-\u9fff\uf900-\ufaff\U00020000-\U000323af]"
WRAP_TAIL = r"(?:" + CJK + r"|[，、])"


def _unwrap_yaml_scalar(val: str) -> str:
    val = val.strip()
    if len(val) >= 2 and val[0] == '"' and val[-1] == '"':
        inner = val[1:-1]
        if re.search(r'(?<!\\)"', inner) is None:
            return inner.replace('\\"', '"').replace("\\\\", "\\")
    if len(val) >= 2 and val[0] == "'" and val[-1] == "'":
        inner = val[1:-1]
        if re.search(r"(?<!')'(?!')", inner) is None:
            return inner.replace("''", "'")
    return val


def targets(argv):
    if argv:
        return [pathlib.Path(a) for a in argv]
    return sorted((ROOT / "skills" / "zh-CN").rglob("*.md"))


def scan(path):
    hits = []
    fence_char = ""
    fence_len = 0
    in_frontmatter = False
    previous = ""
    for n, line in enumerate(path.read_text(encoding="utf-8").split("\n"), 1):
        s = line.strip()
        if n == 1 and s == "---":
            in_frontmatter = True
            continue
        if in_frontmatter:
            if s == "---":
                in_frontmatter = False
                continue
            if s.startswith("description:"):
                desc_raw = _unwrap_yaml_scalar(s.split(":", 1)[1])
                desc_prose = EXEMPT.sub("", desc_raw)
                for match in MODALS.finditer(desc_prose):
                    hits.append((n, match.group(0), s))
            continue
        if s.startswith(">") and "BCP 14" in s:
            previous = ""
            continue
        body = re.sub(r"^(?:>\s*)+", "", s) if s.startswith(">") else s
        toggled, fence_char, fence_len = match_fence_toggle(body, fence_char, fence_len)
        if toggled or fence_char:
            previous = ""
            continue
        prose = EXEMPT.sub("", body).strip()
        for match in MARKERS.finditer(prose):
            hits.append((n, match.group(0), s))
        # Flag a line ending in CJK or ，/、 followed immediately by a CJK line.
        if re.search(WRAP_TAIL + r"$", previous) and re.match(CJK, body) and re.match(CJK, prose):
            hits.append((n, "mid-sentence wrap", s))
        previous = prose if (not body.startswith("#") and re.search(WRAP_TAIL + r"$", prose)) else ""
    return hits


def main(argv):
    if not argv and not (ROOT / "skills" / "zh-CN").is_dir():
        print("no zh-CN locale")
        return 0
    total = 0
    for path in targets(argv):
        for n, word, text in scan(path):
            total += 1
            try:
                rel = path.resolve().relative_to(ROOT)
            except ValueError:
                rel = path
            print(f"{rel}:{n}: [{word}] {text[:140]}")
    return 1 if total else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
