-- The Java tool (jdtls) needs Java 25 to run, whatever version your projects use.
-- This starts it with Java 25, or the next one up, and tells it about the others so each project
-- is still checked against its own version. Looks in SDKMAN and Homebrew.
local NEEDS = 25

local function find_javas()
  local homes = vim.fn.glob("~/.sdkman/candidates/java/*", false, true)
  vim.list_extend(homes, vim.fn.glob("/opt/homebrew/opt/openjdk*/libexec/openjdk.jdk/Contents/Home", false, true))
  local javas = {}
  for _, dir in ipairs(homes) do
    local bin = vim.uv.fs_realpath(dir .. "/bin/java")
    if bin and vim.fs.basename(dir) ~= "current" then
      local home = vim.fs.dirname(vim.fs.dirname(bin))
      local version
      if vim.uv.fs_stat(home .. "/release") then
        version = table.concat(vim.fn.readfile(home .. "/release"), "\n"):match('JAVA_VERSION="([^"]+)"')
      end
      version = version or vim.fs.basename(dir):match("^%d[%d.]*")
      local major = version and tonumber(version:match("^1%.(%d+)") or version:match("^(%d+)"))
      if major and not javas[major] then
        javas[major] = home
      end
    end
  end
  return javas
end

return {
  "mfussenegger/nvim-jdtls",
  opts = function(_, opts)
    local javas = find_javas()
    local runs_on
    for major in vim.spairs(javas) do
      if major >= NEEDS then
        runs_on = major
        break
      end
    end
    if not runs_on then
      vim.notify("Java support needs Java " .. NEEDS .. ". Install it with SDKMAN: sdk list java", vim.log.levels.WARN)
      return
    end
    vim.list_extend(opts.cmd, { "--java-executable", javas[runs_on] .. "/bin/java" })

    -- Don't search the whole project for main methods when it opens. That's slow in large projects.
    opts.dap_main = false

    -- Your default Java: used for projects that don't say, and to run Gradle
    local current = vim.uv.fs_realpath(vim.fn.expand("~/.sdkman/candidates/java/current") .. "/bin/java")
    current = current and vim.fs.dirname(vim.fs.dirname(current))
    local runtimes = {}
    for major, home in vim.spairs(javas) do
      runtimes[#runtimes + 1] = {
        name = major == 8 and "JavaSE-1.8" or "JavaSE-" .. major,
        path = home,
        default = home == current or nil,
      }
    end
    opts.settings = vim.tbl_deep_extend("force", opts.settings or {}, {
      java = {
        configuration = { runtimes = runtimes },
        import = { gradle = { java = { home = current } } },
      },
    })
  end,
}
