local wording = require("darkmatter.wording")

local M = {}

local space = vim.api.nvim_create_namespace("darkmatter_hidden")
local largest = 4 * 1024 * 1024
local told = {}

local function char(code)
  return vim.fn.nr2char(code, true)
end

local names = {}
local direction = {
  [0x202A] = "left-to-right embedding",
  [0x202B] = "right-to-left embedding",
  [0x202C] = "end of direction change",
  [0x202D] = "left-to-right override",
  [0x202E] = "right-to-left override",
  [0x2066] = "left-to-right isolate",
  [0x2067] = "right-to-left isolate",
  [0x2068] = "direction isolate",
  [0x2069] = "end of isolate",
}
local serious = {}
for code, name in pairs(direction) do
  names[char(code)] = name
  serious[char(code)] = true
end
for code, name in pairs({
  [0x00AD] = "soft hyphen",
  [0x034F] = "joiner",
  [0x061C] = "Arabic letter mark",
  [0x115F] = "blank letter",
  [0x1160] = "blank letter",
  [0x180E] = "vowel separator",
  [0x200B] = "zero-width space",
  [0x200C] = "zero-width non-joiner",
  [0x200D] = "zero-width joiner",
  [0x200E] = "left-to-right mark",
  [0x200F] = "right-to-left mark",
  [0x2060] = "word joiner",
  [0x2061] = "invisible operator",
  [0x2062] = "invisible operator",
  [0x2063] = "invisible operator",
  [0x2064] = "invisible operator",
  [0x3164] = "blank letter",
  [0xFEFF] = "zero-width space",
  [0xFFA0] = "blank letter",
}) do
  names[char(code)] = name
end

local joiners = { [char(0x200C)] = true, [char(0x200D)] = true }
local marks = { [char(0x200E)] = true, [char(0x200F)] = true, [char(0x061C)] = true }
local flag = char(0x1F3F4)
local order_mark = char(0xFEFF)

local function kind_of(letter)
  local code = #letter > 1 and vim.fn.char2nr(letter, true) or 0
  if code >= 0xE0000 and code <= 0xE007F then
    return "tag", code
  end
  if code >= 0xFE00 and code <= 0xFE0F or code >= 0xE0100 and code <= 0xE01EF then
    return "selector", code
  end
  return names[letter] and "invisible" or nil, code
end

local function suspicious(line)
  return line:find("[\194\205\216\225\226\227\239\243]") ~= nil
end

