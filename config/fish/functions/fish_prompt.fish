# ~/.config main* ❯   (❯ màu đỏ khi lệnh trước lỗi)
function fish_prompt
    set -l last $status
    set_color 8fa8c4
    echo -n (prompt_pwd)
    set_color 80858c
    echo -n (fish_git_prompt ' %s' 2>/dev/null)
    if test $last -eq 0
        set_color d6d6d6
    else
        set_color d47a6a
    end
    echo -n ' ❯ '
    set_color normal
end
