-- Sun Strike Assistant v2.0: TP + low movement speed, single-page menu, no overlay.
-- Based on the user's invoker_tp_sun_strike.lua. Disable that original copy.
-- Low-speed checks use NPC.GetMoveSpeed (movement capability), not observed standstill.
local script = {}
local DEBUG = false

local Menu, Input, Enum           = Menu, Input, Enum
local Heroes, NPC, Ability        = Heroes, NPC, Ability
local Modifier, Entity, GameRules = Modifier, Entity, GameRules
local remove                      = table.remove
local floor                       = math.floor
local fmt                         = string.format
local pcall                       = pcall
local type                        = type

local function call(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b, c = pcall(fn, ...)
    if ok then return a, b, c end
    return nil
end

local KEY_T  = (Enum and Enum.ButtonCode and Enum.ButtonCode.KEY_T) or nil

local SUN_STRIKE   = "invoker_sun_strike"
local EXORT        = "invoker_exort"
local INVOKE       = "invoker_invoke"
local INVOKER_NAME = "npc_dota_hero_invoker"
local TP_MOD       = "modifier_teleporting"
local TP_END_PRT   = "teleport_end"

local DEFAULT_DELAY    = 1.7
local SS_MANA_FALLBACK = 175
local DEST_IMPACT_LAG  = 0.08 -- validated: destination impact ~80ms AFTER TP completion
local DEST_MAX_LATE    = 0.35 -- runtime-tuned: tolerate scheduling jitter through ~350ms; still blocks stale 800ms+ retries
local START_MARGIN     = 0.35
local INVOKE_GAP       = 0.05
local SCAN_INTERVAL    = 1.0
local DEST_TTL         = 2.5
local LOOSE_WINDOW     = 0.7
local MANUAL_TTL       = 3.0
local TP_CHANNEL       = 3.0
local TRACK_TTL        = 2.0
local OWNER_TTL        = 6.5 -- keep teleport particle ownership through observed 5s channels + safety
local MAX_LOOSE        = 16
local HP_TRUST_TTL     = 3.5
local EXORT_BASE_DMG   = 100
local EXORT_DMG_STEP   = 62.5

-- Boots-to-creep motion prediction. Bundled into one table intentionally:
-- this script is already close to Lua's per-function local-variable ceiling.
-- Keeping prediction state/config/methods on one table avoids making the chunk
-- fail to parse before build_menu() runs. Values below are controller heuristics.
local CreepPred = {
    NPCs = NPCs,
    MATCH_MAX_DIST = 220.0,
    AMBIG_MARGIN = 40.0,
    SAMPLE_MIN_DT = 0.06,
    MAX_SPEED = 600.0,
    MIN_SPEED = 15.0,
    TRACK_TTL = 6.5,
    ENABLED = true,
    SCALE = 1.00,
    track = {},
}


local ui = {}
local ui_ready = false
local g_filt = nil

local function build_menu()
    if type(Menu) ~= "table" or type(Menu.Create) ~= "function" then return false end
    local ok,err = pcall(function()
        local page=Menu.Create("Heroes", "Hero List", "Invoker", "Sun Strike Assistant")
        local general=page:Create("General")
        local tp=page:Create("Teleport")
        local slow=page:Create("Low Move Speed")
        g_filt=page:Create("Enemy Filter")
        ui.enabled=general:Switch("Enable Script",false)
        ui.invoke=general:Switch("Auto Invoke Sun Strike",true)
        ui.fire_on=general:Switch("Allow Sun Strike Cast",true)
        ui.lethal=general:Switch("Cast Only If Lethal",false)
        ui.lethal_vis=general:Switch("Lethal Check Visible Targets Only",true)
        ui.hp_pct_on=general:Switch("Cast Only Below HP Threshold",false)
        ui.hp_pct=general:Slider("Target HP Threshold",5,100,60,"%d%%")
        ui.debug=general:Switch("Debug Logs",false)
        if KEY_T then ui.manual=general:Bind("Sun Strike at Cursor",KEY_T) end
        ui.tp_on=tp:Switch("Auto Cast on Teleport",true)
        ui.fog=tp:Switch("Cast Into Fog of War (TP Only)",true)
        ui.start_point=tp:Switch("Cast at TP Start (During Channel)",false)
        ui.aim_smart=tp:Switch("Smart TP Aim",true)
        ui.avoid_creep_split=tp:Switch("Avoid Split Damage on Creep TP",true)
        ui.delay=tp:Slider("Cast Delay (ms)",0,1000,0,"%d ms")
        ui.slow_on=slow:Switch("Auto Cast on Low Move Speed",true)
        ui.slow_speed=slow:Slider("Maximum Target Move Speed",30,250,100,"%d")
    end)
    if not ok then print("[SunStrikeAssistant][MENU_ERROR] "..tostring(err)) end
    return ok
end

local function ui_get(el, default)
    if not el or type(el.Get) ~= "function" then return default end
    local ok, v = pcall(el.Get, el)
    if ok and v ~= nil then return v end
    return default
end

local function ui_pressed(el)
    if not el or type(el.IsPressed) ~= "function" then return false end
    local ok, v = pcall(el.IsPressed, el)
    return ok and v or false
end

local my_hero, is_invoker = nil, false
local stats = {fired=0}
local last_cast = -10

local tracked  = {}
local tp_dest  = {}
local p_owner  = {}
local loose    = {}
local enemies  = {}
local filters  = {}
local last_scan = 0
local last_time = 0
local ss_delay  = DEFAULT_DELAY
local hp_seen   = {}
local hp_val    = {}
local hp_max    = {}
local dead_seen = {}

local seq, next_step = nil, 0
local invoke_guard = 0
local manual = nil
local pending_ss = nil
local dest_ambig_logged = {}

local function log(tag, msg)
    local enabled = DEBUG
    if ui and ui.debug and type(ui.debug.Get) == "function" then
        local ok, v = pcall(ui.debug.Get, ui.debug)
        if ok then enabled = v and true or false end
    end
    if enabled then print(fmt("[TPI][%s] %s", tag, msg or "")) end
end

local function game_time()
    local t = call(GameRules and GameRules.GetGameTime)
    if type(t) == "number" then
        last_time = t
        return t
    end
    return last_time
end

local function is_alive(ent)
    if not ent then return false end
    local r = call(Entity and Entity.IsAlive, ent)
    return r and true or false
end

local function unit_name(ent)
    if not ent then return nil end
    local n = call(NPC and NPC.GetUnitName, ent)
    if type(n) == "string" then return n end
    return nil
end

local function ent_index(ent)
    if not ent then return nil end
    local i = call(Entity and Entity.GetIndex, ent)
    if type(i) == "number" then return i end
    return nil
end

local function team_of(ent)
    if not ent then return nil end
    local t = call(Entity and Entity.GetTeamNum, ent)
    if type(t) == "number" then return t end
    return nil
end

local function mana()
    local m = call(NPC and NPC.GetMana, my_hero)
    return (type(m) == "number" and m) or 0
end

local function ab_mana_cost(ab)
    if not ab then return 0 end
    local c = call(Ability and Ability.GetManaCost, ab)
    return (type(c) == "number" and c) or 0
end

local function ab_cd(ab)
    if not ab then return 0 end
    local v = call(Ability and Ability.GetCooldownTimeRemaining, ab)
    if type(v) ~= "number" then v = call(Ability and Ability.GetCooldown, ab) end
    return (type(v) == "number" and v) or 0
end

-- RUNTIME-PROVEN elsewhere in this project (Callback Observatory / TekiTeki):
-- SecondsSinceLastUse resets near zero when the exact ability handle executes.
local function ab_since_last_use(ab)
    if not ab or not (Ability and Ability.SecondsSinceLastUse) then return nil end
    local v = call(Ability.SecondsSinceLastUse, ab)
    return (type(v) == "number") and v or nil
end

local function ab_is_ready(ab)
    if not ab or not (Ability and Ability.IsReady) then return nil end
    local v = call(Ability.IsReady, ab)
    if type(v) == "boolean" then return v end
    return nil
end

local function ab_level(ab)
    if not ab then return 0 end
    local v = call(Ability and Ability.GetLevel, ab)
    return (type(v) == "number" and v) or 0
end

local function get_ability(name)
    if not my_hero then return nil end
    return call(NPC and NPC.GetAbility, my_hero, name)
end

local function special(ab, name)
    if not ab then return nil end
    if Ability and Ability.GetSpecialValueFor then
        local v = call(Ability.GetSpecialValueFor, ab, name)
        if type(v) == "number" then return v end
    end
    if Ability and Ability.GetLevelSpecialValueFor then
        local v = call(Ability.GetLevelSpecialValueFor, ab, name, -1)
        if type(v) == "number" then return v end
    end
    return nil
end

local function can_cast(ab, m)
    if not ab then return false end

    if ab_cd(ab) > 0 then return false end
    if Ability and Ability.IsCastable then
        local ok, r = pcall(Ability.IsCastable, ab, m or 0)
        if ok then return r and true or false end
    end
    return (m or 0) >= ab_mana_cost(ab)
end

local function cast_no_target(ab)
    if not ab or not (Ability and Ability.CastNoTarget) then return false end
    local ok = pcall(Ability.CastNoTarget, ab, false, false, true)
    return ok
end

local function cast_position(ab, pos)
    if not ab or not pos or not (Ability and Ability.CastPosition) then return false end
    local ok, result = pcall(Ability.CastPosition, ab, pos)
    if not ok then return false end
    -- Runtime-proven project pattern: nil may mean submitted; explicit false means rejected.
    return result ~= false
end

local function state_id(name)
    local E = Enum and Enum.ModifierState
    if not E then return nil end
    return E[name]
end

local function unit_has_state(ent, name)
    if not ent then return false end
    local s = state_id(name)
    if s == nil or not (NPC and NPC.HasState) then return false end
    local r = call(NPC.HasState, ent, s)
    return r and true or false
end

local function cast_blocked()
    if not my_hero then return "no hero" end
    if not is_alive(my_hero) then return "dead" end
    if NPC and NPC.IsStunned  and call(NPC.IsStunned, my_hero)  then return "stunned" end
    if NPC and NPC.IsSilenced and call(NPC.IsSilenced, my_hero) then return "silenced" end
    if unit_has_state(my_hero, "MODIFIER_STATE_HEXED") then return "hexed" end
    if unit_has_state(my_hero, "MODIFIER_STATE_NIGHTMARED") then return "nightmared" end
    if unit_has_state(my_hero, "MODIFIER_STATE_FROZEN") then return "frozen" end
    if unit_has_state(my_hero, "MODIFIER_STATE_COMMAND_RESTRICTED") then return "command restricted" end
    if unit_has_state(my_hero, "MODIFIER_STATE_OUT_OF_GAME") then return "out of game" end
    return nil
end

local function get_tp_mod(ent)
    if not ent then return nil end
    if NPC and NPC.GetModifier then
        local m = call(NPC.GetModifier, ent, TP_MOD)
        if m then return m end
    end
    if NPC and NPC.GetModifiers then
        local mods = call(NPC.GetModifiers, ent)
        if type(mods) == "table" then
            for _, m in pairs(mods) do
                if call(Modifier and Modifier.GetName, m) == TP_MOD then return m end
            end
        end
    end
    return nil
end

local function mod_die_time(mod)
    local d = call(Modifier and Modifier.GetDieTime, mod)
    return (type(d) == "number" and d) or nil
end

local function is_illusion(ent)
    if not (NPC and NPC.IsIllusion) then return false end
    local r = call(NPC.IsIllusion, ent)
    return r and true or false
end

local function is_hero_name(n)
    return type(n) == "string" and n:match("^npc_dota_hero_") ~= nil
end

local function valid_enemy(ent)
    if not my_hero or not ent then return false end
    if not (Entity and Entity.IsNPC and call(Entity.IsNPC, ent)) then return false end
    if not is_alive(ent) then return false end
    if is_illusion(ent) then return false end
    local et, mt = team_of(ent), team_of(my_hero)
    if et == nil or mt == nil or et == mt then return false end
    return is_hero_name(unit_name(ent))
end

local function is_enemy_hero(ent)
    if not my_hero or not ent then return false end
    if not (Entity and Entity.IsNPC and call(Entity.IsNPC, ent)) then return false end
    if is_illusion(ent) then return false end
    local et, mt = team_of(ent), team_of(my_hero)
    if et == nil or mt == nil or et == mt then return false end
    return is_hero_name(unit_name(ent))
end

local function is_dormant(ent)
    if not ent then return false end
    if Entity and Entity.IsDormant then
        local ok, r = pcall(Entity.IsDormant, ent)
        if ok then return r and true or false end
    end
    if NPC and NPC.IsVisible then
        local ok, v = pcall(NPC.IsVisible, ent)
        if ok then return not v end
    end
    return false
end

local function disp(ent)
    local n = unit_name(ent)
    if not n then return "?" end
    return (n:gsub("npc_dota_hero_", "")):upper()
end

local function filter_on(name)
    if not name then return true end
    local f = filters[name]
    if not f then return true end
    return ui_get(f, true)
end

local function refresh_enemies()
    enemies = {}
    local all = call(Heroes and Heroes.GetAll)
    if type(all) ~= "table" then return end
    for _, ent in ipairs(all) do
        if valid_enemy(ent) then
            enemies[#enemies + 1] = ent
            local n = unit_name(ent)
            if n and not filters[n] and g_filt then
                local ipath = "panorama/images/heroes/icons/" .. n .. "_png.vtex_c"
                local ok, sw = pcall(function() return g_filt:Switch(disp(ent), true, ipath) end)
                if not ok or not sw then
                    ok, sw = pcall(function() return g_filt:Switch(disp(ent), true) end)
                end
                if ok and sw then filters[n] = sw end
            end
        end
    end
end

local function get_ss()
    return get_ability(SUN_STRIKE)
end

local function ss_slot_handle()
    if not (NPC and NPC.GetAbilityByIndex) or not (Ability and Ability.GetName) then
        return nil
    end
    for i = 3, 4 do
        local ab = call(NPC.GetAbilityByIndex, my_hero, i)
        if ab and call(Ability.GetName, ab) == SUN_STRIKE then return ab end
    end
    return nil
end

local function invoked_ss()
    if not (NPC and NPC.GetAbilityByIndex) or not (Ability and Ability.GetName) then
        local ss = get_ss()
        if ss and can_cast(ss, mana()) then return ss end
        return nil
    end
    for i = 3, 4 do
        local ab = call(NPC.GetAbilityByIndex, my_hero, i)
        if ab then
            local n = call(Ability.GetName, ab)
            if n == SUN_STRIKE then return ab end
        end
    end
    return nil
end

local function refresh_ss_delay()
    local ss = get_ss()
    if not ss then return end
    local d = special(ss, "delay")
    if d and d > 0 then ss_delay = d end
end

local function ss_ready()
    local ss = invoked_ss()
    if not ss then return nil end

    if ab_cd(ss) > 0 then return nil end
    if can_cast(ss, mana()) then return ss end
    return nil
end

local function ss_invoked_now()
    if ss_slot_handle() then return true end
    if not (NPC and NPC.GetAbilityByIndex) or not (Ability and Ability.GetName) then
        return ss_ready() ~= nil
    end
    return false
end

local function ss_travel()
    local ss = get_ss()
    local cp = 0
    if ss and Ability and Ability.GetCastPoint then
        local v = call(Ability.GetCastPoint, ss)
        if type(v) == "number" then cp = v end
    end
    return ss_delay + cp
end

local function ss_lead()
    -- Destination shots should IMPACT slightly after the teleport completes.
    -- fire_gate uses: die_time - ss_lead + user_delay.
    -- Therefore lead = travel - lag => impact ~= die_time + lag + user_delay.
    return math.max(0, ss_travel() - DEST_IMPACT_LAG)
end

local function ss_raw_damage()

    local ss = invoked_ss() or get_ss()
    local d = ss and special(ss, "damage") or nil
    if (not d or d <= 0) and ss and Ability and Ability.GetDamage then
        local gd = call(Ability.GetDamage, ss)
        if type(gd) == "number" then d = gd end
    end
    local lv = ab_level(get_ability(EXORT))
    if not lv or lv < 1 then lv = 1 end
    local by_lv = EXORT_BASE_DMG + (lv - 1) * EXORT_DMG_STEP
    if (not d or d < by_lv) then d = by_lv end
    return (d and d > 0) and d or by_lv
end

local function ss_mana_need()
    local need = ab_mana_cost(get_ss())
    if need <= 0 then need = SS_MANA_FALLBACK end
    return need
end

local function effective_hp(ent)
    if not ent then return 0 end
    local hp = 0
    local h = call(Entity and Entity.GetHealth, ent)
    if type(h) == "number" and h > 0 then hp = h end
    local b = call(NPC and NPC.GetBarriers, ent)
    if type(b) == "table" and b.magic and type(b.magic.current) == "number" then
        hp = hp + b.magic.current
    end
    return hp
end

local function hp_regen(ent)
    local r = call(NPC and NPC.GetHealthRegen, ent)
    return (type(r) == "number" and r > 0) and r or 0
end

local function enemy_immune(ent)

    if unit_has_state(ent, "MODIFIER_STATE_INVULNERABLE") then return true end
    return false
end

local function predicted_dmg(ent)

    local raw = ss_raw_damage()
    if raw <= 0 then return 0 end
    if enemy_immune(ent) then return 0 end
    return raw
end

local function max_hp(ent)
    if not ent then return 0 end
    local m = call(Entity and Entity.GetMaxHealth, ent)
    if type(m) ~= "number" or m <= 0 then
        m = call(NPC and NPC.GetMaxHealth, ent)
    end
    return (type(m) == "number" and m) or 0
end

local function hp_pct(ent)
    local mx = max_hp(ent)
    if mx <= 0 then return nil end
    local hp = effective_hp(ent)
    return (hp / mx) * 100
end

local function hp_trusted(ent, now)
    if not ent then return false end
    if not is_alive(ent) then return false end
    local idx = ent_index(ent)

    if idx then
        local ds, hs = dead_seen[idx], hp_seen[idx]
        if ds and (not hs or ds >= hs) then return false end
    end
    if not is_dormant(ent) then return true end
    if not idx then return false end
    local t = hp_seen[idx]
    return (t ~= nil) and (now - t <= HP_TRUST_TTL)
end

local function is_lethal(ent, now)
    now = now or game_time()

    if not is_alive(ent) then return false end

    if ui_get(ui.lethal_vis, true) and is_dormant(ent) then return false end

    if not hp_trusted(ent, now) then return false end
    local dmg = predicted_dmg(ent)
    if dmg <= 0 then return false end
    local hp = effective_hp(ent)
    if hp <= 0 then return false end

    local mx = max_hp(ent)
    if mx > 0 and hp >= mx then return false end

    local future_hp = hp + hp_regen(ent) * ss_travel()
    return dmg >= future_hp
end

local function drive_invoke(now)
    if cast_blocked() then return end

    if ss_invoked_now() then seq = nil; return end
    if now < invoke_guard then return end
    if not seq then
        local ex = get_ability(EXORT)
        local iv = get_ability(INVOKE)
        if not ex or not iv then return end
        if ab_level(ex) < 1 or ab_level(iv) < 1 then return end
        seq = { ex, ex, ex, iv, i = 1 }
        next_step = 0
    end
    if now < next_step then return end
    local ab = seq[seq.i]
    if not ab then seq = nil; return end
    if can_cast(ab, mana()) then
        if cast_no_target(ab) then
            seq.i = seq.i + 1
            next_step = now + INVOKE_GAP
            if seq.i > 4 then
                seq = nil
                invoke_guard = now + 0.4
            end
        else
            next_step = now + 0.05
        end
    else
        next_step = now + 0.05
    end
end

local function unresolved_tp_count(now, include_idx)
    local count = 0
    local include_seen = false

    for tidx, t in pairs(tracked) do
        if tidx == include_idx then include_seen = true end
        if t
            and not t.fired
            and not t.dest
            and t.ent
            and is_alive(t.ent)
            and now <= (t.die or now) + 0.25
        then
            count = count + 1
        end
    end

    -- resolve_dest() is also called while a brand-new tracked record is being
    -- constructed, before it has been inserted into tracked[]. Count it once.
    if include_idx ~= nil and not include_seen then
        count = count + 1
    end

    return count
end

local function resolve_dest(idx, now)
    if idx ~= nil then
        local d = tp_dest[idx]
        if d and (now - d.t) <= DEST_TTL then
            return d.dest, d.t, d.source or "particle_owner"
        end
    end

    -- Fail closed on ownerless teleport particles. The old script handed the
    -- newest loose destination to every teleporting hero in the same 0.7s
    -- window. We only use a loose destination when BOTH sides are unambiguous:
    -- exactly one unresolved TP and exactly one fresh, unused loose particle.
    local candidates = {}
    for i = 1, #loose do
        local r = loose[i]
        if not r.used_by and (now - r.t) <= LOOSE_WINDOW then
            candidates[#candidates + 1] = r
        end
    end

    local unresolved = unresolved_tp_count(now, idx)
    if idx ~= nil and unresolved == 1 and #candidates == 1 then
        local r = candidates[1]
        r.used_by = idx
        dest_ambig_logged[idx] = nil
        log("DEST_FALLBACK", fmt("idx=%s source=unique_loose particle=%s", tostring(idx), tostring(r.particle_index)))
        return r.dest, r.t, "unique_loose"
    end

    if idx ~= nil and #candidates > 0 and not dest_ambig_logged[idx] then
        dest_ambig_logged[idx] = true
        log("DEST_AMBIG", fmt("idx=%s unresolved_tp=%d loose_candidates=%d action=wait", tostring(idx), unresolved, #candidates))
    end

    return nil, nil, nil
end

local function aim_point(info, now)
    now = now or game_time()
    local travel = ss_travel()
    local remain = (info.die or now) - now

    local reachable_start = (info.start_pos ~= nil) and (remain >= travel)

    local prefer_start = (info.start_pos ~= nil) and (remain >= travel + START_MARGIN)
    local function destination_point()
        local pred = CreepPred.predict and CreepPred.predict(info, now) or nil
        return pred or info.dest
    end

    if ui_get(ui.start_point, false) then
        if prefer_start then return info.start_pos, "start" end

        if info.dest then return destination_point(), "dest" end
        if reachable_start then return info.start_pos, "start" end
        return destination_point(), "dest"
    end
    if ui_get(ui.aim_smart, false) then
        if prefer_start then return info.start_pos, "start" end

        if info.dest then return destination_point(), "dest" end
        if reachable_start then return info.start_pos, "start" end
        return nil, "dest"
    end
    return destination_point(), "dest"
end

local function notify(msg)
    -- Notifications go to optional debug logs only; no screen panel or overlay.
    log("CAST",msg)
end

local function is_tp_end(d)
    if not d then return false end
    if d.name == TP_END_PRT then return true end
    local fn = d.fullName
    return (type(fn) == "string" and fn:find(TP_END_PRT, 1, true)) and true or false
end

local function clone_pos(p)
    if not p then return nil end
    if type(p.Clone) == "function" then
        local ok, c = pcall(p.Clone, p)
        if ok and c then return c end
    end
    return p
end

local function ent_pos(ent)
    if not ent then return nil end
    local p
    if NPC and NPC.GetAbsOrigin then
        local ok, r = pcall(NPC.GetAbsOrigin, ent)
        if ok then p = r end
    end
    if not p and Entity and Entity.GetAbsOrigin then
        local ok, r = pcall(Entity.GetAbsOrigin, ent)
        if ok then p = r end
    end
    return p and clone_pos(p) or nil
end

local function vec_xyz(p)
    if not p then return nil, nil, nil end
    local x, y, z
    pcall(function() x, y, z = p.x, p.y, p.z end)
    return x, y, z
end

local function pos_text(p)
    local x, y, z = vec_xyz(p)
    if type(x) ~= "number" or type(y) ~= "number" then return "nil" end
    if type(z) == "number" then
        return fmt("%.1f,%.1f,%.1f", x, y, z)
    end
    return fmt("%.1f,%.1f", x, y)
end

local function dist2d(a, b)
    local ax, ay = vec_xyz(a)
    local bx, by = vec_xyz(b)
    if type(ax) ~= "number" or type(ay) ~= "number"
        or type(bx) ~= "number" or type(by) ~= "number" then return nil end
    local dx, dy = ax - bx, ay - by
    return math.sqrt(dx * dx + dy * dy)
end

-- Build a displaced world-position using only a clone of an already observed
-- position object. We intentionally do not introduce a guessed Vector/Vec3 API.
function CreepPred.offset_pos(base, dx, dy)
    if not base then return nil end
    local x, y, z = vec_xyz(base)
    if type(x) ~= "number" or type(y) ~= "number" then return nil end

    -- PROJECT EVIDENCE: Vector(x,y,z) is already source/runtime-supported in
    -- TekiTeki and the UCZone API audit. v1.8.4 tried to Clone()+mutate the
    -- engine position userdata; runtime logs proved that path fell back to the
    -- current creep position instead of applying the ~500u projected offset.
    if Vector then
        local okv, out = pcall(Vector, x + (dx or 0), y + (dy or 0), z or 0)
        if okv and out then return out end
    end

    -- Conservative fallback for runtimes where Vector is unexpectedly absent.
    if type(base.Clone) ~= "function" then return nil end
    local okc, out = pcall(base.Clone, base)
    if not okc or not out or out == base then return nil end
    local okw = pcall(function()
        out.x = x + (dx or 0)
        out.y = y + (dy or 0)
    end)
    if not okw then return nil end
    return out
end

function CreepPred.lane_creep_list()
    local API = CreepPred.NPCs
    if not (API and API.GetAll) then return nil, "NPCs.GetAll_missing" end

    local flag = Enum and Enum.UnitTypeFlags and Enum.UnitTypeFlags.TYPE_LANE_CREEP
    local list = nil
    local filtered = false
    if flag ~= nil then
        list = call(API.GetAll, flag)
        filtered = type(list) == "table"
    end
    if type(list) ~= "table" then
        list = call(API.GetAll)
        filtered = false
    end
    if type(list) ~= "table" then return nil, "NPCs.GetAll_failed" end
    return list, filtered and "flag" or "all"
end

function CreepPred.lock(owner, dest, now, particle_index)
    if not CreepPred.ENABLED then return nil end
    if not owner or not dest then return nil end
    local oidx = ent_index(owner)
    if not oidx then return nil end

    local list, scan_mode = CreepPred.lane_creep_list()
    if type(list) ~= "table" then
        log("CREEP_LOCK_FAIL", fmt("particle=%s reason=%s", tostring(particle_index), tostring(scan_mode)))
        return nil
    end

    local owner_team = team_of(owner)
    local best, best_pos, best_d = nil, nil, nil
    local second_d = nil
    for _, ent in pairs(list) do
        if ent and is_alive(ent) and team_of(ent) == owner_team then
            local lane_ok = true
            if NPC and NPC.IsLaneCreep then
                local v = call(NPC.IsLaneCreep, ent)
                lane_ok = v and true or false
            elseif scan_mode ~= "flag" then
                lane_ok = false
            end

            if lane_ok then
                local p = ent_pos(ent)
                local d = p and dist2d(p, dest) or nil
                if d then
                    if not best_d or d < best_d then
                        second_d = best_d
                        best, best_pos, best_d = ent, p, d
                    elseif not second_d or d < second_d then
                        second_d = d
                    end
                end
            end
        end
    end

    if not best or not best_d or best_d > CreepPred.MATCH_MAX_DIST then
        log("CREEP_LOCK_FAIL", fmt(
            "particle=%s reason=no_nearby_lane_creep nearest=%s max=%.0f scan=%s",
            tostring(particle_index), best_d and fmt("%.1f", best_d) or "nil",
            CreepPred.MATCH_MAX_DIST, tostring(scan_mode)
        ))
        return nil
    end

    if best_d > 35.0 and second_d and (second_d - best_d) < CreepPred.AMBIG_MARGIN then
        log("CREEP_LOCK_FAIL", fmt(
            "particle=%s reason=ambiguous nearest=%.1f second=%.1f margin=%.1f",
            tostring(particle_index), best_d, second_d, second_d - best_d
        ))
        return nil
    end

    local rec = {
        ent = best, particle_index = particle_index, locked_at = now,
        last_pos = best_pos, last_t = now, vx = nil, vy = nil,
        samples = 0, match_dist = best_d,
    }
    CreepPred.track[oidx] = rec
    log("CREEP_LOCK", fmt(
        "hero=%s particle=%s creep=%s creep_idx=%s match_dist=%.1f second_dist=%s scan=%s",
        disp(owner), tostring(particle_index), tostring(unit_name(best)),
        tostring(ent_index(best)), best_d,
        second_d and fmt("%.1f", second_d) or "nil", tostring(scan_mode)
    ))
    return rec
end

function CreepPred.sample(now)
    for idx, rec in pairs(CreepPred.track) do
        if type(rec) ~= "table" or now - (rec.locked_at or 0) > CreepPred.TRACK_TTL
            or not rec.ent or not is_alive(rec.ent) then
            CreepPred.track[idx] = nil
        else
            local p = ent_pos(rec.ent)
            local dt = p and rec.last_t and (now - rec.last_t) or 0
            if p and rec.last_pos and dt >= CreepPred.SAMPLE_MIN_DT then
                local x, y = vec_xyz(p)
                local lx, ly = vec_xyz(rec.last_pos)
                if type(x) == "number" and type(y) == "number"
                    and type(lx) == "number" and type(ly) == "number" then
                    local vx, vy = (x - lx) / dt, (y - ly) / dt
                    local speed = math.sqrt(vx * vx + vy * vy)
                    if speed > CreepPred.MAX_SPEED and speed > 0 then
                        local k = CreepPred.MAX_SPEED / speed
                        vx, vy, speed = vx * k, vy * k, CreepPred.MAX_SPEED
                    end
                    if rec.vx ~= nil then
                        rec.vx = rec.vx * 0.30 + vx * 0.70
                        rec.vy = rec.vy * 0.30 + vy * 0.70
                    else
                        rec.vx, rec.vy = vx, vy
                    end
                    rec.samples = (rec.samples or 0) + 1
                    rec.speed = math.sqrt(rec.vx * rec.vx + rec.vy * rec.vy)
                end
                rec.last_pos, rec.last_t = p, now
            end
        end
    end
end

function CreepPred.predict(info, now)
    if not CreepPred.ENABLED then return nil, nil end
    if not info or info.dest_source ~= "particle_owner_cp5" then return nil, nil end
    local idx = info.ent and ent_index(info.ent) or nil
    local rec = idx and CreepPred.track[idx] or nil
    if not rec or not rec.ent or not is_alive(rec.ent) then return nil, nil end

    local cur = ent_pos(rec.ent)
    if not cur then return nil, rec end
    local speed = rec.speed or 0
    if not rec.vx or not rec.vy or speed < CreepPred.MIN_SPEED then
        return cur, rec
    end

    -- Boots destination follows the target unit. Predict the creep to the TP
    -- completion time; Sun Strike itself remains on the separately validated
    -- +80ms post-arrival impact schedule.
    local horizon = math.max(0, (info.die or now) - now)
    local scale = CreepPred.SCALE
    local pred = CreepPred.offset_pos(cur, rec.vx * horizon * scale, rec.vy * horizon * scale)
    return pred or cur, rec
end

local function request_sunstrike(ss, target, now, meta)
    if pending_ss or not ss or not target then return false end

    local cd_before = ab_cd(ss)
    if not cast_position(ss, target) then return false end

    meta = meta or {}
    pending_ss = {
        kind = meta.kind or "auto",
        info = meta.info,
        aim_mode = meta.aim_mode,
        name = meta.name or "?",
        requested_at = now,
        verify_deadline = now + 0.75,
        -- IMPORTANT: keep the exact handle used for the cast. Re-resolving Sun
        -- Strike after submission can return a different/hidden handle whose
        -- cooldown remains zero even though the invoked-slot cast executed.
        ability = ss,
        cd_before = cd_before,
        since_before = ab_since_last_use(ss),
        ready_before = ab_is_ready(ss),
        manual_pos = meta.manual_pos,
        manual_t = meta.manual_t,
    }

    local impact_offset_ms = nil
    if meta.info and meta.info.die then
        impact_offset_ms = floor(((now + ss_travel()) - meta.info.die) * 1000)
    end

    log(
        "CAST_REQUEST",
        fmt(
            "hero=%s mode=%s dest_source=%s travel_ms=%d impact_offset_ms=%s cd_before=%.3f since_before=%s ready_before=%s",
            tostring(pending_ss.name),
            tostring(pending_ss.aim_mode or pending_ss.kind),
            tostring(meta.info and meta.info.dest_source or "manual"),
            floor(ss_travel() * 1000),
            tostring(impact_offset_ms),
            cd_before,
            tostring(pending_ss.since_before),
            tostring(pending_ss.ready_before)
        )
    )

    return true
end

local function update_pending_sunstrike(now)
    local p = pending_ss
    if not p then return false end

    -- Verify the EXACT handle submitted, then use multiple runtime-proven
    -- signals. This avoids false negatives when invoked_ss()/get_ss() resolves
    -- to a different handle after the order.
    local ss = p.ability
    local cd_now = ss and ab_cd(ss) or 0
    local since_now = ss and ab_since_last_use(ss) or nil
    local ready_now = ss and ab_is_ready(ss) or nil

    local cooldown_started = cd_now > (p.cd_before or 0) + 0.05
    local last_use_advanced =
        since_now ~= nil
        and since_now >= 0
        and (
            p.since_before == nil
            or p.since_before < 0
            or since_now < p.since_before
        )
    local readiness_consumed = p.ready_before == true and ready_now == false
    local confirmed = cooldown_started or last_use_advanced or readiness_consumed

    if confirmed then
        if p.kind == "auto" and p.info then
            p.info.fired = true
        end
        stats.fired = stats.fired + 1
        last_cast = now

        if p.kind == "manual" then
            notify("Sun Strike (Manual)")
        else
            notify(((p.aim_mode == "start") and "Sun Strike (TP Start) -> " or "Sun Strike -> ") .. tostring(p.name))
        end

        log(
            "CAST_CONFIRMED",
            fmt(
                "hero=%s mode=%s age_ms=%d cd_now=%.3f since_now=%s ready_now=%s cooldown_started=%s last_use_advanced=%s readiness_consumed=%s",
                tostring(p.name),
                tostring(p.aim_mode or p.kind),
                floor((now - p.requested_at) * 1000),
                cd_now,
                tostring(since_now),
                tostring(ready_now),
                tostring(cooldown_started),
                tostring(last_use_advanced),
                tostring(readiness_consumed)
            )
        )
        pending_ss = nil
        return true
    end

    if now >= p.verify_deadline then
        log(
            "CAST_UNCONFIRMED",
            fmt(
                "hero=%s mode=%s age_ms=%d cd_before=%.3f cd_now=%.3f since_before=%s since_now=%s ready_before=%s ready_now=%s action=retry_if_still_valid",
                tostring(p.name),
                tostring(p.aim_mode or p.kind),
                floor((now - p.requested_at) * 1000),
                p.cd_before or 0,
                cd_now,
                tostring(p.since_before),
                tostring(since_now),
                tostring(p.ready_before),
                tostring(ready_now)
            )
        )

        if p.kind == "manual" and p.manual_pos and p.manual_t
            and (now - p.manual_t) <= MANUAL_TTL
        then
            manual = { pos = p.manual_pos, t = p.manual_t }
        end

        pending_ss = nil
        return false
    end

    return false
end

local function on_particle_create(d)
    if not is_invoker or not ui_get(ui.enabled, false) or not ui_get(ui.tp_on,true) then return end
    if not d or not is_tp_end(d) then return end
    if d.index == nil then return end
    local ent = d.entityForModifiers or d.entity
    local now = game_time()
    if ent and is_enemy_hero(ent) then
        p_owner[d.index] = { ent = ent, t = now }
        log("PARTICLE_CREATE", fmt(
            "particle=%s owner=%s name=%s full=%s entity=%s entityForModifiers=%s",
            tostring(d.index), disp(ent), tostring(d.name), tostring(d.fullName),
            d.entity and disp(d.entity) or "nil",
            d.entityForModifiers and disp(d.entityForModifiers) or "nil"
        ))
    else
        p_owner[d.index] = { ent = false, t = now }
        log("PARTICLE_CREATE", fmt(
            "particle=%s owner=unresolved name=%s full=%s entity=%s entityForModifiers=%s",
            tostring(d.index), tostring(d.name), tostring(d.fullName),
            d.entity and disp(d.entity) or "nil",
            d.entityForModifiers and disp(d.entityForModifiers) or "nil"
        ))
    end
end

local function handle_particle_update(d)
    if not d or d.index == nil then return end
    local rec = p_owner[d.index]
    if rec == nil then return end

    -- Runtime observability for Boots-of-Travel / creep destination cases.
    -- d.controlPoint and d.position are already-used callback fields; no new API.
    local owner_pos = rec.ent and ent_pos(rec.ent) or nil
    local cp_dist = (d.position and owner_pos) and dist2d(d.position, owner_pos) or nil
    log("PARTICLE_UPDATE", fmt(
        "particle=%s cp=%s has_position=%s pos=%s owner=%s owner_pos=%s dist_from_owner=%s age_ms=%d raw_entity=%s raw_entityForModifiers=%s",
        tostring(d.index),
        tostring(d.controlPoint),
        tostring(d.position ~= nil),
        pos_text(d.position),
        rec.ent and disp(rec.ent) or "unresolved",
        pos_text(owner_pos),
        cp_dist and fmt("%.1f", cp_dist) or "nil",
        floor((game_time() - (rec.t or game_time())) * 1000),
        d.entity and disp(d.entity) or "nil",
        d.entityForModifiers and disp(d.entityForModifiers) or "nil"
    ))

    if not d.position then return end
    local owner = rec.ent
    local cp = d.controlPoint

    -- Runtime-confirmed destination control points:
    --   CP0: normal TP destination (existing behavior)
    --   CP5: Boots of Travel -> creep destination. In the v1.6 probe, each
    --        CP5 coordinate matched Invoker's position at the start of the
    --        following TP, while CP2/4/6 were parameter vectors near (1,0.5,0.8).
    -- Keep CP0 as the canonical source. CP5 is accepted only when this particle
    -- already has a confirmed enemy-hero owner; we do not broaden loose matching.
    if cp == 0 then
        rec.cp0_seen = true
    end
    local accepted_cp = (cp == 0) or (cp == 5 and owner and not rec.cp0_seen)
    if not accepted_cp then return end

    local now = game_time()
    local pos = clone_pos(d.position)
    if not pos then return end
    local source = (cp == 0) and "particle_owner_cp0" or "particle_owner_cp5"

    if owner then
        local oidx = ent_index(owner)
        if oidx then
            -- CP0 is a fixed normal destination. CP5 is the Boots-to-unit path;
            -- when possible, lock the lane creep nearest that CP5 so its motion
            -- can be sampled and predicted instead of freezing the start point.
            if cp == 0 then
                CreepPred.track[oidx] = nil
            elseif cp == 5 then
                CreepPred.lock(owner, pos, now, d.index)
            end

            -- Continue accepting later CP0/CP5 updates for this particle until
            -- OWNER_TTL expires. CP0 can naturally supersede a CP5 sample if a
            -- normal teleport emits both.
            tp_dest[oidx] = {
                dest = pos, t = now, source = source,
                particle_index = d.index,
            }
            local t = tracked[oidx]
            if t then
                t.dest, t.dest_t, t.dest_source = pos, now, source
            elseif filter_on(unit_name(owner)) then
                tracked[oidx] = {
                    ent = owner, name = disp(owner),
                    die = now + TP_CHANNEL, t0 = now,
                    fired = false, dest = pos, dest_t = now,
                    dest_source = source,
                    start_pos = ent_pos(owner),
                    est = true,
                }
            end
            log("DEST", fmt("hero=%s source=%s particle=%s cp=%s", disp(owner), source, tostring(d.index), tostring(cp)))
        end
    else
        -- Update one loose record per particle instead of appending duplicate
        -- CP0 samples from the same particle.
        local found = nil
        for i = 1, #loose do
            if loose[i].particle_index == d.index then
                found = loose[i]
                break
            end
        end
        if found then
            found.dest, found.t = pos, now
        else
            loose[#loose + 1] = {
                dest = pos, t = now, particle_index = d.index, used_by = nil,
            }
            if #loose > MAX_LOOSE then remove(loose, 1) end
        end
    end
    -- Do NOT clear p_owner here. Later CP0 updates may refine the destination;
    -- prune() expires the ownership record using OWNER_TTL.
end

local function prune(now)
    for i = #loose, 1, -1 do
        if now - loose[i].t > LOOSE_WINDOW then remove(loose, i) end
    end
    for idx, d in pairs(tp_dest) do
        if now - d.t > DEST_TTL then tp_dest[idx] = nil end
    end
    for idx, rec in pairs(CreepPred.track) do
        if type(rec) ~= "table" or now - (rec.locked_at or 0) > CreepPred.TRACK_TTL then
            CreepPred.track[idx] = nil
        end
    end
    for idx, t in pairs(tracked) do
        if now > (t.die or 0) + TRACK_TTL then tracked[idx] = nil end
    end
    for idx, t in pairs(hp_seen) do
        if now - t > 30 then
            hp_seen[idx] = nil
            hp_val[idx]  = nil
            hp_max[idx]  = nil
        end
    end
    for idx, t in pairs(dead_seen) do
        if now - t > 60 then dead_seen[idx] = nil end
    end

    for k, rec in pairs(p_owner) do
        if type(rec) ~= "table" or now - (rec.t or 0) > OWNER_TTL then
            p_owner[k] = nil
        end
    end
end

-- Low-speed branch: uses real movement-speed attributes, not observed standstill.
local Slow={track={},next_try={},warned_api=false}
function Slow.speed(ent)
    local value=call(NPC and NPC.GetMoveSpeed,ent)
    if type(value)~="number" or value~=value or value<0 or value>2000 then return nil end
    return value
end
function Slow.visible(ent)
    if is_dormant(ent) then return false end
    if NPC and NPC.IsVisible then
        local visible=call(NPC.IsVisible,ent)
        if visible==false then return false end
    end
    return not unit_has_state(ent,"MODIFIER_STATE_INVISIBLE")
end
function Slow.sample(now)
    if not ui_get(ui.slow_on,true) then Slow.track={}; return end
    if not (NPC and type(NPC.GetMoveSpeed)=="function") then
        if not Slow.warned_api then
            Slow.warned_api=true
            print("[SunStrikeAssistant] NPC.GetMoveSpeed unavailable; low-speed casting disabled")
        end
        return
    end
    for _,ent in ipairs(enemies) do
        local idx=ent_index(ent)
        if idx and valid_enemy(ent) and Slow.visible(ent) then
            local pos=ent_pos(ent)
            local x,y,z=vec_xyz(pos)
            if type(x)=="number" and type(y)=="number" then
                local rec=Slow.track[idx]
                if not rec or rec.ent~=ent or now<rec.at or now-rec.at>0.4 then
                    Slow.track[idx]={ent=ent,x=x,y=y,z=z,at=now}
                elseif now-rec.at>=0.06 then
                    local dt=now-rec.at
                    local vx,vy=(x-rec.x)/dt,(y-rec.y)/dt
                    local observed=math.sqrt(vx*vx+vy*vy)
                    local ms=Slow.speed(ent)
                    -- Reject jumps/teleports rather than extrapolating the displacement.
                    if ms and observed<=math.max(50,ms*1.3) then
                        rec.vx,rec.vy=vx,vy
                    else rec.vx,rec.vy=nil,nil end
                    rec.x,rec.y,rec.z,rec.at=x,y,z,now
                end
            end
        elseif idx then Slow.track[idx]=nil end
    end
    for idx,rec in pairs(Slow.track) do
        if now<rec.at or now-rec.at>1.0 then Slow.track[idx]=nil; Slow.next_try[idx]=nil end
    end
end
function Slow.eligible(ent,now)
    if not ui_get(ui.slow_on,true) or not valid_enemy(ent) or not Slow.visible(ent) then return false end
    local idx=ent_index(ent)
    if not idx or now<(Slow.next_try[idx] or 0) then return false end
    if not filter_on(unit_name(ent)) or get_tp_mod(ent) then return false end
    if enemy_immune(ent) or unit_has_state(ent,"MODIFIER_STATE_OUT_OF_GAME")
        or unit_has_state(ent,"MODIFIER_STATE_UNTARGETABLE") then return false end
    local speed=Slow.speed(ent)
    if not speed or speed>ui_get(ui.slow_speed,100) then return false end
    if ui_get(ui.lethal,false) and not is_lethal(ent,now) then return false end
    if ui_get(ui.hp_pct_on,false) then
        local percent=hp_pct(ent)
        if not hp_trusted(ent,now) or not percent or percent>ui_get(ui.hp_pct,60) then return false end
    end
    return true
end
function Slow.choose(now)
    if not ui_get(ui.slow_on,true) or not ui_get(ui.fire_on,true) then return nil end
    local ss=get_ss()
    if ss and ab_cd(ss)>0 then return nil end
    local best,best_hp
    for _,ent in ipairs(enemies) do
        if Slow.eligible(ent,now) then
            local hp=effective_hp(ent)
            if not best or hp<best_hp then best,best_hp=ent,hp end
        end
    end
    return best
end
function Slow.aim(ent)
    local pos=ent_pos(ent)
    if not pos then return nil end
    local idx=ent_index(ent)
    local rec=idx and Slow.track[idx]
    local vx,vy=0,0
    if rec and rec.vx then
        vx,vy=rec.vx,rec.vy
    elseif call(NPC and NPC.IsRunning,ent) then
        local rot=call(Entity and Entity.GetRotation,ent)
        local f=rot and call(rot.GetForward,rot)
        local ms=Slow.speed(ent)
        if f and ms then vx,vy=f.x*ms,f.y*ms end
    end
    local ms=Slow.speed(ent) or 0
    local length=math.sqrt(vx*vx+vy*vy)
    if length>ms and length>0 then vx,vy=vx*ms/length,vy*ms/length end
    -- Recalculate at cast time. Stopped targets use their current position;
    -- moving low-speed targets use a linear lead over the actual spell delay.
    return CreepPred.offset_pos(pos,vx*ss_travel(),vy*ss_travel()) or pos
end

local function update(now)
    if ui.manual and ui_pressed(ui.manual) then
        local pos = call(Input and Input.GetWorldCursorPos)
        if pos then
            manual = { pos = pos, t = now }
            log("MANUAL", "request")
        end
    end

    if now - last_scan > SCAN_INTERVAL then
        last_scan = now
        refresh_enemies()
        refresh_ss_delay()
        prune(now)
    end

    -- Sample any Boots target creep every update. Velocity is derived from
    -- observed positions; no UCZone velocity helper is assumed.
    CreepPred.sample(now)
    Slow.sample(now)

    local min_remain = 0.2
    local active = false
    for i = 1, #enemies do
        local ent = enemies[i]

        local vidx = ent and ent_index(ent) or nil
        if ent and vidx and not is_dormant(ent) then
            if is_alive(ent) then
                hp_val[vidx] = effective_hp(ent)
                hp_max[vidx] = max_hp(ent)
                if hp_max[vidx] > 0 and hp_val[vidx] >= hp_max[vidx] * 0.98 then
                    dead_seen[vidx] = nil
                end
            else
                dead_seen[vidx] = now
                tracked[vidx]   = nil
            end
        end
        if ent and is_alive(ent) then
            local idx = ent_index(ent)
            if idx then

                if not is_dormant(ent) then hp_seen[idx] = now end
                local mod = get_tp_mod(ent)
                local die = mod and mod_die_time(mod) or nil
                if mod and die then
                    local t = tracked[idx]
                    if t then
                        t.die = die
                        t.est = false
                        if not t.start_pos then t.start_pos = ent_pos(ent) end
                        local nd, nt, ns = resolve_dest(idx, now)
                        if nd and (not t.dest or (nt and nt > (t.dest_t or -1))) then
                            t.dest, t.dest_t, t.dest_source = nd, nt, ns
                        end
                        if not t.fired then active = true end
                    elseif filter_on(unit_name(ent)) and (die - now) >= min_remain then
                        local nd, nt, ns = resolve_dest(idx, now)
                        tracked[idx] = {
                            ent = ent, name = disp(ent), die = die, t0 = now,
                            fired = false, dest = nd, dest_t = nt, dest_source = ns, est = false,
                            start_pos = ent_pos(ent),
                        }
                        active = true
                        log(
                            "TRACK",
                            fmt(
                                "hero=%s remain_ms=%d die=%.3f dest_source=%s",
                                disp(ent),
                                floor((die - now) * 1000),
                                die,
                                tostring(ns or "none")
                            )
                        )
                    end
                elseif tracked[idx] then

                    if not is_dormant(ent) then
                        tracked[idx] = nil
                    end
                end
            end
        end
    end

    if not active then
        for _, t in pairs(tracked) do
            if not t.fired then
                active = true
                break
            end
        end
    end

    local tp_enabled=ui_get(ui.tp_on,true)
    if not tp_enabled then active=false end
    -- TP/manual work owns the ability; a low-speed target cannot pre-empt it.
    local slow_target=(not manual and not active and not pending_ss) and Slow.choose(now) or nil
    local want_build = (manual ~= nil) or ((active or slow_target~=nil) and ui_get(ui.invoke, false))
    if want_build then drive_invoke(now) else seq = nil end

    update_pending_sunstrike(now)

    local block = cast_blocked()
    local fire_ok = ui_get(ui.fire_on, true)
    local delay = (ui_get(ui.delay, 0) or 0) / 1000
    local lead  = ss_lead()
    local need_lethal = ui_get(ui.lethal, false)
    local allow_fog   = ui_get(ui.fog, true)
    local use_pct     = ui_get(ui.hp_pct_on, false)
    local pct_thr     = ui_get(ui.hp_pct, 60) or 60
    for _, info in pairs(tracked) do
        if tp_enabled and not manual and not pending_ss and not info.fired and not info.abandoned and is_alive(info.ent) then
            local target, aim_mode = aim_point(info, now)

            -- Boots-to-creep destination shots are guaranteed to involve the TP
            -- target creep at the landing point. When split-damage avoidance is
            -- enabled, suppress only the destination shot; start-position shots
            -- remain allowed because they do not share the destination creep.
            if target
                and aim_mode == "dest"
                and info.dest_source == "particle_owner_cp5"
                and ui_get(ui.avoid_creep_split, true)
            then
                if not info.creep_split_block_logged then
                    info.creep_split_block_logged = true
                    log("CREEP_SPLIT_BLOCK", fmt(
                        "hero=%s source=%s action=skip_destination toggle=on",
                        tostring(info.name), tostring(info.dest_source)
                    ))
                end
                target = nil
            end

            -- Destination prediction is only valid near the TP landing moment.
            -- Evaluate the *projected impact* offset, not merely current time.
            if aim_mode == "dest" and target then
                local projected_impact_offset = (now + ss_travel()) - (info.die or now)
                if projected_impact_offset > DEST_MAX_LATE then
                    info.abandoned = true
                    log("CAST_ABANDON", fmt(
                        "hero=%s mode=dest reason=landing_window_expired projected_impact_offset_ms=%d max_late_ms=%d",
                        tostring(info.name),
                        floor(projected_impact_offset * 1000),
                        floor(DEST_MAX_LATE * 1000)
                    ))
                    target = nil
                end
            end

            local fire_gate
            if aim_mode == "start" then
                -- Start-point shots land while the target is still channeling.
                fire_gate = ((info.die or now) - now) >= ss_travel()
            else
                -- Destination shots are intentionally scheduled to IMPACT after
                -- TP completion: lead = travel - DEST_IMPACT_LAG. Positive UI
                -- delay shifts the impact even later.
                fire_gate = now >= info.die - lead + delay
            end
            if target and fire_gate then
                local in_fog = is_dormant(info.ent)
                local allow  = allow_fog or not in_fog

                local lethal_ok = (not need_lethal) or is_lethal(info.ent, now)

                local pct_ok = true
                if use_pct then
                    local fog_block = ui_get(ui.lethal_vis, true) and is_dormant(info.ent)
                    if fog_block or not hp_trusted(info.ent, now) then
                        pct_ok = false
                    else
                        local p = hp_pct(info.ent)
                        pct_ok = (p ~= nil) and (p <= pct_thr)
                    end
                end
                if allow and not block and lethal_ok and pct_ok and fire_ok then
                    local ss = ss_ready()
                    if ss then
                        if aim_mode == "dest" and info.dest_source == "particle_owner_cp5" then
                            local _, crec = CreepPred.predict(info, now)
                            if crec then
                                local horizon = math.max(0, (info.die or now) - now)
                                local current_pos = ent_pos(crec.ent)
                                local expected_lead = (crec.speed or 0) * horizon * CreepPred.SCALE
                                local applied_lead = current_pos and dist2d(current_pos, target) or nil
                                log("CREEP_PREDICT", fmt(
                                    "hero=%s creep=%s samples=%d speed=%.1f horizon_ms=%d scale=%d expected_lead=%.1f applied_lead=%s current=%s aim=%s",
                                    tostring(info.name), tostring(unit_name(crec.ent)),
                                    crec.samples or 0, crec.speed or 0, floor(horizon * 1000),
                                    floor(CreepPred.SCALE * 100), expected_lead,
                                    applied_lead and fmt("%.1f", applied_lead) or "nil",
                                    pos_text(current_pos), pos_text(target)
                                ))
                            else
                                log("CREEP_PREDICT", fmt(
                                    "hero=%s reason=no_creep_lock action=static_cp5", tostring(info.name)
                                ))
                            end
                        end
                        request_sunstrike(ss, target, now, {
                            kind = "auto",
                            info = info,
                            aim_mode = aim_mode,
                            name = info.name,
                        })
                    end
                end
            end
        end
    end

    if slow_target and not manual and not pending_ss and not active then
        if not cast_blocked() and ui_get(ui.fire_on,true) and Slow.eligible(slow_target,now) then
            local ss=ss_ready()
            local target=ss and Slow.aim(slow_target) or nil
            if ss and target then
                local idx=ent_index(slow_target)
                if request_sunstrike(ss,target,now,{kind="slow",name=disp(slow_target),aim_mode="low_speed"}) then
                    Slow.next_try[idx]=now+1.0
                    log("LOW_SPEED",fmt("hero=%s move_speed=%.1f threshold=%d aim=%s",
                        disp(slow_target),Slow.speed(slow_target),ui_get(ui.slow_speed,100),pos_text(target)))
                end
            end
        end
    end

    if manual and not pending_ss then
        if now - manual.t > MANUAL_TTL then
            manual = nil
        elseif ui_get(ui.fire_on, true) and not cast_blocked() then
            local ss = ss_ready()
            if ss and request_sunstrike(ss, manual.pos, now, {
                kind = "manual",
                name = "manual",
                manual_pos = manual.pos,
                manual_t = manual.t,
            }) then
                manual = nil
            end
        end
    end
end

function script.OnParticleCreate(d)
    pcall(on_particle_create, d)
end

function script.OnParticleUpdate(d)
    pcall(handle_particle_update, d)
end

function script.OnParticleUpdateFallback(d)
    pcall(handle_particle_update, d)
end

function script.OnUpdate()
    if not ui_ready then return end
    if not my_hero then
        my_hero = call(Heroes and Heroes.GetLocal)
        if my_hero then
            is_invoker = (unit_name(my_hero) == INVOKER_NAME)
        end
        return
    end

    if not is_alive(my_hero) then
        local fresh = call(Heroes and Heroes.GetLocal)
        if fresh and fresh ~= my_hero then
            my_hero = fresh
            is_invoker = (unit_name(my_hero) == INVOKER_NAME)
        end
    end
    if not ui_get(ui.enabled, false) or not is_invoker then
        manual=nil; seq=nil; tracked={}; tp_dest={}; p_owner={}; loose={}
        Slow.track={}; Slow.next_try={}
        pending_ss=nil
        return
    end
    if not is_alive(my_hero) then return end
    local ok,err=pcall(update, game_time())
    if not ok and Slow.last_error~=tostring(err) then
        Slow.last_error=tostring(err)
        print("[SunStrikeAssistant][UPDATE_ERROR] "..tostring(err))
    end
end

local function reset()
    Slow.track,Slow.next_try,Slow.last_error={},{},nil
    tracked, tp_dest, p_owner, loose = {}, {}, {}, {}
    CreepPred.track = {}
    enemies = {}
    hp_seen = {}
    hp_val, hp_max, dead_seen = {}, {}, {}
    seq, next_step = nil, 0
    invoke_guard = 0
    manual = nil
    pending_ss = nil
    dest_ambig_logged = {}
    stats = { fired = 0 }
    ss_delay = DEFAULT_DELAY
    last_scan = 0
end

function script.OnGameStart()
    reset()
    my_hero, is_invoker = nil, false
end

function script.OnGameEnd()
    reset()
    my_hero, is_invoker = nil, false
    filters = {}
end

ui_ready = build_menu()
print("[SunStrikeAssistant] LOAD_OK v2.0 | TP + low move speed | no overlay")
if not ui_ready then
    print("[TPI][MENU_ERROR] build_menu_failed")
    log("INIT", "menu API unavailable")
end

return script
