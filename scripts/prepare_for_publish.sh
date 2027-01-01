#!/bin/bash
set -e
# Adopted from the zikzak_inappwebview publish pipeline (publish-manager flow).

GREEN='\033[0;32m'; BLUE='\033[0;34m'; YELLOW='\033[1;33m'; RED='\033[0;31m'; NC='\033[0m'

# Accepted version grammar (issue #73 implementation plan, step 1):
#   X.Y.Z            e.g. 8.1.0
#   X.Y.Z-pre.N      prerelease carrying a numeric identifier, e.g. 8.0.0-dev.71
#   X.Y.Z+build      build metadata, e.g. 8.1.0+sha.abc123
# A bare-word prerelease (e.g. 8.0.0-dev, no numeric identifier) is malformed
# and rejected before any git operation.
VERSION_RE='^[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z][0-9A-Za-z.-]*)?(\+[0-9A-Za-z][0-9A-Za-z.-]*)?$'
FAMILY_DEPS="zuraffa_permissions zuraffa_permissions_platform_interface zuraffa_permissions_android zuraffa_permissions_ios zuraffa_permissions_macos zuraffa_core"
MEMBERS="zuraffa_permissions zuraffa_permissions_platform_interface zuraffa_permissions_android zuraffa_permissions_ios zuraffa_permissions_macos"

# Portable in-place rewrite: never `sed -i` (BSD/GNU differ) — temp + mv.
rewrite() { # <file> <sed -E expression>
    local file="$1" expr="$2"
    sed -E "$expr" "$file" > "$file.tmp" && mv "$file.tmp" "$file"
}

