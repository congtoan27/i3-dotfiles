-- Phím tắt chung. Phím của từng plugin nằm trong file plugin tương ứng.
local map = vim.keymap.set

map("n", "<Esc>", "<cmd>nohlsearch<cr>", { desc = "Tắt tô sáng tìm kiếm" })
map({ "n", "i", "x" }, "<C-s>", "<cmd>write<cr><esc>", { desc = "Lưu file" })

-- Chuyển giữa các cửa sổ chia màn hình
map("n", "<C-h>", "<C-w>h", { desc = "Cửa sổ bên trái" })
map("n", "<C-j>", "<C-w>j", { desc = "Cửa sổ bên dưới" })
map("n", "<C-k>", "<C-w>k", { desc = "Cửa sổ bên trên" })
map("n", "<C-l>", "<C-w>l", { desc = "Cửa sổ bên phải" })

-- Buffer (file đang mở)
map("n", "<S-h>", "<cmd>bprevious<cr>", { desc = "Buffer trước" })
map("n", "<S-l>", "<cmd>bnext<cr>", { desc = "Buffer sau" })
map("n", "<leader>bd", "<cmd>bdelete<cr>", { desc = "Đóng buffer" })

-- Di chuyển dòng đang chọn lên/xuống
map("x", "J", ":move '>+1<cr>gv=gv", { desc = "Chuyển xuống", silent = true })
map("x", "K", ":move '<-2<cr>gv=gv", { desc = "Chuyển lên", silent = true })
-- Thụt lề nhiều lần không mất vùng chọn
map("x", "<", "<gv")
map("x", ">", ">gv")

-- Lỗi/cảnh báo ([d ]d để nhảy đã có sẵn trong Neovim 0.11)
map("n", "<leader>cd", vim.diagnostic.open_float, { desc = "Xem lỗi dưới con trỏ" })

-- Thoát chế độ terminal bằng Esc Esc
map("t", "<Esc><Esc>", "<C-\\><C-n>", { desc = "Thoát chế độ terminal" })
