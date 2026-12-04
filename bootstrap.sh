#!/usr/bin/env bash
# .dotfiles/bootstrap.sh
# Dotfiles bootstrap script
# Clones the dotfiles repository, lets you pick a terminal theme, and stows
# everything into your home directory.

set -euo pipefail

# Configuration
REPO_URL="${DOTFILES_REPO_URL:-https://github.com/euphorlc/dotfiles.git}"
DOTFILES_DIR="${DOTFILES_DIR:-$HOME/.dotfiles}"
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

# Calculate visible length of string (strips ANSI codes)
vislen() {
    local s="$1"
    s=$(printf '%s' "$s" | sed 's/\x1b\[[0-9;]*m//g')
    printf '%d' "${#s}"
}

# Print boxed line with content padded to width W
boxline() {
    local content="$1"
    local vlen pad
    vlen=$(vislen "$content")
    pad=$((W - vlen)); [[ $pad -lt 0 ]] && pad=0
    printf '║%s%*s║\n' "$content" "$pad" ''
}

# Print section header
section() {
    printf "\n${C_BOLD}${C_CYAN}%s${C_RESET}\n" "$*"
}

# Print banner
banner() {
    printf "\n${C_BOLD}${C_CYAN}╔"; printf '═%.0s' $(seq 1 "$W"); printf "╗${C_RESET}\n"
    boxline " ${C_BOLD}Dotfiles Bootstrap${C_RESET}"
    boxline " ${C_DIM}clone  ·  theme  ·  stow${C_RESET}"
    printf "${C_BOLD}${C_CYAN}╚"; printf '═%.0s' $(seq 1 "$W"); printf "╝${C_RESET}\n\n"
}

