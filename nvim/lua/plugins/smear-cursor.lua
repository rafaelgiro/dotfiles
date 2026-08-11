return {
  "sphamba/smear-cursor.nvim",
  -- Disabled: Ghostty's cursor_warp GPU shader draws the trail instead.
  -- This plugin renders its smear with Unicode block glyphs inside the cell
  -- grid, so its edges are stair-stepped and it double-draws over the shader.
  enabled = false,
  opts = {
    -- Smear cursor color. Defaults to Cursor GUI color if not set.
    -- Set to "none" to match the text color at the target cursor position.
    -- Can be a hex color code, or a highlight group name.
    -- horizon's Cursor highlight is #e95378 (red), hence the override.
    cursor_color = "#d3cdc3",
  },
}
