local wezterm = require("wezterm")
local act = wezterm.action
local config = wezterm.config_builder()

wezterm.on("format-tab-title", function(tab)
	local pane = tab.active_pane
	local process = pane.foreground_process_name:match("([^/\\]+)$") or ""
	local cwd = pane.current_working_dir
	local folder = ""
	if cwd then
		folder = cwd.file_path:match("([^/]+)/*$") or ""
	end
	local title
	if folder ~= "" and process ~= "" then
		title = folder .. " — " .. process
	elseif folder ~= "" then
		title = folder
	else
		title = process
	end
	return " " .. title .. " "
end)

config = {
	default_cursor_style = "BlinkingBar",
	automatically_reload_config = true,
	window_close_confirmation = "NeverPrompt",
	window_decorations = "RESIZE",
	color_scheme = "Horizon Dark (Gogh)",
	font_size = 16,
	font = wezterm.font("Mononoki Nerd Font Mono", { weight = "Bold", stretch = "Normal", style = "Normal" }),

	-- Tab bar
	enable_tab_bar = true,
	use_fancy_tab_bar = false,
	tab_bar_at_bottom = true,
	hide_tab_bar_if_only_one_tab = true,
	tab_max_width = 32,

	colors = {
		tab_bar = {
			background = "#1c1e26",
			active_tab = {
				bg_color = "#e95678",
				fg_color = "#1c1e26",
				intensity = "Bold",
			},
			inactive_tab = {
				bg_color = "#1c1e26",
				fg_color = "#6c6f93",
			},
			inactive_tab_hover = {
				bg_color = "#2e303e",
				fg_color = "#d5d8da",
			},
			new_tab = {
				bg_color = "#1c1e26",
				fg_color = "#6c6f93",
			},
			new_tab_hover = {
				bg_color = "#2e303e",
				fg_color = "#d5d8da",
			},
		},
	},

	keys = {
		{ key = "t", mods = "CMD", action = act.SpawnTab("CurrentPaneDomain") },
		{ key = "w", mods = "CMD", action = act.CloseCurrentTab({ confirm = false }) },
		{ key = "[", mods = "CMD|SHIFT", action = act.ActivateTabRelative(-1) },
		{ key = "]", mods = "CMD|SHIFT", action = act.ActivateTabRelative(1) },
		{ key = "1", mods = "CMD", action = act.ActivateTab(0) },
		{ key = "2", mods = "CMD", action = act.ActivateTab(1) },
		{ key = "3", mods = "CMD", action = act.ActivateTab(2) },
		{ key = "4", mods = "CMD", action = act.ActivateTab(3) },
		{ key = "5", mods = "CMD", action = act.ActivateTab(4) },
	},
}

return config
