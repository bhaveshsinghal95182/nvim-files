-- C/C++ debugging on top of GDB's built-in DAP server (`gdb --interpreter=dap`,
-- available since GDB 14). Nothing extra to install: the MinGW gdb already on
-- PATH is the adapter, and it pretty-prints libstdc++ containers, which the
-- lldb-based adapters do not do for g++-built binaries.
--
-- Flow for a CP file: <leader>dd compiles the current buffer with -g -O0 into
-- ./output/<name>-debug.exe, points the program's stdin at a local input file
-- and stops at the first line of main.

local M = {}

-- Requiring this module is what pulls nvim-dap in, and nvim-dap's lazy.nvim
-- `config` hook requires this module straight back. Publishing M before the
-- requires below makes that re-entry a cheap no-op instead of a "loop or
-- previous error loading module" failure.
package.loaded["configs.dap"] = M

local dap = require "dap"
local dapui = require "dapui"

-- Label the <leader>d prefix in which-key (NvChad ships it, triggered by
-- pressing <leader> and pausing) so `<leader>d` reads as "Debug" instead of a
-- bare prefix - every bind below already carries a `desc`, which is what
-- shows up as the individual entries under it.
local has_wk, wk = pcall(require, "which-key")
if has_wk then
  wk.add { { "<leader>d", group = "Debug" } }
end

local is_win = vim.fn.has "win32" == 1

-- Flags for the debug build. -O0 keeps every variable observable (at -O2 gdb
-- reports "<optimized out>" for half of them) and _GLIBCXX_ASSERTIONS turns
-- out-of-range vector/string access into a clean abort instead of garbage.
M.compile_args = {
  "g++",
  "-std=c++23",
  "-g3",
  "-O0",
  "-Wall",
  "-Wextra",
  "-DLOCAL",
  "-D_GLIBCXX_ASSERTIONS",
  "-fdiagnostics-color=never",
}

local function notify(msg, level)
  vim.notify(msg, level or vim.log.levels.INFO, { title = "C++ debugger" })
end

-- The buffer the last debug session was started from. Keeps <F5> working even
-- when the cursor is parked in a dap-ui window at the time.
local target_buf = nil

local function resolve_buf()
  local buf = vim.api.nvim_get_current_buf()
  local ft = vim.bo[buf].filetype
  if ft == "cpp" or ft == "c" then
    target_buf = buf
    return buf
  end
  if target_buf and vim.api.nvim_buf_is_valid(target_buf) then
    return target_buf
  end
  return nil
end

local function paths(buf)
  local src = vim.api.nvim_buf_get_name(buf)
  if src == "" then
    return nil
  end
  local dir = vim.fs.dirname(src)
  local stem = vim.fn.fnamemodify(src, ":t:r")
  local out = dir .. "/output"
  return {
    src = src,
    dir = dir,
    stem = stem,
    out = out,
    exe = string.format("%s/%s-debug%s", out, stem, is_win and ".exe" or ""),
    -- Always the same, predictable file - no auto-detection of CompetiTest
    -- testcases or similar, so it's never ambiguous which file <leader>dp /
    -- <leader>di and the debugger itself are reading.
    stdin = dir .. "/input.txt",
  }
end

M.paths = paths

-- Compile for debugging, asynchronously. Calls back with the executable path,
-- or dap.ABORT after sending the compiler errors to the quickfix list.
--
-- This MUST be non-blocking. A blocking wait() here freezes the whole libuv
-- loop for the several seconds bits/stdc++.h takes at -O0 -g3, which starves
-- nvim-dap's own initialize handshake with gdb (it's read off the same loop)
-- and trips its "Debug adapter didn't respond" watchdog as soon as the block
-- ends, even though gdb itself was fine the whole time.
local function build(p, callback)
  vim.fn.mkdir(p.out, "p")

  local cmd = vim.deepcopy(M.compile_args)
  vim.list_extend(cmd, { p.src, "-o", p.exe })

  -- bits/stdc++.h costs a few seconds at -O0 -g3; say what is happening
  -- instead of looking frozen.
  local msg = "Compiling "
    .. vim.fn.fnamemodify(p.src, ":t")
    .. " for debugging..."
  vim.api.nvim_echo({ { msg, "Comment" } }, false, {})

  vim.system(cmd, { text = true, cwd = p.dir }, function(res)
    vim.schedule(function()
      vim.api.nvim_echo({ { "" } }, false, {})
      local output = (res.stdout or "") .. (res.stderr or "")

      if res.code ~= 0 then
        vim.fn.setqflist({}, " ", {
          title = "g++ (debug build)",
          lines = vim.split(vim.trim(output), "\n", { trimempty = true }),
        })
        vim.cmd "botright copen"
        notify("Debug build failed - see quickfix", vim.log.levels.ERROR)
        callback(dap.ABORT)
        return
      end

      if vim.trim(output) ~= "" then
        -- Warnings only; the build succeeded, so stay out of the way.
        vim.fn.setqflist({}, " ", {
          title = "g++ (debug build warnings)",
          lines = vim.split(vim.trim(output), "\n", { trimempty = true }),
        })
      end

      callback(p.exe)
    end)
  end)
