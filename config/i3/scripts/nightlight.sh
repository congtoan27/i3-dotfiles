#!/bin/sh
# Tắt/bật ánh sáng ban đêm (gammastep) và hiện thông báo.
# gammastep đổi trạng thái khi nhận tín hiệu USR1.
off="${XDG_RUNTIME_DIR:-/tmp}/nightlight.off"
if ! pgrep -x gammastep >/dev/null; then
  gammastep >/dev/null 2>&1 &
  rm -f "$off"
  notify-send -u low -h string:x-dunst-stack-tag:osd "Night light on"
  exit 0
fi
pkill -USR1 -x gammastep
if [ -e "$off" ]; then
  rm -f "$off"
  notify-send -u low -h string:x-dunst-stack-tag:osd "Night light on"
else
  touch "$off"
  notify-send -u low -h string:x-dunst-stack-tag:osd "Night light off"
fi
