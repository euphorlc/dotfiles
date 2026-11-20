# .dotfiles/.config/fish/config.fish
# Fish shell configuration
# Only run in interactive shells
if status is-interactive
    # Set locale
    set -x LANG "en_US.UTF-8"
    set -x LANGUAGE "en_US.UTF-8"
    set -x LC_ALL "en_US.UTF-8"
    set -gx COLORTERM truecolor

    # Detect workspace theme from TMUX_TMPDIR (distrobox sets this)
    if set -q TMUX_TMPDIR
        switch "$TMUX_TMPDIR"
            case "/tmp/mars-tmux"
                set -gx WORKSPACE_THEME "mars"
            case "/tmp/vulcan-tmux"
                set -gx WORKSPACE_THEME "vulcan"
        end
    end

    # Fallback: read theme from .env file
    if not set -q WORKSPACE_THEME; and test -f ~/.env
        set -gx WORKSPACE_THEME (cat ~/.env | string trim)
    end

    # Ensure TMUX_TMPDIR directory exists
    if set -q TMUX_TMPDIR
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