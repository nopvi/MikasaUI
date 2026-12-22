local home = os.getenv("HOME")
local data = os.getenv("XDG_DATA_HOME") or home .. "/.local/share"
local plugin_path = data .. "/mikasa-ui/plugins/hyprbars.so"
local plugin_file = io.open(plugin_path, "rb")
if plugin_file then
    plugin_file:close()
    -- Loads are declarative: keep this declaration on every config pass.
    hl.plugin.load(plugin_path)
end

local loaded = false
for _, plugin in ipairs(hl.get_loaded_plugins()) do
    if plugin.name == "hyprbars" then
        loaded = true
        break
    end
end

-- The plugin is loaded after the first pass, then Hyprland reloads the config.
if not loaded then return end

local scheme = require("scheme.current")
local function shell_quote(value)
    return "'" .. value:gsub("'", "'\\''") .. "'"
end
local window_action = shell_quote(home .. "/.local/bin/qs-window-action")

hl.config({
    plugin = {
        hyprbars = {
            bar_color = "rgba(" .. scheme.surfaceContainer .. "f2)",
            ["col.text"] = "rgba(" .. scheme.text .. "ff)",
            bar_height = 30,
            bar_text_size = 13,
            bar_text_font = "Rubik",
            bar_text_align = "left",
            bar_buttons_alignment = "right",
            bar_button_padding = 6,
            bar_part_of_window = true,
        },
    },
})

-- Buttons are specified from right to left; maximize sits nearest the edge.
-- Hyprbars focuses the clicked window before running its button command.
hl.plugin.hyprbars.add_button({
    bg_color = "rgba(" .. scheme.primaryContainer .. "ff)",
    fg_color = "rgba(" .. scheme.onPrimaryContainer .. "ff)",
    size = 17,
    icon = "□",
    action = window_action .. " maximize",
})
hl.plugin.hyprbars.add_button({
    bg_color = "rgba(" .. scheme.surface2 .. "ff)",
    fg_color = "rgba(" .. scheme.text .. "ff)",
    size = 17,
    icon = "−",
    action = window_action .. " minimize",
})
