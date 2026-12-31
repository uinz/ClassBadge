#!/usr/bin/env bash
# Exercise the release paths without any credentials or requests.
set -euo pipefail
root=$PWD
for test in tests/*.lua; do lua5.1 "$test"; done
scratch=$(mktemp -d)
cd "$scratch"
cp -r "$root/.github" .
cp "$root"/{ClassBadge.toc,Badges.lua,Options.lua,CURSEFORGE.md} .
export GITHUB_ENV=$PWD/env GITHUB_OUTPUT=$PWD/output GITHUB_STEP_SUMMARY=$PWD/summary
export GITHUB_WORKSPACE=$scratch
export GITHUB_SHA=test MARKET_ONLY=false CF_PROJECT=123 CF_TOKEN=fixture
export GITHUB_REF_TYPE=branch
gh() {
  case "$2" in
    view) if [[ -e ../published-tag ]]; then echo false; else echo 'release not found' >&2; return 1; fi ;;
    create)
      [[ "$*" == *"--title ${3#v} "* ]] || return 1
      if [[ $3 == v1.0.1 ]]; then
        [[ "$*" != *--prerelease* && "$4" == ClassBadge-1.0.1.zip ]] || return 1
      else
        [[ $3 == v1.1.0-beta.2 && "$*" == *--prerelease* ]] || return 1
      fi
      touch ../published-tag ;;
    download) mkdir published && cp "$5" published/ ;;
    *) return 1 ;;
  esac
}
curl() {
  case "${!#}" in
    */game/versions) echo '[{"id":1,"name":"1.60.1"},{"id":2,"name":"12.0.0"}]' ;;
    */123/upload-file) [[ "$*" == *'"displayName":"'"$LABEL"'"'* && "$*" == *'"gameVersions":[1]'* && "$*" == *'"releaseType":"'"$KIND"'"'* ]] && echo '{"id":456}' ;;
    *) return 1 ;;
  esac
}
export -f gh curl
mkdir invalid
for version in V1.0 1.0 01.0.1 1.0.01 1.0.1-beta.02; do
  sed "s/^## Version:.*/## Version: $version/" ClassBadge.toc > invalid/ClassBadge.toc
  if (cd invalid && bash ../.github/package.sh); then exit 1; fi
  test ! -d invalid/ClassBadge
done
sed 's/^## Version:.*/## Version: 1.1.0-beta.2/' ClassBadge.toc > fixture.toc
mv fixture.toc ClassBadge.toc
for mode in new existing retry; do
  mkdir "$mode"
  cp ClassBadge.toc *.lua CURSEFORGE.md "$mode/"
  cd "$mode"
  if [[ $mode == retry ]]; then export MARKET_ONLY=true; fi
  : > "$GITHUB_OUTPUT"
  bash ../.github/package.sh publish
  if [[ $mode == existing ]]; then
    test ! -s "$GITHUB_OUTPUT"
  else
    grep -qx 'upload=true' "$GITHUB_OUTPUT"
    grep -qxF 'LABEL=1.1.0-beta.2' "$GITHUB_ENV"
    export PACKAGE=published/ClassBadge-1.1.0-beta.2.zip KIND=beta LABEL='1.1.0-beta.2'
    test -s "$PACKAGE"
    bash ../.github/curseforge.sh
  fi
  cd ..
done
test "$(grep -c 'accepted file 456' "$GITHUB_STEP_SUMMARY")" = 2

# A stable release must not carry the prerelease flag or beta metadata.
mkdir stable
cp *.lua CURSEFORGE.md stable/
sed 's/^## Version:.*/## Version: 1.0.1/' ClassBadge.toc >stable/ClassBadge.toc
mv published-tag beta-tag
cd stable
export MARKET_ONLY=false
: > "$GITHUB_OUTPUT"
: > "$GITHUB_ENV"
bash ../.github/package.sh publish
grep -qx 'upload=true' "$GITHUB_OUTPUT"
grep -qx 'KIND=release' "$GITHUB_ENV"
grep -qx 'LABEL=1.0.1' "$GITHUB_ENV"
export PACKAGE=published/ClassBadge-1.0.1.zip KIND=release LABEL='1.0.1'
bash ../.github/curseforge.sh
test "$(grep -c 'accepted file 456' "$GITHUB_STEP_SUMMARY")" = 3
