local M = {}

local places = {
  "/usr/lib/jvm/*",
  "/Library/Java/JavaVirtualMachines/*/Contents/Home",
  "/opt/homebrew/opt/openjdk@*/libexec/openjdk.jdk/Contents/Home",
  "~/.sdkman/candidates/java/*",
}

function M.major(home)
  local file = io.open(home .. "/release", "r")
  if not file then
    return
  end
  local text = file:read("*a")
  file:close()
  return tonumber(text:match('JAVA_VERSION="1%.(%d+)') or text:match('JAVA_VERSION="(%d+)'))
end

function M.installed(folders)
  local homes = { vim.env.JAVA_HOME }
  for _, folder in ipairs(folders or places) do
    vim.list_extend(homes, vim.fn.glob(vim.fs.normalize(folder), true, true))
  end
  return homes
end

function M.home(oldest, newest, candidates)
  candidates = candidates or M.installed()
  local best, chosen
  for _, home in ipairs(candidates) do
    local major = M.major(home)
    if major and major >= oldest and major <= newest and (not best or major > best) then
      best, chosen = major, home
    end
  end
  return chosen
end

return M
