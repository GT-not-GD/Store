
local script = {}

local state = {}
local utilities = {}
local ui = {}

state.orderStamps = {}
state.scanNPCs = { list = {}, at = -100 }
state.scanEntities = { list = {}, at = -100 }
state.roster = { at = -100, any = false, list = {} }
state.sparkKeys = {}
state.sparkIndices = {}
state.escortUntil = 0
state.arcChaser = nil
state.arcLastCenter = nil
state.wraithSeenAt = nil
state.shellUntil = {}
state.shellTarget = {}

utilities.now = function()
    local time = GameRules.GetGameTime()
    if time then return time end
    local clock = GlobalVars.GetCurTime()
    if clock then return clock end
    return os.clock()
end

utilities.unitName = function(unit)
    if not unit or not Entity.IsEntity(unit) or not Entity.IsNPC(unit) then return "" end
    if (NPC.GetUnitNameIndex(unit) or 0) <= 0 then return "" end
    return string.lower(NPC.GetUnitName(unit) or "")
end

utilities.matches = function(text, patterns)
    for index = 1, #patterns do
        if string.find(text, patterns[index], 1, true) then return true end
    end
    return false
end

utilities.point = function(unit)
    if not unit or not Entity.IsEntity(unit) then return nil end
    return Entity.GetAbsOrigin(unit)
end

utilities.distance = function(first, second)
    local a = utilities.point(first)
    local b = utilities.point(second)
    if not a or not b then return 999999 end
    local dx = a.x - b.x
    local dy = a.y - b.y
    return math.sqrt(dx * dx + dy * dy)
end

utilities.healthPercent = function(unit)
    local health = Entity.GetHealth(unit) or 0
    local maximum = Entity.GetMaxHealth(unit) or 0
    if maximum <= 0 then return 100 end
    return (health / maximum) * 100
end

utilities.invisible = function(unit)
    if not unit or not Entity.IsNPC(unit) then return false end
    return NPC.HasState(unit, Enum.ModifierState.MODIFIER_STATE_INVISIBLE)
end

utilities.npcs = function()
    local time = utilities.now()
    if time - state.scanNPCs.at < 0.1 then return state.scanNPCs.list end
    state.scanNPCs.at = time
    state.scanNPCs.list = NPCs.GetAll() or {}
    return state.scanNPCs.list
end

utilities.entities = function()
    local time = utilities.now()
    if time - state.scanEntities.at < 0.1 then return state.scanEntities.list end
    state.scanEntities.at = time
    state.scanEntities.list = Entities.GetAll() or {}
    return state.scanEntities.list
end

