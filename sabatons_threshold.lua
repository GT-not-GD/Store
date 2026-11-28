-- Armlet & Sabatons Auto Toggle v3.2 (automatic low-HP activation).
-- Keep only one copy loaded. Status messages do not depend on Cycle Log.
local SUPPORT_BUILD = "ArmletSabatons-v3.2"
local function supportLog(message)
    if Log and Log.Write then pcall(Log.Write, "[" .. SUPPORT_BUILD .. "] " .. message) end
end
supportLog("LOADED: Armlet & Sabatons Auto Toggle; threshold caps: Armlet 500 HP / Sabatons 600 HP")

local SABATONS = "item_berserkers_sabatons"
local ARMLET = "item_armlet"
local TAB_NAME = "Armlet & Sabatons"
local CONFIG = "sabatons_threshold"
local ITEM_IMAGES = "panorama/images/items/"
local SQUARE_ITEM_IMAGES = "~/items_square/"
local SPELL_IMAGES = "panorama/images/spellicons/"
local SABATONS_IMAGE = ITEM_IMAGES .. "berserkers_sabatons_png.vtex_c"
local TOGGLE_INTERVAL = 0.05
local TOGGLE_COOLDOWN = 0.036
local CYCLE_TIMEOUT = 3.5
local CYCLE_PAUSE = 1.0
local CAST_WAIT = 0.35
local MIN_HP_THRESHOLD = 200
-- Keep the original script's 20 HP per strength conversion.
local HP_PER_STRENGTH = 20
local SABATONS_BONUS_HP = 30 * HP_PER_STRENGTH
local ARMLET_BONUS_HP = 25 * HP_PER_STRENGTH
local MAX_HP_THRESHOLD = SABATONS_BONUS_HP
local TOGGLE_DRAIN = 45
local THREAT_INTERVAL = 0.10
local LOWER_DELAY = 1.1
local RECENT_DAMAGE_WINDOW = 0.75
local PROJECTILE_GRACE = 0.06
local RECOVERY_TIMEOUT = 1.0
local MIN_RECOVERY_TIME = 0.55
local INITIAL_RECOVERY_ESTIMATE = 0.65
local MAX_FORECAST_WINDOW = 1.5
local MIN_PROTECTION_WINDOW = 0.40
local HEALTH_RAMP_GUARD = 0.16
local VIPER_POISON = "viper_poison_attack"
local VIPER_POISON_MODIFIER = "modifier_viper_poison_attack_slow"
local russian = Localizer.Get("Miscellaneous") == "Прочее"

local healing = {
	{ name = "item_magic_stick", menuOrder = 5, charges = true },
	{ name = "item_magic_wand", menuOrder = 4, charges = true },
	{ name = "item_holy_locket", menuOrder = 3, charges = true, selfCast = true },
	{ name = "item_faerie_fire", menuOrder = 6 },
	{ name = "item_famango", menuOrder = 7 },
	{ name = "item_great_famango", menuOrder = 8 },
	{ name = "item_greater_famango", menuOrder = 9 },
	{ name = "item_mekansm", menuOrder = 2 },
	{ name = "item_guardian_greaves", menuOrder = 1 },
	{ name = "item_cheese", menuOrder = 10 },
}

local shields = {
	{ name = "item_pavise", menuOrder = 5, selfCast = true },
	{ name = "item_solar_crest", menuOrder = 4, selfCast = true },
	{ name = "item_glimmer_cape", menuOrder = 1, selfCast = true },
	{ name = "item_crimson_guard", menuOrder = 3 },
	{ name = "item_pipe", menuOrder = 2 },
	{ name = "item_ash_legion_shield", menuOrder = 6 },
}

local beforeCast = {
	{ name = "item_manta" },
	{ name = "item_bottle", icon = "bottle_illusion" },
	{ name = "chaos_knight_phantasm" },
	{ name = "naga_siren_mirror_image" },
	{ name = "phantom_lancer_doppelwalk" },
	{ name = "terrorblade_conjure_image" },
	{ name = "spectre_haunt" },
}

local function itemIcon(name)
	local square = SQUARE_ITEM_IMAGES .. name .. "_png.png"
	local handle = Render.LoadImage(square)
	return handle and handle > 0 and square or ITEM_IMAGES .. name .. "_png.vtex_c"
end

local function makeSelection(group, label, choices)
	local entries, tooltips = {}, {}
	for index, choice in ipairs(choices) do
		local name = choice.name
		local itemName = name:match("^item_(.+)$")
		local path = itemName and itemIcon(choice.icon or itemName) or SPELL_IMAGES .. name .. "_png.vtex_c"
		entries[choice.menuOrder or index] = { name, path, true }
		tooltips[name] = itemName and GameLocalizer.FindItem(name) or GameLocalizer.FindAbility(name)
	end
	local widget = group:MultiSelect(label, entries, true)
	widget:UpdateToolTips(tooltips)
	return widget
end

