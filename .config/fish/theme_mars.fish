# .dotfiles/.config/fish/theme_mars.fish
# Mars Fish theme colors
# Hex values come from the mars palette (starship_mars.toml [palettes.ares],
# .tmux_theme_mars.conf) so syntax colors match the prompt and status bar
# regardless of the terminal's own color scheme:
#   yellow       F2B705    lightorange  F28705    mediumorange F25C05
#   darkorange   F23005    lightgray    94ADAA    darkbrown    380D00
#   darkgreen    072620
# "normal" (terminal default foreground) is kept for plain text.

# Primary command styling
set -g fish_color_normal normal
set -g fish_color_command F2B705 --bold --underline
set -g fish_color_param normal
set -g fish_color_quote normal
set -g fish_color_keyword F2B705 --bold

# Syntax and errors
set -g fish_color_error F23005 --bold
set -g fish_color_escape F23005
set -g fish_color_operator F2B705
set -g fish_color_end F28705
set -g fish_color_redirection F28705
set -g fish_color_comment 94ADAA
set -g fish_color_valid_path --underline

# Autosuggestions and selection
set -g fish_color_autosuggestion 94ADAA
set -g fish_color_selection --background=380D00
set -g fish_color_search_match 072620 --background=F28705
set -g fish_color_history_current --bold
set -g fish_color_cancel -r

# Pager (tab-completion menu) colors
set -g fish_pager_color_background normal
set -g fish_pager_color_prefix F2B705 --bold --underline
set -g fish_pager_color_completion normal
set -g fish_pager_color_description 94ADAA
set -g fish_pager_color_progress 072620 --background=F25C05
set -g fish_pager_color_selected_background --background=F2B705
set -g fish_pager_color_selected_prefix 072620 --bold
set -g fish_pager_color_selected_completion 072620 --bold
set -g fish_pager_color_selected_description 072620
