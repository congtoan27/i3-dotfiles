#!/usr/bin/env bash
# Menu nguồn (Win+Shift+E hoặc nút nguồn trên thanh trên).
# Log out, Restart, Shut down hỏi lại trước khi làm.
# Máy MSI có msi-ec: Power mode đổi cả chế độ MSI (turbo / comfort / eco) qua dịch vụ msi-power-mode.

icon() { printf "<span font='Material Design Icons 13'>%s</span>   %s" "$1" "$2"; }
menu() { rofi -dmenu -i -no-custom -markup-rows -format i -p "$1" -theme-str 'window { width: 400px; }'; }
confirm() { [ "$(printf '%s\n' "Cancel" "$1" | menu "$1?")" = 1 ]; }
# Chế độ nguồn hiện tại, đọc thẳng qua D-Bus (~5 ms) thay vì powerprofilesctl (Python, ~100 ms)
profile() {
  local v
  v=$(busctl get-property org.freedesktop.UPower.PowerProfiles /org/freedesktop/UPower/PowerProfiles \
        org.freedesktop.UPower.PowerProfiles ActiveProfile 2>/dev/null ||
      busctl get-property net.hadess.PowerProfiles /net/hadess/PowerProfiles \
        net.hadess.PowerProfiles ActiveProfile 2>/dev/null) || { powerprofilesctl get 2>/dev/null; return; }
  v=${v#s \"}; printf '%s' "${v%\"}"
}
cur=$(profile)
# Nhãn chế độ MSI đi kèm, chỉ có trên máy MSI có msi-ec
shift_mode=/sys/devices/platform/msi-ec/shift_mode
msi_tag() { [ -r "$shift_mode" ] && printf "  <span alpha='60%%'>MSI %s</span>" "$1"; }

choice=$(printf '%s\n' \
  "$(icon '' 'Lock')" \
  "$(icon '' 'Sleep')" \
  "$(icon '' 'Log out')" \
  "$(icon '' 'Restart')" \
  "$(icon '' 'Shut down')" \
  "$(icon '' "Power mode: ${cur:-unavailable}$(msi_tag "$(cat "$shift_mode" 2>/dev/null)")")" | menu 'Power')

case "$choice" in
  0) loginctl lock-session ;;
  1) systemctl suspend ;;
  2) confirm 'Log out'   && exec "$HOME/.config/i3/scripts/logout.sh" ;;
  3) confirm 'Restart'   && systemctl reboot ;;
  4) confirm 'Shut down' && systemctl poweroff ;;
  5) # Chế độ nguồn: hiệu năng cao / cân bằng / tiết kiệm pin
     if [ -z "$cur" ]; then
       notify-send -u low "Power mode" "power-profiles-daemon is not running"; exit 0
     fi
     modes=(performance balanced power-saver)
     names=("Performance" "Balanced" "Power saver")
     msi=("turbo" "comfort" "eco")
     icons=('' '' '')
     rows=(); for i in 0 1 2; do rows+=("$(icon "${icons[$i]}" "${names[$i]}$(msi_tag "${msi[$i]}")")"); done
     pick=$(printf '%s\n' "${rows[@]}" | menu 'Power mode')
     [ -n "$pick" ] && powerprofilesctl set "${modes[$pick]}" &&
       notify-send -u low -h string:x-dunst-stack-tag:osd "Power mode: ${names[$pick]}" "$([ -r "$shift_mode" ] && echo "MSI ${msi[$pick]}")" ;;
esac
