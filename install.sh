#!/usr/bin/env bash
# wren-ide installer. Idempotent, needs no root.
#
#   ./install.sh [--local|--remote] [--offline] [--no-env] [--kitty] [--help]
#
#   --offline   do not download anything (assumes ide-env and plugins already exist)
#   --no-env    skip creating the conda-forge tool env (use tools already on PATH)
#   --kitty     print how to get clipboard-over-ssh with kitty (local machine)
#
# Tool env (nvim>=0.10, tmux, ripgrep, clangd, ruff, python-lsp-server, debugpy, ipython)
# is created at $IDE_ENV (default ~/.local/ide-env) from conda-forge with micromamba/mamba/conda,
# so it works on clusters with old glibc and without root.
set -euo pipefail

IDE_HOME="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
[ -d "$IDE_HOME/nvim" ] && [ -d "$IDE_HOME/bin" ] || { echo "install.sh: cannot locate the repo (got $IDE_HOME); run it as ./install.sh from the repo" >&2; exit 1; }
IDE_ENV="${IDE_ENV:-$HOME/.local/ide-env}"
BIN="$HOME/.local/bin"
offline=0; skip_env=0; kitty=0

for a in "$@"; do
  case "$a" in
    --local|--remote) ;;                       # accepted; behaviour is auto-detected at runtime
    --offline) offline=1 ;;
    --no-env) skip_env=1 ;;
    --kitty) kitty=1 ;;
    -h|--help) sed -n '2,12p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "unknown option: $a" >&2; exit 2 ;;
  esac
done

say()  { printf '\033[1m==> %s\033[0m\n' "$*"; }
warn() { printf '\033[33mwarning:\033[0m %s\n' "$*" >&2; }
mkdir -p "$BIN"

# ---------------------------------------------------------------- 1. tool env
find_solver() {
  for s in micromamba mamba conda; do command -v "$s" >/dev/null 2>&1 && { echo "$s"; return; }; done
  [ -x "$HOME/.local/bin/micromamba" ] && echo "$HOME/.local/bin/micromamba"
}

make_env() {
  if [ -x "$IDE_ENV/bin/nvim" ] && [ -x "$IDE_ENV/bin/tmux" ]; then
    say "tool env already present at $IDE_ENV (re-run with a fresh IDE_ENV to rebuild)"; return
  fi
  [ "$offline" = 1 ] && { warn "--offline and no tool env: skipping"; return; }
  local solver; solver="$(find_solver || true)"
  if [ -z "$solver" ]; then
    say "no conda/mamba found; fetching micromamba"
    case "$(uname -m)" in x86_64) arch=linux-64;; aarch64) arch=linux-aarch64;; ppc64le) arch=linux-ppc64le;;
      *) warn "unsupported arch $(uname -m)"; return;; esac
    tmp="$(mktemp -d)"
    if curl -fsSL "https://micro.mamba.pm/api/micromamba/$arch/latest" | tar -xj -C "$tmp" bin/micromamba; then
      install -m755 "$tmp/bin/micromamba" "$BIN/micromamba"; solver="$BIN/micromamba"
    else warn "could not download micromamba (no internet?)"; return; fi
    rm -rf "$tmp"
  fi
  say "creating $IDE_ENV with $solver (conda-forge only)"
  "$solver" create -y -p "$IDE_ENV" -c conda-forge --override-channels \
    python=3.12 nvim tmux ripgrep clang-tools ruff python-lsp-server debugpy ipython \
    || { warn "env creation failed; continuing with tools already on PATH"; return; }
}

[ "$skip_env" = 1 ] || make_env

# link the tools (not python/ipython: those must come from *your* science env)
if [ -d "$IDE_ENV/bin" ]; then
  for t in nvim tmux rg clangd clang-format ruff pylsp; do
    [ -x "$IDE_ENV/bin/$t" ] && ln -sfn "$IDE_ENV/bin/$t" "$BIN/$t"
  done
fi

# ---------------------------------------------------------------- 2. links
backup_link() {  # backup_link TARGET LINKNAME
  local target="$1" link="$2"
  if [ -e "$link" ] && [ ! -L "$link" ]; then
    local b="$link.bak.$(date +%Y%m%d%H%M%S)"; mv "$link" "$b"; say "backed up $link -> $b"
  fi
  mkdir -p "$(dirname "$link")"; ln -sfn "$target" "$link"
}
say "linking configs"
backup_link "$IDE_HOME/nvim" "$HOME/.config/nvim"
backup_link "$IDE_HOME/tmux/tmux.conf" "$HOME/.tmux.conf"
# remove links from earlier versions (the command used to be called ide / ide-*)
for old in ide ide-clip ide-doctor ide-ipython ide-plot ide-tmuxver; do
  if [ -L "$BIN/$old" ] && [[ "$(readlink "$BIN/$old")" == "$IDE_HOME"/bin/* ]]; then rm -f "$BIN/$old"; fi
done
for f in "$IDE_HOME"/bin/*; do ln -sfn "$f" "$BIN/$(basename "$f")"; done

# PATH for future shells
if ! grep -q 'wren-ide' "$HOME/.bashrc" 2>/dev/null; then
  printf '\n# wren-ide\ncase ":$PATH:" in *":$HOME/.local/bin:"*) ;; *) export PATH="$HOME/.local/bin:$PATH";; esac\n' >> "$HOME/.bashrc"
  say "added ~/.local/bin to PATH in ~/.bashrc"
fi
export PATH="$BIN:$PATH"

# ---------------------------------------------------------------- 3. plugins
if command -v nvim >/dev/null 2>&1; then
  if [ "$offline" = 1 ] && [ ! -d "$HOME/.local/share/nvim/lazy" ]; then
    warn "--offline: plugins not installed; copy ~/.local/share/nvim/lazy from a machine that has them"
  else
    say "installing nvim plugins"
    timeout 600 nvim --headless "+Lazy! sync" +qa 2>&1 | tail -5 || warn "plugin sync had problems; open nvim and run :Lazy"
    echo
  fi
fi

# ---------------------------------------------------------------- 4. hints
if [ -z "${SSH_CONNECTION:-}" ]; then
  if ! command -v wl-copy >/dev/null && ! command -v xclip >/dev/null; then
    warn "no clipboard tool: run  sudo apt install wl-clipboard  (Wayland) or xclip (X11)"
  fi
fi
if [ "$kitty" = 1 ]; then
  cat <<'EOF'

Clipboard over ssh needs an OSC52-capable terminal. GNOME Terminal is not one; kitty is:
  sudo apt install kitty                  # local machine
  # ssh from kitty with:  kitten ssh host    (installs kitty's terminfo remotely)
  #   or:                 TERM=xterm-256color ssh host
  # kitty.conf default already allows OSC52 writes (clipboard_control write-clipboard write-primary)
EOF
fi
cat <<EOF

On GNOME Terminal, F1/F10/F11 are grabbed by the terminal (help/menu/fullscreen).
Either disable "Enable shortcuts" / the menu accelerator in Preferences, or use the Space-leader keys
(see CHEATSHEET.md).

EOF
say "checking"
"$IDE_HOME/bin/wren-doctor" || true
echo
echo "Start with:  wren ~/my-project      (re-attach any time with the same command)"
