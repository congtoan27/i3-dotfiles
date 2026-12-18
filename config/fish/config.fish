# Chương trình cài cho riêng người dùng (vd. Neovim bản chính thức khi bản của apt quá cũ)
fish_add_path --global --move ~/.local/bin

# Node.js cài bằng nvm (install.sh). nvm chỉ chạy trong bash nên:
#  - ~/.nvm/current luôn trỏ tới bản Node đang dùng (NVM_SYMLINK_CURRENT), đưa vào PATH
#  - hàm nvm gọi nvm qua bash: "nvm install 22", "nvm use 22", "nvm alias default 22"
#    đổi bản Node cho mọi cửa sổ fish (không riêng từng cửa sổ như trong bash)
if test -s ~/.nvm/nvm.sh
    set -gx NVM_DIR ~/.nvm
    set -gx NVM_SYMLINK_CURRENT true
    fish_add_path --global --move ~/.nvm/current/bin
    function nvm --description 'nvm (chạy qua bash)'
        bash -c 'source "$NVM_DIR/nvm.sh" --no-use; nvm "$@"' nvm $argv
    end
end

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
    # Tăng độ tương phản trên nền than của Kitty, giữ màu cũ ở terminal khác.
    set -l muted 5a5e64
    if set -q KITTY_WINDOW_ID
        set muted 89919c
    end
    set -g fish_color_comment $muted
    set -g fish_color_error d47a6a
    set -g fish_color_cancel d47a6a
    set -g fish_color_autosuggestion $muted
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
