#!/usr/bin/env bash
# scripts/test-bootstrap.sh
# End-to-end test of bootstrap.sh in throwaway HOME directories (used by CI).
# Snapshots the working tree (tracked files, including uncommitted changes)
# into a temporary git repo and bootstraps from it, so nothing real is touched.
# Needs: git, stow, tmux, awk, and network (TPM plugins are cloned from GitHub).

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
FAILS=0

pass() { printf '  ok   %s\n' "$*"; }
fail() { printf '  FAIL %s\n' "$*"; FAILS=$((FAILS + 1)); }
check() { local desc=$1; shift; if "$@"; then pass "$desc"; else fail "$desc"; fi; }

# Snapshot of the working tree as a one-commit repo
SRC="$WORK/src"
mkdir -p "$SRC"
(cd "$REPO_DIR" && git ls-files -z | xargs -0 cp --parents -t "$SRC")
git -C "$SRC" init -q
git -C "$SRC" add -A
git -C "$SRC" -c user.name=test -c user.email=test@localhost commit -qm snapshot

# Links stow would create; only real config files may appear
LINKS=$(cd "$SRC" && stow -n -v --no-folding -t "$(mktemp -d -p "$WORK")" . 2>&1 | sed -n 's/^LINK: \(.*\) => .*$/\1/p')
EXPECTED=$(wc -l <<< "$LINKS")

echo "== stow links only config files"
unexpected=$(grep -vE '^(\.config/|\.local/share/org\.gnome\.Ptyxis/palettes/|\.tmux)' <<< "$LINKS" || true)
check "no repo-only files stowed${unexpected:+: $(tr '\n' ' ' <<< "$unexpected")}" test -z "$unexpected"

# run_bootstrap HOME INPUT: run bootstrap.sh with HOME and stdin answers
run_bootstrap() {
    HOME="$1" DOTFILES_REPO_URL="$SRC" DOTFILES_DIR="$1/.dotfiles" \
        bash "$SRC/bootstrap.sh" <<< "$2" > "$WORK/out.log" 2>&1
}

# Links in HOME that resolve into the dotfiles clone
count_links() {
    find "$1" -path "$1/.dotfiles" -prune -o -type l -print | while IFS= read -r l; do
        [[ "$(readlink -f "$l")" == "$1/.dotfiles/"* ]] && echo "$l"
    done | wc -l
}

echo "== fresh install (expect $EXPECTED links)"
H="$WORK/home-fresh"; mkdir -p "$H"
check "bootstrap succeeds" run_bootstrap "$H" $'2'
check "$EXPECTED links into the repo" test "$(count_links "$H")" -eq "$EXPECTED"
check "\$HOME/.config is a real directory" test -d "$H/.config" -a ! -L "$H/.config"
check "theme saved" test "$(cat "$H/.env")" = vulcan

echo "== repeat run"
check "bootstrap succeeds again" run_bootstrap "$H" $'2'
check "still $EXPECTED links" test "$(count_links "$H")" -eq "$EXPECTED"
check "no backup made" test ! -e "$H/.dotfiles-backup"

echo "== prune old links"
ln -s "$H/.dotfiles/.tmux_colors_vulcan.conf" "$H/.tmux_colors_vulcan.conf"
mkdir -p "$H/scripts" && ln -s "$H/.dotfiles/scripts/create-container.sh" "$H/scripts/create-container.sh"
check "bootstrap succeeds" run_bootstrap "$H" $'2'
check "deleted-file link removed" test ! -L "$H/.tmux_colors_vulcan.conf"
check "ignored-file link and empty dir removed" test ! -e "$H/scripts"

echo "== conflict: accept backup"
H="$WORK/home-conflict"; mkdir -p "$H/.config/fish"
echo mine > "$H/.tmux.conf"
echo mine > "$H/.config/fish/config.fish"
check "bootstrap succeeds" run_bootstrap "$H" $'2\ny'
check ".tmux.conf is now our link" test -L "$H/.tmux.conf"
backup=$(find "$H/.dotfiles-backup" -mindepth 1 -maxdepth 1 -type d 2>/dev/null | head -1)
check "originals backed up with their paths" \
    test "$(cat "$backup/.tmux.conf" 2>/dev/null)" = mine -a "$(cat "$backup/.config/fish/config.fish" 2>/dev/null)" = mine

