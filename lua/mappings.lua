require "nvchad.mappings"

local map = vim.keymap.set

map("n", ";", ":", { desc = "CMD enter command mode" })
map("i", "jk", "<ESC>")

map("n", "<leader>.", function()
  require("nvim-tree.api").tree.toggle_hidden_filter()
end, { desc = "Toggle hidden files in tree" })

map(
  "n",
  "Q",
  '"_',
  { desc = "starts blackhole register", noremap = true, silent = true }
)

map(
  "n",
  "<A-Down>",
  ":m .+1<CR>==",
  { silent = true, noremap = true, desc = "Move the current line down" }
)

map(
  "n",
  "<A-Up>",
  ":m .-2<CR>==",
  { desc = "Move the current line up", noremap = true, silent = true }
)

map({ "n", "i", "v" }, "<C-s>", "<cmd> w <cr>")

map("n", "<leader>cc", function()
  require("nvim-tree.api").tree.collapse_all()
end, { desc = "Collapse all folders in NvimTree" })

map("n", "<leader>ba", ":bufdo bdelete<CR>", { desc = "close all buffers" })

map(
  "n",
  "<leader>bo",
  ":%bd<CR>",
  { desc = "Clsoe all buffers except current" }
)

map("n", "<leader>bd", ":bdelete<CR>", { desc = "close current buffer" })

map("n", "zR", require("ufo").openAllFolds, { desc = "Open all folds" })
map("n", "zM", require("ufo").closeAllFolds, { desc = "Close all folds" })
map("n", "zK", function()
  local winid = require("ufo").peekFoldedLinesUnderCursor()
  if not winid then
    vim.lsp.buf.hover()
  end
end, { desc = "Peek Fold" })

map("n", "]t", function()
  require("todo-comments").jump_next()
end, { desc = "Next todo comment" })

map("n", "[t", function()
  require("todo-comments").jump_prev()
end, { desc = "Previous todo comment" })

map("n", "<leader>cp", function()
  local template_path = vim.fn.stdpath "config" .. "/templates/cp.cpp"
  vim.cmd("0read " .. template_path)
end, { desc = "Insert CP template" })
