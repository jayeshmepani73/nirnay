#!/usr/bin/env python3
"""Regenerate lib/src/engine/festival_data.dart from panchang-core festivals dump."""

from __future__ import annotations

import json
from pathlib import Path

HERE = Path(__file__).resolve().parent
FLUTTER_ROOT = HERE.parent
PANCHANG_CORE = FLUTTER_ROOT.parent / "panchang-core"
DUMP = PANCHANG_CORE / "scripts" / "festivals_dump.json"
OUT = FLUTTER_ROOT / "lib" / "src" / "engine" / "festival_data.dart"


def main() -> None:
    if not DUMP.exists():
        raise SystemExit(
            f"Missing {DUMP}. Run: php {PANCHANG_CORE / 'scripts' / 'dump_festivals.php'}"
        )

    data = json.loads(DUMP.read_text(encoding="utf-8"))

    lines = [
        "// GENERATED CODE - DO NOT MODIFY BY HAND",
        "",
        "class FestivalData {",
        "  static const Map<dynamic, Map<String, dynamic>> tithiVratas = {",
    ]

    for key, value in data.get("tithi_vratas", {}).items():
        encoded = json.dumps(value, ensure_ascii=False)
        if str(key).isdigit():
            lines.append(f"    {key}: {encoded},")
        else:
            lines.append(f"    {json.dumps(key, ensure_ascii=False)}: {encoded},")

    lines.append("  };")
    lines.append("")
    lines.append("  static const Map<String, Map<String, dynamic>> festivals = {")

    for key, value in data.get("festivals", {}).items():
        encoded = json.dumps(value, ensure_ascii=False)
        lines.append(f"    {json.dumps(key, ensure_ascii=False)}: {encoded},")

    lines.append("  };")
    lines.append("}")
    lines.append("")

    OUT.write_text("\n".join(lines), encoding="utf-8")
    print(f"Generated {OUT.relative_to(FLUTTER_ROOT)}")


if __name__ == "__main__":
    main()
