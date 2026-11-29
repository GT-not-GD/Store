local JSON = require("assets.JSON")
local chronos = require("chronos")

local script = {}

local STORE_FILE = "bind_saver.json"
local BACKUP_FILE = "bind_saver.backup.json"
local BROKEN_FILE = "bind_saver.broken.json"
local GUI_FILE = "gui.json"
local OWN_PREFIX = "General/Main/Bind Saver/"
local FAST_POLL = 0.2
local SLOW_POLL = 1.0
local COMMIT_DELAY = 1.2
local CONFIRM_WINDOW = 4
local CONFIRM_MIN = 0.35
local REPORT_LINES = 6
local OTHER = "~other"

local SECTION_ORDER = { "General", "Creeps", "Miscellaneous", "Info Screen", "Changer", "Scripts", "SettingsHidden" }
local SECTION_ICONS = {
	General = "\u{f013}",
	Creeps = "\u{f1b0}",
	Miscellaneous = "\u{f0ad}",
	["Info Screen"] = "\u{f05a}",
	Changer = "\u{f53f}",
	Scripts = "\u{f121}",
	SettingsHidden = "\u{f0c9}",
	[OTHER] = "\u{f071}",
}

local TEXT = {
	en = {
		g_new = "New snapshot",
		name = "Name",
		name_tip = "Snapshot name, for example the name of the config.",
		save = "Save binds",
		g_snaps = "My snapshots",
		snapshot = "Snapshot",
		snapshot_tip = "The pencil on the right renames or deletes the snapshot.",
		manage = "Snapshot",
		view = "View binds",
		view_tip = "Binds of the snapshot by category. Tick = transfer the bind, the gear next to it = its key.",
		view_title = "Snapshot binds",
		rename_to = "Name",
		rename = "Rename",
		delete = "Delete",
		g_load = "Load into the current config",
		mode = "Mode",
		mode_mine = "Only mine",
		mode_full = "Full replace",
		mode_tip = "Only mine: binds of the snapshot are set, the other binds of this config stay. Full replace: binds that are not in the snapshot are cleared.",
		load = "Load binds",
		search = "Search",
		key = "Key",
		auto_name = "Config %d",
		ui = {
			confirm_delete = "Sure? Click again",
			no_snapshots = "No snapshots yet",
			empty = "Save or pick a snapshot",
			saved = "Saved binds: %d",
			read_failed = "Could not read the config file",
			loaded = "Set: %d · cleared by conflict: %d · not found: %d · overlaps: %d",
			full_cleared = "Cleared (not in snapshot): %d",
			cleared_line = "Cleared: %s",
			overlap_line = "Overlap: %s",
			missing_line = "Not found: %s",
			more = "and %d more",
			renamed = "Renamed",
			deleted = "Snapshot deleted",
			cat = {
				General = "General",
				Creeps = "Creeps",
				Miscellaneous = "Miscellaneous",
				["Info Screen"] = "Info",
				Changer = "Visuals",
				Scripts = "Scripts",
				SettingsHidden = "Umbrella menu",
				other = "Not in the menu now",
			},
		},
	},
	ru = {
		g_new = "Новый снимок",
		name = "Имя",
		name_tip = "Имя снимка, например имя конфига.",
		save = "Сохранить бинды",
		g_snaps = "Мои снимки",
		snapshot = "Снимок",
		snapshot_tip = "Карандаш справа — переименовать или удалить снимок.",
		manage = "Снимок",
		view = "Посмотреть бинды",
		view_tip = "Бинды снимка по категориям. Галочка — переносить бинд, шестерёнка рядом — его клавиша.",
		view_title = "Бинды снимка",
		rename_to = "Имя",
		rename = "Переименовать",
		delete = "Удалить",
		g_load = "Загрузка в текущий конфиг",
		mode = "Режим",
		mode_mine = "Только мои",
		mode_full = "Полная замена",
		mode_tip = "Только мои: ставятся бинды из снимка, остальные бинды конфига остаются. Полная замена: бинды, которых нет в снимке, сбрасываются.",
		load = "Загрузить бинды",
		search = "Поиск",
		key = "Клавиша",
		auto_name = "Конфиг %d",
		ui = {
			confirm_delete = "Точно? Нажми ещё раз",
			no_snapshots = "Снимков пока нет",
			empty = "Сохрани или выбери снимок",
			saved = "Сохранено биндов: %d",
			read_failed = "Не удалось прочитать файл конфига",
			loaded = "Поставлено: %d · снято из-за конфликтов: %d · не найдено: %d · пересечений: %d",
			full_cleared = "Сброшено (нет в снимке): %d",
			cleared_line = "Снято: %s",
			overlap_line = "Пересечение: %s",
			missing_line = "Не найдено: %s",
			more = "и ещё %d",
			renamed = "Переименовано",
			deleted = "Снимок удалён",
			cat = {
				General = "Общее",
				Creeps = "Крипы",
				Miscellaneous = "Разное",
				["Info Screen"] = "Инфо",
				Changer = "Внешний вид",
				Scripts = "Скрипты",
				SettingsHidden = "Меню Umbrella",
				other = "Нет в меню сейчас",
			},
		},
	},
}

