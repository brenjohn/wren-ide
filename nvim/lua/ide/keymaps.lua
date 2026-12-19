-- Spyder-style keys. Where a terminal cannot deliver the Spyder chord there is a <leader> (Space) fallback.
local map = vim.keymap.set
local ipy = require("ide.ipython")
local build = require("ide.build")

local function ft_is_c() local f = vim.bo.filetype return f == "c" or f == "cpp" end

-- ---- save / quit (non-modal-friendly) --------------------------------------
map({ "n", "i", "v" }, "<C-s>", "<Cmd>update<CR><Esc>", { desc = "Save" })
map("n", "<leader>w", "<Cmd>update<CR>", { desc = "Save" })
map("n", "<leader>q", "<Cmd>confirm q<CR>", { desc = "Quit window" })
map("n", "<Esc>", "<Cmd>nohlsearch<CR>", { desc = "Clear search highlight" })
map("t", "<Esc><Esc>", [[<C-\><C-n>]], { desc = "Terminal: back to normal mode" })

-- ---- run file (F5) ---------------------------------------------------------
local function run_file()
  if ft_is_c() then build.run_file() else ipy.run_file() end
end
map({ "n", "i" }, "<F5>", run_file, { desc = "Run file" })
map("n", "<leader>r", run_file, { desc = "Run file" })

-- ---- run cell / selection --------------------------------------------------
map("n", "<S-CR>", function() ipy.run_cell(true) end, { desc = "Run cell, go to next" })
map("n", "<M-CR>", function() ipy.run_cell(true) end, { desc = "Run cell, go to next" })
map("n", "<leader>n", function() ipy.run_cell(true) end, { desc = "Run cell, go to next" })
map("n", "<C-CR>", function() ipy.run_cell(false) end, { desc = "Run cell" })
map("n", "<leader>c", function() ipy.run_cell(false) end, { desc = "Run cell" })
map("n", "]]", ipy.next_cell, { desc = "Next cell" })
map("n", "[[", ipy.prev_cell, { desc = "Previous cell" })
map("n", "<F9>", ipy.run_line, { desc = "Run current line" })
map("x", "<F9>", ipy.run_selection, { desc = "Run selection" })
map("n", "<leader>s", ipy.run_line, { desc = "Run current line" })
map("x", "<leader>s", ipy.run_selection, { desc = "Run selection" })

-- ---- IPython pane ----------------------------------------------------------
map("n", "<leader>R", ipy.restart, { desc = "Restart IPython" })
map("n", "<leader>i", ipy.focus, { desc = "Focus IPython pane" })
map("n", "<leader>v", ipy.view_plot, { desc = "View latest plot" })

-- ---- profiling -------------------------------------------------------------
map("n", "<leader>pp", function()
  if ft_is_c() then build.profile() else ipy.profile_file() end
end, { desc = "Profile file (cProfile / gprof)" })
map("n", "<leader>pc", ipy.profile_cell, { desc = "Profile cell (%%prun)" })

-- ---- C / C++ ---------------------------------------------------------------
map("n", "<leader>m", function() build.make() end, { desc = "make" })
map("n", "<leader>M", function() build.make("clean") end, { desc = "make clean" })
map("n", "<leader>h", "<Cmd>ClangdSwitchSourceHeader<CR>", { desc = "Switch header/source" })
map("n", "<leader>X", function() vim.cmd("cclose") end, { desc = "Close quickfix" })

-- ---- debugging (needs nvim-dap; defined in plugins.lua once loaded) ---------
local function dap_call(fn)
  return function()
    local ok, dap = pcall(require, "dap")
    if not ok then vim.notify("nvim-dap not installed (offline?). Run :Lazy sync", vim.log.levels.WARN) return end
    fn(dap)
  end
end
map("n", "<F12>", dap_call(function(d) d.toggle_breakpoint() end), { desc = "Toggle breakpoint" })
map("n", "<leader>b", dap_call(function(d) d.toggle_breakpoint() end), { desc = "Toggle breakpoint" })
map("n", "<leader>B", dap_call(function(d) d.set_breakpoint(vim.fn.input("Condition: ")) end), { desc = "Conditional breakpoint" })
map("n", "<F8>", dap_call(function(d) d.continue() end), { desc = "Debug: continue" })
map("n", "<F10>", dap_call(function(d) d.step_over() end), { desc = "Debug: step over" })
map("n", "<F11>", dap_call(function(d) d.step_into() end), { desc = "Debug: step into" })
map("n", "<S-F11>", dap_call(function(d) d.step_out() end), { desc = "Debug: step out" })
map("n", "<leader>d", function()
  if ft_is_c() then
    build.debug()
  else
    dap_call(function(d)
      local cfg = d.configurations.python and d.configurations.python[1]
      if cfg then d.run(cfg) else d.continue() end
    end)()
  end
end, { desc = "Debug file" })
map("n", "<leader>D", dap_call(function() require("dapui").toggle() end), { desc = "Toggle debug UI" })
map("n", "<leader>dq", dap_call(function(d) d.terminate() end), { desc = "Debug: stop" })
map({ "n", "x" }, "<leader>de", dap_call(function() require("dapui").eval() end), { desc = "Debug: evaluate" })

-- ---- file tree (nvim-tree) ---------------------------------------------------
map("n", "<F1>", "<Cmd>NvimTreeToggle<CR>", { desc = "File tree" })
map("n", "<leader>e", "<Cmd>NvimTreeToggle<CR>", { desc = "File tree" })
map("n", "<leader>E", "<Cmd>NvimTreeFindFile<CR>", { desc = "Reveal file in tree" })

-- ---- tabs (one per open file) -----------------------------------------------
map("n", "<leader>x", function() require("ide.tabs").close() end, { desc = "Close tab" })
map("n", "]b", "<Cmd>bnext<CR>", { desc = "Next tab" })
map("n", "[b", "<Cmd>bprevious<CR>", { desc = "Previous tab" })
for i = 1, 9 do
  map("n", "<leader>" .. i, function() pcall(vim.cmd, "BufferLineGoToBuffer " .. i) end, { desc = "Go to tab " .. i })
end
map("n", "<leader>cd", ipy.cd_here, { desc = "cd IPython to this file's folder" })
