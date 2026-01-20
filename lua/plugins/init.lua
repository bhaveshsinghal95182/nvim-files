return {
  {
    "stevearc/conform.nvim",
    event = "BufWritePre", -- uncomment for format on save
    opts = require "configs.conform",
  },

  -- These are some examples, uncomment them if you want to see them work!
  {
    "neovim/nvim-lspconfig",
    config = function()
      require "configs.lspconfig"
    end,
    opts = {
      ensure_installed = {
        "html",
        "cssls",
        "ts_ls",
        "eslint",
        "tailwindcss",
        "lua_ls",
        "prettier",
        "clangd",
      },
    },
  },

  {
    "nvim-treesitter/nvim-treesitter",

    dependencies = {
      "windwp/nvim-ts-autotag",
      opts = {},
    },
    opts = {
      ensure_installed = {
        "html",
        "css",
        "bash",
        "typescript",
        "javascript",
        "rust",
        "tsx",
        "cpp",
        "c",
        "vim",
        "lua",
        "vimdoc",
      },
    },
  },

  { "antosha417/nvim-lsp-file-operations", opts = {} },
  {
    "nvim-tree/nvim-tree.lua",
    opts = {
      filters = {
        dotfiles = false, -- show .env, .config, etc.
        git_ignored = false, -- show files from .gitignore
        custom = {},
      },
    },
  },

  {
    "NeogitOrg/neogit",
    dependencies = {
      "nvim-lua/plenary.nvim",
      "sindrets/diffview.nvim",
      "nvim-telescope/telescope.nvim",
    },
    cmd = "Neogit",
    keys = {
      { "<leader>gg", "<cmd>Neogit<cr>", desc = "Show Neogit UI" },
    },
  },

  {
    "kevinhwang91/nvim-ufo",
    dependencies = "kevinhwang91/promise-async",
    config = function()
      require("ufo").setup {
        provider_selector = function(bufnr, filetype, buftype)
          return { "lsp", "indent" }
        end,
      }
    end,
  },

  {
    "nvim-mini/mini.nvim",
    version = "*",
    config = function()
      require("mini.surround").setup()
    end,
  },

  {
    "folke/todo-comments.nvim",
    dependencies = { "nvim-lua/plenary.nvim" },
  },
  {
    "xeluxee/competitest.nvim",
    dependencies = "MunifTanjim/nui.nvim",
    cmd = {
      "CompetiTest",
      "CompetiTestRun",
      "CompetiTestReceive",
    },
    config = function()
      require("competitest").setup()
    end,
  },

  {
    "A7lavinraj/assistant.nvim",
    lazy = false,
    keys = {
      { "<leader>a", "<cmd>Assistant<cr>", desc = "Assistant.nvim" },
    },
    opts = {
      commands = {
        cpp = {
          extension = "cpp",
          template = nil,
          compile = {
            main = "g++",
            args = {
              "$FILENAME_WITH_EXTENSION",
              "-std=c++23",
              "-O2",
              "-Wall",
              "-Wextra",
              "-o",
              "output/$FILENAME_WITHOUT_EXTENSION.exe",
            },
          },
          execute = {
            main = "output/$FILENAME_WITHOUT_EXTENSION.exe",
            args = nil,
          },
        },
      },
    },
  },
}
