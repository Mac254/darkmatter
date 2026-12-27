local M = {}

function M.open_argument()
  if vim.fn.argc() ~= 1 or vim.fn.isdirectory(vim.fn.argv(0)) == 0 then
    return
  end
  vim.cmd.cd(vim.fn.fnameescape(vim.fn.argv(0)))
  vim.cmd("silent! %argdelete")

  vim.api.nvim_create_autocmd("VimEnter", {
    once = true,
    callback = function()
      local buffer = vim.api.nvim_get_current_buf()
      if vim.fn.isdirectory(vim.api.nvim_buf_get_name(buffer)) == 1 then
        vim.cmd.enew()
        vim.api.nvim_buf_delete(buffer, { force = true })
      end
      vim.schedule(function()
        if vim.bo.filetype ~= "snacks_dashboard" then
          Snacks.dashboard.open({ buf = vim.api.nvim_get_current_buf(), win = vim.api.nvim_get_current_win() })
        end
        vim.cmd("Neotree show")
      end)
    end,
  })
end

return M
