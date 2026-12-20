-- Plugins via lazy.nvim (bootstrapped with git on first start; lockfile is committed).
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not (vim.uv or vim.loop).fs_stat(lazypath) then
  local out = vim.fn.system({ "git", "clone", "--filter=blob:none", "--branch=stable",
    "https://github.com/folke/lazy.nvim.git", lazypath })
  if vim.v.shell_error ~= 0 then error("could not clone lazy.nvim (offline?): " .. out) end
end
vim.opt.rtp:prepend(lazypath)

local function exe(x) return vim.fn.executable(x) == 1 end

require("lazy").setup({
  -- file tree with mouse support
  {
    "nvim-tree/nvim-tree.lua",
    config = function()
      local api = require("nvim-tree.api")
      require("nvim-tree").setup({
        view = { width = 32 },
        renderer = { icons = {
          show = { file = false, folder = false, folder_arrow = true, git = true },
          -- plain characters: no Nerd Font needed
          glyphs = {
            folder = { arrow_closed = ">", arrow_open = "v" },
            modified = "*", bookmark = "b", hidden = ".",
            git = { unstaged = "M", staged = "S", unmerged = "!", renamed = "R",
                    untracked = "U", deleted = "D", ignored = "i" },
          },
        } },
        update_focused_file = { enable = true },
        filters = { dotfiles = false },
        on_attach = function(bufnr)
          api.config.mappings.default_on_attach(bufnr)
          -- single click opens files / toggles folders
          vim.keymap.set("n", "<LeftRelease>", function()
            if vim.fn.mode() == "n" then api.node.open.edit() end
          end, { buffer = bufnr, desc = "Open on click" })
        end,
      })
    end,
  },

  {
    "akinsho/bufferline.nvim",
    version = "*",
    config = function()
      local close = function(n) require("ide.tabs").close(n) end
      require("bufferline").setup({ options = {
        mode = "buffers",
        close_command = close,
        right_mouse_command = nil,
        middle_mouse_command = close,
        buffer_close_icon = "×",
        modified_icon = "●",
        show_buffer_icons = false,
        color_icons = false,
        diagnostics = false,
        max_name_length = 30,
        tab_size = 20,
        separator_style = "thin",
        always_show_bufferline = true,
        offsets = { { filetype = "NvimTree", text = "Files", separator = true } },
      } })
    end,
  },
  { "nvim-lualine/lualine.nvim", opts = { options = { icons_enabled = false, theme = "auto", component_separators = "|", section_separators = "" } } },
  { "folke/which-key.nvim", event = "VeryLazy", opts = { icons = { mappings = false } } },
  {
    "lewis6991/gitsigns.nvim",
    opts = {
      on_attach = function(b)
        local gs = require("gitsigns")
        local m = function(l, r, d) vim.keymap.set("n", l, r, { buffer = b, desc = d }) end
        m("]c", function() gs.nav_hunk("next") end, "Next hunk")
        m("[c", function() gs.nav_hunk("prev") end, "Prev hunk")
        m("<leader>gp", gs.preview_hunk, "Preview hunk")
        m("<leader>gb", gs.blame_line, "Blame line")
        m("<leader>gr", gs.reset_hunk, "Reset hunk")
        m("<leader>gd", gs.diffthis, "Diff this")
      end,
    },
  },

  -- completion + LSP
  {
    "hrsh7th/nvim-cmp",
    dependencies = { "hrsh7th/cmp-nvim-lsp", "hrsh7th/cmp-buffer", "hrsh7th/cmp-path" },
    config = function()
      local cmp = require("cmp")
      cmp.setup({
        snippet = { expand = function(a) vim.snippet.expand(a.body) end },
        mapping = cmp.mapping.preset.insert({
          ["<CR>"] = cmp.mapping.confirm({ select = false }),
          ["<Tab>"] = cmp.mapping(function(fb) if cmp.visible() then cmp.select_next_item() else fb() end end, { "i", "s" }),
          ["<S-Tab>"] = cmp.mapping(function(fb) if cmp.visible() then cmp.select_prev_item() else fb() end end, { "i", "s" }),
          ["<C-Space>"] = cmp.mapping.complete(),
        }),
        sources = { { name = "nvim_lsp" }, { name = "path" }, { name = "buffer", keyword_length = 3 } },
      })
    end,
  },
  {
    "neovim/nvim-lspconfig",
    dependencies = { "hrsh7th/cmp-nvim-lsp" },
    config = function()
      local caps = require("cmp_nvim_lsp").default_capabilities()
      local function setup(name, cfg)
        cfg = vim.tbl_extend("force", { capabilities = caps }, cfg or {})
        if vim.lsp.config and vim.lsp.enable then -- Neovim 0.11+
          vim.lsp.config(name, cfg)
          vim.lsp.enable(name)
        else
          require("lspconfig")[name].setup(cfg)
        end
      end

      if exe("clangd") then
        setup("clangd", { cmd = { "clangd", "--background-index", "--clang-tidy=false", "--header-insertion=never" } })
      end
      if exe("pyright-langserver") then
        setup("pyright")
      elseif exe("pylsp") then
        setup("pylsp", { settings = { pylsp = { plugins = {
          pycodestyle = { enabled = false }, pyflakes = { enabled = false }, mccabe = { enabled = false },
        } } } })
      end
      if exe("ruff") then setup("ruff") end

      vim.api.nvim_create_autocmd("LspAttach", {
        callback = function(ev)
          local m = function(l, r, d) vim.keymap.set("n", l, r, { buffer = ev.buf, desc = d }) end
          m("gd", vim.lsp.buf.definition, "Go to definition")
          m("gr", vim.lsp.buf.references, "References")
          m("K", vim.lsp.buf.hover, "Hover docs")
          m("<leader>rn", vim.lsp.buf.rename, "Rename")
          m("<leader>ca", vim.lsp.buf.code_action, "Code action")
          m("<leader>f", function() vim.lsp.buf.format({ async = true }) end, "Format")
          m("]d", function() vim.diagnostic.jump({ count = 1, float = true }) end, "Next diagnostic")
          m("[d", function() vim.diagnostic.jump({ count = -1, float = true }) end, "Prev diagnostic")
          m("<leader>k", vim.diagnostic.open_float, "Show diagnostic")
        end,
      })
      vim.diagnostic.config({ virtual_text = true, severity_sort = true })
    end,
  },

  -- debugging: Python (debugpy) and C/C++ (gdb >= 14 DAP)
  {
    "mfussenegger/nvim-dap",
    dependencies = { "rcarriga/nvim-dap-ui", "nvim-neotest/nvim-nio", "mfussenegger/nvim-dap-python" },
    config = function()
      local dap, dapui = require("dap"), require("dapui")
      dapui.setup({
        layouts = {
          { position = "left", size = 40, elements = {
            { id = "scopes", size = 0.30 }, { id = "breakpoints", size = 0.20 },
            { id = "stacks", size = 0.25 }, { id = "watches", size = 0.25 } } },
          -- bottom tray: larger console (REPL) so its toolbar fits; program output beside it
          { position = "bottom", size = 14, elements = { { id = "repl", size = 0.7 }, { id = "console", size = 0.3 } } },
        },
        icons = { expanded = "v", collapsed = ">", current_frame = ">" },
        controls = { icons = {  -- clickable toolbar above the console, plain text instead of Nerd Font glyphs
          pause = "[pause]", play = "[run]", step_into = "[into]", step_over = "[over]", step_out = "[out]",
          step_back = "[back]", run_last = "[redo]", terminate = "[stop]", disconnect = "[disc]" } },
      })
      dap.listeners.after.event_initialized["ide_ui"] = function() dapui.open() end
      dap.listeners.before.event_terminated["ide_ui"] = function() dapui.close() end
      dap.listeners.before.event_exited["ide_ui"] = function() dapui.close() end

      -- debugpy lives in the IDE env; the *debuggee* uses whatever python is first in PATH/conda
      local env = vim.env.IDE_ENV or vim.fn.expand("~/.local/ide-env")
      local adapter_py = env .. "/bin/python"
      if vim.fn.executable(adapter_py) == 0 then adapter_py = vim.fn.exepath("python3") end
      require("dap-python").setup(adapter_py)

      dap.adapters.gdb = { type = "executable", command = "gdb", args = { "--interpreter=dap" } }
      local gdb_cfg = { {
        name = "Launch (gdb)", type = "gdb", request = "launch",
        program = function() return vim.fn.input("Executable: ", vim.fn.getcwd() .. "/", "file") end,
        cwd = "${workspaceFolder}",
      } }
      dap.configurations.c = gdb_cfg
      dap.configurations.cpp = gdb_cfg
      vim.fn.sign_define("DapBreakpoint", { text = "●", texthl = "DiagnosticError" })
      vim.fn.sign_define("DapStopped", { text = "▶", texthl = "DiagnosticOk", linehl = "Visual" })
    end,
  },
}, {
  lockfile = vim.g.ide_home .. "/nvim/lazy-lock.json",
  install = { colorscheme = { "habamax" } },
  checker = { enabled = false },
  change_detection = { notify = false },
})
