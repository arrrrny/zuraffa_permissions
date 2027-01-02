#!/bin/bash
set -e
# Publishes all packages in dependency order (app package first: the
# federated adapters declare it as a hosted dependency).
# Needs flutter/dart on PATH.
#
# Every run first passes the fleet release gate on a pristine clone of the
# exact HEAD (run_release_gate); --gate-only runs that gate and exits without
# touching pub.dev.

GREEN='\033[0;32m'; BLUE='\033[0;34m'; RED='\033[0;31m'; NC='\033[0m'

PACKAGES_IN_ORDER=("zuraffa_permissions" "zuraffa_permissions_platform_interface" "zuraffa_permissions_android" "zuraffa_permissions_ios" "zuraffa_permissions_macos")
ROOT_DIR="$(cd "$(dirname "$0")/.." >/dev/null 2>&1; pwd -P)"

# Exact pub.dev membership: true only when the exact version string is one of
# the published versions. Never a substring/prefix match (dev.7 must not match
# dev.70 or dev-7) and never a regex dot wildcard.
is_published() { # <package> <version>
    curl -fsS "https://pub.dev/api/packages/$1" \
        | jq -e --arg v "$2" '[.versions[].version] | index($v) != null' >/dev/null
}

# Fleet release gate: pristine clone of the exact HEAD, then the same steps CI
# runs. Any failure aborts before any publish (set -e).
run_release_gate() {
    local tmp
    tmp="$(mktemp -d)"
    trap 'rm -rf "$tmp"' EXIT
    local head
    head="$(git -C "$ROOT_DIR" rev-parse HEAD)"
    echo "== gate: pristine clone of $head =="
    git clone --quiet --no-local "$ROOT_DIR" "$tmp/repo"
    git -C "$tmp/repo" checkout --quiet "$head"

    echo "== gate: flutter pub get (clone root) =="
    (cd "$tmp/repo" && flutter pub get)

    echo "== gate: check_fleet_versions.sh =="
    bash "$tmp/repo/scripts/check_fleet_versions.sh"

    echo "== gate: dart format (5 package trees + tool) =="
    dart format --output=none --set-exit-if-changed \
        "$tmp/repo/packages/zuraffa_permissions" \
        "$tmp/repo/packages/zuraffa_permissions_platform_interface" \
        "$tmp/repo/packages/zuraffa_permissions_android" \
        "$tmp/repo/packages/zuraffa_permissions_ios" \
        "$tmp/repo/packages/zuraffa_permissions_macos" \
        "$tmp/repo/tool"

    echo "== gate: dart analyze --fatal-infos (root) =="
    (cd "$tmp/repo" && dart analyze --fatal-infos)

    echo "== gate: dart run tool/api_summary.dart --check =="
    (cd "$tmp/repo" && dart run tool/api_summary.dart --check)

    echo "== gate: member tests =="
    (cd "$tmp/repo/packages/zuraffa_permissions" && dart test -j 2)
    (cd "$tmp/repo/packages/zuraffa_permissions_platform_interface" && dart test -j 2)
    (cd "$tmp/repo/packages/zuraffa_permissions_android" && flutter test --concurrency=2)
    (cd "$tmp/repo/packages/zuraffa_permissions_ios" && flutter test --concurrency=2)
    (cd "$tmp/repo/packages/zuraffa_permissions_macos" && flutter test --concurrency=2)

    echo "== gate: example analyze + test =="
    (cd "$tmp/repo/packages/zuraffa_permissions/example" && flutter analyze --fatal-infos && flutter test --concurrency=2)

    echo -e "${GREEN}release gate PASSED${NC}"
}

GATE_ONLY=0
for arg in "$@"; do
    case "$arg" in
        --gate-only) GATE_ONLY=1 ;;
        *) echo "publish.sh: unknown argument: $arg" >&2; exit 2 ;;
    esac
done

run_release_gate

if [ "$GATE_ONLY" -eq 1 ]; then
    echo -e "${GREEN}--gate-only: release gate passed; nothing published.${NC}"
    exit 0
fi

for pkg in "${PACKAGES_IN_ORDER[@]}"; do
    version=$(grep "^version:" "$ROOT_DIR/packages/$pkg/pubspec.yaml" | sed 's/version: //' | tr -d '[:space:]')
    echo -e "${BLUE}=== Publishing $pkg $version ===${NC}"

    if is_published "$pkg" "$version"; then
        echo -e "${RED}$pkg $version is already on pub.dev - nothing to do.${NC}"; continue
    fi

    cd "$ROOT_DIR/packages/$pkg"
    dart pub publish --dry-run || { echo -e "${RED}Dry-run failed for $pkg${NC}"; exit 1; }
    dart pub publish --force || { echo -e "${RED}Publish failed for $pkg${NC}"; exit 1; }

    # Wait for propagation before the dependents publish. Fail loudly if the
    # exact version never appears: never proceed to a dependent on a version
    # that is not confirmed live.
    published=false
    for i in $(seq 1 30); do
        if is_published "$pkg" "$version"; then published=true; break; fi
        sleep 10
    done
    if [ "$published" != true ]; then
        echo -e "${RED}ERROR: $pkg $version did not appear on pub.dev after 30 attempts; aborting before any dependent publishes.${NC}" >&2
        exit 1
    fi
done
echo -e "${GREEN}All packages published.${NC}"
