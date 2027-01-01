"""Transactional NQT-only installer for an already authorized Windows sync.

Python standard library. Source-only until the release owner supplies trusted
old/new installation manifest digests, the sealed ZIP and exact destination.
All addon-folder moves are same-volume renames; addon data is never deleted.
"""
import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import stat
import tempfile
from zipfile import ZipFile

import package as pkg

MANAGED = pkg.SPLIT
FORBIDDEN_COMPONENTS = {"wtf", "savedvariables"}
REPARSE = getattr(stat, "FILE_ATTRIBUTE_REPARSE_POINT", 0x400)


def ordinary_stat(path):
    st = path.lstat()
    pkg.require(not stat.S_ISLNK(st.st_mode)
                and not (getattr(st, "st_file_attributes", 0) & REPARSE),
                f"Reparse/symlink path refused: {path}")
    return st


def absolute_safe(path, *, directory=True, missing_leaf=False):
    path = Path(path)
    pkg.require(path.is_absolute() and ".." not in path.parts,
                f"Expected absolute ordinary path: {path}")
    pkg.require(not any(p.casefold() in FORBIDDEN_COMPONENTS for p in path.parts),
                f"WTF/SavedVariables path refused: {path}")
    if os.name == "nt":
        pkg.require(re.fullmatch(r"[A-Za-z]:", path.drive) is not None,
                    "Only an ordinary local Windows drive is supported")
    chain = list(reversed(path.parents)) + [path]
    for item in chain:
        try:
            st = ordinary_stat(item)
        except FileNotFoundError:
            if item == path and missing_leaf:
                return path
            raise
        if item != path or directory:
            pkg.require(stat.S_ISDIR(st.st_mode), f"Expected directory: {item}")
        else:
            pkg.require(stat.S_ISREG(st.st_mode), f"Expected regular file: {item}")
    return path


def outside_interface(path):
    pkg.require(not any(part.casefold() in ("interface", "addons") for part in path.parts),
                f"Archive/manifest/transaction storage must be outside Interface/AddOns: {path}")
    return path


def read_install_manifest(path, expected_digest):
    path = outside_interface(absolute_safe(path, directory=False))
    pkg.require(pkg.valid_digest(expected_digest), "Invalid pinned manifest digest")
    raw = path.read_bytes()
    pkg.require(pkg.sha_bytes(raw) == expected_digest, f"Pinned manifest digest mismatch: {path}")
    data = pkg.strict_json(raw)
    pkg.require(isinstance(data, dict) and set(data) ==
                {"schema", "version", "archive_sha256", "archive_size", "addons"}
                and type(data["schema"]) is int and data["schema"] == 1 and pkg.valid_version(data["version"])
                and pkg.valid_digest(data["archive_sha256"]) and pkg.positive_int(data["archive_size"]),
                "Invalid installation manifest")
    pkg.require(raw == pkg.json_bytes(data), "Install manifest is not canonical")
    addons = data["addons"]
    pkg.require(isinstance(addons, dict) and set(addons) in (set(pkg.LEGACY), set(pkg.SPLIT)),
                "Expected exact legacy or split addon layout")
    folders = tuple(f for f in MANAGED if f in addons)
    all_rows = []
    for folder in folders:
        a = addons[folder]
        pkg.require(isinstance(a, dict) and set(a) == {"files", "manifest_sha256", "entries"},
                    f"Invalid install folder manifest: {folder}")
        pkg.require(pkg.positive_int(a["files"]) and pkg.valid_digest(a["manifest_sha256"]),
                    f"Invalid install folder total/digest: {folder}")
        rows = pkg.validate_manifest(pkg.json_bytes({"addon": folder, "files": a["entries"]}),
                                     folder, {"files": a["files"], "manifest_sha256": a["manifest_sha256"]},
                                     folders)
        for row in rows:
            pkg.require(not any(c.casefold() in FORBIDDEN_COMPONENTS for c in row["path"].split("/")),
                        "WTF/SavedVariables member refused")
        all_rows.extend(rows)
    all_rows.sort(key=lambda r: r["path"])
    pkg.unique_paths([r["path"] for r in all_rows], folders)
    return data, folders, all_rows, raw


