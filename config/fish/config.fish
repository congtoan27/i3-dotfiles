if status is-interactive
    set -g fish_greeting

    set -g fish_color_normal d6d6d6
    set -g fish_color_command 8fa8c4
    set -g fish_color_keyword b49bc4
    set -g fish_color_param d6d6d6
    set -g fish_color_option c4c4c4
    set -g fish_color_quote 9cba8c
    set -g fish_color_redirection 86b8b5
    set -g fish_color_escape 86b8b5
    set -g fish_color_operator d8bb7a
    set -g fish_color_end 80858c
    set -g fish_color_comment 5a5e64
    set -g fish_color_error d47a6a
    set -g fish_color_cancel d47a6a
    set -g fish_color_autosuggestion 5a5e64
    set -g fish_color_valid_path --underline
    set -g fish_color_selection --background=34383e
    set -g fish_color_search_match --background=34383e

    set -g fish_pager_color_prefix 8fa8c4 --bold
    set -g fish_pager_color_completion d6d6d6
    set -g fish_pager_color_description 80858c
    set -g fish_pager_color_progress 80858c
    set -g fish_pager_color_selected_background --background=2c2f34

    set -g __fish_git_prompt_showdirtystate 1
end