local ui = {}
do
	local group = Menu.Create("Miscellaneous", "In Game", TAB_NAME, "Main", "Auto Toggle Controls")
	local main = group:Parent()
	main:Parent():Image(SABATONS_IMAGE)
	main:Image(SABATONS_IMAGE)
	ui.enabled = group:Switch("Enable Auto Toggle", true, "\u{f00c}")
	ui.enabled:ToolTip("Automatically cycles an already-active Armlet or Sabatons off and back on at low HP, subject to safety checks. Activate the item manually, or enable Auto Enable Above 45 Incoming DPS. Selected pre-cast actions may also enable it. If both items are found in the usable inventory, Sabatons takes priority. This is not a guarantee of survival.")
	ui.dpsEnable = group:Switch("Auto Enable Above 45 Incoming DPS", true, "\u{f071}")
	ui.dpsEnable:ToolTip("When the item is OFF, attempt to enable it if estimated incoming damage per second exceeds its configured 45 HP/s drain. Does not require low HP or a previous hit. Uses potential nearby attacks, incoming projectiles and supported ongoing damage, not past damage alone. Estimates can be wrong. Does not auto-disable the item when danger ends. One opening attempt per continuous danger episode; re-arms at 45 DPS or below.")
	ui.indicator = group:Switch("Show Status Indicator", true, "\u{f2d0}")
	ui.threshold = group:Slider("Toggle HP Threshold", MIN_HP_THRESHOLD, MAX_HP_THRESHOLD, 300, "%d HP")
	if ui.threshold:Get() < MIN_HP_THRESHOLD then
		ui.threshold:Set(MIN_HP_THRESHOLD)
	end
	ui.threshold:Icon("\u{f21e}")
	ui.threshold:ToolTip("Current HP at or below this value permits an off/on cycle, subject to safety checks. Armlet cap: 500 HP; Sabatons cap: 600 HP. These are upper limits, not fixed trigger values. The slider range remains 200-600. Adaptive Threshold calculates the current trigger automatically.")
	ui.healing = makeSelection(group, "Healing Items for Toggle Cycles", healing)
	ui.healing:Icon("\u{f004}")
	ui.shields = makeSelection(group, "Shield Items for Toggle Cycles", shields)
	ui.shields:Icon("\u{f132}")
	ui.beforeCast = makeSelection(group, "Enable Item Before Selected Casts", beforeCast)
	ui.beforeCast:Icon("\u{f890}")
	ui.cancelAttack = group:Switch("Cancel Attack for Toggle Cycle", true, itemIcon("blade_mail"))

	local thresholdGroup = Menu.Create("Miscellaneous", "In Game", TAB_NAME, "Auto Threshold", "Toggle Threshold Settings")
	thresholdGroup:Parent():Icon("\u{f021}")
	ui.autoThreshold = thresholdGroup:Switch("Adaptive Threshold", true, "\u{f021}")
	ui.margin = thresholdGroup:Slider("Extra Damage Buffer", 0, 200, 60, "%d HP")
	ui.margin:ToolTip("Extra HP added to the estimated threat when calculating the adaptive toggle threshold, subject to the current item's threshold cap.")
	ui.radius = thresholdGroup:Slider("Threat Search Radius", 300, 2000, 1200)
	local overlay = Menu.Create("Miscellaneous", "In Game", TAB_NAME, "Auto Threshold", "Status & Notifications")
	ui.survival = overlay:Switch("Survival Chance", true, "\u{f21e}")
	ui.notices = overlay:Switch("Threshold Change Notifications", true, "\u{f0f3}")
	local noticeOptions = ui.notices:Gear("Threshold Notification Settings")
	ui.noticeSeconds = noticeOptions:Slider("Notification Duration", 1.0, 5.0, 2.5, "%.1f s")
	local pillOptions = ui.indicator:Gear("Status Indicator Appearance")
	ui.pillScale = pillOptions:Slider("Indicator Scale", 80, 160, 100, "%d%%")
	ui.pillBlur = pillOptions:Switch("Blur Indicator Background", true)
	ui.pillCompact = pillOptions:Switch("Compact Indicator", true)
	ui.trace = overlay:Switch("Toggle Cycle Log", true, "\u{f15c}")

	if russian then
		ui.autoThreshold:ForceLocalization("Adaptive Threshold")
		ui.autoThreshold:ToolTip("Automatically adjusts the toggle threshold based on estimated threats and the extra damage buffer. The HP slider shows the current calculated threshold. Turn this off to choose a manual threshold. Armlet is capped at 500 HP; Sabatons at 600 HP.")
		ui.margin:ForceLocalization("Extra Damage Buffer")
		ui.radius:ForceLocalization("Threat Search Radius")
		ui.survival:ForceLocalization("Survival Chance")
		ui.survival:ToolTip("Estimate based on predicted damage, HP, and toggle timing.")
		ui.notices:ForceLocalization("Threshold Change Notifications")
		ui.noticeSeconds:ForceLocalization("Notification Duration")
		ui.pillScale:ForceLocalization("Indicator Scale")
		ui.pillBlur:ForceLocalization("Blur Indicator Background")
		ui.pillCompact:ForceLocalization("Compact Indicator")
		ui.trace:ForceLocalization("Toggle Cycle Log")
		ui.healing:ForceLocalization("Healing Items for Toggle Cycles")
		ui.beforeCast:ForceLocalization("Enable Item Before Selected Casts")
	else
		ui.autoThreshold:ToolTip("Automatically adjusts the toggle threshold based on estimated threats and the extra damage buffer. The HP slider shows the current calculated threshold. Turn this off to choose a manual threshold. Armlet is capped at 500 HP; Sabatons at 600 HP.")
	end
end

local orderType = Enum.UnitOrder
local castOrders = {
	[orderType.DOTA_UNIT_ORDER_CAST_NO_TARGET] = true,
	[orderType.DOTA_UNIT_ORDER_CAST_TARGET] = true,
	[orderType.DOTA_UNIT_ORDER_CAST_POSITION] = true,
}
local preCastNames = {}
for _, choice in ipairs(beforeCast) do
	preCastNames[choice.name] = true
end

local manualThreshold = Config.ReadInt(CONFIG, "manual_hp_threshold", 0)
if manualThreshold < MIN_HP_THRESHOLD or manualThreshold > MAX_HP_THRESHOLD then
	manualThreshold = math.max(MIN_HP_THRESHOLD, math.min(MAX_HP_THRESHOLD, ui.threshold:Get()))
	Config.WriteInt(CONFIG, "manual_hp_threshold", manualThreshold)
end

local state
local syncingThresholdSlider = false

local function thresholdLimit()
	if state and state.item and Ability.GetName(state.item) == ARMLET then
		return ARMLET_BONUS_HP
	end
	return MAX_HP_THRESHOLD
end

local function clampThreshold(value)
	return math.max(MIN_HP_THRESHOLD, math.min(thresholdLimit(), value))
end

local function syncThresholdSlider()
	local value = clampThreshold(ui.autoThreshold:Get() and state.autoThreshold or manualThreshold)
	if ui.threshold:Get() ~= value then
		syncingThresholdSlider = true
		ui.threshold:Set(value)
		syncingThresholdSlider = false
	end
end

local function reset()
	state = {
		nextCycleAt = 0,
		nextScanAt = 0,
		autoThreshold = MIN_HP_THRESHOLD,
		commandWindow = 0.2,
		retryInterval = 0.2,
		protectionWindow = MIN_PROTECTION_WINDOW,
		roundTrip = 0,
		projectiles = {},
		attackCadence = {},
		recentDamage = 0,
		recentUntil = 0,
		poisonStacks = 0,
		poisonDps = 0,
		estimatedDamage = 0,
		recoveryEstimate = INITIAL_RECOVERY_ESTIMATE,
		forecastWindow = 0,
		healthLosses = {},
		viewClock = 0,
	}
	syncThresholdSlider()
end
reset()

ui.threshold:SetCallback(function()
	if syncingThresholdSlider then return end
	if ui.autoThreshold:Get() then
		syncThresholdSlider()
		return
	end
	local value = clampThreshold(ui.threshold:Get())
	if value ~= manualThreshold then
		manualThreshold = value
		Config.WriteInt(CONFIG, "manual_hp_threshold", manualThreshold)
	end
	syncThresholdSlider()
end)

