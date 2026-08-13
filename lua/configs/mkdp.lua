-- Generate markdown-preview.nvim stylesheets from the active Neovim colorscheme.
--
-- g:mkdp_markdown_css / g:mkdp_highlight_css *replace* the plugin's own
-- /_static/markdown.css and /_static/highlight.css, so we copy the shipped
-- defaults and append a theme block instead of writing a stylesheet from
-- scratch. Both files are almost entirely CSS-variable driven, so the appended
-- block is mostly variable redefinitions.

local M = {}

-- Neovim resolves @markup.heading.N.markdown down to @markup.heading, so every
-- heading level is one colour unless a plugin like render-markdown overrides it.
-- Set this to true for base46's per-level accents (red -> orange -> ... -> purple).
M.rainbow_headings = false

local out_dir = vim.fn.stdpath "cache" .. "/mkdp"

-- First highlight group in `names` that defines `attr` ("fg" or "bg"), as #rrggbb.
local function hl(names, attr, fallback)
  for _, name in ipairs(type(names) == "table" and names or { names }) do
    local ok, group = pcall(vim.api.nvim_get_hl, 0, { name = name, link = false })
    if ok and group and group[attr] then
      return string.format("#%06x", group[attr])
    end
  end
  return fallback
end

-- base46 palette, for UI shades that have no sensible highlight-group source.
local function palette()
  local ok, base46 = pcall(require, "base46")
  if not ok then
    return {}
  end
  local got, colors = pcall(base46.get_theme_tb, "base_30")
  return got and colors or {}
end

-- Blend `color` toward `bg`. Diff groups often define only a fg, and using a
-- fg colour as a background gives unreadable full-saturation blocks.
local function tint(color, bg, strength)
  local ok, colors = pcall(require, "base46.colors")
  if ok and color and bg then
    return colors.mix(color, bg, strength or 85)
  end
  return bg
end

local function read_default(name)
  local found = vim.api.nvim_get_runtime_file("app/_static/" .. name, false)[1]
  return found and table.concat(vim.fn.readfile(found), "\n") or ""
end

-- Emit the same variable block for :root and both data-theme values. The page's
-- own light/dark toggle then can't drift away from the Neovim palette.
local function scoped(vars)
  local body = {}
  for name, value in pairs(vars) do
    table.insert(body, string.format("  %s: %s;", name, value))
  end
  table.sort(body)
  body = table.concat(body, "\n")

  local out = {}
  for _, sel in ipairs { ":root", '[data-theme="dark"]', '[data-theme="light"]' } do
    table.insert(out, sel .. " {\n" .. body .. "\n}")
  end
  return table.concat(out, "\n")
end

local function markdown_css(c)
  local fg = hl("Normal", "fg", c.white or "#c7b89d")
  local bg = hl("Normal", "bg", c.black or "#1e2122")
  local comment = hl("Comment", "fg", c.grey_fg or "#575a5b")
  local link = hl({ "@markup.link.label.markdown_inline", "Directory" }, "fg", c.blue)
  local code_bg = hl({ "@markup.raw.markdown_inline", "CursorLine" }, "bg", c.black2 or bg)

  local vars = {
    -- markdown.css
    ["--color-text-primary"] = fg,
    ["--color-text-tertiary"] = comment,
    ["--color-text-link"] = link,
    ["--color-bg-primary"] = bg,
    ["--color-bg-secondary"] = c.darker_black or bg,
    ["--color-bg-tertiary"] = code_bg,
    ["--color-border-primary"] = c.one_bg3 or comment,
    ["--color-border-secondary"] = c.line or c.one_bg2 or comment,
    ["--color-border-tertiary"] = c.grey or comment,
    ["--color-kbd-foreground"] = fg,
    ["--color-markdown-blockquote-border"] = c.grey or comment,
    ["--color-markdown-table-border"] = c.one_bg3 or comment,
    ["--color-markdown-table-tr-border"] = c.one_bg2 or comment,
    ["--color-markdown-code-bg"] = code_bg,
    -- page.css: markdown.css is linked after it, so these land on the page chrome
    ["--foreground-color"] = fg,
    ["--background-color"] = c.statusline_bg or c.black2 or bg,
    ["--border-color"] = c.one_bg3 or comment,
    -- the document sits on this as a sheet on a darker desk
    ["--secondary-background-color"] = c.darker_black or bg,
  }

  local accents = { c.red, c.orange, c.yellow, c.green, c.blue, c.purple }
  local headings = {}
  for i = 1, 6 do
    local color = accents[i] or fg
    if not M.rainbow_headings then
      color = hl({
        "@markup.heading." .. i .. ".markdown",
        "@markup.heading." .. i,
        "markdownH" .. i,
        "Title",
      }, "fg", color)
    end
    table.insert(
      headings,
      string.format(".markdown-body h%d { color: %s; }", i, color)
    )
  end

  return table.concat({
    read_default "markdown.css",
    "",
    "/* ==== generated from the active Neovim colorscheme ==== */",
    scoped(vars),
    table.concat(headings, "\n"),
    string.format(".markdown-body { background-color: %s; }", bg),
    string.format(
      ".markdown-body strong { color: %s; }",
      hl({ "@markup.strong", "Bold" }, "fg", fg)
    ),
    string.format(
      ".markdown-body em { color: %s; }",
      hl({ "@markup.italic", "Italic" }, "fg", fg)
    ),
    string.format(
      ".markdown-body code { background-color: %s; border-radius: 3px; padding: 0.2em 0.4em; }",
      code_bg
    ),
    -- task-list checkboxes are <input>s, which don't inherit the palette
    string.format(".task-list-item input { accent-color: %s; }", link),
  }, "\n")
