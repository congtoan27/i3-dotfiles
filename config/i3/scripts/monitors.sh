#!/usr/bin/env bash
# Màn hình cho i3.
#   auto        có màn ngoài thì chỉ dùng màn ngoài, không thì dùng màn laptop
#   menu        Win+P: cách dùng màn hình (laptop / nhân bản / mở rộng / màn ngoài) và Resolution
#   resolution  chọn độ phân giải và tần số quét cho màn đang bật; được nhớ cho lần sau
#   watch       chạy nền từ i3: cắm/rút màn hình thì tự chọn lại như "auto"
#   lid         chạy nền từ i3: gập máy khi đang cắm màn rời thì tắt màn laptop,
#               mở máy thì quay lại chế độ trước đó (Extend / Duplicate / Laptop only)
set -u
# Số thập phân dùng dấu chấm như xrandr (locale vi_VN viết 59,95 làm awk/printf đọc và in sai)
export LC_ALL=C.UTF-8

# Độ phân giải đã chọn, mỗi dòng: CỔNG ĐỘ_PHÂN_GIẢI TẦN_SỐ  (vd. HDMI-1 1920x1080 75.00)
saved="$HOME/.config/i3/monitors.conf"

# Dò các cổng màn hình (chậm, ~1 giây) chỉ khi cần và chỉ một lần mỗi lần chạy
Q=""; internal=""; external=""
q() { [ -n "$Q" ] || Q=$(xrandr --query); printf '%s\n' "$Q"; }
detect() {
  [ -n "$Q" ] || Q=$(xrandr --query)     # lưu ở shell chính để các lệnh con dùng lại
  internal=$(q | awk '$1 ~ /^(eDP|LVDS|DSI)/ {print $1; exit}')
  external=$(q | awk '$2 == "connected" && $1 !~ /^(eDP|LVDS|DSI)/ {print $1; exit}')
}

# Tắt mọi cổng khác (kể cả cổng vừa rút dây) để i3 không giữ màn hình "ma"
others_off() {
  xrandr --current | awk -v keep="$1" '($2 == "connected" || $2 == "disconnected") && $1 != keep && $1 !~ /^(eDP|LVDS|DSI)/ {printf "--output %s --off ", $1}'
}

# Mọi chế độ của một cổng, mỗi dòng "1920x1080 100.00"
modes() {
  q | awk -v o="$1" '
    $1 == o { f = 1; next }
    f && /^[^ \t]/ { exit }
    f { for (i = 2; i <= NF; i++) { r = $i; gsub(/[*+]/, "", r); if (r != "") print $1, r } }'
}

# Chế độ đang dùng của một cổng
current() {
  q | awk -v o="$1" '
    $1 == o { f = 1; next }
    f && /^[^ \t]/ { exit }
    f { for (i = 2; i <= NF; i++) if ($i ~ /\*/) { r = $i; gsub(/[*+]/, "", r); print $1, r; exit } }'
}

# Độ phân giải ưu tiên + tần số quét cao nhất của nó (144 Hz laptop, 100 Hz HDMI)
best() {
  q | awk -v o="$1" '
    $1 == o { f = 1; next }
    f && /^[^ \t]/ { exit }
    f && /\+/ {
      max = 0
      for (i = 2; i <= NF; i++) { r = $i; gsub(/[*+]/, "", r); if (r + 0 > max) max = r + 0 }
      printf "--mode %s --rate %.2f", $1, max; exit
    }'
}

# Độ phân giải lớn nhất mà cả màn laptop và màn rời đều có, để nhân bản hiện đúng trên cả hai
common_mode() {
  { modes "$internal" | awk '{print "i", $1}'; modes "$external" | awk '{print "e", $1}'; } |
  awk '{ has[$2] = has[$2] $1 }
       END { for (m in has) if (has[m] ~ /i/ && has[m] ~ /e/) { split(m, d, "x"); print d[1] * d[2], m } }' |
  sort -rn | awk 'NR == 1 {print $2}'
}

# Chế độ đã lưu cho cổng này (nếu màn hình còn hỗ trợ), không thì chế độ tốt nhất
mode_args() {
  local m r
  read -r m r < <(awk -v o="$1" '$1 == o {print $2, $3}' "$saved" 2>/dev/null)
  if [ -n "${m:-}" ] && modes "$1" | grep -qx "$m $r"; then
    echo "--mode $m --rate $r"
  else
    best "$1"
  fi
}