# Rewrite every in-family caret dependency constraint to ^<new version>, in
# place, preserving indentation/structure, in single-line and block form.
# Non-caret constraints (path:/git:/hosted:) are left untouched: the release
# gate fails closed on them instead of silently rewriting a path dependency.
rewrite_constraints() { # <pubspec>
    awk -v newver="$VERSION" -v famlist="$FAMILY_DEPS" '
    BEGIN {
        n = split(famlist, _fam, " ")
        for (i = 1; i <= n; i++) isfam[_fam[i]] = 1
        section = 0; cur = ""
    }
    {
        line = $0
        if (line ~ /^[ \t]*#/) { print line; next }                 # comment: pass-through
        if (line ~ /^[^ \t]/) {                                     # top-level key
            section = (line ~ /^(dependencies|dev_dependencies):/) ? 1 : 0
            cur = ""; print line; next
        }
        if (!section) { print line; next }
        if (line ~ /^  [^ \t]/) {                                   # indent-2 dependency key
            key = line
            sub(/^  /, "", key); sub(/:.*/, "", key); sub(/[[:space:]]+$/, "", key)
            if (key in isfam) {
                cur = key
                if (line ~ /^  [^:]+:[[:space:]]*$/) { print line; next }                 # block header
                else if (line ~ /^  [^:]+:[[:space:]]*\^/) {                                # inline caret
                    sub(/:[[:space:]]*\^.*$/, ": ^" newver, line); print line; next
                }
                print line; next                                                              # inline non-caret: leave
            }
            cur = ""; print line; next
        }
        if (cur != "" && line ~ /^  +version:[[:space:]]*\^/) {        # block-form version constraint
            sub(/:[[:space:]]*\^.*$/, ": ^" newver, line); print line; next
        }
        print line
    }' "$pubspec" > "$pubspec.tmp" && mv "$pubspec.tmp" "$pubspec"
}

# README install guide: inside the Install section only, replace every
# ^<old version> with ^<new version> (historical text outside it untouched).
rewrite_readme() { # <readme> <old> <new>
    awk -v old="$2" -v new="$3" '
    {
        if ($0 ~ /^## Install$/) { ininstall = 1; print; next }
        if (ininstall && $0 ~ /^## /) { ininstall = 0; print; next }
        if (ininstall) {
            out = ""; rest = $0; needle = "^" old
            while ((i = index(rest, needle)) > 0) {
                out = out substr(rest, 1, i - 1) "^" new
                rest = substr(rest, i + length(needle))
            }
            print out rest; next
        }
        print
    }' "$1" > "$1.tmp" && mv "$1.tmp" "$1"
}

if [ "$#" -eq 0 ]; then
    APP_DIR="$(cd "$(dirname "$0")/.." >/dev/null 2>&1; pwd -P)/packages/zuraffa_permissions"
    VERSION=$(grep "^version:" "$APP_DIR/pubspec.yaml" | sed 's/version: //' | tr -d '[:space:]')
    [ -z "$VERSION" ] && echo -e "${RED}Usage: $0 <version>${NC}" && exit 1
else
    VERSION=$1
fi

if ! [[ $VERSION =~ $VERSION_RE ]]; then
    echo -e "${RED}Version must be semver with an optional prerelease/build (X.Y.Z, X.Y.Z-dev.N, X.Y.Z+build) — e.g. 8.0.0-dev.71 or 8.1.0${NC}"; exit 1
fi
# Reject a bare-word prerelease (no numeric identifier) — e.g. 8.0.0-dev.
if [[ "${VERSION%%+*}" == *-* ]]; then
    pre="${VERSION%%+*}"; pre="${pre#*-}"
    if [[ $pre != *[0-9]* ]]; then
        echo -e "${RED}Version prerelease '$pre' must include a numeric identifier (e.g. dev.71) — got '$VERSION'${NC}"; exit 1
    fi
fi

ROOT_DIR="$(cd "$(dirname "$0")/.." >/dev/null 2>&1; pwd -P)"
[ -f "$ROOT_DIR/pubspec.yaml" ] || { echo -e "${RED}No workspace root pubspec.yaml above $0${NC}"; exit 1; }
OLD_VERSION="$(grep -m1 '^version:' "$ROOT_DIR/pubspec.yaml" | sed 's/^version:[[:space:]]*//' | tr -d '[:space:]')"
if [ -z "$OLD_VERSION" ]; then
    OLD_VERSION="$(grep -m1 '^version:' "$ROOT_DIR/packages/zuraffa_permissions/pubspec.yaml" | sed 's/^version:[[:space:]]*//' | tr -d '[:space:]')"
fi
[ -n "$OLD_VERSION" ] || { echo -e "${RED}Could not determine the current workspace version${NC}"; exit 1; }

BRANCH="publish-$VERSION"
cd "$ROOT_DIR"

git diff --quiet || { echo -e "${RED}Working tree is dirty - commit or stash first.${NC}"; exit 1; }
git checkout -b "$BRANCH" 2>/dev/null || { echo -e "${RED}Branch $BRANCH already exists${NC}"; exit 1; }
echo -e "${GREEN}Created branch $BRANCH${NC}"

# 1) Version lines: root + every package/example pubspec (rewrite an existing
#    ^version: only — never add one to a manifest that has none).
rewrite "$ROOT_DIR/pubspec.yaml" "s/^version: .*/version: $VERSION/"
for pubspec in packages/*/pubspec.yaml packages/*/example/pubspec.yaml; do
    [ -f "$pubspec" ] || continue
    rewrite "$pubspec" "s/^version: .*/version: $VERSION/"
done
echo -e "${BLUE}Version lines -> $VERSION${NC}"

# 2) In-family constraints: every package/example pubspec, single-line and
#    block form, caret constraints only (see rewrite_constraints).
for pubspec in packages/*/pubspec.yaml packages/*/example/pubspec.yaml; do
    [ -f "$pubspec" ] || continue
    rewrite_constraints "$pubspec"
done
echo -e "${BLUE}In-family constraints -> ^$VERSION${NC}"

# 3) README install guide (Install section only).
rewrite_readme "$ROOT_DIR/README.md" "$OLD_VERSION" "$VERSION"
echo -e "${BLUE}README install guide -> ^$VERSION (was ^$OLD_VERSION)${NC}"

# 4) Propagate the root CHANGELOG entry for this version into every package
#    CHANGELOG (write the entry into the root CHANGELOG.md before running this
#    script; otherwise a minimal entry is generated).
ENTRY=""
[ -f "$ROOT_DIR/CHANGELOG.md" ] && ENTRY="$(awk -v v="$VERSION" 'BEGIN{p=0} /^## /{{if (p) exit} if ($0 ~ "^## " v) p=1} p{{print}}' "$ROOT_DIR/CHANGELOG.md")"
if [ -z "$ENTRY" ]; then
    LAST_SUBJECT=$(git log -1 --pretty=%s)
    ENTRY="## $VERSION

- $LAST_SUBJECT"
fi
for pkg in $MEMBERS; do
    f="$ROOT_DIR/packages/$pkg/CHANGELOG.md"
    grep -q "^## $VERSION" "$f" && continue
    printf '%s\n\n' "$ENTRY" | cat - "$f" > "$f.tmp" && mv "$f.tmp" "$f"
done

# 5) Release gate before committing: a red fleet-parity check must never land
#    on a release branch (issue #73 implementation plan, step 4).
if ! bash "$ROOT_DIR/scripts/check_fleet_versions.sh"; then
    echo -e "${RED}Fleet version check FAILED - aborting without committing (working tree left for inspection).${NC}"
    exit 1
fi

git add -A
git commit -q -m "Prepare for publishing version $VERSION"
echo -e "${GREEN}Committed publish prep for $VERSION on $BRANCH.${NC}"
echo "Next: bash scripts/publish.sh"
