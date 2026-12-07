return {
  { -- Barra lateral
    "nvim-tree/nvim-tree.lua",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    cmd = { "NvimTreeToggle" },
    keys = {
      { "<C-b>", "<cmd>NvimTreeToggle<cr>", desc = "Explorador" },
      { "<leader>e", "<cmd>NvimTreeToggle<cr>", desc = "Explorador" },
    },
    opts = { view = { width = 30 }, update_focused_file = { enable = true } },
  },
  { -- Buscador
    "nvim-telescope/telescope.nvim",
    dependencies = { "nvim-lua/plenary.nvim" },
    cmd = "Telescope",
    keys = {
      { "<C-p>", "<cmd>Telescope find_files hidden=true<cr>", mode = { "n", "i" }, desc = "Buscar archivo" },
      { "<leader>ff", "<cmd>Telescope find_files hidden=true<cr>", desc = "Archivos" },
      { "<leader>fg", "<cmd>Telescope live_grep<cr>", desc = "Texto en el proyecto" },
      { "<leader>fb", "<cmd>Telescope buffers<cr>", desc = "Pestañas abiertas" },
    },
    opts = {
      defaults = {
        file_ignore_patterns = { "^%.git/", "node_modules/" },
        mappings = { i = { ["<esc>"] = "close" } },
      },
    },
  },
  { -- Terminal integrada
    "akinsho/toggleterm.nvim",
    cmd = "ToggleTerm",
    keys = {
      { "<C-`>", "<cmd>ToggleTerm<cr>", mode = { "n", "i", "t" }, desc = "Terminal" },
      { "<C-ñ>", "<cmd>ToggleTerm<cr>", mode = { "n", "i", "t" }, desc = "Terminal" },
      { "<leader>t", "<cmd>ToggleTerm<cr>", desc = "Terminal" },
    },
    opts = { size = 12, direction = "horizontal" },
  },
}
