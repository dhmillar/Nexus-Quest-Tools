"""Fail-closed verified package rebuild, including the future three-addon layout.

Default operation preserves the existing verified-release entrypoint. Inventory
writes metadata only; it never constructs a ZIP or modifies the addon tree.
"""
import argparse
import hashlib
import json
import os
from pathlib import Path, PurePosixPath
import re
import stat
import tempfile
from zipfile import ZipFile, ZipInfo, ZIP_DEFLATED

LEGACY = ("NQT",)
SPLIT = ("NQT", "NQT_Database", "NQT_Terrain")
INTERFACE = "16001"
LICENSE_NAMES = ("ClassicDB.LICENSE.md", "RouteData.License.txt", "RouteData.Notice.md")
HEX = re.compile(r"[0-9a-f]{64}\Z")
VERSION = re.compile(r"\d+\.\d+\.\d+\Z")
WIN_RESERVED = re.compile(r"(?:CON|PRN|AUX|NUL|COM[1-9]|LPT[1-9])(?:\.|\Z)", re.I)

def require(condition, message):
    if not condition:
        raise ValueError(message)

def positive_int(v):
    return type(v) is int and v > 0

def valid_version(v):
    return isinstance(v, str) and VERSION.fullmatch(v) is not None

def valid_digest(v):
    return isinstance(v, str) and HEX.fullmatch(v) is not None

def json_bytes(obj):
    return (json.dumps(obj, sort_keys=True, separators=(",", ":"), ensure_ascii=True) + "\n").encode("utf-8")

def sha_bytes(b):
    return hashlib.sha256(b).hexdigest()

def hash_file(path):
    with path.open("rb") as handle:
        return hash_stream(handle)

def hash_stream(handle):
    digest = hashlib.sha256()
    size = 0
    for block in iter(lambda: handle.read(1024 * 1024), b""):
        digest.update(block)
        size += len(block)
    return digest.hexdigest(), size

def strict_json(raw):
    def pairs(items):
        obj = {}
        for k, v in items:
            require(k not in obj, f"Duplicate JSON key: {k}")
            obj[k] = v
        return obj
    return json.loads(raw, object_pairs_hook=pairs)

def safe_name(name, folders):
    require(isinstance(name, str) and name and "\\" not in name, "Invalid archive path")
    p = PurePosixPath(name)
    parts = name.split("/")
    require(not p.is_absolute() and len(parts) >= 2 and parts[0] in folders
            and all(x not in ("", ".", "..") for x in parts), f"Invalid archive path: {name}")
    for part in parts:
        require(not any(ord(c) < 32 or ord(c) == 127 or c in '<>:"|?*' for c in part)
                and part[-1] not in (" ", ".") and not WIN_RESERVED.match(part),
                f"Windows-unsafe archive path: {name}")

def unique_paths(names, folders):
    folded = {}
    for name in names:
        safe_name(name, folders)
        # Catch both file collisions and directory/file prefix collisions
        # on Windows and other case-insensitive installation volumes.
        parts = name.split("/")
        for i in range(1, len(parts) + 1):
            prefix = "/".join(parts[:i])
            key = prefix.casefold()
            old = folded.setdefault(key, (prefix, i == len(parts)))
            require(old == (prefix, i == len(parts)), f"Case or file/directory collision: {name}")
    require(len(set(names)) == len(names), "Duplicate archive path")

def checked_walk(root, folders):
    if folders == LEGACY:
        for entry in root.iterdir():
            if entry.name.casefold() in {n.casefold() for n in SPLIT[1:]}:
                require(not (entry.exists() or entry.is_symlink()),
                        "Split companion exists but release gate is single-addon")
    else:
        # A fourth NQT addon would not be installed by the agreed package.
        for entry in root.iterdir():
            if entry.name.casefold().startswith("nqt_") and (entry.is_dir() or entry.is_symlink()):
                require(entry.name in folders, f"Unexpected companion addon: {entry.name}")
    names = []
    for folder in folders:
        base = root / folder
        require(base.is_dir() and not base.is_symlink(), f"Missing or unsafe addon folder: {folder}")
        for path in base.rglob("*"):
            require(not path.is_symlink(), f"Symlinks unsupported: {path}")
            if path.is_file():
                require(stat.S_ISREG(path.stat().st_mode), f"Unsupported file: {path}")
                names.append(path.relative_to(root).as_posix())
            else:
                require(path.is_dir(), f"Unsupported filesystem member: {path}")
    names.sort()
    unique_paths(names, folders)
    return names

