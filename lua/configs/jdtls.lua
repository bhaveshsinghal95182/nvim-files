-- Java via nvim-jdtls instead of a plain vim.lsp.enable("jdtls"): it adds the
-- jdtls-specific bits the generic client can't do - organize imports,
-- extract variable/method refactors, and launching/debugging main classes and
-- JUnit tests through nvim-dap.
--
-- Everything comes from Mason (`:MasonInstallAll` picks them up from
-- chadrc.lua): jdtls itself, java-debug-adapter and java-test.
--
-- NvChad's lazy.nvim spec disables the runtime "ftplugin" loader, so this
-- can't live in ftplugin/java.lua - a FileType autocmd starts the client
-- instead.

local M = {}

local jdtls = require "jdtls"
local nvlsp = require "nvchad.configs.lspconfig"

local mason = vim.fn.stdpath "data" .. "/mason"

-- Projects are recognised by their build files; anything else (a folder of
-- loose practice .java files) gets the file's own directory as root, which
-- jdtls treats as an "invisible project" with full completion and
-- diagnostics, not just syntax errors.
local root_markers = {
  "mvnw",
  "gradlew",
  "pom.xml",
  "build.gradle",
  "build.gradle.kts",
  "settings.gradle",
  "settings.gradle.kts",
  ".git",
}

-- jdtls/java-test ship their jars under versioned names; collect whatever
-- Mason installed.
local function bundles()
  local jars = vim.fn.glob(
    mason
      .. "/packages/java-debug-adapter/extension/server/com.microsoft.java.debug.plugin-*.jar",
    true,
    true
  )
  local test_jars = vim.fn.glob(
    mason .. "/packages/java-test/extension/server/*.jar",
    true,
    true
  )
  for _, jar in ipairs(test_jars) do
    -- These two are runtime deps of the tests themselves, not jdtls plugins;
    -- loading them as bundles makes jdtls fail to start them.
    local name = vim.fn.fnamemodify(jar, ":t")
    if
      not name:match "^com%.microsoft%.java%.test%.runner%-jar%-with%-dependencies"
      and not name:match "^jacocoagent"
    then
      table.insert(jars, jar)
    end
  end
  return jars
end

local function on_attach(client, bufnr)
  -- NvChad's LspAttach autocmd already adds gd/gD/<leader>ra etc.; these are
  -- the Java-only extras. `<leader>j` is otherwise unused.
  local function map(mode, lhs, rhs, desc)
    vim.keymap.set(mode, lhs, rhs, { buffer = bufnr, desc = "Java: " .. desc })
  end

  map("n", "<leader>jo", jdtls.organize_imports, "organize imports")
  map("n", "<leader>jv", jdtls.extract_variable, "extract variable")
  map("v", "<leader>jv", function()
    jdtls.extract_variable(true)
  end, "extract variable")
  map("n", "<leader>jc", jdtls.extract_constant, "extract constant")
  map("v", "<leader>jc", function()
    jdtls.extract_constant(true)
  end, "extract constant")
  map("v", "<leader>jm", function()
    jdtls.extract_method(true)
  end, "extract method")
  map("n", "<leader>jt", jdtls.test_nearest_method, "debug nearest test")
  map("n", "<leader>jT", jdtls.test_class, "debug test class")
  map("n", "<leader>ju", "<cmd>JdtUpdateConfig<cr>", "reload build config")

  -- Registers the java-debug adapter and a configuration provider, so
  -- <F5>/<leader>dd offers every main class in the project. The program
  -- runs in dap-ui's console pane so Scanner/System.in input can be typed.
  jdtls.setup_dap {
    hotcodereplace = "auto",
    config_overrides = { console = "integratedTerminal" },
  }
end

local function config_for(bufnr)
  local fname = vim.api.nvim_buf_get_name(bufnr)
  local root = vim.fs.root(bufnr, root_markers) or vim.fs.dirname(fname)

  -- One jdtls workspace (index, build output) per project root.
  local workspace = vim.fn.stdpath "cache"
    .. "/jdtls/workspace/"
    .. root:gsub("[/\\:]", "%%")

  local cmd = {
    "jdtls",
    "--jvm-arg=-javaagent:" .. mason .. "/packages/jdtls/lombok.jar",
    "-data",
    workspace,
  }

  return {
    name = "jdtls",
    cmd = cmd,
    root_dir = root,
    on_attach = on_attach,
    on_init = nvlsp.on_init,
    capabilities = nvlsp.capabilities,
    settings = {
      java = {
        signatureHelp = { enabled = true },
        contentProvider = { preferred = "fernflower" }, -- decompile library classes on gd
        completion = {
          favoriteStaticMembers = {
            "org.junit.jupiter.api.Assertions.*",
            "org.junit.Assert.*",
            "org.mockito.Mockito.*",
            "java.util.Objects.requireNonNull",
          },
        },
        sources = {
          organizeImports = { starThreshold = 9999, staticStarThreshold = 9999 },
        },
        inlayHints = { parameterNames = { enabled = "all" } },
      },
    },
    init_options = {
      bundles = bundles(),
      extendedClientCapabilities = jdtls.extendedClientCapabilities,
    },
  }
end

function M.attach(bufnr)
  bufnr = bufnr or vim.api.nvim_get_current_buf()
  if vim.api.nvim_buf_get_name(bufnr) == "" then
    return
  end
  -- jdt:// buffers (decompiled library classes) belong to the client that
  -- opened them; nvim-jdtls handles those itself.
  if vim.api.nvim_buf_get_name(bufnr):match "^jdt://" then
    return
  end
  jdtls.start_or_attach(config_for(bufnr), nil, { bufnr = bufnr })
end

vim.api.nvim_create_autocmd("FileType", {
  group = vim.api.nvim_create_augroup("jdtls_attach", { clear = true }),
  pattern = "java",
  callback = function(args)
    M.attach(args.buf)
  end,
})

-- The plugin is lazy-loaded on `ft = "java"`, so the buffer that triggered
-- the load already fired its FileType event before the autocmd above existed.
for _, buf in ipairs(vim.api.nvim_list_bufs()) do
  if vim.api.nvim_buf_is_loaded(buf) and vim.bo[buf].filetype == "java" then
    M.attach(buf)
  end
end

return M
