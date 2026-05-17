local palette = {
  -- Extracted from your current gh0stzk setup:
  -- bspwm/rices/varinka/theme-config.bash + alacritty/rice-colors.toml + varinka/config.ini accent colors
  bg = "#212529",
  bg_dark = "#2C3136",
  bg_darker = "#343a40",
  fg = "#f8f9fa",
  fg_muted = "#ced4da",
  gutter = "#6c757d",

  blue = "#0f94d2",
  cyan = "#00B19F",
  green = "#B9C244",
  purple = "#6C77BB",
  pink = "#dc5bbc",
  yellow = "#fac33b",
  peach = "#de8658",
}

return {
  {
    "folke/tokyonight.nvim",
    lazy = true,
    opts = {
      style = "night",
      transparent = true,
      terminal_colors = true,
      styles = {
        sidebars = "transparent",
        floats = "dark",
      },
      on_colors = function(c)
        c.bg = palette.bg
        c.bg_dark = palette.bg_dark
        c.bg_dark1 = palette.bg_darker
        c.bg_float = palette.bg_dark
        c.bg_popup = palette.bg_dark
        c.bg_sidebar = palette.bg
        c.bg_highlight = palette.bg_darker
        c.bg_statusline = palette.bg_dark

        c.fg = palette.fg
        c.fg_dark = palette.fg_muted
        c.fg_float = palette.fg
        c.fg_sidebar = palette.fg_muted
        c.fg_gutter = palette.gutter
        c.comment = palette.gutter

        c.blue = palette.blue
        c.cyan = palette.cyan
        c.green = palette.green
        c.magenta = palette.pink
        c.purple = palette.purple
        c.yellow = palette.yellow
        c.orange = palette.peach
        c.red = palette.pink

        c.border = palette.bg_darker
        c.border_highlight = palette.blue

        c.error = palette.pink
        c.warning = palette.yellow
        c.info = palette.blue
        c.hint = palette.cyan

        c.terminal = {
          black = "#2C3136",
          black_bright = "#343a40",
          red = "#dee2e6",
          red_bright = "#dee2e6",
          green = "#adb5bd",
          green_bright = "#adb5bd",
          yellow = "#e9ecef",
          yellow_bright = "#e9ecef",
          blue = "#495057",
          blue_bright = "#495057",
          magenta = "#ced4da",
          magenta_bright = "#ced4da",
          cyan = "#6c757d",
          cyan_bright = "#6c757d",
          white = "#f8f9fa",
          white_bright = "#f8f9fa",
        }
      end,
      on_highlights = function(hl, c)
        hl.Normal = { fg = c.fg, bg = "NONE" }
        hl.NormalNC = { fg = c.fg, bg = "NONE" }
        hl.SignColumn = { bg = "NONE" }
        hl.EndOfBuffer = { fg = palette.bg_dark, bg = "NONE" }

        hl.CursorLine = { bg = palette.bg_dark }
        hl.CursorLineNr = { fg = palette.blue, bold = true }
        hl.LineNr = { fg = palette.gutter }
        hl.ColorColumn = { bg = palette.bg_dark }
        hl.WinSeparator = { fg = palette.bg_darker, bg = "NONE" }

        hl.Visual = { bg = palette.bg_darker }
        hl.Search = { fg = palette.bg, bg = palette.blue }
        hl.CurSearch = { fg = palette.bg, bg = palette.green }
        hl.IncSearch = { fg = palette.bg, bg = palette.green }

        hl.NormalFloat = { fg = c.fg, bg = palette.bg_dark }
        hl.FloatBorder = { fg = palette.blue, bg = palette.bg_dark }
        hl.FloatTitle = { fg = palette.cyan, bg = palette.bg_dark, bold = true }

        hl.Pmenu = { fg = c.fg, bg = palette.bg_dark }
        hl.PmenuSel = { fg = c.fg, bg = palette.bg_darker, bold = true }
        hl.PmenuSbar = { bg = palette.bg_darker }
        hl.PmenuThumb = { bg = palette.blue }

        hl.BlinkCmpMenu = { fg = c.fg, bg = palette.bg_dark }
        hl.BlinkCmpMenuBorder = { fg = palette.blue, bg = palette.bg_dark }
        hl.BlinkCmpMenuSelection = { fg = c.fg, bg = palette.bg_darker, bold = true }
        hl.BlinkCmpDoc = { fg = c.fg, bg = palette.bg_dark }
        hl.BlinkCmpDocBorder = { fg = palette.cyan, bg = palette.bg_dark }
        hl.BlinkCmpSignatureHelp = { fg = c.fg, bg = palette.bg_dark }
        hl.BlinkCmpSignatureHelpBorder = { fg = palette.cyan, bg = palette.bg_dark }

        hl.TelescopeNormal = { fg = c.fg, bg = palette.bg_dark }
        hl.TelescopeBorder = { fg = palette.blue, bg = palette.bg_dark }
        hl.TelescopePromptNormal = { fg = c.fg, bg = palette.bg }
        hl.TelescopePromptBorder = { fg = palette.cyan, bg = palette.bg }
        hl.TelescopePromptTitle = { fg = palette.bg, bg = palette.cyan, bold = true }
        hl.TelescopeResultsNormal = { fg = c.fg, bg = palette.bg_dark }
        hl.TelescopeResultsBorder = { fg = palette.blue, bg = palette.bg_dark }
        hl.TelescopePreviewNormal = { fg = c.fg, bg = palette.bg_dark }
        hl.TelescopePreviewBorder = { fg = palette.blue, bg = palette.bg_dark }
        hl.TelescopeSelection = { fg = c.fg, bg = palette.bg_darker, bold = true }

        hl.NeoTreeNormal = { fg = c.fg, bg = "NONE" }
        hl.NeoTreeNormalNC = { fg = c.fg, bg = "NONE" }
        hl.NeoTreeFloatBorder = { fg = palette.blue, bg = palette.bg_dark }
        hl.NeoTreeWinSeparator = { fg = palette.bg_darker, bg = "NONE" }
        hl.NeoTreeCursorLine = { bg = palette.bg_dark }
        hl.NeoTreeDirectoryName = { fg = palette.blue }
        hl.NeoTreeRootName = { fg = palette.cyan, bold = true }

        hl.BufferLineFill = { bg = "NONE" }
        hl.BufferLineBackground = { fg = palette.gutter, bg = "NONE" }
        hl.BufferLineBufferSelected = { fg = palette.fg, bg = palette.bg_dark, bold = true }
        hl.BufferLineSeparator = { fg = palette.bg_darker, bg = "NONE" }
        hl.BufferLineSeparatorSelected = { fg = palette.blue, bg = palette.bg_dark }
        hl.BufferLineIndicatorSelected = { fg = palette.blue, bg = palette.bg_dark }

        hl.SnacksPicker = { fg = c.fg, bg = palette.bg_dark }
        hl.SnacksPickerBorder = { fg = palette.blue, bg = palette.bg_dark }
        hl.SnacksPickerInput = { fg = c.fg, bg = palette.bg }
        hl.SnacksPickerPrompt = { fg = palette.cyan, bold = true }
        hl.SnacksPickerMatch = { fg = palette.blue, bold = true }
        hl.SnacksPickerSearch = { fg = palette.bg, bg = palette.green }
        hl.SnacksPickerList = { fg = c.fg, bg = palette.bg_dark }
        hl.SnacksPickerListCursorLine = { fg = c.fg, bg = palette.bg_darker }
        hl.SnacksPickerPreview = { fg = c.fg, bg = palette.bg_dark }

        hl.SnacksDashboardHeader = { fg = palette.blue, bold = true }
        hl.SnacksDashboardIcon = { fg = palette.cyan }
        hl.SnacksDashboardDesc = { fg = palette.fg_muted }
        hl.SnacksDashboardKey = { fg = palette.green, bold = true }
        hl.SnacksDashboardSpecial = { fg = palette.purple }
        hl.SnacksDashboardFooter = { fg = palette.gutter }

        hl.DiagnosticSignError = { fg = palette.pink, bg = "NONE" }
        hl.DiagnosticSignWarn = { fg = palette.yellow, bg = "NONE" }
        hl.DiagnosticSignInfo = { fg = palette.blue, bg = "NONE" }
        hl.DiagnosticSignHint = { fg = palette.cyan, bg = "NONE" }

        hl.DiagnosticVirtualTextError = { fg = palette.pink, bg = "#3d2b36" }
        hl.DiagnosticVirtualTextWarn = { fg = palette.yellow, bg = "#3d3725" }
        hl.DiagnosticVirtualTextInfo = { fg = palette.blue, bg = "#233744" }
        hl.DiagnosticVirtualTextHint = { fg = palette.cyan, bg = "#1f3834" }

        hl.LspReferenceText = { bg = palette.bg_darker }
        hl.LspReferenceRead = { bg = palette.bg_darker }
        hl.LspReferenceWrite = { bg = palette.bg_darker, bold = true }
      end,
    },
  },

  {
    "LazyVim/LazyVim",
    opts = {
      colorscheme = "tokyonight",
    },
  },
}
