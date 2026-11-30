#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="$ROOT/assets/bible/books"
BASE="https://raw.githubusercontent.com/midvash/bible-data/main/versions/en/web/books"

mkdir -p "$OUT"

declare -A books=(
  ["Genesis"]="Gen" ["Exodus"]="Exod" ["Leviticus"]="Lev" ["Numbers"]="Num"
  ["Deuteronomy"]="Deut" ["Joshua"]="Josh" ["Judges"]="Judg" ["Ruth"]="Ruth"
  ["1 Samuel"]="1Sam" ["2 Samuel"]="2Sam" ["1 Kings"]="1Kgs" ["2 Kings"]="2Kgs"
  ["1 Chronicles"]="1Chr" ["2 Chronicles"]="2Chr" ["Ezra"]="Ezra" ["Nehemiah"]="Neh"
  ["Esther"]="Esth" ["Job"]="Job" ["Psalms"]="Ps" ["Proverbs"]="Prov"
  ["Ecclesiastes"]="Eccl" ["Song of Solomon"]="Song" ["Isaiah"]="Isa"
  ["Jeremiah"]="Jer" ["Lamentations"]="Lam" ["Ezekiel"]="Ezek" ["Daniel"]="Dan"
  ["Hosea"]="Hos" ["Joel"]="Joel" ["Amos"]="Amos" ["Obadiah"]="Obad"
  ["Jonah"]="Jonah" ["Micah"]="Mic" ["Nahum"]="Nah" ["Habakkuk"]="Hab"
  ["Zephaniah"]="Zeph" ["Haggai"]="Hag" ["Zechariah"]="Zech" ["Malachi"]="Mal"
  ["Matthew"]="Matt" ["Mark"]="Mark" ["Luke"]="Luke" ["John"]="John" ["Acts"]="Acts"
  ["Romans"]="Rom" ["1 Corinthians"]="1Cor" ["2 Corinthians"]="2Cor"
  ["Galatians"]="Gal" ["Ephesians"]="Eph" ["Philippians"]="Phil"
  ["Colossians"]="Col" ["1 Thessalonians"]="1Thess" ["2 Thessalonians"]="2Thess"
  ["1 Timothy"]="1Tim" ["2 Timothy"]="2Tim" ["Titus"]="Titus" ["Philemon"]="Phlm"
  ["Hebrews"]="Heb" ["James"]="Jas" ["1 Peter"]="1Pet" ["2 Peter"]="2Pet"
  ["1 John"]="1John" ["2 John"]="2John" ["3 John"]="3John" ["Jude"]="Jude"
  ["Revelation"]="Rev"
)

for book in "${!books[@]}"; do
  osis="${books[$book]}"
  echo "Preparing $book..."
  curl --fail --silent --show-error --location \
    --retry 6 --retry-all-errors --retry-delay 3 --connect-timeout 20 \
    "$BASE/$osis.json" \
    --output "$OUT/$book.json"
  test -s "$OUT/$book.json" || {
    echo "Downloaded Bible data for $book is empty." >&2
    exit 1
  }
done

echo "Offline Bible data prepared: ${#books[@]} books."

python3 - "$OUT" <<'PY'
import json
import pathlib
import sys

folder = pathlib.Path(sys.argv[1])
files = sorted(folder.glob("*.json"))
if len(files) != 66:
    raise SystemExit(f"Expected 66 bundled WEB books, found {len(files)}")

total_chapters = 0
total_verses = 0
for path in files:
    try:
        data = json.loads(path.read_text(encoding="utf-8"))
    except Exception as error:
        raise SystemExit(f"Invalid JSON in {path.name}: {error}")
    chapters = data.get("chapters")
    if not data.get("englishName") or not isinstance(chapters, list) or not chapters:
        raise SystemExit(f"Missing book name or chapters in {path.name}")
    for chapter in chapters:
        verses = chapter.get("verses") if isinstance(chapter, dict) else None
        if not isinstance(verses, list) or not verses:
            raise SystemExit(f"Empty or invalid chapter in {path.name}")
        if any(not str(verse.get("text", "")).strip() for verse in verses):
            raise SystemExit(f"Blank verse text in {path.name}")
        total_chapters += 1
        total_verses += len(verses)

print(f"Validated all 66 offline WEB books: {total_chapters} chapters, {total_verses} verses.")
PY
