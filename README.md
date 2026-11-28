# nvim config

Personal Neovim setup built on [NvChad](https://github.com/NvChad/NvChad) v2.5,
tuned for Windows (PowerShell shell, MinGW/GDB toolchain) and day-to-day work in
TypeScript/JavaScript, Go, Rust, C/C++, and Lua — plus a dedicated competitive
programming workflow.

## Requirements

- Neovim >= 0.10 (0.11 LSP APIs are used in `lua/configs/lspconfig.lua`)
- Git
- A [Nerd Font](https://www.nerdfonts.com/) in your terminal
- `ripgrep` (telescope live grep) and a C compiler (treesitter parsers)
- PowerShell 7 (`pwsh`) — set as the default shell in `init.lua`
- Language toolchains as needed: `g++`/`gdb` (C/C++ + debugging), `go`+`gopls`,
  `node` (TS/JS servers, markdown-preview), `rustup` (Rust)
- [lazy.nvim](https://github.com/folke/lazy.nvim) bootstraps itself on first
  launch — nothing to install manually

## Install

```sh
git clone <this-repo> "$env:LOCALAPPDATA\nvim"
nvim
```

Plugins install automatically on first launch via `lazy.nvim`. Exact plugin
versions are pinned in `lazy-lock.json`.

## Layout

```
init.lua                 -- entrypoint: bootstraps lazy.nvim, loads NvChad + plugins
lua/
  chadrc.lua              -- NvChad UI/theme overrides (theme: gruvchad)
  options.lua             -- vim.o overrides on top of nvchad.options
  autocmds.lua            -- extra autocommands on top of nvchad.autocmds
  external_sync.lua       -- reload open buffers after external file writes
  mappings.lua            -- custom keymaps on top of nvchad.mappings
  plugins/init.lua        -- lazy.nvim plugin spec (everything not from NvChad core)
  configs/                -- setup() bodies for individual plugins
    lspconfig.lua          -- language servers (vim.lsp.config/enable, Neovim 0.11 API)
    conform.lua             -- formatters per filetype, format-on-save
    dap.lua                  -- GDB-based C/C++ debugging
    mkdp.lua                  -- markdown-preview theming
queries/                 -- treesitter injection overrides (JS/TS/TSX)
templates/cp.cpp         -- competitive-programming C++ starter file
```

## What's in it

**LSP & formatting** — `nvim-lspconfig` for `html`, `cssls`, `ts_ls`,
`rust_analyzer`, `eslint`, `tailwindcss`, `ast_grep`, `clangd`,
`glsl_analyzer`, `gopls` (with inlay hints + staticcheck). `conform.nvim`
formats on save: `stylua`, `prettier`/`prettierd`, `eslint_d`, `beautysh`,
`clang_format`, `goimports` + `gofumpt`.

**External edits** — open buffers reload as soon as OpenCode or another process
writes the file, including atomic replacements. Buffers with unsaved Neovim
changes stay untouched and show a warning.

**Treesitter** — parsers for web (html/css/js/ts/tsx), systems (c/cpp/rust/go),
lua, vim, markdown, glsl; `nvim-ts-autotag` for auto-closing/renaming tags.

**File explorer** — `nvim-tree` with dotfiles and gitignored files visible by
default, and a longer git timeout so large repos don't disable git
integration.

**Git** — `neogit` (`<leader>gg`) with `diffview.nvim` for diffs.

**Navigation** — `flash.nvim` (`s`/`S` jump, remote/treesitter motions) and
`harpoon2` (`<leader>Ha` add, `<leader>He` menu, `<leader>1`-`4` jump).

**Diagnostics** — `trouble.nvim` under `<leader>p*` (workspace/buffer
diagnostics, loclist, qflist) and `<leader>cs` for a symbols outline.

**Folding** — `nvim-ufo` with LSP/indent providers (`zR`/`zM`/`zK`).

**Sessions** — `auto-session`, restored automatically per directory
(`<leader>ws` save, `<leader>wr` search/restore, `<leader>wd` delete).

**Debugging** — `nvim-dap` + `nvim-dap-ui` driving GDB for C/C++. `<F5>` /
`<leader>dd` compiles the current file with debug flags and launches it,
stdin is read from a per-directory `input.txt` (`<leader>di` to edit,
`<leader>dp` to paste the clipboard in). See `lua/configs/dap.lua` for the
full keymap set and the async-compile flow.

**Competitive programming** — `<leader>cp` inserts `templates/cp.cpp` and
jumps into `solve()`; `competitest.nvim` runs/receives test cases;
`assistant.nvim` (`<leader>a`) compiles/runs C++ files directly.

**Other** — `todo-comments.nvim` (`]t`/`[t`), `mini.surround`,
`markdown-preview.nvim` (`<leader>mp`, themed to match the active colorscheme),
`claude-code.nvim` (`<C-,>` toggle terminal), `lazydev.nvim` for Lua/`vim.uv`
completion while editing this config.

## Notable custom keymaps

| Key | Mode | Action |
|---|---|---|
| `;` | n | enter command mode |
| `jk` | i | escape insert mode |
| `<C-s>` | n/i/v | save file |
| `<leader>.` | n | toggle hidden files in nvim-tree |
| `<leader>D` | n | TS "go to source definition" (skips compiled output) |
| `<leader>cp` | n | insert competitive-programming C++ template |
| `<leader>za` | n | show full diagnostic under cursor |
| `<leader>zc` | n | copy line's diagnostics to clipboard |
| `<A-Up>`/`<A-Down>` | n | move current line up/down |
| `<leader>ba`/`bd`/`bo` | n | close all / current / all-but-current buffer |

Everything else (LSP, debugging, git, navigation, folds, sessions) is listed
under the relevant section above; run `:WhichKey` or press `<leader>` and wait
to browse the full set live.

## Credits

- [NvChad](https://github.com/NvChad/NvChad) — base config this repo layers on
  top of (`require "nvchad.*"` throughout)
- [LazyVim starter](https://github.com/LazyVim/starter) — structure NvChad's
  own starter drew inspiration from
