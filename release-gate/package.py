"""Rebuild an NQT package only if it matches a previously verified SHA-256."""
import hashlib
import json
import os
from pathlib import Path
import re
from zipfile import ZipFile, ZipInfo, ZIP_DEFLATED

root = Path.cwd()
gate = json.loads((root / "release-gate/verified.json").read_text())
version = gate["version"]
digest = gate["sha256"]
if not re.fullmatch(r"\d+\.\d+\.\d+", version) or not re.fullmatch(r"[a-f0-9]{64}", digest):
    raise SystemExit("Invalid release manifest")
toc = (root / "NQT/NQT.toc").read_text(encoding="utf-8")
if not re.search(r"^## Version:\s*" + re.escape(version) + r"[ \t]*$", toc, re.M):
    raise SystemExit("TOC version does not match manifest")
files = sorted((root / "NQT").rglob("*"))
if any(p.is_symlink() for p in files):
    raise SystemExit("Symlinks are not supported in a release")
names = [p.relative_to(root).as_posix() for p in files if p.is_file()]
if len(names) != gate["files"]:
    raise SystemExit("Unexpected package file count")
out = Path(os.environ["RUNNER_TEMP"]) / f"NexusQuestTools-{version}-forever.zip"
with ZipFile(out, "w") as z:
    for name in names:
        z.writestr(ZipInfo(name), (root / name).read_bytes(), compress_type=ZIP_DEFLATED, compresslevel=3)
if hashlib.sha256(out.read_bytes()).hexdigest() != digest:
    out.unlink()
    raise SystemExit("Generated ZIP does not match the tested ZIP; refusing to publish")
with ZipFile(out) as z:
    if z.testzip() is not None:
        raise SystemExit("ZIP integrity check failed")
print(out)
