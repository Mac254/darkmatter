local M = {}

local special = { [" "] = "<Space>", ["<"] = "<lt>", ["|"] = "<Bar>", ["\\"] = "<Bslash>" }

function M.keys()
  local keys = { "<CR>", "<BS>", "<Tab>" }
  for code = 32, 126 do
    local character = string.char(code)
    keys[#keys + 1] = special[character] or character
  end
  return keys
end

function M.attach(buffer)
  for _, key in ipairs(M.keys()) do
    vim.keymap.set("n", key, "i" .. key, { buffer = buffer, nowait = true, desc = "Type in the terminal" })
  end
end

function M.setup()
  vim.api.nvim_create_autocmd("TermOpen", {
    group = vim.api.nvim_create_augroup("darkmatter_typing", { clear = true }),
    callback = vim.schedule_wrap(function(event)
      if vim.api.nvim_buf_is_valid(event.buf) and vim.bo[event.buf].filetype == "snacks_terminal" then
        M.attach(event.buf)
      end
    end),
  })
end

return M
