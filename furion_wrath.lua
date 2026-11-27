local NP = {}

local HERO = "npc_dota_hero_furion"
local WRATH = "furion_wrath_of_nature"
local TAG = "furion_wrath"
local GROW_CAP = 16
local PROFIT_MIN, PROFIT_MAX = 50, 1500

local ui = {}
do
	local group = Menu.Create("Heroes", "Hero List", "Nature's Prophet", "Main Settings", "Auto Use")
	ui.abilities = group:MultiSelect("Abilities", {
		{ WRATH, "panorama/images/spellicons/" .. WRATH .. "_png.vtex_c", false },
	}, true)
	ui.abilities:ToolTip("Casts Wrath of Nature when the creeps it kills are worth enough gold.")
	ui.profit = group:Slider("Auto Use When Profit >", PROFIT_MIN, PROFIT_MAX, 300, "%dG")
	ui.profit:ToolTip("Can also be changed by hovering the gold number above the ult.")
	ui.label = group:Switch("Gold above the ult", true, "\u{f51e}")
	ui.label:ToolTip("Hover it to change the amount.")

	local function refresh() ui.profit:Visible(ui.abilities:Get(WRATH)) end
	ui.abilities:SetCallback(refresh)
	refresh()
end

local MS = Enum.ModifierState
local KEY = Enum.ButtonCode
local SKIP_STATES = { MS.MODIFIER_STATE_INVULNERABLE, MS.MODIFIER_STATE_MAGIC_IMMUNE, MS.MODIFIER_STATE_OUT_OF_GAME }
local SCAN_EVERY = 0.3

local state = {
	nextScan = 0,
	nextPanel = 0,
	castLock = 0,
	plan = nil, ---@type table?
	icon = nil, ---@type {x:number, y:number, w:number, h:number}?
	pop = { open = false, drag = false },
}

-- refilled in place every scan
local T = { n = 0, npc = {}, x = {}, y = {}, hp = {}, regen = {}, gold = {}, mult = {} }
local order, gap, seen, need = {}, {}, {}, {}
local stamp = 0

local PACK = 500 * 500

---@param u CNPC
---@return boolean
local function hittable(u)
	if NPC.IsWaitingToSpawn(u) or NPC.IsWard(u) or NPC.IsCourier(u) or NPC.IsStructure(u) or NPC.IsRoshan(u) or NPC.IsTormentor(u) then
		return false
	end
	for _, s in ipairs(SKIP_STATES) do
		if NPC.HasState(u, s) then return false end
	end
	return true
end

local function scan(me)
	local team = Entity.GetTeamNum(me)
	local n = 0
	for _, u in ipairs(NPCs.GetAll()) do
		local t = Entity.GetTeamNum(u)
		if t ~= team and t >= 2 and Entity.IsAlive(u) and not Entity.IsDormant(u) and hittable(u) then
			n = n + 1
			local p = Entity.GetAbsOrigin(u)
			T.npc[n], T.x[n], T.y[n] = u, p.x, p.y
			T.hp[n] = Entity.GetHealth(u)
			T.regen[n] = NPC.GetHealthRegen(u)
			T.mult[n] = NPC.GetMagicalArmorDamageMultiplier(u)
			local hero = NPC.IsHero(u) or NPC.IsConsideredHero(u)
			T.gold[n] = hero and 0 or (NPC.GetGoldBountyMin(u) + NPC.GetGoldBountyMax(u)) / 2
		end
	end
	T.n = n
end

-- Each bounce goes to the closest enemy to the last one, not to the cast point like the tooltip says.
---@param start integer
---@param limit integer
---@return integer count
local function hitOrder(start, limit)
	stamp = stamp + 1
	local cur, count, jump = start, 0, 0
	while cur and count < limit * 2 and (count < limit or jump <= PACK) do
		count = count + 1
		order[count], gap[count] = cur, jump
		seen[cur] = stamp
		local x, y = T.x[cur], T.y[cur]
		local best, bestD = nil, math.huge
		for j = 1, T.n do
			if seen[j] ~= stamp then
				local dx, dy = T.x[j] - x, T.y[j] - y
				local d = dx * dx + dy * dy
				if d < bestD then best, bestD = j, d end
			end
		end
		cur, jump = best, bestD
	end
	return count
