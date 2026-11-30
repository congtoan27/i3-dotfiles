#!/usr/bin/env bash
# Khóa màn hình bằng i3lock (ảnh: images/lock.png).
# Gọi qua xss-lock (loginctl lock-session, hết 10 phút, hoặc trước khi ngủ).
# Cách giữ/nhả khóa ngủ theo script mẫu transfer-sleep-lock-i3lock.sh của xss-lock.

# Vòng tròn ở giữa hiện khi gõ mật khẩu; -f hiện số lần gõ sai
opts=(--ignore-empty-password --show-failed-attempts
      --color=121212 --image="$HOME/.config/i3/images/lock.png")

dunstctl set-paused true 2>/dev/null

if [[ -e /dev/fd/${XSS_SLEEP_LOCK_FD:--1} ]]; then
    # Máy sắp ngủ: khóa xong mới nhả khóa ngủ để không lộ màn hình khi thức dậy
    kill_i3lock() { pkill -xu "$EUID" "$@" i3lock; }
    trap kill_i3lock TERM INT
    i3lock "${opts[@]}" {XSS_SLEEP_LOCK_FD}<&-
    exec {XSS_SLEEP_LOCK_FD}<&-
    while kill_i3lock -0; do sleep 0.5; done
else
    trap 'kill %%' TERM INT
    i3lock --nofork "${opts[@]}" &
    wait
fi

dunstctl set-paused false 2>/dev/null
