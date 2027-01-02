#!/bin/bash
# The storage of the updates that are not public: one S3 bucket for all the owner's apps, in which
# every app has a folder with a calculated name (app/lib/update_place.dart, RELEASING.md).
# Files are read by exact address by anybody; nobody can list. Both files of a release are bytes that
# say nothing without the update code: the sealed file that names the version, and the locked app file.
#
#   tool/storage.sh ensure              checks the credentials and the bucket, and makes the bucket when it is not there
#   tool/storage.sh publish DIST [PREVIOUS]
#                                       puts DIST/update.locked (the app file, locked) and DIST/update.sealed where
#                                       the apps with the code look, and deletes the app files older than PREVIOUS ("1.7.1")
#   tool/storage.sh recode              a new update code: locks what is published anew, at the new addresses
#   tool/storage.sh trust               the owner's step, once, in a terminal: confirms the AWS account
#
# Only this app's folder is read, written and deleted: another app in the same bucket is never touched.
#
# Only one AWS account is ever used. The credentials are the AWS profile "app-updates" and no other:
#   aws configure --profile app-updates
# No setting names another profile, the shell's AWS_* variables are dropped, and before any call to
# the storage the account the key belongs to must be the one the owner confirmed with "trust".
#
# To try it without AWS (tool/try_storage.sh): CR_UPDATE_TOOL_OPTIONS gives the tool another code, key and
# place; CR_AWS_BUCKET and CR_AWS_REGION name the bucket when the place is no S3 address.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
profile=app-updates
# What the shell says about AWS (another profile, another key) does not count here.
for name in $(compgen -e | grep '^AWS_' || true); do unset "$name"; done
# The number of the one AWS account the owner confirmed. Another file only in the try-out.
accountfile="${CR_AWS_ACCOUNT_FILE:-$HOME/.config/call-recorder/aws-account}"
known=no
codefile="${CR_UPDATE_CODE_FILE:-$HOME/.config/call-recorder/update-code}"
apk=CallRecorder.apk
locked=update.locked

# A folder for what is fetched back; gone when the script ends.
tmp=
trap '[ -z "$tmp" ] || rm -rf "$tmp"' EXIT

say() { echo "$*" >&2; }
die() { say "$*"; exit 1; }

# The release tool, with the code file and whatever a try-out adds.
tool() {
  local command="$1"; shift
  # shellcheck disable=SC2086
  (cd "$root/app" && dart run tool/update_file.dart "$command" "$@" ${CR_UPDATE_TOOL_OPTIONS:-})
}

# One value ("folder") of what the tool printed ("folder=…").
val() { sed -n "s/^$1=//p" <<<"$2" | head -1; }

# Where this release goes, for the code in the file $1 and the version $2 (the pubspec's when empty).
where() {
  local code="$1" of="${2:-}"
  tool where "--code=$code" ${of:+"--of=$of"}
}

# Every call to the storage goes through here, and none before the account is checked.
aws_() {
  [ $known = yes ] || die "No call to AWS before the account is checked."
  aws --profile "$profile" --region "$region" "$@"
}

# The number of the AWS account the profile's key belongs to. The one call made before the check.
who() { aws --profile "$profile" --region "${region:-us-east-1}" sts get-caller-identity --query Account --output text; }

# Says how to give credentials, with what AWS answered ($1), and stops.
nokey() {
  say "No working AWS credentials for the profile \"$profile\"."
  say "Give them once:  aws configure --profile $profile"
  say "AWS said: $(tail -1 <<<"$1")"
  exit 1
}

# Stops unless $1 is an account's number and the profile's key is the profile's own.
own() {
  local is="$1" key
  [[ "$is" =~ ^[0-9]{12}$ ]] || die "AWS did not say which account the profile \"$profile\" belongs to. Nothing was done."
  # A key that is written twice in the credentials file is another profile's key, pasted into this one.
  key="$(aws configure get aws_access_key_id --profile "$profile" 2>/dev/null || true)"
  if [ -n "$key" ] && [ -f "$HOME/.aws/credentials" ] && [ "$(grep -c -F -- "$key" "$HOME/.aws/credentials")" -gt 1 ]; then
    die "The key of the profile \"$profile\" is also the key of another profile on this computer. Nothing was done. Make a key of your own account for it:  aws configure --profile $profile"
  fi
}

