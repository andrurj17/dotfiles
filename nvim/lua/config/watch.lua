-- See what Claude is doing, from inside Neovim:
--   * lines that change on disk light up for a few seconds
--   * "follow" mode opens each file as it changes and jumps to the change
--   * the status bar shows how many Claude sessions are working or waiting for you
local M = { following = false, sessions = {} }

local ns = vim.api.nvim_create_namespace("claude_watch")
local group = vim.api.nvim_create_augroup("claude_watch", { clear = true })
local HOLD, STEPS, STEP_MS = 3500, 6, 90 -- how long lines stay lit, then how they fade
local MAX_LINES = 20000

---------------------------------------------------------------- Lighting up changed lines

local text = {} -- last known contents of each open file
local previous = {} -- and what they were before the last reload

local function lines_of(buf)
  return vim.api.nvim_buf_get_lines(buf, 0, -1, false)
end

local function set_colors()
  local add = vim.api.nvim_get_hl(0, { name = "GitSignsAdd", link = false }).fg or 0xa6e3a1
  local base = vim.api.nvim_get_hl(0, { name = "Normal", link = false }).bg or 0x1e1e2e
  local function mix(amount)
    local color = 0
    for shift = 16, 0, -8 do
      local a = bit.band(bit.rshift(add, shift), 255)
      local b = bit.band(bit.rshift(base, shift), 255)
      color = color + bit.lshift(math.floor(b + (a - b) * amount), shift)
    end
    return color
  end
  for step = 1, STEPS do
    vim.api.nvim_set_hl(0, "ClaudeEdit" .. step, { bg = mix(0.32 * (1 - (step - 1) / STEPS)) })
  end
end

