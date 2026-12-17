#!/usr/bin/env bash
# Thử ngoại tuyến, HOME tạm. Không cài gói hay kết nối phiên đồ họa thật.
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "${tmp:?}"' EXIT
export HOME="$tmp/home" XDG_RUNTIME_DIR="$tmp/run" PATH="$tmp/bin:/usr/bin:/bin"
unset XDG_CONFIG_HOME XDG_STATE_HOME XDG_DATA_HOME XDG_CACHE_HOME DISPLAY WAYLAND_DISPLAY DBUS_SESSION_BUS_ADDRESS I3D_KEYRING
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
cat > "$tmp/bin/nmcli" <<'STUB'
#!/bin/sh
[ "$LC_ALL" = C ] && echo wifi:connected
STUB
cat > "$tmp/bin/xrandr" <<'STUB'
#!/bin/sh
echo "$*" >> "$TEST_LOG"
echo 'Virtual-1 connected primary 1024x768+0+0'
STUB
for cmd in xrdb dbus-update-activation-environment xsetroot fc-cache; do
  ln -s /bin/true "$tmp/bin/$cmd"
done
chmod +x "$tmp/bin/"{sudo,apt-cache,nmcli,xrandr}
export XDG_CURRENT_DESKTOP=X-Cinnamon
./install.sh --i3-only --dry-run > "$tmp/plan"
grep -q 'install --no-remove -y .*i3-wm .*gnome-keyring' "$tmp/plan"
if grep -Eq 'purge |chsh |git clone|brave-origin|claude-desktop|neovim' "$tmp/plan"; then exit 1; fi
[ ! -e "$TEST_LOG" ] && [ -z "$(ls -A "$HOME")" ] || exit 1

# Phải dừng trước khi cài gói hay ghi cấu hình nếu APT thiếu i3.
if MISSING=i3-wm ./install.sh --i3-only > "$tmp/missing"; then exit 1; fi
grep -q 'Thiếu gói bắt buộc: i3-wm' "$tmp/missing"
if grep -q ' install ' "$TEST_LOG" || [ -e "$HOME/.config/i3/config" ]; then exit 1; fi
: > "$TEST_LOG"

# Hai lần cài thật vào HOME tạm cho mỗi loại ví. Giữ bộ gõ và sao lưu file người dùng sửa.
for keyring in gnome kde; do
  export HOME="$tmp/$keyring" I3D_KEYRING="$keyring"
  mkdir -p "$HOME/.config/fcitx5"
  echo custom > "$HOME/.config/fcitx5/profile"
  printf '# previous' > "$HOME/.xsessionrc"
  ./install.sh --no-sudo --i3-only > "$tmp/install"
  echo '# user' >> "$HOME/.config/i3/config"
  ./install.sh --no-sudo --i3-only > "$tmp/reinstall"
  grep -qx '# user' "$HOME"/.config-backup-i3-*/i3/config
  cmp config/i3/config "$HOME/.config/i3/config"
  grep -qx custom "$HOME/.config/fcitx5/profile"
  [ -x "$HOME/.config/i3/scripts/lock.sh" ]
  [ "$(grep -c '^# >>> i3-dotfiles >>>' "$HOME/.xsessionrc")" = 1 ]
  grep -qx '# previous' "$HOME/.xsessionrc"
  dash -n "$HOME/.xsessionrc"
  if [ "$keyring" = kde ]; then expected=i3:KDE; else expected=i3:GNOME; fi
  for session in i3 /usr/share/xsessions/i3.desktop; do
    DESKTOP_SESSION=$session dash -c '. "$HOME/.xsessionrc"; test "$XDG_CURRENT_DESKTOP" = "$1" && test "$GTK_IM_MODULE" = fcitx' sh "$expected"
  done
  DESKTOP_SESSION=cinnamon dash -c '. "$HOME/.xsessionrc"; test "$XDG_CURRENT_DESKTOP" = X-Cinnamon'
done
[ ! -s "$TEST_LOG" ]
"$HOME/.config/i3/scripts/monitors.sh" auto
[ "$(cat "$TEST_LOG")" = '--query' ]
net=$("$HOME/.config/polybar/scripts/net.sh")
[[ -n $net && $net != *offline* ]]
echo "OK: APT, --i3-only, cài lại, sao lưu, phiên X11, màn hình và mạng"
