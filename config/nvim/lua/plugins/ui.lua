return {
  -- Bảng màu tối
  {
    "folke/tokyonight.nvim",
    lazy = false,
    priority = 1000,
    opts = { style = "night" },
    config = function(_, opts)
      require("tokyonight").setup(opts)
      vim.cmd.colorscheme("tokyonight")
    end,
  },

  -- Icon (kitty 0.36+ có sẵn font icon Nerd Font)
  { "nvim-tree/nvim-web-devicons", lazy = true },

  -- Thanh trạng thái
  {
    "nvim-lualine/lualine.nvim",
    event = "VeryLazy",
    opts = {
      options = { globalstatus = true, component_separators = "", section_separators = "" },
      sections = {
        lualine_c = { { "filename", path = 1 } },   -- đường dẫn tương đối trong dự án
        lualine_x = { "diagnostics", "filetype" },
      },
    },
  },

  -- Bấm Space rồi đợi: hiện danh sách phím tắt
  {
    "folke/which-key.nvim",
    event = "VeryLazy",
    opts = {
      preset = "modern",
      spec = {
        { "<leader>b", group = "buffer" },
        { "<leader>c", group = "code" },
        { "<leader>f", group = "tìm" },
        { "<leader>g", group = "git" },
        { "<leader>p", group = "playwright" },
        { "<leader>t", group = "test" },
      },
    },
  },

  -- Cây thư mục
  {
    "nvim-neo-tree/neo-tree.nvim",
    branch = "v3.x",
    cmd = "Neotree",
    dependencies = { "nvim-lua/plenary.nvim", "MunifTanjim/nui.nvim", "nvim-tree/nvim-web-devicons" },
    keys = {
      { "<leader>e", "<cmd>Neotree toggle reveal<cr>", desc = "Cây thư mục" },
    },
    opts = {
      close_if_last_window = true,
      filesystem = {
        follow_current_file = { enabled = true },
        use_libuv_file_watcher = true,
        filtered_items = { hide_dotfiles = false, hide_gitignored = true },
      },
    },
  },

  -- Dấu thay đổi git bên lề, xem/khôi phục từng đoạn
  {
    "lewis6991/gitsigns.nvim",
    event = { "BufReadPre", "BufNewFile" },
    opts = {
      on_attach = function(buf)
        local gs = require("gitsigns")
        local function map(lhs, rhs, desc) vim.keymap.set("n", lhs, rhs, { buffer = buf, desc = desc }) end
        map("]h", function() gs.nav_hunk("next") end, "Đoạn thay đổi sau")
        map("[h", function() gs.nav_hunk("prev") end, "Đoạn thay đổi trước")
        map("<leader>gp", gs.preview_hunk, "Xem đoạn thay đổi")
        map("<leader>gr", gs.reset_hunk, "Khôi phục đoạn thay đổi")
        map("<leader>gb", function() gs.blame_line({ full = true }) end, "Ai sửa dòng này")
      end,
    },
  },

  -- Terminal nổi: Ctrl+\ bật/tắt (chạy npm run dev, git…)
  {
    "akinsho/toggleterm.nvim",
    version = "*",
    keys = { { [[<C-\>]], desc = "Terminal" } },
    cmd = "TermExec",
    opts = { open_mapping = [[<C-\>]], direction = "float", float_opts = { border = "rounded" } },
  },
}