# Stops unless the profile's key belongs to the one account the owner confirmed.
account() {
  local is="$1" want
  own "$is"
  if [ ! -f "$accountfile" ]; then
    say "The AWS account for the updates is not confirmed yet, so nothing was done."
    say "Confirm it once yourself, in a terminal:  tool/storage.sh trust"
    exit 1
  fi
  want="$(tr -dc 0-9 < "$accountfile")"
  [ "$is" = "$want" ] ||
    die "The profile \"$profile\" holds a key of AWS account $is, and the confirmed account is $want. Nothing was done."
  known=yes
}

# The owner's step: they type their account's number, and it must be the one the key belongs to.
trust() {
  [ -t 0 ] && [ -t 1 ] || die "This is the owner's own step: run  tool/storage.sh trust  yourself, in a terminal."
  local is typed
  is="$(who 2>&1)" || nokey "$is"
  own "$is"
  echo "Type the 12-digit number of the AWS account the updates go to"
  echo "(AWS console of that account, the menu with your name at the top right):"
  read -r typed || die "Nothing was typed. Nothing was saved."
  typed="$(tr -dc 0-9 <<<"$typed")"
  [ "$typed" = "$is" ] ||
    die "The key in the profile \"$profile\" belongs to another account than the one you typed. Nothing was saved. Put a key of your own account there:  aws configure --profile $profile"
  mkdir -p "$(dirname "$accountfile")"
  printf '%s\n' "$is" > "$accountfile"
  chmod 600 "$accountfile"
  echo "Confirmed. The scripts work with AWS account $is and refuse every other."
}

# Sets $bucket, $region and $place from the place that is built into the app.
storage() {
  local at="$1"
  place="$(val place "$at")"
  bucket="${CR_AWS_BUCKET:-$(val bucket "$at")}"
  region="${CR_AWS_REGION:-$(val region "$at")}"
  [ -n "$bucket" ] && [ -n "$region" ] || die "The place built into the app ($place) is no S3 address."
}

ensure() {
  command -v aws >/dev/null || die "The aws command is not installed."
  local out
  out="$(who 2>&1)" || nokey "$out"
  account "$out"
  if out="$(aws_ s3api head-bucket --bucket "$bucket" 2>&1)"; then
    # There already. Made readable by address when an earlier run stopped before that. Credentials
    # that may not read the policy are taken to have it: the publish reads every file back anyway.
    if out="$(aws_ s3api get-bucket-policy --bucket "$bucket" 2>&1)"; then
      grep -q ReadByAddress <<<"$out" || readable
    else
      case "$out" in *NoSuchBucketPolicy*) readable ;; esac
    fi
    return 0
  fi
  case "$out" in
    *404*|*"Not Found"*|*NoSuchBucket*) ;;
    *403*|*Forbidden*|*AccessDenied*)
      die "The bucket \"$bucket\" belongs to another account, or these credentials may not use it. AWS said: $(tail -1 <<<"$out")" ;;
    *) die "The bucket \"$bucket\" cannot be checked. AWS said: $(tail -1 <<<"$out")" ;;
  esac
  say "Making the bucket \"$bucket\" in $region: files readable by exact address, no listing."
  if [ "$region" = us-east-1 ]; then
    aws_ s3api create-bucket --bucket "$bucket" >/dev/null
  else
    aws_ s3api create-bucket --bucket "$bucket" --create-bucket-configuration "LocationConstraint=$region" >/dev/null
  fi
  readable
}

# Lets anybody read one file by its exact address, and nobody list or write.
readable() {
  local out try ok=no
  aws_ s3api put-public-access-block --bucket "$bucket" \
    --public-access-block-configuration "BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=false,RestrictPublicBuckets=false" >/dev/null
  # The setting above takes a moment to count: the policy is tried a few times before it is given up.
  for try in 1 2 3 4 5 6; do
    if out="$(aws_ s3api put-bucket-policy --bucket "$bucket" --policy \
      "{\"Version\":\"2012-10-17\",\"Statement\":[{\"Sid\":\"ReadByAddress\",\"Effect\":\"Allow\",\"Principal\":\"*\",\"Action\":\"s3:GetObject\",\"Resource\":\"arn:aws:s3:::$bucket/*\"}]}" 2>&1)"; then
      ok=yes; break
    fi
    sleep "${CR_STORAGE_PAUSE:-5}"
  done
  if [ $ok = no ]; then
    say "The bucket cannot be made readable by address."
    say "Most likely this AWS account, or the organisation it belongs to, forbids public reading"
    say "(\"Block Public Access\" in the account's S3 settings). The apps could not fetch anything from it."
    say "AWS said: $(tail -1 <<<"$out")"
    exit 1
  fi
}