apply() {
  case "$1" in
    internal) xrandr --output "$internal" $(mode_args "$internal") --primary --pos 0x0 $(others_off "") ;;
    external) xrandr --output "$external" $(mode_args "$external") --primary --pos 0x0 \
                     --output "$internal" --off $(others_off "$external") ;;
    extend)   xrandr --output "$internal" $(mode_args "$internal") --pos 0x0 \
                     --output "$external" $(mode_args "$external") --primary --right-of "$internal" ;;
    mirror)   local m; m=$(common_mode)
              if [ -n "$m" ]; then
                xrandr --output "$internal" --mode "$m" --primary --pos 0x0 \
                       --output "$external" --mode "$m" --same-as "$internal"
              else                         # không có độ phân giải chung: mỗi màn dùng chế độ tốt nhất
                xrandr --output "$internal" $(mode_args "$internal") --primary --pos 0x0 \
                       --output "$external" $(best "$external") --same-as "$internal"
              fi ;;
  esac
  wallpaper
  "$HOME/.config/polybar/launch.sh" >/dev/null 2>&1 &
}

# Hình nền: ~/.config/i3/images/wallpaper.png nếu có, không thì nền màu tối
wallpaper() {
  local w="$HOME/.config/i3/images/wallpaper.png"
  if [ -f "$w" ]; then feh --no-fehbg --bg-fill "$w"; else xsetroot -solid '#121212'; fi
}

icon() { printf "<span font='Material Design Icons 13'>%s</span>   %s" "$1" "$2"; }
menu() { rofi -dmenu -i -no-custom -markup-rows -format i -p "$1" -theme-str 'window { width: 420px; }'; }

