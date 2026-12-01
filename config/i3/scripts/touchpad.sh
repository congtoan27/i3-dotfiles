#!/bin/sh
# Touchpad.
#   touchpad.sh                 bật chạm để nhấp (chạy khi đăng nhập)
#   touchpad.sh toggle|on|off   bật/tắt touchpad (phím Fn touchpad)
ids() {
  for id in $(xinput list --id-only 2>/dev/null); do
    xinput list-props "$id" 2>/dev/null | grep -q 'libinput Tapping Enabled (' && echo "$id"
  done
}
case "${1:-}" in
  "")
    for id in $(ids); do xinput set-prop "$id" 'libinput Tapping Enabled' 1; done ;;
  toggle|on|off)
    tp=$(ids)                    # dò một lần: mỗi thiết bị nhập là một lệnh xinput
    [ -z "$tp" ] && exit 0
    for first in $tp; do break; done
    cur=$(xinput list-props "$first" | awk -F: '/Device Enabled/ {gsub(/[ \t]/, "", $2); print $2}')
    case "$1" in
      toggle) new=$((1 - cur)) ;;
      on)     new=1 ;;
      off)    new=0 ;;
    esac
    for id in $tp; do xinput set-prop "$id" 'Device Enabled' "$new"; done
    if [ "$new" = 1 ]; then msg="Touchpad on"; else msg="Touchpad off"; fi
    notify-send -u low -h string:x-dunst-stack-tag:osd "$msg" ;;
esac
