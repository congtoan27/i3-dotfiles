# i3-dotfiles

Cấu hình i3 đơn giản nhưng đủ chức năng cho laptop, cài bằng một lệnh trên **Debian 12+, Ubuntu 24.04+, Linux Mint 22+**.

- Giao diện tối, gọn: thanh trên polybar, menu rofi, thông báo dunst, terminal kitty, shell fish.
- Chữ Nhật chỉ ở vài chỗ dễ thấy: tên workspace 一 二 三 … trên thanh trên và màn hình khóa「ロック中」. Mọi chữ dùng để thao tác đều là tiếng Anh.
- Cửa sổ tự xếp xoắn ốc kiểu Hyprland, hiệu ứng mở/đóng/trượt mượt (picom 12).
- Neovim sẵn sàng code React/TypeScript và chạy test Playwright; Node.js cài bằng nvm.
- Trên máy mới, một lệnh cài luôn (hỏi trước từng món): Brave Origin, Claude Desktop, Timeshift, chặn snap, driver NVIDIA, msi-ec và MControlCenter cho laptop MSI.

## Cài đặt

### Kubuntu Minimal và Linux Mint Cinnamon mới cài

Với Kubuntu 26.04 LTS Minimal hoặc Linux Mint 27 Cinnamon, hãy kết nối mạng và mở terminal bằng tài khoản thường có quyền `sudo`. Nếu đã tải cả thư mục này về máy, mở terminal trong thư mục đó và chạy `bash install.sh --i3-only`. Nếu lấy từ GitHub, cài Git trước khi tải mã nguồn.

```bash
sudo apt-get update
sudo apt-get install -y git ca-certificates
git clone https://github.com/congtoan27/i3-dotfiles.git
cd i3-dotfiles
./install.sh --i3-only
```

Chế độ này cài Xorg, i3, thanh Polybar, bộ gõ tiếng Việt và tiện ích từ APT. Script vẫn cài Fish và chép cấu hình, giữ nguyên shell đăng nhập, Snap và driver, bỏ qua phần lập trình và kho ứng dụng bên ngoài. Trên Kubuntu, script vẫn cài phần hỗ trợ thông báo và chuyển phiên Plasma. Để chọn thêm ứng dụng, bộ lập trình hoặc cấu hình bộ gõ trong Plasma Wayland, chạy `./install.sh` thay cho `./install.sh --i3-only` hoặc chạy sau.

Sau khi cài, **đăng xuất**. Ở màn hình đăng nhập, chọn **i3** trong danh sách phiên của SDDM (Kubuntu) hoặc menu phiên cạnh tên người dùng của LightDM (Mint). Có thể chọn lại Plasma hoặc Cinnamon ở lần đăng nhập sau. Trong i3, bấm **Win+Enter** mở terminal, **Win+D** mở ứng dụng, **Ctrl+Space** đổi VI/EN và **Win+F1** xem phím tắt.

