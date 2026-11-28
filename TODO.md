# TODO

## In Progress

## Next

### Fixes (from repo review, 2026-11-28)

- [ ] Verify container provisioning on a real Silverblue host (tested only with stubbed `distrobox`/`stow`): `--volume` mount, starship install, fish login shell persisting across `distrobox enter`

### Terminal colors (tmux owns the look)

- [ ] Verify tmux colors on a real tmux (untested here): `tmux show -g pane-colours`, `ls` colors, background, copy-mode box

### Starship

- [ ] `starship_mars.toml`: `format` sits below `[palettes.ares]`, so TOML parses it as a palette entry and the bracket layout is never applied (Starship falls back to its default format). Fix = move the `palette`/`[palettes.ares]` block below `format`. Mars is hands-off — only with explicit approval.
- [ ] `starship_mars.toml`: drop redundant `disabled = true` entries (modules not in `format` are not rendered) — hands-off, same as above
- [ ] Run `scripts/build-starship-themes.sh --check` in CI (with shellcheck)

### Features

- [ ] Add Git configuration (.gitconfig with aliases, signing, credential helper)
- [ ] Add SSH configuration (.ssh/config.d/ templates)
- [ ] Add health check script (scripts/doctor.sh)
- [ ] Add uninstall script (scripts/uninstall.sh)
- [ ] Create Kilo skill for AI-assisted theme creation (.kilo/skills/create-theme/)

## Later / Ideas

- [ ] Extract shared UI helpers into `scripts/lib/ui.sh`; drop `*_preview.sh` scripts in favor of the `--preview` flag
- [ ] Store theme in `~/.config/dotfiles/theme` instead of `~/.env` (generic name; overwritten unconditionally)
- [ ] Handle stow conflicts in bootstrap (detect pre-existing files, offer backup)
- [ ] fish: move `starship init` inside the interactive block; fix `l` alias stacking on `ls -lha`
- [ ] tmux: vim-tmux-navigator steals `C-l` (clear screen) without a vim config; tmux-sensible largely redundant on tmux 3.x
- [ ] Add support for a third theme
- [ ] Add Neovim configuration
- [ ] Add package installer script (scripts/install-packages.sh)
- [ ] Add distrobox container profiles (dev, work, personal)
- [ ] Add Containerfile for reproducible dev environments
- [ ] Add cheatsheet documentation (docs/cheatsheet.md)
- [ ] Add CI with shellcheck and stow tests

## Done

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
