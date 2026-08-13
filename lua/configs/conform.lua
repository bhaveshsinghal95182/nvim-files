local options = {
  formatters_by_ft = {
    lua = { "stylua" },
    css = { "prettier" },
    html = { "prettier" },

    javascript = { "prettierd", "eslint_d" },
    javascriptreact = { "prettierd", "eslint_d" },
    typescript = { "prettierd", "eslint_d" },
    typescriptreact = { "prettierd", "eslint_d" },

    bash = { "beautysh" },

    cpp = { "clang_format" },
    c = { "clang_format" },

    -- goimports fixes the import block, gofumpt is a stricter gofmt
    go = { "goimports", "gofumpt" },
  },

  format_on_save = {
    lsp_fallback = true,
  },
}

return options
