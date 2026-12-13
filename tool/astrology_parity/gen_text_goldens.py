"""Golden fixtures for Python str.upper(), str.lower(), str.strip() and the JME house-system
key lookup (astronomy/jme_compat.py _house_system), over every code point."""
import gzip
import json
import os
import random
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
ASTRO = Path(os.environ.get("ASTROLOGY_DIR", ROOT.parent / "astrology")).resolve()
sys.path.insert(0, str(ASTRO))
from astronomy import jme_compat  # noqa: E402

rng = random.Random(20261023)
cps = [c for c in range(0x110000) if not 0xD800 <= c <= 0xDFFF]
# Every code point, in chunks, so context-free mapping is checked exhaustively.
chunks = ["".join(chr(c) for c in cps[i:i + 4096]) for i in range(0, len(cps), 4096)]
upper = [[s, s.upper()] for s in chunks]
# str.lower(): every code point alone (context-free) and in chunks, plus
# capital sigma between cased, case-ignorable and other characters.
lower = [[s, s.lower()] for s in chunks]
lower.append(["\x00".join(chr(c) for c in cps), "\x00".join(chr(c) for c in cps).lower()])
pool = ["\u03a3", "\u03a3", "A", "a", "1", " ", "'", ".", "\u0345", "\u00ad", "\u0300", "\u02b0", "\u2160",
        "\u24b6", "\U0001d400", "\u0130", "\u1f88", "\u3000", "\u0387", "\ufe13"]
for _ in range(4000):
    t = "".join(rng.choice(pool) if rng.random() < 0.85 else chr(rng.choice(cps)) for _ in range(rng.randint(1, 7)))
    lower.append([t, t.lower()])
ws = [" ", "\t", "\n", "\r", "\x0b", "\x0c", "\x1c", "\x1d", "\x1e", "\x1f", "\x85", "\xa0", "\u1680", "\u2000",
      "\u2028", "\u2029", "\u202f", "\u205f", "\u3000", "\u200b", "\ufeff", "\u180e"]
strip = []
for i in range(3000):
    core = "".join(chr(rng.choice(cps[:0x3000])) for _ in range(rng.randint(0, 4)))
    s = "".join(rng.choice(ws) for _ in range(rng.randint(0, 3))) + core + "".join(rng.choice(ws) for _ in range(rng.randint(0, 3)))
    strip.append([s, s.strip(), s.strip().upper()])
house = []
for s in ["P", "p", "O", "o", "K", "W", "w", "E", "B", "x", "Placidus", "ß", "ﬁ", "ǆ", "ı", "\U0001D400", "", "\u0131x"] + \
        ["".join(chr(rng.choice(cps[:0x2000])) for _ in range(rng.randint(1, 3))) for _ in range(500)]:
    try:
        house.append([s, jme_compat._house_system(s)])
    except Exception as e:  # noqa: BLE001
        house.append([s, {"error": type(e).__name__, "message": str(e)}])
commit = subprocess.run(["git", "-C", str(ASTRO), "rev-parse", "HEAD"], capture_output=True, text=True).stdout.strip()
out = ROOT / "test/fixtures/astrology/text_goldens.json.gz"
with gzip.open(out, "wt", encoding="utf-8", compresslevel=9) as f:
    json.dump({"astrology_commit": commit, "python": sys.version.split()[0],
               "upper": upper, "lower": lower, "strip": strip, "house": house}, f, ensure_ascii=False)
print(out, len(upper), len(lower), len(strip), len(house))
