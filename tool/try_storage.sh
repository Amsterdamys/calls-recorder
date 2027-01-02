#!/bin/bash
# Tries tool/storage.sh without AWS: a stand-in for the aws command keeps the "bucket" in a folder,
# and a small server gives that folder out the way the bucket's public address does. A throwaway
# key and code are used; nothing of the owner's is read or changed.
#
#   tool/try_storage.sh          runs every step and says PASS or FAIL for each
#   tool/try_storage.sh --keep   the same, and leaves the folder and the server for a look (it prints where)
#
# It proves the script's own steps and that the apps' code opens what it uploads. It does not prove
# how AWS itself answers: the first real publish does.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
work="$(mktemp -d)"
keep=no; [ "${1:-}" = "--keep" ] && keep=yes
server=
done_() {
  if [ $keep = yes ]; then echo "Left in $work; the server is process $server."; return; fi
  if [ -n "$server" ]; then kill "$server" 2>/dev/null || true; wait "$server" 2>/dev/null || true; fi
  rm -rf "$work"
}
trap done_ EXIT

mkdir -p "$work/bin" "$work/s3" "$work/dist"
# --- the stand-in for aws: only what tool/storage.sh asks for ---
cat > "$work/bin/aws" <<'EOF'
#!/bin/bash
set -euo pipefail
s3="$FAKE_S3"
args=()
while [ $# -gt 0 ]; do
  case "$1" in
    --profile|--region) shift 2 ;;
    *) args+=("$1"); shift ;;
  esac
