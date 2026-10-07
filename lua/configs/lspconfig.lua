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

-- Per-server fields other than `settings` (cmd, init_options, ...).
local overrides = {
  -- clangd comes from Mason (mason/bin is first on PATH, see nvchad.options).
  -- The C++ standard for single-file CP code is set per directory in a
  -- `.clangd` file, not here: a global -std=c++23 fallback flag would break
  -- plain C files.
  clangd = {
    cmd = {
      "clangd",
      "--background-index",
      "--clang-tidy",
      -- bits/stdc++.h already pulls in everything; don't add #include lines
      -- on completion.
      "--header-insertion=never",
      "--completion-style=detailed",
      "--function-arg-placeholders=true",
      -- Let clangd find g++'s libstdc++ headers when a compile_commands.json
      -- names g++ as the compiler.
      "--query-driver=/usr/bin/g++,/usr/bin/gcc,/usr/bin/c++",
    },
  },
}

for _, lsp in ipairs(servers) do
  -- NEW Neovim 0.11 API: Configure the server with NvChad's hooks
  vim.lsp.config(
    lsp,
    vim.tbl_extend("force", {
      on_attach = nvlsp.on_attach,
      on_init = nvlsp.on_init,
      capabilities = nvlsp.capabilities,
      settings = settings[lsp],
    }, overrides[lsp] or {})
  )

  -- Enable it natively
  vim.lsp.enable(lsp)
end
