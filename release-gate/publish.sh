#!/usr/bin/env bash
set -euo pipefail
repo=dhmillar/Nexus-Quest-Tools
test "$GITHUB_REPOSITORY" = "$repo" && test "$GITHUB_REF" = refs/heads/main
read -r version digest < <(python3 -c 'import json,re; d=json.load(open("release-gate/verified.json")); v=d["version"]; s=d["sha256"]; assert re.fullmatch(r"\d+\.\d+\.\d+",v) and re.fullmatch(r"[0-9a-f]{64}",s); print(v,s)')
tag=v$version
release_state=''
if gh release view "$tag" -R "$repo" --json isDraft > "$RUNNER_TEMP/release-state.json" 2> "$RUNNER_TEMP/release-error"; then
  release_state=$(python3 -c 'import json,sys;print("draft" if json.load(open(sys.argv[1]))["isDraft"] else "published")' "$RUNNER_TEMP/release-state.json")
elif ! grep -qiE 'release not found|404' "$RUNNER_TEMP/release-error"; then
  cat "$RUNNER_TEMP/release-error" >&2; exit 1
fi
asset=NexusQuestTools-$version-forever.zip
check_download() {
  local target
  target=$(mktemp -d "$RUNNER_TEMP/nqt-release-check.XXXXXX")
  gh release download "$tag" -R "$repo" --pattern "$asset" --dir "$target"
  printf '%s  %s\n' "$digest" "$target/$asset" | sha256sum --check
}
if [ "$release_state" = published ]; then check_download; exit 0; fi
latest=$(gh api "repos/$repo/releases/latest" --jq .tag_name)
python3 - "$latest" "$tag" <<'PY'
import re,sys
def v(s):
    if not re.fullmatch(r"v\d+\.\d+\.\d+",s): raise SystemExit("Unexpected current release version")
    return tuple(map(int,s[1:].split(".")))
if v(sys.argv[2]) <= v(sys.argv[1]): raise SystemExit("Refusing to publish an older version over latest")
PY
patch=release-gate/source.patch
# The verified gate owns the exact package folder allow-list; legacy
# releases still select only NQT, while schema 2 selects all three.
addon_list=$(python3 release-gate/package.py --folders)
mapfile -t addon_dirs <<< "$addon_list"
include_args=()
for folder in "${addon_dirs[@]}"; do
  include_args+=(--include="$folder/*")
done
if ! git apply --reverse --check "${include_args[@]}" "$patch" 2>/dev/null; then
  git apply --check "${include_args[@]}" "$patch"
  git apply "${include_args[@]}" "$patch"
fi
archive=$(python3 release-gate/package.py)
printf '%s  %s\n' "$digest" "$archive" | sha256sum --check
git add -- "${addon_dirs[@]}"
git fetch origin refs/heads/main:refs/remotes/origin/main
if git diff --cached --quiet; then
  test "$(git rev-parse HEAD)" = "$(git rev-parse origin/main)"
elif test "$(git rev-parse HEAD)" = "$(git rev-parse origin/main)"; then
  git -c user.name='NQT Release Bot' -c user.email='41898282+github-actions[bot]@users.noreply.github.com' commit -m "Release Nexus Quest Tools $version"
  git push origin HEAD:refs/heads/main
else
  test "$(git rev-parse origin/main^)" = "$(git rev-parse HEAD)"
  git diff --cached --exit-code origin/main -- "${addon_dirs[@]}"
  git switch --detach origin/main
fi
target=$(git rev-parse HEAD)
if [ "$release_state" = draft ]; then
  # A draft can exist without an asset after an interrupted create/upload.
  # Resume only this exact draft with the locally verified archive. Never
  # replace or delete a release asset automatically.
  draft_meta=$(gh release view "$tag" -R "$repo" --json isDraft,targetCommitish,assets)
  draft_asset=$(python3 -c '
import json,sys
release=json.load(sys.stdin)
target,asset=sys.argv[1:]
if release.get("isDraft") is not True or release.get("targetCommitish") != target:
    raise SystemExit("Release is no longer the expected draft")
assets=release.get("assets")
if not isinstance(assets,list):
    raise SystemExit("Draft asset metadata unavailable")
matches=[entry for entry in assets if entry["name"] == asset]
if not matches:
    print("missing")
elif len(matches) == 1 and matches[0].get("state") == "uploaded" and matches[0].get("size",0) > 0:
    print("present")
else:
    raise SystemExit("Draft has a duplicate, incomplete or starter asset; refusing to overwrite it")
' "$target" "$asset" <<< "$draft_meta")
  if [ "$draft_asset" = missing ]; then
    gh release upload "$tag" "$archive" -R "$repo"
  fi
else
  gh release create "$tag" "$archive" -R "$repo" --draft --target "$target" --title "Nexus Quest Tools $version" --notes-file release-gate/notes.md
fi
check_download
gh release edit "$tag" -R "$repo" --draft=false --latest
check_download
