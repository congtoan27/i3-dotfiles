#!/bin/sh
# Kiểm tra mọi lệnh i3 trong cấu hình bằng một i3 chạy thật trên X riêng
# (Xvfb, hoặc Xwayland nếu đang ở phiên Wayland). Không đụng tới phiên đang dùng:
# cấu hình thử bỏ hết dòng exec / exec_always.
#   tests/i3-commands.sh
set -eu
cd "$(dirname "$0")/.."

tmp=$(mktemp -d)
xpid=""; i3pid=""
cleanup() {
  [ -n "$i3pid" ] && kill "$i3pid" 2>/dev/null
  [ -n "$xpid" ] && kill "$xpid" 2>/dev/null
  rm -rf "${tmp:?}"
}
trap cleanup EXIT

# màn hình X còn trống
n=90
while [ -e "/tmp/.X11-unix/X$n" ] || [ -e "/tmp/.X$n-lock" ]; do n=$((n + 1)); done
if command -v Xvfb >/dev/null; then
  Xvfb ":$n" -screen 0 1280x720x24 >/dev/null 2>&1 & xpid=$!
elif [ -n "${WAYLAND_DISPLAY:-}" ] && command -v Xwayland >/dev/null; then
  Xwayland ":$n" -geometry 1280x720 -noreset >/dev/null 2>&1 & xpid=$!
else
  echo "Cần Xvfb (sudo apt install xvfb) hoặc chạy trong phiên Wayland có Xwayland"; exit 2
fi
i=0; until [ -S "/tmp/.X11-unix/X$n" ]; do i=$((i + 1)); [ "$i" -gt 100 ] && { echo "X không chạy"; exit 2; }; sleep 0.1; done

sock="$tmp/i3.sock"
{ echo "ipc-socket $sock"; grep -vE '^[[:space:]]*exec(_always)?[[:space:]]' config/i3/config; } > "$tmp/config"
DISPLAY=":$n" i3 -c "$tmp/config" > "$tmp/i3.log" 2>&1 & i3pid=$!
i=0; until [ -S "$sock" ]; do i=$((i + 1)); [ "$i" -gt 100 ] && { echo "i3 không chạy:"; cat "$tmp/i3.log"; exit 2; }; sleep 0.1; done

python3 tests/check-i3-commands.py "$sock" config/i3/config config/i3/scripts/keys.sh
