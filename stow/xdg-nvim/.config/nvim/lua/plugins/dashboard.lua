local header = [[
██████╗ ██╗██╗     ██╗      ██████╗  ██████╗██╗  ██╗ █████╗ ███╗   ██╗
██╔══██╗██║██║     ██║      ╚════██╗██╔════╝██║  ██║██╔══██╗████╗  ██║
██████╔╝██║██║     ██║       █████╔╝██║     ███████║███████║██╔██╗ ██║
██╔═══╝ ██║██║     ██║       ╚═══██╗██║     ██╔══██║██╔══██║██║╚██╗██║
██║     ██║███████╗███████╗ ██████╔╝╚██████╗██║  ██║██║  ██║██║ ╚████║
╚═╝     ╚═╝╚══════╝╚══════╝ ╚═════╝  ╚═════╝╚═╝  ╚═╝╚═╝  ╚═╝╚═╝  ╚═══╝
]]

return {
  {
    "snacks.nvim",
    opts = function(_, opts)
      opts.dashboard = opts.dashboard or {}
      opts.dashboard.width = 64
      opts.dashboard.preset = opts.dashboard.preset or {}

      opts.dashboard.preset.header = header
      opts.dashboard.preset.keys = {
        { icon = " ", key = "f", desc = "Find File", action = ":lua Snacks.dashboard.pick('files')" },
        { icon = " ", key = "n", desc = "New File", action = ":ene | startinsert" },
        { icon = " ", key = "g", desc = "Find Text", action = ":lua Snacks.dashboard.pick('live_grep')" },
        { icon = " ", key = "r", desc = "Recent Files", action = ":lua Snacks.dashboard.pick('oldfiles')" },
        {
          icon = " ",
          key = "c",
          desc = "Config",
          action = ":lua Snacks.dashboard.pick('files', { cwd = vim.fn.stdpath('config') })",
        },
        { icon = " ", key = "s", desc = "Restore Session", section = "session" },
        { icon = "󰒲 ", key = "l", desc = "Lazy", action = ":Lazy" },
        { icon = " ", key = "q", desc = "Quit", action = ":qa" },
      }

      opts.dashboard.formats = vim.tbl_deep_extend("force", opts.dashboard.formats or {}, {
        header = { "%s", align = "center", hl = "SnacksDashboardHeader" },
      })

      opts.dashboard.sections = {
        { section = "header" },
        { section = "keys", gap = 1, padding = 1 },
        { pane = 2, icon = " ", title = "Projects", section = "projects", indent = 2, padding = 1, limit = 5 },
        {
          pane = 2,
          icon = " ",
          title = "Recent Files",
          section = "recent_files",
          indent = 2,
          padding = 1,
          limit = 5,
        },
        { section = "startup" },
      }
    end,
  },
}
