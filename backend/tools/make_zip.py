"""Builds leaderboard-lambda.zip (the Lambda code for the console deploy).

  python tools/make_zip.py [out.zip]

The zip holds backend/src/*.py at its top level. CI attaches it to every
build as the "leaderboard-lambda" artifact.
"""

import sys
import zipfile
from pathlib import Path

src = Path(__file__).resolve().parents[1] / "src"
out = Path(sys.argv[1] if len(sys.argv) > 1 else "leaderboard-lambda.zip")
with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
    for f in sorted(src.glob("*.py")):
        z.write(f, f.name)
print(f"Wrote {out} ({out.stat().st_size} bytes)")
