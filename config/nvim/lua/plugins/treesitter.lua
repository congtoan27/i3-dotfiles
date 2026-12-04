-- Tô màu và thụt lề theo cú pháp (Tree-sitter).
-- Nhánh master: bản dành cho Neovim 0.11 (Ubuntu 26.04); nhánh main mới cần Neovim 0.12+.
-- Bộ tô màu cho từng ngôn ngữ được biên dịch bằng gcc khi cài lần đầu. Cập nhật: :TSUpdate
local parsers = {
  "javascript", "typescript", "tsx", "html", "css", "scss", "json", "jsonc", "yaml", "toml",
  "graphql", "lua", "luadoc", "bash", "markdown", "markdown_inline", "regex",
  "vim", "vimdoc", "query", "diff", "gitcommit", "gitignore",
}

return {
  {
    "nvim-treesitter/nvim-treesitter",
    branch = "master",
    lazy = false,
    build = ":TSUpdate",
    main = "nvim-treesitter.configs",
    opts = {
      ensure_installed = parsers,
      -- chạy không giao diện (install.sh, CI): cài xong hết rồi mới thoát
      sync_install = #vim.api.nvim_list_uis() == 0,
      highlight = { enable = true },
      indent = { enable = true },
    },
  },

  -- Tự đóng thẻ và đổi tên thẻ đóng theo thẻ mở trong JSX/TSX/HTML
  { "windwp/nvim-ts-autotag", event = { "BufReadPre", "BufNewFile" }, opts = {} },
}
