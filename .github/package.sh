#!/usr/bin/env bash
set -euo pipefail
grep -qx '## Interface: 16001' ClassBadge.toc
test "$(grep -E '\.lua$' ClassBadge.toc)" = "$(printf 'Badges.lua\nOptions.lua')"
version=$(sed -n 's/^## Version: //p' ClassBadge.toc)
number='(0|[1-9][0-9]*)'
pattern="^${number}\.${number}\.${number}(-beta\.${number})?$"
[[ "$version" =~ $pattern ]] || { echo 'Expected a version like 1.0.1 or 1.1.0-beta.2'; exit 1; }
tag="v$version"
if [[ "${GITHUB_REF_TYPE:-}" == tag ]]; then test "$GITHUB_REF_NAME" = "$tag"; fi
file="ClassBadge-$version.zip"
mkdir ClassBadge
cp ClassBadge.toc Badges.lua Options.lua ClassBadge/
zip -X "$file" ClassBadge/*
unzip -t "$file"
[[ ${1:-} == publish ]] || exit 0

flags=()
kind=release
if [[ "$tag" == *-beta* ]]; then flags+=(--prerelease); kind=beta; fi
if draft=$(gh release view "$tag" --json isDraft -q .isDraft 2>lookup.err); then
  if [[ "$draft" == false ]]; then
    if [[ "$MARKET_ONLY" != true ]]; then
      echo "Already published $tag. Bump ClassBadge.toc for a new release." >> "$GITHUB_STEP_SUMMARY"
      exit 0
    fi
  else
    test "$MARKET_ONLY" = false
    gh release upload "$tag" "$file" --clobber
    gh release edit "$tag" --draft=false --target "$GITHUB_SHA" ${flags[@]+"${flags[@]}"}
  fi
else
  grep -Eiq 'release not found|HTTP 404' lookup.err || { cat lookup.err; exit 1; }
  test "$MARKET_ONLY" = false
  sed -n '/^\*\*Changelog\*\*$/,$p' CURSEFORGE.md | tail -n +2 > release-notes.md
  test -s release-notes.md
  gh release create "$tag" "$file" --target "$GITHUB_SHA" --title "$version" --notes-file release-notes.md ${flags[@]+"${flags[@]}"}
fi
# Use the published bytes even on a later manual retry.
gh release download "$tag" --pattern "$file" --dir published
unzip -t "published/$file"
for f in ClassBadge/*; do unzip -p "published/$file" "$f" | cmp - "$f"; done
echo "GitHub release $tag verified." >> "$GITHUB_STEP_SUMMARY"
echo "PACKAGE=published/$file" >> "$GITHUB_ENV"
echo "LABEL=$version" >> "$GITHUB_ENV"
echo "KIND=$kind" >> "$GITHUB_ENV"
echo 'upload=true' >> "$GITHUB_OUTPUT"
