-- Punto de entrada: carga todo en orden
vim.loader.enable()
vim.g.mapleader = " "        -- la tecla "líder" es Espacio
vim.g.maplocalleader = " "
vim.g.loaded_netrw = 1       -- apaga el explorador antiguo
vim.g.loaded_netrwPlugin = 1
require("config.opciones")
require("config.atajos")
require("config.lazy")
