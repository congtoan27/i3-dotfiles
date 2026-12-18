#!/usr/bin/env bash
# Chỉ dừng các tiến trình do phiên này khởi động khi socket Niri đóng.
set -u
conf=${XDG_CONFIG_HOME:-$HOME/.config}
scripts=$conf/niri/scripts
cleanup() {
  trap - EXIT HUP INT TERM
  local pid
  for pid in $(jobs -pr); do kill "$pid" 2>/dev/null || true; done
}
trap cleanup EXIT
trap 'exit 0' HUP INT TERM

mako &
fcitx5 --replace &
"$scripts/apps.sh" polkit &
wallpaper="$conf/niri/images/wallpaper.png"
if [ -s "$wallpaper" ]; then swaybg -i "$wallpaper" -m fill &
else swaybg -c '#121212' & fi
waybar -c "$conf/waybar/config.jsonc" -s "$conf/waybar/style.css" &
gammastep &
"$scripts/battery-alert.sh" &
"$scripts/notices.sh" &
"$scripts/monitors.sh" watch &
# Dành nút nguồn cho menu. Nếu logind từ chối, vẫn theo dõi phiên bình thường.
systemd-inhibit --what=handle-power-key --who=Niri --why='Power menu' --mode=block \
    niri msg event-stream >/dev/null || niri msg event-stream >/dev/null
