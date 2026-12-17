#!/usr/bin/env bash
# Cài cấu hình i3 này lên Debian 12+, Ubuntu 24.04+ hoặc Linux Mint 22+, kèm (hỏi trước):
# Neovim cho React/Playwright, Node.js bằng nvm, Brave Origin, Claude Desktop, Timeshift,
# chặn snap, driver NVIDIA, msi-ec và MControlCenter cho laptop MSI.
#   ./install.sh             hỏi hết các lựa chọn ở đầu, rồi cài một mạch
#   ./install.sh -y          đồng ý hết, không hỏi
#   ./install.sh --dry-run   chỉ in ra những việc sẽ làm, không thay đổi gì
#   ./install.sh --no-sudo   không cài gói, không làm gì cần sudo (chỉ chép cấu hình)
#   ./install.sh --i3-only   cài i3 và tiện ích, giữ Snap, shell và driver, bỏ qua bộ lập trình
set -eEuo pipefail

HERE=$(cd "$(dirname "$0")" && pwd)
CONF="${XDG_CONFIG_HOME:-$HOME/.config}"
YES=0; DRY=0; NOSUDO=0; I3_ONLY=0; RELOGIN=0; REBOOT=0
for a in "$@"; do
  case "$a" in
    -y|--yes)  YES=1 ;;
    --dry-run) DRY=1 ;;
    --no-sudo) NOSUDO=1 ;;
    --i3-only) I3_ONLY=1 ;;
    -h|--help) sed -n '2,9p' "$0"; exit 0 ;;
    *) echo "Không hiểu tuỳ chọn: $a (xem ./install.sh --help)"; exit 1 ;;
  esac
done
if (( YES && I3_ONLY )); then echo "Chỉ chọn một trong -y và --i3-only."; exit 1; fi

# Ghi lại mọi thứ in ra màn hình vào log (chạy thử thì không ghi gì)
LOG=""; TEE_PID=""; KEEP_PID=""
if [ "$DRY" = 0 ]; then
  LOG="${XDG_STATE_HOME:-$HOME/.local/state}/i3-dotfiles/install-$(date +%Y%m%d-%H%M%S).log"
  mkdir -p "$(dirname "$LOG")"
  exec > >(tee -a "$LOG") 2>&1
  TEE_PID=$!
fi
on_exit() {
  if [ -n "$KEEP_PID" ]; then kill "$KEEP_PID" 2>/dev/null || true; fi
  if [ -n "$TEE_PID" ]; then exec >&- 2>&-; wait "$TEE_PID" 2>/dev/null; fi
  return 0
}
trap on_exit EXIT
# Dừng vì lỗi: nói rõ dòng nào, lệnh nào (lỗi trong run/ask… thì lấy dòng gọi hàm đó)
on_err() {
  # lệnh hỏng trong $( … ) hay ( … ) (vd. grep không thấy gì) không làm dừng script: bỏ qua
  [ "$BASH_SUBSHELL" -gt 0 ] && return 0
  local line=$1
  [ "${#FUNCNAME[@]}" -gt 2 ] && line=${BASH_LINENO[1]}
  # in ra stderr: stdout của lệnh hỏng có thể đang bị đẩy vào /dev/null
  printf '\033[31mLỗi ở dòng %s của install.sh: %s\033[0m\n' "$line" \
    "$(sed -n "${line}p" "$HERE/install.sh" | sed 's/^[[:space:]]*//')" >&2
  [ -n "$LOG" ] && printf '   Toàn bộ log: %s\n' "$LOG" >&2
  return 0
}
trap 'on_err "$LINENO" "$BASH_COMMAND"' ERR

say()  { printf '\n\033[1;34m==\033[0m \033[1m%s\033[0m\n' "$*"; }
info() { printf '   %s\n' "$*"; }
warn() { printf '   \033[33m! %s\033[0m\n' "$*"; }
die()  { printf '\033[31mLỗi: %s\033[0m\n' "$*"; exit 1; }
run()  { if [ "$DRY" = 1 ]; then printf '   $ %s\n' "$*"; else "$@"; fi; }
ask()  {
  [ "$I3_ONLY" = 1 ] && return 1
  [ "$YES" = 1 ] && return 0
  [ "$DRY" = 1 ] && { info "(hỏi) $1 → bỏ qua khi chạy thử"; return 1; }
  [ -t 0 ] || return 1
  local r; read -rp "   $1 [y/N] " r && [[ ${r:-} =~ ^[YyCc] ]]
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
  *" debian "*|*" ubuntu "*|*" linuxmint "*) info "Hệ điều hành: ${PRETTY_NAME:-$ID}" ;;
  *) die "chỉ hỗ trợ Debian, Ubuntu, Linux Mint (đang là: ${PRETTY_NAME:-$ID})." ;;
esac
has apt-get || die "không có apt-get."
USER=$(id -un)
if [ "$NOSUDO" = 0 ] && [ "$DRY" = 0 ]; then has sudo || die "Cần sudo để cài gói."; fi

