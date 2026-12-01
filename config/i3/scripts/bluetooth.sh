#!/usr/bin/env bash
# Menu Bluetooth bằng rofi (Win+Ctrl+B hoặc bấm icon Bluetooth trên thanh trên).
# Bật/tắt Bluetooth, kết nối/ngắt thiết bị đã ghép, tìm và ghép thiết bị mới.
# Dùng bluetoothctl có sẵn, không cần KDE chạy nền.

icon() { printf "<span font='Material Design Icons 13'>%s</span>   %s" "$1" "$2"; }
# Tên thiết bị có thể chứa & < > làm hỏng định dạng menu
esc() { local s=${1//&/&amp;}; s=${s//</&lt;}; printf '%s' "${s//>/&gt;}"; }
menu() {
  rofi -dmenu -i -no-custom -markup-rows -format i -p "$1" \
       -theme-str 'window { width: 520px; }'
}
note() { notify-send -u low -h string:x-dunst-stack-tag:bluetooth "Bluetooth" "$1"; }

powered() { bluetoothctl show | grep -q 'Powered: yes'; }
# Khóa (1) / mở khóa (0) sóng Bluetooth qua /dev/rfkill, không cần root.
# KDE cũng khóa sóng khi tắt Bluetooth; nếu không mở khóa thì "power on" bị từ chối.
rfkill_bt() {
  python3 -c 'import struct, sys; open("/dev/rfkill", "wb").write(struct.pack("IBBBB", 0, 2, 3, int(sys.argv[1]), 0))' "$1"
}
turn_on() {
  rfkill_bt 0; sleep 1
  bluetoothctl power on >/dev/null 2>&1 || { sleep 1; bluetoothctl power on >/dev/null 2>&1; }
  if powered; then note "On"; else note "Could not turn Bluetooth on"; fi
}

# Danh sách "MAC tên" của thiết bị đã ghép
paired() { bluetoothctl devices Paired | awk '$1 == "Device" { mac = $2; $1 = $2 = ""; sub(/^ +/, ""); print mac " " $0 }'; }
# Thiết bị đang kết nối: hỏi bluetoothctl một lần cho cả menu (conn = " MAC MAC … ")
# thay vì một lần cho mỗi thiết bị
connected() { [[ $conn == *" $1 "* ]]; }

scan_and_pair() {
  note "Searching for devices (10 s)…"
  bluetoothctl --timeout 10 scan on >/dev/null
  mapfile -t found < <(bluetoothctl devices | awk '$1 == "Device" { mac = $2; $1 = $2 = ""; sub(/^ +/, ""); print mac " " $0 }')
  [ ${#found[@]} -eq 0 ] && { note "No devices found"; return; }
  rows=()
  for d in "${found[@]}"; do rows+=("$(icon '' "$(esc "${d#* }")")"); done
  pick=$(printf '%s\n' "${rows[@]}" | menu 'Bluetooth')
  [ -z "$pick" ] && return
  mac=${found[$pick]%% *}
  note "Pairing ${found[$pick]#* }…"
  if bluetoothctl pair "$mac" >/dev/null && bluetoothctl trust "$mac" >/dev/null \
     && bluetoothctl connect "$mac" >/dev/null; then
    note "Connected: ${found[$pick]#* }"
  else
    note "Could not pair ${found[$pick]#* }"
  fi
}

if ! powered; then
  pick=$(printf '%s\n' "$(icon '' 'Turn Bluetooth on')" | menu 'Bluetooth')
  [ "$pick" = 0 ] && turn_on
  exit 0
fi

mapfile -t devs < <(paired)
conn=" $(bluetoothctl devices Connected | awk '$1 == "Device" { printf "%s ", $2 }')"
rows=()
for d in "${devs[@]}"; do
  if connected "${d%% *}"; then
    rows+=("$(icon '' "$(esc "${d#* }")   <span alpha='60%'>connected</span>")")
  else
    rows+=("$(icon '' "$(esc "${d#* }")")")
  fi
done
rows+=("$(icon '' 'Pair new device')" "$(icon '' 'Turn Bluetooth off')")

pick=$(printf '%s\n' "${rows[@]}" | menu 'Bluetooth')
[ -z "$pick" ] && exit 0
n=${#devs[@]}
if [ "$pick" -lt "$n" ]; then
  mac=${devs[$pick]%% *}; name=${devs[$pick]#* }
  if connected "$mac"; then
    bluetoothctl disconnect "$mac" >/dev/null && note "Disconnected: $name"
  else
    bluetoothctl connect "$mac" >/dev/null && note "Connected: $name" || note "Could not connect $name"
  fi
elif [ "$pick" -eq "$n" ]; then
  scan_and_pair
else
  bluetoothctl power off >/dev/null; rfkill_bt 1; note "Off"
fi
