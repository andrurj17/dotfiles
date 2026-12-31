-- Working with Claude Code. Claude runs in its own terminal pane, not inside Neovim:
-- type /ide in Claude to connect it to this editor.
return {
  {
    "coder/claudecode.nvim",
    event = "VeryLazy",
    opts = { terminal = { provider = "none" } },
    keys = {
      -- These open Claude inside Neovim, which we don't use.
      { "<leader>ac", false },
      { "<leader>af", false },
      { "<leader>ar", false },
      { "<leader>aC", false },
    },
  },

  -- Review what Claude changed and write comments on it. The review ends with a list to paste into Claude.
  {
    "georgeguimaraes/review.nvim",
    version = "*",
    cmd = "Review",
    dependencies = { "esmuellert/codediff.nvim", "MunifTanjim/nui.nvim" },
    keys = {
      { "<leader>r", "", desc = "+review" },
      { "<leader>rr", "<cmd>Review<cr>", desc = "Review Changes" },
      { "<leader>rb", "<cmd>Review branch<cr>", desc = "Review Branch" },
      { "<leader>rc", "<cmd>Review commits<cr>", desc = "Review Commits" },
      { "<leader>rn", ":Review note<cr>", mode = { "n", "x" }, desc = "Add Note", silent = true },
      { "<leader>rx", "<cmd>Review export<cr>", desc = "Copy Notes for Claude" },
      {
        "<leader>rp",
        function()
          require("config.repos").pick()
        end,
        desc = "Pick a Repo to Review",
      },
    },
    opts = {},
  },

  -- Watching Claude work: see lua/config/watch.lua
  {
    "nvim-lualine/lualine.nvim",
    opts = function(_, opts)
      local watch = require("config.watch")
      watch.setup()
      table.insert(opts.sections.lualine_x, 1, { watch.status, color = watch.color })
    end,
    keys = {
      {
        "<leader>aw",
        function()
          require("config.watch").toggle()
        end,
        desc = "Follow Claude's Changes",
      },
      {
        "<leader>al",
        function()
          require("config.watch").list()
        end,
        desc = "List Claude Sessions",
      },
    },
  },
}
