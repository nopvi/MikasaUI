local home   = os.getenv("HOME")
local hypr   = home .. "/.config/hypr"
package.path = package.path .. ";" .. hypr .. "/?.lua"

-- Create a file if it doesn't exist, optionally with initial content
local function maybe_create(file, content)
    local f = io.open(file)

    if f then
        f:close()
        return true
    end

    f = io.open(file, "w")
    if not f then return false end

    if content then f:write(content) end
    f:close()
    return true
end

-- Copy src to dst, but only if dst doesn't already exist
local function maybe_copy(src, dst)
    local out = io.open(dst)
    if out then
        out:close()
        return
    end

    local input = io.open(src, "r")
    if not input then return end

    out = io.open(dst, "w")
    if out then
        out:write(input:read("*a"))
        out:close()
    end
    input:close()
end

-- Maybe set current colours to defaults
maybe_copy(hypr .. "/scheme/default.lua", hypr .. "/scheme/current.lua")

-- User variables (optional overrides for variables.lua)
local user_vars_file = hypr .. "/user-vars.lua"
maybe_create(user_vars_file, "return {}\n")
local ok, overrides = pcall(dofile, user_vars_file)
if not ok or type(overrides) ~= "table" then
    overrides = {}
end

local vars = require("variables")
for k, v in pairs(overrides) do
    vars[k] = v
end

-- Default monitor conf
hl.monitor({
    output   = "",
    mode     = "preferred",
    position = "auto",
    scale    = 1,
})

-- Configs
require("hyprland.env")
require("hyprland.general")
require("hyprland.input")
require("hyprland.misc")
require("hyprland.animations")
require("hyprland.decoration")
require("hyprland.group")
require("hyprland.window-controls")
require("hyprland.execs")
require("hyprland.rules")
require("hyprland.gestures")
dofile(hypr .. "/hyprland/keybinds.lua")

-- User configs
local user_config_file = hypr .. "/user-config.lua"
if maybe_create(user_config_file) then
    dofile(user_config_file)
end
