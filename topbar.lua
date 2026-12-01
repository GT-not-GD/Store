-- top bar replacement
local topbar = {}

-- cached so drawing doesn't allocate, never mutate what these return
local newVec2, newColor = Vec2, Color
local vectors, vectorCount = {}, 0
local function Vec2(x, y)
	if x ~= x or y ~= y then return newVec2(x, y) end
	local column = vectors[x]
	local found = column and column[y]
	if found then return found end
	if vectorCount >= 8000 then vectors, vectorCount, column = {}, 0, nil end
	if not column then
		column = {}
		vectors[x] = column
	end
	found = newVec2(x, y)
	column[y], vectorCount = found, vectorCount + 1
	return found
end

local colors = {}
local function Color(r, g, b, a)
	a = a or 255
	local key = ((math.floor(r) * 256 + math.floor(g)) * 256 + math.floor(b)) * 256 + math.floor(a)
	local found = colors[key]
	if not found then
		found = newColor(r, g, b, a)
		colors[key] = found
	end
	return found
end

local shades = setmetatable({}, { __mode = "k" })
local function shade(color, alpha)
	local step = math.floor(alpha * 100 + 0.5)
	local steps = shades[color]
	if not steps then
		steps = {}
		shades[color] = steps
	end
	local found = steps[step]
	if not found then
		found = color:AlphaModulate(step / 100)
		steps[step] = found
	end
	return found
end

-- TextSize is slow
local sizes, sizeCount = {}, 0
local function measure(face, size, value)
	local byFace = sizes[face]
	local bySize = byFace and byFace[size]
	local found = bySize and bySize[value]
	if found then return found end
	found = Render.TextSize(face, size, value)
	if found.x <= 0 then return found end
	if sizeCount >= 2000 then sizes, sizeCount, byFace, bySize = {}, 0, nil, nil end
	if not byFace then
		byFace = {}
		sizes[face] = byFace
	end
	if not bySize then
		bySize = {}
		byFace[size] = bySize
	end
	bySize[value], sizeCount = found, sizeCount + 1
	return found
end

local RADIANT, DIRE = 2, 3
local SCAN_INTERVAL = 0.1
local PANEL_INTERVAL = 0.5
local DOUBLE_CLICK = 0.35
local CLICK_BOUNCE = 0.15
-- not in the game files
local ROSHAN_MIN, ROSHAN_MAX, ROSHAN_FLOOR = 480, 660, 300
local BUYBACK_COOLDOWN = 480
local CONFIG = "topbar_redesign"
local RUNE_BOUNTY = Enum.RuneType.DOTA_RUNE_BOUNTY


local TEXT = {
	en = {
		menu = {
			bar = "Panel", heroes = "Heroes", center = "Center", mouse = "Mouse",
			enabled = "Enabled", size = "Size", opacity = "Opacity", theme = "Menu colors",
			card = "Show", barText = "Numbers", items = "Items", centerShow = "Show", timers = "Timers",
			hover = "Hero window", tips = "Hints", click = "Click to select", announce = "Alt+click enemy alerts",
			notify = "Notifications",
		},
		tip = {
			theme = "Background, text and bar colors come from Umbrella's theme",
			card = "What to show on each hero", items = "Which items to show under heroes",
			barText = "Health and mana as numbers. Alt shows them too.", timers = "Rune, lotus and camp timers",
			click = "Double click to look where the hero was last seen",
			announce = "Like Dota's bar: Alt+click says an enemy is missing, Ctrl+Alt+click that they returned",
			notify = "Roshan, Aegis, buybacks and disconnects slide out under the clock",
		},
		opt = {
			["Ultimate"] = "Ultimate", ["Buyback"] = "Buyback", ["TP"] = "Teleport", ["Key Items"] = "Items",
			["Net Worth"] = "Net worth", ["Last Seen"] = "Missing time", ["Status Icons"] = "Status icons",
			["Power Runes"] = "Runes", ["Dota Plus Badge"] = "Dota Plus badge", ["Last Hits"] = "Last hits",
			["Health"] = "Health", ["Mana"] = "Mana",
			["Day/Night"] = "Day and night", ["Team Net Worth"] = "Team gold", ["Roshan"] = "Roshan",
			["Tormentor"] = "Tormentor", ["Aegis"] = "Aegis", ["Missing Count"] = "Missing enemies",
			["Bounty Runes"] = "Bounty runes", ["Wisdom Shrines"] = "Wisdom shrines",
			alt = "On Alt", always = "Always", never = "Never",
		},
		bar = {
			sec = "s", radiant = "Radiant", dire = "Dire",
			toHorn = "TO HORN", untilHorn = "Until the horn", paused = "PAUSED", pause = "Paused",
			pausedBy = "Paused by %s", somebody = "a player", canResumeIn = "Your team can resume in %s",
			resumeRefused = "Dota says your team can't resume yet",
			bountyGuess = "Not seen since the last spawn, so this is a guess",
			canResume = "Your team can resume", autoResume = "Resumes by itself in %s", matchTime = "Match time %s",
			untilNight = "Until night", untilDay = "Until day",
			worth = "%s net worth", worthSeen = "%s net worth (items seen)",
			bounty = "%s bounty runes: %d", wisdom = "Wisdom shrines in %s", charged = "%s ready",
			missing = "Enemies out of sight", every = "%s, every %s",
			timer = { PowerRune = "Power runes", BountyRune = "Bounty runes", WisdomShrine = "Wisdom shrines",
				LotusPool = "Lotus pools", JungleCamps = "Camp stacking" },
			rune = { [0] = "Double damage", [1] = "Haste", [2] = "Illusion", [3] = "Invisibility",
				[4] = "Regeneration", [6] = "Arcane", [9] = "Shield" },
			runeActive = "%s rune: %s", runeBottled = "%s rune in bottle", runeUses = "Uses itself in %s",
			runeUnknown = "Time left unknown",
			buybackIn = "Buyback in %s", buybackReady = "Buyback ready",
			notCarried = "%s: not carried", notLearned = "not learned", ready = "ready", tpName = "Town Portal Scroll",
			noTp = "No teleport scroll", usual = "Back to default",
			streak = "Kill streak %d", streakShort = "STREAK %d", teleporting = "Teleporting, %s", disconnected = "Disconnected", lastHits = "Last hits %d, denies %d",
			abandoned = "Left the game", abandonsIn = "Abandons in %s",
			roshan = "Roshan", topPit = "Top pit", bottomPit = "Bottom pit", respawn = "Respawn", mayBeUp = "May be up",
			tormentor = "Tormentor", tormentorMay = "Tormentor may be up", tormentorRespawn = "Tormentor respawn",
			tormentorSpawns = "Tormentor spawns", up = "UP", clickShow = "Click to show",
			notSeen = "Not seen yet", scepter = "Aghanim's Scepter: %s", shard = "Aghanim's Shard: %s",
			yes = "yes", no = "no", charges = "%d charges", nextCharge = "next in %s",
			nKilled = "killed", nAegis = "picked up the Aegis", nStolen = "stole the Aegis",
			nBuyback = "bought back", nGone = "disconnected", nBack = "reconnected", nLeft = "left the game",
		},
	},
	ru = {
		menu = {
			bar = "Панель", heroes = "Герои", center = "Центр", mouse = "Мышь",
			enabled = "Включить", size = "Размер", opacity = "Прозрачность", theme = "Цвета меню",
			card = "Показывать", barText = "Цифры", items = "Предметы", centerShow = "Показывать", timers = "Таймеры",
			hover = "Окно героя", tips = "Подсказки", click = "Выбор кликом", announce = "Alt+клик по врагу",
			notify = "Уведомления",
		},
		tip = {
			theme = "Фон, текст и полоски берут цвета из темы Umbrella",
			card = "Что показывать у каждого героя", items = "Какие предметы показывать под героями",
			barText = "Здоровье и мана цифрами. По Alt они тоже видны.", timers = "Таймеры рун, лотосов и лагерей",
			click = "Двойной клик — посмотреть, где героя видели в последний раз",
			announce = "Как в панели Dota: Alt+клик — враг пропал, Ctrl+Alt+клик — вернулся",
			notify = "Рошан, Аегис, выкупы и отключения всплывают под часами",
		},
		opt = {
			["Ultimate"] = "Ульта", ["Buyback"] = "Выкуп", ["TP"] = "Телепорт", ["Key Items"] = "Предметы",
			["Net Worth"] = "Ценность", ["Last Seen"] = "Время пропажи", ["Status Icons"] = "Значки",
			["Power Runes"] = "Руны", ["Dota Plus Badge"] = "Значок Dota Plus", ["Last Hits"] = "Добивания",
			["Health"] = "Здоровье", ["Mana"] = "Мана",
			["Day/Night"] = "День и ночь", ["Team Net Worth"] = "Золото команд", ["Roshan"] = "Рошан",
			["Tormentor"] = "Терзатель", ["Aegis"] = "Аегис", ["Missing Count"] = "Пропавшие враги",
			["Bounty Runes"] = "Руны богатства", ["Wisdom Shrines"] = "Алтари мудрости",
			alt = "По Alt", always = "Всегда", never = "Скрыть",
		},
		bar = {
			sec = "с", radiant = "Свет", dire = "Тьма",
			toHorn = "ДО СТАРТА", untilHorn = "До начала игры", paused = "ПАУЗА", pause = "Пауза",
			pausedBy = "Паузу поставил %s", somebody = "игрок", canResumeIn = "Ваша команда сможет снять через %s",
			resumeRefused = "Dota пока не даёт вашей команде снять паузу",
			bountyGuess = "С последнего появления не видели, это оценка",
			canResume = "Ваша команда может снять", autoResume = "Снимется сама через %s", matchTime = "Время матча %s",
			untilNight = "До ночи", untilDay = "До утра",
			worth = "Ценность: %s", worthSeen = "Ценность: %s (по виденным предметам)",
			bounty = "%s, руны богатства: %d", wisdom = "Алтари мудрости через %s", charged = "%s: готов",
			missing = "Врагов не видно", every = "%s, раз в %s",
			timer = { PowerRune = "Руны усиления", BountyRune = "Руны богатства", WisdomShrine = "Алтари мудрости",
				LotusPool = "Лотосы", JungleCamps = "Стак лагерей" },
			rune = { [0] = "Двойной урон", [1] = "Ускорение", [2] = "Иллюзии", [3] = "Невидимость",
				[4] = "Восстановление", [6] = "Волшебство", [9] = "Щит" },
			runeActive = "Руна «%s»: %s", runeBottled = "Руна «%s» в бутылке", runeUses = "Применится через %s",
			runeUnknown = "Сколько осталось, неизвестно",
			buybackIn = "Выкуп через %s", buybackReady = "Выкуп готов",
			notCarried = "%s: нет в инвентаре", notLearned = "не изучено", ready = "готово",
			tpName = "Свиток телепортации", noTp = "Нет свитка телепортации", usual = "Вернуть как было",
			streak = "Серия убийств: %d", streakShort = "СЕРИЯ %d", teleporting = "Телепортируется, %s", disconnected = "Отключился", lastHits = "Добито %d, не отдано %d",
			abandoned = "Покинул игру", abandonsIn = "Засчитают выход через %s",
			roshan = "Рошан", topPit = "Верхнее логово", bottomPit = "Нижнее логово", respawn = "Возрождение",
			mayBeUp = "Может быть жив", tormentor = "Терзатель", tormentorMay = "Терзатель может быть жив",
			tormentorRespawn = "Терзатель вернётся", tormentorSpawns = "Терзатель появится", up = "ЖИВ",
			clickShow = "Клик — показать", notSeen = "Ещё не видели", scepter = "Скипетр Аганима: %s",
			shard = "Осколок Аганима: %s", yes = "есть", no = "нет", 
			charges = "Зарядов: %d", nextCharge = "следующий через %s",
			nKilled = "убит", nAegis = "подобрал Аегис", nStolen = "украл Аегис",
			nBuyback = "выкупился", nGone = "отключился", nBack = "вернулся", nLeft = "покинул игру",
		},
	},
}

local languageSetting = Menu.Find("SettingsHidden", "", "", "", "Main", "Language")

local function menuLanguage()
	local name = languageSetting and languageSetting:List()[languageSetting:Get() + 1]
	local code = name and name:match("%a+")
	return TEXT[code] and code or "en"
end

local language = menuLanguage()
local S = (TEXT[language] or TEXT.en).bar
local view = {}

local OVERRIDES = {
	{ path = { "Info Screen", "Main", "Info Overlay", "Main", "Top Overlay Settings", "Enable" } },
	{ path = { "Info Screen", "Main", "Show Me More", "Main", "Units", "Roshan Info", "Roshan Info", "Roshan HP" },
		item = "On Screen" },
}

local KEY_ITEMS = {
	{ name = "Black King Bar", items = { "item_black_king_bar" } },
	{ name = "Blink", items = { "item_blink", "item_overwhelming_blink", "item_swift_blink", "item_arcane_blink" } },
	{ name = "Refresher", items = { "item_refresher" } },
	{ name = "Aeon Disk", items = { "item_aeon_disk" } },
	{ name = "Linken's Sphere", items = { "item_sphere" } },
	{ name = "Lotus Orb", items = { "item_lotus_orb" } },
	{ name = "Glimmer Cape", items = { "item_glimmer_cape" } },
	{ name = "Force Staff", items = { "item_force_staff", "item_hurricane_pike" } },
	{ name = "Hex", items = { "item_sheepstick" } },
	{ name = "Abyssal Blade", items = { "item_abyssal_blade" } },
	{ name = "Smoke", items = { "item_smoke_of_deceit" } },
	{ name = "Gem", items = { "item_gem" } },
}

local TIMERS = {
	{ "PowerRune", "power_rune" }, { "BountyRune", "bounty_rune" }, { "WisdomShrine", "widsom_rune" },
	{ "LotusPool", "lotus" }, { "JungleCamps", "camps_stacked" },
}

local POWER_RUNES = {
	[0] = { "spellicons/rune_doubledamage", Color(80, 150, 255, 255), "modifier_rune_doubledamage" },
	[1] = { "spellicons/rune_haste", Color(255, 90, 70, 255), "modifier_rune_haste" },
	[2] = { "emoticons/illusion", Color(240, 220, 90, 255) },
	[3] = { "spellicons/rune_invis", Color(170, 110, 255, 255), "modifier_rune_invis" },
	[4] = { "spellicons/rune_regen", Color(100, 220, 110, 255), "modifier_rune_regen" },
	[6] = { "spellicons/rune_arcane", Color(255, 120, 220, 255), "modifier_rune_arcane" },
	[9] = { "spellicons/rune_shield", Color(250, 200, 90, 255), "modifier_rune_shield" },
}
local function set(names)
	local found = {}
	for name in names:gmatch("%S+") do found[name] = true end
	return found
end
local HIDDEN_SPELLS = {
	npc_dota_hero_invoker = {
		keep = set("invoker_cold_snap invoker_ghost_walk invoker_tornado invoker_emp invoker_alacrity "
			.. "invoker_chaos_meteor invoker_sun_strike invoker_forge_spirit invoker_ice_wall invoker_deafening_blast"),
		skip = set("invoker_quas invoker_wex invoker_exort invoker_invoke"),
	},
	npc_dota_hero_kez = {
		keep = set("kez_echo_slash kez_grappling_claw kez_kazurai_katana kez_raptor_dance kez_falcon_rush "
			.. "kez_talon_toss kez_shodo_sai kez_ravens_veil"),
		skip = set("kez_switch_weapons kez_shodo_sai_parry_cancel"),
	},
	npc_dota_hero_troll_warlord = {
		keep = set("troll_warlord_whirling_axes_ranged troll_warlord_whirling_axes_melee"),
		skip = {},
	},
}

local PRIZES = { "item_aegis", "item_cheese", "item_refresher_shard", "item_rapier" }

local TIERS = { "BronzeTier", "SilverTier", "GoldTier", "PlatinumTier", "MasterTier", "GrandmasterTier" }

local PLAYER_COLORS = {
	[RADIANT] = { Color(51, 117, 255, 255), Color(102, 255, 191, 255), Color(191, 0, 191, 255),
		Color(243, 240, 11, 255), Color(255, 107, 0, 255) },
	[DIRE] = { Color(254, 134, 194, 255), Color(161, 180, 71, 255), Color(101, 217, 247, 255),
		Color(0, 131, 33, 255), Color(164, 105, 0, 255) },
}


