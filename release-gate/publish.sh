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
if ! git apply --reverse --check --include='NQT/*' "$patch" 2>/dev/null; then
  git apply --check --include='NQT/*' "$patch"
  git apply --include='NQT/*' "$patch"
fi
archive=$(python3 release-gate/package.py)
printf '%s  %s\n' "$digest" "$archive" | sha256sum --check
git add -- NQT
git fetch origin refs/heads/main:refs/remotes/origin/main
if git diff --cached --quiet; then
  test "$(git rev-parse HEAD)" = "$(git rev-parse origin/main)"
elif test "$(git rev-parse HEAD)" = "$(git rev-parse origin/main)"; then
  git -c user.name='NQT Release Bot' -c user.email='41898282+github-actions[bot]@users.noreply.github.com' commit -m "Release Nexus Quest Tools $version"
  git push origin HEAD:refs/heads/main
else
  test "$(git rev-parse origin/main^)" = "$(git rev-parse HEAD)"
  git diff --cached --exit-code origin/main -- NQT
  git switch --detach origin/main
fi
target=$(git rev-parse HEAD)
if [ "$release_state" = draft ]; then
  test "$(gh release view "$tag" -R "$repo" --json targetCommitish --jq '.targetCommitish')" = "$target"
else
  gh release create "$tag" "$archive" -R "$repo" --draft --target "$target" --title "Nexus Quest Tools $version" --notes-file release-gate/notes.md
fi
check_download
gh release edit "$tag" -R "$repo" --draft=false --latest
check_download
