# Niri dotfiles

Bộ cấu hình Wayland cho **Kubuntu 26.04 LTS Minimal** và **Linux Mint 27 Cinnamon**. Niri sắp xếp cửa sổ theo cột trên một dải cuộn ngang. Bộ này dùng Waybar, Rofi, Mako, Kitty, Fcitx5 Unikey, swaylock và swayidle.

## Cài trên máy mới

Máy cần kết nối mạng. Mở terminal bằng tài khoản thường có quyền sudo. Nếu đã có Git, tải bộ cấu hình và cài Niri bằng các lệnh sau.

```bash
git clone https://github.com/congtoan27/niri-dotfiles.git
cd niri-dotfiles
./install.sh --niri-only
```

Nếu chưa có Git, [tải bản ZIP từ GitHub](https://github.com/congtoan27/niri-dotfiles/archive/refs/heads/main.zip), giải nén, mở terminal trong thư mục `niri-dotfiles-main` và chạy `bash install.sh --niri-only`.

Đăng xuất và chọn **Niri** ở màn hình đăng nhập. **Win+Enter** mở Kitty, **Win+D** tìm ứng dụng, **Win+Tab** mở tổng quan và **Win+Shift+E** mở menu nguồn. Chọn lại Plasma hoặc Cinnamon khi cần. Nếu màn hình đăng nhập chưa liệt kê Niri, khởi động lại rồi kiểm tra mục [Xử lý sự cố](#xử-lý-sự-cố).

| Lệnh | Tác dụng |
|---|---|
| `./install.sh --niri-only --dry-run` | Xem trước, không ghi file hay cài gói |
| `./install.sh --niri-only` | Cài Niri và tiện ích, giữ Snap, shell đăng nhập và driver hiện tại |
| `./install.sh` | Cài thêm công cụ lập trình, hỏi về các lựa chọn như Node, Neovim, ứng dụng và driver |
| `./install.sh --no-sudo --niri-only` | Chỉ chép cấu hình và font cá nhân, dùng khi đã có đủ gói |
| `./install.sh -y` | Đồng ý mọi tùy chọn áp dụng được, gồm gỡ Snap và ứng dụng Snap trên Ubuntu, đổi shell và cài driver |

### Nguồn gói

Script ưu tiên gói APT hiện có. Khi thiếu Niri hoặc xwayland-satellite trên nền Ubuntu 26.04, script thêm [PPA Dux Labs](https://launchpad.net/~duxlabs/+archive/ubuntu/dux-repo) với suite `resolute` cho cả Kubuntu và Mint 27. APT kiểm tra chữ ký bằng khóa riêng và chỉ ưu tiên hai gói đó từ PPA. Ba file nằm trong `/etc/apt/{keyrings,preferences.d,sources.list.d}/`, cùng tiền tố `niri-dotfiles-duxlabs`. Khóa công khai có dấu vân tay `6354D7C7146C2DD8F98892895ABFA2A5F21E824E`.

Nếu thiếu gói bắt buộc hoặc cấu hình không qua `niri validate`, quá trình cài gói dừng trước khi chép cấu hình. [Niri tự chạy xwayland-satellite](https://niri-wm.github.io/niri/Xwayland.html) cho ứng dụng X11. Không cần cài phiên i3 hoặc Picom. Portal GNOME phục vụ chia sẻ màn hình, GTK phục vụ hộp thoại chọn file. [Hướng dẫn portal của Niri](https://niri-wm.github.io/niri/Important-Software.html).

### Chuyển từ bộ i3 cũ

Nếu đã tải kho cũ bằng Git, mở terminal trong thư mục của kho và cập nhật địa chỉ `origin`. Bạn có thể giữ nguyên tên thư mục trên máy.

```bash
git remote set-url origin https://github.com/congtoan27/niri-dotfiles.git
git pull --ff-only origin main
```

Script không gỡ gói hay xóa thư mục i3 trên máy. Nếu có `~/.config/i3/images/wallpaper.png`, script chép ảnh sang `~/.config/niri/images/` khi chưa có ảnh riêng. Cấu hình bộ gõ hiện có được giữ lại. Kitty, Fish, Rofi và Gammastep dùng file cấu hình chung, nên thay đổi cũng có thể thấy ở phiên khác. Chế độ đầy đủ còn hỗ trợ Fcitx5 trong Plasma Wayland.

Có thể chạy lại cùng lệnh để cập nhật. Cấu hình cũ hoặc đã chỉnh được sao lưu trong `~/.config-backup-niri-<ngày-giờ>/`. Nhật ký và danh sách mã SHA-256 nằm trong `~/.local/state/niri-dotfiles/`. Để khôi phục, chép các file cần thiết từ bản sao lưu về đúng vị trí. File `.bashrc` thuộc thư mục nhà, còn các thư mục như `niri`, `kitty` hoặc `waybar` thuộc `~/.config/`.

### Khởi động Waybar và Mako

Trong Niri, `~/.config/niri/scripts/session.sh` mở Waybar và Mako rồi dừng chúng khi thoát phiên. Để systemd không mở thêm bản thứ hai hoặc chạy chúng khi đăng nhập Plasma hay Cinnamon, trình cài tạo hai liên kết đến `/dev/null` tại `~/.config/systemd/user/waybar.service` và `~/.config/systemd/user/mako.service`. Thay đổi chỉ áp dụng cho tài khoản cài đặt. Các tệp dịch vụ cá nhân có trước được chuyển vào thư mục sao lưu.

Đăng xuất rồi đăng nhập lại để áp dụng nếu hai chương trình đã chạy trước khi cài. Khi ngừng dùng bộ cấu hình này, chạy `systemctl --user unmask waybar.service mako.service` để bỏ chặn. Nếu có tệp dịch vụ riêng, khôi phục chúng từ bản sao lưu rồi chạy `systemctl --user daemon-reload`.

## Phím tắt

| Phím | Thao tác |
|---|---|
| Win+F1 | Xem các phím tắt chính |
| Win+Enter / Win+D / Win+E / Win+I | Terminal / mở ứng dụng / quản lý file / cài đặt |
| Win+Tab hoặc Win+O / Alt+Tab | Tổng quan / cửa sổ vừa dùng |
| Win+Q hoặc Alt+F4 | Đóng cửa sổ |
| Win+H/L hoặc ←/→ | Chọn cột bên trái hoặc phải |
| Win+J/K hoặc ↓/↑ | Chọn cửa sổ dưới hoặc trên trong cột |
| Thêm Shift vào phím di chuyển | Di chuyển cột hoặc cửa sổ |
| Win+[ / Win+] | Gộp vào cột bên cạnh hoặc tách cửa sổ ra |
| Win+R / Win+C / Win+W | Đổi độ rộng cột / căn giữa / chế độ tab |
| Win+F / Win+Shift+F | Toàn màn hình / mở rộng cột |
| Win+Shift+Space / Win+Space | Bật cửa sổ nổi / chuyển giữa cửa sổ nổi và cột |
| Win+1…9 / Win+Shift+1…9 | Chọn workspace 一…九 / gửi cửa sổ tới đó |
| Win+Ctrl+←/→ / thêm Shift | Đổi màn hình / chuyển cửa sổ sang màn hình khác |
| Win+P | Menu màn hình, độ phân giải và tần số quét |
| Win+N / Win+Ctrl+B | Mạng / Bluetooth |
| Win+Ctrl+↑/↓ / Win+Alt+↑/↓ | Độ sáng / âm lượng |
| Win+Shift+N | Bật/tắt ánh sáng ban đêm |
| Print hoặc Win+Shift+S / Shift+Print / Alt+Print | Chụp vùng / màn hình / cửa sổ |
| Ctrl+Space | Đổi VI/EN với Unikey |
| Win+Escape / Win+Shift+E / Win+Shift+Escape | Khóa / menu nguồn / thoát Niri có xác nhận |
| Win+Shift+C / Win+Shift+R | Nạp lại Niri / Waybar |

Sửa `~/.config/niri/config.kdl` để thay phím tắt, viền 2 px, góc bo 10 px hoặc khoảng cách giữa các cửa sổ. Niri tự nạp lại khi lưu. Cấu hình thanh trên ở `~/.config/waybar/config.jsonc` và `style.css`. Ảnh chụp nằm trong `~/Pictures/Screenshots/`.

### Giao diện Kitty và workspace

Kitty dùng IBM Plex Mono 12 pt, nền than và con trỏ mảnh. Thanh tab nằm dưới và chỉ hiện từ hai tab. Tệp `~/.config/kitty/desktop-niri.conf` ẩn thanh tiêu đề riêng trong Niri. Khi dùng Fish trong Kitty, màu gợi ý lệnh và chú thích sáng hơn. Mở cửa sổ mới để áp dụng đầy đủ các thay đổi.

Có 9 workspace cố định từ 一 đến 九. Waybar ẩn ô trống Niri tự tạo cuối mỗi màn hình cho đến khi bạn chuyển tới đó hoặc mở cửa sổ trên đó.

### Laptop và màn hình rời

- Khi có đúng một màn rời và một màn laptop, script ưu tiên màn rời, bật lại màn laptop khi rút cáp. Win+P có chế độ chỉ laptop, chỉ màn rời, mở rộng và chọn độ phân giải. Niri tự xử lý gập và mở nắp. Chưa có chế độ nhân bản như bộ X11 cũ.
- Độ sáng laptop dùng brightnessctl, màn ngoài cần hỗ trợ DDC/CI. Nếu được thêm vào nhóm video hoặc i2c, hãy đăng xuất rồi đăng nhập lại.
- Màn hình tự khóa sau 10 phút không thao tác và trước khi ngủ. Có cảnh báo pin ở 15% và 7%. Gammastep chuyển dần sang tông ấm từ 18 giờ và về bình thường từ 6 giờ.
- Giữ nguyên lựa chọn GPU tự động của hệ thống. Trên máy có hai GPU, thử đăng nhập, cắm/rút màn ngoài, gập máy và đánh thức trước khi dùng hằng ngày.

## Xử lý sự cố

Chạy các lệnh sau để kiểm tra gói, file phiên và cấu hình.

```bash
apt-cache policy niri xwayland-satellite
ls /usr/share/wayland-sessions/niri.desktop
niri validate
journalctl --user -b -u niri.service
```

Nếu không có phiên Niri trong danh sách, đăng xuất, chuyển sang TTY bằng Ctrl+Alt+F3, đăng nhập bằng tài khoản thường và chạy `niri-session`. Khi đã vào Niri, dùng `niri msg outputs` để kiểm tra màn hình và `fcitx5-configtool` để thêm Unikey nếu bạn đang dùng profile cũ.

## Kiểm thử

`tests/installer.sh` dùng HOME tạm và lệnh APT giả lập. `tests/fresh-install-check.sh --niri-only` dành cho máy thử mới cài. `tests/niri-session.sh` chạy compositor trên Xvfb với D-Bus riêng, không chạy các dịch vụ nền của laptop. Kiểm thử này không thay thế việc đăng nhập thật trên từng bản phân phối.

## Neovim

Cấu hình trong `config/nvim` (chép vào `~/.config/nvim`), dùng cho React/TypeScript và Playwright:
lazy.nvim quản lý plugin (phiên bản ghim trong `lazy-lock.json`), Mason tự cài language server
(vtsls, ESLint, Tailwind, CSS/HTML/JSON, Emmet) và Prettier, Tree-sitter tô màu cú pháp,
neotest + neotest-playwright chạy test. Cần Node.js (script cài bằng nvm).

Để cài phần này, chạy `./install.sh` rồi chọn cấu hình Neovim và Node.js nếu máy chưa có. Chế độ `--niri-only` bỏ qua Neovim. Trình cài chép cấu hình và các mẫu code TypeScript. Mỗi dự án quản lý riêng phiên bản Playwright và trình duyệt cần dùng.

Ví dụ với dự án npm đã có `package-lock.json`, `@playwright/test` và `playwright.config.ts`, mở terminal tại thư mục gốc của dự án và chạy

```bash
npm ci
npx playwright install chromium
nvim .
```

Phím leader là **Space**. Bấm Space rồi đợi để xem gợi ý.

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
| Space pt | Chạy toàn bộ test bằng Playwright CLI với reporter của dự án |
| Space pu / pr / pc / pa | Playwright UI / báo cáo HTML / codegen / mở trace của test |
| Ctrl+\ | Terminal nổi (chạy `npm run dev`…) |
| ]h [h, Space gp / gb | Đoạn thay đổi git, xem đoạn thay đổi / ai sửa dòng này |

Trong dự án TypeScript có `playwright.config.ts`, dùng Playwright được cài trong dự án. Lưu file trước khi chạy. Lần đầu mở nhóm phím test, Neovim chuyển thư mục làm việc của cửa sổ hiện tại đến thư mục chứa cấu hình Playwright. Để xem báo cáo bằng **Space pr**, hãy bật reporter HTML và chạy **Space pt** trước. Trong terminal, dùng Ctrl+C để dừng tiến trình rồi Esc hai lần và `:q` để đóng.

Trong file TypeScript, gõ `pwfile`, `pwtest`, `pwbefore`, `pwclick`, `pwfill` hoặc `pwexpect` ở chế độ Insert. Dùng Ctrl+Space để gọi gợi ý, Enter để chọn, Tab để chuyển vị trí nhập tiếp theo.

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

## Font

Material Design Icons 1.6.50 có trong `fonts/`. Xem [giấy phép](fonts/LICENSE-materialdesignicons.txt).
