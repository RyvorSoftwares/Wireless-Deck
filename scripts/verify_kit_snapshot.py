"""Verify that checked-in kit files match the recorded upstream Git blob IDs."""
import hashlib
import json
from pathlib import Path

root = Path(__file__).resolve().parents[1] / "vendor" / "Legacy-iOS-Kit"
manifest = json.loads((root / "UPSTREAM.json").read_text())
expected = set(manifest["files"])
actual = {p.relative_to(root).as_posix() for p in root.rglob("*")
          if p.is_file() and p.name != "UPSTREAM.json"}
if expected != actual:
    raise SystemExit(f"Kit file set mismatch: missing {expected-actual}, extra {actual-expected}")
for name, sha in manifest["files"].items():
    data = (root / name).read_bytes()
    digest = hashlib.sha1(f"blob {len(data)}".encode() + bytes([0]) + data).hexdigest()
    if digest != sha:
        raise SystemExit(f"Kit snapshot mismatch: {name}")
print(f"Verified {len(expected)} kit files at {manifest['commit']}")
