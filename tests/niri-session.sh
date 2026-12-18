#!/usr/bin/env bash
# Phiên Wayland bên trong Xvfb, bus riêng. Không chạy dịch vụ nguồn hoặc tác động màn hình thật.
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "${tmp:?}"' EXIT
export HOME=$tmp XDG_CONFIG_HOME="$tmp/.config" XDG_RUNTIME_DIR="$tmp/run"
unset WAYLAND_DISPLAY DISPLAY NIRI_SOCKET NIRI_CONFIG XDG_STATE_HOME XDG_DATA_HOME XDG_CACHE_HOME DBUS_SESSION_BUS_ADDRESS
mkdir -m 700 "$XDG_RUNTIME_DIR"
cp -r config "$XDG_CONFIG_HOME"
niri validate -c "$XDG_CONFIG_HOME/niri/config.kdl"
sed -i '/^spawn.*-at-startup /d' "$XDG_CONFIG_HOME/niri/config.kdl"
echo 'xwayland-satellite { off; }' >> "$XDG_CONFIG_HOME/niri/config.kdl"
export LIBGL_ALWAYS_SOFTWARE=1
xvfb-run -a dbus-run-session -- bash -eu <<'SESSION'
# Container Ubuntu không chạy bus hệ thống. Waybar có thể bị lỗi ở mô-đun
# Bluetooth khi không kết nối được. Dùng bus tạm cho cả hai loại kết nối
# để kiểm tra đủ các mô-đun mà không truy cập dịch vụ hệ thống của máy thật.
export DBUS_SYSTEM_BUS_ADDRESS="$DBUS_SESSION_BUS_ADDRESS"
niri >"$HOME/niri.log" 2>&1 &
pid=$!
cleanup() {
  if [ "$1" != 0 ]; then cat "$HOME"/*.log; fi
  kill "$pid" 2>/dev/null || true
}
trap 'cleanup $?' EXIT
for _ in {1..100}; do
  for sock in "$XDG_RUNTIME_DIR"/niri.*.sock; do
    if [ -S "$sock" ]; then export NIRI_SOCKET=$sock; break 2; fi
  done
  sleep .1
done
: "${NIRI_SOCKET:?Niri không khởi động được}"
export WAYLAND_DISPLAY=wayland-1
for sock in "$XDG_RUNTIME_DIR"/wayland-*; do
  if [ -S "$sock" ]; then export WAYLAND_DISPLAY=${sock##*/}; break; fi
done
unset DISPLAY
export NO_AT_BRIDGE=1
niri msg version
niri msg action load-config-file
niri msg -j outputs | jq -e 'length > 0'
niri msg -j workspaces | jq -e '
  [ .[] | select(.name != null) | .name ] | sort ==
  (["一", "二", "三", "四", "五", "六", "七", "八", "九"] | sort)'
niri msg action focus-workspace 五
niri msg -j workspaces | jq -e 'any(.[]; .name == "五" and .is_focused)'
waybar -c "$XDG_CONFIG_HOME/waybar/config.jsonc" -s "$XDG_CONFIG_HOME/waybar/style.css" >"$HOME/bar.log" 2>&1 &
bar=$!
mako >"$HOME/mako.log" 2>&1 &
mako_pid=$!
for _ in {1..60}; do
  if niri msg -j layers | jq -e 'any(.[]; .namespace == "waybar")' >/dev/null; then break; fi
  sleep .1
done
kill -0 "$bar" "$mako_pid"
niri msg -j layers | jq -e 'any(.[]; .namespace == "waybar")'
[ "$(echo niri-test | timeout 8 rofi -dmenu -auto-select)" = niri-test ]
# Socket IPC có thể đóng trước khi trả về phản hồi cho lệnh quit.
niri msg action quit --skip-confirmation 2>"$HOME/quit.log" || grep -q 'EOF' "$HOME/quit.log"
wait "$pid"
echo "OK: Niri, Waybar, Mako, Rofi"
SESSION
