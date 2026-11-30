# Mã lỗi của lệnh trước và thời gian chạy nếu lâu hơn 3 giây
function fish_right_prompt
    set -l last $status
    if test $last -ne 0
        set_color d47a6a
        echo -n "exit $last "
    end
    if test "$CMD_DURATION" -gt 3000 2>/dev/null
        set_color 80858c
        echo -n (math -s0 $CMD_DURATION / 1000)"s"
    end
    set_color normal
end
