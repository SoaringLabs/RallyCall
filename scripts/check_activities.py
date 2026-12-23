"""Compare the preview catalog to Wago DB2 exports. No network access in game."""
import argparse
import csv
import io
from pathlib import Path
import re
import subprocess

ROOT = Path(__file__).resolve().parents[1]
TABLES = {
    "GroupFinderActivity": ("ACTIVITY", "FullName_lang"),
    "GroupFinderActivityGrp": ("GROUP", "Name_lang"),
    "DungeonEncounter": ("BOSS", "Name_lang"),
}


def check(build, directory):
    errors = []
    for locale in ("zhCN", "enUS"):
        source = (ROOT / "Locales" / (locale + ".lua")).read_text(encoding="utf8")
        for table, (prefix, field) in TABLES.items():
            if directory:
                data = (directory / f"{table}-{locale}.csv").read_bytes()
            else:
                url = f"https://wago.tools/db2/{table}/csv?build={build}&locale={locale}"
                data = subprocess.check_output(["curl", "-fsSL", "--max-time", "30", url])
            rows = csv.DictReader(io.StringIO(data.decode("utf-8-sig")))
            expected = {row["ID"]: row[field] for row in rows}
            actual = dict(re.findall(rf'^    {prefix}_(\d+) = "([^"]*)",', source, re.M))
            if not expected or not actual:
                raise ValueError(f"Empty {locale} {table}")
            # RallyCall only has fallback encounters for its supported raids.
            ids = set(actual) if prefix == "BOSS" else set(expected) | set(actual)
            for key in sorted(ids, key=int):
                if not expected.get(key) or expected[key] != actual.get(key):
                    errors.append(f"{locale} {prefix}_{key}: {actual.get(key)!r} -> {expected.get(key)!r}")
            print(locale, table, len(ids), "IDs checked")
    if errors:
        raise SystemExit("\n".join(errors))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", default="1.60.1.71542")
    parser.add_argument("--csv-dir", type=Path, help="Offline exports named Table-locale.csv")
    args = parser.parse_args()
    check(args.build, args.csv_dir)
