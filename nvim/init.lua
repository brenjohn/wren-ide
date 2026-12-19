-- nvim-tmux-ide: entry point. Needs Neovim >= 0.10 (install.sh provides it).
vim.g.mapleader = " "
vim.g.maplocalleader = " "

if vim.fn.has("nvim-0.10") == 0 then
  vim.notify("nvim-tmux-ide wants Neovim >= 0.10 (you have " .. (function() local v = vim.version() return v.major .. "." .. v.minor end)() ..
    "). Run install.sh or `ide --doctor`. Loading core settings only.", vim.log.levels.WARN)
end

-- repo root (config dir is a symlink into the repo)
vim.g.ide_home = vim.fn.fnamemodify(vim.fn.resolve(vim.fn.stdpath("config")), ":h")

require("ide.options")
require("ide.clipboard")
require("ide.ipython")   -- tmux <-> IPython bridge (no plugins needed)
require("ide.build")     -- C/C++ build & run (no plugins needed)
if vim.fn.has("nvim-0.10") == 1 then
  -- plugins are optional: if lazy.nvim cannot be fetched (offline) core features still work
  local ok, err = pcall(require, "ide.plugins")
  if not ok then vim.notify("ide.plugins failed: " .. tostring(err), vim.log.levels.WARN) end
end
require("ide.keymaps")

-- per-machine overrides (not tracked): ~/.ide.local.lua
local lf = vim.fn.expand("~/.ide.local.lua")
if (vim.uv or vim.loop).fs_stat(lf) then dofile(lf) end
