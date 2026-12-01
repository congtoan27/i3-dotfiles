#!/usr/bin/env bash
# Cài cấu hình i3 này lên Debian 12+, Ubuntu 24.04+ hoặc Linux Mint 22+.
#   ./install.sh             cài gói và chép cấu hình (hỏi trước những việc quan trọng)
#   ./install.sh -y          đồng ý hết, không hỏi
#   ./install.sh --dry-run   chỉ in ra những việc sẽ làm, không thay đổi gì
#   ./install.sh --no-sudo   không cài gói, không làm gì cần sudo (chỉ chép cấu hình)
set -euo pipefail

HERE=$(cd "$(dirname "$0")" && pwd)
CONF="${XDG_CONFIG_HOME:-$HOME/.config}"
YES=0; DRY=0; NOSUDO=0; RELOGIN=0
for a in "$@"; do
  case "$a" in
    -y|--yes)  YES=1 ;;
    --dry-run) DRY=1 ;;
    --no-sudo) NOSUDO=1 ;;
    -h|--help) sed -n '2,6p' "$0"; exit 0 ;;
    *) echo "Không hiểu tuỳ chọn: $a (xem ./install.sh --help)"; exit 1 ;;
  esac
done

say()  { printf '\n\033[1;34m==\033[0m \033[1m%s\033[0m\n' "$*"; }
info() { printf '   %s\n' "$*"; }
warn() { printf '   \033[33m! %s\033[0m\n' "$*"; }
die()  { printf '\033[31mLỗi: %s\033[0m\n' "$*"; exit 1; }
run()  { if [ "$DRY" = 1 ]; then printf '   $ %s\n' "$*"; else "$@"; fi; }
ask()  {
  [ "$YES" = 1 ] && return 0
  [ "$DRY" = 1 ] && { info "(hỏi) $1 → bỏ qua khi chạy thử"; return 1; }
  local r; read -rp "   $1 [y/N] " r; [[ ${r:-} =~ ^[YyCc] ]]
}
has()  { command -v "$1" >/dev/null 2>&1; }
# so sánh phiên bản: ver_ge 3.6.1 3.7  → sai
ver_ge() { [ "$(printf '%s\n%s\n' "$2" "$1" | sort -V | head -1)" = "$2" ]; }

# ── 0. Kiểm tra ────────────────────────────────────────────────
say "Kiểm tra hệ thống"
[ "$(id -u)" -ne 0 ] || die "đừng chạy bằng sudo/root; script sẽ tự hỏi mật khẩu sudo khi cần."
[ -r /etc/os-release ] || die "không đọc được /etc/os-release."
. /etc/os-release
case " ${ID:-} ${ID_LIKE:-} " in
  *" debian "*|*" ubuntu "*) info "Hệ điều hành: ${PRETTY_NAME:-$ID}" ;;
  *) die "chỉ hỗ trợ Debian, Ubuntu, Linux Mint (đang là: ${PRETTY_NAME:-$ID})." ;;
esac
has apt-get || die "không có apt-get."

# Ví mật khẩu: KWallet (máy có KDE) hay GNOME Keyring (Ubuntu, Mint, …)
if has kwalletd6 || has kwalletd5; then KEYRING=kde; else KEYRING=gnome; fi
KEYRING=${I3D_KEYRING:-$KEYRING}     # chỉ để thử: I3D_KEYRING=gnome ./install.sh …
info "Ví mật khẩu sẽ dùng: $([ $KEYRING = kde ] && echo KWallet || echo 'GNOME Keyring')"