def toc_fields(raw):
    text = raw.decode("utf-8-sig")
    fields = {}
    paths = []
    for line in text.splitlines():
        if line.startswith("##"):
            if ":" in line:
                key, value = line[2:].split(":", 1)
                fields.setdefault(key.strip().lower(), []).append(value.strip())
        elif line.strip() and not line.lstrip().startswith("#"):
            # Our package uses ordinary Lua/XML TOC paths, not Blizzard's
            # internal [Bootstrap] annotations or cross-addon file paths.
            paths.append(line.strip().replace("\\", "/"))
    return fields, paths

def validate_tocs(read, names, folders, version):
    names_set = set(names)
    all_fields = {}
    for folder in folders:
        toc = f"{folder}/{folder}.toc"
        require(toc in names_set, f"Matching folder TOC missing: {toc}")
        fields, paths = toc_fields(read(toc))
        require(fields.get("version") == [version], f"TOC version mismatch: {toc}")
        require(fields.get("interface") == [INTERFACE], f"TOC interface mismatch: {toc}")
        require(len(paths) > 0, f"Empty TOC: {toc}")
        local_paths = []
        for rel in paths:
            full = f"{folder}/{rel}"
            safe_name(full, folders)
            require(full in names_set, f"TOC source missing or wrong case: {full}")
            local_paths.append(full)
        require(len(set(local_paths)) == len(local_paths), f"Duplicate TOC source: {toc}")
        all_fields[folder] = fields
        # Reject hidden alternate TOCs that could override the tested one.
        if folders == SPLIT:
            require([n for n in names if n.startswith(folder + "/") and n.lower().endswith(".toc")] == [toc],
                    f"Unexpected alternate TOC in {folder}")
    if folders != SPLIT:
        return
    def req(folder):
        values = []
        for key in ("requireddep", "requireddeps", "dependencies"):
            values.extend(all_fields[folder].get(key, []))
        return {v for val in values for v in re.split(r"[,\s]+", val) if v}
    core, db, terrain = folders
    require(db in req(core), "Core must have a required database dependency")
    require(core in req(terrain), "Terrain must have a required core dependency")
    # Required or optional startup references could cause a companion to
    # load eagerly, contrary to this package's intended separation.
    for folder in (core, db):
        optional = {v for val in all_fields[folder].get("optionaldeps", []) for v in re.split(r"[,\s]+", val) if v}
        require(terrain not in req(folder) | optional, "Startup addon references load-on-demand terrain")
    require(core not in req(db) and db not in req(db) and core not in req(core),
            "Startup dependency cycle")
    require(terrain not in req(terrain), "Terrain dependency cycle")
    require(all_fields[core].get("loadondemand", ["0"]) == ["0"], "Core must be a startup addon")
    # The database is a required dependency: native loader may mark it
    # demand-only when Core is disabled without making Terrain eager.
    require(all_fields[db].get("loadondemand", ["0"]) in (["0"], ["1"]), "Invalid database load-on-demand metadata")
    require(all_fields[terrain].get("loadondemand") == ["1"], "Terrain must be explicitly load-on-demand")
    # The actual split architecture keeps private addon tables. Its
    # own-package one-shot handoff must not expose them persistently.
    for folder in folders:
        require(all_fields[folder].get("allowaddontableaccess", ["0"]) == ["0"],
                f"Private addon table must not opt into public access: {folder}")
    require(all_fields[core].get("savedvariables") == ["AutoTrackDB"]
            and all_fields[core].get("savedvariablespercharacter") == ["AutoTrackCharDB"],
            "Core SavedVariables identity changed")
    for folder in (db, terrain):
        require(not any(k in all_fields[folder] for k in ("savedvariables", "savedvariablespercharacter")),
                f"Companion addon must not own SavedVariables: {folder}")
    for filename in LICENSE_NAMES:
        require(any(PurePosixPath(n).name == filename for n in names), f"Required distribution notice missing: {filename}")

def make_manifest(root, folder, names):
    rows = []
    for name in names:
        if name.startswith(folder + "/"):
            digest, size = hash_file(root / name)
            rows.append({"path": name, "sha256": digest, "size": size})
    return {"addon": folder, "files": rows}

