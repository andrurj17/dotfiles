-- Catppuccin Mocha with a see-through background, to match the terminal.
return {
  { "LazyVim/LazyVim", opts = { colorscheme = "catppuccin-mocha" } },
  { "catppuccin/nvim", name = "catppuccin", opts = { flavour = "mocha", transparent_background = true } },
}
