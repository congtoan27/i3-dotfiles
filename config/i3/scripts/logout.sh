#!/bin/sh
# Đăng xuất khỏi i3 (menu nguồn → Log out, Win+Shift+Esc): thoát hẳn phiên đăng nhập,
# không chỉ thoát i3, để phiên sau (vd. Plasma Wayland) không bị lỗi.
#
#  - Phiên X11 đẩy biến môi trường của nó (XDG_SESSION_TYPE=x11, DISPLAY, …) vào
#    systemd --user. Đăng nhập lại ngay thì systemd --user vẫn là cái cũ, dịch vụ KDE
#    (vd. KScreen) tưởng đang chạy X11 nên Plasma nhận sai màn hình và mất taskbar.
#    Plasma tự xoá các biến này khi đăng xuất; i3 thì phải làm ở đây.
#  - Tiến trình nền chạy từ i3 (gammastep, script nền…) có thể còn sống sau khi i3 thoát
#    và giữ phiên cũ không đóng. terminate-session dừng tất cả.

systemctl --user unset-environment \
  DISPLAY XAUTHORITY WINDOWPATH \
  XDG_SESSION_TYPE XDG_SESSION_ID XDG_SESSION_CLASS XDG_SESSION_DESKTOP XDG_CURRENT_DESKTOP \
  DESKTOP_SESSION XDG_SEAT XDG_VTNR KDE_SESSION_VERSION QT_QPA_PLATFORMTHEME \
  GTK_IM_MODULE QT_IM_MODULE SDL_IM_MODULE GLFW_IM_MODULE XMODIFIERS XCURSOR_THEME XCURSOR_SIZE \
  2>/dev/null

if [ -n "${XDG_SESSION_ID:-}" ] && loginctl terminate-session "$XDG_SESSION_ID"; then
  exit 0
fi
# Không có phiên logind (vd. chạy bằng startx): chỉ thoát i3
exec i3-msg exit
