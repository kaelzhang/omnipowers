"""Check locale structure, normative force, pointers, BCP 14 notes, skill maps, and READMEs."""
import argparse
from collections import Counter
from pathlib import Path
import os
import re
import sys

ROOT = Path(__file__).resolve().parent.parent
KEYWORDS = (
    "MUST NOT", "SHOULD NOT", "SHALL NOT", "MUST", "SHOULD", "SHALL",
    "MAY", "REQUIRED", "RECOMMENDED", "OPTIONAL",
)
KEYWORD = re.compile(r"\b(?:" + "|".join(KEYWORDS) + r")\b")
POINTER = re.compile(r"@[\w.-]+\.(?:md|sh|py)\b")


def counts(text):
    text = "\n".join(line for line in text.splitlines()
                     if not (line.lstrip().startswith(">") and "BCP 14" in line))
    return Counter(KEYWORD.findall(text))


def check_bcp14_note(text) -> list[str]:
    notes = [line.strip() for line in text.splitlines()
             if line.lstrip().startswith(">") and "BCP 14" in line]
    if not notes:
        return ["missing BCP 14 note blockquote"]
    joined = " ".join(notes)
    problems = []
    if "…" in joined or "..." in joined:
        problems.append("abbreviated BCP 14 note (ellipsis prohibited)")
    missing = [kw for kw in KEYWORDS if not re.search(r"\b" + re.escape(kw) + r"\b", joined)]
    if missing:
        problems.append(f"BCP 14 note missing keyword(s): {', '.join(missing)}")
    return problems


def name(text):
    if not text.startswith("---\n"):
        return None
    end = text.find("\n---\n", 4)
    if end == -1:
        return None
    match = re.search(r"^name:\s*(.*?)\s*$", text[4:end], re.M)
    return match.group(1).strip("\"'") if match else None


def files(directory):
    if not directory.is_dir():
        return set()
    return {p.relative_to(directory).as_posix() for p in directory.rglob("*")
            if p.is_file() or p.is_symlink()}


def check_pointers_exist(md_path: Path, text: str) -> list[str]:
    missing = []
    for ptr in sorted(set(POINTER.findall(text))):
        ref_file = md_path.parent / ptr[1:]
        if not ref_file.is_file():
            missing.append(ptr)
    return missing


def check_skill_map(root: Path, locale_name: str, skill_set: set[str]) -> list[str]:
    map_path = root / "skills" / locale_name / "using-omnipowers" / "skill-map.md"
    if not map_path.is_file():
        if "using-omnipowers" in skill_set:
            return [f"missing {map_path.relative_to(root)}"]
        return []
    text = map_path.read_text(encoding="utf-8")
    expected = sorted(skill_set - {"using-omnipowers"})
    missing = [
        sk for sk in expected
        if not re.search(rf"(?<![\w-]){re.escape(sk)}(?![\w-])", text)
    ]
    return [f"missing skill in skill-map.md: {sk}" for sk in missing]


def check_readme_links(root: Path, locale_name: str, skill_set: set[str]) -> list[str]:
    readme_name = "README.md" if locale_name == "en" else f"README.{locale_name}.md"
    readme_path = root / readme_name
    if not readme_path.is_file():
        return [f"missing {readme_name}"]
    text = readme_path.read_text(encoding="utf-8")
    missing = []
    for sk in sorted(skill_set):
        link = f"skills/{locale_name}/{sk}/SKILL.md"
        if link not in text:
            missing.append(f"{readme_name} missing link to {link}")
    return missing


