local state = require("darkmatter.state")

local M = {}

M.default = { family = "JetBrainsMono Nerd Font", size = 12 }
M.limits = { smallest = 8, largest = 32 }

local nerd = "https://github.com/ryanoasis/nerd-fonts/releases/latest/download/"

M.downloads = {
  { id = "JetBrainsMono", label = "JetBrains Mono", about = "Tall letters, made for code", popular = true },
  { id = "FiraCode", label = "Fira Code", about = "Popular, with joined symbols like =>", popular = true },
  { id = "CascadiaCode", label = "Cascadia Code", about = "Microsoft's coding font", popular = true },
  { id = "GeistMono", label = "Geist Mono", about = "Clean and modern, from Vercel", popular = true },
  { id = "Monaspace", label = "Monaspace", about = "Five styles from GitHub", popular = true },
  {
    id = "MapleMono",
    label = "Maple Mono",
    about = "Rounded, with handwritten italics",
    popular = true,
    url = "https://github.com/subframe7536/maple-font/releases/latest/download/MapleMono-NF.zip",
  },
  { id = "Iosevka", label = "Iosevka", about = "Narrow, fits more on screen", popular = true },
  { id = "VictorMono", label = "Victor Mono", about = "Slim, with cursive italics", popular = true },
  { id = "CommitMono", label = "Commit Mono", about = "Calm and neutral", popular = true },
  { id = "Hack", label = "Hack", about = "Plain and very readable", popular = true },
  { id = "SourceCodePro", label = "Source Code Pro", about = "Adobe's classic", popular = true },
  { id = "IBMPlexMono", label = "IBM Plex Mono", about = "Friendly corporate style", popular = true },
  { id = "0xProto", label = "0xProto" },
  { id = "3270", label = "IBM 3270" },
  { id = "AdwaitaMono", label = "Adwaita Mono" },
  { id = "Agave", label = "Agave" },
  { id = "AnonymousPro", label = "Anonymous Pro" },
  { id = "AtkinsonHyperlegibleMono", label = "Atkinson Hyperlegible Mono", about = "Designed for low vision" },
  { id = "AurulentSansMono", label = "Aurulent Sans Mono" },
  { id = "BigBlueTerminal", label = "Big Blue Terminal" },
  { id = "BitstreamVeraSansMono", label = "Bitstream Vera Sans Mono" },
  { id = "CascadiaMono", label = "Cascadia Mono", about = "Cascadia without joined symbols" },
  { id = "CodeNewRoman", label = "Code New Roman" },
  { id = "ComicShannsMono", label = "Comic Shanns Mono" },
  { id = "Cousine", label = "Cousine" },
  { id = "D2Coding", label = "D2Coding", about = "Includes Korean" },
  { id = "DaddyTimeMono", label = "DaddyTime Mono" },
  { id = "DejaVuSansMono", label = "DejaVu Sans Mono" },
  { id = "DepartureMono", label = "Departure Mono", about = "Pixel style" },
  { id = "DroidSansMono", label = "Droid Sans Mono" },
  { id = "EnvyCodeR", label = "Envy Code R" },
  { id = "FantasqueSansMono", label = "Fantasque Sans Mono" },
  { id = "FiraMono", label = "Fira Mono", about = "Fira without joined symbols" },
  { id = "Go-Mono", label = "Go Mono" },
  { id = "Gohu", label = "Gohu", about = "Bitmap style" },
  { id = "Hasklig", label = "Hasklig" },
  { id = "HeavyData", label = "Heavy Data" },
  { id = "Hermit", label = "Hermit" },
  { id = "iA-Writer", label = "iA Writer" },
  { id = "Inconsolata", label = "Inconsolata" },
  { id = "InconsolataGo", label = "Inconsolata Go" },
  { id = "InconsolataLGC", label = "Inconsolata LGC", about = "Includes Greek and Cyrillic" },
  { id = "IntelOneMono", label = "Intel One Mono", about = "Designed for low vision" },
  { id = "IosevkaTerm", label = "Iosevka Term" },
  { id = "IosevkaTermSlab", label = "Iosevka Term Slab" },
  { id = "Lekton", label = "Lekton" },
  { id = "LiberationMono", label = "Liberation Mono" },
  { id = "Lilex", label = "Lilex" },
  { id = "MartianMono", label = "Martian Mono" },
  { id = "Meslo", label = "Meslo" },
  { id = "Monofur", label = "Monofur" },
  { id = "Monoid", label = "Monoid" },
  { id = "Mononoki", label = "Mononoki" },
  { id = "MPlus", label = "M+", about = "Includes Japanese" },
  { id = "Noto", label = "Noto Mono" },
  { id = "OpenDyslexic", label = "OpenDyslexic", about = "Designed for dyslexia" },
  { id = "Overpass", label = "Overpass Mono" },
  { id = "ProFont", label = "ProFont" },
  { id = "ProggyClean", label = "Proggy Clean", about = "Bitmap style" },
  { id = "Recursive", label = "Recursive" },
  { id = "RobotoMono", label = "Roboto Mono" },
  { id = "ShareTechMono", label = "Share Tech Mono" },
  { id = "SpaceMono", label = "Space Mono" },
  { id = "Terminus", label = "Terminus", about = "Bitmap style" },
  { id = "UbuntuMono", label = "Ubuntu Mono" },
  { id = "ZedMono", label = "Zed Mono" },
}