def make_install_manifest(gate_root, gate_digest, archive, expected_size, output):
    gate_root = outside_interface(absolute_safe(gate_root))
    gate_path = absolute_safe(gate_root / "release-gate/verified.json", directory=False)
    pkg.require(pkg.valid_digest(gate_digest) and pkg.hash_file(gate_path)[0] == gate_digest,
                "Pinned release gate digest mismatch")
    archive = outside_interface(absolute_safe(archive, directory=False))
    pkg.require(pkg.positive_int(expected_size) and archive.stat().st_size == expected_size,
                "Pinned archive size mismatch")
    gate_metadata=pkg.strict_json(gate_path.read_bytes())
    if gate_metadata.get("schema")==2:
        for folder in MANAGED:
            absolute_safe(gate_root/"release-gate/manifests"/f"{folder}.json",directory=False)
    gate, folders, rows = pkg.read_gate(gate_root)
    pkg.verify_archive(archive, gate, folders, rows)
    by_folder = {f: [] for f in folders}
    with ZipFile(archive) as z:
        for info in z.infolist():
            name = info.filename
            pkg.require(not any(c.casefold() in FORBIDDEN_COMPONENTS for c in name.split("/")),
                        "WTF/SavedVariables member refused")
            with z.open(info) as data:
                digest, size = pkg.hash_stream(data)
            by_folder[name.split("/", 1)[0]].append({"path": name, "sha256": digest, "size": size})
    addons = {}
    for folder, entries in by_folder.items():
        entries.sort(key=lambda x: x["path"])
        addons[folder] = {"files": len(entries), "entries": entries,
                          "manifest_sha256": pkg.sha_bytes(pkg.json_bytes({"addon": folder, "files": entries}))}
    manifest = {"schema": 1, "version": gate["version"], "archive_sha256": gate["sha256"],
                "archive_size": expected_size, "addons": addons}
    raw = pkg.json_bytes(manifest)
    output = outside_interface(absolute_safe(output, directory=False, missing_leaf=True))
    with output.open("xb") as f:
        f.write(raw)
        f.flush()
        os.fsync(f.fileno())
    print(f"{pkg.sha_bytes(raw)}  {output}")


def managed_entries(base):
    """Read directory names only; never open unrelated addons."""
    actual = {}
    for entry in base.iterdir():
        for folder in MANAGED:
            if entry.name.casefold() == folder.casefold():
                pkg.require(entry.name == folder and folder not in actual,
                            f"Wrong-case/duplicate managed addon: {entry.name}")
                st = ordinary_stat(entry)
                pkg.require(stat.S_ISDIR(st.st_mode), f"Managed addon is not an ordinary directory: {entry}")
                actual[folder] = entry
    return actual


def verify_tree(base, manifest, folders, rows):
    base = absolute_safe(base)
    actual = managed_entries(base)
    pkg.require(set(actual) == set(folders), f"Unexpected/missing managed folders: {base}")
    expected_files = {r["path"]: r for r in rows}
    expected_dirs = set(folders)
    for name in expected_files:
        parts = name.split("/")
        for n in range(1, len(parts)):
            expected_dirs.add("/".join(parts[:n]))
    observed_files, observed_dirs = set(), set()
    def walk(path):
        st = ordinary_stat(path)
        name = path.relative_to(base).as_posix()
        if stat.S_ISDIR(st.st_mode):
            pkg.require(name in expected_dirs, f"Unexpected directory: {name}")
            observed_dirs.add(name)
            for child in path.iterdir():
                walk(child)
        elif stat.S_ISREG(st.st_mode):
            row = expected_files.get(name)
            pkg.require(row is not None, f"Unexpected file: {name}")
            pkg.require((pkg.hash_file(path)) == (row["sha256"], row["size"]),
                        f"Installed file differs: {name}")
            observed_files.add(name)
        else:
            raise ValueError(f"Unordinary managed file: {name}")
    for folder in folders:
        walk(actual[folder])
    pkg.require(observed_files == set(expected_files) and observed_dirs == expected_dirs,
                "Missing file or directory in managed addon tree")
    return actual


