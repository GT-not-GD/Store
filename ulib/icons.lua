-- ulib/icons.lua
-- Dota icons from game files (panorama/images/...): loaded once, then served from the cache.
--
--   local Icons = require("ulib.icons")
--   Icons.Item("black_king_bar")       -- also accepts "item_black_king_bar"; aspect ratio 88:64
--   Icons.Hero("npc_dota_hero_lion")   -- small square hero icon, as on the minimap
--   Icons.HeroPortrait("npc_dota_hero_lion") -- scoreboard portrait; aspect ratio 128:72
--   Icons.Spell("lion_voodoo")
--   Icons.Image("panorama/images/...") -- any path
-- Return a handle for Render.Image / Panel:Entry, or nil if the image could not be loaded.
-- Preload items that will definitely be needed at script scope, not in the first frame.

local Icons = {}

-- This module is shared by all scripts, so the cache is shared too.
local cache = {} -- path -> handle | false

function Icons.Image(path)
    local handle = cache[path]
    if handle == nil then
        local ok, result = pcall(Render.LoadImage, path)
        handle = (ok and result and result ~= 0) and result or false
        cache[path] = handle
    end
    return handle or nil
end

function Icons.Item(name)
    return Icons.Image("panorama/images/items/" .. name:gsub("^item_", "") .. "_png.vtex_c")
end

function Icons.Hero(unit_name)
    return Icons.Image("panorama/images/heroes/icons/" .. unit_name .. "_png.vtex_c")
end

function Icons.HeroPortrait(unit_name)
    return Icons.Image("panorama/images/heroes/" .. unit_name .. "_png.vtex_c")
end

function Icons.Spell(ability_name)
    return Icons.Image("panorama/images/spellicons/" .. ability_name .. "_png.vtex_c")
end

return Icons