# ── 1. Cài gói ─────────────────────────────────────────────────
PKGS=(
  # i3 chạy trên Xorg; Ubuntu/Kubuntu 26.04 chỉ cài sẵn Wayland nên phải cài thêm
  xserver-xorg
  i3-wm i3lock xss-lock polybar picom rofi dunst libnotify-bin
  kitty fish feh x11-xserver-utils xinput
  brightnessctl playerctl pulseaudio-utils flameshot pavucontrol
  jq python3 bluez network-manager ddcutil gammastep
  fcitx5 fcitx5-unikey fcitx5-config-qt
  fcitx5-frontend-gtk3 fcitx5-frontend-gtk4 fcitx5-frontend-qt5 fcitx5-frontend-qt6
  fonts-noto-core fonts-noto-cjk fonts-dejavu-core
  breeze-cursor-theme breeze-icon-theme
  xdg-desktop-portal xdg-desktop-portal-gtk
)
has tlp || PKGS+=(power-profiles-daemon)          # TLP và power-profiles-daemon không dùng chung được
[ "$KEYRING" = gnome ] && PKGS+=(gnome-keyring libpam-gnome-keyring)
polkit_found=0
for p in /usr/lib/*/libexec/polkit-kde-authentication-agent-1 /usr/libexec/polkit-kde-authentication-agent-1 \
         /usr/lib/policykit-1-gnome/polkit-gnome-authentication-agent-1 /usr/libexec/polkit-gnome-authentication-agent-1 \
         /usr/libexec/polkit-mate-authentication-agent-1 /usr/lib/*/polkit-mate/polkit-mate-authentication-agent-1 /usr/bin/lxpolkit; do
  [ -x "$p" ] && polkit_found=1
done
[ "$polkit_found" = 1 ] || PKGS+=(lxpolkit)

if [ "$NOSUDO" = 1 ]; then
  say "Bỏ qua cài gói (--no-sudo)"
