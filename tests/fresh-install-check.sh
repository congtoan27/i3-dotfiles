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
for c in niri niri-session swayidle swaylock swaybg xwayland-satellite Xwayland waybar rofi mako kitty fish fcitx5 fcitx5-remote jq nmtui; do
  check "có lệnh $c" command -v "$c"
done
check "phiên Wayland" test -s /usr/share/wayland-sessions/niri.desktop
check "dịch vụ Niri" test -s /usr/lib/systemd/user/niri.service
for unit in waybar mako; do
  check "chặn systemd chạy thêm $unit" test "$(readlink "$C/systemd/user/$unit.service")" = /dev/null
done
check "cấu hình Niri" niri validate -c "$C/niri/config.kdl"
check "font Kitty" test "$(fc-match -f '%{family}' 'IBM Plex Mono')" = "IBM Plex Mono"
check "cấu hình Fish" fish -n "$C/fish/config.fish"
for desktop in niri KDE X-Cinnamon; do
  check "thanh tiêu đề Kitty ($desktop)" env XDG_CURRENT_DESKTOP="$desktop" kitty +runpy '
import os
from kitty.cli import create_default_opts
opts = create_default_opts()
assert bool(opts.hide_window_decorations) == (os.environ["XDG_CURRENT_DESKTOP"] == "niri")
'
done
check "cấu hình Waybar" jq -e '.["modules-left"] | index("niri/workspaces")' "$C/waybar/config.jsonc"
check "portal" test -s "$C/xdg-desktop-portal/niri-portals.conf"
check "Unikey" grep -qx 'Name=unikey' "$C/fcitx5/profile"
check "khởi động tiện ích" test -x "$C/niri/scripts/session.sh"
if [ "${1:-}" = --niri-only ]; then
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
for f in niri/config.kdl niri/scripts/power.sh waybar/config.jsonc swaylock/config rofi/config.rasi mako/config \
         kitty/kitty.conf fish/config.fish fcitx5/profile nvim/init.lua nvim/lazy-lock.json; do
  check "~/.config/$f" test -s "$C/$f"
done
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
check "plugin neotest-playwright" test -d "$N/lazy/neotest-playwright/.git"
check "mẫu code Playwright cho TypeScript" jq -e '
  ["pwfile","pwtest","pwbefore","pwclick","pwfill","pwexpect"] - [.[].prefix] == []
' "$C/nvim/snippets/typescript.json"
check "phím tắt Playwright" nvim --headless -i NONE \
  "+lua for _, key in ipairs({'tt','tf','pt','pu','pr','pc','pa','pp','pP'}) do
    if vim.fn.maparg(' ' .. key, 'n', false, true).lhs == nil then vim.cmd('cq') end
  end" +qa
check "Neovim mở không lỗi" nvim --headless \
  "+lua if vim.v.errmsg ~= '' then io.stderr:write(vim.v.errmsg); vim.cmd('cq') end" +qa

exit $fail
