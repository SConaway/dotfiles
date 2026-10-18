-- the rest of mini.nvim's submodules (installed by plugins/mini.lua) that
-- don't need to be ready before the first keystroke.
return {
  defer = true,
  config = function()
    require("mini.icons").mock_nvim_web_devicons()

    require("mini.surround").setup()
    require("mini.splitjoin").setup()

    require("mini.move").setup {
      mappings = {
        -- Move visual selection in Visual mode.
        left = "<M-Left>",
        right = "<M-Right>",
        down = "<M-Down>",
        up = "<M-Up>",
        -- Move current line in Normal mode
        line_left = "<M-Left>",
        line_right = "<M-Right>",
        line_down = "<M-Down>",
        line_up = "<M-Up>",
      },
    }
  end,
}
