# NQT: one verified ZIP, three addon folders (source-only proposal)

This is packaging infrastructure only. No actual NQT runtime source was copied or changed, no real ZIP was generated, and no game client, PC, release, CurseForge or WowUp operation occurred. The preceding .2576 and .2577 single-addon artifacts and gate remain untouched.

## Exact archive contract

The sole release asset stays `NexusQuestTools-<version>-forever.zip`. The archive has no extra wrapper and contains exactly these top-level directories:

- `NQT/NQT.toc` plus core code/art/license files.
- `NQT_Database/NQT_Database.toc` plus the agreed database files and their notices.
- `NQT_Terrain/NQT_Terrain.toc` plus the agreed terrain files and their notices.

Each file path is exact, case-sensitive in the manifest, Windows-safe, unique even on a case-insensitive volume, and non-symlink. Each folder TOC has the same exact `Version` and `Interface: 16001`, must list available local files (exact case), and cannot include a duplicate or alternate TOC. Native stock `RequiredDep` establishes the package dependencies; core requires database, terrain requires core, startup addons cannot require or optionally reference terrain. Terrain has explicit `LoadOnDemand: 1`. The actual split architecture uses private addon namespaces and a transient, explicitly own-package one-shot handoff, cleared immediately. No addon opts in to `AllowAddOnTableAccess: 1`; the packaging gate rejects a persistent public addon-table exposure. Core alone keeps `SavedVariables: AutoTrackDB` and `SavedVariablesPerCharacter: AutoTrackCharDB`. No companion declares SavedVariables. Preserve the original `ClassicDB.LICENSE.md`, `RouteData.License.txt`, and `RouteData.Notice.md` in the bundle in the corresponding ownership folders, plus original source attribution in all moved/derived code; no donor assets or license terms removed. Archive verification requires these existing notice filenames somewhere in the exact bundle; the architecture inventory specifies the corresponding ownership path(s).

