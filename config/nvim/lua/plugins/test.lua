-- Chạy test Playwright ngay trong Neovim (neotest + neotest-playwright).
-- Kết quả hiện dấu ✓/✗ cạnh từng test; <leader>to xem lỗi chi tiết.

-- Chạy một lệnh "npx playwright …" ở thư mục gốc của dự án, tách khỏi Neovim (mở cửa sổ riêng)
local function playwright(args)
  return function()
    local root = vim.fs.root(0, { "playwright.config.ts", "playwright.config.js", "playwright.config.mjs", "package.json" })
      or vim.fn.getcwd()
    vim.fn.jobstart(vim.list_extend({ "npx", "playwright" }, args), { cwd = root, detach = true })
    vim.notify("npx playwright " .. table.concat(args, " ") .. "  (" .. root .. ")")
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
      { "<leader>tf", function() require("neotest").run.run(vim.fn.expand("%")) end, desc = "Chạy cả file" },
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
      { "<leader>pu", playwright({ "test", "--ui" }), desc = "Playwright UI" },
      { "<leader>pr", playwright({ "show-report" }), desc = "Mở báo cáo HTML" },
      { "<leader>pc", playwright({ "codegen" }), desc = "Ghi thao tác thành test (codegen)" },
    },
    config = function()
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
