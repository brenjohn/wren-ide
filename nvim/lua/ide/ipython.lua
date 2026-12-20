-- Spyder-style "run in persistent IPython" via a tmux pane.
local T = require("ide.tmux")
local M = {}

local function dedent(text)
  local lines = vim.split(text, "\n", { plain = true })
  local min
  for _, l in ipairs(lines) do
    if l:match("%S") then
      local ind = #l:match("^%s*")
      min = (min == nil or ind < min) and ind or min
    end
  end
  if min and min > 0 then
    for i, l in ipairs(lines) do lines[i] = l:sub(min + 1) end
  end
  return table.concat(lines, "\n")
end

function M.send(text)
  local pane = T.pane("IPY")
  if not pane then return end
  T.paste(pane, dedent(text))
end

function M.restart()
  local pane = T.pane("IPY")
  if pane then T.run({ "respawn-pane", "-k", "-t", pane }) end
end

function M.focus()
  local pane = T.pane("IPY")
  if pane then T.focus(pane) end
end

-- ---- cells: lines starting with "# %%" ------------------------------------
local function is_marker(l) return l:match("^#%s*%%%%") ~= nil end

local function cell_range(lnum)
  local last = vim.api.nvim_buf_line_count(0)
  local s, e = 1, last
  for i = lnum, 1, -1 do
    if is_marker(vim.fn.getline(i)) then s = i + 1 break end
  end
  for i = lnum + 1, last do
    if is_marker(vim.fn.getline(i)) then e = i - 1 break end
  end
  return s, e
end

function M.next_cell()
  local last = vim.api.nvim_buf_line_count(0)
  for i = vim.fn.line(".") + 1, last do
    if is_marker(vim.fn.getline(i)) then vim.api.nvim_win_set_cursor(0, { math.min(i + 1, last), 0 }) return end
  end
end

function M.prev_cell()
  local cur = vim.fn.line(".")
  local s = cell_range(cur)
  if cur > s then vim.api.nvim_win_set_cursor(0, { s, 0 }) return end
  if s <= 2 then vim.api.nvim_win_set_cursor(0, { 1, 0 }) return end
  local ps = cell_range(s - 2)
  vim.api.nvim_win_set_cursor(0, { ps, 0 })
end

function M.cell_text()
  local s, e = cell_range(vim.fn.line("."))
  return table.concat(vim.api.nvim_buf_get_lines(0, s - 1, e, false), "\n"), s, e
end

function M.run_cell(advance)
  local text, _, e = M.cell_text()
  if text:match("%S") then M.send(text) end
  if advance then
    local last = vim.api.nvim_buf_line_count(0)
    -- jump past the next marker into the next cell (or stay at the end)
    local target = math.min(e + 2, last)
    vim.api.nvim_win_set_cursor(0, { target, 0 })
  end
end

function M.run_line() M.send(vim.fn.getline(".")) end

-- Call from a visual-mode mapping: sends the selected lines.
function M.run_selection()
  vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes("<Esc>", true, false, true), "nx", false)
  local s, e = vim.fn.line("'<"), vim.fn.line("'>")
  M.send(table.concat(vim.api.nvim_buf_get_lines(0, s - 1, e, false), "\n"))
end

local function q(path) return '"' .. path:gsub('"', '\\"') .. '"' end

function M.run_file()
  vim.cmd("silent! update")
  local pane = T.pane("IPY")
  if not pane then return end
  if vim.g.ide_cd_on_run ~= false then
    T.type(pane, "%cd -q " .. q(vim.fn.expand("%:p:h")))
  end
  T.type(pane, "%run " .. (vim.g.ide_run_flags or "-i") .. " " .. q(vim.fn.expand("%:p")))
end

function M.cd_here()
  local pane = T.pane("IPY")
  if not pane then return end
  T.type(pane, "%cd " .. q(vim.fn.expand("%:p:h")))
end

function M.profile_file()
  vim.cmd("silent! update")
  local pane = T.pane("IPY")
  if not pane then return end
  if vim.g.ide_cd_on_run ~= false then
    T.type(pane, "%cd -q " .. q(vim.fn.expand("%:p:h")))
  end
  T.type(pane, "%run -p -s cumulative -l 30 " .. q(vim.fn.expand("%:p")))
end

function M.profile_cell()
  local text = M.cell_text()
  local pane = T.pane("IPY")
  if not pane then return end
  T.paste(pane, "%%prun -s cumulative -l 30\n" .. text)
  T.run({ "send-keys", "-t", pane, "Enter", "Enter" }) -- cell magics need blank lines to execute
end

function M.view_plot()
  local out = vim.fn.system({ vim.g.ide_home .. "/bin/wren-plot" })
  vim.notify(vim.trim(out))
end

return M
