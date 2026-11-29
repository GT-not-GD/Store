local AlacrityPanel = {}

local WEX_ABILITY_NAME = "invoker_wex"
local EXORT_ABILITY_NAME = "invoker_exort"
local INVOKE_ABILITY_NAME = "invoker_invoke"
local ALACRITY_ABILITY_NAME = "invoker_alacrity"
local FORGE_SPIRIT_NAME = "npc_dota_invoker_forged_spirit"
local ORB_INTERVAL = 0.12
local RESPONSE_WAIT = 0.8
local SEQUENCE_TIMEOUT = 5
local SLOT_CACHE_TTL = 0.25
local PANEL_CONFIG = "auto_alacrity"

local math_ceil, math_floor, math_max, math_min = math.ceil, math.floor, math.max, math.min

local PL = {
    ICON = 32,
    ICON_R = 5,
    CELL_GAP = 3,
    HEADER_H = 24,
    HEADER_PAD_X = 6,
    HDR_ICON = 14,
    TITLE_X = 40,
    TITLE_SIZE = 15,
    GRID_GAP = 3,
    BORDER_R = 5,
    MAX_COLS = 6,
    MIN_W = 207,
}
local DRAG_THRESHOLD_PX = 6
local HEADER_ICON = [[<svg xmlns="http://www.w3.org/2000/svg" width="16" height="16" viewBox="0 0 16 16">
<path fill="#cf3636" fill-rule="evenodd" d="M15 1l-1.8 4.6.5.4-1.5 4.8a5.8 5.8 0 1 1-7.9-7l4.9-1.5-.5 1.2zM6.5 6a3.3 3.3 0 1 0 0 6.6 3.3 3.3 0 0 0 0-6.6z"/>
<circle fill="#cf3636" cx="5.7" cy="8.2" r="1.1"/></svg>]]

local function InitializeUI()
    local invokerSection = Menu.Find("Heroes", "Hero List", "Invoker")
    local alacrityTab

    if invokerSection and invokerSection.Create then
        alacrityTab = invokerSection:Create("Alacrity")
    end

    if not alacrityTab or not alacrityTab.Create then
        local tab = Menu.Create("Heroes", "Hero List", "Invoker")
        if tab and tab.Icon then
            tab:Icon("panorama/images/heroes/icons/npc_dota_hero_invoker_png.vtex_c")
        end
        alacrityTab = tab:Create("Alacrity")
    end

    local mainGroup = alacrityTab:Create("Main")
    local ui = {}
    ui.Enabled = mainGroup:Switch("Enable", true)
    ui.Bind = mainGroup:Bind("Alacrity Team", Enum.ButtonCode.KEY_NONE)
    ui.ShowPanel = mainGroup:Switch("Panel", true)
    ui.TargetAllies = mainGroup:Switch("Alacrity on allies", true)
    ui.TargetForge = mainGroup:Switch("Alacrity on Forge Spirit", true)
    ui.TargetSummons = mainGroup:Switch("Alacrity on summons (e.g. Dominator)", true)
    ui.Debug = mainGroup:Switch("Debug (console)", false)
    return ui
end

local UI = InitializeUI()
local s_enable = UI.Enabled
local s_bind = UI.Bind
local s_show_panel = UI.ShowPanel
local s_target_allies = UI.TargetAllies
local s_target_forge = UI.TargetForge
local s_target_summons = UI.TargetSummons
local s_debug = UI.Debug

