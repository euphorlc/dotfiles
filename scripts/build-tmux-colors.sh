#!/usr/bin/env bash
# .dotfiles/scripts/build-tmux-colors.sh
# Generate .tmux_colors_<name>.conf for every terminal palette in themes/ptyxis/.
#
# The palettes are Ptyxis-style key files ([Palette] with Foreground, Background,
# Cursor and Color0..Color15). The generated tmux file makes tmux own the look
# of every pane, independent of the outer terminal's color scheme:
#   window-style / window-active-style   pane background + default foreground
#   pane-colours[0..15]                  the 16 ANSI colors (ls, grep, git, ...)
#   cursor-colour                        cursor
# pane-colours and cursor-colour need tmux 3.3+; they use 'set -gq' so older
# tmux versions skip them silently instead of erroring.
#
# Usage:
#   scripts/build-tmux-colors.sh           regenerate all
#   scripts/build-tmux-colors.sh --check   exit 1 if any generated file is stale

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PALETTE_DIR="$REPO_DIR/themes/ptyxis"

CHECK=0
case "${1:-}" in
    --check) CHECK=1 ;;
    "") ;;
    *) echo "usage: $0 [--check]" >&2; exit 2 ;;
esac

die() { echo "error: $*" >&2; exit 1; }

REQUIRED=(Foreground Background Cursor)
for i in $(seq 0 15); do REQUIRED+=("Color$i"); done

# Write the generated tmux config for <name> <palette file> to stdout
render() {
    local name=$1 pfile=$2 line key value
    declare -A c=()
    while IFS= read -r line || [[ -n "$line" ]]; do
        line=${line%$'\r'}                       # tolerate CRLF (files edited on Windows)
        [[ "$line" =~ ^([A-Za-z0-9]+)[[:space:]]*=[[:space:]]*(.*)$ ]] || continue
        key=${BASH_REMATCH[1]} value=${BASH_REMATCH[2]}
        c[$key]=$value
    done < "$pfile"

    for key in "${REQUIRED[@]}"; do
        [[ -n "${c[$key]:-}" ]] || die "$pfile: missing $key"
        [[ "${c[$key]}" =~ ^#[0-9A-Fa-f]{6}$ ]] || die "$pfile: $key must be #RRGGBB, got '${c[$key]}'"
    done

    printf '# GENERATED FILE - DO NOT EDIT.\n'
    printf '# Source:  themes/ptyxis/%s.palette\n' "$name"
    printf '# Rebuild: scripts/build-tmux-colors.sh\n'
    printf '# Sourced by .tmux_theme_%s.conf. pane-colours/cursor-colour need tmux 3.3+.\n\n' "$name"
    printf '# Pane background and default text color\n'
    printf "set -g window-style 'fg=%s,bg=%s'\n" "${c[Foreground]}" "${c[Background]}"
    printf "set -g window-active-style 'fg=%s,bg=%s'\n\n" "${c[Foreground]}" "${c[Background]}"
    printf '# 16 ANSI colors used by programs inside tmux (ls, grep, git, ...)\n'
    for i in $(seq 0 15); do
        printf "set -gq pane-colours[%d] '%s'\n" "$i" "${c[Color$i]}"
    done
    printf '\n# Cursor\n'
    printf "set -gq cursor-colour '%s'\n" "${c[Cursor]}"
}

shopt -s nullglob
palettes=("$PALETTE_DIR"/*.palette)
[[ ${#palettes[@]} -gt 0 ]] || die "no palettes found in $PALETTE_DIR"

tmp=""
trap '[[ -n "$tmp" ]] && rm -f "$tmp"' EXIT

stale=0
for pfile in "${palettes[@]}"; do
    name=$(basename "$pfile" .palette)
    out="$REPO_DIR/.tmux_colors_$name.conf"
    tmp=$(mktemp)
    render "$name" "$pfile" > "$tmp"
    if [[ $CHECK -eq 1 ]]; then
        if ! cmp -s "$tmp" "$out"; then
            echo "stale: ${out#"$REPO_DIR"/} (run scripts/build-tmux-colors.sh)"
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
