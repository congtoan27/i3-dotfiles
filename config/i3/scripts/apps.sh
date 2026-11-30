#!/bin/sh
# Mở ứng dụng hợp với máy đang dùng (KDE, GNOME, Cinnamon, Xfce, MATE…):
# chọn cái đầu tiên đã cài trong danh sách.
#   apps.sh files [thư mục] | settings | audio | updates | calculator | polkit

first() {
  for c in "$@"; do
    command -v "${c%% *}" >/dev/null 2>&1 && { echo "$c"; return 0; }
  done
  return 1
}

case "$1" in
  files)
    dir=${2:-$HOME}
    c=$(first dolphin nautilus nemo thunar pcmanfm caja) && exec $c "$dir"
    exec xdg-open "$dir" ;;
  settings)
    c=$(first systemsettings gnome-control-center cinnamon-settings xfce4-settings-manager mate-control-center) && exec $c ;;
  audio)
    c=$(first "kcmshell6 kcm_pulseaudio" "kcmshell5 kcm_pulseaudio" pavucontrol "gnome-control-center sound") && exec $c ;;
  updates)
    c=$(first "plasma-discover --mode update" mintupdate update-manager "gnome-software --mode updates") && exec $c
    exec kitty sh -c 'sudo apt update && sudo apt upgrade; echo; read -p "Press Enter to close" _' ;;
  calculator)
    c=$(first kcalc gnome-calculator galculator qalculate-gtk mate-calc) && exec $c ;;
  polkit)
    # cửa sổ hỏi mật khẩu khi ứng dụng cần quyền quản trị
    for p in /usr/lib/*/libexec/polkit-kde-authentication-agent-1 \
             /usr/libexec/polkit-kde-authentication-agent-1 \
             /usr/lib/policykit-1-gnome/polkit-gnome-authentication-agent-1 \
             /usr/libexec/polkit-gnome-authentication-agent-1 \
             /usr/libexec/polkit-mate-authentication-agent-1 \
             /usr/lib/*/polkit-mate/polkit-mate-authentication-agent-1 \
             /usr/bin/lxpolkit; do
      [ -x "$p" ] && exec "$p"
    done ;;
esac
