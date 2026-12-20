local o = vim.opt

o.mouse = "a"                 -- click, drag, scroll, resize splits, click in trees
o.number = true
o.signcolumn = "yes"
o.cursorline = true
o.splitright = true
o.splitbelow = true
o.termguicolors = true
o.ignorecase = true
o.smartcase = true
o.hlsearch = true
o.scrolloff = 4
o.updatetime = 300
o.timeoutlen = 500
o.ttimeoutlen = 10
o.expandtab = true
o.shiftwidth = 4
o.tabstop = 4
o.smartindent = true
o.wrap = false
o.undofile = true
o.hidden = true
o.autoread = true
o.confirm = true              -- ask instead of failing on unsaved buffers
o.completeopt = { "menu", "menuone", "noselect" }
o.list = true
o.listchars = { tab = "» " }   -- show tabs only (trailing-space dots removed)
o.colorcolumn = "100"

-- reload files changed on disk (e.g. after running a formatter in another pane)
vim.api.nvim_create_autocmd({ "FocusGained", "BufEnter" }, { command = "silent! checktime" })

-- Make `# %%` cell separators stand out in Python files
vim.api.nvim_create_autocmd("FileType", {
  pattern = "python",
  callback = function()
    vim.fn.matchadd("IdeCell", [[^#\s*%%.*$]])
  end,
})
vim.api.nvim_set_hl(0, "IdeCell", { bold = true, fg = "#e5c07b", underline = true })

pcall(vim.cmd.colorscheme, "habamax")
vim.api.nvim_set_hl(0, "IdeCell", { bold = true, fg = "#e5c07b", underline = true })
