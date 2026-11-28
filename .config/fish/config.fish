# .dotfiles/.config/fish/config.fish
# Fish shell configuration
# Only run in interactive shells
if status is-interactive
    # No "Welcome to fish" greeting
    set -g fish_greeting

    # Locale: use en_US.UTF-8 only if it is installed. Minimal images (e.g.
    # Ubuntu 26.04 WSL) ship only C.UTF-8, and exporting a missing locale makes
    # every child process (bash, tmux panes, ...) print setlocale warnings.
    # Never force LC_ALL: it overrides every per-category setting.
    if locale -a 2>/dev/null | string match -qir '^en_US\.utf-?8$'
        set -gx LANG en_US.UTF-8
    end
    set -gx COLORTERM truecolor

    # Read theme from ~/.env. Always re-read it rather than trusting an
    # inherited WORKSPACE_THEME: distrobox passes the host environment into
    # containers, and each container has its own ~/.env.
    if test -f ~/.env
        set -gx WORKSPACE_THEME (string trim < ~/.env)
    end

    # Separate tmux server per environment: inside a distrobox container
    # (CONTAINER_ID is set by distrobox), use a per-container socket dir so
    # the container never attaches to the host's or another container's server.
    if set -q CONTAINER_ID
        set -gx TMUX_TMPDIR "/tmp/distrobox-tmux-$CONTAINER_ID"
        mkdir -p "$TMUX_TMPDIR" 2>/dev/null
    end
end

# Common aliases
alias ls='ls -lha --color=auto'
alias dir='dir --color=auto'
alias vdir='vdir --color=auto'
alias grep='grep --color=auto'
alias fgrep='fgrep --color=auto'
alias egrep='egrep --color=auto'
alias l='command ls -CF --color=auto'  # bypass the ls alias (-lha would override -C)
alias em='emacs -nw'
alias dd='dd status=progress'
alias _s='sudo'
alias _i='sudo -i'
alias fucking='sudo'
alias please='sudo'

# Theme routing for Starship and Fish
switch "$WORKSPACE_THEME"
    case "mars"
        set -gx STARSHIP_CONFIG ~/.config/starship_mars.toml
        source ~/.config/fish/theme_mars.fish

    case "vulcan"
        set -gx STARSHIP_CONFIG ~/.config/starship_vulcan.toml
        source ~/.config/fish/theme_vulcan.fish

    case "*"
        set -gx STARSHIP_CONFIG ~/.config/starship.toml
end

# Initialize Starship prompt (interactive shells only: scripts have no prompt)
if status is-interactive; and command -v starship >/dev/null 2>&1
    starship init fish | source
end

# Auto-attach to tmux (skip in VSCode or existing tmux)
if status is-interactive
    and test -z "$TMUX"
    and test "$TERM_PROGRAM" != "vscode"
    and command -v tmux >/dev/null 2>&1
    # tmux opens new windows with $SHELL (read when the server starts), which
    # is the login shell, often bash. Point it at fish so panes run fish.
    set -gx SHELL (status fish-path 2>/dev/null; or command -v fish)
    exec tmux new-session -A -s main
end