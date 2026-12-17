#!/usr/bin/env bash
# Đổi độ sáng / âm lượng và hiện một thông báo nhỏ có thanh mức (dunst).
#   osd.sh brightness up|down|N|menu [CỔNG]   độ sáng (±5%, đặt N%, hoặc menu chọn mức)
#   osd.sh kbd up|down                        đèn bàn phím (0–3)
#   osd.sh volume up|down|mute                âm lượng loa
#   osd.sh mic                                tắt/bật micro
# Độ sáng chỉnh màn đang dùng (màn có cửa sổ đang chọn), hoặc CỔNG nếu ghi rõ
# (thanh trên của mỗi màn truyền tên cổng của nó):
#   màn laptop (eDP/LVDS/DSI)  đèn nền laptop (brightnessctl)
#   màn rời           đèn của màn rời qua dây HDMI/DP (DDC/CI, cần ddcutil)

run="${XDG_RUNTIME_DIR:-/tmp}"

notify() {  # tiêu đề, giá trị 0–100 (bỏ trống = không có thanh)
  local args=(-u low -t 1500 -h string:x-dunst-stack-tag:osd)
  [ -n "${2:-}" ] && args+=(-h "int:value:$2")
  notify-send "${args[@]}" "$1"
}

focused_output() { i3-msg -t get_workspaces 2>/dev/null | jq -r '.[] | select(.focused) | .output'; }

# ── Màn rời qua DDC/CI ───────────────────────────────────────
# Số bus I2C của màn rời hợp lệ đầu tiên (bỏ qua "Invalid display" như màn laptop);
# lưu tạm để lần sau nhanh hơn
ddc_bus() {
  local f="$run/ddc-bus"
  if [ ! -s "$f" ]; then
    ddcutil detect --brief 2>/dev/null | awk '/^Display [0-9]/ {ok = 1; next} /^[^ ]/ {ok = 0} ok && /I2C bus:/ {sub(".*i2c-", ""); print; exit}' > "$f"
  fi
  cat "$f"
}
ddc() {  # chạy ddcutil cho màn rời; khóa để các lần bấm nhanh không chồng lên nhau
  flock -w 3 "$run/ddc.lock" ddcutil --bus "$(ddc_bus)" --noverify --sleep-multiplier 0.5 "$@" 2>/dev/null
}
ddc_get() { ddc getvcp 10 --brief | awk '{print $4}'; }

# Độ sáng hiện tại (%) của màn đích
get_pct() {
  if [ "$kind" = laptop ]; then
    echo $(( ($(brightnessctl -c backlight g) * 100 + $(brightnessctl -c backlight m) / 2) / $(brightnessctl -c backlight m) ))
  else
    # đọc lại từ màn hình (có thể đã chỉnh bằng nút trên màn); hỏng thì dùng số đã lưu
    local v; v=$(ddc_get)
    if [ -n "$v" ]; then echo "$v"; else cat "$run/ddc-brightness" 2>/dev/null; fi
  fi
}
set_pct() {
  if [ "$kind" = laptop ]; then
    brightnessctl -q -c backlight set "$1%"
  else
    ddc setvcp 10 "$1" && echo "$1" > "$run/ddc-brightness"
  fi
}

brightness() {
  local action=$1 target=${2:-}
  [ -z "$target" ] && target=$(focused_output)
  if [ "$action" = menu ]; then
    local levels=(100 75 50 25 10) pick
    pick=$(printf '%s%%\n' "${levels[@]}" |
           rofi -dmenu -i -no-custom -format i -p 'Brightness' -theme-str 'window { width: 280px; }')
    [ -n "$pick" ] && exec "$0" brightness "${levels[$pick]}" "$target"
    return
  fi

  case "$target" in
    eDP*|LVDS*|DSI*) kind=laptop ;;
    *)    kind=external ;;
  esac
  if [ "$kind" = external ]; then
    if ! command -v ddcutil >/dev/null; then
      notify "Brightness: install ddcutil to control this monitor"; return
    fi
    if [ -z "$(ddc_bus)" ]; then
      rm -f "$run/ddc-bus"
      notify "This monitor can't change brightness over the cable" ; return
    fi
  fi

  local pct step
  pct=$(get_pct)
  if [ -z "$pct" ]; then
    rm -f "$run/ddc-bus" "$run/ddc-brightness"
    notify "Brightness: monitor did not answer, try again"; return
  fi
  # bước 5%, dưới 10% thì bước 2%; thấp nhất 2%
  step=5; [ "$pct" -le 10 ] && step=2
  case "$action" in
    up)     pct=$(( pct + step )) ;;
    down)   pct=$(( pct - step )) ;;
    [0-9]*) pct=$action ;;
  esac
  [ "$pct" -gt 100 ] && pct=100
  [ "$pct" -lt 2 ] && pct=2
  set_pct "$pct"
  if [ "$kind" = laptop ]; then notify "Brightness $pct%" "$pct"
  else notify "Brightness $pct% · $target" "$pct"; fi
  polybar-msg action brightness hook 0 >/dev/null 2>&1
}

case "$1" in
  brightness)
    brightness "${2:-}" "${3:-}" ;;
  kbd)
    # đèn bàn phím đầu tiên của máy (vd. msiacpi::kbd_backlight, tpacpi::kbd_backlight)
    dev=$(ls /sys/class/leds 2>/dev/null | grep -m1 'kbd_backlight')
    [ -n "$dev" ] || { notify "No keyboard light"; exit 0; }
    cur=$(brightnessctl -d "$dev" g); max=$(brightnessctl -d "$dev" m)
    case "$2" in
      up)   new=$(( cur < max ? cur + 1 : max )) ;;
      down) new=$(( cur > 0 ? cur - 1 : 0 )) ;;
    esac
    # Ghi qua logind: không cần quyền root
    busctl call org.freedesktop.login1 /org/freedesktop/login1/session/auto \
      org.freedesktop.login1.Session SetBrightness ssu leds "$dev" "$new"
    notify "Keyboard light $new/$max" $(( new * 100 / max ))
    ;;
  volume)
    case "$2" in
      up)   pactl set-sink-mute @DEFAULT_SINK@ 0
            cur=$(pactl get-sink-volume @DEFAULT_SINK@ | grep -o '[0-9]*%' | head -1 | tr -d %)
            # tối đa 100% (trên 100% tiếng bị rè)
            if [ "$cur" -ge 95 ]; then pactl set-sink-volume @DEFAULT_SINK@ 100%
            else pactl set-sink-volume @DEFAULT_SINK@ +5%; fi ;;
      down) pactl set-sink-volume @DEFAULT_SINK@ -5% ;;
      mute) pactl set-sink-mute @DEFAULT_SINK@ toggle ;;
    esac
    vol=$(pactl get-sink-volume @DEFAULT_SINK@ | grep -o '[0-9]*%' | head -1 | tr -d %)
    if LC_ALL=C pactl get-sink-mute @DEFAULT_SINK@ | grep -q yes; then
      notify "Volume muted" 0
    else
      notify "Volume $vol%" "$vol"
    fi
    ;;
  mic)
    pactl set-source-mute @DEFAULT_SOURCE@ toggle
    if LC_ALL=C pactl get-source-mute @DEFAULT_SOURCE@ | grep -q yes; then
      notify "Microphone off"
    else
      notify "Microphone on"
    fi
    ;;
esac
