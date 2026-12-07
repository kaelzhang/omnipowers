#!/usr/bin/env bash
# Frontmatter integrity — runs free, on every `make test`.
# Catches bare colons in unquoted descriptions, unclosed/unescaped quotes,
# garbage non-key:value lines, empty descriptions, and directory-name mismatches.
set -uo pipefail
unset CDPATH
DIR="$(cd "$(dirname "$0")/.." && pwd)"
echo "== frontmatter =="
fail=0; ran=0

validate_one() { # <md_path> <expected_name> <locale> [--no-pyyaml]
  python3 - "$1" "$2" "$3" "${4:-}" <<'PY'
import os, sys, re

path, dirname, locale, flag = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4]
if flag == "--no-pyyaml" or os.environ.get("OMNIPOWERS_NO_PYYAML") == "1":
    sys.modules["yaml"] = None  # force stdlib YAML-subset parser

src = open(path, encoding="utf-8").read().replace("\r\n", "\n")
if not src.startswith("---\n"):
    print("no frontmatter block"); sys.exit(1)
end = src.find("\n---\n", 4)
if end == -1:
    print("frontmatter block is not closed"); sys.exit(1)
fm = src[4:end]

def parse_stdlib(fm_text: str):
    d, keys = {}, set()
    for raw_line in fm_text.split("\n"):
        stripped = raw_line.strip()
        if not stripped or stripped.startswith("#"):
            continue
        m = re.match(r"^([A-Za-z_][\w-]*):(?:[ \t]+(.*))?$", raw_line)
        if not m:
            print(f"invalid frontmatter line: {raw_line!r}")
            sys.exit(1)
        k, v = m.group(1), (m.group(2) or "").strip()
        if k in keys:
            print(f"duplicate frontmatter key '{k}'")
            sys.exit(1)
        if not v:
            print(f"'{k}' is empty or wrapped onto the next line")
            sys.exit(1)
        if v[0] == '"':
            i = 1
            buf = []
            closed = False
            while i < len(v):
                ch = v[i]
                if ch == "\\":
                    if i + 1 >= len(v):
                        print(f"trailing escape in double-quoted '{k}'")
                        sys.exit(1)
                    buf.append(v[i + 1])
                    i += 2
                    continue
                if ch == '"':
                    tail = v[i + 1:].strip()
                    if tail and not tail.startswith("#"):
                        print(f"unescaped inner quote or trailing text in '{k}'")
                        sys.exit(1)
                    closed = True
                    break
                buf.append(ch)
                i += 1
            if not closed:
                print(f"unclosed double quote in '{k}'")
                sys.exit(1)
            val = "".join(buf)
        elif v[0] == "'":
            i = 1
            buf = []
            closed = False
            while i < len(v):
                if v[i] == "'":
                    if i + 1 < len(v) and v[i + 1] == "'":
                        buf.append("'")
                        i += 2
                        continue
                    tail = v[i + 1:].strip()
                    if tail and not tail.startswith("#"):
                        print(f"unescaped inner quote or trailing text in '{k}'")
                        sys.exit(1)
                    closed = True
                    break
                buf.append(v[i])
                i += 1
            if not closed:
                print(f"unclosed single quote in '{k}'")
                sys.exit(1)
            val = "".join(buf)
        else:
            if v[0] in "|>@`*&!%{}[],":
                print(f"unsupported or multiline YAML indicator '{v[0]}' in '{k}'")
                sys.exit(1)
            if re.search(r":(?:\s|$)", v):
                print(f"unquoted '{k}' contains a bare colon — YAML will not parse it")
                sys.exit(1)
            val = re.sub(r"\s+#.*$", "", v)
        keys.add(k)
        d[k] = val
    return d, keys

# Always run the hardened stdlib YAML-subset checks so behavior is strict with or without PyYAML.
d, keys = parse_stdlib(fm)

try:
    import yaml  # type: ignore
    if yaml is not None:
        yd = yaml.safe_load(fm)
        if not isinstance(yd, dict):
            print("frontmatter is not a mapping"); sys.exit(1)
        keys = set(yd)
        d = {k: ("" if val is None else str(val)) for k, val in yd.items()}
except ImportError:
    pass
except Exception as exc:
    print(f"YAML parse error: {exc}"); sys.exit(1)

for k in ("name", "description"):
    if k not in keys:
        print(f"missing '{k}'"); sys.exit(1)
if str(d["name"]).strip() != dirname:
    print(f"name '{d['name']}' does not match directory '{dirname}'"); sys.exit(1)
desc = str(d["description"]).strip()
if not desc:
    print("description is empty"); sys.exit(1)
if locale == "en" and re.search(r"[\u3400-\u9fff\uf900-\ufaff]", desc):
    print("English description contains CJK characters"); sys.exit(1)
PY
}

for md in "$DIR"/skills/*/*/SKILL.md; do
  [ -f "$md" ] || continue
  name="$(basename "$(dirname "$md")")"
  locale="$(basename "$(dirname "$(dirname "$md")")")"
  label="$locale/$name"
  ran=$((ran + 1))
  if ! out="$(validate_one "$md" "$name" "$locale" 2>&1)"; then
    echo "  ✗ $label — ${out:-validation crashed}"
    fail=1
  elif [ -n "$out" ]; then
    echo "  ✗ $label — $out"
    fail=1
  else
    echo "  ✓ $label"
  fi
done

echo "  → checked=$ran failed=$fail"
[ "$ran" -gt 0 ] && [ "$fail" = 0 ] || exit 1
