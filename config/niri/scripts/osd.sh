#!/usr/bin/env bash
# Đổi độ sáng / âm lượng và hiện một thông báo nhỏ có thanh mức (mako).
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
  local args=(-u low -t 1500)
  [ -n "${2:-}" ] && args+=(-h "int:value:$2")
  notify-send "${args[@]}" "$1"
}

focused_output() { niri msg -j focused-output 2>/dev/null | jq -r '.name // empty'; }

# ── Màn rời qua DDC/CI ───────────────────────────────────────
# Ghép cổng DRM với bus DDC của chính màn đang điều chỉnh.
ddc_bus() {
  local path link
  for path in /sys/class/drm/card*-"$1"/ddc; do
    [ -L "$path" ] || continue
    link=$(readlink "$path")
    if [[ $link =~ i2c-([0-9]+)$ ]]; then echo "${BASH_REMATCH[1]}"; return; fi
  done
  return 1
}
ddc() {  # chạy ddcutil cho màn rời; khóa để các lần bấm nhanh không chồng lên nhau
  flock -w 3 "$run/ddc.lock" ddcutil --bus "$bus" --noverify --sleep-multiplier 0.5 "$@" 2>/dev/null
}
ddc_get() { ddc getvcp 10 --brief | awk '{print $4}'; }

# Độ sáng hiện tại (%) của màn đích
get_pct() {
  if [ "$kind" = laptop ]; then
    local cur max
    cur=$(brightnessctl -c backlight g) && max=$(brightnessctl -c backlight m) && (( max > 0 )) || return 1
    echo $(( (cur * 100 + max / 2) / max ))
  else
    # Không truy vấn DDC mỗi lần Waybar làm mới.
    if [ "$action" = status ] && [ -e "$cache" ]; then cat "$cache"; return; fi
    local v
    v=$(ddc_get)
    if [[ $v =~ ^[0-9]+$ ]]; then echo "$v" > "$cache"
    elif [ "$action" = status ]; then touch "$cache"; fi
    cat "$cache" 2>/dev/null
  fi
}
set_pct() {
  if [ "$kind" = laptop ]; then
    brightnessctl -q -c backlight set "$1%"
  else
    ddc setvcp 10 "$1" && echo "$1" > "$cache"
  fi
}

brightness() {
  local action=$1 target=${2:-${WAYBAR_OUTPUT_NAME:-}} bus cache kind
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
    "") return ;;
    *)    kind=external ;;
  esac
  if [ "$kind" = external ]; then
    if ! command -v ddcutil >/dev/null || ! bus=$(ddc_bus "$target"); then
      if [ "$action" = status ]; then echo ""; else notify "DDC/CI unavailable on $target"; fi
      return
    fi
    cache="$run/niri-ddc-$bus"
  fi

  local pct step
  pct=$(get_pct 2>/dev/null)
  if [ "$action" = status ]; then
    if [[ $pct =~ ^[0-9]+$ ]]; then echo " $pct%"; else echo ""; fi
    return
  fi
  if ! [[ $pct =~ ^[0-9]+$ ]]; then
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
  set_pct "$pct" || { notify "Cannot set brightness"; return; }
  if [ "$kind" = laptop ]; then notify "Brightness $pct%" "$pct"
  else notify "Brightness $pct% · $target" "$pct"; fi

}

case "$1" in
  brightness)
    brightness "${2:-}" "${3:-}" ;;
  kbd)
    # đèn bàn phím đầu tiên của máy (vd. msiacpi::kbd_backlight, tpacpi::kbd_backlight)
    dev=""
    for led in /sys/class/leds/*kbd_backlight*; do
      if [ -d "$led" ]; then dev=${led##*/}; break; fi
    done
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