---@return table
local function choice(widget, key, names)
	local self = { widget = widget, names = names, on = {}, shown = {} }
	local saved = Config.ReadString(CONFIG, "menu_" .. key, "")
	local wanted = {}
	if saved ~= "" then
		for name in saved:gmatch("[^;]+") do wanted[name] = true end
	else
		for _, name in ipairs(widget:ListEnabled()) do wanted[name] = true end
	end
	for _, name in ipairs(names) do self.on[name] = wanted[name] or false end

	function self:Get(name) return self.on[name] end

	---@param code string
	function self:Show(code)
		local options, items, enabled = (TEXT[code] or TEXT.en).opt, {}, {}
		self.shown = {}
		for i, name in ipairs(self.names) do
			items[i] = options[name]
			self.shown[items[i]] = name
			if self.on[name] then enabled[#enabled + 1] = items[i] end
		end
		self.widget:Update(items, enabled)
	end

	function self:Read()
		local on = {}
		for _, item in ipairs(self.widget:ListEnabled()) do
			if self.shown[item] then on[self.shown[item]] = true end
		end
		local list = {}
		for _, name in ipairs(self.names) do
			self.on[name] = on[name] or false
			if on[name] then list[#list + 1] = name end
		end
		local text = #list > 0 and table.concat(list, ";") or ";"
		if text ~= self.saved then
			self.saved = text
			Config.WriteString(CONFIG, "menu_" .. key, text)
		end
	end

	self:Show(language)
	self:Read()
	return self
end

local ui, translateMenu
do
	local page = Menu.Create("Info Screen", "Main", "Top Panel")
	page:Icon("\u{f2d0}")
	local tab = page:Create("Main")
	local general = tab:Create("General", Enum.GroupSide.Left)
	local middle = tab:Create("Center", Enum.GroupSide.Left)
	local heroes = tab:Create("Hero Cards", Enum.GroupSide.Right)
	local mouse = tab:Create("Mouse", Enum.GroupSide.Right)

	local function with(widget, icon)
		widget:Icon(icon)
		return widget
	end

	local cards = { "Ultimate", "Buyback", "TP", "Key Items", "Net Worth", "Last Seen", "Status Icons",
		"Power Runes", "Dota Plus Badge", "Last Hits" }
	local quiet = { "Ultimate", "Buyback", "TP", "Key Items", "Last Seen", "Status Icons", "Power Runes",
		"Dota Plus Badge", "Last Hits" }
	local center = { "Day/Night", "Team Net Worth", "Roshan", "Tormentor", "Aegis", "Missing Count", "Bounty Runes",
		"Wisdom Shrines" }

	local wanted = { item_black_king_bar = true, item_blink = true, item_refresher = true, item_aeon_disk = true,
		item_sphere = true, item_smoke_of_deceit = true, item_gem = true }
	local grid = {}
	for i, entry in ipairs(KEY_ITEMS) do
		local first = entry.items[1]
		grid[i] = { entry.name, "panorama/images/items/" .. first:gsub("^item_", "") .. "_png.vtex_c",
			wanted[first] == true }
	end

	ui = {
		enabled = general:Switch("Enabled", true, "\u{f011}"),
		size = with(general:Slider("Size", 75, 150, 100, "%d%%"), "\u{f065}"),
		opacity = with(general:Slider("Opacity", 40, 100, 100, "%d%%"), "\u{f043}"),
		theme = general:Switch("Menu Theme Colors", true, "\u{f53f}"),

		card = with(heroes:MultiCombo("Hero Card Details", cards, quiet), "\u{f2bd}"),
		barText = with(heroes:MultiCombo("Numbers On Bars", { "Health", "Mana" }, {}), "\u{f292}"),
		items = with(heroes:MultiSelect("Key Items", grid, true), "\u{f290}"),

		center = with(middle:MultiCombo("In The Center", center, center), "\u{f00a}"),
		timers = with(middle:Combo("Rune And Lotus Timers", { "While Alt", "Always", "Off" }, 0), "\u{f2f2}"),
		notify = middle:Switch("Notifications", true, "\u{f0f3}"),

		hover = mouse:Switch("Hero Card On Hover", true, "\u{f2c2}"),
		tips = mouse:Switch("Tooltips", true, "\u{f059}"),
		click = mouse:Switch("Click To Select", true, "\u{f245}"),
		announce = mouse:Switch("Alt Click Tells Team", true, "\u{f075}"),
	}

	local labels = { [general] = "bar", [heroes] = "heroes", [middle] = "center", [mouse] = "mouse",
		[ui.enabled] = "enabled", [ui.size] = "size", [ui.opacity] = "opacity", [ui.theme] = "theme", [ui.card] = "card",
		[ui.barText] = "barText", [ui.items] = "items", [ui.center] = "centerShow", [ui.timers] = "timers",
		[ui.hover] = "hover", [ui.tips] = "tips", [ui.click] = "click", [ui.announce] = "announce",
		[ui.notify] = "notify" }
	local hints = { [ui.theme] = "theme", [ui.card] = "card", [ui.barText] = "barText", [ui.items] = "items", [ui.timers] = "timers",
		[ui.click] = "click", [ui.announce] = "announce", [ui.notify] = "notify" }
	local timers = ui.timers

	function translateMenu(code)
		local text = TEXT[code]
		for widget, key in pairs(labels) do widget:ForceLocalization(text.menu[key]) end
		for widget, key in pairs(hints) do widget:ToolTip(text.tip[key]) end
		local mode = timers:Get()
		timers:Update({ text.opt.alt, text.opt.always, text.opt.never })
		timers:Set(mode)
	end
	translateMenu(language)

	ui.card = choice(ui.card, "card", cards)
	ui.barText = choice(ui.barText, "barText", { "Health", "Mana" })
	ui.center = choice(ui.center, "center", center)
end

local menuReadAt = 0
local function readMenu()
	local clock = os.clock()
	if clock < menuReadAt then return end
	menuReadAt = clock + 0.2
	local now = menuLanguage()
	for _, list in ipairs({ ui.card, ui.barText, ui.center }) do
		if now ~= language then list:Show(now) else list:Read() end
	end
	if now ~= language then
		translateMenu(now)
		language, S = now, TEXT[now].bar
	end
end


local images = {} ---@type table<string, integer|false>

---@param path string
---@return integer?
local function image(path)
	local handle = images[path]
	if handle == nil then
		handle = Render.LoadImage(path) or 0
		handle = handle ~= 0 and handle or false
		images[path] = handle
	end
	return handle or nil
end

local function heroImage(name) return name and image("panorama/images/heroes/" .. name .. "_png.vtex_c") end
local function spellImage(name) return image("panorama/images/spellicons/" .. name .. "_png.vtex_c") end
local function itemImage(name) return image("panorama/images/items/" .. name:gsub("^item_", "") .. "_png.vtex_c") end

---@class TopBarSkill
---@field name string
---@field level integer
---@field ready number  game time the cooldown ends
---@field length number
---@field mana number
---@field ult boolean?
---@field charges integer?
---@field charged boolean?
---@field restore number?
---@field restoreLength number?
---@field cost integer?

---@class TopBarPlayer
---@field id integer
---@field team integer
---@field color Color?
---@field kda string?
---@field streak integer
---@field lasthits integer?
---@field denies integer?
---@field scepter boolean?
---@field shard boolean?
---@field rune {type: integer, die: number, length: number}?
---@field bottled {type: integer, since: number?}?
---@field gone boolean
---@field owner string?
---@field hero userdata?
---@field index integer?
---@field name string?
---@field alive boolean
---@field visible boolean
---@field seenAt number?
---@field level integer
---@field hp number
---@field maxHp number
---@field mp number
---@field maxMp number
---@field hpRegen number
---@field hpAt number?
---@field unseenHits integer?
---@field mpRegen number
---@field abilities TopBarSkill[]
---@field items table<integer, TopBarSkill>
---@field ult TopBarSkill?
---@field networth number
---@field estimated boolean
---@field respawn number
---@field buyback number  seconds left
---@field tier integer?
---@field smoked boolean
---@field away number?
---@field left boolean?
---@field position Vector?

local state = {}

local function reset()
	state = {
		players = {}, ---@type table<integer, TopBarPlayer>
		sides = { [RADIANT] = {}, [DIRE] = {} },
		score = { [RADIANT] = "0", [DIRE] = "0" },
		myTeam = RADIANT,
		nextScan = 0,
		nextPanels = 0,
		rects = {},
		hovered = nil, ---@type TopBarPlayer?
		showing = false,
		timers = {}, ---@type {image: string, left: number, every: number}[]
		lastClick = nil, ---@type {id: integer, at: number}?
		lastDown = 0,
		roshanMax = 0,
		bounty = { spots = {}, river = {}, count = {}, guess = {}, lookAt = 0 },
		wisdom = { wave = nil, ready = {} },
		shrines = {},
		pickups = {},
		abandoned = {}, ---@type table<integer, boolean>
		listed = {}, ---@type table<integer, boolean>
		tormentor = {},
		markers = {},
		counted = {}, ---@type table<integer, integer[]>
		tormentorDeaths = 0,
		reflections = {},
		reflectedAt = 0,
		roshanDeaths = 0,
		bossMode = nil, ---@type string?
		bossPick = "roshan",
		picks = {}, ---@type table<integer, string[]>
		picker = nil, ---@type {id: integer, index: integer, cx: number, top: number}?
		clickAreas = {},
		bossArea = nil, ---@type {x: number, y: number, w: number, h: number, other: string}?
		hint = nil, ---@type string?
		cursorX = 0,
		cursorY = 0,
		covers = {},
		teleports = {},
		scans = 0,
		tipText = nil, ---@type string?
		pass = 1,
		notices = {},
		noticeId = 0,
		lastFrame = os.clock(),
		intervals = {},
		rules = nil, ---@type TopBarRules?
		away = {}, ---@type table<integer, {used: number, at: number?}>
		pause = nil, ---@type {since: number}?
		pausedBy = nil, ---@type integer?
		resuming = nil, ---@type {left: integer, at: number}?
	}
end
reset()

-- events worth checking after a match go to topbar.log in the cheat folder; debug.log is wiped when a match ends
local notes = { path = nil, failed = false }
local function note(text)
	if notes.path == nil then
		local ok, folder = pcall(Engine.GetCheatDirectory)
		notes.path = ok and type(folder) == "string" and (folder:gsub("[\\/]+$", "")) .. "/topbar.log" or false
		local okDate, date = pcall(os.date, "%Y-%m-%d %H:%M:%S")
		notes.failed = not notes.path or not pcall(function()
			local file = io.open(notes.path, "rb")
			local size = file and file:seek("end") or 0
			if file then file:close() end
			if size > 2 * 1024 * 1024 then
				local older = notes.path:gsub("%.log$", ".prev.log")
				pcall(os.remove, older)
				pcall(os.rename, notes.path, older)
			end
			file = io.open(notes.path, "ab")
			if not file then error("cannot open") end
			file:write("\n===== top bar " .. (okDate and date or "") .. " =====\n")
			file:close()
		end)
	end
	local clock = math.floor(GameRules.GetDOTATime())
	local line = string.format("[%s%d:%02d] %s", clock < 0 and "-" or "", math.abs(clock) // 60, math.abs(clock) % 60, text)
	local written = not notes.failed and pcall(function()
		local file = io.open(notes.path, "ab")
		if not file then error("cannot open") end
		file:write(line, "\n")
		file:close()
	end)
	if not written then
		notes.failed = true
		Log.Write("[TopBar] " .. text)
	end
end

local function kvNumber(name, key)
	return KV_LIB and tonumber(KV_LIB:GetAbilitySpecialValue(name, key) or "")
end

-- never GetString a numeric convar, it crashes the game
local function cvarNumber(name, low, high)
	local ref = ConVar.Find(name)
	if not ref then return nil end
	local value = ConVar.GetFloat(ref)
	if value >= low and value <= high then return value end
	value = ConVar.GetInt(ref)
	if value >= low and value <= high then return value end
end

---@class TopBarRules
---@field aegis number
---@field bottleHold number
---@field bounty number
---@field wisdom number
---@field tormentorFirst number
---@field tormentorRespawn number
---@field tormentorExtra number
---@field disconnect number
---@field resume number
---@field resumeDisconnect number the same while someone is disconnected
---@field autoResume number?

---@return TopBarRules
local function readRules()
	local turbo = GameRules.GetGameMode() == Enum.GameMode.DOTA_GAMEMODE_TURBO
	local missing = {}
	local function known(key, value, fallback)
		if value then return value end
		missing[#missing + 1] = key
		return fallback
	end
	local rules = {
		aegis = known("aegis", kvNumber("item_aegis", turbo and "disappear_time_turbo" or "disappear_time"), 300),
		bottleHold = known("bottle", kvNumber("item_bottle", "rune_expire_time"), 90),
		bounty = known("bounty", cvarNumber("dota_bounty_rune_spawn_time", 60, 600), 180),
		wisdom = known("wisdom", cvarNumber("dota_xp_fountain_activation_interval", 60, 900), 420),
		tormentorFirst = known("tormentor spawn", cvarNumber("dota_tormentor_spawn_time", 300, 2400), 900),
		tormentorRespawn = known("tormentor respawn", cvarNumber("dota_tormentor_respawn_time_base", 60, 1800), 600),
		tormentorExtra = cvarNumber("dota_tormentor_respawn_time_additional_max", 1, 900) or 0,
		disconnect = known("disconnect",
			turbo and cvarNumber("dota_max_disconnected_time_turbo", 30, 900)
			or cvarNumber("dota_max_disconnected_time", 30, 900), 300),
		resume = known("resume", cvarNumber("dota_pause_same_team_resume_time", 1, 600), 30),
		autoResume = cvarNumber("dota_pause_force_unpause_time", 30, 7200),
	}
	rules.resumeDisconnect = cvarNumber("dota_pause_same_team_resume_time_disconnected", 1, 900) or rules.resume
	note(string.format("rules: aegis %.0f, bottle %.0f, bounty %.0f, wisdom %.0f, tormentor %.0f/%.0f+%.0f, "
		.. "disconnect %.0f, resume %.0f/%.0f, auto %.0f; not readable: %s", rules.aegis, rules.bottleHold,
		rules.bounty, rules.wisdom, rules.tormentorFirst, rules.tormentorRespawn, rules.tormentorExtra,
		rules.disconnect, rules.resume, rules.resumeDisconnect, rules.autoResume or 0,
		#missing > 0 and table.concat(missing, ", ") or "nothing"))
	return rules
end

---@return TopBarRules
local function rules()
	state.rules = state.rules or readRules()
	return state.rules
end

local function beforeHorn() return GameRules.GetGameState() == Enum.GameState.DOTA_GAMERULES_STATE_PRE_GAME end

-- GetDOTATime doesn't count down before the horn
local function matchTime()
	if state.pause then return state.pause.match end
	if beforeHorn() then return GameRules.GetGameTime() - GameRules.GetStateTransitionTime() end
	return GameRules.GetDOTATime()
end

-- local lobbies all have match id 0
local function matchKey()
	local id = GameRules.GetMatchID()
	if id == 0 then id = math.floor(GameRules.GetPreGameStartTime() * 1000) end
	return string.format("%.0f", id)
end

local panels = {} ---@type table<string, {panel: UIPanel?, retry: number}>

---@param name string
---@return UIPanel?
-- a failed GetPanelByName walks the whole UI, so cache misses too
local function findPanel(name)
	local entry = panels[name]
	if entry then
		if entry.panel and entry.panel:IsValid() then return entry.panel end
		if not entry.panel and os.clock() < entry.retry then return nil end
	end
	local panel = Panorama.GetPanelByName(name, false)
	panels[name] = { panel = panel, retry = os.clock() + 3 }
	return panel
end

local function setNativeBar(visible)
	local panel = findPanel("topbar")
	if panel and panel:IsVisible() ~= visible then panel:SetVisible(visible) end
end

local function applyOverrides(on)
	local saved = Config.ReadString(CONFIG, "overrides", "")
	if on == (saved ~= "") then return end

	local widgets = {}
	for i, override in ipairs(OVERRIDES) do
		widgets[i] = Menu.Find(table.unpack(override.path))
		if not widgets[i] then return end
	end

	local function read(i)
		local item = OVERRIDES[i].item
		if item then return widgets[i]:Get(item) end
		return widgets[i]:Get()
	end
	local function write(i, value)
		local item = OVERRIDES[i].item
		if item then widgets[i]:Set(item, value) else widgets[i]:Set(value) end
	end

	if on then
		local values = {}
		for i = 1, #widgets do
			values[i] = read(i) and "1" or "0"
			write(i, false)
		end
		Config.WriteString(CONFIG, "overrides", table.concat(values, ","))
	else
		local i = 0
		for value in saved:gmatch("[01]") do
			i = i + 1
			if widgets[i] and read(i) == false then write(i, value == "1") end
		end
		Config.WriteString(CONFIG, "overrides", "")
	end
end
local restoreTimes = {}
local function chargeRestore(name)
	local known = restoreTimes[name]
	if known == nil then
		local keys = KV_LIB and KV_LIB:GetAbilitySpecialKeyValues(name)
		local entry = keys and (keys.AbilityChargeRestoreTime or (keys.AbilityValues or {}).AbilityChargeRestoreTime)
		if type(entry) == "table" then entry = entry.value end
		local times = {}
		for number in tostring(entry or ""):gmatch("[%d%.]+") do
			if tonumber(number) > 0 then times[#times + 1] = tonumber(number) end
		end
		known = #times > 0 and times or false
		restoreTimes[name] = known
	end
	return known or nil
end

---@param ability userdata
---@param now number
---@param skill table? last scan's table, overwritten instead of building another
---@return TopBarSkill
local function readSkill(ability, now, skill)
	skill = skill or {}
	local cooldown = Ability.GetCooldown(ability)
	skill.name = Ability.GetName(ability)
	skill.level = Ability.GetLevel(ability)
	skill.ready = cooldown > 0 and now + cooldown or 0
	skill.length = Ability.GetCooldownLength(ability)
	skill.mana = Ability.GetManaCost(ability)
	skill.charged, skill.charges, skill.restore, skill.restoreLength = nil, nil, nil, nil
	skill.ult, skill.out, skill.cost = nil, nil, nil
	local restore = chargeRestore(skill.name)
	if restore then
		local charges, restoring = Ability.GetCurrentCharges(ability), Ability.ChargeRestoreTimeRemaining(ability)
		if charges > 0 or restoring > 0 then
			skill.charged, skill.charges = true, charges
			if restoring > 0 then
				skill.restore = now + restoring
				skill.restoreLength = restore[math.max(1, math.min(#restore, skill.level))]
				if charges == 0 then skill.ready, skill.length = skill.restore, skill.restoreLength end
			end
		end
	end
	return skill
end

---@param player TopBarPlayer
local function snapshot(player, hero, now)
	if (player.unseenHits or 0) > 0 and player.hpAt then
		local expected = math.min(player.maxHp, player.hp + player.hpRegen * (now - player.hpAt))
		Log.Write(string.format("[TopBar] %s seen again: estimated %.0f hp, real %.0f after %d unseen hits",
			tostring(player.name), expected, Entity.GetHealth(hero), player.unseenHits))
	end
	player.unseenHits = 0
	player.seenAt, player.hpAt = now, now
	player.level = NPC.GetCurrentLevel(hero)
	player.hp, player.maxHp = Entity.GetHealth(hero), Entity.GetMaxHealth(hero)
	player.mp, player.maxMp = NPC.GetMana(hero), NPC.GetMaxMana(hero)
	player.hpRegen, player.mpRegen = NPC.GetHealthRegen(hero), NPC.GetManaRegen(hero)
	player.position = Entity.GetAbsOrigin(hero)
	player.smoked = NPC.HasModifier(hero, "modifier_smoke_of_deceit")
	player.scepter = NPC.HasModifier(hero, "modifier_item_ultimate_scepter")
		or NPC.HasModifier(hero, "modifier_item_ultimate_scepter_consumed")
	player.shard = NPC.HasModifier(hero, "modifier_item_aghanims_shard")

	local abilities, ult, out, spare = player.abilities, nil, nil, nil
	local special = HIDDEN_SPELLS[NPC.GetUnitName(hero)]
	local listed, known, count = player.listed or {}, player.known or {}, 0
	player.listed, player.known = listed, known
	for name in pairs(listed) do listed[name] = nil end
	for i = 0, 23 do
		local ability = NPC.GetAbilityByIndex(hero, i)
		if ability and not Ability.IsAttributes(ability) and not (Ability.IsInnate(ability) and Ability.IsPassive(ability)) then
			local name, hidden = Ability.GetName(ability), Ability.IsHidden(ability)
			local wanted = not hidden
			if special then wanted = not special.skip[name] and (wanted or special.keep[name]) end
			if special and special.skip[name] and Ability.IsUltimate(ability) then 
				known[name] = readSkill(ability, now, known[name])
				spare = known[name]
			end
			if wanted and not listed[name] and not name:find("empty", 1, true) and not name:find("generic_hidden", 1, true) then
				local skill = readSkill(ability, now, known[name])
				known[name] = skill
				skill.ult = Ability.IsUltimate(ability)
				skill.out = special and special.keep[name] and not hidden or nil
				listed[name] = true
				count = count + 1
				abilities[count] = skill
				if skill.ult and not hidden and not ult then ult = skill end
				if skill.out and not out then out = skill end
			end
		end
	end
	for i = #abilities, count + 1, -1 do abilities[i] = nil end
	player.ult = ult or out or spare

	local items = player.items
	for slot = 0, 16 do
		local item = NPC.GetItemByIndex(hero, slot)
		local skill = item and readSkill(item, now, items[slot])
		if skill then
			skill.charges = Item.GetCurrentCharges(item)
			skill.cost = Item.GetCost(item)
		end
		items[slot] = skill
	end

	player.rune = nil
	for kind, rune in pairs(POWER_RUNES) do
		local modifier = rune[3] and NPC.GetModifier(hero, rune[3])
		if modifier then
			player.rune = { type = kind, die = Modifier.GetDieTime(modifier), length = Modifier.GetDuration(modifier) }
		end
	end

	local held
	for slot = 0, 8 do
		local item = NPC.GetItemByIndex(hero, slot)
		if item and Ability.GetName(item) == "item_bottle" then
			local kind = Bottle.GetRuneType(item)
			if POWER_RUNES[kind] then held = kind end
		end
	end
	if not held then
		player.bottled, player.sawBottleEmpty = nil, true
	elseif not player.bottled or player.bottled.type ~= held then
		player.bottled = { type = held, since = player.sawBottleEmpty and now or nil }
		player.sawBottleEmpty = false
	end
end

local function findHeroes()
	local found = {}
	for _, hero in ipairs(Heroes.GetAll()) do
		if not NPC.IsIllusion(hero) and not NPC.IsMeepoClone(hero)
			and not NPC.HasModifier(hero, "modifier_arc_warden_tempest_double") then
			local id = Hero.GetPlayerID(hero)
			if id >= 0 and not found[id] then found[id] = hero end
		end
	end
	return found
end

local function respawnLeft(value, now)
	if not value or value <= 0 then return 0 end
	return value > now and value - now or value
end

-- 3 is disconnected, 4 abandoned; the game's own chat line about leaving wins
local function readConnection(player, connection, now)
	local id = player.id
	if state.abandoned[id] then connection = 4 end
	if connection ~= player.connectionWas then
		-- 2 is connected; a match start where everyone is connected stays quiet
		if player.connectionWas ~= nil or connection ~= 2 then
			local away = state.away[id]
			note(string.format("player %d (%s) connection %s -> %s, disconnected for %.0f s so far%s", id,
				tostring(player.name), tostring(player.connectionWas), tostring(connection), away and away.used or 0,
				player.missing and ", not in the player list" or ""))
		end
		player.connectionWas = connection
	end
	player.gone = connection == 3 or connection == 4
	player.left = connection == 4
	local away = state.away[id]
	if connection == 3 then
		away = away or { used = 0 }
		if away.at then away.used = away.used + math.max(0, now - away.at) end
		away.at, state.away[id], state.countsDirty = now, away, true
		player.away = math.max(0, rules().disconnect - away.used)
	else
		if away then away.at = nil end
		player.away = nil
	end
end

local function scanConnections(now)
	for _, entity in ipairs(Players.GetAll()) do
		local player = state.players[Player.GetPlayerID(entity)]
		if player then
			local info = Player.GetPlayerData(entity)
			readConnection(player, info and info.connectionState, now)
		end
	end
	for _, player in pairs(state.players) do
		if player.missing then readConnection(player, 3, now) end
	end
end

local function scan(now)
	local me = Players.GetLocal()
	if not me then return end
	state.myTeam = Entity.GetTeamNum(me)

	local heroes = findHeroes()
	local sides = { [RADIANT] = {}, [DIRE] = {} }
	local listed = state.listed
	for id in pairs(listed) do listed[id] = nil end

	for _, entity in ipairs(Players.GetAll()) do
		local id, team = Player.GetPlayerID(entity), Entity.GetTeamNum(entity)
		if id >= 0 and sides[team] then
			listed[id] = true
			local player = state.players[id]
			if not player then
				player = { id = id, abilities = {}, items = {}, level = 1, hp = 1, maxHp = 1, mp = 1, maxMp = 1,
					alive = true, visible = false, smoked = false, networth = 0, hpRegen = 0, mpRegen = 0 }
				state.players[id] = player
			end
			player.team = team
			player.color = LIB_RENDER and LIB_RENDER.get_player_color(Player.GetPlayerSlot(entity))
				or PLAYER_COLORS[team][Player.GetPlayerTeamSlot(entity) % 5 + 1]

			local data = Player.GetTeamData(entity)
			local scored = data and data.kills and (team == state.myTeam or data.kills + data.deaths + data.assists > 0)
			player.kda = scored and string.format("%d/%d/%d", data.kills, data.deaths, data.assists) or nil
			player.streak = data and data.streak or 0
			local info = Player.GetPlayerData(entity)
			player.missing = false
			readConnection(player, info and info.connectionState, now)
			player.owner = info and info.PlayerName or nil
			local hero = heroes[id] or player.hero
			if hero and not heroes[id] then hero = nil end
			player.hero = hero
			player.index = hero and Entity.GetIndex(hero) or nil

			if hero then
				player.name = NPC.GetUnitName(hero)
				player.alive = Entity.IsAlive(hero)
				player.visible = not Entity.IsDormant(hero)
				if player.visible then snapshot(player, hero, now) end
			else
				player.visible = false
				if not player.name and data and data.selected_hero_id and data.selected_hero_id > 0 then
					local name = Engine.GetHeroNameByID(data.selected_hero_id)
					if name and name:find("^npc_") then player.name = name end
				end
			end

			player.respawn = respawnLeft(data and data.respawnTime, now)
			player.respawnAt = now + player.respawn
			if player.respawn > 0 then player.alive = false end

			if not player.alive then
				player.died = true
			elseif player.died then
				player.died = false
				if not player.visible then
					player.hp, player.mp, player.seenAt = player.maxHp, player.maxMp, player.seenAt and now
					player.hpAt, player.unseenHits = player.seenAt, 0
				end
			end

			local stats = team == state.myTeam and Player.GetTeamPlayer(entity) or nil
			local last = data and data.last_buyback_time or 0
			local length = stats and (stats.buyback_cooldown_time or 0) - last or 0
			if last > 0 and length >= 60 and length <= 900 then state.buybackCooldown = length end
			player.buyback = last > 0 and math.max(0, last + (state.buybackCooldown or BUYBACK_COOLDOWN) - now) or 0
			if stats then
				player.lasthits, player.denies = stats.lasthit_count, stats.deny_count
			else
				local counted = state.counted[id]
				player.lasthits, player.denies = counted and counted[1] or 0, counted and counted[2] or 0
			end
			if stats and stats.networth and stats.networth > 0 then
				player.networth, player.estimated = stats.networth, false
			-- the game sometimes sends 0 for teammates
			elseif not stats or player.estimated ~= false then
				local total = 0
				for _, item in pairs(player.items) do total = total + (item.cost or 0) end
				player.networth, player.estimated = total, true
			end

			table.insert(sides[team], player)
		end
	end

	-- a disconnected player can drop out of the player list while the hero stays in the game
	for id, player in pairs(state.players) do
		local hero = heroes[id]
		if not listed[id] and hero and sides[player.team] then
			if not player.missing then
				note(string.format("player %d (%s) dropped out of the player list, keeping the card", id,
					tostring(player.name)))
			end
			player.missing = true
			readConnection(player, 3, now)
			player.hero, player.index = hero, Entity.GetIndex(hero)
			player.alive = Entity.IsAlive(hero)
			player.visible = not Entity.IsDormant(hero)
			if player.visible then snapshot(player, hero, now) end
			player.respawn = player.alive and 0 or math.max(0, (player.respawnAt or now) - now)
			table.insert(sides[player.team], player)
		else
			player.missing = false
		end
	end

	for _, side in pairs(sides) do
		table.sort(side, function(a, b) return a.id < b.id end)
	end
	state.sides = sides
end

local function sideOf(position) return position.x + position.y < 0 and RADIANT or DIRE end
local function shrineSide(position) return position.x < 0 and RADIANT or DIRE end

local function waveOf(interval) return math.floor(matchTime() / interval) end

local function saveWisdom()
	local ready = state.wisdom.ready
	Config.WriteString(CONFIG, "wisdom", string.format("%s:%d:%d:%d", matchKey(),
		math.floor(GameRules.GetGameTime()), ready[RADIANT] and 1 or 0, ready[DIRE] and 1 or 0))
end

local function loadWisdom()
	local every = rules().wisdom
	local charged = matchTime() >= every
	local ready = { [RADIANT] = charged, [DIRE] = charged }
	local match, saved, radiant, dire = Config.ReadString(CONFIG, "wisdom", ""):match("^(%d+):(%d+):(%d):(%d)$")
	local age = saved and GameRules.GetGameTime() - tonumber(saved)
	if match == matchKey() and age >= 0
		and age < matchTime() % every then
		ready = { [RADIANT] = radiant == "1", [DIRE] = dire == "1" }
	end
	return ready
end

local function noteParticle(name)
	state.noted = (state.noted or 0) + 1
	if state.noted <= 60 then note("particle " .. name) end
end

local function saveBounty()
	local count = state.bounty.count
	Config.WriteString(CONFIG, "bounty", string.format("%s:%.0f:%.0f:%d:%d", matchKey(), GameRules.GetGameTime(),
		matchTime(), count[RADIANT] or 0, count[DIRE] or 0))
end

-- the counts and the match clock they were saved at
local function loadBounty()
	local match, saved, clock, radiant, dire =
		Config.ReadString(CONFIG, "bounty", ""):match("^(%d+):(%d+):(%-?%d+):(%d+):(%d+)$")
	if match ~= matchKey() or tonumber(saved) > GameRules.GetGameTime() + 1 then return nil end
	return { [RADIANT] = tonumber(radiant), [DIRE] = tonumber(dire) }, tonumber(clock)
end

-- match clock time of a spawner's latest rune. A local lobby sends the spawner's own time, real servers send
-- -1000; then the spawns follow the clock, at 0:00 and every interval after
local function bountyLastSpawn(entity)
	local last = Entity.GetField(entity, "m_flLastSpawnTime")
	if last and last >= 0 then return last, "spawner" end
	local clock = matchTime()
	if clock < 0 then return -1, "clock" end
	local every = rules().bounty
	return math.floor(clock / every) * every, "clock"
end

-- the jungle spawners are always sent to the client, fog or not
local function findBountySpawners(bounty)
	local saved, savedAt = loadBounty()
	local restored = {}
	bounty.river = {}
	for _, entity in ipairs(Entities.GetAll()) do
		local class = Entity.GetClassName(entity)
		if class == "C_DOTA_Item_RuneSpawner_Powerup" then
			bounty.river[#bounty.river + 1] = Entity.GetAbsOrigin(entity)
		end
		if class == "C_DOTA_Item_RuneSpawner_Bounty" then
			local position = Entity.GetAbsOrigin(entity)
			local side = sideOf(position)
			local last, source = bountyLastSpawn(entity)
			local runes, from = last >= 0 and 1 or 0, last
			-- back to the saved count; spawns since the save are added by the scan
			if saved and not restored[side] then
				runes, restored[side] = saved[side], true
				if last > savedAt + 1 then
					local every = rules().bounty
					from = savedAt < 0 and -1 or math.floor(savedAt / every) * every
				end
			end
			local name = side == RADIANT and "radiant" or "dire"
			bounty.spots[#bounty.spots + 1] = { entity = entity, position = position, side = side, last = from,
				runes = runes, seen = false, name = name }
			note(string.format("bounty spot %s at %.0f,%.0f: %d runes%s, last spawn %.0f by the %s",
				name, position.x, position.y, runes, restored[side] and " (saved)" or "", last, source))
		end
	end
end

---@param position Vector
local function bountyTaken(position)
	local bounty = state.bounty
	for _, river in ipairs(bounty.river) do
		if (river - position):Length2D() < 700 then
			note(string.format("bounty pickup at %.0f,%.0f by a river spawner", position.x, position.y))
			return
		end
	end
	-- the picker's position can be stale (just out of the fog, or blinked away), so a pickup anywhere else comes
	-- off the nearest jungle spot that still has runes
	local best, bestDistance
	for _, spot in ipairs(bounty.spots) do
		local distance = (spot.position - position):Length2D()
		if spot.runes > 0 and (not best or distance < bestDistance) then best, bestDistance = spot, distance end
	end
	if not best then
		note(string.format("bounty pickup at %.0f,%.0f with no runes left on either spot", position.x, position.y))
		return
	end
	best.runes = best.runes - 1
	saveBounty()
	note(string.format("bounty pickup at %.0f,%.0f, %.0f from the %s spot, now %d", position.x, position.y,
		bestDistance, best.name, best.runes))
end

local function scanBounty()
	local bounty = state.bounty
	if #bounty.spots == 0 and GameRules.GetGameTime() >= bounty.lookAt then
		bounty.lookAt = GameRules.GetGameTime() + 5
		findBountySpawners(bounty)
	end
	local count, guess, changed = bounty.count, bounty.guess, false
	count[RADIANT], count[DIRE], guess[RADIANT], guess[DIRE] = 0, 0, false, false
	-- a pickup in the fog brings no position: after a moment take it off the spot out of vision, the one
	-- nearest where the picker was last seen
	for index, pickup in pairs(state.pickups) do
		if os.clock() - pickup.at > 0.5 then
			state.pickups[index] = nil
			local seenAt
			for _, player in pairs(state.players) do
				if player.index == pickup.picker then seenAt = player.position end
			end
			local best, bestDistance
			for _, spot in ipairs(bounty.spots) do
				if spot.runes > 0 and not FogOfWar.IsPointVisible(spot.position) then
					local distance = seenAt and (spot.position - seenAt):Length2D() or 0
					if not best or distance < bestDistance then best, bestDistance = spot, distance end
				end
			end
			if best then best.runes, changed = best.runes - 1, true end
			note(string.format("bounty pickup in fog by entity %s, last seen %s: %s",
				tostring(pickup.picker), seenAt and string.format("%.0f,%.0f", seenAt.x, seenAt.y) or "never",
				best and best.name .. " spot now " .. best.runes or "no unseen spot with runes"))
		end
	end

	local runes = Runes.GetAll()
	for _, spot in ipairs(bounty.spots) do
		local last, source = bountyLastSpawn(spot.entity)
		if last > spot.last + 1 then
			-- uncollected runes stay and pile up; a sighting or a pickup is what brings the count down
			local waves = spot.last < 0 and 1 or math.max(1, math.floor((last - spot.last) / rules().bounty + 0.5))
			note(string.format("bounty spawn at %.0f by the %s: %s spot %d -> %d", last, source, spot.name,
				spot.runes, spot.runes + waves))
			spot.runes = spot.runes + waves
			spot.last, spot.seen, changed = last, false, true
		end
		if FogOfWar.IsPointVisible(spot.position) then
			spot.visibleSince = spot.visibleSince or GameRules.GetGameTime()
			local there, hidden = 0, 0
			for _, rune in ipairs(runes) do
				if Rune.GetRuneType(rune) == RUNE_BOUNTY and (Entity.GetAbsOrigin(rune) - spot.position):Length2D() < 500 then
					if Entity.IsDormant(rune) then hidden = hidden + 1 else there = there + 1 end
				end
			end
			-- a rune goes dormant a moment before the spot leaves vision; that is the edge moving, not a pickup
			if hidden == 0 and GameRules.GetGameTime() - spot.visibleSince >= 0.5 then
				if there ~= spot.runes then
					note(string.format("bounty %s spot seen with %d, counted %d", spot.name, there, spot.runes))
					changed = true
				end
				spot.runes, spot.seen, spot.edgeLogged = there, true, nil
			elseif hidden > 0 and not spot.edgeLogged then
				spot.edgeLogged = true
				note(string.format("bounty %s spot at the vision edge: %d visible, %d dormant, keeping %d",
					spot.name, there, hidden, spot.runes))
			elseif there > spot.runes then
				spot.runes, changed = there, true
			end
		else
			spot.visibleSince = nil
		end
		count[spot.side] = count[spot.side] + spot.runes
		guess[spot.side] = guess[spot.side] or (not spot.seen and spot.runes > 0)
	end
	-- the river ones from the start of the game count while they can be seen
	for _, rune in ipairs(runes) do
		if Rune.GetRuneType(rune) == RUNE_BOUNTY and not Entity.IsDormant(rune) then
			local position, near = Entity.GetAbsOrigin(rune), false
			for _, spot in ipairs(bounty.spots) do
				near = near or (position - spot.position):Length2D() < 500
			end
			if not near then
				local side = sideOf(position)
				count[side] = count[side] + 1
			end
		end
	end
	if changed then saveBounty() end

	local wisdom = waveOf(rules().wisdom)
	if wisdom ~= state.wisdom.wave then
		if state.wisdom.wave == nil then
			state.wisdom.ready = loadWisdom()
		elseif wisdom >= 1 then
			state.wisdom.ready = { [RADIANT] = true, [DIRE] = true }
			saveWisdom()
		end
		state.wisdom.wave = wisdom
	end
end

local function saveBosses()
	local tormentor = state.tormentor
	local function number(value) return value and string.format("%.0f", value) or "-" end
	Config.WriteString(CONFIG, "bosses", table.concat({ matchKey(), number(GameRules.GetGameTime()),
		number(tormentor.killedAt), number(tormentor.hp), number(tormentor.max), number(tormentor.seenAt),
		number(tormentor.regen), number(state.roshanDeaths), number(state.tormentorDeaths) }, ":"))
	state.savedAt = GameRules.GetGameTime()
end

local function loadBosses()
	local fields = {}
	for field in Config.ReadString(CONFIG, "bosses", ""):gmatch("[^:]+") do fields[#fields + 1] = field end
	if #fields < 8 or fields[1] ~= matchKey()
		or (tonumber(fields[2]) or math.huge) > GameRules.GetGameTime() + 1 then
		return
	end
	state.tormentor = { killedAt = tonumber(fields[3]), hp = tonumber(fields[4]), max = tonumber(fields[5]),
		seenAt = tonumber(fields[6]), regen = tonumber(fields[7]) }
	state.roshanDeaths = tonumber(fields[8]) or 0
	state.tormentorDeaths = tonumber(fields[9]) or 0
end

local function saveCounts()
	local parts = { matchKey(), string.format("%.0f", GameRules.GetGameTime()) }
	for id, counted in pairs(state.counted) do
		parts[#parts + 1] = string.format("%d=%d/%d", id, counted[1], counted[2])
	end
	for id, away in pairs(state.away) do parts[#parts + 1] = string.format("a%d=%.0f", id, away.used) end
	Config.WriteString(CONFIG, "lasthits", table.concat(parts, ";"))
	state.countsDirty, state.countsSaved = false, os.clock()
end

local function loadCounts()
	local fields = {}
	for field in Config.ReadString(CONFIG, "lasthits", ""):gmatch("[^;]+") do fields[#fields + 1] = field end
	if fields[1] ~= matchKey()
		or (tonumber(fields[2]) or math.huge) > GameRules.GetGameTime() + 1 then
		return
	end
	for i = 3, #fields do
		local id, hits, denies = fields[i]:match("^(%d+)=(%d+)/(%d+)$")
		if id then state.counted[tonumber(id)] = { tonumber(hits), tonumber(denies) } end
		local gone, used = fields[i]:match("^a(%d+)=(%d+)$")
		if gone then state.away[tonumber(gone)] = { used = tonumber(used) } end
	end
end

local function countKill(source, target)
	if not NPC.IsCreep(target) or not NPC.IsHero(source) then return end
	local name, team = NPC.GetUnitName(source), Entity.GetTeamNum(source)
	for id, player in pairs(state.players) do
		if player.name == name and player.team == team then
			local counted = state.counted[id] or { 0, 0 }
			local column = Entity.GetTeamNum(target) == team and 2 or 1
			counted[column] = counted[column] + 1
			state.counted[id], state.countsDirty = counted, true
			return
		end
	end
end

---@param how string
local function tormentorDied(how)
	local now = GameRules.GetGameTime()
	local killed = state.tormentor.killedAt
	if killed and now - killed < 60 then return end
	state.tormentor = { killedAt = now }
	state.tormentorDeaths = state.tormentorDeaths + 1
	saveBosses()
	Log.Write("[TopBar] tormentor died (" .. how .. "), deaths " .. state.tormentorDeaths)
	view.tormentorNotice()
end

local function scanTormentor(now)
	if not state.bossesLoaded then
		state.bossesLoaded = true
		loadBosses()
		loadCounts()
	end
	if state.countsDirty and os.clock() - (state.countsSaved or 0) > 5 then saveCounts() end
	if state.saveWanted then
		state.saveWanted = false
		saveBosses()
	end
	local tormentor = state.tormentor
	for _, npc in ipairs(NPCs.GetAll()) do
		if NPC.GetUnitName(npc) == "npc_dota_miniboss" and not Entity.IsAlive(npc) and not Entity.IsDormant(npc)
			and tormentor.hp then
			tormentorDied("seen dead")
			return
		end
		if NPC.GetUnitName(npc) == "npc_dota_miniboss" and Entity.IsAlive(npc) then
			local shield = NPC.GetAbility(npc, "miniboss_unyielding_shield")
			if shield then
				local minutes = math.max(0, matchTime()) / 60
				tormentor.regen = Ability.GetLevelSpecialValueFor(shield, "regen_per_second")
					+ Ability.GetLevelSpecialValueFor(shield, "regen_bonus_per_interval") * minutes
				tormentor.capacity = Ability.GetLevelSpecialValueFor(shield, "damage_absorb")
					+ Ability.GetLevelSpecialValueFor(shield, "absorb_bonus_per_interval") * minutes
			end
			if not Entity.IsDormant(npc) and NPC.IsVisible(npc) then
				local barriers = NPC.GetBarriers(npc)
				local all = barriers and barriers.all
				if all and all.total > 0 then
					if (tormentor.guessed or 0) > 0 and tormentor.hp then
						local expected = math.min(all.total, tormentor.hp + (tormentor.regen or 0) * (now - tormentor.seenAt))
						Log.Write(string.format("[TopBar] tormentor seen again: estimated %.0f, real %.0f after %d unseen hits",
							expected, all.current, tormentor.guessed))
						tormentor.guessed = 0
					end
					if tormentor.hp and tormentor.visible and all.current < tormentor.hp - 1 then tormentor.hitAt = now end
					tormentor.hp, tormentor.max, tormentor.seenAt = all.current, all.total, now
					tormentor.visible, tormentor.killedAt = true, nil
					if now - (state.savedAt or 0) > 2 then saveBosses() end
					return
				end
			end
		end
	end
	tormentor.visible = false
end

---@return number?, number?, boolean
local function tormentorHealth(now)
	local tormentor = state.tormentor
	if not tormentor.hp or tormentor.killedAt then return nil, nil, false end
	if tormentor.visible then return tormentor.hp, tormentor.max, false end
	local max = math.max(tormentor.max, tormentor.capacity or 0)
	return math.min(max, tormentor.hp + (tormentor.regen or 0) * (now - tormentor.seenAt)), max, true
end

local function tormentorValue(ability, key)
	return KV_LIB and tonumber(KV_LIB:GetAbilitySpecialValue(ability, key) or "") or 0
end

-- method from invoker.lua, 51% measured at minute 24
local function reflectedShare(minutes)
	local function value(key) return tormentorValue("miniboss_reflect", key) end
	return (value("passive_reflection_pct") + value("passive_reflection_bonus_per_interval") * math.floor(minutes)
		+ math.min(value("passive_reflection_max_from_kills"),
			value("passive_reflection_bonus_per_kill") * state.tormentorDeaths)) / 100
end

local function hurtUnseenHero(target, damage)
	if damage <= 0 or NPC.IsIllusion(target) then return end
	local name, team = NPC.GetUnitName(target), Entity.GetTeamNum(target)
	for _, player in pairs(state.players) do
		if player.name == name and player.team == team then
			if player.visible or not player.seenAt or not player.alive then return end
			local now = GameRules.GetGameTime()
			local current = math.min(player.maxHp, player.hp + player.hpRegen * math.max(0, now - (player.hpAt or now)))
			player.hp, player.hpAt = math.max(1, current - damage), now
			player.unseenHits = (player.unseenHits or 0) + 1
			return
		end
	end
end

local function onHurt(data)
	if data.target and Entity.IsNPC(data.target) then hurtUnseenHero(data.target, data.damage) end
	local source, target = data.source, data.target
	if not source or not target or not Entity.IsNPC(source) or not Entity.IsNPC(target) then return end
	local now = GameRules.GetGameTime()

	if NPC.GetUnitName(source) == "npc_dota_miniboss" then
		if not data.ability or Ability.GetName(data.ability) ~= "miniboss_reflect" then return end
		if now - state.reflectedAt > 0.1 then state.reflections = {} end
		state.reflectedAt = now
		if data.damage <= 0 or NPC.IsIllusion(target) or #state.reflections >= 32 then return end
		state.reflections[#state.reflections + 1] = { damage = data.damage,
			armor = NPC.GetArmorDamageMultiplier(target), magic = NPC.GetMagicalArmorDamageMultiplier(target),
			incoming = math.max(0, 1 + NPC.GetModifierProperty(target,
				Enum.ModifierFunction.MODIFIER_PROPERTY_INCOMING_DAMAGE_PERCENTAGE) / 100) }
		return
	end
	if NPC.GetUnitName(target) ~= "npc_dota_miniboss" then return end

	local reflections = state.reflections
	state.reflections = {}
	local tormentor = state.tormentor
	tormentor.hitAt = now
	if tormentor.visible or now - state.reflectedAt > 0.1 or #reflections == 0 then return end

	local kind = data.ability and Ability.GetDamageType(data.ability) or Enum.DamageTypes.DAMAGE_TYPE_PHYSICAL
	local magical = kind == Enum.DamageTypes.DAMAGE_TYPE_MAGICAL
	-- attack modifiers report no damage type
	local physical = not magical and kind ~= Enum.DamageTypes.DAMAGE_TYPE_PURE

	local reflected = 0
	for _, hit in ipairs(reflections) do
		local multiplier = (physical and hit.armor or magical and hit.magic or 1) * hit.incoming
		if multiplier > 0 then reflected = reflected + math.max(0, hit.damage - 1) / multiplier end
	end
	local share = reflectedShare(math.max(0, matchTime()) / 60)
	if share <= 0 then return end
	local resisted = physical and NPC.GetArmorDamageMultiplier(target)
		or magical and NPC.GetMagicalArmorDamageMultiplier(target) or 1
	local loss = reflected / share * resisted

	local minutes = math.max(0, matchTime()) / 60
	local full = tormentorValue("miniboss_unyielding_shield", "damage_absorb")
		+ tormentorValue("miniboss_unyielding_shield", "absorb_bonus_per_interval") * minutes
	tormentor.max = math.max(tormentor.max or 0, full)
	tormentor.regen = tormentor.regen or tormentorValue("miniboss_unyielding_shield", "regen_per_second")
		+ tormentorValue("miniboss_unyielding_shield", "regen_bonus_per_interval") * minutes
	local left = tormentor.max
	if tormentor.hp and tormentor.seenAt then
		left = math.min(tormentor.max, tormentor.hp + tormentor.regen * (now - tormentor.seenAt))
	end
	if tormentor.killedAt then return end
	tormentor.hp, tormentor.seenAt = math.max(0, left - loss), now
	tormentor.guessed = (tormentor.guessed or 0) + 1
	if tormentor.hp <= 0 then
		tormentorDied("estimate reached zero")
		return
	end
	if now - (state.savedAt or 0) > 2 then state.saveWanted = true end
end

local function roshanWindow()
	local early = math.max(ROSHAN_FLOOR, ROSHAN_MIN - math.max(0, state.roshanDeaths - 1) * 60)
	return early, early + (ROSHAN_MAX - ROSHAN_MIN)
end

local function onParticle(data)
	local name = data.fullName or data.name or ""
	if name == "particles/base_static/experience_shrine_active.vpcf" then
		state.shrines[data.index] = { max = 0, current = 0, entity = data.entity }
		if data.entity then
			local side = shrineSide(Entity.GetAbsOrigin(data.entity))
			state.shrines[data.index].side = side
			state.wisdom.ready[side] = true
		end
		noteParticle(name)
	elseif name:find("rune_bounty", 1, true) then
		noteParticle(name)
		if name:find("rune_bounty_owner", 1, true) then
			if data.entity and not Entity.IsDormant(data.entity) then
				bountyTaken(Entity.GetAbsOrigin(data.entity))
			else
				state.pickups[data.index] = { at = os.clock(), picker = data.entity_id }
			end
		end
	elseif name:find("miniboss_shield", 1, true) then
		local killed = state.tormentor.killedAt
		if killed and GameRules.GetGameTime() - killed > 60 then state.tormentor.killedAt = nil end
	elseif name:find("wisdom", 1, true) then
		noteParticle(name)
	end
end

local function onParticleUpdate(data)
	local shrine = state.shrines[data.index]
	if shrine then
		if data.controlPoint == 0 then
			shrine.side = shrineSide(data.position)
		elseif data.controlPoint == 1 then
			shrine.max, shrine.current = data.position.x, data.position.y
		end
	elseif state.pickups[data.index] and data.controlPoint == 0 then
		state.pickups[data.index] = nil
		bountyTaken(data.position)
	end
end

local function onParticleDestroy(data)
	local shrine = state.shrines[data.index]
	if not shrine then return end
	if shrine.side then
		state.wisdom.ready[shrine.side] = shrine.max - shrine.current >= 1
		saveWisdom()
		Log.Write(string.format("[TopBar] %s shrine capture ended at %.1f of %.1f", shrine.side == RADIANT and "radiant"
			or "dire", shrine.current, shrine.max))
	end
	state.shrines[data.index] = nil
end

local function readPanels()
	state.timers = {}
	for _, entry in ipairs(TIMERS) do
		local label, interval = findPanel(entry[1] .. "TimerText"), findPanel(entry[1] .. "Timer")
		local known = entry[1] == "BountyRune" and rules().bounty or entry[1] == "WisdomShrine" and rules().wisdom or nil
		if label then
			local minutes, secs = label:GetText():match("(%d+):(%d+)")
			local every = state.intervals[entry[1]]
			if not every and interval then
				local caption = interval:FindChildTraverse("TimerInterval")
				local m, s = (caption and caption:GetText() or ""):match("(%d+):(%d+)")
				every = m and tonumber(m) * 60 + tonumber(s)
				state.intervals[entry[1]] = every
			end
			if minutes then
				state.timers[#state.timers + 1] = { image = "panorama/images/hud/timer/" .. entry[2] .. "_png.vtex_c",
					left = tonumber(minutes) * 60 + tonumber(secs), every = known or every or 60, name = entry[1] }
			end
		end
	end
	for team, name in pairs({ [RADIANT] = "TopBarRadiantScore", [DIRE] = "TopBarDireScore" }) do
		local label = findPanel(name)
		if label then state.score[team] = label:GetText() end
	end
	for _, name in ipairs({ "TopBarRadiantPlayersContainer", "TopBarDirePlayersContainer" }) do
		local container = findPanel(name)
		for i = 0, (container and container:GetChildCount() or 0) - 1 do
			local child = container:GetChild(i)
			local id = tonumber(child:GetID():match("Player(%d+)$"))
			local player = id and state.players[id]
			if player then
				player.tier = nil
				for tier, class in ipairs(TIERS) do
					if child:HasClass(class) then player.tier = tier end
				end
			end
		end
	end
end

local function bounds(panel)
	local box = panel and panel:IsVisible() and panel:GetBounds()
	if box and box.w > 0 and box.w < 100000 and box.x > -100000 and box.x < 100000 then return box end
end

local hudChildren = {}
local function hudChild(parent, id)
	if not parent then return end
	local known = hudChildren[id]
	if known and known:IsValid() then return known end
	for i = 0, parent:GetChildCount() - 1 do
		local child = parent:GetChild(i)
		if child:GetID() == id then
			hudChildren[id] = child
			return child
		end
	end
end

local function readCovers()
	local covers = {}
	local hud = findPanel("HUDElements")
	local shop = hudChild(hud, "shop")
	if shop and shop:HasClass("ShopOpen") then
		local guide, main = bounds(hudChild(shop, "GuideFlyout")), bounds(hudChild(shop, "Main"))
		local first, last = guide or main, main or guide
		if first then
			covers[#covers + 1] = { x = first.x, y = first.y, w = last.x + last.w - first.x, h = first.h }
		end
	end
	local board = hudChild(hud, "scoreboard")
	if board and not board:HasClass("ScoreboardClosed") then
		covers[#covers + 1] = bounds(hudChild(board, "Background"))
	end
	state.covers = covers
end

local function buildView()
	-- drawing -------------------------------------------------------------------------------------------

	-- layout in 1080p units
	local L = { card = 64, gap = 4, side = 8, center = 196, portrait = 36, radius = 18, join = 12, ear = 10 }
	local MISSING_WARN, MISSING_DANGER, LOW_HEALTH = 10, 25, 0.3
	local BUYBACK_ART = "panorama/images/hud/icon_gold_psd.vtex_c"
	local ROSHAN_ART = "panorama/images/challenges/icon_challenges_roshan_png.vtex_c"
	local TORMENTOR_ART = "panorama/images/heroes/npc_dota_tormentor_radiant_png.vtex_c"
	local HIT_MEMORY = 3

	local fonts = {
		medium = Render.LoadFont("Inter", Enum.FontCreate.FONTFLAG_ANTIALIAS, 500),
		semi = Render.LoadFont("Inter", Enum.FontCreate.FONTFLAG_ANTIALIAS, 600),
		bold = Render.LoadFont("Inter", Enum.FontCreate.FONTFLAG_ANTIALIAS, 700),
	}

	-- iOS dark palette
	local C = {
		island = Color(0, 0, 0, 255),
		surface = Color(28, 28, 30, 255),
		surface2 = Color(44, 44, 46, 255),
		fill = Color(120, 120, 128, 82),
		label = Color(255, 255, 255, 255),
		label2 = Color(235, 235, 245, 153),
		label3 = Color(235, 235, 245, 80),
		green = Color(48, 209, 88, 255),
		red = Color(255, 69, 58, 255),
		orange = Color(255, 159, 10, 255),
		yellow = Color(255, 214, 10, 255),
		blue = Color(10, 132, 255, 255),
		teal = Color(100, 210, 255, 255),
		purple = Color(191, 90, 242, 255),
		pink = Color(255, 55, 95, 255),
		trail = Color(255, 236, 200, 200),
		shadow = Color(0, 0, 0, 140),
		hairline = Color(255, 255, 255, 18),
		dim = Color(70, 70, 76, 255),
		white = Color(255, 255, 255, 255),
	}

	-- the island's own colors, for when the menu theme is switched off
	local own = {}
	for key, color in pairs(C) do own[key] = color end

	-- backgrounds, text and the health and mana bars follow Umbrella's theme; gold, pause, Tormentor, teleport and
	-- streak colors mean something, so they stay
	local themeAt = 0
	function view.theme()
		if os.clock() < themeAt then return end
		themeAt = os.clock() + 0.5
		for key, color in pairs(own) do C[key] = color end
		if not ui.theme:Get() then return end
		local palette = Menu.Style()
		if type(palette) ~= "table" then return end
		local function take(key, name, alpha)
			local color = palette[name]
			if color then C[key] = Color(color.r, color.g, color.b, alpha or color.a) end
		end
		take("island", "main_background")
		take("surface", "keybind_background")
		take("surface2", "slider_background_active")
		take("fill", "section_group_text", 82)
		take("label", "active_widgets_text")
		take("label2", "primary_widgets_text")
		take("label3", "section_group_text")
		take("hairline", "outline", 60)
		take("shadow", "shadow", 140)
		take("green", "healthbar_ally")
		take("red", "healthbar_enemy")
		take("blue", "manabar")
	end

	local unit, frame = 1, 0.016

	local function px(value) return math.floor(value * unit + 0.5) end

	local function fade(color, factor) return Color(color.r, color.g, color.b, color.a * math.max(0, math.min(1, factor))) end

	local function box(x, y, w, h, color, radius, flags)
		Render.FilledRect(Vec2(x, y), Vec2(x + w, y + h), color, radius or 0, flags or Enum.DrawFlags.RoundCornersAll)
	end

	local function outline(x, y, w, h, color, radius, width)
		Render.Rect(Vec2(x, y), Vec2(x + w, y + h), color, radius, Enum.DrawFlags.RoundCornersAll, width)
	end

	local function isCount(value) return value:find("^[%d%s:%./~km%-]+$") ~= nil end

	-- digits all take the width of the widest one, so a number that counts never shifts about
	local digitCells = {}
	local function digitCell(face, size)
		local key = face * 1000 + size
		local cell = digitCells[key]
		if not cell then
			cell = 0
			for digit = 0, 9 do cell = math.max(cell, measure(face, size, tostring(digit)).x) end
			if cell > 0 then digitCells[key] = cell end
		end
		return cell
	end

	local function slotWidth(face, size, char)
		local byte = char:byte()
		if byte >= 48 and byte <= 57 then return digitCell(face, size) end
		return measure(face, size, char).x
	end

	local function countWidth(face, size, value)
		local total = 0
		for i = 1, #value do total = total + slotWidth(face, size, value:sub(i, i)) end
		return total
	end

	local function slotChar(face, size, char, left, slot, top, color, shadow)
		local at = math.floor(left + (slot - measure(face, size, char).x) / 2 + 0.5)
		if shadow then Render.Text(face, size, char, Vec2(at, top + 1), C.shadow) end
		Render.Text(face, size, char, Vec2(at, top), color)
	end

	local function text(value, size, x, y, color, align, face, shadow)
		local fontSize = math.max(9, px(size))
		face = face or fonts.semi
		color = color or C.label
		if isCount(value) then
			local width = countWidth(face, fontSize, value)
			local left = math.floor(x - width * (align or 0) + 0.5)
			local top = math.floor(y - measure(face, fontSize, "0").y / 2)
			for i = 1, #value do
				local char = value:sub(i, i)
				local slot = slotWidth(face, fontSize, char)
				slotChar(face, fontSize, char, left, slot, top, color, shadow)
				left = left + slot
			end
			return width
		end
		local measured = measure(face, fontSize, value)
		local left, top = math.floor(x - measured.x * (align or 0)), math.floor(y - measured.y / 2)
		if shadow then Render.Text(face, fontSize, value, Vec2(left, top + 1), C.shadow) end
		Render.Text(face, fontSize, value, Vec2(left, top), color)
		return measured.x
	end

	local function textWidth(value, size, face)
		local fontSize = math.max(9, px(size))
		face = face or fonts.semi
		if isCount(value) then return countWidth(face, fontSize, value) end
		return measure(face, fontSize, value).x
	end

	local function iconFont()
		return XHelpers and XHelpers.XRender and XHelpers.XRender.fonts.icons
	end

	local function glyph(code, size, x, y, color)
		local face = iconFont()
		if not face then return end
		local measured = measure(face, px(size), code)
		Render.Text(face, px(size), code, Vec2(math.floor(x - measured.x / 2), math.floor(y - measured.y / 2)), color)
	end

	-- fills the box without stretching: whatever does not fit the shape is cropped off the edges
	local imageSizes = {}
	local function icon(handle, x, y, w, h, tint, rounding, mirrored)
		if not handle then return end
		local size = imageSizes[handle]
		if not size then
			size = Render.ImageSize(handle)
			if size and size.x > 0 then imageSizes[handle] = size end
		end
		local u, v = 1, 1
		if size and size.x > 0 and size.y > 0 and w > 0 and h > 0 then
			local art, box = size.x / size.y, w / h
			if art > box then u = box / art else v = art / box end
		end
		local left, right = (1 - u) / 2, (1 + u) / 2
		if mirrored then left, right = right, left end
		Render.Image(handle, Vec2(x, y), Vec2(w, h), tint or C.white, rounding or px(3), Enum.DrawFlags.RoundCornersAll,
			Vec2(left, (1 - v) / 2), Vec2(right, (1 + v) / 2))
	end

	local function clockText(seconds)
		local sign = seconds < 0 and "-" or ""
		seconds = math.floor(math.abs(seconds))
		return string.format("%s%d:%02d", sign, seconds // 60, seconds % 60)
	end

	local function goldText(value)
		if value < 1000 then return tostring(math.floor(value)) end
		return string.format("%.1fk", value / 1000)
	end

	local function seconds(value) return tostring(math.ceil(value)) end

	-- motion -----------------------------------------------------------------------------------------------

	-- a spring described the way iOS does: response time and damping ratio
	function view.spring(key, target, response, damping, from)
		local s = view.springs[key]
		if not s then
			s = { x = from or target, v = 0, frame = 0 }
			view.springs[key] = s
		end
		if s.frame == view.frameId then return s.x end
		s.frame = view.frameId
		if s.x == target and s.v == 0 then return s.x end
		local omega = 2 * math.pi / (response or 0.4)
		local k, c = omega * omega, 2 * (damping or 0.82) * omega
		local left = frame
		while left > 0 do
			local dt = math.min(left, 1 / 240)
			s.v = s.v + (k * (target - s.x) - c * s.v) * dt
			s.x = s.x + s.v * dt
			left = left - dt
		end
		if math.abs(target - s.x) < 0.002 and math.abs(s.v) < 0.02 then s.x, s.v = target, 0 end
		return s.x
	end

	function view.kick(key, velocity)
		local s = view.springs[key]
		if s then s.v = s.v + velocity end
	end

	function view.set(key, value)
		view.springs[key] = { x = value, v = 0, frame = view.frameId }
	end

	-- 0..1 presence of something that comes and goes
	function view.shown(key, present, response, damping)
		return view.spring(key, present and 1 or 0, response or 0.4, damping or 0.84, 0)
	end

	-- draws at a fraction of the island's opacity
	function view.alpha(factor)
		Render.SetGlobalAlpha(view.opacity * math.max(0, math.min(1, factor)))
	end

	-- a number that changes now and then slides its new digits in. Clocks only tick.
	function view.roll(key, value, size, x, y, color, align, face)
		face = face or fonts.bold
		if not isCount(value) then return text(value, size, x, y, color, align, face) end
		local entry = view.rolls[key]
		if not entry then
			entry = { new = value, old = value, at = -1 }
			view.rolls[key] = entry
		end
		if entry.new ~= value then
			-- game time wobbles a few ms, which flips a clock back and forth at each tick
			if value == entry.old and os.clock() - entry.at < 0.5 then
				value = entry.new
			else
				entry.old, entry.new, entry.at = entry.new, value, os.clock()
			end
		end
		local t = (os.clock() - entry.at) / 0.28
		if t >= 1 then return text(value, size, x, y, color, align, face) end

		local fontSize = math.max(9, px(size))
		local width = countWidth(face, fontSize, value)
		local left = math.floor(x - width * (align or 0) + 0.5)
		local top = math.floor(y - measure(face, fontSize, "0").y / 2)
		local ease = 1 - (1 - t) ^ 3
		local old, offset = entry.old, #value - #entry.old
		local travel = fontSize * 0.8
		color = color or C.label
		Render.PushClip(Vec2(left - px(2), y - fontSize * 0.65), Vec2(left + width + px(2), y + fontSize * 0.65), true)
		for i = 1, #value do
			local char = value:sub(i, i)
			local before = i - offset >= 1 and old:sub(i - offset, i - offset) or ""
			local slot = slotWidth(face, fontSize, char)
			if char == before then
				slotChar(face, fontSize, char, left, slot, top, color)
			else
				slotChar(face, fontSize, char, left, slot, math.floor(top + travel * (1 - ease)), fade(color, ease))
				if before ~= "" then
					slotChar(face, fontSize, before, left, slot, math.floor(top - travel * ease), fade(color, 1 - ease))
				end
			end
			left = left + slot
		end
		Render.PopClip()
		return width
	end

	-- the island -------------------------------------------------------------------------------------------

	-- one quarter circle cut out of a square, which joins two depths smoothly
	local function join(x, y, size, cx, cy, color)
		if size < 1 then return end
		Render.PushClip(Vec2(x, y), Vec2(x + size, y + size), true)
		Render.Circle(Vec2(cx, cy), size * 1.25, color, size * 0.5, 0, 1.0, false, 48)
		Render.PopClip()
	end

	-- drops are {x1, x2, depth}; the island is their outline, hanging from the top of the screen
	function view.island(drops, count)
		local edges, n = view.edges, 0
		for i = 1, count do
			local d = drops[i]
			edges[n + 1], edges[n + 2] = d[1], d[2]
			n = n + 2
		end
		for i = n + 1, #edges do edges[i] = nil end
		table.sort(edges)

		local spans, total = view.spans, 0
		for i = 1, n - 1 do
			local a, b = edges[i], edges[i + 1]
			if b > a then
				local middle, depth = (a + b) / 2, 0
				for j = 1, count do
					local d = drops[j]
					if middle >= d[1] and middle < d[2] and d[3] > depth then depth = d[3] end
				end
				depth = math.floor(depth + 0.5)
				local last = total > 0 and spans[total]
				if last and last.b == a and b - a <= 2 then
					last.b = b -- a sliver joins its neighbour without making it deeper
				elseif last and last.b == a and math.abs(last.h - depth) <= 1 then
					last.b, last.h = b, math.max(last.h, depth)
				elseif depth > 0 then
					total = total + 1
					local span = spans[total] or {}
					span.a, span.b, span.h = a, b, depth
					spans[total] = span
				end
			end
		end
		if total == 0 then return end

		local radius, joinSize, ear = px(L.radius), px(L.join), px(L.ear)
		for i = 1, total do
			local s = spans[i]
			Render.Shadow(Vec2(s.a, -radius), Vec2(s.b, s.h), C.shadow, px(16), math.min(radius, (s.b - s.a) // 2),
				Enum.DrawFlags.ShadowCutOutShapeBackground)
		end

		local function corner(s, other)
			local depth = other and other.h or 0
			if s.h <= depth then return 0 end
			local cut = other and math.min(joinSize, (s.h - depth) / 2, (other.b - other.a) / 2) or 0
			return math.floor(math.max(0, math.min(radius, s.h - depth - cut, (s.b - s.a) / 2)))
		end
		for i = 1, total do
			local s = spans[i]
			local before = i > 1 and spans[i - 1].b == s.a and spans[i - 1] or nil
			local after = i < total and spans[i + 1].a == s.b and spans[i + 1] or nil
			local left, right = corner(s, before), corner(s, after)
			if left == right then
				box(s.a, 0, s.b - s.a, s.h, C.island, left, left > 0 and Enum.DrawFlags.RoundCornersBottom or nil)
			else
				local half = (s.a + s.b) // 2
				box(s.a, 0, half - s.a, s.h, C.island, left, Enum.DrawFlags.RoundCornersBottomLeft)
				box(half, 0, s.b - half, s.h, C.island, right, Enum.DrawFlags.RoundCornersBottomRight)
			end
			if after then
				local low, high = s, after
				if s.h > after.h then low, high = after, s end
				local size = math.floor(math.min(joinSize, (high.h - low.h) / 2, (low.b - low.a) / 2))
				if low == s then
					join(s.b - size, s.h, size, s.b - size, s.h + size, C.island)
				else
					join(after.a, after.h, size, after.a + size, after.h + size, C.island)
				end
			end
			if not before then
				local size = math.min(ear, s.h // 2)
				join(s.a - size, 0, size, s.a - size, size, C.island)
			end
			if not after then
				local size = math.min(ear, s.h // 2)
				join(s.b, 0, size, s.b + size, size, C.island)
			end
		end
	end

	-- what the cards show ---------------------------------------------------------------------------------

	---@param player TopBarPlayer
	local function vitals(player, now)
		if player.visible or not player.seenAt or not player.alive then return player.hp, player.mp, false end
		local away = math.max(0, now - player.seenAt)
		local healing = math.max(0, now - (player.hpAt or player.seenAt))
		return math.min(player.maxHp, player.hp + player.hpRegen * healing),
			math.min(player.maxMp, player.mp + player.mpRegen * away), away > 1
	end

	local function itemName(token)
		local found = GameLocalizer.Find("#DOTA_Tooltip_ability_" .. token)
		if found ~= "" then return found end
		return (token:gsub("^item_", ""):gsub("_", " "))
	end

	local function wrapLines(label, size, limit)
		local lines = {}
		for part in label:gmatch("[^\n]+") do
			local line = ""
			for word in part:gmatch("%S+") do
				local longer = line == "" and word or line .. " " .. word
				if line ~= "" and measure(fonts.semi, size, longer).x > limit then
					lines[#lines + 1], line = line, word
				else
					line = longer
				end
			end
			lines[#lines + 1] = line
		end
		return lines
	end

	local function covered(x, y)
		for _, cover in ipairs(state.covers) do
			if x >= cover.x and x < cover.x + cover.w and y >= cover.y and y < cover.y + cover.h then return true end
		end
		return false
	end

	local function clipPieces(x, w, screen)
		for _, cover in ipairs(state.covers) do
			local right = cover.x + cover.w
			if x < right and x + w > cover.x then
				local pieces = { { Vec2(0, 0), Vec2(screen.x, cover.y) } }
				if x < cover.x then pieces[#pieces + 1] = { Vec2(0, cover.y), Vec2(cover.x, screen.y) } end
				if x + w > right then pieces[#pieces + 1] = { Vec2(right, cover.y), Vec2(screen.x, screen.y) } end
				return pieces
			end
		end
	end

	local function chargesNow(skill, now)
		if skill.restore and now >= skill.restore then return skill.charges + 1 end
		return skill.charges
	end

	local function chargeText(skill, now)
		local out = S.charges:format(chargesNow(skill, now))
		if skill.restore and skill.restore > now then out = out .. ", " .. S.nextCharge:format(seconds(skill.restore - now) .. S.sec) end
		return out
	end

	---@param player TopBarPlayer
	---@param wanted string[]
	local function carried(player, wanted)
		for _, name in ipairs(wanted) do
			for slot, item in pairs(player.items) do
				if item.name == name and (slot <= 8 or slot == 16) then return item end
			end
		end
	end

	local function keyItems(player)
		if player.keyedAt == state.scans then return player.keyed end
		if state.pickedAt ~= state.scans then
			local picked = {}
			for _, name in ipairs(ui.items:ListEnabled()) do picked[name] = true end
			state.picked, state.pickedAt = picked, state.scans
		end
		local result = {}
		for _, entry in ipairs(KEY_ITEMS) do
			if state.picked[entry.name] then result[#result + 1] = carried(player, entry.items) end
		end
		player.keyed, player.keyedAt = result, state.scans
		return result
	end

	---@param player TopBarPlayer
	local function skillNamed(player, name)
		for _, skill in ipairs(player.abilities) do
			if skill.name == name then return skill, false end
		end
		for _, item in pairs(player.items) do
			if item.name == name then return item, true end
		end
	end

	local function readTeleports()
		local found = {}
		local now = GameRules.GetGameTime()
		for _, entry in pairs(LIB_HEROES_DATA and LIB_HEROES_DATA.teleport_time or {}) do
			if entry.target and entry.end_time and entry.end_time > now and Entity.IsNPC(entry.target) then
				local index = Entity.GetIndex(entry.target)
				local known = state.teleports[index]
				local total = known and known.ends == entry.end_time and known.total or entry.end_time - now
				found[index] = { ends = entry.end_time, total = math.max(0.1, total) }
			end
		end
		state.teleports = found
	end

	-- tooltip text is only built for what the cursor is on, so these are asked before formatting it
	local function over(x, y, w, h)
		local cx, cy = state.cursorX, state.cursorY
		return state.pass == 1 and cx >= x and cx < x + w and cy >= y and cy < y + h
	end

	local function overRound(cx, cy, r) return over(cx - r, cy - r, r * 2, r * 2) end

	local function hint(label) state.hint = label end

	local function clickable(area)
		if state.pass == 1 then state.clickAreas[#state.clickAreas + 1] = area end
	end

	-- marks ------------------------------------------------------------------------------------------------

	-- an activity ring with art inside, filled as far as the wait is done
	function view.ring(key, cx, cy, r, art, done, color, tint, label, labelSize)
		local pop = view.spring("pop" .. key, 1, 0.32, 0.5)
		r = math.max(1, math.floor(r * pop + 0.5))
		local width = math.max(2, px(2.4))
		local center = Vec2(cx, cy)
		Render.Circle(center, r - width / 2, fade(color, 0.24), width, 0, 1.0, false, 40)
		if done >= 0.995 then
			Render.Circle(center, r - width / 2, color, width, 0, 1.0, false, 40)
		elseif done > 0 then
			Render.Circle(center, r - width / 2, color, width, 270, done, true, 40)
		end
		local inner = r - width - px(1)
		if art then icon(art, cx - inner, cy - inner, inner * 2, inner * 2, tint, inner) end
		if label then text(label, labelSize or 10, cx, cy, C.label, 0.5, fonts.bold, true) end
	end

	-- bounces a mark the moment its wait ends
	function view.ready(key, waiting)
		if not waiting and view.waiting[key] then view.kick("pop" .. key, 5) end
		view.waiting[key] = waiting
	end

	local function chargeBadge(skill, cx, cy, now)
		local count = chargesNow(skill, now)
		if count <= 0 then return end
		Render.FilledCircle(Vec2(cx, cy), px(6), C.surface2, 0, 1.0, 20)
		text(tostring(count), 9, cx, cy, C.label, 0.5, fonts.bold)
	end

	-- a spell or item on a mark: green or red ring when ready by side, blue without mana
	local function skillMark(key, player, skill, art, cx, cy, r, now, isItem)
		if not isItem and skill.level == 0 then
			view.ring(key, cx, cy, r, art, 0, C.label3, C.dim)
			return
		end
		local _, mana = vitals(player, now)
		local left = skill.ready - now
		local starved = skill.mana > mana
		view.ready(key, left > 0)
		local recharging = skill.charged and skill.restore and skill.restore > now and chargesNow(skill, now) > 0
		if left > 0 then
			view.ring(key, cx, cy, r, art, skill.length > 0 and 1 - left / skill.length or 0, C.label, C.dim, seconds(left), 10)
		elseif recharging then
			view.ring(key, cx, cy, r, art, 1 - (skill.restore - now) / skill.restoreLength, C.yellow, C.white)
		else
			local color = starved and C.blue or player.team == state.myTeam and C.green or C.red
			view.ring(key, cx, cy, r, art, 1, color, starved and Color(90, 130, 230, 255) or C.white)
		end
		if skill.charged then chargeBadge(skill, cx + r - px(3), cy + r - px(3), now) end
	end

	local function artOf(name)
		if name:find("^item_") then return itemImage(name) end
		return spellImage(name)
	end

	local function teleportScroll(key, player, cx, cy, r, now)
		local scroll = player.items[15]
		local art = itemImage("item_tpscroll")
		if not scroll then
			view.ring(key, cx, cy, r, art, 0, C.red, C.dim)
			return
		end
		local left = math.max(0, scroll.ready - now)
		view.ready(key, left > 0)
		if left > 0 then
			view.ring(key, cx, cy, r, art, scroll.length > 0 and 1 - left / scroll.length or 0, C.label, C.dim, seconds(left), 9)
		else
			view.ring(key, cx, cy, r, art, 1, C.teal, C.white)
		end
	end

	-- gold coin: yellow ring when buyback is off cooldown, red with what is left while it is not
	local function buybackMark(key, player, cx, cy, r, now)
		local cooling = player.buyback > 0
		view.ready(key, cooling)
		if cooling then
			local total = state.buybackCooldown or BUYBACK_COOLDOWN
			local label = player.buyback >= 60 and math.ceil(player.buyback / 60) .. "m" or seconds(player.buyback)
			view.ring(key, cx, cy, r, image(BUYBACK_ART), 1 - player.buyback / total, C.red, C.dim, label, 9)
			if overRound(cx, cy, r) then hint(S.buybackIn:format(clockText(player.buyback))) end
		else
			view.ring(key, cx, cy, r, image(BUYBACK_ART), 1, C.yellow, C.white)
			if overRound(cx, cy, r) then hint(S.buybackReady) end
		end
	end

	-- index 1 is the left mark (ult), 2 the right one (teleport)
	---@param player TopBarPlayer
	local function heroMark(player, index, cx, cy, r, now)
		local key = "mark" .. player.id .. "_" .. index
		local picks = state.picks[player.id]
		local pick = picks and picks[index]
		if pick then
			local skill, isItem = skillNamed(player, pick)
			if not skill then
				view.ring(key, cx, cy, r, artOf(pick), 0, C.label3, C.dim)
				if overRound(cx, cy, r) then hint(S.notCarried:format(itemName(pick))) end
			else
				skillMark(key, player, skill, artOf(pick), cx, cy, r, now, isItem)
				if overRound(cx, cy, r) then
					local left = skill.ready - now
					hint(itemName(pick) .. ": " .. (not isItem and skill.level == 0 and S.notLearned
						or skill.charged and chargeText(skill, now) or left > 0 and seconds(left) .. S.sec or S.ready))
				end
			end
		elseif index == 1 then
			local ult = player.ult
			if not ult then return end
			skillMark(key, player, ult, spellImage(ult.name), cx, cy, r, now, false)
			if overRound(cx, cy, r) then
				local left = ult.ready - now
				hint(itemName(ult.name) .. ": " .. (ult.level == 0 and S.notLearned
					or ult.charged and chargeText(ult, now) or left > 0 and seconds(left) .. S.sec or S.ready))
			end
		else
			teleportScroll(key, player, cx, cy, r, now)
			if overRound(cx, cy, r) then hint(player.items[15] and S.tpName or S.noTp) end
		end
		player.marks = player.marks or {}
		local area = player.marks[index]
		if not area then
			area = {}
			area.run = function()
				view.kick("pop" .. key, -4)
				local open = state.picker
				if open and open.id == player.id and open.index == index then
					state.picker = nil
				else
					state.picker = { id = player.id, index = index, cx = area.x + area.w // 2, top = area.y + area.h + px(6) }
				end
			end
			player.marks[index] = area
		end
		area.x, area.y, area.w, area.h = cx - r, cy - r, r * 2, r * 2
		clickable(area)
	end

	local function runeIcon(path, cx, cy, r)
		local handle = image("panorama/images/" .. path .. "_png.vtex_c")
		if not handle then return end
		local size = Render.ImageSize(handle)
		local part = (size and size.x > size.y and size.x > 0) and size.y / size.x or 1
		Render.Image(handle, Vec2(cx - r, cy - r), Vec2(r * 2, r * 2), C.white, r, Enum.DrawFlags.RoundCornersAll,
			Vec2(0, 0), Vec2(part, 1))
	end

	---@param player TopBarPlayer
	local function runeMark(player, cx, cy, r, now)
		local active = player.rune
		if active and active.die > now and player.alive then
			local rune = POWER_RUNES[active.type]
			local left = active.die - now
			Render.FilledCircle(Vec2(cx, cy), r + px(1), C.island, 0, 1.0, 24)
			runeIcon(rune[1], cx, cy, r - px(2))
			Render.Circle(Vec2(cx, cy), r - px(1), rune[2], math.max(1, px(2)), 270,
				math.max(0.01, left / math.max(1, active.length)), true, 32)
			if overRound(cx, cy, r) then hint(S.runeActive:format(S.rune[active.type], seconds(left) .. S.sec)) end
			return true
		end
		local bottled = player.bottled
		if not bottled then return end
		local rune = POWER_RUNES[bottled.type]
		local left = bottled.since and bottled.since + rules().bottleHold - now
		if left and left <= 0 then return end
		Render.FilledCircle(Vec2(cx, cy), r + px(1), C.island, 0, 1.0, 24)
		runeIcon(rune[1], cx, cy, r - px(2))
		Render.Circle(Vec2(cx, cy), r - px(1), C.label2, math.max(1, px(1.4)), 270,
			left and math.max(0.01, left / rules().bottleHold) or 1, true, 32)
		if overRound(cx, cy, r) then
			hint(S.runeBottled:format(S.rune[bottled.type]) .. "\n"
				.. (left and S.runeUses:format(seconds(left) .. S.sec) or S.runeUnknown))
		end
		return true
	end

	-- bars -------------------------------------------------------------------------------------------------

	local function healthColor(player) return player.team == state.myTeam and C.green or C.red end

	local function barLength(amount, max, w)
		return math.floor(w * math.max(0, math.min(1, amount / math.max(1, max))))
	end

	local function capsule(x, y, w, h, value, max, color, seen, trail, label)
		box(x, y, w, h, C.fill, h / 2)
		local full = barLength(value, max, w)
		if trail then
			local lost = barLength(trail * max, max, w)
			if lost > full then box(x, y, math.max(lost, h), h, C.trail, h / 2) end
		end
		if full > 0 then box(x, y, math.max(full, h), h, seen and fade(color, 0.45) or color, h / 2) end
		if seen then
			local solid = barLength(seen, max, w)
			if solid > 0 then box(x, y, math.max(solid, h), h, color, h / 2) end
		end
		if label then text(label, h / unit - 1.5, x + w / 2, y + h / 2, C.label, 0.5, fonts.bold, true) end
	end

	-- bar heights in units, growing while numbers are wanted
	local function barHeights(alt)
		local health = view.spring("hpText", (alt or ui.barText:Get("Health")) and 1 or 0, 0.3, 0.9)
		local mana = view.spring("mpText", (alt or ui.barText:Get("Mana")) and 1 or 0, 0.3, 0.9)
		return health > 0.6, mana > 0.6, 4 + 7 * health, 3 + 7 * mana
	end

	-- cards ------------------------------------------------------------------------------------------------

	-- rows a team's cards need, in units, and where each starts
	local function cardLayout(side, alt, rows)
		local showHealth, showMana, healthH, manaH = barHeights(alt)
		rows.showHealth, rows.showMana, rows.healthH, rows.manaH = showHealth, showMana, healthH, manaH
		rows.counts, rows.marks, rows.items, rows.worth = nil, nil, nil, nil
		local y = 7 + L.portrait
		rows.health = y + 3
		rows.mana = rows.health + healthH + 2
		y = rows.mana + manaH + 2
		if ui.card:Get("Last Hits") then
			rows.counts = y + 6
			y = y + 12
		end
		if ui.card:Get("Ultimate") or ui.card:Get("TP") or ui.card:Get("Buyback") then
			rows.marks = y + 14
			y = y + 28
		end
		if ui.card:Get("Key Items") then
			for _, player in ipairs(side) do
				if #keyItems(player) > 0 then
					rows.items = y + 2
					y = y + 18
					break
				end
			end
		end
		if ui.card:Get("Net Worth") then
			rows.worth = y + 6
			y = y + 13
		end
		rows.height = y + 6
		return rows
	end

	local function keyItemRow(player, x, y, w, now)
		local items = keyItems(player)
		local count = #items
		if count == 0 then return end
		local shown = count > 3 and 2 or count
		local cells = math.min(3, count)
		local iw, ih, gap = px(20), px(15), px(2)
		local at = x + (w - cells * iw - (cells - 1) * gap) // 2
		for i = 1, shown do
			local item = items[i]
			local left = item.ready - now
			icon(itemImage(item.name), at, y, iw, ih, left > 0 and C.dim or C.white, px(4))
			if left > 0 then text(seconds(left), 9, at + iw / 2, y + ih / 2, C.label, 0.5, fonts.bold, true) end
			if over(at, y, iw, ih) then hint(itemName(item.name) .. (left > 0 and ": " .. seconds(left) .. S.sec or "")) end
			at = at + iw + gap
		end
		if count > shown then
			box(at, y, iw, ih, C.surface2, px(4))
			text("+" .. (count - shown), 9, at + iw / 2, y + ih / 2, C.label2, 0.5, fonts.bold)
			if over(at, y, iw, ih) then
				local names = {}
				for rest = shown + 1, count do names[#names + 1] = itemName(items[rest].name) end
				hint(table.concat(names, ", "))
			end
		end
	end

	-- which way each hero's top bar art looks; splice.py fills these in from portrait_facing.txt
	local function heroSet(names)
		local found = {}
		for name in names:gmatch("%S+") do found["npc_dota_hero_" .. name] = true end
		return found
	end
	local LOOKS_RIGHT, LOOKS_LEFT = heroSet("ancient_apparition antimage axe bane batrider beastmaster brewmaster chaos_knight dark_seer dazzle death_prophet dragon_knight earthshaker elder_titan ember_spirit enchantress faceless_void grimstroke gyrocopter invoker jakiro kez kunkka leshrac life_stealer lone_druid lycan mars meepo muerta naga_siren necrolyte night_stalker ogre_magi pangolier phoenix puck rattletrap razor ringmaster sand_king shredder silencer snapfire storm_spirit tinker tiny troll_warlord tusk vengefulspirit weaver winter_wyvern witch_doctor zuus"), heroSet("abaddon abyssal_underlord alchemist arc_warden bristleback dark_willow dawnbreaker drow_ranger furion hoodwink huskar juggernaut keeper_of_the_light lina luna magnataur mirana morphling nyx_assassin oracle primal_beast pudge pugna rubick shadow_demon shadow_shaman slardar slark sven techies tidehunter ursa void_spirit")

	-- Radiant should look right and Dire left, across the bar at the other team
	local function facesAway(player)
		if player.team == RADIANT then return LOOKS_LEFT[player.name] == true end
		return LOOKS_RIGHT[player.name] == true
	end

	---@param player TopBarPlayer
	local function portrait(player, x, y, w, h, now)
		local seen = player.seenAt ~= nil
		local fogged = not player.visible and seen and now - player.seenAt > 1
		local teleport = player.index and state.teleports[player.index]
		teleport = teleport and teleport.ends > now and teleport or nil
		local radius = px(8)

		local hover = view.shown("lift" .. player.id, state.hovered == player, 0.3, 0.7)
		local press = view.spring("press" .. player.id, 1, 0.3, 0.55)
		local scale = press * (1 + 0.07 * hover)
		if scale ~= 1 then
			local cx, cy = x + w / 2, y + h / 2
			w, h = math.floor(w * scale + 0.5), math.floor(h * scale + 0.5)
			x, y = math.floor(cx - w / 2 + 0.5), math.floor(cy - h / 2 + 0.5)
		end

		if not seen then
			box(x, y, w, h, C.surface, radius)
			icon(heroImage(player.name), x, y, w, h, Color(60, 60, 66, 255), radius, facesAway(player))
			glyph("\u{f070}", 13, x + w // 2, y + h // 2, C.label2)
			return
		end

		local light = view.spring("light" .. player.id, (not player.alive or teleport) and 0.3 or fogged and 0.45 or 1, 0.45, 1)
		local level = math.floor(255 * math.max(0, math.min(1, light)) / 5) * 5
		icon(heroImage(player.name), x, y, w, h, Color(level, level, level, 255), radius, facesAway(player))

		if player.tier and ui.card:Get("Dota Plus Badge") then
			local side = player.team == RADIANT and "radiant" or "dire"
			icon(image("panorama/images/hud/reborn/top_bar_hero_" .. side .. "_badge_" .. player.tier .. "_psd.vtex_c"),
				x, y, w, math.floor(w * 47 / 69), C.white, radius)
		end

		-- Radiant's Dota Plus medal sits in the bottom left corner, so on that side the level and prizes swap
		local radiant = player.team == RADIANT
		local levelX = radiant and x + w - px(17) or x + px(2)
		box(levelX, y + h - px(13), px(15), px(11), Color(0, 0, 0, 185), px(5))
		view.roll("level" .. player.id, tostring(player.level), 8.5, levelX + px(7.5), y + h - px(7.5), C.label, 0.5)

		local streak = ui.card:Get("Status Icons") and not player.gone and player.streak >= 3 and player.streak
		local banner = view.shown("streak" .. player.id, streak, 0.45, 0.6)
		if streak then view.streaks[player.id] = streak end
		if player.smoked then
			icon(itemImage("item_smoke_of_deceit"), x + px(2), y + px(streak and 13 or 2), px(16), px(12), C.white, px(3))
		end
		if ui.card:Get("Status Icons") then
			local up, prizeX = y + h - px(13), radiant and x + px(2) or x + w - px(17)
			for _, wanted in ipairs(PRIZES) do
				for slot, item in pairs(player.items) do
					if item.name == wanted and slot <= 8 then
						icon(itemImage(wanted), prizeX, up, px(15), px(11), C.white, px(3))
						if over(prizeX, up, px(15), px(11)) then hint(itemName(wanted)) end
						up = up - px(12)
						break
					end
				end
			end
		end
		local rune = ui.card:Get("Power Runes") and runeMark(player, x + w - px(9), y + px(9), px(9), now)

		local cx, cy = x + w // 2, y + h // 2
		if teleport then
			local left = teleport.ends - now
			local color = player.team == state.myTeam and C.teal or C.orange
			view.ring("tp" .. player.id, cx, cy, px(15), itemImage("item_tpscroll"), 1 - left / teleport.total, color, C.white,
				string.format("%.1f", left), 10)
			if over(x, y, w, h) then hint(S.teleporting:format(string.format("%.1f", left) .. S.sec)) end
		elseif player.respawn > 0 then
			view.roll("respawn" .. player.id, seconds(player.respawn), 18, cx, cy, C.label, 0.5)
			if player.buyback == 0 then icon(image(BUYBACK_ART), x + w - px(17), y + px(3), px(14), px(14), C.white, 0) end
		elseif fogged and ui.card:Get("Last Seen") then
			local away = now - player.seenAt
			local color = away >= MISSING_DANGER and C.red or away >= MISSING_WARN and C.yellow or C.label
			glyph("\u{f070}", 11, cx, cy - px(6), color)
			text(away < 100 and seconds(away) or clockText(away), 12, cx, cy + px(7), color, 0.5, fonts.bold, true)
		end

		if player.team ~= state.myTeam and player.visible and player.alive and player.hp < player.maxHp * LOW_HEALTH then
			local beat = 0.35 + 0.65 * math.abs(math.sin(os.clock() * 5))
			outline(x, y, w, h, fade(C.red, beat), radius, math.max(2, px(2)))
		end

		if banner > 0.02 then
			local count = view.streaks[player.id]
			local label = S.streakShort:format(count)
			local bw = math.floor((textWidth(label, 8.5, fonts.bold) + px(10)) * math.min(1, banner))
			local bh = px(11)
			-- off centre while a rune or the buyback coin holds the top right corner, but not into the next card
			local coin = player.respawn > 0 and player.buyback == 0 and not teleport
			local aside = view.shown("aside" .. player.id, rune or coin, 0.35, 0.8)
			local middle = cx - bw // 2
			local left = math.max(x - px(3), math.min(middle, x + w - px(19) - bw))
			local bx, by = math.floor(middle + (left - middle) * aside + 0.5), y + px(1)
			local from = count >= 8 and C.purple or count >= 5 and C.red or C.orange
			local to = count >= 5 and C.pink or C.red
			Render.Gradient(Vec2(bx, by), Vec2(bx + bw, by + bh), from, to, from, to, bh / 2, Enum.DrawFlags.RoundCornersAll)
			if banner > 0.8 then text(label, 8.5, bx + bw // 2, by + bh / 2, C.label, 0.5, fonts.bold) end
			if over(bx, by, bw, bh) then hint(S.streak:format(count)) end
		end
	end

	---@param player TopBarPlayer
	local function drawCard(player, rows, x, w, top, now)
		local py, ph = top + px(7), px(L.portrait)
		local box_ = player.box or {}
		box_.x, box_.y, box_.w, box_.h = x, py, w, ph
		player.box, state.rects[player.id] = box_, box_

		portrait(player, x, py, w, ph, now)
		box(x + px(12), top + px(2), w - px(24), px(3), player.color, px(1.5))

		local seen = player.seenAt ~= nil
		if not seen then return end
		local alive = player.alive
		local hp, mp, guessed = vitals(player, now)
		local mark = guessed and "~" or ""
		local health = alive and hp / math.max(1, player.maxHp) or 0
		local shownHealth = view.spring("hp" .. player.id, health, 0.35, 1)
		capsule(x + px(2), top + px(rows.health), w - px(4), px(rows.healthH), shownHealth * player.maxHp, player.maxHp,
			healthColor(player), guessed and alive and player.hp or nil, view.spring("trail" .. player.id, health, 1.1, 1),
			rows.showHealth and alive and mark .. string.format("%.0f", hp) or nil)
		capsule(x + px(2), top + px(rows.mana), w - px(4), px(rows.manaH), alive and mp or 0, player.maxMp, C.blue,
			guessed and alive and player.mp or nil, nil, rows.showMana and alive and mark .. string.format("%.0f", mp) or nil)

		if rows.counts and player.lasthits then
			local cy = top + px(rows.counts)
			text(player.lasthits .. " / " .. player.denies, 9, x + w / 2, cy, C.label2, 0.5, fonts.medium)
			if over(x, cy - px(6), w, px(12)) then hint(S.lastHits:format(player.lasthits, player.denies)) end
		end
		if rows.marks then
			local cy = top + px(rows.marks)
			if ui.card:Get("Buyback") then buybackMark("bb" .. player.id, player, x + px(9.5), cy, px(9.5), now) end
			if ui.card:Get("Ultimate") then heroMark(player, 1, x + w // 2, cy, px(12.5), now) end
			if ui.card:Get("TP") then heroMark(player, 2, x + w - px(9.5), cy, px(9.5), now) end
		end
		if rows.items then keyItemRow(player, x, top + px(rows.items), w, now) end
		if rows.worth then
			local value = (player.estimated and "~" or "") .. goldText(player.networth)
			text(value, 9.5, x + w / 2, top + px(rows.worth), C.yellow, 0.5)
		end
	end

	-- disconnected players hang a countdown under their own card
	---@param player TopBarPlayer
	local function drawAway(player, x, w, y, presence)
		local cx, cy = x + w // 2, y + px(11)
		view.alpha(presence)
		box(x + px(2), y + px(2), w - px(4), px(18), fade(C.red, 0.22), px(9))
		if player.left then
			glyph("\u{f08b}", 10, cx, cy, C.red)
			if over(x, y, w, px(20)) then hint(S.abandoned) end
		elseif player.away then
			glyph("\u{f1e6}", 9, x + px(14), cy, C.red)
			view.roll("away" .. player.id, clockText(player.away), 10.5, cx + px(8), cy,
				player.away < 60 and C.red or C.yellow, 0.5)
			if over(x, y, w, px(20)) then hint(S.abandonsIn:format(clockText(player.away))) end
		end
		view.alpha(1)
	end

	-- center -----------------------------------------------------------------------------------------------

	local function roshanCard(since)
		local card = { kind = "roshan", image = ROSHAN_ART, alive = Roshan:is_alive() }
		if card.alive then
			local hp = math.max(0, Roshan:get_hp() or 0)
			local entity = Roshan:get_entity()
			state.roshanMax = entity and Entity.GetMaxHealth(entity) or math.max(state.roshanMax, hp)
			card.hit = Roshan:is_under_attack()
			card.ratio = hp / math.max(1, state.roshanMax)
			card.color = card.hit and C.orange or C.red
			card.main = string.format("%.0f", hp)
			local position = Roshan:get_position()
			card.sub = S.roshan
			if position and (position.x ~= 0 or position.y ~= 0) then card.sub = position.y > 0 and S.topPit or S.bottomPit end
			local move = Roshan:get_time_till_next_move()
			card.note = move and move > 0 and clockText(move) or nil
		elseif since then
			local early, late = roshanWindow()
			card.ratio = math.min(1, since / late)
			card.color = since < early and C.label2 or C.yellow
			card.main = clockText(since < early and early - since or math.max(0, late - since))
			card.sub = since < early and S.respawn or S.mayBeUp
		else
			return nil
		end
		return card
	end

	local function tormentorCapacity()
		if not KV_LIB then return nil end
		local function read(key)
			return tonumber(KV_LIB:GetAbilitySpecialValue("miniboss_unyielding_shield", key) or "")
		end
		local base, growth = read("damage_absorb"), read("absorb_bonus_per_interval")
		if not base then return nil end
		return base + (growth or 0) * math.max(0, matchTime()) / 60
	end

	local function tormentorCard(now)
		local card = { kind = "tormentor", image = TORMENTOR_ART, alive = true, color = C.purple, sub = S.tormentor }
		local hp, max, estimated = tormentorHealth(now)
		if hp then
			card.hit = now - (state.tormentor.hitAt or -10) <= HIT_MEMORY
			card.ratio = hp / math.max(1, max)
			card.main = (estimated and "~" or "") .. string.format("%.0f", hp)
			return card
		end

		local killed = state.tormentor.killedAt
		local respawn, first = rules().tormentorRespawn, rules().tormentorFirst
		local left = killed and killed + respawn - now or first - math.max(0, matchTime())
		local late = killed and left + rules().tormentorExtra or 0
		if left <= 0 and late > 0 then
			card.alive, card.color, card.ratio = false, C.label2, 1
			card.main, card.sub = clockText(late), S.tormentorMay
		elseif left <= 0 then
			local full = tormentorCapacity()
			card.ratio, card.main = 1, full and "~" .. string.format("%.0f", full) or S.up
		else
			card.alive, card.color = false, C.label2
			card.ratio = 1 - left / (killed and respawn or first)
			card.main, card.sub = clockText(left), killed and S.tormentorRespawn or S.tormentorSpawns
		end
		return card
	end

	-- the two bosses as cards, rebuilt as often as the game is read
	local function bosses(now)
		if state.pause and state.pause.bosses then return state.pause.bosses end
		if state.bossesAt ~= state.scans then
			local died = Roshan and Roshan:get_die_time() or -1
			local since = died > 0 and now - died or nil
			state.bossCards = { ui.center:Get("Roshan") and Roshan and roshanCard(since) or nil,
				ui.center:Get("Tormentor") and tormentorCard(now) or nil }
			state.bossesAt = state.scans
		end
		if state.pause then state.pause.bosses = state.bossCards end
		return state.bossCards
	end

	local function bossArt(card, x, y, size, radius)
		box(x, y, size, size, C.surface2, radius)
		icon(image(card.image), x, y, size, size, card.alive and C.white or C.dim, radius)
		if card.hit then
			local beat = math.abs(math.sin(os.clock() * 6))
			outline(x - 1, y - 1, size + 2, size + 2, fade(card.color, 0.35 + 0.65 * beat), radius, math.max(1, px(1.8)))
		end
	end

	local function bossBar(card, key, x, y, w)
		capsule(x, y, w, px(4), view.spring(key, card.ratio, 0.6, 1), 1, card.color)
	end

	local function drawBosses(x, y, w, h, cards)
		local roshan, tormentor = cards[1], cards[2]
		local first, other = roshan, tormentor
		if state.bossPick == "tormentor" then first, other = tormentor, roshan end
		local second
		if roshan and roshan.hit and tormentor and tormentor.hit then
			first, second, other = roshan, tormentor, nil
		elseif other and other.hit then
			first, other = other, first
		end
		if not first then first, other = other, nil end
		if not first then return end

		local mode = second and "both" or first.kind
		if mode ~= state.bossMode then
			state.bossMode = mode
			view.set("bossSwap", 0)
		end
		local swap = view.spring("bossSwap", 1, 0.45, 0.75)

		local cursorX, cursorY = state.cursorX, state.cursorY
		local pointed = cursorX >= x and cursorX < x + w and cursorY >= y and cursorY < y + h
		local lit = view.shown("bossLit", pointed and other, 0.25, 1)
		box(x, y, w, h, C.surface, px(14))
		if lit > 0.01 then box(x, y, w, h, fade(C.white, 0.05 * lit), px(14)) end

		local base = view.opacity * view.current
		local slide = math.floor((1 - swap) * px(14))
		Render.SetGlobalAlpha(base * math.max(0, math.min(1, swap)))
		if second then
			-- both under attack: half each
			local half = w // 2
			for side, card in ipairs({ first, second }) do
				local left = x + (side - 1) * half
				bossArt(card, left + px(6), y + px(7), px(24), px(8))
				if card.main:find(":", 1, true) then
					view.roll("boss" .. side, card.main, 12.5, left + px(36), y + px(19), card.color, 0)
				else
					text(card.main, 12.5, left + px(36), y + px(19), card.color, 0, fonts.bold)
				end
				bossBar(card, "boss" .. side, left + px(6), y + px(36), half - px(12))
			end
		else
			local art = px(34)
			bossArt(first, x + px(6) + slide, y + px(6), art, px(10))
			local from = x + art + px(14) + slide
			local to = x + w - (other and px(48) or px(10)) + slide
			-- health changes all the time and only ticks; respawn clocks slide
			local color = first.hit and first.color or C.label
			if first.main:find(":", 1, true) then
				view.roll("bossMain", first.main, 15, from, y + px(13), color, 0)
			else
				text(first.main, 15, from, y + px(13), color, 0, fonts.bold)
			end
			if first.note then view.roll("bossNote", first.note, 10, to, y + px(13), C.label2, 1, fonts.medium) end
			Render.PushClip(Vec2(from, y), Vec2(to, y + h), true)
			text(first.sub, 9.5, from, y + px(26), C.label2, 0, fonts.medium)
			Render.PopClip()
			bossBar(first, "boss1", from, y + px(35), to - from)
		end
		Render.SetGlobalAlpha(base)

		if other and not second then
			-- the other boss as a button: tap the card to bring it forward
			local size = math.floor(px(26) * view.spring("bossOtherPop", pointed and 1.08 or 1, 0.3, 0.6))
			local cx, cy = x + w - px(19), y + px(18)
			box(x + w - px(39), y + px(9), 1, h - px(18), C.fill)
			bossArt(other, cx - size // 2, cy - size // 2, size, px(9))
			bossBar(other, "bossOther", cx - px(13), y + px(35), px(26))
			if state.pass == 1 then state.bossArea = { x = x, y = y, w = w, h = h, other = other.kind } end
			if over(cx - px(14), y + px(4), px(28), h - px(8)) then
				hint((other.kind == "roshan" and S.roshan or S.tormentor) .. ": " .. other.main .. "\n" .. S.clickShow)
			end
		end
	end

	-- a pill of icon and number; `pair` puts one rune each side of a shared timer
	local function chipWidth(entry)
		return textWidth(entry.label, 10.5, fonts.bold) + px(entry.pair and 44 or 28)
	end

	local function chip(x, y, entry)
		local w, h = chipWidth(entry), px(20)
		box(x, y, w, h, C.surface, h / 2)
		if entry.pair then
			for side, charged in ipairs(entry.pair) do
				local ix = side == 1 and x + px(3) or x + w - px(17)
				if charged then Render.FilledCircle(Vec2(ix + px(7), y + h // 2), px(8), fade(C.yellow, 0.25), 0, 1.0, 24) end
				icon(image(entry.image), ix, y + px(3), px(14), px(14), charged and C.white or C.dim, px(7))
			end
			view.roll(entry.key, entry.label, 10.5, x + w / 2, y + h / 2, entry.color, 0.5)
		else
			if entry.image then
				icon(image(entry.image), x + px(4), y + px(3), px(14), px(14), C.white, px(4))
			else
				glyph(entry.code, 10, x + px(11), y + h / 2, entry.color)
			end
			view.roll(entry.key, entry.label, 10.5, x + px(21), y + h / 2, entry.color, 0)
		end
		if over(x, y, w, h) then hint(entry.tip) end
		return w
	end

	local function chipList(now)
		if view.chipsAt == state.scans then return view.chips end
		local chips = {}
		local function bounty(side, name)
			local count, guess = state.bounty.count[side] or 0, state.bounty.guess[side]
			return { key = "bounty" .. side, image = "panorama/images/hud/timer/bounty_rune_png.vtex_c",
				label = (guess and "~" or "") .. count, color = count > 0 and C.yellow or C.label2,
				tip = S.bounty:format(name, count) .. (guess and "\n" .. S.bountyGuess or "") }
		end
		if ui.center:Get("Bounty Runes") then chips[#chips + 1] = bounty(RADIANT, S.radiant) end
		if ui.center:Get("Wisdom Shrines") then
			local ready = state.wisdom.ready
			local every = rules().wisdom
			local left = every - math.max(0, matchTime()) % every
			local function says(side, name) return ready[side] and S.charged:format(name) or nil end
			local charged, dire = says(RADIANT, S.radiant), says(DIRE, S.dire)
			if dire then charged = charged and charged .. ", " .. dire or dire end
			chips[#chips + 1] = { key = "wisdom", image = "panorama/images/hud/timer/widsom_rune_png.vtex_c",
				label = clockText(left), color = C.label, pair = { ready[RADIANT] or false, ready[DIRE] or false },
				tip = S.wisdom:format(clockText(left)) .. (charged and "\n" .. charged or "") }
		end
		if ui.center:Get("Bounty Runes") then chips[#chips + 1] = bounty(DIRE, S.dire) end
		if ui.center:Get("Missing Count") then
			local missing = 0
			for _, player in ipairs(state.sides[state.myTeam == RADIANT and DIRE or RADIANT]) do
				if player.alive and not player.visible and (not player.seenAt or now - player.seenAt > 3) then
					missing = missing + 1
				end
			end
			if missing > 0 then
				chips[#chips + 1] = { key = "missing", code = "\u{f070}", label = tostring(missing),
					color = missing >= 3 and C.red or C.yellow, tip = S.missing }
			end
		end
		view.chips, view.chipsAt = chips, state.scans
		return chips
	end

	local function drawChips(x, y, w, chips)
		local total = -px(4)
		for _, entry in ipairs(chips) do total = total + chipWidth(entry) + px(4) end
		local at = x + (w - total) // 2
		for _, entry in ipairs(chips) do at = at + chip(at, y, entry) + px(4) end
	end

	-- who holds the aegis and for how much longer
	local function aegisHolder()
		if not ui.center:Get("Aegis") then return end
		local died = Roshan and Roshan:get_die_time() or -1
		if died <= 0 then return end
		local since = GameRules.GetGameTime() - died
		if state.pause then since = state.pause.now - died end
		if since >= rules().aegis then return end
		for _, side in pairs(state.sides) do
			for _, player in ipairs(side) do
				for _, item in pairs(player.items) do
					if item.name == "item_aegis" then return player, rules().aegis - since end
				end
			end
		end
	end

	local function drawAegis(x, y, w, player, left)
		local h = px(24)
		box(x, y, w, h, C.surface, h / 2)
		icon(itemImage("item_aegis"), x + px(6), y + px(4), px(21), px(16), C.white, px(4))
		icon(heroImage(player.name), x + px(30), y + px(4), px(28), px(16), C.white, px(4))
		capsule(x + px(64), y + px(10), w - px(112), px(4), left, rules().aegis, C.yellow)
		view.roll("aegis", clockText(left), 11, x + w - px(8), y + h / 2, C.yellow, 1)
	end

	local function drawTimers(x, y, w)
		local count = #state.timers
		if count == 0 then return end
		local r, step = px(14), px(38)
		local at = x + w // 2 - step * (count - 1) // 2
		for i, timer in ipairs(state.timers) do
			local soon = timer.left <= 10
			local color = soon and C.yellow or C.label
			view.ring("timer" .. i, at, y + r, r, image(timer.image),
				math.max(0.01, 1 - timer.left / math.max(1, timer.every)), color, C.white)
			view.roll("timerText" .. i, clockText(timer.left), 9.5, at, y + r * 2 + px(7), soon and C.yellow or C.label2, 0.5,
				fonts.semi)
			if over(at - r, y, r * 2, r * 2 + px(13)) then
				hint(S.every:format(S.timer[timer.name], clockText(timer.every)))
			end
			at = at + step
		end
	end

	local function pauseInfo()
		local elapsed = os.clock() - state.pause.since
		local by = state.pausedBy and state.players[state.pausedBy]
		-- an enemy pause only holds your team off while one of the pausing team is disconnected
		local wait, pausing = 0, by and state.sides[by.team]
		if pausing then
			for _, player in ipairs(pausing) do
				if player.away then wait = rules().resumeDisconnect end
			end
		end
		local locked = by and by.team ~= state.myTeam and wait - elapsed or 0
		local who
		if by then
			who = by.owner ~= "" and by.owner or by.name and Engine.GetDisplayNameByUnitName(by.name) or S.somebody
		end
		-- the server's wait can be longer than what this client reads, and Dota says so when a resume fails
		return elapsed, by, locked, wait, who, locked <= 0 and state.pause.refused
	end

	-- while paused: who stopped the game and when your team may start it again
	local function drawPausedBy(x, y, w)
		local elapsed, by, locked, wait, who, refused = pauseInfo()
		local h = px(30)
		box(x, y, w, h, C.surface, h / 2)
		local cx, cy = x + px(16), y + h // 2
		local resuming = state.resuming and os.clock() - state.resuming.at < 1.5 and state.resuming.left
		if resuming then
			view.ring("unlock", cx, cy, px(11), nil, 1, C.green, nil, tostring(resuming), 10)
		elseif locked > 0 or refused then
			view.ring("unlock", cx, cy, px(11), nil, refused and 0 or 1 - locked / wait, C.red, nil)
			glyph("\u{f023}", 8, cx, cy, C.red)
		else
			view.ring("unlock", cx, cy, px(11), nil, 1, C.green, nil)
			glyph("\u{f04b}", 8, cx + px(1), cy, C.green)
		end
		local says = by and S.pausedBy:format(who) or S.pause
		Render.PushClip(Vec2(x + px(31), y), Vec2(x + w - px(8), y + h), true)
		text(says, 10, x + px(32), cy - px(6), C.label, 0, fonts.semi)
		local under
		if locked > 0 then
			under = S.canResumeIn:format(clockText(math.ceil(locked)))
		elseif refused then
			under = S.resumeRefused
		elseif by then
			under = S.canResume
		else
			under = S.matchTime:format(clockText(matchTime()))
		end
		text(under, 9, x + px(32), cy + px(7), (locked > 0 or refused) and C.red or C.label2, 0, fonts.medium)
		Render.PopClip()
		if over(x, y, w, h) then
			local auto = rules().autoResume
			local full = says .. "\n" .. under
			if auto and auto > elapsed then full = full .. "\n" .. S.autoResume:format(clockText(math.ceil(auto - elapsed))) end
			hint(full .. "\n" .. S.matchTime:format(clockText(matchTime())))
		end
	end

	local function teamWorth(team)
		local total, guessed = 0, false
		for _, player in ipairs(state.sides[team]) do
			total = total + player.networth
			guessed = guessed or player.estimated
		end
		return total, guessed
	end

	-- a shallow arc over the clock, ending well clear of the digits
	local function dayArc(cx, cy, fill, color)
		local center, radius, width = Vec2(cx, cy), px(40), math.max(1, px(2.2))
		Render.Circle(center, radius, C.fill, width, 210, 1 / 3, true, 64)
		Render.Circle(center, radius, color, width, 210, math.max(0.003, fill / 3), true, 64)
	end

	-- scores, clock and what the clock counts
	local function drawCore(x, w, top, now)
		local cx = x + w // 2
		local worth = ui.center:Get("Team Net Worth")
		for team = RADIANT, DIRE do
			local at = team == RADIANT and x + px(28) or x + w - px(28)
			local color = team == RADIANT and C.green or C.red
			view.roll("score" .. team, state.score[team], 23, at, top + px(worth and 22 or 28), color, 0.5)
			if worth then
				local total, guessed = teamWorth(team)
				text((guessed and "~" or "") .. goldText(total), 10.5, at, top + px(42), C.yellow, 0.5)
				if over(at - px(26), top + px(34), px(52), px(16)) then
					hint((guessed and S.worthSeen or S.worth):format(team == RADIANT and S.radiant or S.dire))
				end
			end
		end

		local show = ui.center:Get("Day/Night")
		if state.pause then
			local elapsed = os.clock() - state.pause.since
			glyph("\u{f04c}", 9, cx, top + px(13), C.orange)
			view.roll("clock", clockText(elapsed), 17, cx, top + px(31), C.orange, 0.5)
			text(S.paused, 8.5, cx, top + px(46), C.orange, 0.5, fonts.bold)
			if over(cx - px(28), top, px(56), px(54)) then hint(S.matchTime:format(clockText(matchTime()))) end
		elseif beforeHorn() then
			local ends = GameRules.GetStateTransitionTime()
			local left = math.max(0, ends - now)
			local whole = math.max(1, ends - GameRules.GetPreGameStartTime())
			dayArc(cx, top + px(46), 1 - left / whole, C.yellow)
			glyph("\u{f0a1}", 9, cx, top + px(15), C.yellow)
			view.roll("clock", clockText(math.ceil(left)), 17, cx, top + px(32), C.label, 0.5)
			text(S.toHorn, 8.5, cx, top + px(48), C.label2, 0.5, fonts.bold)
			if over(cx - px(24), top + px(10), px(48), px(42)) then hint(S.untilHorn) end
		else
			local tod = GameRules.GetTimeOfDay()
			local dawn, dusk = GameRules.GetDaytimeStart(), GameRules.GetNighttimeStart()
			local day = tod >= dawn and tod < dusk
			local progress = day and (tod - dawn) / (dusk - dawn) or ((tod - dusk) % 1) / (1 - (dusk - dawn))
			-- the flags stack: Phoenix's day wins over Luna's and Night Stalker's night
			local lit, sky = day, day and C.yellow or C.blue
			if GameRules.IsTemporaryDay() then
				lit, sky = true, C.orange
			elseif GameRules.IsTemporaryNight() or GameRules.IsNightstalkerNight() then
				lit, sky = false, C.purple
			end
			if show then
				dayArc(cx, top + px(46), progress, sky)
				glyph(lit and "\u{f185}" or "\u{f186}", 9, cx, top + px(15), sky)
			end
			view.roll("clock", clockText(matchTime()), 17, cx, top + px(32), C.label, 0.5)
			if show then
				local coming = day and C.blue or C.yellow
				local remaining = GameRules.GetNextCycleTime()
				local left = clockText(math.ceil(math.max(0, remaining)))
				local width = textWidth(left, 9.5, fonts.semi)
				glyph(day and "\u{f186}" or "\u{f185}", 8, cx - width // 2 - px(5), top + px(48), coming)
				view.roll("cycle", left, 9.5, cx + px(5), top + px(48), coming, 0.5, fonts.semi)
				if over(cx - px(24), top + px(38), px(48), px(16)) then hint(day and S.untilNight or S.untilDay) end
			end
		end
	end

	-- the stack under the clock: each part springs in and out and the island follows its height
	local function centerParts(now, alt)
		local parts = view.parts
		local chips = chipList(now)
		parts.chips.data, parts.chips.height = #chips > 0 and chips or parts.chips.data, 26
		parts.chips.on = #chips > 0

		local cards = bosses(now)
		local any = cards[1] or cards[2]
		parts.boss.data, parts.boss.on, parts.boss.height = any and cards or parts.boss.data, any ~= nil, 50

		local holder, left = aegisHolder()
		if holder then
			local data = parts.aegis.data or {}
			data[1], data[2], parts.aegis.data = holder, left, data
		end
		parts.aegis.on, parts.aegis.height = holder ~= nil, 28

		parts.paused.on, parts.paused.height = state.pause ~= nil, 34

		local mode = ui.timers:Get()
		parts.timers.on = (mode == 1 or mode == 0 and alt) and #state.timers > 0
		parts.timers.height = 46

		local height = 56
		for _, name in ipairs(view.order) do
			local part = parts[name]
			part.p = view.shown("part_" .. name, part.on, 0.42, 0.8)
			height = height + part.height * math.max(0, part.p)
		end

		local width = L.center
		if state.pause then width = 228 end
		if parts.timers.on then width = math.max(width, #state.timers * 38 + 16) end
		return width, height + 4
	end

	local function drawCenter(x, w, top, now)
		drawCore(x, w, top, now)
		local y = top + px(56)
		local inner, left = w - px(12), x + px(6)
		for _, name in ipairs(view.order) do
			local part = view.parts[name]
			local p = part.p
			if p > 0.02 then
				view.current = math.max(0, math.min(1, p * 1.4 - 0.4))
				view.alpha(view.current)
				local at = y - math.floor((1 - p) * px(10))
				if name == "chips" and part.data then
					drawChips(left, at, inner, part.data)
				elseif name == "boss" and part.data then
					drawBosses(left, at, inner, px(46), part.data)
				elseif name == "aegis" and part.data then
					drawAegis(left, at, inner, part.data[1], part.data[2])
				elseif name == "paused" and state.pause then
					drawPausedBy(left, at, inner)
				elseif name == "timers" then
					drawTimers(left, at + px(2), inner)
				end
				view.current = 1
				view.alpha(1)
			end
			y = y + math.floor(px(part.height) * math.max(0, p))
		end
	end

	-- hover card -------------------------------------------------------------------------------------------

	-- a rounded app-style icon with cooldown, missing mana and charges
	---@param skill TopBarSkill
	local function skillIcon(skill, handle, x, y, w, h, now, mana, size)
		local left = skill.ready - now
		local unlearned = skill.level == 0 and skill.charges == nil
		local tint = unlearned and C.dim or left > 0 and Color(100, 100, 106, 255)
			or (mana and skill.mana > mana) and Color(90, 130, 255, 255) or C.white
		local radius = math.floor(math.min(w, h) * 0.24)
		box(x, y, w, h, C.surface2, radius)
		icon(handle, x, y, w, h, tint, radius)
		if left > 0 then text(seconds(left), size, x + w / 2, y + h / 2, C.label, 0.5, fonts.bold, true) end
		if skill.charged then
			local wait = skill.restore and skill.restore - now or 0
			if wait > 0 and left <= 0 then
				capsule(x + px(3), y + h - px(5), w - px(6), px(3), skill.restoreLength - wait, skill.restoreLength, C.yellow)
			end
			chargeBadge(skill, x + w - px(5), y + px(5), now)
		elseif skill.charges and skill.charges > 1 then
			text(tostring(skill.charges), 9, x + w - px(2), y + h - px(6), C.label, 1, fonts.bold, true)
		end
	end

	local HOVER_W, HOVER_PAD = 252, 10

	local function spellGrid(count)
		local perRow = count > 6 and (count + 1) // 2 or math.max(1, count)
		local rows = count > perRow and 2 or 1
		local size = math.min(36, (HOVER_W - HOVER_PAD * 2 - 4 * (perRow - 1)) // perRow)
		return perRow, rows, size
	end

	local function carries(player)
		local backpack = player.items[6] or player.items[7] or player.items[8]
		local any = player.items[16] ~= nil or backpack ~= nil
		for index = 0, 5 do any = any or player.items[index] ~= nil end
		return any, backpack ~= nil
	end

	local function hoverHeight(player)
		if not player.seenAt then return 58 end
		local _, rows, size = spellGrid(#player.abilities)
		local any, backpack = carries(player)
		return 112 + rows * (size + 9) + (any and 79 or 0) + (backpack and 21 or 0) + 6
	end

	local function aghanim(name, owned, cx, cy, height)
		local handle = image("panorama/images/hud/reborn/aghsstatus_" .. name .. (owned and "_on" or "") .. "_psd.vtex_c")
		if not handle then return end
		local size = Render.ImageSize(handle)
		local width = size and size.y > 0 and height * size.x / size.y or height
		Render.Image(handle, Vec2(math.floor(cx - width / 2), math.floor(cy - height / 2)), Vec2(width, height),
			owned and C.white or Color(255, 255, 255, 110), 0)
	end

	local function hoverPill(left, row, label, color, code)
		local width = textWidth(label, 10, fonts.semi) + px(code and 24 or 14)
		box(left, row, width, px(18), C.surface, px(9))
		if code then glyph(code, 9, left + px(10), row + px(9), color) end
		text(label, 10, left + px(code and 18 or 7), row + px(9), color, 0)
		return left + width + px(4)
	end

	---@param player TopBarPlayer
	local function drawHover(player, x, y, now)
		local w, pad = px(HOVER_W), px(HOVER_PAD)
		local seen = player.seenAt ~= nil
		local title = player.name and Engine.GetDisplayNameByUnitName(player.name) or "?"
		local pw, ph = px(64), px(36)

		box(x + pad + px(14), y + px(5), pw - px(28), px(3), player.color, px(1.5))
		icon(heroImage(player.name), x + pad, y + px(11), pw, ph, seen and C.white or C.dim, px(9))
		local at = x + pad + pw + px(9)
		Render.PushClip(Vec2(at, y), Vec2(x + w - pad - px(46), y + px(58)), true)
		text(title, 13.5, at, y + px(18), C.label, 0, fonts.bold)
		if player.owner and player.owner ~= "" then text(player.owner, 10, at, y + px(36), C.label2, 0, fonts.medium) end
		Render.PopClip()

		if not seen then
			glyph("\u{f070}", 11, x + w - pad - px(12), y + px(26), C.label2)
			if over(x + w - pad - px(24), y + px(14), px(24), px(24)) then hint(S.notSeen) end
			return
		end

		local aghsX = x + w - pad - px(32)
		aghanim("scepter", player.scepter, aghsX, y + px(22), px(19))
		aghanim("shard", player.shard, aghsX, y + px(39), px(10))
		if over(aghsX - px(10), y + px(12), px(20), px(20)) then hint(S.scepter:format(player.scepter and S.yes or S.no)) end
		if over(aghsX - px(10), y + px(33), px(20), px(12)) then hint(S.shard:format(player.shard and S.yes or S.no)) end
		buybackMark("hoverbb", player, x + w - pad - px(10), y + px(26), px(10), now)

		-- net worth, score and how stale this is, as small pills
		local row = y + px(52)
		local cursor = hoverPill(x + pad, row, (player.estimated and "~" or "") .. goldText(player.networth), C.yellow,
			"\u{f51e}")
		if player.kda then cursor = hoverPill(cursor, row, player.kda, C.label) end
		if not player.visible and now - player.seenAt > 1 then
			hoverPill(cursor, row, seconds(now - player.seenAt) .. S.sec, C.label2, "\u{f070}")
		end

		row = y + px(76)
		local hp, mp, guessed = vitals(player, now)
		local mark = guessed and "~" or ""
		local alive = player.alive
		capsule(x + pad, row, w - pad * 2, px(15), alive and hp or 0, player.maxHp, healthColor(player),
			guessed and alive and player.hp or nil, nil,
			alive and mark .. string.format("%.0f / %.0f", hp, player.maxHp) or seconds(player.respawn))
		capsule(x + pad, row + px(18), w - pad * 2, px(12), alive and mp or 0, player.maxMp, C.blue,
			guessed and alive and player.mp or nil, nil, alive and mark .. string.format("%.0f / %.0f", mp, player.maxMp) or nil)

		row = row + px(36)
		local count = #player.abilities
		local perRow, rows, size = spellGrid(count)
		size = px(size)
		for i, skill in ipairs(player.abilities) do
			local line, column = (i - 1) // perRow, (i - 1) % perRow
			local inLine = math.min(perRow, count - line * perRow)
			local ax = x + (w - inLine * size - (inLine - 1) * px(4)) // 2 + column * (size + px(4))
			local ay = row + line * (size + px(9))
			skillIcon(skill, spellImage(skill.name), ax, ay, size, size, now, mp, 13)
			if skill.out then outline(ax - 1, ay - 1, size + 2, size + 2, C.yellow, size * 0.26, math.max(1, px(1.6))) end
			local pips = math.min(skill.level, 6)
			for pip = 1, pips do
				Render.FilledCircle(Vec2(ax + size // 2 - (pips - 1) * px(2.5) + (pip - 1) * px(5), ay + size + px(4)), px(1.6),
					C.yellow, 0, 1.0, 10)
			end
		end
		row = row + rows * (size + px(9)) + px(1)

		local any, backpack = carries(player)
		if not any then return end
		local cellW, cellH = px(52), px(36)
		for index = 0, 5 do
			local ax = x + pad + (index % 3) * (cellW + px(3))
			local ay = row + (index // 3) * (cellH + px(3))
			local item = player.items[index]
			if item then
				skillIcon(item, itemImage(item.name), ax, ay, cellW, cellH, now, nil, 13)
			else
				box(ax, ay, cellW, cellH, C.surface, px(9))
			end
		end

		local side = x + w - pad - px(30)
		local neutral = player.items[16]
		local cy = row + cellH // 2
		if neutral then
			local left = math.max(0, neutral.ready - now)
			view.ring("hoverneutral", side + px(14), cy, px(16), itemImage(neutral.name),
				left > 0 and neutral.length > 0 and 1 - left / neutral.length or 1, left > 0 and C.label or C.label3,
				left > 0 and C.dim or C.white, left > 0 and seconds(left) or nil)
			if overRound(side + px(14), cy, px(16)) then hint(itemName(neutral.name)) end
		else
			Render.Circle(Vec2(side + px(14), cy), px(15), C.fill, math.max(1, px(1.5)), 0, 1.0, false, 32)
		end
		teleportScroll("hovertp", player, side + px(14), row + cellH + px(3) + cellH // 2, px(14), now)

		if backpack then
			local by = row + cellH * 2 + px(7)
			for index = 6, 8 do
				local item = player.items[index]
				if item then
					skillIcon(item, itemImage(item.name), x + pad + (index - 6) * (cellW + px(3)) + px(10), by, px(32), px(17), now, nil, 9)
				end
			end
		end
	end

	-- picker -----------------------------------------------------------------------------------------------

	local cooldowns = {}
	local function hasCooldown(name)
		local known = cooldowns[name]
		if known == nil then
			local keys = KV_LIB and KV_LIB:GetAbilitySpecialKeyValues(name)
			local values = keys and keys.AbilityValues or {}
			local longest = 0
			for _, entry in pairs({ keys and keys.AbilityCooldown, keys and keys.AbilityChargeRestoreTime,
				values.AbilityCooldown, values.AbilityChargeRestoreTime }) do
				if type(entry) == "table" then entry = entry.value end
				for number in tostring(entry):gmatch("[%d%.]+") do longest = math.max(longest, tonumber(number) or 0) end
			end
			known = not keys or longest > 1
			cooldowns[name] = known
		end
		return known
	end

	-- a context menu that grows out of the mark that was clicked
	local function drawPicker(now)
		local open = state.picker
		local player = open and state.players[open.id]
		local p = view.shown("picker", player ~= nil, 0.36, 0.74)
		if player then view.pickerFor = open end
		open = view.pickerFor
		player = open and state.players[open.id]
		if not player or p < 0.02 then return end

		local entries = {}
		for _, skill in ipairs(player.abilities) do
			if hasCooldown(skill.name) then entries[#entries + 1] = skill end
		end
		for _, slot in ipairs({ 0, 1, 2, 3, 4, 5, 16, 15 }) do
			local item = player.items[slot]
			if item and hasCooldown(item.name) then entries[#entries + 1] = item end
		end

		local size, gap, pad = px(30), px(4), px(7)
		local columns = math.min(4, math.max(1, #entries))
		local rows = (#entries + columns - 1) // columns
		local fullW = math.max(pad * 2 + columns * size + (columns - 1) * gap, px(96))
		local fullH = pad * 2 + px(22) + rows * (size + gap)
		local grow = 0.6 + 0.4 * p
		local w, h = math.floor(fullW * grow), math.floor(fullH * grow)
		local x, y = open.cx - w // 2, open.top
		local current = state.picks[open.id] and state.picks[open.id][open.index]
		local live = state.picker ~= nil

		view.alpha(p)
		Render.Shadow(Vec2(x, y), Vec2(x + w, y + h), C.shadow, px(18), px(16), Enum.DrawFlags.ShadowCutOutShapeBackground)
		box(x, y, w, h, C.surface, px(16))
		Render.PushClip(Vec2(x, y), Vec2(x + w, y + h))

		local function choose(name)
			return function()
				if not state.picker then return end
				state.picks[open.id] = state.picks[open.id] or {}
				state.picks[open.id][open.index] = name
				state.picker = nil
			end
		end

		local at = y + pad
		box(x + pad, at, w - pad * 2, px(18), current and C.surface2 or fade(C.green, 0.25), px(9))
		glyph("\u{f0e2}", 10, x + w // 2, at + px(9), current and C.label or C.green)
		if over(x + pad, at, w - pad * 2, px(18)) then hint(S.usual) end
		if live then clickable({ x = x + pad, y = at, w = w - pad * 2, h = px(18), run = choose(nil) }) end
		at = at + px(22)

		for i, skill in ipairs(entries) do
			local column, row = (i - 1) % columns, (i - 1) // columns
			local appear = view.shown("pick" .. i, live, 0.3 + 0.025 * i, 0.7)
			local s = math.floor(size * (0.6 + 0.4 * appear))
			local cx = x + (w - columns * size - (columns - 1) * gap) // 2 + column * (size + gap) + size // 2
			local cy = at + row * (size + gap) + size // 2
			view.alpha(p * appear)
			skillIcon(skill, artOf(skill.name), cx - s // 2, cy - s // 2, s, s, now, nil, 11)
			if skill.name == current then
				outline(cx - s // 2 - 1, cy - s // 2 - 1, s + 2, s + 2, C.green, s * 0.26, math.max(1, px(2)))
			end
			if over(cx - size // 2, cy - size // 2, size, size) then hint(itemName(skill.name)) end
			if live then clickable({ x = cx - size // 2, y = cy - size // 2, w = size, h = size, run = choose(skill.name) }) end
		end
		Render.PopClip()
		view.alpha(1)
		if live then state.pickerBox = { x = x, y = y, w = w, h = h } end
	end

	-- tooltip ----------------------------------------------------------------------------------------------

	local function drawTip()
		local cursorX, cursorY = state.cursorX, state.cursorY
		local label = state.hint
		if covered(cursorX, cursorY) then label = nil end
		if label then state.tipText = label end
		local p = view.shown("tip", label ~= nil, 0.28, 0.78)
		if p < 0.02 or not state.tipText then return end

		local size = math.max(9, px(11.5))
		local lines = wrapLines(state.tipText, size, px(250))
		local widest, row = 0, px(15)
		for _, line in ipairs(lines) do widest = math.max(widest, measure(fonts.semi, size, line).x) end
		local w, h = widest + px(20), #lines * row + px(10)
		local grow = 0.85 + 0.15 * p
		local x = math.min(Render.ScreenSize().x - w - px(4), cursorX + px(12))
		local y = cursorY + px(18) - math.floor((1 - p) * px(6))
		local sw, sh = math.floor(w * grow), math.floor(h * grow)
		view.alpha(p)
		Render.Shadow(Vec2(x, y), Vec2(x + sw, y + sh), C.shadow, px(14), px(12), Enum.DrawFlags.ShadowCutOutShapeBackground)
		box(x, y, sw, sh, C.surface, px(math.min(12, sh / 2 / unit)))
		Render.PushClip(Vec2(x, y), Vec2(x + sw, y + sh))
		for i, line in ipairs(lines) do
			text(line, 11.5, x + px(10), y + px(5) + row * (i - 0.5), i == 1 and C.label or C.label2, 0)
		end
		Render.PopClip()
		view.alpha(1)
	end

	-- notifications ----------------------------------------------------------------------------------------

	function view.tormentorNotice()
		view.notify(image(TORMENTOR_ART), S.tormentor, S.nKilled, C.purple)
	end

	function view.roshanNotice()
		view.notify(image(ROSHAN_ART), S.roshan, S.nKilled, C.red)
	end

	function view.heroNotice(id, said, color)
		local player = state.players[id]
		if player and player.name then
			view.notify(heroImage(player.name), Engine.GetDisplayNameByUnitName(player.name), said, C[color])
		end
	end

	local NOTICE_TIME = 5

	-- a pill that slips out under the clock and stacks with the ones before it
	function view.notify(art, title, sub, color)
		if not ui.notify:Get() or not state.showing then return end
		local last = state.notices[1]
		if last and last.title == title and last.sub == sub and os.clock() - last.at < 3 then return end
		state.noticeId = state.noticeId + 1
		table.insert(state.notices, 1, { id = state.noticeId, art = art, title = title, sub = sub, color = color or C.label,
			at = os.clock() })
	end

	local function drawNotices(middle, bottom)
		local notices = state.notices
		local shown = 0
		for i = 1, #notices do
			local notice = notices[i]
			local alive = os.clock() - notice.at < NOTICE_TIME and shown < 3
			if alive then shown = shown + 1 end
			local key = "notice" .. notice.id
			local p = view.shown(key, alive, 0.45, 0.72)
			local depth = alive and shown - 1 or i - 1
			local y = view.spring(key .. "y", bottom + px(8) + depth * px(36), 0.45, 0.82, bottom - px(30))
			local scale = view.spring(key .. "s", 1 - 0.06 * depth, 0.4, 0.85)
			notice.gone = not alive and p < 0.02
			if p > 0.02 then
				local full = math.max(textWidth(notice.title, 11, fonts.bold), textWidth(notice.sub, 9.5, fonts.medium)) + px(56)
				local w = math.floor((px(32) + (full - px(32)) * math.min(1.05, p)) * scale)
				local h = math.floor(px(32) * scale)
				local x, at = middle - w // 2, math.floor(y)
				view.alpha(p * (1 - 0.22 * depth))
				Render.Shadow(Vec2(x, at), Vec2(x + w, at + h), C.shadow, px(16), h / 2, Enum.DrawFlags.ShadowCutOutShapeBackground)
				box(x, at, w, h, C.island, h / 2)
				Render.PushClip(Vec2(x, at), Vec2(x + w, at + h), true)
				local art = h - px(8)
				icon(notice.art, x + px(4), at + px(4), art, art, C.white, art / 2)
				Render.Circle(Vec2(x + px(4) + art / 2, at + h / 2), art / 2 + px(1), notice.color, math.max(1, px(1.6)), 270,
					math.max(0.01, 1 - (os.clock() - notice.at) / NOTICE_TIME), true, 32)
				text(notice.title, 11, x + h + px(5), at + h / 2 - px(6), C.label, 0, fonts.bold)
				text(notice.sub, 9.5, x + h + px(5), at + h / 2 + px(7), notice.color, 0, fonts.medium)
				Render.PopClip()
				view.alpha(1)
			end
		end
		for i = #notices, 1, -1 do
			if notices[i].gone then table.remove(notices, i) end
		end
	end

	-- the whole thing --------------------------------------------------------------------------------------

	view.order = { "chips", "boss", "aegis", "paused", "timers" }
	view.parts = { chips = {}, boss = {}, aegis = {}, paused = {}, timers = {} }

	function view.reset()
		view.springs, view.rolls, view.waiting, view.streaks = {}, {}, {}, {}
		view.edges, view.spans, view.drops = {}, {}, {}
		view.frameId, view.opacity, view.current = 0, 1, 1
		view.panelFor, view.panel, view.pickerFor = nil, nil, nil
		view.chips, view.chipsAt = nil, nil
		view.sides = { [RADIANT] = { rows = {} }, [DIRE] = { rows = {} } }
		for _, part in pairs(view.parts) do part.data, part.on, part.p = nil, false, 0 end
	end
	view.reset()

	local function drop(x1, x2, depth)
		local count = view.dropCount + 1
		local d = view.drops[count]
		if not d then
			d = {}
			view.drops[count] = d
		end
		d[1], d[2], d[3] = math.floor(x1 + 0.5), math.floor(x2 + 0.5), depth
		view.dropCount = count
	end

	local function drawContent(sides, xc1, centerW, offset, now, intro)
		view.island(view.drops, view.dropCount)
		local fadeIn = math.max(0, math.min(1, intro * 1.6 - 0.6))
		view.current = fadeIn
		view.alpha(fadeIn)
		local cw = px(L.card)
		for _, side in pairs(sides) do
			for i, player in ipairs(side.list) do
				local x = side[i]
				drawCard(player, side.rows, x, cw, offset, now)
				local away = view.shown("awayDrop" .. player.id, player.away or player.left)
				if away > 0.3 then drawAway(player, x, cw, math.floor(side.h) - px(4), (away - 0.3) / 0.7 * fadeIn) end
				view.alpha(fadeIn)
			end
		end
		drawCenter(xc1, centerW, offset, now)
		view.current = 1
		view.alpha(1)
	end

	function view.render(screen, now, alt, elapsed)
		frame = elapsed
		unit = screen.y / 1080 * ui.size:Get() / 100
		for id in pairs(state.rects) do state.rects[id] = nil end
		for i = #state.clickAreas, 1, -1 do state.clickAreas[i] = nil end
		state.hint, state.pickerBox, state.pass = nil, nil, 1
		state.cursorX, state.cursorY = Input.GetCursorPos()
		view.theme()
		view.frameId = view.frameId + 1
		view.opacity = ui.opacity:Get() / 100
		view.current = 1
		state.bossArea = nil
		Render.SetGlobalAlpha(view.opacity)

		local middle = math.floor(screen.x / 2)
		local cw, gap, pad = px(L.card), px(L.gap), px(L.side)
		local centerWidth, centerHeight = centerParts(now, alt)
		local centerW = math.floor(view.spring("centerW", px(centerWidth), 0.42, 0.78) + 0.5)
		local centerH = view.spring("centerH", px(centerHeight), 0.42, 0.78)
		local xc1 = middle - centerW // 2
		local xc2 = xc1 + centerW

		-- the island drops in from the top when it first appears
		local intro = view.spring("intro", 1, 0.6, 0.78, 0)
		local offset = math.floor((intro - 1) * px(70))

		local sides = view.sides
		for team = RADIANT, DIRE do
			local side, list = sides[team], state.sides[team]
			local count = #list
			local rows = cardLayout(list, alt, side.rows)
			local width = count > 0 and count * cw + (count - 1) * gap + pad * 2 or 0
			side.list, side.w = list, width
			side.x = team == RADIANT and xc1 - width or xc2
			side.h = view.spring("sideH" .. team, px(rows.height), 0.42, 0.8)
		end

		view.dropCount = 0
		for _, side in pairs(sides) do
			if side.w > 0 then drop(side.x, side.x + side.w, side.h * intro) end
		end
		drop(xc1, xc2, centerH * intro)

		local cursorX, cursorY = state.cursorX, state.cursorY
		local hovered, hoveredSide, hoveredX
		for _, side in pairs(sides) do
			for i, player in ipairs(side.list) do
				local x = side.x + pad + (i - 1) * (cw + gap)
				side[i] = x
				local away = view.shown("awayDrop" .. player.id, player.away or player.left, 0.45, 0.75)
				if away > 0.01 then drop(x, x + cw, (side.h + px(24) * away) * intro) end
				if cursorX >= x and cursorX < x + cw and cursorY >= 0 and cursorY < px(6 + L.portrait + 10)
					and not covered(cursorX, cursorY) then
					hovered, hoveredSide, hoveredX = player, side, x
				end
			end
		end
		state.hovered = hovered

		-- the hover card floats under the island, opening out of the hero and away from the center
		local wants = hovered and ui.hover:Get() and not state.picker
		if wants then
			local width = px(HOVER_W)
			local x = hoveredX + cw // 2 - width // 2
			if hovered.team == RADIANT then x = math.min(x, xc1 - px(6) - width) else x = math.max(x, xc2 + px(6)) end
			x = math.max(px(4), math.min(screen.x - width - px(4), x))
			if not view.panel or view.springs.panel.x < 0.05 then
				view.set("panelX", hoveredX)
				view.set("panelW", cw)
				view.set("panelH", px(30))
			end
			if view.panelFor ~= hovered.id then
				view.panelFor = hovered.id
				view.set("panelContent", 0)
			end
			view.panel = { player = hovered, x = x, width = width, team = hovered.team }
		end
		local open = view.shown("panel", wants, 0.42, 0.8)
		if open <= 0.005 then view.panel = nil end

		local left = sides[RADIANT].w > 0 and sides[RADIANT].x or xc1
		local right = sides[DIRE].w > 0 and sides[DIRE].x + sides[DIRE].w or xc2

		-- Dota's shop and scoreboard stay on top of the island
		local pieces = clipPieces(left - px(L.ear), right - left + px(L.ear) * 2, screen)
		for pass = 1, pieces and #pieces or 1 do
			state.pass = pass
			if pieces then Render.PushClip(pieces[pass][1], pieces[pass][2]) end
			drawContent(sides, xc1, centerW, offset, now, intro)
			drawNotices(middle, math.floor(centerH * intro))
			if pieces then Render.PopClip() end
		end
		state.pass = 1
		local panel = view.panel
		if panel then
			local player = panel.player
			local under = sides[player.team].h * intro + px(24) * view.shown("awayDrop" .. player.id, player.away or player.left)
			local x = math.floor(view.spring("panelX", panel.x, 0.4, 0.86))
			local w = math.floor(view.spring("panelW", panel.width, 0.4, 0.86))
			local h = math.floor(view.spring("panelH", px(hoverHeight(player)), 0.42, 0.84) * (0.7 + 0.3 * math.min(1, open)))
			local y = math.floor(under + px(8) * open)
			local radius = px(22)
			view.alpha(open * 1.6)
			Render.Shadow(Vec2(x, y), Vec2(x + w, y + h), C.shadow, px(24), radius, Enum.DrawFlags.ShadowCutOutShapeBackground)
			box(x, y, w, h, C.island, radius)
			outline(x, y, w, h, C.hairline, radius, 1)
			local p = view.spring("panelContent", open > 0.5 and 1 or 0, 0.3, 0.9)
			if p > 0.02 then
				Render.PushClip(Vec2(x, y), Vec2(x + w, y + h))
				view.alpha(p)
				drawHover(player, x + (w - px(HOVER_W)) // 2, y + px(2) - math.floor((1 - p) * px(8)), now)
				Render.PopClip()
			end
			view.alpha(1)
		end

		state.pass = 1
		drawPicker(now)
		if ui.tips:Get() then drawTip() end
		Render.ResetGlobalAlpha()
	end

	return covered, seconds, readTeleports
end
local covered, seconds, readTeleports = buildView()

---@param step string
local function marker(step)
	if not state.markers[step] then
		state.markers[step] = true
		Log.Write("[TopBar] match start: " .. step)
	end
end

local function inMatch()
	if not Engine.IsInGame() then return false end
	local phase = GameRules.GetGameState()
	return phase == Enum.GameState.DOTA_GAMERULES_STATE_PRE_GAME
		or phase == Enum.GameState.DOTA_GAMERULES_STATE_GAME_IN_PROGRESS
end

function topbar.OnFrame()
	readMenu()
	local enabled = ui.enabled:Get()
	applyOverrides(enabled)

	local showing = enabled and inMatch()
	if not showing then
		if state.showing then
			setNativeBar(true)
			state.showing = false
			view.reset()
			TopBarCards = nil
		end
		return
	end
	state.showing = true
	if Engine.GetUIState() ~= Enum.UIState.DOTA_GAME_UI_DOTA_INGAME then
		state.hovered, TopBarCards = nil, nil
		return
	end

	local clock = os.clock()
	local elapsed = math.min(0.05, clock - state.lastFrame)
	state.lastFrame = clock
	local now = GameRules.GetGameTime()
	-- game time sometimes steps back a few ms
	if state.clock and now < state.clock and state.clock - now < 0.5 then now = state.clock end
	state.clock = now
	if GameRules.IsPaused() then
		if not state.pause then state.pause = { since = clock, now = now, match = matchTime() } end
		now = state.pause.now
	elseif state.pause then
		-- what the countdown assumed next to what happened, to learn the server's real wait
		local by = state.pausedBy and state.players[state.pausedBy]
		local away = false
		for _, player in pairs(state.players) do away = away or (by and player.team == by.team and player.away ~= nil) end
		note(string.format("pause over after %.0f s, paused by %s (%s team), pausing team has someone away %s, "
			.. "our wait %.0f s, resume refused at %s", clock - state.pause.since, tostring(by and by.name),
			by and (by.team == state.myTeam and "our" or "their") or "?", tostring(away),
			away and rules().resumeDisconnect or 0,
			state.pause.refusedAt and string.format("%.0f s", state.pause.refusedAt) or "never"))
		state.pause, state.pausedBy, state.resuming = nil, nil, nil
	end
	if clock >= state.nextScan then
		state.nextScan = clock + SCAN_INTERVAL
		state.scans = state.scans + 1
		readCovers()
		readTeleports()
		marker("hiding Dota's bar")
		setNativeBar(false)
		if state.pause and state.scanned then
			scanConnections(GameRules.GetGameTime())
		else
			marker("reading heroes")
			scan(now)
			marker("reading runes and bosses")
			scanBounty()
			scanTormentor(now)
			state.scanned = true
		end
	end
	if clock >= state.nextPanels and not (state.pause and #state.timers > 0) then
		state.nextPanels = clock + PANEL_INTERVAL
		marker("reading Dota's panels")
		readPanels()
		marker("drawing")
	end

	view.render(Render.ScreenSize(), now, Input.IsKeyDown(Enum.ButtonCode.KEY_LALT, true), elapsed)

	marker("first frame drawn")
	TopBarCards = TopBarCards or {}
	TopBarCards.rects = state.rects
end

---@param player TopBarPlayer
local function selectHero(player)
	local me, hero = Players.GetLocal(), player.hero
	if not me or not hero or not player.visible then return end
	if Entity.IsControllableByPlayer(hero, Player.GetPlayerID(me)) then
		Player.ClearSelectedUnits(me)
		Player.AddSelectedUnit(me, hero)
	else
		Player.SetQueryUnit(hero)
	end
end

---@param player TopBarPlayer
local function announce(player, returned)
	if player.team == state.myTeam or not player.alive or not player.name then return end
	local hero = Engine.GetHeroIDByName(player.name)
	if not hero then return end
	-- the chat wheel message the native top bar sends, not chat text, so a chat restriction does not stop it.
	-- 71 and 72 are MissingHero and ReturnedHero in scripts/chat_wheel.txt
	local sent = NetChannel.SendNetMessage("CDOTAClientMsg_ChatWheel",
		string.format('{"chat_message_id":%d,"param_hero_id":%d}', returned and 72 or 71, hero))
	note(string.format("%s alert for %s (hero id %d), sent %s", returned and "returned" or "missing",
		player.name, hero, tostring(sent)))
end

local function freshPress()
	local now = os.clock()
	local fresh = now - state.lastDown > CLICK_BOUNCE
	state.lastDown = now
	return fresh
end

function topbar.OnKeyEvent(data)
	local left = data.key == Enum.ButtonCode.KEY_MOUSE1
	if state.showing and covered(Input.GetCursorPos()) then
		local x, y = Input.GetCursorPos()
		local box = state.pickerBox
		if not (box and x >= box.x and x < box.x + box.w and y >= box.y and y < box.y + box.h) then return true end
	end
	if left and state.showing and not Menu.Opened() then
		local x, y = Input.GetCursorPos()
		local function inside(box) return x >= box.x and x < box.x + box.w and y >= box.y and y < box.y + box.h end
		local down = data.event == Enum.EKeyEvent.EKeyEvent_KEY_DOWN
		for i = #state.clickAreas, 1, -1 do
			local spot = state.clickAreas[i]
			if inside(spot) then
				if down and freshPress() then spot.run() end
				return false
			end
		end
		if state.pickerBox and inside(state.pickerBox) then return false end
		if down then state.picker = nil end
	end
	local area = state.bossArea
	if left and area and state.showing and not Menu.Opened() then
		local x, y = Input.GetCursorPos()
		if x >= area.x and x < area.x + area.w and y >= area.y and y < area.y + area.h then
			if data.event == Enum.EKeyEvent.EKeyEvent_KEY_DOWN and freshPress() then state.bossPick = area.other end
			return false
		end
	end
	local player = state.hovered
	if not state.showing or not player or Menu.Opened() then return true end
	if not left and data.key ~= Enum.ButtonCode.KEY_MOUSE2 then return true end
	if not left or data.event ~= Enum.EKeyEvent.EKeyEvent_KEY_DOWN or not freshPress() then return false end
	view.kick("press" .. player.id, -2.5)

	-- a spell waiting for its target goes to the clicked hero. Dota's own portrait handler only casts on
	-- allies (and says why it can't), so a visible enemy gets the order from here, and releasing the spell
	-- key's command drops the targeting cursor the order leaves behind
	local me = Players.GetLocal()
	local active = me and Player.GetActiveAbility(me)
	if active then
		if player.team ~= state.myTeam and player.visible and player.alive and player.hero then
			Ability.CastTarget(active, player.hero, Input.IsKeyDown(Enum.ButtonCode.KEY_LSHIFT, true))
			Engine.ExecuteCommand("-dota_ability_execute")
			note(string.format("portrait cast %s on %s", Ability.GetName(active), tostring(player.name)))
		else
			Engine.RunScript(string.format("Players.PlayerPortraitClicked(%d, false, false);", player.id), "DotaHud")
		end
		return false
	end

	-- the attack and move keys aim at the clicked hero like a click on him in the world would. An attack
	-- order on an ally is what pulls creep aggro off you, so allies get it too
	local mode, behaviors = Player.GetClickBehaviors(), Enum.CLICK_BEHAVIORS
	if mode == behaviors.DOTA_CLICK_BEHAVIOR_ATTACK or mode == behaviors.DOTA_CLICK_BEHAVIOR_MOVE then
		if player.visible and player.alive and player.hero then
			local order = mode == behaviors.DOTA_CLICK_BEHAVIOR_ATTACK and Enum.UnitOrder.DOTA_UNIT_ORDER_ATTACK_TARGET
				or Enum.UnitOrder.DOTA_UNIT_ORDER_MOVE_TO_TARGET
			Player.PrepareUnitOrders(me, order, player.hero, Entity.GetAbsOrigin(player.hero), nil,
				Enum.PlayerOrderIssuer.DOTA_ORDER_ISSUER_SELECTED_UNITS, Heroes.GetLocal(),
				Input.IsKeyDown(Enum.ButtonCode.KEY_LSHIFT, true), true)
			Engine.ExecuteCommand("-dota_ability_execute")
			note(string.format("portrait %s order on %s", mode == behaviors.DOTA_CLICK_BEHAVIOR_ATTACK
				and "attack" or "move", tostring(player.name)))
		end
		return false
	end

	if Input.IsKeyDown(Enum.ButtonCode.KEY_LALT, true) then
		if ui.announce:Get() then
			announce(player, Input.IsKeyDown(Enum.ButtonCode.KEY_LCONTROL, true)
				or Input.IsKeyDown(Enum.ButtonCode.KEY_RCONTROL, true))
		end
	elseif ui.click:Get() then
		local now, last = os.clock(), state.lastClick
		if last and last.id == player.id and now - last.at <= DOUBLE_CLICK then
			local position = player.position
			if position then Engine.LookAt(position.x, position.y) end
			state.lastClick = nil
		else
			selectHero(player)
			state.lastClick = { id = player.id, at = now }
		end
	end
	return false
end

function topbar.OnChatEvent(data)
	local message, kind = Enum.DotaChatMessage, data.type
	local id = data.playerid_1
	if kind == message.CHAT_MESSAGE_ROSHAN_KILL then
		state.roshanDeaths = state.roshanDeaths + 1
		saveBosses()
		view.roshanNotice()
		return
	elseif kind == message.CHAT_MESSAGE_MINIBOSS_KILL then
		tormentorDied("chat message")
		return
	elseif kind == message.CHAT_MESSAGE_AEGIS then
		view.heroNotice(id, S.nAegis, "yellow")
		return
	elseif kind == message.CHAT_MESSAGE_AEGIS_STOLEN then
		view.heroNotice(id, S.nStolen, "orange")
		return
	elseif kind == message.CHAT_MESSAGE_BUYBACK then
		view.heroNotice(id, S.nBuyback, "orange")
		return
	elseif kind == message.CHAT_MESSAGE_PAUSE_COUNTDOWN or kind == message.CHAT_MESSAGE_PAUSED then
		state.pausedBy = id
	elseif kind == message.CHAT_MESSAGE_YOUPAUSED then
		local me = Players.GetLocal()
		state.pausedBy = me and Player.GetPlayerID(me)
	elseif kind == message.CHAT_MESSAGE_CANTUNPAUSETEAM then
		if state.pause then state.pause.refused, state.pause.refusedAt = true, os.clock() - state.pause.since end
	elseif kind == message.CHAT_MESSAGE_UNPAUSE_COUNTDOWN then
		state.resuming = { left = data.value, at = os.clock() }
	elseif kind == message.CHAT_MESSAGE_DISCONNECT_TIME_REMAINING
		or kind == message.CHAT_MESSAGE_DISCONNECT_TIME_REMAINING_PLURAL then
		-- whole minutes only: our own count stays unless it is more than a minute off
		local away = state.away[id] or { used = 0 }
		local said = math.max(0, rules().disconnect - data.value * 60)
		note(string.format("player %s has %s min to reconnect: we counted %.0f s used, that says %.0f",
			tostring(id), tostring(data.value), away.used, said))
		if math.abs(away.used - said) > 60 then away.used = said end
		state.away[id], state.countsDirty = away, true
	elseif kind == message.CHAT_MESSAGE_DISCONNECT or kind == message.CHAT_MESSAGE_DISCONNECT_WAIT_FOR_RECONNECT then
		view.heroNotice(id, S.nGone, "red")
	elseif kind == message.CHAT_MESSAGE_RECONNECT then
		view.heroNotice(id, S.nBack, "green")
	elseif kind == message.CHAT_MESSAGE_PLAYER_ABANDONED or kind == message.CHAT_MESSAGE_PLAYER_ABANDONED_AFK
		or kind == message.CHAT_MESSAGE_PLAYER_ABANDONED_DISCONNECTED_TOO_LONG
		or kind == message.CHAT_MESSAGE_PLAYER_LEFT_DISCONNECTED_TOO_LONG then
		state.abandoned[id] = true
		view.heroNotice(id, S.nLeft, "red")
	else
		return
	end
	note(string.format("chat event %s player %s value %s", tostring(kind), tostring(id),
		tostring(data.value)))
end

function topbar.OnParticleCreate(data) onParticle(data) end
function topbar.OnEntityHurt(data) onHurt(data) end
function topbar.OnEntityKilled(data)
	local source, target = data.source, data.target
	if not target or not Entity.IsNPC(target) then return end
	if NPC.GetUnitName(target) == "npc_dota_miniboss" then
		tormentorDied("killed event")
	elseif source and Entity.IsNPC(source) then
		countKill(source, target)
	end
end
function topbar.OnParticleUpdate(data) onParticleUpdate(data) end
function topbar.OnParticleDestroy(data) onParticleDestroy(data) end

function topbar.OnGameEnd()
	setNativeBar(true)
	reset()
	view.reset()
	panels = {}
	TopBarCards = nil
end

if Profiler then Profiler.wrap_script("topbar", topbar) end

return topbar
