-- Language server: gợi ý, báo lỗi, nhảy tới định nghĩa…
-- Mason tự cài các gói dưới đây vào ~/.local/share/nvim/mason khi mở Neovim (cần Node.js + npm).
-- Xem/cập nhật: :Mason
local mason_packages = {
  "vtsls",                        -- TypeScript / JavaScript / React
  "eslint-lsp",                   -- lỗi ESLint của dự án + sửa nhanh
  "tailwindcss-language-server",  -- chỉ bật trong dự án có Tailwind
  "css-lsp", "html-lsp", "json-lsp",
  "emmet-language-server",        -- viết tắt kiểu Emmet trong JSX: div.card>h2 rồi chọn gợi ý
  "lua-language-server",          -- để sửa chính cấu hình Neovim
  "prettierd", "stylua",          -- format
}

return {
  -- Kiểu dữ liệu của API Neovim khi sửa file cấu hình .lua
  { "folke/lazydev.nvim", ft = "lua", opts = { library = { { path = "${3rd}/luv/library", words = { "vim%.uv" } } } } },
  -- Schema cho package.json, tsconfig.json, .eslintrc…
  { "b0o/SchemaStore.nvim", lazy = true },

  -- Nạp ngay để thư mục chương trình của Mason có trong PATH (prettierd, stylua…)
  { "mason-org/mason.nvim", lazy = false, opts = { ui = { border = "rounded" } } },
  {
    "WhoIsSethDaniel/mason-tool-installer.nvim",
    lazy = false,
    dependencies = { "mason-org/mason.nvim" },
    opts = { ensure_installed = mason_packages, run_on_start = true },
  },

  {
    "neovim/nvim-lspconfig",
    event = { "BufReadPre", "BufNewFile" },
    dependencies = {
      "mason-org/mason.nvim",
      "mason-org/mason-lspconfig.nvim",
      "saghen/blink.cmp",
    },
    config = function()
      vim.lsp.config("*", { capabilities = require("blink.cmp").get_lsp_capabilities() })

      vim.lsp.config("vtsls", {
        settings = {
          vtsls = { autoUseWorkspaceTsdk = true },   -- dùng TypeScript của dự án nếu có
          typescript = {
            updateImportsOnFileMove = { enabled = "always" },
            inlayHints = {
              parameterNames = { enabled = "literals" },
              functionLikeReturnTypes = { enabled = true },
            },
          },
        },
      })
      vim.lsp.config("jsonls", {
        settings = { json = { schemas = require("schemastore").json.schemas(), validate = { enable = true } } },
      })
      vim.lsp.config("emmet_language_server", {
        filetypes = { "html", "css", "scss", "javascriptreact", "typescriptreact" },
      })

      require("mason-lspconfig").setup({ automatic_enable = true })   -- bật mọi server Mason đã cài

      vim.api.nvim_create_autocmd("LspAttach", {
        callback = function(args)
          local buf = args.buf
          local function map(lhs, rhs, desc, mode)
            vim.keymap.set(mode or "n", lhs, rhs, { buffer = buf, desc = desc })
          end
          -- Có sẵn trong Neovim 0.11: K tài liệu, grr chỗ dùng, grn đổi tên, gra sửa nhanh, gri implementation
          map("gd", "<cmd>Telescope lsp_definitions<cr>", "Tới định nghĩa")
          map("gD", vim.lsp.buf.declaration, "Tới khai báo")
          map("<leader>ca", vim.lsp.buf.code_action, "Sửa nhanh (code action)", { "n", "x" })
          map("<leader>cr", vim.lsp.buf.rename, "Đổi tên")
          map("<leader>cR", "<cmd>Telescope lsp_references<cr>", "Chỗ dùng")
          map("<leader>fs", "<cmd>Telescope lsp_document_symbols<cr>", "Hàm/biến trong file")
          map("<leader>co", function()
            vim.lsp.buf.code_action({ apply = true, context = { only = { "source.organizeImports" }, diagnostics = {} } })
          end, "Sắp xếp import")
          map("<leader>ch", function()
            vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled({ bufnr = buf }), { bufnr = buf })
          end, "Bật/tắt gợi ý kiểu trong dòng")
          map("<C-k>", vim.lsp.buf.signature_help, "Tham số của hàm", "i")

          local client = vim.lsp.get_client_by_id(args.data.client_id)
          if client and client.name == "eslint" then
            map("<leader>cx", "<cmd>LspEslintFixAll<cr>", "ESLint: sửa hết lỗi tự sửa được")
          end
        end,
      })
    end,
  },
}
