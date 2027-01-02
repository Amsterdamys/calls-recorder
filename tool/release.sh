#!/bin/bash
# Makes a release of Call Recorder, and publishes it when asked to. RELEASING.md explains it.
#
#   tool/release.sh             builds dist/CallRecorder.apk, update.json, update.json.sig, update.sealed and update.locked, and checks them
#   tool/release.sh --publish   the same, then publishes both ways: to the storage for the apps with the update code
#                               (tool/storage.sh) and as a GitHub release for the others. Every installed app offers it
#   tool/release.sh --new-code  builds nothing: replaces the update code and moves what is published to its new addresses
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"
# The certificate of the key the installed apps are signed with. Android updates an app only with a file signed by the same key.
cert=69555aaf0c6f56fcf7edd9939e2493ee381672381a76814ab953d0de7d131650
version="$(sed -n 's/^version: *\([0-9.]*\)+[0-9]*$/\1/p' app/pubspec.yaml)"
build="$(sed -n 's/^version: *[0-9.]*+\([0-9]*\)$/\1/p' app/pubspec.yaml)"
tag="v$version"
publish=no; [ "${1:-}" = "--publish" ] && publish=yes
codefile="$HOME/.config/call-recorder/update-code"

if [ "${1:-}" = "--new-code" ]; then
  exec tool/storage.sh recode
fi

if [ $publish = yes ]; then
  [ -z "$(git status --porcelain --untracked-files=no)" ] || { echo "There are changes that are not committed." >&2; exit 1; }
  git fetch -q origin
  [ "$(git rev-parse HEAD)" = "$(git rev-parse origin/main)" ] || { echo "This is not what is on GitHub's main. Push first." >&2; exit 1; }
  # The update code is made with the first release; the people who get the app get it too.
  if [ ! -f "$codefile" ]; then
    (cd app && dart run tool/update_file.dart code)
  fi
  # Before anything is built: the credentials work and the bucket is there.
  tool/storage.sh ensure
fi

(cd app && flutter build apk --release --target-platform android-arm64)
mkdir -p dist
cp app/build/app/outputs/flutter-apk/app-release.apk dist/CallRecorder.apk

tools="$(ls -d "$HOME"/Library/Android/sdk/build-tools/* | sort -V | tail -1)"
export JAVA_HOME="${JAVA_HOME:-/opt/homebrew/opt/openjdk@21/libexec/openjdk.jdk/Contents/Home}"
signed="$("$tools/apksigner" verify --print-certs dist/CallRecorder.apk | sed -n 's/.*certificate SHA-256 digest: //p' | head -1)"
[ "$signed" = "$cert" ] || { echo "The app is signed with another key: nobody could update to it." >&2; exit 1; }
# Read whole first: a pipe that grep leaves early counts as a failure here.
about="$("$tools/aapt2" dump badging dist/CallRecorder.apk)"
[[ "$about" == *"versionCode='$build' versionName='$version'"* ]] || { echo "The file is not version $version ($build)." >&2; exit 1; }

(cd app && dart run tool/update_file.dart sign ../dist)
rm -f dist/update.sealed dist/update.locked
if [ -f "$codefile" ]; then
  (cd app && dart run tool/update_file.dart seal ../dist)
else
  echo "There is no update code yet: update.sealed and update.locked are made with the first --publish."
fi
echo "Ready in dist/: version $version ($build)."
[ $publish = yes ] || exit 0

# The owner of the repository, whichever account gh uses otherwise.
repo="$(git remote get-url origin | sed 's#.*[:/]\([^/]*/[^/]*\)$#\1#; s#\.git$##')"
export GH_TOKEN="$(gh auth token -u "${repo%%/*}")"
notes="$(python3 -I -c 'import json,sys; print("\n".join("- "+l for l in json.load(open(sys.argv[1]))[sys.argv[2]]["en"]))' tool/whats_new.json "$version")"
# Every step can be run again: a publish that stopped half way is finished by running it once more.
git rev-parse -q --verify "refs/tags/$tag" >/dev/null || git tag "$tag"
git push -q origin "$tag"
# The storage first, its app file before the file that tells of it. The app files of the version
# before this one stay for somebody who is in the middle of a download.
previous="$(git tag --list 'v*' --sort=-v:refname | grep -vx "$tag" | head -1 | sed 's/^v//')"
tool/storage.sh publish dist "$previous"
# For the apps without a code, for as long as this way is kept (RELEASING.md).
if gh release view "$tag" --repo "$repo" >/dev/null 2>&1; then
  echo "The GitHub release $tag is there already."
else
  gh release create "$tag" dist/CallRecorder.apk dist/update.json dist/update.json.sig --repo "$repo" --verify-tag --title "Call Recorder $version" --notes "$notes"
fi
