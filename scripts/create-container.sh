#!/usr/bin/env bash
# .dotfiles/scripts/create-container.sh
# Create a distrobox container for development on Fedora Silverblue.
# Prompts for container name and theme, creates container, sets theme inside container.

set -euo pipefail

# Configuration
PREVIEW=0
readonly W=56

[[ "${1:-}" == "--preview" || "${1:-}" == "--dry-run" ]] && PREVIEW=1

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

# Check if command exists
require_cmd() {
    if ! command -v "$1" >/dev/null 2>&1; then
        err "$1 is not installed"; return 1
    fi
    ok "$1 found"
}

# Verify Silverblue environment
verify_silverblue() {
    if [[ ! -f /etc/os-release ]]; then
        err "Not running on Fedora Silverblue (no /etc/os-release)"
        return 1
    fi
    source /etc/os-release
    if [[ "${VARIANT_ID:-}" != "silverblue" ]] || ! command -v rpm-ostree >/dev/null 2>&1; then
        err "Not running on Fedora Silverblue (VARIANT_ID=${VARIANT_ID:-unknown}, rpm-ostree=$(command -v rpm-ostree >/dev/null && echo found || echo missing))"
        return 1
    fi
    FEDORA_VERSION="${VERSION_ID:-41}"
    ok "Fedora Silverblue $FEDORA_VERSION detected"
}

# Step 1: Check dependencies
do_deps() {
    section "1/3 · Checking dependencies"
    require_cmd distrobox
}

# Step 2: Choose container name and theme
do_configure() {
    section "2/3 · Configure container"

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

    # Check if container already exists
    if distrobox list --name-only 2>/dev/null | grep -qx "$CONTAINER_NAME"; then
        warn "container '$CONTAINER_NAME' already exists"
        local overwrite=""
        printf "  ${C_CYAN}Overwrite? [y/N]:${C_RESET} "
        read -r overwrite || true
        if [[ "$overwrite" =~ ^[Yy]$ ]]; then
            if [[ $PREVIEW -eq 1 ]]; then
                info "[preview] would remove existing container '$CONTAINER_NAME'"
            else
                info "removing existing container '$CONTAINER_NAME'..."
                run_with_spinner "removing container" distrobox rm -f "$CONTAINER_NAME"
                ok "container removed"
            fi
        else
            err "aborted"; exit 1
        fi
    fi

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

    if [[ $PREVIEW -eq 1 ]]; then
        info "[preview] would create distrobox container '$CONTAINER_NAME'"
        info "[preview]   image: fedora:$FEDORA_VERSION"
        info "[preview]   home: $CONTAINER_HOME"
        info "[preview]   theme: $CONTAINER_THEME"
    fi
}

# Step 3: Create container
do_create() {
    section "3/3 · Creating container"
    if [[ $PREVIEW -eq 1 ]]; then
        info "[preview] would run: distrobox create --name $CONTAINER_NAME --image fedora:$FEDORA_VERSION --home $CONTAINER_HOME"
        info "[preview] would set theme '$CONTAINER_THEME' in container ~/.env"
        ok "container '$CONTAINER_NAME' would be created (preview)"
    else
        info "creating distrobox container '$CONTAINER_NAME'..."
        mkdir -p "$CONTAINER_HOME"
        run_with_spinner "creating container" distrobox create --name "$CONTAINER_NAME" \
            --image "fedora:$FEDORA_VERSION" \
            --home "$CONTAINER_HOME"
        ok "container '$CONTAINER_NAME' created"

        # Write theme to container
        info "setting theme '$CONTAINER_THEME' in container..."
        distrobox enter "$CONTAINER_NAME" -- bash -c "printf '%s\n' '$CONTAINER_THEME' > ~/.env"
        ok "theme '$CONTAINER_THEME' set in container"
    fi
}

# Print completion message
do_finish() {
    printf "\n${C_BOLD}${C_GREEN}╔"; printf '═%.0s' $(seq 1 "$W"); printf "╗${C_RESET}\n"
    boxline " ${C_BOLD}Container created!${C_RESET}"
    boxline " ${C_DIM}Name: ${C_BOLD}$CONTAINER_NAME${C_RESET}"
    boxline " ${C_DIM}Theme: ${C_BOLD}$CONTAINER_THEME${C_RESET}"
    boxline " ${C_DIM}Enter with: distrobox enter $CONTAINER_NAME${C_RESET}"
    if [[ $PREVIEW -eq 1 ]]; then
        boxline " ${C_DIM}(preview) nothing was changed on disk${C_RESET}"
    fi
    printf "${C_BOLD}${C_GREEN}╚"; printf '═%.0s' $(seq 1 "$W"); printf "╝${C_RESET}\n\n"
}

main() {
    banner
    if [[ $PREVIEW -eq 1 ]]; then
        printf "  ${C_YELLOW}[!]${C_RESET} Preview mode — nothing will be installed or modified.\n\n"
    fi
    verify_silverblue || exit 1
    do_deps
    do_configure
    do_create
    do_finish
}

main "$@"