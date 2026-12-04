#!/usr/bin/env bash
# scripts/uninstall.sh
# Undo bootstrap.sh: remove the links into the dotfiles repo from $HOME, then
# offer to restore the files bootstrap backed up to ~/.dotfiles-backup/.
# The repository itself and tmux plugins are left in place.
# Usage: scripts/uninstall.sh [--preview]

set -euo pipefail

# Configuration (the repo this script lives in, unless overridden)
DOTFILES_DIR="${DOTFILES_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
BACKUP_ROOT="$HOME/.dotfiles-backup"
ENV_FILE="$HOME/.env"
PREVIEW=0

[[ "${1:-}" == "--preview" || "${1:-}" == "--dry-run" ]] && PREVIEW=1

readonly W=56

# Colors (disabled when not a tty)
if [[ -t 1 ]]; then
    C_RESET=$'\033[0m'   C_BOLD=$'\033[1m'   C_DIM=$'\033[2m'
    C_RED=$'\033[31m'    C_GREEN=$'\033[32m' C_YELLOW=$'\033[33m'
    C_CYAN=$'\033[36m'
else
    C_RESET='' C_BOLD='' C_DIM='' C_RED='' C_GREEN='' C_YELLOW=''
    C_CYAN=''
fi

# UI helpers
ok()   { printf "  ${C_GREEN}[OK]${C_RESET} %s\n" "$*"; }
info() { printf "  ${C_CYAN}->${C_RESET} %s\n" "$*"; }
warn() { printf "  ${C_YELLOW}[!]${C_RESET} %s\n" "$*"; }
err()  { printf "  ${C_RED}[X]${C_RESET} %s\n" "$*" >&2; }

vislen() {
    local s="$1"
    s=$(printf '%s' "$s" | sed 's/\x1b\[[0-9;]*m//g')
    printf '%d' "${#s}"
}

boxline() {
    local content="$1"
    local vlen pad
    vlen=$(vislen "$content")
    pad=$((W - vlen)); [[ $pad -lt 0 ]] && pad=0
    printf '║%s%*s║\n' "$content" "$pad" ''
}

section() { printf "\n${C_BOLD}${C_CYAN}%s${C_RESET}\n" "$*"; }

banner() {
    printf "\n${C_BOLD}${C_CYAN}╔"; printf '═%.0s' $(seq 1 "$W"); printf "╗${C_RESET}\n"
    boxline " ${C_BOLD}Dotfiles Uninstall${C_RESET}"
    boxline " ${C_DIM}unlink  ·  restore backup${C_RESET}"
    printf "${C_BOLD}${C_CYAN}╚"; printf '═%.0s' $(seq 1 "$W"); printf "╝${C_RESET}\n\n"
}

# Ask a [Y/n] question; returns 1 only on an explicit no
confirm() {
    local answer=""
    printf "  ${C_CYAN}%s [Y/n]:${C_RESET} " "$1"
    read -r answer || true
    [[ ! "$answer" =~ ^[Nn] ]]
}

# Print a list of $HOME-relative paths, dimmed
list_paths() { while IFS= read -r rel; do printf "      ${C_DIM}~/%s${C_RESET}\n" "$rel"; done <<< "$1"; }

# Canonical repo path (resolves symlinks, e.g. /home -> /var/home on Silverblue)
repo_path() { (cd "$DOTFILES_DIR" && pwd -P); }

# Every directory that contains tracked files in the repo, without "."
repo_dirs() {
    git -C "$DOTFILES_DIR" ls-files | while IFS= read -r f; do
        f=$(dirname "$f")
        while [[ "$f" != "." ]]; do printf '%s\n' "$f"; f=$(dirname "$f"); done
    done | sort -u
}

# Print every link in $HOME that points into the repo ($HOME-relative).
# Same scan as bootstrap.sh: $HOME and the repo's directories, not recursive.
find_repo_links() {
    local repo dir base link
    repo=$(repo_path)
    { printf '.\n'; repo_dirs; } | while IFS= read -r dir; do
        base=$HOME; [[ "$dir" != "." ]] && base="$HOME/$dir"
        [[ -d "$base" && ! -L "$base" ]] || continue
        find "$base" -mindepth 1 -maxdepth 1 -type l
    done | while IFS= read -r link; do
        [[ "$(readlink -m "$link")" == "$repo" || "$(readlink -m "$link")" == "$repo/"* ]] || continue
        printf '%s\n' "${link#"$HOME"/}"
    done | sort -u
}

# Remove a link and any parent directories it leaves empty
remove_link() {
    local rel=$1 d
    rm "$HOME/$rel"
    d=$(dirname "$rel")
    while [[ "$d" != "." ]] && rmdir "$HOME/$d" 2>/dev/null; do d=$(dirname "$d"); done
}

# Newest backup directory (names are YYYYmmdd-HHMMSS, so they sort by time)
latest_backup() {
    [[ -d "$BACKUP_ROOT" ]] || return 0
    find "$BACKUP_ROOT" -mindepth 1 -maxdepth 1 -type d | sort | tail -n 1
}

# Entries to restore from a backup: files, links and empty directories,
# relative to the backup directory
backup_entries() {
    (cd "$1" && find . -mindepth 1 \( -type d -empty -o ! -type d \) -printf '%P\n' | sort)
}