# Ví mật khẩu: KWallet (máy có KDE) hay GNOME Keyring (Ubuntu, Mint, …)
if [[ ${XDG_CURRENT_DESKTOP:-} == *Cinnamon* ]] || { [ "$ID" = linuxmint ] && has cinnamon; }; then
  KEYRING=gnome
elif has kwalletd6 || has kwalletd5; then KEYRING=kde
else KEYRING=gnome; fi
KEYRING=${I3D_KEYRING:-$KEYRING}     # chỉ để thử: I3D_KEYRING=gnome ./install.sh …
info "Ví mật khẩu sẽ dùng: $([ "$KEYRING" = kde ] && echo KWallet || echo 'GNOME Keyring')"

# ── Hỏi trước mọi lựa chọn; sau đó cài một mạch, không hỏi gì nữa ──
NVM_VERSION=v0.41.0
NVIM_RELEASE=v0.11.6     # bản Neovim chính thức khi bản của apt cũ hơn 0.11 (Tree-sitter master hợp với 0.11)
NVIM_MARK="Neovim cho frontend (React/TypeScript) và Playwright"   # dòng đầu init.lua của repo
pkg_ok() { dpkg-query -W -f='${db:Status-Abbrev}' "$1" 2>/dev/null | grep -q '^ii'; }
is_ubuntu=0; [ "${ID:-}" = ubuntu ] || [[ " ${ID_LIKE:-} " == *" ubuntu "* ]] && is_ubuntu=1
is_msi=0; grep -qi 'micro-star' /sys/class/dmi/id/sys_vendor 2>/dev/null && is_msi=1
nvidia_gpu=0; has lspci && [ "$(lspci -d 10de: 2>/dev/null | grep -ciE 'vga|3d|display')" -gt 0 ] && nvidia_gpu=1

say "Chọn những gì sẽ cài (trả lời xong là cài một mạch)"
if [ "$I3_ONLY" = 1 ]; then
  info "Chỉ cài i3 và tiện ích (--i3-only)"
elif [ "$YES" = 0 ] && [ "$DRY" = 0 ] && [ ! -t 0 ]; then
  warn "Không có terminal để hỏi: mọi câu hỏi coi như trả lời 'không' (dùng -y để đồng ý hết)"
fi
W_NOSNAP=0 W_BRAVE=0 W_CLAUDE=0 W_TIMESHIFT=0 W_NVIDIA=0 W_MSIEC=0 W_MCC=0 W_MSILINK=0 W_FISH=0
W_NODE=0 W_NVIM=0
if [ "$NOSUDO" = 0 ] && [ "$I3_ONLY" = 0 ]; then
  if [ "$ID" = ubuntu ] && { pkg_ok snapd || [ ! -e /etc/apt/preferences.d/nosnap.pref ]; } &&
     ask "Gỡ snap (snapd và các ứng dụng snap, cả Firefox bản snap) và chặn cài lại?"; then W_NOSNAP=1; fi
  if ! pkg_ok brave-origin && ask "Cài trình duyệt Brave Origin (kho apt chính thức của Brave)?"; then W_BRAVE=1; fi
  if ! pkg_ok claude-desktop && ask "Cài Claude Desktop (kho apt chính thức của Anthropic)?"; then W_CLAUDE=1; fi
  if ! pkg_ok timeshift && ask "Cài Timeshift (chụp lại hệ thống để quay về khi hỏng)?"; then W_TIMESHIFT=1; fi
  if [ "$nvidia_gpu" = 1 ] && ! has nvidia-smi && has ubuntu-drivers &&
     ask "Máy có card NVIDIA: cài driver NVIDIA Ubuntu đề xuất (ubuntu-drivers)?"; then W_NVIDIA=1; fi
  if [ "$is_msi" = 1 ]; then
    if [ ! -d /sys/devices/platform/msi-ec ] &&
       ask "Laptop MSI: cài driver msi-ec mới nhất từ GitHub (DKMS; chế độ quạt, giới hạn sạc, Cooler Boost…)?"; then W_MSIEC=1; fi
    if ! pkg_ok mcontrolcenter && ask "Cài MControlCenter (ứng dụng chỉnh laptop MSI, bản .deb mới nhất trên GitHub)?"; then W_MCC=1; fi
    if [ -f "$CONF/systemd/user/msi-power-mode.service" ]; then
      W_MSILINK=1; info "MSI: cập nhật liên kết Power mode ↔ chế độ MSI đã cài"
    elif ask "Gắn Power mode với chế độ MSI (Performance → turbo, Balanced → comfort, Power saver → eco)?"; then
      W_MSILINK=1
    fi
  fi
  if [ "$(basename "$(getent passwd "$USER" | cut -d: -f7)")" != fish ] &&
     ask "Đổi shell mặc định sang fish (dấu nhắc và màu đã cấu hình sẵn)?"; then W_FISH=1; fi
