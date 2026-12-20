# Spec: Neovim + tmux as a Spyder replacement (Python, C, C++)

## Context
Experienced computational physicist, long-time Spyder user, new to vim. Wants a terminal IDE with Spyder-like workflow
(run cell/selection in persistent IPython, debugger, profiler) that also handles C/C++, supports mouse use and
copy/paste, and is reproducible on remote HPC clusters via ssh.
Deliverable of this plan: a git repo `~/wren-ide/` containing the config + `install.sh`, and this spec saved as
`~/wren-ide/SPEC.md` (first step on approval).

## Findings about current machine
- Ubuntu 24.04, Wayland, GNOME Terminal; nvim 0.9.5, tmux 3.4, gcc/g++ 13, gdb 15, git, ripgrep, conda (anaconda3, sci stack OK).
- Missing: ipython (outside conda), clangd, clang, node/npm, pip/pipx, fzf, ctags, wl-clipboard/xclip.
- `~/.tmux.conf` contains only `set -g mouse on`. No nvim config exists (clean slate). `~/.config/kitty` exists but is empty.

## Decisions from interview
| Area | Decision |
|---|---|
| Editor | Neovim (Lua config, lazy.nvim plugin manager) |
| Spyder features | Run cell/selection in IPython, debugger+breakpoints, profiler |
| C/C++ build | Plain Makefiles; single-file gcc/g++ compile-and-run |
| Remote | HPC clusters with `module load`; Python/conda assumed present; **no root, possibly old glibc, may be offline on compute nodes** |
| Plots | Save to file, view separately (no X forwarding dependence) |
| Local terminal | GNOME Terminal now; optional kitty for OSC52/ssh clipboard |
| Clipboard | Local: wl-clipboard (xclip fallback) via nvim `clipboard`. Over ssh: OSC52 (needs OSC52-capable local terminal, kitty recommended) |
| Delivery | Git dotfiles repo + `install.sh` (git/internet required at install time) |
| Layout | Editor + IPython pane only; file tree toggled on demand |
| Keys | Mirror Spyder where possible |
| User level | New to vim: approachable config, cheat sheet, mouse everywhere |
| Extras | LSP autocomplete/diagnostics, git integration (gitsigns). Fuzzy search not requested (add telescope only if cheap) |

## Architecture
```
wren-ide/
  SPEC.md  README.md  CHEATSHEET.md
  install.sh            # idempotent; symlinks configs, bootstraps tools into ~/.local
  nvim/init.lua + lua/{options,keymaps,plugins,lsp,ipython,build}.lua
  tmux/tmux.conf
  bin/wren               # launches tmux session: left nvim, right/bottom IPython
  bin/wren-plot          # opens latest saved plot (local viewer or prints path)
  bin/wren-send          # helper to send text to the IPython pane (tmux send-keys / paste-buffer)
```

