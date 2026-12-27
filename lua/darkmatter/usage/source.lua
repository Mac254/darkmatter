local usage = require("darkmatter.usage")

local Source = {}
Source.__index = Source

function Source.new(options)
  return setmetatable({ mode = options.mode }, Source)
end

local function word_items(context)
  local owner = usage.owner(context.line:sub(1, context.cursor[2]))
  local items = {}
  for word, count in pairs(usage.words(owner)) do
    if count > 1 or owner then
      items[#items + 1] = {
        label = word,
        kind = vim.lsp.protocol.CompletionItemKind.Text,
        score_offset = math.min(8, math.log(count, 2)),
      }
    end
  end
  return items
end

local function line_items(context)
  local row, column = context.cursor[1], context.cursor[2]
  local before = context.line:sub(1, column)
  local prefix = before:gsub("^%s+", "")
  if #prefix < 4 or context.line:sub(column + 1):find("[%w_$]") then
    return {}
  end
  local extension = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(context.bufnr), ":e")
  local start = #before - #prefix
  return vim.tbl_map(function(line)
    return {
      label = line.text,
      labelDetails = { description = "used " .. line.count .. " times" },
      filterText = line.text,
      kind = vim.lsp.protocol.CompletionItemKind.Snippet,
      insertTextFormat = vim.lsp.protocol.InsertTextFormat.PlainText,
      score_offset = #prefix >= 8 and 8 or -4,
      textEdit = {
        newText = line.text,
        range = {
          start = { line = row - 1, character = vim.str_utfindex(before, "utf-16", start) },
          ["end"] = { line = row - 1, character = vim.str_utfindex(before, "utf-16", column) },
        },
      },
    }
  end, usage.lines(extension, prefix, 3))
end

function Source:get_completions(context, callback)
  local lines = self.mode == "lines"
  callback({
    items = lines and line_items(context) or word_items(context),
    is_incomplete_forward = lines,
    is_incomplete_backward = lines,
  })
end

return Source
