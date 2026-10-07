return {
  "nvim-treesitter/nvim-treesitter",
  branch = "main",
  lazy = false,
  build = ":TSUpdate",
  config = function()
    local ts = require("nvim-treesitter")
    ts.setup()

    -- Parsers get installed asynchronously on first launch
    ts.install({
      "bash", "c", "css", "diff", "go", "html", "javascript", "json",
      "lua", "luadoc", "markdown", "markdown_inline", "python", "query",
      "regex", "rust", "toml", "tsx", "typescript", "vim", "vimdoc", "yaml",
    })

    -- Enable highlighting + indentation when a parser exists for the filetype
    vim.api.nvim_create_autocmd("FileType", {
      group = vim.api.nvim_create_augroup("UserTreesitter", { clear = true }),
      callback = function(args)
        if pcall(vim.treesitter.start, args.buf) then
          vim.bo[args.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
        end
      end,
    })
  end,
}
