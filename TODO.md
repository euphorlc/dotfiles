# TODO

## In Progress

## Next

### Fixes (from repo review, 2026-11-28)

- [ ] `bootstrap.sh`: `REPO_URL` defaults to `YOUR_USERNAME` placeholder, so the README curl one-liner clones a nonexistent repo
- [ ] `.gitignore`: stale `home/.config/fish/fish_variables` path; should be `.config/fish/fish_variables`
- [ ] Container provisioning: container uses a separate `--home`, so it gets no stowed dotfiles, and `fedora` image lacks fish/starship/tmux/stow
- [ ] `config.fish`: `TMUX_TMPDIR` theme detection is dead code (nothing sets it); host and container may share one tmux server — use per-theme `TMUX_TMPDIR` or `tmux -L <theme>`
- [ ] tmux: TPM is never installed by bootstrap, so `run '~/.tmux/plugins/tpm/tpm'` errors on first start
- [ ] `create-container.sh`: write container theme directly to `$CONTAINER_HOME/.env` instead of a `distrobox enter` round-trip

### Starship restructure

- [ ] Make `starship.toml` the real base of shared module definitions
- [ ] Make `starship_vulcan.toml` inherit from the base (Starship has no includes — e.g. generate it from base + a vulcan overlay with a merge script, and check the generated file in so stow still works)
- [ ] Keep `starship_mars.toml` standalone (pentesting theme); drop its redundant `disabled = true` entries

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
- [ ] fish: move `starship init` inside the interactive block; reconsider `LC_ALL`; fix `l` alias stacking on `ls -lha`
- [ ] tmux: vim-tmux-navigator steals `C-l` (clear screen) without a vim config; tmux-sensible largely redundant on tmux 3.x
- [ ] Add support for a third theme
- [ ] Add Neovim configuration
- [ ] Add package installer script (scripts/install-packages.sh)
- [ ] Add distrobox container profiles (dev, work, personal)
- [ ] Add Containerfile for reproducible dev environments
- [ ] Add cheatsheet documentation (docs/cheatsheet.md)
- [ ] Add CI with shellcheck and stow tests

## Done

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