def validate_manifest(raw, folder, summary, folders):
    obj = strict_json(raw)
    require(isinstance(obj, dict) and set(obj) == {"addon", "files"}
            and obj["addon"] == folder and isinstance(obj["files"], list),
            f"Invalid manifest for {folder}")
    require(raw == json_bytes(obj), f"Manifest is not canonical: {folder}")
    require(sha_bytes(raw) == summary["manifest_sha256"], f"Manifest digest mismatch: {folder}")
    require(len(obj["files"]) == summary["files"], f"Manifest file count mismatch: {folder}")
    names = []
    for row in obj["files"]:
        require(isinstance(row, dict) and set(row) == {"path", "sha256", "size"}
                and valid_digest(row["sha256"]) and type(row["size"]) is int and row["size"] >= 0,
                f"Invalid manifest row: {folder}")
        safe_name(row["path"], folders)
        require(row["path"].startswith(folder + "/"), f"Wrong addon in manifest: {folder}")
        names.append(row["path"])
    require(names == sorted(names), f"Unsorted manifest: {folder}")
    unique_paths(names, folders)
    require(f"{folder}/{folder}.toc" in names, f"Manifest TOC missing: {folder}")
    return obj["files"]

def read_gate(root):
    gate_path = root / "release-gate/verified.json"
    require(gate_path.is_file() and not gate_path.is_symlink(), "Missing verified release manifest")
    gate = strict_json(gate_path.read_bytes())
    require(isinstance(gate, dict) and valid_version(gate.get("version")) and valid_digest(gate.get("sha256"))
            and positive_int(gate.get("files")), "Invalid release manifest")
    schema = gate.get("schema", 1)
    require(type(schema) is int and schema in (1, 2), "Unsupported release schema")
    require("curseforge" not in gate or type(gate["curseforge"]) is bool,
            "CurseForge mirror selection must be a boolean")
    if schema == 1:
        require("addons" not in gate, "Legacy gate cannot declare split addons")
        return gate, LEGACY, None
    summaries = gate.get("addons")
    require(isinstance(summaries, dict) and set(summaries) == set(SPLIT), "Expected exact three-addon manifest")
    manifests = root / "release-gate/manifests"
    require(manifests.is_dir() and not manifests.is_symlink(), "Missing split manifests")
    require({p.name for p in manifests.iterdir()} == {f"{folder}.json" for folder in SPLIT},
            "Unexpected or missing split manifest file")
    rows = []
    for folder in SPLIT:
        summary = summaries[folder]
        require(isinstance(summary, dict) and set(summary) == {"files", "manifest_sha256"}
                and positive_int(summary["files"]) and valid_digest(summary["manifest_sha256"]),
                f"Invalid summary for {folder}")
        path = manifests / f"{folder}.json"
        require(path.is_file() and not path.is_symlink(), f"Unsafe manifest: {folder}")
        rows.extend(validate_manifest(path.read_bytes(), folder, summary, SPLIT))
    rows.sort(key=lambda row: row["path"])
    require(len(rows) == gate["files"], "Total split manifest file count mismatch")
    unique_paths([row["path"] for row in rows], SPLIT)
    return gate, SPLIT, rows

def inventory(root, version, output):
    require(valid_version(version), "Invalid inventory version")
    names = checked_walk(root, SPLIT)
    validate_tocs(lambda n: (root / n).read_bytes(), names, SPLIT, version)
    summaries = {}
    prepared = {}
    for folder in SPLIT:
        manifest = make_manifest(root, folder, names)
        raw = json_bytes(manifest)
        prepared[f"{folder}.json"] = raw
        summaries[folder] = {"files": len(manifest["files"]), "manifest_sha256": sha_bytes(raw)}
    require(not output.is_symlink() and (not output.exists() or output.is_dir()), "Invalid inventory output")
    resolved=output.resolve()
    require(not any(resolved == (root / folder).resolve() or (root / folder).resolve() in resolved.parents
                    for folder in SPLIT), "Inventory output cannot be inside addon folders")
    if output.exists():
        require(not any(output.iterdir()), "Inventory output directory must be empty")
    output.mkdir(parents=True, exist_ok=True)
    for name, raw in prepared.items():
        (output / name).write_bytes(raw)
    print(json_bytes({"schema": 2, "version": version, "files": len(names), "addons": summaries}).decode().strip())