fi
if [ "$NOSUDO" = 0 ] && [ ! -s "$HOME/.nvm/nvm.sh" ] && ask "Cài Node.js LTS bằng nvm $NVM_VERSION (cần cho Neovim và dự án React/Playwright)?"; then W_NODE=1; fi
if [ "$I3_ONLY" = 1 ]; then W_NVIM=0
elif grep -qs "$NVIM_MARK" "$CONF/nvim/init.lua"; then
  W_NVIM=1; info "Neovim: cập nhật cấu hình đã cài từ repo này"
elif ask "Cài cấu hình Neovim cho React/TypeScript và Playwright (cấu hình cũ được sao lưu)?"; then
  W_NVIM=1
fi

chosen=()
if [ "$W_NOSNAP" = 1 ]; then chosen+=("chặn snap"); fi
if [ "$W_BRAVE" = 1 ]; then chosen+=("Brave Origin"); fi
if [ "$W_CLAUDE" = 1 ]; then chosen+=("Claude Desktop"); fi
if [ "$W_TIMESHIFT" = 1 ]; then chosen+=("Timeshift"); fi
if [ "$W_NVIDIA" = 1 ]; then chosen+=("driver NVIDIA"); fi
if [ "$W_MSIEC" = 1 ]; then chosen+=("msi-ec"); fi
if [ "$W_MCC" = 1 ]; then chosen+=("MControlCenter"); fi
if [ "$W_MSILINK" = 1 ]; then chosen+=("Power mode ↔ MSI"); fi
if [ "$W_NODE" = 1 ]; then chosen+=("Node.js (nvm)"); fi
if [ "$W_NVIM" = 1 ]; then chosen+=("Neovim"); fi
if [ "$W_FISH" = 1 ]; then chosen+=("shell fish"); fi
info "Ngoài cấu hình i3 sẽ làm: ${chosen[*]:-(không có món tuỳ chọn nào)}"

# Nhập mật khẩu sudo một lần ở đây rồi giữ quyền tới khi xong (cài lâu hơn hạn 15 phút của sudo)
if [ "$NOSUDO" = 0 ] && [ "$DRY" = 0 ]; then
  say "Quyền sudo (nhập mật khẩu một lần, sau đó để máy tự cài)"
  sudo -v || die "cần quyền sudo (hoặc chạy với --no-sudo)"
  ( while kill -0 "$$" 2>/dev/null; do sudo -n -v 2>/dev/null || true; sleep 50; done ) >/dev/null 2>&1 &
  KEEP_PID=$!
fi

# ── 1. Cài gói ─────────────────────────────────────────────────
# Thiếu một gói ở đây thì không thể đảm bảo đăng nhập, mở terminal, khóa máy và gõ tiếng Việt.
REQUIRED=(
  xserver-xorg xserver-xorg-input-libinput xauth x11-xserver-utils
  i3-wm i3lock xss-lock polybar picom rofi dunst libnotify-bin kitty
  fcitx5 fcitx5-unikey python3 jq fontconfig
)
PKGS=(
  "${REQUIRED[@]}"
  fish feh xinput xdg-utils dbus-bin libglib2.0-bin upower procps util-linux
  brightnessctl playerctl pulseaudio-utils flameshot pavucontrol
  bluez network-manager ddcutil gammastep
  fcitx5-config-qt
  fcitx5-frontend-gtk3 fcitx5-frontend-gtk4 fcitx5-frontend-qt5 fcitx5-frontend-qt6
  fonts-noto-core fonts-noto-cjk fonts-dejavu-core
  breeze-cursor-theme breeze-icon-theme
  xdg-desktop-portal xdg-desktop-portal-gtk
)
if [ "$I3_ONLY" = 0 ]; then
  PKGS+=(git curl ca-certificates gnupg unzip build-essential gh neovim ripgrep fd-find wl-clipboard xclip)
fi
# Kubuntu Minimal có thể thiếu các ứng dụng mà phím tắt cần.
if has cinnamon && [ "$KEYRING" = gnome ]; then
  has nemo || PKGS+=(nemo)
  has gnome-calculator || PKGS+=(gnome-calculator)
elif has plasmashell; then
  has dolphin || PKGS+=(dolphin)
  has kcalc || PKGS+=(kcalc)
fi
[ "$W_TIMESHIFT" = 1 ] && PKGS+=(timeshift)
# msi-ec biên dịch theo kernel: DKMS + headers của kernel đang chạy và của các kernel sau này
if [ "$W_MSIEC" = 1 ]; then
  PKGS+=(dkms "linux-headers-$(uname -r)")
  # gói headers luôn theo kernel mới: Ubuntu là linux-headers-generic, Debian là linux-headers-<kiến trúc>
  if [ "$is_ubuntu" = 1 ]; then PKGS+=(linux-headers-generic); else PKGS+=("linux-headers-$(dpkg --print-architecture)"); fi