ui.autoThreshold:SetCallback(function()
	ui.threshold:Disabled(ui.autoThreshold:Get())
	syncThresholdSlider()
end, true)

local function isEnabled()
	return ui.enabled:Get()
end

local function threshold()
	if ui.autoThreshold:Get() then
		return clampThreshold(state.autoThreshold)
	end
	return clampThreshold(manualThreshold)
end

local function trace(event, now, hp)
	if not ui.trace:Get() then return end
	Log.Write(("[ArmletSabatons] t=%.2f %s hp=%d threshold=%d forecast=%d near=%d shots=%d recent=%d poison_dps=%d stacks=%d window=%.2f guard=%.2f next_impact=%.2f projected_attack=%s hurt_events=%d")
		:format(now, event, math.floor(hp), threshold(), math.ceil(state.estimatedDamage),
			math.ceil(state.nearbyDamage or 0), math.ceil(state.shotDamage or 0), math.ceil(state.observedDamage or 0),
			math.ceil(state.poisonDps), state.poisonStacks, state.forecastWindow, state.protectionWindow,
			state.nextImpact and state.nextImpact - now or -1, state.nextImpactProjected and "yes" or "no", state.hurtEvents or 0))
end

local function localToggleItem()
	local hero = Heroes.GetLocal()
	if hero and Entity.IsAlive(hero) then
		-- Prefer the upgraded item; use Armlet if Sabatons is not present.
		local item = NPC.GetItem(hero, SABATONS, true) or NPC.GetItem(hero, ARMLET, true)
		return hero, item
	end
end

local function track(hero, item, now)
	if state.hero ~= hero or state.item ~= item or (state.now and now < state.now) then
		reset()
		state.hero, state.item = hero, item
		syncThresholdSlider()
	end
	state.now = now
end

local function canUseItems(hero)
	return not NPC.IsStunned(hero)
		and not NPC.HasState(hero, Enum.ModifierState.MODIFIER_STATE_MUTED)
		and not NPC.HasState(hero, Enum.ModifierState.MODIFIER_STATE_OUT_OF_GAME)
end

local function canCast(hero, item)
	return Item.IsItemEnabled(item) and Ability.IsCastable(item, NPC.GetMana(hero))
end

local function spellDamage(hero, ability, physical)
	local damage = math.max(0, Ability.GetDamage(ability))
	local damageType = Ability.GetDamageType(ability)
	if damageType == Enum.DamageTypes.DAMAGE_TYPE_PHYSICAL then
		return damage * physical
	end
	if damageType == Enum.DamageTypes.DAMAGE_TYPE_MAGICAL then
		return damage * NPC.GetMagicalArmorDamageMultiplier(hero)
	end
	return damage
end

local function nearbyThreat(hero, now, window)
	local physical = NPC.GetArmorDamageMultiplier(hero)
	local attacks, strongestAttack, strongestCast, pendingPoison = 0, 0, 0, 0
	local enemies = Entity.GetUnitsInRadius(hero, ui.radius:Get(), Enum.TeamType.TEAM_ENEMY, false, true)
	for _, enemy in ipairs(enemies) do
		if Entity.IsAlive(enemy) and not NPC.IsStunned(enemy) then
			local attackRange = NPC.GetAttackRange(enemy) + NPC.GetAttackRangeBonus(enemy) + 80
			if not NPC.HasState(enemy, Enum.ModifierState.MODIFIER_STATE_DISARMED)
				and NPC.IsEntityInRange(enemy, hero, attackRange) then
				local hits = math.max(1, math.min(6, math.ceil(window * NPC.GetAttacksPerSecond(enemy))))
				local damage = NPC.GetTrueMaximumDamage(enemy) * physical * hits
				attacks = attacks + damage
				strongestAttack = math.max(strongestAttack, damage)
				if NPC.GetUnitName(enemy) == "npc_dota_hero_viper" then
					local poison = NPC.GetAbility(enemy, VIPER_POISON)
					local last = state.lastViperProjectile
					if poison and (Ability.GetAutoCastState(poison) or (last and last.source == enemy and now - last.time <= 1.3)) then
						local maxStacks = NPC.HasShard(enemy) and 8 or 6
						local added = math.max(0, math.min(hits, maxStacks - state.poisonStacks))
						pendingPoison = math.max(pendingPoison, added * 4 * Ability.GetLevel(poison)
							* NPC.GetMagicalArmorDamageMultiplier(hero))
					end
				end
			end
			if NPC.IsHero(enemy) then
				for slot = 0, 7 do
					local ability = NPC.GetAbilityByIndex(enemy, slot)
					if ability and Ability.IsInAbilityPhase(ability) then
						strongestCast = math.max(strongestCast, spellDamage(hero, ability, physical))
					end
				end
			end
		end
	end
	return math.max(strongestAttack + 0.35 * (attacks - strongestAttack), strongestCast), pendingPoison
end

local function projectilesDue(now, horizon)
	local damage, due = 0, false
	local firstTime, firstDamage
	for key, shot in pairs(state.projectiles) do
		if now > shot.impactAt + PROJECTILE_GRACE then
			state.projectiles[key] = nil
		elseif shot.impactAt <= now + horizon then
			damage = damage + shot.damage
			due = true
			if not firstTime or shot.impactAt < firstTime then
				firstTime, firstDamage = shot.impactAt, shot.damage
			end
		end
	end
	return damage, due, firstTime, firstDamage
end

local function observePoison(hero, now)
	local poison = NPC.GetModifier(hero, VIPER_POISON_MODIFIER)
	if not poison then
		state.poisonStacks, state.poisonDps, state.poisonEnds = 0, 0, nil
		state.lastPoisonTick, state.nextPoisonTick = nil, nil
		state.poisonApplication = nil
		return
	end

	local ability = Modifier.GetAbility(poison)
	local level = ability and Ability.GetLevel(ability) or 4
	local caster = Modifier.GetCaster(poison)
	local talent = caster and Entity.IsEntity(caster) and NPC.GetAbility(caster, "special_bonus_unique_viper_7")
	local perStack = 4 * math.max(1, math.min(level, 4))
	if talent and Ability.GetLevel(talent) > 0 then perStack = perStack * 1.15 end
	state.poisonStacks = math.max(1, Modifier.GetStackCount(poison))
	state.poisonDps = perStack * state.poisonStacks * NPC.GetMagicalArmorDamageMultiplier(hero)
	local expiry = Modifier.GetDieTime(poison)
	state.poisonEnds = expiry > now and expiry or nil
