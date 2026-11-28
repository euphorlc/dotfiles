# AGENTS.md

## Overview

This repository is a dotfiles collection managed with [GNU Stow](https://www.gnu.org/software/stow/). It provides configuration for Fish shell, Starship prompt, and tmux, with support for two color themes: **mars** and **vulcan**.

## Directory Structure

```
dotfiles/
├── .config/                       # Config files stowed to $HOME/.config
│   ├── fish/
│   │   ├── config.fish       # Fish shell config (theme routing, aliases)
│   │   ├── theme_mars.fish   # Mars Fish theme colors
│   │   └── theme_vulcan.fish # Vulcan Fish theme colors
│   ├── starship.toml         # Base Starship config
│   ├── starship_mars.toml    # Mars Starship theme
│   └── starship_vulcan.toml  # Vulcan Starship theme
├── .tmux.conf                # tmux config (prefix, bindings, TPM)
├── .tmux_theme_mars.conf     # Mars tmux theme
├── .tmux_theme_vulcan.conf   # Vulcan tmux theme
├── bootstrap.sh              # Clone repo, prompt theme, stow dotfiles
├── bootstrap_preview.sh      # Dry-run preview for bootstrap.sh
├── scripts/
│   ├── create-container.sh           # Create distrobox container (Silverblue)
│   └── create-container_preview.sh   # Dry-run preview for create-container.sh
├── .stow-local-ignore        # Stow ignore patterns
├── .gitignore                # Ignores fish_variables
├── AGENTS.md                 # This file (AI/contributor instructions)
├── CLAUDE.md                 # Imports AGENTS.md for Claude Code
├── README.md                 # User-facing install docs
└── TODO.md                   # Task tracking and known issues
```

## Theme System

Two themes are available, selected during bootstrap and stored in `~/.env` (the file contains only the theme name, e.g. `mars`):

- **mars** — Dark green & orange, minimalist, designed for a **pentesting environment**. Always shows `user⊶host`, directory and command duration; no git, language or docker modules. Fish theme: named ANSI colors (yellow/green).
- **vulcan** — Navy & seafoam cyan, powerline aesthetic with the full module set. Fish theme: hex color palette.

Theme routing happens in `config.fish` (sets `STARSHIP_CONFIG` and sources theme file) and `.tmux.conf` (sources theme file via `if-shell`). If `WORKSPACE_THEME` is unset, `config.fish` falls back to the base `starship.toml`.

### Starship config relationships

- `starship.toml` — the **base**: shared module definitions (OS symbols, directory substitutions, language modules, git, etc.).
- `starship_vulcan.toml` — **intended to inherit from the base** and only add its palette, powerline `format` and style overrides.
- `starship_mars.toml` — **standalone by design**. It is a separate pentesting theme and must not inherit from or be kept in sync with the base.

Starship has no include/inheritance mechanism: `STARSHIP_CONFIG` loads exactly one file. Today `starship_vulcan.toml` duplicates base content by hand; making the inheritance real is tracked in TODO.md. Until then, when editing a shared module in `starship.toml`, apply the same change to `starship_vulcan.toml` — **never to `starship_mars.toml`** unless explicitly asked.

Note: Starship only renders modules referenced in `format` (unless `$all` is used), so `disabled = true` is unnecessary for modules a theme's `format` omits.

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
4. Prints hint to run `scripts/create-container.sh`

**create-container.sh** (creates development container):
1. Verifies Silverblue environment; checks for `distrobox`, `stow` and `$DOTFILES_DIR` (default `~/.dotfiles`)
2. Prompts for container name (default: `dev-<host-theme>`)
3. Prompts for container theme (independent of host theme)
4. Creates container with `distrobox create --name <name> --image fedora:<version> --home ~/.local/share/distrobox-homes/<name> --volume $DOTFILES_DIR:$DOTFILES_DIR`
5. Writes container theme to `<container home>/.env` (from the host — it is a plain host directory)
6. Stows the dotfiles from the host into the container home with `stow --no-folding` (files linked individually, so the container's `~/.config` stays a real directory)
7. Provisions inside the container: `dnf install git fish tmux`, starship (dnf, falling back to the official installer), and fish as login shell. Output goes to `<container home>/.dotfiles-provision.log`

The container has a **separate home**; the `--volume` mount puts the repo at the same path inside the container so stow's relative symlinks resolve.

**Per-environment isolation** (handled in `config.fish`):
- `WORKSPACE_THEME` is always re-read from `~/.env`, because distrobox passes the host environment (including the host's `WORKSPACE_THEME`) into the container.
- Inside a container (`CONTAINER_ID` is set by distrobox), `TMUX_TMPDIR` is set to `/tmp/distrobox-tmux-$CONTAINER_ID`, so each container gets its own tmux server instead of attaching to the host's `main` session.

Host and container can have different themes. On regular Linux/WSL, only `bootstrap.sh` is used.

## Script Conventions

All scripts use `set -euo pipefail`. Keep in mind:

- **Cross-step state is global and UPPERCASE** (`THEME`, `CONTAINER_NAME`, `CONTAINER_THEME`, `CONTAINER_HOME`). Use `local` only for values used within one function — under `set -u`, a `local` read from another step function is an unbound-variable crash.
- **Long-running commands go through `run_with_spinner "message" cmd args...`**. It waits on the specific PID and propagates the exit code. Never use `cmd & spinner $!; wait` — a bare `wait` always returns 0 and hides failures.
- To run a command in another directory, wrap it in a small function (e.g. `stow_dotfiles`) and pass the function name; it runs in a background subshell so `cd` does not leak.
- Every mutating step must honor `PREVIEW=1` (`--preview` / `--dry-run`).
- `*_preview.sh` scripts duplicate their real counterparts; until they are removed (see TODO.md), mirror UI/flow changes in both.
- Check scripts with `bash -n` (and `shellcheck` if available) before committing.

## AI-Assisted Workflow

When making changes with AI assistance:

- **Config files** live at repo root (`.config/`, `.tmux.conf`, etc.). Edit them there; they are symlinked to `$HOME` via stow.
- **Adding a new theme** requires: new `starship_<name>.toml`, new `theme_<name>.fish`, new `.tmux_theme_<name>.conf`, and updates to `config.fish` and `.tmux.conf` routing.
- **Theme parity**: changes to shared modules in base `starship.toml` should be reflected in `starship_vulcan.toml`. Mars is independent — see *Starship config relationships*. Fish and tmux theme files should keep the same set of variables/options across themes.
- **Stow compatibility**: files must remain in their stow-compatible positions at repo root. Do not add files directly to `$HOME` paths. Any new repo-only file (docs, scripts, tooling) **must** be added to `.stow-local-ignore`, or stow will symlink it into `$HOME`.
- **No secrets**: never commit credentials, tokens, or personal data.
- **Test changes** by running `bootstrap.sh --preview` or manually running `stow -t $HOME .` from the repo root.
