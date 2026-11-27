--[[
     ~ qLocalization
     ~ automatic localization wrapper for Lua menu interfaces

     ~ author: qfun (qfun_g9s)
]]

local qLocalization = (function()
	local lib = {}

	local state = {
		lang = Menu.Find("SettingsHidden", "", "", "", "Main", "Language"),
		instances = {},
	}

	local setters = {
		ToolTip = "tooltip",
	}

	local helpers
	do
		helpers = {
			resolve = function(root, path)
				for key in path:gmatch("[^.]+") do
					if type(root) ~= "table" then
						return
					end

					root = root[key]
				end

				return root
			end,

			is_object = function(value)
				return type(value) == "table" or type(value) == "userdata"
			end,

			has_method = function(object, name)
				return helpers.is_object(object) and type(object[name]) == "function"
			end,

			is_menu_object = function(value)
				return helpers.has_method(value, "Name") and helpers.has_method(value, "Type")
			end,

			is_list = function(value)
				if type(value) ~= "table" or #value == 0 then
					return false
				end

				for i = 1, #value do
					if type(value[i]) ~= "string" then
						return false
					end
				end

				return true
			end,

			is_indexed_list = function(object)
				return helpers.has_method(object, "List") and not helpers.has_method(object, "ListEnabled")
			end,
		}
	end

	function lib.new(translations)
		local languages = {}

		for i, name in ipairs(state.lang and state.lang:List() or {}) do
			local code = name:match("%a+")

			if code and translations[code] then
				languages[i - 1] = code
			end
		end

		local localization = {
			translations = translations,
			languages = languages,
			objects = {},
		}

		local methods
		do
			methods = {
				get_language = function(language_index)
					if language_index == nil and state.lang then
						language_index = state.lang:Get()
					end

					return localization.languages[language_index] or "en"
				end,

				localize = function(path, language_index)
					if type(path) ~= "string" then
						return path
					end

					local language = methods.get_language(language_index)

					return helpers.resolve(localization.translations[language], path)
						or helpers.resolve(localization.translations.en, path)
						or path
				end,

				has = function(path)
					if type(path) ~= "string" then
						return false
					end

					return helpers.resolve(localization.translations.en, path) ~= nil
						or helpers.resolve(localization.translations[methods.get_language()], path) ~= nil
				end,

				localize_items = function(items, language_index)
					local result, localized = {}, false

					for i = 1, #items do
						local value = items[i]

						if methods.has(value) then
							result[i] = methods.localize(value, language_index)
							localized = true
						else
							result[i] = value
						end
					end

					return result, localized
				end,

				apply = function(object, kind, path, language_index)
					if kind == "label" then
						object:ForceLocalization(methods.localize(path, language_index))
					elseif kind == "tooltip" then
						object:ToolTip(methods.localize(path, language_index))
					elseif kind == "items" then
						local value = object:Get()

						object:Update((methods.localize_items(path, language_index)))
						object:Set(value)
					end
				end,

				track = function(object, kind, path, apply_now)
					local record = localization.objects[object]

					if record == nil then
						record = {}
						localization.objects[object] = record
					end

					record[kind] = path

					if apply_now then
						methods.apply(object, kind, path)
					end
				end,

				register = function(object, path)
					if not methods.has(path) or not helpers.has_method(object, "ForceLocalization") then
						return
					end

					methods.track(object, "label", path, true)
				end,

				update = function(language_index)
					for object, record in pairs(localization.objects) do
						for kind, path in pairs(record) do
							methods.apply(object, kind, path, language_index)
						end
					end
				end,

				wrap = function(target, bind_self)
					if not helpers.is_object(target) then
						return target
					end

					local proxy

					proxy = setmetatable({}, {
						__index = function(_, key)
							local member = target[key]

							if type(member) ~= "function" then
								return member
							end

							return function(...)
								local args = table.pack(...)

								if bind_self and args[1] == proxy then
									table.remove(args, 1)
									args.n = args.n - 1
								end

								if key == "Switch" and args.n < 2 then
									args[2] = false
									args.n = 2
								end

								local name_path, item_paths

								if setters[key] then
									if methods.has(args[1]) then
										methods.track(target, setters[key], args[1], false)

										args[1] = methods.localize(args[1])
									end
								else
									local name_index = bind_self and 1 or args.n

									if methods.has(args[name_index]) then
										name_path = args[name_index]
									end

									local items_index

									if key == "Combo" then
										items_index = 2
									elseif key == "Update" and helpers.is_indexed_list(target) then
										items_index = 1
									end

									if items_index ~= nil and helpers.is_list(args[items_index]) then
										local items, localized = methods.localize_items(args[items_index])

										if localized then
											item_paths = args[items_index]
											args[items_index] = items
										end
									end
								end

								local results

								if bind_self then
									results = table.pack(member(target, table.unpack(args, 1, args.n)))
								else
									results = table.pack(member(table.unpack(args, 1, args.n)))
								end

								for i = 1, results.n do
									local result = results[i]

									if helpers.is_menu_object(result) then
										if name_path then
											methods.register(result, name_path)
										end

										if item_paths then
											methods.track(result, "items", item_paths, false)
											item_paths = nil
										end

										results[i] = methods.wrap(result, true)
									end
								end

								if item_paths then
									methods.track(target, "items", item_paths, false)
								end

								return table.unpack(results, 1, results.n)
							end
						end,

						__newindex = function(_, key, value)
							target[key] = value
						end,
					})

					return proxy
				end,
			}
		end

		state.instances[methods] = true

		return {
			GetLanguage = methods.get_language,

			Get = methods.localize,
			Localize = methods.localize,

			Update = methods.update,
			Register = methods.register,

			Wrap = methods.wrap,

			WrapLibrary = function(library)
				return methods.wrap(library, false)
			end,
		}
	end

	if state.lang then
		state.lang:SetCallback(function(this)
			local language_index = this:Get()

			for methods in pairs(state.instances) do
				methods.update(language_index)
			end
		end, true)
	else
		Log.Write("[qLocalization] Language widget not found, using English fallback")
	end

	return lib
end)()

local script = {}

local localization = qLocalization.new({
    en = {
        tc_share_step_one = "1. Select the Settings code field",
        tc_share_step_two = "2. Ctrl+A selects the whole code",
        tc_share_step_three = "3. Ctrl+C copies it to clipboard",
        tc_share_paste_hint = "To import: paste code, then Paste settings",
        tc_copy_settings = "Share settings",
        tc_paste_settings = "Paste settings",
        tc_share_code = "Settings code",
        tc_share_tip = "Copy settings fills this field. Use Ctrl+A, Ctrl+C to share; paste a code here and press Paste settings.",
        tc_share_status = "Settings exchange",
        tc_share_exported = "Settings code ready",
        tc_share_imported = "Settings applied",
        tc_share_invalid = "Invalid settings code",
        tc_share_missing = "No TCSET1 or TCSET2 code found",
        tc_share_truncated = "Code incomplete. Copy it again in full.",
        tc_share_checksum = "Code changed during copying. Copy it again.",
        tc_share_incompatible = "No compatible settings in this code",
        tc_share_write_failed = "Could not apply settings",
        tc_share_filter = "What to import",
        tc_share_filter_tip = "Only checked categories will be applied from the code.",
        tc_share_filter_general = "Combo modes and behavior",
        tc_share_filter_keys = "Key binds",
        tc_share_filter_abilities = "Abilities and custom order",
        tc_share_filter_items = "Items and priorities",
        tc_share_filter_mines = "Mine settings",
        tc_share_filter_visuals = "Visuals and colors",
        tc_share_filter_empty = "The code has no settings in the selected categories",
        tc_share_export_failed = "Could not generate settings code",
        tc_share_export_truncated = "The input field cut off the generated code",
        tc_blink_entry = "Start with Blink",
        tc_tazer_entry = "Start with Tazer",
        tc_tazer_entry_tip = "Uses Reactive Tazer first if available, then Blink if enabled, then the rest of the combo.",
        tc_tazer_root = "Gleipnir / Atos after Tazer",
        tc_tazer_root_tip = "Uses Gleipnir or Rod of Atos after Reactive Tazer. In Custom order, also enable the Gleipnir / Atos icon.",
        tc_blink_entry_tip = "Blinks near the enemy under the cursor, immediately casts Hex (or Gleipnir / Atos if no Hex), plants 1 quick mine along their path, then jumps with Blast Off and continues the combo.",
        tc_blink_entry_wait = "Combo: Blink is unavailable",
        tc_blink_entry_range = "Combo: enemy is out of Blink range",
        tc_blink_entry_failed = "Combo: Blink was not confirmed",
        tc_fountain_missing = "Enemy fountain not found",
        tc_fountain_jump_missing = "Learn Blast Off to use the fountain combo",
        tc_fountain_items_missing = "Fountain combo needs Blink and Ethereal Blade or Ghost Scepter",
        tc_fountain_wait = "Fountain combo: waiting for Blast Off and items",
        tc_fountain_mana = "Fountain combo: not enough mana to dive and return",
        tc_fountain_range_failed = "Fountain combo: could not reach a launch point",
        tc_fountain_jump_failed = "Fountain combo: Blast Off was not confirmed",
        tc_fountain_return_failed = "Fountain combo: could not Blink back",
        tc_reset_colors = "Reset colors",
        tc_colors_line = "【 LINE AND HERO 】",
        tc_colors_target = "【 TARGET INDICATOR 】",
        tc_colors_other = "【 MINES AND BARRELS 】",
        tc_color_preview = "Live color preview",
        tc_color_preview_tip = "Show a hero image with your colors while the menu is open.",
        tc_preview_title = "Color preview",
        tc_preview_active = "Combo",
        tc_preview_range = "Within range",
        tc_preview_far = "Out of range",
        tc_gear_colors = "Colors",
        tc_color_tip = "Choose the color and opacity for this visual element.",
        tc_other_visual_colors = "Color settings",
        tc_color_target_active = "Locked target",
        tc_color_target_idle = "Target preview",
        tc_color_hero_glow_active = "Hero glow in combo",
        tc_color_hero_glow_idle = "Hero glow in preview",
        tc_color_hero_ring_active = "Hero ring in combo",
        tc_color_hero_ring_idle = "Hero ring in preview",
        tc_color_line_glow_active = "Line glow in combo",
        tc_color_line_core_active = "Line in combo",
        tc_color_line_arrow_active = "Arrows in combo",
        tc_color_line_glow_range = "Line glow within range",
        tc_color_line_core_range = "Line within range",
        tc_color_line_arrow_range = "Arrows within range",
        tc_color_line_glow_far = "Line glow out of range",
        tc_color_line_core_far = "Line out of range",
        tc_color_line_arrow_far = "Arrows out of range",
        tc_color_barrel_ring = "Barrel radius",
        tc_color_barrel_point = "Barrel center",
        tc_color_mine_preview = "Mine layout preview",
        tc_color_mine_ring = "Mine marker",
        tc_color_mine_point = "Mine center",
        tc_gear_combo = "Combo key settings",
        tc_key_control = "Activation",
        tc_key_control_tip = "Hold: release to stop.\nPress: press again to stop.",
        tc_fountain_key = "Fountain combo key",
        tc_fountain_tip = "Approaches and casts Blast Off, then uses Ethereal Blade or Ghost on self, mines and Blink back.\nRequires Blink and one protection item.",
        tc_fountain_gear = "Fountain combo settings",
        tc_fountain_control = "Activation",
        tc_fountain_bind = "Techies fountain combo",
        tc_key_hold = "Hold",
        tc_key_press = "Press",
        tc_build_info = "Version: 2.4",
        tc_build_info_tip = "Update v2.4\n\n• Adapted for Patch 7.42: 0.25s mine cooldown, mana cost, and 4-mine diamond/grid geometry.\n• Smart chain-control: Hex chains into stun, Gleipnir / Atos chains after Hex or stun without overlapping.\n• Fixed Custom Order: Tazer, Blink, Gleipnir / Atos, Hex, M.A.D., and Sticky Bomb follow queue order.\n• Faster cast pipeline (fast instant orders, airborne cast optimization). Winds combo removed.",

        tc_cast_mode = "Cast mode",
        tc_cast_mode_tip = "Cursor follows the mouse. Lock point freezes it on press.\nLock target keeps one enemy for the combo.",
        tc_cast_cursor = "Cursor",
        tc_cast_point = "Lock point",
        tc_cast_target = "Lock target",
        tc_mine_count = "Mines per wave",
        tc_mine_count_tip = "Mines per wave, including after Refresher. Four requires the extra charge talent. Zero disables placement.",
        tc_smart_mines = "Smart mine count",
        tc_smart_mines_tip = "Calculates how many mines are needed to kill the target using HP, barriers, magic resist, spell amp, and ready skills/items. Mines per wave acts as the maximum cap.",
        tc_smart_mines_margin = "Damage margin, %",
        tc_smart_mines_margin_tip = "Extra lethal damage buffer for sticks, healing, or enemy movement toward the mine edge.",
        tc_mine_settings = "Mine settings",
        tc_mine_settings_tip = "Formation distance and timing for Proximity Mines.",
        tc_mine_ring = "Formation radius, units",
        tc_mine_ring_tip = "Distance from the formation center. Four mines need a radius of at least 252 units with the current spacing.",
        tc_mine_near_auto = "Auto placement distance in flight",
        tc_mine_near_auto_tip = "Automatically calculates when to start placing mines in flight from live Proximity Mines cast range (includes Aether Lens, neutrals, and talents).",
        tc_mine_near = "Placement distance in flight, units",
        tc_mine_near_tip = "Manual distance before landing to start placing mines in flight (used when Auto distance is disabled).",
        tc_order_interval = "Minimum mine interval, ms",
        tc_order_interval_tip = "Minimum gap between mine orders. Base cooldown is 250 ms. Turning, server updates and cast confirmation can increase the actual gap.",
        tc_legit = "Legit mines",
        tc_legit_tip = "Random mine offsets and pauses before placement.",
        tc_legit_jitter = "Position jitter, units",
        tc_legit_jitter_tip = "Maximum random offset. Invalid positions are rejected.",
        tc_legit_pause = "Extra random pause, ms",
        tc_legit_pause_tip = "Adds a random delay of up to this value before each mine order.",
        tc_debug_settings = "Diagnostics",
        tc_debug = "Debug log",
        tc_debug_tip = "Log state changes and issued orders for troubleshooting.",

        tc_group_hero = "Hero Settings",
        tc_group_goods = "Items Settings",
        tc_group_legit = "Mines",
        tc_group_visual = "Visual",
        tc_custom_order = "Custom order",
        tc_custom_order_tip = "Drag abilities and items into the desired order. Items must also be enabled in Items Usage. In Aggressive mode, Hex (or Gleipnir / Atos without Hex) has priority during Blast Off.",
        tc_order_drag_tip = "Drag icons to change their order. The blue Gleipnir icon controls both Gleipnir and Rod of Atos.\nApplied when Custom order is enabled.",
        tc_enable = "Enable",
        tc_enable_tip = "Master switch for Techies combo",
        tc_key = "Combo Key",
        tc_key_tip = "Choose Hold or Press in the gear settings.",
        tc_mode = "Combo Mode",
        tc_mode_tip = "Aggressive: instant Hex (or Gleipnir / Atos if no Hex) and items during Blast Off flight.\nMax Damage: chains Hex after Blast Off stun, then Gleipnir / Atos at the end of control.",
        tc_aggressive = "Aggressive",
        tc_maxdmg = "Max Damage",
        tc_abilities = "Abilities and Items",
        tc_detonate = "Detonate Tazer after jump",
        tc_detonate_tip = "Automatically detonate Reactive Tazer after landing from Blast Off! or near the target. Turn off to keep Tazer active.",
        tc_draw_target = "Target Indicator",
        tc_draw_target_tip = "Draw circles around the currently locked target",
        tc_draw_line = "Targeting Line",
        tc_draw_line_tip = "Draw the targeting line during combo.",
        tc_draw_kill_skull = "Kill Indicator (Skulls)",
        tc_draw_kill_skull_tip = "Draws a skull icon next to enemy heroes: yellow when combo almost kills, red when combo is 100% lethal.",
        tc_gear_kill_skull = "Kill indicator settings",
        tc_kill_skull_near = "Yellow skull threshold, %",
        tc_kill_skull_near_tip = "Minimum percentage of lethal combo damage required to show the yellow skull.",
        tc_kill_skull_x = "Horizontal offset, px",
        tc_kill_skull_x_tip = "Shift the skull icon left or right relative to the enemy health bar.",
        tc_kill_skull_y = "Vertical offset, px",
        tc_kill_skull_y_tip = "Shift the skull icon up or down relative to the enemy health bar.",
        tc_use_items = "Items Usage",
        tc_use_items_tip = "Enable items for the main combo. In Custom order, also add the items to Abilities and Items.",
        tc_breaker = "Linkbreaker Items",
        tc_linken_tip = "Spends the first available item when Linken's Sphere is active. Drag to prioritize.",
        tc_refresher = "Use Refresher",
        tc_refresher_tip = "Refreshes abilities and items after the combo and repeats execution",
        tc_soul_ring = "Use Soul Ring",
        tc_soul_ring_tip = "Automatically uses Soul Ring at the start of combo for bonus mana",
        tc_blink = "Blink Out",
        tc_blink_tip = "Blinks away once the combo is finished. Waits out damage lockout on dagger.",
        tc_gear_blink_out = "Blink Out Settings",
        tc_blink_to = "Blink Destination",
        tc_to_fountain = "Allied Fountain",
        tc_to_ally = "Nearest Ally",
        tc_use_mad = "M.A.D.",
        tc_use_mad_tip = "Plants and detonates M.A.D. whenever it is available in the combo. Custom order uses the M.A.D. slot.",
    },
    ru = {
        tc_share_step_one = "1. Открой поле Код настроек",
        tc_share_step_two = "2. Ctrl+A - выделить код",
        tc_share_step_three = "3. Ctrl+C - скопировать",
        tc_share_paste_hint = "Для импорта: вставь код и нажми кнопку",
        tc_copy_settings = "Поделится настройками",
        tc_paste_settings = "Вставить настройки",
        tc_share_code = "Код настроек",
        tc_share_tip = "Кнопка копирования заполнит поле. Ctrl+A, Ctrl+C - скопировать. Вставь чужой код сюда и нажми Вставить настройки.",
        tc_share_status = "Обмен настройками",
        tc_share_exported = "Код настроек готов",
        tc_share_imported = "Настройки применены",
        tc_share_invalid = "Некорректный код настроек",
        tc_share_missing = "Код TCSET1 или TCSET2 не найден",
        tc_share_truncated = "Код обрезан. Скопируйте его целиком.",
        tc_share_checksum = "Код изменился при копировании. Скопируйте его заново.",
        tc_share_incompatible = "В коде нет совместимых настроек",
        tc_share_write_failed = "Не удалось применить настройки",
        tc_share_filter = "Что импортировать",
        tc_share_filter_tip = "Из кода применяются только отмеченные категории.",
        tc_share_filter_general = "Режимы и поведение комбо",
        tc_share_filter_keys = "Клавиши",
        tc_share_filter_abilities = "Способности и свой порядок",
        tc_share_filter_items = "Предметы и приоритеты",
        tc_share_filter_mines = "Настройки мин",
        tc_share_filter_visuals = "Визуал и цвета",
        tc_share_filter_empty = "В коде нет настроек из выбранных категорий",
        tc_share_export_failed = "Не удалось создать код настроек",
        tc_share_export_truncated = "Поле ввода обрезало сгенерированный код",
        tc_blink_entry = "Начинать с блинка",
        tc_tazer_entry = "Начинать с тазера",
        tc_tazer_entry_tip = "Сначала применяет Reactive Tazer, если он готов. Затем блинк, если включён, и остальной прокаст.",
        tc_tazer_root = "Gleipnir / Atos после тазера",
        tc_tazer_root_tip = "Применяет Gleipnir или Rod of Atos после Reactive Tazer. В «Своём порядке» также включи иконку Gleipnir / Atos.",
        tc_blink_entry_tip = "Блинк к врагу под курсором, моментально кидает Хекс (или Глейпнир / Атос без Хекса), ставит 1 мину на ход врагу и прыгает с Blast Off в остальной прокаст.",
        tc_blink_entry_wait = "Комбо: блинк недоступен",
        tc_blink_entry_range = "Комбо: враг вне дальности блинка",
        tc_blink_entry_failed = "Комбо: блинк не подтвердился",
        tc_fountain_missing = "Вражеский фонтан не найден",
        tc_fountain_jump_missing = "Прокачайте Blast Off для комбо на фонтан",
        tc_fountain_items_missing = "Для фонтана нужны блинк и Ethereal Blade или Ghost Scepter",
        tc_fountain_wait = "Фонтан: ждём готовности Blast Off и предметов",
        tc_fountain_mana = "Фонтан: не хватает маны на прыжок и выход",
        tc_fountain_range_failed = "Фонтан: не удалось дойти до точки прыжка",
        tc_fountain_jump_failed = "Фонтан: прыжок Blast Off не подтвердился",
        tc_fountain_return_failed = "Фонтан: не удалось вернуться блинком",
        tc_reset_colors = "Сброс цветов",
        tc_colors_line = "【 ЛИНИЯ И ГЕРОЙ 】",
        tc_colors_target = "【 ИНДИКАТОР ЦЕЛИ 】",
        tc_colors_other = "【 МИНЫ И БОЧКИ 】",
        tc_color_preview = "Предпросмотр цветов",
        tc_color_preview_tip = "Показывать картинку с героями и твоими цветами при открытом меню.",
        tc_preview_title = "Предпросмотр цветов",
        tc_preview_active = "Комбо",
        tc_preview_range = "В радиусе",
        tc_preview_far = "Вне радиуса",
        tc_gear_colors = "Настройки цветов",
        tc_color_tip = "Настрой цвет и прозрачность этого элемента.",
        tc_other_visual_colors = "Настройки цвета",
        tc_color_target_active = "Захваченная цель",
        tc_color_target_idle = "Предпросмотр цели",
        tc_color_hero_glow_active = "Свечение героя в комбо",
        tc_color_hero_glow_idle = "Свечение героя при наведении",
        tc_color_hero_ring_active = "Круг героя в комбо",
        tc_color_hero_ring_idle = "Круг героя при наведении",
        tc_color_line_glow_active = "Свечение линии в комбо",
        tc_color_line_core_active = "Линия в комбо",
        tc_color_line_arrow_active = "Стрелки в комбо",
        tc_color_line_glow_range = "Свечение линии в радиусе",
        tc_color_line_core_range = "Линия в радиусе",
        tc_color_line_arrow_range = "Стрелки в радиусе",
        tc_color_line_glow_far = "Свечение линии вне радиуса",
        tc_color_line_core_far = "Линия вне радиуса",
        tc_color_line_arrow_far = "Стрелки вне радиуса",
        tc_color_barrel_ring = "Радиус бочки",
        tc_color_barrel_point = "Центр бочки",
        tc_color_mine_preview = "Предпросмотр расстановки мин",
        tc_color_mine_ring = "Маркер мины",
        tc_color_mine_point = "Центр мины",
        tc_gear_combo = "Настройки клавиши комбо",
        tc_key_control = "Запуск комбо",
        tc_key_control_tip = "Удерживать: отпускание останавливает комбо.\nНажать: повторное нажатие останавливает комбо.",
        tc_fountain_key = "Клавиша комбо фонтан",
        tc_fountain_tip = "Подход, Blast Off, Ethereal Blade или Ghost на себя, мины и блинк назад.\nНужны блинк и один предмет защиты.",
        tc_fountain_gear = "Настройки комбо фонтан",
        tc_fountain_control = "Запуск комбо",
        tc_fountain_bind = "Комбо Techies фонтан",
        tc_key_hold = "Удерживать",
        tc_key_press = "Нажать",
        tc_build_info = "Версия: 2.4",
        tc_build_info_tip = "Обновление v2.4\n\n• Адаптация под патч 7.42: учтён кд 0.25 с и манакост мин, схема под 4 мины.\n• Умный чейн-контроль: Hex продлевает стан, Gleipnir / Atos ложится строго в конец контроля.\n• Починен «Свой порядок»: Tazer, блинк, Gleipnir / Atos, Hex и M.A.D. идут строго по очереди.\n• Ускорен прокаст, удалено комбо через ветра.",

        tc_cast_mode = "Режим каста",
        tc_cast_mode_tip = "Курсор следует за мышью. Фикс точки запоминает её.\nФикс цели сохраняет одного врага на всё комбо.",
        tc_cast_cursor = "По курсору",
        tc_cast_point = "Фикс точки",
        tc_cast_target = "Фикс цели",
        tc_mine_count = "Мин за волну",
        tc_mine_count_tip = "Мин в каждой волне, включая повторную после Рефрешера. Четыре мины требуют таланта на дополнительный заряд. Ноль отключает установку.",
        tc_smart_mines = "Умный расчёт мин",
        tc_smart_mines_tip = "Сам считает нужное число мин до убийства с учётом HP, барьеров, маг. резиста, spell amp и готовых скиллов/предметов. Ползунок «Мин за волну» задаёт максимум.",
        tc_smart_mines_margin = "Запас урона, %",
        tc_smart_mines_margin_tip = "Дополнительный запас урона на случай стиков, хила или шага врага к краю радиуса мины.",
        tc_mine_settings = "Настройки мин",
        tc_mine_settings_tip = "Настройки расстояний и интервала установки Proximity Mines.",
        tc_mine_ring = "Радиус схемы, ед.",
        tc_mine_ring_tip = "Расстояние от центра схемы. Для четырёх мин минимальный радиус увеличивается до 252 ед., чтобы выдержать расстояние между минами.",
        tc_mine_near_auto = "Авто дистанция в полёте",
        tc_mine_near_auto_tip = "Автоматически рассчитывает момент начала установки мин в полёте от текущей дальности каста Proximity Mines (учитывает Aether Lens, нейтралки и таланты).",
        tc_mine_near = "Дистанция установки в полёте, ед.",
        tc_mine_near_tip = "Ручная дистанция до приземления для начала установки мин в полёте (используется при выключенной авто-дистанции).",
        tc_order_interval = "Мин. интервал между минами, мс",
        tc_order_interval_tip = "Минимальная пауза между командами установки мин. Базовая перезарядка: 250 мс. Разворот и подтверждение игры могут увеличить фактический интервал.",
        tc_legit = "Легит мины",
        tc_legit_tip = "Случайный разброс мин и паузы перед установкой.",
        tc_legit_jitter = "Разброс позиций, ед.",
        tc_legit_jitter_tip = "Максимальное смещение. Недопустимые точки исключаются.",
        tc_legit_pause = "Доп. случайная пауза, мс",
        tc_legit_pause_tip = "Добавляет случайную задержку перед каждой командой установки до указанного значения.",
        tc_debug_settings = "Диагностика",
        tc_debug = "Лог отладки",
        tc_debug_tip = "Записывать смену состояния и отданные команды.",

        tc_group_hero = "Настройки героя",
        tc_group_goods = "Настройки предметов",
        tc_group_legit = "Мины",
        tc_group_visual = "Визуал",
        tc_custom_order = "Свой порядок",
        tc_custom_order_tip = "Перетаскивай способности и предметы в нужном порядке. Предметы также должны быть включены в «Использовании предметов». В агрессивном режиме Hex (или Gleipnir / Atos без Хекса) сохраняет приоритет во время прыжка.",
        tc_order_drag_tip = "Перетаскивайте иконки для смены порядка. Синяя иконка Глейпнира отвечает и за Gleipnir, и за Rod of Atos.\nРаботает при включённом Своём порядке.",
        tc_enable = "Включить",
        tc_enable_tip = "Главный переключатель комбо на Течиса",
        tc_key = "Клавиша комбо",
        tc_key_tip = "Выбери удержание или нажатие в шестерёнке.",
        tc_mode = "Режим комбо",
        tc_mode_tip = "Агрессивный: сразу кидает Hex (или Gleipnir / Atos без Хекса) и предметы ещё в полёте.\nМакс. урон: продлевает стан Blast Off через Hex, а затем Gleipnir / Atos в конец контроля.",
        tc_aggressive = "Агрессивный",
        tc_maxdmg = "Макс. урон",
        tc_abilities = "Способности и предметы",
        tc_detonate = "Взрывать тазер после прыжка",
        tc_detonate_tip = "Автоматически взрывать Reactive Tazer после приземления с Blast Off! или рядом с целью. Выключи, чтобы оставлять тазер активным.",
        tc_draw_target = "Индикатор цели",
        tc_draw_target_tip = "Подсвечивать захваченную цель кругом",
        tc_draw_line = "Линия к цели",
        tc_draw_line_tip = "Показывать линию к цели во время комбо.",
        tc_draw_kill_skull = "Индикатор убийства (черепа)",
        tc_draw_kill_skull_tip = "Рисует значок черепа рядом с врагом: жёлтый, если почти убивает, красный, если 100% убивает за прокаст.",
        tc_gear_kill_skull = "Настройки индикатора убийства",
        tc_kill_skull_near = "Порог жёлтого черепа, %",
        tc_kill_skull_near_tip = "Минимальный процент урона от полного убийства для показа жёлтого черепа.",
        tc_kill_skull_x = "Смещение по горизонтали, px",
        tc_kill_skull_x_tip = "Сдвинуть значок черепа влево или вправо относительно полоски здоровья врага.",
        tc_kill_skull_y = "Смещение по вертикали, px",
        tc_kill_skull_y_tip = "Сдвинуть значок черепа вверх или вниз относительно полоски здоровья врага.",
        tc_use_items = "Использование предметов",
        tc_use_items_tip = "Включи предметы для основного комбо. В «Своём порядке» также отметь их в списке «Способности и предметы».",
        tc_breaker = "Сбивание Линки",
        tc_linken_tip = "Использует первый доступный предмет при активной Линке. Перетаскивайте для смены приоритета.",
        tc_soul_ring = "Использовать Soul Ring",
        tc_soul_ring_tip = "Автоматически прожимать Soul Ring в начале комбо для бонусной маны",
        tc_refresher = "Использовать Refresher",
        tc_refresher_tip = "Обновляет способности и предметы после первого круга и повторяет комбо",
        tc_blink = "Выход блинком",
        tc_blink_tip = "Уходит блинком сразу после завершения прокаста. Ждет отката даггера после урона.",
        tc_gear_blink_out = "Настройки выхода блинком",
        tc_blink_to = "Куда прыгать",
        tc_to_fountain = "К союзному фонтану",
        tc_to_ally = "К ближайшему союзнику",
        tc_use_mad = "M.A.D.",
        tc_use_mad_tip = "Ставит и подрывает M.A.D., когда способность доступна. В «Своём порядке» учитывается место иконки M.A.D.",
    },
})

local UI = localization.WrapLibrary(Menu)

local ui = {}
local extra = { visual = { circles = {}, units = {}, barrel_ready = false }, motion = {} }
local state = {
    step = 0,
    target = nil,
    committed = false,
    next_at = 0,
    deadline = 0,
    refreshed = false,
    done = {},
    reaims = 0,
    aim_pos = nil,
    land_at = 0,
    miss_r = 0,
    mines_planted = 0,
    planted_positions = {},
    planted_at = {},
    smart_mine_cache = nil,
    kill_skull_cache = {},
    mine_center = nil,
    mine_cang = nil,
    mine_positions = nil,
    mine_pending = false,
    mine_pending_idx = 0,
    mine_charges_before = 0,
    mine_pending_until = 0,
    last_mine_cast_at = 0,
    last_mine_charges = nil,
    mine_timeout = 0,
    step4_deadline = 0,
    step5_deadline = 0,
    leap_start = nil,
    eblade_cast_at = 0,
    item_cast_at = {},
    last_attack_at = 0,
    blink_until = 0,
    tazer_detonate_at = nil,
    did_leap = false,
    fountain = nil,
    draw_error = nil,
    logged_cast_start = nil,
    logged_blast_radius = nil,
    test_active_until = nil,
    test_target = nil,
    completed = false,
    mine_start_charges = nil,
    mines_failed = false,
    linken_pending = nil,
    linken_attempts = {},
    item_attempts = {},
    order_busy_until = 0,
    order_tick_frame = -1,
}

local ITEM_NAMES = {
    Hex = { "item_sheepstick" },
    Nullifier = { "item_nullifier" },
    Orchid = { "item_orchid" },
    Bloodthorn = { "item_bloodthorn" },
    ["Ethereal Blade"] = { "item_ethereal_blade" },
    ["Veil of Discord"] = { "item_veil_of_discord" },
    ["Shiva's Guard"] = { "item_shivas_guard" },
    Dagon = { "item_dagon_5", "item_dagon_4", "item_dagon_3", "item_dagon_2", "item_dagon" },
    ["Spirit Vessel"] = { "item_spirit_vessel" },
    ["Urn of Shadows"] = { "item_urn_of_shadows" },
    ["Rod of Atos"] = { "item_rod_of_atos" },
    Gleipnir = { "item_gungir" },
    ["Diffusal Blade"] = { "item_diffusal_blade" },
    Disperser = { "item_disperser" },
    ["Abyssal Blade"] = { "item_abyssal_blade" },
    ["Heaven's Halberd"] = { "item_heavens_halberd", "item_skypiercer" },
    ["Eul's Scepter"] = { "item_cyclone" },
    ["Wind Waker"] = { "item_wind_waker" },
    ["Force Staff"] = { "item_force_staff", "item_caduceus" },
    ["Hurricane Pike"] = { "item_hurricane_pike" },
    Harpoon = { "item_harpoon" },
    Bloodslinger = { "item_bloodslinger" },
}

local BLINK_NAMES = { "item_blink", "item_swift_blink", "item_arcane_blink", "item_overwhelming_blink" }
local REFRESHER_NAMES = { "item_refresher", "item_refresher_shard" }

local MAGIC_PIERCE_ITEMS = { Nullifier = true }
local NO_TARGET_RADIUS = { ["Shiva's Guard"] = 900, ["Veil of Discord"] = 900 }

do
    local migration = { saved = {}, complete = Config.ReadInt("better_techies_combo", "menu_migration_12", 0) > 0, failed = false }
    if not migration.complete then
        local paths = {
            tc_enable={"tc_group_hero","tc_enable"}, tc_key={"tc_group_hero","tc_key"},
            tc_debug={"tc_group_hero","tc_enable","tc_debug_settings","tc_debug"},
            tc_mode={"tc_group_hero","tc_mode"}, tc_cast_mode={"tc_group_hero","tc_cast_mode"},
            tc_mine_count={"tc_group_hero","tc_mine_count"},
            tc_mine_ring={"tc_group_hero","tc_mine_settings","tc_mine_settings","tc_mine_ring"},
            tc_mine_near={"tc_group_hero","tc_mine_settings","tc_mine_settings","tc_mine_near"},
            tc_order_interval={"tc_group_hero","tc_mine_settings","tc_mine_settings","tc_order_interval"},
            tc_legit={"tc_group_hero","tc_legit"},
            tc_legit_jitter={"tc_group_hero","tc_legit","tc_legit_settings","tc_legit_jitter"},
            tc_legit_pause={"tc_group_hero","tc_legit","tc_legit_settings","tc_legit_pause"},
            tc_abilities={"tc_group_hero","tc_abilities"}, tc_detonate={"tc_group_hero","tc_detonate"},
            tc_use_mad={"tc_group_hero","tc_use_mad"},
            tc_draw_line={"tc_group_hero","tc_draw_line"},
            tc_draw_target={"tc_group_hero","tc_draw_target"},
            tc_use_items={"tc_group_goods","tc_use_items"}, tc_breaker={"tc_group_goods","tc_breaker"},
            tc_soul_ring={"tc_group_goods","tc_soul_ring"}, tc_refresher={"tc_group_goods","tc_refresher"},
            tc_blink={"tc_group_goods","tc_blink"}, tc_blink_to={"tc_group_goods","tc_blink","tc_gear_blink_out","tc_blink_to"},
        }
        for key, suffix in pairs(paths) do
            local args={"Heroes","Hero List","Techies","Better Better Techies Combo"}
            for _, value in ipairs(suffix) do args[#args+1]=value end
            local ok, old=pcall(Menu.Find,table.unpack(args))
            if ok and old then
                local saved
                local success=pcall(function()
                    if key=="tc_abilities" or key=="tc_use_items" or key=="tc_breaker" then
                        saved={ids=old:List(),enabled=old:ListEnabled()}
                    elseif key=="tc_key" then
                        saved={value=old:Get(),second=old:Get(1)}
                    else
                        saved={value=old:Get()}
                    end
                end)
                if success and saved then migration.saved[key]=saved end
            end
        end
    end
    local function make_list(group,key,items,expanded)
        local saved=migration.saved[key]
        if saved and saved.ids then
            local by_id,enabled,ordered={},{},{}
            for _,row in ipairs(items) do by_id[row[1]]=row end
            for _,id in ipairs(saved.enabled) do enabled[id]=true end
            for _,id in ipairs(saved.ids) do
                local row=by_id[id]
                if row then row[3]=enabled[id] or false; ordered[#ordered+1]=row; by_id[id]=nil end
            end
            for _,row in ipairs(items) do if by_id[row[1]] then ordered[#ordered+1]=row end end
            items=ordered
        end
        local widget=group:MultiSelect(key,items,expanded)
        extra.share_icons=extra.share_icons or {}
        local icons={}
        for _, row in ipairs(items) do icons[row[1]]=row[2] end
        extra.share_icons[widget]=icons
        if saved then
            local ok=pcall(function() widget:Update(items,expanded,true); widget:Set(saved.enabled) end)
            if not ok then migration.failed=true end
        end
        return widget
    end
    local layout = {saved={}, complete=Config.ReadInt("better_techies_combo","layout_migration_order",0)>0}
    if not layout.complete then
        local paths = {
            mine_count={"tc_mine_count"},
            mine_ring={"tc_mine_settings","tc_mine_settings","tc_mine_ring"},
            mine_near={"tc_mine_settings","tc_mine_settings","tc_mine_near"},
            order_interval={"tc_mine_settings","tc_mine_settings","tc_order_interval"},
            draw_line={"tc_draw_line"},
            draw_target={"tc_draw_target"},
        }
        for field,suffix in pairs(paths) do
            local args={"Heroes","Hero List","Techies","Better Techies Combo","tc_group_hero"}
            for _,key in ipairs(suffix) do args[#args+1]=key end
            local ok,old=pcall(Menu.Find,table.unpack(args))
            if ok and old then
                local success,value=pcall(function() return old:Get() end)
                if success and value~=nil then layout.saved[field]=value end
            end
        end
    end
    local moved_settings = {}
    local moved_settings_key = "layout_migration_23_items"
    if Config.ReadInt("better_techies_combo",moved_settings_key,0)==0 then
        local paths = {
            use_mad={"tc_group_hero","tc_use_mad"},
        }
        for field,suffix in pairs(paths) do
            local args={"Heroes","Hero List","Techies","Better Techies Combo"}
            for _,key in ipairs(suffix) do args[#args+1]=key end
            local ok,old=pcall(Menu.Find,table.unpack(args))
            if ok and old then
                local read_ok,value=pcall(function() return old:Get() end)
                if read_ok then moved_settings[field]=value end
            end
        end
    end
    local items_migration_key = "layout_migration_23_flat_items"
    local previous_item_list
    if Config.ReadInt("better_techies_combo",items_migration_key,0)==0 then
        local ok,old=pcall(Menu.Find,"Heroes","Hero List","Techies","Better Techies Combo",
            "tc_group_goods","tc_items_usage_section","tc_items_usage_gear","tc_use_items")
        if ok and old then
            local read_ok,ids,enabled=pcall(function() return old:List(),old:ListEnabled() end)
            if read_ok and type(ids)=="table" and type(enabled)=="table" then
                previous_item_list = {ids=ids,enabled=enabled}
                migration.saved.tc_use_items = previous_item_list
            end
        end
    end
    local root_migration_key = "layout_migration_23_tazer_root"
    local previous_tazer_root
    if Config.ReadInt("better_techies_combo",root_migration_key,0)==0 then
        local ok,old=pcall(Menu.Find,"Heroes","Hero List","Techies","Better Techies Combo",
            "tc_group_goods","tc_items_usage_section","tc_items_usage_gear","tc_tazer_root")
        if ok and old then
            local read_ok,value=pcall(function() return old:Get() end)
            if read_ok and type(value)=="boolean" then previous_tazer_root=value end
        end
    end
    local hero = UI.Create("Heroes", "Hero List", "Techies", "Better Techies Combo", "tc_group_hero")
    local goods = UI.Create("Heroes", "Hero List", "Techies", "Better Techies Combo", "tc_group_goods")
    local legit_group = hero:Parent():Create("tc_group_legit", Enum.GroupSide.Right)
    local visual_group = hero:Parent():Create("tc_group_visual", Enum.GroupSide.Left)

    local build_info = hero:Label("tc_build_info", "\u{f05a}")
    build_info:ToolTip("tc_build_info_tip")

    ui.enable = hero:Switch("tc_enable", false, "\u{f011}")
    ui.enable:ToolTip("tc_enable_tip")
    local diagnostics = ui.enable:Gear("tc_debug_settings")
    ui.debug = diagnostics:Switch("tc_debug", false, "\u{f188}")
    ui.debug:ToolTip("tc_debug_tip")
    diagnostics:Button("tc_copy_settings", function() extra.export_settings() end)
    diagnostics:Button("tc_paste_settings", function() extra.import_settings() end)
    ui.share_code = diagnostics:Input("tc_share_code", "")
    ui.share_code:ToolTip("tc_share_tip")
    ui.share_status = diagnostics:Label("tc_share_status")
    local filter = diagnostics:Label("tc_share_filter", "\u{f0b0}")
    filter:ToolTip("tc_share_filter_tip")
    local categories = filter:Gear("tc_share_filter")
    extra.import_filter = {}
    for _, id in ipairs({"general","keys","abilities","items","mines","visuals"}) do
        extra.import_filter[id] = categories:Switch("tc_share_filter_"..id, true, "\u{f00c}")
    end
    diagnostics:Label("tc_share_step_one")
    diagnostics:Label("tc_share_step_two")
    diagnostics:Label("tc_share_step_three")
    diagnostics:Label("tc_share_paste_hint")

    ui.key = hero:Bind("tc_key", Enum.ButtonCode.KEY_NONE, "\u{f11c}")
    ui.key:ToolTip("tc_key_tip")
    local combo_settings = ui.key:Gear("tc_gear_combo")
    ui.key_control = combo_settings:Combo("tc_key_control", {"tc_key_hold", "tc_key_press"}, 0)
    ui.key_control:Icon("\u{f11c}")
    ui.key_control:ToolTip("tc_key_control_tip")
    ui.blink_entry = combo_settings:Switch("tc_blink_entry", false)
    ui.blink_entry:Image("panorama/images/items/blink_png.vtex_c")
    ui.blink_entry:ToolTip("tc_blink_entry_tip")

    ui.fountain_key = hero:Bind("tc_fountain_key", Enum.ButtonCode.KEY_NONE, "\u{f11c}")
    ui.fountain_key:ToolTip("tc_fountain_tip")
    ui.fountain_key:Properties(localization.Get("tc_fountain_bind"))
    local fountain_settings = ui.fountain_key:Gear("tc_fountain_gear")
    ui.fountain_control = fountain_settings:Combo("tc_fountain_control", {"tc_key_hold", "tc_key_press"}, 0)
    ui.fountain_control:Icon("\u{f11c}")
    ui.fountain_control:ToolTip("tc_key_control_tip")

    ui.mode = hero:Combo("tc_mode", { "tc_aggressive", "tc_maxdmg" }, 0)
    ui.mode:Icon("\u{f0e7}")
    ui.mode:ToolTip("tc_mode_tip")

    ui.cast_mode = hero:Combo("tc_cast_mode", { "tc_cast_cursor", "tc_cast_point", "tc_cast_target" }, 2)
    ui.cast_mode:Icon("\u{f05b}")
    ui.cast_mode:ToolTip("tc_cast_mode_tip")

    ui.mine_count = legit_group:Slider("tc_mine_count", 0, 4, 3, "%d")
    ui.mine_count:Icon("\u{f1de}")
    ui.mine_count:ToolTip("tc_mine_count_tip")
    ui.smart_mines = legit_group:Switch("tc_smart_mines", false, "\u{f0eb}")
    ui.smart_mines:ToolTip("tc_smart_mines_tip")
    local mine_settings = legit_group:Label("tc_mine_settings", "\u{f1de}")
    mine_settings:ToolTip("tc_mine_settings_tip")
    local formation = mine_settings:Gear("tc_mine_settings")
    ui.mine_ring = formation:Slider("tc_mine_ring", 205, 400, 215, "%d")
    ui.mine_ring:Icon("\u{f1ce}")
    ui.mine_ring:ToolTip("tc_mine_ring_tip")
    ui.mine_near_auto = formation:Switch("tc_mine_near_auto", true, "\u{f0e7}")
    ui.mine_near_auto:ToolTip("tc_mine_near_auto_tip")
    ui.mine_near = formation:Slider("tc_mine_near", 120, 900, 860, "%d")
    ui.mine_near:Icon("\u{f140}")
    ui.mine_near:ToolTip("tc_mine_near_tip")
    ui.order_interval = formation:Slider("tc_order_interval", 250, 1000, 250, "%d")
    ui.order_interval:Icon("\u{f017}")
    ui.order_interval:ToolTip("tc_order_interval_tip")
    ui.smart_mines_margin = formation:Slider("tc_smart_mines_margin", 0, 50, 15, "%d%%")
    ui.smart_mines_margin:Icon("\u{f3ed}")
    ui.smart_mines_margin:ToolTip("tc_smart_mines_margin_tip")

    ui.legit = legit_group:Switch("tc_legit", false, "\u{f06e}")
    ui.legit:ToolTip("tc_legit_tip")
    ui.legit_jitter = legit_group:Slider("tc_legit_jitter", 0, 200, 60, "%d")
    ui.legit_jitter:Icon("\u{f05b}")
    ui.legit_jitter:ToolTip("tc_legit_jitter_tip")
    ui.legit_pause = legit_group:Slider("tc_legit_pause", 0, 3000, 800, "%d")
    ui.legit_pause:Icon("\u{f017}")
    ui.legit_pause:ToolTip("tc_legit_pause_tip")

    ui.custom_order = hero:Switch("tc_custom_order", false, "\u{f0cb}")
    ui.custom_order:ToolTip("tc_custom_order_tip")

    local item_rows = {
        { "Hex", "panorama/images/items/sheepstick_png.vtex_c", true },
        { "Bloodthorn", "panorama/images/items/bloodthorn_png.vtex_c", true },
        { "Orchid", "panorama/images/items/orchid_png.vtex_c", true },
        { "Nullifier", "panorama/images/items/nullifier_png.vtex_c", true },
        { "Ethereal Blade", "panorama/images/items/ethereal_blade_png.vtex_c", true },
        { "Veil of Discord", "panorama/images/items/veil_of_discord_png.vtex_c", true },
        { "Shiva's Guard", "panorama/images/items/shivas_guard_png.vtex_c", true },
        { "Dagon", "panorama/images/items/dagon_5_png.vtex_c", true },
        { "Spirit Vessel", "panorama/images/items/spirit_vessel_png.vtex_c", true },
        { "Urn of Shadows", "panorama/images/items/urn_of_shadows_png.vtex_c", true },
        { "Bloodslinger", "panorama/images/items/bloodslinger_png.vtex_c", true },
    }
    local ability_items = {
        { "Blast Off", "panorama/images/spellicons/techies_suicide_png.vtex_c", true },
        { "Sticky Bomb", "panorama/images/spellicons/techies_sticky_bomb_png.vtex_c", true },
        { "Reactive Tazer", "panorama/images/spellicons/techies_reactive_tazer_png.vtex_c", true },
        { "Proximity Mines", "panorama/images/spellicons/techies_land_mines_png.vtex_c", true },
        { "Minefield Sign", "panorama/images/spellicons/techies_minefield_sign_png.vtex_c", false },
        { "MAD", "panorama/images/spellicons/techies_mutually_assured_destruction_png.vtex_c", true },
    }
    local square_items = {dagon_5="dagon"}
    local function square_item_icon(icon)
        local name = icon:match("^panorama/images/items/(.+)_png%.vtex_c$")
        for _, candidate in ipairs({name,square_items[name]}) do
            local path = "~/items_square/" .. candidate .. "_png.png"
            local ok,handle = pcall(Render.LoadImage,path)
            if ok and type(handle)=="number" and handle>0 then
                local measured,size=pcall(Render.ImageSize,handle)
                if measured and size and size.x>0 and size.x==size.y then return path end
            end
        end
        return icon
    end
    for i, row in ipairs(item_rows) do
        table.insert(ability_items, i+1, {row[1],square_item_icon(row[2]),row[3]})
    end
    ability_items[#ability_items+1] = {"Gleipnir / Atos", square_item_icon("panorama/images/items/gungir_png.vtex_c"), true}
    ui.abilities = make_list(hero, "tc_abilities", ability_items, true)
    ui.abilities:Icon("\u{f890}")
    ui.abilities:ToolTip("tc_order_drag_tip")

    ui.detonate = combo_settings:Switch("tc_detonate", true)
    ui.detonate:Image("panorama/images/spellicons/techies_reactive_tazer_png.vtex_c")
    ui.detonate:ToolTip("tc_detonate_tip")
    ui.tazer_entry = combo_settings:Switch("tc_tazer_entry", false)
    ui.tazer_entry:Image("panorama/images/spellicons/techies_reactive_tazer_png.vtex_c")
    ui.tazer_entry:ToolTip("tc_tazer_entry_tip")
    ui.tazer_root = combo_settings:Switch("tc_tazer_root", true)
    ui.tazer_root:Image("panorama/images/items/gungir_png.vtex_c")
    ui.tazer_root:ToolTip("tc_tazer_root_tip")

    ui.use_mad = combo_settings:Switch("tc_use_mad", true)
    ui.use_mad:Image("panorama/images/spellicons/techies_mutually_assured_destruction_png.vtex_c")
    ui.use_mad:ToolTip("tc_use_mad_tip")

    ui.draw_line = visual_group:Switch("tc_draw_line", true, "\u{f1fe}")
    ui.draw_line:ToolTip("tc_draw_line_tip")

    ui.draw_target = visual_group:Switch("tc_draw_target", true, "\u{f05b}")
    ui.draw_target:ToolTip("tc_draw_target_tip")
    ui.draw_kill_skull = visual_group:Switch("tc_draw_kill_skull", true, "\u{f54c}")
    ui.draw_kill_skull:ToolTip("tc_draw_kill_skull_tip")
    local skull_gear = ui.draw_kill_skull:Gear("tc_gear_kill_skull")
    ui.kill_skull_near = skull_gear:Slider("tc_kill_skull_near", 50, 95, 80, "%d%%")
    ui.kill_skull_near:Icon("\u{f295}")
    ui.kill_skull_near:ToolTip("tc_kill_skull_near_tip")
    ui.kill_skull_x = skull_gear:Slider("tc_kill_skull_x", -140, 140, -10, "%d")
    ui.kill_skull_x:Icon("\u{f337}")
    ui.kill_skull_x:ToolTip("tc_kill_skull_x_tip")
    ui.kill_skull_y = skull_gear:Slider("tc_kill_skull_y", -120, 60, -73, "%d")
    ui.kill_skull_y:Icon("\u{f338}")
    ui.kill_skull_y:ToolTip("tc_kill_skull_y_tip")
    if Config.ReadInt("better_techies_combo", "skull_pos_v3", 0) == 0 then
        ui.kill_skull_x:Set(-10)
        ui.kill_skull_y:Set(-73)
        Config.WriteInt("better_techies_combo", "skull_pos_v3", 1)
    end

    ui.visual_colors = {}
    local colors_gear = visual_group:Label("tc_other_visual_colors", "\u{f53f}"):Gear("tc_gear_colors")
    ui.color_preview = colors_gear:Switch("tc_color_preview", false, "\u{f06e}")
    ui.color_preview:ToolTip("tc_color_preview_tip")
    local color_defaults = {
        {"target","target_active",Color(245,75,45,210)},
        {"target","target_idle",Color(245,140,35,150)},
        {"line","hero_glow_active",Color(0,220,255,85)},
        {"line","hero_glow_idle",Color(0,195,240,55)},
        {"line","hero_ring_active",Color(0,240,255,220)},
        {"line","hero_ring_idle",Color(0,215,255,175)},
        {"line","line_glow_active",Color(255,45,75,55)},
        {"line","line_core_active",Color(255,65,95,215)},
        {"line","line_arrow_active",Color(255,195,205,240)},
        {"line","line_glow_range",Color(245,60,90,45)},
        {"line","line_core_range",Color(250,80,105,185)},
        {"line","line_arrow_range",Color(255,185,195,220)},
        {"line","line_glow_far",Color(230,90,60,35)},
        {"line","line_core_far",Color(240,110,70,150)},
        {"line","line_arrow_far",Color(255,190,170,190)},
        {"other","barrel_ring",Color(255,90,30,160)},
        {"other","barrel_point",Color(255,120,40,220)},
        {"other","mine_preview",Color(255,190,80,170)},
        {"other","mine_ring",Color(255,140,20,180)},
        {"other","mine_point",Color(255,180,50,220)},
    }
    ui.visual_defaults = {}
    for _, group in ipairs({"line", "target", "other"}) do
        local column = colors_gear
        column:Label("tc_colors_" .. group, "\u{f105}")
        for _, row in ipairs(color_defaults) do
            if row[1] == group then
                local id, default = row[2], row[3]
                local picker = column:ColorPicker("tc_color_" .. id, default)
                picker:Icon("\u{f53f}")
                picker:ToolTip("tc_color_tip")
                ui.visual_colors[id], ui.visual_defaults[id] = picker, default
            end
        end
    end

    colors_gear:Button("tc_reset_colors", function()
        for id, default in pairs(ui.visual_defaults) do ui.visual_colors[id]:Set(default) end
    end)

    ui.use_items = make_list(goods, "tc_use_items", item_rows, false)
    ui.use_items:Icon("\u{f0c9}")
    ui.use_items:ToolTip("tc_use_items_tip")

    do
        local config, key = "better_techies_combo", "custom_order_rows_23"
        local icons = extra.share_icons[ui.abilities]
        local item_icons = extra.share_icons[ui.use_items]
        local persisted = Config.ReadString(config,key,"")
        local order_rows, seen, updating = {}, {}, false
        local function restore(id, enabled)
            if not icons[id] or seen[id] then return end
            order_rows[#order_rows+1] = {id,icons[id],enabled}
            seen[id] = true
        end
        for id, enabled in persisted:gmatch("([^;=]+)=([01])") do
            restore(id,enabled=="1")
        end
        for _, id in ipairs(ui.abilities:List()) do restore(id,ui.abilities:Get(id)) end
        for _, row in ipairs(ability_items) do restore(row[1],row[3]) end

        local function save_order()
            local parts = {}
            for i, row in ipairs(order_rows) do parts[i] = row[1] .. (row[3] and "=1" or "=0") end
            local value = table.concat(parts,";")
            if value~=persisted then
                Config.WriteString(config,key,value)
                persisted=value
            end
        end

        function extra.custom_order_rows()
            if updating then return order_rows end
            local raw_list = ui.abilities:List()
            local enabled_queue, enabled_set = {}, {}
            for _, id in ipairs(ui.abilities:ListEnabled()) do
                if icons[id] and not enabled_set[id] then
                    enabled_set[id] = true
                    enabled_queue[#enabled_queue + 1] = id
                end
            end
            local visible, present, merged = {}, {}, {}
            local next_enabled = 1
            for _, id in ipairs(raw_list) do
                if icons[id] then
                    local slot_id = id
                    if enabled_set[id] and enabled_queue[next_enabled] then
                        slot_id = enabled_queue[next_enabled]
                        next_enabled = next_enabled + 1
                    end
                    if not present[slot_id] then
                        visible[#visible + 1] = { slot_id, icons[slot_id], ui.abilities:Get(slot_id) }
                        present[slot_id] = true
                    end
                end
            end
            for _, id in ipairs(enabled_queue) do
                if not present[id] then
                    visible[#visible + 1] = { id, icons[id], true }
                    present[id] = true
                end
            end
            local next_visible = 1
            for i, row in ipairs(order_rows) do
                if present[row[1]] then
                    merged[i] = visible[next_visible]
                    next_visible = next_visible + 1
                else
                    merged[i] = row
                end
            end
            while next_visible <= #visible do
                merged[#merged + 1] = visible[next_visible]
                next_visible = next_visible + 1
            end
            order_rows = merged
            return order_rows
        end

        function extra.set_custom_order_rows(rows)
            local visible = {}
            for _, row in ipairs(rows) do
                if not item_icons[row[1]] or ui.use_items:Get(row[1]) then
                    visible[#visible+1]=row
                end
            end
            updating=true
            local ok, err=pcall(function() ui.abilities:Update(visible,true,false) end)
            updating=false
            if not ok then error(err,0) end
            order_rows=rows
            save_order()
        end

        local function refresh_order()
            extra.set_custom_order_rows(extra.custom_order_rows())
        end
        ui.use_items:SetCallback(refresh_order)
        ui.abilities:SetCallback(function()
            if updating then return end
            extra.custom_order_rows()
            save_order()
            if extra.refresh_disabled then extra.refresh_disabled() end
        end)
        ui.custom_order:SetCallback(function()
            ui.abilities:Visible(ui.custom_order:Get())
            if extra.refresh_disabled then extra.refresh_disabled() end
        end,true)
        extra.set_custom_order_rows(extra.custom_order_rows())
    end

    ui.breaker = make_list(goods, "tc_breaker", {
        { "Hex", "panorama/images/items/sheepstick_png.vtex_c", false },
        { "Bloodthorn", "panorama/images/items/bloodthorn_png.vtex_c", false },
        { "Orchid", "panorama/images/items/orchid_png.vtex_c", false },
        { "Nullifier", "panorama/images/items/nullifier_png.vtex_c", false },
        { "Ethereal Blade", "panorama/images/items/ethereal_blade_png.vtex_c", false },
        { "Dagon", "panorama/images/items/dagon_5_png.vtex_c", false },
        { "Rod of Atos", "panorama/images/items/rod_of_atos_png.vtex_c", true },
        { "Diffusal Blade", "panorama/images/items/diffusal_blade_png.vtex_c", true },
        { "Disperser", "panorama/images/items/disperser_png.vtex_c", true },
        { "Abyssal Blade", "panorama/images/items/abyssal_blade_png.vtex_c", true },
        { "Heaven's Halberd", "panorama/images/items/heavens_halberd_png.vtex_c", true },
        { "Eul's Scepter", "panorama/images/items/cyclone_png.vtex_c", false },
        { "Wind Waker", "panorama/images/items/wind_waker_png.vtex_c", false },
        { "Force Staff", "panorama/images/items/force_staff_png.vtex_c", true },
        { "Hurricane Pike", "panorama/images/items/hurricane_pike_png.vtex_c", true },
        { "Harpoon", "panorama/images/items/harpoon_png.vtex_c", true },
    }, false)
    ui.breaker:Image("panorama/images/items/sphere_png.vtex_c")
    ui.breaker:ToolTip("tc_linken_tip")
    ui.breaker:DragAllowed(true)

    ui.soul_ring = goods:Switch("tc_soul_ring", true)
    ui.soul_ring:Image("panorama/images/items/soul_ring_png.vtex_c")
    ui.soul_ring:ToolTip("tc_soul_ring_tip")

    ui.refresher = goods:Switch("tc_refresher", false)
    ui.refresher:Image("panorama/images/items/refresher_png.vtex_c")
    ui.refresher:ToolTip("tc_refresher_tip")

    ui.blink_out = goods:Switch("tc_blink", false)
    ui.blink_out:Image("panorama/images/items/blink_png.vtex_c")
    ui.blink_out:ToolTip("tc_blink_tip")

    local g_blink = ui.blink_out:Gear("tc_gear_blink_out")
    ui.blink_to = g_blink:Combo("tc_blink_to", { "tc_to_fountain", "tc_to_ally" }, 0)

    ui.abilities:DragAllowed(true)
    ui.use_items:DragAllowed(true)

    local migrated_any=false
    for _,field in ipairs({"enable","key","mode","cast_mode","mine_count","mine_ring","mine_near","order_interval","legit","legit_jitter","legit_pause","debug","detonate","use_mad","draw_line","draw_target","soul_ring","refresher","blink_out","blink_to"}) do
        local names={enable="tc_enable",key="tc_key",mode="tc_mode",cast_mode="tc_cast_mode",mine_count="tc_mine_count",mine_ring="tc_mine_ring",mine_near="tc_mine_near",order_interval="tc_order_interval",legit="tc_legit",legit_jitter="tc_legit_jitter",legit_pause="tc_legit_pause",debug="tc_debug",detonate="tc_detonate",use_mad="tc_use_mad",draw_line="tc_draw_line",draw_target="tc_draw_target",soul_ring="tc_soul_ring",refresher="tc_refresher",blink_out="tc_blink",blink_to="tc_blink_to"}
        local saved=migration.saved[names[field]]
        if saved and saved.value~=nil then
            local ok
            if field=="key" then ok=pcall(function()
                if saved.second~=nil then ui[field]:Set(saved.value,saved.second) else ui[field]:Set(saved.value) end
            end)
            else ok=pcall(function() ui[field]:Set(saved.value) end) end
            if not ok then migration.failed=true else migrated_any=true end
        end
    end
    if (migrated_any or migration.saved.tc_abilities or migration.saved.tc_use_items or migration.saved.tc_breaker) and not migration.failed then
        Config.WriteInt("better_techies_combo","menu_migration_12",1)
    end

    if not layout.complete then
        local copied,failed=false,false
        for field,value in pairs(layout.saved) do
            if field=="order_interval" then value=math.max(250,math.min(1000,value)) end
            local ok=pcall(function() ui[field]:Set(value) end)
            if ok then copied=true else failed=true end
        end
        if copied and not failed then Config.WriteInt("better_techies_combo","layout_migration_order",1) end
    end
    for field,value in pairs(moved_settings) do
        local ok=pcall(function() ui[field]:Set(value) end)
        if not ok then migration.failed=true end
    end
    if next(moved_settings) and not migration.failed then
        Config.WriteInt("better_techies_combo",moved_settings_key,1)
    end
    if previous_item_list and not migration.failed then
        Config.WriteInt("better_techies_combo",items_migration_key,1)
    end
    if previous_tazer_root~=nil then
        local ok=pcall(function() ui.tazer_root:Set(previous_tazer_root) end)
        if ok then Config.WriteInt("better_techies_combo",root_migration_key,1) end
    end
    local interval=ui.order_interval:Get()
    local normalized_interval=math.max(250,math.min(1000,interval))
    if interval~=normalized_interval then ui.order_interval:Set(normalized_interval) end

    local mine_near_migration_key = "layout_migration_23_mine_near"
    if Config.ReadInt("better_techies_combo", mine_near_migration_key, 0) == 0 then
        if ui.mine_near:Get() <= 200 then ui.mine_near:Set(860) end
        Config.WriteInt("better_techies_combo", mine_near_migration_key, 1)
    end
    local cur_mine_near = ui.mine_near:Get()
    local clamped_mine_near = math.max(120, math.min(900, cur_mine_near))
    if cur_mine_near ~= clamped_mine_near then ui.mine_near:Set(clamped_mine_near) end

    local function refresh_disabled()
        local on = ui.enable:Get()
        ui.key:Disabled(not on)
        ui.key_control:Disabled(not on)
        ui.blink_entry:Disabled(not on)
        ui.fountain_key:Disabled(not on)
        ui.fountain_control:Disabled(not on)
        ui.mode:Disabled(not on)
        ui.cast_mode:Disabled(not on)
        ui.custom_order:Disabled(not on)
        ui.mine_count:Disabled(not on or not ui.abilities:Get("Proximity Mines"))
        ui.smart_mines:Disabled(not on or not ui.abilities:Get("Proximity Mines"))
        ui.smart_mines_margin:Visible(ui.smart_mines:Get())
        ui.smart_mines_margin:Disabled(not on or not ui.smart_mines:Get() or not ui.abilities:Get("Proximity Mines"))
        ui.mine_ring:Disabled(not on or not ui.abilities:Get("Proximity Mines"))
        ui.mine_near_auto:Disabled(not on or not ui.abilities:Get("Proximity Mines"))
        ui.mine_near:Visible(not ui.mine_near_auto:Get())
        ui.mine_near:Disabled(not on or ui.mine_near_auto:Get() or not ui.abilities:Get("Proximity Mines"))
        ui.order_interval:Disabled(not on or not ui.abilities:Get("Proximity Mines"))
        ui.legit:Disabled(not on or not ui.abilities:Get("Proximity Mines"))
        ui.legit_jitter:Visible(ui.legit:Get())
        ui.legit_pause:Visible(ui.legit:Get())
        ui.legit_jitter:Disabled(not on or not ui.legit:Get() or not ui.abilities:Get("Proximity Mines"))
        ui.legit_pause:Disabled(not on or not ui.legit:Get() or not ui.abilities:Get("Proximity Mines"))
        ui.debug:Disabled(not on)
        ui.abilities:Disabled(not on)
        ui.detonate:Disabled(not on)
        ui.tazer_entry:Disabled(not on)
        ui.use_mad:Disabled(not on)
        ui.draw_line:Disabled(not on)
        ui.draw_target:Disabled(not on)
        ui.draw_kill_skull:Disabled(not on)
        ui.kill_skull_near:Disabled(not on or not ui.draw_kill_skull:Get())
        ui.kill_skull_x:Disabled(not on or not ui.draw_kill_skull:Get())
        ui.kill_skull_y:Disabled(not on or not ui.draw_kill_skull:Get())
        for _, picker in pairs(ui.visual_colors) do picker:Disabled(not on) end
        ui.use_items:Disabled(not on)
        ui.tazer_root:Disabled(not on or (not ui.custom_order:Get() and not ui.abilities:Get("Reactive Tazer")))
        ui.breaker:Disabled(not on)
        ui.soul_ring:Disabled(not on)
        ui.refresher:Disabled(not on)
        ui.blink_out:Disabled(not on)
    end

    extra.refresh_disabled = refresh_disabled
    ui.legit:SetCallback(refresh_disabled)
    ui.mine_near_auto:SetCallback(refresh_disabled)
    ui.smart_mines:SetCallback(refresh_disabled)
    ui.draw_kill_skull:SetCallback(refresh_disabled)
    ui.enable:SetCallback(refresh_disabled, true)
    ui.use_mad:SetCallback(refresh_disabled, true)
end

function extra.mode()
    return state.cast_mode or ui.cast_mode:Get()
end

function extra.combat_item_enabled(id)
    return extra.share_icons[ui.use_items][id] ~= nil and ui.use_items:Get(id)
        and (not state.use_custom or ui.abilities:Get(id))
end

function extra.tazer_root_enabled()
    if not ui.tazer_root:Get() then return false end
    if state.use_custom then return ui.abilities:Get("Gleipnir / Atos") end
    return ui.abilities:Get("Reactive Tazer")
end

function extra.mine_count()
    if not ui.abilities:Get("Proximity Mines") then return 0 end
    return math.max(0, math.min(4, ui.mine_count:Get()))
end

function extra.affordable_mines(me, mine, reserve)
    local count = extra.mine_count()
    if count == 0 or not me or not mine or Ability.GetLevel(mine) < 1 or Ability.IsHidden(mine) then return 0 end
    local charges = Ability.GetCurrentCharges(mine)
    if not extra.finite(charges) or charges <= 0 then return 0 end
    local mana = NPC.GetMana(me) - (reserve or 0)
    local cost = Ability.GetManaCost(mine)
    if cost > 0 then count = math.min(count, math.floor(mana / cost)) end
    return math.max(0, math.min(count, charges))
end

function extra.mine_goal(me, mine, target)
    me = me or Heroes.GetLocal()
    mine = mine or (me and NPC.GetAbility(me, "techies_land_mines"))
    local cap = extra.mine_count()
    if cap > 0 and ui.smart_mines and ui.smart_mines:Get() and extra.smart_mine_count then
        cap = extra.smart_mine_count(me, mine, target or state.target, cap)
    end
    local remaining = extra.affordable_mines(me, mine, state.fountain_mine_reserve)
    local issued = state.mine_pending and (state.mine_pending_idx or 0) or state.mines_planted
    local count = math.min(cap, math.max(issued, state.mines_planted + remaining))
    return count
end

function extra.mine_cooldown(mine)
    local cooldown = mine and Ability.GetCooldownLength and Ability.GetCooldownLength(mine)
    if extra.finite(cooldown) and cooldown > 0 and cooldown < 1 then return cooldown end
    return 0.25
end

function extra.mine_wave_time(count, mine)
    local interval = math.max(extra.mine_cooldown(mine), extra.mine_interval())
    local pause = ui.legit:Get() and ui.legit_pause:Get() / 1000 or 0
    return math.max(0, count - 1) * interval + count * pause
end

function extra.mine_interval()
    return math.max(250, math.min(1000, ui.order_interval:Get())) / 1000
end

function extra.mine_ready_time()
    local me = Heroes.GetLocal()
    local mine = me and NPC.GetAbility(me, "techies_land_mines")
    local base_interval = extra.mine_interval()
    if ui.order_interval:Get() <= 250 then
        base_interval = math.min(base_interval, extra.mine_cooldown(mine))
    end
    local last_order = state.mine_order_at or state.mine_issued_at
    return math.max(state.mine_ready_at or 0, last_order and last_order + base_interval or 0)
end

function extra.mine_budget()
    local me = Heroes.GetLocal()
    local mine = me and NPC.GetAbility(me, "techies_land_mines")
    return 2.5 + extra.mine_wave_time(extra.mine_count(), mine)
end

function extra.position(target)
    if extra.fountain_point then return extra.fountain_point end
    if extra.mode() == 2 then
        return extra.valid_npc(target) and Entity.IsAlive(target) and Entity.GetAbsOrigin(target) or state.aim_pos or state.mine_center
    end
    local me = Heroes.GetLocal()
    if me and NPC.HasModifier(me, "modifier_techies_suicide_leap") and state.aim_pos then return state.aim_pos end
    if extra.mode() == 1 then return state.cast_point or Input.GetWorldCursorPos() end
    return Input.GetWorldCursorPos() or state.cast_point
end

function extra.log(text)
    if ui.debug:Get() and text ~= state.last_debug_text then
        local now = GameRules.GetGameTime()
        if now >= (state.next_debug_at or 0) then
            state.last_debug_text = text
            state.next_debug_at = now + 0.2
            Log.Write(text)
        end
    end
end

function extra.finite(value)
    return type(value) == "number" and value == value and value > -math.huge and value < math.huge
end

function extra.valid_npc(entity)
    return entity~=nil and Entity.IsEntity(entity) and Entity.IsNPC(entity)
end

function extra.valid_ability(entity)
    return entity ~= nil and Entity.IsEntity(entity)
        and (Entity.IsAbility(entity) or (Entity.IsItem and Entity.IsItem(entity)))
end

function extra.event_log(kind, text)
    if not ui.debug:Get() then return end
    extra.last_event = extra.last_event or {}
    if extra.last_event[kind] == text then return end
    extra.last_event[kind] = text
    Log.Write(string.format("[Techies %s] t=%.3f %s", kind, GameRules.GetGameTime(), text))
end

function extra.flight_duration(me, ability)
    local timing = extra.jump_timing
    local level = ability and Ability.GetLevel(ability) or 0
    if timing and timing.hero == me and timing.level == level and timing.flight then return timing.flight end
    return 0.800
end

function extra.jump_clock(me, ability)
    local level = Ability.GetLevel(ability)
    local timing = extra.jump_timing
    if not timing or timing.hero ~= me or timing.level ~= level then
        timing = {hero=me,level=level}
        extra.jump_timing = timing
    end
    return timing
end

function extra.move(me, point)
    if not me or not point or not extra.finite(point.x) or not extra.finite(point.y) or not extra.finite(point.z) then return false end
    local now = GameRules.GetGameTime()
    if state.step > 0 and now < (state.order_busy_until or 0) then return false end
    local motion = extra.motion
    local previous = motion.point
    if motion.hero == me and previous and now >= (motion.at or 0) and now - motion.at < 0.15 then
        local dx,dy = previous.x-point.x,previous.y-point.y
        if dx*dx+dy*dy <= 32*32 then return false end
    end
    motion.hero = me
    motion.point = Vector(point.x,point.y,point.z)
    motion.at = now
    NPC.MoveTo(me,point)
    return true
end

function extra.bind_down(bind)
    local first, second = bind:Get(), bind:Get(1)
    return first and first > Enum.ButtonCode.KEY_NONE and Input.IsKeyDown(first,true)
        and (not second or second <= Enum.ButtonCode.KEY_NONE or Input.IsKeyDown(second,true)) or false
end

function extra.normal_key_down()
    return extra.bind_down(ui.key)
end

function extra.reset_normal_input()
    extra.normal_input={held=extra.normal_key_down(),active=false,was_running=false}
end

function extra.normal_combo_down()
    local input=extra.normal_input
    if not input then input={}; extra.normal_input=input end
    local down=extra.normal_key_down()
    local mode=ui.key_control:Get()
    if input.mode~=nil and input.mode~=mode then
        input.active=false
        input.was_running=false
        input.held=down
    end
    input.mode=mode
    local pressed=down and not input.held
    input.held=down
    if mode==0 then
        input.active=false
        input.was_running=false
        return down
    end
    if state.completed or input.was_running and state.step==0 then input.active=false end
    input.was_running=state.step>0
    if pressed then
        input.active=not input.active
        if input.active then state.completed=false end
    end
    return input.active or false
end

local function reset_combo_state(keep_target)
    state.step = 0
    state.point_run = nil
    extra.motion = {}
    state.mine_layout = nil
    state.mine_fallback_failure = nil
    state.ordered_run = nil
    state.legit_wait = nil
    state.legit_index = nil
    state.legit_points = {}
    if not keep_target then
        state.blink_entry = nil
        state.tazer_entry = nil
        state.use_custom = nil
        state.cast_mode = nil
        state.cast_point = nil
        state.combo_end_at = nil
        state.target = nil
        state.test_active_until = nil
        state.test_target = nil
        state.hex_opener_confirmed = nil
    end
    state.committed = false
    state.refreshed = false
    state.done = {}
    state.tazer_confirmed = nil
    state.tazer_cast_at = nil
    state.tazer_attempts = 0
    local tazer_entry = state.tazer_entry
    if keep_target and tazer_entry and tazer_entry.confirmed and not tazer_entry.started_combo then
        state.done.tazer = true
        state.tazer_confirmed = true
        state.committed = true
        tazer_entry.started_combo = true
    end
    local entry = state.blink_entry
    if keep_target and entry and entry.phase=="done" and not entry.started_combo then
        state.committed = true
        entry.started_combo = true
    end
    if keep_target and entry and entry.hex_confirmed then
        state.done.Hex = true
        entry.hex_confirmed = nil
    end
    if keep_target and state.hex_opener_confirmed then
        state.done.Hex = true
        state.committed = true
        state.hex_opener_confirmed = nil
    end
    if keep_target and entry and entry.root_confirmed then
        state.done.tazer_root = true
        entry.root_confirmed = nil
    end
    state.reaims = 0
    state.aim_pos = nil
    state.land_at = 0
    state.landed_at = nil
    state.miss_r = 0
    state.deadline = 0
    state.cast_start_at = 0
    state.blast_order_at = nil
    state.blast_issue_at = nil
    state.blast_order_turn = nil
    state.blast_wait_until = nil
    state.blast_attempts = 0
    state.blast_watch = nil
    state.step6_start_at = nil
    state.step4_deadline = 0
    state.step5_deadline = 0
    state.leap_start = nil
    state.leap_measured = false
    state.eblade_cast_at = 0
    state.item_cast_at = {}
    state.linken_pending = nil
    state.linken_attempts = {}
    state.item_attempts = {}
    state.order_busy_until = 0
    state.order_tick_frame = -1
    state.mines_planted = 0
    state.planted_positions = {}
    state.planted_at = {}
    if keep_target and entry and entry.pre_mines and #entry.pre_mines > 0 then
        state.mines_planted = #entry.pre_mines
        for i, pm in ipairs(entry.pre_mines) do
            state.planted_positions[i] = pm.pos
            state.planted_at[i] = pm.at
        end
        entry.pre_mines = nil
    end
    state.smart_mine_cache = nil
    state.mine_center = nil
    state.mine_cang = nil
    state.mine_positions = nil
    state.mine_pending = false
    state.mine_deferred_by_hex = nil
    state.mine_pending_idx = 0
    state.mine_charges_before = 0
    state.mine_pending_until = 0
    state.mine_pending_point = nil
    state.mine_issued_at = nil
    state.mine_order_at = nil
    state.mine_ready_at = nil
    state.mine_retry_point = nil
    state.mine_rejected = {}
    state.mine_blockers = nil
    state.mine_blockers_at = nil
    state.mine_blockers_center = nil
    state.fountain_mine_failures = nil
    state.fountain_mine_reserve = nil
    state.last_mine_cast_at = 0
    state.last_mine_charges = nil
    state.mine_start_charges = nil
    state.mine_timeout = 0
    state.mines_failed = false
    state.blink_until = 0
    state.blink_out_sent = nil
    state.leap_target_hp = nil
    state.mad_det_at = nil
    state.tazer_detonate_at = nil
    state.did_leap = false
    state.draw_error = nil
    state.logged_cast_start = nil
    state.logged_blast_radius = nil
    state.mad_cast_at = nil
    state.max_damage_until = nil
    state.hex_pending = nil
    state.hex_attempts = 0
    state.hex_retry_at = nil
    state.bomb_cast_at = nil
    state.bomb_attempts = 0
    state.root_cast_at = nil
    state.root_item = nil
    state.root_attempts = 0
    state.root_pending = nil
    state.root_retry_at = nil
    local me = Heroes.GetLocal()
    local raw_blast = extra.valid_npc(me) and NPC.GetAbility(me, "techies_suicide")
    local is_blast_phasing = raw_blast and Ability.IsInAbilityPhase(raw_blast)
    local in_leap = extra.valid_npc(me) and NPC.HasModifier(me, "modifier_techies_suicide_leap")
    if not in_leap and not is_blast_phasing then
        state.manual_blast_pos = nil
        state.manual_blast_order_time = nil
        state.blast_was_casting = false
    end
end

local function stop_combo()
    reset_combo_state(false)
end

local function cancel_hero_orders(me)
    state.order_busy_until = 0
    state.order_tick_frame = -1
    if not extra.valid_npc(me) or not Entity.IsAlive(me) then return false end
    local p = Players.GetLocal()
    if not p then return false end
    local my_pos = Entity.GetAbsOrigin(me)
    if not my_pos then return false end
    Player.PrepareUnitOrders(
        p,
        Enum.UnitOrder.DOTA_UNIT_ORDER_STOP,
        nil,
        my_pos,
        nil,
        Enum.PlayerOrderIssuer.DOTA_ORDER_ISSUER_PASSED_UNIT_ONLY,
        me,
        false,
        false,
        false,
        true
    )
    return true
end

local function pause_action(sec)
    state.next_at = GameRules.GetGameTime() + math.max(sec, 0.01)
end

local function pause_order(now)
    state.next_at = now + math.max(0.01, GlobalVars.GetIntervalPerTick())
end

local function is_valid_target(t)
    if not extra.valid_npc(t) or not Entity.IsAlive(t) or Entity.IsDormant(t) then return false end
    if NPC.HasState(t, Enum.ModifierState.MODIFIER_STATE_INVULNERABLE) then return false end
    return true
end

local function is_magic_immune(t)
    if not extra.valid_npc(t) or not Entity.IsAlive(t) then return false end
    return NPC.HasState(t, Enum.ModifierState.MODIFIER_STATE_DEBUFF_IMMUNE)
        or NPC.HasState(t, Enum.ModifierState.MODIFIER_STATE_MAGIC_IMMUNE)
end

local function is_linkens_protected(t)
    if not extra.valid_npc(t) or not Entity.IsAlive(t) then return false end
    return NPC.IsLinkensProtected(t)
        or NPC.IsMirrorProtected(t)
        or NPC.HasModifier(t, "modifier_antimage_counterspell")
end

local function is_lotus_reflected(t)
    if not extra.valid_npc(t) or not Entity.IsAlive(t) then return false end
    return NPC.HasModifier(t, "modifier_item_lotus_orb_active")
        or NPC.HasModifier(t, "modifier_antimage_counterspell")
        or NPC.IsMirrorProtected(t)
end

local tracker = {}

function extra.reset_tracker()
    tracker = {}
end

local function update_target_tracker(target)
    if not is_valid_target(target) then extra.reset_tracker(); return end
    local now = GameRules.GetGameTime()
    local point = Entity.GetAbsOrigin(target)
    if not point or not extra.finite(point.x) or not extra.finite(point.y) or not extra.finite(point.z) then
        extra.reset_tracker()
        return
    end
    local speed = math.max(0, NPC.GetMoveSpeed(target))
    local hexed = NPC.HasState(target, Enum.ModifierState.MODIFIER_STATE_HEXED)
    if tracker.target ~= target or now < tracker.time or now - tracker.time > 0.28 then
        tracker = {target=target, pos=point, time=now, normal_speed=(not hexed and speed or nil), hexed=hexed, hexed_since=(hexed and now or nil)}
        return
    end
    if hexed and not tracker.hexed then
        tracker.hexed = true
        tracker.hexed_since = now
        if tracker.vx and tracker.vy then
            local hcap = math.min(speed, 140)
            local hmag = math.sqrt(tracker.vx * tracker.vx + tracker.vy * tracker.vy)
            if hmag > hcap and hmag > 0 then
                local hs = hcap / hmag
                tracker.vx, tracker.vy = tracker.vx * hs, tracker.vy * hs
            end
        end
    elseif not hexed then
        tracker.hexed = false
        tracker.hexed_since = nil
        if speed > 0 then tracker.normal_speed = speed end
    end
    local dt = now - tracker.time
    if dt < 0.033 then return end
    local dx,dy = point.x-tracker.pos.x,point.y-tracker.pos.y
    local distance = math.sqrt(dx*dx+dy*dy)
    if distance > math.max(speed, tracker.normal_speed or speed)*dt*1.7+22 then
        tracker.vx,tracker.vy = 0,0
        tracker.last_vx,tracker.last_vy,tracker.last_motion = nil,nil,nil
        tracker.blocked_until = now+0.10
    elseif distance > 1.5 then
        local eff_cap = speed
        if hexed and not (tracker.hexed_since and now - tracker.hexed_since > 0.12 and distance / dt > 185) then
            eff_cap = math.min(speed, 140)
        end
        local divisor = math.max(dt, distance / math.max(1, eff_cap))
        local nvx, nvy = dx / divisor, dy / divisor
        local ovx, ovy = tracker.vx or 0, tracker.vy or 0
        local omag = math.sqrt(ovx * ovx + ovy * ovy)
        local nmag = math.sqrt(nvx * nvx + nvy * nvy)
        if omag > 10 and nmag > 10 and ((ovx * nvx + ovy * nvy) / (omag * nmag)) > 0.7
            and math.abs(nmag - omag) < math.max(60, nmag * 0.35) then
            nvx = nvx * 0.70 + ovx * 0.30
            nvy = nvy * 0.70 + ovy * 0.30
        end
        tracker.vx, tracker.vy = nvx, nvy
        tracker.last_vx, tracker.last_vy = nvx, nvy
        tracker.last_motion = now
        tracker.still_since = nil
    elseif not tracker.last_motion or now-tracker.last_motion>=0.09 then
        tracker.vx,tracker.vy = 0,0
        tracker.still_since = tracker.still_since or now
    end
    tracker.pos,tracker.time=point,now
end

local function get_target_velocity(target)
    if NPC.IsStunned(target)
        or NPC.HasState(target,Enum.ModifierState.MODIFIER_STATE_ROOTED)
        or NPC.HasState(target,Enum.ModifierState.MODIFIER_STATE_FROZEN) then return 0,0 end
    local now=GameRules.GetGameTime()
    local speed=math.max(0,NPC.GetMoveSpeed(target))
    local hexed=NPC.HasState(target,Enum.ModifierState.MODIFIER_STATE_HEXED)
    local cap_speed=speed
    if hexed then
        local hasted=tracker.target==target and tracker.hexed and tracker.hexed_since
            and (now-tracker.hexed_since>0.12)
            and tracker.vx and (tracker.vx*tracker.vx+tracker.vy*tracker.vy)>185*185
        if not hasted then cap_speed=math.min(speed,140) end
    end
    local running=NPC.IsRunning(target)
    if tracker.target==target and now>=tracker.time and now-tracker.time<=0.2 then
        if now<(tracker.blocked_until or 0) then return 0,0 end
        if tracker.still_since and now-tracker.still_since>=0.07 then return 0,0 end
        local vx,vy=tracker.vx or 0,tracker.vy or 0
        local observed=math.sqrt(vx*vx+vy*vy)
        if observed>15 and (running or now-(tracker.last_motion or 0)<0.09) then
            local scale=math.min(1,cap_speed/observed)
            return vx*scale,vy*scale
        end
    end
    if not running then return 0,0 end
    local rotation=Entity.GetRotation(target)
    if not rotation then return 0,0 end
    local facing=rotation:GetForward()
    local length=math.sqrt(facing.x*facing.x+facing.y*facing.y)
    if not extra.finite(length) or length<=0 then return 0,0 end
    return facing.x*cap_speed/length,facing.y*cap_speed/length
end

function extra.project_cast_point(ox,oy,tx,ty,vx,vy,range,move_time)
    local x,y=tx+vx*move_time,ty+vy*move_time
    local dx,dy=x-ox,y-oy
    local distance=math.sqrt(dx*dx+dy*dy)
    if distance>range then return ox+dx*range/distance,oy+dy*range/distance,distance-range end
    return x,y,0
end

function extra.target_for_prediction(target, point)
    if not is_valid_target(target) or extra.fountain_point then return nil end
    if extra.mode()==2 then return target end
    if extra.mode()==0 and point then
        local origin=Entity.GetAbsOrigin(target)
        if (origin.x-point.x)^2+(origin.y-point.y)^2<=250^2 then return target end
    end
end

local function predict_spell_pos(me,target,ability,is_bomb,movement_delay,resume_vx,resume_vy)
    if not is_valid_target(target) or not extra.valid_ability(ability) or not extra.valid_npc(me) then return nil end
    local point,origin=Entity.GetAbsOrigin(target),Entity.GetAbsOrigin(me)
    if not point or not origin then return nil end
    local range=Ability.GetCastRange(ability)
    if not extra.finite(range) or range<=0 then return point,false end
    range=math.max(1,range-8)
    local vx,vy=get_target_velocity(target)
    local is_hexed=NPC.HasState(target,Enum.ModifierState.MODIFIER_STATE_HEXED)
        and not NPC.IsStunned(target)
        and not NPC.HasState(target,Enum.ModifierState.MODIFIER_STATE_ROOTED)
        and not NPC.HasState(target,Enum.ModifierState.MODIFIER_STATE_FROZEN)
    local now=GameRules.GetGameTime()
    if resume_vx then
        vx,vy=resume_vx,resume_vy
    elseif not movement_delay and not is_hexed and (vx==0 and vy==0)
        and tracker.target==target and tracker.last_motion and (now-tracker.last_motion<0.8) and tracker.last_vx then
        local immob_rem=extra.get_immobile_remaining and extra.get_immobile_remaining(target) or 0
        if immob_rem>0 then
            local lvx,lvy=tracker.last_vx,tracker.last_vy
            local lmag=math.sqrt(lvx*lvx+lvy*lvy)
            local norm_spd=(tracker.normal_speed and tracker.normal_speed>0) and tracker.normal_speed or math.max(0,NPC.GetMoveSpeed(target))
            if lmag>15 and norm_spd>0 then
                local rscale=math.min(1,norm_spd/lmag)
                vx,vy=lvx*rscale,lvy*rscale
            else
                vx,vy=lvx,lvy
            end
            movement_delay=immob_rem
        end
    end
    local latency=math.max(0,NetChannel.GetAvgLatency())
    local cast=math.max(0,Ability.GetCastPoint(ability))
    local radius=Ability.GetLevelSpecialValueFor(ability,"radius")
    if is_bomb then
        local flight=Ability.GetLevelSpecialValueFor(ability,"duration")
        if not extra.finite(flight) or flight<=0 then flight=1.2 end
        cast=cast+flight
    else
        local timing=extra.jump_timing
        local same_jump=timing and timing.hero==me and timing.level==Ability.GetLevel(ability)
        local flight=extra.flight_duration(me,ability)
        if same_jump and timing.launch_delay then latency=math.max(latency,timing.launch_delay) end
        cast=cast+flight
    end
    if not extra.finite(radius) or radius<=0 then radius=is_bomb and 300 or 400 end
    local hex_rem,hex_measured,norm_spd=0,false,0
    if is_hexed then
        if extra.get_hex_remaining then hex_rem,hex_measured=extra.get_hex_remaining(target) end
        norm_spd=(tracker.target==target and tracker.normal_speed)
            or math.max(140,NPC.GetBaseSpeed and NPC.GetBaseSpeed(target) or 300)
    end
    local vmag=math.sqrt(vx*vx+vy*vy)
    local aim=point
    local x,y,miss,eta,move_time,eff_time
    for _=1,3 do
        local turn=math.max(0,NPC.GetTimeToFacePosition(me,aim))
        eta=cast+latency+turn
        move_time=math.max(0,eta-(movement_delay or 0))
        eff_time=move_time
        if is_hexed and hex_measured and vmag>15 and move_time>hex_rem then
            local t_hex=math.min(move_time,hex_rem)
            local t_post=math.max(0,move_time-t_hex)
            local post_spd=math.max(vmag,math.min(norm_spd,450)*0.75)
            eff_time=(t_hex*vmag+t_post*post_spd)/vmag
        end
        x,y,miss=extra.project_cast_point(origin.x,origin.y,point.x,point.y,vx,vy,range,eff_time)
        aim=Vector(x,y,point.z)
    end
    local ground=World.GetGroundZ(x,y)
    if extra.finite(ground) and ground>-5000 and ground<5000 then aim.z=ground end
    local forecast=Vector(point.x+vx*eff_time,point.y+vy*eff_time,point.z)
    return aim,miss<=radius*0.8,forecast,eta
end

local function predict_blast_pos(target,ability)
    return predict_spell_pos(Heroes.GetLocal(),target,ability,false)
end

function extra.begin_blast(me, ability, goal, center, now, eta, target)
    local turn=math.max(0,NPC.GetTimeToFacePosition(me,goal))
    local cast=math.max(0,Ability.GetCastPoint(ability))
    local latency=math.max(0,NetChannel.GetAvgLatency())
    local timeout=now+turn+cast+math.max(0.4,2*latency+0.15)
    state.blast_attempts=(state.blast_attempts or 0)+1
    state.cast_start_at=now
    state.aim_pos=goal
    state.mine_center=center
    state.land_at=now+(eta or turn+cast+latency+extra.flight_duration(me,ability))
    state.blast_watch = target and {ability=ability,target=target,goal=goal,issued_at=now} or nil
    state.committed=true
    pause_order(now)
    Ability.CastPosition(ability,goal,false,true,true,"tc_blast")
    return timeout
end

local STUN_STATES = {
    [Enum.ModifierState.MODIFIER_STATE_STUNNED] = true,
    [Enum.ModifierState.MODIFIER_STATE_HEXED] = true,
}

local function get_stun_remaining_time(t)
    if not extra.valid_npc(t) or not Entity.IsAlive(t) then return 0 end

    if NPC.GetStatesDuration then
        local ok, durations = pcall(NPC.GetStatesDuration, t, STUN_STATES, true)
        if ok and type(durations) == "table" then
            local s = durations[Enum.ModifierState.MODIFIER_STATE_STUNNED] or 0
            local h = durations[Enum.ModifierState.MODIFIER_STATE_HEXED] or 0
            local max_d = math.max(s, h)
            if max_d > 0 then
                return max_d,true
            end
        end
    end

    local now = GameRules.GetGameTime()
    local max_die_time = 0
    local modifiers = NPC.GetModifiers(t)
    for _, m in ipairs(modifiers) do
        local name = Modifier.GetName(m)
        if name and (name:find("stun") or name:find("hex") or name == "modifier_sheepstick_debuff" or name:find("voodoo")) then
            local die_t = Modifier.GetDieTime(m)
            if die_t and die_t > max_die_time then
                max_die_time = die_t
            end
        end
    end
    if max_die_time > now then
        return max_die_time - now,true
    end
    if NPC.IsStunned(t) or NPC.HasState(t, Enum.ModifierState.MODIFIER_STATE_HEXED) then
        return 0.45
    end
    return 0
end

local ROOT_STATES = {
    [Enum.ModifierState.MODIFIER_STATE_ROOTED] = true,
}

local function get_root_remaining_time(t)
    if not extra.valid_npc(t) or not Entity.IsAlive(t) then return 0 end
    if NPC.GetStatesDuration then
        local ok, durations = pcall(NPC.GetStatesDuration, t, ROOT_STATES, true)
        if ok and type(durations) == "table" then
            local r = durations[Enum.ModifierState.MODIFIER_STATE_ROOTED] or 0
            if r > 0 then return r, true end
        end
    end
    local now = GameRules.GetGameTime()
    local max_die_time = 0
    for _, m in ipairs(NPC.GetModifiers(t)) do
        local name = Modifier.GetName(m)
        if name and (name:find("root") or name:find("atos") or name:find("gungnir") or name:find("gleipnir") or name:find("rod_of_atos")) then
            local die_t = Modifier.GetDieTime(m)
            if die_t and die_t > max_die_time then max_die_time = die_t end
        end
    end
    if max_die_time > now then return max_die_time - now, true end
    if NPC.HasState(t, Enum.ModifierState.MODIFIER_STATE_ROOTED) then return 0.45 end
    return 0
end

local HEX_ONLY_STATES = {
    [Enum.ModifierState.MODIFIER_STATE_HEXED] = true,
}
local HARD_IMMOBILE_STATES = {
    [Enum.ModifierState.MODIFIER_STATE_STUNNED] = true,
    [Enum.ModifierState.MODIFIER_STATE_ROOTED] = true,
    [Enum.ModifierState.MODIFIER_STATE_FROZEN] = true,
}

function extra.get_hex_remaining(t)
    if not extra.valid_npc(t) or not Entity.IsAlive(t) then return 0, false end
    if NPC.GetStatesDuration then
        local ok, durations = pcall(NPC.GetStatesDuration, t, HEX_ONLY_STATES, true)
        if ok and type(durations) == "table" then
            local h = durations[Enum.ModifierState.MODIFIER_STATE_HEXED] or 0
            if h > 0 then return h, true end
        end
    end
    local now = GameRules.GetGameTime()
    local max_die = 0
    for _, m in ipairs(NPC.GetModifiers(t)) do
        local name = Modifier.GetName(m)
        if name and (name:find("hex") or name == "modifier_sheepstick_debuff" or name:find("voodoo")) then
            local dt = Modifier.GetDieTime(m)
            if dt and dt > max_die then max_die = dt end
        end
    end
    if max_die > now then return max_die - now, true end
    if NPC.HasState(t, Enum.ModifierState.MODIFIER_STATE_HEXED) then return 0.45, false end
    return 0, false
end

function extra.get_immobile_remaining(t)
    if not extra.valid_npc(t) or not Entity.IsAlive(t) then return 0 end
    if NPC.GetStatesDuration then
        local ok, durations = pcall(NPC.GetStatesDuration, t, HARD_IMMOBILE_STATES, true)
        if ok and type(durations) == "table" then
            local d = math.max(
                durations[Enum.ModifierState.MODIFIER_STATE_STUNNED] or 0,
                durations[Enum.ModifierState.MODIFIER_STATE_ROOTED] or 0,
                durations[Enum.ModifierState.MODIFIER_STATE_FROZEN] or 0
            )
            if d > 0 then return d end
        end
    end
    local now = GameRules.GetGameTime()
    local max_die = 0
    for _, m in ipairs(NPC.GetModifiers(t)) do
        local name = Modifier.GetName(m)
        if name and (name:find("stun") or name:find("root") or name:find("atos")
            or name:find("gungnir") or name:find("gleipnir") or name:find("rod_of_atos") or name:find("freeze")) then
            local dt = Modifier.GetDieTime(m)
            if dt and dt > max_die then max_die = dt end
        end
    end
    if max_die > now then return max_die - now end
    if NPC.IsStunned(t) or NPC.HasState(t, Enum.ModifierState.MODIFIER_STATE_ROOTED)
        or NPC.HasState(t, Enum.ModifierState.MODIFIER_STATE_FROZEN) then
        return 0.45
    end
    return 0
end

function extra.can_chain_hex(target, now)
    if not is_valid_target(target) or is_magic_immune(target) then return false end
    if ui.mode:Get() == 0 then return true end
    local rem = get_stun_remaining_time(target)
    local awaiting = state.did_leap and state.landed_at and (now - state.landed_at < 0.25) and rem == 0
    if awaiting then return false end
    return rem <= 0.18 + NetChannel.GetAvgLatency()
end

local function get_ready_item(me, names)
    local mana = NPC.GetMana(me)
    for _, n in ipairs(names) do
        local item = NPC.GetItem(me, n)
        if item and Ability.IsCastable(item, mana) and Item.IsItemEnabled(item)
            and (not Item.RequiresCharges(item) or Item.GetCurrentCharges(item) > 0) then
            return item
        end
    end
    return nil
end

local function is_item_on_cooldown(me, names)
    if not names then return false end
    for _, n in ipairs(names) do
        local item = NPC.GetItem(me, n)
        if item and Item.IsItemEnabled(item) then
            if Ability.GetCooldown(item) > 0 then
                return true
            end
        end
    end
    return false
end

local function has_item_in_inventory(me, names)
    if not names then return false end
    for _, n in ipairs(names) do
        local item = NPC.GetItem(me, n)
        if item and Item.IsItemEnabled(item) then
            return true
        end
    end
    return false
end

local function get_cast_range(me, ab)
    if not ab then return 0 end
    return Ability.GetCastRange(ab)
end

local function get_ready_ability(me, name, toggle_name)
    if toggle_name and not ui.abilities:Get(toggle_name) then return nil end
    local a = NPC.GetAbility(me, name)
    if not a or Ability.GetLevel(a) < 1 or Ability.IsHidden(a) then return nil end
    if not Ability.IsCastable(a, NPC.GetMana(me)) then return nil end
    return a
end

local function try_use_soul_ring(me)
    if not ui.soul_ring:Get() or state.done.soul_ring then return false end
    local ring = NPC.GetItem(me, "item_soul_ring")
    if not ring or not Ability.IsReady(ring) or not Item.IsItemEnabled(ring) then return false end
    if NPC.HasState(me, Enum.ModifierState.MODIFIER_STATE_MUTED) then return false end
    Ability.CastNoTarget(ring, false, true, true, "tc_soul_ring")
    state.done.soul_ring = true
    return true
end

function extra.next_order_queue(now)
    local frame = GlobalVars.GetFrameCount()
    return state.order_tick_frame == frame or now < (state.order_busy_until or 0)
end

function extra.mark_order_busy(me, ability, point, now)
    local turn = (me and point and not NPC.HasModifier(me, "modifier_techies_suicide_leap"))
        and math.max(0, NPC.GetTimeToFacePosition(me, point)) or 0
    local cast = (ability and extra.valid_ability(ability)) and math.max(0, Ability.GetCastPoint(ability)) or 0
    local min_lock = (ability and extra.valid_ability(ability)) and (GlobalVars.GetIntervalPerTick() * 2) or 0
    state.order_tick_frame = GlobalVars.GetFrameCount()
    state.order_busy_until = math.max(state.order_busy_until or 0, now + math.max(turn + cast, min_lock))
end

function extra.poll_linken(me, now)
    local lp = state.linken_pending
    if not lp then return end
    if not extra.valid_npc(lp.target) or not Entity.IsAlive(lp.target) then
        state.linken_pending = nil
        return
    end
    if not is_linkens_protected(lp.target) then
        if lp.confirmed and lp.id then state.done[lp.id] = true end
        state.linken_pending = nil
        return
    end
    if not lp.confirmed and extra.valid_ability(lp.item) then
        local cd_used = Ability.GetCooldown(lp.item) > (lp.cd or 0) + 0.01
        local ch_used = lp.charges and (Item.GetCurrentCharges(lp.item) < lp.charges)
        if cd_used or ch_used then
            lp.confirmed = true
            if lp.id then state.done[lp.id] = true end
        elseif now >= (lp.cast_until or lp.until_at) then
            state.linken_pending = nil
            return
        end
    end
    if now >= lp.until_at then
        state.linken_pending = nil
    end
end

function extra.is_linken_waiting(target, now)
    extra.poll_linken(Heroes.GetLocal(), now)
    local lp = state.linken_pending
    return lp ~= nil and (not target or lp.target == target)
end

function extra.is_linken_casting(now)
    extra.poll_linken(Heroes.GetLocal(), now)
    local lp = state.linken_pending
    return lp ~= nil and not lp.confirmed
end

local function try_cast_veil(me, target, target_pos)
    if state.done["Veil of Discord"] or not extra.combat_item_enabled("Veil of Discord") then return false end
    local veil = get_ready_item(me, ITEM_NAMES["Veil of Discord"])
    if not veil then return false end
    if target and is_magic_immune(target) then return false end
    local now = GameRules.GetGameTime()
    local my_pos = Entity.GetAbsOrigin(me)
    local target_p = target_pos or (target and Entity.GetAbsOrigin(target)) or my_pos
    local dx, dy = target_p.x - my_pos.x, target_p.y - my_pos.y
    local in_leap = NPC.HasModifier(me, "modifier_techies_suicide_leap")
    local beh = Ability.GetBehavior(veil)
    if (beh & Enum.AbilityBehavior.DOTA_ABILITY_BEHAVIOR_NO_TARGET) ~= 0 then
        if dx * dx + dy * dy > 950 * 950 then return false end
        Ability.CastNoTarget(veil, false, true, true, "tc_veil")
    elseif (beh & Enum.AbilityBehavior.DOTA_ABILITY_BEHAVIOR_POINT) ~= 0 then
        local r = get_cast_range(me, veil) + 150
        if dx * dx + dy * dy > r * r then return false end
        if in_leap and extra.next_order_queue(now) then return false end
        local q = in_leap and false or extra.next_order_queue(now)
        Ability.CastPosition(veil, target_p, q, true, true, "tc_veil")
        extra.mark_order_busy(me, veil, target_p, now)
    else
        if not is_valid_target(target) or is_lotus_reflected(target)
            or is_linkens_protected(target) or extra.is_linken_waiting(target, now) then return false end
        local r = get_cast_range(me, veil) + 150
        if dx * dx + dy * dy > r * r then return false end
        if in_leap and extra.next_order_queue(now) then return false end
        local q = in_leap and false or extra.next_order_queue(now)
        Ability.CastTarget(veil, target, q, true, true, "tc_veil")
        extra.mark_order_busy(me, veil, target_p, now)
    end
    state.committed = true
    state.done["Veil of Discord"] = true
    return true
end

local function try_cast_shiva(me, target_pos)
    if state.done["Shiva's Guard"] or not extra.combat_item_enabled("Shiva's Guard") then return false end
    local shiva = get_ready_item(me, ITEM_NAMES["Shiva's Guard"])
    if not shiva then return false end
    local my_pos = Entity.GetAbsOrigin(me)
    local target_p = target_pos or my_pos
    local dx, dy = target_p.x - my_pos.x, target_p.y - my_pos.y
    if dx * dx + dy * dy > 900 * 900 then return false end
    Ability.CastNoTarget(shiva, false, true, true, "tc_shiva")
    state.committed = true
    state.done["Shiva's Guard"] = true
    state.item_cast_at = state.item_cast_at or {}
    state.item_cast_at["Shiva's Guard"] = GameRules.GetGameTime()
    return true
end

extra.LINKEN_PROJ_SPEEDS = { ["Rod of Atos"] = 1900, ["Ethereal Blade"] = 1275, Nullifier = 1100, Harpoon = 1600 }
extra.WINDUP_ABILITIES = { "techies_suicide", "techies_land_mines", "techies_sticky_bomb", "techies_mutually_assured_destruction" }
extra.ALL_CAST_ABILITIES = { "techies_suicide", "techies_land_mines", "techies_sticky_bomb", "techies_reactive_tazer", "techies_mutually_assured_destruction", "techies_focused_detonate" }

function extra.has_ready_linken_breaker(me, target)
    if not is_valid_target(target) or is_lotus_reflected(target) then return nil end
    if NPC.IsStunned(me) or NPC.IsChannellingAbility(me)
        or NPC.HasState(me, Enum.ModifierState.MODIFIER_STATE_MUTED) then return nil end
    local immune = is_magic_immune(target)
    local attempts = state.linken_attempts or {}
    for _, id in ipairs(ui.breaker:ListEnabled()) do
        local names = ITEM_NAMES[id]
        if names and id ~= "Gleipnir" and id ~= "Urn of Shadows" and id ~= "Spirit Vessel"
            and (MAGIC_PIERCE_ITEMS[id] or not immune) and (attempts[id] or 0) < 3 then
            local item = get_ready_item(me, names)
            if item then return item, id end
        end
    end
    return nil
end

local function try_break_linken(me, target)
    if not is_linkens_protected(target) or is_lotus_reflected(target) then return false end
    if NPC.IsStunned(me) or NPC.IsChannellingAbility(me)
        or NPC.HasState(me, Enum.ModifierState.MODIFIER_STATE_MUTED) then return false end
    local now = GameRules.GetGameTime()
    extra.poll_linken(me, now)
    if extra.is_linken_waiting(target, now) then return true end
    for _, ab_name in ipairs(extra.ALL_CAST_ABILITIES) do
        local ab = NPC.GetAbility(me, ab_name)
        if ab and Ability.IsInAbilityPhase(ab) then return false end
    end
    local my_pos = Entity.GetAbsOrigin(me)
    local target_pos = Entity.GetAbsOrigin(target)
    local dist_sq = (my_pos.x - target_pos.x)^2 + (my_pos.y - target_pos.y)^2
    local immune = is_magic_immune(target)
    local attempts = state.linken_attempts or {}
    state.linken_attempts = attempts
    local in_leap = NPC.HasModifier(me, "modifier_techies_suicide_leap")

    for _, id in ipairs(ui.breaker:ListEnabled()) do
        local names = ITEM_NAMES[id]
        if names and id ~= "Gleipnir" and id ~= "Urn of Shadows" and id ~= "Spirit Vessel"
            and (MAGIC_PIERCE_ITEMS[id] or not immune) and (attempts[id] or 0) < 3 then
            local item = get_ready_item(me, names)
            if item then
                local cast_range = get_cast_range(me, item)
                if dist_sq <= cast_range * cast_range then
                    local cd_before = Ability.GetCooldown(item)
                    local ch_before = Item.RequiresCharges(item) and Item.GetCurrentCharges(item) or nil
                    local turn = (not in_leap) and math.max(0, NPC.GetTimeToFacePosition(me, target_pos)) or 0
                    local cast_pt = math.max(0, Ability.GetCastPoint(item))
                    local proj = extra.LINKEN_PROJ_SPEEDS[id]
                    local travel = proj and (math.sqrt(dist_sq) / proj) or 0
                    Ability.CastTarget(item, target, false, true, true, "tc_break_" .. id)
                    extra.mark_order_busy(me, item, target_pos, now)
                    attempts[id] = (attempts[id] or 0) + 1
                    state.linken_pending = {
                        target = target,
                        id = id,
                        item = item,
                        cd = cd_before,
                        charges = ch_before,
                        confirmed = false,
                        cast_until = now + turn + cast_pt + math.max(0.22, NetChannel.GetAvgLatency() * 2 + 0.12),
                        until_at = now + turn + cast_pt + travel + math.max(0.28, NetChannel.GetAvgLatency() * 2 + 0.16),
                    }
                    state.committed = true
                    extra.event_log("Linken", "break cast: " .. id .. " attempt=" .. attempts[id])
                    return true
                end
            end
        end
    end
    return false
end

local function cast_item_id(me, target, id, no_target, priority)
    if not extra.combat_item_enabled(id) then return false end
    if id=="Hex" and ui.mode:Get()==0 and not priority then return false end
    if id == "Orchid" and is_valid_target(target)
        and (NPC.HasModifier(target, "modifier_bloodthorn_debuff") or NPC.HasModifier(target, "modifier_orchid_malevolence_debuff")) then
        return false
    end
    local names = ITEM_NAMES[id]
    if not names then return false end

    local now = GameRules.GetGameTime()
    if is_item_on_cooldown(me, names) then
        state.done[id] = true
        return false
    end

    if state.done[id] then
        local sent_at = state.item_cast_at and state.item_cast_at[id]
        if sent_at and (now - sent_at >= 0.22) and ((state.item_attempts and state.item_attempts[id]) or 0) < 3 then
            local retry_item = get_ready_item(me, names)
            if retry_item and not Ability.IsInAbilityPhase(retry_item) then
                state.done[id] = nil
                if id == "Ethereal Blade" then state.eblade_cast_at = 0 end
            else
                return false
            end
        else
            return false
        end
    end

    local item = get_ready_item(me, names)
    if not item then return false end

    if is_magic_immune(target) and not MAGIC_PIERCE_ITEMS[id] then return false end

    if not no_target and not priority then
        for _, ab_name in ipairs(extra.WINDUP_ABILITIES) do
            local ab = NPC.GetAbility(me, ab_name)
            if ab and Ability.IsInAbilityPhase(ab) then return false end
        end
    end

    local my_pos = Entity.GetAbsOrigin(me)
    local target_pos = extra.valid_npc(target) and Entity.GetAbsOrigin(target) or nil
    local in_leap = NPC.HasModifier(me, "modifier_techies_suicide_leap")
    local beh = Ability.GetBehavior(item)
    local is_point = (beh & Enum.AbilityBehavior.DOTA_ABILITY_BEHAVIOR_POINT) ~= 0
        and (beh & Enum.AbilityBehavior.DOTA_ABILITY_BEHAVIOR_UNIT_TARGET) == 0

    if no_target then
        local r = NO_TARGET_RADIUS[id]
        if r and target_pos then
            local dx, dy = my_pos.x - target_pos.x, my_pos.y - target_pos.y
            if dx * dx + dy * dy > r * r then return false end
        end
        Ability.CastNoTarget(item, false, true, true, "tc_" .. id)
    elseif is_point then
        if not is_valid_target(target) or not target_pos then return false end
        local cast_range = get_cast_range(me, item)
        local dist_sq = (my_pos.x - target_pos.x)^2 + (my_pos.y - target_pos.y)^2
        if dist_sq > cast_range * cast_range then return false end
        if not priority and in_leap and extra.next_order_queue(now) then return false end
        local q = (priority or in_leap) and false or extra.next_order_queue(now)
        Ability.CastPosition(item, target_pos, q, true, true, "tc_" .. id)
        extra.mark_order_busy(me, item, target_pos, now)
    else
        if not is_valid_target(target) or not target_pos then return false end
        if is_lotus_reflected(target) or is_linkens_protected(target) or extra.is_linken_waiting(target, now) then return false end
        local cast_range = get_cast_range(me, item)
        local dist_sq = (my_pos.x - target_pos.x)^2 + (my_pos.y - target_pos.y)^2
        if dist_sq > cast_range * cast_range then return false end
        if not priority and in_leap and extra.next_order_queue(now) then return false end
        local q = (priority or in_leap) and false or extra.next_order_queue(now)
        Ability.CastTarget(item, target, q, true, true, "tc_" .. id)
        extra.mark_order_busy(me, item, target_pos, now)
    end

    state.committed = true
    state.done[id] = true
    state.item_attempts = state.item_attempts or {}
    state.item_attempts[id] = (state.item_attempts[id] or 0) + 1
    if state.item_cast_at then
        state.item_cast_at[id] = now
    end
    if id == "Ethereal Blade" then
        state.eblade_cast_at = now
    end
    return true
end

local function dist_sq_2d(a, b)
    local dx = a.x - b.x
    local dy = a.y - b.y
    return dx * dx + dy * dy
end

function extra.eblade_blocks_dagon(me, target, my_pos, target_pos, now, fly_window)
    if not ui.use_items:Get("Ethereal Blade") or not is_valid_target(target) then return false end
    if state.eblade_cast_at and state.eblade_cast_at > 0
        and (now - state.eblade_cast_at < (fly_window or 0.22))
        and not NPC.HasModifier(target, "modifier_item_ethereal_blade_ethereal") then
        return true
    end
    if is_item_on_cooldown(me, ITEM_NAMES["Ethereal Blade"])
        or is_magic_immune(target) or is_lotus_reflected(target) or is_linkens_protected(target)
        or ((state.item_attempts and state.item_attempts["Ethereal Blade"]) or 0) >= 3 then
        return false
    end
    local eb = get_ready_item(me, ITEM_NAMES["Ethereal Blade"])
    return eb ~= nil and dist_sq_2d(my_pos, target_pos) <= get_cast_range(me, eb)^2
end

function extra.calc_combo_damage(me, target, max_mines, live_combo)
    if not extra.valid_npc(me) or not is_valid_target(target) or is_magic_immune(target) then
        return nil
    end
    if NPC.HasModifier(target, "modifier_dazzle_shallow_grave")
        or NPC.HasModifier(target, "modifier_abaddon_borrowed_time")
        or NPC.HasModifier(target, "modifier_oracle_false_promise")
        or NPC.HasModifier(target, "modifier_item_aeon_disk_buff") then
        return nil
    end

    local now = GameRules.GetGameTime()
    local hp = Entity.GetHealth(target)
    if not extra.finite(hp) or hp <= 0 then
        return {
            hp = 0, lethal_hp = 0, needed_hp = 0, other_dmg = 0,
            raw_mine = 0, base_falloff = 1, mres_red = 0,
            post_amp = 1, post_mult = 1,
            total_needed = 0, unexploded = 0, usable_mines = 0, max_total_dmg = 0,
        }
    end

    local barrier_hp = 0
    local barriers = NPC.GetBarriers and NPC.GetBarriers(target)
    if barriers then
        barrier_hp = ((barriers.magic and barriers.magic.current) or 0)
            + ((barriers.all and barriers.all.current) or 0)
    end
    local regen_sec = (live_combo and ui.smart_mines_margin:Get() == 0) and 1.0 or 1.4
    local regen = math.max(0, NPC.GetHealthRegen(target) or 0) * regen_sec
    local raindrop_block = 0
    local rd = NPC.GetItem(target, "item_infused_raindrop")
    if rd and Item.IsItemEnabled(rd) and Ability.GetCooldown(rd) <= 0 and Item.GetCurrentCharges(rd) > 0 then
        local blk = Ability.GetLevelSpecialValueFor(rd, "magic_damage_block")
        raindrop_block = (extra.finite(blk) and blk > 0) and blk or 120
    end
    local lethal_hp = hp + barrier_hp + regen + raindrop_block
    local margin = live_combo and (1 + math.max(0, math.min(50, ui.smart_mines_margin:Get())) / 100) or 1.0
    local needed_hp = (hp + barrier_hp + regen) * margin + raindrop_block

    local base_amp = NPC.GetBaseSpellAmp and NPC.GetBaseSpellAmp(me) or 0
    if not extra.finite(base_amp) then base_amp = 0 end
    if math.abs(base_amp) > 1.5 then base_amp = base_amp / 100 end
    local stack_amp = NPC.GetModifierProperty(me, Enum.ModifierFunction.MODIFIER_PROPERTY_SPELL_AMPLIFY_PERCENTAGE) or 0
    local unique_amp = NPC.GetModifierPropertyHighest(me, Enum.ModifierFunction.MODIFIER_PROPERTY_SPELL_AMPLIFY_PERCENTAGE_UNIQUE) or 0
    if not extra.finite(stack_amp) then stack_amp = 0 end
    if not extra.finite(unique_amp) then unique_amp = 0 end
    local spell_amp_mult = math.max(1.0, 1.0 + base_amp + (stack_amp + unique_amp) / 100)

    local magic_mult = NPC.GetMagicalArmorDamageMultiplier and NPC.GetMagicalArmorDamageMultiplier(target)
    if not extra.finite(magic_mult) or magic_mult <= 0 then
        local mr = NPC.GetMagicalArmorValue and NPC.GetMagicalArmorValue(target) or 0.25
        if not extra.finite(mr) then mr = 0.25 elseif mr > 1.5 then mr = mr / 100 end
        magic_mult = math.max(0.05, 1.0 - mr)
    end
    local incoming_pct = NPC.GetModifierProperty(target, Enum.ModifierFunction.MODIFIER_PROPERTY_INCOMING_DAMAGE_PERCENTAGE) or 0
    if not extra.finite(incoming_pct) then incoming_pct = 0 end
    local incoming_mult = math.max(0.1, 1.0 + incoming_pct / 100)

    local muted = NPC.HasState(me, Enum.ModifierState.MODIFIER_STATE_MUTED)
    local silenced = NPC.IsSilenced(me)
    local avail_mana = NPC.GetMana(me)
    if not muted and ui.soul_ring:Get() and (not live_combo or not state.done.soul_ring) then
        local sr = NPC.GetItem(me, "item_soul_ring")
        if sr and Ability.IsReady(sr) and Item.IsItemEnabled(sr) then
            avail_mana = avail_mana + 150
        end
    end

    local function spend_mana(ab)
        local cost = ab and Ability.GetManaCost(ab) or 0
        if not extra.finite(cost) or cost <= 0 then return true end
        if avail_mana < cost then return false end
        avail_mana = avail_mana - cost
        return true
    end

    local use_custom = live_combo and (state.use_custom == true) or (not live_combo and ui.custom_order:Get())
    local function item_enabled(id)
        return ui.use_items:Get(id) and (not use_custom or ui.abilities:Get(id))
    end
    local function root_enabled()
        if use_custom then return ui.abilities:Get("Gleipnir / Atos") end
        return ui.tazer_root:Get()
    end
    local function custom_allows(id)
        if not use_custom then return true end
        if not live_combo then return ui.abilities:Get(id) end
        local run = state.ordered_run
        if not run or not run.queue then return ui.abilities:Get(id) end
        for i = run.index or 1, #run.queue do
            local e = run.queue[i]
            if e and e.id == id and e.kind ~= "detonate" then return true end
        end
        return false
    end

    local linkened = is_linkens_protected(target)
    local reflected = is_lotus_reflected(target)
    local breaker_id = nil
    if linkened and not reflected and not muted then
        for _, id in ipairs(ui.breaker:ListEnabled()) do
            local names = ITEM_NAMES[id]
            if names and id ~= "Gleipnir" and id ~= "Urn of Shadows" and id ~= "Spirit Vessel"
                and (not live_combo or not state.done[id]) then
                local br = get_ready_item(me, names)
                if br and spend_mana(br) then
                    breaker_id = id
                    break
                end
            end
        end
    end
    local can_single_hit = not reflected and (not linkened or (live_combo and extra.is_linken_waiting(target, now)) or breaker_id ~= nil)

    local veil_bonus = 0
    if not muted and (not live_combo or not state.done["Veil of Discord"]) and item_enabled("Veil of Discord")
        and custom_allows("Veil of Discord")
        and not NPC.HasModifier(target, "modifier_item_veil_of_discord_debuff") then
        local veil = get_ready_item(me, ITEM_NAMES["Veil of Discord"])
        if veil and spend_mana(veil) then
            local va = Ability.GetLevelSpecialValueFor(veil, "spell_amp")
            veil_bonus = (extra.finite(va) and va > 0 and va <= 30) and (va / 100) or 0.15
        end
    end

    local eb_item = (not muted and breaker_id ~= "Ethereal Blade"
        and (not live_combo or not state.done["Ethereal Blade"]) and item_enabled("Ethereal Blade")
        and custom_allows("Ethereal Blade"))
        and get_ready_item(me, ITEM_NAMES["Ethereal Blade"]) or nil
    local eb_flying = live_combo and state.eblade_cast_at and state.eblade_cast_at > 0 and (now - state.eblade_cast_at < 0.85)
    local eb_will_hit = false
    if can_single_hit and not NPC.HasModifier(target, "modifier_item_ethereal_blade_ethereal") then
        if eb_flying then
            eb_will_hit = true
        elseif eb_item and spend_mana(eb_item) then
            eb_will_hit = true
        end
    end

    local cur_mult = magic_mult * incoming_mult
    local post_amp = spell_amp_mult + veil_bonus
    local post_mult = magic_mult * (eb_will_hit and 1.40 or 1.0) * incoming_mult

    local function ab_val(ab, key, fallback)
        if not ab then return fallback or 0 end
        local v = Ability.GetLevelSpecialValueFor(ab, key)
        if extra.finite(v) and v > 0 then return v end
        local d = Ability.GetDamage(ab)
        if extra.finite(d) and d > 0 then return d end
        return fallback or 0
    end

    local my_pos = Entity.GetAbsOrigin(me)
    local target_pos = Entity.GetAbsOrigin(target)
    local other_dmg = 0
    local in_leap = live_combo and NPC.HasModifier(me, "modifier_techies_suicide_leap")
    if live_combo and in_leap then
        if not state.leap_target_hp or hp > state.leap_target_hp then
            state.leap_target_hp = hp
        end
    end

    do
        local blast_ab = nil
        local blast_grace = live_combo and not in_leap and state.did_leap and state.landed_at
            and (now - state.landed_at < 0.15) and state.leap_target_hp and (hp >= state.leap_target_hp - 80)
        if in_leap or blast_grace then
            local b = NPC.GetAbility(me, "techies_suicide")
            if b and Ability.GetLevel(b) > 0 then blast_ab = b end
        elseif not silenced and (not live_combo or (not state.did_leap and state.step ~= 6)) and custom_allows("Blast Off") then
            local b = get_ready_ability(me, "techies_suicide", "Blast Off")
            if b and spend_mana(b) then blast_ab = b end
        end
        if blast_ab then
            local blvl = Ability.GetLevel(blast_ab)
            local bdef = blvl * 100 + 100
            local bdmg = ab_val(blast_ab, "damage", bdef)
            local is_pure = Ability.GetDamageType and (Ability.GetDamageType(blast_ab) == Enum.DamageTypes.DAMAGE_TYPE_PURE)
            local bmult = is_pure and (spell_amp_mult * incoming_mult) or (spell_amp_mult * cur_mult)
            other_dmg = other_dmg + bdmg * bmult
        end
    end

    if ui.abilities:Get("Sticky Bomb") then
        local bomb_ab = NPC.GetAbility(me, "techies_sticky_bomb")
        local bomb_ticking = live_combo and state.done.bomb and state.bomb_cast_at and (now - state.bomb_cast_at < 2.2)
        local bomb_ready = not silenced and (not live_combo or not state.done.bomb) and custom_allows("Sticky Bomb")
            and get_ready_ability(me, "techies_sticky_bomb", "Sticky Bomb")
        if bomb_ab and (bomb_ticking or (bomb_ready and spend_mana(bomb_ready))) then
            local blvl = Ability.GetLevel(bomb_ab)
            local bdef = blvl > 0 and (20 + blvl * 75) or 0
            other_dmg = other_dmg + ab_val(bomb_ab, "damage", bdef) * post_amp * post_mult
        end
    end

    if ui.detonate:Get() and (NPC.HasModifier(me, "modifier_techies_reactive_tazer") or ui.abilities:Get("Reactive Tazer")
        or (live_combo and state.done.detonate and state.tazer_detonate_at and (now - state.tazer_detonate_at < 0.15)))
        and (not live_combo or in_leap or not state.did_leap or dist_sq_2d(my_pos, target_pos) <= 500 * 500) then
        local tz_ab = NPC.GetAbility(me, "techies_reactive_tazer")
        local tz_active = NPC.HasModifier(me, "modifier_techies_reactive_tazer")
        local tz_detonating = live_combo and state.done.detonate and state.tazer_detonate_at and (now - state.tazer_detonate_at < 0.15)
        local tz_ready = not silenced and not tz_active and (not live_combo or not state.done.detonate)
            and custom_allows("Reactive Tazer") and get_ready_ability(me, "techies_reactive_tazer", "Reactive Tazer")
        if tz_ab and (tz_active or tz_detonating or (tz_ready and spend_mana(tz_ready))) then
            local td = Ability.GetLevelSpecialValueFor(tz_ab, "damage")
            if (not extra.finite(td) or td <= 0) and NPC.HasModifier(me, "modifier_item_aghanims_shard") then
                td = Ability.GetLevelSpecialValueFor(tz_ab, "shard_damage")
            end
            if extra.finite(td) and td > 0 then
                other_dmg = other_dmg + td * post_amp * post_mult
            end
        end
    end

    if eb_will_hit then
        local eb_ref = eb_item or NPC.GetItem(me, "item_ethereal_blade")
        local eb_base = eb_ref and Ability.GetLevelSpecialValueFor(eb_ref, "blast_damage_base") or 50
        local eb_mult = eb_ref and Ability.GetLevelSpecialValueFor(eb_ref, "blast_agility_multiplier") or 1.5
        if not extra.finite(eb_base) or eb_base <= 0 then eb_base = 50 end
        if not extra.finite(eb_mult) or eb_mult <= 0 then eb_mult = 1.5 end
        local stat_bonus = 0
        if Entity.IsHero(target) then
            local pa = Hero.GetPrimaryAttribute(target)
            if pa == Enum.Attributes.DOTA_ATTRIBUTE_STRENGTH then
                stat_bonus = (Hero.GetStrengthTotal(target) or 0) * eb_mult
            elseif pa == Enum.Attributes.DOTA_ATTRIBUTE_AGILITY then
                stat_bonus = (Hero.GetAgilityTotal(target) or 0) * eb_mult
            elseif pa == Enum.Attributes.DOTA_ATTRIBUTE_INTELLECT then
                stat_bonus = (Hero.GetIntellectTotal(target) or 0) * eb_mult
            elseif pa == Enum.Attributes.DOTA_ATTRIBUTE_ALL then
                stat_bonus = ((Hero.GetStrengthTotal(target) or 0)
                    + (Hero.GetAgilityTotal(target) or 0)
                    + (Hero.GetIntellectTotal(target) or 0)) * 0.6
            end
        end
        other_dmg = other_dmg + (eb_base + stat_bonus) * post_amp * post_mult
    end

    if not muted and can_single_hit and breaker_id ~= "Dagon" and item_enabled("Dagon") then
        local dg_flying = live_combo and state.done.Dagon and state.item_cast_at
            and state.item_cast_at.Dagon and (now - state.item_cast_at.Dagon < 0.15)
        if dg_flying then
            local dg_ref = nil
            for _, n in ipairs(ITEM_NAMES.Dagon) do dg_ref = dg_ref or NPC.GetItem(me, n) end
            if dg_ref then
                other_dmg = other_dmg + ab_val(dg_ref, "damage", 400) * post_amp * post_mult
            end
        elseif (not live_combo or not state.done.Dagon) and custom_allows("Dagon") then
            local dg = get_ready_item(me, ITEM_NAMES.Dagon)
            if dg and spend_mana(dg) then
                other_dmg = other_dmg + ab_val(dg, "damage", 400) * post_amp * post_mult
            end
        end
    end

    if not muted and item_enabled("Shiva's Guard") then
        local sh_flying = live_combo and state.done["Shiva's Guard"] and state.item_cast_at
            and state.item_cast_at["Shiva's Guard"] and (now - state.item_cast_at["Shiva's Guard"] < 0.75)
        if sh_flying then
            local sh_ref = NPC.GetItem(me, "item_shivas_guard")
            if sh_ref then
                other_dmg = other_dmg + ab_val(sh_ref, "blast_damage", 200) * post_amp * post_mult
            end
        elseif (not live_combo or not state.done["Shiva's Guard"]) and custom_allows("Shiva's Guard") then
            local sh = get_ready_item(me, ITEM_NAMES["Shiva's Guard"])
            if sh and spend_mana(sh) then
                other_dmg = other_dmg + ab_val(sh, "blast_damage", 200) * post_amp * post_mult
            end
        end
    end

    if not muted and root_enabled() then
        local gl_flying = live_combo and state.done.tazer_root and state.root_cast_at
            and (now - state.root_cast_at < 0.55)
            and not is_item_on_cooldown(me, ITEM_NAMES["Rod of Atos"])
            and has_item_in_inventory(me, ITEM_NAMES.Gleipnir)
        if gl_flying then
            local gl_ref = NPC.GetItem(me, "item_gungir")
            local gd = gl_ref and Ability.GetLevelSpecialValueFor(gl_ref, "damage") or 0
            if extra.finite(gd) and gd > 0 then
                other_dmg = other_dmg + gd * post_amp * post_mult
            end
        elseif (not live_combo or not state.done.tazer_root) and custom_allows("Gleipnir / Atos") then
            local gl = get_ready_item(me, ITEM_NAMES.Gleipnir)
            if gl and spend_mana(gl) then
                local gd = Ability.GetLevelSpecialValueFor(gl, "damage")
                if extra.finite(gd) and gd > 0 then
                    other_dmg = other_dmg + gd * post_amp * post_mult
                end
            end
        end
    end

    if ui.use_mad:Get() and (not use_custom or ui.abilities:Get("MAD")) then
        local mad_ab = NPC.GetAbility(me, "techies_mutually_assured_destruction")
        local mad_valid = mad_ab and not Ability.IsHidden(mad_ab) and not Ability.IsPassive(mad_ab)
            and Ability.GetLevel(mad_ab) > 0
        local mad_planted = live_combo and state.done.mad and not state.done.mad_detonate
        local mad_ready = not silenced and mad_valid and (not live_combo or not state.done.mad)
            and custom_allows("MAD") and Ability.GetCooldown(mad_ab) == 0 and spend_mana(mad_ab)
        if mad_valid and (mad_planted or mad_ready) then
            local md = ab_val(mad_ab, "damage", 0)
            if md > 0 then
                other_dmg = other_dmg + md * post_amp * post_mult
            end
        end
    end

    local mine = NPC.GetAbility(me, "techies_land_mines")
    local has_mine = extra.valid_ability(mine) and Ability.GetLevel(mine) >= 1 and not Ability.IsHidden(mine)
    local raw_mine, inner_r, outer_r, max_loss, mres_red = 0, 150, 500, 0.40, 0.12
    if has_mine then
        local mine_lvl = Ability.GetLevel(mine)
        local default_dmg = mine_lvl == 1 and 350 or (mine_lvl == 2 and 525 or 700)
        raw_mine = ab_val(mine, "damage", default_dmg)
        inner_r = Ability.GetLevelSpecialValueFor(mine, "proximity_threshold")
        if not extra.finite(inner_r) or inner_r <= 0 or inner_r >= 400 then inner_r = 150 end
        outer_r = Ability.GetLevelSpecialValueFor(mine, "radius")
        if not extra.finite(outer_r) or outer_r < 250 then outer_r = 500 end
        local min_pct = Ability.GetLevelSpecialValueFor(mine, "outer_damage")
        if not extra.finite(min_pct) or min_pct <= 0 then
            min_pct = Ability.GetLevelSpecialValueFor(mine, "min_damage")
        end
        if extra.finite(min_pct) and min_pct >= 20 and min_pct <= 95 then
            max_loss = 1.0 - min_pct / 100
        end
        mres_red = Ability.GetLevelSpecialValueFor(mine, "mres_reduction")
        if not extra.finite(mres_red) or mres_red <= 0 then
            mres_red = mine_lvl == 1 and 0.12 or (mine_lvl == 2 and 0.16 or 0.20)
        elseif mres_red > 1 then
            mres_red = mres_red / 100
        end
    end

    local burn_mod = NPC.GetModifier(target, "modifier_techies_land_mines_burn")
    local already_stacks = burn_mod and math.max(1, Modifier.GetStackCount(burn_mod) or 0) or 0
    local ring_r = ui.mine_ring:Get()
    local span = math.max(100, outer_r - inner_r)

    local near_blockers = {}
    local real_dists = {}
    if live_combo then
        if extra.update_mine_blockers then extra.update_mine_blockers(me, target_pos, now) end
        if state.mine_blockers then
            for _, mp in ipairs(state.mine_blockers) do
                local dsq = dist_sq_2d(mp, target_pos)
                if dsq <= 480 * 480 then
                    near_blockers[#near_blockers + 1] = mp
                    real_dists[#real_dists + 1] = math.sqrt(dsq)
                end
            end
        end
    else
        for _, m in ipairs(NPCs.InRadius(target_pos, 480, Entity.GetTeamNum(me), Enum.TeamType.TEAM_FRIEND)) do
            if NPC.GetUnitName(m) == "npc_dota_techies_land_mine" and Entity.IsAlive(m) then
                local mp = Entity.GetAbsOrigin(m)
                near_blockers[#near_blockers + 1] = mp
                real_dists[#real_dists + 1] = math.sqrt(dist_sq_2d(mp, target_pos))
            end
        end
    end
    table.sort(real_dists)

    local unexploded = #near_blockers
    if live_combo and state.planted_at then
        for i, t in pairs(state.planted_at) do
            local pp = state.planted_positions and state.planted_positions[i]
            if t and (now - t < 1.20) and (not pp or dist_sq_2d(pp, target_pos) <= 480 * 480) then
                local matched = false
                if pp then
                    for _, bp in ipairs(near_blockers) do
                        if dist_sq_2d(pp, bp) <= 64 * 64 then matched = true; break end
                    end
                end
                if not matched then unexploded = unexploded + 1 end
            end
        end
    end

    local function falloff_dist(dist)
        return 1.0 - math.max(0, math.min(1, (dist - inner_r) / span)) * max_loss
    end
    local function planned_dist(k)
        if k <= 1 and (not live_combo or state.mines_planted == 0) then return 60 end
        if k == 4 then return math.max(ring_r, 254) end
        if k == 3 then return math.max(ring_r, 212) end
        return ring_r
    end

    local function total_for(k)
        if k <= 0 or raw_mine <= 0 then return other_dmg end
        local def_d = planned_dist(k)
        local sum = other_dmg
        local denom = 1.0 + already_stacks * mres_red
        for i = 1, k do
            local d = real_dists[i] or def_d
            local falloff = falloff_dist(d)
            local mr_mult = (1.0 + (already_stacks + i - 1) * mres_red) / denom
            sum = sum + raw_mine * falloff * post_amp * post_mult * mr_mult
        end
        return sum
    end

    local total_needed = max_mines
    if other_dmg >= needed_hp then
        total_needed = 0
    elseif raw_mine > 0 and max_mines > 0 then
        for k = 1, max_mines do
            if total_for(k) >= needed_hp then
                total_needed = k
                break
            end
        end
    end

    local usable_mines = max_mines
    if not live_combo then
        local plantable = 0
        if max_mines > 0 and has_mine and ui.abilities:Get("Proximity Mines") and not silenced then
            local charges = math.max(0, Ability.GetCurrentCharges(mine) or 0)
            local mcost = Ability.GetManaCost(mine) or 0
            local afford = (extra.finite(mcost) and mcost > 0) and math.floor(avail_mana / mcost) or max_mines
            plantable = math.max(0, math.min(max_mines, charges, afford))
        end
        usable_mines = math.min(6, plantable + #near_blockers)
    end

    return {
        hp = hp,
        lethal_hp = lethal_hp,
        needed_hp = needed_hp,
        other_dmg = other_dmg,
        raw_mine = raw_mine,
        base_falloff = falloff_dist(real_dists[1] or planned_dist(math.max(1, total_needed))),
        mres_red = mres_red,
        post_amp = post_amp,
        post_mult = post_mult,
        total_needed = total_needed,
        unexploded = unexploded,
        usable_mines = usable_mines,
        max_total_dmg = total_for(usable_mines),
    }
end

function extra.smart_mine_count(me, mine, target, max_mines)
    if max_mines <= 0 then return 0 end
    if extra.fountain_point or not extra.valid_npc(me) or not extra.valid_ability(mine)
        or Ability.GetLevel(mine) < 1 or Ability.IsHidden(mine) then
        return max_mines
    end
    if not is_valid_target(target) or is_magic_immune(target) then return max_mines end
    if NPC.HasModifier(target, "modifier_dazzle_shallow_grave")
        or NPC.HasModifier(target, "modifier_abaddon_borrowed_time")
        or NPC.HasModifier(target, "modifier_oracle_false_promise")
        or NPC.HasModifier(target, "modifier_item_aeon_disk_buff") then
        return max_mines
    end

    local frame = GlobalVars.GetFrameCount()
    local cached = state.smart_mine_cache
    if cached and cached.frame == frame and cached.target == target
        and cached.max == max_mines and cached.planted == state.mines_planted then
        return cached.result
    end

    local calc = extra.calc_combo_damage(me, target, max_mines, true)
    if not calc then return max_mines end
    if calc.hp <= 0 then return 0 end

    local extra_needed = math.max(0, calc.total_needed - calc.unexploded)
    local goal = math.min(max_mines, state.mines_planted + extra_needed)

    state.smart_mine_cache = { frame = frame, target = target, max = max_mines, planted = state.mines_planted, result = goal }
    extra.event_log("SmartMines", string.format(
        "need=%d/%d (goal=%d planted=%d live=%d) hp=%.0f eff=%.0f other=%.0f mine=%.0f fall=%.2f mres=%.2f mult=%.2f",
        calc.total_needed, max_mines, goal, state.mines_planted, calc.unexploded,
        calc.hp, calc.needed_hp, calc.other_dmg, calc.raw_mine, calc.base_falloff, calc.mres_red, calc.post_amp * calc.post_mult))
    return goal
end

function extra.blast_will_miss(aim, target_pos, vx, vy, time_left, radius)
    local dx=target_pos.x+vx*time_left-aim.x
    local dy=target_pos.y+vy*time_left-aim.y
    return dx*dx+dy*dy>(radius+24)^2
end

function extra.review_blast(me, now)
    local watch=state.blast_watch
    if not watch then return false end
    local ability,target=watch.ability,watch.target
    if not extra.valid_ability(ability) then
        state.blast_watch=nil
        return false
    end
    local in_leap=NPC.HasModifier(me,"modifier_techies_suicide_leap")
    if in_leap then watch.airborne=true; return false end
    local valid=is_valid_target(target)
    local radius=Ability.GetLevelSpecialValueFor(ability,"radius")
    if not extra.finite(radius) or radius<=0 then radius=400 end
    if watch.airborne or state.did_leap then
        state.blast_watch=nil
        if not valid or not watch.hit then
            local target_pos=valid and Entity.GetAbsOrigin(target)
            local landing=Entity.GetAbsOrigin(me)
            local margin=radius+56
            if not target_pos or (dist_sq_2d(watch.goal,target_pos)>margin^2
                and dist_sq_2d(landing,target_pos)>margin^2) then
                state.tazer_landing_until=nil
                extra.event_log("Blast", "target escaped the landing area; ending combo")
                extra.finish()
                return true
            end
        end
        return false
    end
    local casting=Ability.IsInAbilityPhase(ability)
    if watch.cancel_at then
        if casting or Ability.GetCooldown(ability)>0 then
            if now<watch.cancel_wait_until then return true end
            state.blast_watch=nil
            extra.event_log("Blast","stop was not confirmed; ending combo")
            extra.finish()
            return true
        end
        state.blast_watch=nil
        state.cast_start_at, state.land_at = 0, 0
        state.aim_pos, state.mine_center = nil,nil
        if valid and (state.blast_attempts or 0)<2 then
            if state.point_run then
                state.point_run.phase="entry"
            elseif state.ordered_run then
                state.ordered_run.pending=nil
                state.ordered_run.step_started=now
            else
                state.step=1
            end
            extra.event_log("Blast","stop confirmed; recalculating the jump")
        else
            extra.event_log("Blast","stop confirmed; ending combo")
            state.completed=true
            stop_combo()
        end
        return true
    end
    if not casting then return false end
    local tick=GlobalVars.GetIntervalPerTick()
    if not watch.cast_started then
        local started=Ability.GetCastStartTime(ability)
        watch.cast_started=extra.finite(started) and started>=watch.issued_at-tick and started<=now and started
            or math.max(watch.issued_at,now-tick)
    end
    local cast_left=watch.cast_started+Ability.GetCastPoint(ability)-now
    local latency=math.max(0,NetChannel.GetAvgLatency())
    if cast_left<=latency+2*tick then return false end
    local misses=not valid
    if valid then
        update_target_tracker(target)
        local vx,vy=get_target_velocity(target)
        misses=extra.blast_will_miss(watch.goal,Entity.GetAbsOrigin(target),vx,vy,
            cast_left+extra.flight_duration(me,ability)+latency,radius)
    end
    if not misses then watch.outside_since=nil; return false end
    watch.outside_since=watch.outside_since or now
    if now-watch.outside_since<tick*0.9 or not cancel_hero_orders(me) then return false end
    watch.cancel_at=now
    watch.cancel_wait_until=now+cast_left+2*latency+0.3
    extra.event_log("Blast",valid and "cancelling windup: predicted miss" or "cancelling windup: target lost")
    return true
end

function extra.aggressive_hex_ready(me, target, now, extra_range)
    if ui.mode:Get() ~= 0 then return false end
    if state.done.Hex or (state.hex_attempts or 0) >= 4 or now < (state.hex_retry_at or 0) then return false end
    if not is_valid_target(target) or not extra.combat_item_enabled("Hex") then return false end
    if NPC.IsStunned(me) or NPC.IsChannellingAbility(me)
        or NPC.HasState(me, Enum.ModifierState.MODIFIER_STATE_MUTED)
        or is_magic_immune(target) or is_lotus_reflected(target) then return false end
    local origin = Entity.GetAbsOrigin(me)
    local point = Entity.GetAbsOrigin(target)
    local dist_sq = dist_sq_2d(origin, point)
    if is_linkens_protected(target) and not extra.is_linken_waiting(target, now) then
        local br = extra.has_ready_linken_breaker(me, target)
        if not br then return false end
        local br_r = get_cast_range(me, br) + (extra_range or 0)
        if dist_sq > br_r * br_r then return false end
    end
    local item = get_ready_item(me, ITEM_NAMES.Hex)
    if not item then return false end
    local range = get_cast_range(me, item) + (extra_range or 0)
    return dist_sq <= range * range
end

function extra.aggressive_hex(me,target,now,opener)
    if ui.mode:Get()~=0 and not opener then return false end
    local in_leap=NPC.HasModifier(me,"modifier_techies_suicide_leap")
    if not opener and not in_leap and not state.did_leap
        and (state.step==2 or state.point_run and state.point_run.phase=="jump") then return false end
    local pending=state.hex_pending
    if pending then
        local valid=extra.valid_ability(pending.item)
        local confirmed=(valid and Ability.GetCooldown(pending.item)>pending.cooldown+0.01)
            or is_item_on_cooldown(me,ITEM_NAMES.Hex)
            or (is_valid_target(target) and NPC.HasState(target,Enum.ModifierState.MODIFIER_STATE_HEXED))
        if confirmed then
            state.done.Hex=true
            state.hex_pending=nil
            if opener then state.hex_opener_confirmed=true end
            extra.event_log("Hex","cast confirmed")
            return false
        end
        if not is_valid_target(target) or is_magic_immune(target) or is_lotus_reflected(target) then
            state.hex_pending=nil
            state.done.Hex=nil
            state.item_cast_at.Hex=nil
            return false
        end
        if valid then
            local range=get_cast_range(me,pending.item)+160
            if dist_sq_2d(Entity.GetAbsOrigin(me),Entity.GetAbsOrigin(target))>range*range then
                state.hex_pending=nil
                state.done.Hex=nil
                state.item_cast_at.Hex=nil
                return false
            end
        end
        if valid and Ability.IsInAbilityPhase(pending.item) then return true end
        if now<pending.until_at then return true end
        state.hex_pending=nil
        state.done.Hex=nil
        state.item_cast_at.Hex=nil
        state.hex_retry_at=now+0.08
        extra.event_log("Hex","cast not confirmed; attempt="..(state.hex_attempts or 0))
        return false
    end
    if not is_valid_target(target) or not extra.combat_item_enabled("Hex") or state.done.Hex
        or (state.hex_attempts or 0)>=4 or now<(state.hex_retry_at or 0) then return false end
    if NPC.IsStunned(me) or NPC.IsChannellingAbility(me)
        or NPC.HasState(me,Enum.ModifierState.MODIFIER_STATE_MUTED) or is_magic_immune(target) then return false end
    local item=get_ready_item(me,ITEM_NAMES.Hex)
    if not item then return false end
    local point=Entity.GetAbsOrigin(target)
    local origin=Entity.GetAbsOrigin(me)
    local range=get_cast_range(me,item)
    if dist_sq_2d(origin,point)>range*range then return false end
    for _, name in ipairs({"techies_suicide","techies_land_mines","techies_sticky_bomb","techies_reactive_tazer","techies_mutually_assured_destruction","techies_focused_detonate"}) do
        local ability=NPC.GetAbility(me,name)
        if ability and Ability.IsInAbilityPhase(ability) then
            return (name~="techies_suicide" and opener) and true or false
        end
    end
    for _, names in pairs(ITEM_NAMES) do
        for _, name in ipairs(names) do
            local ability=NPC.GetItem(me,name)
            if ability and Ability.IsInAbilityPhase(ability) then return opener and true or false end
        end
    end
    if is_lotus_reflected(target) then return false end
    if is_linkens_protected(target) then
        if try_break_linken(me,target) or extra.is_linken_waiting(target,now) then return true end
        return false
    end
    local cooldown=Ability.GetCooldown(item)
    if not cast_item_id(me,target,"Hex",nil,true) then return false end
    local cast_wait=(not in_leap and math.max(0,NPC.GetTimeToFace(me,target)) or 0)+Ability.GetCastPoint(item)
    state.hex_attempts=(state.hex_attempts or 0)+1
    state.hex_pending={item=item,cooldown=cooldown,
        quick_until=now+cast_wait+0.06,
        until_at=now+cast_wait+math.max(0.28,NetChannel.GetAvgLatency()*2+0.15)}
    extra.event_log("Hex","priority cast; attempt="..state.hex_attempts.." in_leap="..tostring(in_leap))
    return true
end

local function make_ground_pos(x, y, fallback_z)
    local gz = fallback_z
    if World and World.GetGroundZ then
        local ok, z = pcall(World.GetGroundZ, x, y)
        if ok and type(z) == "number" and z > -5000 and z < 5000 then
            gz = z
        end
    end
    return Vector(x, y, gz)
end

function extra.blink_range(me, dagger)
    if not dagger then return 0 end
    local distance = Ability.GetLevelSpecialValueFor(dagger, "blink_range")
    if distance and distance > 0 then return distance end
    return math.max(0, get_cast_range(me, dagger))
end

function extra.notice(key)
    local now = GameRules.GetGameTime()
    extra.notices = extra.notices or {}
    local previous = extra.notices[key]
    if previous and now >= previous and now - previous < 3 then return end
    extra.notices[key] = now
    Render.CenteredNotification(localization.Get(key), 2.5)
end

function extra.blink_entry_target()
    local entry = state.blink_entry
    if entry and entry.phase == "done" and is_valid_target(entry.target) then return entry.target end
end

function extra.update_blink_entry(me, is_testing)
    local entry = state.blink_entry
    if not ui.blink_entry:Get() and not entry then return false end
    if entry and entry.phase == "done" then return false end
    local jump = NPC.GetAbility(me, "techies_suicide")
    if NPC.HasModifier(me, "modifier_techies_suicide_leap") or (jump and Ability.IsInAbilityPhase(jump)) then
        return false
    end
    local now = GameRules.GetGameTime()
    if entry then
        if is_valid_target(entry.target) then update_target_tracker(entry.target) end
        if entry.phase == "blink" then
            if not is_valid_target(entry.target) then
                state.completed = true
                stop_combo()
                return true
            end
            local origin = Entity.GetAbsOrigin(me)
            local tpos = Entity.GetAbsOrigin(entry.target)
            local moved = dist_sq_2d(origin, entry.origin) >= math.min(48, entry.distance * 0.4)^2
            local cd_used = (extra.valid_ability(entry.dagger) and Ability.GetCooldown(entry.dagger) > (entry.cd_before or 0) + 0.05)
                or is_item_on_cooldown(me, BLINK_NAMES)
            if moved or (cd_used and dist_sq_2d(origin, tpos) <= 450^2) then
                entry.phase = "control"
                entry.until_at = now + 0.85 + NetChannel.GetAvgLatency() * 2
                entry.ctrl_pending = nil
                entry.ctrl_attempts = 0
                state.committed = true
                extra.event_log("Blink", "entry confirmed")
            elseif now >= entry.until_at then
                extra.notice("tc_blink_entry_failed")
                stop_combo()
                state.completed = true
                return true
            else
                return true
            end
        end
        if not is_valid_target(entry.target) then
            state.completed = true
            stop_combo()
            return true
        end
        if entry.phase == "control" or entry.phase == "hex" then
            local muted = NPC.HasState(me, Enum.ModifierState.MODIFIER_STATE_MUTED)
            local immune = is_magic_immune(entry.target)
            if muted or immune or now >= (entry.until_at or 0) then
                entry.ctrl_pending = nil
                entry.phase = "mine"
                entry.mine_until = now + 0.45 + NetChannel.GetAvgLatency() * 2
            else
                local cp = entry.ctrl_pending
                if cp then
                    local valid_cp = extra.valid_ability(cp.item)
                    local cd_started = (valid_cp and Ability.GetCooldown(cp.item) > (cp.cd or 0) + 0.01)
                        or is_item_on_cooldown(me, ITEM_NAMES[cp.id])
                    local debuff_hit = (cp.id == "Hex" and NPC.HasState(entry.target, Enum.ModifierState.MODIFIER_STATE_HEXED))
                        or (cp.id ~= "Hex" and get_root_remaining_time(entry.target) > 0)
                    if cd_started or debuff_hit then
                        if cp.id == "Hex" then
                            entry.hex_confirmed = true
                            state.done.Hex = true
                        else
                            entry.root_confirmed = true
                            state.done.tazer_root = true
                        end
                        entry.ctrl_pending = nil
                        entry.ctrl_confirmed_at = now
                        entry.ctrl_kind = cp.id
                        state.mine_center = nil
                        state.mine_positions = nil
                        state.mine_layout = nil
                        state.mine_pending = false
                        state.mines_failed = false
                        extra.event_log("Blink", "entry control confirmed: " .. cp.id)
                        entry.phase = "mine"
                        entry.mine_until = now + 0.75 + NetChannel.GetAvgLatency() * 2
                    elseif valid_cp and Ability.IsInAbilityPhase(cp.item) then
                        return true
                    elseif now < cp.until_at then
                        return true
                    else
                        entry.ctrl_pending = nil
                        entry.ctrl_attempts = (entry.ctrl_attempts or 0) + 1
                        if entry.ctrl_attempts < 3 then return true end
                        entry.phase = "mine"
                        entry.mine_until = now + 0.45 + NetChannel.GetAvgLatency() * 2
                    end
                elseif NPC.IsStunned(me) or NPC.IsChannellingAbility(me) then
                    return true
                else
                    local hex = ui.use_items:Get("Hex") and get_ready_item(me, ITEM_NAMES.Hex) or nil
                    local allow_root = ui.tazer_root:Get() or ui.abilities:Get("Gleipnir / Atos")
                    local gl = allow_root and get_ready_item(me, ITEM_NAMES.Gleipnir) or nil
                    local at = allow_root and get_ready_item(me, ITEM_NAMES["Rod of Atos"]) or nil
                    local chosen, chosen_id
                    if hex then
                        chosen, chosen_id = hex, "Hex"
                    elseif gl then
                        chosen, chosen_id = gl, "Gleipnir"
                    elseif at then
                        chosen, chosen_id = at, "Rod of Atos"
                    end
                    if chosen and (chosen_id == "Hex" or chosen_id == "Rod of Atos") then
                        if is_lotus_reflected(entry.target) then
                            if gl then
                                chosen, chosen_id = gl, "Gleipnir"
                            else
                                chosen = nil
                            end
                        elseif is_linkens_protected(entry.target) then
                            if try_break_linken(me, entry.target) or extra.is_linken_waiting(entry.target, now) then
                                if state.linken_pending and state.linken_pending.until_at then
                                    entry.until_at = math.max(entry.until_at or 0, state.linken_pending.until_at + 0.45)
                                end
                                return true
                            end
                            if is_linkens_protected(entry.target) then
                                if gl then
                                    chosen, chosen_id = gl, "Gleipnir"
                                else
                                    chosen = nil
                                end
                            end
                        end
                    end
                    if chosen then
                        local origin = Entity.GetAbsOrigin(me)
                        local tpos = Entity.GetAbsOrigin(entry.target)
                        local range = get_cast_range(me, chosen)
                        if range > 0 and dist_sq_2d(origin, tpos) > range * range then
                            extra.move(me, tpos)
                            pause_action(0.04)
                            return true
                        end
                        local cd_b = Ability.GetCooldown(chosen)
                        local turn = math.max(0, NPC.GetTimeToFacePosition(me, tpos))
                        if chosen_id == "Gleipnir" then
                            Ability.CastPosition(chosen, tpos, false, true, true, "tc_blink_root")
                        else
                            Ability.CastTarget(chosen, entry.target, false, true, true,
                                chosen_id == "Hex" and "tc_blink_hex" or "tc_blink_root")
                        end
                        extra.mark_order_busy(me, chosen, tpos, now)
                        entry.ctrl_pending = {
                            id = chosen_id,
                            item = chosen,
                            cd = cd_b,
                            until_at = now + turn + math.max(0.28, NetChannel.GetAvgLatency() * 2 + 0.14),
                        }
                        extra.event_log("Blink", "entry control cast: " .. chosen_id)
                        return true
                    end
                    entry.phase = "mine"
                    entry.mine_until = now + 0.45 + NetChannel.GetAvgLatency() * 2
                end
            end
        end
        if entry.phase == "mine" then
            extra.poll_mine_cast(me, now)
            local function save_pre_mines()
                if state.mines_planted > 0 then
                    entry.pre_mines = {}
                    for i = 1, state.mines_planted do
                        entry.pre_mines[i] = {
                            pos = state.planted_positions and state.planted_positions[i],
                            at = state.planted_at and state.planted_at[i] or now,
                        }
                    end
                end
            end
            if state.mines_planted >= 1 then
                save_pre_mines()
                entry.phase = "done"
                extra.event_log("Blink", "1 pre-jump mine confirmed")
                return false
            end
            if state.mine_pending then
                if now < (entry.mine_until or 0) then return true end
                state.mine_pending = false
                state.mine_pending_point = nil
                state.mine_positions = nil
                save_pre_mines()
                entry.phase = "done"
                return false
            end
            local mine = NPC.GetAbility(me, "techies_land_mines")
            local blast_ready = get_ready_ability(me, "techies_suicide", "Blast Off") ~= nil
            local s_rem, s_ok = get_stun_remaining_time(entry.target)
            local r_rem, r_ok = get_root_remaining_time(entry.target)
            local ctrl_rem = math.max(s_rem or 0, r_rem or 0)
            local ctrl_measured = (s_ok and (s_rem or 0) > 0) or (r_ok and (r_rem or 0) > 0)
            if entry.ctrl_confirmed_at then
                local elapsed = now - entry.ctrl_confirmed_at
                local active_ctrl = NPC.HasState(entry.target, Enum.ModifierState.MODIFIER_STATE_HEXED)
                    or NPC.HasState(entry.target, Enum.ModifierState.MODIFIER_STATE_ROOTED)
                    or NPC.IsStunned(entry.target)
                if (ctrl_rem <= 0 and elapsed < 0.40) or (not ctrl_measured and active_ctrl) then
                    local est = math.max(0, (entry.ctrl_kind == "Hex" and 2.5 or 1.8) - elapsed)
                    if est > ctrl_rem then ctrl_rem = est end
                end
            end
            local valid_mine_ab = ui.abilities:Get("Proximity Mines")
                and mine and Ability.GetLevel(mine) >= 1 and not Ability.IsHidden(mine)
                and (Ability.GetCurrentCharges(mine) or 0) >= 1
                and not NPC.IsSilenced(me) and not NPC.IsStunned(me)
                and NPC.GetMana(me) >= (Ability.GetManaCost(mine) or 0)
                and blast_ready
            local pre_cap = valid_mine_ab and math.min(1, extra.mine_goal(me, mine, entry.target)) or 0
            local min_ctrl = 0.55
            local can_pre_mine = valid_mine_ab
                and now < (entry.mine_until or 0)
                and state.mines_planted < pre_cap
                and ctrl_rem >= min_ctrl
            if can_pre_mine then
                state.target = entry.target
                if now >= extra.mine_ready_time() and not Ability.IsInAbilityPhase(mine)
                    and Ability.IsCastable(mine, NPC.GetMana(me)) then
                    local my_pos = Entity.GetAbsOrigin(me)
                    local tpos = Entity.GetAbsOrigin(entry.target)
                    local raw_cast_range = get_cast_range(me, mine)
                    extra.update_mine_blockers(me, tpos, now)
                    local vx, vy = get_target_velocity(entry.target)
                    local lx, ly = vx * 0.90, vy * 0.90
                    local ldist = math.sqrt(lx * lx + ly * ly)
                    if ldist > 130 then
                        local ls = 130 / ldist
                        lx, ly = lx * ls, ly * ls
                    end
                    local function try_cand(cand)
                        return dist_sq_2d(my_pos, cand) <= raw_cast_range * raw_cast_range
                            and extra.is_valid_mine_pos(cand, tpos)
                    end
                    local pre_pos
                    if ldist > 10 then
                        local c1 = make_ground_pos(tpos.x + lx, tpos.y + ly, tpos.z)
                        if try_cand(c1) then pre_pos = c1 end
                    end
                    if not pre_pos then
                        local c2 = make_ground_pos(tpos.x, tpos.y, tpos.z)
                        if try_cand(c2) then pre_pos = c2 end
                    end
                    if not pre_pos then
                        local ax, ay = tpos.x + lx, tpos.y + ly
                        for a = 0, 7 do
                            local ang = a * (math.pi / 4)
                            local c3 = make_ground_pos(ax + 65 * math.cos(ang), ay + 65 * math.sin(ang), tpos.z)
                            if try_cand(c3) then
                                pre_pos = c3
                                break
                            end
                        end
                    end
                    if pre_pos then
                        state.mine_positions = { pre_pos }
                        state.mine_center = tpos
                        extra.issue_mine(me, mine, pre_pos, 1, now)
                    elseif extra.plant_mine then
                        extra.plant_mine(me, entry.target)
                    end
                end
                if state.mine_pending or state.mines_planted >= pre_cap then return true end
                if now < (entry.mine_until or 0) then return true end
            end
            save_pre_mines()
            entry.phase = "done"
            return false
        end
        entry.phase = "done"
        return false
    end
    local target = is_testing and state.test_target
        or Input.GetNearestHeroToCursor(Entity.GetTeamNum(me), Enum.TeamType.TEAM_ENEMY)
    if not is_valid_target(target) then return true end
    local dagger = get_ready_item(me, BLINK_NAMES)
    if not dagger or NPC.IsStunned(me) or NPC.IsChannellingAbility(me)
        or NPC.HasState(me, Enum.ModifierState.MODIFIER_STATE_MUTED)
        or NPC.HasState(me, Enum.ModifierState.MODIFIER_STATE_ROOTED) then
        extra.notice("tc_blink_entry_wait")
        return true
    end
    local origin, aim = Entity.GetAbsOrigin(me), Entity.GetAbsOrigin(target)
    local distance = math.sqrt(dist_sq_2d(origin, aim))
    local range = extra.blink_range(me, dagger)
    if range <= 32 then
        extra.notice("tc_blink_entry_range")
        return true
    end
    if distance > range + 140 then
        extra.move(me, aim)
        pause_action(0.06)
        return true
    end
    local length = math.min(range - 16, distance > 160 and distance - 110 or distance)
    local dx, dy = aim.x - origin.x, aim.y - origin.y
    if distance < 64 then
        local offset = Entity.GetRotation(me):GetForward()
        length, distance, dx, dy = 100, 1, offset.x, offset.y
        length = math.min(length, range - 16)
    end
    local point = make_ground_pos(origin.x + dx * length / distance, origin.y + dy * length / distance, origin.z)
    state.blink_entry = {phase="blink", target=target, dagger=dagger, cd_before=Ability.GetCooldown(dagger),
        origin=origin, point=point, distance=length,
        until_at=now + 0.65 + NetChannel.GetAvgLatency() * 2}
    Ability.CastPosition(dagger, point, false, true, true, "tc_blink_entry")
    return true
end

local function has_trees_near(pos, r)
    if Trees and Trees.InRadius then
        local ok, tr = pcall(Trees.InRadius, pos, r, true)
        if ok and tr and #tr > 0 then return true end
    end
    if TempTrees and TempTrees.InRadius then
        local ok, ttr = pcall(TempTrees.InRadius, pos, r)
        if ok and ttr and #ttr > 0 then return true end
    end
    return false
end

local function is_tile_traversable(p)
    if not GridNav or not GridNav.IsTraversable then return true end
    local ok, trav = pcall(GridNav.IsTraversable, p, 1, 0x102)
    if ok then return trav end
    local ok2, trav2 = pcall(GridNav.IsTraversable, p)
    if ok2 then return trav2 end
    return true
end

local MIN_MINE_DIST_SQ = 355.0 * 355.0

local function update_mine_blockers(me, center, now)
    if state.mine_blockers_at and now>=state.mine_blockers_at and now-state.mine_blockers_at<0.15
        and dist_sq_2d(center,state.mine_blockers_center)<=64^2 then return end
    local positions = {}
    for _, mine in ipairs(NPCs.InRadius(center, 850, Entity.GetTeamNum(me), Enum.TeamType.TEAM_FRIEND)) do
        if NPC.GetUnitName(mine)=="npc_dota_techies_land_mine" and Entity.IsAlive(mine) then
            positions[#positions+1]=Entity.GetAbsOrigin(mine)
        end
    end
    state.mine_blockers, state.mine_blockers_at, state.mine_blockers_center = positions,now,center
end
extra.update_mine_blockers = update_mine_blockers

local function is_valid_mine_pos(p, center)
    if not p then return false end
    if center and math.abs(p.z - center.z) > 160 then return false end
    if not is_tile_traversable(p) then return false end
    if has_trees_near(p, 50) then return false end
    for _, rejected in ipairs(state.mine_rejected or {}) do
        local dx, dy = p.x - rejected.x, p.y - rejected.y
        if dx * dx + dy * dy < 32 * 32 then return false end
    end
    if state.mine_blockers then
        for _, mine in ipairs(state.mine_blockers) do
            if dist_sq_2d(p, mine) < MIN_MINE_DIST_SQ then return false end
        end
    end
    return true
end
extra.is_valid_mine_pos = is_valid_mine_pos


local function get_or_create_mine_positions(target)
    local wanted = extra.mine_goal(nil, nil, target)
    if wanted == 0 then state.mine_positions = nil; return nil end
    local remaining = math.max(0, wanted - state.mines_planted)
    local cur_target_pos = extra.position(target)

    if cur_target_pos and state.mine_center then
        if dist_sq_2d(cur_target_pos, state.mine_center) > 65.0 * 65.0 then
            state.mine_positions = nil
            state.mine_center = nil
        end
    end

    local now = GameRules.GetGameTime()
    local layout = state.mine_layout
    if layout and layout.wanted == wanted and layout.radius == ui.mine_ring:Get()
        and state.mine_positions and #state.mine_positions >= wanted and layout.planted ~= state.mines_planted then
        local valid = true
        for i = state.mines_planted + 1, wanted do
            local point = state.mine_positions[i]
            if not is_valid_mine_pos(point, cur_target_pos or state.mine_center) then valid = false; break end
            for j = 1, i - 1 do
                local previous = j <= state.mines_planted and state.planted_positions[j] or state.mine_positions[j]
                if previous and dist_sq_2d(point, previous) < MIN_MINE_DIST_SQ then valid = false; break end
            end
            if not valid then break end
        end
        if valid then layout.planted = state.mines_planted end
    end
    if layout and (layout.wanted ~= wanted or layout.radius ~= ui.mine_ring:Get()
        or layout.planted ~= state.mines_planted) then
        state.mine_positions = nil
        layout = nil
    end
    if state.mine_positions and #state.mine_positions >= wanted then
        return state.mine_positions
    end
    if state.mine_positions and layout and now < layout.until_at then return state.mine_positions end
    local raw_mine = NPC.GetAbility(Heroes.GetLocal(), "techies_land_mines")
    if not raw_mine or Ability.GetLevel(raw_mine) < 1 then return nil end
    state.mine_layout = {wanted=wanted,radius=ui.mine_ring:Get(),planted=state.mines_planted,until_at=now+0.12}

    local c = cur_target_pos or state.aim_pos or state.mine_center
    if not c then return nil end

    local function store(points)
        local result = {}
        for i = 1, state.mines_planted do result[i] = state.planted_positions[i] end
        for _, point in ipairs(points) do result[#result + 1] = point end
        state.mine_positions = result
        state.mine_center = c
        return result
    end
    if remaining == 0 then return store({}) end

    local base_ang = 0
    local me = Heroes.GetLocal()
    if me then
        local my_pos = Entity.GetAbsOrigin(me)
        local dx = my_pos.x - c.x
        local dy = my_pos.y - c.y
        if dx * dx + dy * dy > 25 then
            base_ang = math.atan(dy, dx)
        end
    end

    local function is_valid_cand(p)
        if not is_valid_mine_pos(p, c) then return false end
        if state.planted_positions then
            for _, prev in ipairs(state.planted_positions) do
                if dist_sq_2d(p, prev) < MIN_MINE_DIST_SQ then
                    return false
                end
            end
        end
        return true
    end

    local R = ui.mine_ring:Get()
    if remaining == 4 then
        local radius = math.max(R, math.max(254, math.ceil(math.sqrt(MIN_MINE_DIST_SQ / 2))))
        local wider = math.min(radius + 24, math.max(radius, extra.fountain_point and 430 or 285))
        local sq_rots = {0, 1, -1, 2, -2, 3, -3, 4, -4, 5, -5, 6, -6, 7, -7, 8}
        local sq_offsets = { 0, math.pi / 2, -math.pi / 2, math.pi }
        for _, r in ipairs({radius, wider}) do
            for _, rot in ipairs(sq_rots) do
                local points = {}
                local base = base_ang + rot * math.pi / 32
                for _, off in ipairs(sq_offsets) do
                    local angle = base + off
                    local point = make_ground_pos(c.x + r * math.cos(angle), c.y + r * math.sin(angle), c.z)
                    if not is_valid_cand(point) then break end
                    points[#points + 1] = point
                end
                if #points == 4 then return store(points) end
            end
            if wider == radius then break end
        end
        local side, axial = 180, 312
        local rh_rots = {0, 1, -1, 2, -2, 3, -3, 4, -4, 5, -5, 6, -6, 7, -7, 8}
        local rh_spec = { {0, axial}, {math.pi / 2, side}, {-math.pi / 2, side}, {math.pi, axial} }
        for _, rot in ipairs(rh_rots) do
            local points = {}
            local base = base_ang + rot * math.pi / 16
            for _, spec in ipairs(rh_spec) do
                local angle = base + spec[1]
                local point = make_ground_pos(c.x + spec[2] * math.cos(angle), c.y + spec[2] * math.sin(angle), c.z)
                if not is_valid_cand(point) then break end
                points[#points + 1] = point
            end
            if #points == 4 then return store(points) end
        end
    end

    if remaining == 1 and state.mines_planted == 0 then
        local center_p = make_ground_pos(c.x, c.y, c.z)
        if is_valid_cand(center_p) then return store({ center_p }) end
        for a = 0, 7 do
            local ang = base_ang + a * (math.pi / 4)
            local tight_p = make_ground_pos(c.x + 65 * math.cos(ang), c.y + 65 * math.sin(ang), c.z)
            if is_valid_cand(tight_p) then return store({ tight_p }) end
        end
    end

    local tri_r = remaining >= 3 and math.max(R, 212) or R
    local a_step = 2.094395
    local test_rotations = {
        0,
        0.2618, -0.2618,
        0.5236, -0.5236,
        0.7854, -0.7854,
        1.0472, -1.0472,
        1.3090, -1.3090,
        1.5708, -1.5708,
        1.8326, -1.8326,
        2.0944
    }

    for _, rot in ipairs(test_rotations) do
        local a1 = base_ang + rot
        local p1 = make_ground_pos(c.x + tri_r * math.cos(a1), c.y + tri_r * math.sin(a1), c.z)
        if is_valid_cand(p1) then
            if remaining == 1 then
                return store({ p1 })
            end
            local a2 = a1 + a_step
            local p2 = make_ground_pos(c.x + tri_r * math.cos(a2), c.y + tri_r * math.sin(a2), c.z)
            if is_valid_cand(p2) then
                if remaining == 2 then
                    return store({ p1, p2 })
                end
                local a3 = a1 - a_step
                local p3 = make_ground_pos(c.x + tri_r * math.cos(a3), c.y + tri_r * math.sin(a3), c.z)
                if is_valid_cand(p3) then
                    return store({ p1, p2, p3 })
                end
            end
        end
    end

    local radii = extra.fountain_point and { 0, 212, 250, 290, 330, 380, 440 } or { 0, 212, 245, 280, 320, 360 }
    local num_angles = 16
    local candidates = {}

    for _, r in ipairs(radii) do
        if r == 0 then
            local cp = make_ground_pos(c.x, c.y, c.z)
            if is_valid_cand(cp) then
                table.insert(candidates, cp)
            end
        else
            for i = 0, num_angles - 1 do
                local ang = base_ang + i * (6.283185 / num_angles)
                local cp = make_ground_pos(c.x + r * math.cos(ang), c.y + r * math.sin(ang), c.z)
                if is_valid_cand(cp) then
                    table.insert(candidates, cp)
                end
            end
        end
    end

    local n = #candidates
    if remaining == 1 and n > 0 then
        return store({ candidates[1] })
    end
    local costs, compatible = {}, {}
    for i = 1, n do
        costs[i] = dist_sq_2d(candidates[i], c)
        local row = {}
        compatible[i] = row
        for j = i+1, n do row[j] = dist_sq_2d(candidates[i], candidates[j]) >= MIN_MINE_DIST_SQ end
    end
    if remaining == 2 then
        local pair, score = nil, math.huge
        for i = 1, n do
            for j = i + 1, n do
                if compatible[i][j] then
                    local candidate_score = costs[i] + costs[j]
                    if candidate_score < score then pair, score = { candidates[i], candidates[j] }, candidate_score end
                end
            end
        end
        if pair then return store(pair) end
        if n > 0 then return store({ candidates[1] }) end
    end
    if remaining == 4 and n >= 4 then
        local best_set4, best_score4, ops = nil, math.huge, 0
        for i = 1, n - 3 do
            if ops > 8000 then break end
            local d1 = costs[i]
            if d1 < best_score4 then
                for j = i + 1, n - 2 do
                    if ops > 8000 then break end
                    local d12 = d1 + costs[j]
                    if d12 < best_score4 and compatible[i][j] then
                        for k = j + 1, n - 1 do
                            if ops > 8000 then break end
                            local d123 = d12 + costs[k]
                            if d123 < best_score4 and compatible[i][k] and compatible[j][k] then
                                for l = k + 1, n do
                                    ops = ops + 1
                                    local score = d123 + costs[l]
                                    if score < best_score4 and compatible[i][l] and compatible[j][l] and compatible[k][l] then
                                        best_score4 = score
                                        best_set4 = { candidates[i], candidates[j], candidates[k], candidates[l] }
                                    end
                                    if ops > 8000 then break end
                                end
                            end
                        end
                    end
                end
            end
        end
        if best_set4 then
            if me then
                local hero_pos = Entity.GetAbsOrigin(me)
                if hero_pos then
                    table.sort(best_set4, function(a, b) return dist_sq_2d(hero_pos, a) < dist_sq_2d(hero_pos, b) end)
                end
            end
            return store(best_set4)
        end
    end

    local best_set = nil
    local best_score = 99999999

    for i = 1, n do
        local cp1 = candidates[i]
        local d1 = costs[i]
        if d1 < best_score then
            for j = i + 1, n do
                local cp2 = candidates[j]
                local d12 = d1 + costs[j]
                if d12 < best_score and compatible[i][j] then
                    for k = j + 1, n do
                        local cp3 = candidates[k]
                        local score = d12 + costs[k]
                        if score < best_score then
                            if compatible[i][k] and compatible[j][k] then
                                best_score = score
                                best_set = { cp1, cp2, cp3 }
                            end
                        end
                    end
                end
            end
        end
    end

    if best_set then
        return store(best_set)
    end

    for i = 1, n do
        for j = i + 1, n do
            if compatible[i][j] then
                return store({ candidates[i], candidates[j] })
            end
        end
    end

    if n > 0 then return store({ candidates[1] }) end
    return store({})
end

local function find_fallback_mine_pos(me, target, next_idx, raw_cast_range, hero_pos_override)
    local my_pos = hero_pos_override or Entity.GetAbsOrigin(me)
    if not my_pos then return nil end

    local tp = extra.position(target) or state.mine_center or my_pos
    local max_hero_dist = raw_cast_range
    local max_hero_dist_sq = max_hero_dist * max_hero_dist
    local max_target_dist = extra.fountain_point and 470 or 420

    local positions = state.mine_positions or {}
    local now = GameRules.GetGameTime()
    local failed = state.mine_fallback_failure
    if failed and now < failed.until_at and failed.positions == positions and failed.index == next_idx
        and failed.range == raw_cast_range and failed.planted == #state.planted_positions
        and (failed.x - my_pos.x)^2 + (failed.y - my_pos.y)^2 <= 24^2
        and (failed.tx - tp.x)^2 + (failed.ty - tp.y)^2 <= 24^2 and failed.tz == tp.z then return nil end

    local function is_pos_valid_with_others(cp)
        if state.planted_positions then
            for _, prev in ipairs(state.planted_positions) do
                if dist_sq_2d(cp, prev) < MIN_MINE_DIST_SQ then
                    return false
                end
            end
        end
        for i = 1, next_idx - 1 do
            local other = positions[i]
            if other and dist_sq_2d(cp, other) < MIN_MINE_DIST_SQ then
                return false
            end
        end
        return true
    end

    local preferred = positions[next_idx] or state.mine_retry_point or tp
    if preferred then
        local best, best_score = nil, math.huge
        for x = -96, 96, 32 do
            for y = -96, 96, 32 do
                local cp = make_ground_pos(preferred.x + x, preferred.y + y, tp.z)
                if dist_sq_2d(cp, my_pos) <= max_hero_dist_sq
                    and dist_sq_2d(cp, tp) <= max_target_dist^2
                    and is_pos_valid_with_others(cp) and is_valid_mine_pos(cp, tp) then
                    local score = dist_sq_2d(cp, preferred)
                    if score < best_score then best, best_score = cp, score end
                end
            end
        end
        if best then return best end
    end

    local base_ang = 0
    local dx = my_pos.x - tp.x
    local dy = my_pos.y - tp.y
    if dx * dx + dy * dy > 25 then
        base_ang = math.atan(dy, dx)
    end

    local radii = extra.fountain_point and { 0, 80, 150, 220, 280, 340, 390, 450 } or { 0, 80, 150, 220, 280, 340, 390 }
    local num_angles = 24
    local best_all = nil
    local best_all_score = 99999999

    for _, r in ipairs(radii) do
        local n_pts = (r == 0) and 1 or num_angles
        for a = 0, n_pts - 1 do
            local ang = base_ang + a * (6.2831853 / num_angles)
            local cp = (r == 0) and make_ground_pos(tp.x, tp.y, tp.z)
                or make_ground_pos(tp.x + r * math.cos(ang), tp.y + r * math.sin(ang), tp.z)

            if dist_sq_2d(cp, my_pos) <= max_hero_dist_sq
                and (r == 0 or dist_sq_2d(cp, tp) <= max_target_dist^2)
                and is_pos_valid_with_others(cp)
                and is_valid_mine_pos(cp, tp) then
                local score = dist_sq_2d(cp, tp)
                if score < best_all_score then
                    best_all_score = score
                    best_all = cp
                end
            end
        end
        if best_all then return best_all end
    end

    state.mine_fallback_failure = {until_at=now+0.08,positions=positions,index=next_idx,range=raw_cast_range,
        planted=#state.planted_positions,x=my_pos.x,y=my_pos.y,z=my_pos.z,tx=tp.x,ty=tp.y,tz=tp.z}
    return nil
end

function extra.poll_mine_cast(me, now)
    if not state.mine_pending then return end
    if state.mine_deferred_by_hex and not state.hex_pending then
        state.mine_deferred_by_hex=nil
        state.mine_pending=false
        state.mine_pending_point=nil
        state.mine_order_at=nil
        extra.event_log("Mines","deferred placement can resume after Hex")
        return
    end
    local mine = NPC.GetAbility(me, "techies_land_mines")
    local charges = mine and Ability.GetCurrentCharges(mine)
    local index, point = state.mine_pending_idx, state.mine_pending_point
    if charges and charges < state.mine_charges_before then
        state.mines_planted = index
        state.planted_positions[index] = point
        state.planted_at[index] = now
        state.mine_blockers_at = nil
        state.smart_mine_cache = nil
        if state.mine_positions then state.mine_positions[index] = point end
        state.mine_pending = false
        state.mine_pending_point = nil
        state.mine_retry_point = nil
        state.last_mine_cast_at = now
        local cooldown = extra.mine_cooldown(mine)
        local remaining = Ability.GetCooldown(mine)
        local sent_at = state.mine_order_at or state.mine_issued_at or now
        if extra.finite(remaining) and remaining > 0 and remaining < 1 then
            state.mine_ready_at = now + remaining
        else
            -- The API can expose charge recovery here. Estimate cast completion
            -- while letting IsCastable check the live cooldown before casting.
            local latency = math.max(0, NetChannel.GetAvgLatency())
            local est_cast = math.max(sent_at, now - latency * 2)
            state.mine_ready_at = math.max(now, est_cast + Ability.GetCastPoint(mine) + cooldown)
        end
        state.fountain_mine_failures = nil
        extra.event_log("Mines", string.format("#%d CONFIRMED charges %d -> %d after %.3fs; next earliest in %.3fs", index,
            state.mine_charges_before, charges, now - sent_at, extra.mine_ready_time() - now))
    elseif not mine or now >= state.mine_pending_until then
        if mine and Ability.IsInAbilityPhase(mine) and now < (state.mine_issued_at or now) + 2 then
            local cast_at = Ability.GetCastStartTime(mine)
            state.mine_pending_until = math.min((state.mine_issued_at or now) + 2,
                math.max(now + 0.05, (extra.finite(cast_at) and cast_at or now) + NetChannel.GetAvgLatency() * 2 + 0.15))
            return
        end
        state.mine_pending = false
        state.mine_pending_point = nil
        if point then
            state.mine_rejected = state.mine_rejected or {}
            state.mine_rejected[#state.mine_rejected + 1] = point
            state.mine_retry_point = point
        end
        state.mine_positions = nil
        state.mine_layout = nil
        state.mine_fallback_failure = nil
        state.legit_points[index] = nil
        state.mine_blockers_at = nil
        if extra.fountain_point then
            state.fountain_mine_failures = (state.fountain_mine_failures or 0) + 1
            if state.fountain_mine_failures >= 2 then
                state.mines_failed = true
                extra.event_log("Mines", string.format("#%d failed twice; proceeding to Blink", index))
                return
            end
        end
        extra.event_log("Mines", string.format("#%d NOT CONFIRMED after %.3fs, dispatched=%s; selecting another position",
            index, now - (state.mine_issued_at or now), tostring(state.mine_order_at ~= nil)))
    end
end

function extra.issue_mine(me, ability, point, index, now)
    local q = NPC.HasModifier(me, "modifier_techies_suicide_leap") and false or extra.next_order_queue(now)
    local queued_wait = q and math.max(0, (state.order_busy_until or now) - now) or 0
    state.mine_pending = true
    state.mine_pending_idx = index
    state.mine_pending_point = Vector(point.x, point.y, point.z)
    state.mine_charges_before = Ability.GetCurrentCharges(ability)
    state.mine_issued_at = now
    state.mine_order_at = nil
    state.mine_pending_until = now + queued_wait + math.max(0.26, NPC.GetTimeToFacePosition(me, point)
        + Ability.GetCastPoint(ability) + NetChannel.GetAvgLatency() * 2 + 0.12)
    state.last_mine_cast_at = now
    state.committed = true
    state.mine_positions[index] = point
    extra.event_log("Mines", string.format("#%d ISSUE pos=(%.1f,%.1f,%.1f) charges=%d", index,
        point.x, point.y, point.z, state.mine_charges_before))
    Ability.CastPosition(ability, point, q, true, true, "tc_mine")
    extra.mark_order_busy(me, ability, point, now)
    return true
end

function extra.mine_order_timeout(me, ability, point)
    local tick=GlobalVars.GetIntervalPerTick()
    return math.max(0.23, NPC.GetTimeToFacePosition(me,point)+Ability.GetCastPoint(ability)
        +NetChannel.GetAvgLatency()*2+2*tick)
end

local function plant_mine(me, target)
    if not ui.abilities:Get("Proximity Mines") or state.mines_failed then return false end
    local mine_ab = NPC.GetAbility(me, "techies_land_mines")
    if not mine_ab or Ability.GetLevel(mine_ab) < 1 or Ability.IsHidden(mine_ab) then return false end

    local now = GameRules.GetGameTime()

    extra.poll_mine_cast(me, now)
    if state.mine_pending then return false end

    local target_mines = extra.mine_goal(me, mine_ab, target)
    if state.mines_planted >= target_mines then return false end
    if now < extra.mine_ready_time() then return false end
    local charges = Ability.GetCurrentCharges(mine_ab)

    local my_pos = Entity.GetAbsOrigin(me)
    local raw_cast_range = get_cast_range(me, mine_ab)
    local in_leap = NPC.HasModifier(me, "modifier_techies_suicide_leap")
    if in_leap then
        local landing = state.aim_pos or state.manual_blast_pos
        local near_limit = ui.mine_near_auto:Get()
            and (raw_cast_range + math.max(ui.mine_ring:Get(), 260) + 15)
            or ui.mine_near:Get()
        if landing and dist_sq_2d(my_pos, landing) > near_limit * near_limit then return false end
    end
    local mana = NPC.GetMana(me)
    if mana < Ability.GetManaCost(mine_ab) then return false end
    if NPC.IsStunned(me) or NPC.IsSilenced(me) or NPC.IsChannellingAbility(me)
        or Ability.IsInAbilityPhase(mine_ab) or not Ability.IsCastable(mine_ab, mana) then return false end
    if in_leap and extra.next_order_queue(now) then return false end

    local center = extra.position(target) or state.mine_center or my_pos
    update_mine_blockers(me, center, now)
    local positions = get_or_create_mine_positions(target)
    if not positions then return false end
    local next_idx = state.mines_planted + 1
    if ui.legit:Get() then
        if state.legit_index ~= next_idx then
            state.legit_index = next_idx
            state.legit_wait = now + math.random() * ui.legit_pause:Get() / 1000
        end
        if now < (state.legit_wait or 0) then return false end
    end
    if next_idx > target_mines then return false end

    local cast_range = raw_cast_range

    if in_leap then
        local best, best_d = nil, math.huge
        for i = next_idx, #positions do
            local point = positions[i]
            local d = dist_sq_2d(my_pos, point)
            if d <= cast_range^2 and is_valid_mine_pos(point, state.mine_center) and d < best_d then
                best, best_d = i, d
            end
        end
        if best then positions[next_idx], positions[best] = positions[best], positions[next_idx] end
    else
        local best, turn = nil, math.huge
        for i = next_idx, #positions do
            local point = positions[i]
            if dist_sq_2d(my_pos, point) <= cast_range^2 and is_valid_mine_pos(point, state.mine_center) then
                local time = NPC.GetTimeToFacePosition(me, point)
                if time < turn then best, turn = i, time end
            end
        end
        if best then positions[next_idx], positions[best] = positions[best], positions[next_idx] end
    end
    local p = positions[next_idx]
    if not p then
        p = find_fallback_mine_pos(me, target, next_idx, raw_cast_range)
        if not p then return false end
        if positions then positions[next_idx] = p end
    end

    if ui.legit:Get() and ui.legit_jitter:Get() > 0 then
        local cached = state.legit_points[next_idx]
        if cached and dist_sq_2d(cached.base, p) < 1 then
            p = cached.point
        else
            local base = p
            for attempt = 1, 12 do
                local angle = math.random() * math.pi * 2
                local radius = math.random() * ui.legit_jitter:Get()
                local candidate = make_ground_pos(base.x + math.cos(angle) * radius, base.y + math.sin(angle) * radius, base.z)
                local valid = is_valid_mine_pos(candidate, state.mine_center)
                    and dist_sq_2d(candidate, my_pos) <= cast_range^2
                for _, previous in ipairs(state.planted_positions) do
                    if dist_sq_2d(candidate, previous) < MIN_MINE_DIST_SQ then valid = false; break end
                end
                for i = next_idx + 1, math.min(#positions, extra.mine_count()) do
                    if dist_sq_2d(candidate, positions[i]) < MIN_MINE_DIST_SQ then valid = false; break end
                end
                if valid then p = candidate; break end
            end
            state.legit_points[next_idx] = { base = base, point = p }
        end
    end
    local dx = p.x - my_pos.x
    local dy = p.y - my_pos.y
    local dist_sq = dx * dx + dy * dy

    local tp = extra.position(target)

    local needs_recalc = false
    local recalc_reason = nil
    if dist_sq > cast_range * cast_range then
        needs_recalc = true
        recalc_reason = "out of cast range"
    elseif not is_valid_mine_pos(p, tp or state.mine_center) then
        needs_recalc = true
        recalc_reason = "blocked or rejected position"
    elseif tp and dist_sq_2d(p, tp) > (extra.fountain_point and 470
        or math.max(380, ui.mine_ring:Get() + (ui.legit:Get() and ui.legit_jitter:Get() or 0)))^2 then
        needs_recalc = true
        recalc_reason = "target moved too far from mine pos"
    else
        for i = 1, next_idx - 1 do
            local prev_p = positions and positions[i]
            if prev_p and dist_sq_2d(p, prev_p) < MIN_MINE_DIST_SQ then
                needs_recalc = true
                recalc_reason = "too close to planted mine"
                break
            end
        end
    end

    if not needs_recalc then
        if ui.debug:Get() and Log and Log.Write then
            local leap_str = ""
            if state.leap_start and state.leap_start > 0 then
                local el = now - state.leap_start
                leap_str = string.format(" [Leap +%.3fs, rem %.3fs]", el, math.max(0, state.land_at - now))
            end
            extra.log(string.format("[Techies Mines] #%d pos=(%.1f, %.1f) dist=%.1f range=%.1f charges=%d%s",
                next_idx, p.x, p.y, math.sqrt(dist_sq), cast_range, charges, leap_str))
        end
        return extra.issue_mine(me, mine_ab, p, next_idx, now)
    end

    if recalc_reason == "out of cast range" and is_valid_mine_pos(p, tp or state.mine_center) then
        if in_leap then
            local landing = state.aim_pos or state.manual_blast_pos or tp
            if landing and dist_sq_2d(landing, p) <= (raw_cast_range - 8)^2 then
                return false
            end
        end
    end

    local new_p = find_fallback_mine_pos(me, target, next_idx, raw_cast_range)
    if new_p then
        if positions then positions[next_idx] = new_p end
        p = new_p
        local n_dx, n_dy = p.x - my_pos.x, p.y - my_pos.y
        local n_dist_sq = n_dx * n_dx + n_dy * n_dy

        if ui.debug:Get() and Log and Log.Write then
            extra.log(string.format("[Techies Mines] #%d pos=(%.1f, %.1f) dist=%.1f range=%.1f charges=%d [recalculated: %s]",
                next_idx, p.x, p.y, math.sqrt(n_dist_sq), cast_range, charges, recalc_reason or "out of range"))
        end
        return extra.issue_mine(me, mine_ab, p, next_idx, now)
    else
        if not in_leap and recalc_reason == "out of cast range"
            and is_valid_mine_pos(p, tp or state.mine_center)
            and dist_sq_2d(my_pos, p) <= (raw_cast_range + 220)^2 then
            extra.move(me, p)
            pause_action(0.04)
            return false
        end
        return false
    end

    return false
end
extra.plant_mine = plant_mine

function extra.continue_mines(me, target, now)
    if state.mines_planted <= 0 or state.mines_planted >= extra.mine_goal(me, nil, target) or state.mines_failed then return false end
    if state.mine_timeout > 0 and now >= state.mine_timeout then return false end
    return plant_mine(me, target)
end

local function cast_tazer(me, opening_ability)
    if NPC.HasModifier(me, "modifier_techies_reactive_tazer") then
        state.done.tazer = true
        state.tazer_confirmed = true
        return false
    end
    local now = GameRules.GetGameTime()
    if state.done.tazer then
        if not state.tazer_confirmed and not state.done.detonate
            and state.tazer_cast_at and (now - state.tazer_cast_at > 0.30)
            and (state.tazer_attempts or 0) < 3 then
            state.done.tazer = nil
        else
            return false
        end
    end
    local tazer_ab = opening_ability or get_ready_ability(me, "techies_reactive_tazer", "Reactive Tazer")
    if not tazer_ab then return false end
    local beh = Ability.GetBehavior(tazer_ab)
    if (beh & Enum.AbilityBehavior.DOTA_ABILITY_BEHAVIOR_UNIT_TARGET) ~= 0 then
        Ability.CastTarget(tazer_ab, me, false, true, true, "tc_tazer")
    else
        Ability.CastNoTarget(tazer_ab, false, true, true, "tc_tazer")
    end
    state.committed = true
    state.done.tazer = true
    state.tazer_cast_at = now
    state.tazer_attempts = (state.tazer_attempts or 0) + 1
    state.tazer_confirmed = NPC.HasModifier(me, "modifier_techies_reactive_tazer")
    return true
end

function extra.should_hold_slow_cast(me, target, now, mines_busy)
    if mines_busy then return true end
    if not is_valid_target(target) or is_magic_immune(target) then return false end
    if state.hex_pending then return true end
    if state.item_cast_at and state.item_cast_at.Hex and (now - state.item_cast_at.Hex < 0.30) then
        return true
    end
    if state.root_pending or (state.root_cast_at and (now - state.root_cast_at < 0.15)) then
        return true
    end
    local my_pos = Entity.GetAbsOrigin(me)
    local target_pos = Entity.GetAbsOrigin(target)
    local stun_rem = get_stun_remaining_time(target)
    if not state.done.Hex and extra.combat_item_enabled("Hex")
        and not is_lotus_reflected(target)
        and (not is_linkens_protected(target) or extra.is_linken_waiting(target, now)) then
        local hex = get_ready_item(me, ITEM_NAMES.Hex)
        local hex_r = hex and (get_cast_range(me, hex) + ((ui.mode:Get() == 0 and NPC.HasModifier(me, "modifier_techies_suicide_leap")) and 320 or 0)) or 0
        if hex and dist_sq_2d(my_pos, target_pos) <= hex_r * hex_r
            and (ui.mode:Get() == 0 or stun_rem <= 1.6) then
            return true
        end
    end
    if not state.done.tazer_root and extra.tazer_root_enabled() then
        local tazer_ok = ui.mode:Get() == 0 or state.tazer_confirmed or state.done.tazer
            or NPC.HasModifier(me, "modifier_techies_reactive_tazer")
            or get_ready_ability(me, "techies_reactive_tazer", "Reactive Tazer") == nil
        if tazer_ok then
            local gleipnir = get_ready_item(me, ITEM_NAMES.Gleipnir)
            local atos = (not gleipnir and (not is_linkens_protected(target) or extra.is_linken_waiting(target, now)))
                and get_ready_item(me, ITEM_NAMES["Rod of Atos"]) or nil
            local root_item = gleipnir or atos
            if root_item and dist_sq_2d(my_pos, target_pos) <= get_cast_range(me, root_item)^2
                and stun_rem <= 1.6 and get_root_remaining_time(target) <= 0.35 then
                return true
            end
        end
    end
    return false
end

function extra.try_tazer_root(me, target, now, immediate, allow_without_tazer, no_queue)
    if not extra.tazer_root_enabled() then return false end
    if state.root_pending then return false end
    if NPC.HasModifier(me, "modifier_techies_reactive_tazer") then
        state.tazer_confirmed = true
    elseif state.done.tazer and not state.tazer_confirmed and not state.done.detonate
        and state.tazer_cast_at and (now - state.tazer_cast_at > 0.25) then
        local tazer_check = NPC.GetAbility(me, "techies_reactive_tazer")
        if tazer_check and Ability.GetCooldown(tazer_check) > 0 then
            state.tazer_confirmed = true
        end
    end
    if state.done.tazer_root and state.root_cast_at and (now - state.root_cast_at > 0.35)
        and (state.root_attempts or 0) < 2 and extra.valid_ability(state.root_item)
        and Ability.GetCooldown(state.root_item) == 0 and not Ability.IsInAbilityPhase(state.root_item) then
        state.done.tazer_root = nil
        state.root_cast_at = nil
    end
    if state.done.tazer_root or not is_valid_target(target) or is_magic_immune(target) then return false end
    if not allow_without_tazer then
        local tazer_active = state.done.tazer or state.tazer_confirmed or state.done.detonate
            or NPC.HasModifier(me, "modifier_techies_reactive_tazer")
        if not tazer_active and get_ready_ability(me, "techies_reactive_tazer", "Reactive Tazer") ~= nil then
            return false
        end
    end
    if NPC.IsStunned(me) or NPC.IsChannellingAbility(me)
        or NPC.HasState(me, Enum.ModifierState.MODIFIER_STATE_MUTED) then return false end

    local point = Entity.GetAbsOrigin(target)
    local distance_sq = dist_sq_2d(Entity.GetAbsOrigin(me), point)
    local dist = math.sqrt(distance_sq)
    local chain_window = dist / 1900 + 0.12 + NetChannel.GetAvgLatency()
    local hex_in_flight = state.item_cast_at and state.item_cast_at.Hex
        and (now - state.item_cast_at.Hex < 0.35 + NetChannel.GetAvgLatency() * 2)
    if hex_in_flight then return false end

    local stun_rem = get_stun_remaining_time(target)
    local root_rem = get_root_remaining_time(target)

    if immediate then
        local hexed = NPC.HasState(target, Enum.ModifierState.MODIFIER_STATE_HEXED)
        if (hexed and stun_rem > chain_window) or root_rem > chain_window then return false end
    else
        if not state.use_custom and not state.done.Hex and extra.combat_item_enabled("Hex")
            and not is_lotus_reflected(target)
            and (not is_linkens_protected(target) or extra.is_linken_waiting(target, now)) then
            local hex = get_ready_item(me, ITEM_NAMES.Hex)
            if hex and distance_sq <= (get_cast_range(me, hex) + 120)^2 then return false end
        end
        local blast_ab = NPC.GetAbility(me, "techies_suicide")
        local pre_leap = (state.step == 1 or state.step == 2)
            or (state.point_run and (state.point_run.phase == "entry" or state.point_run.phase == "jump"))
            or (blast_ab and Ability.IsInAbilityPhase(blast_ab))
        local in_leap = NPC.HasModifier(me, "modifier_techies_suicide_leap")
        if pre_leap or (ui.mode:Get() ~= 0 and in_leap) then return false end
        local awaiting_stun = state.did_leap and state.landed_at and (now - state.landed_at < 0.25) and stun_rem == 0
        if awaiting_stun or stun_rem > chain_window or root_rem > chain_window then return false end
    end

    local gleipnir = get_ready_item(me, ITEM_NAMES.Gleipnir)
    local cast_ground = gleipnir and distance_sq <= get_cast_range(me, gleipnir)^2
    local item = cast_ground and gleipnir
    if not item and not is_lotus_reflected(target) and not is_linkens_protected(target) and not extra.is_linken_waiting(target, now) then
        local atos = get_ready_item(me, ITEM_NAMES["Rod of Atos"])
        if atos and distance_sq <= get_cast_range(me, atos)^2 then item = atos end
    end
    if not item then return false end

    local cd_before = Ability.GetCooldown(item)
    local q = (no_queue or NPC.HasModifier(me, "modifier_techies_suicide_leap")) and false or extra.next_order_queue(now)
    if cast_ground then
        Ability.CastPosition(item, point, q, true, true, "tc_tazer_gleipnir")
    else
        Ability.CastTarget(item, target, q, true, true, "tc_tazer_atos")
    end
    extra.mark_order_busy(me, item, point, now)
    state.done.tazer_root = true
    state.root_cast_at = now
    state.root_item = item
    state.root_attempts = (state.root_attempts or 0) + 1
    state.committed = true
    extra.event_log("Tazer", "root order: " .. Ability.GetName(item))
    return true, item, cd_before
end

function extra.aggressive_root(me, target, now)
    if ui.mode:Get() ~= 0 then return false end
    local pending = state.root_pending
    if pending then
        local valid = extra.valid_ability(pending.item)
        local observed = (valid and Ability.GetCooldown(pending.item) > pending.cooldown + 0.01)
            or is_item_on_cooldown(me, ITEM_NAMES.Gleipnir)
            or is_item_on_cooldown(me, ITEM_NAMES["Rod of Atos"])
            or (is_valid_target(target) and get_root_remaining_time(target) > 0)
        if observed then
            state.done.tazer_root = true
            state.root_pending = nil
            extra.event_log("Root", "priority cast confirmed")
            return false
        end
        if valid and Ability.IsInAbilityPhase(pending.item) then return false end
        if now < pending.until_at then return false end
        state.root_pending = nil
        state.done.tazer_root = nil
        state.root_cast_at = nil
        state.root_retry_at = now + 0.12
        extra.event_log("Root", "priority cast not confirmed; attempt=" .. (state.root_attempts or 0))
        return false
    end
    if not extra.tazer_root_enabled() or state.done.tazer_root
        or (state.root_attempts or 0) >= 2 or now < (state.root_retry_at or 0) then return false end
    if not is_valid_target(target) or is_magic_immune(target) then return false end
    local in_leap = NPC.HasModifier(me, "modifier_techies_suicide_leap")
    if not state.did_leap and not in_leap then
        if state.step == 2 or (state.point_run and state.point_run.phase == "jump") then return false end
        local blast = NPC.GetAbility(me, "techies_suicide")
        if ui.abilities:Get("Blast Off") and blast and Ability.GetLevel(blast) > 0
            and not Ability.IsHidden(blast) and Ability.GetCooldown(blast) <= 0 then return false end
    end
    if NPC.IsStunned(me) or NPC.IsChannellingAbility(me)
        or NPC.HasState(me, Enum.ModifierState.MODIFIER_STATE_MUTED) then return false end
    if state.hex_pending then return false end
    local hex_in_flight = state.item_cast_at and state.item_cast_at.Hex
        and (now - state.item_cast_at.Hex < 0.35 + NetChannel.GetAvgLatency() * 2)
    if hex_in_flight then return false end
    local point = Entity.GetAbsOrigin(target)
    local origin = Entity.GetAbsOrigin(me)
    local distance_sq = dist_sq_2d(origin, point)
    if not state.done.Hex and extra.combat_item_enabled("Hex")
        and not is_lotus_reflected(target)
        and (not is_linkens_protected(target) or extra.is_linken_waiting(target, now)) then
        local hex = get_ready_item(me, ITEM_NAMES.Hex)
        if hex and distance_sq <= (get_cast_range(me, hex) + 120)^2 then return false end
    end
    local dist = math.sqrt(distance_sq)
    local chain_window = dist / 1900 + 0.12 + NetChannel.GetAvgLatency()
    if get_stun_remaining_time(target) > chain_window or get_root_remaining_time(target) > chain_window then
        return false
    end
    for _, name in ipairs({"techies_suicide","techies_land_mines","techies_sticky_bomb","techies_reactive_tazer","techies_mutually_assured_destruction","techies_focused_detonate"}) do
        local ability = NPC.GetAbility(me, name)
        if ability and Ability.IsInAbilityPhase(ability) then return false end
    end
    for _, names in pairs(ITEM_NAMES) do
        for _, name in ipairs(names) do
            local ability = NPC.GetItem(me, name)
            if ability and Ability.IsInAbilityPhase(ability) then return false end
        end
    end
    local gleipnir = get_ready_item(me, ITEM_NAMES.Gleipnir)
    local has_gleipnir = gleipnir and distance_sq <= get_cast_range(me, gleipnir)^2
    if not has_gleipnir then
        local atos = get_ready_item(me, ITEM_NAMES["Rod of Atos"])
        if not atos or distance_sq > get_cast_range(me, atos)^2 then return false end
        if is_lotus_reflected(target) then return false end
        if is_linkens_protected(target) then
            try_break_linken(me, target)
            return false
        end
        if extra.is_linken_waiting(target, now) then return false end
    end
    local ok, item, cd_before = extra.try_tazer_root(me, target, now, true, true, true)
    if not ok then return false end
    local cast_wait = (not in_leap and NPC.GetTimeToFace(me, target) or 0) + Ability.GetCastPoint(item)
    state.root_pending = {
        item = item,
        cooldown = cd_before,
        until_at = now + cast_wait + math.max(0.55, NetChannel.GetAvgLatency() * 2 + 0.2),
    }
    extra.event_log("Root", "priority cast; attempt=" .. (state.root_attempts or 0) .. " in_leap=" .. tostring(in_leap))
    return true
end

function extra.update_tazer_entry(me, now, is_testing)
    local entry = state.tazer_entry
    local raw_tazer = NPC.GetAbility(me, "techies_reactive_tazer")
    if entry then
        if entry.confirmed or entry.failed then return false end
        if NPC.HasModifier(me, "modifier_techies_reactive_tazer")
            or (raw_tazer and Ability.GetCooldown(raw_tazer) > (entry.cooldown or 0) + 0.01) then
            entry.confirmed = true
            state.tazer_confirmed = true
            return false
        end
        if now < (entry.until_at or 0) then
            return true
        end
        local retry_tazer = get_ready_ability(me, "techies_reactive_tazer")
        if retry_tazer and (state.tazer_attempts or 0) < 2
            and not NPC.IsStunned(me) and not NPC.IsSilenced(me) and not NPC.IsChannellingAbility(me) then
            local cd_before = Ability.GetCooldown(retry_tazer)
            state.done.tazer = nil
            if cast_tazer(me, retry_tazer) then
                entry.cooldown = cd_before
                entry.sent_at = now
                entry.until_at = now + math.max(0.08, NetChannel.GetAvgLatency() + 0.05)
                extra.event_log("Tazer", "opening cast retried")
                return not entry.confirmed
            end
        end
        entry.failed = true
        state.done.tazer = nil
        state.tazer_confirmed = nil
        return false
    end
    if not ui.tazer_entry:Get() or not ui.abilities:Get("Reactive Tazer")
        or state.blink_entry then return false end
    local jump=NPC.GetAbility(me,"techies_suicide")
    if NPC.HasModifier(me,"modifier_techies_suicide_leap") or (jump and Ability.IsInAbilityPhase(jump)) then return false end
    if ui.cast_mode:Get()==2 or ui.blink_entry:Get() then
        local target=is_testing and state.test_target
            or Input.GetNearestHeroToCursor(Entity.GetTeamNum(me),Enum.TeamType.TEAM_ENEMY)
        if not is_valid_target(target) or dist_sq_2d(Entity.GetAbsOrigin(me),Entity.GetAbsOrigin(target))>2000^2 then
            return false
        end
    elseif not Input.GetWorldCursorPos() then
        return false
    end
    local cd_before = raw_tazer and Ability.GetCooldown(raw_tazer) or 0
    entry={confirmed=NPC.HasModifier(me,"modifier_techies_reactive_tazer"), cooldown=cd_before, sent_at=now}
    state.tazer_entry=entry
    if entry.confirmed or NPC.IsStunned(me) or NPC.IsSilenced(me) or NPC.IsChannellingAbility(me) then return false end
    local tazer=get_ready_ability(me,"techies_reactive_tazer")
    if not tazer then return false end
    cd_before = Ability.GetCooldown(tazer)
    if cast_tazer(me,tazer) then
        entry.cooldown=cd_before
        entry.confirmed=NPC.HasModifier(me,"modifier_techies_reactive_tazer")
        entry.until_at=now+math.max(0.08, NetChannel.GetAvgLatency()+0.05)
        extra.event_log("Tazer","opening cast sent immediately")
        return not entry.confirmed
    end
    return false
end

local function cast_bomb(me, target, allow_invulnerable)
    local now = GameRules.GetGameTime()
    if state.done.bomb then
        if state.bomb_cast_at and (now - state.bomb_cast_at > 0.35) and (state.bomb_attempts or 0) < 4 then
            local raw_b = NPC.GetAbility(me, "techies_sticky_bomb")
            if raw_b and Ability.GetCooldown(raw_b) == 0 and not Ability.IsInAbilityPhase(raw_b) then
                state.done.bomb = nil
            else
                return false
            end
        else
            return false
        end
    end
    if extra.mode() == 2 and not (allow_invulnerable and extra.valid_npc(target) and Entity.IsAlive(target))
        and not is_valid_target(target) then return false end
    local bomb = get_ready_ability(me, "techies_sticky_bomb", "Sticky Bomb")
    if not bomb then return false end
    local point = extra.position(target)
    if extra.mode()==0 and not extra.fountain_point then
        point = Input.GetWorldCursorPos() or point
    end
    local range = get_cast_range(me,bomb)
    if not point or range<=0 then return false end
    local aim = point
    local predicted_target = not allow_invulnerable and extra.target_for_prediction(target,point) or nil
    if predicted_target then
        update_target_tracker(predicted_target)
        local movement_delay, vx, vy
        local now=GameRules.GetGameTime()
        if tracker.target==predicted_target and tracker.last_motion and now-tracker.last_motion<0.8
            and NPC.IsStunned(predicted_target)
            and not NPC.HasState(predicted_target,Enum.ModifierState.MODIFIER_STATE_ROOTED)
            and not NPC.HasState(predicted_target,Enum.ModifierState.MODIFIER_STATE_FROZEN) then
            local remaining, measured=get_stun_remaining_time(predicted_target)
            if measured then movement_delay,vx,vy=remaining,tracker.last_vx,tracker.last_vy end
        end
        local predicted, reachable, _, eta = predict_spell_pos(me,predicted_target,bomb,true,movement_delay,vx,vy)
        if not reachable then return false end
        aim = predicted
        extra.event_log("Predict",string.format("Sticky Bomb throw=%.2fs lead=%.0f",eta,math.sqrt(dist_sq_2d(Entity.GetAbsOrigin(predicted_target),aim))))
    elseif dist_sq_2d(Entity.GetAbsOrigin(me),point)>range^2 then
        return false
    end
    if not aim or not extra.finite(aim.x) or not extra.finite(aim.y) then return false end
    aim=make_ground_pos(aim.x,aim.y,point.z)
    if ui.debug:Get() then
        local fuse = Ability.GetLevelSpecialValueFor(bomb, "countdown")
        local stun = Ability.GetLevelSpecialValueFor(bomb, "explosion_stun_duration")
        if not extra.finite(fuse) or fuse <= 0 then fuse = 1.5 end
        extra.event_log("Sticky Bomb", string.format("explosion delay=%.2fs; talent stun=%.2fs",
            fuse, extra.finite(stun) and stun or 0))
    end
    local now = GameRules.GetGameTime()
    if NPC.HasModifier(me, "modifier_techies_suicide_leap") and extra.next_order_queue(now) then return false end
    Ability.CastPosition(bomb,aim,false,true,true,"tc_bomb")
    extra.mark_order_busy(me,bomb,aim,now)
    pause_order(now)
    state.committed = true
    state.done.bomb = true
    state.bomb_cast_at = now
    state.bomb_attempts = (state.bomb_attempts or 0) + 1
    return true
end

local function detonate_tazer(me, target_pos, force_landing)
    if not ui.detonate:Get() or not me or not Entity.IsAlive(me) then return false end
    local now = GameRules.GetGameTime()
    if state.done.detonate and (not force_landing or now - (state.tazer_detonate_at or now) < 0.12) then return false end
    if not force_landing and NPC.HasModifier(me, "modifier_techies_suicide_leap") then return false end
    if not NPC.HasModifier(me, "modifier_techies_reactive_tazer") then return false end
    if NPC.IsStunned(me) or NPC.HasState(me, Enum.ModifierState.MODIFIER_STATE_SILENCED) then return false end
    if force_landing then
        for _, name in ipairs({"techies_land_mines","techies_reactive_tazer","techies_sticky_bomb","techies_mutually_assured_destruction"}) do
            local ability=NPC.GetAbility(me,name)
            if ability and Ability.IsInAbilityPhase(ability) then return false end
        end
        for _, name in ipairs(ITEM_NAMES["Ethereal Blade"]) do
            local item=NPC.GetItem(me,name)
            if item and Ability.IsInAbilityPhase(item) then return false end
        end
    end
    local det_ab = NPC.GetAbility(me, "techies_reactive_tazer_stop")
    if not det_ab or Ability.IsHidden(det_ab) or not Ability.IsCastable(det_ab, NPC.GetMana(me)) then return false end
    if not force_landing then
        local raw_tazer = NPC.GetAbility(me, "techies_reactive_tazer")
        local tazer_r = raw_tazer and Ability.GetLevelSpecialValueFor(raw_tazer, "explosion_radius") or 450
        if tazer_r <= 0 then tazer_r = 450 end
        local my_pos = Entity.GetAbsOrigin(me)
        local target_p = target_pos or my_pos
        if dist_sq_2d(my_pos, target_p) > tazer_r * tazer_r then return false end
    end
    Ability.CastNoTarget(det_ab, false, true, true, "tc_tazer_stop")
    state.committed = true
    state.done.detonate = true
    state.tazer_detonate_at = now
    return true
end

function extra.track_landing(me)
    local now = GameRules.GetGameTime()
    if NPC.HasModifier(me, "modifier_techies_suicide_leap") then
        state.leap_seen = true
        return false
    end
    if state.leap_seen then
        state.leap_seen = false
        state.landed_at = now
        state.tazer_landing_until = now + 1
    end
    if not state.tazer_landing_until then return false end
    if state.blast_watch or state.hex_pending or state.root_pending or state.linken_pending or (state.ordered_run and state.ordered_run.pending) then return false end
    if not extra.fountain_point and ui.mode:Get()==0 and not state.done.Hex and (state.hex_attempts or 0)<4
        and not Input.IsInputCaptured() and (extra.normal_key_down() or extra.normal_input and extra.normal_input.active
            or state.test_active_until and now<state.test_active_until) then
        local target=is_valid_target(state.target) and state.target
            or Input.GetNearestHeroToCursor(Entity.GetTeamNum(me),Enum.TeamType.TEAM_ENEMY)
        if is_valid_target(target) and not is_magic_immune(target)
            and not is_lotus_reflected(target) and not is_linkens_protected(target)
            and extra.combat_item_enabled("Hex") then
            local hex=get_ready_item(me,ITEM_NAMES.Hex)
            if hex and dist_sq_2d(Entity.GetAbsOrigin(me),Entity.GetAbsOrigin(target))<=get_cast_range(me,hex)^2 then return false end
        end
    end
    if now > state.tazer_landing_until or not ui.detonate:Get() or not NPC.HasModifier(me, "modifier_techies_reactive_tazer") then
        state.tazer_landing_until = nil
        return false
    end
    return detonate_tazer(me, nil, true)
end

local function try_detonate_mad(me)
    if not ui.use_mad:Get() then return false end
    local det_ab = NPC.GetAbility(me, "techies_focused_detonate")
    local now = GameRules.GetGameTime()
    if state.done.mad_detonate then
        if det_ab and not Ability.IsHidden(det_ab) and Ability.IsActivated(det_ab)
            and Ability.IsCastable(det_ab, NPC.GetMana(me))
            and state.mad_det_at and (now - state.mad_det_at > 0.35) then
            state.done.mad_detonate = nil
        else
            return false
        end
    end
    if not det_ab or Ability.IsHidden(det_ab) or not Ability.IsActivated(det_ab)
        or not Ability.IsCastable(det_ab, NPC.GetMana(me)) then return false end

    Ability.CastNoTarget(det_ab, false, true, true, "tc_mad_det")
    state.done.mad_detonate = true
    state.mad_det_at = now
    return true
end

local function try_cast_mad(me, target, target_pos, allow_invulnerable)
    if not ui.use_mad:Get() or state.done.mad then return false end
    if extra.mode() == 2 and not (allow_invulnerable and extra.valid_npc(target) and Entity.IsAlive(target))
        and not is_valid_target(target) then return false end

    local mad_ab = NPC.GetAbility(me, "techies_mutually_assured_destruction")
    if not mad_ab or Ability.IsHidden(mad_ab) or Ability.IsPassive(mad_ab) then return false end
    if Ability.GetLevel(mad_ab) == 0 or Ability.GetCooldown(mad_ab) > 0 then return false end
    if NPC.GetMana(me) < Ability.GetManaCost(mad_ab) then return false end

    local now = GameRules.GetGameTime()

    local my_pos = Entity.GetAbsOrigin(me)
    local cast_r = get_cast_range(me, mad_ab)
    local tpos = target_pos or Entity.GetAbsOrigin(target)
    local dx, dy = tpos.x - my_pos.x, tpos.y - my_pos.y
    local dist = math.sqrt(dx * dx + dy * dy)
    local plant_pos = tpos
    if dist > cast_r then
        if dist > cast_r + 350 then return false end
        local factor = (cast_r - 20) / dist
        plant_pos = Vector(my_pos.x + dx * factor, my_pos.y + dy * factor, tpos.z)
    end

    local q = extra.next_order_queue(now)
    Ability.CastPosition(mad_ab, plant_pos, q, true, true, "tc_mad")
    extra.mark_order_busy(me, mad_ab, plant_pos, now)
    state.committed = true
    state.done.mad = true
    state.mad_cast_at = now
    pause_order(now)
    return true
end

local function try_auto_attack(me, target)
    if not is_valid_target(target) then return false end
    if NPC.HasState(target, Enum.ModifierState.MODIFIER_STATE_ATTACK_IMMUNE) then return false end
    if NPC.HasModifier(target, "modifier_item_ethereal_blade_ethereal") then return false end
    if NPC.HasState(me, Enum.ModifierState.MODIFIER_STATE_DISARMED) or NPC.IsStunned(me) or NPC.HasModifier(me, "modifier_techies_suicide_leap") then return false end

    local now = GameRules.GetGameTime()
    local mad_ab = NPC.GetAbility(me, "techies_mutually_assured_destruction")
    if mad_ab and Ability.IsInAbilityPhase(mad_ab) then return false end
    if state.mad_cast_at and (now - state.mad_cast_at < 0.25) then return false end
    local bomb_ab = NPC.GetAbility(me, "techies_sticky_bomb")
    if bomb_ab and Ability.IsInAbilityPhase(bomb_ab) then return false end
    if state.bomb_cast_at and (now - state.bomb_cast_at < 0.35) then return false end
    if now - state.last_attack_at < 0.25 then return false end

    local my_pos = Entity.GetAbsOrigin(me)
    local target_pos = Entity.GetAbsOrigin(target)
    local atk_range = NPC.GetAttackRange(me) + 150
    local dist_sq = (my_pos.x - target_pos.x)^2 + (my_pos.y - target_pos.y)^2
    if dist_sq <= atk_range * atk_range then
        Player.AttackTarget(Players.GetLocal(), me, target)
        state.last_attack_at = now
        return true
    end
    return false
end

function extra.max_damage_setup(me, target, now)
    if ui.mode:Get()~=1 or not state.did_leap or not is_valid_target(target) then return false end
    if NPC.IsStunned(me) or NPC.IsChannellingAbility(me) then return true end
    for _, name in ipairs({"techies_suicide","techies_land_mines","techies_sticky_bomb","techies_reactive_tazer","techies_mutually_assured_destruction"}) do
        local ability=NPC.GetAbility(me,name)
        if ability and Ability.IsInAbilityPhase(ability) then return true end
    end
    local in_leap=NPC.HasModifier(me,"modifier_techies_suicide_leap")
    local hex=not state.done.Hex and extra.combat_item_enabled("Hex") and get_ready_item(me,ITEM_NAMES.Hex)
    if hex and not in_leap and extra.can_chain_hex(target, now) then
        if try_break_linken(me, target) and extra.is_linken_casting(now) then return true end
        if not extra.is_linken_waiting(target, now) and cast_item_id(me,target,"Hex") then
            extra.event_log("Max Damage", "chain Hex; control left="..string.format("%.3f",get_stun_remaining_time(target)))
        end
    end
    if NPC.IsSilenced(me) then return false end
    if not state.max_damage_until then
        state.max_damage_until=now+extra.mine_budget()
        extra.event_log("Max Damage", "prepare mines during control")
    end
    cast_tazer(me)
    local mine=NPC.GetAbility(me,"techies_land_mines")
    if now<state.max_damage_until and not state.mines_failed and state.mines_planted<extra.mine_goal(me, mine, target) then
        plant_mine(me,target)
    end
    if in_leap and not state.mine_pending and cast_bomb(me,target) then return true end
    return false
end

local function get_escape_pos(me)
    if ui.blink_to:Get() == 1 then
        local my_pos = Entity.GetAbsOrigin(me)
        local best, best_d = nil, 1e18
        for _, h in pairs(Heroes.GetAll()) do
            if h ~= me and Entity.GetTeamNum(h) == Entity.GetTeamNum(me)
                and Entity.IsAlive(h) and not Entity.IsDormant(h) then
                local o = Entity.GetAbsOrigin(h)
                local d = (o.x - my_pos.x)^2 + (o.y - my_pos.y)^2
                if d < best_d then best, best_d = o, d end
            end
        end
        if best then return best end
    end
    if state.fountain then return state.fountain end
    for _, e in pairs(Entities.GetAll()) do
        if Entity.GetClassName(e) == "C_DOTA_Unit_Fountain" and Entity.GetTeamNum(e) == Entity.GetTeamNum(me) then
            state.fountain = Entity.GetAbsOrigin(e)
            return state.fountain
        end
    end
    local team = Entity.GetTeamNum(me)
    if team == 2 then
        return Vector(-7200, -6700, 270)
    elseif team == 3 then
        return Vector(7100, 6500, 390)
    end
    return Vector(0, 0, 0)
end

do
    function extra.start_blink_out(now)
        now = now or GameRules.GetGameTime()
        state.blink_until = now + 5.5
        state.blink_out_sent = nil
        state.step = 10
    end

    function extra.finish()
        if state.committed and ui.blink_out:Get() then
            extra.start_blink_out(GameRules.GetGameTime())
        else
            state.completed = true
            stop_combo()
        end
    end

    function extra.point_update(me)
        local now = GameRules.GetGameTime()
        local my_pos = Entity.GetAbsOrigin(me)
        if not state.point_run then
            local entry_target = extra.blink_entry_target()
            local point = entry_target and Entity.GetAbsOrigin(entry_target) or Input.GetWorldCursorPos()
            if not point then return end
            reset_combo_state(true)
            state.cast_point = Vector(point.x, point.y, point.z)
            if NPC.HasModifier(me, "modifier_techies_suicide_leap") then state.aim_pos = state.manual_blast_pos or state.cast_point end
            state.point_run = { phase = "entry", deadline = now + 20 + extra.mine_budget() }
            state.step = 50
            local candidate = entry_target or Input.GetNearestHeroToCursor(Entity.GetTeamNum(me), Enum.TeamType.TEAM_ENEMY)
            if is_valid_target(candidate) and dist_sq_2d(Entity.GetAbsOrigin(candidate), point) <= 600 * 600 then
                state.target = candidate
            end
        end
        local run = state.point_run
        if now >= run.deadline then
            extra.finish()
            return
        end
        local point = extra.position(nil)
        if not point then return end
        local entry_target = extra.blink_entry_target()
        if entry_target then
            state.target = entry_target
        elseif now >= (run.next_target_at or 0) then
            run.next_target_at = now + 0.15
            local best, distance = nil, 600 * 600
            for _, enemy in pairs(Heroes.GetAll()) do
                if is_valid_target(enemy) and Entity.GetTeamNum(enemy) ~= Entity.GetTeamNum(me) then
                    local d = dist_sq_2d(Entity.GetAbsOrigin(enemy), point)
                    if d < distance then best, distance = enemy, d end
                end
            end
            state.target = best
        end
        local target = is_valid_target(state.target) and state.target or nil
        if target then update_target_tracker(target) end
        if extra.aggressive_hex(me,target,now) then return end
        extra.aggressive_root(me,target,now)
        if extra.is_linken_casting(now) then return end
        if now<state.next_at then return end
        local in_leap = NPC.HasModifier(me, "modifier_techies_suicide_leap")
        for _, name in ipairs({ "techies_suicide", "techies_sticky_bomb", "techies_mutually_assured_destruction" }) do
            local ability = NPC.GetAbility(me, name)
            if ability and Ability.IsInAbilityPhase(ability) then return end
        end
        extra.try_tazer_root(me, target, now)
        if run.phase == "entry" then
            if in_leap then
                state.did_leap = true
                run.phase = "burst"
            else
                try_use_soul_ring(me)
                local blast = get_ready_ability(me, "techies_suicide", "Blast Off")
                if blast then
                    local aim,reachable,forecast,eta = point,dist_sq_2d(point,my_pos)<=get_cast_range(me,blast)^2,point,nil
                    local predicted_target=extra.target_for_prediction(target,point)
                    if predicted_target then aim,reachable,forecast,eta=predict_blast_pos(predicted_target,blast) end
                    if not reachable then
                        extra.move(me,forecast or point)
                        pause_action(0.06)
                        return
                    end
                    run.phase = "jump"
                    run.jump_deadline = extra.begin_blast(me,blast,aim,aim,now,eta,predicted_target)
                    return
                end
                run.phase = "burst"
            end
        end
        if run.phase == "jump" then
            if in_leap or state.did_leap then
                state.did_leap=true
                run.phase = "burst"
            elseif now >= run.jump_deadline then
                if (state.blast_attempts or 0)<2 and get_ready_ability(me,"techies_suicide","Blast Off") then
                    run.phase="entry"
                    return
                end
                extra.event_log("Blast", "jump not confirmed; ending combo")
                extra.finish()
                return
            else
                return
            end
        end
        if not run.burst_deadline then run.burst_deadline = now + extra.mine_budget() + 3.5 end
        if now >= run.burst_deadline then extra.finish(); return end
        if extra.max_damage_setup(me,target,now) then return end
        if in_leap and extra.aggressive_hex_ready(me, target, now, 320) then return end
        cast_tazer(me)
        if target and try_break_linken(me, target) and extra.is_linken_casting(now) then return end
        if not in_leap then extra.continue_mines(me, target, now) end
        try_cast_veil(me, target, point)
        try_cast_shiva(me, point)
        if target then
            local hold_dagon = extra.eblade_blocks_dagon(me, target, my_pos, Entity.GetAbsOrigin(target), now, 0.22)
            for _, id in ipairs(ui.use_items:ListEnabled()) do
                if id ~= "Veil of Discord" and id ~= "Shiva's Guard"
                    and (id ~= "Hex" or not in_leap and extra.can_chain_hex(target, now)) then
                    if id ~= "Dagon" or not hold_dagon then
                        cast_item_id(me, target, id)
                    end
                end
            end
        end
        local mine = NPC.GetAbility(me, "techies_land_mines")
        local target_mines = extra.mine_goal(me, mine, target)
        if not run.mine_deadline then run.mine_deadline = now + extra.mine_budget() end
        local mines_busy = not state.mines_failed
            and (state.mine_pending or state.mines_planted < target_mines)
            and now < run.mine_deadline
        if not state.mines_failed and state.mines_planted < target_mines and now < run.mine_deadline then
            plant_mine(me, target)
        end
        if in_leap then return end
        detonate_tazer(me, point)
        try_detonate_mad(me)
        local hold_slow = extra.should_hold_slow_cast(me, target, now, mines_busy)
        if not hold_slow and cast_bomb(me, target) then return end
        if not hold_slow and try_cast_mad(me, target, point) then return end
        if hold_slow then return end
        if state.done.mad and not state.done.mad_detonate and state.mad_cast_at
            and now - state.mad_cast_at < 2.5 then return end
        local pending = not state.mines_failed and (state.mine_pending or state.mines_planted < target_mines) and now < run.mine_deadline
        if pending then return end
        if not ui.blink_out:Get() and not state.done.sign then
            local sign = get_ready_ability(me, "techies_minefield_sign", "Minefield Sign")
            if sign and dist_sq_2d(my_pos, point) <= get_cast_range(me, sign)^2 then
                Ability.CastPosition(sign, point, false, true, false, "tc_sign")
                state.done.sign = true
                pause_action(0.08)
                return
            end
        end
        if ui.refresher:Get() and not state.refreshed then
            local ref = get_ready_item(me, REFRESHER_NAMES)
            if ref then
                local fixed = state.cast_point
                Ability.CastNoTarget(ref, false, true, true, "tc_refresher")
                reset_combo_state(true)
                state.cast_point = fixed
                state.refreshed = true
                state.committed = true
                state.step = 50
                state.point_run = { phase = "entry", deadline = now + 20 + extra.mine_budget() }
                pause_action(0.15)
                return
            end
        end
        extra.finish()
    end
end

do
    local ability_names = {
        ["Blast Off"]="techies_suicide", ["Sticky Bomb"]="techies_sticky_bomb", ["Reactive Tazer"]="techies_reactive_tazer",
        ["Proximity Mines"]="techies_land_mines", ["Minefield Sign"]="techies_minefield_sign", ["MAD"]="techies_mutually_assured_destruction",
    }
    local function template()
        local result = {}
        for _, id in ipairs(ui.abilities:ListEnabled()) do
            if id == "Gleipnir / Atos" then
                if extra.tazer_root_enabled() then
                    result[#result+1]={kind="root",id=id}
                end
            elseif ability_names[id] and (id ~= "MAD" or ui.use_mad:Get()) then
                result[#result+1]={kind="spell",id=id}
                if id == "MAD" then result[#result+1]={kind="detonate",id=id} end
            elseif ITEM_NAMES[id] and extra.combat_item_enabled(id) then
                result[#result+1]={kind="item",id=id}
            end
        end
        return result
    end
    local function target_for(me, point, run, now)
        if extra.mode()==2 then return is_valid_target(state.target) and state.target or nil end
        local entry_target = extra.blink_entry_target()
        if entry_target then return entry_target end
        if now >= (run.next_target_at or 0) then
            run.next_target_at=now+0.15
            local best, best_distance=nil,600*600
            for _, enemy in pairs(Heroes.GetAll()) do
                if is_valid_target(enemy) and Entity.GetTeamNum(enemy)~=Entity.GetTeamNum(me) then
                    local d=dist_sq_2d(Entity.GetAbsOrigin(enemy),point)
                    if d<best_distance then best,best_distance=enemy,d end
                end
            end
            state.target=best
        end
        return is_valid_target(state.target) and state.target or nil
    end
    local function advance(run)
        run.index=run.index+1
        run.step_started=nil
        run.pending=nil
    end
    local function complete_pending(run)
        if run.pending.priority then run.pending=nil else advance(run) end
    end
    local function pending_done(me, run, now)
        local pending=run.pending
        if not pending then return true end
        local ability=pending.ability
        local valid=extra.valid_ability(ability)
        if not valid and pending.id~="MAD" and pending.id~="Blast Off" and pending.id~="Gleipnir / Atos" then advance(run); return false end
        if valid and Ability.IsInAbilityPhase(ability) and now<pending.until_at+0.6 then return false end
        local observed=valid and Ability.GetCooldown(ability)>pending.cooldown+0.01
        if valid and pending.charges then observed=observed or Item.GetCurrentCharges(ability)<pending.charges end
        if pending.id=="Blast Off" then
            observed=state.did_leap or NPC.HasModifier(me,"modifier_techies_suicide_leap")
        elseif pending.id=="Reactive Tazer" then
            observed=observed or NPC.HasModifier(me,"modifier_techies_reactive_tazer")
        elseif pending.id=="MAD" then
            local det=NPC.GetAbility(me,"techies_focused_detonate")
            observed=observed or det and not Ability.IsHidden(det)
        elseif pending.id=="Gleipnir / Atos" then
            observed=observed
                or is_item_on_cooldown(me,ITEM_NAMES.Gleipnir)
                or is_item_on_cooldown(me,ITEM_NAMES["Rod of Atos"])
                or (is_valid_target(state.target) and get_root_remaining_time(state.target)>0)
        end
        if observed then
            if pending.id=="MAD" then run.mad_confirmed=true end
            if pending.id=="Blast Off" then state.did_leap=true end
            if pending.id=="Reactive Tazer" then state.tazer_confirmed=true end
            complete_pending(run)
            return true
        end
        if now>=pending.until_at then
            extra.event_log("Order", "no confirmation: "..pending.id)
            if pending.id=="Blast Off" then
                run.pending=nil
                if (state.blast_attempts or 0)>=2 or not get_ready_ability(me,"techies_suicide","Blast Off") then
                    extra.finish()
                end
            elseif pending.id=="MAD" then
                state.done.mad=nil
                state.mad_cast_at=nil
                run.pending=nil
                if (run.mad_attempts or 0)>=2 then advance(run) else pause_action(0.25) end
            elseif pending.id=="Gleipnir / Atos" then
                state.done.tazer_root=nil
                state.root_cast_at=nil
                local was_prio=pending.priority
                run.pending=nil
                if (run.root_attempts or 0)>=3 then
                    if was_prio then run.root_before_mad=false else advance(run) end
                end
            elseif pending.id=="Sticky Bomb" then
                state.done.bomb=nil
                state.bomb_cast_at=nil
                run.pending=nil
                if (run.bomb_attempts or 0)>=3 then advance(run) end
            elseif pending.priority then
                state.done.Hex=nil
                state.item_cast_at.Hex=nil
                run.hex_retry_at=now+0.25
                run.pending=nil
            elseif ITEM_NAMES[pending.id] then
                state.done[pending.id]=nil
                if state.item_cast_at then state.item_cast_at[pending.id]=nil end
                if pending.id=="Ethereal Blade" then state.eblade_cast_at=0 end
                run.pending=nil
                run.item_attempts=run.item_attempts or {}
                run.item_attempts[pending.id]=(run.item_attempts[pending.id] or 0)+1
                if run.item_attempts[pending.id]>=3 then advance(run) end
            else
                advance(run)
            end
        end
        return false
    end
    local function receipt(run, ability, id, cooldown, now, deadline, charges, priority)
        run.pending={ability=ability,id=id,cooldown=cooldown,charges=charges,priority=priority,
            until_at=deadline or now+Ability.GetCastPoint(ability)+math.max(0.4,NetChannel.GetAvgLatency()*2+0.18)}
        if id=="Sticky Bomb" then run.bomb_attempts=(run.bomb_attempts or 0)+1 end
        if id=="MAD" then run.mad_attempts=(run.mad_attempts or 0)+1 end
        if id=="Gleipnir / Atos" then run.root_attempts=(run.root_attempts or 0)+1 end
    end
    local function detonate_update(me, run, now)
        if not ui.use_mad:Get() or run.mad_finished or state.done.mad_detonate or not run.mad_confirmed then return true end
        local det=NPC.GetAbility(me,"techies_focused_detonate")
        local status=run.detonation
        if not status then
            status={deadline=math.min(run.deadline,now+5),attempts=0,next_at=now}
            run.detonation=status
        end
        local pending=status.pending
        if pending then
            local valid=extra.valid_ability(pending.ability)
            if valid and Ability.IsInAbilityPhase(pending.ability) then return false end
            local observed=not valid or Ability.IsHidden(pending.ability)
                or Ability.GetCooldown(pending.ability)>pending.cooldown+0.01
            if observed then
                state.done.mad_detonate=true
                run.mad_finished=true
                status.pending=nil
                extra.event_log("Order", "M.A.D. detonation command resolved")
                return true
            end
            if now<pending.until_at and now<status.deadline then return false end
            status.pending=nil
            status.next_at=now+0.25
            extra.event_log("Order", "M.A.D. detonation unconfirmed, attempt "..status.attempts)
        end
        if now>=status.deadline or status.attempts>=2 then
            run.mad_finished=true
            extra.event_log("Order", "M.A.D. detonation timed out")
            return true
        end
        if now<status.next_at or not det or Ability.IsHidden(det) or not Ability.IsActivated(det)
            or not Ability.IsCastable(det,NPC.GetMana(me)) or NPC.IsStunned(me)
            or NPC.IsChannellingAbility(me) or NPC.HasState(me,Enum.ModifierState.MODIFIER_STATE_SILENCED) then return false end
        local plant=NPC.GetAbility(me,ability_names.MAD)
        if plant and Ability.IsInAbilityPhase(plant) then return false end
        status.attempts=status.attempts+1
        status.pending={ability=det,cooldown=Ability.GetCooldown(det),
            until_at=now+Ability.GetCastPoint(det)+1.5+NetChannel.GetAvgLatency()*2}
        Ability.CastNoTarget(det,false,true,true,"tc_mad_det")
        pause_action(0.04)
        extra.event_log("Order", "M.A.D. detonation sent, attempt "..status.attempts)
        return false
    end
    local function move_into_range(me, point, range)
        if range<=0 then return false end
        if dist_sq_2d(Entity.GetAbsOrigin(me),point)>range*range then
            if not NPC.HasModifier(me,"modifier_techies_suicide_leap") then
                extra.move(me,point)
                pause_action(0.08)
            end
            return false
        end
        return true
    end
    local function new_wave(queue, deadline)
        local root_idx, mad_idx
        for idx, qitem in ipairs(queue) do
            if qitem.kind == "root" and not root_idx then root_idx = idx end
            if qitem.kind == "spell" and qitem.id == "MAD" and not mad_idx then mad_idx = idx end
        end
        return {
            queue = queue,
            index = 1,
            deadline = deadline,
            root_before_mad = (root_idx ~= nil and mad_idx ~= nil and root_idx < mad_idx),
        }
    end
    function extra.ordered_update(me,is_testing)
        local now=GameRules.GetGameTime()
        local run=state.ordered_run
        if not run then
            local mode=state.cast_mode or ui.cast_mode:Get()
            local target=extra.blink_entry_target()
            local point=target and Entity.GetAbsOrigin(target) or Input.GetWorldCursorPos()
            if mode==2 then
                target=target or (is_testing and state.test_target or Input.GetNearestHeroToCursor(Entity.GetTeamNum(me),Enum.TeamType.TEAM_ENEMY))
                if not is_valid_target(target) or dist_sq_2d(Entity.GetAbsOrigin(me),Entity.GetAbsOrigin(target))>2000*2000 then return end
                point=Entity.GetAbsOrigin(target)
            end
            if not point then return end
            reset_combo_state(true)
            state.cast_mode=mode
            state.cast_point=Vector(point.x,point.y,point.z)
            state.target=target
            if NPC.HasModifier(me,"modifier_techies_suicide_leap") then state.aim_pos=state.manual_blast_pos or state.cast_point end
            state.step=60
            run=new_wave(template(),now+35+extra.mine_budget()*2)
            state.ordered_run=run
            if ui.debug:Get() then
                local qnames={}
                for _,qitem in ipairs(run.queue) do qnames[#qnames+1]=qitem.id end
                extra.event_log("Order","queue ("..tostring(run.root_before_mad).."): "..table.concat(qnames," -> "))
                extra.event_log("OrderLists","ListEnabled="..table.concat(ui.abilities:ListEnabled(),", ").." | List="..table.concat(ui.abilities:List(),", "))
            end
        end
        if now>=run.deadline then extra.finish(); return end
        if state.step==10 then return end
        local in_leap=NPC.HasModifier(me,"modifier_techies_suicide_leap")
        if extra.mode()==2 and not is_valid_target(state.target) then
            if run.pending and run.pending.id=="MAD" and not pending_done(me,run,now) then return end
            if not detonate_update(me,run,now) then return end
            if not in_leap then extra.finish() end
            return
        end
        local point=extra.position(state.target)
        if not point then extra.finish(); return end
        local target=target_for(me,point,run,now)
        if target then update_target_tracker(target) end
        if extra.aggressive_hex(me,target,now) then return end
        extra.aggressive_root(me,target,now)
        if extra.is_linken_casting(now) then return end
        if now<state.next_at then return end
        if not pending_done(me,run,now) then return end
        if run.detonation and run.detonation.pending and not detonate_update(me,run,now) then return end
        if NPC.IsStunned(me) or NPC.IsChannellingAbility(me) then return end
        for _, name in ipairs({"techies_suicide","techies_sticky_bomb","techies_reactive_tazer","techies_mutually_assured_destruction","techies_focused_detonate"}) do
            local ability=NPC.GetAbility(me,name)
            if ability and Ability.IsInAbilityPhase(ability) then return end
        end
        if not run.prepared then
            run.prepared=true
            try_use_soul_ring(me)
        end
        local cur_entry=run.queue[run.index]
        if run.root_armed and not state.done.tazer_root and (not cur_entry or cur_entry.kind~="root") then
            extra.try_tazer_root(me,target,now)
        end
        for _ = 1, 8 do
            local entry=run.queue[run.index]
            if not entry then
                if in_leap then return end
                if run.refresh_pending then
                    local ref=run.refresh_pending
                    if extra.valid_ability(ref) and Ability.GetCooldown(ref)>0 then
                        local queue,deadline=run.queue,run.deadline
                        reset_combo_state(true)
                        state.refreshed=true
                        state.committed=true
                        state.step=60
                        state.ordered_run=new_wave(queue,deadline)
                        pause_action(0.15)
                        return
                    end
                    if now-run.refresh_at<1 then return end
                    state.refreshed=true
                    run.refresh_pending=nil
                    extra.log("[Techies Order] Refresher was not confirmed")
                end
                if ui.refresher:Get() and not state.refreshed then
                    local ref=get_ready_item(me,REFRESHER_NAMES)
                    if ref then
                        run.refresh_pending=ref
                        run.refresh_at=now
                        Ability.CastNoTarget(ref,false,true,true,"tc_refresher")
                        pause_action(0.15)
                        return
                    end
                end
                if ui.blink_out:Get() then extra.finish(); return end
                if target then try_auto_attack(me,target) else extra.finish() end
                return
            end
            if entry.kind=="detonate" then
                if not state.done.mad then
                    advance(run)
                else
                    if detonate_update(me,run,now) then advance(run) else return end
                end
            elseif entry.kind=="root" then
                if state.root_pending then return end
                if not extra.tazer_root_enabled() or state.done.tazer_root
                    or not is_valid_target(target) or is_magic_immune(target)
                    or NPC.HasState(me, Enum.ModifierState.MODIFIER_STATE_MUTED) then
                    advance(run)
                else
                    if not run.step_started then run.step_started=now end
                    if now-run.step_started>6.0 then
                        extra.log("[Techies Order] step timeout: Gleipnir / Atos")
                        advance(run)
                    else
                        local root_item=get_ready_item(me,ITEM_NAMES.Gleipnir) or get_ready_item(me,ITEM_NAMES["Rod of Atos"])
                        if not root_item then
                            advance(run)
                        else
                            local has_gleipnir=get_ready_item(me,ITEM_NAMES.Gleipnir)~=nil
                            if not has_gleipnir and is_lotus_reflected(target) then
                                advance(run)
                            elseif not has_gleipnir and is_linkens_protected(target) then
                                if try_break_linken(me,target) or extra.is_linken_waiting(target,now) then return end
                                local br_item = extra.has_ready_linken_breaker(me,target)
                                if br_item then
                                    local br_range = get_cast_range(me, br_item)
                                    if not in_leap and dist_sq_2d(Entity.GetAbsOrigin(me),Entity.GetAbsOrigin(target)) > br_range*br_range then
                                        extra.move(me,Entity.GetAbsOrigin(target))
                                        pause_action(0.06)
                                    end
                                    return
                                end
                                advance(run)
                            else
                                run.root_armed=true
                                local want_immediate=(ui.mode:Get()==0) or (not state.did_leap and not in_leap)
                                local ok_root,used_item,cd_before=extra.try_tazer_root(me,target,now,want_immediate,true,true)
                                if ok_root then
                                    local turn=NPC.GetTimeToFacePosition(me,Entity.GetAbsOrigin(target))
                                    receipt(run,used_item,"Gleipnir / Atos",cd_before,now,now+math.max(0.45,turn+NetChannel.GetAvgLatency()*2+0.25))
                                    return
                                elseif state.done.tazer_root then
                                    advance(run)
                                else
                                    local r=get_cast_range(me,root_item)
                                    local d2=dist_sq_2d(Entity.GetAbsOrigin(me),Entity.GetAbsOrigin(target))
                                    if not in_leap and d2>r*r then
                                        extra.move(me,Entity.GetAbsOrigin(target))
                                        pause_action(0.06)
                                    end
                                    return
                                end
                            end
                        end
                    end
                end
            else
                if not run.step_started then run.step_started=now end
                local budget=entry.id=="Proximity Mines" and extra.mine_budget()+2 or 5
                if now-run.step_started>budget then
                    extra.log("[Techies Order] step timeout: "..entry.id)
                    advance(run)
                elseif entry.kind=="item" then
                    if not extra.combat_item_enabled(entry.id) or NPC.HasState(me,Enum.ModifierState.MODIFIER_STATE_MUTED) then
                        advance(run)
                    else
                        local names=ITEM_NAMES[entry.id]
                        local item=names and get_ready_item(me,names)
                        if not item then
                            advance(run)
                        else
                            local beh=Ability.GetBehavior(item)
                            local is_point=(beh & Enum.AbilityBehavior.DOTA_ABILITY_BEHAVIOR_POINT)~=0
                                and (beh & Enum.AbilityBehavior.DOTA_ABILITY_BEHAVIOR_UNIT_TARGET)==0
                            if entry.id~="Veil of Discord" and entry.id~="Shiva's Guard" then
                                if not target then advance(run)
                                elseif is_magic_immune(target) and not MAGIC_PIERCE_ITEMS[entry.id] then advance(run)
                                elseif not is_point and is_lotus_reflected(target) then
                                    advance(run)
                                elseif not is_point and is_linkens_protected(target) then
                                    if try_break_linken(me,target) or extra.is_linken_waiting(target,now) then return end
                                    local br_item = extra.has_ready_linken_breaker(me,target)
                                    if br_item then
                                        local br_range = get_cast_range(me, br_item)
                                        if not in_leap and dist_sq_2d(Entity.GetAbsOrigin(me),Entity.GetAbsOrigin(target)) > br_range*br_range then
                                            extra.move(me,Entity.GetAbsOrigin(target))
                                            pause_action(0.06)
                                        end
                                        return
                                    end
                                    advance(run)
                                elseif not is_point and extra.is_linken_waiting(target,now) then
                                    return
                                elseif entry.id=="Hex" and state.hex_pending then
                                    return
                                elseif entry.id=="Hex" and ui.mode:Get()==1 and (in_leap or not extra.can_chain_hex(target,now)) then
                                    return
                                elseif entry.id=="Dagon" and ui.use_items:Get("Ethereal Blade")
                                    and not NPC.HasModifier(target,"modifier_item_ethereal_blade_ethereal")
                                    and state.eblade_cast_at and state.eblade_cast_at>0 and now-state.eblade_cast_at<0.22 then
                                    return
                                elseif not move_into_range(me,Entity.GetAbsOrigin(target),get_cast_range(me,item)) then
                                    return
                                elseif in_leap and extra.next_order_queue(now) then
                                    return
                                else
                                    if entry.id=="Veil of Discord" then try_cast_veil(me,target,point)
                                    elseif entry.id=="Shiva's Guard" then try_cast_shiva(me,point)
                                    else
                                        local cd_before=Ability.GetCooldown(item)
                                        local ch_before=Item.RequiresCharges(item) and Item.GetCurrentCharges(item) or nil
                                        local ok_cast=cast_item_id(me,target,entry.id,nil,entry.id=="Hex")
                                        if ok_cast then
                                            local turn=(not in_leap) and math.max(0,NPC.GetTimeToFacePosition(me,Entity.GetAbsOrigin(target))) or 0
                                            receipt(run,item,entry.id,cd_before,now,
                                                now+turn+Ability.GetCastPoint(item)+math.max(0.32,NetChannel.GetAvgLatency()*2+0.16),ch_before)
                                            return
                                        elseif is_item_on_cooldown(me,names) or ((run.item_attempts and run.item_attempts[entry.id]) or 0)>=3 then
                                            advance(run)
                                        else
                                            return
                                        end
                                    end
                                    advance(run)
                                end
                            else
                                if entry.id=="Veil of Discord" and in_leap and extra.next_order_queue(now) then return end
                                if entry.id=="Veil of Discord" then try_cast_veil(me,target,point)
                                elseif entry.id=="Shiva's Guard" then try_cast_shiva(me,point)
                                else cast_item_id(me,target,entry.id) end
                                advance(run)
                            end
                        end
                    end
                else
                    local name=ability_names[entry.id]
                    local raw=name and NPC.GetAbility(me,name)
                    if entry.id=="Blast Off" and in_leap then
                        state.did_leap=true
                        advance(run)
                    elseif entry.id=="Proximity Mines" then
                        local goal = raw and extra.mine_goal(me, raw, target) or 0
                        if not state.mines_failed and raw and ui.smart_mines:Get() and in_leap and goal == 0 and state.mines_planted == 0 then
                            return
                        elseif state.mines_failed or not raw or (not state.mine_pending and state.mines_planted >= goal) then
                            advance(run)
                        else
                            plant_mine(me,target)
                            if not state.mine_pending and not in_leap and now>=extra.mine_ready_time() then
                                move_into_range(me,point,get_cast_range(me,raw))
                            end
                            return
                        end
                    elseif entry.id=="MAD" and not ui.use_mad:Get() then
                        advance(run)
                    else
                        local ability=get_ready_ability(me,name,entry.id)
                        if not ability or entry.id=="MAD" and Ability.IsPassive(ability) then
                            advance(run)
                        elseif entry.id=="MAD" and in_leap then
                            return
                        else
                            local cast_point=entry.id=="Minefield Sign" and Entity.GetAbsOrigin(me) or point
                            local predicted_target=extra.target_for_prediction(target,point)
                            local eta
                            if entry.id=="Blast Off" and predicted_target then
                                local reachable,forecast
                                cast_point,reachable,forecast,eta=predict_blast_pos(predicted_target,ability)
                                if not reachable then
                                    extra.move(me,forecast or point)
                                    pause_action(0.06)
                                    return
                                end
                            elseif entry.id~="Reactive Tazer" and not (entry.id=="Sticky Bomb" and predicted_target)
                                and not move_into_range(me,cast_point,get_cast_range(me,ability)) then
                                return
                            end
                            local cooldown=Ability.GetCooldown(ability)
                            if entry.id=="Blast Off" then
                                local timeout=extra.begin_blast(me,ability,cast_point,cast_point,now,eta,predicted_target)
                                receipt(run,ability,entry.id,cooldown,now,timeout)
                                return
                            elseif entry.id=="Reactive Tazer" then
                                local tz=get_ready_ability(me,"techies_reactive_tazer","Reactive Tazer")
                                if tz and cast_tazer(me,tz) then
                                    local q_wait=math.max(0.06,NetChannel.GetAvgLatency()+0.04)
                                    receipt(run,tz,"Reactive Tazer",Ability.GetCooldown(tz),now,now+q_wait)
                                    return
                                end
                                advance(run)
                            elseif entry.id=="Sticky Bomb" then
                                if state.done.bomb and Ability.GetCooldown(ability) > 0 then
                                    advance(run)
                                elseif (run.bomb_attempts or 0) >= 3 then
                                    advance(run)
                                else
                                    local cast=cast_bomb(me,target)
                                    if cast then
                                        receipt(run,ability,entry.id,cooldown,now,now+Ability.GetCastPoint(ability)+math.max(0.38,NetChannel.GetAvgLatency()*2+0.18))
                                        return
                                    end
                                    if not in_leap and move_into_range(me,point,get_cast_range(me,ability)) and not state.done.bomb then
                                        extra.move(me,point)
                                        pause_action(0.06)
                                    end
                                    return
                                end
                            elseif entry.id=="MAD" then
                                if state.root_pending or (state.root_cast_at and (now - state.root_cast_at < 0.15)) then
                                    return
                                end
                                if run.root_before_mad and not state.done.tazer_root and extra.tazer_root_enabled()
                                    and is_valid_target(target) and not is_magic_immune(target)
                                    and not NPC.HasState(me, Enum.ModifierState.MODIFIER_STATE_MUTED)
                                    and get_root_remaining_time(target) <= 0.35 then
                                    local has_gleip = get_ready_item(me,ITEM_NAMES.Gleipnir)~=nil
                                    local has_atos = get_ready_item(me,ITEM_NAMES["Rod of Atos"])~=nil
                                    if has_gleip or has_atos then
                                        local blocked_linken = false
                                        if not has_gleip and is_lotus_reflected(target) then
                                            blocked_linken = true
                                        elseif not has_gleip and is_linkens_protected(target) then
                                            try_break_linken(me,target)
                                            if extra.is_linken_waiting(target,now) then return end
                                            blocked_linken = is_linkens_protected(target)
                                        end
                                        if not blocked_linken then
                                            local ok_r,used_r,cd_r=extra.try_tazer_root(me,target,now,true,true,true)
                                            if ok_r then
                                                receipt(run,used_r,"Gleipnir / Atos",cd_r,now,now+0.50,nil,true)
                                                return
                                            end
                                            return
                                        end
                                    end
                                end
                                local cast=try_cast_mad(me,target,point)
                                if cast then receipt(run,ability,entry.id,cooldown,now); return end
                                advance(run)
                            elseif entry.id=="Minefield Sign" then
                                Ability.CastPosition(ability,cast_point,false,true,false,"tc_sign")
                                state.done.sign=true
                                state.committed=true
                                pause_action(Ability.GetCastPoint(ability)+0.04)
                                receipt(run,ability,entry.id,cooldown,now)
                                return
                            else
                                advance(run)
                            end
                        end
                    end
                end
            end
        end
    end
end

do
    local run, held, completed = nil, false, false
    local protection_names = {"item_ethereal_blade", "item_ghost"}
    local landing_limit_sq = 1800^2
    local function log(text)
        extra.event_log("Fountain", text)
    end
    local function finish(reason, notice)
        log("stop: " .. reason)
        if notice then extra.notice(notice) end
        run, completed, extra.fountain_point = nil, true, nil
        stop_combo()
    end
    local function equipped(me, names)
        for _, name in ipairs(names) do
            local item = NPC.GetItem(me, name)
            if item and Item.IsItemEnabled(item) then return item end
        end
    end
    local function fountains(me)
        local now, team = GameRules.GetGameTime(), Entity.GetTeamNum(me)
        local cache = extra.fountain_origin
        if cache and cache.team == team and (cache.enemy or now < cache.next_scan) then return cache end
        cache = {team=team, next_scan=now+1}
        for _, entity in pairs(Entities.GetAll()) do
            if Entity.GetClassName(entity) == "C_DOTA_Unit_Fountain" then
                if Entity.GetTeamNum(entity) == team then cache.ally = Entity.GetAbsOrigin(entity)
                else cache.enemy = Entity.GetAbsOrigin(entity) end
            end
            if cache.ally and cache.enemy then break end
        end
        local data = LIB_HEROES_DATA and LIB_HEROES_DATA.fountains
        cache.enemy = cache.enemy or (data and data.enemy and data.enemy.pos)
        cache.ally = cache.ally or (data and data.ally and data.ally.pos)
        extra.fountain_origin = cache
        return cache
    end
    local function read_point(value)
        local x,y,z = value:match("^([^,]+),([^,]+),([^,]+)$")
        x,y,z=tonumber(x),tonumber(y),tonumber(z)
        if extra.finite(x) and extra.finite(y) and extra.finite(z)
            and math.abs(x)<20000 and math.abs(y)<20000 and math.abs(z)<5000 then return Vector(x,y,z) end
    end
    local function landing_key(team)
        return "fountain_landing_v1_team_" .. team
    end
    function extra.fountain_landing(me)
        local positions = fountains(me)
        local fountain = positions.enemy
        if not fountain then return end
        if positions.landing then return positions.landing end
        local saved = Config.ReadString("better_techies_combo", landing_key(positions.team), "")
        local point = read_point(saved)
        local recorded = Vector(6593.84,5985.25,384.00)
        if not point or dist_sq_2d(point,fountain)>landing_limit_sq then point = recorded end
        if dist_sq_2d(point,fountain)>landing_limit_sq then
            local center = positions.ally or Vector(0,0,0)
            local dx,dy = center.x-fountain.x,center.y-fountain.y
            local length = math.sqrt(dx*dx+dy*dy)
            if length<1 then return end
            point = make_ground_pos(fountain.x+dx*650/length,fountain.y+dy*650/length,fountain.z)
        end
        positions.landing = point
        return point
    end
    local function launch_range(me, jump, dagger)
        return math.min(get_cast_range(me,jump), extra.blink_range(me,dagger)-32)
    end
    local function approach_point(landing, origin, range, angle)
        local dx,dy = origin.x-landing.x,origin.y-landing.y
        local distance = math.sqrt(dx*dx+dy*dy)
        if distance < 1 then return origin end
        local length = math.max(range-96,range*0.5)
        local cos,sin = math.cos(angle),math.sin(angle)
        return make_ground_pos(landing.x+(dx*cos-dy*sin)*length/distance,
            landing.y+(dy*cos+dx*sin)*length/distance,landing.z)
    end
    local function start(me, now)
        local point = extra.fountain_landing(me)
        if not point then extra.notice("tc_fountain_missing"); log("enemy landing not found"); return end
        local jump = NPC.GetAbility(me, "techies_suicide")
        if not jump or Ability.GetLevel(jump)<1 or Ability.IsHidden(jump) then
            extra.notice("tc_fountain_jump_missing"); return
        end
        local dagger = equipped(me,BLINK_NAMES)
        if not equipped(me,protection_names) or not dagger then extra.notice("tc_fountain_items_missing"); return end
        local range = launch_range(me,jump,dagger)
        if range<=0 then extra.notice("tc_fountain_range_failed"); log("invalid jump or return range"); return end
        cancel_hero_orders(me)
        stop_combo()
        extra.reset_normal_input()
        local origin=Entity.GetAbsOrigin(me)
        run = {hero=me, point=point, phase="approach", since=now, control=ui.fountain_control:Get(),
            route_origin=origin, route_at=now, route_angle=1}
        extra.fountain_point = point
        state.step, state.cast_mode = 80, 1
        state.cast_point, state.aim_pos = point, point
        log("start: fountain sequence")
    end
    local function protect(me, now)
        if NPC.HasState(me,Enum.ModifierState.MODIFIER_STATE_ATTACK_IMMUNE) then run.protected = true; return end
        if (run.protection_attempts or 0)>=2 or now<(run.try_protection_at or 0) or NPC.IsStunned(me)
            or NPC.HasState(me,Enum.ModifierState.MODIFIER_STATE_MUTED) then return end
        local item = get_ready_item(me,protection_names)
        if not item or Ability.IsInAbilityPhase(item) then return end
        run.protection_attempts = (run.protection_attempts or 0)+1
        run.try_protection_at = now+0.2+NetChannel.GetAvgLatency()*2
        if (Ability.GetBehavior(item) & Enum.AbilityBehavior.DOTA_ABILITY_BEHAVIOR_UNIT_TARGET) ~= 0 then
            Ability.CastTarget(item, me, false, true, true, "tc_fountain_protect")
        else
            Ability.CastNoTarget(item, false, true, true, "tc_fountain_protect")
        end
        log("self protection: "..Ability.GetName(item))
    end
    local function process(me, now)
        local origin = Entity.GetAbsOrigin(me)
        local in_flight = NPC.HasModifier(me, "modifier_techies_suicide_leap")
        if run.phase=="approach" then
            if now-run.since>45 then finish("approach timeout","tc_fountain_range_failed"); return end
            local jump = NPC.GetAbility(me,"techies_suicide")
            local dagger = equipped(me,BLINK_NAMES)
            if not jump or not dagger or not equipped(me,protection_names) then finish("missing dive items", "tc_fountain_items_missing"); return end
            local range = launch_range(me,jump,dagger)
            if range<=0 then finish("invalid jump or return range", "tc_fountain_range_failed"); return end
            local in_range = dist_sq_2d(origin,run.point)<=range^2
            if not in_range then
                run.in_range=false
                if now-run.route_at>=1.5 then
                    if dist_sq_2d(origin,run.route_origin)<72^2 then
                        run.route_angle=math.min(run.route_angle+1,5)
                    end
                    run.route_origin,run.route_at=origin,now
                    run.approach=nil
                end
                if not run.approach then
                    local angles={0,0.24,-0.24,0.52,-0.52}
                    run.approach=approach_point(run.point,run.route_origin,range,angles[run.route_angle])
                end
                if not NPC.IsStunned(me) and not NPC.IsChannellingAbility(me) and not in_flight then extra.move(me,run.approach) end
                return
            end
            if not run.in_range then cancel_hero_orders(me); run.in_range=true; run.ready_at=now+0.04; return end
            if now<run.ready_at or in_flight or Ability.IsInAbilityPhase(jump) or NPC.IsSilenced(me) or NPC.IsStunned(me) or NPC.IsChannellingAbility(me)
                or NPC.HasState(me,Enum.ModifierState.MODIFIER_STATE_MUTED) then return end
            local protection=get_ready_item(me,protection_names)
            local mana=NPC.GetMana(me)
            if protection and mana<Ability.GetManaCost(jump)+Ability.GetManaCost(protection)+Ability.GetManaCost(dagger) then
                extra.notice("tc_fountain_mana"); return
            end
            if not protection or not get_ready_item(me,BLINK_NAMES) or not Ability.IsCastable(jump,mana) then
                extra.notice("tc_fountain_wait"); return
            end
            run.start,run.jump=make_ground_pos(origin.x,origin.y,origin.z),jump
            state.fountain_mine_reserve = Ability.GetManaCost(dagger)
            run.phase,run.leap_seen,run.launch_at="flight",false,now
            run.attempts=(run.attempts or 0)+1
            run.confirm_until=now+Ability.GetCastPoint(jump)+NPC.GetTimeToFacePosition(me,run.point)+0.8+NetChannel.GetAvgLatency()*2
            state.cast_start_at=now
            Ability.CastPosition(jump,run.point,false,true,true,"tc_fountain_jump")
            return
        end
        if run.phase=="flight" then
            if in_flight then
                run.leap_seen=true
                protect(me,now)
                if run.protected and NPC.HasState(me,Enum.ModifierState.MODIFIER_STATE_ATTACK_IMMUNE) then
                    plant_mine(me,nil)
                end
                return
            elseif run.leap_seen or (state.landed_at and state.landed_at>=run.launch_at) then
                local mine = NPC.GetAbility(me, "techies_land_mines")
                local remaining = math.max(0, extra.mine_goal(me, mine) - state.mines_planted)
                local cooldown_left = math.max(0, extra.mine_ready_time() - now)
                local mine_time = 1.05 + extra.mine_wave_time(remaining, mine) + cooldown_left + NetChannel.GetAvgLatency()*2
                run.phase,run.mine_until="mines",now+math.min(mine_time,extra.mine_budget())
                state.mine_center=run.point
                log("landed")
            elseif not extra.valid_ability(run.jump) then
                finish("Blast Off unavailable after launch","tc_fountain_jump_failed")
                return
            else
                if now<=run.confirm_until or (Ability.IsInAbilityPhase(run.jump) and now<=run.confirm_until+2) then return end
                if run.attempts<2 and Ability.IsCastable(run.jump,NPC.GetMana(me)) then
                    run.phase,run.ready_at="approach",now+0.15
                else
                    finish("Blast Off not confirmed","tc_fountain_jump_failed")
                end
                return
            end
        end
        if run.phase=="mines" then
            if not run.protected and now<run.mine_until then
                protect(me,now)
                if now<(run.try_protection_at or 0) and not run.protected then return end
            end
            local protected = NPC.HasState(me,Enum.ModifierState.MODIFIER_STATE_ATTACK_IMMUNE)
            if protected and now<run.mine_until and not NPC.IsSilenced(me) then
                plant_mine(me,nil)
                local mine_ab = NPC.GetAbility(me,"techies_land_mines")
                if state.mine_pending or (not state.mines_failed and state.mines_planted<extra.mine_goal(me, mine_ab)) then return end
            end
            run.phase,run.exit_until="exit",now+4.5+NetChannel.GetAvgLatency()*2
            log(string.format("mines confirmed: %d/%d; returning with Blink",state.mines_planted,extra.mine_count()))
        end
        if now>=run.exit_until then finish("return timeout","tc_fountain_return_failed"); return end
        if run.blink_sent then
            if dist_sq_2d(origin,run.start)<=96^2 then finish("returned to starting point"); return end
            if now<run.blink_sent+0.6+NetChannel.GetAvgLatency()*2 then return end
            run.blink_sent=nil
        end
        if NPC.IsStunned(me) or NPC.HasState(me,Enum.ModifierState.MODIFIER_STATE_MUTED)
            or NPC.HasState(me,Enum.ModifierState.MODIFIER_STATE_ROOTED) or state.mine_pending then return end
        local dagger=get_ready_item(me,BLINK_NAMES)
        if not dagger then return end
        local range=extra.blink_range(me,dagger)
        if range<=0 or dist_sq_2d(origin,run.start)>range^2 then return end
        run.blink_sent=now
        Ability.CastPosition(dagger,run.start,false,true,true,"tc_fountain_blink")
    end
    function extra.cancel_fountain(reason)
        if run then finish(reason) end
        held,completed=false,false
    end
    function extra.update_fountain(me)
        local now = GameRules.GetGameTime()
        local down=extra.bind_down(ui.fountain_key)
        local captured = Input.IsInputCaptured()
        local pressed = down and not held and not captured
        held = down
        local mode = run and run.control or ui.fountain_control:Get()
        if run and run.phase=="approach" and (captured or mode==0 and not down or mode==1 and pressed) then
            cancel_hero_orders(me)
            finish("cancelled before jump")
            return true
        end
        if not down then completed=false end
        if not run and (pressed or mode==0 and down and not completed and not captured) then
            if pressed then completed=false end
            if not completed then
                local ok,err=pcall(start,me,now)
                if not ok then log("start error: "..tostring(err)); finish("Lua error", "tc_fountain_range_failed") end
                if not run then completed=true end
            end
        end
        if run then
            if run.hero~=me or now<run.since then finish("hero or clock changed"); return true end
            local ok,err=pcall(process,me,now)
            if not ok then log("Lua error: "..tostring(err)); finish("Lua error", "tc_fountain_range_failed") end
            return true
        end
        return down and not captured
    end
end

function extra.can_blink_out(me, target, my_pos, target_mines, now)
    local valid_alive = is_valid_target(target) and Entity.IsAlive(target)
    local not_immune = valid_alive and not is_magic_immune(target)
    local single_ok = not_immune and not is_lotus_reflected(target)
        and (not is_linkens_protected(target) or extra.is_linken_waiting(target, now))
    local hex_pending = single_ok and ui.use_items:Get("Hex")
        and has_item_in_inventory(me, ITEM_NAMES.Hex)
        and not is_item_on_cooldown(me, ITEM_NAMES.Hex)
    local eblade_pending = single_ok and ui.use_items:Get("Ethereal Blade")
        and has_item_in_inventory(me, ITEM_NAMES["Ethereal Blade"])
        and not is_item_on_cooldown(me, ITEM_NAMES["Ethereal Blade"])
    local dagon_pending = single_ok and ui.use_items:Get("Dagon")
        and has_item_in_inventory(me, ITEM_NAMES.Dagon)
        and not is_item_on_cooldown(me, ITEM_NAMES.Dagon)
    local root_pending = (state.root_pending ~= nil)
        or (state.root_cast_at ~= nil and (now - state.root_cast_at < 0.15))
    if not root_pending and not state.done.tazer_root and extra.tazer_root_enabled() and not_immune then
        local tazer_ok = ui.mode:Get() == 0 or state.tazer_confirmed or state.done.tazer
            or NPC.HasModifier(me, "modifier_techies_reactive_tazer")
            or get_ready_ability(me, "techies_reactive_tazer", "Reactive Tazer") == nil
        if tazer_ok then
            local gleipnir = get_ready_item(me, ITEM_NAMES.Gleipnir)
            local atos = (not gleipnir and single_ok)
                and get_ready_item(me, ITEM_NAMES["Rod of Atos"]) or nil
            local root_ab = gleipnir or atos
            if root_ab and dist_sq_2d(my_pos, Entity.GetAbsOrigin(target)) <= (get_cast_range(me, root_ab) + 100)^2 then
                root_pending = true
            end
        end
    end
    local bt_ready = ui.use_items:Get("Bloodthorn") and get_ready_item(me, ITEM_NAMES.Bloodthorn) or nil
    local oc_ready = (not bt_ready and ui.use_items:Get("Orchid")) and get_ready_item(me, ITEM_NAMES.Orchid) or nil
    local sil_item_ready = bt_ready or oc_ready
    local sil_id_ready = bt_ready and "Bloodthorn" or "Orchid"
    local already_silenced = valid_alive and (NPC.HasModifier(target, "modifier_bloodthorn_debuff") or NPC.HasModifier(target, "modifier_orchid_malevolence_debuff"))
    local sil_pending = single_ok and not state.done[sil_id_ready] and sil_item_ready ~= nil
        and not (sil_id_ready == "Orchid" and already_silenced)
    local tazer_in_range = valid_alive and dist_sq_2d(my_pos, Entity.GetAbsOrigin(target)) <= 500 * 500
    local tazer_pending = ui.detonate:Get()
        and NPC.HasModifier(me, "modifier_techies_reactive_tazer")
        and valid_alive
        and (not state.done.detonate and tazer_in_range or (state.done.detonate and state.tazer_detonate_at and (now - state.tazer_detonate_at < 0.20)))
    local bomb_pending = not state.done.bomb
        and ui.abilities:Get("Sticky Bomb")
        and get_ready_ability(me, "techies_sticky_bomb", "Sticky Bomb") ~= nil
    local mines_pending = not state.mines_failed
        and (state.mine_pending or state.mines_planted < target_mines)
        and (now < state.mine_timeout)
        and valid_alive
    local mad_ab = NPC.GetAbility(me, "techies_mutually_assured_destruction")
    local det_ab = NPC.GetAbility(me, "techies_focused_detonate")
    local mad_can_cast = ui.use_mad:Get() and not state.done.mad
        and mad_ab and not Ability.IsHidden(mad_ab) and Ability.IsReady(mad_ab)
        and NPC.GetMana(me) >= Ability.GetManaCost(mad_ab)
        and valid_alive
    local mad_in_phase = mad_ab and Ability.IsInAbilityPhase(mad_ab)
    local mad_waiting_detonate = state.done.mad and not state.done.mad_detonate and state.mad_cast_at and (now - state.mad_cast_at < 2.0)
    local mad_needs_detonate = not state.done.mad_detonate and det_ab and not Ability.IsHidden(det_ab)
    local mad_pending = ui.use_mad:Get() and (mad_can_cast or mad_in_phase or mad_waiting_detonate or mad_needs_detonate)
    return not hex_pending and not root_pending and not eblade_pending and not dagon_pending
        and not sil_pending and not tazer_pending and not bomb_pending and not mines_pending
        and not state.mine_pending and not mad_pending
end

function script.OnUpdate()
    local me = Heroes.GetLocal()
    if not ui.enable:Get() or not extra.valid_npc(me) or not Entity.IsAlive(me) or NPC.GetUnitName(me) ~= "npc_dota_hero_techies" then
        extra.reset_normal_input()
        extra.cancel_fountain("disabled or hero unavailable")
        if state.step > 0 or state.blink_entry or state.tazer_entry or state.hex_pending then
            cancel_hero_orders(me)
            stop_combo()
        end
        return
    end

    if GameRules.IsPaused() then return end
    local tracking_now=GameRules.GetGameTime()
    if state.step==0 and not Input.IsInputCaptured()
        and (not tracker.next_at or tracking_now<tracker.next_at-1 or tracking_now>=tracker.next_at) then
        tracker.next_at=tracking_now+0.05
        local hovered=Input.GetNearestHeroToCursor(Entity.GetTeamNum(me),Enum.TeamType.TEAM_ENEMY)
        if is_valid_target(hovered) then update_target_tracker(hovered) end
    end
    extra.poll_mine_cast(me, GameRules.GetGameTime())
    if extra.update_fountain(me) then
        extra.reset_normal_input()
        return
    end
    extra.poll_linken(me,tracking_now)
    extra.track_landing(me)
    extra.update_barrels(me, GameRules.GetGameTime())
    if Input.IsInputCaptured() then
        extra.normal_input=extra.normal_input or {}
        extra.normal_input.held=extra.normal_key_down()
        return
    end
    local is_testing = state.test_active_until and GameRules.GetGameTime() < state.test_active_until
    local key_down = extra.normal_combo_down() or is_testing
    if not key_down then
        state.completed = false
        state.use_custom = nil
        if state.step > 0 or state.blink_entry or state.tazer_entry or state.hex_pending then
            cancel_hero_orders(me)
            stop_combo()
        end
        return
    end

    if state.completed or extra.review_blast(me, tracking_now) then
        return
    end
    if state.use_custom == nil then state.use_custom = ui.custom_order:Get() end
    if state.step == 0 then
        if ui.mode:Get() == 0 and not ui.blink_entry:Get() and not state.blink_entry then
            local pre_target = (is_testing and state.test_target and is_valid_target(state.test_target) and state.test_target)
                or Input.GetNearestHeroToCursor(Entity.GetTeamNum(me), Enum.TeamType.TEAM_ENEMY)
            if state.hex_pending or extra.aggressive_hex_ready(me, pre_target, tracking_now, 0) then
                if extra.aggressive_hex(me, pre_target, tracking_now, true) then return end
            end
        end
        if extra.update_tazer_entry(me,tracking_now,is_testing) then return end
        if extra.update_blink_entry(me,is_testing) then return end
    end

    if state.use_custom and state.step ~= 10 then
        extra.ordered_update(me, is_testing)
        return
    end

    local my_pos = Entity.GetAbsOrigin(me)
    local current_time = GameRules.GetGameTime()
    if state.step == 0 then
        state.cast_mode = ui.cast_mode:Get()
        state.combo_end_at = current_time + 35 + extra.mine_budget() * 2
    end
    if state.combo_end_at and current_time > state.combo_end_at and state.step ~= 10 then
        extra.finish()
        return
    end
    if extra.mode() ~= 2 and state.step ~= 10 then
        extra.point_update(me)
        return
    end

    if state.step == 0 then
        local entry_target = extra.blink_entry_target()
        if entry_target then
            state.target = entry_target
        elseif is_testing and state.test_target and is_valid_target(state.test_target) then
            state.target = state.test_target
        else
            state.target = Input.GetNearestHeroToCursor(Entity.GetTeamNum(me), Enum.TeamType.TEAM_ENEMY)
        end
        if not is_valid_target(state.target) then
            state.target = nil
            return
        end
        local target_pos = Entity.GetAbsOrigin(state.target)
        local in_leap = NPC.HasModifier(me, "modifier_techies_suicide_leap")
        local check_pos = in_leap and (state.manual_blast_pos or my_pos) or my_pos
        if (check_pos.x - target_pos.x)^2 + (check_pos.y - target_pos.y)^2 > 2000 * 2000 then
            state.target = nil
            return
        end

        local saved_test_until = state.test_active_until
        local saved_test_tgt = state.test_target
        reset_combo_state(true)
        state.test_active_until = saved_test_until
        state.test_target = saved_test_tgt
        state.step = 1
        state.next_at = 0
    end

    local target = state.target
    if extra.valid_npc(target) and Entity.IsAlive(target) then
        update_target_tracker(target)
    elseif state.step <= 1 and extra.mode() ~= 2 then
        local cursor_target = Input.GetNearestHeroToCursor(Entity.GetTeamNum(me), Enum.TeamType.TEAM_ENEMY)
        if is_valid_target(cursor_target) then
            local tp = Entity.GetAbsOrigin(cursor_target)
            if (my_pos.x - tp.x)^2 + (my_pos.y - tp.y)^2 <= 1600 * 1600 then
                state.target = cursor_target
                target = cursor_target
                update_target_tracker(target)
            end
        end
    end

    if state.step < 10 and not is_valid_target(target) then
        local blast=NPC.GetAbility(me,"techies_suicide")
        if NPC.HasModifier(me,"modifier_techies_suicide_leap") or blast and Ability.IsInAbilityPhase(blast) then return end
        if state.committed and ui.blink_out:Get() then
            extra.start_blink_out(GameRules.GetGameTime())
        else
            cancel_hero_orders(me)
            state.completed=state.committed
            return stop_combo()
        end
    end

    local now = GameRules.GetGameTime()
    if state.step~=10 then
        if extra.aggressive_hex(me,target,now) then return end
        extra.aggressive_root(me,target,now)
        if extra.is_linken_casting(now) then return end
    end
    if now<state.next_at then return end

    local mad_ab = NPC.GetAbility(me, "techies_mutually_assured_destruction")
    if mad_ab and Ability.IsInAbilityPhase(mad_ab) then return end

    local bomb_ab = NPC.GetAbility(me, "techies_sticky_bomb")
    if bomb_ab and Ability.IsInAbilityPhase(bomb_ab) then return end
    if NPC.HasModifier(me, "modifier_techies_reactive_tazer") then
        state.tazer_confirmed = true
    elseif state.done.tazer and not state.tazer_confirmed and not state.done.detonate
        and state.tazer_cast_at and (now - state.tazer_cast_at > 0.30) and (state.tazer_attempts or 0) < 3 then
        if get_ready_ability(me, "techies_reactive_tazer") then
            state.done.tazer = nil
            state.tazer_cast_at = nil
        else
            local raw_tz = NPC.GetAbility(me, "techies_reactive_tazer")
            if raw_tz and Ability.GetCooldown(raw_tz) > 0 then state.tazer_confirmed = true end
        end
    end
    if state.step < 10 then extra.try_tazer_root(me, target, now) end

    local det_ab = NPC.GetAbility(me, "techies_focused_detonate")
    local det_hidden = not det_ab or Ability.IsHidden(det_ab)
    if state.done.mad and not state.done.mad_detonate and state.mad_cast_at and (now - state.mad_cast_at > 1.2) then
        if mad_ab and not Ability.IsHidden(mad_ab) and Ability.GetCooldown(mad_ab) == 0 and not Ability.IsInAbilityPhase(mad_ab) and det_hidden then
            state.done.mad = nil
        end
    end

    local target_pos = target and Entity.GetAbsOrigin(target) or my_pos
    local combo_mode = ui.mode:Get()

    if state.step>=3 and state.step<=6 and extra.max_damage_setup(me,target,now) then return end

    if state.step == 1 then
        local in_leap = NPC.HasModifier(me, "modifier_techies_suicide_leap")
        if in_leap then
            state.committed = true
            state.did_leap = true
            if not state.leap_start then
                state.leap_start = now
            end
            local mod = NPC.GetModifier(me, "modifier_techies_suicide_leap")
            if mod then
                local die_time = Modifier.GetDieTime(mod)
                if die_time and die_time > now then
                    state.land_at = die_time
                end
            end
            state.aim_pos = target_pos or state.manual_blast_pos or my_pos
            state.mine_center = target_pos or state.manual_blast_pos or my_pos
            state.step = 3
            return
        end

        local raw_blast = NPC.GetAbility(me, "techies_suicide")
        if raw_blast and Ability.IsInAbilityPhase(raw_blast) then
            state.committed = true
            state.aim_pos = target_pos or state.manual_blast_pos or my_pos
            state.mine_center = target_pos or state.manual_blast_pos or my_pos
            state.deadline = now + 1.5
            state.step = 2
            pause_action(0.06)
            return
        end
        local blast_range = raw_blast and get_cast_range(me, raw_blast) or 1000
        local dist_to_target = math.sqrt((target_pos.x - my_pos.x)^2 + (target_pos.y - my_pos.y)^2)

        if dist_to_target <= blast_range + 250 then
            try_use_soul_ring(me)
        end

        local blast_ab = get_ready_ability(me, "techies_suicide", "Blast Off")
        local raw_level = raw_blast and Ability.GetLevel(raw_blast) or 0
        local raw_cd = raw_blast and Ability.GetCooldown(raw_blast) or 0
        local want_blast = ui.abilities:Get("Blast Off") and raw_blast and raw_level > 0 and raw_cd == 0 and not Ability.IsHidden(raw_blast)

        if want_blast and not blast_ab and state.done.soul_ring then
            if not state.blast_wait_until then
                state.blast_wait_until = now + 0.35
            end
            if now < state.blast_wait_until then
                pause_action(0.06)
                return
            end
            state.step = 6
            return
        end

        if blast_ab then
            local goal, reachable, forecast, eta = predict_blast_pos(target,blast_ab)
            if not reachable then
                extra.move(me,forecast or target_pos)
                pause_action(0.06)
                return
            end
            extra.event_log("Predict",string.format("Blast Off t=%.2f lead=%.0f",eta,math.sqrt(dist_sq_2d(target_pos,goal))))
            state.step=2
            state.deadline=extra.begin_blast(me,blast_ab,goal,goal,now,eta,target)
        else
            state.step=6
            extra.event_log("Blast", "unavailable at combo start; using ground sequence")
        end
    elseif state.step == 2 then
        if NPC.HasModifier(me,"modifier_techies_suicide_leap") or state.did_leap then
            state.did_leap = true
            state.leap_start = state.leap_start or now
            state.step = 3
            return
        end
        local blast=NPC.GetAbility(me,"techies_suicide")
        if now<state.deadline or (blast and Ability.IsInAbilityPhase(blast) and now<state.deadline+0.8) then return end
        if (state.blast_attempts or 0)<2 and get_ready_ability(me,"techies_suicide","Blast Off") then
            state.step=1
            return
        end
        extra.event_log("Blast", "jump not confirmed; ending combo")
        extra.finish()
    elseif state.step == 3 then
        if not NPC.HasModifier(me, "modifier_techies_suicide_leap") then
            if not state.landed_at then
                state.landed_at = now
            end
            state.step = 4
            return
        end

        try_use_soul_ring(me)
        if combo_mode == 0 and (state.hex_pending or extra.aggressive_hex_ready(me, target, now, 320)) then
            return
        end
        try_cast_veil(me, target, target_pos)
        try_cast_shiva(me, target_pos)

        if try_break_linken(me, target) and extra.is_linken_casting(now) then return end

        if combo_mode == 0 then
            cast_item_id(me, target, "Hex")
            cast_item_id(me, target, "Ethereal Blade")
            if not extra.eblade_blocks_dagon(me, target, my_pos, target_pos, now, 0.22)
                and not is_item_on_cooldown(me, ITEM_NAMES.Dagon) and ui.use_items:Get("Dagon") then
                cast_item_id(me, target, "Dagon")
            end
            cast_item_id(me, target, "Bloodthorn")
            cast_item_id(me, target, "Orchid")
            cast_item_id(me, target, "Nullifier")
            cast_item_id(me, target, "Bloodslinger")
        end

        plant_mine(me,target)
        if combo_mode==0 then
            cast_tazer(me)
            if not extra.should_hold_slow_cast(me, target, now, state.mine_pending) and cast_bomb(me,target) then return end
        end

        if not NPC.HasModifier(me, "modifier_techies_suicide_leap") then
            if not state.landed_at then
                state.landed_at = now
            end
            state.step = 4
            return
        end
    elseif state.step == 4 then
        if state.mine_timeout == 0 then
            state.mine_timeout = now + extra.mine_budget()
        end
        if not state.step4_deadline or state.step4_deadline == 0 then
            state.step4_deadline = now + 3.0 + extra.mine_budget()
        end

        try_cast_veil(me, target, target_pos)
        try_cast_shiva(me, target_pos)

        if try_break_linken(me, target) and extra.is_linken_casting(now) then return end

        if combo_mode == 0 then
            cast_item_id(me, target, "Hex")
        end

        extra.continue_mines(me, target, now)
        cast_item_id(me, target, "Ethereal Blade")
        if not extra.eblade_blocks_dagon(me, target, my_pos, target_pos, now, 0.22)
            and not is_item_on_cooldown(me, ITEM_NAMES.Dagon) and ui.use_items:Get("Dagon") then
            cast_item_id(me, target, "Dagon")
        end

        cast_item_id(me, target, "Bloodthorn")
        cast_item_id(me, target, "Orchid")
        cast_item_id(me, target, "Nullifier")
        cast_item_id(me, target, "Bloodslinger")

        if combo_mode == 1 and extra.can_chain_hex(target, now) then
            cast_item_id(me, target, "Hex")
        end

        detonate_tazer(me, target_pos)

        local mine_ab = NPC.GetAbility(me, "techies_land_mines")
        local target_mines = extra.mine_goal(me, mine_ab, target)
        local mines_busy = not state.mines_failed
            and (state.mine_pending or state.mines_planted < target_mines)
            and now < state.mine_timeout

        if not state.mines_failed and state.mines_planted < target_mines and now < state.mine_timeout then
            plant_mine(me, target)
        end

        cast_tazer(me)
        detonate_tazer(me, target_pos)

        local hold_slow = extra.should_hold_slow_cast(me, target, now, mines_busy)
        if not hold_slow and cast_bomb(me, target) then return end

        try_detonate_mad(me)
        if not hold_slow and try_cast_mad(me, target, target_pos) then return end

        cast_item_id(me, target, "Spirit Vessel")
        cast_item_id(me, target, "Urn of Shadows")

        if not ui.blink_out:Get() and not state.done.sign and not state.mine_pending and state.mines_planted >= target_mines then
            local sign_ab = get_ready_ability(me, "techies_minefield_sign", "Minefield Sign")
            if sign_ab then
                Ability.CastPosition(sign_ab, my_pos)
                state.done.sign = true
                pause_action(0.08)
                return
            end
        end

        try_detonate_mad(me)

        local single_blocked = is_magic_immune(target) or is_lotus_reflected(target)
            or (is_linkens_protected(target) and not extra.is_linken_waiting(target, now))

        local dagon_done = not ui.use_items:Get("Dagon")
            or not has_item_in_inventory(me, ITEM_NAMES.Dagon)
            or is_item_on_cooldown(me, ITEM_NAMES.Dagon)
            or single_blocked

        local eblade_done = not ui.use_items:Get("Ethereal Blade")
            or not has_item_in_inventory(me, ITEM_NAMES["Ethereal Blade"])
            or is_item_on_cooldown(me, ITEM_NAMES["Ethereal Blade"])
            or single_blocked

        local mines_done = (not state.mine_pending and state.mines_planted >= target_mines)
            or state.mines_failed
            or now >= state.mine_timeout

        local raw_bomb_s4 = NPC.GetAbility(me, "techies_sticky_bomb")
        local bomb_confirming = state.done.bomb and state.bomb_cast_at and (now - state.bomb_cast_at < 0.30)
            and raw_bomb_s4 and Ability.GetCooldown(raw_bomb_s4) == 0
        local bomb_done = (state.done.bomb and not bomb_confirming)
            or not ui.abilities:Get("Sticky Bomb")
            or not get_ready_ability(me, "techies_sticky_bomb", "Sticky Bomb")

        local mad_ab_s4 = NPC.GetAbility(me, "techies_mutually_assured_destruction")
        local mad_done = not ui.use_mad:Get()
            or state.done.mad
            or not mad_ab_s4
            or Ability.IsHidden(mad_ab_s4)
            or not Ability.IsReady(mad_ab_s4)

        if (dagon_done and eblade_done and mines_done and bomb_done and mad_done and not hold_slow) or (now >= state.step4_deadline) then
            state.step = 5
        end
    elseif state.step == 5 then
        if not state.step5_deadline or state.step5_deadline == 0 then
            state.step5_deadline = now + (ui.use_mad:Get() and 4.5 or 3.0) + extra.mine_budget()
        end

        local mine_ab = NPC.GetAbility(me, "techies_land_mines")
        local target_mines = extra.mine_goal(me, mine_ab, target)
        local mines_done_s5 = (not state.mine_pending and state.mines_planted >= target_mines)
            or state.mines_failed
            or now >= state.mine_timeout

        try_detonate_mad(me)
        local mad_wait_s5 = ui.use_mad:Get() and state.done.mad and not state.done.mad_detonate
            and state.mad_cast_at and (now - state.mad_cast_at < 1.8)
        if ui.refresher:Get() and not state.refreshed and mines_done_s5
            and not state.hex_pending and not state.root_pending and not mad_wait_s5 then
            local ref = get_ready_item(me, REFRESHER_NAMES)
            if ref then
                Ability.CastNoTarget(ref, false, true, true, "tc_refresher")
                reset_combo_state(true)
                state.refreshed = true
                state.committed = true
                pause_action(0.15)
                state.step = 1
                return
            end
        end

        try_cast_veil(me, target, target_pos)
        try_cast_shiva(me, target_pos)
        if try_break_linken(me, target) and extra.is_linken_casting(now) then return end

        if not state.done.Hex and ui.use_items:Get("Hex") and extra.can_chain_hex(target, now) then
            cast_item_id(me, target, "Hex")
        end

        detonate_tazer(me, target_pos)

        if ui.use_items:Get("Ethereal Blade") and is_valid_target(target) then
            cast_item_id(me, target, "Ethereal Blade")
        end
        if not extra.eblade_blocks_dagon(me, target, my_pos, target_pos, now, 0.22)
            and not is_item_on_cooldown(me, ITEM_NAMES.Dagon) and ui.use_items:Get("Dagon") and is_valid_target(target) then
            cast_item_id(me, target, "Dagon")
        end

        cast_item_id(me, target, "Bloodslinger")

        local mines_busy_s5 = not state.mines_failed
            and (state.mine_pending or state.mines_planted < target_mines)
            and now < state.mine_timeout
        if not state.mines_failed and state.mines_planted < target_mines and now < state.mine_timeout then
            plant_mine(me, target)
        end

        local hold_slow_s5 = extra.should_hold_slow_cast(me, target, now, mines_busy_s5)
        if not hold_slow_s5 and not state.done.bomb and is_valid_target(target) then
            if cast_bomb(me, target) then return end
        end

        try_detonate_mad(me)
        if not hold_slow_s5 and try_cast_mad(me, target, target_pos) then return end

        if ui.blink_out:Get() then
            if extra.can_blink_out(me, target, my_pos, target_mines, now) or (now >= state.step5_deadline) then
                extra.start_blink_out(now)
                return
            end
        end

        if try_detonate_mad(me) then return end
        if not is_valid_target(target) or not Entity.IsAlive(target) then
            if state.committed and ui.blink_out:Get() then
                extra.start_blink_out(now)
                return
            end
            if state.committed then
                state.completed = true
            end
            return stop_combo()
        end

        try_auto_attack(me, target)
    elseif state.step == 6 then
        if NPC.HasModifier(me, "modifier_techies_suicide_leap") then
            state.committed = true
            state.did_leap = true
            if not state.leap_start then
                state.leap_start = now
            end
            local mod = NPC.GetModifier(me, "modifier_techies_suicide_leap")
            if mod then
                local die_time = Modifier.GetDieTime(mod)
                if die_time and die_time > now then
                    state.land_at = die_time
                end
            end
            state.aim_pos = target_pos or state.manual_blast_pos or my_pos
            state.mine_center = target_pos or state.manual_blast_pos or my_pos
            state.step = 3
            return
        end
        if try_detonate_mad(me) then return end
        if not is_valid_target(target) or not Entity.IsAlive(target) then
            if state.committed and ui.blink_out:Get() then
                extra.start_blink_out(now)
                return
            end
            if state.committed then
                state.completed = true
            end
            return stop_combo()
        end

        if not state.step6_start_at then
            state.step6_start_at = now
        end
        if state.mine_timeout == 0 then
            state.mine_timeout = now + extra.mine_budget()
        end

        if now - state.step6_start_at > 5.0 + extra.mine_budget() then
            if state.committed then
                state.completed = true
            end
            return stop_combo()
        end

        local target_pos = Entity.GetAbsOrigin(target)
        local dx, dy = target_pos.x - my_pos.x, target_pos.y - my_pos.y
        local dist = math.sqrt(dx * dx + dy * dy)

        if dist > 1600 then
            if state.committed then
                state.completed = true
            end
            return stop_combo()
        end

        if dist <= 900 then
            try_use_soul_ring(me)
        end

        try_cast_veil(me, target, target_pos)
        try_cast_shiva(me, target_pos)
        cast_tazer(me)

        if is_linkens_protected(target) and not is_lotus_reflected(target) then
            if try_break_linken(me, target) and extra.is_linken_casting(now) then return end
            if not extra.is_linken_waiting(target, now) then
                local br_item = extra.has_ready_linken_breaker(me, target)
                if br_item then
                    extra.move(me, target_pos)
                    pause_action(0.06)
                    return
                end
            end
        end

        local need_walk = false
        if not state.done.Hex and ui.use_items:Get("Hex") and extra.can_chain_hex(target, now) then
            local hex_item = get_ready_item(me, ITEM_NAMES.Hex)
            if hex_item then
                local hex_r = get_cast_range(me, hex_item) + (combo_mode == 0 and 0 or 150)
                if dist <= hex_r then
                    cast_item_id(me, target, "Hex")
                else
                    need_walk = true
                end
            end
        end

        local bt_s6 = ui.use_items:Get("Bloodthorn") and get_ready_item(me, ITEM_NAMES.Bloodthorn) or nil
        local oc_s6 = (not bt_s6 and ui.use_items:Get("Orchid")) and get_ready_item(me, ITEM_NAMES.Orchid) or nil
        local sil_item = bt_s6 or oc_s6
        local sil_id = bt_s6 and "Bloodthorn" or "Orchid"
        if not state.done[sil_id] and sil_item then
            local sil_r = get_cast_range(me, sil_item) + 150
            if dist <= sil_r then
                cast_item_id(me, target, sil_id)
            else
                need_walk = true
            end
        end

        cast_item_id(me, target, "Nullifier")
        cast_item_id(me, target, "Ethereal Blade")
        if not extra.eblade_blocks_dagon(me, target, my_pos, target_pos, now, 0.25)
            and not is_item_on_cooldown(me, ITEM_NAMES.Dagon) and ui.use_items:Get("Dagon") then
            cast_item_id(me, target, "Dagon")
        end

        cast_item_id(me, target, "Bloodslinger")

        local mine_ab = NPC.GetAbility(me, "techies_land_mines")
        local target_mines = extra.mine_goal(me, mine_ab, target)
        local mines_busy_s6 = not state.mines_failed
            and (state.mine_pending or state.mines_planted < target_mines)
            and now < state.mine_timeout
        if not state.mines_failed and state.mines_planted < target_mines and now < state.mine_timeout then
            plant_mine(me, target)
            local mine_r = get_cast_range(me, mine_ab) + 25
            if not state.mine_pending and now >= extra.mine_ready_time() and dist > mine_r then
                need_walk = true
            end
        end

        local hold_slow_s6 = extra.should_hold_slow_cast(me, target, now, mines_busy_s6)
        local bomb_ab = get_ready_ability(me, "techies_sticky_bomb", "Sticky Bomb")
        if not hold_slow_s6 and not state.done.bomb and bomb_ab then
            if cast_bomb(me, target) then return end
            if dist > get_cast_range(me, bomb_ab) then
                need_walk = true
            end
        end

        try_detonate_mad(me)
        if not hold_slow_s6 and try_cast_mad(me, target, target_pos) then return end

        detonate_tazer(me, target_pos)

        cast_item_id(me, target, "Spirit Vessel")
        cast_item_id(me, target, "Urn of Shadows")

        if not ui.blink_out:Get() and not state.done.sign and not state.mine_pending and state.mines_planted >= target_mines then
            local sign_ab = get_ready_ability(me, "techies_minefield_sign", "Minefield Sign")
            if sign_ab then
                Ability.CastPosition(sign_ab, my_pos)
                state.done.sign = true
                pause_action(0.08)
                return
            end
        end

        try_detonate_mad(me)

        local mines_done_s6 = (not state.mine_pending and state.mines_planted >= target_mines)
            or state.mines_failed
            or now >= state.mine_timeout

        local mad_wait_s6 = ui.use_mad:Get() and state.done.mad and not state.done.mad_detonate
            and state.mad_cast_at and (now - state.mad_cast_at < 1.8)
        if ui.refresher:Get() and not state.refreshed and mines_done_s6
            and not state.hex_pending and not state.root_pending and not mad_wait_s6 then
            local ref = get_ready_item(me, REFRESHER_NAMES)
            if ref then
                Ability.CastNoTarget(ref, false, true, true, "tc_refresher")
                reset_combo_state(true)
                state.refreshed = true
                state.committed = true
                pause_action(0.15)
                state.step = 1
                return
            end
        end

        if need_walk then
            extra.move(me, target_pos)
            pause_action(0.06)
            return
        end

        try_auto_attack(me, target)

        if not NPC.IsAttacking(me) and dist > NPC.GetAttackRange(me) + 50 then
            extra.move(me, target_pos)
        end

        if ui.blink_out:Get() then
            local step6_timeout = state.step6_start_at and (now - state.step6_start_at >= (ui.use_mad:Get() and 4.5 or 3.0) + extra.mine_budget())
            if extra.can_blink_out(me, target, my_pos, target_mines, now) or step6_timeout then
                extra.start_blink_out(now)
                return
            end
        end
    elseif state.step == 10 then
        local mad_ab = NPC.GetAbility(me, "techies_mutually_assured_destruction")
        local det_ab = NPC.GetAbility(me, "techies_focused_detonate")
        if (mad_ab and Ability.IsInAbilityPhase(mad_ab))
            or (det_ab and not Ability.IsHidden(det_ab) and Ability.IsInAbilityPhase(det_ab)) then
            return
        end
        if is_valid_target(target) and ui.use_mad:Get() and state.done.mad and not state.done.mad_detonate
            and state.mad_cast_at and (now - state.mad_cast_at < 1.0) and det_ab and Ability.IsHidden(det_ab) then
            return
        end
        if try_detonate_mad(me) then
            pause_action(0.05)
            return
        end

        local sent = state.blink_out_sent
        if sent then
            local moved_out = dist_sq_2d(my_pos, sent.origin) >= 180 * 180
            local used_out = extra.valid_ability(sent.dagger) and Ability.GetCooldown(sent.dagger) > (sent.cd or 0) + 3.5
            if moved_out or used_out then
                state.completed = true
                stop_combo()
                return
            end
            if now < sent.until_at then
                return
            end
            state.blink_out_sent = nil
        end

        if not has_item_in_inventory(me, BLINK_NAMES) then
            state.completed = true
            stop_combo()
            return
        end

        local dst = get_escape_pos(me)
        local dagger = get_ready_item(me, BLINK_NAMES)
        if dagger and dst and not NPC.IsStunned(me) and not NPC.IsChannellingAbility(me)
            and not NPC.HasState(me, Enum.ModifierState.MODIFIER_STATE_ROOTED)
            and not NPC.HasState(me, Enum.ModifierState.MODIFIER_STATE_MUTED) then
            local dx, dy = dst.x - my_pos.x, dst.y - my_pos.y
            local dist = math.sqrt(dx * dx + dy * dy)
            if dist > 20 then
                local max_range = extra.blink_range(me, dagger)
                local blink_dist = math.min(dist, math.max(100, (max_range > 0 and max_range or 1200) - 25))
                local bx = my_pos.x + dx / dist * blink_dist
                local by = my_pos.y + dy / dist * blink_dist
                local blink_pos = make_ground_pos(bx, by, my_pos.z)
                state.blink_out_sent = {
                    origin = my_pos,
                    dagger = dagger,
                    cd = Ability.GetCooldown(dagger),
                    until_at = now + 0.35 + NetChannel.GetAvgLatency() * 2,
                }
                Ability.CastPosition(dagger, blink_pos, false, true, true, "tc_blink")
                return
            end
        end

        if now > state.blink_until then
            state.completed = true
            stop_combo()
            return
        end

        if dst then
            extra.move(me, dst)
            pause_action(0.05)
        elseif is_valid_target(target) and Entity.IsAlive(target) then
            try_auto_attack(me, target)
        end
    end
end

local function draw_ground_circle(center, radius, color, thickness, segments)
    if not center or not extra.finite(center.x) or not extra.finite(center.y) or not extra.finite(center.z) or not extra.finite(radius) then return end
    segments = segments or 48
    thickness = thickness or 1.5
    local cache = extra.visual.circles
    local now = GameRules.GetGameTime()
    local frame = GlobalVars.GetFrameCount()
    local record, oldest
    for i,entry in ipairs(cache) do
        if entry.x==center.x and entry.y==center.y and entry.z==center.z and entry.radius==radius and entry.segments==segments then
            record=entry
            break
        end
        if not oldest or entry.used < cache[oldest].used then oldest=i end
    end
    if not record then
        record={x=center.x,y=center.y,z=center.z,radius=radius,segments=segments,points={},used=frame}
        if #cache < 24 then cache[#cache+1]=record else cache[oldest]=record end
    end
    if not record.at or now < record.at or now-record.at>=0.25 then
        local step=(math.pi*2)/segments
        for i=0,segments do
            local a=i*step
            local wx,wy=center.x+math.cos(a)*radius,center.y+math.sin(a)*radius
            local gz=World.GetGroundZ(wx,wy)
            local wz=(extra.finite(gz) and gz>-5000 and gz or center.z)+4
            record.points[i+1]=Vector(wx,wy,wz)
        end
        record.at=now
        record.frame=nil
    end
    record.used=frame
    if record.frame~=frame then
        record.screen=record.screen or {}
        record.visible=record.visible or {}
        for i,point in ipairs(record.points) do
            local sp,vis=Render.WorldToScreen(point)
            record.screen[i]=sp
            record.visible[i]=vis and sp and extra.finite(sp.x) and extra.finite(sp.y) or false
        end
        record.frame=frame
    end
    for i=2,#record.points do
        if record.visible[i-1] and record.visible[i] then Render.Line(record.screen[i-1],record.screen[i],color,thickness) end
    end
end

local function draw_target_indicator(target, is_locked)
    local target_pos = Entity.GetAbsOrigin(target)
    if not target_pos then return end

    local col = is_locked and ui.visual_colors.target_active:Get() or ui.visual_colors.target_idle:Get()
    local r = 65

    draw_ground_circle(target_pos, r, col, 1.5, 36)

    for _, angle in ipairs({ 0.785398, 2.356194, 3.926991, 5.497787 }) do
        local ca, sa = math.cos(angle), math.sin(angle)
        local x1 = target_pos.x + ca * r
        local y1 = target_pos.y + sa * r
        local gz1 = World.GetGroundZ and World.GetGroundZ(x1, y1)
        local z1 = (gz1 and gz1 > -5000 and gz1 or target_pos.z) + 4
        local sp1, vis1 = Render.WorldToScreen(Vector(x1, y1, z1))

        local x2 = target_pos.x + ca * (r + 14)
        local y2 = target_pos.y + sa * (r + 14)
        local gz2 = World.GetGroundZ and World.GetGroundZ(x2, y2)
        local z2 = (gz2 and gz2 > -5000 and gz2 or target_pos.z) + 4
        local sp2, vis2 = Render.WorldToScreen(Vector(x2, y2, z2))

        if vis1 and vis2 then
            Render.Line(sp1, sp2, col, 1.8)
        end
    end
end

local function draw_hero_ring(my_pos, is_locked)
    if not my_pos then return end
    local r = 75
    local col_glow = is_locked and ui.visual_colors.hero_glow_active:Get() or ui.visual_colors.hero_glow_idle:Get()
    local col_ring = is_locked and ui.visual_colors.hero_ring_active:Get() or ui.visual_colors.hero_ring_idle:Get()

    draw_ground_circle(my_pos, r, col_glow, 3.2, 40)
    draw_ground_circle(my_pos, r, col_ring, 1.6, 40)
end

local function draw_targeting_line(from_pos, to_pos, is_locked, is_in_range)
    if not from_pos or not to_pos or not extra.finite(from_pos.x) or not extra.finite(from_pos.y) or not extra.finite(from_pos.z)
        or not extra.finite(to_pos.x) or not extra.finite(to_pos.y) or not extra.finite(to_pos.z) then return end

    local gz_from = World.GetGroundZ and World.GetGroundZ(from_pos.x, from_pos.y)
    local wz_from = (extra.finite(gz_from) and gz_from > -5000 and gz_from or from_pos.z) + 24
    local sp_from, vis_from = Render.WorldToScreen(Vector(from_pos.x, from_pos.y, wz_from))

    local gz_to = World.GetGroundZ and World.GetGroundZ(to_pos.x, to_pos.y)
    local wz_to = (extra.finite(gz_to) and gz_to > -5000 and gz_to or to_pos.z) + 24
    local sp_to, vis_to = Render.WorldToScreen(Vector(to_pos.x, to_pos.y, wz_to))

    if not vis_from and not vis_to then return end

    if not sp_from or not sp_to or not extra.finite(sp_from.x) or not extra.finite(sp_from.y)
        or not extra.finite(sp_to.x) or not extra.finite(sp_to.y) then return end
    local dx = sp_to.x - sp_from.x
    local dy = sp_to.y - sp_from.y
    local len = math.sqrt(dx * dx + dy * dy)
    if not extra.finite(len) or len < 24 then return end
    local screen = Render.ScreenSize()
    local first_t,last_t = 0,1
    local p = {-dx,dx,-dy,dy}
    local q = {sp_from.x,screen.x-sp_from.x,sp_from.y,screen.y-sp_from.y}
    for i=1,4 do
        if p[i]==0 then
            if q[i]<0 then return end
        else
            local t=q[i]/p[i]
            if p[i]<0 then first_t=math.max(first_t,t) else last_t=math.min(last_t,t) end
            if first_t>last_t then return end
        end
    end
    local line_from=Vec2(math.max(0,math.min(screen.x,sp_from.x+dx*first_t)),math.max(0,math.min(screen.y,sp_from.y+dy*first_t)))
    local line_to=Vec2(math.max(0,math.min(screen.x,sp_from.x+dx*last_t)),math.max(0,math.min(screen.y,sp_from.y+dy*last_t)))
    local span_x,span_y=line_to.x-line_from.x,line_to.y-line_from.y
    local visible_length=math.sqrt(span_x*span_x+span_y*span_y)
    if not extra.finite(visible_length) or visible_length<1 then return end

    local nx = span_x / visible_length
    local ny = span_y / visible_length
    local px = -ny
    local py = nx

    local col_glow, col_core, col_arrow
    if is_locked then
        col_glow  = ui.visual_colors.line_glow_active:Get()
        col_core  = ui.visual_colors.line_core_active:Get()
        col_arrow = ui.visual_colors.line_arrow_active:Get()
    elseif is_in_range then
        col_glow  = ui.visual_colors.line_glow_range:Get()
        col_core  = ui.visual_colors.line_core_range:Get()
        col_arrow = ui.visual_colors.line_arrow_range:Get()
    else
        col_glow  = ui.visual_colors.line_glow_far:Get()
        col_core  = ui.visual_colors.line_core_far:Get()
        col_arrow = ui.visual_colors.line_arrow_far:Get()
    end

    Render.Line(line_from, line_to, col_glow, 6.0)
    Render.Line(line_from, line_to, col_core, 2.2)

    local now = GameRules.GetGameTime()
    local step_dist = 28.0
    local anim_offset = (now * 35.0) % step_dist
    local cur_dist = 20.0 + anim_offset
    local clipped_start = len * first_t
    if cur_dist < clipped_start then cur_dist=(cur_dist-clipped_start)%step_dist else cur_dist=cur_dist-clipped_start end
    local end_dist = visible_length - (last_t == 1 and 18 or 0)
    local count = math.min(512,math.max(0,math.ceil((end_dist-cur_dist)/step_dist)))
    for i = 0,count-1 do
        local cx = line_from.x + nx * cur_dist
        local cy = line_from.y + ny * cur_dist

        local tip = Vec2(cx + nx * 5, cy + ny * 5)
        local w1  = Vec2(cx - nx * 5 + px * 4.5, cy - ny * 5 + py * 4.5)
        local w2  = Vec2(cx - nx * 5 - px * 4.5, cy - ny * 5 - py * 4.5)

        Render.Line(w1, tip, col_arrow, 1.6)
        Render.Line(w2, tip, col_arrow, 1.6)

        cur_dist = cur_dist + step_dist
    end
end

local cached_barrel_positions = {}
local last_barrel_scan = 0

local function register_barrel(npc, team)
    if not extra.valid_npc(npc) or Entity.GetTeamNum(npc)~=team then return end
    if NPC.GetUnitName(npc) == "npc_dota_techies_innate_mine" then extra.visual.units[npc] = true end
end

function extra.update_barrels(me, now)
    local visual=extra.visual
    if not ui.use_mad:Get() then
        if visual.barrel_ready then visual.units={}; visual.barrel_ready=false end
        for i=#cached_barrel_positions,1,-1 do cached_barrel_positions[i]=nil end
        return
    end
    local team=Entity.GetTeamNum(me)
    if not visual.barrel_ready or visual.barrel_team~=team then
        visual.units={}
        visual.barrel_team=team
        for _,npc in ipairs(NPCs.GetAll()) do register_barrel(npc,team) end
        visual.barrel_ready=true
        last_barrel_scan=-math.huge
    end
    if now>=last_barrel_scan and now-last_barrel_scan<0.20 then return end
    last_barrel_scan=now
    for i=#cached_barrel_positions,1,-1 do cached_barrel_positions[i]=nil end
    for npc in pairs(visual.units) do
        if extra.valid_npc(npc) and Entity.IsAlive(npc) and Entity.GetTeamNum(npc)==team then
            cached_barrel_positions[#cached_barrel_positions+1]=Entity.GetAbsOrigin(npc)
        else
            visual.units[npc]=nil
        end
    end
end

function script.OnNpcSpawned(npc)
    if extra.visual.barrel_ready then register_barrel(npc,extra.visual.barrel_team) end
end

function script.OnEntityDestroy(entity)
    if not entity then return end
    extra.visual.units[entity]=nil
    if state.target==entity then state.target=nil end
    if state.test_target==entity then state.test_target=nil; state.test_active_until=nil end
    if tracker.target==entity then extra.reset_tracker() end
    if state.hex_pending and state.hex_pending.item==entity then
        state.hex_pending=nil
        state.done.Hex=nil
    end
    if state.root_item == entity then state.root_item = nil end
    if state.root_pending and state.root_pending.item == entity then
        state.root_pending = nil
        state.done.tazer_root = nil
    end
    if state.kill_skull_cache then state.kill_skull_cache[entity] = nil end
    if state.blink_entry and state.blink_entry.target == entity then state.blink_entry = nil end
    if state.blink_out_sent and state.blink_out_sent.dagger == entity then state.blink_out_sent = nil end
end

local function draw_all(me)
    local my_pos = Entity.GetAbsOrigin(me)
    if not my_pos then return end

    local now = GameRules.GetGameTime()
    local raw_blast = NPC.GetAbility(me, "techies_suicide")
    local in_leap = NPC.HasModifier(me, "modifier_techies_suicide_leap")

    local manual_pos = state.manual_blast_pos

    local target = state.target
    local is_locked = state.step > 0 and is_valid_target(target)
    local is_key_down = not Input.IsInputCaptured() and extra.normal_key_down() or extra.normal_input and extra.normal_input.active
    local is_test_active = state.test_active_until and now < state.test_active_until
    local show_line = ui.draw_line:Get()
    local combo_active = is_key_down or is_test_active or state.step > 0

    if ui.use_mad:Get() then
        for _, b_pos in ipairs(cached_barrel_positions) do
            draw_ground_circle(b_pos, 400, ui.visual_colors.barrel_ring:Get(), 1.5, 36)
            local sp, vis = Render.WorldToScreen(b_pos)
            if vis then
                Render.FilledCircle(sp, 4, ui.visual_colors.barrel_point:Get())
            end
        end
    end

    if not combo_active then
        return
    end

    if extra.mode() ~= 2 then
        local point = extra.position(nil)
        local locked_target = is_locked and target or nil
        if point then
            if show_line then
                draw_targeting_line(my_pos, point, state.step > 0, dist_sq_2d(my_pos, point) <= (raw_blast and get_cast_range(me, raw_blast) or 0)^2)
            end
            if ui.draw_target:Get() and is_valid_target(locked_target) then
                draw_target_indicator(locked_target, is_locked)
            end
            if state.mine_positions then
                for i, mine_pos in ipairs(state.mine_positions) do
                    if i > extra.mine_goal(me, nil, locked_target) then break end
                    draw_ground_circle(mine_pos, 24, ui.visual_colors.mine_preview:Get(), 1, 16)
                end
            end
        end
        return
    end

    if not is_locked then
        local hover = Input.GetNearestHeroToCursor(Entity.GetTeamNum(me), Enum.TeamType.TEAM_ENEMY)
        if is_valid_target(hover) then
            local hp = Entity.GetAbsOrigin(hover)
            local dx, dy = my_pos.x - hp.x, my_pos.y - hp.y
            if dx * dx + dy * dy <= 1600 * 1600 then
                target = hover
            end
        end
    end

    if not is_valid_target(target) then return end

    local target_pos = Entity.GetAbsOrigin(target)
    if not target_pos then return end

    local blast_range = raw_blast and get_cast_range(me, raw_blast) or 1000
    local dist_to_tgt = math.sqrt((target_pos.x - my_pos.x)^2 + (target_pos.y - my_pos.y)^2)
    local is_in_range = dist_to_tgt <= blast_range + 50

    local aim_pos = state.aim_pos
    if not aim_pos then
        if manual_pos and in_leap then
            aim_pos = manual_pos
        elseif raw_blast and Ability.GetLevel(raw_blast) > 0 then
            aim_pos = predict_blast_pos(target, raw_blast) or target_pos
        else
            aim_pos = target_pos
        end
    end

    if show_line then
        draw_hero_ring(my_pos, is_locked)
    end

    if show_line then
        local line_point=aim_pos
        if is_locked and (state.did_leap or state.step==6 or state.step==10) then line_point=target_pos end
        draw_targeting_line(my_pos, line_point, is_locked, is_in_range)
    end

    if ui.draw_target:Get() then
        draw_target_indicator(target, is_locked)
    end

    if state.mine_positions and (state.ordered_run or state.step >= 3 and state.step <= 6) then
        for i, mp in ipairs(state.mine_positions) do
            if i > extra.mine_goal(me, nil, target) then break end
            draw_ground_circle(mp, 20, ui.visual_colors.mine_ring:Get(), 1.5, 20)
            local sp, vis = Render.WorldToScreen(mp)
            if vis then
                Render.FilledCircle(sp, 3, ui.visual_colors.mine_point:Get())
            end
        end
    end
end

local ORDER_NAMES = {}
if Enum and Enum.UnitOrder then
    for k, v in pairs(Enum.UnitOrder) do
        ORDER_NAMES[v] = k:gsub("^DOTA_UNIT_ORDER_", "")
    end
end

function script.OnPrepareUnitOrders(data)
    if not data then return true end
    if not ui.enable:Get() then return true end
    local me = Heroes.GetLocal()
    if not extra.valid_npc(me) then return true end
    if data.npc and data.npc ~= me then return true end

    if data.order ~= Enum.UnitOrder.DOTA_UNIT_ORDER_MOVE_TO_POSITION then extra.motion = {} end
    local ab_name = extra.valid_ability(data.ability) and Ability.GetName(data.ability)
    if ab_name == "techies_land_mines" and data.identifier == "tc_mine" and state.mine_pending
        and data.position and state.mine_pending_point and dist_sq_2d(data.position, state.mine_pending_point) < 32^2 then
        local now = GameRules.GetGameTime()
        state.mine_order_at = now
        state.mine_pending_until = now + extra.mine_order_timeout(me,data.ability,data.position)
        extra.event_log("Mines", string.format("#%d DISPATCH queue_delay=%.3fs", state.mine_pending_idx,
            now - (state.mine_issued_at or now)))
    end
    if ab_name == "techies_suicide" then
        if data.identifier~="tc_blast" then state.blast_watch=nil end
        local pos = data.position
        if not pos and data.target then
            pos = Entity.GetAbsOrigin(data.target)
        end
        if pos then
            state.manual_blast_pos = pos
            state.manual_blast_order_time = GameRules.GetGameTime()
            state.blast_order_at = state.manual_blast_order_time
            state.blast_order_turn = NPC.GetTimeToFacePosition(me,pos)
            local issued = state.cast_start_at
            state.blast_issue_at = issued and issued>0 and issued<=state.blast_order_at
                and state.blast_order_at-issued<1 and issued or state.blast_order_at
            state.blast_was_casting = false
        end
    elseif (data.order == Enum.UnitOrder.DOTA_UNIT_ORDER_STOP or data.order == Enum.UnitOrder.DOTA_UNIT_ORDER_HOLD_POSITION) and not NPC.HasModifier(me, "modifier_techies_suicide_leap") then
        state.manual_blast_pos = nil
        state.manual_blast_order_time = nil
        state.blast_was_casting = false
    end

    if state.step > 0 and ui.debug:Get() and Log and Log.Write then
        local order_str = ORDER_NAMES[data.order] or tostring(data.order)
        local ident = data.identifier or "-"
        extra.log(string.format("[Techies Order] step=%d order=%s ab=%s id=%s q=%s",
            state.step, order_str, ab_name or "none", tostring(ident), tostring(data.queue)))
    end

    return true
end

function script.OnModifierCreate(entity, modifier)
    if not ui.enable:Get() then return end
    local me = Heroes.GetLocal()
    if not extra.valid_npc(me) or not extra.valid_npc(entity) or not modifier then return end
    if entity ~= me then
        local watch=state.blast_watch
        if watch and entity==watch.target and Modifier.GetName(modifier)=="modifier_stunned"
            and Modifier.GetAbility(modifier)==watch.ability then watch.hit=true end
        return
    end

    local name = Modifier.GetName(modifier)
    if name == "modifier_techies_reactive_tazer" then
        state.tazer_confirmed = true
        if state.tazer_entry then state.tazer_entry.confirmed = true end
        return
    end
    if name == "modifier_techies_suicide_leap" then
        local now = GameRules.GetGameTime()
        state.leap_start = now
        state.leap_measured = true
        state.leap_seen = true
        if state.blast_watch then state.blast_watch.airborne=true end
        state.tazer_landing_until = nil
        state.done.detonate = nil
        state.did_leap = true
        if state.manual_blast_pos then
            state.aim_pos = state.manual_blast_pos
            state.mine_center = extra.mode() ~= 2 and state.manual_blast_pos or (extra.valid_npc(state.target) and Entity.IsAlive(state.target) and Entity.GetAbsOrigin(state.target)) or state.manual_blast_pos
        end
        local blast_ab = NPC.GetAbility(me, "techies_suicide")
        local cast_point = blast_ab and Ability.GetCastPoint(blast_ab) or 0
        if blast_ab and state.blast_order_at and state.blast_issue_at and now-state.blast_order_at<2 then
            local delay=now-state.blast_issue_at-cast_point-(state.blast_order_turn or 0)
            if extra.finite(delay) and delay>=0 and delay<=0.25 then extra.jump_clock(me,blast_ab).launch_delay=delay end
        end
        local die_time = Modifier.GetDieTime and Modifier.GetDieTime(modifier)
        local dur = Modifier.GetDuration and Modifier.GetDuration(modifier)
        local rem_str = (die_time and die_time > now) and string.format("%.3f", die_time - now) or "nil"
        if ui.debug:Get() and Log and Log.Write then
            extra.log(string.format("[Techies Leap] Started at %.3f (step=%d) CastPoint=%.3f DieTime=%s Dur=%s rem=%s",
                now, state.step, cast_point, tostring(die_time), tostring(dur), rem_str))
        end
        if die_time and die_time > now then
            state.land_at = die_time
        else
            state.land_at = now + extra.flight_duration(me, blast_ab)
        end
        if state.step == 2 or state.step == 6 then
            state.step = 3
        end
    end
end

function script.OnModifierDestroy(entity, modifier)
    if not ui.enable:Get() then return end
    local me = Heroes.GetLocal()
    if not extra.valid_npc(me) or not extra.valid_npc(entity) or not modifier then return end
    if entity ~= me then return end

    local name = Modifier.GetName(modifier)
    if name == "modifier_techies_suicide_leap" then
        state.manual_blast_pos = nil
        state.manual_blast_order_time = nil
        state.blast_was_casting = false
        local now = GameRules.GetGameTime()
        local dur = (state.leap_start and state.leap_start > 0) and (now - state.leap_start) or 0
        local my_pos = Entity.GetAbsOrigin(me)
        if state.leap_measured and state.leap_start and dur > 0 and dur < 3 and Entity.IsAlive(me) then
            local blast = NPC.GetAbility(me, "techies_suicide")
            if blast then
                extra.jump_clock(me,blast).flight = dur
            end
        end
        state.leap_measured = false
        state.land_at = now
        state.landed_at = now
        state.leap_seen = false
        state.tazer_landing_until = now + 1
        if ui.debug:Get() and Log and Log.Write then
            local goal_dist_str = "none"
            if state.aim_pos and my_pos then
                goal_dist_str = string.format("%.1f", math.sqrt(dist_sq_2d(my_pos, state.aim_pos)))
            end
            local unplanted_str = ""
            if state.mine_positions then
                for i = state.mines_planted + 1, #state.mine_positions do
                    local pt = state.mine_positions[i]
                    if pt and my_pos then
                        local d = math.sqrt(dist_sq_2d(my_pos, pt))
                        unplanted_str = unplanted_str .. string.format(" [#%d dist=%.1f]", i, d)
                    end
                end
            end
            extra.log(string.format("[Techies Leap] Ended at %.3f (duration: %.3fs, mines: %d, dist_to_goal: %s, unplanted:%s, step=%d)",
                now, dur, state.mines_planted, goal_dist_str, unplanted_str == "" and " none" or unplanted_str, state.step))
        end
        if state.step == 3 then
            state.step = 4
        end
    end
end

do
    local T=Enum.WidgetType
    -- Keep removed fields in this list so previously exported TCSET2 aliases retain their indices.
    local schema={"enable","debug","key","key_control","winds_key","winds_control","fountain_key","fountain_control","fountain_route","mode","cast_mode","mine_count","mine_ring","mine_near","order_interval","legit","legit_jitter","legit_pause","custom_order","abilities","detonate","use_mad","mad_mode","draw_line","draw_blast","draw_fountain","draw_target","color_preview","use_items","breaker","soul_ring","refresher","blink_out","blink_to","color_target_active","color_target_idle","color_hero_glow_active","color_hero_glow_idle","color_hero_ring_active","color_hero_ring_idle","color_line_glow_active","color_line_core_active","color_line_arrow_active","color_line_glow_range","color_line_core_range","color_line_arrow_range","color_line_glow_far","color_line_core_far","color_line_arrow_far","color_blast_ring_active","color_blast_ring_idle","color_blast_glow_active","color_blast_glow_idle","color_fountain_range","color_barrel_ring","color_barrel_point","color_mine_preview","color_mine_ring","color_mine_point","blink_entry","tazer_entry","tazer_root","winds_mode","winds_blink","mine_near_auto","smart_mines","smart_mines_margin","draw_kill_skull","kill_skull_near","kill_skull_x","kill_skull_y"}
    local aliases={}
    for i,name in ipairs(schema) do aliases[name]="s"..i; aliases["s"..i]=name end
    local function widgets()
        local result={}
        for name, widget in pairs(ui) do
            if (type(widget)=="table" or type(widget)=="userdata") and type(widget.Type)=="function" then
                local kind=widget:Type()
                if kind==T.MenuSwitch then result[name]={widget,"b"}
                elseif kind==T.MenuBind then result[name]={widget,"k"}
                elseif kind==T.MenuComboBox or kind==T.MenuSliderInt or kind==T.MenuSliderFloat then result[name]={widget,"n"}
                elseif kind==T.MenuMultiSelect and extra.share_icons[widget] then result[name]={widget,"m"} end
            end
        end
        for name, widget in pairs(ui.visual_colors) do result["color_"..name]={widget,"c"} end
        return result
    end
    local function unescape(value)
        if value:gsub("%%[%x][%x]",""):find("%",1,true) then error("bad escape",0) end
        return (value:gsub("%%([%x][%x])",function(hex) return string.char(tonumber(hex,16)) end))
    end
    local function number(value)
        local result=tonumber(value)
        if not extra.finite(result) or math.abs(result)>1000000 then error("bad number",0) end
        return result
    end
    local function list_ids(widget)
        local ids={}
        for id in pairs(extra.share_icons[widget]) do ids[#ids+1]=id end
        local tail = { Bloodslinger = 1 }
        if widget==ui.abilities then
            -- Older TCSET2 codes refer to these six abilities by position.
            local legacy={["Blast Off"]=1,MAD=2,["Minefield Sign"]=3,["Proximity Mines"]=4,
                ["Reactive Tazer"]=5,["Sticky Bomb"]=6}
            table.sort(ids,function(a,b)
                local first,second=legacy[a] or math.huge,legacy[b] or math.huge
                if first~=second then return first<second end
                local ta,tb=tail[a] or 0,tail[b] or 0
                if ta~=tb then return ta<tb end
                return a<b
            end)
        else
            table.sort(ids,function(a,b)
                local ta,tb=tail[a] or 0,tail[b] or 0
                if ta~=tb then return ta<tb end
                return a<b
            end)
        end
        return ids
    end
    local function list_rows(widget)
        if widget==ui.abilities then return extra.custom_order_rows() end
        local icons, rows = extra.share_icons[widget], {}
        for _,id in ipairs(widget:List()) do
            if icons[id] then rows[#rows+1]={id,icons[id],widget:Get(id)} end
        end
        return rows
    end
    local function checksum(value)
        local hash=5381
        for i=1,#value do hash=((hash*33)+value:byte(i)) & 0xFFFFFFFF end
        return string.format("%08X",hash)
    end
    local function key_code(key)
        if key==nil or key==Enum.ButtonCode.BUTTON_CODE_INVALID then return Enum.ButtonCode.KEY_NONE end
        return key
    end
    local function status(key, detail)
        local message=localization.Get(key)
        if detail then message=message.." ("..detail..")" end
        ui.share_status:ForceLocalization(message)
    end
    local function fail(key)
        error({key=key},0)
    end
    local function extract(raw)
        if #raw>64000 then fail("tc_share_invalid") end
        for _,mark in ipairs({"\239\187\191","\226\128\139","\226\128\140","\226\128\141","\194\160","\226\128\175"}) do
            raw=raw:gsub(mark,"")
        end
        local start=raw:find("TCSET[12]|",1)
        if not start then fail("tc_share_missing") end
        local code=raw:sub(start):match("^[^`]+") or ""
        code=code:gsub("%s","")
        local modern=code:sub(1,7)=="TCSET2|"
        if not modern then return code:gsub("|+$",""), false end
        local payload, check=code:match("^(.-)|END:(%x%x%x%x%x%x%x%x)")
        if not payload then fail("tc_share_truncated") end
        if checksum(payload)~=check:upper() then fail("tc_share_checksum") end
        return payload,true
    end
    local function decode_list(widget, value, modern)
        local rows, seen={},{}
        local icons=extra.share_icons[widget]
        local function insert(id, enabled)
            if not id or not icons[id] then return end
            if seen[id] then error("duplicate list entry",0) end
            seen[id]=true
            rows[#rows+1]={id,icons[id],enabled}
        end
        if modern then
            local ids=list_ids(widget)
            for part in value:gmatch("[^,]+") do
                local index=number(part)
                if index%1~=0 or index==0 then error("bad list index",0) end
                insert(ids[math.abs(index)],index>0)
            end
        else
            for row in value:gmatch("[^;]+") do
                local id,flag=row:match("^(.-),([01])$")
                if not id then error("broken legacy list",0) end
                insert(unescape(id),flag=="1")
            end
        end
        for _,row in ipairs(list_rows(widget)) do if not seen[row[1]] then rows[#rows+1]=row end end
        return rows
    end
    local function decode(widget, kind, data, modern)
        local value=modern and data or unescape(data)
        if kind=="b" then
            if value~="0" and value~="1" then error("bad boolean",0) end
            return value=="1"
        end
        if kind=="n" then
            local n=number(value)
            local type=widget:Type()
            if type==T.MenuComboBox and (n%1~=0 or n<0 or n>=#widget:List()) then error("bad choice",0) end
            if type==T.MenuSliderInt and n%1~=0 then error("bad integer",0) end
            return n
        end
        if kind=="m" then return decode_list(widget,value,modern) end
        if kind=="k" then
            local first,second=value:match("^([^,]+),([^,]+)$")
            if not first then first,second=value,"0" end
            local keys={}
            for i,key in ipairs({first,second}) do
                local n=(key=="nil" or key=="") and Enum.ButtonCode.KEY_NONE or number(key)
                if n%1~=0 or n<Enum.ButtonCode.BUTTON_CODE_INVALID or n>Enum.ButtonCode.KEY_MWHEELDOWN then
                    error("bad bind",0)
                end
                keys[i]=key_code(n)
            end
            return keys
        end
        if modern then
            if #value~=8 or value:find("[^%x]") then error("broken color",0) end
            return Color(tonumber(value:sub(1,2),16),tonumber(value:sub(3,4),16),
                tonumber(value:sub(5,6),16),tonumber(value:sub(7,8),16))
        end
        local r,g,b,a=value:match("^([^,]+),([^,]+),([^,]+),([^,]+)$")
        if not a then error("bad legacy color",0) end
        local rgba={number(r),number(g),number(b),number(a)}
        for i,n in ipairs(rgba) do
            if n<0 or n>255 then error("bad color channel",0) end
            rgba[i]=math.floor(n+0.5)
        end
        return Color(table.unpack(rgba))
    end
    local function get_value(widget,kind)
        if kind=="m" then return list_rows(widget) end
        if kind=="k" then return {key_code(widget:Get()),key_code(widget:Get(1))} end
        return widget:Get()
    end
    local function apply(change,value)
        local widget=change.widget
        if change.kind=="k" then widget:Set(value[1],value[2])
        elseif widget==ui.abilities then extra.set_custom_order_rows(value)
        elseif change.kind=="m" then widget:Update(value,false,true)
        else widget:Set(value) end
    end
    local import_categories = {
        keys = {key=true,fountain_key=true},
        mines = {mine_count=true,smart_mines=true,smart_mines_margin=true,mine_ring=true,mine_near=true,mine_near_auto=true,order_interval=true,
            legit=true,legit_jitter=true,legit_pause=true},
        abilities = {custom_order=true,abilities=true,detonate=true,tazer_entry=true,use_mad=true},
        items = {use_items=true,breaker=true,soul_ring=true,refresher=true,blink_out=true,blink_to=true,blink_entry=true,tazer_root=true},
        visuals = {draw_line=true,draw_target=true,color_preview=true,draw_kill_skull=true,kill_skull_near=true,kill_skull_x=true,kill_skull_y=true},
    }
    local function import_selected(name)
        if name:sub(1,6)=="color_" then return extra.import_filter.visuals:Get() end
        for category, names in pairs(import_categories) do
            if names[name] then return extra.import_filter[category]:Get() end
        end
        return extra.import_filter.general:Get()
    end
    function extra.export_settings()
        local ok, code=pcall(function()
            local values,keys=widgets(),{}
            for name in pairs(values) do keys[#keys+1]=name end
            table.sort(keys)
            local parts={"TCSET2"}
            for _,name in ipairs(keys) do
                local widget,kind=table.unpack(values[name])
                local value=get_value(widget,kind)
                if kind=="b" then value=value and "1" or "0"
                elseif kind=="k" then value=table.concat(value,",")
                elseif kind=="c" then
                    value=string.format("%02X%02X%02X%02X",math.floor(value.r+.5),math.floor(value.g+.5),math.floor(value.b+.5),math.floor(value.a+.5))
                elseif kind=="m" then
                    local rows, indices={},{}
                    for i,id in ipairs(list_ids(widget)) do indices[id]=i end
                    for _,row in ipairs(value) do rows[#rows+1]=tostring(indices[row[1]]*(row[3] and 1 or -1)) end
                    value=table.concat(rows,",")
                end
                parts[#parts+1]=(aliases[name] or name).."~"..kind.."~"..tostring(value)
            end
            local payload=table.concat(parts,"|")
            return payload.."|END:"..checksum(payload)
        end)
        if not ok then extra.event_log("Settings",tostring(code)); status("tc_share_export_failed"); return end
        ui.share_code:Set(code)
        if ui.share_code:Get()~=code then status("tc_share_export_truncated"); return end
        status("tc_share_exported")
    end
    function extra.import_settings()
        local ok, changes=pcall(function()
            local code,modern=extract(ui.share_code:Get())
            local values,seen,changes=widgets(),{},{}
            local compatible=false
            for record in code:sub(8):gmatch("[^|]+") do
                local name,kind,data=record:match("^([%w_]+)~([bkncm])~(.*)$")
                if not name then fail("tc_share_invalid") end
                if modern then name=aliases[name] or name end
                local entry=values[name]
                local known=entry and entry[2]==kind
                if known then compatible=true end
                if known and import_selected(name) then
                    if seen[name] then fail("tc_share_invalid") end
                    seen[name]=true
                    local widget=entry[1]
                    local decoded,value=pcall(decode,widget,kind,data,modern)
                    if not decoded then
                        extra.event_log("Settings", name..": "..tostring(value))
                        error({key="tc_share_invalid",detail=name},0)
                    end
                    if name=="order_interval" then value=math.max(250,math.min(1000,value)) end
                    if name=="mine_near" then value=math.max(120,math.min(900,value)) end
                    if name=="smart_mines_margin" then value=math.max(0,math.min(50,value)) end
                    if name=="kill_skull_near" then value=math.max(50,math.min(95,value)) end
                    if name=="kill_skull_x" then value=math.max(-140,math.min(140,value)) end
                    if name=="kill_skull_y" then value=math.max(-120,math.min(60,value)) end
                    changes[#changes+1]={name=name,widget=widget,kind=kind,value=value,previous=get_value(widget,kind)}
                end
            end
            if #changes==0 then fail(compatible and "tc_share_filter_empty" or "tc_share_incompatible") end
            return changes
        end)
        if not ok then
            if type(changes)=="table" then status(changes.key,changes.detail)
            else extra.event_log("Settings",tostring(changes)); status("tc_share_invalid") end
            return
        end
        local me=Heroes.GetLocal()
        if (state.step>0 or state.blink_entry or state.tazer_entry) and extra.valid_npc(me) and Entity.IsAlive(me) then
            cancel_hero_orders(me)
        end
        extra.cancel_fountain("settings imported")
        stop_combo()
        extra.reset_normal_input()
        for i,change in ipairs(changes) do
            local applied,reason=pcall(apply,change,change.value)
            if not applied then
                for j=i,1,-1 do pcall(apply,changes[j],changes[j].previous) end
                extra.event_log("Settings", change.name..": "..tostring(reason))
                status("tc_share_write_failed",change.name)
                return
            end
        end
        status("tc_share_imported")
    end
end

function script.OnFrame()
    if not ui.color_preview:Get() or not Menu.Opened() then return end
    extra.color_preview_state = extra.color_preview_state or {}
    local state = extra.color_preview_state
    local ok, err = pcall(function()
        if not state.font then state.font=Render.LoadFont("Tahoma", Enum.FontCreate.FONTFLAG_ANTIALIAS, 700) end
        if not state.image then state.image=Render.LoadImage("panorama/images/heroes/icons/npc_dota_hero_techies_png.vtex_c") end
        local screen, menu_pos, menu_size = Render.ScreenSize(), Menu.Pos(), Menu.Size()
        local width,height=360,300
        local x=menu_pos.x+menu_size.x+12
        if x+width>screen.x then x=math.max(8,menu_pos.x-width-12) end
        local y=math.max(8,math.min(screen.y-height-8,menu_pos.y))
        Render.FilledRect(Vec2(x,y),Vec2(x+width,y+height),Color(20,23,28,245),8)
        Render.Text(state.font,16,localization.Get("tc_preview_title"),Vec2(x+16,y+6),Color(235,235,240))
        local c=ui.visual_colors
        for i, row in ipairs({{"active","tc_preview_active"},{"range","tc_preview_range"},{"far","tc_preview_far"}}) do
            local cy=y+68+(i-1)*76
            local active=i==1
            local hero=Vec2(x+55,cy)
            local target=Vec2(x+295,cy)
            Render.Text(state.font,12,localization.Get(row[2]),Vec2(x+108,cy-28),Color(190,194,204))
            if ui.draw_line:Get() then
                Render.Circle(hero,26,(active and c.hero_glow_active or c.hero_glow_idle):Get(),5)
                Render.Circle(hero,26,(active and c.hero_ring_active or c.hero_ring_idle):Get(),2)
            end
            if state.image and state.image>0 then
                Render.Image(state.image,Vec2(hero.x-17,hero.y-17),Vec2(34,34),Color(255,255,255))
                Render.Image(state.image,Vec2(target.x-17,target.y-17),Vec2(34,34),Color(255,255,255))
            end
            if ui.draw_line:Get() then
                Render.Line(Vec2(hero.x+32,cy),Vec2(target.x-39,cy),c["line_glow_"..row[1]]:Get(),6)
                Render.Line(Vec2(hero.x+32,cy),Vec2(target.x-39,cy),c["line_core_"..row[1]]:Get(),2.2)
                for j=1,5 do
                    local ax=x+90+j*26
                    Render.Line(Vec2(ax-5,cy-4),Vec2(ax,cy),c["line_arrow_"..row[1]]:Get(),1.6)
                    Render.Line(Vec2(ax-5,cy+4),Vec2(ax,cy),c["line_arrow_"..row[1]]:Get(),1.6)
                end
            end
            if ui.draw_target:Get() then
                Render.Circle(target,24,(active and c.target_active or c.target_idle):Get(),1.5)
            end
        end
        Render.Circle(Vec2(x+75,y+273),10,c.barrel_ring:Get(),1.5)
        Render.FilledCircle(Vec2(x+75,y+273),3,c.barrel_point:Get())
        Render.Circle(Vec2(x+175,y+273),10,c.mine_preview:Get(),1)
        Render.Circle(Vec2(x+275,y+273),10,c.mine_ring:Get(),1.5)
        Render.FilledCircle(Vec2(x+275,y+273),3,c.mine_point:Get())
    end)
    if not ok and state.error~=err then state.error=err; extra.log("[Techies Preview] "..tostring(err)) end
end

do
    local SKULL_SVG = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24">'
        .. '<path fill="#ffffff" d="M12 2C7.03 2 3 5.69 3 10.25c0 2.58 1.24 4.89 3.22 6.41V19.5c0 .83.67 1.5 1.5 1.5h8.56c.83 0 1.5-.67 1.5-1.5v-2.84C19.76 15.14 21 12.83 21 10.25 21 5.69 16.97 2 12 2z"/>'
        .. '<circle cx="8.5" cy="11" r="2.2" fill="#16161a"/>'
        .. '<circle cx="15.5" cy="11" r="2.2" fill="#16161a"/>'
        .. '<path fill="#16161a" d="M12 13.2l-1.35 2.4h2.7z"/>'
        .. '<path fill="#16161a" d="M8.6 17.6h1.3V21H8.6zm2.75 0h1.3V21h-1.3zm2.75 0h1.3V21h-1.3z"/>'
        .. '</svg>'
    local skull_tex = nil
    local skull_tried = false

    function extra.draw_kill_indicators(me)
        if not ui.draw_kill_skull or not ui.draw_kill_skull:Get() then return end
        if not skull_tex and not skull_tried then
            skull_tried = true
            local ok, handle = pcall(Render.LoadSvgString, SKULL_SVG, Vec2(32, 32), "tc_kill_skull_v1")
            if ok and type(handle) == "number" and handle > 0 then skull_tex = handle end
        end

        local now = GameRules.GetGameTime()
        local near_pct = math.max(50, math.min(95, ui.kill_skull_near:Get())) / 100
        local max_m = extra.mine_count()
        local screen = Render.ScreenSize()
        local scale = math.max(0.75, math.min(1.6, (screen and screen.y or 1080) / 1080))
        local off_x = ui.kill_skull_x:Get() * scale
        local off_y = ui.kill_skull_y:Get() * scale
        local sz = math.floor(20 * scale + 0.5)
        local cache = state.kill_skull_cache
        if not cache then cache = {}; state.kill_skull_cache = cache end

        for _, enemy in ipairs(Heroes.GetAll()) do
            if extra.valid_npc(enemy) and not Entity.IsSameTeam(me, enemy)
                and Entity.IsAlive(enemy) and not Entity.IsDormant(enemy) and not NPC.IsIllusion(enemy) then
                local pos = Entity.GetAbsOrigin(enemy)
                if pos then
                    local hb_off = NPC.GetHealthBarOffset and NPC.GetHealthBarOffset(enemy, true) or 180
                    if not extra.finite(hb_off) or hb_off <= 0 then hb_off = 180 end
                    local sp, vis = Render.WorldToScreen(Vector(pos.x, pos.y, pos.z + hb_off))
                    if vis and sp then
                        local entry = cache[enemy]
                        if not entry or (now - entry.at >= 0.10) then
                            local lvl_kind = 0
                            local calc = extra.calc_combo_damage(me, enemy, max_m, false)
                            if calc and calc.lethal_hp > 0 then
                                if calc.max_total_dmg >= calc.lethal_hp then
                                    lvl_kind = 2
                                elseif calc.max_total_dmg >= calc.lethal_hp * near_pct then
                                    lvl_kind = 1
                                end
                            end
                            entry = { at = now, kind = lvl_kind }
                            cache[enemy] = entry
                        end
                        if entry.kind > 0 then
                            local col = entry.kind == 2 and Color(255, 55, 55, 255) or Color(255, 210, 45, 255)
                            local x, y = sp.x + off_x, sp.y + off_y
                            if skull_tex and skull_tex > 0 then
                                Render.Image(skull_tex, Vec2(x + 1, y + 1), Vec2(sz, sz), Color(0, 0, 0, 200))
                                Render.Image(skull_tex, Vec2(x, y), Vec2(sz, sz), col)
                            else
                                local r = sz * 0.42
                                local center = Vec2(x + r, y + r)
                                Render.FilledCircle(Vec2(center.x + 1, center.y + 1), r, Color(0, 0, 0, 200), 0, 1, 16)
                                Render.FilledCircle(center, r, col, 0, 1, 16)
                            end
                        end
                    end
                end
            end
        end
    end
end

function script.OnDraw()
    if not ui.enable:Get() then return end
    local me = Heroes.GetLocal()
    if not extra.valid_npc(me) or NPC.GetUnitName(me) ~= "npc_dota_hero_techies" or not Entity.IsAlive(me) then return end

    local skull_ok, skull_err = pcall(extra.draw_kill_indicators, me)
    if not skull_ok and skull_err ~= state.draw_error then
        state.draw_error = skull_err
        extra.log("[Techies] skull draw: " .. tostring(skull_err))
    end

    local now = GameRules.GetGameTime()
    local is_key_down = not Input.IsInputCaptured() and extra.normal_key_down() or extra.normal_input and extra.normal_input.active
    local is_test_active = state.test_active_until and now < state.test_active_until


    local has_barrel = #cached_barrel_positions > 0

    if state.step == 0 and not is_key_down and not is_test_active and not has_barrel then
        return
    end

    local ok, err = pcall(draw_all, me)
    if not ok and err ~= state.draw_error then
        state.draw_error = err
        extra.log("[Techies] draw: " .. tostring(err))
    end
end

function script.OnGameEnd()
    extra.reset_tracker()
    extra.reset_normal_input()
    extra.cancel_fountain("game ended")
    stop_combo()
    state.completed = false
    state.fountain = nil
    state.kill_skull_cache = {}
    extra.fountain_origin = nil
    extra.notices = nil
    state.draw_error = nil
    state.next_debug_at = nil
    state.last_debug_text = nil
    state.leap_start = nil
    state.leap_seen = nil
    state.tazer_landing_until = nil
    cached_barrel_positions = {}
    last_barrel_scan = 0
    extra.visual = {circles={},units={},barrel_ready=false}
    extra.jump_timing = nil
    extra.last_event = nil
end

function script.OnUpdateEx()
    if not Engine.IsInGame() then
        extra.reset_normal_input()
        extra.cancel_fountain("left match")
    end
end

function techies_trigger(target, dur, ground_mode, _mad_mode, blink_out, combo_mode)
    ui.enable:Set(true)
    if ground_mode ~= nil then
        ui.abilities:Set("Blast Off", not ground_mode)
    end
    if blink_out ~= nil then
        ui.blink_out:Set(blink_out)
    end
    if combo_mode ~= nil then
        ui.mode:Set(combo_mode)
    end
    local now = GameRules.GetGameTime()
    state.test_active_until = now + (dur or 3.5)
    state.test_target = target
end

function techies_get_state()
    return {
        step = state.step,
        mode = ui.mode and ui.mode:Get() or -1,
        use_hex = ui.use_items and ui.use_items:Get("Hex") or false,
        use_bomb = ui.abilities and ui.abilities:Get("Sticky Bomb") or false,
        committed = state.committed,
        completed = state.completed,
        did_leap = state.did_leap,
        landed_at = state.landed_at,
        mines_planted = state.mines_planted,
        mine_pending = state.mine_pending,
        done = state.done,
        blink_until = state.blink_until,
        mines_failed = state.mines_failed,
    }
end

function techies_test_recalc(raw_cast_range_override, target, next_idx, mock_planted, hero_pos_override)
    local me = Heroes.GetLocal()
    if not me then return { error = "no local hero" } end
    local mine_ab = NPC.GetAbility(me, "techies_land_mines")
    local raw_cast_range = raw_cast_range_override or get_cast_range(me, mine_ab)
    if mock_planted then
        state.mine_positions = mock_planted
    end
    local my_pos = hero_pos_override or Entity.GetAbsOrigin(me)
    local tp = target and Entity.GetAbsOrigin(target) or state.mine_center or my_pos
    local res = find_fallback_mine_pos(me, target, next_idx or 3, raw_cast_range, hero_pos_override)
    if not res then
        return {
            found = false,
            dist_to_target = math.sqrt(dist_sq_2d(my_pos, tp)),
            cast_range = raw_cast_range,
        }
    end
    local d_hero = math.sqrt(dist_sq_2d(my_pos, res))
    local d_target = math.sqrt(dist_sq_2d(tp, res))
    local min_prev_dist = 99999
    if state.mine_positions then
        for i = 1, (next_idx or 3) - 1 do
            local prev = state.mine_positions[i]
            if prev then
                local d = math.sqrt(dist_sq_2d(res, prev))
                if d < min_prev_dist then min_prev_dist = d end
            end
        end
    end
    return {
        found = true,
        pos = { x = res.x, y = res.y, z = res.z },
        dist_to_hero = d_hero,
        dist_to_target = d_target,
        min_dist_to_prev = min_prev_dist,
        within_hero_range = d_hero <= (raw_cast_range + 25),
        within_target_radius = d_target <= 400.0,
        valid_prev_dist = min_prev_dist >= 355.0,
        is_traversable = is_tile_traversable(res),
        has_trees = has_trees_near(res, 50),
    }
end

return script
