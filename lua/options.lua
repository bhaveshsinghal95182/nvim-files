require "nvchad.options"

-- add yours here!

local o = vim.o
o.cursorlineopt = "both" -- to enable cursorline!
o.number = true
o.relativenumber = true
o.hlsearch = false
o.foldcolumn = "0"
o.foldlevel = 99
o.foldlevelstart = 99
o.foldenable = true
o.sessionoptions =
  "blank,buffers,curdir,folds,help,tabpages,winsize,winpos,localoptions"

vim.opt.wrap = true
vim.opt.linebreak = true
vim.opt.breakindent = true