end

local slots, pick, used = {}, {}, {}

---Gold that can survive if the pack in hits a..b gets hit in the worst order.
---@param a integer
---@param b integer
---@return number
local function spared(a, b)
	local m = b - a + 1
	local n = 0
	for k = a, b do
		local i = order[k]
		local room = need[i] and math.min(m, need[i] - (a - 1)) or 0
		if room > 0 then
			n = n + 1
			pick[n] = i
			slots[i] = room
		end
	end
	if n == 0 then return 0 end
	for x = 2, n do
		local v, y = pick[x], x - 1
		while y > 0 and T.gold[pick[y]] < T.gold[v] do
			pick[y + 1] = pick[y]
			y = y - 1
		end
		pick[y + 1] = v
	end
	for t = 1, m do used[t] = 0 end
	local gold = 0
	for x = 1, n do
		local i = pick[x]
		local room, fits = slots[i], true
		for t = room, m do
			if used[t] + 1 > t then fits = false break end
		end
		if fits then
			for t = room, m do used[t] = used[t] + 1 end
			gold = gold + T.gold[i]
		end
	end
	return gold
end

---@class WrathSpell
---@field damage number
---@field grow number
---@field cap integer hits after which the damage stops growing
---@field delay number
---@field windup number
---@field amp number

---@param i integer unit index in T
---@param k integer 0 for the first hit
---@param w WrathSpell
local function dies(i, k, w)
	local dmg = w.damage * (1 + w.grow) ^ math.min(k, w.cap) * w.amp * T.mult[i]
	return dmg >= T.hp[i] + T.regen[i] * (w.windup + w.delay * k)
end

---@param me CNPC
---@param ability CAbility
---@return WrathSpell
local function spellInfo(me, ability)
	local amp = NPC.GetModifierProperty(me, Enum.ModifierFunction.MODIFIER_PROPERTY_SPELL_AMPLIFY_PERCENTAGE_UNIQUE)
	local cap = math.floor(Ability.GetLevelSpecialValueFor(ability, "max_targets"))
	return {
		damage = Ability.GetLevelSpecialValueFor(ability, "damage"),
		grow = Ability.GetLevelSpecialValueFor(ability, "damage_percent_add") / 100,
		cap = cap > 0 and cap or GROW_CAP,
		delay = Ability.GetLevelSpecialValueFor(ability, "jump_delay"),
		windup = Ability.GetCastPoint(ability) + NetChannel.GetAvgLatency(Enum.Flow.FLOW_OUTGOING),
		amp = 1 + amp / 100,
	}
end

-- Hits every enemy in vision. Damage grows 10% a hit up to 16 hits, so only the first packs
-- care where it starts. Gold shown is what it gets even if each pack is hit in the worst order.
local function plan(me, ability)
	scan(me)
	if T.n == 0 then return nil end
	local w = spellInfo(me, ability)
	local all = 0
	for i = 1, T.n do
		need[i] = false
		for k = 0, w.cap do
			if dies(i, k, w) then
				need[i] = k
				break
			end
		end
		if need[i] then all = all + T.gold[i] end
	end

	local best, bestGold = 1, -1
	for c = 1, T.n do
		local gold = all
		local count = hitOrder(c, w.cap)
		local a = 1
		while a <= count do
			local b = a
			while b < count and gap[b + 1] <= PACK do b = b + 1 end
			gold = gold - spared(a, b)
			a = b + 1
		end
		if gold > bestGold then best, bestGold = c, gold end
	end
	return { gold = bestGold, start = T.npc[best] }
end