local function decode(kind, codes)
  local text = {}
  for _, code in ipairs(codes) do
    if kind == "tag" and code >= 0xE0020 and code < 0xE007F then
      text[#text + 1] = string.char(code - 0xE0000)
    elseif kind == "selector" then
      local byte = code >= 0xE0100 and code - 0xE0100 + 16 or code - 0xFE00
      text[#text + 1] = byte >= 32 and byte < 127 and string.char(byte) or ""
    end
  end
  return table.concat(text)
end

function M.find(line, first)
  if not suspicious(line) then
    return {}
  end
  local letters = {}
  for at, letter in line:gmatch("()([%z\1-\127\194-\244][\128-\191]*)") do
    letters[#letters + 1] = { at = at, text = letter }
  end
  local found = {}
  local index = 1
  while index <= #letters do
    local kind = kind_of(letters[index].text)
    if not kind then
      index = index + 1
    else
      local last, codes = index, {}
      while letters[last] and kind_of(letters[last].text) == kind do
        codes[#codes + 1] = select(2, kind_of(letters[last].text))
        last = last + 1
      end
      local before, after = letters[index - 1], letters[last]
      local text = letters[index].text
      local foreign = before and after and #before.text > 1 and #after.text > 1
      local ordinary
      if kind == "tag" then
        ordinary = before and before.text == flag and #codes <= 7 and codes[#codes] == 0xE007F
      elseif kind == "selector" then
        ordinary = #codes == 1 and before ~= nil and #before.text > 1
          or #codes == 1 and after and after.text == char(0x20E3)
      elseif #codes == 1 then
        ordinary = joiners[text] and foreign
          or marks[text] and line:find("[\215-\219]") ~= nil
          or text == order_mark and first and index == 1
      end
      if not ordinary then
        local message = decode(kind, codes)
        local grave = kind ~= "invisible" or #codes > 3
        for number = index, last - 1 do
          grave = grave or serious[letters[number].text] == true
        end
        local label = message ~= "" and "hidden text: " .. message:sub(1, 200)
          or kind == "invisible" and (#codes == 1 and names[text] or #codes .. " invisible characters")
          or #codes .. " invisible characters"
        found[#found + 1] = {
          first = letters[index].at - 1,
          last = after and after.at - 1 or #line,
          label = label,
          message = message,
          serious = grave,
        }
      end
      index = last
    end
  end
  return found
end

function M.check(buffer)
  if not vim.api.nvim_buf_is_loaded(buffer) or vim.bo[buffer].buftype ~= "" then
    return
  end
  vim.api.nvim_buf_clear_namespace(buffer, space, 0, -1)
  local problems = {}
  local function warn(row, item)
    problems[#problems + 1] = {
      lnum = row - 1,
      col = item.first,
      end_col = item.last,
      severity = vim.diagnostic.severity.WARN,
      source = "Darkmatter",
      message = "Check this: " .. item.label,
    }
  end
  local misleading = false
  if vim.api.nvim_buf_get_offset(buffer, vim.api.nvim_buf_line_count(buffer)) <= largest then
    local lines = vim.api.nvim_buf_get_lines(buffer, 0, -1, false)
    for _, item in ipairs(wording.orders(lines)) do
      misleading = true
      warn(item.row, item)
    end
    for row, line in ipairs(lines) do
      for _, item in ipairs(wording.disguised(line)) do
        misleading = true
        warn(row, item)
      end
      for _, item in ipairs(M.find(line, row == 1)) do
        vim.api.nvim_buf_set_extmark(buffer, space, row - 1, item.first, {
          virt_text = { { "‹" .. item.label .. "›", "DarkmatterHidden" } },
          virt_text_pos = "inline",
        })
        problems[#problems + 1] = {
          lnum = row - 1,
          col = item.first,
          end_col = item.last,
          severity = item.serious and vim.diagnostic.severity.ERROR or vim.diagnostic.severity.WARN,
          source = "Darkmatter",
          message = "You cannot see this, but programs and AI tools can: " .. item.label,
        }
      end
    end
  end
  vim.diagnostic.set(space, buffer, problems)
  local grave = vim.iter(problems):any(function(problem)
    return problem.severity == vim.diagnostic.severity.ERROR
  end)
  if (grave or misleading) and not told[buffer] and #vim.api.nvim_list_uis() > 0 then
    told[buffer] = true
    local name = vim.fs.basename(vim.api.nvim_buf_get_name(buffer))
    vim.notify(
      name
        .. (
          grave and " has text you cannot see. It is marked in red."
          or " has wording that could mislead you or an AI tool. It is underlined."
        ),
      vim.log.levels.WARN
    )
  end
  return problems
end

function M.reasons(path)
  local stat = vim.uv.fs_stat(path)
  local file = stat and stat.type == "file" and stat.size <= largest and io.open(path, "rb")
  if not file then
    return {}
  end
  local text = file:read("*a")
  file:close()
  if text:find("%z") then
    return {}
  end
  local unseen, disguised = false, false
  local first = true
  for line in text:gmatch("[^\n]+") do
    for _, item in ipairs(M.find(line, first)) do
      unseen = unseen or item.serious
    end
    disguised = disguised or #wording.disguised(line) > 0
    first = false
  end
  local reasons = {}
  if unseen then
    reasons[#reasons + 1] = "hidden text"
  end
  if disguised then
    reasons[#reasons + 1] = "look-alike letters"
  end
  if #wording.orders(vim.split(text, "\n", { plain = true })) > 0 then
    reasons[#reasons + 1] = "orders for AI tools"
  end
  return reasons
end

function M.scan(root, done)
  if vim.fn.executable("rg") == 0 then
    return done({})
  end
  local command = {
    "rg",
    "--files-with-matches",
    "--multiline",
    "--null",
    "--hidden",
    "--max-filesize",
    "4M",
    "--glob",
    "!**/.git/**",
    "--glob",
    "!**/node_modules/**",
    "--regexp",
    [[[\x{202A}-\x{202E}\x{2066}-\x{2069}\x{E0000}-\x{E007F}\x{E0100}-\x{E01EF}]|[\x{FE00}-\x{FE0F}]{2}|[\x{200B}-\x{200F}\x{2060}-\x{2064}\x{FEFF}]{4}]],
  }
  for _, pattern in ipairs(wording.search) do
    vim.list_extend(command, { "--regexp", pattern })
  end
  command[#command + 1] = "."
  vim.system(command, { cwd = root, text = true, timeout = 30000 }, function(result)
    vim.schedule(function()
      local found = {}
      for path in (result.stdout or ""):gmatch("[^%z]+") do
        path = vim.fs.joinpath(root, (path:gsub("^%./", "")))
        local reasons = M.reasons(path)
        if #reasons > 0 then
          found[#found + 1] = { path = path, reasons = table.concat(reasons, ", ") }
        end
      end
      done(found)
    end)
  end)
end

function M.show(root)
  local job = require("darkmatter.busy").start("Looking for suspicious text")
  M.scan(root, function(found)
    if #found == 0 then
      return job.done("No hidden or misleading text was found in this project.")
    end
    job.done()
    vim.ui.select(found, {
      prompt = #found == 1 and "1 file has text to check" or #found .. " files have text to check",
      format_item = function(item)
        return (vim.fs.relpath(root, item.path) or item.path) .. "  " .. item.reasons
      end,
    }, function(item)
      if item then
        vim.api.nvim_set_current_win(require("darkmatter.changes").editor_window())
        vim.cmd.edit({ args = { item.path }, magic = { file = false, bar = false } })
      end
    end)
  end)
end

local function look_through()
  local root = vim.fs.normalize(vim.fn.getcwd())
  if root == vim.fs.normalize(vim.uv.os_homedir()) or root == "/" or told[root] or #vim.api.nvim_list_uis() == 0 then
    return
  end
  told[root] = true
  M.scan(root, function(found)
    if #found > 0 then
      vim.notify(
        (#found == 1 and "1 file" or #found .. " files")
          .. " in this project "
          .. (#found == 1 and "has" or "have")
          .. " hidden or misleading text.\nLook with Claude › Find Suspicious Text.",
        vim.log.levels.WARN
      )
    end
  end)
end

local function colors()
  vim.api.nvim_set_hl(0, "DarkmatterHidden", { fg = 0xffffff, bg = 0xb3261e, bold = true })
end

function M.setup()
  colors()
  local group = vim.api.nvim_create_augroup("darkmatter_hidden", { clear = true })
  vim.api.nvim_create_autocmd("ColorScheme", { group = group, callback = colors })
  vim.api.nvim_create_autocmd({ "BufReadPost", "FileChangedShellPost" }, {
    group = group,
    callback = function(event)
      M.check(event.buf)
    end,
  })
  vim.api.nvim_create_autocmd("DirChanged", {
    group = group,
    callback = function()
      vim.defer_fn(look_through, 2000)
    end,
  })
  vim.defer_fn(look_through, 3000)
  for _, buffer in ipairs(vim.api.nvim_list_bufs()) do
    M.check(buffer)
  end
  local waiting = {}
  vim.api.nvim_create_autocmd({ "TextChanged", "InsertLeave", "TextChangedI" }, {
    group = group,
    callback = function(event)
      waiting[event.buf] = (waiting[event.buf] or 0) + 1
      local turn = waiting[event.buf]
      vim.defer_fn(function()
        if waiting[event.buf] == turn and vim.api.nvim_buf_is_valid(event.buf) then
          M.check(event.buf)
        end
      end, 600)
    end,
  })
  vim.api.nvim_create_autocmd("BufWipeout", {
    group = group,
    callback = function(event)
      told[event.buf], waiting[event.buf] = nil, nil
    end,
  })
end

return M