utilities.rosterOf = function(hero, force)
    local time = utilities.now()
    if not force and time - state.roster.at < 0.5 then return state.roster end
    state.roster.at = time
    state.roster.ponosnoy = nil
    state.roster.jopaarcwarden = nil
    state.roster.temniyvpered = nil
    state.roster.list = {}
    local heroes = Heroes.GetAll() or {}
    for index = 1, #heroes do
        local enemy = heroes[index]
        if enemy and Entity.IsAlive(enemy) and not Entity.IsSameTeam(enemy, hero) then
            local name = utilities.unitName(enemy)
            if string.find(name, "hero_bane", 1, true) then state.roster.ponosnoy = enemy end
            if string.find(name, "hero_arc_warden", 1, true) then state.roster.jopaarcwarden = enemy end
            if string.find(name, "hero_dark_seer", 1, true) then state.roster.temniyvpered = enemy end
            state.roster.list[#state.roster.list + 1] = name
        end
    end
    state.roster.any = (state.roster.ponosnoy ~= nil) or (state.roster.jopaarcwarden ~= nil) or (state.roster.temniyvpered ~= nil)
    return state.roster
end

utilities.pruneStamps = function(now)
    local count = 0
    for _ in pairs(state.orderStamps) do count = count + 1 end
    if count < 64 then return end
    for key, stamp in pairs(state.orderStamps) do
        if now - stamp.at > 5 then state.orderStamps[key] = nil end
    end
end

utilities.wraiths = function(hero, radius)
    local found = {}
    local heroPoint = utilities.point(hero)
    if not heroPoint then return found end
    local now = utilities.now()
    for key, entry in pairs(state.sparkKeys) do
        if now - entry.at > 4 then state.sparkKeys[key] = nil end
    end
    for key, entry in pairs(state.sparkKeys) do
        local point = entry.point
        if point and point.x and point.y then
            local dx = point.x - heroPoint.x
            local dy = point.y - heroPoint.y
            local distance = math.sqrt(dx * dx + dy * dy)
            if distance <= radius then
                found[#found + 1] = { key = key, name = entry.name, point = point, position = point, distance = distance, radius = 375, fow_radius = 375 }
            end
        end
    end
    table.sort(found, function(first, second) return first.distance < second.distance end)
    return found
end

utilities.catchSpark = function(data)
    if not data then return end
    local name = string.lower(tostring(data.fullName or data.name or ""))
    if name == "" then return end
    if not string.find(name, "arc_warden_wraith", 1, true) then return end
    if string.find(name, "_cast", 1, true) then return end
    local key = tostring(data.index or "")
    if key == "" then return end
    state.sparkIndices[key] = { at = utilities.now(), name = name }
end

utilities.trackSpark = function(data)
    if not data or not data.index then return end
    local key = tostring(data.index)
    if not state.sparkIndices[key] then return end
    if (data.controlPoint or 0) ~= 0 then return end
    local point = data.position
    if point and point.x and point.y then
        state.sparkKeys[key] = { point = point, at = utilities.now(), name = state.sparkIndices[key].name, radius = 375 }
    end
end

utilities.ownedByLocal = function(unit, hero)
    local owner = Entity.GetOwner(unit)
    if not owner then owner = Entity.RecursiveGetOwner(unit) end
    if not owner then return false end
    local ownerIndex = (Entity.GetIndex(owner) or -1)
    if ownerIndex == (Entity.GetIndex(hero) or -1) then return true end
    local heroOwner = Entity.RecursiveGetOwner(hero)
    if heroOwner and (Entity.GetIndex(heroOwner) or -1) == ownerIndex then return true end
    return false
end

local FORGE_NAMES = { "forged_spirit", "forge_spirit" }
local SPIDER_NAMES = { "spiderling", "spiderite" }
local WOLF_NAMES = { "lycan_wolf", "lycan_spirit_wolf" }
local BOAR_NAMES = { "beastmaster_boar" }
local FAMILIAR_NAMES = { "visage_familiar" }
local BEAR_NAMES = { "lone_druid_bear" }
local CLONE_NAMES = { "arc_warden_tempest_double" }

utilities.ownUnits = function(hero)
    local time = utilities.now()
    local heroIndex = Entity.GetIndex(hero) or -1
    local cache = state.ownCache

    if cache and cache.hero == heroIndex and time - cache.at < 0.1 then
        return cache
    end

    local units = { forges = {}, spiders = {}, illusions = {}, wolves = {}, boars = {}, familiars = {}, bears = {}, clones = {}, dominated = {} }
    local seen = {}
    local lists = { utilities.npcs(), utilities.entities() }

    for listIndex = 1, #lists do
        local list = lists[listIndex]
        for index = 1, #list do
            local unit = list[index]
            if unit and Entity.IsEntity(unit) and Entity.IsNPC(unit) == true then
                local key = Entity.GetIndex(unit) or -1
                if key ~= heroIndex and not seen[key] and Entity.IsAlive(unit) then
                    local name = utilities.unitName(unit)
                    local bucket
                    if NPC.IsIllusion(unit) then
                        bucket = units.illusions
                    elseif name ~= "" and utilities.matches(name, FORGE_NAMES) then
                        bucket = units.forges
                    elseif name ~= "" and utilities.matches(name, SPIDER_NAMES) then
                        bucket = units.spiders
                    elseif name ~= "" and utilities.matches(name, WOLF_NAMES) then
                        bucket = units.wolves
                    elseif name ~= "" and utilities.matches(name, BOAR_NAMES) then
                        bucket = units.boars
                    elseif name ~= "" and utilities.matches(name, FAMILIAR_NAMES) then
                        bucket = units.familiars
                    elseif name ~= "" and utilities.matches(name, BEAR_NAMES) then
                        bucket = units.bears
                    elseif name ~= "" and utilities.matches(name, CLONE_NAMES) then
                        bucket = units.clones
                    elseif not NPC.IsHero(unit) and not NPC.IsCourier(unit) then
                        bucket = units.dominated
                    end
                    if bucket and utilities.ownedByLocal(unit, hero) then
                        seen[key] = true
                        bucket[#bucket + 1] = unit
                    end
                end
            end
        end
    end

    units.hero = heroIndex
    units.at = time
    state.ownCache = units
    return units
end

utilities.controlled = function(hero)
    local own = utilities.ownUnits(hero)
    local units = {}

    local function absorb(list)
        for index = 1, #list do
            units[#units + 1] = list[index]
        end
    end

    if ui.units.forge:Get() then absorb(own.forges) end
    if ui.units.spiderlings:Get() then absorb(own.spiders) end
    if ui.units.illusions:Get() then absorb(own.illusions) end
    if ui.units.wolves:Get() then absorb(own.wolves) end
    if ui.units.boars:Get() then absorb(own.boars) end
    if ui.units.familiars:Get() then absorb(own.familiars) end
    if ui.units.bears:Get() then absorb(own.bears) end
    if ui.units.clones:Get() then absorb(own.clones) end
    if ui.units.dominated:Get() then absorb(own.dominated) end

    return units
end

utilities.ionShelled = function(unit, hero)
    local modifiers = NPC.GetModifiers(unit)
    if not modifiers then
        return false
    end

    for index = 1, #modifiers do
        local modifier = modifiers[index]
        local name = Modifier.GetName(modifier)
        if name and string.find(string.lower(name), "ion_shell", 1, true) then
            local caster = Modifier.GetCaster(modifier)
            if not caster or not Entity.IsSameTeam(caster, hero) then
                return true
            end
        end
    end

    return false
end

utilities.pointDistance = function(a, b)
    if not a or not b then
        return 0
    end
    local dx, dy = a.x - b.x, a.y - b.y
    return math.sqrt(dx * dx + dy * dy)
end

utilities.nearestHeroDistance = function(unit)
    local point = utilities.point(unit)
    if not point then
        return math.huge
    end

    local best = math.huge
    local heroes = Heroes.GetAll() or {}

    for index = 1, #heroes do
        local other = heroes[index]
        if other and Entity.IsAlive(other) then
            local otherPoint = utilities.point(other)
            if otherPoint then
                local distance = utilities.pointDistance(point, otherPoint)
                if distance < best then
                    best = distance
                end
            end
        end
    end

    return best
end

utilities.fleePoint = function(unit)
    local point = utilities.point(unit)
    if not point then
        return nil
    end

    local nearest, nearestDistance = nil, math.huge
    local heroes = Heroes.GetAll() or {}

    for index = 1, #heroes do
        local other = heroes[index]
        if other and Entity.IsAlive(other) then
            local otherPoint = utilities.point(other)
            if otherPoint then
                local distance = utilities.pointDistance(point, otherPoint)
                if distance < nearestDistance then
                    nearest, nearestDistance = otherPoint, distance
                end
            end
        end
    end

    local dirX, dirY
    if nearest then
        dirX, dirY = point.x - nearest.x, point.y - nearest.y
    else
        dirX, dirY = 1, 0
    end

    local length = math.sqrt(dirX * dirX + dirY * dirY)
    if length < 1 then
        dirX, dirY, length = 1, 0, 1
    end

    local targetX = point.x + dirX / length * 6000
    local targetY = point.y + dirY / length * 6000

    if targetX > 7200 then targetX = 7200 end
    if targetX < -7200 then targetX = -7200 end
    if targetY > 7200 then targetY = 7200 end
    if targetY < -7200 then targetY = -7200 end

    return Vector(targetX, targetY, point.z)
end

utilities.shellMove = function(unit, point, now)
    state.selfOrder = true
    utilities.keepMove(unit, point, "shell_" .. (Entity.GetIndex(unit) or -1), now, 0)
    state.selfOrder = false
end

utilities.shellEscort = function(units, hero, now, busy)
    if not ui.darkseer.enabled:Get() then
        return false
    end

    local escorting = false

    for index = 1, #units do
        local unit = units[index]
        local key = Entity.GetIndex(unit) or -1

        if utilities.ionShelled(unit, hero) then
            state.shellUntil[key] = now + 2.5
        end

        if (state.shellUntil[key] or -100) > now then
            busy[key] = true
            escorting = true

            local record = state.shellTarget[key]

            if not record then
                if utilities.nearestHeroDistance(unit) < 900 then
                    local point = utilities.fleePoint(unit)
                    if point then
                        utilities.shellMove(unit, point, now)
                        state.shellTarget[key] = { point = point, at = now }
                    end
                end
            elseif utilities.nearestHeroDistance(unit) < 900 and now - record.at > 0.3 then
                utilities.shellMove(unit, record.point, now)
                record.at = now
            end
        else
            state.shellTarget[key] = nil
        end
    end

    for key, untilAt in pairs(state.shellUntil) do
        if untilAt < now - 1 then
            state.shellUntil[key] = nil
            state.shellTarget[key] = nil
        end
    end

    return escorting
end

utilities.sleepAge = function(unit)
    if not unit then return nil end
    local modifiers = NPC.GetModifiers(unit)
    if not modifiers then return nil end
    local time = utilities.now()
    for index = 1, #modifiers do
        local modifier = modifiers[index]
        local name = Modifier.GetName(modifier)
        if name then
            name = string.lower(name)
            if string.find(name, "nightmare", 1, true) and not string.find(name, "_end", 1, true) then
                local created = Modifier.GetCreationTime(modifier)
                if created then return time - created, name end
            end
        end
    end
    return nil
end

utilities.abilityInSlots = function(hero, patterns, lowest, highest)
    for index = lowest, highest do
        local ability = NPC.GetAbilityByIndex(hero, index)
        if ability then
            local name = string.lower(Ability.GetName(ability) or "")
            if name ~= "" and utilities.matches(name, patterns) then
                if not Ability.IsHidden(ability) then return ability end
            end
        end
    end
    return nil
end

utilities.findAbility = function(hero, patterns)
    for index = 1, #patterns do
        local ability = NPC.GetAbility(hero, patterns[index])
        if ability then
            local name = Ability.GetName(ability)
            if name and name ~= "" and not Ability.IsHidden(ability) then return ability end
        end
    end
    return utilities.abilityInSlots(hero, patterns, 0, 31)
end

utilities.forgeInSlots = function(hero)
    local time = utilities.now()
    local cached = state.forgeCache
    if cached and time - cached.at < 0.1 then
        if not cached.ability then return nil end
        if Entity.IsAbility(cached.ability) then
            local name = string.lower(Ability.GetName(cached.ability) or "")
            if string.find(name, "forge_spirit", 1, true) then return cached.ability end
        end
    end
    local ability = utilities.abilityInSlots(hero, { "forge_spirit" }, 3, 4)
    state.forgeCache = { ability = ability, at = time }
    return ability
end

utilities.orbs = function(hero)
    local heroIndex = (Entity.GetIndex(hero) or -1)
    local cached = state.orbs
    if cached and cached.heroIndex == heroIndex and cached.invoke and Entity.IsAbility(cached.invoke) then
        return cached
    end
    cached = {
        heroIndex = heroIndex,
        invoke = utilities.findAbility(hero, { "invoker_invoke" }),
        quas = utilities.findAbility(hero, { "invoker_quas" }),
        wex = utilities.findAbility(hero, { "invoker_wex" }),
        exort = utilities.findAbility(hero, { "invoker_exort" })
    }
    state.orbs = cached
    return cached
end

utilities.usable = function(ability)
    if not ability then return false end
    if (Ability.GetLevel(ability) or 0) <= 0 then return false end
    if Ability.IsActivated(ability) == false then return false end
    return true
end

utilities.forgeCooldown = function(hero)
    local ability = utilities.forgeInSlots(hero)
    if ability then return (Ability.GetCooldown(ability) or 0) end
    local remaining = (state.forgeReadyAt or 0) - utilities.now()
    if remaining < 0 then remaining = 0 end
    return remaining
end

utilities.summon = function(hero)
    if not ui.units.forge:Get() then return false end
    if not string.find(utilities.unitName(hero), "hero_invoker", 1, true) then return false end
    local time = utilities.now()
    if #utilities.ownUnits(hero).forges >= 2 then return false end
    local forge = utilities.forgeInSlots(hero)
    if forge then
        if Ability.IsReady(forge) then
            Ability.CastNoTarget(forge, false, false, true, "forge_helper")
            state.forgeReadyAt = time + (Ability.GetCooldownLength(forge) or 30)
            return true
        end
        return false
    end
    if state.sequence then return false end
    if (state.forgeReadyAt or 0) > time then
        return false
    end
    local orbs = utilities.orbs(hero)
    if not orbs.invoke then return false end
    if not utilities.usable(orbs.exort) or not utilities.usable(orbs.quas) then
        return false
    end
    if not Ability.IsReady(orbs.invoke) then return false end
    if (NPC.GetMana(hero) or 0) < 140 then
        return false
    end
    state.sequence = {
        index = 1,
        nextAt = time,
        startedAt = time,
        steps = { orbs.exort, orbs.exort, orbs.quas, orbs.invoke, "cast" }
    }
    return true
end

utilities.updateSequence = function(hero, now)
    local sequence = state.sequence
    if not sequence then return end
    if now - sequence.startedAt > 1.6 then
        state.sequence = nil
        return
    end
    if now < sequence.nextAt then return end
    local orbs = utilities.orbs(hero)
    local step = sequence.steps[sequence.index]
    if step == nil then
        state.sequence = nil
        return
    end
    if step == "cast" then
        local forge = utilities.forgeInSlots(hero)
        if forge and Ability.IsReady(forge) then
            Ability.CastNoTarget(forge, false, false, true, "forge_helper")
            state.forgeReadyAt = now + (Ability.GetCooldownLength(forge) or 30)
            state.sequence = nil
            return
        end
        sequence.nextAt = now + 0.05
        return
    end
    local isInvoke = (step == orbs.invoke)
    if isInvoke and (Ability.GetCooldown(step) or 0) > 0 then
        state.sequence = nil
        return
    end
    if Ability.IsReady(step) and (isInvoke or utilities.usable(step)) then
        Ability.CastNoTarget(step, false, false, true, "forge_helper")
        sequence.index = sequence.index + 1
        if isInvoke then
            sequence.nextAt = now + 0.12
        else
            sequence.nextAt = now + 0.04
        end
        return
    end
    sequence.nextAt = now + 0.02
end

utilities.keepAttack = function(forge, target, key, now, inRange)
    local stamp = state.orderStamps[key]
    local stampTime = stamp and stamp.at or -100
    if now - stampTime < (inRange and NPC.IsAttacking(forge) and 0.75 or 0.2) then return end
    Player.PrepareUnitOrders(state.player, Enum.UnitOrder.DOTA_UNIT_ORDER_ATTACK_TARGET, target, nil, nil,
        Enum.PlayerOrderIssuer.DOTA_ORDER_ISSUER_PASSED_UNIT_ONLY, forge, false, false, false, false, "forge_helper", false)
    state.orderStamps[key] = { at = now }
end

utilities.keepMove = function(forge, target, key, now, interval)
    local stamp = state.orderStamps[key]
    if stamp and now - stamp.at < interval then return end
    local forgePoint = utilities.point(forge)
    if forgePoint and target.x and forgePoint.x then
        local dx = target.x - forgePoint.x
        local dy = target.y - forgePoint.y
        if math.sqrt(dx * dx + dy * dy) < 30 then return end
    end
    Player.PrepareUnitOrders(state.player, Enum.UnitOrder.DOTA_UNIT_ORDER_MOVE_TO_POSITION, nil, target, nil,
        Enum.PlayerOrderIssuer.DOTA_ORDER_ISSUER_PASSED_UNIT_ONLY, forge, false, false, false, false, "forge_helper", false)
    state.orderStamps[key] = { at = now }
end

utilities.forgeRange = function(forge, hero)
    local measured = NPC.GetAttackRange(forge) or 0
    if measured > 200 then return measured end
    local level = 0
    if hero then
        local quas = utilities.orbs(hero).quas
        if quas then level = Ability.GetLevel(quas) or 0 end
    end
    if level < 1 then level = 1 end
    if level > 8 then level = 8 end
    return 300 + 65 * (level - 1)
end

local menuRoot = Menu.Create("General", "Main", "Dodger")
local tabUtils = menuRoot:Create("Утилиты")
local tabMain = tabUtils:Create("Основное")
local tabUnits = tabUtils:Create("Юниты")
local tabOptions = tabUtils:Create("Настройки")
local tabHeroes = tabUtils:Create("Герои")

ui.main = {}
ui.main.enabled = tabMain:Switch("Включить", true, "\u{f14a}")
ui.main.items = tabMain:Switch("Использовать предметы", true, "\u{f0c3}")

local itemsGear = ui.main.items:Gear("Предметы")

ui.items = {}
ui.items.safe = itemsGear:Switch("Безопасное использование", true, "\u{f132}")
ui.items.safe:ToolTip("Не жать предметы, если рядом (900) уже есть свои иллюзии, форжи или пауки")
ui.items.manta = itemsGear:Switch("Manta Style", true, "panorama/images/items/manta_png.vtex_c")
ui.items.bottle = itemsGear:Switch("Bottle (Иллюзии)", true, "panorama/images/items/bottle_illusion_png.vtex_c")

ui.units = {}
ui.units.forge = tabUnits:Switch("Forge Spirit", true, "panorama/images/spellicons/invoker_forge_spirit_png.vtex_c")
ui.units.spiderlings = tabUnits:Switch("Spiderlings", true, "panorama/images/spellicons/broodmother_spawn_spiderlings_png.vtex_c")
ui.units.illusions = tabUnits:Switch("Illusions", true, "\u{f1e0}")
ui.units.wolves = tabUnits:Switch("Lycan Wolves", true, "panorama/images/spellicons/lycan_summon_wolves_png.vtex_c")
ui.units.boars = tabUnits:Switch("Beastmaster Boars", true, "panorama/images/spellicons/beastmaster_summon_razorback_png.vtex_c")
ui.units.familiars = tabUnits:Switch("Visage Familiars", true, "panorama/images/spellicons/visage_summon_familiars_png.vtex_c")
ui.units.bears = tabUnits:Switch("Lone Druid Bear", true, "panorama/images/spellicons/lone_druid_spirit_bear_png.vtex_c")
ui.units.clones = tabUnits:Switch("Arc Warden Clone", true, "panorama/images/spellicons/arc_warden_tempest_double_png.vtex_c")
ui.units.dominated = tabUnits:Switch("Dominated", true, "panorama/images/items/helm_of_the_dominator_png.vtex_c")

ui.main.invisible = tabOptions:Switch("В невидимости", false, "\u{f070}")
ui.main.minLevel = tabOptions:Slider("Минимальный уровень", 2, 10, 7, "%d")
ui.main.minLevel:Icon("\u{f007}")

ui.bane = {}
ui.bane.enabled = tabHeroes:Switch("Bane", true, "panorama/images/heroes/icons/npc_dota_hero_bane_png.vtex_c")
ui.arc = {}
ui.arc.enabled = tabHeroes:Switch("Arc Warden", true, "panorama/images/heroes/icons/npc_dota_hero_arc_warden_png.vtex_c")
local arcGear = ui.arc.enabled:Gear("Настройки")
ui.main.health = arcGear:Slider("Порог ХП (%)", 5, 90, 30)
ui.main.health:Icon("\u{f004}")
ui.main.maxLevel = arcGear:Slider("Максимальный уровень", 2, 30, 30, "%d")
ui.main.maxLevel:Icon("\u{f007}")

ui.darkseer = {}
ui.darkseer.enabled = tabHeroes:Switch("Dark Seer", true, "panorama/images/heroes/icons/npc_dota_hero_dark_seer_png.vtex_c")

utilities.item = function(hero, name)
    local item = NPC.GetItem(hero, name, true)
    if not item then return nil end
    return item
end

utilities.hasHelpersNearby = function(hero)
    local own = utilities.ownUnits(hero)
    local lists = { own.forges, own.spiders, own.illusions, own.wolves, own.boars, own.familiars, own.bears, own.clones, own.dominated }

    for listIndex = 1, #lists do
        local list = lists[listIndex]
        for index = 1, #list do
            if utilities.distance(list[index], hero) <= 900 then
                return true
            end
        end
    end

    return false
end

utilities.useItems = function(hero, now)
    if not ui.main.items:Get() then return false end
    if ui.items.safe:Get() and utilities.hasHelpersNearby(hero) then return false end
    if now - (state.lastItemAt or -100) < 0.5 then return false end
    if ui.items.manta:Get() then
        local manta = utilities.item(hero, "item_manta")
        if manta and Ability.IsReady(manta) then
            Ability.CastNoTarget(manta, false, false, true, "dodger_utils")
            state.lastItemAt = now
            return true
        end
    end
    if ui.items.bottle:Get() then
        local bottle = utilities.item(hero, "item_bottle")
        if bottle and Ability.IsReady(bottle) and Bottle.GetRuneType(bottle) == Enum.RuneType.DOTA_RUNE_ILLUSION then
            Ability.CastNoTarget(bottle, false, false, true, "dodger_utils")
            state.lastItemAt = now
            return true
        end
    end
    return false
end

utilities.updateBane = function(hero, forges, now, busy)
    if not ui.bane.enabled:Get() then return false end
    local roster = utilities.rosterOf(hero)
    if not roster.ponosnoy then return false end
    local nadodox = false
    local polzovany = {}
    local vozrast = utilities.sleepAge(hero)
    if vozrast then
        nadodox = true
        for index = 1, #forges do
            local kto = forges[index]
            local nomer = (Entity.GetIndex(kto) or -1)
            if not busy[nomer] and not polzovany[nomer] and utilities.distance(kto, hero) <= 750 then
                busy[nomer] = true
                polzovany[nomer] = true
                utilities.keepAttack(kto, hero, "sebja_" .. nomer, now, utilities.distance(kto, hero) <= utilities.forgeRange(kto, hero))
                break
            end
        end
end
    local vsegeroi = Heroes.GetAll() or {}
    local moyIndex = (Entity.GetIndex(hero) or -1)
    for index = 1, #vsegeroi do
        local soyuznik = vsegeroi[index]
        if soyuznik then
            local soyuznikIndex = (Entity.GetIndex(soyuznik) or -1)
            if soyuznikIndex ~= moyIndex and Entity.IsAlive(soyuznik) and Entity.IsSameTeam(soyuznik, hero) then
                if utilities.sleepAge(soyuznik) then
                    nadodox = true
                    for fIndex = 1, #forges do
                        local kto = forges[fIndex]
                        local nomer = (Entity.GetIndex(kto) or -1)
                        if not busy[nomer] and not polzovany[nomer] and utilities.distance(kto, soyuznik) <= 750 then
                            busy[nomer] = true
                            polzovany[nomer] = true
                            utilities.keepAttack(kto, soyuznik, "druga_" .. soyuznikIndex, now, utilities.distance(kto, soyuznik) <= utilities.forgeRange(kto, hero))
                            break
                        end
                    end
                end
            end
    end
end
    local ponos = roster.ponosnoy
    local tekushcheerast = utilities.distance(ponos, hero)
    local bylo = state.baneLast
    local priblizhaetsa = false
    if bylo then
        local raznica = bylo.distance - tekushcheerast
        if raznica > 250 then priblizhaetsa = true end
        if now - bylo.at > 0.01 then
            local skorost = raznica / (now - bylo.at)
            if skorost > 250 and tekushcheerast <= 1150 then priblizhaetsa = true end
        end
    end
    state.baneLast = { distance = tekushcheerast, at = now }
    if priblizhaetsa or (NPC.IsRunning(ponos) and tekushcheerast <= 750) then
        nadodox = true
    end
    return nadodox
end

utilities.updateArc = function(hero, controlled, forges, now, busy)
    if not ui.arc.enabled:Get() then return false end
    if NPC.GetCurrentLevel(hero) > ui.main.maxLevel:Get() then
        state.arcChaser = nil
        state.arcLastCenter = nil
        state.escortUntil = 0
        return false
    end
    if utilities.healthPercent(hero) >= ui.main.health:Get() then
        state.arcChaser = nil
        state.arcLastCenter = nil
        state.escortUntil = 0
        return false
    end
    local roster = utilities.rosterOf(hero)
    local harakotka = utilities.wraiths(hero, 1500)
    for key, kaktak in pairs(state.sparkKeys) do
        if now - kaktak.at > 4 then state.sparkKeys[key] = nil end
    end
    for key, kaktak in pairs(state.sparkIndices) do
        if now - kaktak.at > 4 then state.sparkIndices[key] = nil end
    end
    if not roster.jopaarcwarden and #harakotka == 0 then return false end
    local vseforzhi = {}
    local pool = forges or controlled
    for index = 1, #pool do
        local unit = pool[index]
        if not utilities.matches(utilities.unitName(unit), SPIDER_NAMES) then
            vseforzhi[#vseforzhi + 1] = unit
        end
    end

    local nadorigod = false
    if #harakotka > 0 then
        state.wraithSeenAt = now
        state.escortUntil = 0
        local ostalnie = {}
        for index = 1, #vseforzhi do
            local kto = vseforzhi[index]
            local nomer = (Entity.GetIndex(kto) or -1)
            if not busy[nomer] then ostalnie[#ostalnie + 1] = kto end
        end
        local hvatit = 0
        for sparksIndex = 1, #harakotka do
            local centr = harakotka[sparksIndex].point
            local bestforge = nil
            local bestrazstoyanie = nil
            for index = 1, #ostalnie do
                local kto = ostalnie[index]
                local tochka = utilities.point(kto)
                if tochka and centr and centr.x then
                    local otstupanie = tochka.x - centr.x
                    local smezhenie = tochka.y - centr.y
                    local tekushhee = math.sqrt(otstupanie * otstupanie + smezhenie * smezhenie)
                    if not bestrazstoyanie or tekushhee < bestrazstoyanie then
                        bestrazstoyanie = tekushhee
                        bestforge = kto
                    end
                end
            end
            if bestforge then
                local nomer = (Entity.GetIndex(bestforge) or -1)
                busy[nomer] = true
                hvatit = hvatit + 1
                utilities.keepMove(bestforge, centr, "sparek_" .. nomer, now, 0.15)
                for remIndex = #ostalnie, 1, -1 do
                    if (Entity.GetIndex(ostalnie[remIndex]) or -1) == nomer then
                        table.remove(ostalnie, remIndex)
                        break
                    end
                end
            end
        end
        nadorigod = #vseforzhi == 0 or hvatit < #harakotka
    end
    if nadorigod then return true end
    if not state.wraithSeenAt or now - state.wraithSeenAt > 1.5 then
        state.escortUntil = 0
        state.arcChaser = nil
        state.arcLastCenter = nil
        return false
    end
    if state.escortUntil == 0 then state.escortUntil = now + 2 end
    if now >= state.escortUntil then
        state.escortUntil = 0
        state.arcChaser = nil
        state.arcLastCenter = nil
        return false
    end
    local tochkaigroya = utilities.point(hero)
    if not tochkaigroya then return false end
    local proshliy = state.arcLastCenter
    local sx, sy = 0, 0
    if proshliy and proshliy.x then
        sx = proshliy.x - tochkaigroya.x
        sy = proshliy.y - tochkaigroya.y
        local dlina = math.sqrt(sx * sx + sy * sy)
        if dlina > 1 then
            sx = sx / dlina
            sy = sy / dlina
        else
            sx, sy = 0, 0
        end
    end
    state.arcLastCenter = { x = tochkaigroya.x, y = tochkaigroya.y, at = now }
    local svobodniye = {}
    for index = 1, #vseforzhi do
        local nomer = (Entity.GetIndex(vseforzhi[index]) or -1)
        if not busy[nomer] then svobodniye[#svobodniye + 1] = vseforzhi[index] end
    end
    if #svobodniye == 0 then return false end
    for index = 1, #svobodniye do
        local kto = svobodniye[index]
        local nomer = (Entity.GetIndex(kto) or -1)
        busy[nomer] = true
        if #vseforzhi >= 2 and state.arcChaser == nil then state.arcChaser = nomer end
        local cel
        if nomer == state.arcChaser then
            cel = Vector(tochkaigroya.x + sx * 150, tochkaigroya.y + sy * 150, tochkaigroya.z)
        else
            cel = Vector(tochkaigroya.x - sx * 150, tochkaigroya.y - sy * 150, tochkaigroya.z)
        end
        utilities.keepMove(kto, cel, "eskort_" .. nomer, now, 0.15)
    end
    return false
end

function script.OnParticleCreate(data)
    utilities.catchSpark(data)
end

function script.OnParticleUpdate(data)
    utilities.trackSpark(data)
end

function script.OnParticleUpdateFallback(data)
    utilities.trackSpark(data)
end

function script.OnPrepareUnitOrders(data)
    if state.selfOrder or not data or not data.npc then
        return
    end
    if not ui.darkseer.enabled:Get() then
        return
    end
    if not Entity.IsNPC(data.npc) then
        return
    end

    if utilities.ionShelled(data.npc, Heroes.GetLocal()) then
        return false
    end
end

function script.OnScriptsLoaded()
    local masterChildren = {
        ui.units.forge,
        ui.units.spiderlings,
        ui.units.illusions,
        ui.units.wolves,
        ui.units.boars,
        ui.units.familiars,
        ui.units.bears,
        ui.units.clones,
        ui.units.dominated,
        ui.main.items,
        ui.main.invisible,
        ui.main.minLevel,
        ui.main.health,
        ui.main.maxLevel,
    }
    local itemChildren = {
        ui.items.safe,
        ui.items.manta,
        ui.items.bottle,
    }
    utilities.refreshDisabled = function()
        local master = ui.main.enabled:Get()
        for index = 1, #masterChildren do
            masterChildren[index]:Disabled(not master)
        end
        local itemsOn = master and ui.main.items:Get()
        for index = 1, #itemChildren do
            itemChildren[index]:Disabled(not itemsOn)
        end
    end
    ui.main.enabled:SetCallback(function() utilities.refreshDisabled() end, true)
    ui.main.items:SetCallback(function() utilities.refreshDisabled() end)
    utilities.refreshDisabled()
end

function script.OnUpdate()
    if not ui.main.enabled:Get() then return end
    if not Engine.IsInGame() then return end
    local hero = Heroes.GetLocal()
    if not hero then return end
    local heroIndex = (Entity.GetIndex(hero) or -1)
    if state.playerIndex ~= heroIndex then
        state.player = Players.GetLocal()
        state.playerIndex = heroIndex
    end
    if not state.player then return end
    if not ui.main.invisible:Get() and utilities.invisible(hero) then
        state.sequence = nil
        return
    end
    local now = utilities.now()
    if now - (state.prunedAt or -100) > 2 then
        state.prunedAt = now
        utilities.pruneStamps(now)
    end
    local roster = utilities.rosterOf(hero)
    if not roster.any then return end
    local units = utilities.controlled(hero)
    local controlled = {}
    for index = 1, #units do
        if utilities.distance(units[index], hero) <= 1200 then
            controlled[#controlled + 1] = units[index]
        end
    end
    local isInvoker = string.find(utilities.unitName(hero), "hero_invoker", 1, true) ~= nil
    local lowLevel = NPC.GetCurrentLevel(hero) < ui.main.minLevel:Get()
    local busy = {}
    local nadodox = false
    local escorting = utilities.shellEscort(units, hero, now, busy)
    if escorting then nadodox = true end
    if utilities.updateArc(hero, controlled, units, now, busy) then nadodox = true end
    if not lowLevel then
        if utilities.updateBane(hero, controlled, now, busy) then nadodox = true end
    end
    if lowLevel then
        state.sequence = nil
        return
    end
    if isInvoker then
        utilities.updateSequence(hero, now)
    else
        state.sequence = nil
    end
    if not nadodox then return end
    if not escorting then
        utilities.useItems(hero, now)
    end
    local cooldown = utilities.forgeCooldown(hero)
    if cooldown > 0 then return end
    if state.sequence then return end
    if now - (state.lastSummonAt or -100) < 0.40 then return end
    state.lastSummonAt = now
    if not escorting then
        utilities.summon(hero)
    end
end

return script
