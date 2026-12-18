-- Chạy test Playwright ngay trong Neovim (neotest + neotest-playwright).
-- Kết quả hiện dấu ✓/✗ cạnh từng test; <leader>to xem lỗi chi tiết.

local configs = {
  "playwright.config.ts", "playwright.config.js", "playwright.config.mts",
  "playwright.config.mjs", "playwright.config.cts", "playwright.config.cjs",
}

local function project_root()
  return vim.fs.root(0, configs) or vim.fs.root(vim.fn.getcwd(), configs)
end

-- Dùng CLI của dự án. Giữ terminal để xem lỗi và dừng UI bằng Ctrl+C.
local function playwright(args)
  return function()
    local root = project_root()
    if not root then
      vim.notify("Không tìm thấy playwright.config trong dự án", vim.log.levels.WARN)
      return
    end
    local bin = vim.fs.find("node_modules/.bin/playwright", { path = root, upward = true })[1]
    if not bin or vim.fn.executable(bin) ~= 1 then
      vim.notify("Thiếu Playwright. Cài các gói của dự án trước khi chạy test.", vim.log.levels.WARN)
      return
    end
    vim.cmd("botright 12new")
    vim.bo.bufhidden = "wipe"
    local job = vim.fn.jobstart(vim.list_extend({ bin }, args), { cwd = root, term = true })
    if job > 0 then
      vim.cmd.startinsert()
    else
      vim.cmd.close()
      vim.notify("Không chạy được " .. bin, vim.log.levels.ERROR)
    end
  end
end

return {
  {
    "nvim-neotest/neotest",
    dependencies = {
      "nvim-neotest/nvim-nio",
      "nvim-lua/plenary.nvim",
      "nvim-treesitter/nvim-treesitter",
      "thenbe/neotest-playwright",
    },
    cmd = { "Neotest", "NeotestPlaywrightProject", "NeotestPlaywrightPreset", "NeotestPlaywrightRefresh" },
    keys = {
      { "<leader>tt", function() require("neotest").run.run() end, desc = "Chạy test dưới con trỏ" },
      { "<leader>tf", function() require("neotest").run.run(vim.fn.expand("%:p")) end, desc = "Chạy cả file" },
      { "<leader>tl", function() require("neotest").run.run_last() end, desc = "Chạy lại lần trước" },
      { "<leader>tS", function() require("neotest").run.stop() end, desc = "Dừng test" },
      { "<leader>ts", function() require("neotest").summary.toggle() end, desc = "Danh sách test" },
      { "<leader>to", function() require("neotest").output.open({ enter = true, auto_close = true }) end, desc = "Kết quả test này" },
      { "<leader>tO", function() require("neotest").output_panel.toggle() end, desc = "Bảng kết quả" },
      { "]t", function() require("neotest").jump.next({ status = "failed" }) end, desc = "Test lỗi tiếp theo" },
      { "[t", function() require("neotest").jump.prev({ status = "failed" }) end, desc = "Test lỗi trước" },

      { "<leader>pp", "<cmd>NeotestPlaywrightProject<cr>", desc = "Chọn project (chromium, firefox…)" },
      { "<leader>pP", "<cmd>NeotestPlaywrightPreset<cr>", desc = "Chế độ chạy (headed, debug)" },
      { "<leader>pa", function() require("neotest").playwright.attachment() end, desc = "Mở trace/ảnh/video của test" },
      { "<leader>pt", playwright({ "test" }), desc = "Chạy toàn bộ test và tạo báo cáo theo cấu hình" },
      { "<leader>pu", playwright({ "test", "--ui" }), desc = "Playwright UI" },
      { "<leader>pr", playwright({ "show-report" }), desc = "Mở báo cáo HTML" },
      { "<leader>pc", playwright({ "codegen" }), desc = "Ghi thao tác thành test (codegen)" },
    },
    config = function()
      -- Adapter dùng thư mục làm việc khi khởi động, kể cả khi mở file bằng đường dẫn tuyệt đối.
      local root = project_root()
      if root and root ~= vim.fn.getcwd() then
        vim.cmd.lcd(vim.fn.fnameescape(root))
      end
      require("neotest").setup({
        adapters = {
          require("neotest-playwright").adapter({
            options = {
              persist_project_selection = true,   -- nhớ project đã chọn cho từng dự án
              enable_dynamic_test_discovery = true, -- nhận cả test sinh bằng vòng lặp
            },
          }),
        },
        consumers = { playwright = require("neotest-playwright.consumers").consumers },
      })
    end,
  },
}