end

-- gdb's launch request calls inferior.clear_env() when `env` is present, so the
-- child would lose PATH and fail to load libstdc++-6.dll. Pass the whole
-- environment through and add CP_INPUT on top.
local function debug_env(p)
  local env = vim.fn.environ()
  env.CP_INPUT = p.stdin
  env.LOCAL = "1"
  return env
end

dap.adapters.gdb = {
  type = "executable",
  command = "gdb",
  args = { "-q", "--interpreter=dap" },
}

local cpp_config = {
  {
    name = "Build & debug current file",
    type = "gdb",
    request = "launch",

    -- Returning a suspended coroutine here is nvim-dap's documented escape
    -- hatch for a config field that needs to do async work: it resumes the
    -- coroutine it's given (dap_run_co) with the result once build() calls
    -- back, instead of blocking the caller until compilation finishes.
    program = function()
      return coroutine.create(function(dap_run_co)
        local buf = resolve_buf()
        if not buf then
          notify("Open a C/C++ file first", vim.log.levels.ERROR)
          coroutine.resume(dap_run_co, dap.ABORT)
          return
        end

        local p = paths(buf)
        if not p then
          notify("Save the buffer to a file first", vim.log.levels.ERROR)
          coroutine.resume(dap_run_co, dap.ABORT)
          return
        end

        vim.api.nvim_buf_call(buf, function()
          vim.cmd "silent! update"
        end)

        if not vim.uv.fs_stat(p.stdin) then
          -- Debugging a program blocked on cin with no input looks like a
          -- hang, so always give it something to read.
          vim.fn.writefile({}, p.stdin)
          notify(
            "Created "
              .. vim.fn.fnamemodify(p.stdin, ":t")
              .. " - fill it in with <leader>di or <leader>dp"
          )
        end

        build(p, function(result)
          coroutine.resume(dap_run_co, result)
        end)
      end)
    end,

    cwd = function()
      local buf = resolve_buf()
      local p = buf and paths(buf)
      return p and p.dir or vim.fn.getcwd()
    end,

    env = function()
      local buf = resolve_buf()
      local p = buf and paths(buf)
      return p and debug_env(p) or vim.fn.environ()
    end,

    -- Land on the first line of main instead of running straight to the first
    -- breakpoint, so stepping works without setting one.
    stopAtBeginningOfMainSubprogram = true,
  },
}

dap.configurations.cpp = cpp_config
dap.configurations.c = cpp_config

--- Start a session, or resume the running one.
function M.continue()
  if dap.session() then
    dap.continue()
  elseif vim.bo.filetype == "java" then
    -- nvim-jdtls registers the adapter and a provider that lists the
    -- project's main classes (see configs/jdtls.lua); nothing to build here.
    dap.continue()
  else
    local buf = resolve_buf()
    if not buf then
      notify("Open a C/C++ file to debug", vim.log.levels.WARN)
      return
    end
    dap.run(cpp_config[1])
  end
end

-- nvim-dap runs its own stackTrace request right after every `stopped` event
-- to populate frame info; terminating in that narrow window races it and gdb
-- surfaces a Python traceback ("NoneType has no attribute 'global_num'")
-- instead of a clean shutdown. Track when the last stop landed so M.stop can
-- give that in-flight request a moment, but only in that window - not on
-- every terminate.
local last_stop_ts = 0
dap.listeners.after.event_stopped["configs.dap"] = function()
  last_stop_ts = vim.uv.now()
end

--- Stop the session and tear the UI down.
function M.stop()
  if dap.session() and (vim.uv.now() - last_stop_ts) < 250 then
    vim.wait(250, function()
      local s = dap.session()
      return s == nil or s.stopped_thread_id ~= nil
    end, 10)
  end
  dap.terminate()
  dap.close()
  dapui.close()
