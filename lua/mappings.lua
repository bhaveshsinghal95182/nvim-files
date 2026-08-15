require "nvchad.mappings"

local map = vim.keymap.set

map("n", ";", ":", { desc = "CMD enter command mode" })
map("i", "jk", "<ESC>")

map("n", "<leader>.", function()
  require("nvim-tree.api").tree.toggle_hidden_filter()
end, { desc = "Toggle hidden files in tree" })

-- Plain LSP "go to definition" on a TS project often lands in compiled
-- dist/build .js output (or a .d.ts declaration file) instead of the
-- original .ts source. ts_ls exposes the same command VS Code's "Go to
-- Source Definition" uses (`_typescript.goToSourceDefinition`), which
-- follows declaration maps back to the real source file.
map("n", "<leader>D", function()
  local clients = vim.lsp.get_clients { bufnr = 0, name = "ts_ls" }
  if #clients == 0 then
    vim.lsp.buf.definition() -- not a TS buffer, fall back to normal definition
    return
  end

  local client = clients[1]
  local params = vim.lsp.util.make_position_params(0, client.offset_encoding)

  vim.lsp.buf_request(0, "workspace/executeCommand", {
    command = "_typescript.goToSourceDefinition",
    arguments = { params.textDocument.uri, params.position },
  }, function(err, result)
    if err or not result or vim.tbl_isempty(result) then
      vim.notify(
        "No TS source definition found",
        vim.log.levels.WARN,
        { title = "ts_ls" }
      )
      return
    end
    if #result > 1 then
      vim.fn.setqflist({}, " ", {
        title = "TS source definitions",
        items = vim.lsp.util.locations_to_items(result, client.offset_encoding),
      })
      vim.cmd "botright copen"
    else
      vim.lsp.util.jump_to_location(result[1], client.offset_encoding, true)
    end
  end)
end, { desc = "Go to TS source definition (skip compiled output)" })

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

-- Session management (auto-session)
map(
  "n",
  "<leader>wr",
  "<cmd>AutoSession search<CR>",
  { desc = "Search/restore sessions" }
)
map(
  "n",
  "<leader>ws",
  "<cmd>AutoSession save<CR>",
  { desc = "Save current session" }
)
map(
  "n",
  "<leader>wd",
  "<cmd>AutoSession delete<CR>",
  { desc = "Delete a session" }
)

-- Harpoon: pin a handful of files, jump to them instantly
-- `<leader>H` (capital), not `<leader>h` - that's already NvChad's leaf
-- mapping for "new horizontal terminal", so `<leader>ha`/`<leader>he` would
-- be unreachable the same way <leader>xX was.
map("n", "<leader>Ha", function()
  require("harpoon"):list():add()
end, { desc = "Harpoon: add file" })

map("n", "<leader>He", function()
  local harpoon = require "harpoon"
  harpoon.ui:toggle_quick_menu(harpoon:list())
end, { desc = "Harpoon: quick menu" })

for i = 1, 4 do
  map("n", "<leader>" .. i, function()
    require("harpoon"):list():select(i)
  end, { desc = "Harpoon: go to file " .. i })
end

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
  vim.cmd("0read " .. vim.fn.fnameescape(template_path))

  -- `0read` keeps the buffer's original empty line, which ends up trailing.
  local last = vim.api.nvim_buf_line_count(0)
  if vim.fn.getline(last) == "" then
    vim.api.nvim_buf_set_lines(0, last - 1, last, false, {})
  end

  if vim.bo.filetype == "" then
    vim.bo.filetype = "cpp"
  end

  -- Start where the solving actually happens.
  vim.fn.search "void solve()"
end, { desc = "Insert CP template" })

-- Git hunk preview. NvChad's gitsigns config only sets sign icons and no
-- `on_attach`, and gitsigns ships no default keymaps, so nothing was bound.
-- Press once to open the float, again to focus it (then `q` to close);
-- moving the cursor dismisses it on its own.
map("n", "<leader>gp", function()
  require("gitsigns").preview_hunk()
end, { desc = "Preview git hunk in float" })

-- Diagnostic mappings
map("n", "<leader>za", function()
  vim.diagnostic.open_float(nil, { focus = false, scope = "cursor" })
end, { desc = "Show full diagnostic error" })

map("n", "<leader>zc", function()
  local diagnostics = vim.diagnostic.get(0, { lnum = vim.fn.line(".") - 1 })
  if #diagnostics == 0 then
    print("No diagnostics on current line")
    return
  end
  local messages = {}
  for _, d in ipairs(diagnostics) do
    table.insert(messages, d.message)
  end
  local text = table.concat(messages, "\n")
  vim.fn.setreg("+", text)
  print("Diagnostic copied to clipboard")
end, { desc = "Copy diagnostic to clipboard" })
