# Cheat sheet

Leader key = **Space**. Mouse works everywhere: click to place the cursor / focus panes / open files in the tree,
drag pane borders to resize, wheel to scroll, drag to select. Press Space and wait: which-key lists what's available.

## Spyder → here
| Spyder | Key | Fallback (always works) |
|---|---|---|
| Run file (F5) | `F5` | `Space r` |
| Run cell (Ctrl+Enter) | `Ctrl-Enter` | `Space c` |
| Run cell + advance (Shift+Enter) | `Shift-Enter` or `Alt-Enter` | `Space n` |
| Run line / selection (F9) | `F9` (select with mouse or `V`) | `Space s` |
| Next / previous cell | `]]` / `[[` | |
| Toggle breakpoint (F12) | `F12` | `Space b` |
| Debug file | | `Space d` (Python: debugpy, C/C++: gdb) |
| Continue / step over / into / out | `F8` / `F10` / `F11` / `Shift-F11` | |
| Debug UI / evaluate / stop | | `Space D` / `Space de` / `Space dq` |
| Profile file / cell | | `Space pp` / `Space pc` |
| Restart console | | `Space R` |
| File explorer | `F1` | `Space e` (`Space E` reveals current file) |
| View latest plot | | `Space v` (or run `wren-plot` in a shell) |
| Open file in a tab | click it in the tree | tabs sit above the editor; click a tab to switch |
| Close tab | click its `×` or middle-click | `Space x` (asks before discarding changes) |
| Next / previous tab, jump to tab N | `]b` / `[b` | `Space 1`..`Space 9` |
| cd IPython to this file's folder | | `Space cd` (`Space r` does this automatically) |

Shift/Ctrl-Enter and F-keys depend on the terminal. In GNOME Terminal F1/F10/F11 are grabbed
(Preferences → Shortcuts: disable "Enable shortcuts", turn off the menu accelerator) — otherwise use the Space keys.

Cells are lines starting with `# %%` (highlighted). Plots: `plt.show()` saves to `./_plots/NNN.png`.

## C / C++
`F5` compile current file (`-g -O0 -Wall -Wextra`, output `build/<name>`) and run in the bottom pane; errors go to the
quickfix list (`Enter` jumps, `Space X` closes). `Space m` / `Space M` = `make` / `make clean`. `Space h` header↔source.
`Space pp` = gprof. `:Run <cmd>` runs any command in the bottom pane. Debugger: gdb ≥14 via DAP; older gdb → `:Termdebug`.
For clangd on Makefile projects create `compile_commands.json` (`bear -- make`) or a `compile_flags.txt` with your `-I`/`-D` flags.

## Code intelligence
`gd` definition · `gr` references · `K` docs · `Space rn` rename · `Space ca` code action · `Space f` format ·
`]d` `[d` diagnostics · `Space k` show diagnostic · `Tab`/`Enter` completion · `gc` comment (line/selection) ·
`]c` `[c` git hunks · `Space gp` preview hunk · `Space gb` blame.

## Vim survival kit
| | |
|---|---|
| `i` / `Esc` | insert mode / back to normal |
| `Ctrl-s` | save (works in every mode) |
| `:q` `:wq` `:q!` | quit / save+quit / quit without saving (or `Space q`) |
| `u`, `Ctrl-r` | undo, redo |
| `v`, `V` | select characters / lines, then `y` copy, `d` cut, `p` paste |
| `/text`, `n` | search, next match |
| `Ctrl-w` + `h/j/k/l` | move between nvim splits (or click) |
| `gg`, `G`, `0`, `$` | top, bottom, line start, line end |
| `:e file` | open file (Tab completes) |

Clipboard: yanks go to the system clipboard (`unnamedplus`). Over ssh they travel by OSC52 — needs kitty/wezterm/iTerm2
locally. To paste *into* nvim from another app use the terminal paste (Ctrl+Shift+V in insert mode).

## tmux (prefix = Ctrl-b)
`Ctrl-b |` / `-` split · `Alt-arrows` move between panes · `Ctrl-b d` detach (everything keeps running) ·
`Ctrl-b z` zoom/unzoom the current pane (hide IPython for more editor room) · `wren` again to reattach · `Ctrl-b [` scroll/copy mode (or mouse wheel) · `Ctrl-b r` reload config.

## Debugger and profiler notes
`Space r` runs in IPython (no breakpoints); `Space d` runs under the debugger (breakpoints work, separate process).
Type commands in the REPL panel (`dap>`; click, press `i`). Program `input()` goes in the console panel.
`Space pp` profiles the file (cProfile / gprof), `Space pc` profiles the current `# %%` cell (run earlier cells first).
