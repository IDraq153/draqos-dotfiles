-- Ajustes para parecerse a VS Code
return {
  {
    "nvim-tree/nvim-tree.lua",
    lazy = false,
    init = function()
      -- abre la barra lateral al iniciar
      vim.api.nvim_create_autocmd("VimEnter", {
        callback = function(data)
          if vim.bo[data.buf].filetype == "gitcommit" then return end
          if vim.fn.isdirectory(data.file) == 1 then vim.cmd.cd(data.file) end
          require("nvim-tree.api").tree.open()
          if vim.fn.filereadable(data.file) == 1 then vim.cmd("wincmd p") end
        end,
      })
    end,
    opts = {
      renderer = { indent_markers = { enable = true }, root_folder_label = ":t" },
      on_attach = function(buf)
        local api = require("nvim-tree.api")
        if api.map and api.map.on_attach then
          api.map.on_attach.default(buf)
        else
          api.config.mappings.default_on_attach(buf)
        end
        -- un solo clic abre archivos y carpetas
        vim.keymap.set("n", "<LeftRelease>", function()
          local n = api.tree.get_node_under_cursor()
          if n and n.name ~= ".." then api.node.open.edit() end
        end, { buffer = buf })
      end,
    },
  },
  { "lukas-reineke/indent-blankline.nvim", main = "ibl", event = { "BufReadPre", "BufNewFile" }, opts = {} },
  { "Bekaboo/dropbar.nvim", event = { "BufReadPre", "BufNewFile" } },
}