def verify_sealed_zip(archive, manifest, folders, rows):
    archive = outside_interface(absolute_safe(archive, directory=False))
    pkg.require(archive.stat().st_size == manifest["archive_size"], "Sealed ZIP size mismatch")
    gate = {"version": manifest["version"], "sha256": manifest["archive_sha256"], "files": len(rows)}
    pkg.verify_archive(archive, gate, folders, rows)
    return archive


def validate_destination(addons, txroot):
    addons, txroot = absolute_safe(addons), outside_interface(absolute_safe(txroot))
    pkg.require(addons.name.casefold() == "addons" and addons.parent.name.casefold() == "interface",
                "Destination must be exact Interface/AddOns directory")
    interface = addons.parent
    # Stage/rollback outside the Interface tree and outside all unrelated
    # addons, and on the same volume for ordinary directory rename semantics.
    pkg.require(txroot != interface and interface not in txroot.parents
                and txroot not in interface.parents,
                "Transaction root must be a separate directory outside Interface")
    pkg.require(addons.stat().st_dev == txroot.stat().st_dev,
                "Staging/rollback root must be on the same volume")
    if os.name == "nt":
        pkg.require(addons.drive.casefold() == txroot.drive.casefold(),
                    "Staging/rollback root must be on the same Windows drive")
    return addons, txroot


def durable_write(path, raw):
    with path.open("xb") as f:
        f.write(raw)
        f.flush()
        os.fsync(f.fileno())


class Journal:
    def __init__(self, parent):
        self.path = parent / "journal.jsonl"
    def add(self, op, **fields):
        with self.path.open("ab") as f:
            f.write(pkg.json_bytes({"op": op, **fields}))
            f.flush()
            os.fsync(f.fileno())


def move_folder(source, dest, *, rename=os.rename):
    absolute_safe(source)
    absolute_safe(dest.parent)
    try:
        dest.lstat()
    except FileNotFoundError:
        pass
    else:
        raise ValueError(f"Refusing overwrite: {dest}")
    pkg.require(source.stat().st_dev == dest.parent.stat().st_dev, "Cross-volume rename refused")
    rename(source, dest)


def extract_stage(archive, stage, rows):
    with ZipFile(archive) as z:
        for row in rows:
            target = stage / Path(row["path"])
            cursor=stage
            for component in Path(row["path"]).parts[:-1]:
                absolute_safe(cursor)
                cursor=cursor/component
                try:
                    cursor.mkdir()
                except FileExistsError:
                    pass
                absolute_safe(cursor)
            absolute_safe(target.parent)
            with z.open(row["path"]) as source, target.open("xb") as dest:
                # No extractall, symlink, owner/path metadata, or alternate
                # filesystem stream from ZIP is ever used.
                for block in iter(lambda: source.read(1024 * 1024), b""):
                    dest.write(block)
                dest.flush()
                os.fsync(dest.fileno())


