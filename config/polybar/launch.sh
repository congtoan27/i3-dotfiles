#!/bin/sh
# Chạy một thanh polybar cho mỗi màn hình đang bật.
# Khóa để hai lần gọi cùng lúc (lúc đăng nhập, khi đổi màn hình) không tạo thanh trùng.
exec 9>"${XDG_RUNTIME_DIR:-/tmp}/polybar-launch.lock"
flock 9

uid=$(id -u)
pkill -u "$uid" -x polybar
while pgrep -u "$uid" -x polybar >/dev/null; do sleep 0.1; done

log="${XDG_RUNTIME_DIR:-/tmp}/polybar.log"
: > "$log"
for m in $(polybar --list-monitors | cut -d: -f1); do
  MONITOR=$m polybar --reload main >>"$log" 2>&1 9>&- &
done
sleep 0.5
