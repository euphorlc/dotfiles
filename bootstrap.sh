#!/usr/bin/env bash
# .dotfiles/bootstrap.sh
# Dotfiles bootstrap script
# Clones the dotfiles repository, lets you pick a terminal theme, and stows
# everything into your home directory.
# Supports Fedora Silverblue (distrobox containers) and regular Linux/WSL.

set -euo pipefail

# Configuration
REPO_URL="${DOTFILES_REPO_URL:-https://github.com/YOUR_USERNAME/dotfiles.git}"
DOTFILES_DIR="${DOTFILES_DIR:-$HOME/.dotfiles}"
ENV_FILE="$HOME/.env"
PREVIEW=0

[[ "${1:-}" == "--preview" || "${1:-}" == "--dry-run" ]] && PREVIEW=1

# Environment detection results
IS_SILVERBLUE=0
FEDORA_VERSION="41"
container_name=""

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

# Check if command exists
require_cmd() {
    if ! command -v "$1" >/dev/null 2>&1; then
        err "$1 is not installed"; return 1
    fi
    ok "$1 found"
}

# Detect environment (Silverblue vs regular Linux)
detect_environment() {
    IS_SILVERBLUE=0
    FEDORA_VERSION="41"
    if [[ -f /etc/os-release ]]; then
        source /etc/os-release
        if [[ "${VARIANT_ID:-}" == "silverblue" ]] && command -v rpm-ostree >/dev/null 2>&1; then
            IS_SILVERBLUE=1
            FEDORA_VERSION="${VERSION_ID:-41}"
        fi
    fi
}

# Step 1: Check dependencies
do_deps() {
    section "1/4 · Checking dependencies"
    require_cmd git
    require_cmd stow
    if [[ $IS_SILVERBLUE -eq 1 ]]; then
        require_cmd distrobox
    fi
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
        (cd "$DOTFILES_DIR" && git pull --ff-only) & spinner $! "updating dotfiles"
        wait
        ok "repository up to date"
    else
        git clone --depth 1 "$REPO_URL" "$DOTFILES_DIR" & spinner $! "cloning dotfiles"
        wait
        ok "repository cloned"
    fi
}

# Step 3: Choose theme and (on Silverblue) create distrobox container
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
        # Silverblue: create distrobox container
        default_container="dev-$THEME"
        container_name=""
        printf "\n  ${C_BOLD}Distrobox container name${C_RESET} ${C_DIM}[default: $default_container]:${C_RESET} "
        read -r container_name || true
        [[ -z "$container_name" ]] && container_name="$default_container"

        # Check if container already exists
        if distrobox list --name-only 2>/dev/null | grep -qx "$container_name"; then
            warn "container '$container_name' already exists"
            local overwrite=""
            printf "  ${C_CYAN}Overwrite? [y/N]:${C_RESET} "
            read -r overwrite || true
            if [[ "$overwrite" =~ ^[Yy]$ ]]; then
                if [[ $PREVIEW -eq 1 ]]; then
                    info "[preview] would remove existing container '$container_name'"
                else
                    info "removing existing container '$container_name'..."
                    distrobox rm -f "$container_name" & spinner $! "removing container"
                    wait
                    ok "container removed"
                fi
            else
                err "aborted"; exit 1
            fi
        fi

        local container_home="$HOME/.local/share/distrobox-homes/$container_name"
        if [[ $PREVIEW -eq 1 ]]; then
            info "[preview] would create distrobox container '$container_name'"
            info "[preview]   image: fedora:$FEDORA_VERSION"
            info "[preview]   home: $container_home"
            info "[preview] would write theme '$THEME' to host $ENV_FILE"
            info "[preview] would write theme '$THEME' to container ~/.env"
        else
            info "creating distrobox container '$container_name'..."
            mkdir -p "$container_home"
            distrobox create --name "$container_name" \
                --image "fedora:$FEDORA_VERSION" \
                --home "$container_home" & spinner $! "creating container"
            wait
            ok "container '$container_name' created"

            # Write theme to container
            info "setting theme '$THEME' in container..."
            distrobox enter "$container_name" -- bash -c "printf '%s\n' '$THEME' > ~/.env"
            ok "theme set in container"

            # Write theme to host
            printf '%s\n' "$THEME" > "$ENV_FILE"
            ok "theme '$THEME' saved to host $ENV_FILE"
        fi
    else
        # Regular Linux/WSL: just write theme to ~/.env
        if [[ $PREVIEW -eq 1 ]]; then
            info "[preview] would write WORKSPACE_THEME=$THEME to $ENV_FILE"
        else
            printf '%s\n' "$THEME" > "$ENV_FILE"
            ok "theme '$THEME' saved to $ENV_FILE"
        fi
    fi
}

# Step 4: Stow dotfiles
do_stow() {
    section "4/4 · Stowing dotfiles"
    info "Target: ${C_DIM}$HOME${C_RESET}"
    if [[ $PREVIEW -eq 1 ]]; then
        info "[preview] would run: stow -t $HOME .  (from $DOTFILES_DIR)"
    else
        (cd "$DOTFILES_DIR" && stow -t "$HOME" .) & spinner $! "stowing dotfiles"
        wait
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
    if [[ $IS_SILVERBLUE -eq 1 ]]; then
        boxline " ${C_DIM}Container: ${C_BOLD}$container_name${C_RESET}"
        boxline " ${C_DIM}Enter with: distrobox enter $container_name${C_RESET}"
    else
        boxline " ${C_DIM}Reload your shell or start a new terminal to apply.${C_RESET}"
    fi
    printf "${C_BOLD}${C_GREEN}╚"; printf '═%.0s' $(seq 1 "$W"); printf "╝${C_RESET}\n\n"
}

main() {
    detect_environment
    banner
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
