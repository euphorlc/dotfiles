# TODO

## In Progress

## Next

### Manual tests pending

- [ ] Verify tmux save/restore on a real machine: `tmux kill-server`, start tmux (plugins install), `Prefix + C-s` shows "Tmux environment saved!", `Prefix + C-r` restores. Existing containers need `sudo dnf install -y gawk` first
- [ ] Try `scripts/uninstall.sh --preview` (then a real uninstall + bootstrap) on a test machine
- [ ] Verify quick fixes on a real machine: `Ctrl+L` clears, `l` lists in columns, no `Esc` delay in fish, mars shows the two-line bracket prompt

### Starship

- [ ] `starship_mars.toml`: drop redundant `disabled = true` entries (modules not in `format` are not rendered). Mars is hands-off — only with explicit approval.

### Features

- [ ] Add Git configuration (.gitconfig with aliases, signing, credential helper)
- [ ] Add SSH configuration (.ssh/config.d/ templates)
- [ ] Add health check script (scripts/doctor.sh)
- [ ] Create Kilo skill for AI-assisted theme creation (.kilo/skills/create-theme/)

## Later / Ideas

- [ ] Extract shared UI helpers into `scripts/lib/ui.sh`; drop `*_preview.sh` scripts in favor of the `--preview` flag
- [ ] Store theme in `~/.config/dotfiles/theme` instead of `~/.env` (generic name; overwritten unconditionally)
- [ ] Add support for a third theme
- [ ] Add Neovim configuration
- [ ] Add package installer script (scripts/install-packages.sh)
- [ ] Add distrobox container profiles (dev, work, personal)
- [ ] Add Containerfile for reproducible dev environments
- [ ] Add cheatsheet documentation (docs/cheatsheet.md)

## Done

