-- Groups whose background differs from Normal's but should still show the terminal through.
-- Drop this list to keep floats, popups and the statusline opaque.
local extra_transparent = {
  "NormalFloat",
  "FloatBorder",
  "FloatTitle",
  "FloatFooter",
  "Pmenu",
  "StatusLine",
  "StatusLineNC",
  "TabLine",
  "TabLineFill",
  "WinBar",
  "WinBarNC",
  "MsgArea",
}

-- Clears the background of every group painted in the theme's Normal background, so plugin
-- windows (neo-tree, telescope, snacks) follow without being named individually.
local function make_transparent()
  local normal = vim.api.nvim_get_hl(0, { name = "Normal" })
  local bg = normal.bg

  for name, hl in pairs(vim.api.nvim_get_hl(0, {})) do
    if not hl.link and hl.bg ~= nil and hl.bg == bg then
      hl.bg = nil
      hl.ctermbg = nil
      vim.api.nvim_set_hl(0, name, hl)
    end
  end

  for _, name in ipairs(extra_transparent) do
    local hl = vim.api.nvim_get_hl(0, { name = name, link = false })
    hl.bg = nil
    hl.ctermbg = nil
    vim.api.nvim_set_hl(0, name, hl)
  end
end

return {
  {
    "akinsho/horizon.nvim",
    init = function()
      vim.api.nvim_create_autocmd("ColorScheme", {
        group = vim.api.nvim_create_augroup("transparent_background", { clear = true }),
        callback = make_transparent,
      })
    end,
  },
  {
    "LazyVim/LazyVim",
    opts = { colorscheme = "horizon" },
  },
}
