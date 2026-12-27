#!/usr/bin/env bash
set -euo pipefail
if [[ -z "$CF_PROJECT" && -z "$CF_TOKEN" && "$MARKET_ONLY" != true ]]; then
  echo "::warning::CurseForge not configured. Set CURSEFORGE_PROJECT_ID and CURSEFORGE_TOKEN."
  echo "CurseForge skipped: project not configured." >> "$GITHUB_STEP_SUMMARY"
  exit 0
fi
[[ "$CF_PROJECT" =~ ^[1-9][0-9]*$ && -n "$CF_TOKEN" ]] || { echo "::error::Missing CurseForge project ID or upload token"; exit 1; }
api=https://wow.curseforge.com/api
auth=(-H "X-Api-Token: $CF_TOKEN")
versions=$(curl -fsS --max-time 30 "${auth[@]}" "$api/game/versions")
id=$(jq -er '[.[] | select(.name=="1.60.1") | .id] | if length==1 then .[0] else error("Expected one WoW Forever 1.60.1 ID") end' <<< "$versions")
notes=$(sed -n '/^\*\*Changelog\*\*$/,$p' CURSEFORGE.md | tail -n +2)
metadata=$(jq -nc --arg title "$LABEL" --arg kind "$KIND" --arg notes "$notes" --argjson id "$id" \
  '{displayName:$title,releaseType:$kind,gameVersions:[$id],changelog:$notes,changelogType:"markdown"}')
# Never retry POST automatically. A timeout may occur after the file was accepted.
result=$(curl -fsS --max-time 120 "${auth[@]}" --form-string "metadata=$metadata" -F "file=@$PACKAGE" "$api/projects/$CF_PROJECT/upload-file")
file_id=$(jq -er '.id | select(type=="number" and .>0)' <<< "$result")
echo "CurseForge accepted file $file_id. Moderation is separate." >> "$GITHUB_STEP_SUMMARY"
