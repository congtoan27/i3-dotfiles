#!/bin/bash
# Kiểm tra sau khi chạy "./install.sh -y" trên máy mới (CI chạy trong container Ubuntu 26.04 sạch).
# Không kiểm tra phần cần phần cứng thật: driver NVIDIA, msi-ec, MControlCenter, phiên đồ hoạ.
#   tests/fresh-install-check.sh
set -u
fail=0
check() {   # check "tên" lệnh…   (lệnh thành công là đạt)
  local name=$1; shift
  if "$@" >/dev/null 2>&1; then printf 'OK   %s\n' "$name"; else printf 'LỖI %s\n' "$name"; fail=1; fi
}
C="$HOME/.config"; N="$HOME/.local/share/nvim"

echo "== Gói"
for c in i3 i3lock xss-lock polybar picom rofi dunst kitty fish fcitx5 fcitx5-remote xrandr xrdb xauth gdbus nmtui; do
  check "có lệnh $c" command -v "$c"
done
check "có Xorg (phiên i3)" test -x /usr/lib/xorg/Xorg
check "có phiên i3 ở màn hình đăng nhập" test -f /usr/share/xsessions/i3.desktop
check "cấu hình i3 hợp lệ" i3 -C -c "$C/i3/config"
check "cấu hình Xsession hợp lệ" dash -n "$HOME/.xsessionrc"
check "Unikey" grep -qx 'Name=unikey' "$C/fcitx5/profile"
check "script khóa màn hình" test -x "$C/i3/scripts/lock.sh"
check "script chạy thanh trên" test -x "$C/polybar/launch.sh"
if [ "${1:-}" = --i3-only ]; then
  check "không cài nvm" test ! -e "$HOME/.nvm"
  check "không thêm cấu hình nvim" test ! -e "$C/nvim"
  exit "$fail"
fi
for c in nvim rg fdfind gh git brave-origin claude-desktop timeshift; do
  check "có lệnh $c" command -v "$c"
done

echo "== Snap, kho apt"
. /etc/os-release
if [ "${ID:-}" = ubuntu ]; then
  check "ghim chặn snapd" grep -qx 'Pin-Priority: -10' /etc/apt/preferences.d/nosnap.pref
  check "không cài snapd" bash -c '! dpkg-query -W -f="\${db:Status-Abbrev}" snapd 2>/dev/null | grep -q ^ii'
fi
check "kho Brave" test -s /etc/apt/sources.list.d/brave-browser-release.sources
check "kho Claude Desktop" test -s /etc/apt/sources.list.d/claude-desktop.list

echo "== Cấu hình"
for f in i3/config i3/scripts/logout.sh polybar/config.ini picom/picom.conf rofi/config.rasi dunst/dunstrc \
         kitty/kitty.conf fish/config.fish fcitx5/profile nvim/init.lua nvim/lazy-lock.json; do
  check "~/.config/$f" test -s "$C/$f"
done
check "script i3 chạy được" test -x "$C/i3/scripts/logout.sh"
check "~/.xsessionrc có khối i3-dotfiles" grep -q '>>> i3-dotfiles >>>' "$HOME/.xsessionrc"
check "shell mặc định là fish" bash -c 'getent passwd "$USER" | cut -d: -f7 | grep -q fish'
check "config.fish hợp lệ" fish -n "$C/fish/config.fish"

echo "== Node.js (nvm)"
check "có nvm" test -s "$HOME/.nvm/nvm.sh"
check "~/.nvm/current/bin/node chạy" "$HOME/.nvm/current/bin/node" -v
check "fish thấy node, npm" fish -c 'node -v; and npm -v'
check "fish có lệnh nvm" fish -c 'nvm current'
check "bash thấy node" bash -ic 'node -v'

echo "== Neovim"
check "Neovim 0.11 trở lên (fish)" fish -c 'nvim --version | head -1 | string match -qr "v0\.(1[1-9]|[2-9][0-9])\."'
check "plugin đã cài" test -d "$N/lazy/telescope.nvim/.git"
check "blink.cmp có lõi đã biên dịch" bash -c "ls $N/lazy/blink.cmp/target/release/*.so"
check "telescope-fzf-native đã build" bash -c "ls $N/lazy/telescope-fzf-native.nvim/build/*.so"
for p in vtsls eslint-lsp prettierd lua-language-server; do check "Mason: $p" test -d "$N/mason/packages/$p"; done
for p in tsx typescript javascript lua; do check "Tree-sitter: $p" test -s "$N/lazy/nvim-treesitter/parser/$p.so"; done
check "Neovim mở không lỗi" nvim --headless \
  "+lua if vim.v.errmsg ~= '' then io.stderr:write(vim.v.errmsg); vim.cmd('cq') end" +qa

exit $fail