put() { aws_ s3 cp "$1" "s3://$bucket/$2" --content-type "$3" --cache-control "$4" --only-show-errors; }

# What is at the public address $1, into the file $2. Tried for a short while: a new file takes a moment.
fetch() {
  local try
  for try in 1 2 3 4 5; do
    curl -fsS --max-time 300 -o "$2" "$1" 2>/dev/null && return 0
    sleep "$try"
  done
  return 1
}

sum() { shasum -a 256 "$1" | cut -d' ' -f1; }

# Puts the locked app file $1 at the path $2 and the sealed file $3 at the path $4; reads both back the
# way the apps do before it is content. The sealed file goes last: the apps hear of a version only when
# its file can be downloaded.
upload() {
  local file="$1" fileat="$2" sealed="$3" infoat="$4" version="$5" code="$6" tmp="$7" about
  put "$file" "$fileat" application/octet-stream "public, max-age=3600"
  fetch "$place$fileat" "$tmp/back.locked" || die "The locked app file cannot be read at its address. Nothing was told to the apps."
  [ "$(sum "$tmp/back.locked")" = "$(sum "$file")" ] || die "The locked app file at its address is not the one that was made. Nothing was told to the apps."
  put "$sealed" "$infoat" application/octet-stream "no-cache"
  # Asked with the code the apps run: the sealed file is found, opens, is the owner's, and the app file
  # it names comes from the address the app calculates and unlocks to what was signed.
  about="$(tool look "--code=$code")" || die "An app with the code cannot read this release from the storage: $(tr '\n' ' ' <<<"${about:-no answer}")"
  [ "$(val version "$about")" = "$version" ] && [ "$(val fetched "$about")" = yes ] ||
    die "An app with the code finds something else than version $version in the storage: $(tr '\n' ' ' <<<"$about")"
}

# Deletes in this app's folder $1 every file but the ones named after it.
tidy() {
  local folder="$1" key; shift
  [[ "$folder" =~ ^[0-9a-f]{32}$ ]] || die "Not an app's folder: $folder"
  aws_ s3api list-objects-v2 --bucket "$bucket" --prefix "$folder/" --query 'Contents[].Key' --output text | tr '\t' '\n' |
    while read -r key; do
      [ -n "$key" ] && [ "$key" != None ] || continue
      local kept=no keep
      for keep in "$@"; do [ "$key" = "$keep" ] && kept=yes; done
      [ $kept = yes ] || aws_ s3 rm "s3://$bucket/$key" --only-show-errors
    done
}

publish() {
  local dist previous="${2:-}" at before version about
  # Whole: the tool runs in another folder than the caller.
  dist="$(cd "$1" 2>/dev/null && pwd)" || die "No such folder: $1"
  [ -f "$dist/$apk" ] && [ -f "$dist/update.sealed" ] && [ -f "$dist/$locked" ] ||
    die "No $apk, update.sealed and $locked in $dist. Run tool/release.sh first."
  at="$(where "$codefile")"
  storage "$at"
  ensure
  tmp="$(mktemp -d)"
  # Before anything is uploaded: the sealed file opens with the code there is now and is the owner's,
  # and the locked file unlocks with that code to the app file it names.
  about="$(tool unseal "$dist/update.sealed" "$tmp/own" "--code=$codefile")" ||
    die "$dist/update.sealed does not open with the update code there is now. Run tool/release.sh again. Nothing was uploaded."
  version="$(val version "$about")"
  [ -n "$version" ] || die "$dist/update.sealed names no version. Nothing was uploaded."
  [ "$(val sha256 "$about")" = "$(sum "$dist/$apk")" ] || die "$dist/update.sealed is about another file than $dist/$apk. Run tool/release.sh again. Nothing was uploaded."
  tool unlock "$dist/$locked" "$tmp/own" "--code=$codefile" >/dev/null ||
    die "$dist/$locked does not unlock with the update code there is now to the app file of version $version. Run tool/release.sh again. Nothing was uploaded."
  rm -f "$tmp/own/$apk"
  at="$(where "$codefile" "$version")"
  upload "$dist/$locked" "$(val file "$at")" "$dist/update.sealed" "$(val info "$at")" "$version" "$codefile" "$tmp"
  local keep=("$(val info "$at")" "$(val file "$at")")
  if [ -n "$previous" ] && [ "$previous" != "$version" ]; then
    before="$(where "$codefile" "$previous")"
    keep+=("$(val file "$before")")
  fi
  tidy "$(val folder "$at")" "${keep[@]}"
  echo "Version $version is in the storage, locked. The apps with the code offer it within about two hours of use."
  echo "A new person gets the app file itself from you, $dist/$apk, and the code from $codefile."
}

