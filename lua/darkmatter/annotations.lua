local state = require("darkmatter.state")

local M = {}

local type_hint = 1
local longest_message = 90

local boxed = {
  "LspInlayHint",
  "DiagnosticVirtualTextError",
  "DiagnosticVirtualTextWarn",
  "DiagnosticVirtualTextInfo",
  "DiagnosticVirtualTextHint",
}

local members = {
  property_signature = true,
  method_signature = true,
  public_field_definition = true,
  enum_assignment = true,
}

function M.declares_function(before)
  local value = before:match("^%s*const%s+[%w_$]+%s*=%s*(.*)$")
    or before:match("^%s*let%s+[%w_$]+%s*=%s*(.*)$")
    or before:match("^%s*export%s+const%s+[%w_$]+%s*=%s*(.*)$")
  if value then
    value = value:gsub("^async%s*", "")
    return vim.startswith(value, "(") or value:match("^<") ~= nil
  end
  return before:match("^%s*function[%s%*]") ~= nil
    or before:match("^%s*async%s+function[%s%*]") ~= nil
    or before:match("^%s*export%s.*function[%s%*]") ~= nil
end

function M.useful_hints(hints, line_at)
  local shown = {}
  return vim.tbl_filter(function(hint)
    if hint.kind ~= type_hint then
      return true
    end
    local row = hint.position.line
    if shown[row] then
      return false
    end
    local before = line_at(row):sub(1, hint.position.character)
    shown[row] = M.declares_function(before) and vim.endswith(vim.trim(before), ")")
    return shown[row]
  end, hints)
end

function M.count_text(title)
  local count, kind = title:match("^(%d+) (%a+)$")
  if not count then
    return title
  end
  local word = vim.startswith(kind, "reference") and "usage" or kind:gsub("s$", "")
  if count == "0" then
    return "no " .. word .. "s"
  end
  return count .. " " .. word .. (count == "1" and "" or "s")
end

function M.short(message)
  local line = vim.trim(vim.split(message, "\n")[1])
  if vim.fn.strchars(line) <= longest_message then
    return line
  end
  return vim.trim(vim.fn.strcharpart(line, 0, longest_message - 1)) .. "…"
end

local function is_member(buffer, lens)
  local start = lens.range.start
  local ok, node = pcall(vim.treesitter.get_node, { bufnr = buffer, pos = { start.line, start.character } })
  for _ = 1, 2 do
    if not ok or not node then
      return false
    end
    if members[node:type()] then
      return true
    end
    node = node:parent()
  end
  return false
end

local function draw_counts(provider, buffer, client_id, lens_state, row)
  vim.api.nvim_buf_clear_namespace(buffer, lens_state.namespace, row, row + 1)
  local client = vim.lsp.get_client_by_id(client_id)
  local labels = {}
  for _, lens in ipairs(client and lens_state.row_lenses[row] or {}) do
    if not is_member(buffer, lens) then
      if lens.command then
        labels[#labels + 1] = M.count_text(lens.command.title)
      else
        provider:resolve(client, lens)
      end
    end
  end
  if #labels > 0 then
    vim.api.nvim_buf_set_extmark(buffer, lens_state.namespace, row, 0, {
      virt_text = { { "   " .. table.concat(labels, " · "), "LspCodeLens" } },
      virt_text_pos = "eol",
      hl_mode = "combine",
      priority = 10,
    })
  end
end

local function counts_at_line_end()
  local ok, capability = pcall(require, "vim.lsp._capability")
  local provider = ok and capability.all and capability.all.codelens
  if not provider or not provider.on_win or not provider.resolve then
    return
  end
  provider.on_win = function(self, first, last)
    for row = first, last do
      if self.row_version[row] ~= self.version then
        for client_id, lens_state in pairs(self.client_state) do
          draw_counts(self, self.bufnr, client_id, lens_state, row)
        end
        self.row_version[row] = self.version
      end
    end
  end
end

local function fewer_hints()
  local method = "textDocument/inlayHint"
  local show = vim.lsp.handlers[method]
  if not show then
    return
  end
  vim.lsp.handlers[method] = function(problem, hints, context, ...)
    if hints and context.bufnr and vim.api.nvim_buf_is_loaded(context.bufnr) then
      hints = vim.bo[context.bufnr].filetype == "vue" and {}
        or M.useful_hints(hints, function(row)
          return vim.api.nvim_buf_get_lines(context.bufnr, row, row + 1, false)[1] or ""
        end)
    end
    return show(problem, hints, context, ...)
  end
end

local function colors()
  for _, name in ipairs(boxed) do
    local highlight = vim.api.nvim_get_hl(0, { name = name, link = false })
    if highlight.bg then
      highlight.bg = nil
      vim.api.nvim_set_hl(0, name, highlight)
    end
  end
end

function M.enabled()
  return state.get("annotations") ~= false
end

function M.apply()
  local enabled = M.enabled()
  vim.lsp.inlay_hint.enable(enabled)
  if vim.lsp.codelens.enable then
    vim.lsp.codelens.enable(enabled)
  end
end

function M.toggle()
  state.set("annotations", not M.enabled())
  M.apply()
  vim.notify(M.enabled() and "Hints and usage counts are on." or "Hints and usage counts are off.")
end

function M.setup()
  counts_at_line_end()
  fewer_hints()
  colors()
  vim.api.nvim_create_autocmd("ColorScheme", {
    group = vim.api.nvim_create_augroup("darkmatter_annotations", { clear = true }),
    callback = colors,
  })
  M.apply()
end

return M
