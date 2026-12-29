local missing = {}

for name, plugin in pairs(require("lazy.core.config").plugins) do
  if not plugin._.installed then
    missing[#missing + 1] = name
  end
end

if #missing > 0 then
  io.stderr:write("Plugins not installed: " .. table.concat(missing, ", ") .. "\n")
  vim.cmd("cquit 1")
end

local failed = require("darkmatter.tools").install(20 * 60 * 1000)

if #failed > 0 then
  io.stdout:write("\nThese tools will be retried later: " .. table.concat(failed, ", ") .. "\n")
end

vim.cmd("qall!")
