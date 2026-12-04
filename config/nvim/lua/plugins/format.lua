-- Format khi lưu bằng Prettier (ưu tiên Prettier và .prettierrc của dự án).
-- :FormatToggle tắt/bật format khi lưu, <leader>cf format ngay.
local prettier = { "prettierd", "prettier", stop_after_first = true }

return {
  {
    "stevearc/conform.nvim",
    event = "BufWritePre",
    cmd = { "ConformInfo" },
    keys = {
      { "<leader>cf", function() require("conform").format({ async = true }) end, mode = { "n", "x" }, desc = "Format" },
    },
    opts = {
      formatters_by_ft = {
        javascript = prettier, javascriptreact = prettier,
        typescript = prettier, typescriptreact = prettier,
        css = prettier, scss = prettier, html = prettier,
        json = prettier, jsonc = prettier, yaml = prettier,
        markdown = prettier, graphql = prettier,
        lua = { "stylua" },
      },
      default_format_opts = { lsp_format = "fallback" },
      format_on_save = function(buf)
        if vim.g.disable_autoformat or vim.b[buf].disable_autoformat then return end
        return { timeout_ms = 1500 }
      end,
    },
    init = function()
      vim.api.nvim_create_user_command("FormatToggle", function()
        vim.g.disable_autoformat = not vim.g.disable_autoformat
        vim.notify("Format khi lưu: " .. (vim.g.disable_autoformat and "tắt" or "bật"))
      end, { desc = "Tắt/bật format khi lưu" })
    end,
  },
}
