"""Vendor the muhurta activity-rule spec JSON into the Flutter assets.

Copies the spec files vendored in the astrology repo
(``astrology/panchanga/muhurta/activity_rules/data``, written there by its
``scripts/sync_muhurta_activity_rules_spec.py`` from the research
architecture) byte for byte into ``assets/muhurta_activity_rules/``, together
with the same ``MANIFEST.json``. Every file's sha256 is checked against that
manifest before and after copying, so the Dart engine loads exactly the data
the Python engine loads.

Usage:
    python3 tool/muhurta_activity_rules/sync_spec.py [path/to/astrology/repo]
"""

import hashlib
import json
import shutil
import sys
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
DEFAULT_ASTROLOGY = Path("/workspace/astro_muhurta")
OUT = REPO / "assets" / "muhurta_activity_rules"


def sha(p: Path) -> str:
    return hashlib.sha256(p.read_bytes()).hexdigest()


def main() -> None:
    astro = Path(sys.argv[1]) if len(sys.argv) > 1 else DEFAULT_ASTROLOGY
    src = astro / "astrology" / "panchanga" / "muhurta" / "activity_rules" / "data"
    manifest = json.loads((src / "MANIFEST.json").read_text(encoding="utf-8"))
    OUT.mkdir(parents=True, exist_ok=True)
    names = [n for n in manifest["files_sha256"] if not n.startswith("tests/")]
    for name in names:
        if sha(src / name) != manifest["files_sha256"][name]:
            raise SystemExit(f"{src / name}: sha256 differs from MANIFEST.json")
        shutil.copyfile(src / name, OUT / name)
        assert sha(OUT / name) == manifest["files_sha256"][name]
    shutil.copyfile(src / "MANIFEST.json", OUT / "MANIFEST.json")
    print(manifest["spec_version"], len(names), "files ->", OUT)


if __name__ == "__main__":
    main()
