return {
  -- Tìm file, tìm chữ trong dự án, …
  {
    "nvim-telescope/telescope.nvim",
    cmd = "Telescope",
    dependencies = {
      "nvim-lua/plenary.nvim",
      { "nvim-telescope/telescope-fzf-native.nvim", build = "make" },
    },
    keys = {
      { "<leader><leader>", "<cmd>Telescope find_files<cr>", desc = "Tìm file" },
      { "<leader>ff", "<cmd>Telescope find_files<cr>", desc = "Tìm file" },
      { "<leader>fg", "<cmd>Telescope live_grep<cr>", desc = "Tìm chữ trong dự án" },
      { "<leader>fw", "<cmd>Telescope grep_string<cr>", desc = "Tìm từ dưới con trỏ" },
      { "<leader>fb", "<cmd>Telescope buffers<cr>", desc = "Buffer đang mở" },
      { "<leader>fr", "<cmd>Telescope oldfiles<cr>", desc = "File mở gần đây" },
      { "<leader>fd", "<cmd>Telescope diagnostics<cr>", desc = "Lỗi trong dự án" },
      { "<leader>fh", "<cmd>Telescope help_tags<cr>", desc = "Tài liệu Neovim" },
      { "<leader>fk", "<cmd>Telescope keymaps<cr>", desc = "Phím tắt" },
    },
    config = function()
      local telescope = require("telescope")
      telescope.setup({
        defaults = {
          file_ignore_patterns = { "node_modules/", "%.git/", "dist/", "playwright%-report/", "test%-results/" },
        },
        pickers = { find_files = { hidden = true } },
      })
      pcall(telescope.load_extension, "fzf")
    end,
  },

  -- Tự đóng ngoặc
  { "windwp/nvim-autopairs", event = "InsertEnter", opts = {} },

  -- Comment (gcc, gc) đúng kiểu trong JSX: {/* … */}
  {
    "JoosepAlviste/nvim-ts-context-commentstring",
    event = "VeryLazy",
    config = function()
      require("ts_context_commentstring").setup({ enable_autocmd = false })
      local get_option = vim.filetype.get_option
      ---@diagnostic disable-next-line: duplicate-set-field
      vim.filetype.get_option = function(filetype, option)
        return option == "commentstring"
            and require("ts_context_commentstring.internal").calculate_commentstring()
          or get_option(filetype, option)
      end
    end,
  },
}
