-- System clipboard everywhere.
--  * local desktop with wl-copy/xclip : nvim's normal provider (auto-detected)
--  * ssh / no clipboard tool          : OSC52 escape sequence (tmux forwards it with set-clipboard on)
vim.opt.clipboard = "unnamedplus"

local function have_local_tool()
  if vim.env.SSH_CONNECTION or vim.env.SSH_TTY then return false end
  if vim.env.WAYLAND_DISPLAY and vim.fn.executable("wl-copy") == 1 then return true end
  if vim.env.DISPLAY and (vim.fn.executable("xclip") == 1 or vim.fn.executable("xsel") == 1) then return true end
  return false
end

if not have_local_tool() then
  local function copy(lines, _)
    local text = table.concat(lines, "\n")
    local b64 = vim.base64 and vim.base64.encode(text) or ""
    if b64 == "" then return end
    -- 0.10+: v:stderr is the TUI's terminal channel
    vim.api.nvim_chan_send(vim.v.stderr, "\027]52;c;" .. b64 .. "\027\\")
  end
  local function paste()
    -- terminals rarely allow reading the clipboard; paste what nvim last yanked.
    -- To paste from outside use the terminal's paste (Ctrl+Shift+V / middle-click).
    return { vim.fn.split(vim.fn.getreg(""), "\n"), vim.fn.getregtype("") }
  end
  vim.g.clipboard = {
    name = "ide-osc52",
    copy = { ["+"] = copy, ["*"] = copy },
    paste = { ["+"] = paste, ["*"] = paste },
  }
end
