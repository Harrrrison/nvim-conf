# Design: Enable clangd (Mason-managed)

**Date:** 2026-11-23
**Status:** Approved

## Intent & why

Provide clangd LSP support (completions, diagnostics, go-to-definition, etc.) for
C/C++ files in Neovim, managed by Mason alongside the rest of the LSP stack, so
server installs and updates stay consistent with the existing `lua_ls` setup.

## Goals

- clangd runs automatically for C/C++ buffers.
- Managed by Mason: installed via `ensure_installed`, updated via `:Mason`.

## Non-goals / anti-goals

- No `compile_commands.json` generation. Default clangd flags are fine for
  simple projects; revisit per-project only if header/flag errors appear.
- Do not duplicate servers or reintroduce the legacy `lspconfig.clangd.setup`
  API — the config uses the modern `vim.lsp.config` / `automatic_enable` flow.

## Constraints

- Neovim 0.12.5 with lazy.nvim; existing modern LSP setup in
  `lua/plugins/lsp.lua` (mason + mason-lspconfig, `automatic_enable = true`).

## Approaches considered

1. **Mason-managed (chosen):** add `"clangd"` to `ensure_installed`. Consistent
   with how `lua_ls` is handled; updates via `:Mason`. Cost: downloads a second
   clangd alongside the system Apple clangd 21.
2. **System clangd:** add `vim.lsp.enable("clangd")` to use `/usr/bin/clangd`
   with no download. Rejected by the user in favour of Mason consistency.

## The change

1. In `~/.config/nvim/lua/plugins/lsp.lua`, change
   `ensure_installed = { "lua_ls" }` to `ensure_installed = { "lua_ls", "clangd" }`.
2. Delete `~/.config/nvim/lua/plugins/nvim-lspconfig.lua` — a legacy-API attempt
   (`require('lspconfig').clangd.setup(...)`) that duplicates the plugin spec,
   forces lspconfig to load at startup, and conflicts with `automatic_enable`.

Capabilities, keymaps, and diagnostics need no changes: the existing
`vim.lsp.config("*")` catch-all and `LspAttach` autocmd apply to clangd once
mason-lspconfig auto-enables it.