local pending_cast
local orb_modifiers = {
    modifier_invoker_quas_instance = "Q",
    modifier_invoker_wex_instance = "W",
    modifier_invoker_exort_instance = "E",
}
local enabled_slots = {}
local Res = {
    font = nil,
    fontSmall = nil,
    fontSource = nil,
    alacrityIcon = nil,
    slotImages = {},
    titleSize = nil,
    letterSizes = {},
    lastDrawError = nil,
}
local saved_x, saved_y = Config.ReadString(PANEL_CONFIG, "panel_position", ""):match("^(%d+),(%d+)$")
local Panel = {
    x = tonumber(saved_x) or 18,
    y = tonumber(saved_y) or 400,
    isHovered = false,
    clickEaten = false,
    w = 0,
    h = 0,
    slotDragIndex = nil,
    slotDragKey = nil,
    slotDragStartX = 0,
    slotDragStartY = 0,
}
local slot_priority_order = {}
local SlotCache = {
    hero = nil,
    refresh_at = 0,
    slots = {},
}
local LayoutCache = {}
local PanelColors = {
    Header = Color(17, 18, 18, 113),
    Text = Color(176, 176, 176, 255),
    Accent = Color(175, 155, 93, 220),
    Slot = Color(5, 6, 9, 225),
    ImageFull = Color(255, 255, 255, 255),
    ImageDisabled = Color(200, 200, 200, 255),
    DisabledOverlay = Color(12, 12, 12, 70),
    DisabledBorder = Color(153, 42, 42, 255),
    Ready = Color(77, 204, 51, 255),
    Dim = Color(112, 118, 132, 185),
    Letter = Color(255, 255, 255, 255),
}

local function Clamp(v, lo, hi) return math_max(lo, math_min(hi, v)) end

local function GetSlotImage(slot)
    if not slot or not slot.unitName then return nil end

    local kind = slot.isHero and "hero:" or "unit:"
    local cache_key = kind .. slot.unitName
    if Res.slotImages[cache_key] == nil then
        local filename = slot.unitName .. "_png.vtex_c"
        local handle = Render.LoadImage("panorama/images/heroes/" .. filename)
        if slot.isHero and (not handle or handle == 0) then
            handle = Render.LoadImage("panorama/images/heroes/icons/" .. filename)
        end
        local image = { handle = handle }
        if handle and handle ~= 0 then
            local size = Render.ImageSize(handle)
            if size and size.x > 0 and size.y > 0 then
                local side = math_min(size.x, size.y)
                local u, v = (1 - side / size.x) / 2, (1 - side / size.y) / 2
                image.uvMin, image.uvMax = Vec2(u, v), Vec2(1 - u, 1 - v)
            end
        end
        Res.slotImages[cache_key] = image
    end
    return Res.slotImages[cache_key]
end

local function slot_key(npc)
    if not npc then return nil end
    local idx = Entity.GetIndex(npc)
    if not idx then return nil end
    if NPC.IsHero(npc) then
        local pid = Hero.GetPlayerID(npc)
        return "h_" .. tostring(pid and pid >= 0 and pid or idx)
    end
    return "n_" .. tostring(idx)
end

local function is_slot_enabled(key)
    return key and enabled_slots[key] ~= false
end

local function toggle_slot(key)
    if key then enabled_slots[key] = not is_slot_enabled(key) end
end

local function build_panel_slots(my_hero)
    local slots = {}
    local my_team = Entity.GetTeamNum(my_hero)

    if s_target_allies:Get() then
        for _, hero in ipairs(Heroes.GetAll()) do
            if hero ~= my_hero and Entity.IsAlive(hero) and not NPC.IsIllusion(hero)
                and Entity.GetTeamNum(hero) == my_team then
                local name = NPC.GetUnitName(hero)
                slots[#slots + 1] = {
                    npc = hero, key = slot_key(hero), unitName = name, isHero = true, label = "Ally"
                }
            end
        end
    end

    if s_target_forge:Get() or s_target_summons:Get() then
        local player_id = Hero.GetPlayerID(my_hero)
        if player_id == nil then player_id = -1 end
        local all_npcs = NPCs.GetAll()
        if all_npcs then
            for _, npc in pairs(all_npcs) do
                local valid = npc and Entity.IsNPC(npc) and Entity.IsAlive(npc)
                    and not NPC.IsHero(npc) and not NPC.IsIllusion(npc) and not NPC.IsCourier(npc)
                    and not NPC.IsWard(npc) and not NPC.IsStructure(npc)
                if valid then
                    local owner = NPC.GetOwnerNPC(npc)
                    local is_ours = (owner == my_hero)
                        or (Entity.GetTeamNum(npc) == my_team
                            and NPC.IsControllableByPlayer(npc, player_id))
                    if is_ours then
                        local name = NPC.GetUnitName(npc)
                        if name == FORGE_SPIRIT_NAME then
                            if s_target_forge:Get() then
                                slots[#slots + 1] = {
                                    npc = npc, key = slot_key(npc), unitName = name,
                                    isHero = false, label = "Forge"
                                }
                            end
                        elseif s_target_summons:Get() then
                            slots[#slots + 1] = {
                                npc = npc, key = slot_key(npc), unitName = name,
                                isHero = false, label = "Summon"
                            }
                        end
                    end
                end
            end
        end
    end

    return slots
