# dotfiles

Personal dotfiles for Fish shell, Starship prompt, and tmux with two themes: **mars** and **vulcan**.

## Themes

- **mars** — Dark green & orange, minimalist for pentesting
- **vulcan** — Navy & seafoam cyan, powerline aesthetic with full module set

## Installation

### Regular Linux / WSL

```bash
bash -c "$(curl -fsSL https://raw.githubusercontent.com/euphorlc/dotfiles/main/bootstrap.sh)"
```

Or clone and run locally:

```bash
git clone https://github.com/euphorlc/dotfiles.git ~/.dotfiles
cd ~/.dotfiles
./bootstrap.sh
```

### Fedora Silverblue

1. Run bootstrap on the host (installs dotfiles, sets host theme):
   ```bash
   bash -c "$(curl -fsSL https://raw.githubusercontent.com/euphorlc/dotfiles/main/bootstrap.sh)"
   ```

2. Create a development container:
   ```bash
   ~/.dotfiles/scripts/create-container.sh
   ```

3. Enter the container:
   ```bash
   distrobox enter dev-mars  # or your container name
   ```

## Preview Mode

Test without making changes:

```bash
./bootstrap.sh --preview
./scripts/create-container.sh --preview
```

## Uninstall

```bash
~/.dotfiles/scripts/uninstall.sh            # add --preview to see what it would do
```

Removes every link into the repo from your home directory (and `~/.env`), then
offers to restore the files bootstrap backed up to `~/.dotfiles-backup/`.
Existing files are never overwritten. The repository (`~/.dotfiles`) and tmux
plugins (`~/.tmux/plugins`) are left in place; delete them by hand if unwanted.

## Requirements

- `git`
- `stow`
- `fish` (shell)
- `starship` (prompt)
- `tmux` (terminal multiplexer)
- `awk` (used by the tmux plugin manager; missing on minimal Fedora: `dnf install gawk`)
- `distrobox` (Silverblue only)

## Structure

```
dotfiles/
├── .config/                       # Configs stowed to $HOME/.config
│   ├── fish/
│   └── starship*.toml
├── .tmux.conf
├── .tmux_theme_*.conf
├── bootstrap.sh             # Install dotfiles (all platforms)
├── bootstrap_preview.sh     # Preview mode
├── scripts/
│   ├── create-container.sh      # Create distrobox container (Silverblue)
│   ├── create-container_preview.sh
│   └── uninstall.sh             # Remove links, restore backed-up files
├── ...
```