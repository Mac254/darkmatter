local state = require("darkmatter.state")

local M = {}

local levels = { { "Strong", 0.92 }, { "Medium", 0.85 }, { "Light", 0.7 } }

local see_through = {
  "Normal",
  "NormalNC",
  "SignColumn",
  "EndOfBuffer",
  "LineNr",
  "LineNrAbove",
  "LineNrBelow",
  "FoldColumn",
  "WinSeparator",
  "NeoTreeNormal",
  "NeoTreeNormalNC",
  "NeoTreeEndOfBuffer",
  "NeoTreeWinSeparator",
  "SnacksDashboardNormal",
  "TreesitterContext",
}

function M.settings()
  return state.get("background")
end

local function window()
  if vim.env.DARKMATTER_WINDOW == "darkmatter-window" and vim.g.neovide then
    return "darkmatter-window"
  end
  return vim.env.DARKMATTER_WINDOW == "kitty" and "kitty" or nil
end

function M.can_show()
  return window() ~= nil
end

local function normal_color()
  local color = vim.api.nvim_get_hl(0, { name = "Normal", link = false }).bg
  return color and ("#%06x"):format(color)
end

local function write_launch_file(settings)
  if not settings or not settings.image then
    vim.fn.delete(state.background_file)
    return
  end
  vim.fn.writefile({
    settings.image,
    tostring(settings.dim),
    settings.color or "#1f1f24",
    settings.shuffle and M.folder() or "",
  }, state.background_file)
end

function M.folder()
  local settings = M.settings() or {}
  local candidates = { settings.folder or "", "~/Pictures/Wallpapers", "~/Pictures", "~" }
  for _, candidate in ipairs(candidates) do
    local path = vim.fn.expand(candidate)
    if path ~= "" and vim.fn.isdirectory(path) == 1 then
      return path
    end
  end
end

function M.images()
  local images = vim.fs.find(function(name)
    return name:lower():match("%.png$") or name:lower():match("%.jpe?g$") or name:lower():match("%.webp$")
  end, { path = M.folder(), type = "file", limit = 500 })
  table.sort(images)
  return images
end

function M.apply_highlights()
  local settings = M.settings()
  if not settings or not settings.image then
    return
  end
  local color = normal_color()
  if vim.g.colors_name and color and color ~= settings.color then
    settings.color = color
    state.set("background", settings)
    write_launch_file(settings)
  end
  if not M.can_show() then
    return
  end
  for _, name in ipairs(see_through) do
    if name == "Normal" and window() ~= "kitty" then
      goto continue
    end
    local highlight = vim.api.nvim_get_hl(0, { name = name, link = false })
    highlight.bg = nil
    highlight.ctermbg = nil
    vim.api.nvim_set_hl(0, name, highlight)
    ::continue::
  end
end

function M.paint(settings)
  vim.g.neovide_background_image_dim = settings and settings.dim or 0.85
  vim.g.neovide_background_image = settings and settings.image or ""
end

local function show(settings)
  if not M.can_show() then
    if settings then
      vim.notify("Saved. Open the window version to see it: darkmatter --gui")
    end
    return
  end
  if window() == "darkmatter-window" then
    M.paint(settings)
    return require("darkmatter.themes").load()
  end
  vim.system({ "kitten", "@", "set-background-image", settings and settings.image or "none" }, {}, function(result)
    if result.code ~= 0 then
      vim.schedule(function()
        vim.notify("Reopen Darkmatter to see the new background.")
      end)
    end
  end)
  require("darkmatter.themes").load()
end

function M.set(changes)
  local settings = changes
    and vim.tbl_extend("force", { dim = 0.85, color = normal_color() }, M.settings() or {}, changes)
  state.set("background", settings)
  write_launch_file(settings)
  show(settings)
end

function M.choose_image()
  Snacks.picker.files({
    title = "Background image",
    cwd = M.folder(),
    ft = { "png", "jpg", "jpeg", "webp" },
    confirm = function(picker, item)
      picker:close()
      if item then
        M.set({ image = Snacks.picker.util.path(item) })
      end
    end,
  })
end

function M.next()
  local images = M.images()
  if #images == 0 then
    return vim.notify("No images in " .. M.folder(), vim.log.levels.WARN)
  end
  local current = (M.settings() or {}).image
  local index = vim.fn.index(images, current) + 1
  M.set({ image = images[index % #images + 1] })
end

function M.choose_folder()
  vim.ui.input({ prompt = "Folder of images", default = M.folder(), completion = "dir" }, function(input)
    if not input or input == "" then
      return
    end
    local folder = vim.fs.normalize(input)
    if vim.fn.isdirectory(folder) == 0 then
      return vim.notify("That folder does not exist: " .. folder, vim.log.levels.WARN)
    end
    M.set({ folder = folder })
    if not M.settings().image then
      M.next()
    end
  end)
end

function M.choose_dimming()
  vim.ui.select(levels, {
    prompt = "Dimming",
    format_item = function(level)
      return level[1]
    end,
  }, function(level)
    if level then
      M.set({ dim = level[2] })
      if window() == "kitty" then
        vim.notify("The new dimming shows the next time you open Darkmatter.")
      end
    end
  end)
end

function M.pick()
  local settings = M.settings()
  local choices = {
    { "Choose an Image", M.choose_image },
    { "Next Image", M.next },
    { "Change Image Folder", M.choose_folder },
  }
  if settings and settings.image then
    vim.list_extend(choices, {
      {
        settings.shuffle and "Keep the Same Image" or "New Image Each Time",
        function()
          M.set({ shuffle = not settings.shuffle })
        end,
      },
      { "Change Dimming", M.choose_dimming },
      {
        "Remove Background",
        function()
          M.set(nil)
        end,
      },
    })
  end
  vim.ui.select(choices, {
    prompt = "Background",
    format_item = function(choice)
      return choice[1]
    end,
  }, function(choice)
    if choice then
      choice[2]()
    end
  end)
end

function M.setup()
  vim.api.nvim_create_autocmd("ColorScheme", {
    group = vim.api.nvim_create_augroup("darkmatter_background", { clear = true }),
    callback = vim.schedule_wrap(M.apply_highlights),
  })
  local settings = M.settings()
  if window() == "darkmatter-window" and settings and settings.image then
    local image = vim.env.DARKMATTER_IMAGE
    M.paint(vim.tbl_extend("force", settings, { image = image ~= "" and image or nil }))
  end
  M.apply_highlights()
end

return M