echo "== conflict: decline"
H="$WORK/home-decline"; mkdir -p "$H"
echo mine > "$H/.tmux.conf"
if run_bootstrap "$H" $'2\nn'; then fail "declining should abort"; else pass "declining aborts"; fi
check "file left untouched" test ! -L "$H/.tmux.conf" -a "$(cat "$H/.tmux.conf")" = mine
check "nothing stowed" test ! -e "$H/.config/starship.toml"

echo "== tmux loads the stowed config"
H="$WORK/home-fresh"
# Stub TPM so tmux does not clone plugins from the network
mkdir -p "$H/.tmux/plugins/tpm" && printf '#!/bin/sh\n' > "$H/.tmux/plugins/tpm/tpm" && chmod +x "$H/.tmux/plugins/tpm/tpm"
for theme in mars vulcan; do
    sock="$WORK/tmux-$theme"
    HOME="$H" WORKSPACE_THEME="$theme" tmux -S "$sock" -f "$H/.tmux.conf" new-session -d
    style=$(tmux -S "$sock" show -gv window-style)
    tmux -S "$sock" kill-server
    check "$theme: window-style resolved to hex ($style)" bash -c '[[ $1 == *bg=#* && $1 != *\$* ]]' _ "$style"
done

echo "== tmux installs plugins on first start (needs network and awk)"
H="$WORK/home-conflict"   # bootstrapped above, real TPM not yet installed
sock="$WORK/tmux-plugins"
HOME="$H" WORKSPACE_THEME=vulcan tmux -S "$sock" -f "$H/.tmux.conf" new-session -d
keys=$(tmux -S "$sock" list-keys -T prefix)
tmux -S "$sock" kill-server
check "tmux-resurrect and tmux-continuum installed" test -d "$H/.tmux/plugins/tmux-resurrect" -a -d "$H/.tmux/plugins/tmux-continuum"
check "Prefix + C-s / C-r bound (save/restore)" bash -c '[[ $(grep -cE "prefix +C-[sr] +run-shell" <<< "$1") -eq 2 ]]' _ "$keys"

# run_uninstall HOME INPUT [ARGS]: run the clone's uninstall.sh with stdin answers
run_uninstall() {
    local h=$1 input=$2; shift 2
    HOME="$h" bash "$h/.dotfiles/scripts/uninstall.sh" "$@" <<< "$input" > "$WORK/out.log" 2>&1
}

echo "== uninstall: preview and decline change nothing"
H="$WORK/home-conflict"   # has a backup with the original .tmux.conf and config.fish
check "preview succeeds" run_uninstall "$H" "" --preview
check "preview kept all $EXPECTED links" test "$(count_links "$H")" -eq "$EXPECTED"
if run_uninstall "$H" $'n'; then fail "declining should abort"; else pass "declining aborts"; fi
check "decline kept all $EXPECTED links" test "$(count_links "$H")" -eq "$EXPECTED"

echo "== uninstall: remove links and restore the backup"
backup=$(find "$H/.dotfiles-backup" -mindepth 1 -maxdepth 1 -type d | head -1)
echo backup > "$backup/.bashrc"; echo current > "$H/.bashrc"   # occupied again: must be skipped
check "uninstall succeeds" run_uninstall "$H" $'y\ny'
check "no links into the repo left" test "$(count_links "$H")" -eq 0
check "originals restored" test "$(cat "$H/.tmux.conf")" = mine -a "$(cat "$H/.config/fish/config.fish")" = mine
check "existing file not overwritten, its backup kept" \
    test "$(cat "$H/.bashrc")" = current -a "$(cat "$backup/.bashrc" 2>/dev/null)" = backup
check "theme file removed" test ! -e "$H/.env"
check "repo and tmux plugins left in place" test -d "$H/.dotfiles/.git" -a -d "$H/.tmux/plugins/tpm"

echo "== uninstall: no backup"
H="$WORK/home-fresh"
check "uninstall succeeds" run_uninstall "$H" $'y'
check "no links into the repo left" test "$(count_links "$H")" -eq 0
check "directories left empty are removed" test ! -e "$H/.config" -a ! -e "$H/.local"
check "bootstrap works again afterwards" run_bootstrap "$H" $'2'
check "all $EXPECTED links back" test "$(count_links "$H")" -eq "$EXPECTED"

echo
if [[ $FAILS -eq 0 ]]; then echo "all tests passed"; else echo "$FAILS test(s) failed (last bootstrap output: $WORK/out.log)"; cat "$WORK/out.log"; exit 1; fi
