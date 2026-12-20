<p align="center">
  <img src="assets/logo.png" alt="wren-ide logo" width="240">
</p>

# wren-ide

A small, capable terminal IDE.
Neovim + tmux as a Spyder replacement for Python and C/C++, reproducible on HPC login nodes without root.
Full design: [SPEC.md](SPEC.md). Keys: [CHEATSHEET.md](CHEATSHEET.md).

**Why "wren"?** In European folklore, the tiny wren outflew the eagle to become king of the birds. They're also known to eat Spyders… I mean spiders.

```
git clone <this repo> ~/wren-ide && ~/wren-ide/install.sh   # any folder name works
wren ~/my-project          # nvim on the left, IPython on the right; run it again to reattach
wren --doctor              # what's installed / missing
```

## What install.sh does
1. Creates `~/.local/ide-env` from conda-forge (micromamba/mamba/conda, whichever exists; downloads micromamba if none):
   neovim, tmux, ripgrep, clang-tools (clangd), ruff, python-lsp-server, debugpy, ipython. Never touches your science env.
2. Symlinks `~/.config/nvim`, `~/.tmux.conf` (existing files are backed up as `*.bak.<timestamp>`), the helper
   scripts and tool binaries into `~/.local/bin`.
3. Installs nvim plugins (`lazy.nvim`; versions pinned by `nvim/lazy-lock.json`).
Flags: `--offline`, `--no-env`, `--kitty`.

## On a cluster
`module load python gcc gdb` (whatever you normally use) / `conda activate sci`, then run `wren`: IPython is taken from
your active env so numpy/scipy import normally. Sessions survive ssh drops: `ssh host`, `wren ~/proj`.
If compute nodes have no internet, run `install.sh` on a login node once; everything lives under `~`.
Per-machine tweaks: `~/.ide.local.lua` (nvim), `~/.tmux.local.conf` (tmux), `vim.g.ide_cflags`, `vim.g.ide_run_flags`.

## Clipboard
Local Wayland/X11: needs `wl-clipboard`/`xclip` (`sudo apt install wl-clipboard`). Over ssh: OSC52 → install an
OSC52 terminal locally (kitty: `sudo apt install kitty`, then `kitten ssh host`). GNOME Terminal ignores OSC52; there
use Shift+drag to select and Ctrl+Shift+C.

## Layout
`bin/` launcher + helpers · `nvim/` Lua config (`lua/ide/{tmux,ipython,build,keymaps,plugins,...}.lua`) ·
`tmux/tmux.conf` · `ipython/ide_startup.py` (plot saving, autoreload).
