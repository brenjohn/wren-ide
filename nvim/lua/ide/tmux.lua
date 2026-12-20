-- Tiny tmux helper: find/create companion panes and paste text into them.
local M = {}

local function tmux(args, input)
  local cmd = vim.list_extend({ "tmux" }, args)
  local out = vim.fn.system(cmd, input)
  return vim.v.shell_error == 0, vim.trim(out)
end
M.run = tmux

function M.available() return vim.env.TMUX ~= nil end

local function alive(id)
  local ok, out = tmux({ "display-message", "-p", "-t", id, "#{pane_id}" })
  return ok and out == id
end

-- kind: "IPY" (IPython, right) or "RUN" (shell, bottom). Returns pane id or nil.
function M.pane(kind)
  if not M.available() then
    vim.notify("Not inside tmux: start with `wren` so the IPython/run panes exist", vim.log.levels.WARN)
    return nil
  end
  local var = "IDE_PANE_" .. kind
  local ok, out = tmux({ "show-environment", var })
  local id = ok and out:match("=(%%%d+)$")
  if id and alive(id) then return id end

  local split, cmd
  if kind == "IPY" then
    split = { "-h", "-l", "40%" }
    cmd = vim.g.ide_home .. "/bin/wren-ipython"
  else
    split = { "-v", "-l", "30%" }
    cmd = nil
  end
  local base = { "split-window", "-d", "-t", vim.env.TMUX_PANE, "-c", vim.fn.getcwd(), "-P", "-F", "#{pane_id}" }
  local args = vim.list_extend(vim.list_extend(vim.deepcopy(base), split), cmd and { cmd } or {})
  ok, out = tmux(args)
  if not ok then -- older tmux: -l takes no percentages; use -p
    split[#split - 1] = "-p"
    split[#split] = kind == "IPY" and "40" or "30"
    args = vim.list_extend(vim.list_extend(vim.deepcopy(base), split), cmd and { cmd } or {})
    ok, out = tmux(args)
  end
  if not ok then vim.notify("tmux split failed: " .. out, vim.log.levels.ERROR) return nil end
  tmux({ "set-environment", var, out })
  return out
end

-- Paste text into a pane using bracketed paste, then press Enter to run it.
function M.paste(pane, text, opts)
  opts = opts or {}
  text = text:gsub("\n+$", "")
  tmux({ "load-buffer", "-b", "ide", "-" }, text)
  tmux({ "paste-buffer", "-p", "-d", "-b", "ide", "-t", pane })
  if opts.enter ~= false then
    tmux({ "send-keys", "-t", pane, "Enter" })
    -- a block ending in an indented line needs a second Enter to execute in IPython
    local last = text:match("([^\n]*)$")
    if last:match("^%s") then tmux({ "send-keys", "-t", pane, "Enter" }) end
  end
end

-- Type a one-line shell/IPython command and press Enter.
function M.type(pane, line)
  tmux({ "send-keys", "-t", pane, "-l", line })
  tmux({ "send-keys", "-t", pane, "Enter" })
end

function M.focus(pane) tmux({ "select-pane", "-t", pane }) end

return M
