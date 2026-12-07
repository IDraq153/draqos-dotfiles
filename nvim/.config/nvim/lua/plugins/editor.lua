-- Resaltado, formato al guardar, git y cierre de paréntesis
return {
  {
    "nvim-treesitter/nvim-treesitter",
    branch = "main",
    lazy = false,
    build = ":TSUpdate",
    config = function()
      vim.api.nvim_create_autocmd("FileType", {
        callback = function(ev) pcall(vim.treesitter.start, ev.buf) end,
      })
    end,
  },
  {
    "stevearc/conform.nvim",
    event = "BufWritePre",
    cmd = "ConformInfo",
    opts = {
      formatters_by_ft = {
        python = { "ruff_format" }, c = { "clang-format" }, cpp = { "clang-format" }, lua = { "stylua" }, sh = { "shfmt" }, bash = { "shfmt" },
        javascript = { "prettier" }, typescript = { "prettier" },
        javascriptreact = { "prettier" }, typescriptreact = { "prettier" },
        html = { "prettier" }, css = { "prettier" }, json = { "prettier" }, markdown = { "prettier" },
      },
      format_on_save = { timeout_ms = 2000, lsp_format = "fallback" },
    },
  },
  { "lewis6991/gitsigns.nvim", event = { "BufReadPre", "BufNewFile" }, opts = {} },
  { "windwp/nvim-autopairs", event = "InsertEnter", opts = {} },
}
