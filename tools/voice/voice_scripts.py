#!/usr/bin/env python3
"""Check the voice scripts, and build the workbook that is given to voice actors.

    python3 tools/voice/voice_scripts.py                    check only
    python3 tools/voice/voice_scripts.py --xlsx OUT.xlsx     check, then build
    python3 tools/voice/voice_scripts.py --recordings        also list lines with no audio

Building the workbook needs openpyxl (pip install openpyxl). See docs/voice/README.md.
"""
import argparse
import csv
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
VOICE = ROOT / "docs" / "voice"
AUDIO = ROOT / "assets" / "voice"
COLUMNS = ["id", "japanese", "reading", "english", "delivery"]
LINE_ID = re.compile(r"(civilian|form_\d+)_([a-z0-9_]+_\d{2})")


def read_csv(path):
    with path.open(encoding="utf-8", newline="") as file:
        reader = csv.DictReader(file)
        return reader.fieldnames, list(reader)


def situation_for(slot, slots, names):
    """Return (kind of form, situation), or None if the slot is unknown."""
    if slot in slots:
        return slots[slot]["form"], slots[slot]["situation"]
    match = re.fullmatch(r"about_(.+)_\d{2}", slot)
    if match and match[1] in names:
        return "civilian", f"She talks about {names[match[1]]}"
    return None


def character_name(character):
    """Read the name from the heading of the character's sheet."""
    sheet = ROOT / "docs" / "characters" / f"{character.upper().replace('_', '-')}.md"
    match = re.match(r"# [^:]+: ([^\[\n]+)", sheet.read_text(encoding="utf-8")) if sheet.exists() else None
    return match[1].strip() if match else character


def load():
    errors, scripts = [], {}
    slots = {row["slot"]: row for row in read_csv(VOICE / "slots.csv")[1]}
    paths = sorted((VOICE / "scripts").glob("*.csv"))
    for path in paths:
        character = path.stem
        school = character.split("_", 1)[0]
        names = {p.stem.split("_", 1)[1]: character_name(p.stem) for p in paths
                 if p.stem.startswith(school + "_") and p.stem != character}
        fields, rows = read_csv(path)
        if fields != COLUMNS:
            errors.append(f"{path.name}: columns must be {', '.join(COLUMNS)}")
            continue
        found = {}
        for row in rows:
            line = row["id"]
            match = LINE_ID.fullmatch(line.removeprefix(character + "_"))
            if not line.startswith(character + "_") or not match:
                errors.append(f"{path.name}: bad line ID {line}")
                continue
            form, slot = match.groups()
            known = situation_for(slot, slots, names)
            if known is None or (known[0] == "civilian") != (form == "civilian"):
                errors.append(f"{line}: the slot is not in slots.csv for this kind of form")
                continue
            if slot in found.setdefault(form, set()):
                errors.append(f"{line}: duplicate ID")
            found[form].add(slot)
            row["situation"] = known[1]
            for column in ("japanese", "english", "delivery"):
                if not (row[column] or "").strip():
                    errors.append(f"{line}: {column} is empty")
            for pair in filter(None, (row["reading"] or "").split("、")):
                word = pair.split("＝")[0]
                if "＝" not in pair:
                    errors.append(f"{line}: reading '{pair}' must be written word＝reading")
                elif word not in row["japanese"]:
                    errors.append(f"{line}: reading is given for '{word}', which is not in the line")
        for form in found | {"civilian": found.get("civilian", set())}:
            kind = "civilian" if form == "civilian" else "magical"
            wanted = {s for s, row in slots.items() if row["form"] == kind}
            if kind == "civilian":
                wanted |= {f"about_{role}_01" for role in names}
            for slot in sorted(wanted - found[form] if form in found else wanted):
                errors.append(f"{character}_{form}_{slot}: line is missing")
        scripts[character] = rows
    return scripts, errors


def audio_path(character, line):
    return AUDIO / character / f"{line}.wav"


def build_workbook(scripts, output):
    from openpyxl import Workbook
    from openpyxl.styles import Alignment, Font, PatternFill

    book = Workbook()
    book.remove(book.active)
    headings = ["No.", "Situation", "Japanese", "Reading", "English meaning", "Delivery", "File name", "Recorded"]
    widths = [6, 32, 52, 30, 48, 38, 42, 11]
    for character, rows in scripts.items():
        sheet = book.create_sheet(character)
        sheet.append([character_name(character)])
        sheet["A1"].font = Font(bold=True, size=14)
        sheet.append(headings)
        for number, row in enumerate(rows, 1):
            sheet.append([number, row["situation"], row["japanese"], row["reading"],
                          row["english"], row["delivery"], row["id"] + ".wav", None])
        for column, width in enumerate(widths):
            sheet.column_dimensions[chr(65 + column)].width = width
        for cell in sheet[2]:
            cell.font = Font(bold=True, color="FFFFFF")
            cell.fill = PatternFill("solid", fgColor="35507A")
        for cells in sheet.iter_rows(min_row=3):
            for cell in cells:
                cell.alignment = Alignment(wrap_text=True, vertical="top")
            cells[2].font = Font(size=13)
        sheet.freeze_panes = "D3"
        sheet.page_setup.orientation = "landscape"
        sheet.page_setup.fitToWidth, sheet.page_setup.fitToHeight = 1, 0
        sheet.sheet_properties.pageSetUpPr.fitToPage = True
        sheet.print_title_rows = "2:2"
    book.save(output)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--xlsx", type=Path, help="build the workbook at this path")
    parser.add_argument("--only", default="", help="limit the workbook and recordings to IDs starting with this, such as s1")
    parser.add_argument("--recordings", action="store_true", help="list lines that have no audio file")
    options = parser.parse_args()
    scripts, errors = load()
    for error in errors:
        print("ERROR", error)
    if errors:
        return 1
    print(f"{sum(map(len, scripts.values()))} lines for {len(scripts)} characters, no errors")
    scripts = {name: rows for name, rows in scripts.items() if name.startswith(options.only)}
    if not scripts:
        print("ERROR no scripts start with", options.only)
        return 1
    if options.recordings:
        for character, rows in scripts.items():
            missing = [row["id"] for row in rows if not audio_path(character, row["id"]).exists()]
            print(f"{character}: {len(rows) - len(missing)} of {len(rows)} recorded", *missing, sep="\n  ")
    if options.xlsx:
        build_workbook(scripts, options.xlsx)
        print("Wrote", options.xlsx)
    return 0


if __name__ == "__main__":
    sys.exit(main())
