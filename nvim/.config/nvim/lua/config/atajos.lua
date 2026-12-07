local map = vim.keymap.set

map({ "n", "i", "x" }, "<C-s>", "<cmd>update<cr>", { desc = "Guardar" })
map("n", "<C-z>", "u", { desc = "Deshacer" })
map("i", "<C-z>", "<C-o>u", { desc = "Deshacer" })
map("x", "<C-c>", '"+y', { desc = "Copiar" })

-- Ctrl + /  (algunas terminales lo envían como Ctrl + _)
for _, k in ipairs({ "<C-/>", "<C-_>" }) do
  map("n", k, "gcc", { remap = true, desc = "Comentar línea" })
  map("x", k, "gc", { remap = true, desc = "Comentar selección" })
  map("i", k, "<C-o>gcc", { remap = true, desc = "Comentar línea" })
end

map("n", "<leader>x", function()
  local buf = vim.api.nvim_get_current_buf()
  vim.cmd("bprevious")
  if vim.api.nvim_get_current_buf() == buf then vim.cmd("enew") end
  if vim.api.nvim_buf_is_valid(buf) then vim.cmd("confirm bdelete " .. buf) end
end, { desc = "Cerrar pestaña" })

map("n", "<Esc>", "<cmd>nohlsearch<cr>")
map("t", "<Esc><Esc>", "<C-\\><C-n>", { desc = "Salir del modo terminal" })
for _, k in ipairs({ "h", "j", "k", "l" }) do
  map("n", "<C-" .. k .. ">", "<C-w>" .. k, { desc = "Ir a otro panel" })
end