Linux Mint 27 đang ở giai đoạn [beta](https://blog.linuxmint.com/?p=5120). Kiểm tra phụ thuộc với Cinnamon trên kho Ubuntu 26.04 chưa bao gồm các gói riêng của Mint hay bước đăng nhập trên ISO Mint.

Tuỳ chọn:

| Lệnh | Làm gì |
|---|---|
| `./install.sh --i3-only` | Cài i3 và tiện ích, bỏ qua các lựa chọn bổ sung |
| `./install.sh` | Hỏi hết các lựa chọn ở đầu, rồi cài một mạch |
| `./install.sh -y` | Đồng ý mọi lựa chọn áp dụng được, kể cả gỡ Snap và ứng dụng Snap trên Ubuntu, đổi shell, cài driver và phần mềm bên ngoài |
| `./install.sh --dry-run` | Chỉ in ra những việc sẽ làm, không thay đổi gì (`-y --dry-run`: xem cả các món tuỳ chọn) |
| `./install.sh --no-sudo` | Không cài gói, chỉ chép cấu hình (máy đã có sẵn các gói) |

Script hỏi trước, sau đó tự làm:

1. Cài các gói bằng APT. Thiếu gói bắt buộc như Xorg, i3, i3lock hay Fcitx5 + Unikey thì dừng trước khi chép cấu hình. Thiếu gói phụ thì báo và bỏ qua. Script kiểm tra file phiên i3, các lệnh chính và cú pháp cấu hình sau khi cài gói.
2. Các món tuỳ chọn, chỉ hỏi những món máy chưa có (xem [Ứng dụng và phần cứng](#ứng-dụng-và-phần-cứng)).
3. **Sao lưu** cấu hình cũ vào `~/.config-backup-i3-<ngày-giờ>/` rồi chép cấu hình vào `~/.config/`, cài font icon.
4. Tự chỉnh theo máy: tên pin, picom/polybar bản cũ, ví mật khẩu (KWallet hoặc GNOME Keyring) để trình duyệt và ứng dụng không bắt đăng nhập lại trong i3.
5. Máy có cả KDE Plasma (Wayland): chỉnh để gõ tiếng Việt bằng Fcitx5 trong Plasma luôn (xem [Dùng chung với KDE Plasma](#dùng-chung-với-kde-plasma-wayland)).
6. Node.js LTS bằng nvm; Neovim: cài sẵn plugin, language server, bộ tô màu cú pháp (xem [Neovim](#neovim)).
7. Đổi shell mặc định sang fish.

Có thể chạy lại cùng lệnh để cập nhật. Xem các bước kiểm tra trong `.github/workflows/check.yml`.

## Cập nhật

```bash
cd i3-dotfiles
git pull
./install.sh
```

Chỉ những file bạn đã tự sửa kể từ lần cài trước mới được sao lưu (script nhớ mã sha256 của mọi file nó cài trong `~/.local/state/i3-dotfiles/files.sha256`); không có gì thay đổi thì không tạo thư mục sao lưu. Log mỗi lần cài nằm ở `~/.local/state/i3-dotfiles/`. Đang ở trong i3 thì bấm Win+Shift+R để nạp lại, hoặc đăng xuất rồi đăng nhập lại.

## Phím tắt chính

Win = phím Windows. Danh sách đầy đủ: **Win+F1** (gõ để tìm, Enter để chạy).

| Phím | Việc |
|---|---|
| Win+Enter | Terminal |
| Win+D | Mở ứng dụng |
| Win+Tab / Alt+Tab | Chuyển cửa sổ |
| Win+Q / Alt+F4 | Đóng cửa sổ |
| Win+E | Trình quản lý file |
| Win+1 … 0 | Chuyển workspace |
| Win+F | Toàn màn hình |
| Win+Ctrl+↑ / ↓ | Độ sáng (laptop, hoặc màn rời qua DDC/CI) |
| Win+Alt+↑ / ↓ | Âm lượng |
| Win+P | Màn hình: laptop / nhân bản / mở rộng / màn ngoài / độ phân giải |
| Win+N | Wi-Fi |
| Win+Ctrl+B | Bluetooth |
| Win+Shift+S / Print | Chụp màn hình |
| Win+Shift+N | Bật/tắt ánh sáng ban đêm |
| Win+Esc | Khóa màn hình |
| Win+Shift+E / nút nguồn | Menu nguồn: khóa, ngủ, đăng xuất, khởi động lại, tắt máy, chế độ nguồn |

## Có gì

- **Thanh trên**: workspace, khay hệ thống, bộ gõ VI/EN, Bluetooth, âm lượng, độ sáng, mạng, pin, ngày giờ, nút nguồn. Lăn chuột trên icon âm lượng/độ sáng để chỉnh, bấm icon để mở menu tương ứng.
- **Độ sáng, âm lượng** có thông báo kèm thanh mức. Âm lượng tối đa 100%.
- **Màn hình**: tự chuyển khi cắm/rút HDMI; gập máy khi đang cắm màn rời thì tắt màn laptop; độ phân giải chọn trong Win+P và được nhớ; nhân bản (Duplicate) dùng độ phân giải lớn nhất mà cả hai màn đều có.
- **Nguồn**: nút nguồn mở menu thay vì tắt máy ngay; báo pin yếu (15% và 7%); chế độ nguồn Performance / Balanced / Power saver.
- **Thông báo nền**: sắp đầy ổ đĩa, có bản cập nhật phần mềm.
- **Ánh sáng ban đêm**: ấm dần từ 18:00, bình thường lại từ 06:00 (`~/.config/gammastep/config.ini`).
- **Bộ gõ tiếng Việt** Fcitx5 + Unikey (Ctrl+Space đổi VI/EN).
- Cửa sổ Picture-in-Picture của trình duyệt nổi ở góc màn hình.

## Tuỳ chỉnh

- **Hình nền**: đặt ảnh tại `~/.config/i3/images/wallpaper.png` (chưa có thì nền màu tối).
- **Màu**: biến `$accent`, `$bg`… trong `~/.config/i3/config`, mục `[colors]` trong `~/.config/polybar/config.ini`.
- **Ứng dụng mặc định** (file, cài đặt, máy tính…): `~/.config/i3/scripts/apps.sh` tự chọn cái đã cài (Dolphin, Nautilus, Nemo, Thunar…).
- **Hiệu ứng**: các số `duration` trong `~/.config/picom/picom.conf`; Win+Shift+P tắt/bật picom.

## Neovim

Cấu hình trong `config/nvim` (chép vào `~/.config/nvim`), dùng cho React/TypeScript và Playwright:
lazy.nvim quản lý plugin (phiên bản ghim trong `lazy-lock.json`), Mason tự cài language server
(vtsls, ESLint, Tailwind, CSS/HTML/JSON, Emmet) và Prettier, Tree-sitter tô màu cú pháp,
neotest + neotest-playwright chạy test. Cần Node.js (script cài bằng nvm).

Phím leader là **Space**; bấm Space rồi đợi để xem gợi ý.

| Phím | Việc |
|---|---|
| Space Space, Space ff / fg / fr | Tìm file / tìm chữ trong dự án / file mở gần đây |
| Space e | Cây thư mục |
| gd, grr, K | Tới định nghĩa, chỗ dùng, tài liệu |
| grn, Space ca | Đổi tên, sửa nhanh (code action) |
| Space co, Space cx | Sắp xếp import, ESLint sửa hết lỗi tự sửa được |
| Space cf | Format (tự format bằng Prettier khi lưu; `:FormatToggle` tắt/bật) |
| gcc, gc | Comment (trong JSX tự dùng `{/* */}`) |
| Space tt / tf / tl | Chạy test dưới con trỏ / cả file / lần trước |
| Space ts / to, ]t [t | Danh sách test / kết quả, test lỗi kế tiếp |
| Space pp / pP | Chọn project Playwright (chromium, firefox…) / chế độ chạy (headed, debug) |
| Space pu / pr / pc / pa | Playwright UI / báo cáo HTML / codegen / mở trace của test |
| Ctrl+\ | Terminal nổi (chạy `npm run dev`…) |
| ]h [h, Space gp / gb | Đoạn thay đổi git, xem đoạn thay đổi / ai sửa dòng này |

Thêm hoặc bỏ language server: sửa danh sách trong `lua/plugins/lsp.lua`, xem cài đặt bằng `:Mason`.
Cấu hình cần Neovim 0.11: Ubuntu 26.04 có sẵn; Ubuntu 24.04 (0.9) và Debian 13 (0.10) thì script cài bản chính thức v0.11.6 vào `~/.local` (đứng trước bản của apt trong PATH). Tree-sitter dùng nhánh `master` (nhánh `main` mới cần Neovim 0.12).

**Node.js qua nvm trong fish**: nvm chỉ chạy trong bash; `config.fish` đưa `~/.nvm/current/bin` vào
PATH và có hàm `nvm` gọi qua bash, nên `nvm install 22`, `nvm use 22`, `nvm alias default 22` dùng
được trong fish (đổi bản Node cho mọi cửa sổ cùng lúc).

## Ứng dụng và phần cứng

Mỗi món script hỏi riêng, chỉ hỏi khi máy chưa có:

- **Chặn snap** (Ubuntu): gỡ `snapd` cùng ứng dụng snap (Firefox, Thunderbird bản snap), ghim `snapd` trong `/etc/apt/preferences.d/nosnap.pref` để apt không cài lại.
- **Brave Origin**: kho apt chính thức của Brave (`brave-browser-release.sources`).
- **Claude Desktop**: kho apt chính thức của Anthropic; khóa ký được so với dấu vân tay Anthropic công bố trước khi dùng.
- **Timeshift**: chụp lại hệ thống để quay về khi cập nhật hỏng.
- **Driver NVIDIA**: máy có card NVIDIA mà chưa có driver thì chạy `ubuntu-drivers install` (bản Ubuntu đề xuất); cài xong khởi động lại máy.
- **Laptop MSI**:
  - [msi-ec](https://github.com/BeardOverflow/msi-ec) bản GitHub, cài bằng DKMS (tự biên dịch lại khi cập nhật kernel). Bản trong kernel thường chưa biết firmware các máy MSI mới.
  - [MControlCenter](https://github.com/MControlSuite/MControlCenter): bản `.deb` mới nhất trên GitHub.
  - Gắn **Power mode** với chế độ của MSI: Performance → turbo, Balanced → comfort, Power saver → eco (`extras/msi/`). Máy không có msi-ec (kể cả máy MSI mà msi-ec chưa hỗ trợ firmware) thì menu nguồn không hiện chữ "MSI".

## Dùng chung với KDE Plasma (Wayland)

Máy cài Kubuntu (hoặc có Plasma) vẫn dùng Plasma Wayland bình thường song song với i3:

- **Gõ tiếng Việt trong Plasma Wayland**: script cho KWin tự khởi động Fcitx5 (giống System Settings → Keyboard → Virtual Keyboard → Fcitx 5) và đặt `XMODIFIERS` cho ứng dụng chạy qua XWayland (`~/.config/plasma-workspace/env/fcitx5.sh`). Đừng tự chạy `fcitx5 -r` trong Plasma: bản đó không nhận được bộ gõ Wayland của KWin.
- **Trình duyệt, ứng dụng Chromium/Electron** (Brave, Chrome, Chromium, Edge, Vivaldi, VS Code, Claude, Discord, Slack, Obsidian): chạy Wayland gốc nên cần cờ `--enable-wayland-ime --wayland-text-input-version=3`. Script hỏi trước, rồi thêm cờ vào bản riêng của desktop file trong `~/.local/share/applications/` (file hệ thống giữ nguyên). Khi ứng dụng cập nhật desktop file của nó, chạy lại `./install.sh` hoặc xoá bản riêng. Thoát hẳn rồi mở lại ứng dụng từ menu để có tác dụng.
- **Thông báo**: gói dunst và Plasma cùng khai báo dịch vụ thông báo qua D-Bus; tuỳ máy, D-Bus có thể bật dunst trong Plasma làm Plasma mất thông báo. Script tạo `~/.local/share/dbus-1/services/org.knopwob.dunst.service` để chọn theo phiên: i3 dùng dunst, Plasma dùng Plasma.
- **Đăng xuất i3 bằng menu nguồn** (Win+Shift+E → Log out) hoặc Win+Shift+Esc. Hai cách này chạy `~/.config/i3/scripts/logout.sh`: xoá biến môi trường X11 của i3 khỏi systemd (nhất là `QT_QPA_PLATFORM=xcb` do SDDM đặt cho phiên X11), dừng các tiến trình nền còn sót trong phiên (trừ i3, Xorg và tiến trình của SDDM) và fcitx5, rồi thoát i3 bình thường để SDDM hiện lại màn hình đăng nhập. Nếu không, Plasma Wayland vào ngay sau đó chạy bằng X11 (mất taskbar) và fcitx5 cũ chiếm chỗ bộ gõ của KWin (không gõ được tiếng Việt).
- **Phòng khi i3 thoát kiểu khác** (bị lỗi, thoát bằng lệnh): `~/.config/plasma-workspace/env/i3-dotfiles.sh` chạy lúc đăng nhập Plasma Wayland, đặt lại `QT_QPA_PLATFORM=wayland;xcb` nếu còn `xcb` và dừng fcitx5 còn sót từ phiên X11.

## Khắc phục sự cố

**Đăng xuất i3 xong màn hình đen, không hiện màn hình đăng nhập.** Lỗi của `logout.sh` cũ (đã sửa, hãy [cập nhật](#cập-nhật)). Để thoát: Ctrl+Alt+F3, đăng nhập rồi chạy `sudo systemctl restart sddm`.

**Vào Plasma Wayland sau i3 thì mất thanh taskbar hoặc không gõ được tiếng Việt.** Đăng xuất i3 bằng menu nguồn (Win+Shift+E → Log out). Nếu vẫn bị, đăng xuất Plasma rồi đăng nhập lại: `~/.config/plasma-workspace/env/i3-dotfiles.sh` sẽ dọn những gì phiên i3 để lại. Kiểm tra:

```bash
systemctl --user show-environment | grep QT_QPA_PLATFORM
```

không được ra `QT_QPA_PLATFORM=xcb`.

**Không gõ được tiếng Việt trong Brave, Chrome, VS Code, Claude… trên Plasma Wayland.** Chạy lại `./install.sh`, đồng ý thêm cờ gõ tiếng Việt, rồi thoát hẳn ứng dụng và mở lại từ menu. Đừng tự chạy `fcitx5 -r` trong Plasma: bản đó không nhận được bộ gõ Wayland của KWin.

**Màn hình đăng nhập không có phiên i3.** Chạy `./install.sh --i3-only` để cài cả Xorg và i3. Nếu APT báo thiếu gói, kiểm tra kết nối mạng, nguồn phần mềm (cần thành phần `universe` của Ubuntu) và kết quả `sudo apt-get update`. Sau khi cài thành công, kiểm tra `ls /usr/share/xsessions/i3.desktop` và đăng xuất. Nếu màn hình đăng nhập vẫn dùng danh sách phiên cũ, khởi động lại máy.

**Độ sáng không đổi khi bấm phím.** Lần cài đầu script thêm bạn vào nhóm `video`; cần đăng xuất rồi đăng nhập lại.

**Lúc khởi động hiện vài dòng `ACPI BIOS Error` / `ACPI Error`.** Lỗi trong BIOS của máy, vô hại. Muốn ẩn thì thêm `loglevel=3` vào dòng `GRUB_CMDLINE_LINUX_DEFAULT` trong `/etc/default/grub`, chạy `sudo update-grub` rồi khởi động lại.

**Xem log.** Thanh trên: `$XDG_RUNTIME_DIR/polybar.log`. Phiên i3 (Xorg và lỗi của i3): `journalctl --user -b -t sddm-helper-start-x11user`; máy bị treo phải khởi động lại thì xem lần khởi động trước bằng `-b -1` thay cho `-b`.

## Gỡ / quay lại cấu hình cũ

1. Chép lại các file trong `~/.config-backup-i3-<ngày-giờ>/` về `~/.config/`.
2. Xoá đoạn giữa `# >>> i3-dotfiles >>>` và `# <<< i3-dotfiles <<<` trong `~/.xsessionrc`, và đoạn `# >>> i3-dotfiles nvm >>>` trong `~/.bashrc`.
3. Phần Plasma (nếu có): System Settings → Keyboard → Virtual Keyboard → None; xoá `~/.config/plasma-workspace/env/fcitx5.sh`, `~/.config/plasma-workspace/env/i3-dotfiles.sh`, `~/.local/share/dbus-1/services/org.knopwob.dunst.service` và các desktop file đã thêm cờ trong `~/.local/share/applications/` (bản cũ nếu có nằm ở `~/.config-backup-i3-<ngày-giờ>/local-applications/`).

## Cấu trúc

```
install.sh              script cài
config/                 chép vào ~/.config
  i3/                   cấu hình i3, scripts/, images/lock.png
  polybar/ picom/ rofi/ dunst/ kitty/ fish/ gammastep/ fcitx5/ autostart/
  nvim/                 Neovim cho React/TypeScript và Playwright (lazy-lock.json ghim phiên bản plugin)
fonts/                  Material Design Icons (font icon của thanh trên)
extras/msi/             liên kết Power mode ↔ chế độ MSI (chỉ cho máy có msi-ec)
extras/plasma/          dọn đồ phiên i3 để lại khi vào Plasma Wayland
tests/i3-commands.sh    chạy i3 thật trên X riêng, kiểm tra cú pháp mọi lệnh i3 (phím tắt, for_window, Win+F1)
tests/installer.sh      kiểm tra ngoại tuyến trong HOME tạm, dùng APT và sudo giả lập
```

## Ghi chú

- Mỗi lần push, CI cài thử `./install.sh -y` (hai lần) trên container sạch của Ubuntu 26.04, Ubuntu 24.04 và Debian 13 rồi kiểm tra kết quả; phần cần phần cứng thật (driver NVIDIA, msi-ec, MControlCenter) và phiên đồ hoạ không thử được ở đó.
- Ubuntu 24.04 / Mint 22 có picom 10 (cũ hơn 12) nên không có hiệu ứng phóng to/trượt (vẫn có mờ dần).
- Ubuntu / Kubuntu 26.04 chỉ cài sẵn phiên Wayland, không có Xorg; script cài thêm `xserver-xorg` để có phiên i3.
- Font `fonts/materialdesignicons-webfont.ttf`: Material Design Icons 1.6.50, giấy phép SIL Open Font License 1.1 (icon: CC-BY), xem `fonts/LICENSE-materialdesignicons.txt`.