- [x] `scripts/uninstall.sh`: removes links into the repo (and `~/.env`), restores the latest `~/.dotfiles-backup/` without overwriting anything; `--preview`; covered by CI (preview, decline, restore with a skipped item, no backup, re-bootstrap)
- [x] tmux: resurrect/continuum were never installed, so `Prefix + C-s`/`C-r` did nothing. The auto-install ran TPM's `install_plugins` before `TMUX_PLUGIN_MANAGER_PATH` was set and silently aborted; now the variable is set first and missing plugins are installed on every server start (~35 ms when nothing is missing). Also: TPM needs `awk`, missing on minimal Fedora, so containers now install `gawk`. CI checks the plugins install and the keys are bound
- [x] First CI run passed on GitHub (ubuntu-24.04): conflict backup / old-link pruning verified with stow 2.3.1 in throwaway HOMEs
- [x] CI (`.github/workflows/ci.yml`): `bash -n` + shellcheck, `fish -n`, TOML parse, `build-starship-themes.sh --check`, and `scripts/test-bootstrap.sh` (end-to-end bootstrap in throwaway HOMEs: stow allowlist, fresh/repeat install, prune, conflict backup/decline, tmux themes resolve)
- [x] shellcheck clean at warning level: removed unused color variables and `PREVIEW=1` in preview scripts
- [x] Verified by user: tmux `%hidden` palette variables expand (status bar/background unchanged)
- [x] Verified by user: container provisioning on a real Silverblue host
- [x] Verified by user: fish greeting removed
- [x] `.stow-local-ignore`: directory patterns had a trailing slash (`^/scripts/`), which stow never matches, so `scripts/`, `themes/` and `.kilo/` were stowed into `$HOME`
- [x] bootstrap: prune old links into the repo (deleted or now-ignored files, e.g. `~/scripts/*`, `~/.tmux_colors_*.conf`)
- [x] bootstrap: handle stow conflicts: list files in the way, ask, back them up to `~/.dotfiles-backup/<timestamp>/` (tested with real stow 2.4.1)
- [x] Merge `.tmux_colors_<name>.conf` into `.tmux_theme_<name>.conf`: one file per theme with a `%hidden` palette section; shell area and status bar reference the same named colors (verified to resolve to the exact same settings as before)
- [x] Mars Starship layout applied: moved `[palettes.ares]` below `format` (approved by user); parses identically to the intended config
- [x] fish: `starship init` only in interactive shells; `l` alias bypasses the `ls -lha` alias
- [x] tmux: removed tmux-sensible and vim-tmux-navigator (freed `C-l`); kept their useful bits as `escape-time 10` and `focus-events on`
- [x] tmux colors verified on Ubuntu 26.04 (tmux 3.6)
- [x] Drop `build-tmux-colors.sh`: `.tmux_colors_<name>.conf` are hand-edited; Ptyxis palettes moved to `.local/share/org.gnome.Ptyxis/palettes/` (stowed where Ptyxis reads them) and kept in sync by hand
- [x] fish: disable the welcome greeting (`set -g fish_greeting`)
- [x] fish: stop forcing `LC_ALL`/`LANGUAGE`; set `LANG=en_US.UTF-8` only when that locale is installed (Ubuntu 26.04 WSL has only C.UTF-8 → setlocale warnings)
- [x] fish: export `SHELL` as fish before starting tmux, so tmux panes run fish even when the login shell is bash
- [x] tmux owns terminal colors: `scripts/build-tmux-colors.sh` generates `.tmux_colors_<name>.conf` (background/foreground, 16 ANSI colors, cursor) from `themes/ptyxis/<name>.palette`; tmux themes source it and style copy mode
- [x] `bootstrap.sh`: stow with `--no-folding`, and repair directories folded by earlier runs (found on a fresh WSL install: `~/.config -> .dotfiles/.config`, so every app wrote its config into the repo)
- [x] Starship restructure: `starship.toml` is now vulcan's layout with role-named colors + ANSI default palette; `starship_vulcan.toml` is generated from it + `themes/starship/vulcan.toml` by `scripts/build-starship-themes.sh` (verified to resolve identically to the original vulcan config). Also fixes vulcan's `format` having been parsed inside `[palettes.vulcan]`.
- [x] `create-container.sh`: stow dotfiles into the container home and install git/fish/tmux/starship inside the container
- [x] `config.fish`: replace dead `TMUX_TMPDIR` theme detection; always read `~/.env` (container no longer inherits host theme); per-container tmux server via `CONTAINER_ID`
- [x] `bootstrap.sh`: default `REPO_URL` pointed at a `YOUR_USERNAME` placeholder; now the real repo
- [x] `.gitignore`: fix stale `home/.config/fish/fish_variables` path
- [x] tmux: auto-install TPM and plugins on first start
- [x] `create-container.sh`: write container theme directly to `$CONTAINER_HOME/.env` (no `distrobox enter` round-trip)
- [x] Fix `create-container.sh` crash: `container_name` was `local` to `do_configure` but read by later steps under `set -u` (now global `CONTAINER_NAME`; also in preview script)
- [x] Fix spinner hiding failures: bare `wait` always returned 0; added `run_with_spinner` that waits on the PID and propagates the exit code
- [x] Add CLAUDE.md (imports AGENTS.md) and stow-ignore it
- [x] Restructure config files into `home/` directory (later reverted to flat root, below)
- [x] Create AGENTS.md with repository documentation
- [x] Add conventional commits convention
- [x] Add small commit convention to AGENTS.md
- [x] Simplify bootstrap.sh to clone/theme/stow only
- [x] Add create-container.sh for Silverblue distrobox
- [x] Add create-container_preview.sh
- [x] Update bootstrap_preview.sh (simplified)
- [x] Update AGENTS.md with two-script workflow
- [x] Add README.md with installation instructions
- [x] Restructure to flat root with stow ignore patterns
- [x] Move config files to repo root
- [x] Move container scripts to scripts/
- [x] Update .stow-local-ignore for flat structure
