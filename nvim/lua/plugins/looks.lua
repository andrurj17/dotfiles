-- Visual extras. Delete any block you don't like.
return {
  -- Errors shown as neat, wrapped bubbles on the current line, instead of text running off the screen.
  {
    "rachartier/tiny-inline-diagnostic.nvim",
    event = "LspAttach",
    opts = { preset = "modern" },
  },
  { "neovim/nvim-lspconfig", opts = { diagnostics = { virtual_text = false } } },

  -- A scrollbar that marks changes, errors and search results, so you can see where they are in the file.
  { "lewis6991/satellite.nvim", event = "LazyFile", opts = { winblend = 0 } },

  -- Shows images and Mermaid diagrams inside Markdown. Diagrams need: brew install mermaid-cli
  { "folke/snacks.nvim", opts = { image = {} } },
}
