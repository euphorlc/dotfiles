#!/usr/bin/env bash
# .dotfiles/scripts/create-container_preview.sh
# Create distrobox container preview (dummy)
# Renders the same visuals as create-container.sh but performs no mutations.

set -euo pipefail

PREVIEW=1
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
    boxline " ${C_BOLD}Create Distrobox Container${C_RESET}"
    boxline " ${C_DIM}Fedora Silverblue development environment${C_RESET}"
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

# Simulate Silverblue verification
verify_silverblue() {
    if [[ -f /etc/os-release ]]; then
        source /etc/os-release
        if [[ "${VARIANT_ID:-}" == "silverblue" ]] && command -v rpm-ostree >/dev/null 2>&1; then
            FEDORA_VERSION="${VERSION_ID:-41}"
            ok "Fedora Silverblue $FEDORA_VERSION detected (simulated)"
            return 0
        fi
    fi
    err "Not running on Fedora Silverblue (simulated check failed)"
    return 1
}

# Simulated step 1: Check dependencies
do_deps() {
    section "1/4 · Checking dependencies"
    info "Checking for distrobox..."
    spinner 6 "resolving distrobox"
    ok "distrobox found (simulated)"
    info "Checking for stow..."
    spinner 6 "resolving stow"
    ok "stow found (simulated)"
    ok "dotfiles found at $HOME/.dotfiles (simulated)"
}

# Simulated step 2: Configure container
do_configure() {
    section "2/4 · Configure container"

    # Read host theme for default container name
    local host_theme="mars"
    if [[ -f ~/.env ]]; then
        host_theme=$(cat ~/.env | tr -d '\n')
    fi

    # Container name
    local default_container="dev-$host_theme"
    CONTAINER_NAME=""
    printf "\n  ${C_BOLD}Container name${C_RESET} ${C_DIM}[default: $default_container]:${C_RESET} "
    read -r CONTAINER_NAME || true
    [[ -z "$CONTAINER_NAME" ]] && CONTAINER_NAME="$default_container"

    # Check if container already exists (simulated)
    info "[preview] checking for existing container '$CONTAINER_NAME'..."

    # Container theme (independent of host)
    printf "\n  ${C_BOLD}Container theme:${C_RESET}\n\n"
    printf "    ${C_BOLD}1)${C_RESET} mars     ${C_DIM}- dark green & orange${C_RESET}\n"
    printf "    ${C_BOLD}2)${C_RESET} vulcan   ${C_DIM}- navy & seafoam cyan${C_RESET}\n"
    printf "\n"
    local choice=""
    while true; do
        printf "  ${C_CYAN}Select theme [1-2]:${C_RESET} "
        read -r choice || true
        case "$choice" in
            1|mars)    CONTAINER_THEME="mars"; break ;;
            2|vulcan)  CONTAINER_THEME="vulcan"; break ;;
            *) err "invalid choice: '$choice'" ;;
        esac
    done

    CONTAINER_HOME="$HOME/.local/share/distrobox-homes/$CONTAINER_NAME"

    info "[preview] would create distrobox container '$CONTAINER_NAME'"
    info "[preview]   image: fedora:$FEDORA_VERSION"
    info "[preview]   home: $CONTAINER_HOME"
    info "[preview]   theme: $CONTAINER_THEME"
}

# Simulated step 3: Create container
do_create() {
    section "3/4 · Creating container"
    info "[preview] would run: distrobox create --name $CONTAINER_NAME --image fedora:$FEDORA_VERSION --home $CONTAINER_HOME --volume $HOME/.dotfiles:$HOME/.dotfiles"
    info "[preview] would write theme '$CONTAINER_THEME' to $CONTAINER_HOME/.env"
    info "[preview] would run: stow --no-folding -t $CONTAINER_HOME .  (from $HOME/.dotfiles)"
    ok "container '$CONTAINER_NAME' would be created (preview)"
}

# Simulated step 4: Provision container
do_provision() {
    section "4/4 · Provisioning container"
    info "[preview] would run inside container: dnf install git fish tmux (+ starship), set fish as login shell"
    spinner 10 "provisioning container (simulated)"
    ok "container would be provisioned (preview)"
}

# Print completion message
do_finish() {
    printf "\n${C_BOLD}${C_GREEN}╔"; printf '═%.0s' $(seq 1 "$W"); printf "╗${C_RESET}\n"
    boxline " ${C_BOLD}Container created!${C_RESET}"
    boxline " ${C_DIM}Name: ${C_BOLD}$CONTAINER_NAME${C_RESET}"
    boxline " ${C_DIM}Theme: ${C_BOLD}$CONTAINER_THEME${C_RESET}"
    boxline " ${C_DIM}Enter with: distrobox enter $CONTAINER_NAME${C_RESET}"
    boxline " ${C_DIM}(or: distrobox enter $CONTAINER_NAME -- fish)${C_RESET}"
    boxline " ${C_DIM}(preview) nothing was changed on disk${C_RESET}"
    printf "${C_BOLD}${C_GREEN}╚"; printf '═%.0s' $(seq 1 "$W"); printf "╝${C_RESET}\n\n"
}

main() {
    banner
    printf "  ${C_YELLOW}[!]${C_RESET} Preview mode — nothing will be installed or modified.\n\n"
    verify_silverblue || exit 1
    do_deps
    do_configure
    do_create
    do_provision
    do_finish
}

main "$@"