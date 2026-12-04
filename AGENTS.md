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
│   ├── starship.toml         # Base Starship layout (role-named colors + default palette)
│   ├── starship_mars.toml    # Mars Starship theme (standalone, hand-written)
│   └── starship_vulcan.toml  # Vulcan Starship theme (GENERATED - do not edit)
├── .local/share/org.gnome.Ptyxis/palettes/   # Stowed to ~/.local/share/... (Ptyxis on Silverblue)
│   ├── mars.palette          # Mars terminal palette (fg/bg/cursor + 16 colors)
│   └── vulcan.palette        # Vulcan terminal palette
├── themes/                   # Build inputs (not stowed)
│   └── starship/
│       └── vulcan.toml       # Vulcan Starship palette
├── .tmux.conf                # tmux config (prefix, bindings, TPM)
├── .tmux_theme_mars.conf     # Mars tmux theme (palette, pane colors, status bar, copy mode)
├── .tmux_theme_vulcan.conf   # Vulcan tmux theme
├── bootstrap.sh              # Clone repo, prompt theme, stow dotfiles
├── bootstrap_preview.sh      # Dry-run preview for bootstrap.sh
├── scripts/
│   ├── build-starship-themes.sh      # Generate starship_<name>.toml from base + palette
│   ├── create-container.sh           # Create distrobox container (Silverblue)
│   ├── create-container_preview.sh   # Dry-run preview for create-container.sh
│   ├── uninstall.sh                  # Remove links into the repo, restore latest backup
│   └── test-bootstrap.sh             # End-to-end bootstrap test in throwaway HOMEs (CI)
├── .github/workflows/ci.yml  # CI: shellcheck, syntax checks, bootstrap test
├── .stow-local-ignore        # Stow ignore patterns
├── .gitignore                # Ignores fish_variables
├── AGENTS.md                 # This file (AI/contributor instructions)
├── CLAUDE.md                 # Imports AGENTS.md for Claude Code
├── README.md                 # User-facing install docs
└── TODO.md                   # Task tracking and known issues
```

## Theme System

Two themes are available, selected during bootstrap and stored in `~/.env` (the file contains only the theme name, e.g. `mars`):

- **mars** — Dark green & orange, minimalist, designed for a **pentesting environment**. Always shows `user⊶host`, directory and command duration; no git, language or docker modules. Fish theme: hex colors from the mars palette (yellow/orange).
- **vulcan** — Navy & seafoam cyan, powerline aesthetic with the full module set. Fish theme: hex color palette.

Theme routing happens in `config.fish` (sets `STARSHIP_CONFIG` and sources theme file) and `.tmux.conf` (sources theme file via `if-shell`). If `WORKSPACE_THEME` is unset, `config.fish` falls back to the base `starship.toml`.

### Starship config relationships

- `.config/starship.toml` — the **base layout**: vulcan's powerline design (format, segments, modules, symbols) with colors referenced only by **role names** (`user_bg`, `user_fg`, `root_bg`, `root_fg`, `dir_bg`, `dir_fg`, `git_bg`, `git_fg`, `lang_bg`, `lang_fg`, `env_bg`, `env_fg`, `time_bg`, `time_fg`, `prompt_ok`, `prompt_err`, `prompt_vim`, `prompt_vim_replace`, `prompt_vim_visual`). It ends with a `# @default-palette` marker and a `[palettes.default]` table of ANSI colors, which is both the role reference and the standalone fallback.
- `themes/starship/<name>.toml` — a theme's **palette only**: a `[palettes.<name>]` table defining every role.
- `.config/starship_<name>.toml` — **generated** by `scripts/build-starship-themes.sh` = base (minus its header and default palette, with `palette = '<name>'`) + the theme palette. **Never edit generated files**; edit the base (layout) or the palette (colors) and rebuild.
- `.config/starship_mars.toml` — **standalone by design** (pentesting theme). Not generated, does not use the base, and **must not be modified** unless explicitly asked. The build script refuses a `themes/starship/mars.toml`.

Starship has no include mechanism (`STARSHIP_CONFIG` loads exactly one file), which is why themes are generated and the output is committed (stow links the generated files).