fi
# Giữ trình quản lý điện sẵn có nếu xung đột với power-profiles-daemon.
if ! pkg_ok tlp && ! pkg_ok tuned-ppd && ! pkg_ok laptop-mode-tools; then
  PKGS+=(power-profiles-daemon)
fi
if [ "$KEYRING" = gnome ]; then PKGS+=(gnome-keyring libpam-gnome-keyring)
else PKGS+=(libpam-kwallet5); fi
polkit_found=0
for p in /usr/lib/*/libexec/polkit-kde-authentication-agent-1 /usr/libexec/polkit-kde-authentication-agent-1 \
         /usr/lib/policykit-1-gnome/polkit-gnome-authentication-agent-1 /usr/libexec/polkit-gnome-authentication-agent-1 \
         /usr/libexec/polkit-mate-authentication-agent-1 /usr/lib/*/polkit-mate/polkit-mate-authentication-agent-1 /usr/bin/lxpolkit; do
  [ -x "$p" ] && polkit_found=1
done
[ "$polkit_found" = 1 ] || PKGS+=(lxpolkit)

# Giới hạn thời gian chờ khóa dpkg khi máy vừa khởi động đang tự cập nhật.
apt_run() { run sudo apt-get -o DPkg::Lock::Timeout=120 -o Acquire::Retries=3 "$@"; }

# Tải vào thư mục riêng, kiểm tra trước khi thay khóa hệ thống. Lỗi kho ngoài
# không được ngăn cài phiên i3 từ kho của bản phân phối.
install_extra_app() (
  local pkg=$1 key source tmp fpr
  say "Kho apt: $pkg"
  if [ "$DRY" = 1 ]; then
    info "Sẽ thêm kho $pkg và cài nếu tải được"
    return 0
  fi
  tmp=$(mktemp -d) || return 1
  trap 'rm -rf "${tmp:?}"' EXIT
  case "$pkg" in
    brave-origin)
      key=/usr/share/keyrings/brave-browser-archive-keyring.gpg
      source=/etc/apt/sources.list.d/brave-browser-release.sources
      curl -fsSL --retry 2 --max-time 60 https://brave-browser-apt-release.s3.brave.com/brave-browser-archive-keyring.gpg -o "$tmp/key" || return 1
      gpg --show-keys "$tmp/key" >/dev/null || return 1
      printf '%s\n' 'Types: deb' 'URIs: https://brave-browser-apt-release.s3.brave.com' \
        'Suites: stable' 'Components: main' 'Architectures: amd64 arm64' "Signed-By: $key" > "$tmp/source" || return 1 ;;
    claude-desktop)
      key=/usr/share/keyrings/claude-desktop-archive-keyring.asc
      source=/etc/apt/sources.list.d/claude-desktop.list
      curl -fsSL --retry 2 --max-time 60 https://downloads.claude.ai/claude-desktop/key.asc -o "$tmp/key" || return 1
      fpr=$(gpg --show-keys --with-colons "$tmp/key" | awk -F: '/^pub:/ {primary=1} /^fpr:/ && primary {print $10; primary=0}') || return 1
      if [ "$fpr" != 31DDDE24DDFAB679F42D7BD2BAA929FF1A7ECACE ]; then
        warn "Khóa ký Claude Desktop không khớp dấu vân tay công bố"
        return 1
      fi
      echo "deb [arch=amd64,arm64 signed-by=$key] https://downloads.claude.ai/claude-desktop/apt/stable stable main" > "$tmp/source" || return 1 ;;
    *) return 1 ;;
  esac
  sudo install -m 644 "$tmp/key" "$key" &&
    sudo install -m 644 "$tmp/source" "$source" &&
    apt_run -o "Dir::Etc::sourcelist=$source" -o Dir::Etc::sourceparts=- -o APT::Get::List-Cleanup=0 update &&
    apt_run install --no-remove -y "$pkg"
)

if [ "$NOSUDO" = 1 ]; then
  say "Bỏ qua cài gói (--no-sudo)"
