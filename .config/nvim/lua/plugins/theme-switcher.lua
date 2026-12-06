-- lua/plugins/theme-switcher.lua
-- Makes LazyVim use the colors chosen by the theme switcher.
return {
  { "RRethy/base16-nvim", lazy = false, priority = 1000 },
  {
    "LazyVim/LazyVim",
    opts = {
      colorscheme = function()
        local theme = require("config.theme")
        theme.apply()
        theme.watch()
      end,
    },
  },
}
