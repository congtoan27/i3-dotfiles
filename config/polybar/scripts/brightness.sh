#!/bin/sh
# Độ sáng của màn mà thanh này nằm trên (MONITOR do polybar/launch.sh đặt).
#   màn laptop: đèn nền laptop (ẩn khi màn laptop tắt)
#   màn rời:    mức đã đọc/đặt qua DDC/CI (ẩn nếu chưa cài ddcutil hoặc màn không hỗ trợ)
run=${XDG_RUNTIME_DIR:-/tmp}
icon='%{F#80858c}%{T2}%{T-}%{F-}'
mon=${MONITOR:-}
[ -z "$mon" ] && mon=$(xrandr --listactivemonitors 2>/dev/null | awk 'NR == 2 {print $NF}')

case "$mon" in
  eDP*|LVDS*|DSI*)
    if ! xrandr --listactivemonitors 2>/dev/null | grep -q " $mon\$"; then echo ""; exit 0; fi
    cur=$(brightnessctl -c backlight g 2>/dev/null); max=$(brightnessctl -c backlight m 2>/dev/null)
    [ -n "$max" ] && [ "$max" -gt 0 ] || { echo ""; exit 0; }
    echo "$icon $(( (cur * 100 + max / 2) / max ))%" ;;
  *)
    command -v ddcutil >/dev/null || { echo ""; exit 0; }
    v=$(cat "$run/ddc-brightness" 2>/dev/null)
    if [ -z "$v" ]; then
      bus=$(ddcutil detect --brief 2>/dev/null | awk '/^Display [0-9]/ {ok = 1; next} /^[^ ]/ {ok = 0} ok && /I2C bus:/ {sub(".*i2c-", ""); print; exit}')
      if [ -n "$bus" ]; then
        echo "$bus" > "$run/ddc-bus"
        v=$(flock -w 3 "$run/ddc.lock" ddcutil --bus "$bus" getvcp 10 --brief 2>/dev/null | awk '{print $4}')
        [ -n "$v" ] && echo "$v" > "$run/ddc-brightness"
      fi
    fi
    if [ -n "$v" ]; then echo "$icon $v%"; else echo ""; fi ;;
esac
