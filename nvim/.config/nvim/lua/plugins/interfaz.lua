return {
  { -- Tema Everforest con la paleta DraqOS
    "neanias/everforest-nvim",
    lazy = false,
    priority = 1000,
    config = function()
      require("everforest").setup({
        background = "hard",
        colours_override = function(p)
          p.bg_dim, p.bg0 = "#1E2124", "#1E2124"
          p.bg1, p.bg2 = "#2B3034", "#2B3034"
          p.bg3, p.bg4, p.bg_visual = "#3A3F44", "#3A3F44", "#3A3F44"
          p.bg5, p.fg = "#5C6370", "#D4D4D4"
          p.red, p.yellow, p.green = "#E67E80", "#DBBC7F", "#A7C080"
          p.blue, p.purple = "#7FBBB3", "#D699B6"
        end,
      })
      vim.cmd.colorscheme("everforest")
    end,
  },
  { "nvim-tree/nvim-web-devicons" },
  { -- Pestañas arriba
    "akinsho/bufferline.nvim",
    event = "VeryLazy",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    keys = {
      { "<S-l>", "<cmd>BufferLineCycleNext<cr>", desc = "Pestaña siguiente" },
      { "<S-h>", "<cmd>BufferLineCyclePrev<cr>", desc = "Pestaña anterior" },
    },
    opts = {
      options = {
        always_show_bufferline = true,
        diagnostics = "nvim_lsp",
        offsets = { { filetype = "NvimTree", text = "Explorador" } },
      },
    },
  },
  { -- Barra de estado abajo
    "nvim-lualine/lualine.nvim",
    event = "VeryLazy",
    opts = { options = { theme = "auto", globalstatus = true } },
  },
  { -- Ayuda de atajos
    "folke/which-key.nvim",
    event = "VeryLazy",
    opts = {
      spec = {
        { "<leader>f", group = "Buscar" },
        { "<leader>c", group = "Código" },
      },
    },
    keys = { { "<leader>?", "<cmd>WhichKey<cr>", desc = "Ver atajos" } },
  },
}