local cached

function M.folder()
  if vim.uv.os_uname().sysname == "Darwin" then
    return vim.fs.normalize("~/Library/Fonts/darkmatter")
  end
  local data = vim.env.XDG_DATA_HOME or vim.fs.normalize("~/.local/share")
  return data .. "/fonts/darkmatter"
end

function M.is_window()
  return vim.g.neovide ~= nil or vim.g.darkmatter_window ~= nil
end

local function clamp(size)
  size = tonumber(size) or M.default.size
  return math.max(M.limits.smallest, math.min(M.limits.largest, math.floor(size + 0.5)))
end

function M.settings()
  local saved = state.get("font")
  saved = type(saved) == "table" and saved or {}
  return {
    family = type(saved.family) == "string" and saved.family ~= "" and saved.family or M.default.family,
    size = clamp(saved.size),
  }
end

function M.guifont(settings)
  settings = settings or M.settings()
  local families = { settings.family }
  if require("darkmatter.folders").has_font() and settings.family ~= "Darkmatter Icons" then
    families[#families + 1] = "Darkmatter Icons"
  end
  return table.concat(families, ",") .. ":h" .. settings.size
end

function M.apply(settings)
  if M.is_window() then
    vim.o.guifont = M.guifont(settings)
  end
end

function M.save(changes)
  local settings = vim.tbl_extend("force", M.settings(), changes)
  settings.size = clamp(settings.size)
  state.set("font", settings)
  M.apply(settings)
  return settings
end

function M.resize(step)
  local size = step and M.settings().size + step or M.default.size
  local settings = M.save({ size = size })
  if not M.is_window() then
    vim.notify("Font size " .. settings.size .. ". Your terminal sets its own size.")
  end
end

function M.parse(output)
  local seen, families = {}, {}
  for line in vim.gsplit(output or "", "\n", { trimempty = true }) do
    local name = vim.trim(vim.split(line, ",", { plain = true })[1] or "")
    if name ~= "" and not name:find("^%.") and not seen[name] then
      seen[name] = true
      families[#families + 1] = name
    end
  end
  table.sort(families, function(a, b)
    local a_icons, b_icons = M.has_icons(a), M.has_icons(b)
    if a_icons ~= b_icons then
      return a_icons
    end
    return a:lower() < b:lower()
  end)
  return families
end

function M.has_icons(family)
  return family:find("Nerd Font", 1, true) ~= nil or family:find(" NF$") ~= nil
end

function M.installed(callback)
  if vim.fn.executable("fc-list") == 0 then
    return callback({ M.settings().family })
  end
  vim.system({ "fc-list", ":spacing=mono", "family" }, { text = true }, function(mono)
    vim.system({ "fc-list", ":spacing=dual", "family" }, { text = true }, function(dual)
      cached = M.parse((mono.stdout or "") .. "\n" .. (dual.stdout or ""))
      vim.schedule(function()
        callback(cached)
      end)
    end)
  end)
end

function M.url(download)
  return download.url or (nerd .. download.id .. ".tar.xz")
end

function M.best_family(before, after)
  local known = {}
  for _, family in ipairs(before) do
    known[family] = true
  end
  local added = vim.tbl_filter(function(family)
    return not known[family]
  end, after)
  local function rank(family)
    if family:find("Nerd Font Propo", 1, true) or family:find(" NFP$") then
      return 3
    end
    if family:find("Nerd Font Mono", 1, true) or family:find(" NFM$") then
      return 1
    end
    return M.has_icons(family) and 0 or 2
  end
  table.sort(added, function(a, b)
    if rank(a) ~= rank(b) then
      return rank(a) < rank(b)
    end
    return #a < #b
  end)
  return added[1]
end

local function run(command, next_step, fail)
  vim.system(command, { text = true }, function(result)
    vim.schedule(function()
      if result.code == 0 then
        next_step()
      else
        fail(vim.trim(result.stderr or ""))
      end
    end)
  end)
end

function M.install(download, callback)
  local missing = vim.tbl_filter(function(tool)
    return vim.fn.executable(tool) == 0
  end, { "curl", download.url and "unzip" or "tar" })
  if #missing > 0 then
    return callback(nil, "Installing fonts needs " .. table.concat(missing, " and ") .. ".")
  end
  local job = require("darkmatter.busy").start("Downloading " .. download.label)
  local archive = vim.fn.tempname()
  local target = M.folder() .. "/" .. download.id
  local function fail(reason)
    vim.fn.delete(archive)
    job.done()
    callback(nil, "Could not install " .. download.label .. (reason ~= "" and (": " .. reason) or "."))
  end
  M.installed(function(before)
    run({ "curl", "-fsSL", "--retry", "2", "-o", archive, M.url(download) }, function()
      job.say("Installing " .. download.label)
      vim.fn.mkdir(target, "p")
      local extract = download.url and { "unzip", "-oq", archive, "-d", target }
        or { "tar", "-xJf", archive, "-C", target }
      run(extract, function()
        vim.fn.delete(archive)
        local refresh = vim.fn.executable("fc-cache") == 1 and { "fc-cache", "-f", target } or { "true" }
        run(refresh, function()
          M.installed(function(after)
            job.done()
            local family = M.best_family(before, after)
            if family then
              callback(family)
            else
              callback(nil, download.label .. " is installed, but it did not show up in the font list.")
            end
          end)
        end, fail)
      end, fail)
    end, fail)
  end)
end

local function confirm_family(family)
  M.save({ family = family })
  if M.is_window() then
    return vim.notify("Font: " .. family)
  end
  vim.notify(
    "Saved "
      .. family
      .. ". Your terminal draws its own font: choose it in the terminal's settings, or open the window with darkmatter --gui."
  )
end

function M.choices(families)
  local installed, present, downloads = {}, {}, {}
  for _, family in ipairs(families) do
    present[family:lower():gsub("[%s%-]", "")] = true
    if not family:find("Blank") then
      installed[#installed + 1] = { family = family, icons = M.has_icons(family) }
    end
  end
  for _, download in ipairs(M.downloads) do
    local key = download.id:lower():gsub("[%s%-]", "") .. "nerdfont"
    if not present[key] and not vim.uv.fs_stat(M.folder() .. "/" .. download.id) then
      downloads[#downloads + 1] = download
    end
  end
  return installed, downloads
end

function M.find_download(id)
  for _, download in ipairs(M.downloads) do
    if download.id == id then
      return download
    end
  end
end

function M.pick()
  local current = M.settings()
  M.installed(function(families)
    local installed, downloads = M.choices(families)
    local items = {}
    for _, choice in ipairs(installed) do
      items[#items + 1] = { text = choice.family, family = choice.family }
    end
    for _, download in ipairs(downloads) do
      items[#items + 1] = { text = download.label .. " " .. (download.about or ""), download = download }
    end
    local chosen
    Snacks.picker.pick({
      source = "darkmatter_fonts",
      title = ("Fonts · size %d · Ctrl+= and Ctrl+- change it"):format(current.size),
      items = items,
      layout = { preset = "vscode" },
      sort = { fields = { "score:desc", "idx" } },
      format = function(item)
        if item.download then
          return {
            { "  ", "Normal" },
            { Snacks.picker.util.align(item.download.label, 30), "Normal" },
            { "download", "DiagnosticInfo" },
            { item.download.about and ("  " .. item.download.about) or "", "Comment" },
          }
        end
        return {
          { item.family == current.family and "● " or "  ", "DiagnosticOk" },
          { Snacks.picker.util.align(item.family, 30), "Normal" },
          { M.has_icons(item.family) and "icons" or "", "Comment" },
        }
      end,
      on_change = function(_, item)
        if item and item.family and not chosen then
          vim.schedule(function()
            M.apply({ family = item.family, size = current.size })
          end)
        end
      end,
      confirm = function(picker, item)
        chosen = item or false
        picker:close()
      end,
      on_close = function()
        vim.schedule(function()
          if not chosen then
            return M.apply(current)
          end
          if chosen.family then
            return confirm_family(chosen.family)
          end
          M.apply(current)
          M.install(chosen.download, function(family, problem)
            if not family then
              return vim.notify(problem, vim.log.levels.ERROR)
            end
            confirm_family(family)
          end)
        end)
      end,
    })
  end)
end

return M
