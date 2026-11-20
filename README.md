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
   ~/.dotfiles/create-container.sh
   ```

3. Enter the container:
   ```bash
   distrobox enter dev-mars  # or your container name
   ```

## Preview Mode

Test without making changes:

```bash
./bootstrap.sh --preview
./create-container.sh --preview
```

## Requirements

- `git`
- `stow`
- `fish` (shell)
- `starship` (prompt)
- `tmux` (terminal multiplexer)
- `distrobox` (Silverblue only)

## Structure

```
dotfiles/
├── home/                    # Configs stowed to $HOME
│   ├── .config/
│   │   ├── fish/
│   │   └── starship*.toml
│   ├── .tmux.conf
│   └── .tmux_theme_*.conf
├── bootstrap.sh             # Install dotfiles (all platforms)
├── create-container.sh      # Create distrobox container (Silverblue)
└── ...
```