def run_parity(root: Path) -> int:
    skills = root / "skills"
    english = skills / "en"
    if not english.is_dir():
        print(f"missing {english}")
        return 1
    locales = sorted(p for p in skills.iterdir() if p.is_dir() and p.name != "en")
    failures = 0

    def fail_msg(path: Path, msg: str):
        nonlocal failures
        try:
            rel = path.relative_to(root)
        except ValueError:
            rel = path
        print(f"{rel}: {msg}")
        failures += 1

    def compare(path, what, en, locale, other):
        if en != other:
            fail_msg(path, f"{what} en={en!r} {locale}={other!r}")

    en_skills = {p.name for p in english.iterdir() if p.is_dir() and (p / "SKILL.md").is_file()}

    # Validate English .md files (BCP 14 note + @ pointer targets + skill-map + README.md)
    for skill in sorted(en_skills):
        source = english / skill
        for filename in sorted(files(source)):
            en_path = source / filename
            if en_path.suffix != ".md":
                continue
            en_text = en_path.read_text(encoding="utf-8")
            for prob in check_bcp14_note(en_text):
                fail_msg(en_path, prob)
            for missing_ptr in check_pointers_exist(en_path, en_text):
                fail_msg(en_path, f"dangling pointer {missing_ptr} (file not in {source.relative_to(root)})")

    for prob in check_skill_map(root, "en", en_skills):
        fail_msg(english / "using-omnipowers" / "skill-map.md", prob)
    for prob in check_readme_links(root, "en", en_skills):
        fail_msg(root / "README.md", prob)

    if not locales:
        if not failures:
            print("  ✓ en checks passed (no non-en locale)")
        return 1 if failures else 0

    for locale in locales:
        local_skills = {p.name for p in locale.iterdir() if p.is_dir() and (p / "SKILL.md").is_file()}
        all_en_dirs = {p.name for p in english.iterdir() if p.is_dir()}
        all_loc_dirs = {p.name for p in locale.iterdir() if p.is_dir()}
        compare(locale, "skill dirs", sorted(all_en_dirs), locale.name, sorted(all_loc_dirs))

        for prob in check_skill_map(root, locale.name, local_skills):
            fail_msg(locale / "using-omnipowers" / "skill-map.md", prob)
        for prob in check_readme_links(root, locale.name, local_skills):
            fail_msg(root / f"README.{locale.name}.md", prob)

        for skill in sorted(all_en_dirs | all_loc_dirs):
            source, translated = english / skill, locale / skill
            en_files, local_files = files(source), files(translated)
            compare(translated, "file list", sorted(en_files), locale.name, sorted(local_files))
            for filename in sorted(local_files):
                path = translated / filename
                if path.suffix == ".md":
                    continue
                target = os.readlink(path) if path.is_symlink() else None
                valid = (target is not None and not os.path.isabs(target)
                         and path.is_file() and (source / filename).is_file()
                         and path.resolve() == (source / filename).resolve())
                compare(path, "relative symlink to en file", True, locale.name, valid)
            for filename in sorted(en_files & local_files):
                path = translated / filename
                if path.suffix != ".md":
                    continue
                try:
                    en_text = (source / filename).read_text(encoding="utf-8")
                    text = path.read_text(encoding="utf-8")
                except (OSError, UnicodeError) as exc:
                    compare(path, "readable Markdown", "readable", locale.name, str(exc))
                    continue
                for prob in check_bcp14_note(text):
                    fail_msg(path, prob)
                for missing_ptr in check_pointers_exist(path, text):
                    fail_msg(path, f"dangling pointer {missing_ptr} (file not in {translated.relative_to(root)})")
                compare(path, "frontmatter name", name(en_text), locale.name, name(text))
                en_counts, local_counts = counts(en_text), counts(text)
                for keyword in KEYWORDS:
                    compare(path, keyword, en_counts[keyword], locale.name, local_counts[keyword])
                compare(path, "@ pointers", sorted(set(POINTER.findall(en_text))),
                        locale.name, sorted(set(POINTER.findall(text))))
                compare(path, "``` fences", len(re.findall(r"^\s*```", en_text, re.M)),
                        locale.name, len(re.findall(r"^\s*```", text, re.M)))
    if not failures:
        print(f"  ✓ parity passed for {', '.join(p.name for p in locales)}")
    return 1 if failures else 0


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("--root", default=str(ROOT), help="repository root directory")
    args = ap.parse_args(argv)
    return run_parity(Path(args.root).resolve())


if __name__ == "__main__":
    sys.exit(main())