end

local function upcomingDamage(now)
	local horizon = state.protectionWindow
	local damage, due, firstTime, firstDamage = projectilesDue(now, horizon)
	local projected = false
	local tick = state.nextPoisonTick
	if state.poisonDps > 0 and tick and tick >= now - PROJECTILE_GRACE and tick <= now + horizon
		and (not state.poisonEnds or tick <= state.poisonEnds) then
		damage, due = damage + state.poisonDps, true
		if not firstTime or tick < firstTime then firstTime, firstDamage = tick, state.poisonDps end
	end
	for source, cadence in pairs(state.attackCadence) do
		if now > cadence.launchAt + cadence.interval + 0.16 or not Entity.IsEntity(source) or not Entity.IsAlive(source) then
			state.attackCadence[source] = nil
		elseif cadence.confirmed or NPC.IsAttacking(source) then
			local impactAt = cadence.launchAt + cadence.interval + cadence.travel
			if impactAt >= now - PROJECTILE_GRACE and impactAt <= now + horizon
				and NPC.IsEntityInRange(source, state.hero, cadence.range) then
				damage, due = damage + cadence.damage, true
				if not firstTime or impactAt < firstTime then
					firstTime, firstDamage, projected = impactAt, cadence.damage, true
				end
			end
		end
	end
	return damage, due, firstTime, firstDamage, projected
end

local function recordDamage(amount, now)
	if now >= state.recentUntil then state.recentDamage = 0 end
	state.recentDamage = math.max(amount, state.recentDamage)
	state.recentUntil = now + RECENT_DAMAGE_WINDOW
	state.nextScanAt = math.min(now, state.nextScanAt)
end

local function recordPoisonTick(now)
	local previous = state.lastPoisonTick
	local interval = previous and now - previous
	state.nextPoisonTick = interval and interval >= 0.8 and interval <= 1.2 and now + interval or nil
	state.lastPoisonTick = now
end

local function identifyDamageFromHealth(loss, now)
	local last = state.lastImpact
	if last and now - last.time < TOGGLE_COOLDOWN then return end

	local selected, closest
	for key, shot in pairs(state.projectiles) do
		local delay = math.abs(shot.impactAt - now)
		if shot.attack and shot.damage > 0 and delay <= math.max(0.12, state.commandWindow * 0.5)
			and math.abs(loss - shot.damage) <= math.max(12, shot.damage * 0.35)
			and (not closest or delay < closest) then
			selected, closest = key, delay
		end
	end

	if selected and (not state.nextPoisonTick or math.abs(state.nextPoisonTick - now) > 0.08) then
		state.lastImpact = { source = state.projectiles[selected].source, time = now }
		state.projectiles[selected] = nil
	elseif not selected and state.poisonDps > 0 and math.abs(loss - state.poisonDps) <= math.max(8, state.poisonDps * 0.25)
		and (not state.lastPoisonTick or now - state.lastPoisonTick > 0.3) then
		recordPoisonTick(now)
	end
end

local function incomingDpsEstimate(nearbyDamage, shotDamage, poisonDps, pendingPoison, window, poisonRemaining)
	local horizon = math.max(0.1, window)
	local poisonTime = horizon
	if poisonRemaining then poisonTime = math.max(0, math.min(horizon, poisonRemaining)) end
	local damage = math.max(0, nearbyDamage, shotDamage)
		+ math.max(0, poisonDps) * poisonTime + math.max(0, pendingPoison)
	return damage / horizon
end