-- Lights up the lines of "buf" that aren't in "old". Returns the first line of the last change.
local function light_up(buf, old)
  local new = lines_of(buf)
  if #new > MAX_LINES or #old > MAX_LINES then
    return
  end
  local hunks = vim.text.diff(table.concat(old, "\n") .. "\n", table.concat(new, "\n") .. "\n", { result_type = "indices" })
  local ranges, target = {}, nil
  for _, h in ipairs(hunks) do
    target = math.max(h[3], 1)
    if h[4] > 0 then
      ranges[#ranges + 1] = { h[3] - 1, h[3] - 1 + h[4] }
    end
  end
  local marks = {}
  local function paint(step)
    if not vim.api.nvim_buf_is_valid(buf) then
      return
    end
    for i, r in ipairs(ranges) do
      local from, to = r[1], r[2]
      if marks[i] then -- follow the lines if text above them moved
        local m = vim.api.nvim_buf_get_extmark_by_id(buf, ns, marks[i], { details = true })
        if not m[1] then
          goto continue
        end
        from, to = m[1], m[3].end_row
      end
      if step > STEPS then
        pcall(vim.api.nvim_buf_del_extmark, buf, ns, marks[i])
      else
        marks[i] = vim.api.nvim_buf_set_extmark(buf, ns, from, 0, {
          id = marks[i],
          end_row = math.min(to, vim.api.nvim_buf_line_count(buf)),
          hl_group = "ClaudeEdit" .. step,
          hl_eol = true,
          priority = 90,
          strict = false,
        })
      end
      ::continue::
    end
    if step <= STEPS then
      vim.defer_fn(function()
        paint(step + 1)
      end, step == 1 and HOLD or STEP_MS)
    end
  end
  if #ranges > 0 then
    paint(1)
  end
  return target
end

---------------------------------------------------------------- Following

local timer, seen, last_key, busy = nil, {}, 0, false

local function signature(path)
  local s = vim.uv.fs_stat(path)
  return s and s.type == "file" and ("%d.%d.%d"):format(s.mtime.sec, s.mtime.nsec, s.size) or nil
end

local function git(root, args, done)
  vim.system(vim.list_extend({ "git", "--no-optional-locks", "-C", root }, args), { text = true }, vim.schedule_wrap(done))
end

-- A normal file window that's safe to use, starting with the current one.
local function file_window()
  for _, win in ipairs({ vim.api.nvim_get_current_win(), unpack(vim.api.nvim_tabpage_list_wins(0)) }) do
    local buf = vim.api.nvim_win_get_buf(win)
    local ft = vim.bo[buf].filetype
    if vim.api.nvim_win_get_config(win).relative == "" and not vim.wo[win].diff then
      if (vim.bo[buf].buftype == "" or ft == "snacks_dashboard") and not vim.bo[buf].modified then
        return win
      end
    end
  end
end

local function show(root, path)
  local win = file_window()
  if not win then
    return
  end
  local buf = vim.fn.bufnr(path)
  local function go(line)
    if line and vim.api.nvim_win_is_valid(win) then
      local last = vim.api.nvim_buf_line_count(vim.api.nvim_win_get_buf(win))
      pcall(vim.api.nvim_win_set_cursor, win, { math.min(line, last), 0 })
      vim.api.nvim_win_call(win, function()
        vim.cmd("normal! zz")
      end)
    end
  end
  if buf ~= -1 and vim.api.nvim_buf_is_loaded(buf) then
    if vim.bo[buf].modified then
      return
    end
    vim.api.nvim_win_set_buf(win, buf)
    vim.cmd("silent! checktime " .. buf) -- in case it hasn't reloaded by itself yet
    vim.schedule(function()
      if previous[buf] then
        vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
        go(light_up(buf, previous[buf]))
      end
    end)
  else
    git(root, { "show", "HEAD:./" .. path:sub(#root + 2) }, function(out)
      if not M.following or not vim.api.nvim_win_is_valid(win) then
        return
      end
      vim.api.nvim_win_call(win, function()
        vim.cmd("silent! edit " .. vim.fn.fnameescape(path))
      end)
      local before = out.code == 0 and vim.split(out.stdout:gsub("\n$", ""), "\n") or {}
      go(light_up(vim.api.nvim_win_get_buf(win), before))
    end)
  end
end

local function look(root, first)
  if busy then
    return
  end
  busy = true
  git(root, { "status", "--porcelain", "-z", "--untracked-files=all", "--no-renames" }, function(out)
    busy = false
    if out.code ~= 0 or not M.following then
      return
    end
    local now, newest, newest_time = {}, nil, -1
    for entry in vim.gsplit(out.stdout, "\0", { trimempty = true }) do
      local path = root .. "/" .. entry:sub(4)
      now[path] = signature(path)
      if now[path] and now[path] ~= seen[path] and not first then
        local s = vim.uv.fs_stat(path)
        local time = s and s.mtime.sec + s.mtime.nsec / 1e9 or 0
        if time > newest_time then
          newest, newest_time = path, time
        end
      end
    end
    -- Don't move the view while you're typing, moving around or have unsaved edits. It catches up afterwards.
    local idle = vim.uv.now() - last_key > 2500 and vim.api.nvim_get_mode().mode == "n"
    if newest and not (idle and file_window()) then
      return
    end
    seen = now
    if newest then
      show(root, newest)
    end
  end)
end

function M.toggle()
  if M.following then
    M.following = false
    timer:stop()
    timer:close()
    timer = nil
    return vim.notify("Stopped following", vim.log.levels.INFO, { title = "Claude" })
  end
  local root = vim.fs.root(vim.fn.getcwd(), ".git")
  if not root then
    return vim.notify("Pick a repo first, with Space r p", vim.log.levels.WARN, { title = "Claude" })
  end
  M.following, seen, busy = true, {}, false
  look(root, true)
  timer = assert(vim.uv.new_timer())
  timer:start(1000, 1000, vim.schedule_wrap(function()
    if M.following then
      look(root, false)
    end
  end))
  vim.notify("Following changes in " .. vim.fs.basename(root), vim.log.levels.INFO, { title = "Claude" })
end

---------------------------------------------------------------- Claude sessions

local before = {} -- session id -> last status
local asking, failures = false, 0

local function read_sessions()
  if asking or failures >= 3 then -- give up if this Claude Code can't list sessions
    return
  end
  asking = true
  pcall(vim.system, { "claude", "agents", "--json" }, { text = true, timeout = 8000 }, function(out)
    local parsed, list = pcall(vim.json.decode, out.stdout or "", { luanil = { object = true } })
    asking = false
    if out.code ~= 0 or not parsed or type(list) ~= "table" then
      failures, list = failures + 1, {}
    else
      failures = 0
    end
    vim.schedule(function()
      local now = {}
      M.sessions = vim.tbl_filter(function(s)
        return type(s) == "table" and s.status ~= nil
      end, list)
      for _, s in ipairs(M.sessions) do
        local id = tostring(s.sessionId or s.pid)
        now[id] = s.status
        local where = vim.fs.basename(s.cwd or "")
        if before[id] == "busy" and s.status == "waiting" then
          vim.notify(where .. " needs you: " .. (s.waitingFor or "input"), vim.log.levels.WARN, { title = "Claude" })
        elseif before[id] == "busy" and s.status == "idle" then
          vim.notify(where .. " has finished", vim.log.levels.INFO, { title = "Claude" })
        end
      end
      before = now
      vim.cmd.redrawstatus()
    end)
  end)
end

local function count(status)
  return #vim.tbl_filter(function(s)
    return s.status == status
  end, M.sessions)
end

-- For the status bar
function M.status()
  local parts = {}
  local waiting, working = count("waiting"), count("busy")
  if waiting > 0 then
    parts[#parts + 1] = "󰂞 " .. waiting .. " waiting"
  end
  if working > 0 then
    parts[#parts + 1] = "󱙺 " .. working .. " working"
  end
  if M.following then
    parts[#parts + 1] = "󰈈 following"
  end
  return table.concat(parts, "  ")
end

function M.color()
  return { fg = Snacks.util.color(count("waiting") > 0 and "DiagnosticWarn" or "Special") }
end

function M.list()
  local order = { waiting = 1, busy = 2, idle = 3 }
  local label = { waiting = "waiting", busy = "working", idle = "idle" }
  local color = { waiting = "DiagnosticWarn", busy = "DiagnosticOk", idle = "Comment" }
  local items = {}
  for _, s in ipairs(M.sessions) do
    local where = vim.fn.fnamemodify(s.cwd or "?", ":~")
    items[#items + 1] = { text = (s.name or "") .. " " .. where, where = where, session = s }
  end
  if #items == 0 then
    return vim.notify("No Claude sessions running", vim.log.levels.INFO, { title = "Claude" })
  end
  table.sort(items, function(a, b)
    return (order[a.session.status] or 9) < (order[b.session.status] or 9)
  end)
  Snacks.picker.pick({
    title = "Claude sessions",
    items = items,
    layout = { preset = "select" },
    format = function(item)
      local s = item.session
      return {
        { ("%-9s"):format(label[s.status] or s.status), color[s.status] or "Comment" },
        { s.name or vim.fs.basename(s.cwd or "?") },
        { "  " .. item.where, "Comment" },
        { s.waitingFor and "  " .. s.waitingFor or "", "DiagnosticWarn" },
      }
    end,
    confirm = function(picker, item)
      picker:close()
      if item and item.session.cwd then
        vim.schedule(function()
          require("config.repos").open(item.session.cwd)
        end)
      end
    end,
  })
end

---------------------------------------------------------------- Setup

function M.setup()
  set_colors()
  vim.api.nvim_create_autocmd("ColorScheme", { group = group, callback = set_colors })
  vim.api.nvim_create_autocmd({ "BufReadPost", "BufWritePost" }, {
    group = group,
    callback = function(ev)
      if vim.bo[ev.buf].buftype == "" and vim.api.nvim_buf_line_count(ev.buf) <= MAX_LINES then
        previous[ev.buf], text[ev.buf] = text[ev.buf], lines_of(ev.buf)
        if ev.event == "BufWritePost" then -- your own save isn't Claude's change
          local path = vim.api.nvim_buf_get_name(ev.buf)
          seen[path] = signature(path)
        end
      end
    end,
  })
  vim.api.nvim_create_autocmd("FileChangedShellPost", {
    group = group,
    callback = function(ev)
      -- BufReadPost has just run for the reload, so "previous" is the text from before it
      if previous[ev.buf] then
        light_up(ev.buf, previous[ev.buf])
      end
    end,
  })
  vim.api.nvim_create_autocmd("BufDelete", {
    group = group,
    callback = function(ev)
      text[ev.buf], previous[ev.buf] = nil, nil
    end,
  })
  vim.on_key(function(_, typed)
    if typed and typed ~= "" then
      last_key = vim.uv.now()
    end
  end, ns)

  -- Files opened before this ran
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_loaded(buf) and vim.bo[buf].buftype == "" then
      text[buf] = lines_of(buf)
    end
  end

  if vim.fn.executable("claude") == 1 then
    read_sessions()
    assert(vim.uv.new_timer()):start(10000, 10000, vim.schedule_wrap(read_sessions))
  end
end

return M