### tmux
- `mouse on`, `set-clipboard on`, `history-limit 50000`, `escape-time 10`, `focus-events on`, true-colour.
- Mouse: click to focus panes, drag borders to resize, wheel scroll, drag-select copies to clipboard (OSC52 on remote, wl-copy local).
- Prefix stays `Ctrl-b` (don't surprise); `Ctrl-b |`/`-` splits in cwd.
- `bin/wren <dir>` creates/attaches session `wren`: nvim (left, ~60%) + IPython (right). Survives ssh drops (reattach with `tmux attach`).
- Must work on tmux older than 3.4 on clusters (avoid newest-only options; guard by version).

### Neovim
- Mouse on (`mouse=a`), line numbers, sensible defaults, `jk`/Esc easy exits, non-modal-friendly extras for a vim newcomer (which-key popup showing available keys).
- File tree: nvim-tree (or neo-tree), toggle `F1`/`<leader>e`, mouse click to open files/folders.
- Plugins (minimal set): lazy.nvim, nvim-tree, nvim-treesitter, nvim-lspconfig + mason (or manual servers on HPC), nvim-cmp, gitsigns, which-key, lualine, nvim-dap (+dap-python, gdb adapter), vim-slime-style sender (own Lua is preferred, ~50 lines, to avoid dependencies).
- LSP: Python = pyright if node available else `python-lsp-server`/`jedi` via pip; ruff for lint. C/C++ = clangd (conda-forge `clangd` package, user-space) with `bear`/`compiledb` or CMake-free `compile_flags.txt` for Makefile projects.
- Plugins must be vendored/cached so a rerun without internet still works (lazy lockfile committed).
- Config tolerant of older nvim: `install.sh` installs a user-space nvim (conda-forge `neovim` preferred for old-glibc hosts; AppImage only as fallback).

### Spyder-like IPython workflow
- IPython runs in the tmux pane; code is sent with tmux `paste-buffer` using bracketed paste (`%cpaste`-safe), so state persists between runs.
- Cells delimited by `# %%` (highlighted/folded).
- Keys (Spyder mirror; fall back to leader equivalents where F-keys are grabbed by GNOME/terminal):
  - `F5` run file (`%run -i file.py` in IPython pane), `Ctrl-F5`/`<leader>R` restart IPython
  - `Shift-Enter` run cell and move to next, `Ctrl-Enter` run cell
  - `F9` run selection/current line
  - `F12` toggle breakpoint, `Ctrl-F10`/`F10` step over, `F11` step into, `Shift-F11` step out, `Ctrl-F12`/`F8` continue
  - `<leader>p` run profiler (see below), `F1` file tree
- Debugger: Python via nvim-dap + debugpy (pip into the user env), C/C++ via gdb (`gdb --interpreter=dap` or cpptools-free `nvim-dap` gdb adapter, gdb ≥14; else fallback to a tmux pane running `gdb -tui`).
- Profiler: `<leader>p` runs `%prun` / `%lprun` (line_profiler optional) on file/cell in the IPython pane; for C/C++ `perf`/`gprof` target in Makefile helper (`<leader>P`), output in a pane.
- Plots: set `MPLBACKEND=Agg` on remote (auto-detected by `$SSH_CONNECTION`); IPython startup file patches `plt.show()` to save to `./_plots/NNN.png` and print the path; `bin/wren-plot` opens it locally (`xdg-open`/`eog`) or prints the path/scp hint remotely.

### C / C++
- `F5` on `.c/.cpp` = compile current file (`gcc/g++ -g -O0 -Wall -Wextra`) to `./build/<name>` and run in a bottom tmux pane.
- `<leader>m` = `make` (errors parsed into quickfix, click/`Enter` to jump); `<leader>M` = `make clean`.
- clangd diagnostics + completion; `:ClangdSwitchSourceHeader` bound to `<leader>h`.
- Formatting via clang-format if present (optional).

### Clipboard
- Local (Wayland): install `wl-clipboard`; nvim `clipboard` provider auto-detects; tmux copy-pipe to `wl-copy`.
- Remote: nvim built-in OSC52 (`vim.ui.clipboard.osc52`, nvim ≥0.10; for 0.9 use `nvim-osc52` plugin) + tmux `set-clipboard on` + `allow-passthrough`. Requires OSC52-capable local terminal. GNOME Terminal does not support it, so spec recommends installing **kitty** (optional step in `install.sh --kitty` or docs); fallback is Shift+drag select + Ctrl+Shift+C.
- Documented in README with a test command.

### install.sh (idempotent, no root)
1. Detect host: `module avail`, existing `python`, `conda`, `git`, glibc version, internet reachability.
2. Install into `~/.local` (or a conda env `wren`): neovim, tmux (if missing/old), ripgrep, clangd, ipython, debugpy, python-lsp-server/ruff. Prefer conda/micromamba from `module load`ed anaconda; fall back to prebuilt static tarballs.
3. Symlink `nvim/` to `~/.config/nvim`, `tmux.conf` to `~/.tmux.conf` (back up existing; the current `set -g mouse on` is subsumed), `bin/*` to `~/.local/bin`.
4. Headless plugin sync (`nvim --headless "+Lazy! sync" +qa`).
5. Flags: `--local` (apt hint for wl-clipboard, gdb), `--remote`, `--offline` (use cached plugins), `--kitty`.
6. Prints a post-install check (`wren --doctor`) listing which components succeeded.
- Local-vs-remote differences handled by runtime detection in config, not by branching repos.

## Implementation steps (after approval)
1. Create `~/wren-ide/`, write SPEC.md (this content) + CHEATSHEET.md (Spyder-key to nvim map, minimal vim survival keys).
2. Write tmux.conf and nvim Lua modules; `bin/wren`, `wren-send`, `wren-plot`.
3. Write `install.sh` and `doctor` check.
4. Test locally; back up existing `~/.tmux.conf` first.
5. `git init`, commit; document cloning on a cluster.

## Verification
- Local: `./install.sh --local`, then `wren ~/some-project`: open `.py`, `Shift-Enter` runs a `# %%` cell and variables persist in IPython; `F12` + `F5` hits a breakpoint in debugpy; `plt.show()` produces `_plots/001.png`.
- C: open a `.cpp`, `F5` compiles/runs; `<leader>m` with a Makefile populates quickfix on an error; clangd shows diagnostics.
- Mouse: click files in tree, drag-resize panes, scroll.
- Clipboard: copy in nvim, paste in another app and vice versa, local and via `ssh localhost`; OSC52 test from kitty.
- Remote: fresh account / container without root: clone, `./install.sh --remote`, `wren --doctor` all green; reattach after dropping ssh.

## Open items (defaults chosen; shout if wrong)
- Terminal-based debugger UI limited vs Spyder (no variable explorer was requested; `%whos` and dap-ui scopes cover it).
- Pyright skipped unless node exists; python-lsp-server default.
- Keep prefix Ctrl-b; F-key collisions in GNOME Terminal (F1 help, F10 menu, F11 fullscreen) disabled by turning off menu accelerators/shortcut in terminal prefs, or use leader fallbacks.

---
## As built (deviations from the plan above)
- Requires Neovim >= 0.10 (clipboard OSC52 via `vim.base64`, `vim.snippet`, new LSP/diagnostic APIs). On older nvim the
  config loads core features only and `wren --doctor` flags it; install.sh provides a user-space nvim from conda-forge.
- Own OSC52 provider (no plugin). Own tmux<->IPython bridge in Lua (`lua/ide/tmux.lua`, `ipython.lua`), no vim-slime.
- Panes are tracked through tmux session variables `IDE_PANE_IPY` / `IDE_PANE_RUN`; missing panes are recreated on demand,
  so it also works if nvim was not started by `wren`.
- Treesitter and mason omitted on purpose (fragile offline / on old glibc); tools come from one conda-forge env.
- Key changes vs. the plan: debug start is `Space d` (Ctrl-F5 is unreliable in terminals); restart console is `Space R`;
  F8 = continue. Shift/Ctrl-Enter work only in terminals/tmux that pass extended keys; Alt-Enter and `Space n/c` always work.
- Python debugger adapter runs in `~/.local/ide-env`; the debuggee uses the python of your active conda/venv/module.
- Verified locally with an isolated tmux server: cell send, state persistence, indented-block paste, plot saving.

## Changes after first install
- `Space r`/`F5` on Python files now sends `%cd -q <file dir>` before `%run -i` (disable: `vim.g.ide_cd_on_run = false`
  in `~/.ide.local.lua`). C/C++ run behaviour unchanged. `Space cd` does only the cd.
- Tabs: bufferline.nvim in buffer mode (one tab per file, clickable, x / middle-click closes, offset past the tree).
  `lua/ide/tabs.lua` closes a buffer without closing windows and prompts on unsaved changes. Quickfix close moved to `Space X`.
- Pending decision: highlight copies of the selection (see discussion; plain `*`/`/` search works today).
- ruff F401/I001 were briefly silenced, then re-enabled (default ruff rules apply).
- Profiler fixes: %%prun cell needs two extra Enters; gprof uses -b -p (flat profile only).
- The launcher is now `wren` (was `ide`); helpers are wren-doctor/-plot/-ipython/-clip/-tmuxver and sessions are named wren-<folder>. Internal names (IDE_* variables, ~/.local/ide-env, ~/.ide.local.lua, lua/ide/) are unchanged.
