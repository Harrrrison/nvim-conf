-- in your plugins spec (e.g. lua/plugins/nvim-tree.lua)
return {
  "nvim-tree/nvim-tree.lua",
  dependencies = { "nvim-tree/nvim-web-devicons" }, -- optional, for icons
  keys = {
    { "<leader>e", "<cmd>NvimTreeToggle<cr>", desc = "File explorer" },
  },
  config = function()
    require("nvim-tree").setup({
      view = { side = "left", width = 30 },
    })
  end,
}
