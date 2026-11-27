-- ulib/store.lua
-- Script tables stored in JSON files at configs/ulib_<name>.json (match history, caches, etc.).
-- For individual numbers and strings, Config.Read*/Write* is simpler (it writes to db.json).
-- Writes are atomic: use a temporary file and rename it so a failure cannot leave a truncated file.
--
--   local Store = require("ulib.store")
--   local diary = Store.Load("diary", { matches = {} })
--   Store.Save("diary", diary)
--
-- JSON cannot distinguish an array from an object with numeric keys: sparse-array keys
-- become strings after loading. Store either contiguous arrays or objects with string keys.

local JSON = require("assets.JSON")

local Store = {}

local function file_path(name)
    assert(type(name) == "string" and name:match("^[%w_]+$"), "store name: only letters, digits and _")
    local dir = Engine.GetCheatDirectory()
    if not dir:match("[\\/]$") then
        dir = dir .. "\\"
    end
    return dir .. "configs\\ulib_" .. name .. ".json"
end

local function write_file(path, text)
    local f = assert(io.open(path, "wb"))
    f:write(text)
    f:close()
end

-- Return the saved table, or default if the file is missing or corrupted.
function Store.Load(name, default)
    local f = io.open(file_path(name), "rb")
    if not f then
        return default
    end
    local text = f:read("a")
    f:close()
    local ok, data = pcall(JSON.decode, JSON, text)
    if ok and type(data) == "table" then
        return data
    end
    print(("[ulib.store] %s: damaged file, using default (%s)"):format(name, tostring(data)))
    return default
end

function Store.Save(name, data)
    local target = file_path(name)
    local text = JSON:encode(data)
    local tmp = target .. ".tmp"
    write_file(tmp, text)
    os.remove(target)
    if not os.rename(tmp, target) then
        write_file(target, text)
        os.remove(tmp)
    end
end

return Store
