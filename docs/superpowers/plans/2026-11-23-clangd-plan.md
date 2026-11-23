# Enable clangd (Mason-managed) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** clangd attaches automatically to C/C++ buffers in Neovim, installed and managed by Mason.

**Architecture:** One-line addition to the existing modern LSP flow in `lua/plugins/lsp.lua`: `mason-lspconfig` already has `automatic_enable = true`, so adding `"clangd"` to `ensure_installed` makes Mason install LLVM's clangd and auto-enable it. The existing `vim.lsp.config("*")` catch-all (cmp capabilities) and the `LspAttach` keymap autocmd apply to clangd with no further changes. The deprecated legacy-API file `lua/plugins/nvim-lspconfig.lua` is deleted so it cannot conflict or defeat lazy loading.

**Tech Stack:** Neovim 0.12.5, lazy.nvim, mason.nvim / mason-lspconfig.nvim, nvim-lspconfig.

**Spec:** `docs/superpowers/specs/2026-11-23-clangd-design.md`

## Global Constraints

- Repo root: `~/.config/nvim` (a git repo; branch currently has unrelated dirty files — `lazy-lock.json`, `lua/plugins/nvim-tree.lua`, `docs/`). **Commit only files this plan touches**; never `git add -A`.
- Do not modify the existing `vim.lsp.config` blocks, `LspAttach` autocmd, or any plugin spec other than the `ensure_installed` table.
- Keep the modern `vim.lsp.config` / `automatic_enable` flow; do not reintroduce `require('lspconfig')` anywhere.

## Review Focus

Most-likely failure modes and where each is pinned:

1. **Duplicate plugin spec still present** — the legacy `nvim-lspconfig.lua` lingering would force lspconfig to load at startup and double-configure clangd. Pinned by Step 3 (file-gone check + config loads with no error).
2. **Mason install fails or is skipped silently** — headless startup can swallow errors. Pinned by Step 4 (Mason's registry says clangd is installed).
3. **clangd never attaches** — `automatic_enable` only enables Mason-installed servers; if ensure_installed wasn't actually edited, nothing errors, it just never attaches. Pinned by Step 5 (clangd client present in a real `.c` buffer).
4. **Config syntax broken by a bad edit** — a stray comma breaks *all* LSP, not just clangd. Pinned by Step 3's clean headless load.
5. **Old system clangd shadowing Mason's** — both exist on this machine; Mason's must be the one nvim uses (or at least one valid clangd must run). Pinned by Step 5 observing an attached clangd client, not a crashed one (`:LspInfo`-equivalent check).

---

### Task 1: Add clangd to Mason's ensure_installed and remove the legacy spec

**Files:**
- Modify: `~/.config/nvim/lua/plugins/lsp.lua` (line 36, the `ensure_installed` table)
- Delete: `~/.config/nvim/lua/plugins/nvim-lspconfig.lua`

**Interfaces:**
- Consumes: the existing `mason-lspconfig` setup with `automatic_enable = true` in `lsp.lua`.
- Produces: `"clangd"` in the `ensure_installed` table; no other module changes.

- [ ] **Step 1: Edit `ensure_installed` in `lua/plugins/lsp.lua`**

Change line 36 from:

```lua
        ensure_installed = { "lua_ls" }, -- add more: "pyright", "ts_ls", "gopls", "rust_analyzer"
```

to:

```lua
        ensure_installed = { "lua_ls", "clangd" }, -- add more: "pyright", "ts_ls", "gopls", "rust_analyzer"
```

- [ ] **Step 2: Delete `lua/plugins/nvim-lspconfig.lua`**

```bash
rm ~/.config/nvim/lua/plugins/nvim-lspconfig.lua
```

(The file is untracked in git, so `rm` suffices — no `git rm` needed.)

- [ ] **Step 3: Verify the legacy file is gone and the config still loads cleanly**

Run:

```bash
test ! -f ~/.config/nvim/lua/plugins/nvim-lspconfig.lua && echo GONE
nvim --headless "+lua vim.defer_fn(function() vim.cmd('qa') end, 3000)" ; echo "EXIT:$?"
```

Expected: `GONE`, then `EXIT:0` with no Lua error output above it.

- [ ] **Step 4: Run nvim headless so Mason installs clangd; verify the install**

Run (first run downloads clangd, may take a couple of minutes — headless startup alone may not fire lazy-load events, so use an explicit `MasonInstall`):

```bash
nvim --headless "+MasonInstall clangd" \
  "+lua vim.wait(180000, function() local ok, r = pcall(require, 'mason-registry'); return ok and r.is_installed('clangd') end)" +qa!
ls ~/.local/share/nvim/mason/bin/clangd && ~/.local/share/nvim/mason/bin/clangd --version | head -1
```

Expected: a clangd version line (e.g. `clangd version 19.x.x`), not "No such file".

- [ ] **Step 5: Verify clangd attaches to a C buffer**

Run:

```bash
printf '#include <stdio.h>\nint main(void){return 0;}\n' > /tmp/lspcheck.c
nvim --headless /tmp/lspcheck.c \
  "+lua vim.wait(20000, function() local c = vim.lsp.get_clients({ name = 'clangd', bufnr = 0 }); return #c > 0 and c[1].initialization_result ~= nil end)" \
  "+lua local c = vim.lsp.get_clients({ name = 'clangd', bufnr = 0 }); print(#c > 0 and 'CLANGD_ATTACHED' or 'CLANGD_MISSING'); vim.cmd('qa!')"
rm /tmp/lspcheck.c
```

Expected: output contains `CLANGD_ATTACHED`. (`CLANGD_MISSING` = failure; do not proceed to commit.)

- [ ] **Step 6: Commit only the files this plan touched**

```bash
cd ~/.config/nvim
git add lua/plugins/lsp.lua docs/superpowers/specs/2026-11-23-clangd-design.md docs/superpowers/plans/2026-11-23-clangd-plan.md
git commit -m "feat(lsp): enable Mason-managed clangd"
```

Note: `lazy-lock.json`, `lua/plugins/nvim-tree.lua`, and any other dirty files belong to other work — leave them out.
