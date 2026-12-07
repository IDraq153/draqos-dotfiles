local o = vim.opt
o.number = true
o.mouse = "a"                 -- mouse activado
o.clipboard = "unnamedplus"   -- portapapeles del sistema
o.expandtab = true
o.shiftwidth = 2
o.tabstop = 2
o.smartindent = true
o.ignorecase = true
o.smartcase = true
o.termguicolors = true
o.signcolumn = "yes"
o.cursorline = true
o.splitright = true
o.splitbelow = true
o.undofile = true             -- deshacer persiste al cerrar
o.scrolloff = 6
o.confirm = true              -- pregunta antes de perder cambios
-- herramientas instaladas por mason
vim.env.PATH = vim.fn.stdpath("data") .. "/mason/bin:" .. vim.env.PATH
vim.diagnostic.config({ virtual_text = true })
-- proveedores que no se usan (limpia checkhealth)
vim.g.loaded_perl_provider = 0
vim.g.loaded_ruby_provider = 0
vim.g.loaded_node_provider = 0
vim.g.loaded_python3_provider = 0
