# AGENTS.md

## Overview

This repository is a dotfiles collection managed with [GNU Stow](https://www.gnu.org/software/stow/). It provides configuration for Fish shell, Starship prompt, and tmux, with support for two color themes: **mars** and **vulcan**.

## Directory Structure

```
dotfiles/
├── home/                    # All config files stowed to $HOME
│   ├── .config/
│   │   ├── fish/
│   │   │   ├── config.fish       # Fish shell config (theme routing, aliases)
│   │   │   ├── theme_mars.fish   # Mars Fish theme colors
│   │   │   └── theme_vulcan.fish # Vulcan Fish theme colors
│   │   ├── starship.toml         # Base Starship config
│   │   ├── starship_mars.toml    # Mars Starship theme
│   │   └── starship_vulcan.toml  # Vulcan Starship theme
│   ├── .tmux.conf                # tmux config (prefix, bindings, TPM)
│   ├── .tmux_theme_mars.conf     # Mars tmux theme
│   └── .tmux_theme_vulcan.conf   # Vulcan tmux theme
├── bootstrap.sh                  # Clone repo, prompt theme, stow dotfiles
├── bootstrap_preview.sh          # Dry-run preview for bootstrap.sh
├── create-container.sh           # Create distrobox container (Silverblue)
├── create-container_preview.sh   # Dry-run preview for create-container.sh
├── .stow-local-ignore            # Stow ignore patterns
├── .gitignore                    # Ignores fish_variables
├── AGENTS.md                     # This file
└── TODO.md                       # Task tracking
```

## Theme System

Two themes are available, selected during bootstrap and stored in `~/.env`:

- **mars** — Dark green & orange, minimalist for pentesting. Disables most Starship modules (git, languages, docker). Fish theme: yellow/green.
- **vulcan** — Navy & seafoam cyan, powerline aesthetic with full module set. Fish theme: hex color palette.

Theme routing happens in `config.fish` (sets `STARSHIP_CONFIG` and sources theme file) and `.tmux.conf` (sources theme file via `if-shell`).

## Bootstrap Process

1. `bootstrap.sh` checks for `git` and `stow`
2. Clones repo to `~/.dotfiles` (or updates if exists)
3. Prompts for theme choice, writes to `~/.env`
4. Runs `stow -t $HOME .` to symlink all files

Preview mode: `bootstrap.sh --preview` runs without mutations.

## Conventional Commits

This project follows [Conventional Commits](https://www.conventionalcommits.org/):

```
<type>(<scope>): <description>
```

**Types:** `feat`, `fix`, `docs`, `style`, `refactor`, `test`, `chore`, `ci`

**Scopes:** `config`, `theme`, `bootstrap`, `docs`, `ci`

Examples:
- `feat(theme): add solarized theme`
- `fix(bootstrap): handle missing stow command`
- `docs: update AGENTS.md structure`

## Commit Granularity

Prefer small, focused changes — one concern per commit. Split large changes into multiple commits with clear scope.

## Silverblue & Distrobox Support

On Fedora Silverblue (immutable host), setup uses two scripts:

**bootstrap.sh** (runs on host):
1. Detects Silverblue via `/etc/os-release` (`VARIANT_ID=silverblue`) and `rpm-ostree` presence
2. Prompts for host theme (mars/vulcan), writes to `~/.env`
3. Stows dotfiles to host `$HOME`
4. Prints hint to run `create-container.sh`

**create-container.sh** (creates development container):
1. Verifies Silverblue environment
2. Prompts for container name (default: `dev-<host-theme>`)
3. Prompts for container theme (independent of host theme)
4. Creates container with `distrobox create --name <name> --image fedora:<version> --home ~/.local/share/distrobox-homes/<name>`
5. Writes container theme to container's `~/.env`
6. Container shares host's home directory (dotfiles available via distrobox mount)

Host and container can have different themes. On regular Linux/WSL, only `bootstrap.sh` is used.

## AI-Assisted Workflow

When making changes with AI assistance:

- **Config files** live under `home/`. Edit them there; they are symlinked to `$HOME` via stow.
- **Adding a new theme** requires: new `starship_<name>.toml`, new `theme_<name>.fish`, new `.tmux_theme_<name>.conf`, and updates to `config.fish` and `.tmux.conf` routing.
- **Preserve theme parity**: changes to base `starship.toml` should be reflected across theme variants where applicable.
- **Stow compatibility**: files must remain in their stow-compatible positions within `home/`. Do not add files directly to `$HOME` paths.
- **No secrets**: never commit credentials, tokens, or personal data.
- **Test changes** by running `bootstrap.sh --preview` or manually running `stow -t $HOME .` from the repo root.
