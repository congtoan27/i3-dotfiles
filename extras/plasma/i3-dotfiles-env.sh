# Do i3-dotfiles/install.sh cài vào ~/.config/plasma-workspace/env/i3-dotfiles.sh.
# Plasma đọc file này lúc đăng nhập, trước khi chạy KWin và thanh taskbar.
#
# Vào Plasma Wayland ngay sau phiên i3 (X11), systemd --user vẫn có thể giữ đồ của phiên X11
# (vd. i3 bị thoát không qua menu nguồn):
#  - QT_QPA_PLATFORM=xcb (SDDM đặt cho phiên X11) làm Plasma chạy bằng X11: KScreen nhận sai
#    màn hình, mất taskbar. Plasma chỉ đặt được biến từ file này chứ không xoá được, nên đặt lại
#    giá trị đúng "wayland;xcb" (thử Wayland trước, ứng dụng không hỗ trợ thì dùng X11).
#  - Fcitx5 còn sót từ phiên X11 giữ tên D-Bus, KWin không chạy được Fcitx5 cho Wayland nên
#    không gõ được tiếng Việt. Dừng bản đó (bản do KWin chạy chưa có ở thời điểm này).
if [ "${XDG_SESSION_TYPE:-}" = wayland ]; then
  if [ "${QT_QPA_PLATFORM:-}" = xcb ] ||
     systemctl --user show-environment 2>/dev/null | grep -qx 'QT_QPA_PLATFORM=xcb'; then
    export QT_QPA_PLATFORM="wayland;xcb"
    systemctl --user set-environment QT_QPA_PLATFORM="wayland;xcb" 2>/dev/null
    dbus-update-activation-environment QT_QPA_PLATFORM="wayland;xcb" 2>/dev/null
  fi
  for p in $(pgrep -u "$(id -u)" -x fcitx5 2>/dev/null); do
    if tr '\0' '\n' < "/proc/$p/environ" 2>/dev/null | grep -qx 'XDG_SESSION_TYPE=x11'; then
      kill "$p" 2>/dev/null
    fi
  done
fi
