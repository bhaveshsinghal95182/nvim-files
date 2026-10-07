-- This file needs to have same structure as nvconfig.lua 
-- https://github.com/NvChad/ui/blob/v3.0/lua/nvconfig.lua
-- Please read that file to know all available options :( 

---@type ChadrcConfig
local M = {}

M.base46 = {
	theme = "gruvchad",

	hl_override = {
		Comment = { italic = true },
		["@comment"] = { italic = true },
	},
}

-- Extra packages for :MasonInstallAll. It already picks up every enabled LSP
-- server, but conform's "clang_format" has no entry in NvChad's name map, so
-- the formatter has to be listed by its Mason name.
M.mason = {
	pkgs = {
		"clangd",
		"clang-format",
		-- Java: jdtls isn't started through vim.lsp.enable (nvim-jdtls owns it),
		-- so MasonInstallAll can't pick it up on its own.
		"jdtls",
		"java-debug-adapter",
		"java-test",
	},
}

-- M.nvdash = { load_on_startup = true }
-- M.ui = {
--       tabufline = {
--          lazyload = false
--      }
-- }

return M
