local M = {}

local check_every = 15000
local shortest_gap = 1000

local current
local checking = false
local checked_at = -shortest_gap

local function plan_of(status)
  local plan = status.subscriptionType
  if type(plan) ~= "string" or plan == "" then
    return nil
  end
  return plan:sub(1, 1):upper() .. plan:sub(2)
end

function M.parse(output)
  local ok, status = pcall(vim.json.decode, output or "", { luanil = { object = true } })
  if not ok or type(status) ~= "table" or status.loggedIn == nil then
    return nil
  end
  if not status.loggedIn then
    return { name = "Not signed in", signed_in = false }
  end
  if status.email then
    return { name = status.email, plan = plan_of(status), signed_in = true }
  end
  if status.authMethod == "api_key" then
    return { name = "API key", signed_in = true }
  end
  if status.authMethod == "third_party" and status.apiProvider then
    return { name = status.apiProvider, signed_in = true }
  end
  return { name = "Signed in", signed_in = true }
end

function M.label(account, room)
  if not account then
    return ""
  end
  local full = account.plan and account.name .. " · " .. account.plan or account.name
  if vim.api.nvim_strwidth(full) <= room then
    return full
  end
  if vim.api.nvim_strwidth(account.name) <= room then
    return account.name
  end
  return room < 8 and "" or vim.fn.strcharpart(account.name, 0, room - 1) .. "…"
end

function M.header(room)
  if checking and not current and room >= 19 then
    return "Checking account…"
  end
  return (M.label(current, room):gsub("%%", "%%%%"))
end

function M.describe(account)
  if not account then
    return nil
  end
  if not account.signed_in then
    return "Not signed in. Type /login in Claude to sign in."
  end
  local plan = account.plan and (" (%s plan)"):format(account.plan) or ""
  return ("Using %s%s.\nTo change account, type /login in Claude."):format(account.name, plan)
end

function M.about()
  return M.describe(current)
end

local function claude_is_visible()
  return vim.iter(vim.api.nvim_tabpage_list_wins(0)):any(function(window)
    local buffer = vim.api.nvim_win_get_buf(window)
    return vim.bo[buffer].buftype == "terminal" and require("darkmatter.panel_buttons").is_claude(buffer)
  end)
end

function M.refresh()
  if checking or vim.uv.now() - checked_at < shortest_gap or not claude_is_visible() then
    return
  end
  checking = true
  local started = pcall(vim.system, { "claude", "auth", "status" }, { text = true, timeout = 10000 }, function(result)
    vim.schedule(function()
      checking = false
      checked_at = vim.uv.now()
      local found = M.parse(result.stdout)
      if not vim.deep_equal(found, current) then
        current = found
        vim.cmd.redrawstatus({ bang = true })
      end
    end)
  end)
  checking = started
end

function M.setup()
  vim.api.nvim_create_autocmd({ "BufWinEnter", "TermOpen", "WinEnter", "FocusGained" }, {
    group = vim.api.nvim_create_augroup("darkmatter_account", { clear = true }),
    callback = vim.schedule_wrap(M.refresh),
  })
  vim.uv.new_timer():start(check_every, check_every, vim.schedule_wrap(M.refresh))
end

return M