def checked_sources(root, gate, folders, rows):
    names = checked_walk(root, folders)
    require(len(names) == gate["files"], "Unexpected package file count")
    validate_tocs(lambda n: (root / n).read_bytes(), names, folders, gate["version"])
    if rows is not None:
        require(names == [row["path"] for row in rows], "Exact split path list mismatch")
        for row in rows:
            actual, size = hash_file(root / row["path"])
            require((actual, size) == (row["sha256"], row["size"]), f"Source differs: {row['path']}")
    return names

def write_zip(root, names, out):
    # The previous Linux release gate used these exact ZIP member defaults.
    # Set the creator explicitly to keep the deterministic bytes cross-host.
    with ZipFile(out, "w") as z:
        for name in names:
            info = ZipInfo(name)
            info.create_system = 3
            z.writestr(info, (root / name).read_bytes(), compress_type=ZIP_DEFLATED, compresslevel=3)

def verify_archive(path, gate, folders, rows):
    require(path.is_file() and not path.is_symlink(), "Archive missing or unsafe")
    require(hash_file(path)[0] == gate["sha256"], "Generated ZIP does not match the tested ZIP; refusing to publish")
    with ZipFile(path) as z:
        infos = z.infolist()
        names = [i.filename for i in infos]
        unique_paths(names, folders)
        require(names == sorted(names) and len(names) == gate["files"], "Unexpected archive ordering or file count")
        require(not any(i.is_dir() or stat.S_ISLNK(i.external_attr >> 16) or i.flag_bits & 1 for i in infos),
                "Unsupported ZIP member")
        validate_tocs(z.read, names, folders, gate["version"])
        if rows is not None:
            require(names == [row["path"] for row in rows], "Exact archive path list mismatch")
            for row, info in zip(rows, infos):
                require(info.file_size == row["size"], f"Archive size differs: {row['path']}")
                with z.open(info) as member:
                    actual, size = hash_stream(member)
                require((actual, size) == (row["sha256"], row["size"]), f"Archive content differs: {row['path']}")
        require(z.testzip() is None, "ZIP integrity check failed")

def build(root, gate, folders, rows):
    names = checked_sources(root, gate, folders, rows)
    out = Path(os.environ["RUNNER_TEMP"]) / f"NexusQuestTools-{gate['version']}-forever.zip"
    require(not out.is_symlink(), "Unsafe package output")
    if out.exists():
        verify_archive(out, gate, folders, rows)
        print(out)
        return
    fd, temporary = tempfile.mkstemp(prefix=".nqt-verified-", suffix=".zip", dir=out.parent)
    os.close(fd)
    tmp = Path(temporary)
    try:
        write_zip(root, names, tmp)
        verify_archive(tmp, gate, folders, rows)
        # No existing release asset is overwritten. A concurrent writer is
        # outside the normal workflow lock, so fail rather than replace it.
        try:
            os.link(tmp, out)
        except FileExistsError:
            verify_archive(out, gate, folders, rows)
        print(out)
    finally:
        tmp.unlink(missing_ok=True)

def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--root", type=Path, default=Path.cwd())
    command = cli.add_mutually_exclusive_group()
    command.add_argument("--check-gate", action="store_true")
    command.add_argument("--folders", action="store_true")
    command.add_argument("--verify-archive", type=Path)
    command.add_argument("--inventory", type=Path, metavar="EMPTY_MANIFEST_DIR")
    cli.add_argument("--version")
    args = cli.parse_args()
    if args.inventory:
        inventory(args.root, args.version, args.inventory)
        return
    require(args.version is None, "--version is for inventory only")
    gate, folders, rows = read_gate(args.root)
    if args.folders:
        print("\n".join(folders))
    elif args.check_gate:
        print(f"Verified gate metadata: schema {gate.get('schema', 1)}, {len(folders)} addon folder(s), {gate['files']} files")
    elif args.verify_archive:
        verify_archive(args.verify_archive, gate, folders, rows)
    else:
        build(args.root, gate, folders, rows)

if __name__ == "__main__":
    try:
        main()
    except (ValueError, OSError, KeyError, TypeError, UnicodeError, RuntimeError) as exc:
        raise SystemExit(str(exc)) from exc
