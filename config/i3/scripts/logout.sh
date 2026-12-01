#!/bin/sh
# Đăng xuất khỏi i3 (menu nguồn → Log out, Win+Shift+Esc), để phiên sau (vd. Plasma Wayland)
# không bị lỗi:
#
#  - Phiên X11 đẩy biến môi trường của nó (XDG_SESSION_TYPE=x11, DISPLAY, …) vào
#    systemd --user. Đăng nhập lại ngay thì systemd --user vẫn là cái cũ, dịch vụ KDE
#    (vd. KScreen) tưởng đang chạy X11 nên Plasma nhận sai màn hình và mất taskbar.
#    Plasma tự xoá các biến này khi đăng xuất; i3 thì phải làm ở đây.
#  - Tiến trình nền chạy từ i3 (gammastep, script nền…) có thể còn sống sau khi i3 thoát
#    và giữ phiên cũ không đóng. Dừng chúng trước khi thoát.
#  - Không dùng "loginctl terminate-session": lệnh đó giết luôn sddm-helper và Xorg, SDDM coi
#    là phiên bị lỗi ("Process crashed") và không hiện lại màn hình đăng nhập (máy như bị đơ).

systemctl --user unset-environment \
  DISPLAY XAUTHORITY WINDOWPATH \
  XDG_SESSION_TYPE XDG_SESSION_ID XDG_SESSION_CLASS XDG_SESSION_DESKTOP XDG_CURRENT_DESKTOP \
  DESKTOP_SESSION XDG_SEAT XDG_VTNR KDE_SESSION_VERSION QT_QPA_PLATFORMTHEME \
  GTK_IM_MODULE QT_IM_MODULE SDL_IM_MODULE GLFW_IM_MODULE XMODIFIERS XCURSOR_THEME XCURSOR_SIZE \
  2>/dev/null

# Dừng mọi tiến trình khác trong phiên đăng nhập này, trừ i3, X server và những tiến trình
# sinh ra chúng (sddm-helper, xinit, shell đăng nhập…) cùng chính script này.
cg=$(sed -n 's/^0:://p' /proc/self/cgroup)
case "$cg" in
  */session-*.scope)
    procs="/sys/fs/cgroup$cg/cgroup.procs"
    keep=" "
    # giữ một tiến trình và mọi tiến trình cha của nó
    keep_up() {
      q=$1
      while [ "${q:-0}" -gt 1 ]; do
        keep="$keep$q "
        q=$(awk '/^PPid:/ {print $2}' "/proc/$q/status" 2>/dev/null)
      done
    }
    keep_up $$
    for p in $(cat "$procs" 2>/dev/null); do
      case "$(cat "/proc/$p/comm" 2>/dev/null)" in i3|Xorg|X) keep_up "$p" ;; esac
    done
    for p in $(cat "$procs" 2>/dev/null); do
      case "$keep" in *" $p "*) ;; *) kill "$p" 2>/dev/null ;; esac
    done ;;
esac

# Thoát i3 bình thường: SDDM thấy phiên kết thúc đúng cách và hiện lại màn hình đăng nhập
exec i3-msg exit
