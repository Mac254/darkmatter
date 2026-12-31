local M = {}

local function warn_if_early()
  if require("darkmatter.busy").is_learning(vim.api.nvim_get_current_buf()) then
    vim.notify("The language tools are still reading the project, so some results may be missing.")
  end
end

function M.definition()
  warn_if_early()
  Snacks.picker.lsp_definitions()
end

function M.peek()
  warn_if_early()
  Snacks.picker.lsp_definitions({ title = "Peek Definition", auto_confirm = false, layout = { preset = "ivy" } })
end

function M.usages()
  warn_if_early()
  Snacks.picker.lsp_references({ title = "Usages", include_declaration = false })
end

function M.usages_panel()
  warn_if_early()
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

local function keep_popups_still()
  local restore = vim.fn.winrestview
  vim.fn.winrestview = function(view)
    local only_fill = view.topfill ~= nil and view.topline == nil
    if only_fill and vim.api.nvim_win_get_config(0).relative ~= "" then
      return 0
    end
    return restore(view)
  end
end

function M.setup()
  keep_popups_still()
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