case "${1:-auto}" in
  auto)
    detect
    # Máy bàn, máy ảo: giữ bố trí hiện tại, không tắt màn hình phụ hay truyền --output rỗng.
    if [ -z "$internal" ]; then wallpaper; exit 0; fi
    if [ -n "$external" ]; then apply external; else apply internal; fi ;;

  menu)
    detect
    rows=(); actions=()
    if [ -n "$internal" ] && [ -n "$external" ]; then
      rows+=("$(icon '' 'Laptop only')" "$(icon '' 'Duplicate')"
             "$(icon '' 'Extend')" "$(icon '' 'External only')")
      actions+=(internal mirror extend external)
    fi
    rows+=("$(icon '' 'Resolution…')"); actions+=(resolution)
    pick=$(printf '%s\n' "${rows[@]}" | menu 'Display')
    [ -z "$pick" ] && exit 0
    if [ "${actions[$pick]}" = resolution ]; then exec "$0" resolution; fi
    apply "${actions[$pick]}" ;;

  resolution)
    Q=$(xrandr --query)
    mapfile -t active < <(xrandr --listactivemonitors | awk 'NR > 1 {print $NF}')
    [ ${#active[@]} -eq 0 ] && exit 0
    out=${active[0]}
    if [ ${#active[@]} -gt 1 ]; then
      i=$(printf '%s\n' "${active[@]}" | sed -E 's/^(eDP|LVDS|DSI).*/& (laptop)/' | menu 'Which display')
      [ -z "$i" ] && exit 0
      out=${active[$i]}
    fi
    # gộp các tần số gần nhau (59.97 / 59.96 / 60.02 → 60 Hz), giữ thứ tự của xrandr
    hz() { printf '%.0f' "$1"; }
    cur=$(current "$out"); cur_key="${cur% *} $(hz "${cur#* }")"
    mapfile -t list < <(modes "$out" | awk '{ k = $1 " " int($2 + 0.5) } !seen[k]++')
    rows=("Default (best)")
    for l in "${list[@]}"; do
      label="${l% *}  ·  $(hz "${l#* }") Hz"
      [ "${l% *} $(hz "${l#* }")" = "$cur_key" ] && label="$label   <span alpha='60%'>current</span>"
      rows+=("$label")
    done
    pick=$(printf '%s\n' "${rows[@]}" | menu "Resolution · $out")
    [ -z "$pick" ] && exit 0
    others=$(grep -v "^$out " "$saved" 2>/dev/null)
    if [ "$pick" -eq 0 ]; then
      printf '%s\n' "$others" | sed '/^$/d' > "$saved"
      xrandr --output "$out" $(best "$out")
    else
      l=${list[$((pick - 1))]}
      { printf '%s\n' "$others" | sed '/^$/d'; echo "$out $l"; } > "$saved"
      xrandr --output "$out" --mode "${l% *}" --rate "${l#* }"
    fi
    wallpaper
    Q=""                                   # dò lại để thông báo đúng chế độ mới
    now=$(current "$out")
    notify-send -u low "Display" "$out: ${now% *} · $(hz "${now#* }") Hz" ;;

  lid)
    pidfile="${XDG_RUNTIME_DIR:-/tmp}/i3-monitors-lid.pid"
    old=$(cat "$pidfile" 2>/dev/null)       # bản mới thay bản cũ còn sót
    if [ -n "$old" ] && [ "$old" != $$ ] && grep -q monitors.sh "/proc/$old/cmdline" 2>/dev/null; then kill "$old"; fi
    echo $$ > "$pidfile"
    trap 'pkill -P $$; exit 0' TERM INT    # bị dừng thì dừng luôn gdbus
    # UPower báo mỗi khi nắp máy đóng/mở (không cần quyền root)
    gdbus monitor --system --dest org.freedesktop.UPower --object-path /org/freedesktop/UPower |
    while read -r line; do
      case "$line" in
        *"'LidIsClosed': <true>"*)  "$0" lid-closed ;;
        *"'LidIsClosed': <false>"*) "$0" lid-opened ;;
      esac
    done &
    wait ;;

  lid-closed)
    detect
    [ -n "$external" ] || exit 0          # không cắm màn rời: máy sẽ ngủ, không cần làm gì
    mapfile -t act < <(xrandr --listactivemonitors | awk 'NR > 1 {print $NF, $3}')
    printf '%s\n' "${act[@]}" | grep -qE '^(eDP|LVDS|DSI)' || exit 0   # màn laptop đã tắt sẵn
    if [ ${#act[@]} -eq 1 ]; then
      mode=internal
    elif [ "$(printf '%s\n' "${act[@]}" | sed 's/.*+\([0-9]*\)+\([0-9]*\)$/\1 \2/' | sort -u | wc -l)" -eq 1 ]; then
      mode=mirror                          # hai màn cùng vị trí = nhân bản
    else
      mode=extend
    fi
    echo "$mode" > "${XDG_RUNTIME_DIR:-/tmp}/lid-saved-mode"
    apply external ;;

  lid-opened)
    f="${XDG_RUNTIME_DIR:-/tmp}/lid-saved-mode"
    [ -f "$f" ] || exit 0
    mode=$(cat "$f"); rm -f "$f"
    detect
    [ -n "$external" ] || exit 0
    apply "$mode" ;;

  watch)
    pidfile="${XDG_RUNTIME_DIR:-/tmp}/i3-monitors-watch.pid"
    old=$(cat "$pidfile" 2>/dev/null)       # bản mới thay bản cũ còn sót
    if [ -n "$old" ] && [ "$old" != $$ ] && grep -q monitors.sh "/proc/$old/cmdline" 2>/dev/null; then kill "$old"; fi
    echo $$ > "$pidfile"
    trap 'pkill -P $$; exit 0' TERM INT    # bị dừng thì dừng luôn udevadm
    # --current: không bắt card màn hình dò lại (tránh tự sinh thêm sự kiện)
    connected() { xrandr --current | awk '$2 == "connected" {print $1}' | tr '\n' ' '; }
    last=$(connected)
    udevadm monitor --udev --subsystem-match=drm | while read -r line; do
      case "$line" in *change*) ;; *) continue ;; esac
      sleep 1.5
      while read -r -t 0.3 _; do :; done   # bỏ qua các sự kiện dồn lại
      now=$(connected)
      [ "$now" = "$last" ] && continue
      last=$now
      rm -f "${XDG_RUNTIME_DIR:-/tmp}"/ddc-bus "${XDG_RUNTIME_DIR:-/tmp}"/ddc-brightness   # màn rời có thể đã khác
      "$0" auto
    done &
    wait ;;
esac
