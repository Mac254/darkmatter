local root = vim.fs.dirname(vim.fs.dirname(vim.fs.abspath(debug.getinfo(1, "S").source:sub(2))))

local function keys(shortcut)
  if not shortcut then
    return ""
  end
  if shortcut:find("^Space ") then
    return "`" .. shortcut:gsub(" ", "` `") .. "`"
  end
  return shortcut:find("`", 1, true) and "`` " .. shortcut .. " ``" or "`" .. shortcut .. "`"
end

local function build()
  local lines = {
    "# Every menu action",
    "",
    "Hold the mouse over a menu or button to see the same text in Darkmatter.",
  }
  for _, menu in ipairs(require("darkmatter.menus").items) do
    vim.list_extend(lines, { "", "## " .. menu.label, "", menu.about, "" })
    vim.list_extend(lines, { "| Action | What it does | Shortcut |", "| --- | --- | --- |" })
    for _, item in ipairs(menu.items) do
      lines[#lines + 1] = ("| %s | %s | %s |"):format(item[1], item.about, keys(item[3]))
    end
  end
  local toolbar = require("darkmatter.toolbar")
  vim.list_extend(lines, { "", "## Top bar icons", "", "| Icon | What it does | Shortcut |", "| --- | --- | --- |" })
  for _, button in ipairs(vim.iter({ { toolbar.menu_button }, toolbar.views, toolbar.buttons }):flatten():totable()) do
    lines[#lines + 1] = ("| %s | %s | %s |"):format(button.title, button.about, keys(button.shortcut))
  end
  return lines
end

return { path = root .. "/docs/menus.md", build = build }
