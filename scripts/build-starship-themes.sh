#!/usr/bin/env bash
# .dotfiles/scripts/build-starship-themes.sh
# Generate .config/starship_<name>.toml for every palette in themes/starship/.
#
# Starship has no include mechanism, so each theme file is built from:
#   .config/starship.toml          base layout (role-named colors + default palette)
#   themes/starship/<name>.toml    [palettes.<name>] with a value for every role
#
# Usage:
#   scripts/build-starship-themes.sh           regenerate all themes
#   scripts/build-starship-themes.sh --check   exit 1 if any generated file is stale
#
# starship_mars.toml is a standalone theme and is never generated or touched.

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BASE="$REPO_DIR/.config/starship.toml"
PALETTE_DIR="$REPO_DIR/themes/starship"
MARKER='# @default-palette'

CHECK=0
case "${1:-}" in
    --check) CHECK=1 ;;
    "") ;;
    *) echo "usage: $0 [--check]" >&2; exit 2 ;;
esac

die() { echo "error: $*" >&2; exit 1; }

# Print the sorted key names of TOML "key = value" lines on stdin
palette_keys() { sed -n 's/^\([A-Za-z0-9_-]\{1,\}\)[[:space:]]*=.*/\1/p' | sort -u; }

# Keys of the default palette (everything after the marker)
default_keys() { sed -n "/^$MARKER\$/,\$p" "$BASE" | palette_keys; }

# Write the generated theme for <name> <palette file> to stdout
render() {
    local name=$1 pfile=$2
    printf '# GENERATED FILE - DO NOT EDIT.\n'
    printf '# Layout:  .config/starship.toml\n'
    printf '# Palette: themes/starship/%s.toml\n' "$name"
    printf '# Rebuild: scripts/build-starship-themes.sh\n'
    # Base without its leading comment header and without the default palette;
    # point `palette` at the theme's palette. (Pure bash: no awk dependency.)
    local line started=0 seen_palette=0
    while IFS= read -r line || [[ -n "$line" ]]; do
        if [[ $started -eq 0 && "$line" == \#* ]]; then continue; fi
        started=1
        [[ "$line" == "$MARKER" ]] && break
        if [[ "$line" =~ ^palette[[:space:]]*= ]]; then
            printf "palette = '%s'\n" "$name"
            seen_palette=1
            continue
        fi
        printf '%s\n' "$line"
    done < "$BASE"
    [[ $seen_palette -eq 1 ]] || die "base has no top-level 'palette = ...' line"
    cat "$pfile"
}

[[ -f "$BASE" ]] || die "base config not found: $BASE"
grep -qx "$MARKER" "$BASE" || die "marker '$MARKER' not found in $BASE"
required=$(default_keys)
[[ -n "$required" ]] || die "no roles found in the default palette of $BASE"

shopt -s nullglob
palettes=("$PALETTE_DIR"/*.toml)
[[ ${#palettes[@]} -gt 0 ]] || die "no palettes found in $PALETTE_DIR"

tmp=""
trap '[[ -n "$tmp" ]] && rm -f "$tmp"' EXIT

stale=0
for pfile in "${palettes[@]}"; do
    name=$(basename "$pfile" .toml)
    [[ "$name" == mars ]] && die "mars is a standalone theme; remove $pfile"
    grep -qx "\[palettes\.$name\]" "$pfile" || die "$pfile must define [palettes.$name]"

    have=$(palette_keys < "$pfile")
    missing=$(comm -23 <(printf '%s\n' "$required") <(printf '%s\n' "$have"))
    extra=$(comm -13 <(printf '%s\n' "$required") <(printf '%s\n' "$have"))
    [[ -z "$missing" ]] || die "$pfile is missing roles: ${missing//$'\n'/ }"
    [[ -z "$extra" ]] || echo "warning: $pfile has unused keys: ${extra//$'\n'/ }" >&2

    out="$REPO_DIR/.config/starship_$name.toml"
    tmp=$(mktemp)
    render "$name" "$pfile" > "$tmp"
    if [[ $CHECK -eq 1 ]]; then
        if ! cmp -s "$tmp" "$out"; then
            echo "stale: ${out#"$REPO_DIR"/} (run scripts/build-starship-themes.sh)"
            stale=1
        else
            echo "up to date: ${out#"$REPO_DIR"/}"
        fi
        rm -f "$tmp"; tmp=""
    else
        mv "$tmp" "$out"; tmp=""
        chmod 644 "$out"
        echo "generated: ${out#"$REPO_DIR"/}"
    fi
done

exit "$stale"