Pinned Forever 71619 source (Gethe commit 2b3f09328bec9bc7ccc08aa3a15090d0307d86ac):
- [Blizzard_AdventureMap.toc](https://raw.githubusercontent.com/Gethe/wow-ui-source/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_AdventureMap/Blizzard_AdventureMap.toc): actual Blizzard TOC uses RequiredDep with LoadOnDemand: 1.
- [AddOnsDocumentation.lua](https://raw.githubusercontent.com/Gethe/wow-ui-source/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_APIDocumentationGenerated/AddOnsDocumentation.lua): native dependency query, AddOn table access opt-in (documented but deliberately not used for private namespaces), load-on-demand/loadable/loaded checks, name-based LoadAddOn returns loaded/reason. These are source/API contracts, not a claim about a particular live client configuration.

## Release gate format and preparation

Existing schema-1 JSON without `schema` continues to select exactly `NQT`; the default CLI rebuilds the legacy ZIP identically to the previous Linux packager. A schema-1 gate refuses if a split companion is present (no accidental core-only split release).

Schema 2 explicitly names three expected folders. In `release-gate/verified.json`:

```json
{
  "schema": 2,
  "version": "<version>",
  "sha256": "<exact offline verified ZIP SHA256>",
  "files": 0,
  "curseforge": false,
  "addons": {
    "NQT": {"files": 0, "manifest_sha256": "<SHA256>"},
    "NQT_Database": {"files": 0, "manifest_sha256": "<SHA256>"},
    "NQT_Terrain": {"files": 0, "manifest_sha256": "<SHA256>"}
  }
}
```

The zeros/placeholders above are deliberately not publishable. Real positive file counts and SHA256s must be produced from the assembled validated tree. Each `release-gate/manifests/<folder>.json` is canonical sorted JSON (UTF-8, newline), with folder name and ordered file rows `{"path":"NQT/...","sha256":"...","size":123}`. This records every exact archive path and hash, rather than guessing moved files from prefixes. Generate metadata only after architecture has assembled the three folders:

```sh
python3 release-gate/package.py --root <assembled-source> --inventory <empty-staged-manifest-dir> --version <version>
```

This writes three manifests and prints a JSON summary; no ZIP is created. Compare all three against the architecture's exact relocation inventory, and confirm active core/DB/terrain source ownership and original license/notice coverage. Only after the runtime validation and authorized release preparation, construct the independent test archive using the packaging module's `write_zip` with the exact sorted list from `checked_walk`, record its SHA256, place the three manifests and verified summary in the staged gate, then run the default verified rebuild separately. Both archives must match exactly. No publishing step until this check exists.

The default rebuild validates gate metadata, actual folder members, each file's SHA256/size, TOCs, exact archive member paths, deterministic ordering and expected ZIP hash. It uses fixed ZIP member metadata and compression level 3, CRC tests, an atomic publish-to-local-output step, and refuses to overwrite an already-present unverified output. `--verify-archive <ZIP>` performs full validation without extraction; `--check-gate` metadata-only and `--folders` list are used in CI. The workflow continues to trigger only when the verified gate changes (or existing dispatch); no automatic unverified source release. Git apply/staging use only the validated exact folders, and CurseForge mirror verifies the same single ZIP before any existing mirror workflow. No extra upload assets or paid action added.

## Transactional installation/rollback design (not executed)

The owner's existing authorized sync/coordinator should perform this as a single installation, not make them copy individual folders or manipulate the AddOns menu.

1. Resolve the already-known **specific** WoW install's `Interface/AddOns` directory using its existing installation workflow. Do not probe or choose other WoW installs, game client processes, accounts, or any WTF/SavedVariables. Refuse ambiguous paths, symlinks/junctions/reparse points or non-managed folder collisions. The operation's only existing target paths are `Interface/AddOns/NQT`, `NQT_Database`, `NQT_Terrain`; the last two may be absent on first migration.
2. Check exact downloaded release ZIP hash and every member against the verified manifests before any write to AddOns. Extract each ordinary regular member by exact safe path into a newly created staging directory on the same volume **outside AddOns**; no generic extract-all, links, or writes to unrelated paths. Independently rehash staged files and confirm per-folder exact counts and TOC versions. Save the verified file manifests and a transaction receipt outside AddOns.
3. Before renaming existing runtime folders, make an exclusive transaction lock and preserve every existing managed addon directory as an original rollback copy outside AddOns on the same volume. Store an exact folder presence list and original per-file inventory/hashes; backup both old single-addon and any existing split companions. Do not delete old files, overwrite a backup, or put backup folders under AddOns. Never alter WTF, SavedVariables, AddOns.txt/enable settings, account files, or unrelated addons. The user's normal preferences remain attached to the same NQT core addon and unchanged saved-variable names.
4. Move only the three named existing runtime folders to the transaction backup, then move all three staged folders into AddOns. Individual directory renames are atomic on one volume; the three renames are a short transaction, not a single OS-level atomic operation. Journal intent and completed rename after each step. If a move is denied or the installation is otherwise incomplete, immediately roll back all completed renames, verify the original exact inventory and leave the staged/backup receipt for retry. Never force-close WoW or use a partial overlay install. If the client happens to hold a path open, fail without leaving a mixed build. A successful installation of runtime files is not evidence the client has reloaded them.
5. Re-read only the installed three addon folders, verify exact per-folder hashes, file counts, TOC identities and no legacy terrain/database files left in core beyond the manifest. Mark the transaction complete; retain the original backup outside AddOns until the user's actual game test succeeds. If power/process interruption leaves a journal, resume rollback or completion based on observed exact path receipts, never blindly remove arbitrary paths.
6. Rollback to the prior verified single-addon version: move the new three managed folders out into a separate rollback receipt, then restore the original NQT folder (and pre-existing companions only if they were part of the original receipt), verify original bytes. No reinstall from an untrusted or newer tree. No SavedVariables read/write/delete at any point. Settings remain attached to NQT.
7. Native addon enable settings are client-owned. New companions are bundled together with a required DB dependency and ordinary load-on-demand terrain; the core should diagnose a disabled/missing/incompatible companion rather than mutate unrelated addon settings. Don't claim this bypasses a user/client policy that disables new addons. Actual addon loader and gameplay acceptance remain for the owner; no live WoW test.

## Validation

Small synthetic fixtures only: 10 package test groups pass including exact byte-for-byte old Linux ZIP compatibility, deterministic split archive parity, all paths/hash/counts, missing/stale/changed same-size files, case collision, symlink, unsafe traversal even with candidate gate digest, alternate TOC, invalid Interface/dependency/LOD/saved variables/namespace metadata, manifest digest/file tampering, single-addon schema refusal when a companion exists, no overwrite of a prior unmatched output and inventory refusal inside addon runtime. Shell syntax and Python compile checked. Real 421-file NQT archive not constructed.

## Source-only reusable installer

`release-gate/install_verified.py` plus `release-gate/package.py` implement the transactional mechanism using Python standard library (Windows local drive path checks plus synthetic POSIX tests). The approved sync coordinator supplies all paths as absolute paths and all hashes from trusted release gate/manifest receipts. No game process or WTF/SavedVariables file is read. The current architecture intentionally marks database `LoadOnDemand: 1` but core requires it at startup; the package gate accepts that or explicitly normal database loading, while terrain remains required-core load-on-demand and never a core optional/required dependency.

Build a separate canonical install manifest from each trusted old/new sealed release archive, not from the current PC contents. This reads the archive and writes only the explicit external manifest file; no extraction or install:

```text
python install_verified.py make-manifest --gate-root <absolute trusted source gate root> --gate-sha256 <verified.json digest> --archive <absolute sealed ZIP> --archive-size <exact bytes> --output <absolute new manifest path>
```

The manifest carries the trusted archive SHA256/size, version, exact managed folder names, file counts, per-folder canonical manifest digests and every relative file path/SHA256/size. Pin the whole emitted manifest SHA256 independently. Both legacy single NQT and future verified three-folder releases can be represented. The installer refuses a new archive that is not the exact three-folder schema.

Routine sync, with one ZIP and no user copy steps:

```text
python install_verified.py preflight --addons <absolute local drive Interface/AddOns> --transaction-root <existing separate same-volume transaction directory outside Interface> --old-manifest <absolute old pinned manifest> --old-manifest-sha256 <digest> --new-manifest <absolute new pinned manifest> --new-manifest-sha256 <digest> --archive <absolute sealed new ZIP>
python install_verified.py install <same arguments>
```

The old installed tree is checked before any move and again after staging, not trusted from observed files alone. Unexpected existing satellite folders (when not in old manifest), stale extra files or even empty directories, wrong casing, reparse/junction/symlink paths, incorrect SHA/size, unresolved lock or wrong destination cause refusal. Only known addon directories are enumerated; unrelated AddOns contents and WTF are never accessed. The transaction creates `stage/`, `rollback-original/`, `rollback-failed/`, append-only journal and copies of the two pinned manifest receipts outside Interface. Same-volume move of each original folder is immediately verified, then new folders are moved; every completed new move is retired into failed-only rollback if an operation throws, then all moved original folders are restored and rehashed. No addon-data file/folder deletion. An exclusive lock directory is moved into the completed transaction as a receipt, not deleted.

For an explicitly requested rollback of a completed install, the same old/new pinned manifest arguments and transaction root/destination are used; replace `--archive` with `--transaction <absolute exact returned transaction folder>` and command with `rollback`. The implementation verifies current new tree and preserved original tree before moving the new three into `rollback-new/` and restoring the original exact managed folders. It does not blindly overwrite any existing path. If rollback itself fails, it attempts to restore the new tree. Incomplete recovery leaves a lock and journal and reports concrete blockers; abrupt process/power termination cannot be handled by a live exception handler, so the receipt must be reconciled before retry. No claim of actual Windows file-handle behavior or live WoW loading has been made.

Cloud synthetic tests: 11 installer groups passed, including real CLI preflight/install/rollback against temporary fixture directories; first single→three migration, three→three update, explicit rollback, first/last/partial old/new rename refusal with all original bytes restored, failed-only retirement, exact trusted archive/manifest checks, unexpected satellites/extra empty dirs, symlink/path/case/lock refusals. Unrelated-addon and synthetic WTF/SavedVariables sentinels remain untouched. No PowerShell or actual Windows execution. No full real ZIP.

Final staging metadata-only inventory for architecture candidate 1.5.2579 (436 paths, no ZIP):
`audits/final2579-architecture-manifests/NQT.json` 149 files, digest c1ae6a2eab41f3ab37321cb057fc2f49ad5403c3f9b17d457a6a82c9a782697f;
`NQT_Database.json` 26 files, digest 096b3311aadf0d0a1bee8e29243a00c3ec45fdfbd99a5b2f5029ae7af58d6f9b;
`NQT_Terrain.json` 261 files, digest 3a4130ad58d9a34f094b6be2ac1e9da1c2330b90079f46835c7201cc9472fe9b.
Regenerate from final frozen source if any runtime file changes before release.
