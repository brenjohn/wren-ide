-- Close a buffer ("tab") without closing the window layout; asks before discarding changes.
local M = {}

local function listed_others(n)
  local out = {}
  for _, b in ipairs(vim.api.nvim_list_bufs()) do
    if b ~= n and vim.bo[b].buflisted and vim.bo[b].buftype == "" then out[#out + 1] = b end
  end
  return out
end

function M.close(n)
  n = (n and n ~= 0) and n or vim.api.nvim_get_current_buf()
  if not vim.api.nvim_buf_is_valid(n) then return end
  if vim.bo[n].modified then
    local name = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(n), ":t")
    local c = vim.fn.confirm("Save changes to " .. (name ~= "" and name or "[No Name]") .. "?", "&Save\n&Discard\n&Cancel", 3)
    if c == 1 then
      vim.api.nvim_buf_call(n, function() vim.cmd("write") end)
      if vim.bo[n].modified then return end
    elseif c ~= 2 then
      return
    end
  end
  local others = listed_others(n)
  -- prefer the alternate / most recently used buffer
  local alt = vim.fn.bufnr("#")
  local target = (alt ~= n and vim.tbl_contains(others, alt)) and alt or others[#others]
  for _, w in ipairs(vim.fn.win_findbuf(n)) do
    vim.api.nvim_win_call(w, function()
      if target then vim.api.nvim_win_set_buf(w, target) else vim.cmd("enew") end
    end)
  end
  pcall(vim.api.nvim_buf_delete, n, { force = true })
end

return M