done
set -- "${args[@]}"
opt() { local name="$1"; shift; while [ $# -gt 0 ]; do [ "$1" = "$name" ] && { echo "$2"; return; }; shift; done; }
path() { echo "$s3/${1#s3://}"; }
case "$1 $2" in
  "sts get-caller-identity")
    [ -z "${FAKE_NO_CREDENTIALS:-}" ] || { echo "Unable to locate credentials. You can configure credentials by running \"aws configure\"." >&2; exit 253; }
    [ -z "${AWS_PROFILE:-}${AWS_ACCESS_KEY_ID:-}" ] || echo "the shell's AWS settings reached aws" >> "$FAKE_S3/../leaks"
    echo "${FAKE_ACCOUNT:-000000000000}" ;;
  "s3api head-bucket")
    [ -d "$s3/$(opt --bucket "$@")" ] || { echo "An error occurred (404) when calling the HeadBucket operation: Not Found" >&2; exit 254; } ;;
  "s3api create-bucket") mkdir -p "$s3/$(opt --bucket "$@")"; echo "{}" ;;
  "s3api put-public-access-block") : ;;
  "s3api get-bucket-policy")
    cat "$s3/$(opt --bucket "$@").policy" 2>/dev/null || { echo "An error occurred (NoSuchBucketPolicy)" >&2; exit 254; } ;;
  "s3api put-bucket-policy")
    [ -z "${FAKE_NO_PUBLIC:-}" ] || { echo "An error occurred (AccessDenied) when calling the PutBucketPolicy operation: public policies are blocked by the BlockPublicPolicy setting" >&2; exit 254; }
    opt --policy "$@" > "$s3/$(opt --bucket "$@").policy" ;;
  "s3api list-objects-v2")
    dir="$s3/$(opt --bucket "$@")"
    found="$(cd "$dir" && find . -type f | sed 's#^\./##' | grep "^$(opt --prefix "$@")" | tr '\n' '\t' || true)"
    [ -n "$found" ] && printf '%s\n' "${found%$'\t'}" || echo None ;;
  "s3 cp")
    from="$3"; to="$4"
    [[ "$from" == s3://* ]] && from="$(path "$from")"
    [[ "$to" == s3://* ]] && to="$(path "$to")"
    [ -f "$from" ] || { echo "fatal error: An error occurred (404) when calling the HeadObject operation: Key does not exist" >&2; exit 1; }
    mkdir -p "$(dirname "$to")"; cp "$from" "$to" ;;
  "s3 rm")
    target="$(path "$3")"
    if [ "${4:-}" = "--recursive" ]; then rm -rf "$target"; else rm -f "$target"; fi
    find "$s3" -mindepth 2 -type d -empty -delete 2>/dev/null || true ;;
  *) echo "the stand-in for aws does not know: $*" >&2; exit 2 ;;
esac
EOF
chmod +x "$work/bin/aws"

port="$(python3 -I -c 'import socket; s=socket.socket(); s.bind(("127.0.0.1",0)); print(s.getsockname()[1])')"
bucket=try-bucket
mkdir -p "$work/s3"
# The public address: only what is in the bucket's folder, and only once the bucket is there.
(cd "$work/s3" && exec python3 -I -m http.server "$port" --bind 127.0.0.1 >/dev/null 2>&1) &
server=$!
place="http://127.0.0.1:$port/$bucket/"

tool() { (cd "$root/app" && dart run tool/update_file.dart "$@" 2>/dev/null); }
public="$(tool key "--key=$work/key" | tail -1 | tr -d ' ')"
tool code "--code=$work/code" >/dev/null

export PATH="$work/bin:$PATH" FAKE_S3="$work/s3"
export CR_AWS_BUCKET="$bucket" CR_AWS_REGION=eu-north-1 CR_UPDATE_CODE_FILE="$work/code"
export CR_AWS_ACCOUNT_FILE="$work/account"
export CR_UPDATE_TOOL_OPTIONS="--trust=$public --place=$place"
# No waiting for AWS to take a setting: the stand-in takes it at once.
export CR_STORAGE_PAUSE=0

failed=0
pass() { echo "PASS  $1"; }
fail() { echo "FAIL  $1"; failed=1; }
check() { local what="$1"; shift; if "$@" >/dev/null 2>&1; then pass "$what"; else fail "$what"; fi; }
refuse() { local what="$1"; shift; if "$@" >/dev/null 2>&1; then fail "$what"; else pass "$what"; fi; }

# A release of the given version in $work/dist, as tool/release.sh leaves one.
release() {
  echo "the app, version $1" > "$work/dist/CallRecorder.apk"
  tool sign "$work/dist" "--key=$work/key" "--trust=$public" "--version=$1" --news=none >/dev/null
  tool seal "$work/dist" "--code=$work/code" "--trust=$public" >/dev/null
}
at() { tool where "--code=$1" "--of=$2" "--place=$place" | sed -n "s/^$3=//p"; }
there() { [ -f "$work/s3/$bucket/$1" ]; }
files() { find "$work/s3/$bucket" -type f | wc -l | tr -d ' '; }

release 1.8.0+21
FAKE_NO_CREDENTIALS=1 refuse "without credentials nothing is published, and the script says how to give them" "$root/tool/storage.sh" publish "$work/dist"
said="$(FAKE_NO_CREDENTIALS=1 "$root/tool/storage.sh" publish "$work/dist" 2>&1 || true)"
grep -q "aws configure --profile app-updates" <<<"$said" && pass "  it names the command" || fail "  it names the command"
[ ! -d "$work/s3/$bucket" ] && pass "  no bucket was made" || fail "  no bucket was made"

# Only the account the owner confirmed: nothing is asked of any other, and of none before the confirmation.
refuse "before the owner confirmed an account nothing is published" "$root/tool/storage.sh" publish "$work/dist"
said="$("$root/tool/storage.sh" publish "$work/dist" 2>&1 || true)"
grep -q "tool/storage.sh trust" <<<"$said" && pass "  it names the owner's step" || fail "  it names the owner's step"
refuse "  that step cannot be taken by a script" "$root/tool/storage.sh" trust </dev/null
[ ! -f "$work/account" ] && pass "  and it saved nothing" || fail "  and it saved nothing"
echo 000000000000 > "$work/account"
FAKE_ACCOUNT=111111111111 refuse "a key of another account than the confirmed one stops everything" "$root/tool/storage.sh" publish "$work/dist"
said="$(FAKE_ACCOUNT=111111111111 "$root/tool/storage.sh" ensure 2>&1 || true)"
grep -q "111111111111" <<<"$said" && pass "  it says which account the key is of" || fail "  it says which account the key is of"
[ ! -d "$work/s3/$bucket" ] && pass "  no bucket was made" || fail "  no bucket was made"

FAKE_NO_PUBLIC=1 refuse "an account that forbids public reading stops the publish with the reason" "$root/tool/storage.sh" publish "$work/dist"
[ "$(files)" = 0 ] && pass "  nothing was uploaded" || fail "  nothing was uploaded"

# A sealed file made for another code (a stale dist/ after the code changed) must not reach the apps.
tool code "--code=$work/other-code" >/dev/null
cp "$work/dist/update.sealed" "$work/good.sealed"; cp "$work/dist/update.locked" "$work/good.locked"
tool seal "$work/dist" "--code=$work/other-code" "--trust=$public" >/dev/null
refuse "a sealed file that does not open with the code there is stops the publish" "$root/tool/storage.sh" publish "$work/dist"
[ "$(files)" = 0 ] && pass "  nothing was uploaded" || fail "  nothing was uploaded"
cp "$work/good.sealed" "$work/dist/update.sealed"
refuse "an app file that was locked for another code stops the publish" "$root/tool/storage.sh" publish "$work/dist"
[ "$(files)" = 0 ] && pass "  nothing was uploaded" || fail "  nothing was uploaded"
cp "$work/good.locked" "$work/dist/update.locked"

# As tool/release.sh calls it: from the repository's folder, with the folder's name alone.
here="$PWD"; cd "$work"
check "the first publish makes the bucket and puts both files at their calculated addresses" "$root/tool/storage.sh" publish dist
cd "$here"
check "  the app file is at its address, under a name that says nothing" there "$(at "$work/code" 1.8.0 file)"
[[ "$(at "$work/code" 1.8.0 file)" =~ ^[0-9a-f]{32}/[0-9a-f]{32}$ ]] && pass "  that name is two calculated sums" || fail "  that name is two calculated sums"
grep -raq "the app, version" "$work/s3/$bucket" && fail "  it is locked: nothing in the storage reads as the app" || pass "  it is locked: nothing in the storage reads as the app"
check "  the sealed file is at its address" there "$(at "$work/code" 1.8.0 info)"
grep -q ReadByAddress "$work/s3/$bucket.policy" && pass "  the bucket lets files be read by address" || fail "  the bucket lets files be read by address"
grep -aq "version" "$work/s3/$bucket/$(at "$work/code" 1.8.0 info)" && fail "  the sealed file says nothing readable" || pass "  the sealed file says nothing readable"
check "a second run of the same publish changes nothing and succeeds" "$root/tool/storage.sh" publish "$work/dist"
[ "$(files)" = 2 ] && pass "  two files, as before" || fail "  two files, as before"

# Another app's files in the same bucket are never touched.
mkdir -p "$work/s3/$bucket/0123456789abcdef0123456789abcdef/aa" && echo other > "$work/s3/$bucket/0123456789abcdef0123456789abcdef/aa/Other.apk"

release 1.8.1+22
check "the next version is published beside the one before" "$root/tool/storage.sh" publish "$work/dist" 1.8.0
check "  the file of the version before is still there" there "$(at "$work/code" 1.8.0 file)"
release 1.8.2+23
check "the version after that is published" "$root/tool/storage.sh" publish "$work/dist" 1.8.1
refuse "  the file of the version before the last is gone" there "$(at "$work/code" 1.8.0 file)"
check "  the file of the last version stays" there "$(at "$work/code" 1.8.1 file)"
check "  the file of this version is there" there "$(at "$work/code" 1.8.2 file)"
check "  another app's file in the bucket was not touched" there 0123456789abcdef0123456789abcdef/aa/Other.apk

# A publish whose app file cannot be read back must not tell the apps of the version.
release 1.8.3+24
before="$(shasum "$work/s3/$bucket/$(at "$work/code" 1.8.3 info)")"
kill "$server"; wait "$server" 2>/dev/null || true
refuse "a publish whose app file cannot be read back stops" "$root/tool/storage.sh" publish "$work/dist" 1.8.2
[ "$(shasum "$work/s3/$bucket/$(at "$work/code" 1.8.3 info)")" = "$before" ] && pass "  the apps were not told of that version" || fail "  the apps were not told of that version"
(cd "$work/s3" && exec python3 -I -m http.server "$port" --bind 127.0.0.1 >/dev/null 2>&1) &
server=$!
sleep 1
check "running it again finishes it" "$root/tool/storage.sh" publish "$work/dist" 1.8.2

cp "$work/code" "$work/code.before"
oldfolder="$(at "$work/code.before" 1.8.3 folder)"
# What a change of the code that stopped half way left behind: a code that never became the code, with its folder.
tool code "--code=$work/code.next" >/dev/null
leftover="$(at "$work/code.next" 1.8.3 folder)"
mkdir -p "$work/s3/$bucket/$leftover/aa" && echo left > "$work/s3/$bucket/$leftover/aa/CallRecorder.apk"
check "a new code moves what is published to its new addresses" "$root/tool/storage.sh" recode
[ ! -d "$work/s3/$bucket/$leftover" ] && pass "  what an earlier try left behind is cleared" || fail "  what an earlier try left behind is cleared"
cmp -s "$work/code" "$work/code.before" && fail "  the code is another one" || pass "  the code is another one"
cmp -s "$work/code.old" "$work/code.before" && pass "  the code before is kept beside it" || fail "  the code before is kept beside it"
[ ! -d "$work/s3/$bucket/$oldfolder" ] && pass "  nothing is left at the old addresses" || fail "  nothing is left at the old addresses"
check "  the app file is at its new address" there "$(at "$work/code" 1.8.3 file)"
check "  the sealed file is at its new address and opens with the new code" tool unseal "$work/s3/$bucket/$(at "$work/code" 1.8.3 info)" "$work/opened" "--code=$work/code" "--trust=$public"
check "  the app file unlocks with the new code" tool unlock "$work/s3/$bucket/$(at "$work/code" 1.8.3 file)" "$work/opened" "--code=$work/code" "--trust=$public"
grep -q "the app, version 1.8.3" "$work/opened/CallRecorder.apk" 2>/dev/null && pass "  to the app file of that version" || fail "  to the app file of that version"
tool unseal "$work/s3/$bucket/$(at "$work/code" 1.8.3 info)" "$work/opened3" "--code=$work/code" "--trust=$public" >/dev/null
refuse "  and not with the code before" tool unlock "$work/s3/$bucket/$(at "$work/code" 1.8.3 file)" "$work/opened3" "--code=$work/code.before" "--trust=$public"
refuse "  it does not open with the code before" tool unseal "$work/s3/$bucket/$(at "$work/code" 1.8.3 info)" "$work/opened2" "--code=$work/code.before" "--trust=$public"
check "  another app's file in the bucket was not touched" there 0123456789abcdef0123456789abcdef/aa/Other.apk
AWS_PROFILE=default AWS_ACCESS_KEY_ID=AKIAOTHER check "a shell that names another profile or key changes nothing" "$root/tool/storage.sh" ensure
[ ! -f "$work/leaks" ] && pass "  the aws command never saw them" || fail "  the aws command never saw them"
grep -raq "the app, version" "$work/s3/$bucket" && fail "nothing in the storage reads as the app, after all of that" || pass "nothing in the storage reads as the app, after all of that"

[ $failed = 0 ] && echo "All steps passed." || { echo "Some steps failed."; exit 1; }
