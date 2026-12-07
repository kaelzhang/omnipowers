"""Style gate: a skill sentence is a rule, a definition, or a template.

Flags narrative markers, softening phrases, and vague condition phrases. Text
inside fenced code blocks (tracking exact fence char and length >= 3), inline
code, double quotes, and the 1-line BCP 14 note blockquote is exempt.

    python3 style_gate.py [path ...]     # default: skills/en/ and AGENTS.md
Exit 1 and one line per hit when anything is flagged.
"""
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent

MARKERS = re.compile(
    r"(?:\b(?:"
    r"because|which is why|that is why|this is (?:how|why)|so that|in order to"
    r"|the reason|the point is|the whole point|is a smell|strong smell"
    r"|buys nothing|is paid for|in practice|tends to|for example"
    r"|for instance|in other words|note that|keep in mind|remember that"
    r"|where appropriate|try to|good practice"
    r")\b|\b(?:e\.g|i\.e)\.(?=\s|,|;|\)|$))",
    re.IGNORECASE,
)
EXEMPT = re.compile(
    r"(?<!`)(`+)(?!`)(?:(?!(?<!`)\1(?!`)).)+(?<!`)\1(?!`)|`{2}"
    r'|"(?:\\.|[^"\\])*"|“[^”]*”|「[^」]*」'
)
FENCE_RE = re.compile(r"^(`{3,}|~{3,})")


def match_fence_toggle(stripped_line: str, fence_char: str, fence_len: int):
    """Update CommonMark code-fence state; returns (toggled, new_char, new_len)."""
    m = FENCE_RE.match(stripped_line)
    if not m:
        return False, fence_char, fence_len
    run = m.group(1)
    rest = stripped_line[len(run):]
    ch, ln = run[0], len(run)
    if not fence_char:
        # CommonMark §4.5: an opening backtick fence info string cannot contain backticks.
        if ch == "`" and "`" in rest:
            return False, fence_char, fence_len
        return True, ch, ln
    # Closing fence: same char, length >= opening fence, no non-whitespace tail.
    if ch == fence_char and ln >= fence_len and not rest.strip():
        return True, "", 0
    return False, fence_char, fence_len


def targets(argv):
    if argv:
        return [pathlib.Path(a) for a in argv]
    return sorted((ROOT / "skills" / "en").rglob("*.md")) + [ROOT / "AGENTS.md"]


def scan(path):
    hits = []
    fence_char = ""
    fence_len = 0
    in_frontmatter = False
    for n, line in enumerate(path.read_text(encoding="utf-8").split("\n"), 1):
        s = line.strip()
        if n == 1 and s == "---":
            in_frontmatter = True
            continue
        if in_frontmatter:
            if s == "---":
                in_frontmatter = False
            continue
        toggled, fence_char, fence_len = match_fence_toggle(s, fence_char, fence_len)
        if toggled or fence_char:
            continue
        if s.startswith(">") and "BCP 14" in s:
            continue
        m = MARKERS.search(EXEMPT.sub("", line))
        if m:
            hits.append((n, m.group(0), s))
    return hits


def main(argv):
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
