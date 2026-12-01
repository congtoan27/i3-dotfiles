#!/usr/bin/env bash
# Bảng phím tắt (Win+F1). Gõ để tìm, Enter để chạy luôn việc đó, Esc để đóng.
# Mỗi dòng: phím | mô tả | lệnh i3 (bỏ trống nếu chỉ để xem)
S=~/.config/i3/scripts

rows=(
  "--|Apps|"
  "Win + Enter|Terminal (kitty)|exec kitty"
  "Win + D|Open an app|exec rofi -show drun"
  "Win + Tab / Alt + Tab|Switch to a window|exec rofi -show window"
  "Win + E|Files|exec $S/apps.sh files"
  "Win + I|Settings|exec $S/apps.sh settings"
  "Win + F1|This list|"
  "--|Windows|"
  "Win + Q / Alt + F4|Close window|kill"
  "Win + Arrows|Focus another window|"
  "Win + Shift + Arrows|Move window|"
  "Win + F|Fullscreen on / off|fullscreen toggle"
  "Win + T|Change split direction|layout toggle split"
  "Win + W|Tabs|layout tabbed"
  "Win + S|Stacked|layout stacking"
  "Win + Shift + Space|Float / tile window|floating toggle"
  "Win + Space|Focus floating / tiled windows|focus mode_toggle"
  "Win + B / Win + V|Next window opens right / below|"
  "Win + A|Select the parent group|focus parent"
  "Win + Shift + -|Hide window (scratchpad)|move scratchpad"
  "Win + -|Show hidden window|scratchpad show"
  "Win + R|Resize mode (arrows, Esc to exit)|mode resize"
  "Win + Mouse drag|Move a floating window|"
  "Win + Right mouse drag|Resize a floating window|"
  "--|Workspaces|"
  "Win + 1 ... 0|Go to workspace 一 ... 十|"
  "Win + Shift + 1 ... 0|Move window to workspace|"
  "--|Screen and sound|"
  "Fn keys|Brightness, volume, keyboard light, touchpad on/off|"
  "Fn touchpad key|Touchpad on / off|exec $S/touchpad.sh toggle"
  "Win + Ctrl + Up|Brightness up (laptop or external monitor)|exec $S/osd.sh brightness up"
  "Win + Ctrl + Down|Brightness down (laptop or external monitor)|exec $S/osd.sh brightness down"
  "Win + Alt + Up|Volume up|exec $S/osd.sh volume up"
  "Win + Alt + Down|Volume down|exec $S/osd.sh volume down"
  "Win + Alt + M|Mute / unmute|exec $S/osd.sh volume mute"
  "Click brightness icon|Choose brightness level|exec $S/osd.sh brightness menu"
  "Scroll on bar icons|Change brightness / volume|"
  "Win + P / Fn display key|Displays: laptop, HDMI, extend, resolution|exec $S/monitors.sh menu"
  "Win + P, Resolution…|Resolution and refresh rate (remembered)|exec $S/monitors.sh resolution"
  "Plug / unplug HDMI|Screens switch automatically|"
  "Close the lid (monitor plugged in)|Laptop screen turns off; opening restores the layout|"
  "Win + Shift + N|Night light on / off (auto 18:00 - 06:00)|exec $S/nightlight.sh"
  "--|Connections|"
  "Win + N|Wi-Fi and network|exec kitty --class floating-nmtui -e nmtui"
  "Win + Ctrl + B|Bluetooth (on/off, connect, pair)|exec $S/bluetooth.sh"
  "--|Tools|"
  "Print / Win + Shift + S|Screenshot (select area)|exec flameshot gui"
  "Shift + Print|Screenshot full screen to clipboard|exec flameshot full -c"
  "Ctrl + Space|Switch typing VI / EN|"
  "Ctrl + ;|Clipboard history|"
  "Calculator key|Calculator|exec $S/apps.sh calculator"
  "Ctrl + Alt + Shift + U|Insert emoji or special character|"
  "Bar: icons on the left of VI/EN|Apps running in the background (tray)|"
  "Win + \`|Show last notification|exec dunstctl history-pop"
  "Win + Shift + \`|Clear notifications|exec dunstctl close-all"
  "Win + Shift + P|Effects on / off|exec sh -c 'pkill -x picom || picom -b'"
  "--|Session|"
  "Win + Esc|Lock screen|exec loginctl lock-session"
  "Win + Shift + E|Power: lock, sleep, log out, restart, shut down, power mode|exec $S/power.sh"
  "Power button|Same power menu (does not shut down at once)|exec $S/power.sh"
  "Win + Shift + Esc|Exit i3 (if the power menu fails)|exec i3-nagbar -t warning -m 'Exit i3?' -B 'Exit' '$S/logout.sh || i3-msg exit'"
  "Win + Shift + C|Reload i3 config|reload"
  "Win + Shift + R|Restart i3 (keeps windows)|restart"
)

# Chỉ có trên máy MSI đã cài MControlCenter
if command -v mcontrolcenter >/dev/null; then
  rows+=("--|MSI|" "MControlCenter|Fans, Cooler Boost, battery charge limit|exec mcontrolcenter")
fi

# Đổi & < > để rofi không hiểu nhầm là markup; kết quả để trong biến e.
# Không dùng $(…) trong vòng lặp: mỗi lần là một tiến trình con, 60 dòng chậm thấy rõ.
esc() { e=${1//&/&amp;}; e=${e//</&lt;}; e=${e//>/&gt;}; }

lines=()
for r in "${rows[@]}"; do
  key=${r%%|*}; rest=${r#*|}; desc=${rest%%|*}
  if [ "$key" = "--" ]; then
    esc "$desc"
    lines+=("<span foreground='#8fa8c4'>$e</span>")
  else
    esc "$key"; printf -v key '%-24s' "$e"
    esc "$desc"
    lines+=("<span font_family='Noto Sans Mono' font_weight='medium' foreground='#d6d6d6'>$key</span><span foreground='#80858c'>$e</span>")
  fi
done

pick=$(printf '%s\n' "${lines[@]}" |
  rofi -dmenu -i -no-custom -markup-rows -format i -selected-row 1 -p "Shortcuts" \
       -theme-str 'window { width: 760px; } listview { lines: 14; }')
[ -z "$pick" ] && exit 0

IFS='|' read -r _ _ cmd <<<"${rows[$pick]}"
[ -n "$cmd" ] && i3-msg -q "$cmd"
