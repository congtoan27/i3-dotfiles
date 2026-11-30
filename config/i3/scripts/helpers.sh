#!/bin/sh
# Các việc chạy nền của i3 (không phải cửa sổ X nên không tự tắt theo X):
#   báo pin yếu, tự đổi màn hình khi cắm/rút HDMI, khi gập/mở máy,
#   báo sắp đầy ổ đĩa và có bản cập nhật.
# Chạy bằng exec_always; dừng hết khi i3 thoát hoặc khởi động lại (rồi được chạy lại).
#
# Toàn bộ nằm trong hàm main: shell đọc hết file trước khi chạy, nên sửa file này
# trong lúc nó đang chạy không làm bản đang chạy đọc nhầm nội dung mới.

main() {
  S="$HOME/.config/i3/scripts"
  R="${XDG_RUNTIME_DIR:-/tmp}"

  # Dừng bản cũ còn sót (vd. từ lần đăng nhập trước): chỉ dừng đúng PID các script đã ghi lại,
  # không tìm theo tên để khỏi đóng nhầm thứ khác (vd. trình soạn thảo đang mở script).
  for f in battery-alert.pid i3-monitors-watch.pid i3-monitors-lid.pid notices.pid; do
    p=$(cat "$R/$f" 2>/dev/null)
    if [ -n "$p" ] && grep -qE 'battery-alert|monitors.sh|notices' "/proc/$p/cmdline" 2>/dev/null; then
      kill "$p"
    fi
    rm -f "$R/$f"
  done
  sleep 0.3

  "$S/battery-alert.sh" & p1=$!
  "$S/monitors.sh" watch & p2=$!
  "$S/monitors.sh" lid & p3=$!
  "$S/notices.sh" & p4=$!

  # Chờ tới khi i3 thoát hoặc khởi động lại, rồi dừng đúng các việc do mình chạy
  i3-msg -t subscribe '["shutdown"]' >/dev/null 2>&1
  kill $p1 $p2 $p3 $p4 2>/dev/null
}

main "$@"; exit
