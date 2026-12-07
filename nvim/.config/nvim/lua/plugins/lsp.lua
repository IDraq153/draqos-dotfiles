-- Servidores (mason), LSP y autocompletado
return {
  { "mason-org/mason.nvim", cmd = { "Mason", "MasonInstall" }, opts = {} },
  {
    "saghen/blink.cmp",
    version = "1.*",
    event = "InsertEnter",
    opts = { keymap = { preset = "enter", ["<Tab>"] = { "select_and_accept", "snippet_forward", "fallback" } } },
  },
  {
    "neovim/nvim-lspconfig",
    event = { "BufReadPre", "BufNewFile" },
    dependencies = { "mason-org/mason.nvim", "mason-org/mason-lspconfig.nvim", "saghen/blink.cmp" },
    config = function()
      vim.lsp.config("lua_ls", { settings = { Lua = { diagnostics = { globals = { "vim" } } } } })
      require("mason-lspconfig").setup({
        ensure_installed = { "pyright", "ts_ls", "html", "cssls", "lua_ls", "bashls", "marksman", "clangd" },
      })
      vim.api.nvim_create_autocmd("LspAttach", {
        callback = function(ev)
          vim.keymap.set("n", "<F12>", vim.lsp.buf.definition, { buffer = ev.buf, desc = "Ir a definición" })
          vim.keymap.set("n", "<F2>", vim.lsp.buf.rename, { buffer = ev.buf, desc = "Renombrar" })
          vim.keymap.set("n", "<leader>ca", vim.lsp.buf.code_action, { buffer = ev.buf, desc = "Acciones" })
        end,
      })
    end,
  },
}