else
  say "Cài gói (cần mật khẩu sudo)"
  run sudo apt-get update
  # Hỏi apt một lần cho mọi gói (hỏi từng gói mất gần 1 giây): gói có Candidate là cài được
  declare -A ok=()
  while read -r p; do ok[$p]=1; done < <(apt-cache policy "${PKGS[@]}" 2>/dev/null |
    awk '/^[^ ]/ { p = $0; sub(/:$/, "", p) } /^  Candidate:/ && $2 != "(none)" { print p }')
  avail=(); missing=()
  for p in "${PKGS[@]}"; do
    if [ -n "${ok[$p]:-}" ]; then avail+=("$p"); else missing+=("$p"); fi
  done
  [ ${#missing[@]} -gt 0 ] && warn "Bản phân phối này không có (bỏ qua): ${missing[*]}"
  run sudo apt-get install -y "${avail[@]}"

  # brightnessctl cần nhóm video; ddcutil bản cũ (1.x) cần nhóm i2c
  for g in video i2c; do
    if getent group "$g" >/dev/null && [[ " $(id -nG "$USER") " != *" $g "* ]]; then
      run sudo usermod -aG "$g" "$USER"; RELOGIN=1
    fi
  done
fi

# ── 2. Sao lưu cấu hình cũ ─────────────────────────────────────
BK="$HOME/.config-backup-i3-$(date +%Y%m%d-%H%M%S)"
say "Sao lưu cấu hình cũ vào $BK"
for f in i3 polybar picom rofi dunst kitty gammastep fish/config.fish fish/functions/fish_prompt.fish \
         fish/functions/fish_right_prompt.fish fcitx5/profile autostart/picom.desktop xdg-desktop-portal/i3-portals.conf \
         plasma-workspace/env/fcitx5.sh plasma-workspace/env/i3-dotfiles.sh; do
  if [ -e "$CONF/$f" ]; then
    run mkdir -p "$BK/$(dirname "$f")"
    run cp -a "$CONF/$f" "$BK/$f"
    info "đã sao lưu ~/.config/$f"
  fi
done
if [ -e "$HOME/.xsessionrc" ]; then
  run mkdir -p "$BK"
  run cp -a "$HOME/.xsessionrc" "$BK/.xsessionrc"
  info "đã sao lưu ~/.xsessionrc"
fi

# ── 3. Chép cấu hình ───────────────────────────────────────────
say "Chép cấu hình vào ~/.config"
for d in i3 polybar picom rofi dunst kitty gammastep fish autostart; do
  run mkdir -p "$CONF/$d"
  run cp -a "$HERE/config/$d/." "$CONF/$d/"
done
# Không ghi đè bộ gõ đã chỉnh sẵn
if [ ! -e "$CONF/fcitx5/profile" ]; then
  run mkdir -p "$CONF/fcitx5"; run cp "$HERE/config/fcitx5/profile" "$CONF/fcitx5/profile"
else
  info "giữ nguyên cấu hình bộ gõ Fcitx5 sẵn có"
fi
run chmod +x "$CONF"/i3/scripts/* "$CONF"/polybar/launch.sh "$CONF"/polybar/scripts/*

say "Cài font icon (Material Design Icons) cho người dùng"
run mkdir -p "$HOME/.local/share/fonts"
run cp "$HERE/fonts/materialdesignicons-webfont.ttf" "$HOME/.local/share/fonts/"
has fc-cache && run fc-cache -f "$HOME/.local/share/fonts" >/dev/null

# ── 4. Chỉnh theo máy ──────────────────────────────────────────
say "Chỉnh cấu hình theo máy này"

# picom 12 mới có "rules" và "animations"; bản cũ hơn dùng picom-legacy.conf
if has picom; then
  pv=$(picom --version 2>/dev/null | grep -oE '[0-9]+' | head -1)
  if [ -n "$pv" ] && [ "$pv" -lt 12 ]; then
    run cp "$CONF/picom/picom-legacy.conf" "$CONF/picom/picom.conf"
    info "picom $pv: dùng cấu hình cho bản cũ (không có hiệu ứng phóng to/trượt)"
  else
    info "picom ${pv:-?}: dùng cấu hình đầy đủ"
  fi
fi

# polybar 3.7 mới có module khay hệ thống; bản cũ dùng tray-position
if has polybar; then
  bv=$(polybar --version 2>/dev/null | grep -oE '[0-9]+\.[0-9]+(\.[0-9]+)?' | head -1)
  if [ -n "$bv" ] && ! ver_ge "$bv" 3.7; then
    run sed -i -e 's/^modules-right = tray /modules-right = /' \
               -e 's/^\[bar\/main\]$/[bar\/main]\ntray-position = right/' "$CONF/polybar/config.ini"
    info "polybar $bv: dùng khay hệ thống kiểu cũ"
  fi
fi

# Tên pin và bộ sạc của máy (BAT0/BAT1, AC/ADP1, …); máy bàn thì bỏ ô pin
bat=$(ls /sys/class/power_supply 2>/dev/null | grep -m1 '^BAT' || true)
ac=""
for p in /sys/class/power_supply/*; do
  [ "$(cat "$p/type" 2>/dev/null)" = Mains ] && { ac=$(basename "$p"); break; }
done
if [ -n "$bat" ]; then
  run sed -i -e "s/^battery = .*/battery = $bat/" -e "s/^adapter = .*/adapter = ${ac:-AC}/" "$CONF/polybar/config.ini"
  info "pin: $bat, bộ sạc: ${ac:-AC}"
else
  run sed -i 's/ battery / /' "$CONF/polybar/config.ini"
  info "không có pin (máy bàn): bỏ ô pin trên thanh trên"
fi

# Biến môi trường cho phiên i3 (~/.xsessionrc, chỉ áp dụng khi đăng nhập i3)
if [ "$KEYRING" = kde ]; then
  kv=6; has kwalletd6 || kv=5
  keyring_env="    # Dùng chung ví KWallet với KDE (Brave, Chrome, VS Code, Claude… không bắt đăng nhập lại)
    export XDG_CURRENT_DESKTOP=i3:KDE
    export KDE_SESSION_VERSION=$kv
    ls /usr/lib/*/qt*/plugins/platformthemes/KDEPlasmaPlatformTheme*.so >/dev/null 2>&1 && export QT_QPA_PLATFORMTHEME=kde
    # Báo lại cho D-Bus (Debian đã gửi XDG_CURRENT_DESKTOP=i3 trước khi đọc file này)
    dbus-update-activation-environment --systemd XDG_CURRENT_DESKTOP KDE_SESSION_VERSION 2>/dev/null"
  portals="[preferred]
default=$(ls /usr/share/xdg-desktop-portal/portals/kde.portal >/dev/null 2>&1 && echo 'kde;gtk' || echo gtk)
org.freedesktop.impl.portal.Secret=kwallet"
else
  keyring_env="    # Dùng GNOME Keyring (Brave, Chrome, VS Code… không bắt đăng nhập lại)
    export XDG_CURRENT_DESKTOP=i3:GNOME
    dbus-update-activation-environment --systemd XDG_CURRENT_DESKTOP 2>/dev/null"
  portals="[preferred]
default=gtk
org.freedesktop.impl.portal.Secret=gnome-keyring"
fi
block="# >>> i3-dotfiles >>>  (do install.sh tạo; chỉ áp dụng cho phiên i3)
case \"\$DESKTOP_SESSION\" in
  *i3*)
    # Bộ gõ Fcitx5
    export GTK_IM_MODULE=fcitx QT_IM_MODULE=fcitx XMODIFIERS=@im=fcitx SDL_IM_MODULE=fcitx
    export GLFW_IM_MODULE=ibus   # kitty gõ qua giao diện IBus của Fcitx5
    # Con trỏ chuột Breeze
    export XCURSOR_THEME=breeze_cursors XCURSOR_SIZE=24
    printf 'Xcursor.theme: breeze_cursors\\nXcursor.size: 24\\n' | xrdb -merge 2>/dev/null
$keyring_env
    ;;
esac
# <<< i3-dotfiles <<<"
info "~/.xsessionrc: thêm biến môi trường cho phiên i3"
if [ "$DRY" = 0 ]; then
  touch "$HOME/.xsessionrc"
  # bỏ khối cũ (nếu chạy lại script) rồi thêm khối mới
  sed -i '/^# >>> i3-dotfiles >>>/,/^# <<< i3-dotfiles <<</d' "$HOME/.xsessionrc"
  printf '%s\n' "$block" >> "$HOME/.xsessionrc"
  mkdir -p "$CONF/xdg-desktop-portal"
  printf '%s\n' "$portals" > "$CONF/xdg-desktop-portal/i3-portals.conf"
fi

# ── 5. Máy có cả Plasma Wayland: gõ tiếng Việt bằng Fcitx5 ở đó ─
# Phần ~/.xsessionrc ở trên chỉ áp dụng cho phiên i3. Trong Plasma Wayland:
#  - KWin phải tự khởi động Fcitx5 (System Settings → Keyboard → Virtual Keyboard → Fcitx 5)
#    thì ứng dụng Wayland mới nhận bộ gõ; tự chạy fcitx5 không có tác dụng.
#  - Ứng dụng chạy qua XWayland cần XMODIFIERS.
#  - Trình duyệt / ứng dụng nhân Chromium, Electron chạy Wayland gốc cần thêm cờ IME.
PLASMA_IM=0
if [ -f /usr/share/wayland-sessions/plasma.desktop ] && has kwriteconfig6 &&
   { [ -f /usr/share/applications/org.fcitx.Fcitx5.desktop ] || [ "$DRY" = 1 ]; }; then
  say "Plasma Wayland: bộ gõ Fcitx5"
  fcitx_desktop=/usr/share/applications/org.fcitx.Fcitx5.desktop
  im=$(kreadconfig6 --file kwinrc --group Wayland --key InputMethod 2>/dev/null || true)
  if [ "$im" = "$fcitx_desktop" ]; then
    info "KWin đã dùng Fcitx 5 làm bàn phím ảo"
  elif [ -z "$im" ] || ask "KWin đang dùng bàn phím ảo khác ($(basename "$im")). Đổi sang Fcitx 5?"; then
    run kwriteconfig6 --notify --file kwinrc --group Wayland --key InputMethod "$fcitx_desktop"
    info "KWin sẽ tự chạy Fcitx5 khi đăng nhập Plasma"; PLASMA_IM=1
  fi

  info "~/.config/plasma-workspace/env/fcitx5.sh: XMODIFIERS cho ứng dụng chạy qua XWayland"
  if [ "$DRY" = 0 ]; then
    mkdir -p "$CONF/plasma-workspace/env"
    printf '%s\n' "# Do i3-dotfiles/install.sh tạo. Fcitx5 cho ứng dụng chạy qua XWayland trong Plasma Wayland;" \
      "# ứng dụng Wayland gốc dùng bộ gõ do KWin khởi động." "export XMODIFIERS=@im=fcitx" \
      > "$CONF/plasma-workspace/env/fcitx5.sh"
  fi

  # Thêm cờ vào bản riêng của desktop file trong ~/.local/share/applications (file hệ thống giữ nguyên)
  ime_flags="--enable-wayland-ime --wayland-text-input-version=3"
  A="$HOME/.local/share/applications"
  apps=(); flagged=()
  for id in brave-browser.desktop com.brave.Browser.desktop brave-origin.desktop com.brave.Origin.desktop \
            google-chrome.desktop chromium.desktop chromium-browser.desktop microsoft-edge.desktop \
            vivaldi-stable.desktop code.desktop com.anthropic.Claude.desktop discord.desktop \
            slack.desktop obsidian.desktop; do
    src="$A/$id"; [ -f "$src" ] || src="/usr/share/applications/$id"
    [ -f "$src" ] || continue
    if grep -q -- '--enable-wayland-ime' "$src"; then flagged+=("${id%.desktop}")
    elif grep -qE '^Exec=(env |")' "$src"; then warn "$id: dòng Exec lạ, không thêm cờ được"
    else apps+=("$id"); fi
  done
  [ ${#flagged[@]} -gt 0 ] && info "đã có cờ gõ tiếng Việt: ${flagged[*]}"
  if [ ${#apps[@]} -gt 0 ] && ask "Thêm cờ gõ tiếng Việt trên Wayland cho: ${apps[*]%.desktop}?"; then
    for id in "${apps[@]}"; do
      src="$A/$id"; [ -f "$src" ] || src="/usr/share/applications/$id"
      if [ "$DRY" = 1 ]; then info "$id: sẽ thêm cờ (bản riêng trong ~/.local/share/applications)"; continue; fi
      mkdir -p "$A"
      if [ -f "$A/$id" ]; then mkdir -p "$BK/local-applications"; cp -a "$A/$id" "$BK/local-applications/"; fi
      sed -E "s#^(Exec=[^ ]+)#\1 $ime_flags#" "$src" > "$A/$id.tmp" && mv "$A/$id.tmp" "$A/$id"
      info "$id: đã thêm cờ (bản riêng trong ~/.local/share/applications)"
    done
    has update-desktop-database && run update-desktop-database "$A"
    has kbuildsycoca6 && run kbuildsycoca6 >/dev/null 2>&1
    PLASMA_IM=1
  fi
fi

# Vào Plasma Wayland ngay sau i3: dọn biến môi trường X11 (QT_QPA_PLATFORM=xcb) và Fcitx5
# mà phiên i3 để lại, nếu không Plasma mất taskbar và không gõ được tiếng Việt
if [ -f /usr/share/wayland-sessions/plasma.desktop ]; then
  info "~/.config/plasma-workspace/env/i3-dotfiles.sh: dọn đồ phiên i3 để lại khi vào Plasma Wayland"
  run mkdir -p "$CONF/plasma-workspace/env"
  run cp "$HERE/extras/plasma/i3-dotfiles-env.sh" "$CONF/plasma-workspace/env/i3-dotfiles.sh"
fi

# Thông báo: gói dunst và Plasma cùng khai báo khởi động dịch vụ org.freedesktop.Notifications
# qua D-Bus, D-Bus chọn bên nào tuỳ thứ tự đọc file. Có máy sẽ bật dunst trong Plasma và Plasma
# mất thông báo. File riêng trong ~/.local/share (luôn được ưu tiên) chọn theo phiên.
if [ -x /usr/bin/plasma_waitforname ] && { has dunst || [ "$DRY" = 1 ]; }; then
  D="$HOME/.local/share/dbus-1/services"
  info "~/.local/share/dbus-1/services/org.knopwob.dunst.service: thông báo trong i3 dùng dunst, trong Plasma dùng Plasma"
  if [ "$DRY" = 0 ]; then
    mkdir -p "$D"
    if [ -f "$D/org.knopwob.dunst.service" ] && ! grep -q 'i3-dotfiles' "$D/org.knopwob.dunst.service"; then
      mkdir -p "$BK/local-dbus"; cp -a "$D/org.knopwob.dunst.service" "$BK/local-dbus/"
    fi
    printf '%s\n' "# Do i3-dotfiles/install.sh tạo: phiên i3 dùng dunst, phiên khác (Plasma) dùng thông báo của Plasma" \
      "[D-BUS Service]" "Name=org.freedesktop.Notifications" \
      "Exec=/bin/sh -c 'case \"\$XDG_CURRENT_DESKTOP\" in *i3*) exec /usr/bin/dunst ;; *) exec /usr/bin/plasma_waitforname org.freedesktop.Notifications ;; esac'" \
      > "$D/org.knopwob.dunst.service"
  fi
fi

# ── 6. Riêng laptop MSI có msi-ec: Power mode đổi luôn chế độ MSI ──
if [ -d /sys/devices/platform/msi-ec ]; then
  say "Máy MSI có msi-ec"
  [ "$NOSUDO" = 1 ] && info "bỏ qua (--no-sudo): phần này cần sudo"
  if [ "$NOSUDO" = 0 ] && ask "Gắn Power mode với chế độ MSI (eco / comfort / turbo)?"; then
    run mkdir -p "$HOME/.local/bin" "$CONF/systemd/user"
    run cp "$HERE/extras/msi/msi-power-mode" "$HOME/.local/bin/"
    run chmod +x "$HOME/.local/bin/msi-power-mode"
    run cp "$HERE/extras/msi/msi-power-mode.service" "$CONF/systemd/user/"
    run sudo install -m 644 "$HERE/extras/msi/99-msi-shift-mode.rules" /etc/udev/rules.d/
    run sudo udevadm control --reload
    run sudo udevadm trigger --action=bind /sys/devices/platform/msi-ec
    run systemctl --user daemon-reload
    run systemctl --user enable --now msi-power-mode.service
  fi
fi

# ── 7. Shell mặc định ─────────────────────────────────────────
if has fish && [ "$(basename "${SHELL:-}")" != fish ]; then
  say "Shell"
  if [ "$NOSUDO" = 0 ] && ask "Đổi shell mặc định sang fish (dấu nhắc và màu đã cấu hình sẵn)?"; then
    run chsh -s "$(command -v fish)"
  else
    info "giữ shell hiện tại; gõ 'fish' để thử"
  fi
fi

# ── Xong ──────────────────────────────────────────────────────
say "Xong"
[ -f "$CONF/i3/images/wallpaper.png" ] || info "Hình nền: đặt ảnh của bạn tại ~/.config/i3/images/wallpaper.png (chưa có thì nền màu tối)."
[ "$RELOGIN" = 1 ] && info "Bạn vừa được thêm vào nhóm video/i2c (chỉnh độ sáng): cần đăng xuất rồi đăng nhập lại."
[ "$PLASMA_IM" = 1 ] && info "Plasma Wayland: đăng nhập lại Plasma và thoát hẳn rồi mở lại trình duyệt/ứng dụng để gõ tiếng Việt."
info "Đăng xuất, ở màn hình đăng nhập chọn phiên \"i3\"."
info "Trong i3: Win+F1 xem mọi phím tắt, Win+Shift+E để đăng xuất / tắt máy."
[ "$DRY" = 1 ] && info "(đây là chạy thử, chưa thay đổi gì)"
exit 0
