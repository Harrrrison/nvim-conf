# Design: bamboo.nvim colorscheme

**Date:** 2026-11-23
**Status:** Approved

## Intent & why

Replace the default Neovim colorscheme with bamboo.nvim (ribru17/bamboo.nvim)
so syntax highlighting renders with obvious, hand-picked colors. The user found
the default scheme's colors unsatisfying ("maybe the colourscheme is not good")
and asked for bamboo specifically.

## Goals

- bamboo loads at every startup as the default colorscheme.
- Treesitter captures in C/C++ (and all languages) resolve to bamboo's colors.
- Existing integrations (cmp, diffview, diagnostics) get bamboo's hand-picked
  palette.

## Non-goals / anti-goals

- No style customization beyond defaults (`vulgaris` style; user can toggle to
  `multiplex`/`light` later).
- No transparent/dim options.
- Do not touch treesitter, LSP, or any other plugin spec.

## Constraints

- Neovim 0.12.5, lazy.nvim; one-plugin-per-file structure in `lua/plugins/`.
- Official documented spec: `lazy = false, priority = 1000`, `setup {}` +
  `load()`.
- Repo has unrelated dirty files (`lazy-lock.json`, `lua/plugins/nvim-tree.lua`)
  — never `git add -A`.

## Approaches considered

1. **bamboo.nvim via official lazy spec (chosen):** matches the user's named
   request; first-class Treesitter and LSP semantic-token support; supports
   nvim-cmp, diffview, diagnostics (all in use); rounded-float tip already
   satisfied by existing diagnostics float config.
2. **Another warm/green theme (e.g. everforest):** rejected — user named bamboo.
3. **Keep default scheme:** rejected — user finds it not good.

## The change

Create `~/.config/nvim/lua/plugins/bamboo.lua` with the official spec:

```lua
return {
  "ribru17/bamboo.nvim",
  lazy = false,
  priority = 1000,
  config = function()
    require("bamboo").setup({})
    require("bamboo").load()
  end,
}
```

No other files change; treesitter/clangd need no adjustment.