else
  say "Cài gói (cần mật khẩu sudo)"
  apt_run update

  # Cố định ngôn ngữ riêng cho apt-cache (ví dụ vi_VN dịch Candidate thành Ứng cử).
  declare -A ok=()
  candidates=$(LC_ALL=C apt-cache policy "${PKGS[@]}" |
    awk '/^[^ ]/ { p = $0; sub(/:$/, "", p) } /^  Candidate:/ && $2 != "(none)" { print p }') ||
    die "Không đọc được danh sách gói APT."
  while read -r p; do [ -z "$p" ] || ok[$p]=1; done <<< "$candidates"
  avail=(); missing=(); required_missing=()
  for p in "${REQUIRED[@]}"; do
    [ -n "${ok[$p]:-}" ] || required_missing+=("$p")
  done
  if (( ${#required_missing[@]} )); then
    msg="Thiếu gói bắt buộc: ${required_missing[*]}. Kiểm tra nguồn APT (Ubuntu cần universe) và chạy sudo apt-get update."
    if [ "$DRY" = 1 ]; then warn "$msg"; else die "$msg"; fi
  fi
  for p in "${PKGS[@]}"; do
    if [ -n "${ok[$p]:-}" ]; then avail+=("$p"); else missing+=("$p"); fi
  done
  if (( ${#missing[@]} )); then warn "APT chưa có các gói: ${missing[*]}"; fi
  if (( ${#avail[@]} )); then apt_run install --no-remove -y "${avail[@]}"; fi
  if [ "$DRY" = 0 ]; then
    [ -x /usr/lib/xorg/Xorg ] && [ -s /usr/share/xsessions/i3.desktop ] ||
      die "Thiếu Xorg hoặc phiên đăng nhập i3 trong /usr/share/xsessions."
    for c in i3 i3lock xss-lock kitty rofi polybar dunst picom fcitx5; do
      has "$c" || die "Cài đặt chưa hoàn tất, thiếu lệnh $c."
    done
    i3 -C -c "$HERE/config/i3/config" || die "Bản i3 trên máy không đọc được cấu hình."
  fi
  if [ "$W_BRAVE" = 1 ] && ! install_extra_app brave-origin; then
    warn "Không cài được Brave Origin. Giữ Snap để tránh mất trình duyệt đang dùng."
    W_NOSNAP=0
  fi
  if [ "$W_CLAUDE" = 1 ]; then install_extra_app claude-desktop || warn "Không cài được Claude Desktop"; fi

  # Chặn snap: gỡ snapd (gỡ luôn các ứng dụng snap) và ghim để apt không cài lại
  if [ "$W_NOSNAP" = 1 ]; then
    # Firefox/Thunderbird/Chromium của Ubuntu chỉ là gói chuyển sang bản snap
    for p in firefox thunderbird chromium-browser; do
      v=$(dpkg-query -W -f='${Version}' "$p" 2>/dev/null || true)
      case "$v" in *snap*) apt_run purge -y "$p" ;; esac
    done
    pkg_ok snapd && apt_run purge -y snapd
    info "/etc/apt/preferences.d/nosnap.pref: không cho apt cài lại snapd"
    [ "$DRY" = 1 ] || printf 'Package: snapd\nPin: release a=*\nPin-Priority: -10\n' |
      sudo tee /etc/apt/preferences.d/nosnap.pref >/dev/null
  fi

  # brightnessctl cần nhóm video; ddcutil bản cũ (1.x) cần nhóm i2c
  for g in video i2c; do
    if getent group "$g" >/dev/null && [[ " $(id -nG "$USER") " != *" $g "* ]]; then
      run sudo usermod -aG "$g" "$USER"; RELOGIN=1
    fi
  done

  if [ "$W_NVIDIA" = 1 ]; then
    say "Driver NVIDIA (ubuntu-drivers)"
    run sudo ubuntu-drivers install
    REBOOT=1
  fi

  # msi-ec: bản trong kernel thường chưa biết firmware các máy MSI mới; bản GitHub cập nhật nhanh hơn
  if [ "$W_MSIEC" = 1 ]; then
    say "msi-ec (DKMS) từ github.com/BeardOverflow/msi-ec"
    src="$HOME/src/msi-ec"
    if [ -d "$src/.git" ]; then run git -C "$src" pull --ff-only
    else run mkdir -p "$HOME/src"; run git clone --depth 1 https://github.com/BeardOverflow/msi-ec "$src"; fi
    # đã có trong DKMS (chạy lại script) thì gỡ rồi cài lại bản mới
    if [ -n "$(dkms status msi_ec 2>/dev/null || true)" ]; then target=dkms-update; else target=dkms-install; fi
    run sudo make -C "$src" "$target" || warn "Cài msi-ec bằng DKMS không thành công"
    if [ "$DRY" = 0 ] && ! sudo modprobe msi_ec 2>/dev/null; then
      warn "msi-ec chưa nạp được (firmware máy này có thể chưa được hỗ trợ): xem 'journalctl -k | grep msi_ec'"
    fi
  fi

  # MControlCenter: bản .deb mới nhất trên GitHub hợp với bản Ubuntu đang dùng
  if [ "$W_MCC" = 1 ] && [ "$DRY" = 1 ]; then
    info "Sẽ tìm MControlCenter trên GitHub"
  elif [ "$W_MCC" = 1 ]; then
    say "MControlCenter (github.com/MControlSuite/MControlCenter)"
    case "${UBUNTU_CODENAME:-${VERSION_CODENAME:-}}" in
      jammy|noble|bookworm) deb_for=Ubuntu_24.04 ;;
      *) deb_for=Ubuntu_25.04 ;;
    esac
    url=$(curl -fsSL https://api.github.com/repos/MControlSuite/MControlCenter/releases/latest 2>/dev/null |
          jq -r --arg s "$deb_for.deb" '.assets[] | select(.name | endswith($s)) | .browser_download_url' 2>/dev/null |
          head -1 || true)
    if [ -z "$url" ]; then
      warn "Không tìm được bản .deb ($deb_for) của MControlCenter trên GitHub: bỏ qua"
    else
      info "$url"
      tmp=$(mktemp -d); chmod 755 "$tmp"      # apt (người dùng _apt) cần đọc được file
      run curl -fsSLo "$tmp/mcontrolcenter.deb" "$url"
      run sudo apt-get install -y "$tmp/mcontrolcenter.deb" || warn "Cài MControlCenter không thành công"
      rm -rf "${tmp:?}"
    fi
  fi
fi

# ── 2. Sao lưu cấu hình cũ ─────────────────────────────────────
# Chỉ sao lưu file bạn đã tự sửa, hoặc chưa từng do script này cài: cuối mỗi lần cài, script ghi
# mã sha256 của mọi file nó quản lý vào MANIFEST; file còn khớp mã là bản script cài, không cần giữ.
BK="$HOME/.config-backup-i3-$(date +%Y%m%d-%H%M%S)"
if [ -e "$BK" ]; then BK="$BK-$$"; fi
MANIFEST="${XDG_STATE_HOME:-$HOME/.local/state}/i3-dotfiles/files.sha256"
MANAGED=(i3 polybar picom rofi dunst kitty gammastep fish/config.fish fish/functions/fish_prompt.fish
         fish/functions/fish_right_prompt.fish fcitx5/profile autostart/picom.desktop xdg-desktop-portal/i3-portals.conf
         plasma-workspace/env/fcitx5.sh plasma-workspace/env/i3-dotfiles.sh)
[ "$W_NVIM" = 1 ] && MANAGED+=(nvim)
managed_files() {   # đường dẫn đầy đủ của mọi file script này quản lý, đang có trên máy
  local f
  for f in "${MANAGED[@]}"; do if [ -e "$CONF/$f" ]; then find "$CONF/$f" -type f; fi; done
  for f in .xsessionrc .bashrc; do if [ -e "$HOME/$f" ]; then echo "$HOME/$f"; fi; done
}
declare -A known=()
if [ -r "$MANIFEST" ]; then
  while read -r h p; do known[$p]=$h; done < "$MANIFEST"
fi

say "Sao lưu cấu hình bạn đã tự sửa"
saved=0
# Cấu hình Neovim khác (không phải của repo này): cất nguyên thư mục, không trộn với cấu hình mới
if [ "$W_NVIM" = 1 ] && [ -e "$CONF/nvim" ] && ! grep -qs "$NVIM_MARK" "$CONF/nvim/init.lua"; then
  run mkdir -p "$BK"
  run mv "$CONF/nvim" "$BK/nvim"; info "đã chuyển cấu hình Neovim cũ vào $BK/nvim"; saved=1
fi
while IFS= read -r p; do
  h=$(sha256sum "$p" 2>/dev/null | cut -d' ' -f1 || true)
  [ "${known[$p]:-}" = "$h" ] && continue
  case "$p" in "$CONF"/*) rel=${p#"$CONF"/} ;; *) rel=${p#"$HOME"/} ;; esac
  run mkdir -p "$BK/$(dirname "$rel")"
  run cp -a "$p" "$BK/$rel"
  info "đã sao lưu $p"; saved=1
done < <(managed_files)
if [ "$saved" = 1 ]; then info "→ $BK"; else info "không có file nào bạn tự sửa, không cần sao lưu"; fi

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
if [ "$W_NVIM" = 1 ]; then
  run mkdir -p "$CONF/nvim"
  run cp -a "$HERE/config/nvim/." "$CONF/nvim/"
  info "Neovim: ~/.config/nvim"
fi

say "Cài font icon (Material Design Icons) cho người dùng"
run mkdir -p "$HOME/.local/share/fonts"
run cp "$HERE/fonts/materialdesignicons-webfont.ttf" "$HOME/.local/share/fonts/"
has fc-cache && run fc-cache -f "$HOME/.local/share/fonts" >/dev/null

# ── 4. Chỉnh theo máy ──────────────────────────────────────────
say "Chỉnh cấu hình theo máy này"

# picom 12 mới có "rules" và "animations"; bản cũ hơn dùng picom-legacy.conf
if has picom; then
  pv=$(picom --version 2>/dev/null | grep -oE '[0-9]+' | head -1 || true)
  if [ -n "$pv" ] && [ "$pv" -lt 12 ]; then
    run cp "$CONF/picom/picom-legacy.conf" "$CONF/picom/picom.conf"
    info "picom $pv: dùng cấu hình cho bản cũ (không có hiệu ứng phóng to/trượt)"
  else
    info "picom ${pv:-?}: dùng cấu hình đầy đủ"
  fi
fi

# polybar 3.7 mới có module khay hệ thống; bản cũ dùng tray-position
if has polybar; then
  bv=$(polybar --version 2>/dev/null | grep -oE '[0-9]+\.[0-9]+(\.[0-9]+)?' | head -1 || true)
  if [ -n "$bv" ] && ! ver_ge "$bv" 3.7; then
    run sed -i -e 's/^modules-right = tray /modules-right = /' \
               -e 's/^\[bar\/main\]$/[bar\/main]\ntray-position = right/' "$CONF/polybar/config.ini"
    info "polybar $bv: dùng khay hệ thống kiểu cũ"
  fi
fi

# Tên pin và bộ sạc của máy (BAT0/BAT1, AC/ADP1, …); máy bàn thì bỏ ô pin
bat=""
for p in /sys/class/power_supply/BAT*; do
  if [ -d "$p" ]; then bat=${p##*/}; break; fi
done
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
case \"\${DESKTOP_SESSION:-\${XDG_SESSION_DESKTOP:-}}\" in
  i3|i3-*|*/i3|*/i3.desktop|i3.desktop)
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
  if [ -n "$(tail -c 1 "$HOME/.xsessionrc")" ]; then echo >> "$HOME/.xsessionrc"; fi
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
if [ "$I3_ONLY" = 0 ] && [ -f /usr/share/wayland-sessions/plasma.desktop ] && has kwriteconfig6 &&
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

# nvidia-settings tự chạy khi đăng nhập Plasma Wayland và lần nào cũng lỗi (chỉ dùng được trên X11)
if [ "$I3_ONLY" = 0 ] && [ -f /usr/share/wayland-sessions/plasma.desktop ] && [ -f /etc/xdg/autostart/nvidia-settings-autostart.desktop ]; then
  info "~/.config/autostart/nvidia-settings-autostart.desktop: tắt nvidia-settings tự chạy trong Plasma"
  if [ "$DRY" = 0 ]; then
    mkdir -p "$CONF/autostart"
    printf '%s\n' "[Desktop Entry]" "Type=Application" "Name=NVIDIA X Server Settings" \
      "# Do i3-dotfiles/install.sh tạo: lệnh nạp cài đặt NVIDIA luôn lỗi trên Plasma Wayland. Xoá file để bật lại." \
      "Hidden=true" > "$CONF/autostart/nvidia-settings-autostart.desktop"
  fi
fi

# ── 6. Node.js bằng nvm ───────────────────────────────────────
# nvm chỉ chạy trong bash: bash nạp nó qua ~/.bashrc; fish dùng ~/.nvm/current và hàm nvm
# có sẵn trong config.fish; Neovim tự thêm ~/.nvm/current/bin vào PATH.
if [ "$W_NODE" = 1 ]; then
  say "Node.js LTS bằng nvm $NVM_VERSION"
  if [ -s "$HOME/.nvm/nvm.sh" ]; then
    info "đã có nvm ở ~/.nvm"
  else
    run git clone --quiet --depth 1 --branch "$NVM_VERSION" https://github.com/nvm-sh/nvm.git "$HOME/.nvm"
  fi
  run env NVM_DIR="$HOME/.nvm" NVM_SYMLINK_CURRENT=true bash -c \
    '. "$NVM_DIR/nvm.sh" && nvm install --lts --no-progress && nvm alias default "lts/*"'
  block='# >>> i3-dotfiles nvm >>>
export NVM_DIR="$HOME/.nvm"
export NVM_SYMLINK_CURRENT=true
[ -s "$NVM_DIR/nvm.sh" ] && . "$NVM_DIR/nvm.sh"
[ -s "$NVM_DIR/bash_completion" ] && . "$NVM_DIR/bash_completion"
# <<< i3-dotfiles nvm <<<'
  info "~/.bashrc: nạp nvm cho bash"
  if [ "$DRY" = 0 ]; then
    touch "$HOME/.bashrc"
    sed -i '/^# >>> i3-dotfiles nvm >>>/,/^# <<< i3-dotfiles nvm <<</d' "$HOME/.bashrc"
    if [ -n "$(tail -c 1 "$HOME/.bashrc")" ]; then echo >> "$HOME/.bashrc"; fi
    printf '%s\n' "$block" >> "$HOME/.bashrc"
  fi
fi

# ── 7. Neovim: cài sẵn plugin (đúng phiên bản trong lazy-lock.json), language server, bộ tô màu ──
# Cấu hình cần Neovim 0.11+; Ubuntu 24.04 (0.9) và Debian 13 (0.10) có bản cũ hơn: cài bản chính thức
# vào ~/.local (không cần sudo, đứng trước bản của apt trong PATH)
NVIM_BIN=""
if [ "$W_NVIM" = 1 ] && [ "$NOSUDO" = 0 ]; then
  NVIM_BIN=$(command -v nvim || true)
  nv=""
  [ -n "$NVIM_BIN" ] && nv=$(NVIM_LOG_FILE=/dev/null "$NVIM_BIN" --version 2>/dev/null | awk 'NR == 1 {sub(/^v/, "", $2); print $2}' || true)
  if [ -z "$nv" ] || ! ver_ge "$nv" 0.11; then
    case "$(uname -m)" in x86_64) arch=x86_64 ;; aarch64) arch=arm64 ;; *) arch="" ;; esac
    if [ -z "$arch" ]; then
      warn "Neovim ${nv:-chưa có} cũ hơn 0.11 và không có bản chính thức cho $(uname -m): bỏ qua cài sẵn plugin"
      NVIM_BIN=""
    else
      say "Neovim ${nv:-chưa có} cũ hơn 0.11: cài bản chính thức $NVIM_RELEASE vào ~/.local"
      url="https://github.com/neovim/neovim/releases/download/$NVIM_RELEASE/nvim-linux-$arch.tar.gz"
      run mkdir -p "$HOME/.local/opt" "$HOME/.local/bin"
      run rm -rf "${HOME:?}/.local/opt/nvim-linux-$arch"
      if [ "$DRY" = 1 ]; then info "\$ curl -fsSL $url | tar -xz -C ~/.local/opt"
      else curl -fsSL "$url" | tar -xz -C "$HOME/.local/opt"; fi
      run ln -sfn "$HOME/.local/opt/nvim-linux-$arch/bin/nvim" "$HOME/.local/bin/nvim"
      NVIM_BIN="$HOME/.local/bin/nvim"
    fi
  fi
fi
if [ -n "$NVIM_BIN" ]; then
  say "Neovim: cài plugin, language server và bộ tô màu cú pháp (vài phút)"
  run "$NVIM_BIN" --headless "+Lazy! restore" +qa
  if [ -x "$HOME/.nvm/current/bin/npm" ] || has npm; then
    run "$NVIM_BIN" --headless -c "MasonToolsInstallSync" -c "qa"
  else
    warn "Chưa có Node.js: language server sẽ tự cài khi có Node và mở lại Neovim"
  fi
fi

# ── 8. Riêng laptop MSI có msi-ec: Power mode đổi luôn chế độ MSI ──
if [ "$W_MSILINK" = 1 ] && [ ! -d /sys/devices/platform/msi-ec ] && [ "$DRY" = 0 ]; then
  warn "Chưa có msi-ec (/sys/devices/platform/msi-ec): bỏ qua gắn Power mode với chế độ MSI"
fi
if [ "$W_MSILINK" = 1 ] && { [ -d /sys/devices/platform/msi-ec ] || [ "$DRY" = 1 ]; }; then
  say "Gắn Power mode với chế độ MSI"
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

# ── 9. Shell mặc định ─────────────────────────────────────────
if [ "$W_FISH" = 1 ]; then
  say "Shell mặc định: fish"
  if has fish || [ "$DRY" = 1 ]; then
    run sudo chsh -s "$(command -v fish || echo /usr/bin/fish)" "$USER"
  else
    warn "chưa cài được fish: giữ shell hiện tại"
  fi
fi

# Ghi mã sha256 các file vừa cài: lần chạy sau chỉ sao lưu file bạn sửa sau thời điểm này
if [ "$DRY" = 0 ]; then
  mkdir -p "$(dirname "$MANIFEST")"
  managed_files | while IFS= read -r p; do sha256sum "$p"; done > "$MANIFEST"
fi

# ── Xong ──────────────────────────────────────────────────────
say "Xong"
[ -f "$CONF/i3/images/wallpaper.png" ] || info "Hình nền: đặt ảnh của bạn tại ~/.config/i3/images/wallpaper.png (chưa có thì nền màu tối)."
[ "$RELOGIN" = 1 ] && info "Bạn vừa được thêm vào nhóm video/i2c (chỉnh độ sáng): cần đăng xuất rồi đăng nhập lại."
[ "$REBOOT" = 1 ] && info "Driver NVIDIA vừa được cài: khởi động lại máy."
[ "$W_NODE" = 1 ] && info "Node.js: mở terminal mới rồi gõ 'node -v' (đổi bản: nvm install 22, nvm use 22)."
[ "$W_NVIM" = 1 ] && info "Neovim: gõ 'nvim', bấm Space rồi đợi để xem phím tắt (README: mục Neovim)."
[ "$PLASMA_IM" = 1 ] && info "Plasma Wayland: đăng nhập lại Plasma và thoát hẳn rồi mở lại trình duyệt/ứng dụng để gõ tiếng Việt."
info "Đăng xuất, ở màn hình đăng nhập chọn phiên \"i3\"."
info "Trong i3: Win+F1 xem mọi phím tắt, Win+Shift+E để đăng xuất / tắt máy."
[ "$DRY" = 1 ] && info "(đây là chạy thử, chưa thay đổi gì)"
[ -n "$LOG" ] && info "Log lần cài này: $LOG"
exit 0