def transact(addons, txroot, archive, old_tuple, new_tuple, *, rename=os.rename):
    old, old_folders, old_rows, old_raw = old_tuple
    new, new_folders, new_rows, new_raw = new_tuple
    pkg.require(new_folders == pkg.SPLIT, "New install must be the verified three-addon layout")
    addons, txroot = validate_destination(addons, txroot)
    archive = verify_sealed_zip(archive, new, new_folders, new_rows)
    verify_tree(addons, old, old_folders, old_rows)
    # Exclusive lock is coordination metadata outside Interface. Move the
    # completed lock receipt into its transaction; don't delete any runtime.
    lock = txroot / ".nqt-install.lock"
    lock.mkdir()  # existing lock means unresolved/concurrent transaction
    txn = None
    journal = None
    old_moved, new_moved = [], []
    rollback_errors = []
    try:
        txn = Path(tempfile.mkdtemp(prefix="NQT-install-", dir=txroot))
        journal = Journal(txn)
        durable_write(lock/"transaction.txt", (str(txn)+"\n").encode())
        durable_write(txn/"old-install-manifest.json", old_raw)
        durable_write(txn/"new-install-manifest.json", new_raw)
        journal.add("started", destination=str(addons), archive=str(archive),
                    old_manifest_sha256=pkg.sha_bytes(old_raw), new_manifest_sha256=pkg.sha_bytes(new_raw),
                    old_folders=list(old_folders), new_folders=list(new_folders))
        stage, original, failed = (txn/"stage", txn/"rollback-original", txn/"rollback-failed")
        for path in (stage, original, failed):
            path.mkdir()
        extract_stage(archive, stage, new_rows)
        verify_tree(stage, new, new_folders, new_rows)
        # Recheck the exact old tree immediately before any runtime move.
        verify_tree(addons, old, old_folders, old_rows)
        journal.add("preflight-verified")
        for folder in old_folders:
            journal.add("old-move-intent", folder=folder)
            move_folder(addons/folder, original/folder, rename=rename)
            old_moved.append(folder)
            journal.add("old-moved", folder=folder)
        verify_tree(original, old, old_folders, old_rows)
        for folder in new_folders:
            journal.add("new-move-intent", folder=folder)
            move_folder(stage/folder, addons/folder, rename=rename)
            new_moved.append(folder)
            journal.add("new-moved", folder=folder)
        verify_tree(addons, new, new_folders, new_rows)
        journal.add("installed-verified")
        move_folder(lock, txn/"lock-receipt")
        return txn
    except BaseException as failure:
        if journal:
            # Journal failures must not stop filesystem rollback.
            try:
                journal.add("failure", reason=type(failure).__name__)
            except Exception:
                pass
        if txn:
            def record(op, **fields):
                if journal:
                    try:
                        journal.add(op, **fields)
                    except Exception:
                        pass
            # Every known moved new folder goes only to failed-only
            # rollback, never into the prior-version rollback tree.
            for folder in reversed(new_moved):
                try:
                    move_folder(addons/folder, txn/"rollback-failed"/folder)
                    record("failed-new-retired", folder=folder)
                except Exception as exc:
                    rollback_errors.append(f"new {folder}: {exc}")
            for folder in reversed(old_moved):
                try:
                    move_folder(txn/"rollback-original"/folder, addons/folder)
                    record("old-restored", folder=folder)
                except Exception as exc:
                    rollback_errors.append(f"old {folder}: {exc}")
            try:
                verify_tree(addons, old, old_folders, old_rows)
            except Exception as exc:
                rollback_errors.append(f"original inventory: {exc}")
            record("rollback-incomplete" if rollback_errors else "rollback-verified",
                   errors=rollback_errors)
            if not rollback_errors:
                try:
                    move_folder(lock, txn/"lock-receipt")
                except Exception as exc:
                    rollback_errors.append(f"lock receipt: {exc}")
        # If an incomplete rollback or transaction setup failed, retain
        # the lock and transaction evidence for explicit authorized recovery.
        if rollback_errors:
            raise RuntimeError(f"Install failed; rollback incomplete at {txn}: "
                               + "; ".join(rollback_errors)) from failure
        raise RuntimeError(f"Install failed; original verified/restored at {txn}: {failure}") from failure


