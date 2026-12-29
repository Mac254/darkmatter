local shown, typed = {}, 0

vim.api.nvim_create_autocmd("InsertCharPre", {
  callback = function()
    typed = typed + 1
  end,
})

vim.api.nvim_set_decoration_provider(vim.api.nvim_create_namespace("darkmatter_bench"), {
  on_end = function()
    local now = ("%d"):format(vim.uv.hrtime())
    while #shown < typed do
      shown[#shown + 1] = now
    end
  end,
})

vim.api.nvim_create_user_command("DarkmatterBenchSave", function()
  vim.fn.writefile(shown, vim.env.DARKMATTER_BENCH_OUT)
  vim.cmd("qall!")
end, {})
