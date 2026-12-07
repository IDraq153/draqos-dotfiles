-- Instala lazy.nvim si falta y carga lua/plugins/
local ruta = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not vim.uv.fs_stat(ruta) then
  vim.fn.system({ "git", "clone", "--filter=blob:none", "--branch=stable",
    "https://github.com/folke/lazy.nvim.git", ruta })
end
vim.opt.rtp:prepend(ruta)

require("lazy").setup("plugins", {
  defaults = { lazy = true },
  install = { colorscheme = { "everforest" } },
  change_detection = { notify = false },
  rocks = { enabled = false },
  performance = {
    rtp = { disabled_plugins = { "gzip", "tarPlugin", "tohtml", "tutor", "zipPlugin" } },
  },
})