recode() {
  local old new next="$codefile.next" about version
  [ -f "$codefile" ] || die "There is no update code yet. The first tool/release.sh --publish makes one."
  old="$(where "$codefile")"
  storage "$old"
  ensure
  tmp="$(mktemp -d)"
  # What an earlier run that stopped half way left in the storage is cleared first: the folder of a
  # code that never became the code, and the folder of the code before this one.
  local stale left
  for stale in "$next" "$codefile.old"; do
    [ -f "$stale" ] || continue
    # A file that holds no code (a run that was stopped while it wrote one) names no folder to clear.
    left="$(where "$stale" 2>/dev/null)" || continue
    left="$(val folder "$left")"
    if [[ "$left" =~ ^[0-9a-f]{32}$ ]] && [ "$left" != "$(val folder "$old")" ]; then
      aws_ s3 rm "s3://$bucket/$left/" --recursive --only-show-errors
    fi
  done
  aws_ s3 cp "s3://$bucket/$(val info "$old")" "$tmp/now.sealed" --only-show-errors ||
    die "Nothing is published for the code there is: there is nothing to move. Nothing was changed."
  about="$(tool unseal "$tmp/now.sealed" "$tmp/now" "--code=$codefile")"
  version="$(val version "$about")"
  old="$(where "$codefile" "$version")"
  # The app file is unlocked with the code there is and locked anew for the next one.
  aws_ s3 cp "s3://$bucket/$(val file "$old")" "$tmp/now.locked" --only-show-errors ||
    die "The app file of version $version is not in the storage. Nothing was changed."
  tool unlock "$tmp/now.locked" "$tmp/now" "--code=$codefile" >/dev/null ||
    die "The app file of version $version in the storage does not unlock with the code there is. Nothing was changed."
  # The new code becomes the code only when everything is at its new addresses.
  rm -f "$next"
  tool code "--code=$next" >/dev/null
  new="$(where "$next" "$version")"
  tool seal "$tmp/now" "--code=$next" >/dev/null
  upload "$tmp/now/$locked" "$(val file "$new")" "$tmp/now/update.sealed" "$(val info "$new")" "$version" "$next" "$tmp"
  cp -p "$codefile" "$codefile.old"
  mv "$next" "$codefile"
  [[ "$(val folder "$old")" =~ ^[0-9a-f]{32}$ ]] || die "Not an app's folder."
  aws_ s3 rm "s3://$bucket/$(val folder "$old")/" --recursive --only-show-errors ||
    say "The old addresses could not be deleted now. The next tool/release.sh --new-code clears them; until then an app with the old code still finds version $version there."
  echo "There is a new update code in $codefile (the one before: $codefile.old)."
  echo "Version $version is locked anew at its new addresses; the old ones are gone."
  echo "Send the new code to the people who stay."
}

case "${1:-}" in
  ensure) at="$(where "$codefile")"; storage "$at"; ensure; echo "The bucket \"$bucket\" is there, and the credentials are those of the confirmed account." ;;
  publish) [ $# -ge 2 ] || die "usage: tool/storage.sh publish DIST [PREVIOUS]"; publish "$2" "${3:-}" ;;
  recode) recode ;;
  trust) trust ;;
  *) die "usage: tool/storage.sh ensure | publish DIST [PREVIOUS] | recode | trust" ;;
esac
