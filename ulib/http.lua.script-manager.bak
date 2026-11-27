-- ulib/http.lua
-- GET requests with JSON responses: memory and disk caching, with duplicate requests coalesced.
--
--   local Http = require("ulib.http")
--   Http.GetJSON("https://api.opendota.com/api/heroes", { ttl = 24 * 3600 }, function(data, err, cached)
--       if data then ... end
--   end)
--   Http.UrlEncode(sql) -- for query parameters (for example, OpenDota explorer?sql=)
--
-- ttl: seconds a response remains fresh (0 disables caching, including memory caching). If the network fails, callback
-- receives stale cached data together with an error. A cache hit invokes callback immediately,
-- before GetJSON returns. Disk cache: configs/ulib_http_<url_hash>.json.
-- accept(data) -> bool (optional): a response that fails validation (for example, {"err": ...}
-- with HTTP status 200) is treated as an error and is not cached.
-- A request with no response after timeout + 15 seconds is considered lost: waiting callbacks receive
-- an error, and the next identical request is sent again.

local JSON = require("assets.JSON")
local Store = require("ulib.store")

local Http = {}

local HEADERS <const> = { ["User-Agent"] = "Umbrella/ulib", ["Accept"] = "application/json" }

-- This module is shared by all scripts, so the cache and pending requests are shared too.
local memory = {}  -- key -> { url, time, data }
local pending = {} -- key -> { at, limit, callbacks, done }
local LOST_AFTER <const> = 15 -- extra seconds beyond the request timeout

-- FNV-1a, 32 bits: a short cache filename derived from the URL
local function hash(s)
    local h = 2166136261
    for i = 1, #s do
        h = ((h ~ s:byte(i)) * 16777619) & 0xFFFFFFFF
    end
    return ("%08x"):format(h)
end

local function cached_entry(key, url, use_disk)
    local entry = memory[key]
    if not entry and use_disk then
        entry = Store.Load("http_" .. key, nil)
        if entry and entry.url ~= url then
            entry = nil -- hash collision with a different URL
        end
        memory[key] = entry
    end
    return entry
end

-- An error in one script callback must not break other waiting callbacks.
local function notify(callbacks, ...)
    for _, cb in ipairs(callbacks) do
        local ok, err = pcall(cb, ...)
        if not ok then
            print("[ulib.http] callback error: " .. tostring(err))
        end
    end
end

-- Query-string encoding: Http.UrlEncode("a b") --> "a%20b".
function Http.UrlEncode(s)
    return (s:gsub("[^%w%-_%.~]", function(c)
        return ("%%%02X"):format(c:byte())
    end))
end

-- callback(data, err, cached): data is parsed JSON or nil; cached indicates cached data.
function Http.GetJSON(url, opts, callback)
    opts = opts or {}
    local ttl = opts.ttl or 0
    local key = hash(url)
    local entry = cached_entry(key, url, ttl > 0)
    if entry and ttl > 0 and os.time() - entry.time < ttl then
        notify({ callback }, entry.data, nil, true)
        return
    end

    local timeout = opts.timeout or 15
    local waiting = pending[key]
    if waiting then
        if os.clock() - waiting.at < waiting.limit then
            waiting.callbacks[#waiting.callbacks + 1] = callback
            return
        end
        -- Still no response: report an error to waiting callbacks and resend the request.
        waiting.done = true
        notify(waiting.callbacks, entry and entry.data, "no response", entry ~= nil)
    end
    waiting = { at = os.clock(), limit = timeout + LOST_AFTER, callbacks = { callback } }
    pending[key] = waiting

    local function on_response(res)
        if pending[key] == waiting then
            pending[key] = nil
        end
        local data, err
        if tostring(res.code) == "200" then
            local ok, decoded = pcall(JSON.decode, JSON, res.response)
            if ok then
                data = decoded
            else
                err = "bad json: " .. tostring(decoded)
            end
        else
            err = ("http %s %s"):format(tostring(res.code), tostring(res.error_message or ""))
        end
        if data ~= nil and opts.accept then
            local ok, accepted = pcall(opts.accept, data)
            if not (ok and accepted) then
                err, data = "response rejected", nil
            end
        end

        if data == nil then
            if not waiting.done then
                notify(waiting.callbacks, entry and entry.data, err, entry ~= nil)
            end
            return
        end
        if ttl > 0 then
            memory[key] = { url = url, time = os.time(), data = data }
            local ok, save_err = pcall(Store.Save, "http_" .. key, memory[key])
            if not ok then
                print("[ulib.http] cache not saved: " .. tostring(save_err))
            end
        else
            memory[key] = nil -- no caching: do not keep large responses (match history) in memory for the entire session
        end
        -- A late response is still cached, but waiting callbacks have already received an error.
        if not waiting.done then
            notify(waiting.callbacks, data, nil, false)
        end
    end

    local sent = HTTP.Request("GET", url, { headers = HEADERS, timeout = timeout }, on_response, key)
    if not sent then
        if pending[key] == waiting then
            pending[key] = nil
        end
        notify(waiting.callbacks, entry and entry.data, "request was not sent", entry ~= nil)
    end
end

return Http
