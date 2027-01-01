local M = {}

local bottom = { win = { position = "bottom", height = 0.3 } }

function M.toggle()
  Snacks.terminal.toggle(nil, bottom)
end

function M.new()
  Snacks.terminal.open(nil, bottom)
end

function M.right()
  Snacks.terminal.open(nil, { win = { position = "right", width = 0.4 } })
end

function M.paste()
  local text = vim.fn.getreg("+")
  if text == "" then
    return
  end
  if vim.api.nvim_get_mode().mode ~= "t" then
    vim.cmd.startinsert()
  end
  vim.schedule(function()
    vim.api.nvim_paste(text, true, -1)
  end)
end

function M.copy()
  vim.cmd('silent normal! "+y')
  vim.cmd.startinsert()
end

local function is_terminal(buffer)
  return vim.bo[buffer].buftype == "terminal" and vim.bo[buffer].filetype == "snacks_terminal"
end

function M.attach(buffer)
  local function map(modes, key, action, desc)
    vim.keymap.set(modes, key, action, { buffer = buffer, desc = desc })
  end
  map({ "t", "n" }, "<C-S-v>", M.paste, "Paste")
  map({ "t", "n" }, "<S-Insert>", M.paste, "Paste")
  map("x", "<C-S-c>", M.copy, "Copy")
  map("x", "<C-c>", M.copy, "Copy")
  map("n", "<LeftRelease>", "<LeftRelease>i", "Type in the terminal")
  for _, key in ipairs({ "<Up>", "<Down>", "<Left>", "<Right>", "<C-c>", "<C-d>", "<C-r>", "<C-l>", "<Home>", "<End>" }) do
    map("n", key, "i" .. key, "Type in the terminal")
  end
end

function M.setup()
  vim.api.nvim_create_autocmd("TermOpen", {
    group = vim.api.nvim_create_augroup("darkmatter_terminal", { clear = true }),
    callback = vim.schedule_wrap(function(event)
      if vim.api.nvim_buf_is_valid(event.buf) and is_terminal(event.buf) then
        M.attach(event.buf)
      end
    end),
  })
end

return M