Workflow:
- Changed `starship.toml` or a palette → run `scripts/build-starship-themes.sh` and commit the regenerated files with the change.
- `scripts/build-starship-themes.sh --check` exits 1 if any generated file is stale (suitable for CI).
- Adding a role → add it to `[palettes.default]` and to every `themes/starship/*.toml` (the build fails on missing roles).

TOML gotcha: top-level keys (`format`, `palette`, …) must come **before** the first `[table]` header, or TOML assigns them to that table. Keep `format` above any `[palettes.*]` table.

Note: Starship only renders modules referenced in `format` (unless `$all` is used), so `disabled = true` is unnecessary for modules a theme's `format` omits.

### Terminal colors (tmux owns the look)

Starship and fish use fixed hex colors, but the pane background, default text color and the 16 ANSI colors used by other programs (`ls`, `grep`, `git`, fish's greeting) normally come from the outer terminal. To make themes look the same in any terminal, tmux sets them:

- `.tmux_theme_<name>.conf` — one hand-written file per theme, in sections:
  1. **Palette**: every color defined once as a tmux variable, `%hidden NAME="#RRGGBB"` (tmux 3.2+; hidden = not exported to the shell). `BG`, `FG`, `CURSOR`, `COLOR0`..`COLOR15` mirror the Ptyxis palette; tmux-only extras get descriptive names (e.g. vulcan's `DEEP_TEAL`).
  2. **Shell area**: `window-style`/`window-active-style` (bg + fg), `pane-colours[0..15]`, `cursor-colour`.
  3. **Copy mode** and **status bar** (status line, borders, messages).
  Everything below the palette references colors only as `"$NAME"`, so changing one palette line recolors the shell area and the status bar together.
- `.local/share/org.gnome.Ptyxis/palettes/<name>.palette` — the same colors as a Ptyxis palette, stowed to where Ptyxis (Fedora Silverblue's terminal) reads palettes. **Keep it in sync with the tmux theme's palette section by hand**: `Background`/`Foreground`/`Cursor` ↔ `BG`/`FG`/`CURSOR`, `ColorN` ↔ `COLORN`.

tmux variable gotchas: `$NAME` expands only unquoted or inside **double** quotes (never single quotes); use only direct hex values in `%hidden` (referencing another variable there is undocumented); watch for invisible powerline glyphs (e.g. U+E0B0) in status formats when editing.

Version notes: `pane-colours`/`cursor-colour` need tmux 3.3+ and `copy-mode-position-style`/`copy-mode-selection-style` need 3.6+; they are set with `set -gq` so older tmux skips them instead of erroring (`mode-style` covers copy mode before 3.6). Outside tmux (e.g. VS Code's terminal) the terminal's own colors still apply.

## Bootstrap Process

1. `bootstrap.sh` checks for `git` and `stow`
2. Clones repo to `~/.dotfiles` (or updates if exists)
3. Prompts for theme choice, writes to `~/.env`
4. Repairs directories folded by an earlier stow (`$HOME/<dir>` symlinked to the repo's `<dir>`, e.g. `~/.config -> .dotfiles/.config`): replaces the link with a real directory and moves files apps wrote through it (untracked/gitignored files in the repo) back into `$HOME`
5. Gets the exact list of links stow will create from stow itself (`stow -n -v` into an empty temp dir, parsing `LINK:` lines), then:
   - **prunes old links**: links in `$HOME` (top level and repo directories, non-recursive) that point into the repo but are no longer in that list (file deleted or now ignored), removing parent dirs left empty
   - **backs up conflicts**: anything at a link location that is not already our link (file, directory, foreign symlink, or a parent that is a foreign symlink/non-directory) is listed and, after a `[Y/n]` prompt, moved to `~/.dotfiles-backup/<YYYYmmdd-HHMMSS>/` keeping its relative path. Answering `n` aborts without changes
6. Runs `stow --no-folding -t $HOME .` to symlink all files individually

Preview mode: `bootstrap.sh --preview` runs without mutations.

## Uninstall

`scripts/uninstall.sh [--preview]` (repo defaults to the one the script lives in; override with `DOTFILES_DIR`):

1. Removes every link in `$HOME` that points into the repo (same non-recursive scan as bootstrap's pruning: `$HOME` plus the repo's directories), removing parent dirs left empty, and `~/.env` if it holds only a theme name. Asks `[Y/n]` first; `n` exits 1 with nothing changed.
2. Offers to restore the newest `~/.dotfiles-backup/<timestamp>/`: moves each entry back unless something exists at that path again (then it is skipped and stays in the backup). An emptied backup directory is removed; older backups are left alone.

It never deletes the repo or `~/.tmux/plugins`. No `_preview.sh` twin: it uses the `--preview` flag only.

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
7. Provisions inside the container: `dnf install git fish tmux gawk` (gawk: TPM needs awk, which minimal Fedora images lack), starship (dnf, falling back to the official installer), and fish as login shell. Output goes to `<container home>/.dotfiles-provision.log`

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
- Always stow with `--no-folding`. Without it, stow links a whole directory (e.g. `~/.config`) into the repo when it does not exist yet, and every app then writes its config into the repo.
- `*_preview.sh` scripts duplicate their real counterparts; until they are removed (see TODO.md), mirror UI/flow changes in both.
- Check scripts with `bash -n` and `shellcheck --severity=warning` before committing (CI enforces both). Notes such as SC2059 (color variables in `printf` formats) are intentional and not checked; silence a deliberate warning with an inline `# shellcheck disable=SCxxxx  # reason`.

## CI

`.github/workflows/ci.yml` runs on every push to `main` and on pull requests (ubuntu-24.04: stow 2.3.1, tmux 3.4):

- `bash -n` + `shellcheck --severity=warning` on all scripts
- `fish -n` on the fish files; every Starship TOML parses (`tomllib`)
- `scripts/build-starship-themes.sh --check` (generated themes up to date)
- `scripts/test-bootstrap.sh`: snapshots the working tree (tracked files, uncommitted changes included) into a temp repo and runs `bootstrap.sh` in throwaway HOMEs: stow links only config files (allowlist: `.config/`, `.local/share/org.gnome.Ptyxis/palettes/`, `.tmux*`), fresh install, repeat run, pruning old links, conflict backup and decline, and tmux loading each theme with colors resolved to hex. Run it locally before pushing; it needs `git`, `stow`, `tmux` and touches nothing real.

When a new config location is added (e.g. `.gitconfig`, `.ssh/`), extend the allowlist in `scripts/test-bootstrap.sh`.

## AI-Assisted Workflow

When making changes with AI assistance:

- **Config files** live at repo root (`.config/`, `.tmux.conf`, etc.). Edit them there; they are symlinked to `$HOME` via stow.
- **Adding a new theme** requires: new `themes/starship/<name>.toml` palette (then run `scripts/build-starship-themes.sh` to generate `starship_<name>.toml`), new `theme_<name>.fish`, new `.tmux_theme_<name>.conf` (copy an existing one and change its palette section) plus a matching `.local/share/org.gnome.Ptyxis/palettes/<name>.palette`, and updates to `config.fish` routing, `.tmux.conf` routing, and the theme prompts in `bootstrap.sh` / `create-container.sh` (and their preview scripts).
- **Theme parity**: Starship parity is automatic for generated themes — change the base and rebuild. Mars is independent — see *Starship config relationships*. Fish and tmux theme files should keep the same set of variables/options across themes.
- **Stow compatibility**: files must remain in their stow-compatible positions at repo root. Do not add files directly to `$HOME` paths. Any new repo-only file (docs, scripts, tooling) **must** be added to `.stow-local-ignore`, or stow will symlink it into `$HOME`. Ignore directories **without a trailing slash** (`^/scripts`, not `^/scripts/`): stow matches patterns against paths that never end in `/`, so a trailing slash silently ignores nothing. Verify with `stow -n -v --no-folding -t "$(mktemp -d)" .` from the repo root — only real config files should appear as `LINK:` lines.
- **No secrets**: never commit credentials, tokens, or personal data.
- **Test changes** with `scripts/test-bootstrap.sh` (safe, throwaway HOMEs), `bootstrap.sh --preview`, or manually running `stow --no-folding -t $HOME .` from the repo root.
