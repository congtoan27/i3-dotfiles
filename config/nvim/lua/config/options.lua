local o = vim.opt

o.number = true
o.relativenumber = true
o.mouse = "a"
o.cursorline = true
o.signcolumn = "yes"          -- cột dấu lỗi/git luôn hiện, chữ không bị xô
o.scrolloff = 8
o.wrap = false
o.laststatus = 3              -- một thanh trạng thái chung cho mọi cửa sổ
o.splitright = true
o.splitbelow = true
o.termguicolors = true
o.showmode = false            -- lualine đã hiện chế độ

-- Thụt lề 2 dấu cách (chuẩn của JS/TS); .editorconfig của dự án vẫn được ưu tiên
o.expandtab = true
o.shiftwidth = 2
o.tabstop = 2
o.smartindent = true

o.ignorecase = true
o.smartcase = true
o.undofile = true             -- nhớ lịch sử undo sau khi đóng file
o.updatetime = 250
o.timeoutlen = 400
o.confirm = true              -- hỏi lưu thay vì báo lỗi khi thoát file chưa lưu
o.list = true
o.listchars = { tab = "» ", trail = "·", nbsp = "␣" }

-- Dùng chung clipboard của hệ thống (Wayland: wl-clipboard, X11/i3: xsel hoặc xclip)
vim.schedule(function() o.clipboard = "unnamedplus" end)

vim.diagnostic.config({
  severity_sort = true,
  virtual_text = { spacing = 2, source = "if_many" },
  float = { border = "rounded", source = true },
  signs = {
    text = {
      [vim.diagnostic.severity.ERROR] = "✗",
      [vim.diagnostic.severity.WARN] = "▲",
      [vim.diagnostic.severity.INFO] = "●",
      [vim.diagnostic.severity.HINT] = "»",
    },
  },
})

-- Nháy sáng đoạn vừa copy
vim.api.nvim_create_autocmd("TextYankPost", {
  callback = function() vim.hl.on_yank() end,
})
