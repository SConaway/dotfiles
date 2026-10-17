local util = require "config.util"

return {
  src = {
    util.gh "MunifTanjim/nui.nvim", -- needed for noice
    util.gh "folke/noice.nvim", -- noice: new UI for messages, cmdline, popup
  },
  config = function()
    require("noice").setup {
      lsp = {
        -- override markdown rendering so that **cmp** and other plugins use **Treesitter**
        override = {
          ["vim.lsp.util.convert_input_to_markdown_lines"] = true,
          ["vim.lsp.util.stylize_markdown"] = true,
          ["cmp.entry.get_documentation"] = true, -- requires hrsh7th/nvim-cmp
        },
        progress = { enabled = false },
      },
      -- combine snacks.notifier + noice notify!
      notify = {},
      -- you can enable a preset for easier configuration
      presets = {
        command_palette = true, -- position the cmdline and popupmenu together
        long_message_to_split = true, -- long messages will be sent to a split
        lsp_doc_border = true, -- add a border to hover docs and signature help
      },
    }
  end,
}