end

local function highlight_css(c)
  local fg = hl("Normal", "fg", c.white or "#c7b89d")
  local code_bg = hl({ "@markup.raw.markdown_inline", "CursorLine" }, "bg", c.black2)

  -- hljs class -> Neovim highlight groups, most specific first
  local map = {
    { ".hljs-comment, .hljs-quote", { "@comment", "Comment" }, c.grey_fg, "italic" },
    { ".hljs-keyword, .hljs-selector-tag, .hljs-subst", { "@keyword", "Keyword" }, c.purple },
    {
      ".hljs-number, .hljs-literal, .hljs-variable, .hljs-template-variable, .hljs-tag .hljs-attr",
      { "@number", "Number" },
      c.orange,
    },
    { ".hljs-string, .hljs-doctag", { "@string", "String" }, c.green },
    { ".hljs-title, .hljs-section, .hljs-selector-id", { "@function", "Function" }, c.blue },
    { ".hljs-type, .hljs-class .hljs-title", { "@type", "Type" }, c.yellow },
    { ".hljs-tag, .hljs-name, .hljs-attribute", { "@tag", "Identifier" }, c.red },
    { ".hljs-regexp, .hljs-link", { "@string.regexp", "Special" }, c.cyan },
    { ".hljs-symbol, .hljs-bullet", { "@constant", "Constant" }, c.baby_pink },
    { ".hljs-built_in, .hljs-builtin-name", { "@function.builtin", "Special" }, c.teal },
    { ".hljs-meta", { "@keyword.directive", "PreProc" }, c.sun },
  }

  local rules = {
    string.format(".hljs { color: %s; background: %s; }", fg, code_bg),
  }
  for _, entry in ipairs(map) do
    local selector, groups, fallback, style = entry[1], entry[2], entry[3], entry[4]
    local decl = string.format("color: %s;", hl(groups, "fg", fallback or fg))
    if style == "italic" then
      decl = decl .. " font-style: italic;"
    end
    table.insert(rules, string.format("%s { %s }", selector, decl))
  end

  -- diff backgrounds inside fenced blocks
  table.insert(
    rules,
    string.format(
      ".hljs-addition { background: %s; }",
      hl({ "DiffAdd", "DiffAdded" }, "bg", tint(c.vibrant_green or c.green, code_bg))
    )
  )
  table.insert(
    rules,
    string.format(
      ".hljs-deletion { background: %s; }",
      hl({ "DiffDelete", "DiffRemoved" }, "bg", tint(c.red, code_bg))
    )
  )

  return table.concat({
    read_default "highlight.css",
    "",
    "/* ==== generated from the active Neovim colorscheme ==== */",
    scoped { ["--color-text-primary"] = fg },
    table.concat(rules, "\n"),
  }, "\n")
end

-- Regenerate both stylesheets and point markdown-preview at them.
function M.generate()
  local c = palette()
  vim.fn.mkdir(out_dir, "p")

  local md = out_dir .. "/markdown.css"
  local hi = out_dir .. "/highlight.css"
  vim.fn.writefile(vim.split(markdown_css(c), "\n"), md)
  vim.fn.writefile(vim.split(highlight_css(c), "\n"), hi)

  -- server.js re-reads these vars per request, so a rebuild + browser reload is
  -- enough to pick up a colorscheme change.
  vim.g.mkdp_markdown_css = md
  vim.g.mkdp_highlight_css = hi

  local ok, base46 = pcall(require, "base46")
  local dark = true
  if ok then
    local got, theme = pcall(base46.get_theme_tb, "type")
    if got and theme then
      dark = theme ~= "light"
    end
  end
  vim.g.mkdp_theme = dark and "dark" or "light"

  return md, hi
end

function M.setup()
  M.generate()
  vim.api.nvim_create_autocmd("ColorScheme", {
    group = vim.api.nvim_create_augroup("MkdpTheme", { clear = true }),
    desc = "Rebuild markdown-preview CSS from the new colorscheme",
    callback = function()
      M.generate()
    end,
  })
end

return M
