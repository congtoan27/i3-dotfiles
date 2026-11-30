#!/bin/sh
# Báo khi pin yếu (chạy nền từ i3/config, kiểm tra mỗi phút):
#   15%  thông báo thường
#    7%  thông báo khẩn (không tự tắt) — cắm sạc ngay
# Báo mỗi mức một lần; cắm sạc thì đặt lại.
# Chỉ chạy một bản: bản mới thay bản cũ còn sót
pidfile="${XDG_RUNTIME_DIR:-/tmp}/battery-alert.pid"
old=$(cat "$pidfile" 2>/dev/null)
if [ -n "$old" ] && [ "$old" != $$ ] && grep -q battery-alert "/proc/$old/cmdline" 2>/dev/null; then
  kill "$old"
fi
echo $$ > "$pidfile"

# Pin đầu tiên của máy (BAT0, BAT1…); máy bàn không có pin thì thoát
bat=$(ls -d /sys/class/power_supply/BAT* 2>/dev/null | head -1)
[ -n "$bat" ] || exit 0
warned=100
while :; do
  cap=$(cat "$bat/capacity" 2>/dev/null)
  status=$(cat "$bat/status" 2>/dev/null)
  if [ "$status" = Discharging ] && [ -n "$cap" ]; then
    if [ "$cap" -le 7 ] && [ "$warned" -gt 7 ]; then
      notify-send -u critical "Battery very low ($cap%)" "Plug in the charger now"
      warned=7
    elif [ "$cap" -le 15 ] && [ "$warned" -gt 15 ]; then
      notify-send -u normal "Battery low ($cap%)" "Plug in the charger soon"
      warned=15
    fi
  else
    warned=100
  fi
  sleep 60
done