end

local function invalidate_slot_cache()
    SlotCache.hero = nil
    SlotCache.refresh_at = 0
    SlotCache.slots = {}
end

local function get_ordered_panel_slots(my_hero, refresh)
    local now = GameRules.GetGameTime()
    if not refresh and SlotCache.hero == my_hero and now < SlotCache.refresh_at then
        return SlotCache.slots
    end

    local raw = build_panel_slots(my_hero)
    local used = {}
    local ordered = {}
    for _, key in ipairs(slot_priority_order) do
        for _, slot in ipairs(raw) do
            if slot.key == key and not used[slot.key] then
                ordered[#ordered + 1] = slot
                used[slot.key] = true
                break
            end
        end
    end
    for _, slot in ipairs(raw) do
        if not used[slot.key] then
            ordered[#ordered + 1] = slot
        end
    end

    SlotCache.hero = my_hero
    SlotCache.refresh_at = now + SLOT_CACHE_TTL
    SlotCache.slots = ordered
    return ordered
end

local function is_targetable(unit, self_cast)
    local state = Enum.ModifierState
    return not NPC.HasState(unit, state.MODIFIER_STATE_INVULNERABLE)
        and not NPC.HasState(unit, state.MODIFIER_STATE_OUT_OF_GAME)
        and not NPC.HasState(unit, state.MODIFIER_STATE_UNTARGETABLE)
        and not NPC.HasState(unit, self_cast and state.MODIFIER_STATE_UNTARGETABLE_SELF
            or state.MODIFIER_STATE_UNTARGETABLE_ALLIED)
end

local function find_alacrity_target(hero, ability, attempts)
    local range = Ability.GetCastRange(ability) + NPC.GetCastRangeBonus(hero)
    for _, slot in ipairs(get_ordered_panel_slots(hero, true)) do
        local unit = slot.npc
        if (attempts[slot.key] or 0) < 2 and is_slot_enabled(slot.key) and Entity.IsSameTeam(hero, unit)
            and is_targetable(unit, false) and NPC.IsEntityInRange(hero, unit, range) then
            return unit, slot.key
        end
    end
    if (attempts.self or 0) < 2 and is_targetable(hero, true) then return hero, "self" end
end

local function get_prepared_alacrity(hero)
    for index = 3, 4 do
        local ability = NPC.GetAbilityByIndex(hero, index)
        if ability and Ability.GetName(ability) == ALACRITY_ABILITY_NAME then
            return ability
        end
    end
end

local function finish_request(message)
    pending_cast = nil
    if message and s_debug:Get() then print("[Alacrity] " .. message) end
end

local function recipe_matches(hero)
    local wex, exort, wex_stacks = 0, 0, 0
    for _, modifier in pairs(NPC.GetModifiers(hero) or {}) do
        local name = Modifier.GetName(modifier)
        if name == "modifier_invoker_wex_instance" then
            wex = wex + 1
            wex_stacks = Modifier.GetStackCount(modifier)
        elseif name == "modifier_invoker_exort_instance" then
            exort = exort + 1
        elseif name == "modifier_invoker_quas_instance" then
            return false
        end
    end
    if wex + exort > 0 then return exort == 1 and (wex == 2 or (wex == 1 and wex_stacks == 2)) end
end

local function can_cast(hero, ability)
    return Ability.IsCastable(ability, NPC.GetMana(hero))
        and Ability.CanBeExecuted(ability) == Enum.AbilityCastResult.READY
end

local function get_recipe(hero)
    local wex = NPC.GetAbility(hero, WEX_ABILITY_NAME)
    local exort = NPC.GetAbility(hero, EXORT_ABILITY_NAME)
    if wex and exort and Ability.GetLevel(wex) > 0 and Ability.GetLevel(exort) > 0 then
        return { wex, wex, exort }
    end
end

local function fast_recipe(hero, full)
    local active = {}
    for _, mod in pairs(NPC.GetModifiers(hero) or {}) do
        local orb = orb_modifiers[Modifier.GetName(mod)]
        if orb then
            active[#active + 1] = { orb = orb, time = Modifier.GetCreationTime(mod) }
        end
    end
    if #active ~= 3 then return full end
    table.sort(active, function(a, b) return a.time < b.time end)
    local identical = active[1].orb == active[2].orb and active[2].orb == active[3].orb
    for first = 1, 3 do
        if first == 1 or identical or active[first - 1].time < active[first].time then
            local wex, exort = 0, 0
            for i = first, 3 do
                if active[i].orb == "W" then wex = wex + 1 end
                if active[i].orb == "E" then exort = exort + 1 end
            end
            if wex + exort == 4 - first and wex <= 2 and exort <= 1 then
                local recipe = {}
                for _ = wex + 1, 2 do recipe[#recipe + 1] = full[1] end
                if exort == 0 then recipe[#recipe + 1] = full[3] end
                return recipe
            end
        end
    end
    return full
end

local function remember_cast(request, ability, target, key, now)
    request.target = target
    request.cast_ability = ability
    request.retry_cast_at = now + RESPONSE_WAIT
    request.attempts[key] = (request.attempts[key] or 0) + 1
    if s_debug:Get() then
        print("[Alacrity] cast order: " .. (target == request.hero and "self" or NPC.GetUnitName(target)))
    end
end

local function fast_invoke(request, invoke, now)
    local hero = request.hero
    local player = Players.GetLocal()
    if not player or not can_cast(hero, invoke) then return false end
    local recipe = fast_recipe(hero, request.orbs)
    for _, orb in ipairs(recipe) do
        if not can_cast(hero, orb) then return false end
    end

    local alacrity = NPC.GetAbility(hero, ALACRITY_ABILITY_NAME)
    local target, key
    if alacrity and Ability.GetCooldown(alacrity) <= 0 and Ability.IsOwnersManaEnough(alacrity) then
        target, key = find_alacrity_target(hero, alacrity, request.attempts)
    end
    local order = Enum.UnitOrder
    local issuer = Enum.PlayerOrderIssuer.DOTA_ORDER_ISSUER_PASSED_UNIT_ONLY
    local origin = Entity.GetAbsOrigin(hero)
    for _, orb in ipairs(recipe) do
        Player.PrepareUnitOrders(player, order.DOTA_UNIT_ORDER_CAST_NO_TARGET, nil, origin, orb, issuer, hero, false)
    end
    Player.PrepareUnitOrders(player, order.DOTA_UNIT_ORDER_CAST_NO_TARGET, nil, origin, invoke, issuer, hero, false)
    request.invoke_sent = true
    request.fast_sent = true
    request.next_at = now + RESPONSE_WAIT
    if target then
        remember_cast(request, alacrity, target, key, now)
        Player.PrepareUnitOrders(player, order.DOTA_UNIT_ORDER_CAST_TARGET, target, origin, alacrity, issuer, hero, false)
    end
    return true
end

local function prepare_alacrity(request, invoke, now)
    local hero = request.hero
    local cooldown = Ability.GetCooldown(invoke)
    if cooldown > 0 then
        if request.invoke_sent and not request.retried_cooldown then
            request.deadline = math_max(request.deadline, now + cooldown + SEQUENCE_TIMEOUT)
            request.retried_cooldown = true
        end
        return
    end
    if not request.fast_sent and request.step == 1 and fast_invoke(request, invoke, now) then return end
    request.invoke_sent = false
    local orb = request.orbs[request.step]
    if orb then
        if not can_cast(hero, orb) then return end
        Ability.CastNoTarget(orb)
        request.step = request.step + 1
        request.next_at = now + ORB_INTERVAL
        request.orb_wait_until = now + RESPONSE_WAIT
        return
    end

    if recipe_matches(hero) == false then
        if now < request.orb_wait_until then return end
        if not request.repeated_orbs then
            request.step = 1
            request.repeated_orbs = true
            return
        end
    end
    if not can_cast(hero, invoke) then return end
    Ability.CastNoTarget(invoke)
    if s_debug:Get() then print("[Alacrity] Invoke sent, waiting for slot") end
    request.step = 1
    request.repeated_orbs = false
    request.invoke_sent = true
    request.next_at = now + RESPONSE_WAIT
end

local function run_request(now)
    local request = pending_cast
    local hero = request.hero
    local alacrity = get_prepared_alacrity(hero)
    if alacrity and request.cast_ability == alacrity and Ability.GetCooldown(alacrity) > 0 then
        finish_request("cast confirmed by cooldown")
        return
    end

    local ability = alacrity or NPC.GetAbility(hero, INVOKE_ABILITY_NAME)
    if not ability or (not alacrity and Ability.GetLevel(ability) == 0) then
        finish_request("Invoke unavailable")
        return
    end
    if ability ~= request.ability then
        if not alacrity then
            request.orbs = get_recipe(hero)
            if not request.orbs then
                finish_request("Wex or Exort not learned")
                return
            end
        end
        request.ability = ability
        request.deadline = now + Ability.GetCooldown(ability) + SEQUENCE_TIMEOUT
        request.next_at = now
        request.step = 1
    end
    if now >= request.deadline then
        finish_request("timed out waiting for " .. Ability.GetName(ability))
        return
    end
    if now < request.next_at then return end
    if not alacrity then
        prepare_alacrity(request, ability, now)
        return
    end
    if now < (request.retry_cast_at or 0) or Ability.IsInAbilityPhase(alacrity) or not can_cast(hero, alacrity) then return end

    local target, key = find_alacrity_target(hero, alacrity, request.attempts)
    if not target then
        request.next_at = now + SLOT_CACHE_TTL
        return
    end
    remember_cast(request, alacrity, target, key, now)
    Ability.CastTarget(alacrity, target)
end

local function is_valid_font(font)
    return (type(font) == "number" and font ~= 0) or type(font) == "userdata"
end

local function resolve_panel_font()

    local candidates = {
        { "MuseoSansEx", 550 },
        { "Tahoma", 500 },
        { "Arial", 500 },
    }
    for _, candidate in ipairs(candidates) do
        local font = Render.LoadFont(candidate[1], Enum.FontCreate.FONTFLAG_ANTIALIAS, candidate[2])
        if is_valid_font(font) then
            local ok, size = pcall(Render.TextSize, font, PL.TITLE_SIZE, "Alacrity")
            if ok and size and size.x and size.y then
                return font, candidate[1] .. " " .. tostring(candidate[2])
            end
        end
    end
    return 0, "unavailable"
end

local function ensure_resources()
    if not Res.font or Res.font == 0 then
        Res.font, Res.fontSource = resolve_panel_font()
    end
    if not Res.fontSmall or Res.fontSmall == 0 then
        Res.fontSmall = Res.font
    end
    if not Res.alacrityIcon or Res.alacrityIcon == 0 then
        Res.alacrityIcon = Render.LoadSvgString(HEADER_ICON, Vec2(42, 42), "alacrity_header_meteor")
    end
    if Res.font and Res.font ~= 0 and not Res.titleSize then
        Res.titleSize = Render.TextSize(Res.font, PL.TITLE_SIZE, "Alacrity")
    end
    if Res.fontSmall and Res.fontSmall ~= 0 and not Res.letterSizes.F then
        Res.letterSizes.F = Render.TextSize(Res.fontSmall, 10, "F")
        Res.letterSizes.S = Render.TextSize(Res.fontSmall, 10, "S")
        Res.letterSizes["?"] = Render.TextSize(Res.fontSmall, 10, "?")
    end
end

local function panel_layout(slot_count)
    local cached = LayoutCache[slot_count]
    if cached then return cached end

    local cols = math_min(math_max(slot_count, 1), PL.MAX_COLS)
    local rows = math_max(1, math_ceil(slot_count / cols))
    local grid_h = rows * PL.ICON + math_max(0, rows - 1) * PL.CELL_GAP

    cached = {
        cols = cols,
        panelW = PL.MIN_W,
        panelH = PL.HEADER_H + PL.GRID_GAP + grid_h,
    }
    LayoutCache[slot_count] = cached
    return cached
end

local function slot_rect(index, layout, x0, y0)
    local row = math_floor((index - 1) / layout.cols)
    local col = (index - 1) % layout.cols
    local grid_y = y0 + PL.HEADER_H + PL.GRID_GAP

    return x0 + col * (PL.ICON + PL.CELL_GAP), grid_y + row * (PL.ICON + PL.CELL_GAP)
end

local function draw_panel(my_hero)
    ensure_resources()
    local slots = get_ordered_panel_slots(my_hero)
    local nSlots = #slots
    if nSlots == 0 then
        Panel.w = 0
        Panel.h = 0
        Panel.isHovered = false
        return
    end

    local layout = panel_layout(nSlots)
    local panelW = layout.panelW

    local x0 = math_floor(Panel.x)
    local y0 = math_floor(Panel.y)
    local x1 = x0 + panelW

    local header_start, header_end = Vec2(x0, y0), Vec2(x1, y0 + PL.HEADER_H)
    Render.Blur(header_start, header_end, 1, 1, PL.BORDER_R, Enum.DrawFlags.RoundCornersAll)
    Render.FilledRect(header_start, header_end, PanelColors.Header, PL.BORDER_R, Enum.DrawFlags.RoundCornersAll)

    local hdrX = x0 + PL.HEADER_PAD_X
    local iconY = y0 + math_floor((PL.HEADER_H - PL.HDR_ICON) / 2)
    if Res.alacrityIcon and Res.alacrityIcon ~= 0 then
        Render.Image(Res.alacrityIcon, Vec2(hdrX, iconY), Vec2(PL.HDR_ICON, PL.HDR_ICON),
            PanelColors.ImageFull)
    end
    local txtX = x0 + PL.TITLE_X
    local txtH = (Res.titleSize and Res.titleSize.y) or PL.TITLE_SIZE
    local txtY = y0 + math_floor((PL.HEADER_H - txtH) / 2)
    if Res.font and Res.font ~= 0 then
        Render.Text(Res.font, PL.TITLE_SIZE, "Alacrity", Vec2(txtX, txtY), PanelColors.Text)
    end

    for i, slot in ipairs(slots) do
        local ix, iy = slot_rect(i, layout, x0, y0)
        local enabled = is_slot_enabled(slot.key)

        local img = GetSlotImage(slot)
        Render.FilledRect(Vec2(ix, iy), Vec2(ix + PL.ICON, iy + PL.ICON),
            PanelColors.Slot, PL.ICON_R, Enum.DrawFlags.RoundCornersAll)

        if img and img.handle and img.handle ~= 0 then
            local image_color = enabled and PanelColors.ImageFull or PanelColors.ImageDisabled
            Render.Image(img.handle, Vec2(ix, iy), Vec2(PL.ICON, PL.ICON),
                image_color, PL.ICON_R, Enum.DrawFlags.RoundCornersAll, img.uvMin, img.uvMax)
        else
            local boxCol = enabled and PanelColors.Accent or PanelColors.Dim
            Render.FilledRect(Vec2(ix, iy), Vec2(ix + PL.ICON, iy + PL.ICON), boxCol, PL.ICON_R, Enum.DrawFlags.RoundCornersAll)
            if Res.fontSmall and Res.fontSmall ~= 0 then
                local short = slot.label == "Forge" and "F" or (slot.label == "Summon" and "S" or "?")
                local ss = Res.letterSizes[short]
                local sx = ix + math_floor((PL.ICON - (ss and ss.x or 0)) / 2)
                local sy = iy + math_floor((PL.ICON - (ss and ss.y or 10)) / 2)
                Render.Text(Res.fontSmall, 10, short, Vec2(sx, sy), PanelColors.Letter)
            end
        end

        if not enabled then
            Render.FilledRect(Vec2(ix, iy), Vec2(ix + PL.ICON, iy + PL.ICON),
                PanelColors.DisabledOverlay, PL.ICON_R, Enum.DrawFlags.RoundCornersAll)
        end

        if enabled then
            Render.Rect(Vec2(ix, iy), Vec2(ix + PL.ICON, iy + PL.ICON),
                PanelColors.Ready, PL.ICON_R, Enum.DrawFlags.RoundCornersAll, 1)
        else
            Render.Rect(Vec2(ix, iy), Vec2(ix + PL.ICON, iy + PL.ICON),
                PanelColors.DisabledBorder, PL.ICON_R, Enum.DrawFlags.RoundCornersAll, 1)
        end
    end
end

local function slot_index_at_cursor(cx, cy, slots, x0, y0, layout)
    if not slots or #slots == 0 then return nil end
    for i = 1, #slots do
        local ix, iy = slot_rect(i, layout, x0, y0)
        if cx >= ix and cx <= ix + PL.ICON and cy >= iy and cy <= iy + PL.ICON then
            return i
        end
    end
    return nil
end

local function finish_panel_drag()
    local drag = Panel.drag
    if not drag then return end
    if Panel.x ~= drag.startX or Panel.y ~= drag.startY then
        Config.WriteString(PANEL_CONFIG, "panel_position", string.format("%d,%d", Panel.x, Panel.y))
    end
    Panel.drag = nil
end

local function clear_panel_interaction()
    finish_panel_drag()
    Panel.slotDragIndex = nil
    Panel.slotDragKey = nil
    Panel.isHovered = false
    Panel.clickEaten = false
end

local function handle_panel_input(my_hero)
    Panel.clickEaten = false
    Panel.isHovered = false
    if not s_show_panel:Get() or not s_enable:Get() then return end

    local slots = my_hero and get_ordered_panel_slots(my_hero) or {}
    if #slots == 0 then
        clear_panel_interaction()
        Panel.w = 0
        Panel.h = 0
        return
    end

    local layout = panel_layout(#slots)
    Panel.w = layout.panelW
    Panel.h = layout.panelH
    local screen = Render.ScreenSize()
    local max_x = math_max(0, math_floor(screen.x - Panel.w))
    local max_y = math_max(0, math_floor(screen.y - Panel.h))
    Panel.x = Clamp(Panel.x, 0, max_x)
    Panel.y = Clamp(Panel.y, 0, max_y)
    local cx, cy = Input.GetCursorPos()
    local x0, y0 = Panel.x, Panel.y
    local x1, y1 = x0 + Panel.w, y0 + Panel.h
    Panel.isHovered = cx >= x0 and cx <= x1 and cy >= y0 and cy <= y1

    if Panel.slotDragIndex and not Input.IsKeyDown(Enum.ButtonCode.KEY_MOUSE1) then
        local moved = (cx - Panel.slotDragStartX) ^ 2 + (cy - Panel.slotDragStartY) ^ 2 > DRAG_THRESHOLD_PX * DRAG_THRESHOLD_PX
        if moved and #slots > 0 then
            local dropIdx = slot_index_at_cursor(cx, cy, slots, x0, y0, layout)
            if dropIdx and Panel.slotDragKey then
                local keys = {}
                for _, s in ipairs(slots) do keys[#keys + 1] = s.key end
                table.remove(keys, Panel.slotDragIndex)
                table.insert(keys, dropIdx, Panel.slotDragKey)
                slot_priority_order = keys
                invalidate_slot_cache()
            end
        else
            if Panel.slotDragKey then toggle_slot(Panel.slotDragKey) end
        end
        Panel.slotDragIndex = nil
        Panel.slotDragKey = nil
        Panel.clickEaten = true
        return
    end

    if Panel.slotDragIndex and Input.IsKeyDown(Enum.ButtonCode.KEY_MOUSE1) then
        Panel.clickEaten = true
        return
    end

    local hdrBottom = y0 + PL.HEADER_H
    local onHeader = cx >= x0 and cx <= x1 and cy >= y0 and cy <= hdrBottom

    if onHeader and Input.IsKeyDownOnce(Enum.ButtonCode.KEY_MOUSE1) and not Panel.drag then
        Panel.drag = { startX = x0, startY = y0, dx = cx - x0, dy = cy - y0 }
    end

    if Panel.drag then
        Panel.x = Clamp(math_floor(cx - Panel.drag.dx), 0, max_x)
        Panel.y = Clamp(math_floor(cy - Panel.drag.dy), 0, max_y)
        if not Input.IsKeyDown(Enum.ButtonCode.KEY_MOUSE1) then finish_panel_drag() end
        Panel.clickEaten = true
        return
    end

    if not Panel.isHovered or not Input.IsKeyDownOnce(Enum.ButtonCode.KEY_MOUSE1) then return end
    if not slots or #slots == 0 then return end

    for i, slot in ipairs(slots) do
        local ix, iy = slot_rect(i, layout, x0, y0)
        if cx >= ix and cx <= ix + PL.ICON and cy >= iy and cy <= iy + PL.ICON then
            Panel.slotDragIndex = i
            Panel.slotDragKey = slot.key
            Panel.slotDragStartX = cx
            Panel.slotDragStartY = cy
            Panel.clickEaten = true
            return
        end
    end
end

local function draw_panel_frame(my_hero)
    handle_panel_input(my_hero)
    draw_panel(my_hero)
end

function AlacrityPanel.OnUpdate()
    local my_hero = Heroes.GetLocal()
    if not s_enable:Get() or not Engine.IsInGame() or not my_hero
        or NPC.GetUnitName(my_hero) ~= "npc_dota_hero_invoker" or not Entity.IsAlive(my_hero) then
        pending_cast = nil
        return
    end
    if pending_cast and pending_cast.hero ~= my_hero then pending_cast = nil end
    if not pending_cast then
        local key1, key2 = s_bind:Buttons()
        if not key1 or key1 == Enum.ButtonCode.KEY_NONE then return end
        if key2 and key2 ~= Enum.ButtonCode.KEY_NONE and not Input.IsKeyDown(key2) then return end
        if not Input.IsKeyDownOnce(key1) then return end
        pending_cast = { hero = my_hero, attempts = {} }
    end
    run_request(GameRules.GetGameTime())
end

local function confirm_alacrity(unit, modifier)
    if pending_cast and pending_cast.target == unit and Modifier.GetName(modifier) == "modifier_invoker_alacrity"
        and (Modifier.GetAbility(modifier) == pending_cast.cast_ability or Modifier.GetCaster(modifier) == pending_cast.hero) then
        finish_request("buff confirmed")
    end
end

AlacrityPanel.OnModifierCreate = confirm_alacrity
AlacrityPanel.OnModifierUpdate = confirm_alacrity

function AlacrityPanel.OnDraw()
    if not s_enable:Get() or not s_show_panel:Get() then
        clear_panel_interaction()
        return
    end
    local my_hero = Heroes.GetLocal()
    if not my_hero or NPC.GetUnitName(my_hero) ~= "npc_dota_hero_invoker" or not Engine.IsInGame() then
        clear_panel_interaction()
        return
    end

    local ok, err = pcall(draw_panel_frame, my_hero)
    if not ok then
        clear_panel_interaction()
        if Res.lastDrawError ~= tostring(err) then
            Res.lastDrawError = tostring(err)
            print("[Alacrity] panel error: " .. Res.lastDrawError)
        end
        return
    end
    Res.lastDrawError = nil
end

function AlacrityPanel.OnPrepareUnitOrders()
    if Panel.clickEaten or Panel.drag or Panel.slotDragIndex then
        return false
    end
    return true
end


function AlacrityPanel.OnNpcSpawned()
    invalidate_slot_cache()
end

function AlacrityPanel.OnEntityDestroy()
    invalidate_slot_cache()
end

function AlacrityPanel.OnGameEnd()
    pending_cast = nil
    clear_panel_interaction()
    Panel.w = 0
    Panel.h = 0
    enabled_slots = {}
    slot_priority_order = {}
    invalidate_slot_cache()
    Res.slotImages = {}
    Res.lastDrawError = nil
end

AlacrityPanel.OnPreReload = clear_panel_interaction

return AlacrityPanel
