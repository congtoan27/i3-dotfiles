#!/usr/bin/env bash
# Win+P. Niri tự xử lý gập/mở nắp. Chỉ tự chuyển khi có đúng một màn rời.
set -eu
export LC_ALL=C.UTF-8
state=${XDG_STATE_HOME:-$HOME/.local/state}/niri-dotfiles
saved=$state/modes.tsv
menu() { rofi -dmenu -i -no-custom -p "$1"; }
detect() {
  outputs=$(niri msg -j outputs) || return 1
  internal=$(jq -r '[keys[] | select(test("^(eDP|LVDS|DSI)"))][0] // empty' <<< "$outputs")
  mapfile -t external < <(jq -r 'keys[] | select(test("^(eDP|LVDS|DSI)") | not)' <<< "$outputs")
}
# Bật màn đích và chờ Niri xác nhận trước khi tắt màn đang dùng.
only() {
  local i
  niri msg output "$1" on || return 1
  for ((i=0; i<20; i++)); do
    if niri msg -j outputs | jq -e --arg name "$1" '.[$name].current_mode != null' >/dev/null; then
      niri msg output "$2" off
      return
    fi
    sleep .1
  done
  notify-send 'Display' "Could not enable $1"
  return 1
}
modes() {
  jq -r --arg name "$1" '.[$name].modes[] | "\(.width)x\(.height)@\(.refresh_rate / 1000)"' <<< "$outputs"
}
restore() {
  local name mode
  [ -r "$saved" ] || return 0
  while read -r name mode; do
    if modes "$name" 2>/dev/null | grep -Fx "$mode" >/dev/null; then
      niri msg output "$name" mode "$mode" || true
    fi
  done < "$saved"
}
if [ "${1:-}" = watch ]; then
  last=''
  while detect; do
    connected=$(jq -c 'keys' <<< "$outputs")
    if [ "$connected" != "$last" ]; then
      last=$connected
      rm -f "${XDG_RUNTIME_DIR:?}"/niri-ddc-[0-9]*
      if [ -n "$internal" ]; then
        case ${#external[@]} in
          0) niri msg output "$internal" on || true ;;
          1) only "${external[0]}" "$internal" || true ;;
        esac
      fi
      restore
    fi
    sleep 3
  done
  exit 0
fi

detect
choices=('Resolution…')
if [ -n "$internal" ] && (( ${#external[@]} == 1 )); then
  choices+=('Laptop only' 'Extend' 'External only')
fi
choice=$(printf '%s\n' "${choices[@]}" | menu 'Displays') || exit 0
case "$choice" in
  'Laptop only') only "$internal" "${external[0]}" ;;
  'External only') only "${external[0]}" "$internal" ;;
  Extend) niri msg output "$internal" on; niri msg output "${external[0]}" on ;;
  'Resolution…')
    out=$(jq -r '.[] | select(.current_mode != null) | .name' <<< "$outputs" | menu 'Output') || exit 0
    [ -n "$out" ] || exit 0
    mode=$({ echo auto; modes "$out"; } | menu 'Resolution · Hz') || exit 0
    [ -n "$mode" ] || exit 0
    niri msg output "$out" mode "$mode"
    mkdir -p "$state"
    tmp=$(mktemp "$state/modes.XXXXXX")
    if [ -f "$saved" ]; then awk -v o="$out" '$1 != o' "$saved" > "$tmp"; fi
    if [ "$mode" != auto ]; then printf '%s\t%s\n' "$out" "$mode" >> "$tmp"; fi
    mv "$tmp" "$saved" ;;
esac
