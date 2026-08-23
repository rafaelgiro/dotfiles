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
  "LspInlayHint",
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

local function transparent_lualine_theme()
  package.loaded["lualine.themes.auto"] = nil
  local ok, theme = pcall(require, "lualine.themes.auto")
  if not ok or type(theme) ~= "table" then
    return "auto"
  end

  local muted = theme.normal and theme.normal.b and theme.normal.b.fg
  local out = {}
  for mode, sections in pairs(theme) do
    out[mode] = {}
    for section, hl in pairs(sections) do
      local new = vim.deepcopy(hl)
      if section == "a" and hl.bg then
        new.fg = hl.bg
      elseif mode == "inactive" and muted then
        new.fg = muted
      end
      new.bg = "NONE"
      out[mode][section] = new
    end
  end
  return out
end

return {
  {
    "nvim-lualine/lualine.nvim",
    opts = function(_, opts)
      opts.options = opts.options or {}
      opts.options.theme = transparent_lualine_theme()
    end,
  },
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
