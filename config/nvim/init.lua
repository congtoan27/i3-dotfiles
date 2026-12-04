-- Neovim cho frontend (React/TypeScript) và Playwright.
-- Phím leader là Space. Bấm Space rồi đợi một chút để xem gợi ý phím (which-key).
--
--   lua/config/options.lua   tuỳ chọn chung
--   lua/config/keymaps.lua   phím tắt chung
--   lua/config/lazy.lua      trình quản lý plugin (lazy.nvim)
--   lua/plugins/*.lua        từng nhóm plugin

vim.g.mapleader = " "
vim.g.maplocalleader = " "

-- Node.js của nvm: để Mason tìm thấy npm cả khi mở Neovim từ menu (không qua shell)
local nvm_bin = vim.fn.expand("~/.nvm/current/bin")
if vim.fn.isdirectory(nvm_bin) == 1 and not vim.env.PATH:find(nvm_bin, 1, true) then
  vim.env.PATH = nvm_bin .. ":" .. vim.env.PATH
end

require("config.options")
require("config.keymaps")
require("config.lazy")
