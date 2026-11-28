local M = {}

local debounce_ms = 40
local watchers = {}
local buffer_dirs = {}
local notified = {}
local group = nil
local configured = false
local active = false

local function buffer_path(buf)
  if
    not vim.api.nvim_buf_is_valid(buf)
    or not vim.api.nvim_buf_is_loaded(buf)
    or vim.bo[buf].buftype ~= ""
  then
    return nil
  end

  local name = vim.api.nvim_buf_get_name(buf)
  if name == "" or name:match "^%a[%w+.-]*://" then
    return nil
  end

  local path = vim.fs.normalize(vim.fn.fnamemodify(name, ":p"))
  local stat = vim.uv.fs_stat(path)
  if stat and stat.type ~= "file" then
    return nil
  end

  return path
end

local function close_watch(watch)
  if watch.timer and not watch.timer:is_closing() then
    watch.timer:stop()
    watch.timer:close()
  end
  if watch.handle and not watch.handle:is_closing() then
    watch.handle:stop()
    watch.handle:close()
  end
end

local function unwatch_buffer(buf)
  local dir = buffer_dirs[buf]
  if not dir then
    return
  end

  buffer_dirs[buf] = nil
  notified[buf] = nil
  local watch = watchers[dir]
  if not watch then
    return
  end

  watch.buffers[buf] = nil
  if next(watch.buffers) == nil then
    close_watch(watch)
    watchers[dir] = nil
  end
end

local schedule_change
local watch_buffer

local function check_directory(watch)
  local buffers = vim.tbl_keys(watch.buffers)
  for _, buf in ipairs(buffers) do
    if not active then
      return
    end

    local path = buffer_path(buf)
    if not path then
      unwatch_buffer(buf)
    elseif watch.buffers[buf] ~= path then
      unwatch_buffer(buf)
      watch_buffer(buf)
    elseif not vim.bo[buf].modified then
      notified[buf] = nil
      vim.cmd("silent checktime " .. buf)
    elseif not notified[buf] then
      notified[buf] = true
      vim.notify(
        "File changed on disk; save or undo to reload: " .. path,
        vim.log.levels.WARN
      )
    end
  end
end

schedule_change = function(watch, dir)
  if watch.scheduled then
    return
  end

  watch.scheduled = true
  vim.schedule(function()
    watch.scheduled = false
    if not active or watchers[dir] ~= watch then
      return
    end

    if not watch.timer then
      watch.timer = vim.uv.new_timer()
      if not watch.timer then
        return
      end
    end

    watch.timer:start(debounce_ms, 0, function()
      vim.schedule(function()
        if active and watchers[dir] == watch then
          check_directory(watch)
        end
      end)
    end)
  end)
end

watch_buffer = function(buf)
  if not active then
    return
  end

  local path = buffer_path(buf)
  if not path then
    unwatch_buffer(buf)
    return
  end

  local dir = vim.fs.dirname(path)
  if buffer_dirs[buf] ~= dir then
    unwatch_buffer(buf)
  end

  local watch = watchers[dir]
  if not watch then
    local parent = vim.uv.fs_stat(dir)
    if not parent or parent.type ~= "directory" then
      return
    end

    watch = { buffers = {} }
    local handle = vim.uv.new_fs_event()
    if not handle then
      return
    end

    local ok = handle:start(dir, {}, function(err)
      if err or not active or watchers[dir] ~= watch then
        return
      end
      schedule_change(watch, dir)
    end)
    if not ok then
      handle:close()
      return
    end

    watch.handle = handle
    watchers[dir] = watch
  end

  buffer_dirs[buf] = dir
  if watch.buffers[buf] ~= path then
    watch.buffers[buf] = path
    notified[buf] = nil
  end
end

local function clear_notification(args)
  if
    vim.api.nvim_buf_is_valid(args.buf)
    and (args.event == "BufWritePost" or not vim.bo[args.buf].modified)
  then
    notified[args.buf] = nil
  end
end

local function shutdown()
  active = false
  for _, watch in pairs(watchers) do
    close_watch(watch)
  end
  watchers = {}
  buffer_dirs = {}
  notified = {}
  if group then
    vim.api.nvim_del_augroup_by_id(group)
    group = nil
  end
end

function M.setup()
  vim.opt.autoread = true
  if not configured then
    configured = true
    active = true
    group = vim.api.nvim_create_augroup("ExternalSync", { clear = true })

    vim.api.nvim_create_autocmd(
      { "BufAdd", "BufReadPost", "BufNewFile", "BufFilePost" },
      {
        group = group,
        callback = function(args)
          notified[args.buf] = nil
          watch_buffer(args.buf)
        end,
      }
    )
    vim.api.nvim_create_autocmd(
      { "BufDelete", "BufUnload", "BufWipeout" },
      {
        group = group,
        callback = function(args)
          unwatch_buffer(args.buf)
        end,
      }
    )
    vim.api.nvim_create_autocmd({ "BufWritePost", "BufModifiedSet" }, {
      group = group,
      callback = clear_notification,
    })
    vim.api.nvim_create_autocmd("VimLeavePre", {
      group = group,
      callback = shutdown,
    })
  end

  if not active then
    return
  end

  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    watch_buffer(buf)
  end
end

return M
