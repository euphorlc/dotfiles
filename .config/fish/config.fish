# .dotfiles/.config/fish/config.fish
# Fish shell configuration
# Only run in interactive shells
if status is-interactive
    # Set locale
    set -x LANG "en_US.UTF-8"
    set -x LANGUAGE "en_US.UTF-8"
    set -x LC_ALL "en_US.UTF-8"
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
alias l='ls -CF'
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

# Initialize Starship prompt
starship init fish | source

# Auto-attach to tmux (skip in VSCode or existing tmux)
if status is-interactive
    and test -z "$TMUX"
    and test "$TERM_PROGRAM" != "vscode"
    and command -v tmux >/dev/null 2>&1
    exec tmux new-session -A -s main
end