end

--- Open the file the debugged program reads stdin from.
function M.edit_stdin()
  local buf = resolve_buf()
  local p = buf and paths(buf)
  if not p then
    notify("Open a C/C++ file first", vim.log.levels.WARN)
    return
  end
  if not vim.uv.fs_stat(p.stdin) then
    vim.fn.writefile({}, p.stdin)
  end
  vim.cmd("vsplit " .. vim.fn.fnameescape(p.stdin))
end

--- Overwrite the stdin file with whatever is on the system clipboard - the
--- same "copy the sample input off Codeforces, paste, run" flow as pasting
--- into a terminal, minus opening a buffer and clearing it by hand.
function M.paste_stdin()
  local buf = resolve_buf()
  local p = buf and paths(buf)
  if not p then
    notify("Open a C/C++ file first", vim.log.levels.WARN)
    return
  end

  local content = vim.fn.getreg "+"
  if content == "" then
    notify("Clipboard is empty", vim.log.levels.WARN)
    return
  end

  -- Browsers copy CRLF; writefile would keep it verbatim and cin still
  -- parses that fine, but stripping it keeps the file consistent with
  -- everything else here. Drop one trailing blank line so a copy that ends
  -- with a newline doesn't turn into an extra empty last line.
  local lines = vim.split(content:gsub("\r\n", "\n"), "\n")
  if lines[#lines] == "" then
    table.remove(lines)
  end

  vim.fn.writefile(lines, p.stdin)

  -- Refresh the file in-place if it's already open, instead of leaving that
  -- buffer showing stale content.
  local stdin_buf = vim.fn.bufnr(p.stdin)
  if stdin_buf ~= -1 and vim.api.nvim_buf_is_loaded(stdin_buf) then
    vim.api.nvim_buf_call(stdin_buf, function()
      vim.cmd "checktime"
    end)
  end

  -- gdb reads this file once, at launch (via freopen), so a session already
  -- sitting at a breakpoint won't see the update until it's restarted.
  local suffix = dap.session() and " (restart the session to use it)" or ""
  notify(
    string.format(
      "Pasted %d line%s into %s%s",
      #lines,
      #lines == 1 and "" or "s",
      vim.fn.fnamemodify(p.stdin, ":t"),
      suffix
    )
  )
end

-- UI ------------------------------------------------------------------------

dapui.setup {
  layouts = {
    {
      position = "left",
      size = 42,
      elements = {
        { id = "scopes", size = 0.45 },
        { id = "watches", size = 0.25 },
        { id = "stacks", size = 0.2 },
        { id = "breakpoints", size = 0.1 },
      },
    },
    {
      position = "bottom",
      size = 10,
      elements = {
        { id = "repl", size = 0.5 },
        { id = "console", size = 0.5 },
      },
    },
  },
  controls = { enabled = true, element = "repl" },
  floating = { border = "rounded" },
}

dap.listeners.after.event_initialized["dapui"] = function()
  dapui.open()
end
dap.listeners.before.event_terminated["dapui"] = function()
  dapui.close()
end
dap.listeners.before.event_exited["dapui"] = function()
  dapui.close()
end

-- Written as codepoint escapes on purpose: nvim-dap tracks breakpoints through
-- placed signs, and a sign defined with an empty `text` is silently dropped -
-- breakpoints would then never reach the debugger.
local signs = {
  DapBreakpoint = { text = "\u{25CF}", texthl = "DiagnosticError" }, -- ●
  DapBreakpointCondition = { text = "\u{25C6}", texthl = "DiagnosticWarn" }, -- ◆
  DapLogPoint = { text = "\u{25A0}", texthl = "DiagnosticInfo" }, -- ■
  DapBreakpointRejected = { text = "\u{25CB}", texthl = "DiagnosticHint" }, -- ○
  DapStopped = {
    text = "\u{25B6}", -- ▶
    texthl = "DiagnosticOk",
    linehl = "DapStoppedLine",
    numhl = "DapStoppedLine",
  },
}

local function apply_signs()
  vim.api.nvim_set_hl(0, "DapStoppedLine", { link = "Visual", default = true })
  for name, opts in pairs(signs) do
    vim.fn.sign_define(name, opts)
  end
end

apply_signs()

-- base46 rebuilds highlights on colorscheme switches; re-link ours after.
vim.api.nvim_create_autocmd("ColorScheme", {
  group = vim.api.nvim_create_augroup("dap_highlights", { clear = true }),
  callback = apply_signs,
})

return M
