-- Space 1 to 9 goes to that file tab. Pin a file with Space b p to keep it at the front.
local keys = {}
local hidden = {} -- keeps these nine out of the Space menu
for i = 1, 9 do
  local key = "<leader>" .. i
  keys[i] = {
    key,
    function()
      require("bufferline").go_to(i, true)
    end,
    desc = "Go to File " .. i,
  }
  hidden[i] = { key, hidden = true }
end

return {
  { "akinsho/bufferline.nvim", keys = keys },
  { "folke/which-key.nvim", opts = { spec = { hidden } } },
}
