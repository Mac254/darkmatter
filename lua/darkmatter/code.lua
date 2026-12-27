local M = {}

function M.definition()
  Snacks.picker.lsp_definitions()
end

function M.peek()
  Snacks.picker.lsp_definitions({ title = "Peek Definition", auto_confirm = false, layout = { preset = "ivy" } })
end

function M.usages()
  Snacks.picker.lsp_references({ title = "Usages", include_declaration = false })
end

function M.usages_panel()
  vim.cmd("Trouble lsp_references toggle focus=true win.position=bottom")
end

function M.click()
  local mouse = vim.fn.getmousepos()
  if mouse.line == 0 or not vim.api.nvim_win_is_valid(mouse.winid) then
    return
  end
  vim.api.nvim_set_current_win(mouse.winid)
  vim.api.nvim_win_set_cursor(mouse.winid, { mouse.line, math.max(mouse.column - 1, 0) })
  M.definition()
end

function M.setup()
  if vim.lsp.codelens.enable then
    vim.lsp.codelens.enable(true)
  end
  vim.lsp.commands["editor.action.showReferences"] = function(command, context)
    local locations = command.arguments and command.arguments[3] or {}
    if #locations == 0 then
      return vim.notify("No usages found")
    end
    local client = vim.lsp.get_client_by_id(context.client_id)
    vim.fn.setqflist({}, " ", {
      title = "Usages",
      items = vim.lsp.util.locations_to_items(locations, client and client.offset_encoding or "utf-16"),
    })
    Snacks.picker.qflist({ title = "Usages" })
  end
end

return M
