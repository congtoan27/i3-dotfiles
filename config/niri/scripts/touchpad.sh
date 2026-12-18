#!/usr/bin/env bash
# Niri theo dõi config.kdl và tự nạp lại khi cờ off thay đổi.
set -eu
config=${XDG_CONFIG_HOME:-$HOME/.config}/niri/config.kdl
[ -f "$config" ] && [ ! -L "$config" ] || exit 1
state=on
grep -q '^        off // touchpad-toggle$' "$config" && state=off
case "$1:$state" in
  on:*|toggle:off) new='// off'; label=on ;;
  off:*|toggle:on) new=off; label=off ;;
  *) exit 1 ;;
esac
tmp=$(mktemp "$config.XXXXXX")
trap 'rm -f "$tmp"' EXIT
sed -E "s|^        (// )?off // touchpad-toggle$|        $new // touchpad-toggle|" "$config" > "$tmp"
grep -q "^        $new // touchpad-toggle$" "$tmp" || exit 1
niri validate -c "$tmp" && mv "$tmp" "$config" && notify-send -u low "Touchpad $label"
