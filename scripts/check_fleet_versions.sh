#!/bin/bash
set -e
# Fleet version parity check (spec 1205 FR-11 / US5).
#
# Fails — naming the offending member — unless:
#   1. every federated member's pubspec version equals the fleet version,
#   2. the in-family dependency constraints (including the family `zuraffa_core`
#      constraint in the app package) are plain hosted constraints at
#      ^<fleet version> (no `hosted:` url: pub.dev rejects one),
#   3. the root README's install guide shows the pub.dev-hosted family at the
#      fleet version.
#
# Releases only ever move versions via the fleet mono bump
# (`../zuraffa/scripts/update_fleet.sh`), so any drift here means a member
# was touched outside the family — never publish out of family (PUBLISH.md).

GREEN='\033[0;32m'; RED='\033[0;31m'; NC='\033[0m'

ROOT_DIR="$(cd "$(dirname "$0")/.." >/dev/null 2>&1; pwd -P)"
cd "$ROOT_DIR"

MEMBERS="zuraffa_permissions zuraffa_permissions_platform_interface zuraffa_permissions_android zuraffa_permissions_ios zuraffa_permissions_macos"

fail() { echo -e "${RED}fleet parity FAIL: $1${NC}"; exit 1; }

version_of() { grep '^version:' "packages/$1/pubspec.yaml" | sed 's/version: //' | tr -d '[:space:]'; }

VERSION="$(version_of zuraffa_permissions)"
[ -n "$VERSION" ] || fail "cannot read the fleet version from packages/zuraffa_permissions/pubspec.yaml"

for member in $MEMBERS; do
    v="$(version_of "$member")"
    [ "$v" = "$VERSION" ] || fail "member $member is at $v, fleet is at $VERSION — mono versions must agree"
done

# A fleet dependency is declared as a block so it resolves from the fleet
# registry (CI resolves the same registry the fleet publishes to):
#   <dep>:
#     hosted: https://pub.zuzu.dev
#     version: ^<fleet version>
dep_field() { # <pubspec> <dep> <field>
    awk -v dep="$2" -v field="$3" '
        $0 == "  " dep ":" { inblk = 1; next }
        inblk && /^  [^ ]/ { inblk = 0 }
        inblk && index($0, "    " field ": ") == 1 { print substr($0, length("    " field ": ") + 1); exit }
    ' "$1"
}

check_pub_dev_dep() { # <pubspec> <dep>
    local pubspec="$1" dep="$2" hosted version
    hosted="$(dep_field "$pubspec" "$dep" hosted)"
    version="$(dep_field "$pubspec" "$dep" version)"
    [ -z "$hosted" ] \
        || fail "$pubspec pins $dep to a non-default registry (hosted: '$hosted') — pub.dev rejects an explicit dependency url"
    [ "$version" = "^$VERSION" ] \
        || fail "$pubspec constrains $dep at '${version:-none}', expected ^$VERSION"
}

# zuraffa_core is the kernel: it is versioned on its own release line, not
# with this family, so parity means LOCKSTEP across every member (the same
# plain hosted constraint everywhere) instead of equality with the family
# version (issue #25).
CORE_VERSION="$(dep_field packages/zuraffa_permissions/pubspec.yaml zuraffa_core version)"
[ -n "$CORE_VERSION" ] || fail "packages/zuraffa_permissions/pubspec.yaml declares no zuraffa_core version"
for pubspec in packages/*/pubspec.yaml; do
    hosted="$(dep_field "$pubspec" zuraffa_core hosted)"
    version="$(dep_field "$pubspec" zuraffa_core version)"
    [ -z "$hosted" ] \
        || fail "$pubspec pins zuraffa_core to a non-default registry (hosted: '$hosted') — pub.dev rejects an explicit dependency url"
    [ "$version" = "$CORE_VERSION" ] \
        || fail "$pubspec constrains zuraffa_core at '${version:-none}', expected $CORE_VERSION — the family resolves one kernel in lockstep"
done

for member in zuraffa_permissions_platform_interface zuraffa_permissions_android zuraffa_permissions_ios zuraffa_permissions_macos; do
    check_pub_dev_dep "packages/$member/pubspec.yaml" zuraffa_permissions
done

for member in zuraffa_permissions_android zuraffa_permissions_ios zuraffa_permissions_macos; do
    check_pub_dev_dep "packages/$member/pubspec.yaml" zuraffa_permissions_platform_interface
done

grep -q "hosted: https://pub.zuzu.dev" README.md \
    && fail "README install guide still points at the fleet registry (hosted: https://pub.zuzu.dev) — the family publishes to pub.dev now"

grep -q "\^$VERSION" README.md \
    || fail "README install guide does not show the fleet version (^$VERSION) — update it in the same change as any version bump (PUBLISH.md)"

echo -e "${GREEN}fleet parity OK: all members at $VERSION, family constraints on pub.dev and pinned at ^$VERSION, README install guide matches${NC}"
