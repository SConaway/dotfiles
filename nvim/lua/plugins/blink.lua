local util = require "config.util"

return {
  -- wrapped in a list: plugins/init.lua treats a table `src` as a list of specs
  src = {
    {
      src = util.gh "saghen/blink.cmp", -- completion!
      version = vim.version.range "1.*", -- v1 release tags ship prebuilt fuzzy binaries
    },
  },
  defer = true,
  config = function()
    local blink = require "blink.cmp"

    blink.setup {
      -- keys: https://cmp.saghen.dev/configuration/keymap.html#super-tab
      --  - <tab>: accept
      --  - <c-space>: trigger (also auto)
      keymap = { preset = "super-tab" },
      completion = {
        documentation = { auto_show = true, auto_show_delay_ms = 200 },
      },
      sources = {
        default = { "lsp", "path", "snippets", "buffer" },
      },
      -- snippets come from `~/.config/nvim/snippets/` by default
      fuzzy = { implementation = "prefer_rust_with_warning" },
    }

    -- tell every LSP about blink's completion capabilities
    vim.lsp.config("*", { capabilities = blink.get_lsp_capabilities() })

    -- disable completion for inputs!
    vim.api.nvim_create_autocmd("FileType", {
      pattern = { "snacks_input", "snacks_picker_input" },
      callback = function(args) vim.b[args.buf].completion = false end,
    })
  end,
}
