#!/bin/sh
# Đăng xuất khỏi i3 (menu nguồn → Log out, Win+Shift+Esc), để phiên sau (vd. Plasma Wayland)
# không bị lỗi:
#
#  - Phiên X11 đẩy biến môi trường của nó vào systemd --user, trong đó có QT_QPA_PLATFORM=xcb
#    do SDDM đặt. Đăng nhập lại ngay thì systemd --user vẫn là cái cũ, Plasma nhận biến này
#    và chạy bằng X11 (KScreen nhận sai màn hình, mất taskbar). Xoá các biến đó ở đây.
#  - Tiến trình nền chạy từ i3 (polybar, gammastep, script nền…) có thể còn sống sau khi i3
#    thoát và giữ phiên cũ không đóng. Dừng chúng trước khi thoát.
#  - Fcitx5: polybar hỏi fcitx5-remote liên tục, dừng fcitx5 trước polybar thì D-Bus bật lại
#    một fcitx5 mới (môi trường X11, nằm ngoài phiên), nó chiếm chỗ của Fcitx5 mà KWin chạy
#    trong Plasma Wayland. Vì vậy dừng fcitx5 sau cùng.
#  - Không dùng "loginctl terminate-session": lệnh đó giết luôn sddm-helper và Xorg, SDDM coi
#    là phiên bị lỗi ("Process crashed") và không hiện lại màn hình đăng nhập (máy như bị đơ).

systemctl --user unset-environment \
  DISPLAY XAUTHORITY WINDOWPATH \
  XDG_SESSION_TYPE XDG_SESSION_ID XDG_SESSION_CLASS XDG_SESSION_DESKTOP XDG_CURRENT_DESKTOP \
  DESKTOP_SESSION XDG_SEAT XDG_VTNR KDE_SESSION_VERSION QT_QPA_PLATFORM QT_QPA_PLATFORMTHEME \
  GTK_IM_MODULE QT_IM_MODULE SDL_IM_MODULE GLFW_IM_MODULE XMODIFIERS XCURSOR_THEME XCURSOR_SIZE \
  2>/dev/null
# D-Bus giữ bản riêng (không xoá được biến, chỉ đặt rỗng; Qt coi rỗng là không đặt)
dbus-update-activation-environment QT_QPA_PLATFORM= 2>/dev/null
# Portal (hộp thoại mở file…) bật trong i3 đang nối vào X; để X tắt trước thì chúng bị crash.
# Dừng gọn trước, phiên sau dùng tới sẽ tự bật lại với môi trường đúng.
timeout 5 systemctl --user stop plasma-xdg-desktop-portal-kde.service xdg-desktop-portal-gtk.service \
  xdg-desktop-portal.service 2>/dev/null

# Dừng mọi tiến trình khác trong phiên đăng nhập này, trừ i3, X server và những tiến trình
# sinh ra chúng (sddm-helper, xinit, shell đăng nhập…) cùng chính script này. Không chừa
# tiến trình cha của script: bấm nút nguồn trên polybar thì cha là polybar.
cg=$(sed -n 's/^0:://p' /proc/self/cgroup)
case "$cg" in
  */session-*.scope)
    procs="/sys/fs/cgroup$cg/cgroup.procs"
    keep=" $$ "
    # giữ một tiến trình và mọi tiến trình cha của nó
    keep_up() {
      q=$1
      while [ "${q:-0}" -gt 1 ]; do
        keep="$keep$q "
        q=$(awk '/^PPid:/ {print $2}' "/proc/$q/status" 2>/dev/null)
      done
    }
    for p in $(cat "$procs" 2>/dev/null); do
      case "$(cat "/proc/$p/comm" 2>/dev/null)" in i3|Xorg|X) keep_up "$p" ;; esac
    done
    stop_others() {
      for p in $(cat "$procs" 2>/dev/null); do
        case "$keep" in *" $p "*) ;; *) kill -s "$1" "$p" 2>/dev/null ;; esac
      done
    }
    stop_others TERM
    sleep 0.5
    stop_others KILL ;;                 # còn sót (vd. polybar bị treo) thì dừng hẳn
esac
# fcitx5 sau cùng, kể cả bản D-Bus vừa bật lại nằm ngoài phiên
pkill -u "$(id -u)" -x fcitx5 2>/dev/null

# Thoát i3 bình thường: SDDM thấy phiên kết thúc đúng cách và hiện lại màn hình đăng nhập
exec i3-msg exit
