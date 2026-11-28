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
    C_BLUE=$'\033[34m'   C_MAGENTA=$'\033[35m' C_CYAN=$'\033[36m'
    C_WHITE=$'\033[37m'
else
    C_RESET='' C_BOLD='' C_DIM='' C_RED='' C_GREEN='' C_YELLOW=''
    C_BLUE='' C_MAGENTA='' C_CYAN='' C_WHITE=''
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

# Print repo-relative directories that an earlier stow "folded", i.e. where
# $HOME/<dir> is itself a symlink to the repo's <dir>. Shallowest first.
find_folded_dirs() {
    [[ -d "$DOTFILES_DIR/.git" ]] || return 0
    local repo
    repo=$(cd "$DOTFILES_DIR" && pwd -P)
    git -C "$DOTFILES_DIR" ls-files | while IFS= read -r f; do
        f=$(dirname "$f")
        while [[ "$f" != "." ]]; do printf '%s\n' "$f"; f=$(dirname "$f"); done
    done | sort -u | while IFS= read -r dir; do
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

    # Repair directories folded by an earlier stow without --no-folding
    local folded dir
    folded=$(find_folded_dirs)
    if [[ -n "$folded" ]]; then
        while IFS= read -r dir; do
            warn "~/$dir is a symlink into the repo (folded by an earlier stow)"
            if [[ $PREVIEW -eq 1 ]]; then
                info "[preview] would replace it with a real directory and move $(repo_untracked_files "$dir" | wc -l) app-written file(s) out of the repo"
            else
                unfold_dir "$dir"
            fi
        done <<< "$folded"
    fi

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