---@param me CNPC
---@return boolean
local function busy(me)
	if NPC.IsChannellingAbility(me) or NPC.HasState(me, MS.MODIFIER_STATE_INVISIBLE) then return true end
	for i = 0, 5 do
		local a = NPC.GetAbilityByIndex(me, i)
		if a and Ability.IsInAbilityPhase(a) then return true end
	end
	return false
end

local function tryCast(me, ability, p, now)
	if now < state.castLock or state.pop.drag or p.gold < ui.profit:Get() then return end
	if not Ability.IsCastable(ability, NPC.GetMana(me)) or busy(me) then return end
	local player = Players.GetLocal()
	if not player then return end
	Player.PrepareUnitOrders(player, Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_TARGET, p.start, Vector(0, 0, 0), ability,
		Enum.PlayerOrderIssuer.DOTA_ORDER_ISSUER_PASSED_UNIT_ONLY, me, false, false, false, false, TAG)
	state.castLock = now + 1
end

local function findIcon()
	local root = Panorama.GetPanelByName("abilities")
	if not root then return nil end
	for i = 0, root:GetChildCount() - 1 do
		local slot = root:GetChild(i)
		local img = slot and slot:IsVisible() and slot:FindChildTraverse("AbilityImage")
		if img and img:GetImageSrc():find(WRATH, 1, true) then return img:GetBounds() end
	end
	return nil
end

function NP.OnUpdate()
	local me = Heroes.GetLocal()
	if not me or NPC.GetUnitName(me) ~= HERO then return end
	local now = GameRules.GetGameTime()
	if now >= state.nextPanel then
		state.icon = findIcon()
		state.nextPanel = now + 1
	end
	if now < state.nextScan then return end
	state.nextScan = now + SCAN_EVERY

	local ability = NPC.GetAbility(me, WRATH)
	local auto = ui.abilities:Get(WRATH)
	if not ability or Ability.GetLevel(ability) == 0 or not (auto or ui.label:Get()) or not Entity.IsAlive(me) then
		state.plan = nil
		return
	end
	state.plan = plan(me, ability)
	if state.plan and auto then tryCast(me, ability, state.plan, now) end
end

local font = Render.LoadFont("Segoe UI", Enum.FontCreate.FONTFLAG_ANTIALIAS, 600)
local wrathImage = Render.LoadImage("panorama/images/spellicons/" .. WRATH .. "_png.vtex_c")
local GOLD, DIM, TEXT, SUB, BG = { 255, 204, 72 }, { 150, 150, 150 }, { 225, 228, 232 }, { 140, 146, 156 }, { 22, 24, 28 }
local SMALL_W, SMALL_H = 52, 22
local BIG_W, BIG_H = 190, 46
local OPEN_SPEED = 9

local function col(c, a) return Color(c[1], c[2], c[3], math.floor(math.max(0, math.min(255, a or 255)))) end
local function lerp(a, b, t) return a + (b - a) * t end

local function inside(r, x, y)
	return r ~= nil and x >= r.x0 and x <= r.x1 and y >= r.y0 and y <= r.y1
end

local function bar(x0, x1, y, k, c, a)
	Render.FilledRect(Vec2(x0, y - 1.5), Vec2(x1, y + 1.5), col(SUB, 60 * a), 1.5)
	if k > 0 then Render.FilledRect(Vec2(x0, y - 1.5), Vec2(lerp(x0, x1, math.min(1, k)), y + 1.5), col(c, 230 * a), 1.5) end
end

