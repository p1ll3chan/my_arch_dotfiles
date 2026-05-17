return {
  {
    "LazyVim/LazyVim",
    opts = function()
      vim.opt.termguicolors = true
      vim.opt.cursorline = true
      vim.opt.pumblend = 10
      vim.opt.winblend = 0
    end,
  },

  {
    "akinsho/bufferline.nvim",
    opts = function(_, opts)
      opts.options = opts.options or {}
      opts.options.separator_style = "thin"
      opts.options.always_show_bufferline = false
      opts.options.show_close_icon = false
      opts.options.show_buffer_close_icons = false
    end,
  },

  {
    "nvim-lualine/lualine.nvim",
    opts = function(_, opts)
      opts.options = opts.options or {}
      opts.options.theme = "tokyonight"
      opts.options.globalstatus = true
      opts.options.component_separators = { left = "│", right = "│" }
      opts.options.section_separators = { left = "", right = "" }
    end,
  },

  {
    "folke/noice.nvim",
    opts = function(_, opts)
      opts.cmdline = vim.tbl_deep_extend("force", opts.cmdline or {}, { view = "cmdline_popup" })
      opts.views = vim.tbl_deep_extend("force", opts.views or {}, {
        cmdline_popup = { border = { style = "rounded" } },
        popupmenu = { border = { style = "rounded" } },
      })
    end,
  },

  {
    "snacks.nvim",
    opts = function(_, opts)
      opts.picker = vim.tbl_deep_extend("force", opts.picker or {}, {
        win = {
          input = { border = "rounded" },
          list = { border = "rounded" },
          preview = { border = "rounded" },
        },
      })
    end,
  },

  {
    "nvim-neo-tree/neo-tree.nvim",
    optional = true,
    opts = function(_, opts)
      opts.popup_border_style = "rounded"
      opts.filesystem = opts.filesystem or {}
      opts.filesystem.filtered_items = opts.filesystem.filtered_items or {}
      opts.filesystem.filtered_items.visible = true
    end,
  },

  {
    "nvim-telescope/telescope.nvim",
    optional = true,
    opts = function(_, opts)
      opts.defaults = opts.defaults or {}
      opts.defaults.winblend = 0
      opts.defaults.borderchars = {
        prompt = { "╭", "─", "╮", "│", "╯", "─", "╰", "│" },
        results = { "├", "─", "┤", "│", "╯", "─", "╰", "│" },
        preview = { "╭", "─", "╮", "│", "╯", "─", "╰", "│" },
      }
    end,
  },
}
