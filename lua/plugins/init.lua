return {
  {
    "stevearc/conform.nvim",
    event = "BufWritePre", -- uncomment for format on save
    opts = require "configs.conform",
  },

  {
    "folke/lazydev.nvim",
    ft = "lua", -- only loads for Lua files, e.g. this config
    opts = {
      library = {
        -- load luv (vim.uv) types when `vim.uv` is used, e.g. in configs/dap.lua
        { path = "${3rd}/luv/library", words = { "vim%.uv" } },
      },
    },
  },

  -- Mason packages come from chadrc.lua (M.mason.pkgs) plus every enabled LSP
  -- server, installed with :MasonInstallAll. nvim-lspconfig has no
  -- ensure_installed option of its own.
  {
    "neovim/nvim-lspconfig",
    config = function()
      require "configs.lspconfig"
    end,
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
        "glsl",
        "markdown",
        "markdown_inline",
        "go",
        "gomod",
        "gosum",
        "gowork",
        "java",
      },
    },
  },

  -- Java LSP (jdtls) + debugging/test running; setup lives in configs/jdtls.
  {
    "mfussenegger/nvim-jdtls",
    ft = "java",
    dependencies = { "mfussenegger/nvim-dap" },
    config = function()
      require "configs.jdtls"
    end,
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
      -- Defaults (git.timeout=400ms, debounce_delay=50ms) are tuned for small
      -- repos. On a large folder they cause a burst of concurrent `git
      -- status` spawns that individually miss the 400ms deadline; after 5
      -- timeouts nvim-tree gives up and disables git integration for the
      -- rest of the session ("N git jobs have timed out ... disabling git
      -- integration"). Looser values let each job actually finish instead.
      git = {
        timeout = 4000,
      },
      filesystem_watchers = {
        debounce_delay = 500,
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
    "folke/flash.nvim",
    event = "VeryLazy",
    opts = {},
    keys = {
      {
        "s",
        mode = { "n", "x", "o" },
        function()
          require("flash").jump()
        end,
        desc = "Flash jump",
      },
      {
        "S",
        mode = { "n", "x", "o" },
        function()
          require("flash").treesitter()
        end,
        desc = "Flash Treesitter",
      },
      {
        "r",
        mode = "o",
        function()
          require("flash").remote()
        end,
        desc = "Remote Flash",
      },
      {
        "R",
        mode = { "o", "x" },
        function()
          require("flash").treesitter_search()
        end,
        desc = "Treesitter Search",
      },
      {
        "<c-s>",
        mode = "c",
        function()
          require("flash").toggle()
        end,
        desc = "Toggle Flash Search",
      },
    },
  },

  {
    "ThePrimeagen/harpoon",
    branch = "harpoon2",
    dependencies = { "nvim-lua/plenary.nvim" },
    event = "VeryLazy",
    config = function()
      require("harpoon"):setup()
    end,
  },

  {
    "folke/trouble.nvim",
    cmd = "Trouble",
    opts = {},
    -- `<leader>x` is already a real (non-group) NvChad keymap - buffer close -
    -- so putting anything under `<leader>x*` is unreachable: which-key fires
    -- the exact leaf match immediately instead of waiting to see if a longer
    -- sequence is coming. `<leader>p` (Problems) isn't bound to anything on
    -- its own, so it's safe to use as a prefix.
    keys = {
      {
        -- `focus=true` because trouble.nvim's default is `focus=false`, which
        -- leaves the cursor in the code window - so navigating/pressing <cr>
        -- in the panel does nothing since your keys never reach it.
        "<leader>pw",
        "<cmd>Trouble diagnostics toggle focus=true<cr>",
        desc = "Diagnostics, workspace (Trouble)",
      },
      {
        "<leader>pd",
        "<cmd>Trouble diagnostics toggle filter.buf=0 focus=true<cr>",
        desc = "Diagnostics, current file (Trouble)",
      },
      {
        -- Symbols stays unfocused on purpose: it's meant as a background
        -- peek/outline while you keep typing in the code window, not a list
        -- you navigate into.
        "<leader>cs",
        "<cmd>Trouble symbols toggle focus=false<cr>",
        desc = "Symbols (Trouble)",
      },
      {
        "<leader>pl",
        "<cmd>Trouble loclist toggle focus=true<cr>",
        desc = "Location list (Trouble)",
      },
      {
        "<leader>pq",
        "<cmd>Trouble qflist toggle focus=true<cr>",
        desc = "Quickfix list (Trouble)",
      },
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
    "iamcco/markdown-preview.nvim",
    ft = { "markdown" },
    cmd = { "MarkdownPreview", "MarkdownPreviewStop", "MarkdownPreviewToggle" },
    -- Call the bundled installer directly: mkdp#util#install() isn't on the rtp
    -- during build, and its async variant gets killed if nvim exits first.
    build = function(plugin)
      local app = plugin.dir .. "/app"
      local pkg = vim.fn.json_decode(
        table.concat(vim.fn.readfile(plugin.dir .. "/package.json"), "")
      )
      local tag = "v" .. pkg.version
      local cmd = vim.fn.has "win32" == 1
          and { "cmd", "/c", app .. "\\install.cmd", tag }
        or { app .. "/install.sh", tag }
      local res = vim.system(cmd, { cwd = app, text = true }):wait()
      if res.code ~= 0 then
        error(
          "markdown-preview install failed: "
            .. (res.stderr or res.stdout or "")
        )
      end
    end,
    keys = {
      {
        "<leader>mp",
        "<cmd>MarkdownPreviewToggle<cr>",
        ft = "markdown",
        desc = "Toggle markdown preview",
      },
    },
    init = function()
      vim.g.mkdp_auto_close = 1 -- close browser tab when leaving the buffer
      vim.g.mkdp_filetypes = { "markdown" }
    end,
    config = function()
      -- theme the preview from the active colorscheme (also sets mkdp_theme)
      require("configs.mkdp").setup()
    end,
  },

  {
    "mfussenegger/nvim-dap",
    dependencies = {
      {
        "rcarriga/nvim-dap-ui",
        dependencies = { "nvim-neotest/nvim-nio" },
      },
      {
        "theHamsta/nvim-dap-virtual-text",
        opts = {
          virt_text_pos = "eol",
          commented = true,
          only_first_definition = true,
          all_references = false,
          highlight_changed_variables = true,
        },
      },
    },
    keys = {
      -- Run control
      {
        "<F5>",
        function()
          require("configs.dap").continue()
        end,
        desc = "Debug: build & start / continue",
      },
      {
        "<leader>dd",
        function()
          require("configs.dap").continue()
        end,
        desc = "Debug: build & start / continue",
      },
      {
        "<F10>",
        function()
          require("dap").step_over()
        end,
        desc = "Debug: step over",
      },
      {
        "<F11>",
        function()
          require("dap").step_into()
        end,
        desc = "Debug: step into",
      },
      {
        "<F12>",
        function()
          require("dap").step_out()
        end,
        desc = "Debug: step out",
      },
      {
        "<leader>dj",
        function()
          require("dap").step_over()
        end,
        desc = "Debug: step over",
      },
      {
        "<leader>dk",
        function()
          require("dap").step_into()
        end,
        desc = "Debug: step into",
      },
      {
        "<leader>dK",
        function()
          require("dap").step_out()
        end,
        desc = "Debug: step out",
      },
      {
        "<leader>dc",
        function()
          require("dap").run_to_cursor()
        end,
        desc = "Debug: run to cursor",
      },
      {
        "<leader>dr",
        function()
          require("dap").restart()
        end,
        desc = "Debug: restart session",
      },
      {
        "<leader>dt",
        function()
          require("configs.dap").stop()
        end,
        desc = "Debug: terminate",
      },

      -- Breakpoints
      {
        "<F9>",
        function()
          require("dap").toggle_breakpoint()
        end,
        desc = "Debug: toggle breakpoint",
      },
      {
        "<leader>db",
        function()
          require("dap").toggle_breakpoint()
        end,
        desc = "Debug: toggle breakpoint",
      },
      {
        "<leader>dB",
        function()
          vim.ui.input({ prompt = "Breakpoint condition: " }, function(cond)
            if cond and cond ~= "" then
              require("dap").set_breakpoint(cond)
            end
          end)
        end,
        desc = "Debug: conditional breakpoint",
      },
      {
        "<leader>dx",
        function()
          require("dap").clear_breakpoints()
        end,
        desc = "Debug: clear all breakpoints",
      },

      -- Inspecting state
      {
        "<leader>de",
        function()
          require("dapui").eval(nil, { enter = true })
        end,
        mode = { "n", "v" },
        desc = "Debug: evaluate expression",
      },
      {
        "<leader>du",
        function()
          require("dapui").toggle()
        end,
        desc = "Debug: toggle UI",
      },
      {
        "<leader>dR",
        function()
          require("dap").repl.toggle()
        end,
        desc = "Debug: toggle REPL",
      },
      {
        "<leader>di",
        function()
          require("configs.dap").edit_stdin()
        end,
        desc = "Debug: edit stdin file",
      },
      {
        "<leader>dp",
        function()
          require("configs.dap").paste_stdin()
        end,
        desc = "Debug: paste clipboard into stdin file",
      },
    },
    config = function()
      require "configs.dap"
    end,
  },

  {
    "rmagatti/auto-session",
    lazy = false, -- must load at startup to restore the session on VimEnter
    ---@module "auto-session"
    ---@type AutoSession.Config
    opts = {
      -- don't try to save/restore a session in these dirs (home, root, etc.)
      suppress_dirs = { "~/", "~/Downloads", "~/Documents", "/" },
      session_lens = {
        load_on_setup = true, -- registers the Telescope "session-lens" picker
      },
    },
  },

  {
    "greggh/claude-code.nvim",
    dependencies = { "nvim-lua/plenary.nvim" },
    event = "VeryLazy",
    -- Sets up its own keymaps: <C-,> toggles the terminal (normal + terminal
    -- mode), <leader>cC continues the last conversation, <leader>cV runs
    -- verbose mode. None collide with <leader>cc/<leader>cp above (case-
    -- sensitive leader keys).
    config = function()
      require("claude-code").setup()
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
        -- Single-file source launch (JDK 11+): no separate javac step, and
        -- extra top-level classes in the same file just work.
        java = {
          extension = "java",
          template = nil,
          compile = nil,
          execute = {
            main = "java",
            args = { "$FILENAME_WITH_EXTENSION" },
          },
        },
      },
    },
  },
}
