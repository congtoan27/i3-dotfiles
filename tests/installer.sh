#!/usr/bin/env bash
# Thử ngoại tuyến, HOME tạm. Không cài gói hay kết nối phiên đồ họa thật.
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "${tmp:?}"' EXIT
export HOME="$tmp/home" XDG_RUNTIME_DIR="$tmp/run" PATH="$tmp/bin:/usr/bin:/bin"
unset XDG_CONFIG_HOME XDG_STATE_HOME XDG_DATA_HOME XDG_CACHE_HOME DISPLAY WAYLAND_DISPLAY DBUS_SESSION_BUS_ADDRESS NIRI_KEYRING
mkdir -p "$HOME" "$tmp/bin" "$XDG_RUNTIME_DIR"
export TEST_LOG="$tmp/commands"
cat > "$tmp/bin/sudo" <<'STUB'
#!/bin/sh
echo "sudo $*" >> "$TEST_LOG"
STUB
cat > "$tmp/bin/apt-cache" <<'STUB'
#!/bin/sh
[ "$LC_ALL" = C ] || exit 9
shift
for p do
  if [ "$p" = "$MISSING" ]; then v='(none)'; else v=1.2; fi
  printf '%s:\n  Candidate: %s\n' "$p" "$v"
done
STUB
for cmd in fc-cache notify-send; do
  ln -s /bin/true "$tmp/bin/$cmd"
done
chmod +x "$tmp/bin/"{sudo,apt-cache}
export XDG_CURRENT_DESKTOP=X-Cinnamon
./install.sh --niri-only --dry-run > "$tmp/plan"
grep -q 'install .*--no-remove -y niri xwayland-satellite .*waybar .*gnome-keyring' "$tmp/plan"
if grep -Eq 'purge |chsh |git clone|brave-origin|claude-desktop|neovim|i3-wm|xserver-xorg|polybar|picom|duxlabs.sources' "$tmp/plan"; then exit 1; fi
[ ! -e "$TEST_LOG" ] && [ -z "$(ls -A "$HOME")" ] || exit 1

# Dừng trước khi ghi cấu hình nếu thiếu Niri, kể cả sau khi thêm PPA giả.
if MISSING=niri ./install.sh --niri-only > "$tmp/missing"; then exit 1; fi
grep -q 'Thiếu gói bắt buộc: niri' "$tmp/missing"
if grep -q 'install .*waybar' "$TEST_LOG" || [ -e "$HOME/.config/niri/config.kdl" ]; then exit 1; fi
: > "$TEST_LOG"

for keyring in gnome kde; do
  export HOME="$tmp/$keyring" NIRI_KEYRING="$keyring"
  C="$HOME/.config"
  mkdir -p "$C/fcitx5" "$C/i3/images"
  mkdir -p "$C/systemd/user"
  echo custom-unit > "$C/systemd/user/waybar.service"
  ln -s missing.service "$C/systemd/user/mako.service"
  echo custom > "$C/fcitx5/profile"
  echo previous > "$HOME/.xsessionrc"
  echo wallpaper > "$C/i3/images/wallpaper.png"
  ./install.sh --no-sudo --niri-only > "$tmp/install"
  echo '// user' >> "$C/niri/config.kdl"
  echo own > "$C/niri/images/wallpaper.png"
  ./install.sh --no-sudo --niri-only > "$tmp/reinstall"
  grep -qx '// user' "$HOME"/.config-backup-niri-*/niri/config.kdl
  cmp config/niri/config.kdl "$C/niri/config.kdl"
  grep -qx custom-unit "$HOME"/.config-backup-niri-*/systemd/user/waybar.service
  [ "$(readlink "$HOME"/.config-backup-niri-*/systemd/user/mako.service)" = missing.service ]
  for unit in waybar mako; do
    [ "$(readlink "$C/systemd/user/$unit.service")" = /dev/null ]
  done
  grep -qx custom "$C/fcitx5/profile"
  grep -qx previous "$HOME/.xsessionrc"
  grep -qx wallpaper "$C/i3/images/wallpaper.png"
  grep -qx own "$C/niri/images/wallpaper.png"
  [ "$(grep -c '^image=' "$C/swaylock/config")" = 1 ]
  [ -x "$C/niri/scripts/session.sh" ]
  grep -q '^org.freedesktop.impl.portal.Secret=' "$C/xdg-desktop-portal/niri-portals.conf"
  jq -e '.["modules-left"] | index("niri/workspaces")' "$C/waybar/config.jsonc" >/dev/null
  for path in i3/config picom polybar dunst; do [ ! -e "$C/$path" ]; done
done
[ ! -s "$TEST_LOG" ]

# Màn ngoài được bật và xác nhận trước khi tắt màn laptop.
cat > "$tmp/bin/niri" <<'STUB'
#!/bin/sh
case "$*" in
  "msg -j outputs") echo '{"eDP-1":{"current_mode":0},"HDMI-A-1":{"current_mode":0}}' ;;
  "msg output "*) echo "$*" >> "$TEST_LOG" ;;
  *) exit 1 ;;
esac
STUB
printf '#!/bin/sh\ncat >/dev/null\necho "External only"\n' > "$tmp/bin/rofi"
chmod +x "$tmp/bin/"{niri,rofi}
"$C/niri/scripts/monitors.sh"
printf '%s\n' 'msg output HDMI-A-1 on' 'msg output eDP-1 off' | cmp - "$TEST_LOG"
echo 'OK: APT, --niri-only, chuyển cấu hình, cài lại, sao lưu và màn hình'
