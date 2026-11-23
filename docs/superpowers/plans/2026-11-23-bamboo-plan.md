# bamboo.nvim colorscheme Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** bamboo.nvim becomes the default Neovim colorscheme, giving obvious syntax colors.

**Architecture:** One new lazy.nvim spec file `lua/plugins/bamboo.lua` using the theme's official documented setup (`lazy = false, priority = 1000`, `setup {}` + `load()`). No existing files change; treesitter and clangd need no adjustment — bamboo only defines highlight groups over them.

**Tech Stack:** Neovim 0.12.5, lazy.nvim, ribru17/bamboo.nvim.

**Spec:** `docs/superpowers/specs/2026-11-23-bamboo-design.md`

## Global Constraints

- Repo root: `~/.config/nvim`; work in place on `main` (live config dir — verification requires nvim to load it; same ruling as the clangd plan).
- Never `git add -A` — `lazy-lock.json` and `lua/plugins/nvim-tree.lua` are unrelated dirty files.
- Do not modify any plugin spec other than creating `bamboo.lua`; no style customization beyond defaults (`vulgaris`).

## Review Focus

1. **Theme loaded but not applied** — spec loads the plugin but never calls `load()`/`colorscheme` → user still sees default colors. Pinned by Step 4's colorscheme check.
2. **Priority too low** — another startup plugin wins the colorscheme race → wrong scheme at random. Pinned by Step 4 (spec fixes `priority = 1000`) and Step 5's clean load.
3. **Theme incompatible with this nvim build** — bamboo errors at startup → whole config broken, not just colors. Pinned by Step 5's clean headless load.
4. **Regression to LSP/treesitter** — new plugin interferes with clangd attach or capture resolution → user loses what they just gained. Pinned by Step 6's clangd attach check and Step 5's capture check.
5. **Commit sweeps unrelated dirty files** — `lazy-lock.json`/`nvim-tree.lua` belong to other work. Pinned by Step 7's explicit `git add` list.

---

### Task 1: Install bamboo.nvim as the default colorscheme

**Files:**
- Create: `~/.config/nvim/lua/plugins/bamboo.lua`

**Interfaces:**
- Consumes: lazy.nvim spec discovery (every file under `lua/plugins/` returning a table); existing treesitter FileType autocmd and mason-lspconfig clangd enable (unchanged).
- Produces: colorscheme `bamboo` active at startup; nothing else consumes this file.

- [ ] **Step 1: RED — verify current colorscheme is `default`**

Run:

```bash
nvim --headless "+lua vim.defer_fn(function() print('SCHEME:' .. vim.fn.execute('colorscheme'):gsub('%s','')); vim.cmd('qa!') end, 2000)" 2>&1
```

Expected: `SCHEME:default`. (`SCHEME:bamboo` here would mean the theme somehow already applied — investigate, don't proceed.)

- [ ] **Step 2: Create `lua/plugins/bamboo.lua` with the official spec**

Exact content:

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

- [ ] **Step 3: Let lazy.nvim clone the plugin (first startup downloads it)**

Run:

```bash
nvim --headless "+lua vim.wait(120000, function() return vim.isdirectory(vim.fn.stdpath('data') .. '/lazy/bamboo.nvim') end)" +qa!
```

Expected: exits promptly with no Lua error (download may take a moment on first run).

- [ ] **Step 4: GREEN — colorscheme reports `bamboo`**

Run (same command as Step 1):

```bash
nvim --headless "+lua vim.defer_fn(function() print('SCHEME:' .. vim.fn.execute('colorscheme'):gsub('%s','')); vim.cmd('qa!') end, 2000)" 2>&1
```

Expected: `SCHEME:bamboo`.

- [ ] **Step 5: Verify clean load and a colored cpp capture**

Run:

```bash
printf '#include <string>\nclass Foo { public: void bar() { std::string s = "x"; } };\n' > /tmp/hlcheck.cpp
nvim --headless /tmp/hlcheck.cpp "+lua vim.defer_fn(function()
  local pos = vim.inspect_pos(0, 1, 0)
  if #pos.treesitter == 0 then print('CAPTURE:MISSING') else
    local it = pos.treesitter[1]
    local hl = vim.api.nvim_get_hl(0, { name = it.hl_group_link, link = false })
    print('CAPTURE:' .. it.capture .. '->' .. it.hl_group_link .. ' FG:' .. tostring(hl.fg))
  end
  vim.cmd('qa!') end, 3000)" 2>&1
rm -f /tmp/hlcheck.cpp
nvim --headless "+lua vim.defer_fn(function() vim.cmd('qa') end, 3000)"; echo "LOAD_EXIT:$?"
```

Expected: `CAPTURE:keyword.type->… FG:<number>` (a capture resolving to a bamboo group with a fg color; group name may differ from `Statement` now), and `LOAD_EXIT:0` with no Lua error output above it.

- [ ] **Step 6: Regression — clangd still attaches**

Run:

```bash
printf '#include <stdio.h>\nint main(void){return 0;}\n' > /tmp/lspcheck.c
nvim --headless /tmp/lspcheck.c \
  "+lua vim.wait(20000, function() local c = vim.lsp.get_clients({ name = 'clangd', bufnr = 0 }); return #c > 0 and c[1].initialization_result ~= nil end)" \
  "+lua local c = vim.lsp.get_clients({ name = 'clangd', bufnr = 0 }); print(#c > 0 and 'CLANGD_ATTACHED' or 'CLANGD_MISSING'); vim.cmd('qa!')" 2>&1
rm -f /tmp/lspcheck.c
```

Expected: `CLANGD_ATTACHED`.

- [ ] **Step 7: Commit only the files this plan touched**

```bash
cd ~/.config/nvim
git add lua/plugins/bamboo.lua docs/superpowers/specs/2026-11-23-bamboo-design.md docs/superpowers/plans/2026-11-23-bamboo-plan.md
git commit -m "feat(theme): set bamboo.nvim as default colorscheme"
```
