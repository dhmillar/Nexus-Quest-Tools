#!/usr/bin/env bash
set -euo pipefail
repo=dhmillar/Nexus-Quest-Tools
test "$GITHUB_REPOSITORY" = "$repo" && test "$GITHUB_REF" = refs/heads/main
version=$(jq -er '.version | strings | select(test("^[0-9]+\\.[0-9]+\\.[0-9]+$"))' release-gate/verified.json)
digest=$(jq -er '.sha256 | strings | select(test("^[0-9a-f]{64}$"))' release-gate/verified.json)
tag=v$version
if [[ "$version" == 1.5.2089 ]]; then
  echo "NQT 1.5.2089 was already submitted as CurseForge file 10459706."
  exit 0
fi
if [[ "${NQT_FULL_SYNC:-false}" != true ]] && ! jq -e '.curseforge == true' release-gate/verified.json >/dev/null; then
  echo "CurseForge sync not due on this release."
  exit 0
fi
if [[ -z "${CURSEFORGE_UPLOAD_TOKEN:-}" ]]; then
  echo "::warning::CurseForge sync pending: configure CURSEFORGE_UPLOAD_TOKEN."
  exit 0
fi
tmp=$(mktemp -d "$RUNNER_TEMP/nqt-cf.XXXXXX")
trap 'rm -rf -- "$tmp"' EXIT
asset=NexusQuestTools-$version-forever.zip
claim=nqt-curseforge-upload-attempt.json
receipt=nqt-curseforge-upload-receipt.json
gh release view "$tag" -R "$repo" --json isDraft,isPrerelease,assets,body > "$tmp/release.json"
jq -e --arg a "$asset" '.isDraft == false and .isPrerelease == false
and ([.assets[] | select(.name == $a and .state == "uploaded" and .size > 0)] | length == 1)' "$tmp/release.json" >/dev/null
has_asset() { jq -e --arg a "$1" '.assets | any(.name == $a)' "$tmp/release.json" >/dev/null; }
if has_asset "$receipt"; then
  gh release download "$tag" -R "$repo" --pattern "$receipt" --dir "$tmp"
  jq -e --arg v "$version" --arg s "$digest" '.projectId == 1888310 and .version == $v and .sha256 == $s and (.fileId | type == "number" and . > 0 and . == floor)' "$tmp/$receipt" >/dev/null
  echo "CurseForge already accepted this exact release."
  exit 0
fi
if has_asset "$claim"; then
  echo "::error::Prior CurseForge attempt needs reconciliation in the author dashboard; no duplicate upload made."
  exit 1
fi
gh release download "$tag" -R "$repo" --pattern "$asset" --dir "$tmp"
printf '%s  %s\n' "$digest" "$tmp/$asset" | sha256sum --check
python3 - "$tmp/$asset" "$version" <<'PY'
import re, sys, zipfile
with zipfile.ZipFile(sys.argv[1]) as archive:
    toc = archive.read("NQT/NQT.toc").decode("utf-8-sig")
    assert re.findall(r"^## Interface:\s*([0-9]+)[ \t\r]*$", toc, re.M) == ["16001"]
    assert re.findall(r"^## Version:\s*([0-9.]+)[ \t\r]*$", toc, re.M) == [sys.argv[2]]
PY
# Do not forward the token on redirects, use environment only in this step, and never print API bodies.
api() {
  local url=$1 output=$2 status
  shift 2
  status=$(printf 'X-Api-Token: %s\n' "$CURSEFORGE_UPLOAD_TOKEN" |
    curl -q -sS --proto '=https' --connect-timeout 15 --max-time 120 \
      -H @- -o "$output" -w '%{http_code}' "$@" "$url") || return 1
  [[ "$status" =~ ^2[0-9][0-9]$ ]]
}
site=https://www.curseforge.com
api "$site/api/game/wow/versions" "$tmp/versions.json" || { echo "::error::CurseForge version lookup failed."; exit 1; }
game=$(jq -er '[.[] | select(.gameVersionTypeID == 88568 and .name == "1.60.1") | .id] | if length == 1 then .[0] | select(type == "number" and . > 0 and . == floor) else error("No unique Forever 1.60.1") end' "$tmp/versions.json")
jq -er '.body | strings | select(length > 0)' "$tmp/release.json" > "$tmp/notes.md"
jq -n --arg v "$version" --argjson g "$game" --rawfile notes "$tmp/notes.md" \
  '{displayName:("Nexus Quest Tools " + $v), gameVersions:[$g], releaseType:"release", changelog:$notes, changelogType:"markdown", isMarkedForManualRelease:false}' > "$tmp/metadata.json"
jq -n --arg v "$version" --arg s "$digest" --arg run "$GITHUB_RUN_ID" \
  '{projectId:1888310,version:$v,sha256:$s,run:$run}' > "$tmp/$claim"
# A claim exists before POST. No retries (including workflow reruns) after a potentially accepted POST.
gh release upload "$tag" "$tmp/$claim" -R "$repo"
if ! api "$site/api/projects/1888310/upload-file" "$tmp/response.json" \
      -F "metadata=<$tmp/metadata.json" -F "file=@$tmp/$asset;type=application/zip"; then
  echo "::error::CurseForge upload not confirmed. Check author Files before any retry."
  exit 1
fi
file_id=$(jq -er '.id | select(type == "number" and . > 0 and . == floor)' "$tmp/response.json")
echo "CurseForge accepted file $file_id; publication is subject to moderation."
jq --argjson id "$file_id" '. + {fileId:$id}' "$tmp/$claim" > "$tmp/$receipt"
gh release upload "$tag" "$tmp/$receipt" -R "$repo"