# Spinner animation while PID runs
spinner() {
    local pid=$1 msg=$2
    local spin='⠋⠙⠹⠸⠼⠴⠦⠧⠇⠏'
    local i=0
    while kill -0 "$pid" 2>/dev/null; do
        i=$(((i + 1) % ${#spin}))
        printf "\r  ${C_CYAN}%s${C_RESET} %s" "${spin:$i:1}" "$msg"
        sleep 0.1
    done
    printf "\r%*s\r" "$((W + 4))" ""
}

# Run a command in the background with a spinner; fail if the command fails.
# Usage: run_with_spinner "message" cmd [args...]
run_with_spinner() {
    local msg=$1; shift
    local pid rc=0
    "$@" & pid=$!
    spinner "$pid" "$msg"
    wait "$pid" || rc=$?
    if [[ $rc -ne 0 ]]; then
        err "$msg failed (exit $rc)"
        return "$rc"
    fi
}

# Helpers run in a background subshell, so the cd does not leak.
# --no-folding links files individually, so directories such as ~/.config stay
# real directories instead of becoming a symlink into the repo.
git_pull_dotfiles() { cd "$DOTFILES_DIR" && git pull --ff-only; }
stow_dotfiles()     { cd "$DOTFILES_DIR" && stow --no-folding -t "$HOME" .; }

# Canonical repo path (resolves symlinks, e.g. /home -> /var/home on Silverblue)
repo_path() { (cd "$DOTFILES_DIR" && pwd -P); }

# Print every directory that contains tracked files in the repo, sorted
# (shallowest first), without "."
repo_dirs() {
    git -C "$DOTFILES_DIR" ls-files | while IFS= read -r f; do
        f=$(dirname "$f")
        while [[ "$f" != "." ]]; do printf '%s\n' "$f"; f=$(dirname "$f"); done
    done | sort -u
}

# Print the repo-relative paths stow will link, one per line. Uses stow's own
# dry run into an empty directory, so .stow-local-ignore is applied by stow
# itself and the list is exactly what a real stow would link.
stow_link_list() {
    local empty out rc=0
    empty=$(mktemp -d)
    out=$(cd "$DOTFILES_DIR" && stow -n -v --no-folding -t "$empty" . 2>&1) || rc=$?
    rmdir "$empty"
    if [[ $rc -ne 0 ]]; then
        err "stow dry run failed:"; printf '%s\n' "$out" >&2
        return "$rc"
    fi
    printf '%s\n' "$out" | sed -n 's/^LINK: \(.*\) => .*$/\1/p'
}

# Print links in $HOME that point into the repo but are no longer in stow's
# link list: files deleted from the repo or now ignored. Only $HOME itself and
# directories that exist in the repo are scanned (not recursively), so this
# stays fast. Needs the global WANTED set (path -> 1) from stow_link_list.
find_obsolete_links() {
    local repo dir base link rel
    repo=$(repo_path)
    { printf '.\n'; repo_dirs; } | while IFS= read -r dir; do
        base=$HOME; [[ "$dir" != "." ]] && base="$HOME/$dir"
        [[ -d "$base" && ! -L "$base" ]] || continue
        find "$base" -mindepth 1 -maxdepth 1 -type l
    done | while IFS= read -r link; do
        [[ "$(readlink -m "$link")" == "$repo/"* ]] || continue
        rel=${link#"$HOME"/}
        if [[ -z "${WANTED[$rel]:-}" ]]; then printf '%s\n' "$rel"; fi
    done | sort
}

# Remove an obsolete link and any parent directories it leaves empty
prune_link() {
    local rel=$1 d
    rm "$HOME/$rel"
    d=$(dirname "$rel")
    while [[ "$d" != "." ]] && rmdir "$HOME/$d" 2>/dev/null; do d=$(dirname "$d"); done
}

# Print paths in $HOME that would block stow: anything at a link location that
# is not already our link (a real file, a directory, a link elsewhere), or a
# parent directory that is a foreign symlink or not a directory at all.
find_conflicts() {
    local repo rel d bad
    repo=$(repo_path)
    for rel in "${!WANTED[@]}"; do
        # Parent components: report the shallowest one that is in the way
        bad="" d=$(dirname "$rel")
        while [[ "$d" != "." ]]; do
            if [[ -L "$HOME/$d" ]]; then
                # A folded dir pointing into the repo is repaired separately
                [[ "$(readlink -m "$HOME/$d")" == "$repo/$d" ]] || bad=$d
            elif [[ -e "$HOME/$d" && ! -d "$HOME/$d" ]]; then
                bad=$d
            fi
            d=$(dirname "$d")
        done
        if [[ -n "$bad" ]]; then printf '%s\n' "$bad"; continue; fi

        if [[ -L "$HOME/$rel" ]]; then
            [[ "$(readlink -m "$HOME/$rel")" == "$repo/$rel" ]] && continue
        elif [[ ! -e "$HOME/$rel" ]]; then
            continue
        fi
        printf '%s\n' "$rel"
    done | sort -u
}

# Move conflicting paths to BACKUP_DIR, keeping their relative layout
backup_conflicts() {
    local rel
    for rel in "$@"; do
        mkdir -p "$BACKUP_DIR/$(dirname "$rel")"
        mv "$HOME/$rel" "$BACKUP_DIR/$rel"
    done
}

# Print repo-relative directories that an earlier stow "folded", i.e. where
# $HOME/<dir> is itself a symlink to the repo's <dir>. Shallowest first.
find_folded_dirs() {
    [[ -d "$DOTFILES_DIR/.git" ]] || return 0
    local repo
    repo=$(repo_path)
    repo_dirs | while IFS= read -r dir; do
        if [[ -L "$HOME/$dir" && -d "$HOME/$dir" ]] \
            && [[ "$(cd "$HOME/$dir" && pwd -P)" == "$repo/$dir" ]]; then
            printf '%s\n' "$dir"
        fi
    done
}

# Files apps wrote through a folded link landed inside the repo: everything
# untracked (including gitignored) under <dir>
repo_untracked_files() { git -C "$DOTFILES_DIR" ls-files --others -- "$1"; }

# Replace the folded symlink $HOME/<dir> with a real directory and move the
# app-written files out of the repo into it
unfold_dir() {
    local dir=$1 f moved=0
    rm "$HOME/$dir"
    mkdir -p "$HOME/$dir"
    while IFS= read -r f; do
        mkdir -p "$HOME/$(dirname "$f")"
        mv -n "$DOTFILES_DIR/$f" "$HOME/$f"
        moved=$((moved + 1))
    done < <(repo_untracked_files "$dir")
    # Remove directories left empty in the repo by the move (git tracks no empty dirs)
    find "$DOTFILES_DIR/$dir" -mindepth 1 -type d -empty -delete
    # shellcheck disable=SC2088  # ~ is display text
    ok "~/$dir is a real directory again ($moved app-written file(s) moved out of the repo)"
}

# Check if command exists
require_cmd() {
    if ! command -v "$1" >/dev/null 2>&1; then
        err "$1 is not installed"; return 1
    fi
    ok "$1 found"
}

# Step 1: Check dependencies
do_deps() {
    section "1/4 · Checking dependencies"
    require_cmd git
    require_cmd stow
}

# Step 2: Clone or update repository
do_clone() {
    section "2/4 · Cloning repository"
    info "Repository: ${C_DIM}$REPO_URL${C_RESET}"
    info "Destination: ${C_DIM}$DOTFILES_DIR${C_RESET}"
    if [[ $PREVIEW -eq 1 ]]; then
        info "[preview] would git clone --depth 1 into $DOTFILES_DIR"
    elif [[ -d "$DOTFILES_DIR/.git" ]]; then
        warn "$DOTFILES_DIR already exists; pulling latest instead"
        run_with_spinner "updating dotfiles" git_pull_dotfiles
        ok "repository up to date"
    else
        run_with_spinner "cloning dotfiles" git clone --depth 1 "$REPO_URL" "$DOTFILES_DIR"
        ok "repository cloned"
    fi
}

# Step 3: Choose theme
do_theme() {
    section "3/4 · Choose your terminal theme"
    printf "\n  ${C_BOLD}Available themes:${C_RESET}\n\n"
    printf "    ${C_BOLD}1)${C_RESET} mars     ${C_DIM}- dark green & orange${C_RESET}\n"
    printf "    ${C_BOLD}2)${C_RESET} vulcan   ${C_DIM}- navy & seafoam cyan${C_RESET}\n"
    printf "\n"
    local choice=""
    while true; do
        printf "  ${C_CYAN}Select a theme [1-2]:${C_RESET} "
        read -r choice || true
        case "$choice" in
            1|mars)    THEME="mars"; break ;;
            2|vulcan)  THEME="vulcan"; break ;;
            *) err "invalid choice: '$choice'" ;;
        esac
    done
    if [[ $PREVIEW -eq 1 ]]; then
        info "[preview] would write WORKSPACE_THEME=$THEME to $ENV_FILE"
    else
        printf '%s\n' "$THEME" > "$ENV_FILE"
        ok "theme '$THEME' saved to $ENV_FILE"
    fi
}

# Step 4: Stow dotfiles
do_stow() {
    section "4/4 · Stowing dotfiles"
    info "Target: ${C_DIM}$HOME${C_RESET}"

    if [[ ! -d "$DOTFILES_DIR/.git" ]]; then
        # Only possible in preview mode on a machine without the repo yet
        info "[preview] repository not cloned yet: skipping link checks"
        info "[preview] would run: stow --no-folding -t $HOME .  (from $DOTFILES_DIR)"
        return 0
    fi

    # 1. Repair directories folded by an earlier stow without --no-folding
    local folded dir rel answer
    folded=$(find_folded_dirs)
    if [[ -n "$folded" ]]; then
        while IFS= read -r dir; do
            # shellcheck disable=SC2088  # ~ is display text
            warn "~/$dir is a symlink into the repo (folded by an earlier stow)"
            if [[ $PREVIEW -eq 1 ]]; then
                info "[preview] would replace it with a real directory and move $(repo_untracked_files "$dir" | wc -l) app-written file(s) out of the repo"
            else
                unfold_dir "$dir"
            fi
        done <<< "$folded"
    fi

    # What stow will link, according to stow itself
    local links
    links=$(stow_link_list)
    declare -gA WANTED=()
    while IFS= read -r rel; do [[ -n "$rel" ]] && WANTED[$rel]=1; done <<< "$links"
    [[ ${#WANTED[@]} -gt 0 ]] || { err "stow reports nothing to link in $DOTFILES_DIR"; return 1; }

    # 2. Remove links to files that were deleted from the repo or are now ignored
    local obsolete
    obsolete=$(find_obsolete_links)
    if [[ -n "$obsolete" ]]; then
        warn "$(wc -l <<< "$obsolete") old link(s) point to files no longer stowed:"
        while IFS= read -r rel; do
            printf "      ${C_DIM}~/%s${C_RESET}\n" "$rel"
            [[ $PREVIEW -eq 1 ]] || prune_link "$rel"
        done <<< "$obsolete"
        if [[ $PREVIEW -eq 1 ]]; then info "[preview] would remove them"; else ok "old links removed"; fi
    fi

    # 3. Back up files that are in the way, so stow does not abort
    local conflicts
    conflicts=$(find_conflicts)
    if [[ -n "$conflicts" ]]; then
        BACKUP_DIR="$HOME/.dotfiles-backup/$(date +%Y%m%d-%H%M%S)"
        warn "$(wc -l <<< "$conflicts") existing file(s) are in the way:"
        while IFS= read -r rel; do printf "      ${C_DIM}~/%s${C_RESET}\n" "$rel"; done <<< "$conflicts"
        if [[ $PREVIEW -eq 1 ]]; then
            info "[preview] would ask to move them to $BACKUP_DIR"
        else
            printf "  ${C_CYAN}Move them to ${BACKUP_DIR/#$HOME/\~} and continue? [Y/n]:${C_RESET} "
            answer=""
            read -r answer || true
            if [[ "$answer" =~ ^[Nn] ]]; then
                err "aborted: nothing was stowed (files left in place)"
                exit 1
            fi
            local -a conflict_list
            mapfile -t conflict_list <<< "$conflicts"
            backup_conflicts "${conflict_list[@]}"
            ok "backed up to $BACKUP_DIR"
        fi
    fi

    # 4. Stow
    if [[ $PREVIEW -eq 1 ]]; then
        info "[preview] would run: stow --no-folding -t $HOME .  (from $DOTFILES_DIR)"
    else
        run_with_spinner "stowing dotfiles" stow_dotfiles
        ok "dotfiles stowed"
    fi
}

# Print completion message
do_finish() {
    local theme_name
    case "${THEME:-base}" in
        mars)   theme_name="mars"   ;;
        vulcan) theme_name="vulcan" ;;
        *)      theme_name="base"   ;;
    esac
    printf "\n${C_BOLD}${C_GREEN}╔"; printf '═%.0s' $(seq 1 "$W"); printf "╗${C_RESET}\n"
    boxline " ${C_BOLD}Bootstrap complete!${C_RESET}"
    boxline " ${C_DIM}Theme: ${C_BOLD}$theme_name${C_RESET}"
    boxline " ${C_DIM}Reload your shell or start a new terminal to apply.${C_RESET}"
    
    # Silverblue hint
    if [[ -f /etc/os-release ]]; then
        source /etc/os-release
        if [[ "${VARIANT_ID:-}" == "silverblue" ]] && command -v rpm-ostree >/dev/null 2>&1; then
            boxline " ${C_DIM}Fedora Silverblue detected.${C_RESET}"
            boxline " ${C_DIM}Run ${C_BOLD}scripts/create-container.sh${C_DIM} to create a dev container.${C_RESET}"
        fi
    fi
    
    printf "${C_BOLD}${C_GREEN}╚"; printf '═%.0s' $(seq 1 "$W"); printf "╝${C_RESET}\n\n"
}

main() {
    banner
    do_deps
    do_clone
    do_theme
    do_stow
    do_finish
}

main "$@"