# Check if command exists
require_cmd() {
    if ! command -v "$1" >/dev/null 2>&1; then
        err "$1 is not installed"; return 1
    fi
}

# Step 1: Remove links into the repo (and the theme file)
do_unlink() {
    section "1/2 · Removing links to ${DOTFILES_DIR/#$HOME/\~}"
    if [[ ! -d "$DOTFILES_DIR/.git" ]]; then
        err "$DOTFILES_DIR is not a git repository (set DOTFILES_DIR)"
        exit 1
    fi

    local links theme=""
    links=$(find_repo_links)
    [[ -f "$ENV_FILE" ]] && theme=$(tr -d '[:space:]' < "$ENV_FILE")
    # ~/.env is only ours if it holds nothing but a theme name
    [[ "$theme" =~ ^(mars|vulcan)$ ]] || theme=""

    if [[ -z "$links" && -z "$theme" ]]; then
        ok "no links into the repo found"
        return 0
    fi
    if [[ -n "$links" ]]; then
        info "$(wc -l <<< "$links") link(s) point into the repo:"
        list_paths "$links"
    fi
    [[ -n "$theme" ]] && info "theme file ${C_DIM}~/.env${C_RESET} (theme: $theme)"

    if [[ $PREVIEW -eq 1 ]]; then
        info "[preview] would remove them (and directories left empty)"
        return 0
    fi
    if ! confirm "Remove them?"; then
        err "aborted: nothing was changed"
        exit 1
    fi
    if [[ -n "$links" ]]; then
        while IFS= read -r rel; do remove_link "$rel"; done <<< "$links"
    fi
    [[ -n "$theme" ]] && rm "$ENV_FILE"
    ok "links removed"
}

# Step 2: Restore the newest backup
do_restore() {
    section "2/2 · Restoring backed-up files"
    local backup entries rel restored=0 skipped=0 older
    backup=$(latest_backup)
    if [[ -z "$backup" ]]; then
        ok "no backups in ${BACKUP_ROOT/#$HOME/\~}: nothing to restore"
        return 0
    fi
    entries=$(backup_entries "$backup")
    if [[ -z "$entries" ]]; then
        warn "${backup/#$HOME/\~} is empty"
        return 0
    fi

    info "latest backup ${C_DIM}${backup/#$HOME/\~}${C_RESET} has $(wc -l <<< "$entries") item(s):"
    list_paths "$entries"
    older=$(find "$BACKUP_ROOT" -mindepth 1 -maxdepth 1 -type d | wc -l)
    [[ $older -gt 1 ]] && info "$((older - 1)) older backup(s) are left untouched"

    if [[ $PREVIEW -eq 1 ]]; then
        info "[preview] would ask to move them back into $HOME (existing files are never overwritten)"
        return 0
    fi
    if ! confirm "Move them back into your home directory?"; then
        info "backup kept in ${backup/#$HOME/\~}"
        return 0
    fi

    while IFS= read -r rel; do
        if [[ -e "$HOME/$rel" || -L "$HOME/$rel" ]]; then
            # shellcheck disable=SC2088  # ~ is display text
            warn "~/$rel exists again: kept the backup copy"
            skipped=$((skipped + 1))
            continue
        fi
        mkdir -p "$HOME/$(dirname "$rel")"
        mv "$backup/$rel" "$HOME/$rel"
        restored=$((restored + 1))
    done <<< "$entries"

    # Drop the backup once everything is back
    find "$backup" -mindepth 1 -type d -empty -delete
    rmdir "$backup" 2>/dev/null && rmdir "$BACKUP_ROOT" 2>/dev/null || true
    if [[ $skipped -eq 0 ]]; then ok "$restored item(s) restored"
    else warn "$restored item(s) restored, $skipped kept in ${backup/#$HOME/\~}"; fi
}

do_finish() {
    printf "\n${C_BOLD}${C_GREEN}╔"; printf '═%.0s' $(seq 1 "$W"); printf "╗${C_RESET}\n"
    boxline " ${C_BOLD}Uninstall complete!${C_RESET}"
    boxline " ${C_DIM}Start a new terminal to drop the old config.${C_RESET}"
    boxline " ${C_DIM}Left in place (delete by hand if unwanted):${C_RESET}"
    boxline "   ${C_DIM}${DOTFILES_DIR/#$HOME/\~}  (the repository)${C_RESET}"
    [[ -d "$HOME/.tmux/plugins" ]] && boxline "   ${C_DIM}~/.tmux/plugins  (tmux plugins)${C_RESET}"
    [[ $PREVIEW -eq 1 ]] && boxline " ${C_DIM}(preview) nothing was changed on disk${C_RESET}"
    printf "${C_BOLD}${C_GREEN}╚"; printf '═%.0s' $(seq 1 "$W"); printf "╝${C_RESET}\n\n"
}

main() {
    banner
    [[ $PREVIEW -eq 1 ]] && printf "  ${C_YELLOW}[!]${C_RESET} Preview mode — nothing will be removed or restored.\n"
    require_cmd git
    do_unlink
    do_restore
    do_finish
}

main "$@"
