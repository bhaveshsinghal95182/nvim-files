require("nvchad.configs.lspconfig").defaults()

local nvlsp = require "nvchad.configs.lspconfig"

local servers = {
  "html",
  "cssls",
  "ts_ls",
  "rust_analyzer",
  "eslint",
  "tailwindcss",
  "ast_grep",
  "clangd",
  "glsl_analyzer",
  "gopls",
}

-- gopls-specific settings; merged with the shared hooks below.
local settings = {
  gopls = {
    gopls = {
      gofumpt = true,
      staticcheck = true,
      usePlaceholders = true,
      analyses = {
        unusedparams = true,
        unusedwrite = true,
        nilness = true,
        shadow = true,
      },
      hints = {
        assignVariableTypes = true,
        compositeLiteralFields = true,
        constantValues = true,
        functionTypeParameters = true,
        parameterNames = true,
        rangeVariableTypes = true,
      },
    },
  },
}

for _, lsp in ipairs(servers) do
  -- NEW Neovim 0.11 API: Configure the server with NvChad's hooks
  vim.lsp.config(lsp, {
    on_attach = nvlsp.on_attach,
    on_init = nvlsp.on_init,
    capabilities = nvlsp.capabilities,
    settings = settings[lsp],
  })

  -- Enable it natively
  vim.lsp.enable(lsp)
end