local language_widget = Menu.Find("SettingsHidden", "", "", "", "Main", "Language")
local language = "en"
local labelled = {}

local function current_language()
	if not language_widget then
		return "en"
	end
	local ok_list, list = pcall(language_widget.List, language_widget)
	local ok_index, index = pcall(language_widget.Get, language_widget)
	if ok_list and ok_index and type(list) == "table" and type(index) == "number" then
		local name = list[index + 1]
		local code = type(name) == "string" and name:match("%a+")
		if code and TEXT[code] then
			return code
		end
	end
	return "en"
end

local function lookup(node, key)
	for part in key:gmatch("[^.]+") do
		if type(node) ~= "table" then
			return nil
		end
		node = node[part]
	end
	return node
end

local function L(key)
	return lookup(TEXT[language], key) or lookup(TEXT.en, key) or key
end

local function texts(widget, key, tip)
	labelled[#labelled + 1] = { widget = widget, key = key, tip = tip }
	widget:ForceLocalization(L(key))
	if tip then
		widget:ToolTip(L(tip))
	end
	return widget
end

language = current_language()

local root = Menu.Create("General", "Main", "Bind Saver")
root:Icon("\u{f11c}")
local page = root:Create("Main")

local g_new = texts(page:Create("g_new", Enum.GroupSide.Left), "g_new")
local g_snaps = texts(page:Create("g_snaps", Enum.GroupSide.Right), "g_snaps")
local g_load = texts(page:Create("g_load", Enum.GroupSide.FullWidth), "g_load")

local ui = { report = {} }

local state = {
	next_poll = 0,
	next_tail = 0,
	selected = 0,
	token = "",
	delete_armed = 0,
	switches = 0,
	search = "",
	widgets = {},
	row_count = 0,
	built = false,
}

local store = { version = 1, snapshots = {} }
local rows = {}
local categories = {}
local hero_npc = {}
local hero_first = {}

local function cheat_path(name)
	return Engine.GetCheatDirectory() .. name
end

local function trim(text)
	return (tostring(text or ""):gsub("^%s+", ""):gsub("%s+$", ""))
end

local function lower(text)
	local ok, result = pcall(function()
		local out = {}
		for _, code in utf8.codes(text) do
			if (code >= 0x41 and code <= 0x5A) or (code >= 0x410 and code <= 0x42F) then
				code = code + 32
			elseif code == 0x401 then
				code = 0x451
			end
			out[#out + 1] = utf8.char(code)
		end
		return table.concat(out)
	end)
	return ok and result or string.lower(text)
end

local function localized(text)
	local ok, result = pcall(Localizer.Get, text)
	if ok and type(result) == "string" and result ~= "" then
		return result
	end
	return text
end

local function normalized(a, b)
	a = tonumber(a) or 0
	b = tonumber(b) or 0
	return a > 0 and a or 0, b > 0 and b or 0
end

local function bound(a, b)
	local x, y = normalized(a, b)
	return x > 0 or y > 0
end

local function same_keys(a1, b1, a2, b2)
	local x1, y1 = normalized(a1, b1)
	local x2, y2 = normalized(a2, b2)
	return (x1 > 0 or y1 > 0) and x1 == x2 and y1 == y2
end

local ESCAPES = { ['"'] = '"', ["\\"] = "\\", ["/"] = "/", b = "\b", f = "\f", n = "\n", r = "\r", t = "\t" }

local function read_key(line)
	if not line:find("\\", 1, true) then
		return line:match('^%s*"(.-)"(.*)$')
	end
	local start = line:find('"', 1, true)
	if not start then
		return nil
	end
	local parts, i, len = {}, start + 1, #line
	while i <= len do
		local c = line:sub(i, i)
		if c == "\\" then
			local nxt = line:sub(i + 1, i + 1)
			if nxt == "u" then
				local cp = tonumber(line:sub(i + 2, i + 5), 16)
				parts[#parts + 1] = cp and utf8.char(cp) or ""
				i = i + 6
			else
				parts[#parts + 1] = ESCAPES[nxt] or nxt
				i = i + 2
			end
		elseif c == '"' then
			return table.concat(parts), line:sub(i + 1)
		else
			parts[#parts + 1] = c
			i = i + 1
		end
	end
	return nil
end

local function read_gui_paths()
	local file = io.open(cheat_path(GUI_FILE), "r")
	if not file then
		return nil
	end
	local paths, seen, stack = {}, {}, {}
	local array_key, values = nil, nil
	local skip = 0
	local function add(path)
		if not seen[path] and path:sub(1, #OWN_PREFIX) ~= OWN_PREFIX then
			seen[path] = true
			paths[#paths + 1] = path
		end
	end
	local function skip_line(line)
		local text = line:match("^%s*(.-)%s*$")
		if text:match("[%[{]$") then
			skip = skip + 1
		elseif text:match("^[%]}],?$") then
			skip = skip - 1
		end
	end
	for raw in file:lines() do
		local line = (raw:gsub("\r$", ""))
		if skip > 0 then
			skip_line(line)
		elseif array_key then
			local number = line:match("^%s*(-?%d+),?%s*$")
			if number then
				values[#values + 1] = number
			elseif line:match("^%s*%],?%s*$") then
				if #values == 2 then
					add(array_key)
				end
				array_key, values = nil, nil
			else
				array_key, values = nil, nil
				skip = 1
				skip_line(line)
			end
		else
			local key, rest = read_key(line)
			if key and rest then
				local value = rest:match("^%s*:%s*(.-)%s*$")
				local full = #stack > 0 and (stack[#stack] .. "." .. key) or key
				if value == "{" then
					stack[#stack + 1] = full
				elseif value == "[" then
					array_key, values = full, {}
				elseif value and value:match("^%[%s*-?%d+%s*,%s*-?%d+%s*%],?$") then
					add(full)
				end
			elseif line:match("^%s*},?%s*$") and #stack > 0 then
				stack[#stack] = nil
			end
		end
	end
	file:close()
	return paths
end

local function read_last_update()
	local ok, stamp = pcall(function()
		local file = io.open(cheat_path(GUI_FILE), "r")
		if not file then
			return nil
		end
		local size = file:seek("end") or 0
		file:seek("set", math.max(0, size - 4096))
		local tail = file:read("a") or ""
		file:close()
		return tail:match('"last_update"%s*:%s*"([^"]*)"')
	end)
	return ok and stamp or nil
end

local function split(path)
	local parts = {}
	for part in (path .. "/"):gmatch("(.-)/") do
		parts[#parts + 1] = part
	end
	return parts
end

local function is_bind(widget)
	if not widget then
		return false
	end
	local ok, kind = pcall(widget.Type, widget)
	return ok and kind == Enum.WidgetType.MenuBind
end

local function find_bind(parts)
	if #parts < 1 or #parts > 8 then
		return nil
	end
	local ok, widget = pcall(Menu.Find, table.unpack(parts, 1, #parts))
	if ok and is_bind(widget) then
		return widget
	end
	return nil
end

local function merged_splits(parts, target, out)
	local n = #parts
	local function walk(start, chosen)
		local left = target - #chosen
		if left == 1 then
			local candidate = { table.unpack(chosen) }
			candidate[#candidate + 1] = table.concat(parts, "/", start, n)
			out[#out + 1] = candidate
			return
		end
		for stop = start, n - (left - 1) do
			local candidate = { table.unpack(chosen) }
			candidate[#candidate + 1] = table.concat(parts, "/", start, stop)
			walk(stop + 1, candidate)
		end
	end
	if target < n then
		walk(1, {})
	end
end

local function resolve(path)
	local cached = state.widgets[path]
	if cached == false then
		return nil
	end
	if cached and is_bind(cached) then
		return cached
	end
	local parts = split(path)
	local widget = find_bind(parts)
	if not widget then
		for target = math.min(#parts - 1, 8), 6, -1 do
			local candidates = {}
			merged_splits(parts, target, candidates)
			for _, candidate in ipairs(candidates) do
				widget = find_bind(candidate)
				if widget then
					break
				end
			end
			if widget then
				break
			end
		end
	end
	state.widgets[path] = widget or false
	return widget
end

local function live_binds()
	local paths = read_gui_paths()
	if not paths then
		return nil
	end
	state.widgets = {}
	local list = {}
	for _, path in ipairs(paths) do
		local widget = resolve(path)
		if widget then
			local ok, a, b = pcall(widget.Buttons, widget)
			if ok then
				list[#list + 1] = { path = path, widget = widget, a = a, b = b }
			end
		end
	end
	return list
end

local function hero_of(path)
	return path:match("^Heroes/[^/]*/([^/]+)/")
end

local function bind_name(path)
	local parts = split(path)
	return localized(((parts[#parts] or ""):gsub("##%d+$", "")))
end

local STANDARD_SECTIONS = { Main = true, ["In Game"] = true, Other = true }

local function pretty(path)
	local hero = hero_of(path)
	if hero then
		return localized(hero) .. " › " .. bind_name(path)
	end
	local parts = split(path)
	if parts[1] == "SettingsHidden" then
		return L("ui.cat.SettingsHidden") .. " › " .. bind_name(path)
	end
	local feature = parts[3] or parts[1] or ""
	if feature:match("^[%l%d_]+$") and parts[2] and parts[2] ~= "" and not STANDARD_SECTIONS[parts[2]] then
		feature = parts[2]
	end
	return localized(feature) .. " › " .. bind_name(path)
end

local PLAIN_GROUPS = { ["Hero Settings"] = true, ["Main Settings"] = true, Main = true, Settings = true, General = true }

local function hero_title(path)
	local parts = split(path)
	local group = parts[#parts >= 8 and 6 or 5]
	if #parts >= 6 and group and not PLAIN_GROUPS[group] then
		return localized((group:gsub("##%d+$", ""))) .. " › " .. bind_name(path)
	end
	return bind_name(path)
end

local function row_title(path, key)
	if key:find("^hero:") then
		return hero_title(path)
	end
	return pretty(path)
end

local function squash(text)
	return (lower(text):gsub("[^%w]", ""))
end

local function first_word(text)
	return squash(text:match("^%S+") or text)
end

local function build_hero_icons()
	for id = 1, 200 do
		local ok, name = pcall(Engine.GetHeroNameByID, id)
		if ok and type(name) == "string" and name ~= "" then
			local npc = name:find("^npc_dota_hero_") and name or ("npc_dota_hero_" .. name)
			hero_npc[squash(npc:sub(15))] = npc
			local ok_display, display = pcall(Engine.GetDisplayNameByUnitName, npc)
			if ok_display and type(display) == "string" and display ~= "" then
				hero_npc[squash(display)] = npc
				local first = first_word(display)
				hero_first[first] = hero_first[first] == nil and npc or false
			end
		end
	end
end

local function hero_icon(hero)
	local npc = hero_npc[squash(hero)] or hero_first[first_word(hero)]
	return npc and ("panorama/images/heroes/icons/" .. npc .. "_png.vtex_c")
end

local function read_file(name)
	local file = io.open(cheat_path(name), "r")
	if not file then
		return nil
	end
	local text = file:read("a")
	file:close()
	return text
end

local function write_file(name, text)
	local file = io.open(cheat_path(name), "w")
	if not file then
		return false
	end
	file:write(text)
	file:close()
	return true
end

local function decode_store(text)
	if not text then
		return nil
	end
	local ok, data = pcall(JSON.decode, JSON, text)
	if not ok or type(data) ~= "table" or type(data.snapshots) ~= "table" then
		return nil
	end
	local snapshots = {}
	for _, snap in ipairs(data.snapshots) do
		if type(snap) == "table" and type(snap.binds) == "table" then
			local binds = {}
			for _, entry in ipairs(snap.binds) do
				if type(entry) == "table" and type(entry.p) == "string" then
					binds[#binds + 1] = entry
				end
			end
			snap.binds = binds
			snap.name = tostring(snap.name or "?")
			snapshots[#snapshots + 1] = snap
		end
	end
	data.snapshots = snapshots
	return data
end

local function load_store()
	local text = read_file(STORE_FILE)
	local data = decode_store(text)
	if not data then
		data = decode_store(read_file(BACKUP_FILE))
		if not data and text and text ~= "" then
			write_file(BROKEN_FILE, text)
		end
	end
	if data then
		store = data
	end
end

local function save_store()
	local ok, text = pcall(JSON.encode, JSON, store)
	if not ok then
		return false
	end
	return write_file(BACKUP_FILE, text) and write_file(STORE_FILE, text)
end

local function report(lines)
	for i = 1, REPORT_LINES do
		local label = ui.report[i]
		local text = lines[i]
		if label then
			if text then
				label:ForceLocalization(text)
				label:Visible(true)
			else
				label:Visible(false)
			end
		end
	end
end

local function auto_name()
	local taken = {}
	for _, snap in ipairs(store.snapshots) do
		taken[snap.name] = true
	end
	local n = 1
	while taken[string.format(L("auto_name"), n)] do
		n = n + 1
	end
	return string.format(L("auto_name"), n)
end

local function current()
	return store.snapshots[state.selected]
end

local function category_key(path, live)
	if not live then
		return OTHER
	end
	local hero = hero_of(path)
	if hero then
		return "hero:" .. hero
	end
	return split(path)[1] or OTHER
end

local function category_title(key)
	if key == OTHER then
		return L("ui.cat.other")
	end
	local hero = key:match("^hero:(.+)$")
	if hero then
		return localized(hero)
	end
	local title = L("ui.cat." .. key)
	if title == "ui.cat." .. key then
		return localized(key)
	end
	return title
end

local function category_icon(key)
	local hero = key:match("^hero:(.+)$")
	if hero then
		return hero_icon(hero) or "\u{f007}"
	end
	return SECTION_ICONS[key] or "\u{f11c}"
end

local function category_rank(key)
	for index, name in ipairs(SECTION_ORDER) do
		if key == name then
			return index
		end
	end
	if key == OTHER then
		return 3000
	end
	if key:find("^hero:") then
		return 2000
	end
	return 1000
end

local function new_category(key)
	local category = { key = key, title = category_title(key), rows = {} }
	state.row_count = state.row_count + 1
	category.header = ui.panel:Label("c" .. state.row_count, category_icon(key))
	category.header:Visible(false)
	categories[#categories + 1] = category
	return category
end

local function label_row(row)
	local prefix = row.tab and (localized(row.tab) .. " › ") or ""
	row.title = prefix .. row_title(row.path, row.category.key)
	row.search = lower(pretty(row.path) .. " " .. row.title .. " " .. row.category.title .. " " .. row.path)
	row.switch:ForceLocalization(row.title)
	row.gear:ForceLocalization(pretty(row.path))
	row.bind:ForceLocalization(L("key"))
end

local function new_row(category, path, tab)
	state.row_count = state.row_count + 1
	local switch = ui.panel:Switch("r" .. state.row_count, true)
	local gear = switch:Gear("g")
	local row = {
		path = path,
		category = category,
		tab = tab,
		switch = switch,
		gear = gear,
		bind = gear:Bind("key", Enum.ButtonCode.KEY_NONE),
	}
	row.bind:ShowInBindIsland(false)
	row.bind:MouseBinding(true)
	label_row(row)
	switch:Visible(false)
	category.rows[#category.rows + 1] = row
	rows[path] = row
	return row
end

local function build_rows(live_paths)
	local live = {}
	for _, path in ipairs(live_paths or {}) do
		live[path] = true
	end
	local all, seen = {}, {}
	local function take(path)
		if not seen[path] then
			seen[path] = true
			all[#all + 1] = path
		end
	end
	for _, path in ipairs(live_paths or {}) do
		take(path)
	end
	for _, snap in ipairs(store.snapshots) do
		for _, entry in ipairs(snap.binds) do
			take(entry.p)
		end
	end
	local grouped, keys = {}, {}
	for _, path in ipairs(all) do
		local key = category_key(path, live[path])
		if not grouped[key] then
			grouped[key] = {}
			keys[#keys + 1] = key
		end
		grouped[key][#grouped[key] + 1] = path
	end
	table.sort(keys, function(x, y)
		local rx, ry = category_rank(x), category_rank(y)
		if rx ~= ry then
			return rx < ry
		end
		return lower(category_title(x)) < lower(category_title(y))
	end)
	for _, key in ipairs(keys) do
		local category = new_category(key)
		local paths = grouped[key]
		local titles, uses, tabs = {}, {}, {}
		for _, path in ipairs(paths) do
			titles[path] = row_title(path, key)
			uses[titles[path]] = (uses[titles[path]] or 0) + 1
		end
		for _, path in ipairs(paths) do
			local tab = split(path)[4]
			if uses[titles[path]] > 1 and key:find("^hero:") and tab then
				tabs[path] = tab
				titles[path] = localized(tab) .. " › " .. titles[path]
			end
		end
		table.sort(paths, function(x, y)
			return lower(titles[x]) < lower(titles[y])
		end)
		for _, path in ipairs(paths) do
			new_row(category, path, tabs[path])
		end
	end
	state.built = true
end

local function ensure_row(path)
	local row = rows[path]
	if row then
		return row
	end
	local key = category_key(path, resolve(path) ~= nil)
	local tail = categories[#categories]
	local category = (tail and tail.key == key) and tail or new_category(key)
	return new_row(category, path)
end

local function apply_visibility()
	local snap = current()
	ui.empty:Visible(snap == nil)
	for _, category in ipairs(categories) do
		local shown = 0
		for _, row in ipairs(category.rows) do
			local show = row.entry ~= nil and (state.search == "" or row.search:find(state.search, 1, true) ~= nil)
			row.switch:Visible(show)
			if show then
				shown = shown + 1
			end
		end
		category.header:Visible(shown > 0)
		if shown > 0 then
			category.header:ForceLocalization(category.title .. " · " .. shown)
		end
	end
end

local function sync_rows()
	local snap = current()
	local active = {}
	if snap then
		for _, entry in ipairs(snap.binds) do
			local row = ensure_row(entry.p)
			active[row] = true
			row.entry = entry
			row.exp_on = entry.on ~= false
			row.exp_a, row.exp_b = normalized(entry.a, entry.b)
			row.switch:Set(row.exp_on)
			row.bind:Set(entry.a or 0, entry.b or 0)
		end
	end
	for _, row in pairs(rows) do
		if not active[row] then
			row.entry = nil
		end
	end
	apply_visibility()
end

local function refresh_combo()
	local items = {}
	for _, snap in ipairs(store.snapshots) do
		items[#items + 1] = string.format("%s · %d", snap.name, #snap.binds)
	end
	if #items == 0 then
		items[1] = L("ui.no_snapshots")
		state.selected = 0
	elseif state.selected < 1 or state.selected > #items then
		state.selected = 1
	end
	ui.snapshot:Update(items, math.max(state.selected - 1, 0))
	ui.snapshot:Set(math.max(state.selected - 1, 0))
	local snap = current()
	ui.rename_to:Set(snap and snap.name or "")
end

local function full_sync()
	refresh_combo()
	sync_rows()
	ui.sync:Set(state.token)
	state.pending = nil
end

local function config_switched(now)
	if ui.sync:Get() ~= state.token then
		return true
	end
	if now >= state.next_tail then
		state.next_tail = now + SLOW_POLL
		local stamp = read_last_update()
		if stamp and stamp ~= state.last_update then
			local first = state.last_update == nil
			state.last_update = stamp
			return not first
		end
	end
	return false
end

local function collect_edits()
	local edits = {}
	for _, row in pairs(rows) do
		if row.entry then
			local on = row.switch:Get()
			local ok, a, b = pcall(row.bind.Buttons, row.bind)
			if ok then
				local x, y = normalized(a, b)
				if on ~= row.exp_on or x ~= row.exp_a or y ~= row.exp_b then
					edits[#edits + 1] = { row = row, on = on, a = a, b = b }
				end
			end
		end
	end
	return edits
end

local function commit(edits)
	for _, edit in ipairs(edits) do
		local row, entry = edit.row, edit.row.entry
		entry.on = edit.on
		entry.a, entry.b = edit.a, edit.b
		row.exp_on = edit.on
		row.exp_a, row.exp_b = normalized(edit.a, edit.b)
	end
	save_store()
end

local function new_token()
	state.switches = state.switches + 1
	return string.format("%d-%d-%d", os.time(), math.random(100000, 999999), state.switches)
end

local function disarm_delete()
	state.delete_armed = 0
	state.delete_target = nil
	ui.delete:ForceLocalization(L("delete"))
end

local function flush_edits()
	local edits = collect_edits()
	if #edits > 0 then
		commit(edits)
	end
	state.pending = nil
end

local function on_switch()
	if ui.sync:Get() == state.token then
		flush_edits()
	end
	state.last_update = read_last_update() or state.last_update
	state.token = new_token()
	full_sync()
	disarm_delete()
	ui.name:Set(auto_name())
end

local function check_selection()
	local picked = ui.snapshot:Get() + 1
	if picked ~= state.selected and store.snapshots[picked] then
		flush_edits()
		state.selected = picked
		disarm_delete()
		ui.rename_to:Set(store.snapshots[picked].name)
		sync_rows()
	end
end

local function settle()
	local stamp = read_last_update()
	if ui.sync:Get() ~= state.token or (stamp and state.last_update and stamp ~= state.last_update) then
		on_switch()
	else
		check_selection()
		flush_edits()
	end
end

local function do_save()
	local name = trim(ui.name:Get())
	settle()
	local list = live_binds()
	if not list then
		report({ L("ui.read_failed") })
		return
	end
	local binds = {}
	for _, item in ipairs(list) do
		if bound(item.a, item.b) then
			binds[#binds + 1] = { p = item.path, a = item.a, b = item.b, on = true }
		end
	end
	table.sort(binds, function(x, y)
		return x.p < y.p
	end)
	if name == "" then
		name = auto_name()
	end
	table.insert(store.snapshots, 1, { name = name, binds = binds })
	save_store()
	state.selected = 1
	full_sync()
	ui.name:Set(auto_name())
	report({ string.format(L("ui.saved"), #binds) })
end

local function short_list(names)
	if #names == 0 then
		return nil
	end
	local shown = {}
	for i = 1, math.min(3, #names) do
		shown[i] = names[i]
	end
	local text = table.concat(shown, ", ")
	if #names > 3 then
		text = text .. ", " .. string.format(L("ui.more"), #names - 3)
	end
	return text
end

local function do_load()
	settle()
	local snap = current()
	if not snap then
		return
	end
	local full = ui.mode:Get() == 1
	local list = live_binds()
	if not list then
		report({ L("ui.read_failed") })
		return
	end
	local mine, in_snapshot = {}, {}
	for _, entry in ipairs(snap.binds) do
		in_snapshot[entry.p] = entry
		if entry.on ~= false then
			mine[#mine + 1] = entry
		end
	end
	local others = {}
	for _, item in ipairs(list) do
		local entry = in_snapshot[item.path]
		if not (entry and entry.on ~= false) then
			others[#others + 1] = item
		end
	end
	local set, cleared, overlaps, missing, wiped = 0, {}, {}, {}, 0
	local cleared_paths = {}
	for _, entry in ipairs(mine) do
		local widget = resolve(entry.p)
		if not widget then
			missing[#missing + 1] = pretty(entry.p)
		else
			local my_hero = hero_of(entry.p)
			for _, other in ipairs(others) do
				if not cleared_paths[other.path] and same_keys(entry.a, entry.b, other.a, other.b) then
					local other_hero = hero_of(other.path)
					if not other_hero and not my_hero then
						other.widget:Set(Enum.ButtonCode.KEY_NONE)
						other.a, other.b = 0, 0
						cleared_paths[other.path] = true
						cleared[#cleared + 1] = pretty(other.path)
					elseif not other_hero or not my_hero or other_hero == my_hero then
						overlaps[#overlaps + 1] = pretty(entry.p) .. " ↔ " .. pretty(other.path)
					end
				end
			end
			widget:Set(entry.a or 0, entry.b or 0)
			set = set + 1
		end
	end
	if full then
		for _, other in ipairs(others) do
			if not in_snapshot[other.path] and not cleared_paths[other.path] and bound(other.a, other.b) then
				other.widget:Set(Enum.ButtonCode.KEY_NONE)
				wiped = wiped + 1
			end
		end
	end
	local lines = { string.format(L("ui.loaded"), set, #cleared, #missing, #overlaps) }
	if full then
		lines[#lines + 1] = string.format(L("ui.full_cleared"), wiped)
	end
	local cleared_text = short_list(cleared)
	if cleared_text then
		lines[#lines + 1] = string.format(L("ui.cleared_line"), cleared_text)
	end
	local overlap_text = short_list(overlaps)
	if overlap_text then
		lines[#lines + 1] = string.format(L("ui.overlap_line"), overlap_text)
	end
	local missing_text = short_list(missing)
	if missing_text then
		lines[#lines + 1] = string.format(L("ui.missing_line"), missing_text)
	end
	report(lines)
end

local function do_rename()
	local name = trim(ui.rename_to:Get())
	settle()
	local snap = current()
	if not snap or name == "" then
		return
	end
	snap.name = name
	save_store()
	refresh_combo()
	report({ L("ui.renamed") })
end

local function do_delete()
	settle()
	local snap = current()
	if not snap then
		return
	end
	local now = chronos.nanotime()
	local since = now - state.delete_armed
	if state.delete_armed == 0 or since > CONFIRM_WINDOW or state.delete_target ~= snap then
		state.delete_armed = now
		state.delete_target = snap
		ui.delete:ForceLocalization(L("ui.confirm_delete"))
		return
	end
	if since < CONFIRM_MIN then
		return
	end
	disarm_delete()
	table.remove(store.snapshots, state.selected)
	save_store()
	if state.selected > #store.snapshots then
		state.selected = #store.snapshots
	end
	full_sync()
	report({ L("ui.deleted") })
end

ui.name = texts(g_new:Input("name", "", "\u{f02b}"), "name", "name_tip")
texts(g_new:Button("save", do_save), "save")

ui.snapshot = texts(g_snaps:Combo("snapshot", { "—" }, 0), "snapshot", "snapshot_tip")
ui.snapshot:Icon("\u{f0c5}")
ui.manage = texts(ui.snapshot:Gear("manage", "\u{f044}"), "manage")
ui.rename_to = texts(ui.manage:Input("rename_to", "", "\u{f02b}"), "rename_to")
texts(ui.manage:Button("rename", do_rename), "rename")
ui.delete = texts(ui.manage:Button("delete", do_delete, true), "delete")
ui.view = texts(g_snaps:Label("view", "\u{f03a}"), "view", "view_tip")
ui.panel = texts(ui.view:Gear("view_title"), "view_title")
ui.search = texts(ui.panel:Input("search", "", "\u{f002}"), "search")
ui.empty = texts(ui.panel:Label("empty_hint", "\u{f05a}"), "ui.empty")

ui.mode = texts(g_load:Combo("mode", { L("mode_mine"), L("mode_full") }, 0), "mode", "mode_tip")
ui.mode:Icon("\u{f0ec}")
texts(g_load:Button("load", do_load), "load")
for i = 1, REPORT_LINES do
	local label = g_load:Label("report_" .. i)
	label:Visible(false)
	ui.report[i] = label
end
ui.sync = g_load:Input("sync", "")
ui.sync:Visible(false)

local function relocalize()
	for _, item in ipairs(labelled) do
		item.widget:ForceLocalization(L(item.key))
		if item.tip then
			item.widget:ToolTip(L(item.tip))
		end
	end
	local mode = ui.mode:Get()
	ui.mode:Update({ L("mode_mine"), L("mode_full") }, mode)
	ui.mode:Set(mode)
	for _, category in ipairs(categories) do
		category.title = category_title(category.key)
		for _, row in ipairs(category.rows) do
			label_row(row)
		end
	end
	disarm_delete()
	refresh_combo()
	apply_visibility()
	report({})
end

local function poll(now)
	if not state.built then
		return
	end
	local code = current_language()
	if code ~= language then
		language = code
		relocalize()
	end
	if config_switched(now) then
		on_switch()
		return
	end
	check_selection()
	local query = lower(trim(ui.search:Get()))
	if query ~= state.search then
		state.search = query
		apply_visibility()
	end
	if state.delete_armed > 0 and now - state.delete_armed > CONFIRM_WINDOW then
		disarm_delete()
	end
	if #collect_edits() > 0 then
		state.pending = state.pending or now
		if now - state.pending >= COMMIT_DELAY then
			flush_edits()
		end
	else
		state.pending = nil
	end
end

function script.OnScriptsLoaded()
	build_hero_icons()
	load_store()
	local paths = {}
	local list = live_binds()
	for _, item in ipairs(list or {}) do
		paths[#paths + 1] = item.path
	end
	build_rows(paths)
	state.token = new_token()
	state.last_update = read_last_update()
	ui.name:Set(auto_name())
	full_sync()
end

function script.OnFrame()
	local now = chronos.nanotime()
	if now < state.next_poll then
		return
	end
	state.next_poll = now + (Menu.Opened() and FAST_POLL or SLOW_POLL)
	if not pcall(poll, now) then
		state.next_poll = now + 3
	end
end

return script
