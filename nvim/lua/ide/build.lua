-- C / C++ : compile-and-run current file, make, profile, debug (gdb).
local T = require("ide.tmux")
local M = {}

local function q(s) return vim.fn.shellescape(s) end

local function toolchain()
  local ft = vim.bo.filetype
  if ft == "c" then
    return (vim.env.CC or "gcc"), "-std=gnu17"
  end
  return (vim.env.CXX or "g++"), "-std=gnu++17"
end

local function target()
  local dir = vim.fn.expand("%:p:h") .. "/build"
  return dir, dir .. "/" .. vim.fn.expand("%:t:r")
end
M.target = function() local _, t = target() return t end

-- Compile current file; fill quickfix with diagnostics. Returns true on success.
function M.compile(extra_flags, out_suffix)
  vim.cmd("silent! update")
  local cc, std = toolchain()
  local dir, exe = target()
  exe = exe .. (out_suffix or "")
  vim.fn.mkdir(dir, "p")
  local flags = vim.g.ide_cflags or "-g -O0 -Wall -Wextra"
  local cmd = string.format("%s %s %s %s %s -o %s -lm 2>&1", cc, std, flags, extra_flags or "",
    q(vim.fn.expand("%:p")), q(exe))
  local lines = vim.fn.systemlist(cmd)
  local failed = vim.v.shell_error ~= 0
  vim.fn.setqflist({}, " ", { title = cmd, lines = lines, efm = vim.o.errorformat })
  if failed then
    vim.cmd("copen")
    vim.notify("Compile failed (see quickfix: <Enter> jumps to the error)", vim.log.levels.ERROR)
    return false, exe
  end
  if #lines > 0 then vim.cmd("copen | wincmd p") else vim.cmd("cclose") end
  return true, exe
end

function M.run_in_pane(cmd)
  local pane = T.pane("RUN")
  if not pane then return end
  T.type(pane, "clear; " .. cmd)
end

function M.run_file()
  local ok, exe = M.compile()
  if ok then M.run_in_pane(q(exe)) end
end

function M.make(target_name)
  vim.cmd("silent! wall")
  vim.cmd("silent! make! " .. (target_name or ""))
  vim.cmd("cwindow")
  vim.cmd("redraw!")
end

-- gprof: build with -pg, run, print the flat profile in the run pane
function M.profile()
  local ok, exe = M.compile("-pg -O2", "_prof")
  if ok then
    M.run_in_pane(string.format("%s && gprof -b -p %s gmon.out 2>/dev/null | head -20", q(exe), q(exe)))
  end
end

-- Debug build then hand to nvim-dap (gdb >= 14) or built-in :Termdebug.
local function gdb_major()
  if vim.fn.executable("gdb") == 0 then return 0 end
  local v = vim.fn.system({ "gdb", "--version" }):match("(%d+)%.%d+")
  return tonumber(v) or 0
end

function M.debug()
  local ok, exe = M.compile()
  if not ok then return end
  if gdb_major() >= 14 and pcall(require, "dap") then
    local dap = require("dap")
    dap.run({
      name = "gdb: " .. exe, type = "gdb", request = "launch", program = exe,
      cwd = vim.fn.getcwd(), stopAtBeginningOfMainSubprogram = false,
    })
  elseif vim.fn.executable("gdb") == 1 then
    vim.cmd("packadd termdebug")
    vim.cmd("Termdebug " .. vim.fn.fnameescape(exe))
    vim.notify("gdb < 14: using :Termdebug (type 'start' in the gdb window; :Break, :Over, :Step, :Continue)")
  else
    vim.notify("gdb not found (module load gdb)", vim.log.levels.ERROR)
  end
end

vim.api.nvim_create_user_command("Run", function(o) M.run_in_pane(o.args) end,
  { nargs = "+", desc = "Run a shell command in the bottom run pane" })

return M
