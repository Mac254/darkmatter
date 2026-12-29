local here = debug.getinfo(1, "S").source:sub(2):match("^(.*)/[^/]*$")
local scan = dofile(here .. "/scan.lua")
io.stdout:write(vim.json.encode(scan.scan(arg[1])))