local function observe(hero, active, now, health, maxHealth)
	local previous = state.healthSample
	state.healthSample = { time = now, health = health, maximum = maxHealth, active = active }
	if active and previous and previous.active and previous.maximum == maxHealth and not state.cycle and not state.recovery then
		local elapsed = now - previous.time
		local loss = previous.health - health - TOGGLE_DRAIN * elapsed
		if elapsed > 0 and elapsed <= 0.3 and loss >= 6 then
			recordDamage(loss, now)
			state.healthLosses[#state.healthLosses + 1] = { time = now, damage = loss }
			identifyDamageFromHealth(loss, now)
		end
	end

	if now < state.nextScanAt then return end
	state.nextScanAt = now + THREAT_INTERVAL
	local outgoing = math.max(0, NetChannel.GetAvgLatency(Enum.Flow.FLOW_OUTGOING))
	local incoming = math.max(0, NetChannel.GetAvgLatency(Enum.Flow.FLOW_INCOMING))
	local scheduling = math.min(0.1, GlobalVars.GetAbsFrameTime()) + GlobalVars.GetIntervalPerTick()
	state.roundTrip = outgoing + incoming
	state.commandWindow = 2 * outgoing + incoming + 2 * scheduling + TOGGLE_COOLDOWN
	state.retryInterval = math.max(0.10, state.roundTrip + 2 * scheduling + TOGGLE_COOLDOWN)
	state.protectionWindow = math.max(MIN_PROTECTION_WINDOW, state.commandWindow + state.retryInterval + HEALTH_RAMP_GUARD)

	observePoison(hero, now)
	state.forecastWindow = math.min(MAX_FORECAST_WINDOW, state.commandWindow + state.recoveryEstimate + 0.1)
	local shotDamage = projectilesDue(now, state.forecastWindow)
	local nearbyDamage, pendingPoison = nearbyThreat(hero, now, state.forecastWindow)
	local observedDamage = 0
	while #state.healthLosses > 0 and state.healthLosses[1].time < now - MAX_FORECAST_WINDOW do
		table.remove(state.healthLosses, 1)
	end
	for _, loss in ipairs(state.healthLosses) do
		if now - loss.time <= state.forecastWindow then observedDamage = observedDamage + loss.damage end
	end
	if now < state.recentUntil then observedDamage = math.max(observedDamage, state.recentDamage) end
	local poisonWindow = math.max(1, state.forecastWindow)
	if state.poisonEnds then poisonWindow = math.min(poisonWindow, state.poisonEnds - now) end
	local poisonDamage = state.poisonDps * poisonWindow
	local threat = math.max(observedDamage, math.max(nearbyDamage, shotDamage) + poisonDamage + pendingPoison)
	state.nearbyDamage, state.shotDamage, state.observedDamage = nearbyDamage, shotDamage, observedDamage
	state.pendingPoison = pendingPoison
	state.estimatedDamage = threat
	state.incomingDps = incomingDpsEstimate(nearbyDamage, shotDamage, state.poisonDps,
		pendingPoison, state.forecastWindow, state.poisonEnds and state.poisonEnds - now)
	if not ui.autoThreshold:Get() then return end
	local target = math.ceil((threat + state.poisonDps + ui.margin:Get()) / 10) * 10
	target = clampThreshold(target)
	if target >= state.autoThreshold or (state.lowerAt and now >= state.lowerAt) then
		local changed = target ~= state.autoThreshold
		state.autoThreshold = target
		state.lowerAt = nil
		if changed then syncThresholdSlider() end
		if changed and (not state.lastThresholdLog or now - state.lastThresholdLog >= 0.25) then
			trace("threshold", now, health)
			state.lastThresholdLog = now
		end
	elseif not state.lowerAt then
		state.lowerAt = now + LOWER_DELAY
	end
end

local function canStartCycle(now, health)
	if health > threshold() then
		state.nextImpact, state.nextImpactDamage, state.nextImpactProjected = nil, nil, false
		return false
	end
	local _, due, firstTime, firstDamage, projected = upcomingDamage(now)
	state.nextImpact, state.nextImpactDamage = firstTime, firstDamage
	state.nextImpactProjected = projected
	return not due or firstDamage >= health
end

local function castSelected(hero, choices, selection)
	for _, choice in ipairs(choices) do
		if selection:Get(choice.name) then
			local item = NPC.GetItem(hero, choice.name, true)
			if item and canCast(hero, item) and (not choice.charges or Item.GetCurrentCharges(item) > 0) then
				if choice.selfCast then
					Ability.CastTarget(item, hero)
				else
					Ability.CastNoTarget(item)
				end
				return true
			end
		end
	end
	return false
end

local function emergencySupport(hero, health, now)
	if state.poisonDps + (state.pendingPoison or 0) <= 0 or health > threshold() or now < (state.nextSupportAt or 0) then return false end
	local damage, due = upcomingDamage(now)
	if not due or math.max(damage, state.estimatedDamage) < health or not canUseItems(hero) then return false end
	if castSelected(hero, healing, ui.healing) or castSelected(hero, shields, ui.shields) then
		state.nextSupportAt = now + 0.45
		trace("emergency_support", now, health)
		return true
	end
	return false
end

local function updateNotice()
	if not ui.notices:Get() then
		state.lastDisplayedThreshold, state.notice = nil, nil
		return
	end
	local current = threshold()
	local previous = state.lastDisplayedThreshold
	if previous and current ~= previous then
		state.notice = {
			value = current,
			glyph = current > previous and "\u{f062}" or "\u{f063}",
			expires = state.viewClock + ui.noticeSeconds:Get(),
		}
	end
	state.lastDisplayedThreshold = current
end

local function finishCycle(now)
	state.cycle = nil
	state.nextCycleAt = now + CYCLE_PAUSE
end

local function updateCycle(hero, item, active, enabled, now, health, maxHealth)
	local cycle = state.cycle
	if active and cycle.offSeenAt then
		trace(cycle.onAttempts > 0 and "on_confirmed" or "on_observed_without_order", now, health)
		finishCycle(now)
		state.nextCycleAt = now + TOGGLE_INTERVAL
		state.recovery = { targetHealth = cycle.maxHealth, started = now, deadline = now + RECOVERY_TIMEOUT }
		if enabled and not state.pending and canUseItems(hero) and health < maxHealth then
			castSelected(hero, healing, ui.healing)
		end
		return
	end
	if now >= cycle.deadline and (active or not cycle.offSent or cycle.onAttempts >= 3) then
		trace("cycle_timeout", now, health)
		finishCycle(now)
		return
	end

	if not cycle.offSent then
		if not enabled or not active or health > threshold() then
			state.cycle = nil
			return
		end
		if not canStartCycle(now, health) then return end
	end

	if not cycle.offSent then
		if now < cycle.nextOrderAt or not canUseItems(hero) or not canCast(hero, item) then return end
		if not cycle.shieldTried then
			cycle.shieldTried = true
			if castSelected(hero, shields, ui.shields) then
				cycle.nextOrderAt = now + TOGGLE_INTERVAL
				return
			end
		end
		cycle.offSent = true
		cycle.maxHealth = maxHealth
		cycle.nextOrderAt = now + TOGGLE_COOLDOWN
		Ability.Toggle(item, false, false, true)
		trace("off_sent", now, health)
	elseif not active and cycle.onAttempts < 3 then
		if not cycle.offSeenAt then
			cycle.offSeenAt = now
			trace("off_confirmed", now, health)
		end
		if now < cycle.nextOrderAt then return end
		local blocked
		if not canUseItems(hero) then
			blocked = "on_wait_control"
		elseif not canCast(hero, item) then
			blocked = "on_wait_item"
		elseif now - cycle.offSeenAt + state.roundTrip < TOGGLE_COOLDOWN then
			blocked = "on_wait_toggle_lock"
		end
		if blocked then
			if blocked ~= cycle.blocked then trace(blocked, now, health) end
			cycle.blocked = blocked
			return
		end
		cycle.blocked = nil
		cycle.onAttempts = cycle.onAttempts + 1
		cycle.nextOrderAt = now + state.retryInterval
		cycle.deadline = math.max(cycle.deadline, cycle.nextOrderAt)
		Ability.Toggle(item, false, false, true)
		trace("on_sent_" .. cycle.onAttempts, now, health)
	end
end

local function replayCast(hero)
	local pending = state.pending
	state.pending = nil
	local order = pending.order
	if not Entity.IsEntity(order.ability) or Ability.GetOwner(order.ability) ~= hero then
		return
	end
	if order.target and not Entity.IsEntity(order.target) then
		return
	end
	Player.PrepareUnitOrders(
		order.player, order.order, order.target, order.position, order.ability,
		Enum.PlayerOrderIssuer.DOTA_ORDER_ISSUER_PASSED_UNIT_ONLY, hero, order.queue, order.showEffects
	)
end

local function acknowledgeProjectile(source, ability, poisonAttack, now)
	local last = state.lastImpact
	if last and last.source == source and now - last.time < TOGGLE_COOLDOWN then return end
	local selected, earliest
	for key, shot in pairs(state.projectiles) do
		local matches = poisonAttack and shot.poisonAttack
			or (not poisonAttack and (shot.ability == ability or (shot.attack and not ability)))
		if shot.source == source and matches
			and math.abs(shot.impactAt - now) <= math.max(0.24, state.commandWindow)
			and (not earliest or shot.impactAt < earliest) then
			selected, earliest = key, shot.impactAt
		end
	end
	if selected then
		state.projectiles[selected] = nil
		state.lastImpact = { source = source, time = now }
	end
end

-- Opening an OFF item is separate from the normal OFF/ON cycle.
-- Send only one toggle per request; blindly retrying a delayed toggle could turn it OFF.
local function emergencyAutoEnable(hero, item, active, enabled, now, health, maxHealth)
	local danger = (state.incomingDps or 0) > TOGGLE_DRAIN
	if not danger then state.forecastOpeningConsumed = nil end
	local pending = state.emergencyOpening
	if pending then
		if active then
			state.emergencyOpening = nil
			state.recovery = {
				targetHealth = pending.maxHealth + thresholdLimit(),
				started = now,
				deadline = now + RECOVERY_TIMEOUT,
			}
			state.nextCycleAt = math.max(state.nextCycleAt, now + MIN_RECOVERY_TIME)
			trace("auto_enable_confirmed_dps", now, health)
		elseif not enabled or not ui.dpsEnable:Get() or now >= pending.deadline then
			state.emergencyOpening = nil
			trace(enabled and ui.dpsEnable:Get() and "auto_enable_timeout" or "auto_enable_cancelled", now, health)
		end
		return true
	end
	if active then
		-- Preserve manual OFF control during a continuing danger episode.
		if danger then state.forecastOpeningConsumed = true end
		return false
	end
	if not enabled or not ui.dpsEnable:Get() or not danger or state.forecastOpeningConsumed
		or health <= 0 or state.cycle or state.recovery or state.pending
		or not canUseItems(hero) or not canCast(hero, item) then
		return false
	end
	state.forecastOpeningConsumed = true
	state.emergencyOpening = { maxHealth = maxHealth, deadline = now + 1.5 }
	Ability.Toggle(item, false, false, true)
	trace("auto_enable_sent_dps", now, health)
	return true
end

local supportNextReport = 0
local function reportSupport(hero, item, detail)
    local clock = os.clock()
    if clock < supportNextReport then return end
    supportNextReport = clock + 3
    if not hero or not item then
        supportLog("STATUS: No living local hero, or no supported item found in the usable inventory. Keep Armlet or Sabatons in the main inventory.")
        return
    end
    supportLog(("STATUS item=%s hp=%s forecast=%s incoming_dps=%s threshold=%s limit=%s master=%s enabled=%s active=%s can_use=%s can_cast=%s cycle=%s recovery=%s pending=%s paused=%s stage=%s")
        :format(tostring(Ability.GetName(item)), tostring(Entity.GetHealth(hero)), tostring(state.estimatedDamage or 0), tostring(math.floor((state.incomingDps or 0) * 10 + 0.5) / 10),
            tostring(threshold()), tostring(thresholdLimit()), tostring(ui.enabled:Get()),
            tostring(isEnabled()), tostring(Ability.GetToggleState(item)),
            tostring(canUseItems(hero)), tostring(canCast(hero, item)),
            tostring(state.cycle ~= nil), tostring(state.recovery ~= nil),
            tostring(state.pending ~= nil), tostring(GameRules.IsPaused()), detail or "update"))
end

local script = {}

function script.OnUpdate()
	local hero, item = localToggleItem()
	if not item then
		reportSupport(hero, item, "lookup")
		if state.item then
			local formerHero = Heroes.GetLocal()
			local death = formerHero and not Entity.IsAlive(formerHero)
			trace(death and "hero_died" or "item_lost", GameRules.GetGameTime(),
				death and 0 or (state.healthSample and state.healthSample.health or 0))
			reset()
		end
		return
	end

	local now = GameRules.GetGameTime()
	track(hero, item, now)
	reportSupport(hero, item, "update")
	if GameRules.IsPaused() then return end

	local enabled = isEnabled()
	local active = Ability.GetToggleState(item)
	local health, maxHealth = Entity.GetHealth(hero), Entity.GetMaxHealth(hero)
	if state.recovery then
		local elapsed = now - state.recovery.started
		if elapsed >= MIN_RECOVERY_TIME and maxHealth >= state.recovery.targetHealth - 1 then
			local measured = elapsed
			state.recoveryEstimate = 0.7 * state.recoveryEstimate + 0.3 * measured
			trace("recovered", now, health)
			state.recovery = nil
		elseif now >= state.recovery.deadline then
			trace("recovery_timeout", now, health)
			state.recovery = nil
		end
	end
	observe(hero, active, now, health, maxHealth)
	if enabled then updateNotice() else state.lastDisplayedThreshold, state.notice = nil, nil end
	if emergencyAutoEnable(hero, item, active, enabled, now, health, maxHealth) then return end
	if state.pending and (not state.cycle or not state.cycle.offSent)
		and (active or now >= state.pending.deadline or not enabled) then
		replayCast(hero)
		return
	end

	if state.cycle then
		updateCycle(hero, item, active, enabled, now, health, maxHealth)
		return
	end

	if enabled and active and not state.pending and emergencySupport(hero, health, now) then return end
	local startAllowed = canStartCycle(now, health)
	local waiting = enabled and active and health <= threshold() and not startAllowed
	if waiting and not state.waiting then trace("waiting_impact", now, health) end
	state.waiting = waiting
	if state.pending or state.recovery or not enabled or not active or now < state.nextCycleAt or not startAllowed
		or not canUseItems(hero) or not canCast(hero, item) then
		return
	end

	state.cycle = { deadline = now + CYCLE_TIMEOUT, nextOrderAt = now, onAttempts = 0 }
	if ui.cancelAttack:Get() and state.estimatedDamage < health and NPC.IsAttacking(hero) then
		local player = Players.GetLocal()
		if player then
			Player.HoldPosition(player, hero)
			state.cycle.nextOrderAt = now + TOGGLE_INTERVAL
			return
		end
	end
	updateCycle(hero, item, active, enabled, now, health, maxHealth)
end

local function rememberAttack(source, now, travel, damage)
	local attacksPerSecond = NPC.GetAttacksPerSecond(source)
	if attacksPerSecond <= 0 then return end
	local interval = 1 / attacksPerSecond
	local previous = state.attackCadence[source]
	local elapsed = previous and now - previous.launchAt
	if elapsed and elapsed < TOGGLE_COOLDOWN then return end
	local confirmed = elapsed and elapsed >= interval * 0.65 and elapsed <= interval * 1.55
	if confirmed then interval = (interval + elapsed) / 2 end
	state.attackCadence[source] = {
		launchAt = now,
		interval = interval,
		travel = travel,
		damage = damage,
		confirmed = confirmed,
		range = NPC.GetAttackRange(source) + NPC.GetAttackRangeBonus(source) + 80,
	}
end

function script.OnProjectile(projectile)
	local hero, item = localToggleItem()
	local source = projectile.source
	if not item or projectile.target ~= hero or not source or not projectile.moveSpeed or projectile.moveSpeed <= 0
		or Entity.IsSameTeam(source, hero) then
		return
	end
	local now = GameRules.GetGameTime()
	track(hero, item, now)
	local physical = NPC.GetArmorDamageMultiplier(hero)
	local isPoisonAttack = projectile.ability and Ability.GetName(projectile.ability) == VIPER_POISON
	local isAttack = projectile.isAttack or isPoisonAttack
	if isPoisonAttack then state.lastViperProjectile = { source = source, time = now } end
	local damage = 0
	if isAttack then
		damage = NPC.GetTrueMaximumDamage(source) * physical
	elseif projectile.ability then
		damage = spellDamage(hero, projectile.ability, physical)
	end
	local distance = Entity.GetAbsOrigin(source):Distance2D(Entity.GetAbsOrigin(hero))
	local travel = distance / projectile.moveSpeed
	if isAttack then rememberAttack(source, now, travel, damage) end
	local key = projectile.handle ~= 0 and projectile.handle or projectile.particleSystemHandle
	local shot = {
		impactAt = now + travel,
		damage = damage,
		source = source,
		ability = projectile.ability,
		attack = isAttack,
		poisonAttack = isPoisonAttack,
	}
	state.projectiles[key and key ~= 0 and key or shot] = shot
	state.nextScanAt = math.min(now, state.nextScanAt)
end

function script.OnEntityHurt(event)
	local hero, item = localToggleItem()
	if not item or event.target ~= hero or not event.source or (event.damage or 0) <= 0 or Entity.IsSameTeam(event.source, hero) then
		return
	end
	local now = GameRules.GetGameTime()
	track(hero, item, now)
	state.hurtEvents = (state.hurtEvents or 0) + 1
	recordDamage(event.damage, now)
	if event.ability and Ability.GetName(event.ability) == VIPER_POISON then
		if not state.lastPoisonTick or now - state.lastPoisonTick > 0.3 then recordPoisonTick(now) end
	else
		acknowledgeProjectile(event.source, event.ability, false, now)
	end
end

local function poisonApplied(entity, modifier)
	if entity ~= state.hero or Modifier.GetName(modifier) ~= VIPER_POISON_MODIFIER then return end
	local stacks = Modifier.GetStackCount(modifier)
	local expiry = Modifier.GetDieTime(modifier)
	local previous = state.poisonApplication
	if not previous or stacks > previous.stacks or expiry > previous.expiry + 0.01 then
		local now = GameRules.GetGameTime()
		local source = Modifier.GetCaster(modifier)
		if source then acknowledgeProjectile(source, nil, true, now) end
		state.nextScanAt = math.min(now, state.nextScanAt)
	end
	state.poisonApplication = { stacks = stacks, expiry = expiry }
end

script.OnModifierCreate = poisonApplied
script.OnModifierUpdate = poisonApplied

function script.OnPrepareUnitOrders(order)
	local hero, item = localToggleItem()
	if not item or order.npc ~= hero or not order.player or order.queue or GameRules.IsPaused() then
		return true
	end

	local now = GameRules.GetGameTime()
	track(hero, item, now)
	local previous = state.pending
	state.pending = nil

	if state.emergencyOpening or not isEnabled() or not castOrders[order.order] or not order.ability or Ability.GetToggleState(item)
		or Ability.GetOwner(order.ability) ~= hero then
		return true
	end
	local name = Ability.GetName(order.ability)
	if not preCastNames[name] or not ui.beforeCast:Get(name) or not canUseItems(hero) or not canCast(hero, item) then
		return true
	end
	if name == "item_bottle" and Bottle.GetRuneType(order.ability) ~= Enum.RuneType.DOTA_RUNE_ILLUSION then
		return true
	end

	local deadline = previous and previous.deadline or now + CAST_WAIT
	if now >= deadline then return true end

	state.pending = {
		deadline = deadline,
		order = {
			player = order.player,
			order = order.order,
			target = order.target,
			position = order.position,
			ability = order.ability,
			queue = order.queue,
			showEffects = order.showEffects,
		},
	}
	if not previous and not state.cycle then
		Ability.Toggle(item, false, false, true)
	end
	return false
end

local fonts = {
	normal = Render.LoadFont("Inter", Enum.FontCreate.FONTFLAG_ANTIALIAS, Enum.FontWeight.NORMAL),
	bold = Render.LoadFont("Inter", Enum.FontCreate.FONTFLAG_ANTIALIAS, Enum.FontWeight.BOLD),
	icon = Render.LoadFont("FontAwesomeEx", Enum.FontCreate.FONTFLAG_ANTIALIAS, 400),
}
local corners = Enum.DrawFlags.RoundCornersAll
local pill = {
	x = Config.ReadFloat(CONFIG, "pill_x", 0.5),
	y = Config.ReadFloat(CONFIG, "pill_y", 0.09),
	alpha = 0,
	contentAlpha = 1,
	background = 184,
	mode = "status",
}
local colors = {
	accent = { 239, 59, 59 },
	normal = { 245, 245, 245 },
	label = { 175, 175, 175 },
	good = { 111, 214, 111 },
	mid = { 236, 190, 84 },
	bad = { 232, 98, 90 },
}

local function rgba(rgb, alpha)
	return Color(rgb[1], rgb[2], rgb[3], math.floor(alpha + 0.5))
end

local function survivalChance(hero)
	if not hero then return 0 end
	local health = Entity.GetHealth(hero)
	if health <= 0 then return 0 end
	local budget = math.min(health, threshold())
	if state.nextImpact and state.nextImpact >= state.now - PROJECTILE_GRACE and state.nextImpactDamage >= budget then
		return 0
	end
	local damage = state.estimatedDamage
	if damage <= 0 then return 100 end
	local ratio = damage / math.max(1, budget)
	local base = 100 / (1 + math.exp(11 * (ratio - 1)))
	local timing = math.max(0.3, math.min(1, 1 - (state.commandWindow - 0.15) * 1.2))
	return math.max(1, math.floor(base * timing + 0.5))
end

local function pillParts(compact, displayedChance, chance)
	if pill.mode == "notice" and pill.notice then
		local parts = { { font = fonts.icon, text = pill.notice.glyph, color = colors.accent, gap = 8 } }
		if not compact then
			parts[#parts + 1] = {
				font = fonts.normal,
				text = russian and "Toggle threshold set to" or "Toggle threshold set to",
				color = colors.label,
				gap = 5,
			}
		end
		parts[#parts + 1] = { font = fonts.bold, text = tostring(pill.notice.value), color = colors.normal }
		return parts
	end

	local parts = { { font = fonts.icon, text = "\u{f21e}", color = colors.accent, gap = 8 } }
	if not compact then
		parts[#parts + 1] = { font = fonts.normal, text = russian and "Toggle HP" or "Toggle HP", color = colors.label, gap = 5 }
	end
	parts[#parts + 1] = { font = fonts.bold, text = tostring(threshold()), color = colors.normal, gap = 10 }
	if ui.survival:Get() then
		parts[#parts + 1] = { separator = true, gap = 10 }
		if not compact then
			parts[#parts + 1] = { font = fonts.normal, text = russian and "Survival chance" or "Survival chance", color = colors.label, gap = 5 }
		end
		local color = chance < 25 and colors.bad or chance < 60 and colors.mid or colors.good
		parts[#parts + 1] = { font = fonts.bold, text = ("%d%%"):format(displayedChance), color = color }
		if chance < 25 then
			parts[#parts].gap = 5
			parts[#parts + 1] = { font = fonts.icon, text = chance == 0 and "\u{f54c}" or "\u{f071}", color = color }
		end
	end
	return parts
end

function script.OnDraw()
	local dt = math.max(0, math.min(0.1, GlobalVars.GetAbsFrameTime()))
	state.viewClock = state.viewClock + dt
	local hero, item = localToggleItem()
	local visible = item and isEnabled() and ui.indicator:Get()
	pill.alpha = pill.alpha + ((visible and 1 or 0) - pill.alpha) * (1 - math.exp(-dt * 18))
	if not visible and pill.alpha < 0.01 then
		pill.alpha, pill.width, pill.bounds = 0, nil, nil
		pill.chance = nil
		return
	end

	local notice = state.notice
	local wanted = notice and ui.notices:Get() and state.viewClock < notice.expires and "notice" or "status"
	if wanted == "notice" then pill.notice = notice end
	local modeChanged = wanted ~= pill.mode
	pill.contentAlpha = pill.contentAlpha + ((modeChanged and 0 or 1) - pill.contentAlpha) * (1 - math.exp(-dt * 30))
	if modeChanged and pill.contentAlpha < 0.05 then pill.mode = wanted end

	local primary = Menu.Style("primary")
	if primary then colors.accent = { primary.r, primary.g, primary.b } end
	local targetBackground = pill.mode == "notice" and 220 or 184
	pill.background = pill.background + (targetBackground - pill.background) * (1 - math.exp(-dt * 12))

	local scale = ui.pillScale:Get() / 100
	local height = math.floor(17 * scale + 0.5) * 2
	local chance = survivalChance(hero)
	pill.chance = pill.chance or chance
	pill.chance = pill.chance + (chance - pill.chance) * (1 - math.exp(-dt * 8))
	if math.abs(chance - pill.chance) < 0.5 then pill.chance = chance end
	local parts = pillParts(ui.pillCompact:Get(), math.floor(pill.chance + 0.5), chance)
	local targetWidth = 26 * scale
	for _, part in ipairs(parts) do
		part.size = (part.font == fonts.icon and 14 or 13) * scale
		part.extent = part.separator and Vec2(1, 16 * scale) or Render.TextSize(part.font, part.size, part.text)
		targetWidth = targetWidth + part.extent.x + (part.gap or 0) * scale
	end
	if not pill.width then pill.width = targetWidth end
	pill.width = pill.width + (targetWidth - pill.width) * (1 - math.exp(-dt * 20))

	local screen = Render.ScreenSize()
	if pill.drag then
		local mx, my = Input.GetCursorPos()
		pill.x = math.max(0, math.min(1, (mx - pill.drag.dx) / screen.x))
		pill.y = math.max(0, math.min(1, (my - pill.drag.dy) / screen.y))
	end
	local x = math.max(0, math.min(screen.x - pill.width, screen.x * pill.x - pill.width / 2))
	local y = math.max(0, math.min(screen.y - height, screen.y * pill.y))
	local topLeft, bottomRight = Vec2(x, y), Vec2(x + pill.width, y + height)
	pill.bounds = visible and { x = x, y = y, w = pill.width, h = height } or nil
	local rounding = 6 * scale
	if ui.pillBlur:Get() then Render.Blur(topLeft, bottomRight, 1, pill.alpha * pill.alpha, rounding, corners) end
	Render.FilledRect(topLeft, bottomRight, rgba({ 22, 22, 22 }, pill.alpha * pill.background), rounding, corners)
	Render.Rect(topLeft, bottomRight, rgba({ 38, 38, 38 }, pill.alpha * 255), rounding, corners, 1)
	Render.FilledRect(Vec2(x, y + 8 * scale), Vec2(x + 2.5 * scale, y + height - 8 * scale),
		rgba(colors.accent, pill.alpha * 255), scale, corners)

	local cursor = x + 12 * scale
	local center = y + height / 2
	local opacity = pill.contentAlpha * pill.alpha * 255
	Render.PushClip(topLeft, bottomRight, true)
	for _, part in ipairs(parts) do
		local pos = Vec2(cursor, center - part.extent.y / 2)
		if part.separator then
			Render.FilledRect(pos, Vec2(pos.x + 1, pos.y + part.extent.y), rgba({ 44, 44, 48 }, opacity))
		else
			Render.Text(part.font, part.size, part.text, pos, rgba(part.color, opacity))
		end
		cursor = cursor + part.extent.x + (part.gap or 0) * scale
	end
	Render.PopClip()
end

function script.OnKeyEvent(event)
	if event.key ~= Enum.ButtonCode.KEY_MOUSE1 then return true end
	local bounds = pill.bounds
	if event.event == Enum.EKeyEvent.EKeyEvent_KEY_DOWN and bounds and not Input.IsInputCaptured()
		and Input.IsCursorInRect(bounds.x, bounds.y, bounds.w, bounds.h) then
		local mx, my = Input.GetCursorPos()
		pill.drag = { dx = mx - (bounds.x + bounds.w / 2), dy = my - bounds.y }
		return false
	end
	if event.event == Enum.EKeyEvent.EKeyEvent_KEY_UP and pill.drag then
		pill.drag = nil
		Config.WriteFloat(CONFIG, "pill_x", pill.x)
		Config.WriteFloat(CONFIG, "pill_y", pill.y)
		return false
	end
	return true
end

function script.OnGameEnd()
	reset()
end

return script