function NP.OnDraw()
	local p, icon, pop = state.plan, state.icon, state.pop
	if not p or not icon or not ui.label:Get() then
		pop.open, pop.drag, pop.rect, pop.track, pop.t = false, false, nil, nil, 0
		return
	end
	local me = Heroes.GetLocal()
	local ability = me and NPC.GetAbility(me, WRATH)
	local ready = ability and Ability.IsCastable(ability, NPC.GetMana(me))
	local auto = ui.abilities:Get(WRATH)
	local need = ui.profit:Get()

	local cx, cy = Input.GetCursorPos()
	if pop.drag and not Input.IsKeyDown(KEY.KEY_MOUSE1) then pop.drag = false end
	pop.open = pop.drag or inside(pop.rect, cx, cy)

	local clock = os.clock()
	local dt = math.min(0.05, clock - (pop.clock or clock))
	pop.clock = clock
	pop.t = math.max(0, math.min(1, (pop.t or 0) + (pop.open and dt or -dt) * OPEN_SPEED))
	local t = pop.t * pop.t * (3 - 2 * pop.t)

	local mid, bottom = icon.x + icon.w / 2, icon.y - 4
	local w, h = lerp(SMALL_W, BIG_W, t), lerp(SMALL_H, BIG_H, t)
	local x0, y0 = math.floor(mid - w / 2), math.floor(bottom - h)
	local x1 = x0 + w
	pop.rect = { x0 = x0, y0 = y0, x1 = x1, y1 = bottom }
	Render.FilledRect(Vec2(x0, y0), Vec2(x1, bottom), col(BG, lerp(150, 235, t)), 5)

	local enough = p.gold >= need
	local hue = not ready and DIM or enough and GOLD or TEXT

	if t < 1 then
		local a = 1 - t
		local txt = string.format("%.0f", p.gold)
		local d = Render.TextSize(font, 14, txt)
		Render.Text(font, 14, txt, Vec2(math.floor(mid - d.x / 2), y0 + 1), col(hue, 255 * a))
		bar(x0 + 6, x1 - 6, bottom - 4, p.gold / need, auto and GOLD or SUB, a)
	end

	if t > 0 then
		local a = t
		local pad = 10
		Render.Image(wrathImage, Vec2(x0 + pad, y0 + 7), Vec2(16, 16), Color(255, 255, 255, math.floor(255 * a)), 3)
		Render.Text(font, 13, "Auto Use", Vec2(x0 + pad + 22, y0 + 7), col(auto and TEXT or SUB, 255 * a))
		local value = string.format("%.0f / %dG", p.gold, need)
		local d = Render.TextSize(font, 13, value)
		Render.Text(font, 13, value, Vec2(x1 - pad - d.x, y0 + 7), col(hue, 255 * a))

		local tx0, tx1, ty = x0 + pad, x1 - pad, bottom - 11
		pop.track = t > 0.9 and { x0 = tx0 - 6, x1 = tx1 + 6, y0 = ty - 8, y1 = ty + 8 } or nil
		if pop.drag then
			local k = math.max(0, math.min(1, (cx - tx0) / (tx1 - tx0)))
			local v = math.floor(lerp(PROFIT_MIN, PROFIT_MAX, k) / 10 + 0.5) * 10
			if v ~= need then
				ui.profit:Set(v)
				need = v
			end
		end
		local k = (need - PROFIT_MIN) / (PROFIT_MAX - PROFIT_MIN)
		bar(tx0, tx1, ty, k, auto and GOLD or SUB, a)
		Render.FilledCircle(Vec2(lerp(tx0, tx1, k), ty), pop.drag and 6 or 5, col(TEXT, 255 * a))
	else
		pop.track = nil
	end
end

function NP.OnKeyEvent(data)
	local pop = state.pop
	if data.key ~= KEY.KEY_MOUSE1 or not pop.open then return true end
	local cx, cy = Input.GetCursorPos()
	if not inside(pop.rect, cx, cy) then return true end
	if data.event == Enum.EKeyEvent.EKeyEvent_KEY_DOWN and inside(pop.track, cx, cy) then pop.drag = true end
	return false
end

function NP.OnGameEnd()
	state.plan, state.icon = nil, nil
	state.nextScan, state.nextPanel, state.castLock = 0, 0, 0
	state.pop = { open = false, drag = false, t = 0 }
	T.n = 0
end

return NP
