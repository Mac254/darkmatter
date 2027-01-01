local M = {}

function M.toggle()
  if vim.bo.filetype ~= "markdown" then
    return vim.notify("Open a Markdown file first.")
  end
  if not pcall(require, "render-markdown") then
    return vim.notify("Install the Markdown extension first: :Darkmatter extensions", vim.log.levels.WARN)
  end
  require("render-markdown").buf_toggle()
end

function M.preview()
  if require("darkmatter.preview").is_document() then
    return require("darkmatter.preview").close()
  end
  if vim.bo.filetype ~= "markdown" then
    return vim.notify("Open a Markdown file first.")
  end
  if require("darkmatter.preview").toggle() then
    return
  end
  if vim.fn.exists(":MarkdownPreviewToggle") ~= 2 then
    return vim.notify("Install the Markdown extension first: :Darkmatter extensions", vim.log.levels.WARN)
  end
  vim.cmd.MarkdownPreviewToggle()
end

function M.setup()
  vim.api.nvim_create_autocmd("FileType", {
    group = vim.api.nvim_create_augroup("darkmatter_reading", { clear = true }),
    pattern = "markdown",
    callback = vim.schedule_wrap(function(event)
      if not vim.api.nvim_buf_is_valid(event.buf) then
        return
      end
      vim.b[event.buf].snacks_indent = false
      vim.keymap.set("n", "<leader>cp", M.preview, { buffer = event.buf, desc = "Markdown Preview" })
      for _, window in ipairs(vim.fn.win_findbuf(event.buf)) do
        local options = vim.wo[window][0]
        options.wrap = true
        options.linebreak = true
        options.breakindent = true
        options.number = false
        options.relativenumber = false
        options.colorcolumn = ""
        options.spell = false
      end
    end),
  })
end

return M
