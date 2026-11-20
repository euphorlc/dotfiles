#!/usr/bin/env bash
# .dotfiles/bootstrap_preview.sh
# Dotfiles bootstrap preview (dummy)
# Renders the same visuals as bootstrap.sh but performs no mutations:
# no git clone, no stow, no file writes, no distrobox operations.

set -euo pipefail

DOTFILES_DIR="$HOME/.dotfiles"
ENV_FILE="$HOME/.env"
PREVIEW=1
IS_SILVERBLUE=0
FEDORA_VERSION="41"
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

# Spinner animation for given count
spinner() {
    local count=${1:-10} msg=${2:-working}
    local spin='⠋⠙⠹⠸⠼⠴⠦⠧⠇⠏'
    local i=0
    while [[ $i -lt $count ]]; do
        i=$((i + 1))
        printf "\r  ${C_CYAN}%s${C_RESET} %s" "${spin:((i % ${#spin})):1}" "$msg"
        sleep 0.1
    done
    printf "\r%*s\r" "$((W + 4))" ""
}

# Simulate environment detection
detect_environment() {
    if [[ -f /etc/os-release ]]; then
        source /etc/os-release
        if [[ "${VARIANT_ID:-}" == "silverblue" ]] && command -v rpm-ostree >/dev/null 2>&1; then
            IS_SILVERBLUE=1
            FEDORA_VERSION="${VERSION_ID:-41}"
        fi
    fi
}

# Simulated step 1: Check dependencies
do_deps() {
    section "1/4 · Checking dependencies"
    info "Checking for git..."
    spinner 6 "resolving git"
    ok "git found (simulated)"
    info "Checking for stow..."
    spinner 6 "resolving stow"
    ok "stow found (simulated)"
    if [[ $IS_SILVERBLUE -eq 1 ]]; then
        info "Checking for distrobox..."
        spinner 6 "resolving distrobox"
        ok "distrobox found (simulated)"
    fi
}

# Simulated step 2: Clone repository
do_clone() {
    section "2/4 · Cloning repository"
    info "Repository: ${C_DIM}https://github.com/YOUR_USERNAME/dotfiles.git${C_RESET}"
    info "Destination: ${C_DIM}$DOTFILES_DIR${C_RESET}"
    spinner 10 "cloning dotfiles (simulated)"
    ok "repository cloned (simulated)"
}

# Simulated step 3: Choose theme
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

    if [[ $IS_SILVERBLUE -eq 1 ]]; then
        local default_container="dev-$THEME"
        local container_name=""
        printf "\n  ${C_BOLD}Distrobox container name${C_RESET} ${C_DIM}[default: $default_container]:${C_RESET} "
        read -r container_name || true
        [[ -z "$container_name" ]] && container_name="$default_container"

        info "[preview] would create distrobox container '$container_name'"
        info "[preview]   image: fedora:$FEDORA_VERSION"
        info "[preview]   home: $HOME/.local/share/distrobox-homes/$container_name"
        info "[preview] would write theme '$THEME' to host $ENV_FILE"
        info "[preview] would write theme '$THEME' to container ~/.env"
        container_name="$container_name"  # for do_finish
    else
        spinner 5 "saving theme (simulated)"
        ok "theme '$THEME' saved to $ENV_FILE (simulated)"
    fi
}

# Simulated step 4: Stow dotfiles
do_stow() {
    section "4/4 · Stowing dotfiles"
    info "Target: ${C_DIM}$HOME${C_RESET}"
    spinner 10 "stowing dotfiles (simulated)"
    ok "dotfiles stowed (simulated)"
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
    if [[ $IS_SILVERBLUE -eq 1 ]]; then
        boxline " ${C_DIM}Container: ${C_BOLD}$container_name${C_RESET}"
        boxline " ${C_DIM}Enter with: distrobox enter $container_name${C_RESET}"
    else
        boxline " ${C_DIM}Reload your shell or start a new terminal to apply.${C_RESET}"
    fi
    boxline " ${C_DIM}(preview) nothing was changed on disk${C_RESET}"
    printf "${C_BOLD}${C_GREEN}╚"; printf '═%.0s' $(seq 1 "$W"); printf "╝${C_RESET}\n\n"
}

main() {
    detect_environment
    banner
    printf "  ${C_YELLOW}[!]${C_RESET} Preview mode — nothing will be installed or modified.\n\n"
    if [[ $IS_SILVERBLUE -eq 1 ]]; then
        info "${C_BOLD}Fedora Silverblue${C_RESET} detected (version $FEDORA_VERSION)"
        info "Will create a distrobox container for development."
        printf "\n"
    fi
    do_deps
    do_clone
    do_theme
    do_stow
    do_finish
}

main "$@"