def rollback_completed(addons, txroot, txn, old_tuple, new_tuple):
    old, old_folders, old_rows, old_raw = old_tuple
    new, new_folders, new_rows, new_raw = new_tuple
    addons, txroot = validate_destination(addons, txroot)
    txn = absolute_safe(txn)
    pkg.require(txn.parent == txroot and txn.name.startswith("NQT-install-"),
                "Rollback transaction is not an exact child of transaction root")
    pkg.require((absolute_safe(txn/"old-install-manifest.json", directory=False)).read_bytes() == old_raw
                and (absolute_safe(txn/"new-install-manifest.json", directory=False)).read_bytes() == new_raw,
                "Rollback receipt manifest mismatch")
    journal_path=absolute_safe(txn/"journal.jsonl",directory=False)
    records=[pkg.strict_json(line) for line in journal_path.read_bytes().splitlines()]
    pkg.require(any(r.get("op")=="started" and r.get("destination")==str(addons) for r in records)
                and any(r.get("op")=="installed-verified" for r in records)
                and not any(r.get("op") in ("rollback-completed","rollback-incomplete") for r in records),
                "Transaction is not a completed install for this exact destination")
    verify_tree(addons, new, new_folders, new_rows)
    verify_tree(txn/"rollback-original", old, old_folders, old_rows)
    lock=txroot/".nqt-install.lock"
    lock.mkdir()
    journal=Journal(txn)
    retired=txn/"rollback-new"
    new_moved, old_moved=[],[]
    try:
        retired.mkdir()
        for folder in new_folders:
            journal.add("rollback-new-intent",folder=folder)
            move_folder(addons/folder,retired/folder)
            new_moved.append(folder)
            journal.add("rollback-new-retired",folder=folder)
        for folder in old_folders:
            journal.add("rollback-old-intent",folder=folder)
            move_folder(txn/"rollback-original"/folder,addons/folder)
            old_moved.append(folder)
            journal.add("rollback-old-restored",folder=folder)
        verify_tree(addons,old,old_folders,old_rows)
        verify_tree(retired,new,new_folders,new_rows)
        journal.add("rollback-completed")
        move_folder(lock,txn/"rollback-lock-receipt")
    except BaseException as exc:
        errors=[]
        for folder in reversed(old_moved):
            try: move_folder(addons/folder,txn/"rollback-original"/folder)
            except Exception as e: errors.append(str(e))
        for folder in reversed(new_moved):
            try: move_folder(retired/folder,addons/folder)
            except Exception as e: errors.append(str(e))
        try: verify_tree(addons,new,new_folders,new_rows)
        except Exception as e: errors.append(str(e))
        try: journal.add("rollback-incomplete" if errors else "rollback-attempt-reverted",errors=errors)
        except Exception: pass
        if not errors:
            try: move_folder(lock,txn/"rollback-attempt-lock-receipt")
            except Exception as e: errors.append(str(e))
        raise RuntimeError(f"Rollback failed at {txn}: {exc}; recovery issues: {errors}") from exc


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    sub=parser.add_subparsers(dest="command",required=True)
    m=sub.add_parser("make-manifest")
    m.add_argument("--gate-root",type=Path,required=True)
    m.add_argument("--gate-sha256",required=True)
    m.add_argument("--archive",type=Path,required=True)
    m.add_argument("--archive-size",type=int,required=True)
    m.add_argument("--output",type=Path,required=True)
    for command in ("preflight","install","rollback"):
        p=sub.add_parser(command)
        p.add_argument("--addons",type=Path,required=True)
        p.add_argument("--transaction-root",type=Path,required=True)
        p.add_argument("--old-manifest",type=Path,required=True)
        p.add_argument("--old-manifest-sha256",required=True)
        p.add_argument("--new-manifest",type=Path,required=True)
        p.add_argument("--new-manifest-sha256",required=True)
        if command!="rollback":
            p.add_argument("--archive",type=Path,required=True)
        else:
            p.add_argument("--transaction",type=Path,required=True)
    args=parser.parse_args()
    if args.command=="make-manifest":
        make_install_manifest(args.gate_root,args.gate_sha256,args.archive,args.archive_size,args.output)
        return
    old=read_install_manifest(args.old_manifest,args.old_manifest_sha256)
    new=read_install_manifest(args.new_manifest,args.new_manifest_sha256)
    if args.command=="preflight":
        pkg.require(new[1]==pkg.SPLIT,"New install must be three-addon")
        addons,txroot=validate_destination(args.addons,args.transaction_root)
        verify_sealed_zip(args.archive,*new[:3]);verify_tree(addons,*old[:3])
        lock=txroot/".nqt-install.lock"
        pkg.require(not lock.exists() and not lock.is_symlink(),"Unresolved/concurrent transaction")
        print("Exact prior tree and sealed new archive verified; no runtime writes")
    elif args.command=="install":
        txn=transact(args.addons,args.transaction_root,args.archive,old,new)
        print(f"Exact three-addon tree installed and verified; transaction: {txn}")
    else:
        rollback_completed(args.addons,args.transaction_root,args.transaction,old,new)
        print("Exact original addon tree restored and verified")

if __name__=="__main__":
    try:
        main()
    except (ValueError,OSError,RuntimeError,KeyError,TypeError) as exc:
        raise SystemExit(str(exc)) from exc
