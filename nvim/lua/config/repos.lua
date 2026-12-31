-- Lists the Git repos and worktrees in your main folder, those with changes first,
-- and opens a review of the one you pick.
-- The folder is $DEV_HOME if it's set, otherwise the one Neovim was opened in.
local M = {}

local function find_repos(root)
  local out = vim
    .system({
      "fd", "--hidden", "--no-ignore", "--max-depth", "3", "--exclude", "node_modules", "--glob", ".git", root,
    }, { text = true })
    :wait()
  local repos = {}
  for line in vim.gsplit(out.stdout or "", "\n", { trimempty = true }) do
    repos[#repos + 1] = vim.fs.dirname((line:gsub("/$", "")))
  end
  return repos
end

-- Goes to a repo and opens its review, or its files if nothing changed.
function M.open(repo, clean)
  vim.cmd.tcd(vim.fn.fnameescape(repo))
  if clean == nil then
    local out = vim.system({ "git", "--no-optional-locks", "-C", repo, "status", "--porcelain" }, { text = true }):wait()
    if out.code ~= 0 then
      return M.pick() -- a folder of repos
    end
    clean = out.stdout == ""
  end
  if clean then
    Snacks.picker.files({ cwd = repo })
  else
    vim.cmd("Review")
  end
end

local function show(items)
  table.sort(items, function(a, b)
    if (a.count > 0) ~= (b.count > 0) then
      return a.count > 0
    end
    return a.name < b.name
  end)
  Snacks.picker.pick({
    title = "Repos",
    items = items,
    preview = "preview",
    format = function(item)
      local changed = item.count > 0
      return {
        { ("%4s  "):format(changed and item.count or "-"), changed and "DiagnosticWarn" or "Comment" },
        { item.name, changed and "Normal" or "Comment" },
        { "  " .. item.branch, "Comment" },
      }
    end,
    confirm = function(picker, item)
      picker:close()
      if not item then
        return
      end
      vim.schedule(function()
        M.open(item.repo, item.count == 0)
      end)
    end,
  })
end

local AT_ONCE = 12 -- checking every repo at the same time can hit the limit on open files
local checking = false

function M.pick()
  if checking then
    return
  end
  local root = vim.fs.normalize(vim.env.DEV_HOME or vim.fn.getcwd())
  local repos = find_repos(root)
  if #repos == 0 then
    return vim.notify("No Git repos in " .. root, vim.log.levels.WARN)
  end

  checking = true
  local items, failed, next_repo, left = {}, 0, 1, #repos
  local progress = { id = "repos", title = "Repos", timeout = false }
  vim.notify("Checking " .. #repos .. " repos...", vim.log.levels.INFO, progress)

  local check

  local function finished()
    left = left - 1
    if left > 0 then
      return check()
    end
    checking = false
    Snacks.notifier.hide("repos")
    if failed > 0 then
      vim.notify(failed .. " repos couldn't be checked", vim.log.levels.WARN, { title = "Repos" })
    end
    show(items)
  end

  local function add(repo, out)
    if out.code ~= 0 then
      failed = failed + 1
      return
    end
    local lines = vim.split(vim.trim(out.stdout), "\n")
    local branch = table.remove(lines, 1):gsub("^## ", ""):gsub("%.%.%..*$", "")
    local name = repo == root and vim.fs.basename(repo) or repo:sub(#root + 2)
    items[#items + 1] = {
      text = name .. " " .. branch,
      name = name,
      branch = branch,
      repo = repo,
      count = #lines,
      preview = { text = #lines > 0 and table.concat(lines, "\n") or "No changes", ft = "git" },
    }
  end

  -- Checks the next repo in line. Each one that finishes starts another.
  check = function()
    local repo = repos[next_repo]
    if not repo then
      return
    end
    next_repo = next_repo + 1
    local started = pcall(
      vim.system,
      { "git", "--no-optional-locks", "-C", repo, "status", "--porcelain", "--branch" },
      { text = true, timeout = 15000 },
      vim.schedule_wrap(function(out)
        add(repo, out)
        finished()
      end)
    )
    if not started then
      failed = failed + 1
      vim.schedule(finished)
    end
  end

  for _ = 1, math.min(AT_ONCE, #repos) do
    check()
  end
end

return M
