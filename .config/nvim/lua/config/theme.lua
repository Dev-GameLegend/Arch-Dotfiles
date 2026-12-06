-- lua/config/theme.lua
-- Applies the active theme from ~/.config/color-schemes to Neovim, and re-applies it
-- live (in every open Neovim) whenever you switch themes.
--
-- It reads  <color-schemes>/current  (the active theme's name) and then
--           <color-schemes>/<name>/nvim/colors.lua  (the palette table),
-- and feeds the palette to base16-nvim. Backgrounds are then stripped
-- so the terminal's transparency shows through.
local M = {}
local uv = vim.uv or vim.loop
local root = (vim.env.XDG_CONFIG_HOME or (vim.env.HOME .. "/.config")) .. "/color-schemes"

-- Highlight groups whose background is removed
local transparent_groups = {
  "Normal",
  "NormalNC",
  "NormalFloat",
  "FloatBorder",
  "FloatTitle",
  "SignColumn",
  "EndOfBuffer",
  "LineNr",
  "CursorLineNr",
  "FoldColumn",
  "WinSeparator",
  "VertSplit",
  "MsgArea",
  -- snacks explorer / picker (LazyVim's file tree)
  "SnacksNormal",
  "SnacksNormalNC",
  "SnacksWinBar",
  "SnacksWinBarNC",
  "SnacksPickerNormal",
  "SnacksPickerBorder",
  "SnacksPickerInput",
  "SnacksPickerInputBorder",
  "SnacksPickerList",
  "SnacksPickerListBorder",
  "SnacksPickerPreview",
  "SnacksPickerPreviewBorder",
  "SnacksPickerBox",
  "SnacksPickerBoxBorder",
  -- which-key, notifications
  "WhichKeyNormal",
  "NotifyBackground",
}

local function make_transparent()
  for _, group in ipairs(transparent_groups) do
    local hl = vim.api.nvim_get_hl(0, { name = group, link = false })
    -- skip groups that don't exist yet, so we don't block a plugin's default link
    if next(hl) ~= nil then
      hl.bg, hl.ctermbg = nil, nil -- drop the background, keep the foreground
      ---@diagnostic disable-next-line: param-type-mismatch
      vim.api.nvim_set_hl(0, group, hl)
    end
  end
end

local function read_palette()
  local f = io.open(root .. "/current", "r")
  if not f then
    return nil
  end
  local name = (f:read("*l") or ""):gsub("%s+", "")
  f:close()
  if name == "" then
    return nil
  end
  local ok, pal = pcall(dofile, ("%s/%s/nvim/colors.lua"):format(root, name))
  if ok and type(pal) == "table" then
    return pal, name
  end
  return nil
end

function M.apply()
  local p = read_palette()
  if not p then
    pcall(vim.cmd.colorscheme, "habamax") -- fallback if the switcher isn't set up
    make_transparent()
    return
  end
  -- Palette -> base16 slots. Edit this mapping if you want different syntax colors.
  require("base16-colorscheme").setup({
    base00 = p.bg0,
    base01 = p.bg1,
    base02 = p.bg2,
    base03 = p.gray,
    base04 = p.gray,
    base05 = p.fg,
    base06 = p.fg,
    base07 = p.fg,
    base08 = p.red,
    base09 = p.orange,
    base0A = p.yellow,
    base0B = p.green,
    base0C = p.cyan,
    base0D = p.blue,
    base0E = p.purple,
    base0F = p.orange,
  })
  vim.g.colors_name = "switcher"
  make_transparent()
end

local watcher, pending
function M.watch()
  if watcher or not uv.fs_stat(root) then
    return
  end
  local w = uv.new_fs_event()
  if not w then
    return
  end
  watcher = w
  w:start(root, {}, function(err, fname)
    if err or fname ~= "current" then
      return
    end
    vim.schedule(function()
      if pending then
        return
      end
      pending = true
      vim.defer_fn(function() -- debounce: the file is written in more than one step
        pending = false
        M.apply()
      end, 100)
    end)
  end)
end

-- Re-strip backgrounds if any plugin or :colorscheme resets them
vim.api.nvim_create_autocmd("ColorScheme", {
  callback = function()
    vim.schedule(make_transparent)
  end,
})

return M
