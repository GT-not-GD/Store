
local qLocalization = (function()
	local lib = {}

	local a = function(...)
		return ...
	end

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
			resolve = a(function(root, path)
				for key in path:gmatch("[^.]+") do
					if type(root) ~= "table" then
						return
					end

					root = root[key]
				end

				return root
			end),

			is_object = a(function(value)
				return type(value) == "table" or type(value) == "userdata"
			end),

			has_method = a(function(object, name)
				return helpers.is_object(object) and type(object[name]) == "function"
			end),

			is_menu_object = a(function(value)
				return helpers.has_method(value, "Name") and helpers.has_method(value, "Type")
			end),

			is_list = a(function(value)
				if type(value) ~= "table" or #value == 0 then
					return false
				end

				for i = 1, #value do
					if type(value[i]) ~= "string" then
						return false
					end
				end

				return true
			end),

			is_indexed_list = a(function(object)
				return helpers.has_method(object, "List") and not helpers.has_method(object, "ListEnabled")
			end),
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
				get_language = a(function(language_index)
					if language_index == nil and state.lang then
						language_index = state.lang:Get()
					end

					return localization.languages[language_index] or "en"
				end),

				localize = a(function(path, language_index)
					if type(path) ~= "string" then
						return path
					end

					local language = methods.get_language(language_index)

					return helpers.resolve(localization.translations[language], path)
						or helpers.resolve(localization.translations.en, path)
						or path
				end),

				has = a(function(path)
					if type(path) ~= "string" then
						return false
					end

					return helpers.resolve(localization.translations.en, path) ~= nil
						or helpers.resolve(localization.translations[methods.get_language()], path) ~= nil
				end),

				localize_items = a(function(items, language_index)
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
				end),

				apply = a(function(object, kind, path, language_index)
					if kind == "label" then
						object:ForceLocalization(methods.localize(path, language_index))
					elseif kind == "tooltip" then
						object:ToolTip(methods.localize(path, language_index))
					elseif kind == "items" then
						local value = object:Get()

						object:Update((methods.localize_items(path, language_index)))
						object:Set(value)
					end
				end),

				track = a(function(object, kind, path, apply_now)
					local record = localization.objects[object]

					if record == nil then
						record = {}
						localization.objects[object] = record
					end

					record[kind] = path

					if apply_now then
						methods.apply(object, kind, path)
					end
				end),

				register = a(function(object, path)
					if not methods.has(path) or not helpers.has_method(object, "ForceLocalization") then
						return
					end

					methods.track(object, "label", path, true)
				end),

				update = a(function(language_index)
					for object, record in pairs(localization.objects) do
						for kind, path in pairs(record) do
							methods.apply(object, kind, path, language_index)
						end
					end
				end),

				wrap = a(function(target, bind_self)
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
				end),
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
local localization = qLocalization.new({
	en = {
		ivp_group_hero = "Combo",
		ivp_group_items = "Items & Priority",
		ivp_group_orbs = "Auto Orbs",
		ivp_group_cd_panel = "Spell Bar",
		ivp_group_builder = "Combo Builder",
		ivp_group_combo_bar = "Combo Bar",
		ivp_group_interrupt = "Auto Interrupt",
		ivp_group_assist = "Survival & Diagnostics",
		ivp_group_slot_binds = "Combo Slot Selection",
		ivp_group_self_binds = "Self Cast Binds",
		ivp_group_spell_binds = "Quick Prepare Spells",
		ivp_group_target = "Target Selection",
		ivp_group_hitrun = "Hit and Run",
		ivp_group_units = "Unit Controller",
		ivp_group_hud_ind = "Ability & Item Indicators",
		ivp_enable = "Enable",
		ivp_enable_tip = "Master switch for Invoker Pro.",
		ivp_gear_extra = "Dynamic & Timing",
		ivp_debug = "Debug log",
		ivp_debug_tip = "Writes invoke, combo, and timing info to log.",
		ivp_manual_pause = "Manual order pause",
		ivp_manual_pause_tip = "Pause Auto Orbs after your own ability or orb order.",
		ivp_timing_offset = "Landing Timing Offset",
		ivp_timing_offset_tip = "Fine-tune Tornado/Eul drop timing (negative = cast earlier).",
		ivp_smart_tornado = "Smart Tornado Gate",
		ivp_smart_tornado_tip = "Avoid lifting enemy when allies are already hitting in melee/close range.",
		ivp_tornado_escape_check = "Hex/Silence Before Tornado",
		ivp_tornado_escape_check_tip = "If target has ready BKB or escape and Hex/Orchid is ready, control before Tornado.",
		ivp_smart_dyn_ss = "Smart Dynamic Sun Strike",
		ivp_smart_dyn_ss_tip = "In Dynamic, cast Sun Strike only under disable, cyclone, or heavy Ice Wall + Cold Snap slow.",
		ivp_dyn_spells = "Dynamic Combo Spells",
		ivp_dyn_spells_tip = "Enable or disable specific spells in Dynamic mode.",
		ivp_fog_combo_time = "Continue Combo in Fog",
		ivp_fog_combo_time_tip = "Seconds to keep casting AoE and timing spells onto last known position after target enters fog.",
		ivp_fog_chase = "Chase Into Fog",
		ivp_fog_chase_tip = "Walk into unwarded fog toward last seen target position during combo.",
		ivp_combo_key = "Target Combo",
		ivp_combo_key_tip = "Hold to run active combo on locked target.",
		ivp_cursor_key = "Cursor Combo",
		ivp_cursor_key_tip = "Hold to cast combo at ground cursor point.",
		ivp_gear_cursor = "Cursor behavior",
		ivp_cursor_follow = "Follow live cursor",
		ivp_cursor_follow_tip = "Update aim point continuously instead of locking on press.",
		ivp_precast_mode = "Prepare Spells",
		ivp_precast_mode_tip = "Automatically invoke opening spells from active slot.",
		ivp_precast_off = "Off",
		ivp_precast_key_mode = "By Key",
		ivp_precast_auto = "Always",
		ivp_precast_smart = "Auto (Combat)",
		ivp_precast_key = "Preparation Key",
		ivp_precast_key_tip = "Prepare opening spells while holding this key.",
		ivp_precast_d = "First Spell in Slot D",
		ivp_precast_d_tip = "Place first combo spell into slot D during preparation.",
		ivp_cast_crafted = "Use Ready Spells First",
		ivp_cast_crafted_tip = "In Dynamic mode prefer suitable spells already in D/F.",
		ivp_continue_dynamic = "Continue with Dynamic",
		ivp_continue_dynamic_tip = "Keep casting Dynamic actions after a custom slot finishes.",
		ivp_items_enable = "Item Usage & Conditions",
		ivp_items_enable_tip = "Allow automatic item casts during combos.",
		ivp_gear_item_cond = "Item Conditions",
		ivp_bkb_enemies = "BKB Min Enemies",
		ivp_bkb_enemies_tip = "Minimum enemies nearby to trigger BKB in combo.",
		ivp_bkb_hp = "BKB Below HP",
		ivp_bkb_hp_tip = "Also trigger BKB when hero HP falls below this percent.",
		ivp_hex_no_overlap = "Avoid Hex Overlap",
		ivp_hex_no_overlap_tip = "Chain Hex cleanly when stun or cyclone is ending.",
		ivp_mhammer_control_only = "Hammer/Starforge Only on Control",
		ivp_mhammer_control_only_tip = "Never channel Meteor Hammer or Starforge on an uncontrolled enemy in Dynamic.",
		ivp_refresher_min_cd = "Refresher Min Spells CD",
		ivp_refresher_min_cd_tip = "Use Refresher only when at least this many core spells are on CD.",
		ivp_blink_safe_dist = "Blink Offset Distance",
		ivp_blink_safe_dist_tip = "Keep this distance from target when blinking in.",
		ivp_items = "Offensive Items",
		ivp_items_tip = "Drag to set priority; click to toggle items in combo.",
		ivp_self_items = "Defensive Items",
		ivp_self_items_tip = "Self buffs triggered by combat conditions during combo.",
		ivp_linkens = "Break Linken's Sphere",
		ivp_linkens_tip = "Drag to set priority for breaking spell block.",
		ivp_auto_orbs = "Auto Orbs",
		ivp_auto_orbs_tip = "Return default orbs after casts and switch Q/W/E dynamically.",
		ivp_gear_orbs = "Orb Settings",
		ivp_default_orb = "Default Return Orb",
		ivp_default_orb_tip = "Automatically return 3 orbs after spells or attacks when idle.",
		ivp_orb_def_e = "Exort (Damage)",
		ivp_orb_def_q = "Quas (Regen)",
		ivp_orb_def_w = "Wex (Speed)",
		ivp_orb_def_none = "Do Not Return",
		ivp_default_orb_delay = "Return Delay",
		ivp_default_orb_delay_tip = "Seconds to wait after casts or manual orb presses before returning to default spheres.",
		ivp_quas_hp = "Quas Below HP",
		ivp_quas_hp_tip = "Switch to triple Quas below this HP percentage.",
		ivp_wex_walk = "Wex Walk Delay",
		ivp_wex_walk_tip = "Continuous move duration before switching to triple Wex.",
		ivp_exort_attack = "Exort on Attack",
		ivp_exort_attack_tip = "Switch to triple Exort immediately when attacking.",
		ivp_orb_no_invis = "Keep Ghost Walk Safe",
		ivp_orb_no_invis_tip = "Never switch orbs while invisible.",
		ivp_orb_mode = "Orb Work Mode",
		ivp_orb_mode_tip = "Choose when Auto Orbs may change active spheres.",
		ivp_orb_outside = "Outside Combo",
		ivp_orb_always = "Always",
		ivp_orb_combo = "Combo Only",
		ivp_orb_allowed = "Allowed Orbs",
		ivp_orb_allowed_tip = "Orbs permitted for automatic switching.",
		ivp_cd_panel = "Show Spell Bar",
		ivp_cd_panel_tip = "Shows Invoker spells and cooldowns.",
		ivp_cd_scale = "Spell Bar Size",
		ivp_cd_style = "Panel Style",
		ivp_style_classic = "Classic",
		ivp_style_rounded = "Rounded",
		ivp_style_titan = "Titan",
		ivp_cd_click_invoke = "Click to Invoke",
		ivp_cd_click_invoke_tip = "Left click any spell icon to invoke it immediately.",
		ivp_cd_orient = "Spell Bar Layout",
		ivp_cd_orient_h = "Horizontal",
		ivp_cd_orient_v = "Vertical",
		ivp_cd_orient_g = "Grid 2x5",
		ivp_cd_format = "Format",
		ivp_cd_fmt_compact = "Compact",
		ivp_cd_fmt_extended = "Extended (Orbs & D/F)",
		ivp_cd_filter = "Ability Filter",
		ivp_cd_flt_any = "Any",
		ivp_cd_flt_cd = "On Cooldown Only",
		ivp_cd_show_cd = "Show Cooldown Timers",
		ivp_hide_under_menu = "Hide When Menu Open",
		ivp_builder_key = "Open Combo Builder",
		ivp_builder_key_tip = "Toggle the 12-slot interactive Combo Builder.",
		ivp_builder_scale = "Builder Size",
		ivp_slot_count = "Builder Slots Count",
		ivp_slot_count_tip = "Number of editable combo slots shown (up to 12).",
		ivp_reset_combos = "Reset Default Combos",
		ivp_combo_bar = "Show Combo Bar",
		ivp_combo_bar_tip = "Compact on-screen bar for switching active combo slot.",
		ivp_combo_bar_scale = "Combo Bar Size",
		ivp_combo_bar_status = "Show Execution Status",
		ivp_combo_bar_preview = "Show Slot Queue Preview",
		ivp_auto_interrupt = "Auto Interrupt Casts",
		ivp_auto_interrupt_tip = "Cancel nearby enemy channels and teleports.",
		ivp_interrupt_spells = "Interrupt Spells",
		ivp_interrupt_spells_tip = "Drag to order Cold Snap or Tornado priority.",
		ivp_interrupt_tp = "Cancel Teleports",
		ivp_interrupt_channels = "Cancel Channeled Spells",
		ivp_interrupt_invoke = "Allow Invoke to Interrupt",
		ivp_interrupt_invoke_tip = "Invoke Cold Snap or Tornado if not currently in D/F.",
		ivp_auto_ghost_hp = "Panic Ghost Walk",
		ivp_auto_ghost_hp_tip = "Invoke and cast Ghost Walk on critical HP near enemies.",
		ivp_gear_ghost = "Panic Threshold",
		ivp_ghost_hp_pct = "Trigger Below HP",
		ivp_ghost_wex_after = "Switch Wex After Ghost",
		ivp_def_tornado = "Self-Save Defensive Tornado",
		ivp_def_tornado_tip = "Lift solo pursuing enemy with Tornado when HP is low and no allies nearby.",
		ivp_gear_def_tornado = "Defensive Tornado Settings",
		ivp_def_tornado_hp = "Below Hero HP",
		ivp_def_tornado_range = "Enemy Threat Distance",
		ivp_slot_bind_d = "Select Dynamic D",
		ivp_slot_bind_1 = "Select Combo 1",
		ivp_slot_bind_2 = "Select Combo 2",
		ivp_slot_bind_3 = "Select Combo 3",
		ivp_slot_bind_4 = "Select Combo 4",
		ivp_slot_bind_5 = "Select Combo 5",
		ivp_slot_bind_6 = "Select Combo 6",
		ivp_slot_bind_7 = "Select Combo 7",
		ivp_slot_bind_8 = "Select Combo 8",
		ivp_slot_bind_9 = "Select Combo 9",
		ivp_slot_bind_10 = "Select Combo 10",
		ivp_slot_bind_11 = "Select Combo 11",
		ivp_slot_bind_12 = "Select Combo 12",
		ivp_bind_self_ghost = "Ghost Walk",
		ivp_gear_self_ghost = "Ghost Walk Settings",
		ivp_self_ghost_wex = "Switch Triple Wex After",
		ivp_bind_self_alacrity = "Self Alacrity",
		ivp_spell_bind_quick = "Quick Cast After Invoke",
		ivp_spell_bind_quick_tip = "Automatically cast spell once right after hot-invoke finishes.",
		ivp_sb_mode_lbl = "Cast Mode",
		ivp_sb_mode_global = "Use Global Setting",
		ivp_sb_mode_cast = "Always Quick Cast",
		ivp_sb_mode_inv = "Invoke Only",
		ivp_sb_wall_angled = "Auto Angled Placement",
		ivp_sb_cold_snap = "Cold Snap",
		ivp_sb_ice_wall = "Ice Wall",
		ivp_sb_emp = "EMP",
		ivp_sb_tornado = "Tornado",
		ivp_sb_alacrity = "Alacrity",
		ivp_sb_deafening_blast = "Deafening Blast",
		ivp_sb_sun_strike = "Sun Strike",
		ivp_sb_cataclysm = "Cataclysm",
		ivp_sb_chaos_meteor = "Chaos Meteor",
		ivp_sb_forge_spirit = "Forge Spirit",
		ivp_target_style = "Target Lock Style",
		ivp_target_locked = "Locked",
		ivp_target_free = "Closest to Cursor",
		ivp_target_radius = "Search Radius",
		ivp_target_indicator = "Show Target Ring",
		ivp_target_works_on = "Works On",
		ivp_target_works_on_tip = "Additional unit types eligible as combo targets.",
		ivp_target_unsafe = "Unsafe Target Select",
		ivp_target_unsafe_tip = "Prefer closest enemy to hero even outside cursor lock.",
		ivp_no_target_mode = "If No Target",
		ivp_no_target_move = "Move to Cursor",
		ivp_no_target_idle = "Stay Still",
		ivp_hitrun = "Hit and Run",
		ivp_hitrun_tip = "Cancel backswing and step between attacks in combo.",
		ivp_attack_in_combo = "Attack in Combo",
		ivp_move_style = "Combo Movement",
		ivp_move_enemy = "To Enemy",
		ivp_move_cursor = "To Cursor",
		ivp_move_none = "Stay Still",
		ivp_keep_distance = "Keep Distance %",
		ivp_kiting = "Kiting (Step Back in Melee)",
		ivp_kiting_tip = "Step away between attacks if target gets too close.",
		ivp_unit_control = "Units in Combo",
		ivp_unit_control_tip = "Command Forged Spirits and illusions during combo.",
		ivp_unit_types = "Controlled Unit Types",
		ivp_unit_attack = "Attack Combo Target",
		ivp_unit_bodyblock = "Bodyblock Running Target",
		ivp_unit_utility = "Forged Spirit Micro Utility",
		ivp_unit_utility_tip = "Wake allies from Bane Nightmare and spread Forged Spirits around targets.",
		ivp_gear_unit_util = "Spirit Micro Rules",
		ivp_forge_wake_nightmare = "Wake Allies from Bane Nightmare",
		ivp_inv_item_badges = "HUD Inventory Item Toggle (On/Off)",
		ivp_inv_item_badges_tip = "Click On/Off directly on inventory item slots to enable/disable in combo.",
		ivp_hud_ability_ind = "Ability Invoke & Target Indicator",
		ivp_hud_ability_ind_tip = "Shows current queued invoke spell and active D/F status near hero.",
		ivp_inv_hotkey_toggle = "Alt+Click Slot to Toggle Item",
		ivp_inv_hotkey_toggle_tip = "Allow Alt+LMB anywhere on an inventory slot to toggle combo usage.",
		ivp_bind_combo_name = "Invoker Pro: Combo",
		ivp_bind_cursor_name = "Invoker Pro: Cursor Combo",
		ivp_bind_precast_name = "Invoker Pro: Prepare",
		ivp_bind_builder_name = "Invoker Pro: Builder",
		ivp_bind_slot_name = "Invoker Pro: Select Slot",
		ivp_bind_self_name = "Invoker Pro: Self Cast",
		ivp_bind_spell_name = "Invoker Pro: Prepare Spell",
		ivp_hud_builder_title = "Invoker Pro Combo Builder",
		ivp_hud_dyn = "Dynamic",
		ivp_hud_slot = "Slot",
		ivp_hud_timed = "Timed Order",
		ivp_hud_strict = "Raw Strict",
		ivp_hud_smart_items_on = "Smart Items: On",
		ivp_hud_smart_items_off = "Items: Slot Only",
		ivp_hud_clear = "Clear",
		ivp_hud_palette = "Spells and Items (LMB to Add)",
		ivp_hud_queue = "Combo Queue (LMB Hold & Drag / RMB Remove)",
		ivp_hud_empty = "Empty slot, click icons below to build combo",
		ivp_hud_dyn_title = "Dynamic Combo",
		ivp_hud_dyn_hint = "LMB: enable or disable spell in Dynamic",
		ivp_hud_dyn_all = "Enable All",
		ivp_st_idle = "Ready",
		ivp_st_invoke = "Invoking",
		ivp_st_wait_lift = "Wait Lift",
		ivp_st_wait_torn = "Wait Tornado",
		ivp_hud_fow = "FoW",
		ivp_st_cast = "Casting",
		ivp_st_linken = "Breaking Linken",
		ivp_st_done = "Attacking",
		ivp_st_no_target = "No Target",
		ivp_st_channel = "Channeling",
		ivp_badge_on = "On",
		ivp_badge_off = "Off",
		ivp_sec_unit = "s",
		ivp_group_iw_farm = "Ice Wall Farm",
		ivp_iw_farm_enable = "Double-Camp Visualizer",
		ivp_iw_farm_enable_tip = "Shows optimal Ice Wall frame, stand circle, and facing arrow between nearby camp pairs on Radiant and Dire.",
		ivp_gear_iw_farm = "Farm Indicator Settings",
		ivp_iw_farm_range = "Show Distance",
		ivp_iw_farm_range_tip = "Only display camp spots within this distance from Invoker.",
		ivp_iw_farm_only_alive = "Only With Visible Creeps",
		ivp_iw_farm_only_alive_tip = "Hide spots unless alive neutral creeps are currently visible near the camps.",
		ivp_iw_farm_color = "Indicator Color",
		ivp_iw_farm_alpha = "Transparency",
		ivp_gear_iw_farm_auto = "Auto-Cast Rules",
		ivp_iw_farm_auto_invoke = "Auto-Invoke Ice Wall",
		ivp_iw_farm_auto_invoke_tip = "Automatically invoke Ice Wall when positioned on a farm spot.",
		ivp_iw_farm_hammer = "Cast Meteor Hammer / Starforge",
		ivp_iw_farm_hammer_tip = "After placing the farm Ice Wall, automatically channel Meteor Hammer or Starforge onto the camp.",
		ivp_farm_stand = "STAND",
		ivp_farm_turn = "TURN",
		ivp_farm_ready = "READY",
		ivp_blink_mode = "Blink Behavior in Combo",
		ivp_blink_mode_tip = "Choose when Blink Dagger may be used automatically during combo.",
		ivp_blink_off = "Off (Slot Only)",
		ivp_blink_init = "Initiate Only (> 750)",
		ivp_blink_smart = "Smart in Combo",
		ivp_iw_farm_key = "Auto-Farm Camp Pair Key",
		ivp_iw_farm_key_tip = "Hold near a spot: walks into the circle, turns along the arrow, and casts a clean Ice Wall.",
		ivp_bind_farm_name = "Invoker Pro: Ice Wall Farm",
		ivp_farm_move = "MOVE",
		ivp_farm_wall = "WALL",
		ivp_farm_hammer = "HAMMER",
		ivp_group_ss = "Auto Sun Strike",
		ivp_group_steal = "Boss Steal",
		ivp_group_cata = "Auto Cataclysm",
		ivp_ss_enable = "Enable Auto Sun Strike",
		ivp_ss_enable_tip = "Automatically invokes and casts Sun Strike on guaranteed and high-confidence targets.",
		ivp_ss_min_mana = "Min Mana %",
		ivp_ss_with_scepter = "Allow Single SS With Scepter",
		ivp_ss_self_invoke = "Auto Invoke Sun Strike",
		ivp_ss_anti_overkill = "Anti-Overkill Check",
		ivp_ss_anti_overkill_tip = "Skip Sun Strike if nearby allies are already finishing a doomed low-HP target.",
		ivp_ss_landing = "Landing Timings",
		ivp_gear_ss_landing = "Landing Settings",
		ivp_ss_land_tp = "Teleports (TP Scroll)",
		ivp_ss_land_cyclone = "Cyclones / Astral / Aegis",
		ivp_ss_land_lethal = "Cyclone Lethal Only",
		ivp_ss_controlled = "Controlled & Channeling",
		ivp_gear_ss_ctrl = "Control Rules",
		ivp_ss_ctrl_mode = "Control Condition",
		ivp_ss_mode_always = "Always",
		ivp_ss_mode_lethal = "If Lethal",
		ivp_ss_mode_near = "Near Lethal",
		ivp_ss_hard_always = "Always Into Long Lockdowns",
		ivp_ss_channel = "Channeled Spells",
		ivp_ss_moving = "Lethal Moving / Standing",
		ivp_gear_ss_moving = "Prediction Filters",
		ivp_ss_walk_time = "Stable Run Time",
		ivp_ss_idle_time = "Standing Still Time",
		ivp_ss_dodge_pause = "Pause Dodger After 2 Misses",
		ivp_ss_safety_rad = "No Auto SS Near Enemies",
		ivp_ss_safety_rad_tip = "Pauses global Auto Sun Strike when an enemy hero is within this distance.",
		ivp_ss_visual = "Show SS Ground Circle",
		ivp_ss_quick_bar = "Top-Bar Portrait Sun Strike",
		ivp_ss_quick_bar_tip = "Compact SS buttons directly under enemy top-bar portraits (LMB predicted SS, RMB toggle auto-SS block).",
		ivp_ss_roshan = "Auto Steal Roshan",
		ivp_ss_tormentor = "Auto Steal Tormentor",
		ivp_cata_enable = "Enable Auto Cataclysm",
		ivp_cata_enable_tip = "Automatically casts Cataclysm when multiple enemies are locked down or lifted in Tornado.",
		ivp_cata_min_mana = "Min Mana %",
		ivp_cata_mode = "Cataclysm Condition",
		ivp_cata_min_heroes = "Min Controlled Heroes",
		ivp_cata_self_invoke = "Auto Invoke Cataclysm",
		ivp_cata_tornado = "Sync With Tornado",
		ivp_cata_refresher = "Use Refresher After Cataclysm",
		ivp_act_cold_snap = "Cold Snap",
		ivp_act_ghost_walk = "Ghost Walk",
		ivp_act_ice_wall = "Ice Wall",
		ivp_act_emp = "EMP",
		ivp_act_tornado = "Tornado",
		ivp_act_alacrity = "Alacrity",
		ivp_act_sun_strike = "Sun Strike",
		ivp_act_cataclysm = "Cataclysm",
		ivp_act_forge_spirit = "Forge Spirit",
		ivp_act_chaos_meteor = "Chaos Meteor",
		ivp_act_deafening_blast = "Deafening Blast",
		ivp_act_hex = "Hex",
		ivp_act_bloodthorn = "Bloodthorn",
		ivp_act_orchid = "Orchid",
		ivp_act_nullifier = "Nullifier",
		ivp_act_ethereal = "Ethereal Blade",
		ivp_act_dagon = "Dagon",
		ivp_act_shiva = "Shiva's Guard",
		ivp_act_veil = "Veil of Discord",
		ivp_act_gleipnir = "Gleipnir",
		ivp_act_atos = "Rod of Atos",
		ivp_act_eul = "Eul's Scepter",
		ivp_act_wind_waker = "Wind Waker",
		ivp_act_vessel = "Spirit Vessel",
		ivp_act_urn = "Urn of Shadows",
		ivp_act_essence_distiller = "Essence Distiller",
		ivp_act_meteor_hammer = "Meteor Hammer",
		ivp_act_starforge = "Starforge",
		ivp_act_crellas_crozier = "Crella's Crozier",
		ivp_act_skypiercer = "Skypiercer",
		ivp_act_caduceus = "Caduceus",
		ivp_act_abyssal = "Abyssal Blade",
		ivp_act_diffusal = "Diffusal Blade",
		ivp_act_disperser = "Disperser",
		ivp_act_halberd = "Heaven's Halberd",
		ivp_act_harpoon = "Harpoon",
		ivp_act_force_staff = "Force Staff",
		ivp_act_hurricane_pike = "Hurricane Pike",
		ivp_act_refresher = "Refresher Orb",
		ivp_act_bkb = "BKB",
		ivp_act_lotus = "Lotus Orb",
		ivp_act_glimmer = "Glimmer Cape",
		ivp_act_ghost = "Ghost Scepter",
		ivp_act_bloodstone = "Bloodstone",
		ivp_act_blade_mail = "Blade Mail",
		ivp_act_manta = "Manta Style",
		ivp_act_pipe = "Pipe",
		ivp_act_crimson = "Crimson Guard",
		ivp_act_solar = "Solar Crest",
		ivp_act_mjollnir = "Mjollnir",
		ivp_act_blink = "Blink Dagger",
		ivp_auto_dispel = "Auto-Dispel Tornado",
		ivp_auto_dispel_tip = "Automatically purge dangerous buffs and power runes from nearby enemies with Tornado.",
		ivp_gear_dispel = "Dispel Rules",
		ivp_dispel_invoke = "Auto-Invoke Tornado",
		ivp_dispel_range = "Max Range",
		ivp_auto_alacrity = "Smart Auto-Alacrity",
		ivp_auto_alacrity_tip = "Automatically cast Alacrity on attacking allies or Invoker when fighting.",
		ivp_gear_alacrity = "Alacrity Rules",
		ivp_alacrity_ally = "Buff Attacking Carry Ally",
		ivp_alacrity_invoke = "Auto-Invoke Alacrity",
		ivp_alacrity_mana = "Min Mana %",
		ivp_ghost_purge_save = "Auto-Purge Dust / Silence Before Ghost",
		ivp_ghost_purge_save_tip = "Automatically use ready Disperser, Manta, or Lotus to dispel Dust, Silence, or Root right before Ghost Walk.",
		ivp_neutrals_enable = "Use Neutral Items",
		ivp_neutrals_enable_tip = "Allow Invoker Pro to automatically cast active neutral items in combo and for saves.",
		ivp_gear_neutrals = "Neutral Item Rules",
		ivp_neutral_save_hp = "Save Neutral Below HP",
		ivp_neutral_save_hp_tip = "HP threshold to trigger defensive neutral items and Psychic Headband push.",
		ivp_fallen_sky_control_only = "Fallen Sky Only on Control",
		ivp_fallen_sky_control_only_tip = "Only cast Fallen Sky onto enemies in Tornado, stun, hex, root, or Ice Wall.",
		ivp_neutral_off = "Offensive Neutrals",
		ivp_neutral_off_tip = "Active neutral items used offensively in combos (drag to reorder priority).",
		ivp_neutral_def = "Defensive & Save Neutrals",
		ivp_neutral_def_tip = "Active neutral items used to survive, heal, or push away diving enemies.",
		ivp_act_fallen_sky = "Fallen Sky",
		ivp_act_jidi_pollen_bag = "Jidi Pollen Bag",
		ivp_act_crippling_crossbow = "Crippling Crossbow",
		ivp_act_brick = "Brick",
		ivp_act_heavy_blade = "Heavy Blade",
		ivp_act_demonicon = "Book of the Dead",
		ivp_act_riftshadow_prism = "Riftshadow Prism",
		ivp_act_kobold_cup = "Kobold Cup",
		ivp_act_minotaur_horn = "Minotaur Horn",
		ivp_act_psychic_headband = "Psychic Headband",
		ivp_act_idol_of_screeauk = "Idol of Scree'Auk",
		ivp_act_ash_legion_shield = "Ash Legion Shield",
		ivp_act_metamorphic_mandible = "Metamorphic Mandible",
		ivp_act_seeds_of_serenity = "Seeds of Serenity",
		ivp_act_polliwog_charm = "Polliwog Charm",
		ivp_act_mana_draught = "Mana Draught",
		ivp_act_flicker = "Flicker",
		ivp_combo_end_ghost = "Ghost Walk After Combo",
		ivp_combo_end_ghost_tip = "Automatically enter Ghost Walk after finishing or releasing a combo.",
		ivp_gear_ceg = "End-Combo Ghost Walk Rules",
		ivp_ceg_off = "Off",
		ivp_ceg_done = "After Combo Finishes",
		ivp_ceg_lowhp = "On Low HP After Combo",
		ivp_ceg_always = "Always After Cast / Release",
		ivp_combo_end_ghost_hp = "Trigger Below HP",
		ivp_combo_end_ghost_wex = "Switch Triple Wex After",
		ivp_forge_spread = "Spread Forged Spirits Apart",
		ivp_forge_spread_tip = "Positions multiple Forged Spirits at different angles so AoE/cleave cannot kill both easily.",
		ivp_ss_in_invis = "Cast while invisible",
		ivp_ss_in_invis_tip = "Allow Auto Sun Strike and Cataclysm to cast while invisible; casting breaks invisibility.",
		ivp_ss_cam_move = "Move camera",
		ivp_ss_cam_move_tip = "Move camera to off-screen Auto Sun Strike target before casting.",
		ivp_gear_ss_cam = "Camera settings",
		ivp_ss_cam_only = "SS only inside camera",
		ivp_ss_cam_only_tip = "Only cast Auto Sun Strike when target point is inside camera view; waits for camera move if enabled.",
		ivp_ss_cam_return = "Return camera after SS",
		ivp_ss_cam_return_tip = "Return camera to previous position after Sun Strike lands; manual camera movement cancels return.",
		ivp_ss_cam_return_delay = "Return delay",
		ivp_ss_cam_return_delay_tip = "Seconds after Sun Strike impact before returning camera.",
		ivp_ss_cam_cd = "Camera move cooldown",
		ivp_ss_cam_cd_tip = "Minimum seconds between automatic off-screen camera moves.",
	},
	ru = {
		ivp_group_hero = "Настройки героя",
		ivp_group_items = "Настройки предметов",
		ivp_group_orbs = "Настройки переключателя",
		ivp_group_cd_panel = "Панель перезарядок",
		ivp_group_builder = "Комбо билдер",
		ivp_group_combo_bar = "Панель комбо",
		ivp_group_interrupt = "Настройки прерывания",
		ivp_group_assist = "Спасение и логи",
		ivp_group_slot_binds = "Быстрый выбор слота",
		ivp_group_self_binds = "Применение на себя",
		ivp_group_spell_binds = "Предварительный каст",
		ivp_group_target = "Выбор цели",
		ivp_group_hitrun = "Атака и движение",
		ivp_group_units = "Контроллер юнитов",
		ivp_group_hud_ind = "Индикатор способностей и предметов",
		ivp_enable = "Включить",
		ivp_enable_tip = "Главный переключатель Invoker Pro.",
		ivp_gear_extra = "Динамика и тайминги",
		ivp_debug = "Подробный лог",
		ivp_debug_tip = "Пишет в лог шаги инвока, комбо и таймингов.",
		ivp_manual_pause = "Пауза после ручного приказа",
		ivp_manual_pause_tip = "Приостановка автосфер после нажатия ваших способностей или сфер.",
		ivp_timing_offset = "Коррекция тайминга ветров",
		ivp_timing_offset_tip = "Точная подстройка падения под ветра/Еул (отрицательное = раньше).",
		ivp_smart_tornado = "Умное Tornado",
		ivp_smart_tornado_tip = "Не поднимает цель в ветра, если союзники рядом уже бьют врага.",
		ivp_tornado_escape_check = "Сайленс/Хекс до Tornado",
		ivp_tornado_escape_check_tip = "Если у врага готов эскейп/BKB и доступен Хекс/Орчид, жмет контроль до ветров.",
		ivp_smart_dyn_ss = "Умный Sun Strike в Динамике",
		ivp_smart_dyn_ss_tip = "В Динамике кидает СС только под контроль, ветра или замедление стенкой и снэпом.",
		ivp_dyn_spells = "Заклинания в Динамике",
		ivp_dyn_spells_tip = "Какие способности разрешены в динамическом комбо.",
		ivp_fog_combo_time = "Память цели в тумане",
		ivp_fog_combo_time_tip = "Сколько секунд продолжать тайминги и AoE касты в последнюю точку после ухода цели в туман войны.",
		ivp_fog_chase = "Идти в туман за целью",
		ivp_fog_chase_tip = "Разрешить авто-сближению заходить в туман без вижна при удержании комбо.",
		ivp_combo_key = "Клавиша комбо",
		ivp_combo_key_tip = "Удерживайте для выполнения выбранного комбо по цели.",
		ivp_cursor_key = "Комбо по курсору",
		ivp_cursor_key_tip = "Удерживайте для прокаста в точку под курсором.",
		ivp_gear_cursor = "Наведение курсора",
		ivp_cursor_follow = "Следовать за курсором",
		ivp_cursor_follow_tip = "Обновлять точку в реальном времени вместо фиксации при нажатии.",
		ivp_precast_mode = "Режим предвар. каста",
		ivp_precast_mode_tip = "Автоматически вызывать стартовые спеллы выбранного слота.",
		ivp_precast_off = "Выкл",
		ivp_precast_key_mode = "Клавиша",
		ivp_precast_auto = "Всегда",
		ivp_precast_smart = "Авто (в бою)",
		ivp_precast_key = "Клавиша предвар. каста",
		ivp_precast_key_tip = "Готовит первые спеллы комбо пока клавиша удержана.",
		ivp_precast_d = "Предвар. каст в D",
		ivp_precast_d_tip = "Ставить первый спелл комбо именно в слот D при подготовке.",
		ivp_cast_crafted = "Кастовать, если создано",
		ivp_cast_crafted_tip = "В Динамике сначала тратит подходящие готовые спеллы из D/F.",
		ivp_continue_dynamic = "Переключить на динамическое",
		ivp_continue_dynamic_tip = "Продолжать динамическим комбо после завершения слота 1-12.",
		ivp_items_enable = "Использование предметов",
		ivp_items_enable_tip = "Разрешает автокаст предметов внутри комбо.",
		ivp_gear_item_cond = "Условия предметов",
		ivp_bkb_enemies = "BKB мин врагов рядом",
		ivp_bkb_enemies_tip = "Сколько врагов рядом нужно для авто-нажатия BKB в комбо.",
		ivp_bkb_hp = "BKB при ХП ниже",
		ivp_bkb_hp_tip = "Также нажимать BKB, если здоровье упало ниже этого процента.",
		ivp_hex_no_overlap = "Не перебивать контроль Хексом",
		ivp_hex_no_overlap_tip = "Чейнить Hex в конец стана или ветров без наложения.",
		ivp_mhammer_control_only = "Хаммер/Старфордж только под контроль",
		ivp_mhammer_control_only_tip = "В Динамике и умных предметах не ченнелит Хаммер/Старфордж в бегущую цель.",
		ivp_refresher_min_cd = "Refresher мин спеллов в КД",
		ivp_refresher_min_cd_tip = "Жать Refresher только если столько способностей на перезарядке.",
		ivp_blink_safe_dist = "Отступ блинка от цели",
		ivp_blink_safe_dist_tip = "На каком расстоянии от врага останавливаться после блинка.",
		ivp_items = "Атакующие предметы",
		ivp_items_tip = "Перетаскивайте для приоритета; клик включает или отключает.",
		ivp_self_items = "Командные и сейв предметы",
		ivp_self_items_tip = "Защитные предметы, используемые в комбо по условиям.",
		ivp_linkens = "Сбитие Линки",
		ivp_linkens_tip = "Приоритет предметов и Cold Snap для сбивания Linken's Sphere перед комбо.",
		ivp_auto_orbs = "Авто-переключение сфер",
		ivp_auto_orbs_tip = "Возвращает 3 сферы после каста и переключает Quas/Wex/Exort.",
		ivp_gear_orbs = "Пороги и возврат сфер",
		ivp_default_orb = "Дефолт сферы после каста",
		ivp_default_orb_tip = "Какие 3 сферы возвращать автоматически после кастов и тычек.",
		ivp_orb_def_e = "Exort (Урон тычки)",
		ivp_orb_def_q = "Quas (Реген)",
		ivp_orb_def_w = "Wex (Скорость)",
		ivp_orb_def_none = "Не возвращать",
		ivp_default_orb_delay = "Задержка возврата",
		ivp_default_orb_delay_tip = "Через сколько секунд после кастов и ручных нажатий сфер возвращать дефолтные сферы.",
		ivp_quas_hp = "Quas при ХП ниже",
		ivp_quas_hp_tip = "Включать три Quas при здоровье ниже порога.",
		ivp_wex_walk = "Время бега для Wex",
		ivp_wex_walk_tip = "Сколько идти без остановки перед включением трех Wex.",
		ivp_exort_attack = "Exort при атаке",
		ivp_exort_attack_tip = "Мгновенно ставить три Exort в момент атаки.",
		ivp_orb_no_invis = "Не сбивать Ghost Walk",
		ivp_orb_no_invis_tip = "Никогда не менять сферы под действием невидимости.",
		ivp_orb_mode = "Тип работы",
		ivp_orb_mode_tip = "Когда разрешено менять сферы автоматически.",
		ivp_orb_outside = "Вне комбо",
		ivp_orb_always = "Всегда",
		ivp_orb_combo = "В комбо",
		ivp_orb_allowed = "Сферы для переключения",
		ivp_orb_allowed_tip = "Какие сферы разрешено включать автоматически.",
		ivp_cd_panel = "Включить панель",
		ivp_cd_panel_tip = "Отображает заклинания Инвокера и их перезарядки.",
		ivp_cd_scale = "Размер",
		ivp_cd_style = "Стиль иконки",
		ivp_style_classic = "Классика",
		ivp_style_rounded = "Закругленный",
		ivp_style_titan = "Титан",
		ivp_cd_click_invoke = "Клик для создания",
		ivp_cd_click_invoke_tip = "Левый клик по иконке сразу инвокает спелл.",
		ivp_cd_orient = "Ориентация",
		ivp_cd_orient_h = "Горизонтально",
		ivp_cd_orient_v = "Вертикально",
		ivp_cd_orient_g = "Сетка 2x5",
		ivp_cd_format = "Формат",
		ivp_cd_fmt_compact = "Компактный",
		ivp_cd_fmt_extended = "Расширенный (сферы и D/F)",
		ivp_cd_filter = "Типы способностей",
		ivp_cd_flt_any = "Любой",
		ivp_cd_flt_cd = "Только в КД",
		ivp_cd_show_cd = "Показывать таймеры КД",
		ivp_hide_under_menu = "Скрывать при открытом меню",
		ivp_builder_key = "Открыть Комбо Билдер",
		ivp_builder_key_tip = "Открывает или скрывает редактор 12 слотов комбо на экране.",
		ivp_builder_scale = "Размер",
		ivp_slot_count = "Слотов в комбо",
		ivp_slot_count_tip = "Сколько слотов доступно для настройки и показа (до 12).",
		ivp_reset_combos = "Сбросить до стандартных комбо",
		ivp_combo_bar = "Включить панель комбо",
		ivp_combo_bar_tip = "Компактная полоска на экране для выбора активного слота.",
		ivp_combo_bar_scale = "Размер",
		ivp_combo_bar_status = "Показывать статус каста",
		ivp_combo_bar_preview = "Иконки очереди слота",
		ivp_auto_interrupt = "Прерывать способности",
		ivp_auto_interrupt_tip = "Автоматически сбивает вражеские касты и телепорты рядом.",
		ivp_interrupt_spells = "Способности для прерывания",
		ivp_interrupt_spells_tip = "Приоритет Cold Snap и Tornado для сбивания.",
		ivp_interrupt_tp = "Сбитие телепортов",
		ivp_interrupt_channels = "Прерывать способности",
		ivp_interrupt_invoke = "Инвокать для сбития",
		ivp_interrupt_invoke_tip = "Автоматически набирать Cold Snap или Tornado, если их нет в D/F.",
		ivp_auto_ghost_hp = "Авто Ghost Walk при лоу ХП",
		ivp_auto_ghost_hp_tip = "Срочно нажимает Ghost Walk при критическом здоровье рядом с врагом.",
		ivp_gear_ghost = "Порог спасения",
		ivp_ghost_hp_pct = "Срабатывать ниже ХП",
		ivp_ghost_wex_after = "Включать Wex после инвиза",
		ivp_def_tornado = "Сейв Tornado при преследовании",
		ivp_def_tornado_tip = "Поднимает одиночного врага в ветра, если вас догоняют на лоу ХП без союзников.",
		ivp_gear_def_tornado = "Настройки сейв-ветров",
		ivp_def_tornado_hp = "Ниже ХП героя",
		ivp_def_tornado_range = "Дистанция врага",
		ivp_slot_bind_d = "Выбрать Динамик D",
		ivp_slot_bind_1 = "Слот #1",
		ivp_slot_bind_2 = "Слот #2",
		ivp_slot_bind_3 = "Слот #3",
		ivp_slot_bind_4 = "Слот #4",
		ivp_slot_bind_5 = "Слот #5",
		ivp_slot_bind_6 = "Слот #6",
		ivp_slot_bind_7 = "Слот #7",
		ivp_slot_bind_8 = "Слот #8",
		ivp_slot_bind_9 = "Слот #9",
		ivp_slot_bind_10 = "Слот #10",
		ivp_slot_bind_11 = "Слот #11",
		ivp_slot_bind_12 = "Слот #12",
		ivp_bind_self_ghost = "Ghost Walk",
		ivp_gear_self_ghost = "Настройки Ghost Walk",
		ivp_self_ghost_wex = "Ставить три Wex после инвиза",
		ivp_bind_self_alacrity = "Alacrity на себя",
		ivp_spell_bind_quick = "Быстрый каст после Invoke",
		ivp_spell_bind_quick_tip = "Сразу применяет заклинание в курсор или врага после инвока.",
		ivp_sb_mode_lbl = "Режим нажатия",
		ivp_sb_mode_global = "Как в общей настройке",
		ivp_sb_mode_cast = "Всегда быстро кастовать",
		ivp_sb_mode_inv = "Только набрать",
		ivp_sb_wall_angled = "Умная стенка под углом",
		ivp_sb_cold_snap = "Cold Snap",
		ivp_sb_ice_wall = "Ice Wall",
		ivp_sb_emp = "EMP",
		ivp_sb_tornado = "Tornado",
		ivp_sb_alacrity = "Alacrity",
		ivp_sb_deafening_blast = "Deafening Blast",
		ivp_sb_sun_strike = "Sun Strike",
		ivp_sb_cataclysm = "Cataclysm",
		ivp_sb_chaos_meteor = "Chaos Meteor",
		ivp_sb_forge_spirit = "Forge Spirit",
		ivp_target_style = "Стиль",
		ivp_target_locked = "Фиксированная",
		ivp_target_free = "Ближе к курсору",
		ivp_target_radius = "Радиус поиска",
		ivp_target_indicator = "Индикатор цели",
		ivp_target_works_on = "Работает на",
		ivp_target_works_on_tip = "Дополнительные цели для комбо (иллюзии, клоны, медведь).",
		ivp_target_unsafe = "Небезопасный выбор",
		ivp_target_unsafe_tip = "Брать ближайшего к герою врага даже далеко от курсора.",
		ivp_no_target_mode = "Если нет цели",
		ivp_no_target_move = "Переместиться к курсору",
		ivp_no_target_idle = "Не двигаться",
		ivp_hitrun = "Включено",
		ivp_hitrun_tip = "Смещаться между тычками при удержании комбо по цели.",
		ivp_attack_in_combo = "Атака в комбо",
		ivp_move_style = "Стиль движения",
		ivp_move_enemy = "К цели",
		ivp_move_cursor = "К курсору",
		ivp_move_none = "Не передвигаться",
		ivp_keep_distance = "Сохранять дистанцию %",
		ivp_kiting = "Кайтинг",
		ivp_kiting_tip = "Отходить на дистанцию атаки между тычками, если враг подошел вплотную.",
		ivp_unit_control = "Юниты в комбо",
		ivp_unit_control_tip = "Управлять Форжами и иллюзиями во время комбо.",
		ivp_unit_types = "Типы юнитов",
		ivp_unit_attack = "Атаковать цель комбо",
		ivp_unit_bodyblock = "Блок врагов в комбо",
		ivp_unit_utility = "Микро-помощь Форжей",
		ivp_unit_utility_tip = "Сбитие сна Бейна и развод Форжей по сторонам вокруг цели.",
		ivp_gear_unit_util = "Функции Форжей",
		ivp_forge_wake_nightmare = "Будить союзников от сна Бейна",
		ivp_inv_item_badges = "Индикатор предметов (Вкл/Выкл в инвентаре)",
		ivp_inv_item_badges_tip = "Кликабельные кнопки Вкл/Выкл прямо на слотах предметов справа снизу.",
		ivp_hud_ability_ind = "Индикатор способностей у героя",
		ivp_hud_ability_ind_tip = "Показывает статус инвока и текущих слотов D/F.",
		ivp_inv_hotkey_toggle = "Переключение слота через Alt+Клик",
		ivp_inv_hotkey_toggle_tip = "Разрешить переключать Вкл/Выкл по Alt+ЛКМ на любом месте слота.",
		ivp_bind_combo_name = "Invoker Pro: Комбо",
		ivp_bind_cursor_name = "Invoker Pro: По курсору",
		ivp_bind_precast_name = "Invoker Pro: Предвар. каст",
		ivp_bind_builder_name = "Invoker Pro: Билдер",
		ivp_bind_slot_name = "Invoker Pro: Выбор слота",
		ivp_bind_self_name = "Invoker Pro: На себя",
		ivp_bind_spell_name = "Invoker Pro: Набрать спелл",
		ivp_hud_builder_title = "Конструктор комбо Invoker Pro",
		ivp_hud_dyn = "Динамик",
		ivp_hud_slot = "Слот",
		ivp_hud_timed = "Тайминг ветров",
		ivp_hud_strict = "Строгий (без пауз)",
		ivp_hud_smart_items_on = "Умные предметы: Вкл",
		ivp_hud_smart_items_off = "Предметы: Только слот",
		ivp_hud_clear = "Очистить",
		ivp_hud_palette = "Способности и предметы (ЛКМ добавить)",
		ivp_hud_queue = "Очередь комбо (ЛКМ зажать и тащить / ПКМ убрать)",
		ivp_hud_empty = "Слот пустой, нажмите на иконки ниже для сборки",
		ivp_hud_dyn_title = "Динамик комбо",
		ivp_hud_dyn_hint = "ЛКМ: вкл/выкл заклинание в Динамике",
		ivp_hud_dyn_all = "Вкл все",
		ivp_st_idle = "Готов",
		ivp_st_invoke = "Инвок",
		ivp_st_wait_lift = "Ждем ветра",
		ivp_st_wait_torn = "Полет ветров",
		ivp_hud_fow = "Туман",
		ivp_st_cast = "Каст",
		ivp_st_linken = "Сбитие Линки",
		ivp_st_done = "Бьем с руки",
		ivp_st_no_target = "Нет цели",
		ivp_st_channel = "Ченнелинг",
		ivp_badge_on = "Вкл",
		ivp_badge_off = "Выкл",
		ivp_sec_unit = "с",
		ivp_group_iw_farm = "Фарм через Ice Wall",
		ivp_iw_farm_enable = "Визуализация двойных кемпов",
		ivp_iw_farm_enable_tip = "Показывает рамку Ice Wall, круг позиции и стрелку разворота между парами кемпов на Radiant и Dire.",
		ivp_gear_iw_farm = "Настройки индикатора фарма",
		ivp_iw_farm_range = "Дистанция показа",
		ivp_iw_farm_range_tip = "Показывать точки фарма только в пределах этой дистанции от героя.",
		ivp_iw_farm_only_alive = "Только с видимыми крипами",
		ivp_iw_farm_only_alive_tip = "Скрывать точки, если рядом с кемпами сейчас нет видимых живых нейтралов.",
		ivp_iw_farm_color = "Цвет индикатора",
		ivp_iw_farm_alpha = "Прозрачность",
		ivp_gear_iw_farm_auto = "Правила авто-каста",
		ivp_iw_farm_auto_invoke = "Авто-инвок Ice Wall",
		ivp_iw_farm_auto_invoke_tip = "Автоматически набирает Ice Wall, когда вы встаете на точку фарма.",
		ivp_iw_farm_hammer = "Кастовать Meteor Hammer / Starforge",
		ivp_iw_farm_hammer_tip = "После постановки фарм-стенки автоматически кастовать Meteor Hammer или Starforge в кемп.",
		ivp_farm_stand = "ВСТАТЬ",
		ivp_farm_turn = "ПОВЕРНИСЬ",
		ivp_farm_ready = "ГОТОВО",
		ivp_blink_mode = "Режим Blink в комбо",
		ivp_blink_mode_tip = "Когда можно автоматически нажимать Blink Dagger в комбо.",
		ivp_blink_off = "Выкл (только в слоте)",
		ivp_blink_init = "Только инициация (> 750)",
		ivp_blink_smart = "Умный в комбо",
		ivp_iw_farm_key = "Кнопка авто-фарма кемпов",
		ivp_iw_farm_key_tip = "Удерживайте рядом с точкой: сам подойдет в круг, развернется по стрелке и поставит идеальный Ice Wall.",
		ivp_bind_farm_name = "Invoker Pro: Фарм через Ice Wall",
		ivp_farm_move = "ПОЗИЦИЯ",
		ivp_farm_wall = "СТЕНКА",
		ivp_farm_hammer = "ХАММЕР",
		ivp_group_ss = "Авто Sun Strike",
		ivp_group_steal = "Стил боссов",
		ivp_group_cata = "Авто Cataclysm",
		ivp_ss_enable = "Включить авто Sun Strike",
		ivp_ss_enable_tip = "Автоматически инвокает и кастует Sun Strike по надежным целям.",
		ivp_ss_min_mana = "Минимум маны %",
		ivp_ss_with_scepter = "Обычный SS при Скипетре",
		ivp_ss_self_invoke = "Авто-инвок Sun Strike",
		ivp_ss_anti_overkill = "Защита от оверкилла",
		ivp_ss_anti_overkill_tip = "Не тратит Sun Strike, если союзники рядом уже гарантированно добивают цель.",
		ivp_ss_landing = "SS при приземлении",
		ivp_gear_ss_landing = "Настройки приземления",
		ivp_ss_land_tp = "Телепорты (TP)",
		ivp_ss_land_cyclone = "Ветра / Еул / Астрал / Аегис",
		ivp_ss_land_lethal = "Ветра только под летальный урон",
		ivp_ss_controlled = "Цели в контроле и ченнелинге",
		ivp_gear_ss_ctrl = "Правила по контролю",
		ivp_ss_ctrl_mode = "Условие по контролю",
		ivp_ss_mode_always = "Всегда",
		ivp_ss_mode_lethal = "При летальном уроне",
		ivp_ss_mode_near = "Близко к летальному",
		ivp_ss_hard_always = "Всегда в долгий контроль",
		ivp_ss_channel = "Прерываемые касты",
		ivp_ss_moving = "Бегущие и стоячие цели",
		ivp_gear_ss_moving = "Фильтры предикта",
		ivp_ss_walk_time = "Время стабильного бега",
		ivp_ss_idle_time = "Время стояния на месте",
		ivp_ss_dodge_pause = "Пауза уклоняющегося после 2 промахов",
		ivp_ss_safety_rad = "Запрет авто SS рядом с врагом",
		ivp_ss_safety_rad_tip = "Отключает глобальный авто Sun Strike, если рядом есть вражеский герой.",
		ivp_ss_visual = "Круг Sun Strike на земле",
		ivp_ss_quick_bar = "Sun Strike под портретами (Top-Bar)",
		ivp_ss_quick_bar_tip = "Аккуратные кнопки под верхними портретами врагов (ЛКМ быстрый СС с предиктом, ПКМ блок авто-СС).",
		ivp_ss_roshan = "Стил Рошана",
		ivp_ss_tormentor = "Стил Торментора",
		ivp_cata_enable = "Включить авто Cataclysm",
		ivp_cata_enable_tip = "Автоматически применяет Cataclysm, когда враги в контроле или подняты в ветрах.",
		ivp_cata_min_mana = "Минимум маны %",
		ivp_cata_mode = "Условие Cataclysm",
		ivp_cata_min_heroes = "Минимум врагов",
		ivp_cata_self_invoke = "Авто-инвок Cataclysm",
		ivp_cata_tornado = "Синхронизация с Tornado",
		ivp_cata_refresher = "Refresher после Cataclysm",
		ivp_act_cold_snap = "Cold Snap",
		ivp_act_ghost_walk = "Ghost Walk",
		ivp_act_ice_wall = "Ice Wall",
		ivp_act_emp = "EMP",
		ivp_act_tornado = "Tornado",
		ivp_act_alacrity = "Alacrity",
		ivp_act_sun_strike = "Sun Strike",
		ivp_act_cataclysm = "Cataclysm",
		ivp_act_forge_spirit = "Forge Spirit",
		ivp_act_chaos_meteor = "Chaos Meteor",
		ivp_act_deafening_blast = "Deafening Blast",
		ivp_act_hex = "Хекс",
		ivp_act_bloodthorn = "Бладторн",
		ivp_act_orchid = "Орчид",
		ivp_act_nullifier = "Нулифаер",
		ivp_act_ethereal = "Езериал",
		ivp_act_dagon = "Дагон",
		ivp_act_shiva = "Шива",
		ivp_act_veil = "Вейл",
		ivp_act_gleipnir = "Глейпнир",
		ivp_act_atos = "Атос",
		ivp_act_eul = "Еул",
		ivp_act_wind_waker = "Винд Вейкер",
		ivp_act_vessel = "Вессел",
		ivp_act_urn = "Урна",
		ivp_act_essence_distiller = "Дистиллятор",
		ivp_act_meteor_hammer = "Метеор Хаммер",
		ivp_act_starforge = "Старфордж",
		ivp_act_crellas_crozier = "Посох Креллы",
		ivp_act_skypiercer = "Скайпирсер",
		ivp_act_caduceus = "Кадуцей",
		ivp_act_abyssal = "Абиссал",
		ivp_act_diffusal = "Диффуза",
		ivp_act_disperser = "Дисперсер",
		ivp_act_halberd = "Хальберда",
		ivp_act_harpoon = "Гарпун",
		ivp_act_force_staff = "Форс Стафф",
		ivp_act_hurricane_pike = "Пика",
		ivp_act_refresher = "Рефрешер",
		ivp_act_bkb = "БКБ",
		ivp_act_lotus = "Лотус",
		ivp_act_glimmer = "Глиммер",
		ivp_act_ghost = "Гост",
		ivp_act_bloodstone = "Бладстоун",
		ivp_act_blade_mail = "БМ",
		ivp_act_manta = "Манта",
		ivp_act_pipe = "Пайп",
		ivp_act_crimson = "Кримсон",
		ivp_act_solar = "Солар",
		ivp_act_mjollnir = "Мьельнир",
		ivp_act_blink = "Блинк",
		ivp_auto_dispel = "Авто-развеивание Tornado",
		ivp_auto_dispel_tip = "Автоматически снимает опасные баффы (Aeon Disk, Windrun, Ghost, ДД/Хаста) с врагов через Tornado.",
		ivp_gear_dispel = "Правила развеивания",
		ivp_dispel_invoke = "Авто-инвок Tornado",
		ivp_dispel_range = "Макс дистанция",
		ivp_auto_alacrity = "Умный авто-Alacrity",
		ivp_auto_alacrity_tip = "Автоматически баффает бьющего союзного кора или Инвокера в бою.",
		ivp_gear_alacrity = "Настройки Alacrity",
		ivp_alacrity_ally = "Баффать бьющего союзника",
		ivp_alacrity_invoke = "Авто-инвок Alacrity",
		ivp_alacrity_mana = "Минимум маны %",
		ivp_ghost_purge_save = "Снять Dust / Сайленс перед Ghost Walk",
		ivp_ghost_purge_save_tip = "Автоматически жмет готовый Disperser, Manta или Lotus для снятия Dust, сайленса или рута прямо перед Ghost Walk.",
		ivp_neutrals_enable = "Нейтральные предметы",
		ivp_neutrals_enable_tip = "Разрешить скрипту автоматически использовать активные нейтральные предметы в комбо и для сейва.",
		ivp_gear_neutrals = "Правила нейтралок",
		ivp_neutral_save_hp = "Сейв-нейтралки ниже ХП",
		ivp_neutral_save_hp_tip = "Порог здоровья для защитных нейтралок и отталкивания Psychic Headband.",
		ivp_fallen_sky_control_only = "Fallen Sky только под контроль",
		ivp_fallen_sky_control_only_tip = "Применять Fallen Sky только под ветра, стан, хекс, рут или стенку.",
		ivp_neutral_off = "Атакующие нейтралки",
		ivp_neutral_off_tip = "Активные нейтральные предметы для урона и контроля в комбо (перетаскивайте для приоритета).",
		ivp_neutral_def = "Сейв и защитные нейтралки",
		ivp_neutral_def_tip = "Активные нейтралки для выживания, регена, маны и отталкивания врагов.",
		ivp_act_fallen_sky = "Fallen Sky",
		ivp_act_jidi_pollen_bag = "Jidi Pollen Bag",
		ivp_act_crippling_crossbow = "Crippling Crossbow",
		ivp_act_brick = "Кирпич",
		ivp_act_heavy_blade = "Heavy Blade",
		ivp_act_demonicon = "Book of the Dead",
		ivp_act_riftshadow_prism = "Riftshadow Prism",
		ivp_act_kobold_cup = "Kobold Cup",
		ivp_act_minotaur_horn = "Minotaur Horn",
		ivp_act_psychic_headband = "Psychic Headband",
		ivp_act_idol_of_screeauk = "Idol of Scree'Auk",
		ivp_act_ash_legion_shield = "Ash Legion Shield",
		ivp_act_metamorphic_mandible = "Metamorphic Mandible",
		ivp_act_seeds_of_serenity = "Seeds of Serenity",
		ivp_act_polliwog_charm = "Polliwog Charm",
		ivp_act_mana_draught = "Mana Draught",
		ivp_act_flicker = "Flicker",
		ivp_combo_end_ghost = "Ghost Walk в конце комбо",
		ivp_combo_end_ghost_tip = "Автоматически уходить в Ghost Walk после завершения или отпускания комбо.",
		ivp_gear_ceg = "Условия Ghost Walk после комбо",
		ivp_ceg_off = "Выкл",
		ivp_ceg_done = "После завершения комбо",
		ivp_ceg_lowhp = "При лоу ХП после комбо",
		ivp_ceg_always = "Всегда после прокаста",
		ivp_combo_end_ghost_hp = "Срабатывать ниже ХП",
		ivp_combo_end_ghost_wex = "Включать три Wex после инвиза",
		ivp_forge_spread = "Разводить Форжей по сторонам",
		ivp_forge_spread_tip = "Расставляет Форжей под разными углами вокруг цели, чтобы их было сложнее убить одним AoE.",
		ivp_ss_in_invis = "Кастовать в инвизе",
		ivp_ss_in_invis_tip = "Разрешает авто Sun Strike и Cataclysm кастоваться даже в невидимости (сбивает инвиз).",
		ivp_ss_cam_move = "Перенос камеры",
		ivp_ss_cam_move_tip = "Переносит камеру к точке Auto Sun Strike за пределами экрана перед кастом.",
		ivp_gear_ss_cam = "Настройки камеры",
		ivp_ss_cam_only = "SS только в пределах камеры",
		ivp_ss_cam_only_tip = "Кастовать авто SS только если цель в области камеры; с переносом сначала сдвигает камеру.",
		ivp_ss_cam_return = "Вернуть камеру после SS",
		ivp_ss_cam_return_tip = "Возвращает камеру обратно после приземления Sun Strike; ручной сдвиг камеры отменяет возврат.",
		ivp_ss_cam_return_delay = "Задержка возврата",
		ivp_ss_cam_return_delay_tip = "Сколько секунд после приземления Sun Strike ждать перед возвратом камеры.",
		ivp_ss_cam_cd = "КД переноса камеры",
		ivp_ss_cam_cd_tip = "Минимальная пауза в секундах между автопереносами камеры за экран.",
	},
})

local UI = localization.WrapLibrary(Menu)
local L = localization.Get

local K = {
	HERO_NAME = "npc_dota_hero_invoker",
	DB_KEY = "invoker_pro",
	SLOTS_VER = 6,
	MAX_SLOTS = 12,
	MAX_ACTIONS = 16,
	ORB_INTERVAL = 0.03,
	INVOKE_TIMEOUT = 0.45,
	CAST_TIMEOUT = 0.34,
	DEFAULT_CMD_DELAY = 0.14,
	SPELL_ORDER = {
		"cold_snap", "ghost_walk", "ice_wall", "emp", "tornado",
		"alacrity", "sun_strike", "cataclysm", "forge_spirit", "chaos_meteor", "deafening_blast",
	},
	BAR_SPELLS = {
		"cold_snap", "ghost_walk", "ice_wall", "emp", "tornado",
		"alacrity", "sun_strike", "forge_spirit", "chaos_meteor", "deafening_blast",
	},
	BIND_SPELLS = {
		"cold_snap", "ice_wall", "emp", "tornado", "alacrity",
		"deafening_blast", "sun_strike", "cataclysm", "chaos_meteor", "forge_spirit",
	},
	DYN_SPELLS = {
		{ id = "tornado", label = "Tornado" },
		{ id = "emp", label = "EMP" },
		{ id = "chaos_meteor", label = "Chaos Meteor" },
		{ id = "deafening_blast", label = "Deafening Blast" },
		{ id = "cold_snap", label = "Cold Snap" },
		{ id = "ice_wall", label = "Ice Wall" },
		{ id = "sun_strike", label = "Sun Strike" },
		{ id = "cataclysm", label = "Cataclysm" },
		{ id = "alacrity", label = "Alacrity" },
		{ id = "forge_spirit", label = "Forge Spirit" },
	},
	ORBS = { Q = "invoker_quas", W = "invoker_wex", E = "invoker_exort" },
	ORB_MODS = {
		Q = "modifier_invoker_quas_instance",
		W = "modifier_invoker_wex_instance",
		E = "modifier_invoker_exort_instance",
	},
	SPELLS = {
		cold_snap = {
			ability = "invoker_cold_snap",
			recipe = { "Q", "Q", "Q" },
			target = "enemy",
			range = 1000,
			delay = 0.05,
			icon = "panorama/images/spellicons/invoker_cold_snap_png.vtex_c",
		},
		ghost_walk = {
			ability = "invoker_ghost_walk",
			recipe = { "Q", "Q", "W" },
			target = "none",
			range = 0,
			delay = 0.05,
			icon = "panorama/images/spellicons/invoker_ghost_walk_png.vtex_c",
		},
		ice_wall = {
			ability = "invoker_ice_wall",
			recipe = { "Q", "Q", "E" },
			target = "wall",
			range = 240,
			delay = 0.12,
			icon = "panorama/images/spellicons/invoker_ice_wall_png.vtex_c",
		},
		emp = {
			ability = "invoker_emp",
			recipe = { "W", "W", "W" },
			target = "point",
			range = 950,
			delay = 2.9,
			icon = "panorama/images/spellicons/invoker_emp_png.vtex_c",
		},
		tornado = {
			ability = "invoker_tornado",
			recipe = { "W", "W", "Q" },
			target = "point",
			range = 2000,
			speed = 1000,
			delay = 0.05,
			lift = { 1.2, 1.4, 1.6, 1.8, 2.0, 2.2, 2.4, 2.6, 2.8 },
			icon = "panorama/images/spellicons/invoker_tornado_png.vtex_c",
		},
		alacrity = {
			ability = "invoker_alacrity",
			recipe = { "W", "W", "E" },
			target = "self",
			range = 700,
			delay = 0.05,
			icon = "panorama/images/spellicons/invoker_alacrity_png.vtex_c",
		},
		sun_strike = {
			ability = "invoker_sun_strike",
			recipe = { "E", "E", "E" },
			target = "point",
			range = 99999,
			delay = 1.7,
			icon = "panorama/images/spellicons/invoker_sun_strike_png.vtex_c",
		},
		cataclysm = {
			ability = "invoker_sun_strike",
			recipe = { "E", "E", "E" },
			target = "cataclysm",
			range = 99999,
			delay = 1.7,
			icon = "panorama/images/spellicons/invoker/magus_apex/invoker_sun_strike_png.vtex_c",
		},
		forge_spirit = {
			ability = "invoker_forge_spirit",
			recipe = { "E", "E", "Q" },
			target = "none",
			range = 0,
			delay = 0.05,
			icon = "panorama/images/spellicons/invoker_forge_spirit_png.vtex_c",
		},
		chaos_meteor = {
			ability = "invoker_chaos_meteor",
			recipe = { "E", "E", "W" },
			target = "point",
			range = 700,
			delay = 1.3,
			speed = 300,
			icon = "panorama/images/spellicons/invoker_chaos_meteor_png.vtex_c",
		},
		deafening_blast = {
			ability = "invoker_deafening_blast",
			recipe = { "Q", "W", "E" },
			target = "point",
			range = 1000,
			speed = 1100,
			delay = 0.05,
			icon = "panorama/images/spellicons/invoker_deafening_blast_png.vtex_c",
		},
	},
	ITEMS = {
		hex = { menu = "Hex", names = { "item_sheepstick" }, target = "enemy", range = 800, delay = 0.02, icon = "panorama/images/items/sheepstick_png.vtex_c" },
		abyssal = { menu = "Abyssal Blade", names = { "item_abyssal_blade" }, target = "enemy", range = 160, delay = 0.02, pierce = true, icon = "panorama/images/items/abyssal_blade_png.vtex_c" },
		bloodthorn = { menu = "Bloodthorn", names = { "item_bloodthorn" }, target = "enemy", range = 900, delay = 0.02, icon = "panorama/images/items/bloodthorn_png.vtex_c" },
		orchid = { menu = "Orchid", names = { "item_orchid" }, target = "enemy", range = 900, delay = 0.02, icon = "panorama/images/items/orchid_png.vtex_c" },
		nullifier = { menu = "Nullifier", names = { "item_nullifier" }, target = "enemy", range = 900, delay = 0.15, pierce = true, icon = "panorama/images/items/nullifier_png.vtex_c" },
		ethereal = { menu = "Ethereal Blade", names = { "item_ethereal_blade" }, target = "enemy", range = 800, delay = 0.18, icon = "panorama/images/items/ethereal_blade_png.vtex_c" },
		crellas_crozier = { menu = "Crella's Crozier", names = { "item_crellas_crozier" }, target = "none", range = 850, delay = 0.02, icon = "panorama/images/items/crellas_crozier_png.vtex_c" },
		dagon = { menu = "Dagon", names = { "item_dagon_5", "item_dagon_4", "item_dagon_3", "item_dagon_2", "item_dagon" }, target = "enemy", range = 640, delay = 0.02, icon = "panorama/images/items/dagon_5_png.vtex_c" },
		shiva = { menu = "Shiva's Guard", names = { "item_shivas_guard" }, target = "none", range = 840, delay = 0.05, icon = "panorama/images/items/shivas_guard_png.vtex_c" },
		veil = { menu = "Veil of Discord", names = { "item_veil_of_discord" }, target = "none", range = 900, delay = 0.02, icon = "panorama/images/items/veil_of_discord_png.vtex_c" },
		gleipnir = { menu = "Gleipnir", names = { "item_gungir" }, target = "point", range = 1100, delay = 0.20, icon = "panorama/images/items/gungir_png.vtex_c" },
		atos = { menu = "Rod of Atos", names = { "item_rod_of_atos" }, target = "enemy", range = 1100, delay = 0.20, icon = "panorama/images/items/rod_of_atos_png.vtex_c" },
		eul = { menu = "Eul's Scepter", names = { "item_cyclone" }, target = "enemy", range = 550, delay = 0.02, cyclone = 2.5, icon = "panorama/images/items/cyclone_png.vtex_c" },
		wind_waker = { menu = "Wind Waker", names = { "item_wind_waker" }, target = "enemy", range = 550, delay = 0.02, cyclone = 2.5, icon = "panorama/images/items/wind_waker_png.vtex_c" },
		vessel = { menu = "Spirit Vessel", names = { "item_spirit_vessel" }, target = "enemy", range = 750, delay = 0.02, icon = "panorama/images/items/spirit_vessel_png.vtex_c" },
		urn = { menu = "Urn of Shadows", names = { "item_urn_of_shadows" }, target = "enemy", range = 750, delay = 0.02, icon = "panorama/images/items/urn_of_shadows_png.vtex_c" },
		essence_distiller = { menu = "Essence Distiller", names = { "item_essence_distiller" }, target = "enemy", range = 850, delay = 0.02, icon = "panorama/images/items/essence_distiller_png.vtex_c" },
		starforge = { menu = "Starforge", names = { "item_starforge" }, target = "point", range = 600, delay = 2.50, icon = "panorama/images/items/starforge_png.vtex_c" },
		meteor_hammer = { menu = "Meteor Hammer", names = { "item_meteor_hammer" }, target = "point", range = 600, delay = 2.50, icon = "panorama/images/items/meteor_hammer_png.vtex_c" },
		skypiercer = { menu = "Skypiercer", names = { "item_skypiercer" }, target = "enemy", range = 500, delay = 0.02, icon = "panorama/images/items/skypiercer_png.vtex_c" },
		caduceus = { menu = "Caduceus", names = { "item_caduceus" }, target = "enemy", range = 850, delay = 0.02, icon = "panorama/images/items/caduceus_png.vtex_c" },
		diffusal = { menu = "Diffusal Blade", names = { "item_diffusal_blade" }, target = "enemy", range = 600, delay = 0.02, icon = "panorama/images/items/diffusal_blade_png.vtex_c" },
		disperser = { menu = "Disperser", names = { "item_disperser" }, target = "enemy", range = 600, delay = 0.02, icon = "panorama/images/items/disperser_png.vtex_c" },
		halberd = { menu = "Heaven's Halberd", names = { "item_heavens_halberd" }, target = "enemy", range = 500, delay = 0.02, icon = "panorama/images/items/heavens_halberd_png.vtex_c" },
		harpoon = { menu = "Harpoon", names = { "item_harpoon" }, target = "enemy", range = 700, delay = 0.20, icon = "panorama/images/items/harpoon_png.vtex_c" },
		force_staff = { menu = "Force Staff", names = { "item_force_staff" }, target = "enemy", range = 550, delay = 0.02, icon = "panorama/images/items/force_staff_png.vtex_c" },
		hurricane_pike = { menu = "Hurricane Pike", names = { "item_hurricane_pike" }, target = "enemy", range = 650, delay = 0.02, icon = "panorama/images/items/hurricane_pike_png.vtex_c" },
		refresher = { menu = "Refresher Orb", names = { "item_refresher", "item_refresher_shard" }, target = "none", range = 0, delay = 0.02, icon = "panorama/images/items/refresher_png.vtex_c" },
		bkb = { menu = "Black King Bar", names = { "item_black_king_bar" }, target = "none", range = 0, delay = 0.02, icon = "panorama/images/items/black_king_bar_png.vtex_c" },
		lotus = { menu = "Lotus Orb", names = { "item_lotus_orb" }, target = "self", range = 900, delay = 0.02, icon = "panorama/images/items/lotus_orb_png.vtex_c" },
		glimmer = { menu = "Glimmer Cape", names = { "item_glimmer_cape" }, target = "self", range = 600, delay = 0.02, icon = "panorama/images/items/glimmer_cape_png.vtex_c" },
		ghost = { menu = "Ghost Scepter", names = { "item_ghost" }, target = "none", range = 0, delay = 0.02, icon = "panorama/images/items/ghost_png.vtex_c" },
		bloodstone = { menu = "Bloodstone", names = { "item_bloodstone" }, target = "none", range = 0, delay = 0.02, icon = "panorama/images/items/bloodstone_png.vtex_c" },
		blade_mail = { menu = "Blade Mail", names = { "item_blade_mail" }, target = "none", range = 0, delay = 0.02, icon = "panorama/images/items/blade_mail_png.vtex_c" },
		manta = { menu = "Manta Style", names = { "item_manta" }, target = "none", range = 0, delay = 0.02, icon = "panorama/images/items/manta_png.vtex_c" },
		pipe = { menu = "Pipe of Insight", names = { "item_pipe" }, target = "none", range = 0, delay = 0.02, icon = "panorama/images/items/pipe_png.vtex_c" },
		crimson = { menu = "Crimson Guard", names = { "item_crimson_guard" }, target = "none", range = 0, delay = 0.02, icon = "panorama/images/items/crimson_guard_png.vtex_c" },
		solar = { menu = "Solar Crest", names = { "item_solar_crest" }, target = "self", range = 900, delay = 0.02, icon = "panorama/images/items/solar_crest_png.vtex_c" },
		mjollnir = { menu = "Mjollnir", names = { "item_mjollnir" }, target = "self", range = 900, delay = 0.02, icon = "panorama/images/items/mjollnir_png.vtex_c" },
		blink = { menu = "Blink Dagger", names = { "item_arcane_blink", "item_swift_blink", "item_overwhelming_blink", "item_blink" }, target = "point", range = 1200, delay = 0.02, icon = "panorama/images/items/blink_png.vtex_c" },
		fallen_sky = { menu = "Fallen Sky", names = { "item_fallen_sky" }, target = "point", range = 1200, delay = 1.00, neutral = true, icon = "panorama/images/items/fallen_sky_png.vtex_c" },
		jidi_pollen_bag = { menu = "Jidi Pollen Bag", names = { "item_jidi_pollen_bag" }, target = "none", range = 850, delay = 0.02, neutral = true, icon = "panorama/images/items/jidi_pollen_bag_png.vtex_c" },
		crippling_crossbow = { menu = "Crippling Crossbow", names = { "item_crippling_crossbow" }, target = "enemy", range = 700, delay = 0.15, neutral = true, icon = "panorama/images/items/crippling_crossbow_png.vtex_c" },
		brick = { menu = "Brick", names = { "item_brick" }, target = "enemy", range = 600, delay = 0.15, neutral = true, icon = "panorama/images/items/brick_png.vtex_c" },
		heavy_blade = { menu = "Heavy Blade", names = { "item_heavy_blade" }, target = "point", range = 700, delay = 0.15, neutral = true, icon = "panorama/images/items/heavy_blade_png.vtex_c" },
		demonicon = { menu = "Book of the Dead", names = { "item_demonicon" }, target = "none", range = 900, delay = 0.02, neutral = true, icon = "panorama/images/items/demonicon_png.vtex_c" },
		riftshadow_prism = { menu = "Riftshadow Prism", names = { "item_riftshadow_prism" }, target = "none", range = 900, delay = 0.02, neutral = true, icon = "panorama/images/items/riftshadow_prism_png.vtex_c" },
		kobold_cup = { menu = "Kobold Cup", names = { "item_kobold_cup" }, target = "none", range = 1000, delay = 0.02, neutral = true, icon = "panorama/images/items/kobold_cup_png.vtex_c" },
		minotaur_horn = { menu = "Minotaur Horn", names = { "item_minotaur_horn" }, target = "none", range = 0, delay = 0.02, neutral = true, icon = "panorama/images/items/minotaur_horn_png.vtex_c" },
		psychic_headband = { menu = "Psychic Headband", names = { "item_psychic_headband" }, target = "enemy", range = 650, delay = 0.02, neutral = true, icon = "panorama/images/items/psychic_headband_png.vtex_c" },
		idol_of_screeauk = { menu = "Idol of Scree'Auk", names = { "item_idol_of_screeauk" }, target = "none", range = 0, delay = 0.02, neutral = true, icon = "panorama/images/items/idol_of_screeauk_png.vtex_c" },
		ash_legion_shield = { menu = "Ash Legion Shield", names = { "item_ash_legion_shield" }, target = "none", range = 0, delay = 0.02, neutral = true, icon = "panorama/images/items/ash_legion_shield_png.vtex_c" },
		metamorphic_mandible = { menu = "Metamorphic Mandible", names = { "item_metamorphic_mandible" }, target = "none", range = 0, delay = 0.02, neutral = true, icon = "panorama/images/items/metamorphic_mandible_png.vtex_c" },
		seeds_of_serenity = { menu = "Seeds of Serenity", names = { "item_seeds_of_serenity" }, target = "point", range = 350, delay = 0.02, neutral = true, icon = "panorama/images/items/seeds_of_serenity_png.vtex_c" },
		polliwog_charm = { menu = "Polliwog Charm", names = { "item_polliwog_charm" }, target = "self", range = 1000, delay = 0.02, neutral = true, icon = "panorama/images/items/polliwog_charm_png.vtex_c" },
		mana_draught = { menu = "Mana Draught", names = { "item_mana_draught" }, target = "none", range = 0, delay = 0.02, neutral = true, icon = "panorama/images/items/mana_draught_png.vtex_c" },
		flicker = { menu = "Flicker", names = { "item_flicker" }, target = "none", range = 0, delay = 0.02, neutral = true, icon = "panorama/images/items/flicker_png.vtex_c" },
	},
	OFF_ORDER = {
		"hex", "abyssal", "bloodthorn", "orchid", "nullifier", "ethereal", "crellas_crozier",
		"dagon", "shiva", "veil", "gleipnir", "atos", "eul", "wind_waker",
		"vessel", "urn", "essence_distiller", "starforge", "meteor_hammer",
		"skypiercer", "caduceus", "diffusal", "disperser", "halberd", "harpoon", "refresher",
	},
	DEF_ORDER = { "bkb", "lotus", "glimmer", "ghost", "bloodstone", "blade_mail", "manta", "pipe", "crimson", "solar", "mjollnir" },
	NEUTRAL_OFF_ORDER = { "fallen_sky", "jidi_pollen_bag", "crippling_crossbow", "brick", "heavy_blade", "demonicon", "riftshadow_prism", "kobold_cup" },
	NEUTRAL_DEF_ORDER = { "minotaur_horn", "psychic_headband", "idol_of_screeauk", "ash_legion_shield", "metamorphic_mandible", "seeds_of_serenity", "polliwog_charm", "mana_draught", "flicker" },
	LINK_ORDER = {
		"force_staff", "caduceus", "hurricane_pike", "psychic_headband", "crippling_crossbow", "brick", "atos", "eul", "wind_waker",
		"nullifier", "diffusal", "disperser", "halberd", "skypiercer",
		"orchid", "bloodthorn", "ethereal", "vessel", "urn", "essence_distiller", "dagon", "hex",
	},
	PALETTE_ITEMS = {
		"hex", "eul", "orchid", "atos", "meteor_hammer", "vessel",
		"nullifier", "ethereal", "crellas_crozier", "dagon", "shiva", "veil",
		"essence_distiller", "refresher", "bkb", "blink", "fallen_sky",
	},
	PAIRED_ITEMS = {
		meteor_hammer = {
			family = "hammer",
			left_icon = "panorama/images/items/meteor_hammer_png.vtex_c",
			right_icon = "panorama/images/items/starforge_png.vtex_c",
			priority = { "starforge", "meteor_hammer" },
		},
		starforge = {
			family = "hammer",
			left_icon = "panorama/images/items/meteor_hammer_png.vtex_c",
			right_icon = "panorama/images/items/starforge_png.vtex_c",
			priority = { "starforge", "meteor_hammer" },
		},
		orchid = {
			family = "orchid",
			left_icon = "panorama/images/items/orchid_png.vtex_c",
			right_icon = "panorama/images/items/bloodthorn_png.vtex_c",
			priority = { "bloodthorn", "orchid" },
		},
		bloodthorn = {
			family = "orchid",
			left_icon = "panorama/images/items/orchid_png.vtex_c",
			right_icon = "panorama/images/items/bloodthorn_png.vtex_c",
			priority = { "bloodthorn", "orchid" },
		},
		atos = {
			family = "atos",
			left_icon = "panorama/images/items/rod_of_atos_png.vtex_c",
			right_icon = "panorama/images/items/gungir_png.vtex_c",
			priority = { "gleipnir", "atos" },
		},
		gleipnir = {
			family = "atos",
			left_icon = "panorama/images/items/rod_of_atos_png.vtex_c",
			right_icon = "panorama/images/items/gungir_png.vtex_c",
			priority = { "gleipnir", "atos" },
		},
		eul = {
			family = "eul",
			left_icon = "panorama/images/items/cyclone_png.vtex_c",
			right_icon = "panorama/images/items/wind_waker_png.vtex_c",
			priority = { "wind_waker", "eul" },
		},
		wind_waker = {
			family = "eul",
			left_icon = "panorama/images/items/cyclone_png.vtex_c",
			right_icon = "panorama/images/items/wind_waker_png.vtex_c",
			priority = { "wind_waker", "eul" },
		},
		vessel = {
			family = "vessel",
			left_icon = "panorama/images/items/urn_of_shadows_png.vtex_c",
			right_icon = "panorama/images/items/spirit_vessel_png.vtex_c",
			priority = { "vessel", "urn" },
		},
		urn = {
			family = "vessel",
			left_icon = "panorama/images/items/urn_of_shadows_png.vtex_c",
			right_icon = "panorama/images/items/spirit_vessel_png.vtex_c",
			priority = { "vessel", "urn" },
		},
	},
	CYCLONE_MODS = {
		modifier_invoker_tornado = true,
		modifier_invoker_tornado_cyclone = true,
		modifier_eul_cyclone = true,
		modifier_wind_waker = true,
		modifier_windwaker = true,
		modifier_windwaker_cyclone = true,
		modifier_item_wind_waker = true,
		modifier_eul_wind_waker_thinker = true,
		modifier_brewmaster_storm_cyclone = true,
	},
	ESCAPE_ABILITIES = {
		antimage_blink = true,
		queenofpain_blink = true,
		faceless_void_time_walk = true,
		puck_phase_shift = true,
		puck_illusory_orb = true,
		storm_spirit_ball_lightning = true,
		ember_spirit_activate_fire_remnant = true,
		ember_spirit_sleight_of_fist = true,
		morphling_waveform = true,
		slark_pounce = true,
		slark_dark_pact = true,
		juggernaut_blade_fury = true,
		life_stealer_rage = true,
		phantom_assassin_phantom_strike = true,
		riki_blink_strike = true,
		riki_tricks_of_the_trade = true,
		mirana_leap = true,
		pangolier_swashbuckle = true,
		magnataur_skewer = true,
		sandking_burrowstrike = true,
		phoenix_icarus_dive = true,
		void_spirit_astral_step = true,
		void_spirit_dissimilate = true,
		weaver_shukuchi = true,
		abaddon_borrowed_time = true,
		ursa_enrage = true,
		tusk_snowball = true,
		obsidian_destroyer_astral_imprisonment = true,
		shadow_demon_disruption = true,
		omniknight_repel = true,
		weaver_time_lapse = true,
		phoenix_supernova = true,
		phantom_lancer_doppelwalk = true,
		oracle_false_promise = true,
		troll_warlord_battle_trance = true,
	},
	ESCAPE_ITEMS = {
		item_black_king_bar = true,
		item_manta = true,
		item_cyclone = true,
		item_wind_waker = true,
		item_force_staff = true,
		item_hurricane_pike = true,
		item_blink = true,
		item_arcane_blink = true,
		item_swift_blink = true,
		item_overwhelming_blink = true,
		item_satanic = true,
		item_minotaur_horn = true,
	},
	DISPEL_ABILITIES = {
		life_stealer_rage = true,
		juggernaut_blade_fury = true,
		slark_dark_pact = true,
		abaddon_aphotic_shield = true,
		abaddon_borrowed_time = true,
		oracle_fortunes_end = true,
		legion_commander_press_the_attack = true,
		omniknight_repel = true,
		tidehunter_kraken_shell = true,
		brewmaster_primal_split = true,
		weaver_time_lapse = true,
		phantom_lancer_doppelwalk = true,
		troll_warlord_battle_trance = true,
	},
	DISPEL_ITEMS = {
		item_black_king_bar = true,
		item_manta = true,
		item_lotus_orb = true,
		item_cyclone = true,
		item_wind_waker = true,
		item_disperser = true,
		item_guardian_greaves = true,
		item_satanic = true,
		item_minotaur_horn = true,
	},
	CHANNELS = {
		enigma_black_hole = true,
		bane_fiends_grip = true,
		crystal_maiden_freezing_field = true,
		witch_doctor_death_ward = true,
		pudge_dismember = true,
		shadow_shaman_shackles = true,
		pugna_life_drain = true,
		sandking_epicenter = true,
		warlock_upheaval = true,
		oracle_fortunes_end = true,
		tinker_rearm = true,
		tinker_keen_teleport = true,
		lion_mana_drain = true,
		keeper_of_the_light_illuminate = true,
		snapfire_mortimer_kisses = true,
		ringmaster_impalement = true,
		elder_titan_echo_stomp = true,
		dawnbreaker_solar_guardian = true,
		lich_sinister_gaze = true,
		monkey_king_primal_spring = true,
		windrunner_powershot = true,
		item_meteor_hammer = true,
		item_starforge = true,
	},
	HARD_LOCK_MODS = {
		modifier_faceless_void_chronosphere_freeze = true,
		modifier_enigma_black_hole_pull = true,
		modifier_enigma_black_hole_pull_scepter = true,
		modifier_legion_commander_duel = true,
		modifier_bane_fiends_grip = true,
		modifier_bane_fiends_grip_illusion = true,
		modifier_pudge_dismember = true,
		modifier_pudge_dismember_pull = true,
		modifier_batrider_flaming_lasso = true,
		modifier_shadow_shaman_shackles = true,
		modifier_beastmaster_primal_roar = true,
		modifier_magnataur_reverse_polarity = true,
		modifier_winter_wyvern_winters_curse_aura = true,
		modifier_winter_wyvern_winters_curse = true,
		modifier_axe_berserkers_call = true,
		modifier_rubick_telekinesis = true,
		modifier_treant_overgrowth = true,
		modifier_primal_beast_pulverize = true,
		modifier_primal_beast_pulverize_self = true,
		modifier_void_spirit_aether_remnant_pull = true,
	},
	LANDING_MODS = {
		modifier_invoker_tornado = "cyclone",
		modifier_invoker_tornado_cyclone = "cyclone",
		modifier_eul_cyclone = "cyclone",
		modifier_wind_waker = "cyclone",
		modifier_windwaker = "cyclone",
		modifier_windwaker_cyclone = "cyclone",
		modifier_item_wind_waker = "cyclone",
		modifier_eul_wind_waker_thinker = "cyclone",
		modifier_brewmaster_storm_cyclone = "cyclone",
		modifier_obsidian_destroyer_astral_imprisonment_prison = "astral",
		modifier_shadow_demon_disruption = "astral",
		modifier_aegis_reincarnation_debuff = "aegis",
	},
	UNKILLABLE_MODS = {
		modifier_dazzle_shallow_grave = true,
		modifier_oracle_false_promise_timer = true,
		modifier_abaddon_borrowed_time = true,
		modifier_item_aeon_disk_buff = true,
		modifier_nyx_assassin_spiked_carapace = true,
		modifier_troll_warlord_battle_trance = true,
	},
	DISPEL_TARGETS = {
		modifier_item_aeon_disk_buff = true,
		modifier_necrolyte_sadist_active = true,
		modifier_ghost_state = true,
		modifier_windrunner_windrun = true,
		modifier_pugna_decrepify = true,
		modifier_dark_seer_surge = true,
		modifier_ursa_overpower = true,
		modifier_abaddon_aphotic_shield = true,
		modifier_monkey_king_quadruple_tap_bonuses = true,
		modifier_item_glimmer_cape_fade = true,
		modifier_rune_doubledamage = true,
		modifier_rune_haste = true,
		modifier_rune_regen = true,
		modifier_rune_arcane = true,
	},
	BKB_MODS = {
		modifier_black_king_bar_immune = true,
		modifier_life_stealer_rage = true,
		modifier_juggernaut_blade_fury = true,
		modifier_omniknight_repel = true,
	},
	DUST_MODS = {
		modifier_item_dustofappearance = true,
		modifier_item_dustofappearance_thinker = true,
	},
	DEFAULT_SLOTS = {
		[1] = { timed = true, smart_items = true, actions = { "cold_snap", "forge_spirit", "sun_strike" } },
		[2] = { timed = true, smart_items = true, actions = { "cold_snap", "ice_wall", "sun_strike" } },
		[3] = { timed = true, smart_items = true, actions = { "tornado", "emp", "cold_snap" } },
		[4] = { timed = true, smart_items = true, actions = { "tornado", "sun_strike", "chaos_meteor" } },
		[5] = { timed = true, smart_items = true, actions = { "tornado", "emp", "ice_wall", "cold_snap" } },
		[6] = { timed = true, smart_items = true, actions = { "tornado", "sun_strike", "chaos_meteor", "deafening_blast" } },
		[7] = { timed = true, smart_items = true, actions = { "cold_snap", "chaos_meteor", "sun_strike", "deafening_blast" } },
		[8] = { timed = true, smart_items = true, actions = { "cold_snap", "ice_wall", "chaos_meteor", "deafening_blast" } },
		[9] = { timed = true, smart_items = true, actions = { "tornado", "emp", "chaos_meteor", "deafening_blast", "ice_wall" } },
		[10] = { timed = true, smart_items = true, actions = { "tornado", "emp", "cataclysm", "chaos_meteor", "deafening_blast" } },
		[11] = { timed = true, smart_items = true, actions = { "tornado", "emp", "cataclysm", "chaos_meteor", "deafening_blast", "refresher", "cataclysm", "chaos_meteor", "deafening_blast", "emp" } },
		[12] = { timed = true, smart_items = true, actions = { "cataclysm", "chaos_meteor", "deafening_blast", "ice_wall", "refresher", "cataclysm", "chaos_meteor", "deafening_blast", "emp" } },
	},
}

K.HUD_ITEM_MAP = {}
for _, id in ipairs(K.OFF_ORDER) do
	for _, nm in ipairs(K.ITEMS[id].names) do
		K.HUD_ITEM_MAP[nm] = { id = id, def = K.ITEMS[id], kind = "off" }
	end
end
for _, id in ipairs(K.DEF_ORDER) do
	for _, nm in ipairs(K.ITEMS[id].names) do
		K.HUD_ITEM_MAP[nm] = { id = id, def = K.ITEMS[id], kind = "def" }
	end
end
for _, nm in ipairs(K.ITEMS.blink.names) do
	K.HUD_ITEM_MAP[nm] = { id = "blink", def = K.ITEMS.blink, kind = "blink" }
end
for _, id in ipairs(K.NEUTRAL_OFF_ORDER) do
	for _, nm in ipairs(K.ITEMS[id].names) do
		K.HUD_ITEM_MAP[nm] = { id = id, def = K.ITEMS[id], kind = "neu_off" }
	end
end
for _, id in ipairs(K.NEUTRAL_DEF_ORDER) do
	for _, nm in ipairs(K.ITEMS[id].names) do
		K.HUD_ITEM_MAP[nm] = { id = id, def = K.ITEMS[id], kind = "neu_def" }
	end
end

local ui = {}

do
	local tab = UI.Create("Heroes", "Hero List", "Invoker Pro")
	tab:Image("panorama/images/heroes/icons/npc_dota_hero_invoker_png.vtex_c")

	local p_main = tab:Create("Main Settings")
	local g_hero = p_main:Create("ivp_group_hero", Enum.GroupSide.Left)
	local g_items = p_main:Create("ivp_group_items", Enum.GroupSide.Right)
	local g_orbs = p_main:Create("ivp_group_orbs", Enum.GroupSide.Right)

	ui.enable = g_hero:Switch("ivp_enable", true, "\u{f011}")
	ui.enable:ToolTip("ivp_enable_tip")
	local g_extra = ui.enable:Gear("ivp_gear_extra")
	ui.debug = g_extra:Switch("ivp_debug", false, "\u{f188}")
	ui.debug:ToolTip("ivp_debug_tip")
	ui.manual_pause = g_extra:Slider("ivp_manual_pause", 0.0, 10.0, 1.5, "%.1f s")
	ui.manual_pause:Icon("\u{f017}")
	ui.manual_pause:ToolTip("ivp_manual_pause_tip")
	ui.timing_offset = g_extra:Slider("ivp_timing_offset", -150, 150, 0, "%d ms")
	ui.timing_offset:Icon("\u{f017}")
	ui.timing_offset:ToolTip("ivp_timing_offset_tip")
	ui.smart_tornado = g_extra:Switch("ivp_smart_tornado", true, "\u{f72e}")
	ui.smart_tornado:ToolTip("ivp_smart_tornado_tip")
	ui.tornado_escape_check = g_extra:Switch("ivp_tornado_escape_check", true, "\u{f3ed}")
	ui.tornado_escape_check:ToolTip("ivp_tornado_escape_check_tip")
	ui.smart_dyn_ss = g_extra:Switch("ivp_smart_dyn_ss", true, "\u{f0e7}")
	ui.smart_dyn_ss:ToolTip("ivp_smart_dyn_ss_tip")
	local dyn_list = {}
	for _, entry in ipairs(K.DYN_SPELLS) do
		dyn_list[#dyn_list + 1] = { entry.label, K.SPELLS[entry.id].icon, true }
	end
	ui.dyn_spells = g_extra:MultiSelect("ivp_dyn_spells", dyn_list, false)
	ui.dyn_spells:Icon("\u{f0d0}")
	ui.dyn_spells:ToolTip("ivp_dyn_spells_tip")
	ui.fog_combo_time = g_extra:Slider("ivp_fog_combo_time", 0.0, 2.5, 1.5, "%.1f s")
	ui.fog_combo_time:Icon("\u{f06e}")
	ui.fog_combo_time:ToolTip("ivp_fog_combo_time_tip")
	ui.fog_chase = g_extra:Switch("ivp_fog_chase", false, "\u{f70c}")
	ui.fog_chase:ToolTip("ivp_fog_chase_tip")

	ui.combo_key = g_hero:Bind("ivp_combo_key", Enum.ButtonCode.KEY_MOUSE5, "\u{f11c}")
	ui.combo_key:ToolTip("ivp_combo_key_tip")
	ui.combo_key:Properties(L("ivp_bind_combo_name"))

	ui.cursor_key = g_hero:Bind("ivp_cursor_key", Enum.ButtonCode.KEY_NONE, "\u{f05b}")
	ui.cursor_key:ToolTip("ivp_cursor_key_tip")
	ui.cursor_key:Properties(L("ivp_bind_cursor_name"))
	local g_cur = ui.cursor_key:Gear("ivp_gear_cursor")
	ui.cursor_follow = g_cur:Switch("ivp_cursor_follow", false, "\u{f245}")
	ui.cursor_follow:ToolTip("ivp_cursor_follow_tip")

	ui.precast_mode = g_hero:Combo("ivp_precast_mode", { "ivp_precast_off", "ivp_precast_key_mode", "ivp_precast_auto", "ivp_precast_smart" }, 1)
	ui.precast_mode:Icon("\u{f0d0}")
	ui.precast_mode:ToolTip("ivp_precast_mode_tip")

	ui.precast_key = g_hero:Bind("ivp_precast_key", Enum.ButtonCode.KEY_NONE, "\u{f192}")
	ui.precast_key:ToolTip("ivp_precast_key_tip")
	ui.precast_key:Properties(L("ivp_bind_precast_name"))

	ui.precast_d = g_hero:Switch("ivp_precast_d", true, "\u{f12e}")
	ui.precast_d:ToolTip("ivp_precast_d_tip")
	ui.cast_crafted = g_hero:Switch("ivp_cast_crafted", true, "\u{f0e7}")
	ui.cast_crafted:ToolTip("ivp_cast_crafted_tip")
	ui.continue_dynamic = g_hero:Switch("ivp_continue_dynamic", true, "\u{f0ec}")
	ui.continue_dynamic:ToolTip("ivp_continue_dynamic_tip")

	ui.items_enable = g_items:Switch("ivp_items_enable", true, "\u{f1de}")
	ui.items_enable:ToolTip("ivp_items_enable_tip")
	local g_cond = ui.items_enable:Gear("ivp_gear_item_cond")
	ui.bkb_enemies = g_cond:Slider("ivp_bkb_enemies", 1, 5, 2, "%d")
	ui.bkb_enemies:Icon("\u{f0c0}")
	ui.bkb_enemies:ToolTip("ivp_bkb_enemies_tip")
	ui.bkb_hp = g_cond:Slider("ivp_bkb_hp", 10, 90, 45, "%d%%")
	ui.bkb_hp:Icon("\u{f004}")
	ui.bkb_hp:ToolTip("ivp_bkb_hp_tip")
	ui.hex_no_overlap = g_cond:Switch("ivp_hex_no_overlap", true, "\u{f017}")
	ui.hex_no_overlap:ToolTip("ivp_hex_no_overlap_tip")
	ui.mhammer_control_only = g_cond:Switch("ivp_mhammer_control_only", true, "\u{f0e7}")
	ui.mhammer_control_only:ToolTip("ivp_mhammer_control_only_tip")
	ui.refresher_min_cd = g_cond:Slider("ivp_refresher_min_cd", 1, 4, 2, "%d")
	ui.refresher_min_cd:Icon("\u{f021}")
	ui.refresher_min_cd:ToolTip("ivp_refresher_min_cd_tip")
	ui.blink_mode = g_cond:Combo("ivp_blink_mode", { "ivp_blink_off", "ivp_blink_init", "ivp_blink_smart" }, 0)
	ui.blink_mode:Icon("\u{f0e7}")
	ui.blink_mode:ToolTip("ivp_blink_mode_tip")
	ui.blink_safe_dist = g_cond:Slider("ivp_blink_safe_dist", 0, 350, 115, "%d")
	ui.blink_safe_dist:Icon("\u{f337}")
	ui.blink_safe_dist:ToolTip("ivp_blink_safe_dist_tip")

	local off_list = {}
	for _, id in ipairs(K.OFF_ORDER) do
		local d = K.ITEMS[id]
		off_list[#off_list + 1] = { d.menu, d.icon, true }
	end
	ui.items = g_items:MultiSelect("ivp_items", off_list, true)
	ui.items:Icon("\u{f009}")
	ui.items:ToolTip("ivp_items_tip")
	ui.items:DragAllowed(true)

	local def_list = {}
	for _, id in ipairs(K.DEF_ORDER) do
		local d = K.ITEMS[id]
		def_list[#def_list + 1] = { d.menu, d.icon, id == "bkb" }
	end
	ui.self_items = g_items:MultiSelect("ivp_self_items", def_list, false)
	ui.self_items:Icon("\u{f3ed}")
	ui.self_items:ToolTip("ivp_self_items_tip")
	ui.self_items:DragAllowed(true)

	local link_list = {
		{ "Cold Snap", K.SPELLS.cold_snap.icon, true },
	}
	for _, id in ipairs(K.LINK_ORDER) do
		local d = K.ITEMS[id]
		link_list[#link_list + 1] = { d.menu, d.icon, id == "force_staff" or id == "caduceus" or id == "atos" or id == "nullifier" or id == "orchid" }
	end
	ui.linkens = g_items:MultiSelect("ivp_linkens", link_list, false)
	ui.linkens:Image("panorama/images/items/sphere_png.vtex_c")
	ui.linkens:ToolTip("ivp_linkens_tip")
	ui.linkens:DragAllowed(true)

	ui.neutrals_enable = g_items:Switch("ivp_neutrals_enable", true, "\u{f005}")
	ui.neutrals_enable:ToolTip("ivp_neutrals_enable_tip")
	local g_neu = ui.neutrals_enable:Gear("ivp_gear_neutrals")
	ui.neutral_save_hp = g_neu:Slider("ivp_neutral_save_hp", 10, 85, 45, "%d%%")
	ui.neutral_save_hp:Icon("\u{f004}")
	ui.neutral_save_hp:ToolTip("ivp_neutral_save_hp_tip")
	ui.fallen_sky_control_only = g_neu:Switch("ivp_fallen_sky_control_only", true, K.ITEMS.fallen_sky.icon)
	ui.fallen_sky_control_only:ToolTip("ivp_fallen_sky_control_only_tip")
	local noff_list = {}
	for _, id in ipairs(K.NEUTRAL_OFF_ORDER) do
		local d = K.ITEMS[id]
		noff_list[#noff_list + 1] = { d.menu, d.icon, true }
	end
	ui.neutral_off = g_items:MultiSelect("ivp_neutral_off", noff_list, false)
	ui.neutral_off:Icon("\u{f0e7}")
	ui.neutral_off:ToolTip("ivp_neutral_off_tip")
	ui.neutral_off:DragAllowed(true)
	local ndef_list = {}
	for _, id in ipairs(K.NEUTRAL_DEF_ORDER) do
		local d = K.ITEMS[id]
		ndef_list[#ndef_list + 1] = { d.menu, d.icon, id ~= "flicker" }
	end
	ui.neutral_def = g_items:MultiSelect("ivp_neutral_def", ndef_list, false)
	ui.neutral_def:Icon("\u{f3ed}")
	ui.neutral_def:ToolTip("ivp_neutral_def_tip")
	ui.neutral_def:DragAllowed(true)

	ui.auto_orbs = g_orbs:Switch("ivp_auto_orbs", true, "\u{f021}")
	ui.auto_orbs:ToolTip("ivp_auto_orbs_tip")
	local g_orbs_cfg = ui.auto_orbs:Gear("ivp_gear_orbs")
	ui.default_orb = g_orbs_cfg:Combo("ivp_default_orb", { "ivp_orb_def_e", "ivp_orb_def_q", "ivp_orb_def_w", "ivp_orb_def_none" }, 0)
	ui.default_orb:Icon("\u{f192}")
	ui.default_orb:ToolTip("ivp_default_orb_tip")
	ui.default_orb_delay = g_orbs_cfg:Slider("ivp_default_orb_delay", 0.0, 10.0, 0.3, "%.1f s")
	ui.default_orb_delay:Icon("\u{f017}")
	ui.default_orb_delay:ToolTip("ivp_default_orb_delay_tip")
	ui.quas_hp = g_orbs_cfg:Slider("ivp_quas_hp", 10, 95, 70, "%d%%")
	ui.quas_hp:Icon("\u{f004}")
	ui.quas_hp:ToolTip("ivp_quas_hp_tip")
	ui.wex_walk = g_orbs_cfg:Slider("ivp_wex_walk", 0.0, 2.0, 0.35, "%.2f s")
	ui.wex_walk:Icon("\u{f70c}")
	ui.wex_walk:ToolTip("ivp_wex_walk_tip")
	ui.exort_attack = g_orbs_cfg:Switch("ivp_exort_attack", true, "\u{f0e7}")
	ui.exort_attack:ToolTip("ivp_exort_attack_tip")
	ui.orb_no_invis = g_orbs_cfg:Switch("ivp_orb_no_invis", true, "\u{f06e}")
	ui.orb_no_invis:ToolTip("ivp_orb_no_invis_tip")

	ui.orb_mode = g_orbs:Combo("ivp_orb_mode", { "ivp_orb_outside", "ivp_orb_always", "ivp_orb_combo" }, 1)
	ui.orb_mode:Icon("\u{f1de}")
	ui.orb_mode:ToolTip("ivp_orb_mode_tip")

	ui.orb_allowed = g_orbs:MultiSelect("ivp_orb_allowed", {
		{ "Quas", "panorama/images/spellicons/invoker_quas_png.vtex_c", true },
		{ "Wex", "panorama/images/spellicons/invoker_wex_png.vtex_c", true },
		{ "Exort", "panorama/images/spellicons/invoker_exort_png.vtex_c", true },
	}, true)
	ui.orb_allowed:Icon("\u{f192}")
	ui.orb_allowed:ToolTip("ivp_orb_allowed_tip")

	local p_panels = tab:Create("Panel Settings")
	local g_cd = p_panels:Create("ivp_group_cd_panel", Enum.GroupSide.Left)
	local g_bld = p_panels:Create("ivp_group_builder", Enum.GroupSide.Right)
	local g_cbar = p_panels:Create("ivp_group_combo_bar", Enum.GroupSide.Right)

	ui.cd_panel = g_cd:Switch("ivp_cd_panel", true, "\u{f009}")
	ui.cd_panel:ToolTip("ivp_cd_panel_tip")
	ui.cd_scale = g_cd:Slider("ivp_cd_scale", 70, 150, 100, "%d%%")
	ui.cd_scale:Icon("\u{f065}")
	ui.cd_style = g_cd:Combo("ivp_cd_style", { "ivp_style_classic", "ivp_style_rounded", "ivp_style_titan" }, 2)
	ui.cd_style:Icon("\u{f53f}")
	ui.cd_click_invoke = g_cd:Switch("ivp_cd_click_invoke", true, "\u{f245}")
	ui.cd_click_invoke:ToolTip("ivp_cd_click_invoke_tip")
	ui.cd_orient = g_cd:Combo("ivp_cd_orient", { "ivp_cd_orient_h", "ivp_cd_orient_v", "ivp_cd_orient_g" }, 0)
	ui.cd_orient:Icon("\u{f03a}")
	ui.cd_format = g_cd:Combo("ivp_cd_format", { "ivp_cd_fmt_compact", "ivp_cd_fmt_extended" }, 0)
	ui.cd_format:Icon("\u{f036}")
	ui.cd_filter = g_cd:Combo("ivp_cd_filter", { "ivp_cd_flt_any", "ivp_cd_flt_cd" }, 0)
	ui.cd_filter:Icon("\u{f0b0}")
	ui.cd_show_cd = g_cd:Switch("ivp_cd_show_cd", true, "\u{f017}")
	ui.hide_under_menu = g_cd:Switch("ivp_hide_under_menu", false, "\u{f5fd}")

	ui.builder_key = g_bld:Bind("ivp_builder_key", Enum.ButtonCode.KEY_7, "\u{f11c}")
	ui.builder_key:ToolTip("ivp_builder_key_tip")
	ui.builder_key:Properties(L("ivp_bind_builder_name"))
	ui.builder_scale = g_bld:Slider("ivp_builder_scale", 75, 140, 100, "%d%%")
	ui.builder_scale:Icon("\u{f065}")
	ui.slot_count = g_bld:Slider("ivp_slot_count", 1, K.MAX_SLOTS, K.MAX_SLOTS, "%d")
	ui.slot_count:Icon("\u{f0cb}")
	ui.slot_count:ToolTip("ivp_slot_count_tip")
	ui.reset_combos = g_bld:Button("ivp_reset_combos", function() end)
	ui.reset_combos:Icon("\u{f0e2}")

	ui.combo_bar = g_cbar:Switch("ivp_combo_bar", true, "\u{f00a}")
	ui.combo_bar:ToolTip("ivp_combo_bar_tip")
	ui.combo_bar_scale = g_cbar:Slider("ivp_combo_bar_scale", 75, 140, 100, "%d%%")
	ui.combo_bar_scale:Icon("\u{f065}")
	ui.combo_bar_status = g_cbar:Switch("ivp_combo_bar_status", true, "\u{f05a}")
	ui.combo_bar_preview = g_cbar:Switch("ivp_combo_bar_preview", true, "\u{f03e}")

	local p_auto = tab:Create("Auto Usage")
	local g_ss = p_auto:Create("ivp_group_ss", Enum.GroupSide.Left)
	local g_steal = p_auto:Create("ivp_group_steal", Enum.GroupSide.Left)
	local g_int = p_auto:Create("ivp_group_interrupt", Enum.GroupSide.Left)
	local g_cata = p_auto:Create("ivp_group_cata", Enum.GroupSide.Right)
	local g_ast = p_auto:Create("ivp_group_assist", Enum.GroupSide.Right)

	ui.ss_enable = g_ss:Switch("ivp_ss_enable", true, K.SPELLS.sun_strike.icon)
	ui.ss_enable:ToolTip("ivp_ss_enable_tip")
	ui.ss_min_mana = g_ss:Slider("ivp_ss_min_mana", 0, 80, 25, "%d%%")
	ui.ss_min_mana:Icon("\u{f295}")
	ui.ss_with_scepter = g_ss:Switch("ivp_ss_with_scepter", true, "\u{f0d0}")
	ui.ss_self_invoke = g_ss:Switch("ivp_ss_self_invoke", true, "\u{f021}")
	ui.ss_anti_overkill = g_ss:Switch("ivp_ss_anti_overkill", true, "\u{f3ed}")
	ui.ss_anti_overkill:ToolTip("ivp_ss_anti_overkill_tip")

	ui.ss_landing = g_ss:Switch("ivp_ss_landing", true, K.SPELLS.tornado.icon)
	local g_ssl = ui.ss_landing:Gear("ivp_gear_ss_landing")
	ui.ss_land_tp = g_ssl:Switch("ivp_ss_land_tp", true, "\u{f3c5}")
	ui.ss_land_cyclone = g_ssl:Switch("ivp_ss_land_cyclone", true, "\u{f72e}")
	ui.ss_land_lethal = g_ssl:Switch("ivp_ss_land_lethal", true, "\u{f0e7}")

	ui.ss_controlled = g_ss:Switch("ivp_ss_controlled", true, "\u{f05b}")
	local g_ssc = ui.ss_controlled:Gear("ivp_gear_ss_ctrl")
	ui.ss_ctrl_mode = g_ssc:Combo("ivp_ss_ctrl_mode", { "ivp_ss_mode_always", "ivp_ss_mode_lethal", "ivp_ss_mode_near" }, 1)
	ui.ss_ctrl_mode:Icon("\u{f0d0}")
	ui.ss_hard_always = g_ssc:Switch("ivp_ss_hard_always", true, "\u{f0e7}")
	ui.ss_channel = g_ssc:Switch("ivp_ss_channel", true, "\u{f017}")

	ui.ss_moving = g_ss:Switch("ivp_ss_moving", true, "\u{f70c}")
	local g_ssm = ui.ss_moving:Gear("ivp_gear_ss_moving")
	ui.ss_walk_time = g_ssm:Slider("ivp_ss_walk_time", 0.8, 3.5, 1.8, "%.1f s")
	ui.ss_walk_time:Icon("\u{f04e}")
	ui.ss_idle_time = g_ssm:Slider("ivp_ss_idle_time", 0.5, 3.0, 1.2, "%.1f s")
	ui.ss_idle_time:Icon("\u{f017}")
	ui.ss_dodge_pause = g_ssm:Switch("ivp_ss_dodge_pause", true, "\u{f04c}")

	ui.ss_safety_rad = g_ss:Slider("ivp_ss_safety_rad", 0, 1500, 550, "%d")
	ui.ss_safety_rad:Icon("\u{f05b}")
	ui.ss_safety_rad:ToolTip("ivp_ss_safety_rad_tip")
	ui.ss_in_invis = g_ss:Switch("ivp_ss_in_invis", false, "\u{f06e}")
	ui.ss_in_invis:ToolTip("ivp_ss_in_invis_tip")
	ui.ss_cam_move = g_ss:Switch("ivp_ss_cam_move", false, "\u{f03d}")
	ui.ss_cam_move:ToolTip("ivp_ss_cam_move_tip")
	local g_sscam = ui.ss_cam_move:Gear("ivp_gear_ss_cam")
	ui.ss_cam_only = g_sscam:Switch("ivp_ss_cam_only", false, "\u{f06e}")
	ui.ss_cam_only:ToolTip("ivp_ss_cam_only_tip")
	ui.ss_cam_return = g_sscam:Switch("ivp_ss_cam_return", true, "\u{f0e2}")
	ui.ss_cam_return:ToolTip("ivp_ss_cam_return_tip")
	ui.ss_cam_return_delay = g_sscam:Slider("ivp_ss_cam_return_delay", 1.0, 5.0, 2.5, "%.1f s")
	ui.ss_cam_return_delay:Icon("\u{f017}")
	ui.ss_cam_return_delay:ToolTip("ivp_ss_cam_return_delay_tip")
	ui.ss_cam_cd = g_sscam:Slider("ivp_ss_cam_cd", 0.5, 10.0, 3.0, "%.1f s")
	ui.ss_cam_cd:Icon("\u{f017}")
	ui.ss_cam_cd:ToolTip("ivp_ss_cam_cd_tip")
	ui.ss_visual = g_ss:Switch("ivp_ss_visual", true, "\u{f06e}")
	ui.ss_quick_bar = g_ss:Switch("ivp_ss_quick_bar", true, "\u{f0c0}")
	ui.ss_quick_bar:ToolTip("ivp_ss_quick_bar_tip")

	ui.ss_roshan = g_steal:Switch("ivp_ss_roshan", false, "panorama/images/hud/icon_roshan_psd.vtex_c")
	ui.ss_tormentor = g_steal:Switch("ivp_ss_tormentor", false, "panorama/images/control_icons/24px/tormentor_png.vtex_c")

	ui.auto_interrupt = g_int:Switch("ivp_auto_interrupt", true, "\u{f0e7}")
	ui.auto_interrupt:ToolTip("ivp_auto_interrupt_tip")
	ui.interrupt_spells = g_int:MultiSelect("ivp_interrupt_spells", {
		{ "Cold Snap", K.SPELLS.cold_snap.icon, true },
		{ "Tornado", K.SPELLS.tornado.icon, true },
	}, true)
	ui.interrupt_spells:Icon("\u{f0d0}")
	ui.interrupt_spells:ToolTip("ivp_interrupt_spells_tip")
	ui.interrupt_spells:DragAllowed(true)
	ui.interrupt_tp = g_int:Switch("ivp_interrupt_tp", true, "\u{f3c5}")
	ui.interrupt_channels = g_int:Switch("ivp_interrupt_channels", true, "\u{f05e}")
	ui.interrupt_invoke = g_int:Switch("ivp_interrupt_invoke", true, "\u{f021}")
	ui.interrupt_invoke:ToolTip("ivp_interrupt_invoke_tip")

	ui.cata_enable = g_cata:Switch("ivp_cata_enable", true, K.SPELLS.cataclysm.icon)
	ui.cata_enable:ToolTip("ivp_cata_enable_tip")
	ui.cata_min_mana = g_cata:Slider("ivp_cata_min_mana", 0, 80, 25, "%d%%")
	ui.cata_min_mana:Icon("\u{f295}")
	ui.cata_mode = g_cata:Combo("ivp_cata_mode", { "ivp_ss_mode_always", "ivp_ss_mode_lethal", "ivp_ss_mode_near" }, 2)
	ui.cata_mode:Icon("\u{f0d0}")
	ui.cata_min_heroes = g_cata:Slider("ivp_cata_min_heroes", 1, 5, 2, "%d")
	ui.cata_min_heroes:Icon("\u{f0c0}")
	ui.cata_self_invoke = g_cata:Switch("ivp_cata_self_invoke", true, "\u{f021}")
	ui.cata_tornado = g_cata:Switch("ivp_cata_tornado", true, K.SPELLS.tornado.icon)
	ui.cata_refresher = g_cata:Switch("ivp_cata_refresher", false, K.ITEMS.refresher.icon)

	ui.auto_ghost_hp = g_ast:Switch("ivp_auto_ghost_hp", false, "\u{f06e}")
	ui.auto_ghost_hp:ToolTip("ivp_auto_ghost_hp_tip")
	local g_ghost = ui.auto_ghost_hp:Gear("ivp_gear_ghost")
	ui.ghost_hp_pct = g_ghost:Slider("ivp_ghost_hp_pct", 5, 50, 20, "%d%%")
	ui.ghost_hp_pct:Icon("\u{f004}")
	ui.ghost_wex_after = g_ghost:Switch("ivp_ghost_wex_after", true, "\u{f0e7}")

	ui.combo_end_ghost = g_ast:Combo("ivp_combo_end_ghost", { "ivp_ceg_off", "ivp_ceg_done", "ivp_ceg_lowhp", "ivp_ceg_always" }, 0)
	ui.combo_end_ghost:Icon("\u{f06e}")
	ui.combo_end_ghost:ToolTip("ivp_combo_end_ghost_tip")
	local g_ceg = ui.combo_end_ghost:Gear("ivp_gear_ceg")
	ui.combo_end_ghost_hp = g_ceg:Slider("ivp_combo_end_ghost_hp", 10, 80, 40, "%d%%")
	ui.combo_end_ghost_hp:Icon("\u{f004}")
	ui.combo_end_ghost_wex = g_ceg:Switch("ivp_combo_end_ghost_wex", true, "\u{f0e7}")

	ui.def_tornado = g_ast:Switch("ivp_def_tornado", false, "\u{f72e}")
	ui.def_tornado:ToolTip("ivp_def_tornado_tip")
	local g_dt = ui.def_tornado:Gear("ivp_gear_def_tornado")
	ui.def_tornado_hp = g_dt:Slider("ivp_def_tornado_hp", 10, 60, 30, "%d%%")
	ui.def_tornado_hp:Icon("\u{f004}")
	ui.def_tornado_range = g_dt:Slider("ivp_def_tornado_range", 250, 900, 500, "%d")
	ui.def_tornado_range:Icon("\u{f1ce}")

	ui.auto_dispel = g_ast:Switch("ivp_auto_dispel", false, K.SPELLS.tornado.icon)
	ui.auto_dispel:ToolTip("ivp_auto_dispel_tip")
	local g_disp = ui.auto_dispel:Gear("ivp_gear_dispel")
	ui.dispel_invoke = g_disp:Switch("ivp_dispel_invoke", false, "\u{f021}")
	ui.dispel_range = g_disp:Slider("ivp_dispel_range", 600, 1800, 1200, "%d")
	ui.dispel_range:Icon("\u{f1ce}")

	ui.auto_alacrity = g_ast:Switch("ivp_auto_alacrity", false, K.SPELLS.alacrity.icon)
	ui.auto_alacrity:ToolTip("ivp_auto_alacrity_tip")
	local g_alac = ui.auto_alacrity:Gear("ivp_gear_alacrity")
	ui.alacrity_ally = g_alac:Switch("ivp_alacrity_ally", true, "\u{f0c0}")
	ui.alacrity_invoke = g_alac:Switch("ivp_alacrity_invoke", false, "\u{f021}")
	ui.alacrity_mana = g_alac:Slider("ivp_alacrity_mana", 10, 80, 35, "%d%%")
	ui.alacrity_mana:Icon("\u{f295}")

	local p_binds = tab:Create("Binds")
	local g_sbinds = p_binds:Create("ivp_group_slot_binds", Enum.GroupSide.Left)
	local g_self = p_binds:Create("ivp_group_self_binds", Enum.GroupSide.Right)
	local g_sbind = p_binds:Create("ivp_group_spell_binds", Enum.GroupSide.Right)

	ui.slot_bind_d = g_sbinds:Bind("ivp_slot_bind_d", Enum.ButtonCode.KEY_NONE, "\u{f0d0}")
	ui.slot_bind_d:Properties(L("ivp_bind_slot_name") .. " D")
	ui.slot_binds = {}
	for i = 1, K.MAX_SLOTS do
		local b = g_sbinds:Bind("ivp_slot_bind_" .. i, Enum.ButtonCode.KEY_NONE, "\u{f0cb}")
		b:Properties(L("ivp_bind_slot_name") .. " " .. i)
		ui.slot_binds[i] = b
	end

	ui.bind_self_ghost = g_self:Bind("ivp_bind_self_ghost", Enum.ButtonCode.KEY_NONE, "\u{f06e}")
	ui.bind_self_ghost:Properties(L("ivp_bind_self_name") .. " Ghost")
	local g_sgw = ui.bind_self_ghost:Gear("ivp_gear_self_ghost")
	ui.self_ghost_wex = g_sgw:Switch("ivp_self_ghost_wex", true, "\u{f0e7}")
	ui.ghost_purge_save = g_sgw:Switch("ivp_ghost_purge_save", true, "\u{f3ed}")
	ui.ghost_purge_save:ToolTip("ivp_ghost_purge_save_tip")
	ui.bind_self_alacrity = g_self:Bind("ivp_bind_self_alacrity", Enum.ButtonCode.KEY_NONE, "\u{f0e7}")
	ui.bind_self_alacrity:Properties(L("ivp_bind_self_name") .. " Alacrity")

	ui.spell_bind_quick = g_sbind:Switch("ivp_spell_bind_quick", false, "\u{f0e7}")
	ui.spell_bind_quick:ToolTip("ivp_spell_bind_quick_tip")
	ui.spell_binds = {}
	ui.spell_bind_modes = {}
	for _, id in ipairs(K.BIND_SPELLS) do
		local sb = g_sbind:Bind("ivp_sb_" .. id, Enum.ButtonCode.KEY_NONE, "\u{f0d0}")
		sb:Image(K.SPELLS[id].icon)
		sb:Properties(L("ivp_bind_spell_name") .. " " .. id)
		local g_sp = sb:Gear("ivp_sb_" .. id)
		local mc = g_sp:Combo("ivp_sb_mode_lbl", { "ivp_sb_mode_global", "ivp_sb_mode_cast", "ivp_sb_mode_inv" }, 0)
		mc:Icon("\u{f1de}")
		ui.spell_bind_modes[id] = mc
		if id == "ice_wall" then
			ui.sb_wall_angled = g_sp:Switch("ivp_sb_wall_angled", true, "\u{f05b}")
		end
		ui.spell_binds[id] = sb
	end

	local p_ind = tab:Create("Additional Settings")
	local g_tgt = p_ind:Create("ivp_group_target", Enum.GroupSide.Left)
	local g_hr = p_ind:Create("ivp_group_hitrun", Enum.GroupSide.Right)
	local g_unt = p_ind:Create("ivp_group_units", Enum.GroupSide.Left)
	local g_hud = p_ind:Create("ivp_group_hud_ind", Enum.GroupSide.Right)

	ui.target_style = g_tgt:Combo("ivp_target_style", { "ivp_target_locked", "ivp_target_free" }, 0)
	ui.target_style:Icon("\u{f05b}")
	ui.target_radius = g_tgt:Slider("ivp_target_radius", 500, 2200, 1200, "%d")
	ui.target_radius:Icon("\u{f1ce}")
	ui.target_indicator = g_tgt:Switch("ivp_target_indicator", true, "\u{f06e}")
	ui.target_works_on = g_tgt:MultiSelect("ivp_target_works_on", {
		{ "Illusions", "panorama/images/spellicons/naga_siren_mirror_image_png.vtex_c", false },
		{ "Clones", "panorama/images/spellicons/meepo_divided_we_stand_png.vtex_c", true },
		{ "Spirit Bear", "panorama/images/spellicons/lone_druid_spirit_bear_png.vtex_c", true },
	}, true)
	ui.target_works_on:Icon("\u{f0c0}")
	ui.target_works_on:ToolTip("ivp_target_works_on_tip")
	ui.target_unsafe = g_tgt:Switch("ivp_target_unsafe", false, "\u{f071}")
	ui.target_unsafe:ToolTip("ivp_target_unsafe_tip")

	ui.hitrun = g_hr:Switch("ivp_hitrun", true, "\u{f70c}")
	ui.hitrun:ToolTip("ivp_hitrun_tip")
	ui.attack_in_combo = g_hr:Switch("ivp_attack_in_combo", true, "\u{f0e7}")
	ui.move_style = g_hr:Combo("ivp_move_style", { "ivp_move_enemy", "ivp_move_cursor", "ivp_move_none" }, 0)
	ui.move_style:Icon("\u{f4d7}")
	ui.no_target_mode = g_hr:Combo("ivp_no_target_mode", { "ivp_no_target_move", "ivp_no_target_idle" }, 0)
	ui.no_target_mode:Icon("\u{f245}")
	ui.keep_distance = g_hr:Slider("ivp_keep_distance", 0, 100, 65, "%d%%")
	ui.keep_distance:Icon("\u{f337}")
	ui.kiting = g_hr:Switch("ivp_kiting", false, "\u{f70c}")
	ui.kiting:ToolTip("ivp_kiting_tip")

	ui.unit_control = g_unt:Switch("ivp_unit_control", true, "\u{f0c0}")
	ui.unit_control:ToolTip("ivp_unit_control_tip")
	ui.unit_types = g_unt:MultiSelect("ivp_unit_types", {
		{ "Forged Spirits", K.SPELLS.forge_spirit.icon, true },
		{ "Illusions", "panorama/images/items/manta_png.vtex_c", true },
	}, true)
	ui.unit_types:Icon("\u{f0c0}")
	ui.unit_attack = g_unt:Switch("ivp_unit_attack", true, "\u{f0e7}")
	ui.unit_bodyblock = g_unt:Switch("ivp_unit_bodyblock", false, "\u{f05e}")
	ui.unit_utility = g_unt:Switch("ivp_unit_utility", true, "\u{f0d0}")
	ui.unit_utility:ToolTip("ivp_unit_utility_tip")
	local g_util = ui.unit_utility:Gear("ivp_gear_unit_util")
	ui.forge_wake_nightmare = g_util:Switch("ivp_forge_wake_nightmare", true, "\u{f186}")
	ui.forge_spread = g_util:Switch("ivp_forge_spread", true, "\u{f0b2}")
	ui.forge_spread:ToolTip("ivp_forge_spread_tip")

	ui.inv_item_badges = g_hud:Switch("ivp_inv_item_badges", true, "\u{f06e}")
	ui.inv_item_badges:ToolTip("ivp_inv_item_badges_tip")
	ui.hud_ability_ind = g_hud:Switch("ivp_hud_ability_ind", true, "\u{f0d0}")
	ui.hud_ability_ind:ToolTip("ivp_hud_ability_ind_tip")
	ui.inv_hotkey_toggle = g_hud:Switch("ivp_inv_hotkey_toggle", false, "\u{f11c}")
	ui.inv_hotkey_toggle:ToolTip("ivp_inv_hotkey_toggle_tip")

	local g_farm = p_ind:Create("ivp_group_iw_farm", Enum.GroupSide.Right)
	ui.iw_farm_enable = g_farm:Switch("ivp_iw_farm_enable", true, "\u{f2dc}")
	ui.iw_farm_enable:ToolTip("ivp_iw_farm_enable_tip")
	local g_iwf = ui.iw_farm_enable:Gear("ivp_gear_iw_farm")
	ui.iw_farm_range = g_iwf:Slider("ivp_iw_farm_range", 600, 2600, 1400, "%d")
	ui.iw_farm_range:Icon("\u{f1ce}")
	ui.iw_farm_range:ToolTip("ivp_iw_farm_range_tip")
	ui.iw_farm_only_alive = g_iwf:Switch("ivp_iw_farm_only_alive", false, "\u{f06e}")
	ui.iw_farm_only_alive:ToolTip("ivp_iw_farm_only_alive_tip")
	ui.iw_farm_color = g_iwf:ColorPicker("ivp_iw_farm_color", Color(88, 214, 255, 220), "\u{f53f}")
	ui.iw_farm_alpha = g_iwf:Slider("ivp_iw_farm_alpha", 25, 100, 75, "%d%%")
	ui.iw_farm_alpha:Icon("\u{f042}")
	ui.iw_farm_key = g_farm:Bind("ivp_iw_farm_key", Enum.ButtonCode.KEY_NONE, "\u{f0e7}")
	ui.iw_farm_key:ToolTip("ivp_iw_farm_key_tip")
	ui.iw_farm_key:Properties(L("ivp_bind_farm_name"))
	local g_iwfa = ui.iw_farm_key:Gear("ivp_gear_iw_farm_auto")
	ui.iw_farm_auto_invoke = g_iwfa:Switch("ivp_iw_farm_auto_invoke", true, "\u{f021}")
	ui.iw_farm_auto_invoke:ToolTip("ivp_iw_farm_auto_invoke_tip")
	ui.iw_farm_hammer = g_iwfa:Switch("ivp_iw_farm_hammer", false, K.ITEMS.meteor_hammer.icon)
	ui.iw_farm_hammer:ToolTip("ivp_iw_farm_hammer_tip")
end

local state = {
	store_loaded = false,
	active_slot = 0,
	builder_slot = 1,
	builder_open = false,
	slots_customized = false,
	slots = {},
	cd_pos = nil,
	bar_pos = nil,
	builder_pos = nil,
	locked_target = nil,
	locked_cursor = nil,
	enemies = {},
	cached_bears = {},
	bears_at = 0,
	my_summons = { forges = {}, illus = {}, at = 0 },
	orb_lv = { Q = 0, W = 0, E = 0 },
	d_name = nil,
	f_name = nil,
	invoke_q = nil,
	wave = nil,
	pending_cast = nil,
	pending_linken = nil,
	tornado_flight = nil,
	active_emp = nil,
	active_meteor = nil,
	active_ss = nil,
	active_blast = nil,
	active_hammer = nil,
	active_scepter_wall = nil,
	ss_turn_wait = nil,
	wall_turn = nil,
	wall_skip_until = 0,
	quick_wall = nil,
	last_order_at = 0,
	last_cast_at = 0,
	last_combo_cast_at = 0,
	last_attack_at = 0,
	last_atk_launch_at = 0,
	last_atk_target = nil,
	last_move_at = 0,
	last_move_pos = nil,
	last_turn_at = 0,
	last_blink_at = 0,
	last_self_item_at = 0,
	last_neutral_save_at = 0,
	last_forge_spread_at = 0,
	forge_targets = {},
	forge_spread_at = {},
	atos_flight = nil,
	was_in_combo = false,
	combo_did_cast = false,
	combo_ghost_fired = false,
	last_orb_switch_at = 0,
	last_orb_kind = nil,
	last_orb_kind_at = 0,
	last_orb_press_at = 0,
	orb_burst = nil,
	fog_escapes = {},
	tp_spots = {},
	tp_starts = {},
	enemy_hp_mem = {},
	manual_pause_until = 0,
	orb_manual_pause_until = 0,
	precast_pause_until = 0,
	ghost_cast_at = 0,
	moving_since = nil,
	last_unit_order_at = 0,
	last_util_at = 0,
	farm_spots = nil,
	farm_build_at = 0,
	farm_camp_count = 0,
	farm_creeps_cache = {},
	farm_run = nil,
	last_farm_wall_at = 0,
	ss_shots = {},
	ss_blocked = {},
	ss_last_cast_at = 0,
	ss_priority_until = 0,
	boss_dps = {},
	blink_migrated = false,
	binds_hero_sig = nil,
	tornado_missed = nil,
	ss_cam_last_at = -99,
	ss_cam_session = nil,
	ss_cam_pending_cast = nil,
	status_key = "ivp_st_idle",
	status_detail = "",
}

local R = {
	font_b = nil,
	font_n = nil,
	imgs = {},
	hitboxes = {},
	drag = nil,
	builder_queue = nil,
	builder_rect = nil,
	lmb_was_down = false,
	frame_id = 0,
	swallow = false,
	inv_rects = {},
	inv_rects_at = 0,
	inv_rects_w = 0,
	topbar_rects = {},
	topbar_rects_at = 0,
	topbar_rects_w = 0,
}

local H = {}

local function refresh_disabled()
	local on = ui.enable:Get()
	ui.debug:Disabled(not on)
	ui.manual_pause:Disabled(not on)
	ui.timing_offset:Disabled(not on)
	ui.smart_tornado:Disabled(not on)
	ui.tornado_escape_check:Disabled(not on)
	ui.smart_dyn_ss:Disabled(not on)
	ui.dyn_spells:Disabled(not on)
	ui.fog_combo_time:Disabled(not on)
	ui.fog_chase:Disabled(not on)
	ui.combo_key:Disabled(not on)
	ui.cursor_key:Disabled(not on)
	ui.cursor_follow:Disabled(not on)
	ui.precast_mode:Disabled(not on)
	ui.precast_key:Disabled(not on or ui.precast_mode:Get() ~= 1)
	ui.precast_key:Visible(ui.precast_mode:Get() == 1)
	ui.precast_d:Disabled(not on or ui.precast_mode:Get() == 0)
	ui.cast_crafted:Disabled(not on)
	ui.continue_dynamic:Disabled(not on)
	ui.items_enable:Disabled(not on)
	ui.items:Disabled(not on or not ui.items_enable:Get())
	ui.self_items:Disabled(not on or not ui.items_enable:Get())
	ui.linkens:Disabled(not on or not ui.items_enable:Get())
	ui.neutrals_enable:Disabled(not on)
	local neu_on = on and ui.neutrals_enable:Get()
	ui.neutral_save_hp:Disabled(not neu_on)
	ui.fallen_sky_control_only:Disabled(not neu_on)
	ui.neutral_off:Disabled(not neu_on)
	ui.neutral_def:Disabled(not neu_on)
	ui.mhammer_control_only:Disabled(not on or not ui.items_enable:Get())
	ui.blink_mode:Disabled(not on or not ui.items_enable:Get())
	ui.blink_safe_dist:Disabled(not on or not ui.items_enable:Get() or ui.blink_mode:Get() == 0)
	local orbs_on = on and ui.auto_orbs:Get()
	ui.auto_orbs:Disabled(not on)
	ui.default_orb:Disabled(not orbs_on)
	ui.default_orb_delay:Disabled(not orbs_on)
	ui.quas_hp:Disabled(not orbs_on)
	ui.wex_walk:Disabled(not orbs_on)
	ui.exort_attack:Disabled(not orbs_on)
	ui.orb_no_invis:Disabled(not orbs_on)
	ui.orb_mode:Disabled(not orbs_on)
	ui.orb_allowed:Disabled(not orbs_on)
	ui.cd_panel:Disabled(not on)
	ui.cd_scale:Disabled(not on or not ui.cd_panel:Get())
	ui.cd_style:Disabled(not on or not ui.cd_panel:Get())
	ui.cd_click_invoke:Disabled(not on or not ui.cd_panel:Get())
	ui.cd_orient:Disabled(not on or not ui.cd_panel:Get())
	ui.cd_format:Disabled(not on or not ui.cd_panel:Get())
	ui.cd_filter:Disabled(not on or not ui.cd_panel:Get())
	ui.cd_show_cd:Disabled(not on or not ui.cd_panel:Get())
	ui.hide_under_menu:Disabled(not on)
	ui.builder_key:Disabled(not on)
	ui.builder_scale:Disabled(not on)
	ui.slot_count:Disabled(not on)
	ui.combo_bar:Disabled(not on)
	ui.combo_bar_scale:Disabled(not on or not ui.combo_bar:Get())
	ui.combo_bar_status:Disabled(not on or not ui.combo_bar:Get())
	ui.combo_bar_preview:Disabled(not on or not ui.combo_bar:Get())

	local ss_on = on and ui.ss_enable:Get()
	ui.ss_enable:Disabled(not on)
	ui.ss_min_mana:Disabled(not ss_on)
	ui.ss_with_scepter:Disabled(not ss_on)
	ui.ss_self_invoke:Disabled(not ss_on)
	ui.ss_anti_overkill:Disabled(not ss_on)
	ui.ss_landing:Disabled(not ss_on)
	ui.ss_land_tp:Disabled(not ss_on or not ui.ss_landing:Get())
	ui.ss_land_cyclone:Disabled(not ss_on or not ui.ss_landing:Get())
	ui.ss_land_lethal:Disabled(not ss_on or not ui.ss_landing:Get() or (not ui.ss_land_cyclone:Get() and not ui.ss_land_tp:Get()))
	ui.ss_controlled:Disabled(not ss_on)
	ui.ss_ctrl_mode:Disabled(not ss_on or not ui.ss_controlled:Get())
	ui.ss_hard_always:Disabled(not ss_on or not ui.ss_controlled:Get())
	ui.ss_channel:Disabled(not ss_on or not ui.ss_controlled:Get())
	ui.ss_moving:Disabled(not ss_on)
	ui.ss_walk_time:Disabled(not ss_on or not ui.ss_moving:Get())
	ui.ss_idle_time:Disabled(not ss_on or not ui.ss_moving:Get())
	ui.ss_dodge_pause:Disabled(not ss_on or not ui.ss_moving:Get())
	ui.ss_safety_rad:Disabled(not ss_on)
	ui.ss_in_invis:Disabled(not ss_on)
	ui.ss_cam_move:Disabled(not ss_on)
	ui.ss_cam_only:Disabled(not ss_on)
	ui.ss_cam_return:Disabled(not ss_on or not ui.ss_cam_move:Get())
	ui.ss_cam_return_delay:Disabled(not ss_on or not ui.ss_cam_move:Get() or not ui.ss_cam_return:Get())
	ui.ss_cam_cd:Disabled(not ss_on or not ui.ss_cam_move:Get())
	ui.ss_visual:Disabled(not on)
	ui.ss_quick_bar:Disabled(not on)
	ui.ss_roshan:Disabled(not on)
	ui.ss_tormentor:Disabled(not on)

	local cata_on = on and ui.cata_enable:Get()
	ui.cata_enable:Disabled(not on)
	ui.cata_min_mana:Disabled(not cata_on)
	ui.cata_mode:Disabled(not cata_on)
	ui.cata_min_heroes:Disabled(not cata_on)
	ui.cata_self_invoke:Disabled(not cata_on)
	ui.cata_tornado:Disabled(not cata_on)
	ui.cata_refresher:Disabled(not cata_on)

	ui.auto_interrupt:Disabled(not on)
	ui.interrupt_spells:Disabled(not on or not ui.auto_interrupt:Get())
	ui.interrupt_tp:Disabled(not on or not ui.auto_interrupt:Get())
	ui.interrupt_channels:Disabled(not on or not ui.auto_interrupt:Get())
	ui.interrupt_invoke:Disabled(not on or not ui.auto_interrupt:Get())

	ui.auto_ghost_hp:Disabled(not on)
	ui.ghost_hp_pct:Disabled(not on or not ui.auto_ghost_hp:Get())
	ui.ghost_wex_after:Disabled(not on or not ui.auto_ghost_hp:Get())
	ui.combo_end_ghost:Disabled(not on)
	local ceg_on = on and ui.combo_end_ghost:Get() > 0
	ui.combo_end_ghost_hp:Disabled(not ceg_on or ui.combo_end_ghost:Get() ~= 2)
	ui.combo_end_ghost_wex:Disabled(not ceg_on)

	ui.def_tornado:Disabled(not on)
	ui.def_tornado_hp:Disabled(not on or not ui.def_tornado:Get())
	ui.def_tornado_range:Disabled(not on or not ui.def_tornado:Get())

	ui.auto_dispel:Disabled(not on)
	ui.dispel_invoke:Disabled(not on or not ui.auto_dispel:Get())
	ui.dispel_range:Disabled(not on or not ui.auto_dispel:Get())

	ui.auto_alacrity:Disabled(not on)
	ui.alacrity_ally:Disabled(not on or not ui.auto_alacrity:Get())
	ui.alacrity_invoke:Disabled(not on or not ui.auto_alacrity:Get())
	ui.alacrity_mana:Disabled(not on or not ui.auto_alacrity:Get())

	ui.slot_bind_d:Disabled(not on)
	for i = 1, K.MAX_SLOTS do
		ui.slot_binds[i]:Disabled(not on)
	end
	ui.bind_self_ghost:Disabled(not on)
	ui.ghost_purge_save:Disabled(not on)
	ui.bind_self_alacrity:Disabled(not on)
	ui.spell_bind_quick:Disabled(not on)
	for _, id in ipairs(K.BIND_SPELLS) do
		ui.spell_binds[id]:Disabled(not on)
	end
	ui.target_style:Disabled(not on)
	ui.target_radius:Disabled(not on)
	ui.target_indicator:Disabled(not on)
	ui.target_works_on:Disabled(not on)
	ui.target_unsafe:Disabled(not on)
	ui.no_target_mode:Disabled(not on)
	ui.hitrun:Disabled(not on)
	ui.attack_in_combo:Disabled(not on)
	ui.move_style:Disabled(not on)
	ui.keep_distance:Disabled(not on or not ui.hitrun:Get())
	ui.kiting:Disabled(not on or not ui.hitrun:Get())
	ui.unit_control:Disabled(not on)
	ui.unit_types:Disabled(not on or not ui.unit_control:Get())
	ui.unit_attack:Disabled(not on or not ui.unit_control:Get())
	ui.unit_bodyblock:Disabled(not on or not ui.unit_control:Get())
	ui.unit_utility:Disabled(not on or not ui.unit_control:Get())
	ui.forge_wake_nightmare:Disabled(not on or not ui.unit_control:Get() or not ui.unit_utility:Get())
	ui.forge_spread:Disabled(not on or not ui.unit_control:Get() or not ui.unit_utility:Get())
	ui.inv_item_badges:Disabled(not on)
	ui.hud_ability_ind:Disabled(not on)
	ui.inv_hotkey_toggle:Disabled(not on or not ui.inv_item_badges:Get())

	local farm_on = on and ui.iw_farm_enable:Get()
	ui.iw_farm_enable:Disabled(not on)
	ui.iw_farm_range:Disabled(not farm_on)
	ui.iw_farm_only_alive:Disabled(not farm_on)
	ui.iw_farm_color:Disabled(not farm_on)
	ui.iw_farm_alpha:Disabled(not farm_on)
	ui.iw_farm_key:Disabled(not on)
	ui.iw_farm_auto_invoke:Disabled(not on)
	ui.iw_farm_hammer:Disabled(not on)
	state.binds_hero_sig = nil
end

ui.enable:SetCallback(refresh_disabled)
ui.precast_mode:SetCallback(refresh_disabled)
ui.items_enable:SetCallback(refresh_disabled)
ui.neutrals_enable:SetCallback(refresh_disabled)
ui.combo_end_ghost:SetCallback(refresh_disabled)
ui.unit_utility:SetCallback(refresh_disabled)
ui.blink_mode:SetCallback(refresh_disabled)
ui.auto_orbs:SetCallback(refresh_disabled)
ui.cd_panel:SetCallback(refresh_disabled)
ui.combo_bar:SetCallback(refresh_disabled)
ui.ss_enable:SetCallback(refresh_disabled)
ui.ss_landing:SetCallback(refresh_disabled)
ui.ss_land_cyclone:SetCallback(refresh_disabled)
ui.ss_land_tp:SetCallback(refresh_disabled)
ui.ss_controlled:SetCallback(refresh_disabled)
ui.ss_moving:SetCallback(refresh_disabled)
ui.ss_cam_move:SetCallback(refresh_disabled)
ui.ss_cam_return:SetCallback(refresh_disabled)
ui.cata_enable:SetCallback(refresh_disabled)
ui.auto_interrupt:SetCallback(refresh_disabled)
ui.auto_ghost_hp:SetCallback(refresh_disabled)
ui.def_tornado:SetCallback(refresh_disabled)
ui.auto_dispel:SetCallback(refresh_disabled)
ui.auto_alacrity:SetCallback(refresh_disabled)
ui.hitrun:SetCallback(refresh_disabled)
ui.unit_control:SetCallback(refresh_disabled)
ui.inv_item_badges:SetCallback(refresh_disabled)
ui.iw_farm_enable:SetCallback(refresh_disabled)
refresh_disabled()
function H.log(text)
	if ui.debug:Get() then
		Log.Write("[Invoker Pro] " .. tostring(text))
	end
end

function H.clamp(v, lo, hi)
	if v < lo then return lo end
	if v > hi then return hi end
	return v
end

function H.dist2d(a, b)
	local dx, dy = a.x - b.x, a.y - b.y
	return math.sqrt(dx * dx + dy * dy)
end

function H.norm2d(x, y)
	local l = math.sqrt(x * x + y * y)
	if l < 0.0001 then return 0, 0, 0 end
	return x / l, y / l, l
end

function H.hero_forward_2d(unit)
	if not unit then return nil, nil end
	local rot = Entity.GetRotation(unit)
	if not rot then return nil, nil end
	local fwd = rot:GetForward()
	if not fwd then return nil, nil end
	local nx, ny, len = H.norm2d(fwd.x, fwd.y)
	if len < 0.0001 then return nil, nil end
	return nx, ny
end

function H.turn_hero_to(me, fx, fy, now, order_id, step_dist)
	if not me or not fx or not fy then return false end
	now = type(now) == "number" and now or GameRules.GetGameTime()
	if now - (state.last_turn_at or 0) < 0.07 or H.queue_len() >= 2 then return false end
	local mp = Entity.GetAbsOrigin(me)
	local sd = step_dist or 65
	local dir_pt = H.clamp_traversable(mp, Vector(mp.x + fx * sd, mp.y + fy * sd, mp.z))
	NPC.MoveTo(me, dir_pt, false, false, false, false, order_id or "ivp_turn", false)
	state.last_turn_at = now
	return true
end

function H.copy_vec(p)
	if not p then return nil end
	return Vector(p.x, p.y, p.z)
end

function H.copy_list(t)
	local out = {}
	for i = 1, #t do out[i] = t[i] end
	return out
end

function H.queue_len()
	if not Humanizer or type(Humanizer.GetOrderQueue) ~= "function" then return 0 end
	local q = Humanizer.GetOrderQueue()
	return type(q) == "table" and #q or 0
end

function H.action_display_name(id)
	if not id then return "" end
	local key = "ivp_act_" .. tostring(id)
	local val = L(key)
	if val == key then return tostring(id) end
	return val
end

function H.action_icon(id)
	if K.SPELLS[id] then return K.SPELLS[id].icon end
	if K.ITEMS[id] then return K.ITEMS[id].icon end
	return nil
end

function H.find_item_by_menu(menu_name)
	for id, def in pairs(K.ITEMS) do
		if def.menu == menu_name then return id, def end
	end
	return nil, nil
end

function H.reset_default_slots()
	state.slots = {}
	for i = 1, K.MAX_SLOTS do
		local def = K.DEFAULT_SLOTS[i]
		state.slots[i] = {
			timed = def and def.timed ~= false or true,
			smart_items = def and def.smart_items ~= false or true,
			actions = def and H.copy_list(def.actions) or {},
		}
	end
	state.slots_customized = false
end

function H.pack_slots()
	local parts = {}
	for i = 1, K.MAX_SLOTS do
		local sl = state.slots[i] or { timed = true, smart_items = true, actions = {} }
		parts[#parts + 1] = tostring(i) .. ":" .. (sl.timed ~= false and "1" or "0") .. ":" .. (sl.smart_items ~= false and "1" or "0") .. ":" .. table.concat(sl.actions or {}, ",")
	end
	if state.blink_migrated then
		parts[#parts + 1] = "BMIG=1"
	end
	return table.concat(parts, "|")
end

function H.unpack_slots(raw)
	if type(raw) ~= "string" or raw == "" then return nil, 0 end
	local out = {}
	local count = 0
	for seg in raw:gmatch("[^|]+") do
		if seg == "BMIG=1" then
			state.blink_migrated = true
		else
			local s_str, t_str, si_str, acts_str = seg:match("^(%d+):([01]):([01]):(.*)$")
			local idx = s_str and tonumber(s_str) or nil
			if idx and idx >= 1 and idx <= K.MAX_SLOTS then
				local acts = {}
				if acts_str and acts_str ~= "" then
					for tok in acts_str:gmatch("[^,]+") do
						if K.SPELLS[tok] or K.ITEMS[tok] then
							acts[#acts + 1] = tok
						end
					end
				end
				out[idx] = {
					timed = t_str == "1",
					smart_items = si_str == "1",
					actions = H.sanitize_slot_actions(acts),
				}
				count = count + 1
			end
		end
	end
	return out, count
end

function H.write_store_file(packed)
	if not io or type(io.open) ~= "function" then return end
	local f = io.open("invoker_pro_slots.txt", "w")
	if not f then return end
	local out = {
		"ver=" .. tostring(K.SLOTS_VER),
		"custom=" .. (state.slots_customized and "1" or "0"),
		"active=" .. tostring(state.active_slot or 0),
		"builder=" .. tostring(state.builder_slot or 1),
		"bmig=" .. (state.blink_migrated and "1" or "0"),
	}
	if state.cd_pos and state.cd_pos.x and state.cd_pos.y then
		out[#out + 1] = "cd=" .. tostring(math.floor(state.cd_pos.x)) .. "," .. tostring(math.floor(state.cd_pos.y))
	end
	if state.bar_pos and state.bar_pos.x and state.bar_pos.y then
		out[#out + 1] = "bar=" .. tostring(math.floor(state.bar_pos.x)) .. "," .. tostring(math.floor(state.bar_pos.y))
	end
	if state.builder_pos and state.builder_pos.x and state.builder_pos.y then
		out[#out + 1] = "bpos=" .. tostring(math.floor(state.builder_pos.x)) .. "," .. tostring(math.floor(state.builder_pos.y))
	end
	out[#out + 1] = "pack=" .. tostring(packed or "")
	f:write(table.concat(out, "\n") .. "\n")
	f:close()
end

function H.read_store_file()
	if not io or type(io.open) ~= "function" then return nil end
	local f = io.open("invoker_pro_slots.txt", "r")
	if not f then return nil end
	local raw = f:read("*a")
	f:close()
	if type(raw) ~= "string" or raw == "" then return nil end
	local res = {}
	local any = false
	for line in raw:gmatch("[^\r\n]+") do
		local k, v = line:match("^([^=]+)=(.*)$")
		if k and v then
			any = true
			if k == "ver" then
				res.ver = tonumber(v)
			elseif k == "custom" then
				res.custom = (v == "1")
			elseif k == "active" then
				res.active = tonumber(v)
			elseif k == "builder" then
				res.builder = tonumber(v)
			elseif k == "bmig" then
				res.bmig = (v == "1")
			elseif k == "cd" or k == "bar" or k == "bpos" then
				local sx, sy = v:match("^([^,]+),([^,]+)$")
				local nx, ny = tonumber(sx), tonumber(sy)
				if nx and ny then
					if k == "cd" then res.cd_pos = { x = nx, y = ny }
					elseif k == "bar" then res.bar_pos = { x = nx, y = ny }
					else res.builder_pos = { x = nx, y = ny } end
				end
			elseif k == "pack" then
				res.pack = v
			end
		end
	end
	if not any then return nil end
	return res
end

function H.save_store()
	if not state.store_loaded then return end
	local packed = H.pack_slots()
	if type(db) == "userdata" or type(db) == "table" then
		local raw_slots = {}
		for i = 1, K.MAX_SLOTS do
			local sl = state.slots[i] or { timed = true, smart_items = true, actions = {} }
			raw_slots[i] = {
				timed = sl.timed ~= false,
				smart_items = sl.smart_items ~= false,
				actions = H.copy_list(sl.actions or {}),
			}
		end
		db[K.DB_KEY] = nil
		db[K.DB_KEY] = {
			slots_ver = K.SLOTS_VER,
			customized = state.slots_customized == true,
			blink_migrated = state.blink_migrated == true,
			active_slot = state.active_slot,
			builder_slot = state.builder_slot,
			slots = raw_slots,
			cd_pos = state.cd_pos and { x = state.cd_pos.x, y = state.cd_pos.y } or nil,
			bar_pos = state.bar_pos and { x = state.bar_pos.x, y = state.bar_pos.y } or nil,
			builder_pos = state.builder_pos and { x = state.builder_pos.x, y = state.builder_pos.y } or nil,
		}
		db[K.DB_KEY .. "_pack"] = packed
	end
	if Config and Config.WriteString then
		Config.WriteString("invoker_pro", "slots_pack", packed)
		Config.WriteInt("invoker_pro", "slots_ver", K.SLOTS_VER)
		Config.WriteInt("invoker_pro", "slots_custom", state.slots_customized and 1 or 0)
		Config.WriteInt("invoker_pro", "blink_mig", state.blink_migrated and 1 or 0)
		if Config.WriteInt then
			if state.cd_pos and state.cd_pos.x and state.cd_pos.y then
				Config.WriteInt("invoker_pro", "cd_x", math.floor(state.cd_pos.x))
				Config.WriteInt("invoker_pro", "cd_y", math.floor(state.cd_pos.y))
			end
			if state.bar_pos and state.bar_pos.x and state.bar_pos.y then
				Config.WriteInt("invoker_pro", "bar_x", math.floor(state.bar_pos.x))
				Config.WriteInt("invoker_pro", "bar_y", math.floor(state.bar_pos.y))
			end
			if state.builder_pos and state.builder_pos.x and state.builder_pos.y then
				Config.WriteInt("invoker_pro", "bpos_x", math.floor(state.builder_pos.x))
				Config.WriteInt("invoker_pro", "bpos_y", math.floor(state.builder_pos.y))
			end
		end
	end
	H.write_store_file(packed)
end

function H.action_family(aid)
	if aid == "cataclysm" or aid == "sun_strike" then
		return "sun_strike"
	end
	local pair = K.PAIRED_ITEMS and K.PAIRED_ITEMS[aid]
	if pair and pair.family then
		return pair.family
	end
	return aid
end

function H.can_add_action_to_slot(acts, aid)
	if not acts or not aid then return false end
	if #acts >= K.MAX_ACTIONS then return false end
	if aid == "refresher" then
		for _, a in ipairs(acts) do
			if a == "refresher" then return false end
		end
		return true
	end
	local fam = H.action_family(aid)
	local last_ref = 0
	for i, a in ipairs(acts) do
		if a == "refresher" then last_ref = i end
	end
	for i = last_ref + 1, #acts do
		if H.action_family(acts[i]) == fam then
			return false
		end
	end
	return true
end

function H.sanitize_slot_actions(acts)
	local out = {}
	local seg_used = {}
	local has_ref = false
	for _, a in ipairs(acts or {}) do
		if K.SPELLS[a] or K.ITEMS[a] then
			if a == "refresher" then
				if not has_ref then
					out[#out + 1] = a
					has_ref = true
					seg_used = {}
				end
			else
				local fam = H.action_family(a)
				if not seg_used[fam] then
					out[#out + 1] = a
					seg_used[fam] = true
				end
			end
			if #out >= K.MAX_ACTIONS then break end
		end
	end
	return out
end

function H.is_valid_slot_order(acts)
	local seg_used = {}
	local has_ref = false
	for _, a in ipairs(acts or {}) do
		if a == "refresher" then
			if has_ref then return false end
			has_ref = true
			seg_used = {}
		else
			local fam = H.action_family(a)
			if seg_used[fam] then return false end
			seg_used[fam] = true
		end
	end
	return true
end

function H.build_reordered_actions(acts, from_idx, to_idx)
	local test = H.copy_list(acts or {})
	if from_idx < 1 or from_idx > #test then return test, false end
	local item = table.remove(test, from_idx)
	local ins = H.clamp(to_idx, 1, #test + 1)
	table.insert(test, ins, item)
	return test, H.is_valid_slot_order(test)
end

function H.load_store()
	if state.store_loaded then return end
	state.store_loaded = true
	H.reset_default_slots()
	local fdata = H.read_store_file()
	local has_db = (type(db) == "userdata" or type(db) == "table")
	local t = nil
	if has_db then
		local node = db[K.DB_KEY]
		if type(node) == "userdata" or type(node) == "table" then
			t = type(node.to_table) == "function" and node:to_table() or node
		end
	end
	if type(t) == "table" then
		if type(t.active_slot) == "number" then
			state.active_slot = H.clamp(math.floor(t.active_slot), 0, K.MAX_SLOTS)
		end
		if type(t.builder_slot) == "number" then
			state.builder_slot = H.clamp(math.floor(t.builder_slot), 0, K.MAX_SLOTS)
		end
		if type(t.cd_pos) == "table" and t.cd_pos.x and t.cd_pos.y then
			state.cd_pos = { x = t.cd_pos.x, y = t.cd_pos.y }
		end
		if type(t.bar_pos) == "table" and t.bar_pos.x and t.bar_pos.y then
			state.bar_pos = { x = t.bar_pos.x, y = t.bar_pos.y }
		end
		if type(t.builder_pos) == "table" and t.builder_pos.x and t.builder_pos.y then
			state.builder_pos = { x = t.builder_pos.x, y = t.builder_pos.y }
		end
		state.slots_customized = t.customized == true
		if t.blink_migrated == true then state.blink_migrated = true end
	end
	if fdata then
		if type(fdata.active) == "number" then
			state.active_slot = H.clamp(math.floor(fdata.active), 0, K.MAX_SLOTS)
		end
		if type(fdata.builder) == "number" then
			state.builder_slot = H.clamp(math.floor(fdata.builder), 0, K.MAX_SLOTS)
		end
		if fdata.cd_pos then state.cd_pos = fdata.cd_pos end
		if fdata.bar_pos then state.bar_pos = fdata.bar_pos end
		if fdata.builder_pos then state.builder_pos = fdata.builder_pos end
		if fdata.custom ~= nil then
			state.slots_customized = fdata.custom == true
		end
		if fdata.bmig == true then state.blink_migrated = true end
	end
	if Config and Config.ReadInt then
		if Config.ReadInt("invoker_pro", "blink_mig", 0) == 1 then
			state.blink_migrated = true
		end
		if not state.cd_pos then
			local cx = Config.ReadInt("invoker_pro", "cd_x", -1)
			local cy = Config.ReadInt("invoker_pro", "cd_y", -1)
			if cx >= 0 and cy >= 0 then state.cd_pos = { x = cx, y = cy } end
		end
		if not state.bar_pos then
			local bx = Config.ReadInt("invoker_pro", "bar_x", -1)
			local by = Config.ReadInt("invoker_pro", "bar_y", -1)
			if bx >= 0 and by >= 0 then state.bar_pos = { x = bx, y = by } end
		end
		if not state.builder_pos then
			local px = Config.ReadInt("invoker_pro", "bpos_x", -1)
			local py = Config.ReadInt("invoker_pro", "bpos_y", -1)
			if px >= 0 and py >= 0 then state.builder_pos = { x = px, y = py } end
		end
	end
	local need_save = false
	if not fdata and type(t) == "table" then
		local ver = tonumber(t.slots_ver) or 1
		if ver < K.SLOTS_VER and t.customized ~= true then
			if not state.blink_migrated then
				if ui.blink_safe_dist:Get() >= 280 then
					ui.blink_safe_dist:Set(115)
				end
				state.blink_migrated = true
			end
			H.save_store()
			return
		end
	end

	local function has_any_actions(tbl)
		for i = 1, K.MAX_SLOTS do
			local sl = tbl[i]
			if sl and sl.actions and #sl.actions > 0 then
				return true
			end
		end
		return false
	end

	local loaded_slots = false
	local loaded_from_legacy = false
	if fdata and type(fdata.pack) == "string" and fdata.pack ~= "" then
		local parsed, cnt = H.unpack_slots(fdata.pack)
		if parsed and cnt >= 1 and (fdata.custom == true or has_any_actions(parsed)) then
			for idx, sl in pairs(parsed) do
				state.slots[idx] = sl
			end
			loaded_slots = true
		end
	end

	if not loaded_slots then
		local pack_str = has_db and db[K.DB_KEY .. "_pack"] or nil
		if (type(pack_str) ~= "string" or pack_str == "") and Config and Config.ReadString then
			local cfg_ver = Config.ReadInt("invoker_pro", "slots_ver", 0)
			if cfg_ver >= K.SLOTS_VER or Config.ReadInt("invoker_pro", "slots_custom", 0) == 1 then
				pack_str = Config.ReadString("invoker_pro", "slots_pack", "")
				if Config.ReadInt("invoker_pro", "slots_custom", 0) == 1 then
					state.slots_customized = true
				end
			end
		end
		if type(pack_str) == "string" and pack_str ~= "" then
			local parsed, cnt = H.unpack_slots(pack_str)
			if parsed and cnt >= 1 and (state.slots_customized or has_any_actions(parsed)) then
				for idx, sl in pairs(parsed) do
					state.slots[idx] = sl
				end
				loaded_slots = true
				loaded_from_legacy = true
			end
		end
	end

	if not loaded_slots and type(t) == "table" and type(t.slots) == "table" then
		local parsed = {}
		local cnt = 0
		for i = 1, K.MAX_SLOTS do
			local s = t.slots[i] or t.slots[tostring(i)]
			if type(s) == "table" then
				local acts = {}
				local raw_a = type(s.actions) == "table" and s.actions or {}
				for idx = 1, K.MAX_ACTIONS do
					local aid = raw_a[idx] or raw_a[tostring(idx)]
					if type(aid) == "string" and (K.SPELLS[aid] or K.ITEMS[aid]) then
						acts[#acts + 1] = aid
					end
				end
				parsed[i] = {
					timed = s.timed ~= false,
					smart_items = s.smart_items ~= false,
					actions = H.sanitize_slot_actions(acts),
				}
				cnt = cnt + 1
			end
		end
		if cnt >= 1 and (state.slots_customized or has_any_actions(parsed)) then
			for idx, sl in pairs(parsed) do
				state.slots[idx] = sl
			end
			loaded_slots = true
			loaded_from_legacy = true
		end
	end

	local non_empty = 0
	for i = 1, K.MAX_SLOTS do
		local sl = state.slots[i]
		if sl and sl.actions and #sl.actions > 0 then
			non_empty = non_empty + 1
		end
	end
	if not state.blink_migrated then
		if ui.blink_safe_dist:Get() >= 280 then
			ui.blink_safe_dist:Set(115)
		end
		state.blink_migrated = true
		need_save = true
	end
	if non_empty == 0 and not state.slots_customized then
		H.reset_default_slots()
		H.save_store()
	elseif loaded_from_legacy or need_save then
		H.save_store()
	end
end

ui.reset_combos:SetCallback(function()
	state.store_loaded = true
	H.reset_default_slots()
	H.save_store()
	H.log("reset slots to defaults")
end)

function H.is_target_eligible(u, me)
	if not u or not Entity.IsNPC(u) or not Entity.IsAlive(u) or Entity.IsDormant(u) then return false end
	if me and Entity.IsSameTeam(u, me) then return false end
	if NPC.IsWaitingToSpawn(u) then return false end
	local un = NPC.GetUnitName(u)
	if un == "npc_dota_lone_druid_bear" then
		return ui.target_works_on:Get("Spirit Bear")
	end
	if not Entity.IsHero(u) then return false end
	if NPC.IsMeepoClone(u) or NPC.HasModifier(u, "modifier_arc_warden_tempest_double") then
		return ui.target_works_on:Get("Clones")
	end
	if NPC.IsIllusion(u) then
		return ui.target_works_on:Get("Illusions")
	end
	return true
end

function H.is_hero_channelling(me)
	if NPC.IsChannellingAbility(me) or NPC.GetChannellingAbility(me) ~= nil then
		return true
	end
	for slot = 0, 5 do
		local it = NPC.GetItemByIndex(me, slot)
		if it and Ability.IsChannelling(it) then
			return true
		end
	end
	local tp = NPC.GetItemByIndex(me, 16)
	if tp and Ability.IsChannelling(tp) then
		return true
	end
	return false
end

function H.orb_levels(me)
	local q = NPC.GetAbility(me, K.ORBS.Q)
	local w = NPC.GetAbility(me, K.ORBS.W)
	local e = NPC.GetAbility(me, K.ORBS.E)
	return {
		Q = q and Ability.GetLevel(q) or 0,
		W = w and Ability.GetLevel(w) or 0,
		E = e and Ability.GetLevel(e) or 0,
	}
end

function H.recipe_learned(recipe, levels)
	if not recipe then return false end
	for _, orb in ipairs(recipe) do
		if (levels[orb] or 0) <= 0 then return false end
	end
	return true
end

function H.active_orbs(me)
	local list = {}
	local mods = NPC.GetModifiers(me) or {}
	for _, m in ipairs(mods) do
		local mn = Modifier.GetName(m)
		if mn == K.ORB_MODS.Q then list[#list + 1] = "Q"
		elseif mn == K.ORB_MODS.W then list[#list + 1] = "W"
		elseif mn == K.ORB_MODS.E then list[#list + 1] = "E" end
	end
	return list
end

function H.slot_names(me)
	local d = NPC.GetAbilityByIndex(me, 3)
	local f = NPC.GetAbilityByIndex(me, 4)
	return d and Ability.GetName(d) or nil, f and Ability.GetName(f) or nil
end

function H.is_invoked(me, ability_name)
	local d, f = H.slot_names(me)
	if d == ability_name then return true, 3 end
	if f == ability_name then return true, 4 end
	return false, nil
end

function H.has_scepter(me)
	if not me or not NPC.HasScepter(me) then return false end
	local upg = NPC.GetScepterUpgradeID(me)
	if upg == 3 then return true end
	if upg == 1 or upg == 2 then return false end
	local ss = NPC.GetAbility(me, "invoker_sun_strike")
	return ss ~= nil and Ability.GetLevelSpecialValueFor(ss, "cataclysm_count") > 0
end

function H.has_quas_scepter(me)
	if not me or not NPC.HasScepter(me) then return false end
	local upg = NPC.GetScepterUpgradeID(me)
	if upg == 1 then return true end
	if upg == 2 or upg == 3 then return false end
	local iw = NPC.GetAbility(me, "invoker_ice_wall")
	return iw ~= nil and Ability.GetLevelSpecialValueFor(iw, "vector_cast_range") > 0
end

function H.scepter_wall_state(me, target, tr, now)
	if not H.has_quas_scepter(me) or not target or not tr then return nil, 0 end
	if tr.dormant or tr.invuln or tr.out_of_game or tr.rooted then return nil, 0 end
	if (tr.cyclone_end or 0) > now or (tr.non_cs_cc_end or 0) > now + 1.15 then return nil, 0 end
	local tp = H.target_pos(target, tr)
	if not tp then return nil, 0 end
	local sw = state.active_scepter_wall
	local has_sw = sw ~= nil and sw.pos ~= nil and now < (sw.end_at or 0)
	local on_forming = false
	local on_active = false
	if has_sw then
		local dx = tp.x - sw.pos.x
		local dy = tp.y - sw.pos.y
		if (sw.dir_x and sw.dir_y) and (sw.dir_x ~= 0 or sw.dir_y ~= 0) then
			local along = dx * sw.dir_x + dy * sw.dir_y
			local perp = math.abs(-dx * sw.dir_y + dy * sw.dir_x)
			on_forming = (perp <= 235 and math.abs(along) <= 680)
			on_active = (perp <= 220 and math.abs(along) <= 650)
		else
			local d = H.dist2d(tp, sw.pos)
			on_forming = d <= 680
			on_active = d <= 650
		end
	elseif tr.ice_walled and (tr.ms or 400) <= 250 then
		on_active = true
	end
	if tr.ice_walled and on_active then
		local wall_el = now - (tr.ice_wall_since or now)
		if wall_el <= 2.65 then
			return "slowing", math.max(0.10, 2.55 - wall_el)
		end
	end
	if has_sw and now < (sw.erupt_at or 0) + 0.30 and on_forming then
		return "forming", math.max(0.15, (sw.erupt_at + 0.25) - now)
	end
	return nil, 0
end

function H.status_resist_factor(unit)
	if not unit or not Entity.IsNPC(unit) then return 1 end
	local sr = NPC.GetModifierProperty(unit, Enum.ModifierFunction.MODIFIER_PROPERTY_STATUS_RESISTANCE) or 0
	local sr_st = NPC.GetModifierProperty(unit, Enum.ModifierFunction.MODIFIER_PROPERTY_STATUS_RESISTANCE_STACKING) or 0
	return H.clamp((1 - sr / 100) * (1 - sr_st / 100), 0.15, 1.25)
end

function H.tornado_lift_duration(me, target)
	local ql = H.clamp((state.orb_lv and state.orb_lv.Q) or 1, 1, 9)
	local base = K.SPELLS.tornado.lift[ql] or (1.0 + 0.2 * ql)
	if target then
		return base * H.status_resist_factor(target)
	end
	return base
end

function H.blast_travel_time(dist)
	return 0.05 + math.max(0, (dist or 0) - 175) / 1100
end

function H.blast_knockback_dur(me)
	local ql = H.clamp((state.orb_lv and state.orb_lv.Q) or 1, 1, 9)
	return 1.0 + 0.1 * ql
end

function H.clamp_traversable(from_pos, to_pos)
	if not from_pos or not to_pos then return to_pos end
	if not GridNav or type(GridNav.IsTraversable) ~= "function" then return to_pos end
	if GridNav.IsTraversable(to_pos) then return to_pos end
	for _, frac in ipairs({ 0.85, 0.70, 0.55, 0.40, 0.25, 0.10 }) do
		local pt = Vector(
			from_pos.x + (to_pos.x - from_pos.x) * frac,
			from_pos.y + (to_pos.y - from_pos.y) * frac,
			to_pos.z
		)
		if GridNav.IsTraversable(pt) then return pt end
	end
	return to_pos
end

function H.has_emp_shard(me)
	local ab = NPC.GetAbility(me, "invoker_emp")
	return ab ~= nil and Ability.GetLevelSpecialValueFor(ab, "drag_speed") > 0
end

function H.target_pos(u, tr)
	if u and Entity.IsNPC(u) and Entity.IsAlive(u) and not Entity.IsDormant(u) then
		return Entity.GetAbsOrigin(u)
	end
	return tr and (tr.last_seen_pos or tr.pos) or nil
end

function H.is_target_fog_valid(u, me, now)
	if H.is_target_eligible(u, me) then return true end
	local tr = u and state.enemies[u] or nil
	if not tr or not tr.dormant or tr.fog_escaped then return false end
	if not u or not Entity.IsNPC(u) or not Entity.IsAlive(u) or NPC.IsWaitingToSpawn(u) then return false end
	local t_rem = math.max(0, (tr.cyclone_end or 0) - now)
	local d_rem = math.max(0, (tr.disable_end or 0) - now)
	local flight = state.tornado_flight and state.tornado_flight.target == u and state.tornado_flight.expire_at > now
	return t_rem > 0 or d_rem > 0 or flight or ((now - (tr.last_seen_at or 0)) <= ui.fog_combo_time:Get())
end

function H.is_escape_particle(name)
	if not name or name == "" then return false end
	local n = name:lower()
	return n:find("blink") or n:find("teleport_end") or n:find("time_walk")
		or n:find("waveform") or n:find("force_staff") or n:find("ball_lightning")
end

function H.mark_fog_escape(pos, ent)
	if ent and state.enemies[ent] and state.enemies[ent].dormant then
		state.enemies[ent].fog_escaped = true
	end
	if not pos then return end
	for _, tr in pairs(state.enemies) do
		if tr.dormant and tr.last_seen_pos and H.dist2d(tr.last_seen_pos, pos) <= 320 then
			tr.fog_escaped = true
		end
	end
end

function H.is_ss_priority_active(now)
	if now < (state.ss_priority_until or 0) then return true end
	return state.invoke_q ~= nil and state.invoke_q.is_auto_ss == true
end

function H.get_cmd_delay()
	local off = ui.timing_offset:Get() / 1000
	return H.clamp(K.DEFAULT_CMD_DELAY + off, 0.01, 0.35)
end

function H.cyclone_cmd_margin()
	local off = ui.timing_offset:Get() / 1000
	return H.clamp(K.DEFAULT_CMD_DELAY * 0.25, 0.01, 0.05) + off
end

function H.is_hud_item_enabled(id, kind)
	local def = K.ITEMS[id]
	if not def then return false end
	if kind == "blink" or id == "blink" then
		return ui.items_enable:Get() and ui.blink_mode:Get() > 0
	elseif kind == "neu_off" then
		return ui.neutrals_enable:Get() and ui.neutral_off:Get(def.menu)
	elseif kind == "neu_def" then
		return ui.neutrals_enable:Get() and ui.neutral_def:Get(def.menu)
	elseif def.neutral then
		return ui.neutrals_enable:Get() and (ui.neutral_off:Get(def.menu) or ui.neutral_def:Get(def.menu))
	elseif kind == "def" or id == "bkb" or id == "lotus" or id == "glimmer" or id == "ghost" or id == "bloodstone" or id == "blade_mail" or id == "manta" or id == "pipe" or id == "crimson" or id == "solar" or id == "mjollnir" then
		return ui.items_enable:Get() and ui.self_items:Get(def.menu)
	end
	return ui.items_enable:Get() and ui.items:Get(def.menu)
end

function H.toggle_hud_item(id, kind)
	local def = K.ITEMS[id]
	if not def then return end
	if kind == "blink" or id == "blink" then
		if not ui.items_enable:Get() or ui.blink_mode:Get() == 0 then
			if not ui.items_enable:Get() then ui.items_enable:Set(true) end
			if ui.blink_mode:Get() == 0 then
				ui.blink_mode:Set(state.last_blink_mode or 1)
			end
		else
			state.last_blink_mode = ui.blink_mode:Get()
			ui.blink_mode:Set(0)
		end
	elseif kind == "neu_off" then
		if not ui.neutrals_enable:Get() then
			ui.neutrals_enable:Set(true)
			ui.neutral_off:Set(def.menu, true)
		else
			local nv = not ui.neutral_off:Get(def.menu)
			ui.neutral_off:Set(def.menu, nv)
		end
	elseif kind == "neu_def" then
		if not ui.neutrals_enable:Get() then
			ui.neutrals_enable:Set(true)
			ui.neutral_def:Set(def.menu, true)
		else
			local nv = not ui.neutral_def:Get(def.menu)
			ui.neutral_def:Set(def.menu, nv)
		end
	elseif kind == "def" then
		if not ui.items_enable:Get() then
			ui.items_enable:Set(true)
			ui.self_items:Set(def.menu, true)
		else
			local nv = not ui.self_items:Get(def.menu)
			ui.self_items:Set(def.menu, nv)
		end
	else
		if not ui.items_enable:Get() then
			ui.items_enable:Set(true)
			ui.items:Set(def.menu, true)
		else
			local nv = not ui.items:Get(def.menu)
			ui.items:Set(def.menu, nv)
		end
	end
	H.log("toggled HUD item " .. tostring(id))
end

function H.dyn_spell_allowed(id)
	for _, entry in ipairs(K.DYN_SPELLS) do
		if entry.id == id then
			return ui.dyn_spells:Get(entry.label)
		end
	end
	return true
end

function H.resolve_slot_spell(me, id)
	if id == "cataclysm" and not H.has_scepter(me) then
		local def = K.SPELLS.sun_strike
		if def and NPC.GetAbility(me, def.ability) then
			return "sun_strike", def
		end
		return nil, nil
	end
	return id, K.SPELLS[id] or K.ITEMS[id]
end

function H.get_action_entity(me, id, allow_pair)
	if K.SPELLS[id] then
		local def = K.SPELLS[id]
		if id == "cataclysm" and not H.has_scepter(me) then return nil, def end
		return NPC.GetAbility(me, def.ability), def
	elseif K.ITEMS[id] then
		local def = K.ITEMS[id]
		for _, nm in ipairs(def.names) do
			local it = NPC.GetItem(me, nm)
			if it and Item.IsItemEnabled(it) then
				return it, def
			end
		end
		if allow_pair then
			local pair = K.PAIRED_ITEMS and K.PAIRED_ITEMS[id]
			if pair and pair.priority then
				for _, alt_id in ipairs(pair.priority) do
					if alt_id ~= id then
						local adef = K.ITEMS[alt_id]
						if adef then
							for _, nm in ipairs(adef.names) do
								local it = NPC.GetItem(me, nm)
								if it and Item.IsItemEnabled(it) then
									return it, adef
								end
							end
						end
					end
				end
			end
		end
		return nil, def
	end
	return nil, nil
end

function H.can_cast_action(me, id, ignore_invoked, allow_pair)
	local ent, def = H.get_action_entity(me, id, allow_pair)
	if not ent or not def then return false, nil, def, "missing" end
	local mana = NPC.GetMana(me)
	local levels = state.orb_lv or H.orb_levels(me)
	if K.SPELLS[id] then
		if not H.recipe_learned(def.recipe, levels) then return false, ent, def, "unlearned" end
		local inv = H.is_invoked(me, def.ability)
		if not inv and not ignore_invoked then
			return false, ent, def, "not_invoked"
		end
		if Ability.GetCooldown(ent) > 0.05 then return false, ent, def, "cd" end
		if mana < Ability.GetManaCost(ent) then return false, ent, def, "mana" end
		return true, ent, def, "ok"
	else
		if Item.RequiresCharges(ent) and Item.GetCurrentCharges(ent) <= 0 then
			return false, ent, def, "charges"
		end
		if Ability.GetCooldown(ent) > 0.05 then return false, ent, def, "cd" end
		if mana < Ability.GetManaCost(ent) then return false, ent, def, "mana" end
		if not Ability.IsCastable(ent, mana) then return false, ent, def, "not_castable" end
		return true, ent, def, "ok"
	end
end

function H.spell_cast_range(me, ent, def, id)
	if id == "sun_strike" or id == "cataclysm" then return 99999 end
	local r = ent and Ability.GetCastRange(ent) or 0
	if id == "ice_wall" and H.has_quas_scepter(me) then
		local vr = ent and Ability.GetLevelSpecialValueFor(ent, "vector_cast_range") or 600
		if vr > 0 then r = math.max(r, vr + (NPC.GetCastRangeBonus(me) or 0)) end
	elseif id == "ice_wall" then
		r = 550
	elseif id == "tornado" then
		local wl = H.clamp((state.orb_lv and state.orb_lv.W) or 1, 1, 9)
		r = math.min(1200 + 300 * wl - 80, 3200)
	end
	if r <= 0 then r = def and def.range or 0 end
	return r
end

function H.action_delay(me, id, dist)
	local def = K.SPELLS[id] or K.ITEMS[id]
	if not def then return 0.05 end
	if id == "sun_strike" or id == "cataclysm" then
		local ab = NPC.GetAbility(me, "invoker_sun_strike")
		local d = ab and Ability.GetLevelSpecialValueFor(ab, "delay") or 1.7
		return (d > 0 and d or 1.7) + 0.05
	elseif id == "emp" then
		local ab = NPC.GetAbility(me, "invoker_emp")
		local d = ab and Ability.GetLevelSpecialValueFor(ab, "delay") or 2.9
		return (d > 0 and d or 2.9) + 0.05
	elseif id == "chaos_meteor" then
		local ab = NPC.GetAbility(me, "invoker_chaos_meteor")
		local d = ab and Ability.GetLevelSpecialValueFor(ab, "land_time") or 1.3
		return (d > 0 and d or 1.3) + 0.05
	elseif id == "ice_wall" then
		if H.has_quas_scepter(me) then
			local ab = NPC.GetAbility(me, "invoker_ice_wall")
			local d = ab and Ability.GetLevelSpecialValueFor(ab, "glacier_formation_delay") or 1.3
			return (d > 0 and d or 1.3) + 0.05
		end
		return 0.10
	elseif id == "deafening_blast" then
		return H.blast_travel_time(dist)
	elseif id == "tornado" then
		return 0.05 + (dist or 0) / 1000
	end
	return (def.delay or 0.05) + 0.02
end

function H.cast_order(me, id, target, pos, aim_vec, allow_pair)
	if H.queue_len() >= 4 then return false end
	local player = Players.GetLocal()
	if not player then return false end
	local ent, def = H.get_action_entity(me, id, allow_pair)
	if not ent or not def then return false end
	if id == "cataclysm" then
		Ability.CastTarget(ent, me, false, false, true, "ivp_cast")
		return true
	end
	if id == "ice_wall" and aim_vec and aim_vec.start_pos and aim_vec.end_pos and H.has_quas_scepter(me) then
		Player.PrepareUnitOrders(player, Enum.UnitOrder.DOTA_UNIT_ORDER_VECTOR_TARGET_POSITION, nil, aim_vec.end_pos, ent, Enum.PlayerOrderIssuer.DOTA_ORDER_ISSUER_PASSED_UNIT_ONLY, me, false, true, false, true, "ivp_vec", false)
		Player.PrepareUnitOrders(player, Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_POSITION, nil, aim_vec.start_pos, ent, Enum.PlayerOrderIssuer.DOTA_ORDER_ISSUER_PASSED_UNIT_ONLY, me, false, true, false, true, "ivp_vec", false)
		return true
	end
	if id == "ice_wall" and not H.has_quas_scepter(me) then
		Ability.CastNoTarget(ent, false, false, false, "ivp_cast")
		return true
	end
	local beh = Ability.GetBehavior(ent)
	if def.target == "self" then
		Ability.CastTarget(ent, me, false, false, false, "ivp_cast")
		return true
	elseif def.target == "none" or (beh & Enum.AbilityBehavior.DOTA_ABILITY_BEHAVIOR_NO_TARGET) ~= 0 then
		Ability.CastNoTarget(ent, false, false, false, "ivp_cast")
		return true
	elseif def.target == "enemy" and ((beh & Enum.AbilityBehavior.DOTA_ABILITY_BEHAVIOR_UNIT_TARGET) ~= 0) then
		if not target then return false end
		Ability.CastTarget(ent, target, false, false, false, "ivp_cast")
		return true
	elseif pos then
		Ability.CastPosition(ent, pos, false, false, false, "ivp_cast", false)
		return true
	end
	return false
end

function H.compute_minimal_orbs(current, recipe)
	local need = { Q = 0, W = 0, E = 0 }
	for _, r in ipairs(recipe) do need[r] = need[r] + 1 end
	local match_tail = 0
	for k = 3, 1, -1 do
		if k <= #current then
			local tc = { Q = 0, W = 0, E = 0 }
			local ok = true
			for i = #current - k + 1, #current do
				local o = current[i]
				tc[o] = tc[o] + 1
				if tc[o] > need[o] then ok = false; break end
			end
			if ok then match_tail = k; break end
		end
	end
	local presses = {}
	local rem = { Q = need.Q, W = need.W, E = need.E }
	if match_tail > 0 then
		for i = #current - match_tail + 1, #current do
			local o = current[i]
			rem[o] = rem[o] - 1
		end
	end
	for _, o in ipairs(recipe) do
		if rem[o] > 0 then
			presses[#presses + 1] = o
			rem[o] = rem[o] - 1
		end
	end
	return presses
end

function H.queue_invoke(me, spell_id, prefer_primary, on_done, is_auto_ss)
	local def = K.SPELLS[spell_id]
	if not def then return false end
	local inv_ab = NPC.GetAbility(me, "invoker_invoke")
	if not inv_ab or Ability.GetCooldown(inv_ab) > 0.05 then return false end
	local lv = state.orb_lv or H.orb_levels(me)
	if not H.recipe_learned(def.recipe, lv) then return false end
	local inv, slot = H.is_invoked(me, def.ability)
	local want_d = prefer_primary == true
	if inv and (not want_d or slot == 3) then
		if on_done then on_done(true) end
		return true
	end
	local now = GameRules.GetGameTime()
	local cur = H.active_orbs(me)
	local presses = (now - (state.last_orb_press_at or 0) < 0.25) and H.copy_list(def.recipe) or H.compute_minimal_orbs(cur, def.recipe)
	state.invoke_q = {
		spell_id = spell_id,
		ability = def.ability,
		presses = presses,
		idx = 1,
		prefer_primary = want_d,
		invoked_sent = false,
		invoked_at = 0,
		started_at = now,
		hard_deadline = now + 1.15,
		next_at = now,
		deadline = nil,
		on_done = on_done,
		is_auto_ss = is_auto_ss == true,
	}
	H.tick_invoke(me, now)
	return true
end

function H.tick_invoke(me, now)
	local q = state.invoke_q
	if not q then return false end
	if now >= (q.hard_deadline or (now + 1)) or now < (q.started_at or now) - 0.1 then
		state.invoke_q = nil
		return false
	end
	if not q.invoked_sent and (NPC.IsStunned(me) or NPC.IsSilenced(me) or NPC.HasState(me, Enum.ModifierState.MODIFIER_STATE_HEXED)) then
		state.invoke_q = nil
		return false
	end
	local inv, slot = H.is_invoked(me, q.ability)
	local done_pos = inv and (not q.prefer_primary or slot == 3)
	if q.invoked_sent and (done_pos or (inv and now >= q.invoked_at + 0.14)) then
		state.invoke_q = nil
		state.last_cast_at = now
		if q.on_done then q.on_done(true) end
		return false
	end
	if not q.invoked_sent then
		if now < q.next_at or H.queue_len() >= 4 then return true end
		if q.idx <= #q.presses then
			local orb_ab = NPC.GetAbility(me, K.ORBS[q.presses[q.idx]])
			if not orb_ab or Ability.GetLevel(orb_ab) <= 0 then
				state.invoke_q = nil
				return false
			end
			Ability.CastNoTarget(orb_ab, false, false, false, "ivp_orb")
			state.last_orb_press_at = now
			local is_last_orb = (q.idx == #q.presses)
			q.idx = q.idx + 1
			q.next_at = now + (is_last_orb and 0.045 or K.ORB_INTERVAL)
			return true
		end
		local inv_ab = NPC.GetAbility(me, "invoker_invoke")
		if not inv_ab or Ability.GetCooldown(inv_ab) > 0.05 then
			state.invoke_q = nil
			return false
		end
		Ability.CastNoTarget(inv_ab, false, false, false, "ivp_inv")
		q.invoked_sent = true
		q.invoked_at = now
		q.deadline = now + K.INVOKE_TIMEOUT
		return true
	end
	if now >= q.invoked_at + 0.12 then
		local inv_ab = NPC.GetAbility(me, "invoker_invoke")
		if inv_ab and Ability.GetCooldown(inv_ab) > 0.15 then
			state.invoke_q = nil
			return false
		end
	end
	if now >= q.invoked_at + 0.28 or now >= (q.deadline or 0) then
		state.invoke_q = nil
		H.log("invoke timeout for " .. tostring(q.spell_id))
		return false
	end
	return true
end

function H.enemy_has_ready_escape(target)
	if not target then return false end
	for i = 0, 12 do
		local ab = NPC.GetAbilityByIndex(target, i)
		if ab and K.ESCAPE_ABILITIES[Ability.GetName(ab)] and Ability.GetLevel(ab) > 0 and Ability.GetCooldown(ab) <= 0.1 then
			return true
		end
	end
	for i = 0, 5 do
		local it = NPC.GetItemByIndex(target, i)
		if it and K.ESCAPE_ITEMS[Ability.GetName(it)] and Item.IsItemEnabled(it) and Ability.GetCooldown(it) <= 0.1 then
			return true
		end
	end
	return false
end

function H.enemy_has_ready_dispel(target)
	if not target then return false end
	for i = 0, 12 do
		local ab = NPC.GetAbilityByIndex(target, i)
		if ab and K.DISPEL_ABILITIES[Ability.GetName(ab)] and Ability.GetLevel(ab) > 0 and Ability.GetCooldown(ab) <= 0.1 then
			return true
		end
	end
	for i = 0, 5 do
		local it = NPC.GetItemByIndex(target, i)
		if it and K.DISPEL_ITEMS[Ability.GetName(it)] and Item.IsItemEnabled(it) and Ability.GetCooldown(it) <= 0.1 then
			return true
		end
	end
	return false
end

function H.count_free_threats_near(me, exclude_target, radius)
	local mp = Entity.GetAbsOrigin(me)
	local my_team = Entity.GetTeamNum(me)
	local count = 0
	for _, h in ipairs(Heroes.GetAll()) do
		if h ~= me and h ~= exclude_target and Entity.GetTeamNum(h) ~= my_team
			and Entity.IsAlive(h) and not Entity.IsDormant(h)
			and not NPC.IsIllusion(h) and not NPC.IsWaitingToSpawn(h)
			and H.dist2d(mp, Entity.GetAbsOrigin(h)) <= radius
		then
			local disabled = NPC.HasState(h, Enum.ModifierState.MODIFIER_STATE_STUNNED)
				or NPC.HasState(h, Enum.ModifierState.MODIFIER_STATE_HEXED)
				or NPC.HasState(h, Enum.ModifierState.MODIFIER_STATE_INVULNERABLE)
				or NPC.HasState(h, Enum.ModifierState.MODIFIER_STATE_SILENCED)
			if not disabled then
				count = count + 1
			end
		end
	end
	return count
end

function H.refresh_my_summons(me, now, force)
	if not force and (now - (state.my_summons.at or 0) < 0.25) then return end
	state.my_summons.at = now
	local forges, illus = {}, {}
	local player = Players.GetLocal()
	for _, u in ipairs(NPCs.GetAll()) do
		if u ~= me and Entity.IsAlive(u) and not Entity.IsDormant(u) then
			local owner = Entity.GetOwner(u) or Entity.RecursiveGetOwner(u)
			if owner == me or (player and owner == player) then
				local un = NPC.GetUnitName(u)
				if un == "npc_dota_invoker_forged_spirit" then
					forges[#forges + 1] = u
				elseif un == K.HERO_NAME and NPC.IsIllusion(u) then
					illus[#illus + 1] = u
				end
			end
		end
	end
	state.my_summons.forges = forges
	state.my_summons.illus = illus
end

function H.update_enemies(me, now)
	local my_team = Entity.GetTeamNum(me)
	local units = {}
	for _, h in ipairs(Heroes.GetAll()) do
		if h ~= me and Entity.GetTeamNum(h) ~= my_team then
			units[#units + 1] = h
		end
	end
	if ui.target_works_on:Get("Spirit Bear") then
		if now - state.bears_at >= 0.25 then
			state.bears_at = now
			local bears = {}
			for _, u in ipairs(NPCs.GetAll()) do
				if Entity.IsAlive(u) and not Entity.IsDormant(u) and Entity.GetTeamNum(u) ~= my_team and NPC.GetUnitName(u) == "npc_dota_lone_druid_bear" then
					bears[#bears + 1] = u
				end
			end
			state.cached_bears = bears
		end
		for _, b in ipairs(state.cached_bears) do
			units[#units + 1] = b
		end
	end
	local seen = {}
	for _, h in ipairs(units) do
		if H.is_target_eligible(h, me) then
			seen[h] = true
			local pos = Entity.GetAbsOrigin(h)
			local tr = state.enemies[h]
			if not tr then
				tr = {
					pos = H.copy_vec(pos),
					last_seen_pos = H.copy_vec(pos),
					last_seen_at = now,
					dormant = false,
					fog_escaped = false,
					vx = 0,
					vy = 0,
					last_move_vx = 0,
					last_move_vy = 0,
					last_move_spd = 0,
					last_move_at = 0,
					time = now,
					normal_speed = NPC.GetMoveSpeed(h),
					escape_at = 0,
					straight_since = nil,
					idle_since = now,
					last_dir_x = 0,
					last_dir_y = 0,
					zigzag_until = 0,
					ss_misses = 0,
					ss_paused_until = 0,
				}
				state.enemies[h] = tr
			else
				local dt = now - tr.time
				if tr.dormant or dt >= 0.02 then
					local d = H.dist2d(pos, tr.pos)
					if tr.dormant or (d > 250 and dt < 0.2) then
						tr.vx, tr.vy = 0, 0
						tr.last_move_vx, tr.last_move_vy, tr.last_move_spd, tr.last_move_at = 0, 0, 0, 0
						tr.straight_since = nil
						tr.idle_since = now
					elseif d < 2 then
						tr.vx, tr.vy = tr.vx * 0.4, tr.vy * 0.4
					else
						local nvx = (pos.x - tr.pos.x) / dt
						local nvy = (pos.y - tr.pos.y) / dt
						tr.vx = tr.vx * 0.35 + nvx * 0.65
						tr.vy = tr.vy * 0.35 + nvy * 0.65
						local cur_spd = math.sqrt(tr.vx * tr.vx + tr.vy * tr.vy)
						if cur_spd >= 45 then
							tr.last_move_vx = tr.vx
							tr.last_move_vy = tr.vy
							tr.last_move_spd = cur_spd
							tr.last_move_at = now
						end
					end
					tr.pos = H.copy_vec(pos)
					tr.time = now
				end
				tr.last_seen_pos = H.copy_vec(pos)
				tr.last_seen_at = now
				tr.last_hp = Entity.GetHealth(h)
				tr.dormant = false
				tr.fog_escaped = false
			end
			if not NPC.IsIllusion(h) then
				local bar_m = NPC.GetBarriers and NPC.GetBarriers(h) or nil
				local b_all_m = (bar_m and bar_m.all and bar_m.all.current) or 0
				local reg_m = (NPC.GetHealthRegen and NPC.GetHealthRegen(h)) or 0
				state.enemy_hp_mem[h] = {
					hp = Entity.GetHealth(h),
					max_hp = math.max(1, Entity.GetMaxHealth(h)),
					regen = math.max(0, reg_m),
					barrier = math.max(0, b_all_m),
					pos = H.copy_vec(pos),
					at = now,
					in_fountain = NPC.HasModifier(h, "modifier_fountain_aura_buff") == true,
				}
			end
			local is_hex = NPC.HasState(h, Enum.ModifierState.MODIFIER_STATE_HEXED)
			local cur_ms = NPC.GetMoveSpeed(h)
			if not is_hex and cur_ms > 150 then
				tr.normal_speed = cur_ms
			end
			tr.is_hex = is_hex
			tr.ms = cur_ms
			tr.invuln = NPC.HasState(h, Enum.ModifierState.MODIFIER_STATE_INVULNERABLE)
			tr.stunned = NPC.HasState(h, Enum.ModifierState.MODIFIER_STATE_STUNNED)
			tr.rooted = NPC.HasState(h, Enum.ModifierState.MODIFIER_STATE_ROOTED)
			tr.nightmared = NPC.HasState(h, Enum.ModifierState.MODIFIER_STATE_NIGHTMARED)
			tr.frozen = NPC.HasState(h, Enum.ModifierState.MODIFIER_STATE_FROZEN)
			tr.taunted = NPC.HasState(h, Enum.ModifierState.MODIFIER_STATE_TAUNTED)
			tr.out_of_game = NPC.HasState(h, Enum.ModifierState.MODIFIER_STATE_OUT_OF_GAME)
			tr.feared = NPC.HasState(h, Enum.ModifierState.MODIFIER_STATE_FEARED)
			tr.immune = NPC.HasState(h, Enum.ModifierState.MODIFIER_STATE_MAGIC_IMMUNE)
				or NPC.HasState(h, Enum.ModifierState.MODIFIER_STATE_DEBUFF_IMMUNE)
			tr.lotus = NPC.HasModifier(h, "modifier_item_lotus_orb_active") == true
			tr.cold_snapped = NPC.HasModifier(h, "modifier_invoker_cold_snap") == true
			local was_iw = tr.ice_walled == true
			tr.ice_walled = NPC.HasModifier(h, "modifier_invoker_ice_wall_slow_debuff") == true
			if tr.ice_walled then
				if not was_iw or not tr.ice_wall_since then
					tr.ice_wall_since = now
				end
			else
				tr.ice_wall_since = nil
			end
			tr.linken = false
			tr.cyclone_end = 0
			tr.cc_end = 0
			tr.non_cs_cc_end = 0
			tr.disable_end = 0
			tr.hard_disable_end = 0
			tr.hard_lock_end = 0
			tr.landing_end = 0
			tr.landing_kind = nil
			tr.bkb_end = 0
			tr.unkillable = false
			tr.dispel_buff = false
			tr.hex_end = 0
			tr.tp_end = 0
			tr.channel_tp = false
			tr.channel_spell = false
			local has_non_cs_stun = false
			for _, m in ipairs(NPC.GetModifiers(h) or {}) do
				local mn = Modifier.GetName(m)
				local dt = Modifier.GetDieTime(m) or 0
				local es = Modifier.GetState(m) or 0
				local m_root = ((es >> Enum.ModifierState.MODIFIER_STATE_ROOTED) & 1) > 0
				local m_stun = ((es >> Enum.ModifierState.MODIFIER_STATE_STUNNED) & 1) > 0
				local m_hex = ((es >> Enum.ModifierState.MODIFIER_STATE_HEXED) & 1) > 0
				local m_inv = ((es >> Enum.ModifierState.MODIFIER_STATE_INVULNERABLE) & 1) > 0
				local m_night = ((es >> Enum.ModifierState.MODIFIER_STATE_NIGHTMARED) & 1) > 0
				local m_froz = ((es >> Enum.ModifierState.MODIFIER_STATE_FROZEN) & 1) > 0
				local m_oog = ((es >> Enum.ModifierState.MODIFIER_STATE_OUT_OF_GAME) & 1) > 0
				local m_taunt = ((es >> Enum.ModifierState.MODIFIER_STATE_TAUNTED) & 1) > 0
				local is_cyc = (mn and K.CYCLONE_MODS[mn]) or (mn and (mn:find("cyclone") or mn:find("wind_waker") or mn:find("windwaker")))
				local land_kind = (mn and K.LANDING_MODS[mn]) or (is_cyc and "cyclone" or nil)
				if not land_kind and (m_inv or m_oog) and dt > now and (dt - now) <= 6.5 and (Modifier.IsDebuff(m) or (mn and (mn:find("astral") or mn:find("disruption") or mn:find("imprison") or mn:find("reincarnation")))) then
					land_kind = "astral"
				end
				if K.BKB_MODS[mn] and dt > tr.bkb_end then
					tr.bkb_end = dt
				end
				if K.DISPEL_TARGETS[mn] then
					tr.dispel_buff = true
				end
				if mn == "modifier_item_sphere_target" then
					tr.linken = true
				elseif mn == "modifier_teleporting" then
					tr.channel_tp = true
					if dt > tr.tp_end then tr.tp_end = dt end
					if dt > tr.disable_end then tr.disable_end = dt end
				elseif K.UNKILLABLE_MODS[mn] then
					tr.unkillable = true
				elseif land_kind then
					local eff_dt = (dt > now) and dt or (now + 0.90)
					if eff_dt > tr.landing_end then
						tr.landing_end = eff_dt
						tr.landing_kind = land_kind
					end
					if is_cyc and eff_dt > tr.cyclone_end then
						tr.cyclone_end = eff_dt
					end
					if eff_dt > tr.disable_end then tr.disable_end = eff_dt end
				elseif not m_inv and not m_oog and (
					(mn and K.HARD_LOCK_MODS[mn])
					or m_stun or m_hex or m_night or m_froz or m_taunt or m_root
					or (mn and (mn:find("stun") or mn:find("hex") or mn == "modifier_sheepstick_debuff" or mn:find("root") or mn:find("shackle") or mn:find("grip") or mn:find("duel") or mn:find("sleep") or mn:find("pulverize")))
				) then
					local is_cs_freeze = (mn == "modifier_invoker_cold_snap_freeze") or (tr.cold_snapped and mn == "modifier_stunned" and (dt <= now or (dt - now) <= 0.50))
					local eff_dt = dt
					if eff_dt <= now then
						eff_dt = is_cs_freeze and (now + 0.35) or ((mn and K.HARD_LOCK_MODS[mn]) and (now + 1.65) or (now + 0.90))
					end
					if eff_dt > tr.cc_end then tr.cc_end = eff_dt end
					if not is_cs_freeze then
						has_non_cs_stun = true
						if eff_dt > tr.non_cs_cc_end then tr.non_cs_cc_end = eff_dt end
					end
					if eff_dt > tr.disable_end then tr.disable_end = eff_dt end
					local is_hard = m_stun or m_hex or m_night or m_froz or m_taunt
						or (mn and K.HARD_LOCK_MODS[mn] and not m_root)
						or (mn and not m_root and not mn:find("root") and (mn:find("stun") or mn:find("hex") or mn == "modifier_sheepstick_debuff" or mn:find("shackle") or mn:find("grip") or mn:find("duel") or mn:find("sleep") or mn:find("pulverize")))
					if is_hard and eff_dt > tr.hard_disable_end then
						tr.hard_disable_end = eff_dt
					end
					if mn and K.HARD_LOCK_MODS[mn] and eff_dt > tr.hard_lock_end then
						tr.hard_lock_end = eff_dt
					end
					if m_hex or (mn and (mn:find("hex") or mn == "modifier_sheepstick_debuff")) then
						if eff_dt > tr.hex_end then tr.hex_end = eff_dt end
					end
				end
			end
			if (tr.stunned or tr.is_hex or tr.nightmared or tr.frozen or tr.taunted) and not tr.invuln and not tr.out_of_game and tr.hard_disable_end <= now then
				if tr.cold_snapped and not has_non_cs_stun and not tr.is_hex and not tr.nightmared and not tr.frozen and not tr.taunted then
					tr.hard_disable_end = now + 0.35
					if tr.cc_end < tr.hard_disable_end then tr.cc_end = tr.hard_disable_end end
					if tr.disable_end < tr.hard_disable_end then tr.disable_end = tr.hard_disable_end end
				else
					tr.hard_disable_end = now + 0.90
					if tr.cc_end < tr.hard_disable_end then tr.cc_end = tr.hard_disable_end end
					if tr.non_cs_cc_end < tr.hard_disable_end then tr.non_cs_cc_end = tr.hard_disable_end end
					if tr.disable_end < tr.hard_disable_end then tr.disable_end = tr.hard_disable_end end
				end
			end
			if tr.rooted and not tr.invuln and not tr.out_of_game and tr.cc_end <= now then
				tr.cc_end = now + 0.90
				if tr.non_cs_cc_end < tr.cc_end then tr.non_cs_cc_end = tr.cc_end end
				if tr.disable_end < tr.cc_end then tr.disable_end = tr.cc_end end
			end
			local vnx, vny, vlen = H.norm2d(tr.vx, tr.vy)
			if NPC.IsRunning(h) and vlen >= 80 and tr.disable_end <= now and not tr.invuln then
				tr.idle_since = nil
				if not tr.straight_since then
					tr.straight_since = now
					tr.last_dir_x, tr.last_dir_y = vnx, vny
				else
					local dot = vnx * (tr.last_dir_x or vnx) + vny * (tr.last_dir_y or vny)
					if dot < 0.88 then
						tr.straight_since = now
						if dot < 0.35 then
							tr.zigzag_until = now + 1.4
						end
					end
					tr.last_dir_x = (tr.last_dir_x or vnx) * 0.4 + vnx * 0.6
					tr.last_dir_y = (tr.last_dir_y or vny) * 0.4 + vny * 0.6
					local lnx, lny = H.norm2d(tr.last_dir_x, tr.last_dir_y)
					tr.last_dir_x, tr.last_dir_y = lnx, lny
				end
			elseif vlen < 30 and not NPC.IsRunning(h) and not tr.invuln then
				tr.straight_since = nil
				if not tr.idle_since then tr.idle_since = now end
				if (tr.disable_end or 0) <= now and not tr.stunned and not tr.rooted and (now - tr.idle_since) >= 0.45 then
					tr.last_move_vx, tr.last_move_vy, tr.last_move_spd = 0, 0, 0
				end
			else
				tr.straight_since = nil
				tr.idle_since = nil
			end
			local ls = NPC.GetItem(h, "item_sphere")
			if ls and Item.IsItemEnabled(ls) and Ability.GetCooldown(ls) <= 0.05 then
				tr.linken = true
			end
			if NPC.IsChannellingAbility(h) then
				local ch_ab = NPC.GetChannellingAbility(h)
				if ch_ab and K.CHANNELS[Ability.GetName(ch_ab)] then
					tr.channel_spell = true
				end
			else
				local np_tp = NPC.GetAbility(h, "furion_teleportation")
				if np_tp and Ability.IsInAbilityPhase(np_tp) then
					tr.channel_tp = true
				end
			end
			if now - (tr.escape_at or 0) >= 0.25 then
				tr.escape_at = now
				tr.ready_escape = H.enemy_has_ready_escape(h)
				tr.ready_dispel = H.enemy_has_ready_dispel(h)
			end
			if tr.cyclone_end > now and state.tornado_flight and state.tornado_flight.target == h then
				state.tornado_flight = nil
			end
		end
	end
	if state.tornado_flight and now >= (state.tornado_flight.expire_at or 0) then
		local tf = state.tornado_flight
		local tf_tr = tf.target and state.enemies[tf.target] or nil
		if tf.target and tf_tr and (tf_tr.cyclone_end or 0) <= now and (tf_tr.landing_end or 0) <= now and not tf_tr.invuln then
			state.tornado_missed = { target = tf.target, until_at = now + 2.0 }
		end
		state.tornado_flight = nil
	end
	if state.tornado_missed then
		local tm_tr = state.tornado_missed.target and state.enemies[state.tornado_missed.target] or nil
		if now >= (state.tornado_missed.until_at or 0) or (tm_tr and (tm_tr.cyclone_end or 0) > now) then
			state.tornado_missed = nil
		end
	end
	if state.active_emp and now >= (state.active_emp.explode_at or 0) then
		state.active_emp = nil
	end
	if state.active_meteor and now >= (state.active_meteor.end_at or 0) then
		state.active_meteor = nil
	end
	if state.active_ss and now >= (state.active_ss.end_at or 0) then
		state.active_ss = nil
	end
	if state.active_blast and now >= (state.active_blast.end_at or 0) then
		state.active_blast = nil
	end
	if state.active_hammer and now >= (state.active_hammer.stun_end or 0) then
		state.active_hammer = nil
	end
	if state.active_scepter_wall and now >= (state.active_scepter_wall.end_at or 0) then
		state.active_scepter_wall = nil
	end
	local fog_win = ui.fog_combo_time:Get()
	for k, tr in pairs(state.enemies) do
		if not seen[k] then
			local alive = k and Entity.IsNPC(k) and Entity.IsAlive(k) and not NPC.IsWaitingToSpawn(k)
			local flight = state.tornado_flight and state.tornado_flight.target == k and state.tornado_flight.expire_at > now
			local keep = alive and not tr.fog_escaped and (
				(tr.cyclone_end or 0) > now
				or (tr.disable_end or 0) > now
				or flight
				or ((now - (tr.last_seen_at or 0)) <= fog_win)
			)
			if keep then
				tr.dormant = true
				tr.vx = tr.vx * 0.5
				tr.vy = tr.vy * 0.5
			else
				state.enemies[k] = nil
			end
		end
	end
	for h, mem in pairs(state.enemy_hp_mem) do
		if not h or not Entity.IsNPC(h) or not Entity.IsAlive(h) or (now - (mem.at or 0)) > 60.0 then
			state.enemy_hp_mem[h] = nil
		end
	end
end

function H.predict_enemy_pos(target, seconds, now)
	if not target then return nil end
	local tr = state.enemies[target]
	local pos = H.target_pos(target, tr)
	if not pos then return nil end
	if not tr or seconds <= 0.03 then return pos end
	if tr.cyclone_end > now or tr.invuln or tr.out_of_game then
		return pos
	end
	if tr.dormant and (now - (tr.last_seen_at or 0)) > 0.35 then
		return pos
	end
	local flight_cap = nil
	if state.tornado_flight and state.tornado_flight.target == target and state.tornado_flight.hit_at > now then
		flight_cap = math.max(0, state.tornado_flight.hit_at - now)
	end
	local pred_t = flight_cap and math.min(seconds, flight_cap) or seconds
	local disable_rem = math.max(0, (tr.disable_end or 0) - now)
	local move_t = math.max(0, pred_t - disable_rem)
	local out = pos
	if tr.is_hex then
		local hex_rem = math.max(0, (tr.hex_end or 0) - now)
		local nx, ny, vlen = H.norm2d(tr.vx, tr.vy)
		if vlen > 20 then
			if hex_rem > 0 and pred_t > hex_rem then
				local t_slow = math.min(pred_t, hex_rem)
				local t_norm = pred_t - t_slow
				local d1 = math.min(140, tr.ms) * t_slow
				local d2 = (tr.normal_speed or 320) * t_norm
				out = Vector(pos.x + nx * (d1 + d2), pos.y + ny * (d1 + d2), pos.z)
			else
				local spd = math.min(140, tr.ms)
				out = Vector(pos.x + nx * spd * pred_t, pos.y + ny * spd * pred_t, pos.z)
			end
		end
	elseif move_t > 0.02 then
		local nx, ny, vlen = H.norm2d(tr.vx, tr.vy)
		if vlen >= 25 then
			local use_spd = math.min(vlen, tr.ms > 40 and tr.ms * 1.05 or vlen)
			out = Vector(pos.x + nx * use_spd * move_t, pos.y + ny * use_spd * move_t, pos.z)
		end
	end
	local emp = state.active_emp
	if emp and emp.shard and emp.pos and emp.explode_at > now then
		local ex, ey, de = H.norm2d(emp.pos.x - out.x, emp.pos.y - out.y)
		if de > 5 and de <= 675 then
			local pull_t = math.min(pred_t, emp.explode_at - now)
			local step = math.min(de, 125 * pull_t)
			out = Vector(out.x + ex * step, out.y + ey * step, out.z)
		end
	end
	return out
end

function H.predict_intercept(me, target, proj_speed, cast_delay, now)
	local my_pos = Entity.GetAbsOrigin(me)
	local t_pos = Entity.GetAbsOrigin(target)
	local d = H.dist2d(my_pos, t_pos)
	local t = cast_delay + d / proj_speed
	for _ = 1, 2 do
		local p = H.predict_enemy_pos(target, t, now)
		if p then
			d = H.dist2d(my_pos, p)
			t = cast_delay + d / proj_speed
		end
	end
	return H.predict_enemy_pos(target, t, now), t
end

function H.cluster_aim(me, target, base_pos, aoe_rad)
	if not base_pos or not target then return base_pos end
	local tp = Entity.GetAbsOrigin(target)
	local best = base_pos
	for h in pairs(state.enemies) do
		if h ~= target and not NPC.IsIllusion(h) and Entity.IsHero(h) then
			local hp = Entity.GetAbsOrigin(h)
			if H.dist2d(base_pos, hp) <= aoe_rad * 1.75 then
				local mid = Vector((base_pos.x + hp.x) * 0.5, (base_pos.y + hp.y) * 0.5, base_pos.z)
				if H.dist2d(mid, base_pos) <= aoe_rad * 0.72 and H.dist2d(mid, tp) <= aoe_rad * 0.85 then
					best = mid
					break
				end
			end
		end
	end
	return best
end

function H.wall_terrain_score(aim_pos, wall_dx, wall_dy)
	if not GridNav or type(GridNav.IsTraversable) ~= "function" then return 0 end
	local score = 0
	for _, s in ipairs({ -180, -90, 90, 180 }) do
		local pt = Vector(aim_pos.x + wall_dx * s, aim_pos.y + wall_dy * s, aim_pos.z)
		if GridNav.IsTraversable(pt) then score = score + 1 end
	end
	return score
end

function H.ice_wall_cast_lead(me)
	return H.clamp(NetChannel.GetAvgLatency() * 0.5 + 0.06, 0.07, 0.16)
end

function H.ice_wall_target_point(me, target, aim_pos, tr, now, for_cast)
	if target and tr and not tr.dormant and not tr.invuln
		and (tr.cyclone_end or 0) <= now and (tr.disable_end or 0) <= now + 0.12
	then
		local _, _, vlen = H.norm2d(tr.vx, tr.vy)
		if vlen >= 45 then
			local lead_t = for_cast and H.ice_wall_cast_lead(me) or (H.ice_wall_cast_lead(me) + 0.12)
			return H.predict_enemy_pos(target, lead_t, now) or aim_pos
		end
	end
	return (target and H.target_pos(target, tr)) or aim_pos
end

function H.ice_wall_proj(me, pt, fx, fy)
	if not me or not pt then return nil, nil end
	local cfx, cfy = H.hero_forward_2d(me)
	local ufx = fx or cfx
	local ufy = fy or cfy
	if not ufx or not ufy then return nil, nil end
	local mp = Entity.GetAbsOrigin(me)
	local drift = 0
	if NPC.IsRunning(me) and state.wall_turn and state.wall_turn.mode == "approach" and cfx and cfy then
		local one_way = H.clamp(NetChannel.GetAvgLatency() * 0.5, 0.01, 0.035)
		drift = math.min(16, (NPC.GetMoveSpeed(me) or 320) * one_way)
	end
	local mx = mp.x + (cfx or ufx) * drift
	local my = mp.y + (cfy or ufy) * drift
	local dx, dy = pt.x - mx, pt.y - my
	local pf = dx * ufx + dy * ufy
	local pr = math.abs(dx * (-ufy) + dy * ufx)
	return pf, pr
end

function H.ice_wall_hits_point(me, pt, loose)
	local pf, pr = H.ice_wall_proj(me, pt)
	if not pf then return false end
	if loose then
		return pf >= 95 and pf <= 265 and pr <= 610
	end
	return pf >= 105 and pf <= 250 and pr <= 585
end

function H.ice_wall_hits_now(me, aim_pos, loose)
	return H.ice_wall_hits_point(me, aim_pos, loose)
end

function H.ice_wall_centered_now(me, pt, ax, ay)
	if not me or not pt then return false end
	local cfx, cfy = H.hero_forward_2d(me)
	if not cfx then return false end
	local pf, pr = H.ice_wall_proj(me, pt, cfx, cfy)
	if not pf then return false end
	if not NPC.IsTurning(me) then
		return pf >= 105 and pf <= 250 and pr <= 585
	end
	return pf >= 120 and pf <= 240 and pr <= 560
end

function H.preferred_wall_axis(target, tr, now)
	local ab = state.active_blast
	if ab and (not target or ab.target == target) and now < (ab.end_at or 0) + 0.25 and ab.dir_x then
		return ab.dir_x, ab.dir_y, 5.5
	end
	local am = state.active_meteor
	if am and now < (am.end_at or 0) and am.dir_x then
		return am.dir_x, am.dir_y, 5.0
	end
	if tr and not tr.dormant and not tr.invuln and (tr.cyclone_end or 0) <= now and (tr.disable_end or 0) <= now + 0.15 then
		local vx, vy, vlen = H.norm2d(tr.vx, tr.vy)
		if vlen >= 45 then
			return vx, vy, 3.5
		end
	end
	return nil, nil, 0
end

function H.score_ice_wall_dir(me, mp, target, aim_pos, fx, fy, now, lead)
	local score = H.wall_terrain_score(aim_pos, -fy, fx) * 0.35
	local tr = target and state.enemies[target] or nil
	if target and tr then
		local p0 = H.predict_enemy_pos(target, lead, now) or aim_pos
		local cur = p0
		local damp = 1.0
		for _, t_off in ipairs({ 0.0, 0.25, 0.50, 0.75, 1.00 }) do
			if t_off > 0 then
				local pred = H.predict_enemy_pos(target, lead + t_off, now)
				if pred then
					cur = Vector(cur.x + (pred.x - cur.x) * damp, cur.y + (pred.y - cur.y) * damp, pred.z)
				end
			end
			local dx, dy = cur.x - mp.x, cur.y - mp.y
			local pf = dx * fx + dy * fy
			local pr = math.abs(dx * (-fy) + dy * fx)
			if pf >= 132 and pf <= 268 and pr <= 550 then
				score = score + 1.0
				if pf >= 165 and pf <= 235 then
					score = score + 0.5
				end
				damp = 0.45
			end
		end
	end
	for h, htr in pairs(state.enemies) do
		if h ~= target and Entity.IsHero(h) and not NPC.IsIllusion(h) and H.is_target_fog_valid(h, me, now) then
			local hp = H.predict_enemy_pos(h, lead, now) or H.target_pos(h, htr)
			if hp then
				local dx, dy = hp.x - mp.x, hp.y - mp.y
				local pf = dx * fx + dy * fy
				local pr = math.abs(dx * (-fy) + dy * fx)
				if pf >= 132 and pf <= 268 and pr <= 550 then
					score = score + 2.0
				end
			end
		end
	end
	return score
end

function H.compute_ice_wall_dir(me, target, aim_pos, locked_side, now)
	local mp = Entity.GetAbsOrigin(me)
	local ux, uy, d = H.norm2d(aim_pos.x - mp.x, aim_pos.y - mp.y)
	if d <= 0.1 then return nil, nil, 0 end
	now = now or GameRules.GetGameTime()
	local tr = target and state.enemies[target] or nil
	local ax, ay, aw = H.preferred_wall_axis(target, tr, now)
	local runway_fx, runway_fy = nil, nil
	if ax then
		local px, py = -ay, ax
		local dx, dy = aim_pos.x - mp.x, aim_pos.y - mp.y
		local signed_perp = dx * px + dy * py
		local along = math.abs(dx * ax + dy * ay)
		local perp_min = (locked_side == 3) and 130 or 140
		local perp_max = (locked_side == 3) and 270 or 260
		local along_max = (locked_side == 3) and 490 or 460
		if math.abs(signed_perp) >= perp_min and math.abs(signed_perp) <= perp_max and along <= along_max then
			local sgn = (signed_perp >= 0) and 1 or -1
			runway_fx, runway_fy = px * sgn, py * sgn
			if locked_side == 3 then
				return runway_fx, runway_fy, 3
			end
		end
	end
	if d <= 240 and not runway_fx then
		return ux, uy, 0
	end
	local max_d = 615
	if d > max_d then return nil, nil, 0 end
	local c = H.clamp(200 / d, -0.98, 0.98)
	local s = math.sqrt(math.max(0, 1 - c * c))
	local rx, ry = -uy, ux
	local f1x, f1y = ux * c + rx * s, uy * c + ry * s
	local f2x, f2y = ux * c - rx * s, uy * c - ry * s
	if locked_side == 1 then return f1x, f1y, 1 end
	if locked_side == 2 then return f2x, f2y, 2 end
	local lead = H.ice_wall_cast_lead(me)
	local cfx, cfy = H.hero_forward_2d(me)
	local cands = {
		{ x = f1x, y = f1y, side = 1 },
		{ x = f2x, y = f2y, side = 2 },
	}
	if runway_fx then
		cands[#cands + 1] = { x = runway_fx, y = runway_fy, side = 3 }
	end
	local best_c, best_sc = cands[1], -math.huge
	for _, cd in ipairs(cands) do
		local sc = H.score_ice_wall_dir(me, mp, target, aim_pos, cd.x, cd.y, now, lead)
		if ax then
			sc = sc + math.abs((-cd.y) * ax + cd.x * ay) * (aw * 1.4)
			local fwd_ext = (mp.x + 200 * cd.x - aim_pos.x) * ax + (mp.y + 200 * cd.y - aim_pos.y) * ay
			if fwd_ext > 0 then
				sc = sc + 4.0
			end
		end
		if cfx then
			sc = sc + (cd.x * cfx + cd.y * cfy) * 4.5
		end
		if sc > best_sc then
			best_sc = sc
			best_c = cd
		end
	end
	return best_c.x, best_c.y, best_c.side
end

function H.align_ice_wall(me, target, aim_pos, tr, now, prealign, max_walk, is_slot)
	if not aim_pos then return "skip" end
	local pt = H.ice_wall_target_point(me, target, aim_pos, tr, now, false)
	local pt_cast = H.ice_wall_target_point(me, target, aim_pos, tr, now, true)
	if not pt or not pt_cast then return "skip" end
	local mp = Entity.GetAbsOrigin(me)
	local ux, uy, d = H.norm2d(pt.x - mp.x, pt.y - mp.y)
	local rooted = NPC.HasState(me, Enum.ModifierState.MODIFIER_STATE_ROOTED)
	local no_walk = rooted or (ui.move_style:Get() == 2)
	local ax, ay = H.preferred_wall_axis(target, tr, now)

	if H.ice_wall_centered_now(me, pt_cast, ax, ay) then
		if prealign then
			local wt_h = state.wall_turn
			if not wt_h or wt_h.target ~= target then
				wt_h = { target = target, mode = "turn", side = nil, stand = nil, turn_started_at = nil, approach_started_at = nil, started_at = now, held = false }
				state.wall_turn = wt_h
			else
				wt_h.turn_started_at = nil
				wt_h.approach_started_at = nil
			end
			if NPC.IsRunning(me) and not wt_h.held and H.queue_len() < 2 then
				local player = Players.GetLocal()
				if player then
					Player.HoldPosition(player, me, false, false, false, "ivp_wall")
					wt_h.held = true
				end
			end
			return "wait"
		end
		state.wall_turn = nil
		return "cast"
	end

	local wt = state.wall_turn
	if not wt or wt.target ~= target or (now - wt.started_at > 2.8) then
		wt = {
			target = target,
			mode = nil,
			side = nil,
			stand = nil,
			locked_fx = nil,
			locked_fy = nil,
			lock_until = 0,
			turn_started_at = nil,
			approach_started_at = nil,
			started_at = now,
			held = false,
		}
		state.wall_turn = wt
	end
	if prealign then
		wt.turn_started_at = nil
		wt.approach_started_at = nil
	end

	local mw_lim = is_slot and 1400 or math.max(595, max_walk or 620)
	if no_walk and d > 605 then
		state.wall_turn = nil
		return "skip"
	end

	local kite_on = ui.hitrun:Get() and ui.kiting:Get()
	local atk_r = (NPC.GetAttackRange(me) or 600) + (NPC.GetAttackRangeBonus(me) or 0)
	local keep_r = kite_on and math.min(atk_r - 25, atk_r * (ui.keep_distance:Get() / 100)) or 0
	local app_start = kite_on and 595 or 535
	local app_max = mw_lim
	local app_dist = kite_on and math.max(380, math.min(550, keep_r)) or 420

	if not no_walk and ((wt.mode ~= "turn" and d > app_start) or d > app_max) then
		wt.mode = "approach"
		wt.turn_started_at = nil
		wt.side = nil
		wt.held = false
		if not prealign and not is_slot then
			if not wt.approach_started_at then wt.approach_started_at = now end
			if (now - wt.approach_started_at) >= 1.25 and d > app_start + 30 then
				state.wall_turn = nil
				return "skip"
			end
		end
		if not no_walk and not (tr and tr.dormant and not ui.fog_chase:Get()) and now - state.last_move_at >= 0.18 and H.queue_len() < 2 then
			local move_pt = nil
			if kite_on and app_dist > 220 and d > 1 then
				move_pt = H.clamp_traversable(pt, Vector(pt.x - ux * app_dist, pt.y - uy * app_dist, pt.z))
			elseif ax then
				local px, py = -ay, ax
				local c1 = H.clamp_traversable(pt, Vector(pt.x + px * 200, pt.y + py * 200, pt.z))
				local c2 = H.clamp_traversable(pt, Vector(pt.x - px * 200, pt.y - py * 200, pt.z))
				move_pt = H.dist2d(mp, c1) <= H.dist2d(mp, c2) and c1 or c2
			elseif d > 1 then
				move_pt = H.clamp_traversable(pt, Vector(pt.x - ux * app_dist, pt.y - uy * app_dist, pt.z))
			else
				move_pt = pt
			end
			NPC.MoveTo(me, move_pt, false, false, false, false, "ivp_wall", false)
			state.last_move_at = now
			state.last_move_pos = H.copy_vec(move_pt)
		end
		return "wait"
	end

	if d < 102 or (wt.mode == "stepout" and d < 130) then
		wt.mode = "stepout"
		wt.turn_started_at = nil
		wt.approach_started_at = nil
		wt.side = nil
		wt.held = false
		if no_walk and not prealign then
			state.wall_turn = nil
			return "cast"
		end
		if not wt.stand or H.dist2d(pt, wt.stand) < 135 then
			local s_pt = nil
			if ax then
				local px, py = -ay, ax
				local p1 = Vector(pt.x + px * 160, pt.y + py * 160, pt.z)
				local p2 = Vector(pt.x - px * 160, pt.y - py * 160, pt.z)
				local t1 = (not GridNav or not GridNav.IsTraversable or GridNav.IsTraversable(p1))
				local t2 = (not GridNav or not GridNav.IsTraversable or GridNav.IsTraversable(p2))
				if t1 and t2 then
					s_pt = H.dist2d(mp, p1) <= H.dist2d(mp, p2) and p1 or p2
				elseif t1 then
					s_pt = p1
				elseif t2 then
					s_pt = p2
				end
			end
			if not s_pt then
				local bx, by = ux, uy
				if d <= 0.1 then
					local cfx, cfy = H.hero_forward_2d(me)
					bx, by = cfx or 1, cfy or 0
				end
				s_pt = H.clamp_traversable(pt, Vector(pt.x - bx * 160, pt.y - by * 160, pt.z))
			end
			wt.stand = s_pt
		end
		if not no_walk and wt.stand and now - state.last_move_at >= 0.16 and H.queue_len() < 2 then
			NPC.MoveTo(me, wt.stand, false, false, false, false, "ivp_wall", false)
			state.last_move_at = now
			state.last_move_pos = wt.stand
		end
		return "wait"
	end

	wt.mode = "turn"
	wt.approach_started_at = nil
	if not prealign and not wt.turn_started_at then
		wt.turn_started_at = now
	end
	local fx, fy, chosen_side = H.compute_ice_wall_dir(me, target, pt, wt.side, now)
	if chosen_side and chosen_side ~= 0 then
		if not wt.side or (wt.side == 3 and chosen_side ~= 3) then
			wt.side = chosen_side
		end
	end
	if fx and wt.locked_fx and wt.locked_fy and now < (wt.lock_until or 0) then
		if (fx * wt.locked_fx + fy * wt.locked_fy) >= 0.78 then
			fx, fy = wt.locked_fx, wt.locked_fy
		end
	elseif fx then
		wt.locked_fx = fx
		wt.locked_fy = fy
		wt.lock_until = now + 0.22
	end
	local cfx, cfy = H.hero_forward_2d(me)
	local dot = (fx and cfx) and (cfx * fx + cfy * fy) or 0
	local pf_now, pr_now = H.ice_wall_proj(me, pt_cast)
	if not prealign then
		local turn_elapsed = wt.turn_started_at and (now - wt.turn_started_at) or 0
		local pf_min = (d > 460) and 145 or 105
		if pf_now and pf_now >= pf_min and pf_now <= 250 and pr_now <= 585 then
			if (not NPC.IsTurning(me)) or (pf_now >= math.max(115, pf_min) and pf_now <= 240) or dot >= 0.95 then
				state.wall_turn = nil
				return "cast"
			end
		end
		if turn_elapsed >= 0.28 and H.ice_wall_hits_point(me, pt_cast, false) then
			state.wall_turn = nil
			return "cast"
		end
		if turn_elapsed >= (is_slot and 0.80 or 0.45) then
			if H.ice_wall_hits_point(me, pt_cast, true) then
				state.wall_turn = nil
				return "cast"
			end
			if is_slot and d <= 605 then
				wt.turn_started_at = now
			else
				state.wall_turn = nil
				return "skip"
			end
		end
	elseif H.ice_wall_hits_point(me, pt_cast, false) and (not fx or dot >= 0.95) then
		if NPC.IsRunning(me) and not wt.held and H.queue_len() < 2 then
			local player = Players.GetLocal()
			if player then
				Player.HoldPosition(player, me, false, false, false, "ivp_wall")
				wt.held = true
			end
		end
		return "wait"
	end
	if fx then
		wt.held = false
		H.turn_hero_to(me, fx, fy, now, "ivp_turn", 65)
	end
	return "wait"
end

function H.should_skip_ss_after_tornado_miss(target, tr, now)
	local miss = state.tornado_missed
	if not miss or miss.target ~= target or now >= (miss.until_at or 0) or not tr then
		return false
	end
	local controlled = math.max((tr.cc_end or 0) - now, (tr.disable_end or 0) - now, (tr.hard_lock_end or 0) - now) > 0.50
	if controlled or tr.ice_walled or tr.cold_snapped or (tr.ms or 320) < 275 then
		return false
	end
	local _, _, vlen = H.norm2d(tr.vx, tr.vy)
	return vlen >= 45 or (not tr.dormant and Entity.IsNPC(target) and NPC.IsRunning(target))
end

function H.sun_strike_aim(me, target, tr, now)
	local tp = H.target_pos(target, tr)
	if not tp then return nil end
	if not tr or tr.cyclone_end > now or tr.invuln then
		return tp
	end
	if state.tornado_flight and state.tornado_flight.target == target and state.tornado_flight.hit_at > now then
		local fl_t = math.max(0, state.tornado_flight.hit_at - now)
		return H.predict_enemy_pos(target, fl_t, now) or tp
	end
	local lat = NetChannel.GetAvgLatency()
	local ss_t = H.action_delay(me, "sun_strike", 0) + lat + H.get_cmd_delay() * 0.65
	local sw = state.active_scepter_wall
	local sw_phase = H.scepter_wall_state(me, target, tr, now)
	local sw_forming = (sw_phase == "forming") and sw ~= nil
	local ab = state.active_blast
	if ab and ab.target == target and now < ab.end_at then
		local elapsed = math.max(0, now - ab.hit_at)
		local u = H.clamp(elapsed / math.max(0.1, ab.kb_dur), 0, 1)
		local rem_kb = (195 * ab.kb_dur) * (1 - u) * (1 - u)
		local out = Vector(tp.x + ab.dir_x * rem_kb, tp.y + ab.dir_y * rem_kb, tp.z)
		local post_t = math.max(0, ss_t - math.max(0, ab.end_at - now))
		local _, _, vlen = H.norm2d(tr.vx, tr.vy)
		local moving = vlen >= 35 or (not tr.dormant and Entity.IsNPC(target) and NPC.IsRunning(target))
		if moving and post_t > 0.05 and not tr.ice_walled then
			local fx, fy = nil, nil
			if not tr.dormant then
				fx, fy = H.hero_forward_2d(target)
			end
			local dx, dy = (fx and fy) and fx or ab.dir_x, (fx and fy) and fy or ab.dir_y
			local step = math.min(140, 0.28 * post_t * (tr.ms or 310))
			out = Vector(out.x + dx * step, out.y + dy * step, out.z)
		end
		return H.clamp_traversable(tp, out)
	end
	if tr.rooted and (tr.disable_end or 0) >= now + 0.80 then
		return tp
	end
	if tr.ice_walled and (tr.disable_end or 0) <= now then
		local vx, vy, vlen = H.norm2d(tr.vx, tr.vy)
		if vlen < 20 and not tr.dormant and NPC.IsRunning(target) then
			local fx, fy = H.hero_forward_2d(target)
			if fx then
				vx, vy, vlen = fx, fy, tr.ms or 140
			end
		end
		if vlen < 20 then return tp end
		local spd = H.clamp(tr.ms or vlen, 75, 220)
		local eff_t = ss_t * (tr.cold_snapped and 0.68 or 0.90)
		return H.clamp_traversable(tp, Vector(tp.x + vx * spd * eff_t, tp.y + vy * spd * eff_t, tp.z))
	end
	local dis_rem = math.max(0, (tr.disable_end or 0) - now)
	local hard_rem = math.max(0, (tr.hard_lock_end or 0) - now)
	local non_cs_rem = math.max(0, (tr.non_cs_cc_end or 0) - now)
	if tr.cold_snapped and hard_rem <= 0 and non_cs_rem <= 0.05 and dis_rem <= 0.55 then
		local vx, vy, vlen = H.norm2d(tr.vx, tr.vy)
		local tfx, tfy = nil, nil
		if not tr.dormant and Entity.IsNPC(target) then
			tfx, tfy = H.hero_forward_2d(target)
		end
		local recent_move = (tr.last_move_spd or 0) >= 45 and (now - (tr.last_move_at or 0)) <= 0.85
		local spd = vlen
		if vlen < 25 or (dis_rem > 0.02 and recent_move and vlen < (tr.last_move_spd or 0) * 0.65) then
			if recent_move then
				vx, vy = H.norm2d(tr.last_move_vx, tr.last_move_vy)
				if tfx and tfy and (vx * tfx + vy * tfy) > 0.35 then
					vx, vy = H.norm2d(vx * 0.45 + tfx * 0.55, vy * 0.45 + tfy * 0.55)
				end
				vlen = tr.last_move_spd
				spd = math.min(tr.last_move_spd, (tr.ms and tr.ms > 40) and tr.ms or tr.last_move_spd)
			elseif tfx and tfy and NPC.IsRunning(target) then
				vx, vy, vlen = tfx, tfy, (tr.ms and tr.ms > 40) and tr.ms or 240
				spd = vlen
			end
		else
			spd = math.min(vlen, (tr.ms and tr.ms > 40) and tr.ms or vlen)
			if tfx and tfy and (NPC.IsTurning(target) or (vx * tfx + vy * tfy) < 0.72) then
				vx, vy = H.norm2d(vx * 0.45 + tfx * 0.55, vy * 0.45 + tfy * 0.55)
			end
		end
		if vlen < 25 then return tp end
		local mp_s = Entity.GetAbsOrigin(me)
		local d_me = mp_s and H.dist2d(mp_s, tp) or 9999
		local atk_r = (NPC.GetAttackRange(me) or 600) + (NPC.GetAttackRangeBonus(me) or 0)
		local lead_dist
		if sw_forming then
			local erupt_rem = math.max(0, sw.erupt_at - now)
			local pre_t = math.max(0, math.min(ss_t, erupt_rem) - dis_rem)
			local atk_fac = (d_me <= atk_r + 120) and 0.85 or 0.94
			local post_t = math.max(0, ss_t - erupt_rem - 0.40)
			lead_dist = spd * pre_t * atk_fac + math.min(spd, 145) * post_t
		elseif state.active_meteor and now < state.active_meteor.end_at and H.dist2d(tp, state.active_meteor.pos) <= 520 then
			lead_dist = spd * math.max(0, ss_t - dis_rem) * 0.55
		elseif d_me <= atk_r + 120 then
			lead_dist = spd * math.max(0, ss_t - dis_rem - 0.35) * 0.88
		else
			lead_dist = spd * math.max(0, ss_t - dis_rem) * 0.90
		end
		return H.clamp_traversable(tp, Vector(tp.x + vx * lead_dist, tp.y + vy * lead_dist, tp.z))
	end
	if tr.is_hex or (tr.disable_end or 0) > now then
		return H.clamp_traversable(tp, H.predict_enemy_pos(target, ss_t, now) or tp)
	end
	local vx, vy, vlen = H.norm2d(tr.vx, tr.vy)
	local tfx, tfy = nil, nil
	local turning = false
	if not tr.dormant and Entity.IsNPC(target) then
		tfx, tfy = H.hero_forward_2d(target)
		turning = NPC.IsTurning(target) == true
	end
	if tr.ms and tr.ms > 30 and tr.ms <= 285 then
		if vlen < 20 and not tr.dormant and Entity.IsNPC(target) and NPC.IsRunning(target) and tfx then
			vx, vy, vlen = tfx, tfy, tr.ms
		end
		if vlen < 20 then return tp end
		local dot_s = tfx and (vx * tfx + vy * tfy) or 1.0
		local bx, by = vx, vy
		if (turning or dot_s < 0.72) and tfx then
			bx, by = H.norm2d(vx * 0.55 + tfx * 0.45, vy * 0.55 + tfy * 0.45)
		end
		local spd_s = math.min(vlen, tr.ms)
		local eff_t = ss_t * ((turning or dot_s < 0.72) and 0.62 or 0.94)
		return H.clamp_traversable(tp, Vector(tp.x + bx * spd_s * eff_t, tp.y + by * spd_s * eff_t, tp.z))
	end
	if vlen < 25 then return tp end
	local dot = tfx and (vx * tfx + vy * tfy) or 1.0
	if sw_forming then
		local bx, by = vx, vy
		local turn_fac = 1.0
		if turning or dot < 0.72 then
			bx, by = H.norm2d(vx * 0.5 + (tfx or vx) * 0.5, vy * 0.5 + (tfy or vy) * 0.5)
			turn_fac = 0.72
		end
		local spd_r = math.min(vlen, (tr.ms and tr.ms > 40) and tr.ms or vlen)
		local pre_t = math.min(ss_t, math.max(0, sw.erupt_at - now))
		local post_t = math.max(0, ss_t - pre_t)
		local lead = (spd_r * pre_t * 0.92 + math.min(spd_r, 165) * post_t) * turn_fac
		return H.clamp_traversable(tp, Vector(tp.x + bx * lead, tp.y + by * lead, tp.z))
	end
	if turning or dot < 0.72 then
		local bx, by = H.norm2d(vx * 0.5 + (tfx or vx) * 0.5, vy * 0.5 + (tfy or vy) * 0.5)
		local spd = math.min(vlen, (tr.ms and tr.ms > 40) and tr.ms or vlen)
		local lead = spd * ss_t * 0.58
		return H.clamp_traversable(tp, Vector(tp.x + bx * lead, tp.y + by * lead, tp.z))
	end
	return H.clamp_traversable(tp, H.predict_enemy_pos(target, ss_t * 0.90, now) or tp)
end

function H.aim_for_action(me, id, target, locked_point, now)
	if not target and locked_point then
		if id == "chaos_meteor" then
			local mp = Entity.GetAbsOrigin(me)
			local nx, ny, d = H.norm2d(locked_point.x - mp.x, locked_point.y - mp.y)
			if d > 160 then
				return Vector(locked_point.x - nx * 135, locked_point.y - ny * 135, locked_point.z), nil
			end
		elseif id == "ice_wall" and H.has_quas_scepter(me) then
			local mp = Entity.GetAbsOrigin(me)
			local nx, ny = H.norm2d(locked_point.x - mp.x, locked_point.y - mp.y)
			return locked_point, {
				start_pos = locked_point,
				end_pos = Vector(locked_point.x + nx * 600, locked_point.y + ny * 600, locked_point.z),
			}
		end
		return locked_point, nil
	end
	if not target then return nil, nil end
	local mp = Entity.GetAbsOrigin(me)
	local tr = state.enemies[target]
	local tp = H.target_pos(target, tr)
	if not tp then return nil, nil end
	local lat = NetChannel.GetAvgLatency()
	if id == "tornado" then
		local p = H.predict_intercept(me, target, 1000, 0.05 + lat, now) or tp
		return H.cluster_aim(me, target, p, 200), nil
	elseif id == "emp" then
		local d = H.action_delay(me, "emp", 0) + lat
		local p = H.predict_enemy_pos(target, d, now) or tp
		return H.cluster_aim(me, target, p, 360), nil
	elseif id == "sun_strike" then
		return H.sun_strike_aim(me, target, tr, now), nil
	elseif id == "chaos_meteor" then
		local d = H.action_delay(me, "chaos_meteor", 0) + lat
		local p = tp
		local ab = state.active_blast
		if tr and (tr.cyclone_end > now or tr.landing_end > now) then
			p = tp
		elseif state.tornado_flight and state.tornado_flight.target == target and state.tornado_flight.hit_at > now then
			p = H.predict_enemy_pos(target, math.max(0, state.tornado_flight.hit_at - now), now) or tp
		elseif ab and ab.target == target and now < ab.end_at then
			local elapsed = math.max(0, now - ab.hit_at)
			local u = H.clamp(elapsed / math.max(0.1, ab.kb_dur), 0, 1)
			local rem_kb = (195 * ab.kb_dur) * (1 - u) * (1 - u)
			p = Vector(tp.x + ab.dir_x * rem_kb, tp.y + ab.dir_y * rem_kb, tp.z)
		else
			local lead_d = d
			if tr and not tr.dormant and Entity.IsNPC(target) and (tr.disable_end or 0) <= now then
				local vx, vy, vlen = H.norm2d(tr.vx, tr.vy)
				local tfx, tfy = H.hero_forward_2d(target)
				local dot_m = (tfx and vlen >= 25) and (vx * tfx + vy * tfy) or 1.0
				if NPC.IsTurning(target) or dot_m < 0.72 then
					lead_d = d * 0.68
				end
			end
			p = H.predict_enemy_pos(target, lead_d, now) or tp
		end
		p = H.cluster_aim(me, target, p, 220)
		local nx, ny, dist = H.norm2d(p.x - mp.x, p.y - mp.y)
		if dist > 165 then
			local pull = math.min(115, dist - 140)
			p = Vector(p.x - nx * pull, p.y - ny * pull, p.z)
		elseif dist < 70 then
			local rx, ry, rl = H.norm2d(tr and tr.vx or 0, tr and tr.vy or 0)
			if rl < 20 then rx, ry = H.hero_forward_2d(target) end
			if not rx then rx, ry = H.hero_forward_2d(me) end
			rx, ry = rx or 1, ry or 0
			p = Vector(mp.x + rx * 120, mp.y + ry * 120, p.z)
		end
		return p, nil
	elseif id == "deafening_blast" then
		local p = H.predict_intercept(me, target, 1100, 0.05 + lat, now) or tp
		return H.cluster_aim(me, target, p, 210), nil
	elseif id == "ice_wall" then
		if H.has_quas_scepter(me) then
			local hfx, hfy = nil, nil
			if (not tr or not tr.dormant) and Entity.IsNPC(target) then
				hfx, hfy = H.hero_forward_2d(target)
			end
			local long_lock = tr and ((tr.cyclone_end or 0) > now or tr.invuln or (tr.non_cs_cc_end or 0) > now + 1.15 or tr.rooted)
			local nx, ny, v, eff_spd, moving_intent = 0, 0, 0, 0, false
			if tr and not tr.dormant and not tr.invuln and (tr.cyclone_end or 0) <= now then
				nx, ny, v = H.norm2d(tr.vx, tr.vy)
				if v >= 25 then
					if hfx and hfy then
						local dot_f = nx * hfx + ny * hfy
						if NPC.IsTurning(target) or dot_f < 0.78 then
							nx, ny = H.norm2d(nx * 0.25 + hfx * 0.75, ny * 0.25 + hfy * 0.75)
						end
					end
					eff_spd = (tr.ms and tr.ms > 40) and math.min(tr.ms, math.max(v, tr.ms * 0.85)) or v
					moving_intent = not long_lock
				end
			end
			if v < 25 and tr and not tr.invuln and (tr.cyclone_end or 0) <= now and (tr.last_move_spd or 0) >= 45 and (now - (tr.last_move_at or 0)) <= 0.85 then
				nx, ny, v = H.norm2d(tr.last_move_vx, tr.last_move_vy)
				if hfx and hfy then
					if (nx * hfx + ny * hfy) > 0.35 then
						nx, ny = H.norm2d(nx * 0.45 + hfx * 0.55, ny * 0.45 + hfy * 0.55)
					else
						nx, ny = hfx, hfy
					end
				end
				eff_spd = math.min(tr.last_move_spd, (tr.ms and tr.ms > 40) and tr.ms or tr.last_move_spd)
				moving_intent = not long_lock
			end
			if v < 25 and hfx and hfy and (NPC.IsRunning(target) or NPC.IsTurning(target)) then
				nx, ny, v = hfx, hfy, (tr and tr.ms and tr.ms > 40) and tr.ms or 280
				eff_spd = v
				moving_intent = not long_lock
			end
			if v < 25 then
				local best2_pos, best2_d = nil, 900
				for h, htr in pairs(state.enemies) do
					if h ~= target and Entity.IsHero(h) and not NPC.IsIllusion(h) and H.is_target_fog_valid(h, me, now) then
						local hp = H.target_pos(h, htr)
						if hp then
							local d2 = H.dist2d(tp, hp)
							if d2 > 40 and d2 < best2_d then
								best2_d = d2
								best2_pos = hp
							end
						end
					end
				end
				if best2_pos then
					nx, ny, v = H.norm2d(best2_pos.x - tp.x, best2_pos.y - tp.y)
				end
			end
			if v < 25 then
				if hfx and hfy and tr and (tr.cold_snapped or tr.stunned) then
					nx, ny = hfx, hfy
				else
					nx, ny = H.norm2d(tp.x - mp.x, tp.y - mp.y)
				end
			end
			local fwd = 0
			if moving_intent and eff_spd >= 45 then
				local dis_rem = math.max(0, math.min(0.45, (tr and tr.disable_end or 0) - now))
				local form_move_t = math.max(0.40, 1.30 + lat - dis_rem)
				if tr and tr.cold_snapped then
					form_move_t = form_move_t * 0.88
				end
				fwd = H.clamp(eff_spd * (form_move_t + 0.25), 140, 520)
			end
			local sp_want = Vector(tp.x + nx * fwd, tp.y + ny * fwd, tp.z)
			local iw_ent = NPC.GetAbility(me, K.SPELLS.ice_wall.ability)
			local vr = H.spell_cast_range(me, iw_ent, K.SPELLS.ice_wall, "ice_wall")
			local sp = sp_want
			if vr > 100 then
				local max_r = vr - 20
				if H.dist2d(mp, sp_want) > max_r then
					local d_tp = H.dist2d(mp, tp)
					if d_tp <= max_r then
						local ox, oy = tp.x - mp.x, tp.y - mp.y
						local b = ox * nx + oy * ny
						local c = ox * ox + oy * oy - max_r * max_r
						local t_max = -b + math.sqrt(math.max(0, b * b - c))
						local t_use = H.clamp(fwd, 0, t_max)
						sp = Vector(tp.x + nx * t_use, tp.y + ny * t_use, tp.z)
					elseif ui.move_style:Get() == 2 and d_tp <= vr + 120 then
						local sx, sy = H.norm2d(tp.x - mp.x, tp.y - mp.y)
						sp = Vector(mp.x + sx * (vr - 25), mp.y + sy * (vr - 25), tp.z)
					else
						sp = H.copy_vec(tp)
					end
				end
			end
			return sp, {
				start_pos = sp,
				end_pos = Vector(sp.x + nx * 600, sp.y + ny * 600, tp.z),
			}
		end
		local iw_t = H.ice_wall_cast_lead(me)
		if tr and not tr.dormant and not tr.invuln and (tr.cyclone_end or 0) <= now and (tr.disable_end or 0) <= now + 0.15 then
			local _, _, vlen = H.norm2d(tr.vx, tr.vy)
			if vlen > 45 then
				iw_t = iw_t + 0.12
			end
		end
		local p = H.predict_enemy_pos(target, iw_t, now) or tp
		if state.active_blast and state.active_blast.target == target and now < state.active_blast.end_at then
			local ab = state.active_blast
			local rem_kb = math.min(0.18, ab.end_at - now)
			local off = math.min(45, 140 * rem_kb)
			p = Vector(p.x + ab.dir_x * off, p.y + ab.dir_y * off, p.z)
		end
		return p, nil
	elseif id == "gleipnir" or id == "meteor_hammer" or id == "starforge" then
		return H.predict_enemy_pos(target, id == "gleipnir" and (0.20 + lat) or 1.8, now) or tp, nil
	elseif id == "fallen_sky" then
		return H.predict_enemy_pos(target, 1.0 + lat, now) or tp, nil
	elseif id == "heavy_blade" then
		return H.predict_enemy_pos(target, 0.15 + lat, now) or tp, nil
	elseif id == "blink" then
		local nx, ny, dist = H.norm2d(tp.x - mp.x, tp.y - mp.y)
		local b_ent = select(1, H.get_action_entity(me, "blink"))
		local raw_r = b_ent and Ability.GetCastRange(b_ent) or 0
		local max_jump = math.min(1180, raw_r > 200 and (raw_r - 20) or 1180)
		local off = H.clamp(ui.blink_safe_dist:Get(), 0, 350)
		local want_jump = math.max(0, dist - off)
		if want_jump > max_jump then
			want_jump = max_jump
		end
		if want_jump < 55 then
			return nil, nil
		end
		return H.clamp_traversable(tp, Vector(mp.x + nx * want_jump, mp.y + ny * want_jump, tp.z)), nil
	end
	return tp, nil
end

function H.is_blink_ready(me)
	if not ui.items_enable:Get() or ui.blink_mode:Get() == 0 then return false, nil end
	if NPC.HasState(me, Enum.ModifierState.MODIFIER_STATE_ROOTED) then return false, nil end
	local ok, ent = H.can_cast_action(me, "blink", false)
	return ok == true, ent
end

function H.select_target(me)
	local now = GameRules.GetGameTime()
	local my_pos = Entity.GetAbsOrigin(me)
	local rad = ui.target_radius:Get()
	local eff_rad = rad
	if H.is_blink_ready(me) then
		eff_rad = math.max(rad, 1600)
	end
	local lv_t = state.orb_lv or H.orb_levels(me)
	if H.recipe_learned(K.SPELLS.tornado.recipe, lv_t) then
		local t_ab = NPC.GetAbility(me, K.SPELLS.tornado.ability)
		if t_ab and Ability.GetCooldown(t_ab) <= 0.15 then
			eff_rad = math.max(eff_rad, 1500)
		end
	end
	if ui.target_style:Get() == 0 and state.locked_target and state.enemies[state.locked_target] and H.is_target_fog_valid(state.locked_target, me, now) then
		local lpos = H.target_pos(state.locked_target, state.enemies[state.locked_target])
		if lpos and H.dist2d(my_pos, lpos) <= eff_rad + 350 then
			return state.locked_target
		end
	end
	local cpos = Input.GetWorldCursorPos()
	local best, best_score = nil, math.huge
	for h, htr in pairs(state.enemies) do
		if H.is_target_fog_valid(h, me, now) then
			local hp = H.target_pos(h, htr)
			if hp then
				local d_hero = H.dist2d(my_pos, hp)
				if d_hero <= eff_rad then
					local score = (ui.target_unsafe:Get() or not cpos) and d_hero or H.dist2d(cpos, hp)
					if not NPC.IsIllusion(h) then score = score * 0.85 end
					if htr.dormant then score = score + 220 end
					if score < best_score then
						best_score = score
						best = h
					end
				end
			end
		end
	end
	state.locked_target = best
	return best
end

function H.is_linken_breaker_enabled(id)
	if id == "cold_snap" then
		return ui.linkens:Get("Cold Snap")
	end
	local d = K.ITEMS[id]
	if d then return ui.linkens:Get(d.menu) end
	return false
end

function H.pick_linken_breaker(me, target)
	local mp = Entity.GetAbsOrigin(me)
	local tp = Entity.GetAbsOrigin(target)
	local dist = H.dist2d(mp, tp)
	for _, menu_name in ipairs(ui.linkens:ListEnabled()) do
		if menu_name == "Cold Snap" then
			local ok, ent, def = H.can_cast_action(me, "cold_snap", true)
			if ok and ent then
				local inv = H.is_invoked(me, def.ability)
				local inv_ab = NPC.GetAbility(me, "invoker_invoke")
				if (inv or (inv_ab and Ability.GetCooldown(inv_ab) <= 0.05)) and dist <= H.spell_cast_range(me, ent, def, "cold_snap") + 40 then
					return "cold_snap"
				end
			end
		elseif ui.items_enable:Get() then
			local id, def = H.find_item_by_menu(menu_name)
			if id and def then
				local ok, ent = H.can_cast_action(me, id, false)
				if ok and ent then
					local r = H.spell_cast_range(me, ent, def, id)
					if dist <= r + 40 then
						return id
					end
				end
			end
		end
	end
	return nil
end

function H.is_protected_from_linken(id)
	return id == "hex" or id == "bloodthorn" or id == "orchid" or id == "nullifier"
		or id == "ethereal" or id == "dagon" or id == "eul" or id == "wind_waker"
		or id == "abyssal" or id == "skypiercer"
end

function H.hammer_total_delay(me, id)
	local ent = select(1, H.get_action_entity(me, id))
	if ent then
		local ch = Ability.GetLevelSpecialValueFor(ent, "max_duration") or 0
		if ch <= 0 then
			ch = Ability.GetLevelSpecialValueFor(ent, "channel_time") or 0
		end
		local lt = Ability.GetLevelSpecialValueFor(ent, "land_time") or 0
		if ch > 0.5 and lt > 0.05 and (ch + lt) >= 1.2 and (ch + lt) <= 4.0 then
			return ch + lt
		end
	end
	return 2.50
end

function H.cyclone_wait_seconds(me, target, id, dist, now)
	local tr = target and state.enemies[target] or nil
	local lat = NetChannel.GetAvgLatency()
	local one_way = H.clamp(lat * 0.5, 0.01, 0.08)
	local off = ui.timing_offset:Get() / 1000
	local margin = H.cyclone_cmd_margin()
	local lift_end = 0
	if tr and tr.cyclone_end > now then
		lift_end = tr.cyclone_end
	elseif tr and tr.landing_end > now and (tr.invuln or tr.out_of_game) then
		lift_end = tr.landing_end
	elseif state.tornado_flight and state.tornado_flight.target == target and state.tornado_flight.expire_at > now then
		local flight_rem = math.max(0, state.tornado_flight.hit_at - now)
		local lift_dur = H.tornado_lift_duration(me, target)
		if id == "forge_spirit" or id == "alacrity" or (K.ITEMS[id] and K.ITEMS[id].target == "none" and id ~= "meteor_hammer" and id ~= "starforge" and id ~= "shiva") then
			return 0
		end
		local mh_pre = (id == "meteor_hammer" or id == "starforge") and (lift_dur < H.hammer_total_delay(me, id) - 0.12) and (flight_rem <= 0.30) and not (tr and tr.ready_escape)
		local t_now_pos = H.target_pos(target, tr)
		local torn_on_track = t_now_pos and state.tornado_flight.hit_pos and H.dist2d(t_now_pos, state.tornado_flight.hit_pos) <= 170
		local ss_pre = ((id == "sun_strike" or id == "cataclysm") and lift_dur < 1.65 and flight_rem <= 0.16 and torn_on_track)
		if ss_pre or mh_pre then
			lift_end = state.tornado_flight.hit_at + lift_dur
		elseif flight_rem > 0.02 then
			return math.max(0.05, flight_rem)
		else
			return 0.05
		end
	end
	if lift_end <= now then
		if id == "sun_strike" or id == "cataclysm" then
			local sw_phase, sw_rem = H.scepter_wall_state(me, target, tr, now)
			if sw_phase then
				return sw_rem
			end
		end
		if id == "deafening_blast" and state.active_hammer and (not state.active_hammer.target or state.active_hammer.target == target) then
			if now > state.active_hammer.impact_at + 0.12 and not (tr and (tr.stunned or (tr.hard_disable_end or 0) > now)) then
				state.active_hammer = nil
			elseif (state.active_hammer.stun_end or 0) > now then
				local blast_arr = H.blast_travel_time(dist) + one_way + off
				local want_at = (tr and (tr.hard_disable_end or 0) > now) and math.min(state.active_hammer.stun_end, tr.hard_disable_end) or state.active_hammer.stun_end
				if (want_at - now) > blast_arr + 0.06 then
					return (want_at - now) - (blast_arr + 0.06)
				end
			end
		end
		if tr and tr.immune and (tr.bkb_end or 0) > now then
			local brem = tr.bkb_end - now
			if id == "emp" and brem <= 3.15 then
				return math.max(0, brem - (2.90 + lat + margin - 0.04))
			elseif id == "chaos_meteor" and brem <= 2.00 then
				return math.max(0, brem - (1.30 + lat + margin - 0.03))
			elseif id == "deafening_blast" and brem <= 1.80 then
				return math.max(0, brem - (H.blast_travel_time(dist) + lat + margin - 0.02))
			elseif id == "ice_wall" and not H.has_quas_scepter(me) and brem <= 1.60 then
				return math.max(0, brem - (0.38 + math.max(0, margin)))
			elseif id == "tornado" and brem <= 1.80 then
				return math.max(0, brem - (H.action_delay(me, "tornado", dist) + lat + margin - 0.02))
			end
		end
		return 0
	end
	local rem = lift_end - now
	if (K.ITEMS[id] and K.ITEMS[id].target == "enemy") or id == "cold_snap" or id == "alacrity" then
		if tr and (tr.invuln or tr.out_of_game) then
			return math.max(0.05, rem)
		end
		return math.max(0, rem - (0.04 + lat + margin))
	elseif id == "forge_spirit" or (K.ITEMS[id] and K.ITEMS[id].target == "none" and id ~= "meteor_hammer" and id ~= "starforge" and id ~= "shiva") then
		return 0
	elseif id == "meteor_hammer" or id == "starforge" then
		local mh_turn = 0
		local cfx, cfy = H.hero_forward_2d(me)
		local tp_m = H.target_pos(target, tr)
		local mp_m = Entity.GetAbsOrigin(me)
		if cfx and tp_m and mp_m then
			local tx, ty, tl = H.norm2d(tp_m.x - mp_m.x, tp_m.y - mp_m.y)
			if tl > 1 then
				local ang = math.acos(H.clamp(cfx * tx + cfy * ty, -1, 1))
				if ang > 0.18 then
					mh_turn = H.clamp(ang / 10.5, 0, 0.14)
				end
			end
		end
		local mh_lead = H.hammer_total_delay(me, id) - 0.04 + one_way + mh_turn + off
		if rem > mh_lead + 0.02 then
			return rem - mh_lead
		end
		return 0
	elseif id == "fallen_sky" then
		local fs_lead = 1.00 - 0.03 + one_way + off
		if rem > fs_lead + 0.02 then
			return rem - fs_lead
		end
		return 0
	elseif id == "ice_wall" and not H.has_quas_scepter(me) then
		return math.max(0, rem - 1.50)
	elseif id == "ice_wall" and H.has_quas_scepter(me) then
		if tr and (tr.invuln or tr.out_of_game) then
			return math.max(0.05, rem)
		end
		return math.max(0, rem - (0.04 + lat + margin))
	elseif id == "sun_strike" or id == "cataclysm" then
		local ss_lead = math.max(0.05, H.action_delay(me, id, dist) - 0.03 + one_way + off)
		return math.max(0, rem - ss_lead)
	elseif id == "chaos_meteor" then
		local cm_lead = math.max(0.05, H.action_delay(me, id, dist) - 0.02 + one_way + off)
		return math.max(0, rem - cm_lead)
	elseif id == "deafening_blast" then
		if state.active_hammer and (not state.active_hammer.target or state.active_hammer.target == target) and (state.active_hammer.stun_end or 0) > now then
			local blast_arr = H.blast_travel_time(dist) + one_way + off
			local target_hit = state.active_hammer.stun_end - 0.06
			if (target_hit - now) > blast_arr + 0.02 then
				return (target_hit - now) - blast_arr
			end
			return 0
		end
		local blast_lead = math.max(0.04, H.blast_travel_time(dist) - 0.03 + one_way + off)
		return math.max(0, rem - blast_lead)
	end
	local delay = H.action_delay(me, id, dist)
	return math.max(0, rem - (delay + lat + math.max(0, margin)))
end

function H.meteor_blast_wait(me, target, dist, tr, now)
	if tr and ((tr.cyclone_end or 0) > now or (tr.landing_end or 0) > now) then return 0 end
	if not target or not tr then return 0 end
	if not tr.dormant and Entity.IsNPC(target) then
		local hp_pct = Entity.GetHealth(me) / math.max(1, Entity.GetMaxHealth(me))
		if dist <= 280 and (NPC.IsAttacking(target) or hp_pct < 0.65) then
			return 0
		end
		if Entity.GetHealth(target) <= 340 then
			return 0
		end
	end
	local one_way = H.clamp(NetChannel.GetAvgLatency() * 0.5, 0.01, 0.08)
	local off = ui.timing_offset:Get() / 1000
	local blast_arr = H.blast_travel_time(dist) + one_way + off
	local hard_rem = math.max(0, (tr.hard_disable_end or 0) - now)
	if state.active_hammer and (not state.active_hammer.target or state.active_hammer.target == target) and now <= (state.active_hammer.impact_at or 0) + 0.12 then
		hard_rem = math.max(hard_rem, (state.active_hammer.stun_end or 0) - now)
	end
	if (tr.ready_dispel or (tr.ready_escape and not tr.rooted)) and hard_rem < blast_arr + 0.08 then
		return 0
	end
	local wait = 0
	local m = state.active_meteor
	if m and (m.land_at or 0) > now then
		local meteor_rem = m.land_at - now
		if meteor_rem > blast_arr + 0.12 then
			wait = math.max(wait, math.min(0.55, meteor_rem - (blast_arr + 0.12)))
		end
	end
	local ss = state.active_ss
	if ss and (ss.land_at or 0) > now then
		local locked = (tr.cyclone_end or 0) > now or (tr.disable_end or 0) >= (ss.land_at - 0.15)
		if locked then
			local ss_rem = ss.land_at - now
			if ss_rem > blast_arr + 0.04 then
				wait = math.max(wait, math.min(0.45, ss_rem - (blast_arr + 0.04)))
			end
		end
	end
	if hard_rem > 0 and wait > 0 then
		wait = math.min(wait, math.max(0, hard_rem - blast_arr - 0.06))
	end
	return wait
end

function H.try_self_items(me, now)
	if not ui.items_enable:Get() then return false end
	if now - state.last_self_item_at < 0.40 or H.queue_len() >= 3 then return false end
	local mp = Entity.GetAbsOrigin(me)
	local my_team = Entity.GetTeamNum(me)
	local hp_pct = Entity.GetHealth(me) / math.max(1, Entity.GetMaxHealth(me)) * 100
	local nearby = 0
	for _, h in ipairs(Heroes.GetAll()) do
		if h ~= me and Entity.GetTeamNum(h) ~= my_team and H.is_target_eligible(h, me) and H.dist2d(mp, Entity.GetAbsOrigin(h)) <= 850 then
			nearby = nearby + 1
		end
	end
	if nearby == 0 then return false end
	local bkb_hp_thr = ui.bkb_hp:Get()
	for _, menu_name in ipairs(ui.self_items:ListEnabled()) do
		local id = H.find_item_by_menu(menu_name)
		if id then
			local ok = H.can_cast_action(me, id, false)
			if ok then
				local fire = false
				if id == "bkb" then
					fire = (nearby >= ui.bkb_enemies:Get() or hp_pct <= bkb_hp_thr) and not NPC.HasState(me, Enum.ModifierState.MODIFIER_STATE_MAGIC_IMMUNE)
				elseif id == "lotus" then
					fire = not NPC.HasModifier(me, "modifier_item_lotus_orb_active")
				elseif id == "glimmer" or id == "ghost" or id == "bloodstone" then
					fire = hp_pct <= bkb_hp_thr
				elseif id == "blade_mail" or id == "pipe" or id == "crimson" then
					fire = hp_pct <= bkb_hp_thr + 20
				elseif id == "manta" then
					fire = NPC.IsSilenced(me) or NPC.HasState(me, Enum.ModifierState.MODIFIER_STATE_ROOTED) or hp_pct <= bkb_hp_thr
				elseif id == "solar" or id == "mjollnir" then
					fire = true
				end
				if fire and H.cast_order(me, id, me, mp, nil) then
					state.last_order_at = now
					state.last_cast_at = now
					state.last_self_item_at = now
					return true
				end
			end
		end
	end
	return false
end

function H.try_neutral_saves(me, in_combo, now)
	if not ui.neutrals_enable:Get() then return false end
	if now - (state.last_neutral_save_at or 0) < 0.35 or H.queue_len() >= 3 then return false end
	if H.is_hero_channelling(me) or NPC.IsStunned(me) or NPC.HasState(me, Enum.ModifierState.MODIFIER_STATE_MUTED) then return false end
	if not in_combo and NPC.HasState(me, Enum.ModifierState.MODIFIER_STATE_INVISIBLE) then return false end

	local mp = Entity.GetAbsOrigin(me)
	local my_team = Entity.GetTeamNum(me)
	local hp_pct = Entity.GetHealth(me) / math.max(1, Entity.GetMaxHealth(me)) * 100
	local max_mana = NPC.GetMaxMana(me)
	local mana_pct = max_mana > 0 and (NPC.GetMana(me) / max_mana * 100) or 100
	local save_hp = ui.neutral_save_hp:Get()
	local nearby = 0
	local closest_enemy, closest_d = nil, math.huge
	local enemy_attacking_me = false
	for _, h in ipairs(Heroes.GetAll()) do
		if h ~= me and Entity.GetTeamNum(h) ~= my_team and H.is_target_eligible(h, me) then
			local hd = H.dist2d(mp, Entity.GetAbsOrigin(h))
			if hd <= 850 then
				nearby = nearby + 1
				if hd < closest_d then
					closest_d = hd
					closest_enemy = h
				end
				if hd <= 650 and NPC.IsAttacking(h) then
					enemy_attacking_me = true
				end
			end
		end
	end

	for _, menu_name in ipairs(ui.neutral_def:ListEnabled()) do
		local id = H.find_item_by_menu(menu_name)
		if id then
			local ok = H.can_cast_action(me, id, false)
			if ok then
				local fire = false
				local tgt = me
				local pos = mp
				if id == "minotaur_horn" then
					fire = nearby > 0 and (nearby >= ui.bkb_enemies:Get() or hp_pct <= save_hp) and not NPC.HasState(me, Enum.ModifierState.MODIFIER_STATE_MAGIC_IMMUNE)
				elseif id == "psychic_headband" then
					if closest_enemy and closest_d <= 340 then
						local ctr = state.enemies[closest_enemy]
						local c_safe = ctr and (not ctr.immune and not ctr.invuln and not ctr.out_of_game and not ctr.lotus and not ctr.linken and not ctr.dormant)
						if c_safe and (hp_pct <= save_hp or (closest_d <= 260 and NPC.IsAttacking(closest_enemy))) then
							fire = true
							tgt = closest_enemy
							pos = Entity.GetAbsOrigin(closest_enemy)
						end
					end
				elseif id == "idol_of_screeauk" then
					fire = nearby > 0 and (hp_pct <= save_hp + 20 or enemy_attacking_me)
				elseif id == "ash_legion_shield" then
					fire = nearby > 0 and hp_pct <= save_hp + 25
				elseif id == "metamorphic_mandible" then
					fire = nearby > 0 and hp_pct <= save_hp
				elseif id == "seeds_of_serenity" then
					fire = (nearby > 0 and hp_pct <= save_hp + 15) or hp_pct <= math.min(50, save_hp)
					tgt = nil
				elseif id == "polliwog_charm" then
					fire = (nearby > 0 and hp_pct <= save_hp + 20) or hp_pct <= math.min(55, save_hp)
				elseif id == "mana_draught" then
					fire = mana_pct <= 60
				elseif id == "flicker" then
					fire = nearby > 0 and closest_d <= 450 and hp_pct <= save_hp and not NPC.HasState(me, Enum.ModifierState.MODIFIER_STATE_ROOTED)
				end
				if fire and H.cast_order(me, id, tgt, pos, nil) then
					state.last_order_at = now
					state.last_cast_at = now
					state.last_neutral_save_at = now
					return true
				end
			end
		end
	end
	return false
end

function H.should_cast_tornado(me, target, dist, tr, now)
	if not target or not tr then return true end
	if tr.invuln or tr.out_of_game then return false end
	local cc_rem = math.max(0, (tr.non_cs_cc_end or 0) - now)
	local cyclone_rem = math.max(0, (tr.cyclone_end or 0) - now)
	local landing_rem = math.max(0, (tr.landing_end or 0) - now)
	if cyclone_rem > 0.05 or landing_rem > 0.05 then return false end
	if tr.channel_tp or tr.channel_spell then
		if cc_rem > 0.25 then return false end
		return true
	end
	if state.combo_did_cast and now < (state.no_tornado_until or 0) then return false end
	if cc_rem > 0.25 or tr.taunted or (tr.hard_lock_end or 0) > now + 0.15 then return false end
	if (tr.rooted or tr.is_hex or tr.nightmared or tr.frozen or tr.taunted or (tr.stunned and cc_rem > 0.18)) and cc_rem > 0.18 then
		return false
	end
	local tp = H.target_pos(target, tr)
	if not tp then return true end
	if state.active_meteor and now < state.active_meteor.end_at and H.dist2d(tp, state.active_meteor.pos) <= 1150 then
		return false
	end
	if state.active_ss and now < state.active_ss.end_at and (state.active_ss.target == target or H.dist2d(tp, state.active_ss.pos) <= 650) then
		return false
	end
	if state.active_emp and now < state.active_emp.explode_at and H.dist2d(tp, state.active_emp.pos) <= 680 and (state.active_emp.explode_at - now) <= H.tornado_lift_duration(me, target) + 0.15 then
		return false
	end
	if state.active_blast and now < state.active_blast.end_at + 0.35 and (not state.active_blast.target or state.active_blast.target == target) then
		return false
	end
	if tr.ice_walled or (tr.cold_snapped and dist <= 620 and not tr.ready_escape) then
		return false
	end
	if ui.smart_tornado:Get() then
		local my_team = Entity.GetTeamNum(me)
		local allies_close = 0
		for _, h in ipairs(Heroes.GetAll()) do
			if h ~= me and Entity.GetTeamNum(h) == my_team and Entity.IsAlive(h) and not NPC.IsIllusion(h) then
				local da = H.dist2d(Entity.GetAbsOrigin(h), tp)
				if da <= 360 then
					return false
				end
				if da <= 750 and (NPC.IsAttacking(h) or NPC.IsChannellingAbility(h)) then
					return false
				end
				if da <= 650 then
					allies_close = allies_close + 1
				end
			end
		end
		if allies_close >= 2 then
			return false
		end
	end
	if ui.tornado_escape_check:Get() and (tr.ready_escape or tr.ready_dispel) and not tr.lotus and not tr.linken then
		for _, ctrl_id in ipairs({ "hex", "bloodthorn", "orchid" }) do
			if H.is_hud_item_enabled(ctrl_id, "off") and ui.items_enable:Get() then
				local ok, ent, def = H.can_cast_action(me, ctrl_id, false)
				if ok and ent and dist <= H.spell_cast_range(me, ent, def, ctrl_id) + 50 then
					return false
				end
			end
		end
	end
	return true
end

function H.should_cast_slot_tornado(me, target, dist, tr, now, prev_action, wave_started_at)
	if not target or not tr then return true end
	if tr.invuln or tr.out_of_game then
		H.log("slot tornado skip: invuln/oog")
		return false
	end
	local cyclone_rem = math.max(0, (tr.cyclone_end or 0) - now)
	local landing_rem = math.max(0, (tr.landing_end or 0) - now)
	if cyclone_rem > 0.05 or landing_rem > 0.05 then
		H.log("slot tornado skip: already lifted")
		return false
	end
	if not ui.smart_tornado:Get() then return true end
	if (tr.hard_lock_end or 0) > now + 0.35 then
		H.log("slot tornado skip: hard lock")
		return false
	end
	if prev_action ~= "cold_snap" then
		local cc_rem = math.max(0, (tr.non_cs_cc_end or 0) - now)
		if cc_rem > 0.85 or tr.taunted then
			H.log("slot tornado skip: long cc")
			return false
		end
	end
	local tp = H.target_pos(target, tr)
	if not tp then return true end
	local ws = wave_started_at or 0
	if state.active_meteor and (state.active_meteor.cast_at or 0) >= ws and now < state.active_meteor.end_at and H.dist2d(tp, state.active_meteor.pos) <= 1150 then
		H.log("slot tornado skip: active meteor in wave")
		return false
	end
	if state.active_ss and (state.active_ss.cast_at or 0) >= ws and now < state.active_ss.end_at and (state.active_ss.target == target or H.dist2d(tp, state.active_ss.pos) <= 650) then
		H.log("slot tornado skip: active ss in wave")
		return false
	end
	if state.active_emp and (state.active_emp.cast_at or 0) >= ws and now < state.active_emp.explode_at and H.dist2d(tp, state.active_emp.pos) <= 680 and (state.active_emp.explode_at - now) <= H.tornado_lift_duration(me, target) + 0.15 then
		H.log("slot tornado skip: active emp in wave")
		return false
	end
	return true
end

function H.enemy_has_nearby_save_support(me, target, tp)
	if not tp then return false end
	local my_team = Entity.GetTeamNum(me)
	for _, h in ipairs(Heroes.GetAll()) do
		if h ~= target and Entity.GetTeamNum(h) ~= my_team and Entity.IsAlive(h) and not NPC.IsIllusion(h) and not Entity.IsDormant(h) then
			if H.dist2d(tp, Entity.GetAbsOrigin(h)) <= 1100 and not NPC.IsStunned(h) and not NPC.IsSilenced(h) and not NPC.HasState(h, Enum.ModifierState.MODIFIER_STATE_HEXED) then
				local hn = NPC.GetUnitName(h)
				if hn == "npc_dota_hero_dazzle" or hn == "npc_dota_hero_oracle" or hn == "npc_dota_hero_shadow_demon"
					or hn == "npc_dota_hero_obsidian_destroyer" or hn == "npc_dota_hero_abaddon" or hn == "npc_dota_hero_omniknight"
					or hn == "npc_dota_hero_vengefulspirit" or hn == "npc_dota_hero_tusk" or hn == "npc_dota_hero_pugna"
					or hn == "npc_dota_hero_phoenix" or hn == "npc_dota_hero_wisp" or hn == "npc_dota_hero_ringmaster"
					or hn == "npc_dota_hero_snapfire" or hn == "npc_dota_hero_pudge"
				then
					return true
				end
				for _, sn in ipairs({ "item_glimmer_cape", "item_force_staff", "item_hurricane_pike", "item_lotus_orb", "item_solar_crest", "item_wind_waker", "item_cyclone", "item_pavise", "item_guardian_greaves" }) do
					local it = NPC.GetItem(h, sn, true)
					if it and Ability.GetCooldown(it) <= 0.05 then
						return true
					end
				end
			end
		end
	end
	return false
end

function H.should_open_with_hard_cc_item(me, target, dist, tr, now, slot_opens_tornado)
	if not tr then return true end
	if tr.ready_escape or tr.ready_dispel or tr.channel_tp or tr.channel_spell then
		return true
	end
	local tp = H.target_pos(target, tr)
	if H.enemy_has_nearby_save_support(me, target, tp) then
		return true
	end
	if not tr.dormant and Entity.IsNPC(target) and not NPC.IsRanged(target) and (NPC.GetAttackRange(target) or 150) <= 260 and dist <= 320 then
		return true
	end
	if state.combo_did_cast then
		return true
	end
	if slot_opens_tornado then
		return false
	end
	if H.can_dyn_spell(me, "tornado", target, tr, false, dist) and H.should_cast_tornado(me, target, dist, tr, now) then
		return false
	end
	return true
end

function H.meteor_is_justified(me, target, dist, tr, cyclone_rem, ctrl_rem)
	if not target or not tr then return false end
	if cyclone_rem >= 0.85 and cyclone_rem <= 1.95 then return true end
	if ctrl_rem >= 0.55 or tr.ice_walled then return true end
	if tr.cold_snapped and (tr.ms < 320 or dist <= 520) then return true end
	return tr.ms < 250
end

function H.blast_is_justified(me, target, dist, tr, cyclone_rem, ctrl_rem, target_hp, now)
	if not target or not tr then return false end
	if cyclone_rem > 0.05 and cyclone_rem <= 0.90 then return true end
	if state.active_meteor and now < state.active_meteor.end_at then return true end
	if not tr.dormant and dist <= 300 then
		local hp_pct = Entity.GetHealth(me) / math.max(1, Entity.GetMaxHealth(me))
		if NPC.IsAttacking(target) or hp_pct < 0.65 then
			return true
		end
	end
	if not tr.dormant and dist <= 360 and Entity.IsNPC(target) and not NPC.IsRanged(target) and (NPC.GetAttackRange(target) or 150) <= 260 then
		return true
	end
	if target_hp <= 340 then return true end
	if H.has_quas_scepter(me) and (tr.ice_walled or H.scepter_wall_state(me, target, tr, now) ~= nil) and not tr.rooted and dist > 280 then
		return false
	end
	if tr.ice_walled or tr.cold_snapped or ctrl_rem > 0.25 then
		local meteor_ok = H.dyn_spell_allowed("chaos_meteor") and H.can_cast_action(me, "chaos_meteor", true)
		if not meteor_ok then
			return true
		end
	end
	return false
end

function H.can_dyn_spell(me, sid, target, tr, is_cursor, dist)
	if not H.dyn_spell_allowed(sid) then return false end
	if sid == "ice_wall" and GameRules.GetGameTime() < (state.wall_skip_until or 0) then return false end
	local ok, ent, def = H.can_cast_action(me, sid, true)
	if not ok or not ent then return false end
	local inv = H.is_invoked(me, def.ability)
	local inv_ab = NPC.GetAbility(me, "invoker_invoke")
	if not inv and (not inv_ab or Ability.GetCooldown(inv_ab) > 0.05) then
		return false
	end
	if is_cursor and (def.target == "enemy" or def.target == "self" or sid == "cataclysm") then
		return false
	end
	if target and tr then
		if tr.dormant and def.target == "enemy" then return false end
		if tr.immune then
			local brem = (tr.bkb_end and tr.bkb_end > 0) and (tr.bkb_end - GameRules.GetGameTime()) or 0
			local allow_bkb = (sid == "alacrity" or sid == "forge_spirit" or sid == "sun_strike" or sid == "cataclysm")
				or (brem > 0 and (
					(sid == "emp" and brem <= 3.05)
					or (sid == "chaos_meteor" and brem <= 1.85)
					or (sid == "deafening_blast" and brem <= 1.40)
					or (sid == "tornado" and brem <= 1.40)
					or (sid == "ice_wall" and brem <= 1.20)
				))
			if not allow_bkb then return false end
		end
		if def.target == "enemy" and tr.lotus then return false end
		if sid == "alacrity" and NPC.HasModifier(me, "modifier_invoker_alacrity") then return false end
	end
	if sid == "alacrity" or sid == "forge_spirit" or sid == "sun_strike" or sid == "cataclysm" then
		return true
	end
	local slack = H.is_blink_ready(me) and 1160 or 60
	local eff_r = H.spell_cast_range(me, ent, def, sid)
	if sid == "ice_wall" and not H.has_quas_scepter(me) then
		local has_ranged = H.dyn_spell_allowed("tornado") or H.dyn_spell_allowed("cold_snap") or H.dyn_spell_allowed("emp") or H.dyn_spell_allowed("chaos_meteor") or H.dyn_spell_allowed("deafening_blast")
		eff_r = has_ranged and 565 or 660
	end
	if dist <= eff_r + slack then
		return true
	end
	return false
end

function H.pick_smart_item_internal(me, target, dist, tr, now, explicit_skip, defer_for_tornado)
	if (not ui.items_enable:Get() and not ui.neutrals_enable:Get()) or not target then return nil end
	local invuln = tr and tr.invuln or false
	local oog = tr and tr.out_of_game or false
	local cc_rem = tr and math.max(0, (tr.cc_end or 0) - now) or 0
	local hard_rem = tr and math.max(0, (tr.hard_disable_end or 0) - now) or 0
	local cyclone_rem = tr and math.max(0, (tr.cyclone_end or 0) - now) or 0
	local confirmed_air = (tr and ((tr.cyclone_end or 0) > now or ((tr.landing_end or 0) > now and (tr.invuln or tr.out_of_game)))) or false
	local air_rem = math.max(cyclone_rem, tr and math.max(0, (tr.landing_end or 0) - now) or 0)
	if state.tornado_flight and state.tornado_flight.target == target and state.tornado_flight.hit_at > now then
		local lift_dur = H.tornado_lift_duration(me, target)
		cyclone_rem = math.max(cyclone_rem, (state.tornado_flight.hit_at - now) + lift_dur)
		air_rem = math.max(air_rem, cyclone_rem)
	end
	if state.atos_flight and state.atos_flight.target == target and state.atos_flight.until_at > now then
		cc_rem = math.max(cc_rem, (state.atos_flight.until_at - now) + 1.5)
	end
	local has_breaker = (not tr or not tr.linken) or (H.pick_linken_breaker(me, target) ~= nil)
	if ui.items_enable:Get() then
		for _, menu_name in ipairs(ui.items:ListEnabled()) do
			local id, def = H.find_item_by_menu(menu_name)
			if id and def and H.is_hud_item_enabled(id, "off") and (not explicit_skip or not explicit_skip[id]) and id ~= "refresher" and id ~= "eul" and id ~= "wind_waker" and id ~= "blink" then
				local is_ch_hammer = (id == "meteor_hammer" or id == "starforge")
				if (not invuln and not oog) or is_ch_hammer then
					local ok, ent = H.can_cast_action(me, id, false)
					if ok and ent and (def.pierce or not (tr and tr.immune)) and not (def.target == "enemy" and tr and (tr.lotus or tr.dormant)) then
						local r = H.spell_cast_range(me, ent, def, id)
						if dist <= r + 40 then
							local item_ok = true
							if is_ch_hammer then
								local mh_d = H.hammer_total_delay(me, id)
								local walk_t = math.max(0, dist - (r - 15)) / math.max(200, NPC.GetMoveSpeed(me) or 300)
								local safe_chan = H.count_free_threats_near(me, target, 720) <= 1
								local flight_rem = (state.tornado_flight and state.tornado_flight.target == target and state.tornado_flight.hit_at > now) and (state.tornado_flight.hit_at - now) or nil
								local lift_dur = H.tornado_lift_duration(me, target)
								local pre_torn_ok = (not confirmed_air) and flight_rem ~= nil and flight_rem <= 0.30 and (lift_dur < mh_d - 0.12) and not (tr and tr.ready_escape)
								local ctrl_win = false
								if confirmed_air or pre_torn_ok then
									ctrl_win = (not ui.mhammer_control_only:Get())
										or (air_rem - walk_t >= mh_d - 0.18 and air_rem <= mh_d + 0.65)
								elseif not flight_rem then
									ctrl_win = (not ui.mhammer_control_only:Get())
										or (not invuln and not oog and hard_rem - walk_t >= mh_d - 0.20)
								end
								item_ok = safe_chan and ctrl_win
							elseif id == "hex" or id == "abyssal" then
								if defer_for_tornado and not H.should_open_with_hard_cc_item(me, target, dist, tr, now, true) then
									item_ok = false
								elseif ui.hex_no_overlap:Get() and (hard_rem > 0.35 or air_rem > 0.20 or (cc_rem > 0.35 and not (tr and tr.ready_dispel))) then
									item_ok = false
								end
							elseif id == "atos" or id == "gleipnir" then
								if defer_for_tornado and not (tr and (tr.ready_escape or tr.ready_dispel or tr.channel_tp or tr.channel_spell)) then
									item_ok = false
								elseif cc_rem > 0.35 or air_rem > 0.25 then
									item_ok = false
								else
									if not (tr and (tr.linken or tr.lotus or tr.dormant)) then
										if H.is_hud_item_enabled("hex", "off") or (explicit_skip and explicit_skip.hex) then
											local ok_hx, ent_hx, def_hx = H.can_cast_action(me, "hex", false)
											if ok_hx and ent_hx and def_hx and dist <= H.spell_cast_range(me, ent_hx, def_hx, "hex") + 40 then
												item_ok = false
											end
										end
									end
									if item_ok and tr and tr.ready_dispel and not (not tr.dormant and Entity.IsNPC(target) and NPC.IsSilenced(target)) then
										for _, sil_id in ipairs({ "hex", "bloodthorn", "orchid" }) do
											if H.is_hud_item_enabled(sil_id, "off") then
												local ok_s, ent_s, def_s = H.can_cast_action(me, sil_id, false)
												if ok_s and ent_s and dist <= H.spell_cast_range(me, ent_s, def_s, sil_id) + 40 then
													item_ok = false
													break
												end
											end
										end
									end
								end
							end
							if item_ok and tr and tr.linken and def.target == "enemy" and not has_breaker and H.is_protected_from_linken(id) and not H.is_linken_breaker_enabled(id) then
								item_ok = false
							end
							if item_ok then
								return id
							end
						end
					end
				end
			end
		end
	end
	if ui.neutrals_enable:Get() then
		for _, menu_name in ipairs(ui.neutral_off:ListEnabled()) do
			local id, def = H.find_item_by_menu(menu_name)
			if id and def and (not explicit_skip or not explicit_skip[id]) then
				if id == "fallen_sky" then
					if ((not invuln and not oog) or air_rem > 0.25) and not NPC.HasState(me, Enum.ModifierState.MODIFIER_STATE_ROOTED) then
						local ok, ent = H.can_cast_action(me, id, false)
						if ok and ent and not (tr and tr.immune) then
							local r = H.spell_cast_range(me, ent, def, id)
							if dist <= r + 40 then
								local me_hp = Entity.GetHealth(me) / math.max(1, Entity.GetMaxHealth(me))
								local safe = not (H.count_free_threats_near(me, target, 720) >= 3 and me_hp < 0.60)
								local ctrl_ok = (not ui.fallen_sky_control_only:Get())
									or (air_rem >= 0.45 and air_rem <= 1.25)
									or (not invuln and not oog and (hard_rem >= 0.70 or cc_rem >= 0.70 or (tr and tr.ice_walled)))
								if safe and ctrl_ok then
									return id
								end
							end
						end
					end
				elseif not invuln and not oog then
					local self_buff = (id == "demonicon" or id == "riftshadow_prism" or id == "kobold_cup")
					local ok, ent = H.can_cast_action(me, id, false)
					if ok and ent and (self_buff or not (tr and tr.immune)) and not (def.target == "enemy" and tr and (tr.lotus or tr.dormant)) then
						local r = H.spell_cast_range(me, ent, def, id)
						if dist <= r + 40 then
							local neu_ok = true
							if id == "riftshadow_prism" then
								neu_ok = (Entity.GetHealth(me) / math.max(1, Entity.GetMaxHealth(me))) >= 0.25
							end
							if neu_ok and tr and tr.linken and def.target == "enemy" and not has_breaker and H.is_protected_from_linken(id) and not H.is_linken_breaker_enabled(id) then
								neu_ok = false
							end
							if neu_ok then
								return id
							end
						end
					end
				end
			end
		end
	end
	return nil
end

function H.pick_smart_slot_item(me, target, sl, start_idx, now)
	if not sl or sl.smart_items == false or not target then return nil end
	local skip = {}
	local acts = sl.actions or {}
	local defer_hammer = false
	for i = start_idx, #acts do
		local act_id = acts[i]
		if K.ITEMS[act_id] then
			skip[act_id] = true
			local pair = K.PAIRED_ITEMS and K.PAIRED_ITEMS[act_id]
			if pair and pair.priority then
				for _, p_id in ipairs(pair.priority) do
					skip[p_id] = true
				end
			end
		end
		if act_id == "emp" then
			local ab = K.SPELLS.emp and select(1, H.get_action_entity(me, "emp"))
			if ab and H.can_cast_action(me, "emp", true) then
				local inv = H.is_invoked(me, K.SPELLS.emp.ability)
				local inv_ab = NPC.GetAbility(me, "invoker_invoke")
				if inv or (inv_ab and Ability.GetCooldown(inv_ab) <= 0.05) then
					defer_hammer = true
				end
			end
		end
	end
	if defer_hammer then
		skip.starforge = true
		skip.meteor_hammer = true
	end
	local tr = state.enemies[target]
	local tp = H.target_pos(target, tr)
	if not tp then return nil end
	local dist = H.dist2d(Entity.GetAbsOrigin(me), tp)
	local next_is_tornado = acts[start_idx] == "tornado"
	local defer_for_tornado = false
	if next_is_tornado and H.can_cast_action(me, "tornado", true) and H.should_cast_slot_tornado(me, target, dist, tr, now, acts[start_idx - 1], state.wave and state.wave.started_at or now) then
		defer_for_tornado = true
	end
	local air_rem = tr and math.max(math.max(0, (tr.cyclone_end or 0) - now), math.max(0, (tr.landing_end or 0) - now)) or 0
	if air_rem > 0.05 and air_rem <= 0.55 then
		local cur_act = acts[start_idx]
		local cur_aoe_busy = (cur_act == "sun_strike" or cur_act == "cataclysm" or cur_act == "chaos_meteor" or cur_act == "emp") and H.can_cast_action(me, cur_act, true)
		if not cur_aoe_busy then
			local catch_id = H.pick_air_landing_item(me, target, dist, tr, now, skip)
			if catch_id then return catch_id end
		end
	end
	return H.pick_smart_item_internal(me, target, dist, tr, now, skip, defer_for_tornado)
end

function H.count_alive_enemy_heroes(me, ref_pos)
	local my_team = Entity.GetTeamNum(me)
	local alive_total, near_count = 0, 0
	for _, h in ipairs(Heroes.GetAll()) do
		if h ~= me and Entity.GetTeamNum(h) ~= my_team and Entity.IsAlive(h)
			and not NPC.IsIllusion(h) and not NPC.IsWaitingToSpawn(h)
			and not NPC.IsMeepoClone(h) and not NPC.HasModifier(h, "modifier_arc_warden_tempest_double")
		then
			alive_total = alive_total + 1
			if ref_pos then
				local hp = H.target_pos(h, state.enemies[h]) or (not Entity.IsDormant(h) and Entity.GetAbsOrigin(h) or nil)
				if hp and H.dist2d(ref_pos, hp) <= 1200 then
					near_count = near_count + 1
				end
			end
		end
	end
	return alive_total, near_count
end

function H.should_use_cataclysm(me, target, tr, target_hp, dist, now)
	if not H.has_scepter(me) or not H.dyn_spell_allowed("cataclysm") then return false end
	if not target or not tr then return false end
	local atk_r = (NPC.GetAttackRange(me) or 600) + (NPC.GetAttackRangeBonus(me) or 0)
	if target_hp < 280 and dist <= atk_r + 120 then return false end
	local ref_pos = H.target_pos(target, tr)
	local alive_total, near_count = H.count_alive_enemy_heroes(me, ref_pos)
	local ref_ready = ui.items_enable:Get() and H.is_hud_item_enabled("refresher", "off") and H.can_cast_action(me, "refresher", false)
	if near_count >= 2 then
		return true
	end
	if ref_ready and target_hp >= 1000 then
		return true
	end
	if alive_total >= 4 and target_hp >= 1100 then
		return true
	end
	return target_hp >= 1650
end

function H.dyn_heavy_spell_ready(me, sid)
	if not H.dyn_spell_allowed(sid) then return false end
	local ok, ent, def = H.can_cast_action(me, sid, true)
	if not ok or not ent or not def then return false end
	if H.is_invoked(me, def.ability) then return true end
	local inv_ab = NPC.GetAbility(me, "invoker_invoke")
	return inv_ab ~= nil and Ability.GetCooldown(inv_ab) <= 0.05
end

function H.emp_has_value(me, target, tr, lv, now)
	if lv.W >= 5 or H.has_emp_shard(me) then return true end
	if target and tr and not tr.dormant and Entity.IsNPC(target) then
		if (NPC.GetMana(target) or 0) >= 120 then return true end
	end
	local tp = target and H.target_pos(target, tr)
	if tp then
		local my_team = Entity.GetTeamNum(me)
		for _, h in ipairs(Heroes.GetAll()) do
			if h ~= me and h ~= target and Entity.GetTeamNum(h) ~= my_team and H.is_target_eligible(h, me) and H.dist2d(tp, Entity.GetAbsOrigin(h)) <= 650 then
				if (NPC.GetMana(h) or 0) >= 180 then return true end
			end
		end
	end
	return false
end

function H.pick_air_landing_item(me, target, dist, tr, now, explicit_skip)
	if not ui.items_enable:Get() or not target or not tr or tr.dormant then return nil end
	local hard_rem = math.max(0, (tr.hard_disable_end or 0) - now)
	local has_breaker = (not tr.linken) or (H.pick_linken_breaker(me, target) ~= nil)
	local function item_ready_for_landing(id, def)
		if explicit_skip and explicit_skip[id] then return false end
		if not H.is_hud_item_enabled(id, "off") then return false end
		local ok, ent = H.can_cast_action(me, id, false)
		if not ok or not ent then return false end
		if not (def.pierce or not tr.immune) then return false end
		if def.target == "enemy" and tr.lotus then return false end
		local r = H.spell_cast_range(me, ent, def, id)
		if dist > r + 40 then return false end
		if tr.linken and def.target == "enemy" and not has_breaker and H.is_protected_from_linken(id) and not H.is_linken_breaker_enabled(id) then
			return false
		end
		if (id == "hex" or id == "abyssal") and ui.hex_no_overlap:Get() and hard_rem > 0.35 then
			return false
		end
		return true
	end
	if H.is_hud_item_enabled("hex", "off") and K.ITEMS.hex and item_ready_for_landing("hex", K.ITEMS.hex) then
		return "hex"
	end
	for _, menu_name in ipairs(ui.items:ListEnabled()) do
		local id, def = H.find_item_by_menu(menu_name)
		if id and def and H.is_hud_item_enabled(id, "off") and (id == "hex" or id == "bloodthorn" or id == "orchid" or id == "nullifier" or id == "ethereal" or id == "dagon" or id == "atos" or id == "gleipnir" or id == "abyssal") then
			if item_ready_for_landing(id, def) then
				return id
			end
		end
	end
	return nil
end

function H.assess_dynamic_context(me, target, tr, lv, dist, near_count, cyclone_rem, air_rem, ctrl_rem, now)
	local my_mana = NPC.GetMana(me) or 0
	local visible = target and tr and not tr.dormant and Entity.IsNPC(target)
	local target_eff_hp = 9999
	local mag_mult = 0.75
	if visible then
		local bar = NPC.GetBarriers and NPC.GetBarriers(target) or nil
		local b_all = (bar and bar.all and bar.all.current) or 0
		local b_mag = (bar and bar.magic and bar.magic.current) or 0
		target_eff_hp = Entity.GetHealth(target) + math.max(0, b_all) + math.max(0, b_mag)
		mag_mult = H.clamp(NPC.GetMagicalArmorDamageMultiplier(target) or 0.75, 0.15, 1.5)
	end
	local spell_amp = (NPC.GetModifierProperty(me, Enum.ModifierFunction.MODIFIER_PROPERTY_SPELL_AMPLIFY_PERCENTAGE) or 0)
		+ (NPC.GetModifierPropertyHighest(me, Enum.ModifierFunction.MODIFIER_PROPERTY_SPELL_AMPLIFY_PERCENTAGE_UNIQUE) or 0)
	local amp_m = H.clamp(1 + spell_amp / 100, 0.5, 4.0)
	local qv, wv, ev = lv.Q or 0, lv.W or 0, lv.E or 0
	local mm = mag_mult * amp_m
	local dmg_ss = (ev > 0) and (135 + 40 * H.clamp(ev, 1, 9)) * amp_m or 0
	local dmg_meteor = (ev > 0 and wv > 0) and (150 + 55 * H.clamp(ev, 1, 9) + 35 * H.clamp(wv, 1, 9)) * mm or 0
	local dmg_emp = (wv > 0) and (75 * H.clamp(wv, 1, 9)) * mm or 0
	local dmg_blast = (qv > 0 and wv > 0 and ev > 0) and (60 + 40 * H.clamp(ev, 1, 9)) * mm or 0
	local dmg_torn = (qv > 0 and wv > 0) and (50 + 45 * H.clamp(wv, 1, 9)) * mm or 0
	local dmg_snap = (qv > 0) and (120 + 25 * H.clamp(qv, 1, 9)) * mm or 0
	local short_burst = 2 * (NPC.GetTrueDamage(me) or 65) * 0.72
	if H.dyn_heavy_spell_ready(me, "tornado") then short_burst = short_burst + dmg_torn end
	if H.dyn_heavy_spell_ready(me, "emp") then short_burst = short_burst + dmg_emp end
	if H.dyn_heavy_spell_ready(me, "cold_snap") then short_burst = short_burst + dmg_snap end
	local is_elusive = (tr and (tr.ready_escape or tr.ready_dispel)) == true
	local is_melee_threat = false
	local mana_heavy = false
	if visible then
		local atk_r_t = NPC.GetAttackRange(target) or 150
		if not NPC.IsRanged(target) and atk_r_t <= 260 then
			if (NPC.GetTrueDamage(target) or 0) >= 95 or Entity.GetMaxHealth(target) >= 1300 or is_elusive then
				is_melee_threat = true
			end
		end
		if (NPC.GetMaxMana(target) or 0) >= 900 and (NPC.GetMana(target) or 0) >= 350 then
			mana_heavy = true
		end
	end
	local is_squishy = visible and target_eff_hp <= math.max(540, short_burst * 1.10) and target_eff_hp < 1200 and near_count <= 1
	local is_tanky = visible and (target_eff_hp >= 2100 or (target_eff_hp >= 1500 and target_eff_hp > short_burst * 1.8))
	local meteor_ready = my_mana >= 200 and H.can_dyn_spell(me, "chaos_meteor", target, tr, false, dist)
	local meteor_just = H.meteor_is_justified(me, target, dist, tr, cyclone_rem, ctrl_rem) or air_rem >= 0.25
	local ss_ready = my_mana >= 175 and H.can_dyn_spell(me, "sun_strike", target, tr, false, dist)
	local is_stationary = visible and (not tr.invuln) and (not tr.out_of_game) and (tr.idle_since ~= nil) and ((now - tr.idle_since) >= 0.35)
	local ss_usable = air_rem >= 1.10 or ctrl_rem >= 0.85 or (not ui.smart_dyn_ss:Get()) or (tr and (tr.ice_walled or (tr.cold_snapped and tr.ms < 275) or (is_stationary and not is_elusive) or (tr.ms and tr.ms <= 255 and not tr.ready_escape)))
	local ss_lethal_ready = visible and ss_ready and dmg_ss >= target_eff_hp and ss_usable
	local kite_on = ui.hitrun:Get() and ui.kiting:Get()
	local has_ranged_dyn = H.dyn_spell_allowed("tornado") or H.dyn_spell_allowed("cold_snap") or H.dyn_spell_allowed("emp") or H.dyn_spell_allowed("chaos_meteor") or H.dyn_spell_allowed("deafening_blast")
	return {
		my_mana = my_mana,
		target_eff_hp = target_eff_hp,
		dmg_ss = dmg_ss,
		dmg_meteor = dmg_meteor,
		dmg_emp = dmg_emp,
		dmg_blast = dmg_blast,
		is_melee_threat = is_melee_threat,
		is_elusive = is_elusive,
		mana_heavy = mana_heavy,
		is_squishy = is_squishy,
		is_tanky = is_tanky,
		save_mana_for_meteor = my_mana < 420 and meteor_ready and meteor_just and dmg_meteor >= dmg_emp * 1.35,
		save_mana_for_ss = my_mana < 360 and ss_lethal_ready,
		wall_max_d = (not has_ranged_dyn) and 700 or (kite_on and 605 or (is_melee_threat and 520 or 590)),
		target_silenced = visible and NPC.IsSilenced(target) == true or false,
	}
end

function H.dyn_mana_skip_filler(me, sid, ctx, lv)
	if not ctx or (not ctx.save_mana_for_ss and not ctx.save_mana_for_meteor) then return false end
	if sid ~= "emp" and sid ~= "alacrity" and sid ~= "forge_spirit" and sid ~= "ice_wall" then
		return false
	end
	local def = K.SPELLS[sid]
	local ab = def and NPC.GetAbility(me, def.ability) or nil
	local cost = ab and Ability.GetManaCost(ab) or 0
	if ctx.save_mana_for_ss and (ctx.my_mana - cost) < 175 then
		return true
	end
	if ctx.save_mana_for_meteor and (ctx.my_mana - cost) < 200 then
		if sid == "emp" and ctx.mana_heavy and (lv.W or 0) >= (lv.E or 0) then
			return false
		end
		return true
	end
	return false
end

function H.build_dynamic_action(me, target, is_cursor, now)
	local lv = state.orb_lv or H.orb_levels(me)
	local tr = target and state.enemies[target] or nil
	local invuln = tr and tr.invuln or false
	local oog = tr and tr.out_of_game or false
	local ctrl_rem = tr and math.max(0, (tr.disable_end or 0) - now) or 0
	local hard_rem = tr and math.max(0, (tr.hard_disable_end or 0) - now) or 0
	local cyclone_rem = tr and math.max(0, (tr.cyclone_end or 0) - now) or 0
	local air_rem = math.max(cyclone_rem, tr and math.max(0, (tr.landing_end or 0) - now) or 0)
	if state.tornado_flight and state.tornado_flight.target == target and state.tornado_flight.hit_at > now then
		local lift_dur = H.tornado_lift_duration(me, target)
		cyclone_rem = math.max(cyclone_rem, (state.tornado_flight.hit_at - now) + lift_dur)
		air_rem = math.max(air_rem, cyclone_rem)
	end
	if state.atos_flight and state.atos_flight.target == target and state.atos_flight.until_at > now then
		ctrl_rem = math.max(ctrl_rem, (state.atos_flight.until_at - now) + 1.5)
	end
	local mp = Entity.GetAbsOrigin(me)
	local tp = target and H.target_pos(target, tr) or state.locked_cursor
	local dist = tp and H.dist2d(mp, tp) or 9999
	local target_hp = (target and not (tr and tr.dormant)) and Entity.GetHealth(target) or 9999
	local atk_r = (NPC.GetAttackRange(me) or 600) + (NPC.GetAttackRangeBonus(me) or 0)
	local overkill_low = target and not is_cursor and target_hp < math.min(200, (NPC.GetTrueDamage(me) or 65) * 1.8) and dist <= atk_r - 20
	local want_cata = (not is_cursor) and target and H.should_use_cataclysm(me, target, tr, target_hp, dist, now)
	local ref_pos = target and tp or nil
	local _, near_count = H.count_alive_enemy_heroes(me, ref_pos)
	local inv_ab = NPC.GetAbility(me, "invoker_invoke")
	local inv_cd = inv_ab and Ability.GetCooldown(inv_ab) or 99
	local orb_sum = (lv.Q or 0) + (lv.W or 0) + (lv.E or 0)
	local slow_invoke = (orb_sum < 15) or (inv_cd > 0.35)
	local ctx = (not is_cursor and target and tr) and H.assess_dynamic_context(me, target, tr, lv, dist, near_count, cyclone_rem, air_rem, ctrl_rem, now) or nil
	local is_stationary = (tr ~= nil) and (not tr.dormant) and (not tr.invuln) and (not tr.out_of_game)
		and (tr.idle_since ~= nil) and ((now - tr.idle_since) >= 0.35)
	local target_held_or_still = (tr ~= nil) and (
		tr.ice_walled
		or (tr.cold_snapped and tr.ms < 275)
		or (tr.ms and tr.ms <= 255)
		or is_stationary
		or tr.channel_spell
		or tr.channel_tp
	)
	local sw_phase = (not is_cursor) and H.scepter_wall_state(me, target, tr, now) or nil
	local cata_free_ok = (not is_cursor) and (target ~= nil) and (not sw_phase) and want_cata and not (ctx and ctx.is_squishy)
		and (not ui.smart_dyn_ss:Get() or ctrl_rem >= 1.1 or (target_held_or_still and (is_stationary or not tr.ready_escape)))
	local cata_blocks_ss = cata_free_ok and H.can_dyn_spell(me, "cataclysm", target, tr, false, dist)
	local ss_free_ok = (not is_cursor) and (target ~= nil) and (not sw_phase) and (not cata_blocks_ss) and (not overkill_low)
		and (not H.should_skip_ss_after_tornado_miss(target, tr, now))
		and (not ui.smart_dyn_ss:Get() or ctrl_rem >= 1.1 or (target_held_or_still and (is_stationary or not tr.ready_escape)))

	if not is_cursor and target then
		local defer_dyn_tornado = (not state.combo_did_cast) and H.can_dyn_spell(me, "tornado", target, tr, false, dist) and H.should_cast_tornado(me, target, dist, tr, now)
		local smart_id = H.pick_smart_item_internal(me, target, dist, tr, now, { meteor_hammer = true, starforge = true }, defer_dyn_tornado)
		if smart_id then return smart_id, false end
	end

	if (ui.cast_crafted:Get() or inv_cd > 0.35) and air_rem <= 0.05 and not invuln and not oog then
		local want_long_torn = (not is_cursor) and target and dist > 540
			and H.is_invoked(me, K.SPELLS.tornado.ability)
			and H.can_dyn_spell(me, "tornado", target, tr, false, dist)
			and H.should_cast_tornado(me, target, dist, tr, now)
		if want_long_torn and slow_invoke and (lv.W >= lv.E or dist > 480) then
			return "tornado", false
		end
		if not want_long_torn then
			local crafted_order = { "cold_snap", "chaos_meteor", "deafening_blast", "emp", "ice_wall", "forge_spirit", "alacrity" }
			if inv_cd > 0.35 then
				crafted_order[#crafted_order + 1] = "tornado"
				crafted_order[#crafted_order + 1] = "cataclysm"
				crafted_order[#crafted_order + 1] = "sun_strike"
			end
			for _, sid in ipairs(crafted_order) do
				if H.dyn_spell_allowed(sid) and H.is_invoked(me, K.SPELLS[sid].ability) then
					if H.can_dyn_spell(me, sid, target, tr, is_cursor, dist) then
						if H.dyn_mana_skip_filler(me, sid, ctx, lv) then
						elseif (sid == "forge_spirit" or sid == "alacrity") and target and not is_cursor and inv_cd <= 0.35 and dist > 540 then
						elseif sid == "cold_snap" and tr and tr.cold_snapped then
						elseif sid == "ice_wall" and ((tr and tr.ice_walled) or (not is_cursor and not H.has_quas_scepter(me) and dist > (ctx and ctx.wall_max_d or 440))) then
						elseif sid == "chaos_meteor" and target and not is_cursor and (overkill_low or not H.meteor_is_justified(me, target, dist, tr, cyclone_rem, ctrl_rem)) then
						elseif sid == "deafening_blast" and target and not is_cursor and not H.blast_is_justified(me, target, dist, tr, cyclone_rem, ctrl_rem, target_hp, now) then
						elseif sid == "emp" and target and not is_cursor and (not H.emp_has_value(me, target, tr, lv, now) or (ctrl_rem < 0.70 and not (tr and (tr.ice_walled or tr.cold_snapped or (tr.ms and tr.ms <= 265))))) then
						elseif sid == "tornado" and target and not is_cursor and not H.should_cast_tornado(me, target, dist, tr, now) then
						elseif sid == "cataclysm" and not cata_free_ok then
						elseif sid == "sun_strike" and not ss_free_ok then
						else
							return sid, false
						end
					end
				end
			end
		end
	end

	if air_rem > 0.05 and not is_cursor then
		local ready_hammer, ready_hammer_d, ready_hammer_walk = nil, 2.50, 0
		if ui.items_enable:Get() and H.count_free_threats_near(me, target, 720) <= 1 then
			for _, hid in ipairs({ "starforge", "meteor_hammer" }) do
				if H.is_hud_item_enabled(hid, "off") then
					local ok_h, ent_h, def_h = H.can_cast_action(me, hid, false)
					if ok_h and ent_h then
						local r_h = H.spell_cast_range(me, ent_h, def_h, hid)
						if dist <= r_h + 40 then
							local mh_d = H.hammer_total_delay(me, hid)
							local walk_t = math.max(0, dist - (r_h - 15)) / math.max(200, NPC.GetMoveSpeed(me) or 300)
							if (air_rem - walk_t) >= mh_d - 0.18 and air_rem <= mh_d + 0.90 then
								ready_hammer = hid
								ready_hammer_d = mh_d
								ready_hammer_walk = walk_t
								break
							end
						end
					end
				end
			end
		end
		local emp_skip = (lv.W < 5) and H.dyn_mana_skip_filler(me, "emp", ctx, lv)
		if ready_hammer then
			if not emp_skip and H.can_dyn_spell(me, "emp", target, tr, false, dist)
				and H.is_invoked(me, K.SPELLS.emp.ability)
				and lv.W >= 2
				and H.emp_has_value(me, target, tr, lv, now)
				and (air_rem - ready_hammer_walk) >= ready_hammer_d + 0.25
			then
				return "emp", false
			end
			return ready_hammer, false
		end
		if not emp_skip and H.can_dyn_spell(me, "emp", target, tr, false, dist) and lv.W >= 2 and air_rem >= 0.45 and air_rem <= 3.35 and H.emp_has_value(me, target, tr, lv, now) then
			return "emp", false
		end
		local wall_air_d = (ctx and ctx.is_melee_threat) and 400 or 450
		local ss_air_overkill = ctx and ctx.is_squishy and ctx.target_eff_hp <= 400 and dist <= atk_r + 120
		local cata_air_want = want_cata and not (ctx and ctx.is_squishy) and H.can_dyn_spell(me, "cataclysm", target, tr, false, dist)
		local cyc_seq = { "cataclysm", "sun_strike", "chaos_meteor", "deafening_blast", "ice_wall", "cold_snap", "forge_spirit", "alacrity" }
		for _, sid in ipairs(cyc_seq) do
			if H.can_dyn_spell(me, sid, target, tr, false, dist) and not H.dyn_mana_skip_filler(me, sid, ctx, lv) then
				if sid == "cataclysm" and cata_air_want and air_rem <= 3.10 and air_rem >= 1.10 then
					return sid, false
				elseif sid == "sun_strike" and not cata_air_want and not overkill_low and not ss_air_overkill and air_rem <= 3.10 and air_rem >= 1.10 then
					return sid, false
				elseif sid == "chaos_meteor" and not overkill_low and air_rem <= 1.95 and air_rem >= 0.25 then
					return sid, false
				elseif sid == "ice_wall" and not H.has_quas_scepter(me) and dist <= 650 and air_rem <= 1.55 and not (tr and tr.ice_walled) then
					return sid, false
				elseif sid == "deafening_blast" and air_rem <= 0.60 then
					return sid, false
				elseif sid == "cold_snap" and air_rem <= 0.55 and not (tr and tr.cold_snapped) then
					return sid, false
				elseif (sid == "forge_spirit" or sid == "alacrity") and air_rem > 2.10 and dist <= 620 and not slow_invoke then
					return sid, false
				end
			end
		end
		local aoe_pending = (ready_hammer ~= nil)
			or (not emp_skip and lv.W >= 2 and air_rem > 0.45 and H.can_dyn_spell(me, "emp", target, tr, false, dist) and H.emp_has_value(me, target, tr, lv, now))
			or (cata_air_want and air_rem >= 1.10)
			or (not cata_air_want and not overkill_low and not ss_air_overkill and air_rem >= 1.10 and H.can_dyn_spell(me, "sun_strike", target, tr, false, dist))
			or (not overkill_low and air_rem >= 0.25 and H.can_dyn_spell(me, "chaos_meteor", target, tr, false, dist))
			or (air_rem > 0.60 and H.can_dyn_spell(me, "deafening_blast", target, tr, false, dist))
		if air_rem <= 0.55 or not aoe_pending then
			local catch_id = H.pick_air_landing_item(me, target, dist, tr, now)
			if catch_id then return catch_id, false end
		end
	end

	if invuln or oog then
		return nil, false
	end

	if ctrl_rem > 0.35 and not invuln and not oog and not is_cursor then
		local elusive_root = ctx and ((tr and tr.rooted) and tr.ready_dispel or ((not (tr and tr.rooted)) and ctx.is_elusive)) and hard_rem < 0.85 and not ctx.target_silenced
		local ctrl_seq = { "cataclysm", "sun_strike", "chaos_meteor", "cold_snap", "ice_wall", "deafening_blast", "emp", "forge_spirit", "alacrity" }
		for _, sid in ipairs(ctrl_seq) do
			if H.can_dyn_spell(me, sid, target, tr, false, dist) and not H.dyn_mana_skip_filler(me, sid, ctx, lv) then
				if sid == "cataclysm" and want_cata and not (ctx and ctx.is_squishy) and not elusive_root and ctrl_rem >= 1.15 then
					return sid, false
				elseif sid == "sun_strike" and not cata_blocks_ss and not overkill_low and not elusive_root and (ctrl_rem >= 1.25 or (ctrl_rem >= 0.85 and not (ctx and ctx.is_elusive))) then
					return sid, false
				elseif sid == "ice_wall" and (H.has_quas_scepter(me) or dist <= (ctx and ctx.wall_max_d or 440)) and not (tr and tr.ice_walled) then
					return sid, false
				elseif sid == "chaos_meteor" and not overkill_low and ctrl_rem >= 0.50 then
					return sid, false
				elseif sid == "cold_snap" and not (tr and tr.cold_snapped) then
					return sid, false
				elseif sid == "deafening_blast" and not H.blast_is_justified(me, target, dist, tr, cyclone_rem, ctrl_rem, target_hp, now) then
				elseif sid == "emp" and (ctrl_rem >= 0.70 or (tr and (tr.ice_walled or tr.cold_snapped or (tr.ms and tr.ms <= 265)))) and H.emp_has_value(me, target, tr, lv, now) then
					return sid, false
				elseif sid ~= "sun_strike" and sid ~= "cataclysm" and sid ~= "ice_wall" and sid ~= "chaos_meteor" and sid ~= "emp" then
					return sid, false
				end
			end
		end
		local defer_mh = (want_cata and not (ctx and ctx.is_squishy) and H.dyn_heavy_spell_ready(me, "cataclysm"))
			or (not want_cata and not overkill_low and H.dyn_heavy_spell_ready(me, "sun_strike"))
		if not defer_mh and ui.items_enable:Get() and H.count_free_threats_near(me, target, 720) <= 1 then
			for _, hid in ipairs({ "starforge", "meteor_hammer" }) do
				if H.is_hud_item_enabled(hid, "off") then
					local ok_h, ent_h, def_h = H.can_cast_action(me, hid, false)
					if ok_h and ent_h then
						local r_h = H.spell_cast_range(me, ent_h, def_h, hid)
						if dist <= r_h + 40 then
							local mh_d = H.hammer_total_delay(me, hid)
							local walk_t = math.max(0, dist - (r_h - 15)) / math.max(200, NPC.GetMoveSpeed(me) or 300)
							if (hard_rem - walk_t) >= mh_d - 0.20 then
								return hid, false
							end
						end
					end
				end
			end
		end
	end

	if tr and tr.immune and not invuln and not oog and not is_cursor then
		local brem = math.max(0, (tr.bkb_end or 0) - now)
		if brem > 0 then
			if brem <= 3.05 and H.can_dyn_spell(me, "emp", target, tr, false, dist) and H.emp_has_value(me, target, tr, lv, now) then
				return "emp", false
			elseif brem <= 1.85 and not overkill_low and H.can_dyn_spell(me, "chaos_meteor", target, tr, false, dist) then
				return "chaos_meteor", false
			elseif brem <= 1.40 and H.can_dyn_spell(me, "deafening_blast", target, tr, false, dist) then
				return "deafening_blast", false
			elseif brem <= 1.20 and (H.has_quas_scepter(me) or dist <= (ctx and ctx.wall_max_d or 440)) and H.can_dyn_spell(me, "ice_wall", target, tr, false, dist) then
				return "ice_wall", false
			elseif brem <= 1.40 and H.can_dyn_spell(me, "tornado", target, tr, false, dist) and H.should_cast_tornado(me, target, dist, tr, now) then
				return "tornado", false
			end
		end
	end

	local after_blink = (now - (state.last_blink_at or 0)) <= 1.25
	local free_seq
	if after_blink and target and not is_cursor and dist <= 340 and not (tr and tr.ice_walled) and H.can_dyn_spell(me, "ice_wall", target, tr, false, dist) then
		if ctx and ctx.is_elusive and not (tr and tr.cold_snapped) then
			free_seq = { "cold_snap", "ice_wall", "cataclysm", "sun_strike", "chaos_meteor", "deafening_blast", "emp", "tornado", "forge_spirit", "alacrity" }
		else
			free_seq = { "ice_wall", "cold_snap", "cataclysm", "sun_strike", "chaos_meteor", "deafening_blast", "emp", "tornado", "forge_spirit", "alacrity" }
		end
	elseif ctx and ctx.is_melee_threat and dist <= 360 and hard_rem < 0.35 then
		free_seq = { "deafening_blast", "cold_snap", "ice_wall", "chaos_meteor", "tornado", "alacrity", "forge_spirit", "cataclysm", "sun_strike" }
	elseif ctx and ctx.is_elusive and dist <= 920 then
		free_seq = { "cold_snap", "chaos_meteor", "deafening_blast", "ice_wall", "tornado", "emp", "alacrity", "forge_spirit" }
	elseif ctx and (ctx.is_tanky or ctx.mana_heavy) then
		if dist > 460 or not state.combo_did_cast then
			free_seq = { "tornado", "emp", "cold_snap", "forge_spirit", "alacrity", "chaos_meteor", "deafening_blast", "cataclysm", "sun_strike", "ice_wall" }
		else
			free_seq = { "cold_snap", "forge_spirit", "alacrity", "emp", "chaos_meteor", "ice_wall", "deafening_blast", "tornado", "cataclysm", "sun_strike" }
		end
	elseif target and not is_cursor and dist <= 300 then
		if not state.combo_did_cast and not (tr and (tr.ice_walled or tr.cold_snapped)) then
			free_seq = { "tornado", "cold_snap", "ice_wall", "chaos_meteor", "deafening_blast", "cataclysm", "sun_strike", "forge_spirit", "alacrity" }
		else
			free_seq = { "cold_snap", "ice_wall", "chaos_meteor", "deafening_blast", "cataclysm", "sun_strike", "forge_spirit", "alacrity" }
		end
	elseif lv.E >= lv.W and lv.E >= 3 then
		if target and not is_cursor and dist > 360 then
			if slow_invoke then
				free_seq = { "tornado", "cold_snap", "chaos_meteor", "ice_wall", "forge_spirit", "alacrity", "cataclysm", "sun_strike" }
			else
				free_seq = { "tornado", "cold_snap", "chaos_meteor", "deafening_blast", "emp", "ice_wall", "cataclysm", "sun_strike", "forge_spirit", "alacrity" }
			end
		elseif slow_invoke and lv.W > 0 then
			free_seq = { "cold_snap", "ice_wall", "chaos_meteor", "deafening_blast", "tornado", "forge_spirit", "alacrity", "cataclysm", "sun_strike" }
		else
			free_seq = { "cold_snap", "ice_wall", "chaos_meteor", "deafening_blast", "cataclysm", "sun_strike", "tornado", "forge_spirit", "alacrity" }
		end
	else
		free_seq = { "tornado", "emp", "cold_snap", "ice_wall", "chaos_meteor", "deafening_blast", "alacrity", "forge_spirit", "cataclysm", "sun_strike" }
	end

	for _, sid in ipairs(free_seq) do
		if H.can_dyn_spell(me, sid, target, tr, is_cursor, dist) and not H.dyn_mana_skip_filler(me, sid, ctx, lv) then
			if sid == "tornado" then
				if is_cursor or H.should_cast_tornado(me, target, dist, tr, now) then
					return sid, false
				end
			elseif sid == "cold_snap" and (tr and tr.cold_snapped or invuln) then
			elseif sid == "ice_wall" and (invuln or (tr and tr.ice_walled) or (not is_cursor and not H.has_quas_scepter(me) and dist > (ctx and ctx.wall_max_d or 440))) then
			elseif sid == "chaos_meteor" and target and not is_cursor then
				if not overkill_low and H.meteor_is_justified(me, target, dist, tr, cyclone_rem, ctrl_rem) then
					return sid, false
				end
			elseif sid == "deafening_blast" and target and not is_cursor then
				if H.blast_is_justified(me, target, dist, tr, cyclone_rem, ctrl_rem, target_hp, now) then
					return sid, false
				end
			elseif sid == "emp" and target and not is_cursor then
				if tr and (tr.ice_walled or tr.cold_snapped or tr.ms <= 265 or ctrl_rem >= 0.70) and H.emp_has_value(me, target, tr, lv, now) then return sid, false end
			elseif sid == "cataclysm" and target and not is_cursor then
				if cata_free_ok then
					return sid, false
				end
			elseif sid == "sun_strike" and target and not is_cursor then
				if ss_free_ok then
					return sid, false
				end
			else
				return sid, false
			end
		end
	end

	if ui.items_enable:Get() and not ui.mhammer_control_only:Get() and target and not invuln and not oog and not is_cursor then
		for _, hid in ipairs({ "starforge", "meteor_hammer" }) do
			if H.is_hud_item_enabled(hid, "off") then
				local ok_h, ent_h, def_h = H.can_cast_action(me, hid, false)
				if ok_h and ent_h and dist <= H.spell_cast_range(me, ent_h, def_h, hid) + 40 then
					return hid, false
				end
			end
		end
	end

	if ui.items_enable:Get() and H.is_hud_item_enabled("refresher", "off") and not invuln and not oog and air_rem <= 0.55 and not (ctx and ctx.is_squishy) and (NPC.GetMana(me) or 0) >= 400 and (target_hp >= 450 or near_count >= 2) then
		local ok = H.can_cast_action(me, "refresher", false)
		if ok then
			local cd_count = 0
			local major_cd = false
			local seen_ab = {}
			for _, entry in ipairs(K.DYN_SPELLS) do
				local sid = entry.id
				local def = K.SPELLS[sid]
				if def and H.dyn_spell_allowed(sid) and not seen_ab[def.ability] then
					seen_ab[def.ability] = true
					local ab = NPC.GetAbility(me, def.ability)
					if ab and Ability.GetCooldown(ab) > 2.5 then
						cd_count = cd_count + 1
						if sid == "sun_strike" or sid == "cataclysm" or sid == "chaos_meteor" or sid == "deafening_blast" then
							major_cd = true
						end
					end
				end
			end
			if major_cd and cd_count >= ui.refresher_min_cd:Get() then
				return "refresher", false
			end
		end
	end
	return nil, false
end

function H.move_step(me, target, now)
	if H.queue_len() >= 2 then return end
	local mp = Entity.GetAbsOrigin(me)
	if not target then
		if now - state.last_move_at < 0.24 then return end
		if ui.no_target_mode:Get() == 0 then
			local cp = Input.GetWorldCursorPos()
			if cp and (not state.last_move_pos or H.dist2d(cp, state.last_move_pos) > 35 or now - state.last_move_at >= 0.45) then
				NPC.MoveTo(me, cp, false, false, false, false, "ivp_mv", false)
				state.last_move_at = now
				state.last_move_pos = H.copy_vec(cp)
			end
		end
		return
	end
	local ms = ui.move_style:Get()
	if ms == 1 then
		if now - state.last_move_at < 0.24 then return end
		local cp = Input.GetWorldCursorPos()
		if cp and (not state.last_move_pos or H.dist2d(cp, state.last_move_pos) > 35 or now - state.last_move_at >= 0.45) then
			NPC.MoveTo(me, cp, false, false, false, false, "ivp_mv", false)
			state.last_move_at = now
			state.last_move_pos = H.copy_vec(cp)
		end
		return
	end
	local tr = state.enemies[target]
	if tr and tr.dormant and not ui.fog_chase:Get() then return end
	local tp = H.target_pos(target, tr)
	if not tp then return end
	local atk_r = (NPC.GetAttackRange(me) or 600) + (NPC.GetAttackRangeBonus(me) or 0)
	local kite_on = ui.hitrun:Get() and ui.kiting:Get()
	local eff_keep = math.min(atk_r - 25, atk_r * (ui.keep_distance:Get() / 100))
	local d = H.dist2d(mp, tp)
	if kite_on and d < eff_keep - 20 then
		if now - state.last_move_at < 0.12 then return end
		local nx, ny = H.norm2d(mp.x - tp.x, mp.y - tp.y)
		if math.abs(nx) < 0.01 and math.abs(ny) < 0.01 then nx, ny = 1, 0 end
		local step_d = math.max(180, math.min(340, (eff_keep - d) + 70))
		local away = H.clamp_traversable(mp, Vector(mp.x + nx * step_d, mp.y + ny * step_d, mp.z))
		if H.dist2d(mp, away) < 60 then
			local c45, s45 = 0.70710678, 0.70710678
			local a1 = H.clamp_traversable(mp, Vector(mp.x + (nx * c45 - ny * s45) * step_d, mp.y + (nx * s45 + ny * c45) * step_d, mp.z))
			local a2 = H.clamp_traversable(mp, Vector(mp.x + (nx * c45 + ny * s45) * step_d, mp.y + (-nx * s45 + ny * c45) * step_d, mp.z))
			away = H.dist2d(a1, tp) >= H.dist2d(a2, tp) and a1 or a2
		end
		NPC.MoveTo(me, away, false, false, false, false, "ivp_mv", false)
		state.last_move_at = now
		state.last_move_pos = away
		return
	end
	if ms == 2 then return end
	local chase_r = kite_on and math.max(eff_keep + 20, atk_r - 20) or (atk_r - 20)
	if d > chase_r and now - state.last_move_at >= 0.24 then
		local dst = tp
		if kite_on and eff_keep > 60 then
			local nx, ny = H.norm2d(mp.x - tp.x, mp.y - tp.y)
			if math.abs(nx) >= 0.01 or math.abs(ny) >= 0.01 then
				dst = H.clamp_traversable(tp, Vector(tp.x + nx * eff_keep, tp.y + ny * eff_keep, tp.z))
			end
		end
		NPC.MoveTo(me, dst, false, false, false, false, "ivp_mv", false)
		state.last_move_at = now
		state.last_move_pos = H.copy_vec(dst)
	end
end

function H.hold_no_stray_attack(me, now)
	if H.is_hero_channelling(me) or state.wall_turn or state.invoke_q or state.pending_cast then return end
	if H.queue_len() >= 2 then return end
	local attacking = NPC.IsAttacking(me)
	if attacking then
		if now - (state.last_hold_at or 0) < 0.14 then return end
	else
		if state.invuln_held == true or (now - (state.last_hold_at or 0)) < 0.45 then return end
	end
	local player = Players.GetLocal()
	if player then
		Player.HoldPosition(player, me, false, false, false, "ivp_hold")
		state.last_hold_at = now
		state.invuln_held = true
	end
end

function H.try_attack_or_move(me, target, now)
	if not target then
		H.move_step(me, nil, now)
		return
	end
	local tr = state.enemies[target]
	if tr and tr.dormant then
		H.move_step(me, target, now)
		return
	end
	if (tr and (tr.invuln or tr.out_of_game)) or NPC.HasState(target, Enum.ModifierState.MODIFIER_STATE_INVULNERABLE) then
		local ms = ui.move_style:Get()
		if ms == 1 then
			state.invuln_held = false
			H.move_step(me, target, now)
			return
		end
		local tp = H.target_pos(target, tr)
		if tp then
			local mp = Entity.GetAbsOrigin(me)
			local atk_r = (NPC.GetAttackRange(me) or 600) + (NPC.GetAttackRangeBonus(me) or 0)
			local keep_r = atk_r * (ui.keep_distance:Get() / 100)
			local kite_on = ui.hitrun:Get() and ui.kiting:Get()
			local eff_keep = math.min(atk_r - 25, keep_r)
			local d = H.dist2d(mp, tp)
			if kite_on and d < eff_keep - 20 then
				state.invuln_held = false
				H.move_step(me, target, now)
				return
			elseif ms == 0 then
				local close_r = atk_r - 20
				if kite_on then
					close_r = math.max(close_r, eff_keep)
				end
				if d > close_r then
					state.invuln_held = false
					if now - state.last_move_at >= 0.20 and H.queue_len() < 2 then
						NPC.MoveTo(me, tp, false, false, false, false, "ivp_mv", false)
						state.last_move_at = now
						state.last_move_pos = H.copy_vec(tp)
					end
					return
				end
			end
		end
		H.hold_no_stray_attack(me, now)
		return
	end
	state.invuln_held = false
	if ui.attack_in_combo:Get() and not (tr and tr.nightmared) and not NPC.HasState(target, Enum.ModifierState.MODIFIER_STATE_ATTACK_IMMUNE) then
		local mp = Entity.GetAbsOrigin(me)
		local tp = Entity.GetAbsOrigin(target)
		local atk_r = (NPC.GetAttackRange(me) or 600) + (NPC.GetAttackRangeBonus(me) or 0)
		local kite_on = ui.hitrun:Get() and ui.kiting:Get()
		local eff_keep = math.min(atk_r - 25, atk_r * (ui.keep_distance:Get() / 100))
		local d = H.dist2d(mp, tp)
		if d <= atk_r + 50 then
			if kite_on and d < eff_keep - 65 then
				H.move_step(me, target, now)
				return
			end
			if H.queue_len() >= 2 then return end
			local player = Players.GetLocal()
			local atk_cd = NPC.GetSecondsPerAttack(me, false) or 0.75
			local since_launch = now - (state.last_atk_launch_at or 0)
			local target_changed = state.last_atk_target ~= target
			if ui.hitrun:Get() then
				local ready = since_launch >= math.max(0.24, atk_cd - 0.06)
				if (ready or target_changed) and (now - state.last_attack_at >= 0.22) and player then
					Player.AttackTarget(player, me, target, false, false, false, "ivp_atk", false)
					state.last_attack_at = now
					state.last_atk_target = target
					return
				elseif not ready and since_launch >= 0.02 and since_launch < atk_cd - 0.08 then
					H.move_step(me, target, now)
					return
				end
			else
				if (not NPC.IsAttacking(me) or target_changed) and (now - state.last_attack_at >= 0.26) and player then
					Player.AttackTarget(player, me, target, false, false, false, "ivp_atk", false)
					state.last_attack_at = now
					state.last_atk_target = target
					return
				end
			end
			return
		end
	end
	H.move_step(me, target, now)
end

function H.is_my_forge(me, u)
	if not me or not u or u == me or not Entity.IsNPC(u) or not Entity.IsAlive(u) or Entity.IsDormant(u) then
		return false
	end
	if NPC.GetUnitName(u) ~= "npc_dota_invoker_forged_spirit" then
		return false
	end
	local owner = Entity.GetOwner(u) or Entity.RecursiveGetOwner(u)
	local player = Players.GetLocal()
	return owner == me or (player ~= nil and owner == player)
end

function H.spread_forged_spirits(me, player, forges, tgt, now)
	local moved = {}
	if not me or not player or not forges or not tgt or not Entity.IsNPC(tgt) or not Entity.IsAlive(tgt) then
		return moved
	end
	local tp = Entity.GetAbsOrigin(tgt)
	if not tp then return moved end
	local active = {}
	for _, f in ipairs(forges) do
		if f and Entity.IsAlive(f) and not Entity.IsDormant(f) then
			active[#active + 1] = f
		end
	end
	local n = #active
	if n < 2 then return moved end

	local tr = state.enemies[tgt]
	local can_atk = not (tr and (tr.invuln or tr.out_of_game or tr.nightmared))
		and not NPC.HasState(tgt, Enum.ModifierState.MODIFIER_STATE_ATTACK_IMMUNE)

	local cx, cy, sum_r = 0, 0, 0
	for _, f in ipairs(active) do
		local pf = Entity.GetAbsOrigin(f)
		if pf then
			cx = cx + pf.x
			cy = cy + pf.y
		end
		sum_r = sum_r + math.max(320, NPC.GetAttackRange(f) or 420)
	end
	cx = cx / n
	cy = cy / n
	local avg_r = sum_r / n

	local bx, by = H.norm2d(cx - tp.x, cy - tp.y)
	if math.abs(bx) < 0.01 and math.abs(by) < 0.01 then
		local mp = Entity.GetAbsOrigin(me)
		if mp then
			bx, by = H.norm2d(mp.x - tp.x, mp.y - tp.y)
		end
	end
	if math.abs(bx) < 0.01 and math.abs(by) < 0.01 then bx, by = 1, 0 end
	local base_ang = math.atan(by, bx)

	table.sort(active, function(a, b)
		local pa = Entity.GetAbsOrigin(a)
		local pb = Entity.GetAbsOrigin(b)
		local aa = pa and math.atan(pa.y - tp.y, pa.x - tp.x) or base_ang
		local ab = pb and math.atan(pb.y - tp.y, pb.x - tp.x) or base_ang
		local da = math.atan(math.sin(aa - base_ang), math.cos(aa - base_ang))
		local db = math.atan(math.sin(ab - base_ang), math.cos(ab - base_ang))
		return da < db
	end)

	local min_sep = math.min(540, math.max(340, (avg_r - 35) * 1.45))
	local any_pair_close = false
	for i = 1, n - 1 do
		local pi = Entity.GetAbsOrigin(active[i])
		for j = i + 1, n do
			local pj = Entity.GetAbsOrigin(active[j])
			if pi and pj and H.dist2d(pi, pj) < min_sep then
				any_pair_close = true
				break
			end
		end
		if any_pair_close then break end
	end

	local angles = {}
	if n == 2 then
		angles[1] = base_ang - 1.22
		angles[2] = base_ang + 1.22
	elseif n == 3 then
		angles[1] = base_ang - 1.95
		angles[2] = base_ang
		angles[3] = base_ang + 1.95
	else
		for idx = 1, n do
			angles[idx] = base_ang + (idx - 1) * (2 * math.pi / n)
		end
	end

	for idx, f in ipairs(active) do
		local pf = Entity.GetAbsOrigin(f)
		if pf then
			local r_f = math.max(280, (NPC.GetAttackRange(f) or 420) - 35)
			local d_tgt = H.dist2d(pf, tp)
			local too_close = d_tgt < (r_f * 0.52)
			if not too_close then
				for j, f2 in ipairs(active) do
					if j ~= idx then
						local p2 = Entity.GetAbsOrigin(f2)
						if p2 and H.dist2d(pf, p2) < min_sep then
							too_close = true
							break
						end
					end
				end
			end
			local ang = angles[idx]
			local slot_pos = H.clamp_traversable(tp, Vector(tp.x + math.cos(ang) * r_f, tp.y + math.sin(ang) * r_f, tp.z))
			local d_slot = H.dist2d(pf, slot_pos)
			if (too_close or any_pair_close) and d_slot > 85 and not NPC.IsAttacking(f) and now - (state.forge_spread_at[f] or 0) >= 0.65 and H.queue_len() < 4 then
				local step_dst = slot_pos
				if d_slot > 280 then
					local dx, dy = H.norm2d(slot_pos.x - pf.x, slot_pos.y - pf.y)
					step_dst = H.clamp_traversable(pf, Vector(pf.x + dx * 280, pf.y + dy * 280, pf.z))
				end
				NPC.MoveTo(f, step_dst, false, false, false, false, "ivp_unit", false)
				if can_atk then
					Player.AttackTarget(player, f, tgt, true, false, false, "ivp_unit", false)
				end
				moved[f] = true
				state.forge_spread_at[f] = now
			end
		end
	end
	return moved
end

function H.control_units(me, target, now)
	if not ui.unit_control:Get() or not target or not H.is_target_eligible(target, me) then return end
	if now - state.last_unit_order_at < 0.30 or H.queue_len() >= 2 then return end
	H.refresh_my_summons(me, now)
	local player = Players.GetLocal()
	if not player then return end
	local tp = Entity.GetAbsOrigin(target)
	local tr = state.enemies[target]
	local allow_forges = ui.unit_types:Get("Forged Spirits")
	local allow_illus = ui.unit_types:Get("Illusions")
	local nx, ny, vlen = 0, 0, 0
	if tr then
		nx, ny, vlen = H.norm2d(tr.vx, tr.vy)
	end
	local ordered = false
	local moved_forges = {}
	if allow_forges and #state.my_summons.forges >= 2 and ui.unit_utility:Get() and ui.forge_spread:Get() and not ui.unit_bodyblock:Get() then
		moved_forges = H.spread_forged_spirits(me, player, state.my_summons.forges, target, now)
		if next(moved_forges) ~= nil then
			ordered = true
			state.last_forge_spread_at = now
		end
	end
	local function order_list(list, moved_map)
		for _, u in ipairs(list) do
			if not (moved_map and moved_map[u]) then
				if ui.unit_bodyblock:Get() and vlen > 100 and H.dist2d(Entity.GetAbsOrigin(u), tp) < 350 then
					local ahead = Vector(tp.x + nx * 120, tp.y + ny * 120, tp.z)
					NPC.MoveTo(u, ahead, false, false, false, false, "ivp_unit", false)
					ordered = true
				elseif ui.unit_attack:Get() and not (tr and (tr.invuln or tr.out_of_game or tr.nightmared)) then
					Player.AttackTarget(player, u, target, false, false, false, "ivp_unit", false)
					ordered = true
				end
			end
		end
	end
	if allow_forges then order_list(state.my_summons.forges, moved_forges) end
	if allow_illus then order_list(state.my_summons.illus, nil) end
	if ordered then state.last_unit_order_at = now end
end

function H.tick_forged_utility(me, in_combo, now)
	if not ui.unit_control:Get() or not ui.unit_utility:Get() then return end
	if now - state.last_util_at < 0.25 or H.queue_len() >= 2 then return end
	H.refresh_my_summons(me, now)
	local forges = state.my_summons.forges
	if #forges == 0 then
		if next(state.forge_targets) ~= nil then state.forge_targets = {} end
		if next(state.forge_spread_at) ~= nil then state.forge_spread_at = {} end
		return
	end
	local player = Players.GetLocal()
	if not player then return end
	state.last_util_at = now
	local my_team = Entity.GetTeamNum(me)

	for u, _ in pairs(state.forge_spread_at) do
		if not H.is_my_forge(me, u) then
			state.forge_spread_at[u] = nil
		end
	end
	for u, rec in pairs(state.forge_targets) do
		local ok_t = H.is_my_forge(me, u)
			and rec and rec.target and Entity.IsNPC(rec.target) and Entity.IsAlive(rec.target)
			and not Entity.IsDormant(rec.target) and Entity.GetTeamNum(rec.target) ~= my_team
		if ok_t then
			local pu = Entity.GetAbsOrigin(u)
			local pt = Entity.GetAbsOrigin(rec.target)
			if not pu or not pt or H.dist2d(pu, pt) > 1350 then
				ok_t = false
			end
		end
		if not ok_t then
			state.forge_targets[u] = nil
		end
	end

	if ui.forge_wake_nightmare:Get() then
		for _, ally in ipairs(Heroes.GetAll()) do
			if Entity.IsAlive(ally) and Entity.GetTeamNum(ally) == my_team and NPC.HasModifier(ally, "modifier_bane_nightmare") then
				local ap = Entity.GetAbsOrigin(ally)
				for _, f in ipairs(forges) do
					if H.dist2d(Entity.GetAbsOrigin(f), ap) <= 850 then
						Player.AttackTarget(player, f, ally, false, false, false, "ivp_unit", false)
						return
					end
				end
			end
		end
	end

	if in_combo then return end

	if ui.forge_spread:Get() and #forges >= 2 then
		local groups = {}
		local target_order = {}
		local function add_to_group(tgt, f)
			if not groups[tgt] then
				groups[tgt] = {}
				target_order[#target_order + 1] = tgt
			end
			local g = groups[tgt]
			g[#g + 1] = f
		end
		for _, f in ipairs(forges) do
			local rec = state.forge_targets[f]
			if rec and rec.target then
				add_to_group(rec.target, f)
			elseif NPC.IsAttacking(f) then
				local pf = Entity.GetAbsOrigin(f)
				local max_r = (NPC.GetAttackRange(f) or 420) + 140
				local best_h, best_d = nil, max_r
				if pf then
					for _, h in ipairs(Heroes.GetAll()) do
						if h ~= me and Entity.GetTeamNum(h) ~= my_team and H.is_target_eligible(h, me) then
							local hp = Entity.GetAbsOrigin(h)
							local dh = hp and H.dist2d(pf, hp) or 99999
							if dh <= best_d then
								best_d = dh
								best_h = h
							end
						end
					end
				end
				if best_h then
					add_to_group(best_h, f)
				end
			end
		end
		for _, tgt in ipairs(target_order) do
			local group = groups[tgt]
			if #group >= 2 then
				local tr = state.enemies[tgt]
				local can_atk = not (tr and (tr.invuln or tr.out_of_game or tr.nightmared))
					and not NPC.HasState(tgt, Enum.ModifierState.MODIFIER_STATE_ATTACK_IMMUNE)
				local moved = H.spread_forged_spirits(me, player, group, tgt, now)
				if next(moved) ~= nil then
					state.last_forge_spread_at = now
				end
				for _, f in ipairs(group) do
					if not moved[f] and state.forge_targets[f] and can_atk and not NPC.IsAttacking(f) and not NPC.IsRunning(f) and H.queue_len() < 4 then
						Player.AttackTarget(player, f, tgt, false, false, false, "ivp_unit", false)
					end
				end
			end
		end
	end
end

function H.combo_preinvoke_next(me, actions, start_idx)
	local inv_ab = NPC.GetAbility(me, "invoker_invoke")
	if not inv_ab or Ability.GetCooldown(inv_ab) > 0.05 then return false end
	local w_id = actions[start_idx]
	local lv = state.orb_lv or H.orb_levels(me)
	if K.SPELLS[w_id] then
		local def_w = K.SPELLS[w_id]
		if not H.is_invoked(me, def_w.ability) and H.recipe_learned(def_w.recipe, lv) then
			return H.queue_invoke(me, w_id, false)
		end
	end
	local d_name = H.slot_names(me)
	for j = start_idx + 1, #actions do
		local nid = actions[j]
		if K.SPELLS[nid] then
			local def_n = K.SPELLS[nid]
			if not H.is_invoked(me, def_n.ability) and H.recipe_learned(def_n.recipe, lv) then
				if not K.SPELLS[w_id] or d_name == K.SPELLS[w_id].ability then
					return H.queue_invoke(me, nid, false)
				end
			end
			break
		end
	end
	return false
end

function H.reset_combo_run()
	state.wave = nil
	state.pending_cast = nil
	state.pending_linken = nil
	state.locked_cursor = nil
	state.tornado_flight = nil
	state.tornado_missed = nil
	state.active_emp = nil
	state.active_meteor = nil
	state.active_blast = nil
	state.active_hammer = nil
	state.active_scepter_wall = nil
	state.ss_turn_wait = nil
	state.wall_turn = nil
	state.wall_skip_until = 0
	state.no_tornado_until = 0
	state.quick_wall = nil
	state.last_move_pos = nil
	state.last_combo_cast_at = 0
	state.atos_flight = nil
	state.combo_did_cast = false
	state.combo_ghost_fired = false
	state.invuln_held = false
	state.last_hold_at = 0
end

function H.try_blink_engage(me, target, tr, action_id, cast_range, dist_to_aim, need_range_check, is_cursor, now)
	if is_cursor or not target or not tr or tr.dormant or action_id == "blink" then return false end
	local b_ok, b_ent = H.is_blink_ready(me)
	if not b_ok or not b_ent then return false end
	local bm = ui.blink_mode:Get()
	local off = H.clamp(ui.blink_safe_dist:Get(), 0, 350)
	local me_hp_pct = Entity.GetHealth(me) / math.max(1, Entity.GetMaxHealth(me))
	if H.count_free_threats_near(me, target, 850) >= 3 and me_hp_pct < 0.60 then
		return false
	end
	local tp = H.target_pos(target, tr)
	local mp = Entity.GetAbsOrigin(me)
	local dist = tp and H.dist2d(mp, tp) or dist_to_aim
	local fresh_init = (not state.combo_did_cast)
	local kite_on = ui.hitrun:Get() and ui.kiting:Get()

	local function out_of_opener_range(ids, req_safe_target)
		if req_safe_target and (tr.invuln or tr.out_of_game or tr.immune or tr.lotus) then
			return false
		end
		for _, oid in ipairs(ids) do
			if H.is_hud_item_enabled(oid, "off") then
				local ok_o, ent_o, def_o = H.can_cast_action(me, oid, false)
				if ok_o and ent_o and def_o then
					local r_o = H.spell_cast_range(me, ent_o, def_o, oid)
					if r_o > 0 and dist > r_o + 20 then
						return true
					end
				end
			end
		end
		return false
	end

	local want_blink = false
	if bm == 1 then
		if fresh_init and dist >= math.max(off + 120, 260) and dist <= 1650 then
			if (need_range_check and cast_range > 0 and cast_range < 50000 and dist_to_aim > cast_range + 30)
				or out_of_opener_range({ "hex", "abyssal", "bloodthorn", "orchid", "eul", "wind_waker", "meteor_hammer", "starforge", "shiva" }, false)
				or (action_id ~= "sun_strike" and action_id ~= "cataclysm")
			then
				want_blink = true
			end
		end
	elseif bm == 2 then
		local need_wall_blink = (action_id == "ice_wall" and not H.has_quas_scepter(me) and not kite_on and dist > math.max(off + 140, 560))
		if ((need_range_check and cast_range > 0 and cast_range < 50000 and dist_to_aim > cast_range + 35) or need_wall_blink) and dist >= math.max(off + 110, 260) and dist <= 1180 + math.max(cast_range, 200) then
			if action_id == "ice_wall" or action_id == "shiva" or action_id == "veil" or action_id == "crellas_crozier" then
				local target_hp_pct = Entity.GetHealth(target) / math.max(1, Entity.GetMaxHealth(target))
				want_blink = (H.count_free_threats_near(me, target, 850) <= 1) or target_hp_pct < 0.45
			else
				want_blink = true
			end
		elseif fresh_init and dist >= math.max(off + 120, 280) and dist <= 1550 then
			if action_id == "tornado"
				or (state.wave and not state.wave.dynamic and action_id ~= "sun_strike" and action_id ~= "cataclysm")
				or out_of_opener_range({ "hex", "abyssal", "bloodthorn", "orchid" }, true)
			then
				want_blink = true
			end
		end
	end

	if want_blink then
		local b_pos = H.aim_for_action(me, "blink", target, nil, now)
		if b_pos and H.cast_order(me, "blink", nil, b_pos, nil) then
			state.last_order_at = now
			state.last_blink_at = now
			state.pending_cast = {
				id = "blink",
				started_at = now,
				ent = b_ent,
				cd = Ability.GetCooldown(b_ent),
				until_at = now + 0.30,
				smart_injected = true,
			}
			state.status_key = "ivp_st_cast"
			state.status_detail = H.action_display_name("blink")
			return true
		end
	end
	return false
end

function H.tick_combo(me, target, is_cursor, now)
	if H.is_hero_channelling(me) then
		if state.pending_cast and (state.pending_cast.id == "meteor_hammer" or state.pending_cast.id == "starforge") then
			state.pending_cast.saw_channel = true
			if not state.pending_cast.channel_start then
				state.pending_cast.channel_start = now
			end
		end
		state.status_key = "ivp_st_channel"
		state.status_detail = ""
		return true
	end
	if state.invoke_q then
		state.status_key = "ivp_st_invoke"
		state.status_detail = H.action_display_name(state.invoke_q.spell_id)
		return true
	end
	if NPC.IsStunned(me) or NPC.HasState(me, Enum.ModifierState.MODIFIER_STATE_HEXED) or NPC.HasState(me, Enum.ModifierState.MODIFIER_STATE_NIGHTMARED) then
		return true
	end
	local mp = Entity.GetAbsOrigin(me)

	if state.pending_cast then
		local pc = state.pending_cast
		if pc.started_at and now < pc.started_at - 0.1 then
			state.pending_cast = nil
			return true
		end
		local ent = pc.ent
		local done = false
		local is_chan_item = (pc.id == "meteor_hammer" or pc.id == "starforge")
		local fired = is_chan_item or (ent ~= nil and Ability.GetCooldown(ent) > pc.cd + 0.01)
		if is_chan_item then
			if now >= pc.until_at then
				done = true
			end
		elseif fired then
			done = true
		elseif ent and Ability.IsInAbilityPhase(ent) then
			return true
		elseif now >= pc.until_at then
			done = true
		end
		if not done then return true end
		if fired then
			if is_chan_item then
				if pc.saw_channel and (now - (pc.channel_start or now)) >= 1.75 then
					state.active_hammer = {
						target = target,
						pos = pc.pos and H.copy_vec(pc.pos) or mp,
						impact_at = now + 0.50,
						stun_end = now + 1.25,
					}
				end
			elseif pc.id == "tornado" and target then
				local tp = H.target_pos(target, state.enemies[target]) or mp
				local d = H.dist2d(mp, tp)
				local flight_t = math.max(0, d - 180) / 1000
				state.tornado_flight = {
					target = target,
					hit_at = now + flight_t,
					hit_pos = H.copy_vec(tp),
					expire_at = now + flight_t + 0.28,
				}
			elseif pc.id == "emp" and pc.pos then
				state.active_emp = {
					pos = H.copy_vec(pc.pos),
					cast_at = now,
					explode_at = now + 2.95,
					shard = H.has_emp_shard(me),
				}
			elseif pc.id == "chaos_meteor" then
				local mx, my = 0, 0
				if pc.pos then
					mx, my = H.norm2d(pc.pos.x - mp.x, pc.pos.y - mp.y)
				end
				state.active_meteor = {
					pos = pc.pos and H.copy_vec(pc.pos) or mp,
					dir_x = mx,
					dir_y = my,
					cast_at = now,
					land_at = now + 1.30,
					end_at = now + 3.8,
				}
			elseif pc.id == "deafening_blast" and target then
				local tp_b = H.target_pos(target, state.enemies[target]) or pc.pos or mp
				local bx, by, bd = H.norm2d(tp_b.x - mp.x, tp_b.y - mp.y)
				if bd <= 0.1 and pc.pos then
					bx, by, bd = H.norm2d(pc.pos.x - mp.x, pc.pos.y - mp.y)
				end
				if bd > 0.1 then
					local t_hit = H.blast_travel_time(bd)
					local kb_dur = H.blast_knockback_dur(me)
					state.active_blast = {
						target = target,
						dir_x = bx,
						dir_y = by,
						hit_at = now + t_hit,
						end_at = now + t_hit + kb_dur,
						kb_dur = kb_dur,
					}
				end
			elseif pc.id == "sun_strike" or pc.id == "cataclysm" then
				state.active_ss = {
					target = target,
					pos = pc.pos and H.copy_vec(pc.pos) or mp,
					cast_at = now,
					land_at = now + 1.70,
					end_at = now + 1.85,
					expire_at = now + 1.85,
				}
			elseif pc.id == "ice_wall" and H.has_quas_scepter(me) then
				state.active_scepter_wall = {
					target = target,
					pos = pc.wall_start and H.copy_vec(pc.wall_start) or (pc.pos and H.copy_vec(pc.pos) or mp),
					dir_x = pc.wall_dx or 0,
					dir_y = pc.wall_dy or 0,
					cast_at = now,
					erupt_at = now + 1.30,
					end_at = now + 4.40,
				}
			elseif pc.id == "refresher" and state.wave and state.wave.slot > 0 then
				local sl = state.slots[state.wave.slot]
				local acts = sl and sl.actions or {}
				if state.wave.idx >= #acts then
					state.wave.idx = 1
				else
					state.wave.idx = state.wave.idx + 1
				end
				state.wave.retry_idx = nil
				state.pending_cast = nil
				state.last_cast_at = now
				return true
			end
		end
		local was_smart = pc.smart_injected == true
		local finished_id = pc.id
		state.pending_cast = nil
		if fired then
			state.last_cast_at = now
			state.last_combo_cast_at = now
			state.combo_did_cast = true
			if finished_id == "cold_snap" then
				state.last_attack_at = 0
				state.last_unit_order_at = 0
			end
		end
		if not was_smart and state.wave and not state.wave.dynamic then
			if fired or ((pc.retries or 0) >= 1 and not NPC.IsStunned(me) and not NPC.IsSilenced(me)) then
				state.wave.prev_action = finished_id
				state.wave.idx = state.wave.idx + 1
				state.wave.retry_idx = nil
			else
				state.wave.retry_idx = state.wave.idx
			end
		end
		if fired and (finished_id == "meteor_hammer" or finished_id == "starforge") then
			return true
		end
	end

	if state.pending_linken then
		local pl = state.pending_linken
		local tr = target and state.enemies[target] or nil
		if (tr and not tr.linken) or (pl.ent and Ability.GetCooldown(pl.ent) > pl.cd + 0.01) or now >= pl.until_at then
			state.pending_linken = nil
		else
			return true
		end
	end

	if not is_cursor and not target then
		state.status_key = "ivp_st_no_target"
		state.status_detail = ""
		H.move_step(me, nil, now)
		return false
	end

	if not is_cursor then
		H.try_self_items(me, now)
		H.try_neutral_saves(me, true, now)
		H.control_units(me, target, now)
	end

	local slot_id = state.active_slot
	if not state.wave or state.wave.slot ~= slot_id then
		local sl = slot_id > 0 and state.slots[slot_id] or nil
		state.wave = {
			slot = slot_id,
			idx = 1,
			started_at = now,
			prev_action = nil,
			dynamic = (slot_id == 0) or (not sl) or (#(sl.actions or {}) == 0),
			timed = (not sl) or (sl.timed ~= false),
		}
	end

	local action_id = nil
	local smart_injected = false
	if not state.wave.dynamic then
		local sl = state.slots[state.wave.slot]
		if sl and not is_cursor then
			local smart_id = H.pick_smart_slot_item(me, target, sl, state.wave.idx, now)
			if smart_id then
				action_id = smart_id
				smart_injected = true
			end
		end
		if not action_id then
			local acts = sl and sl.actions or {}
			local lv = state.orb_lv or H.orb_levels(me)
			while state.wave.idx <= #acts do
				local raw_cand = acts[state.wave.idx]
				local cand, def = H.resolve_slot_spell(me, raw_cand)
				if not cand or not def then
					state.wave.idx = state.wave.idx + 1
				elseif is_cursor and (def.target == "enemy" or def.target == "self" or cand == "cataclysm") then
					state.wave.idx = state.wave.idx + 1
				elseif cand == "cataclysm" and not H.has_scepter(me) then
					state.wave.idx = state.wave.idx + 1
				elseif K.SPELLS[cand] then
					local ab = NPC.GetAbility(me, def.ability)
					local inv = H.is_invoked(me, def.ability)
					local inv_ab = NPC.GetAbility(me, "invoker_invoke")
					local ok_inv = inv or (inv_ab and Ability.GetCooldown(inv_ab) <= 0.05)
					if not H.recipe_learned(def.recipe, lv) or not ab or Ability.GetCooldown(ab) > 0.05 or NPC.GetMana(me) < Ability.GetManaCost(ab) then
						state.wave.idx = state.wave.idx + 1
					elseif def.target == "enemy" and target and state.enemies[target] and state.enemies[target].dormant then
						state.wave.idx = state.wave.idx + 1
					elseif state.wave.timed and cand == "sun_strike" and not is_cursor and target and H.should_skip_ss_after_tornado_miss(target, state.enemies[target], now) then
						state.wave.idx = state.wave.idx + 1
					elseif cand == "tornado" and not is_cursor and target and ui.smart_tornado:Get() and state.enemies[target] then
						local tp_t = H.target_pos(target, state.enemies[target])
						local d_t = tp_t and H.dist2d(mp, tp_t) or 9999
						if not H.should_cast_slot_tornado(me, target, d_t, state.enemies[target], now, state.wave.prev_action, state.wave.started_at) then
							state.wave.idx = state.wave.idx + 1
						elseif not ok_inv then
							state.status_key = "ivp_st_invoke"
							state.status_detail = H.action_display_name(cand)
							H.try_attack_or_move(me, target, now)
							return true
						else
							action_id = cand
							break
						end
					elseif not ok_inv then
						state.status_key = "ivp_st_invoke"
						state.status_detail = H.action_display_name(cand)
						H.try_attack_or_move(me, target, now)
						return true
					else
						action_id = cand
						break
					end
				else
					local ok, ent, resolved_def = H.can_cast_action(me, cand, true, true)
					local hud_info = resolved_def or K.ITEMS[cand]
					local off_disabled = false
					if hud_info then
						if hud_info.neutral then
							off_disabled = ui.neutrals_enable:Get() and ui.neutral_off:Get(hud_info.menu) == false
						elseif ui.items_enable:Get() then
							off_disabled = ui.items:Get(hud_info.menu) == false
						end
					end
					if not ok or not ent or off_disabled then
						state.wave.idx = state.wave.idx + 1
					else
						local tr = target and state.enemies[target] or nil
						local rdef = resolved_def or def
						if tr and ((tr.immune and not rdef.pierce) or tr.lotus or tr.dormant) and rdef.target == "enemy" then
							state.wave.idx = state.wave.idx + 1
						else
							action_id = cand
							break
						end
					end
				end
			end
		end
		if not action_id then
			if ui.continue_dynamic:Get() then
				state.wave.dynamic = true
			else
				state.status_key = "ivp_st_done"
				state.status_detail = ""
				if H.try_combo_end_ghost(me, "done", now) or state.combo_ghost_fired then
					return true
				end
				H.try_attack_or_move(me, target, now)
				return true
			end
		end
	end

	if state.wave.dynamic then
		action_id = H.build_dynamic_action(me, target, is_cursor, now)
		if not action_id then
			local tr_d = target and state.enemies[target] or nil
			local tp_d = (not is_cursor and target and tr_d) and H.target_pos(target, tr_d) or nil
			local sw_dist = tp_d and H.dist2d(mp, tp_d) or 9999
			local sw_wait = (not is_cursor) and (H.scepter_wall_state(me, target, tr_d, now) ~= nil)
				and (H.can_dyn_spell(me, "sun_strike", target, tr_d, false, sw_dist) or H.can_dyn_spell(me, "cataclysm", target, tr_d, false, sw_dist))
			local waiting_air = (tr_d and (tr_d.invuln or tr_d.out_of_game or (tr_d.cyclone_end or 0) > now or (tr_d.landing_end or 0) > now))
				or (state.tornado_flight and state.tornado_flight.target == target and state.tornado_flight.expire_at > now)
				or sw_wait
			if waiting_air then
				state.status_key = "ivp_st_wait_lift"
				state.status_detail = ""
				H.try_attack_or_move(me, target, now)
				return true
			end
			state.status_key = "ivp_st_done"
			state.status_detail = ""
			if H.try_combo_end_ghost(me, "done", now) or state.combo_ghost_fired then
				return true
			end
			H.try_attack_or_move(me, target, now)
			return true
		end
	end

	if action_id ~= "ice_wall" then
		state.wall_turn = nil
	end
	if action_id ~= "sun_strike" then
		state.ss_turn_wait = nil
	end
	local tr = target and state.enemies[target] or nil
	local aim_pos, aim_vec = H.aim_for_action(me, action_id, target, state.locked_cursor, now)
	local dist_to_aim = aim_pos and H.dist2d(mp, aim_pos) or 0

	local allow_wait_gate = state.wave.timed or smart_injected
		or (tr and (tr.invuln or tr.out_of_game or (tr.cyclone_end or 0) > now or (tr.landing_end or 0) > now))
		or (state.tornado_flight and state.tornado_flight.target == target and state.tornado_flight.expire_at > now)
		or ((action_id == "deafening_blast") and state.active_hammer and (state.active_hammer.stun_end or 0) > now)
	if target and allow_wait_gate then
		local wait_sec = H.cyclone_wait_seconds(me, target, action_id, dist_to_aim, now)
		if state.wave.timed and action_id == "deafening_blast" then
			wait_sec = math.max(wait_sec, H.meteor_blast_wait(me, target, dist_to_aim, tr, now))
		end
		if wait_sec > 0.025 then
			if not state.wave.dynamic then
				local sl = state.slots[state.wave.slot]
				if sl and sl.actions then
					H.combo_preinvoke_next(me, sl.actions, state.wave.idx)
				end
			elseif K.SPELLS[action_id] then
				local def = K.SPELLS[action_id]
				if not H.is_invoked(me, def.ability) then
					H.queue_invoke(me, action_id, false)
				end
			end
			if state.tornado_flight and state.tornado_flight.target == target and not (tr and tr.cyclone_end > now) then
				state.status_key = "ivp_st_wait_torn"
			else
				state.status_key = "ivp_st_wait_lift"
			end
			state.status_detail = string.format("%.1f%s", wait_sec, L("ivp_sec_unit"))
			if action_id == "ice_wall" and not H.has_quas_scepter(me) and aim_pos then
				H.align_ice_wall(me, target, aim_pos, tr, now, true, 680, not state.wave.dynamic)
			elseif ui.move_style:Get() == 1 then
				state.invuln_held = false
				H.move_step(me, target, now)
			elseif tr and (tr.invuln or tr.out_of_game or (state.tornado_flight and state.tornado_flight.target == target and state.tornado_flight.expire_at > now)) then
				local ms_w = ui.move_style:Get()
				local atk_r = (NPC.GetAttackRange(me) or 600) + (NPC.GetAttackRangeBonus(me) or 0)
				local kite_on = ui.hitrun:Get() and ui.kiting:Get()
				local eff_keep = math.min(atk_r - 25, atk_r * (ui.keep_distance:Get() / 100))
				if kite_on and aim_pos and dist_to_aim < eff_keep - 20 then
					state.invuln_held = false
					H.move_step(me, target, now)
				elseif ms_w == 2 then
					H.hold_no_stray_attack(me, now)
				else
					local want_wall_close = false
					if not state.wave.dynamic and not H.has_quas_scepter(me) and aim_pos and dist_to_aim > 300 and dist_to_aim <= 650 then
						local iw_ab = NPC.GetAbility(me, K.SPELLS.ice_wall.ability)
						if iw_ab and H.recipe_learned(K.SPELLS.ice_wall.recipe, state.orb_lv or H.orb_levels(me)) and Ability.GetCooldown(iw_ab) <= 1.8 then
							local sl_w = state.slots[state.wave.slot]
							local acts_w = sl_w and sl_w.actions or {}
							for j = state.wave.idx + 1, math.min(#acts_w, state.wave.idx + 2) do
								if acts_w[j] == "ice_wall" then
									want_wall_close = true
									break
								end
							end
						end
					end
					local n_ent, n_def = H.get_action_entity(me, action_id, (not state.wave.dynamic) and (not smart_injected))
					local n_r = (n_ent and n_def) and H.spell_cast_range(me, n_ent, n_def, action_id) or 99999
					local close_r
					if want_wall_close then
						close_r = kite_on and math.max(300, math.min(485, eff_keep)) or 300
					elseif n_r > 0 and n_r < 50000 then
						close_r = math.min(n_r - 45, math.max(atk_r - 20, n_r - 60))
					else
						close_r = atk_r - 20
					end
					if kite_on then
						close_r = math.max(close_r, eff_keep)
					end
					if n_r > 0 and n_r < 50000 then
						close_r = math.min(close_r, n_r - 45)
					end
					if aim_pos and dist_to_aim > close_r then
						state.invuln_held = false
						if now - state.last_move_at >= 0.20 and H.queue_len() < 2 then
							NPC.MoveTo(me, aim_pos, false, false, false, false, "ivp_range", false)
							state.last_move_at = now
							state.last_move_pos = H.copy_vec(aim_pos)
						end
					else
						H.hold_no_stray_attack(me, now)
					end
				end
			else
				H.try_attack_or_move(me, target, now)
			end
			return true
		end
	end

	local use_pair = (not state.wave.dynamic) and (not smart_injected)
	local ent, def = H.get_action_entity(me, action_id, use_pair)
	if not ent or not def then return false end
	local cast_range = H.spell_cast_range(me, ent, def, action_id)

	if target and def.target == "enemy" and tr and (tr.lotus or tr.dormant) then
		if not smart_injected and not state.wave.dynamic then state.wave.idx = state.wave.idx + 1 end
		H.try_attack_or_move(me, target, now)
		return true
	end

	if target and def.target == "enemy" and tr and tr.linken then
		local br_id = H.pick_linken_breaker(me, target)
		if br_id then
			if br_id == "cold_snap" then
				local cs_def = K.SPELLS.cold_snap
				if not H.is_invoked(me, cs_def.ability) then
					H.queue_invoke(me, "cold_snap", false)
					state.status_key = "ivp_st_linken"
					state.status_detail = H.action_display_name("cold_snap")
					return true
				end
			end
			local br_ent = H.get_action_entity(me, br_id)
			local cd_b = br_ent and Ability.GetCooldown(br_ent) or 0
			local br_pos = H.target_pos(target, tr)
			if H.cast_order(me, br_id, target, br_pos, nil) then
				state.pending_linken = { ent = br_ent, cd = cd_b, until_at = now + 0.35 }
				state.status_key = "ivp_st_linken"
				state.status_detail = H.action_display_name(br_id)
				return true
			end
		elseif not H.is_linken_breaker_enabled(action_id) and H.is_protected_from_linken(action_id) then
			if not smart_injected and not state.wave.dynamic then
				state.wave.idx = state.wave.idx + 1
			end
			H.try_attack_or_move(me, target, now)
			return true
		end
	end

	local is_scep_wall = (action_id == "ice_wall") and H.has_quas_scepter(me)
	local is_slot_combo = not state.wave.dynamic
	local iw_air_or_slot = is_slot_combo
		or (not H.dyn_spell_allowed("tornado") and not H.dyn_spell_allowed("cold_snap") and not H.dyn_spell_allowed("emp") and not H.dyn_spell_allowed("chaos_meteor") and not H.dyn_spell_allowed("deafening_blast"))
		or (tr ~= nil and ((tr.cyclone_end or 0) > now or (tr.landing_end or 0) > now or (state.tornado_flight and state.tornado_flight.target == target and state.tornado_flight.expire_at > now)))
	local iw_max_walk = (is_scep_wall and 600) or (is_slot_combo and 1400) or (iw_air_or_slot and 700 or 620)
	local need_range_check = (def.target == "enemy" or def.target == "point" or def.target == "wall" or action_id == "shiva" or action_id == "veil" or action_id == "crellas_crozier" or action_id == "jidi_pollen_bag")
	if action_id == "sun_strike" or action_id == "cataclysm" or action_id == "forge_spirit" or action_id == "ghost_walk" then
		need_range_check = false
	elseif action_id == "ice_wall" and not is_scep_wall and dist_to_aim <= iw_max_walk then
		need_range_check = false
	end
	if H.try_blink_engage(me, target, tr, action_id, cast_range, dist_to_aim, need_range_check, is_cursor, now) then
		return true
	end
	if action_id == "ice_wall" and not is_scep_wall and aim_pos and dist_to_aim > iw_max_walk then
		if not smart_injected and not state.wave.dynamic then
			state.wave.idx = state.wave.idx + 1
		else
			state.wall_skip_until = now + 0.50
		end
		return true
	end
	if need_range_check and aim_pos and cast_range > 0 and cast_range < 50000 and dist_to_aim > cast_range then
		if ui.move_style:Get() == 2 then
			if not smart_injected and not state.wave.dynamic then
				state.wave.idx = state.wave.idx + 1
			else
				H.try_attack_or_move(me, target, now)
			end
			return true
		end
		if not (tr and tr.dormant and not ui.fog_chase:Get()) then
			if now - state.last_move_at >= 0.24 and H.queue_len() < 2 then
				if not state.last_move_pos or H.dist2d(aim_pos, state.last_move_pos) > 40 or now - state.last_move_at >= 0.55 then
					NPC.MoveTo(me, aim_pos, false, false, false, false, "ivp_range", false)
					state.last_move_at = now
					state.last_move_pos = H.copy_vec(aim_pos)
				end
			end
		end
		state.status_key = "ivp_st_cast"
		state.status_detail = H.action_display_name(action_id)
		return true
	end

	if K.SPELLS[action_id] and NPC.IsSilenced(me) then
		H.try_attack_or_move(me, target, now)
		return true
	end

	if K.SPELLS[action_id] and not H.is_invoked(me, def.ability) then
		if not H.queue_invoke(me, action_id, false) then
			H.try_attack_or_move(me, target, now)
			return true
		end
		state.status_key = "ivp_st_invoke"
		state.status_detail = H.action_display_name(action_id)
		return true
	end

	if action_id == "ice_wall" and not is_scep_wall and aim_pos then
		local wr = H.align_ice_wall(me, target, aim_pos, tr, now, false, iw_max_walk, is_slot_combo)
		if wr == "wait" then
			return true
		elseif wr == "skip" then
			if not smart_injected and not state.wave.dynamic then
				state.wave.idx = state.wave.idx + 1
			else
				state.wall_skip_until = now + 0.35
			end
			return true
		end
	end

	if action_id == "sun_strike" and target and tr and not tr.dormant and Entity.IsNPC(target)
		and not tr.invuln and (tr.cyclone_end or 0) <= now and (tr.disable_end or 0) <= now
		and (not state.active_blast or now >= state.active_blast.end_at)
		and NPC.IsTurning(target)
	then
		if not state.ss_turn_wait then
			state.ss_turn_wait = now
		end
		if now - state.ss_turn_wait < 0.16 then
			H.try_attack_or_move(me, target, now)
			return true
		end
	end
	state.ss_turn_wait = nil
	state.invuln_held = false

	local cd_before = Ability.GetCooldown(ent)
	if H.cast_order(me, action_id, target, aim_pos, aim_vec, use_pair) then
		local turn_t = 0
		if (def.target == "point" or def.target == "enemy") and aim_pos and action_id ~= "sun_strike" and action_id ~= "cataclysm" then
			local cfx, cfy = H.hero_forward_2d(me)
			local tx, ty, tl = H.norm2d(aim_pos.x - mp.x, aim_pos.y - mp.y)
			if cfx and tx and tl > 1 then
				local ang = math.acos(H.clamp(cfx * tx + cfy * ty, -1, 1))
				turn_t = H.clamp(ang / 10.5, 0, 0.30)
			end
		end
		state.last_order_at = now
		state.last_cast_at = now
		state.last_combo_cast_at = now
		if action_id == "blink" then
			state.last_blink_at = now
		end
		if action_id == "hex" or action_id == "chaos_meteor" or action_id == "sun_strike" or action_id == "cataclysm" then
			state.no_tornado_until = math.max(state.no_tornado_until or 0, now + 1.85)
		elseif action_id == "atos" or action_id == "gleipnir" or action_id == "abyssal" or action_id == "deafening_blast" or action_id == "ice_wall" or action_id == "emp" then
			state.no_tornado_until = math.max(state.no_tornado_until or 0, now + 0.90)
		end
		if (action_id == "atos" or action_id == "gleipnir") and target then
			state.atos_flight = {
				target = target,
				until_at = now + (dist_to_aim / 1900) + 0.22,
			}
		end
		local w_dx, w_dy = 0, 0
		if action_id == "ice_wall" and aim_vec and aim_vec.start_pos and aim_vec.end_pos then
			w_dx, w_dy = H.norm2d(aim_vec.end_pos.x - aim_vec.start_pos.x, aim_vec.end_pos.y - aim_vec.start_pos.y)
		end
		state.pending_cast = {
			id = action_id,
			started_at = now,
			ent = ent,
			cd = cd_before,
			pos = aim_pos and H.copy_vec(aim_pos) or nil,
			wall_start = (aim_vec and aim_vec.start_pos) and H.copy_vec(aim_vec.start_pos) or nil,
			wall_dx = w_dx,
			wall_dy = w_dy,
			smart_injected = smart_injected,
			retries = (state.wave and not state.wave.dynamic and not smart_injected and state.wave.retry_idx == state.wave.idx) and 1 or 0,
			until_at = now + math.max(0.28, (Ability.GetCastPoint(ent) or 0.05) + turn_t + NetChannel.GetAvgLatency() * 2 + 0.16),
		}
		state.status_key = "ivp_st_cast"
		state.status_detail = H.action_display_name(action_id)
		H.log("cast " .. tostring(action_id))
	end
	return true
end

function H.tick_auto_orbs(me, in_combo, now)
	if not ui.auto_orbs:Get() or state.farm_run then return end
	if state.invoke_q or state.pending_cast or state.wall_turn or H.is_ss_priority_active(now) then return end
	if H.is_hero_channelling(me) then return end
	if now < state.manual_pause_until or now < (state.orb_manual_pause_until or 0) or H.queue_len() >= 2 then return end
	if ui.orb_no_invis:Get() and (NPC.HasState(me, Enum.ModifierState.MODIFIER_STATE_INVISIBLE) or NPC.HasModifier(me, "modifier_invoker_ghost_walk_self") or NPC.HasModifier(me, "modifier_invoker_ghost_walk")) then return end
	local om = ui.orb_mode:Get()
	if om == 0 and in_combo then return end
	if in_combo and (now - (state.last_combo_cast_at or 0)) < 0.80 then return end
	if om == 2 and not in_combo then return end

	local lv = state.orb_lv or H.orb_levels(me)
	local allowed_q = ui.orb_allowed:Get("Quas") and lv.Q > 0
	local allowed_w = ui.orb_allowed:Get("Wex") and lv.W > 0
	local allowed_e = ui.orb_allowed:Get("Exort") and lv.E > 0
	local hp_pct = Entity.GetHealth(me) / math.max(1, Entity.GetMaxHealth(me)) * 100

	local burst_e = state.orb_burst and state.orb_burst.orb == "E" and now <= state.orb_burst.until_at
	local desired = nil
	if (burst_e or NPC.IsAttacking(me) or (now - state.last_atk_launch_at < 0.25)) and ui.exort_attack:Get() and allowed_e then
		desired = "E"
	elseif hp_pct < ui.quas_hp:Get() and allowed_q then
		desired = "Q"
	elseif NPC.IsRunning(me) and allowed_w then
		if not state.moving_since then state.moving_since = now end
		if now - state.moving_since >= ui.wex_walk:Get() then
			desired = "W"
		end
	else
		state.moving_since = nil
		if now >= state.last_cast_at + ui.default_orb_delay:Get() then
			local def_idx = ui.default_orb:Get()
			if def_idx == 0 and allowed_e then desired = "E"
			elseif def_idx == 1 and allowed_q then desired = "Q"
			elseif def_idx == 2 and allowed_w then desired = "W" end
		end
	end
	if not desired then return end
	if state.last_orb_kind == desired then
		if now - state.last_orb_press_at < 0.025 then return end
	else
		local is_e_burst = (desired == "E") and (burst_e or NPC.IsAttacking(me))
		if not is_e_burst and (now - state.last_orb_kind_at < 0.14) then
			return
		end
	end
	local cur = H.active_orbs(me)
	local same = 0
	for _, o in ipairs(cur) do
		if o == desired then same = same + 1 end
	end
	if same >= 3 then
		if state.orb_burst and state.orb_burst.orb == desired then
			state.orb_burst = nil
		end
		return
	end
	local orb_ab = NPC.GetAbility(me, K.ORBS[desired])
	if orb_ab and Ability.GetLevel(orb_ab) > 0 then
		Ability.CastNoTarget(orb_ab, false, false, false, "ivp_autoorb")
		if state.last_orb_kind ~= desired then
			state.last_orb_kind = desired
			state.last_orb_kind_at = now
		end
		state.last_orb_press_at = now
		state.last_orb_switch_at = now
	end
end

function H.try_ghost_purge(me, now)
	if not ui.ghost_purge_save or not ui.ghost_purge_save:Get() then return false end
	if NPC.HasState(me, Enum.ModifierState.MODIFIER_STATE_MUTED) or H.queue_len() >= 3 then return false end
	local needs_purge = NPC.IsSilenced(me) or NPC.HasState(me, Enum.ModifierState.MODIFIER_STATE_ROOTED) or NPC.HasAnyModifier(me, K.DUST_MODS)
	if not needs_purge then return false end
	local mana = NPC.GetMana(me)
	for _, nm in ipairs({ "item_disperser", "item_manta", "item_lotus_orb" }) do
		local it = NPC.GetItem(me, nm, true)
		if it and Item.IsItemEnabled(it) and Ability.GetCooldown(it) <= 0.05 and Ability.IsCastable(it, mana) then
			if nm == "item_manta" then
				Ability.CastNoTarget(it, false, false, false, "ivp_gw")
			else
				Ability.CastTarget(it, me, false, false, false, "ivp_gw")
			end
			state.last_order_at = now
			return true
		end
	end
	return false
end

function H.cast_ghost_walk_escape(me, use_wex, now)
	H.try_ghost_purge(me, now)
	if NPC.IsSilenced(me) then return false end
	local ok = H.can_cast_action(me, "ghost_walk", true)
	if not ok then return false end
	local lv = state.orb_lv or H.orb_levels(me)
	return H.queue_invoke(me, "ghost_walk", false, function()
		H.cast_order(me, "ghost_walk", me, Entity.GetAbsOrigin(me), nil)
		state.ghost_cast_at = GameRules.GetGameTime()
		if use_wex and (lv.W or 0) > 0 then
			local w_ab = NPC.GetAbility(me, K.ORBS.W)
			if w_ab then
				for _ = 1, 3 do Ability.CastNoTarget(w_ab, false, false, false, "ivp_gw") end
			end
		end
	end)
end

function H.try_combo_end_ghost(me, reason, now)
	local mode = ui.combo_end_ghost:Get()
	if mode == 0 or state.combo_ghost_fired or not state.combo_did_cast then return false end
	if state.farm_run or state.invoke_q or H.is_ss_priority_active(now) then return false end
	if H.is_hero_channelling(me) or NPC.IsStunned(me) or NPC.HasState(me, Enum.ModifierState.MODIFIER_STATE_INVISIBLE) then return false end
	local allow = false
	if mode == 1 then
		allow = (reason == "done")
	elseif mode == 2 then
		if reason == "done" or reason == "release" then
			local hp_pct = Entity.GetHealth(me) / math.max(1, Entity.GetMaxHealth(me)) * 100
			if hp_pct <= ui.combo_end_ghost_hp:Get() then
				local mp = Entity.GetAbsOrigin(me)
				for h in pairs(state.enemies) do
					if H.is_target_eligible(h, me) and H.dist2d(mp, Entity.GetAbsOrigin(h)) <= 1100 then
						allow = true
						break
					end
				end
			end
		end
	elseif mode == 3 then
		allow = (reason == "done" or reason == "release")
	end
	if not allow then return false end
	if H.cast_ghost_walk_escape(me, ui.combo_end_ghost_wex:Get(), now) then
		state.combo_ghost_fired = true
		return true
	end
	return false
end

function H.tick_automation(me, in_combo, now)
	if in_combo or state.farm_run or state.invoke_q or state.pending_cast then return end
	if H.is_hero_channelling(me) or NPC.IsStunned(me) then return end
	if H.is_ss_priority_active(now) then return end
	local is_invis = NPC.HasState(me, Enum.ModifierState.MODIFIER_STATE_INVISIBLE)
	local is_silenced = NPC.IsSilenced(me)
	local mp = Entity.GetAbsOrigin(me)
	local hp_pct = Entity.GetHealth(me) / math.max(1, Entity.GetMaxHealth(me)) * 100
	local lv = state.orb_lv or H.orb_levels(me)

	if ui.auto_ghost_hp:Get() and not is_invis and hp_pct <= ui.ghost_hp_pct:Get() then
		local near = false
		for h in pairs(state.enemies) do
			if H.is_target_eligible(h, me) and H.dist2d(mp, Entity.GetAbsOrigin(h)) <= 900 then
				near = true
				break
			end
		end
		if near then
			if H.cast_ghost_walk_escape(me, ui.ghost_wex_after:Get(), now) then
				return
			end
		end
	end
	if not is_invis and H.try_neutral_saves(me, false, now) then return end
	if is_silenced then return end

	if ui.def_tornado:Get() and not is_invis and hp_pct <= ui.def_tornado_hp:Get() then
		local max_r = ui.def_tornado_range:Get()
		local my_team = Entity.GetTeamNum(me)
		local ally_near = false
		for _, h in ipairs(Heroes.GetAll()) do
			if h ~= me and Entity.GetTeamNum(h) == my_team and Entity.IsAlive(h) and H.dist2d(mp, Entity.GetAbsOrigin(h)) <= 850 then
				ally_near = true
				break
			end
		end
		if not ally_near then
			local chaser = nil
			for enemy, tr in pairs(state.enemies) do
				if not tr.immune and not tr.invuln and not tr.taunted and not tr.out_of_game and (tr.hard_lock_end or 0) <= now + 0.25 and tr.disable_end <= now and H.dist2d(mp, Entity.GetAbsOrigin(enemy)) <= max_r then
					chaser = enemy
					break
				end
			end
			if chaser then
				local ok = H.can_cast_action(me, "tornado", true)
				if ok then
					H.queue_invoke(me, "tornado", false, function()
						if H.is_target_eligible(chaser, me) then
							H.cast_order(me, "tornado", chaser, Entity.GetAbsOrigin(chaser), nil)
						end
					end)
					return
				end
			end
		end
	end

	if ui.auto_interrupt:Get() and not is_invis then
		for _, spell_label in ipairs(ui.interrupt_spells:ListEnabled()) do
			local sid = spell_label == "Cold Snap" and "cold_snap" or (spell_label == "Tornado" and "tornado" or nil)
			if sid then
				local ok, ent, def = H.can_cast_action(me, sid, ui.interrupt_invoke:Get())
				if ok and ent then
					local r = H.spell_cast_range(me, ent, def, sid)
					for enemy, tr in pairs(state.enemies) do
						local need_cancel = (ui.interrupt_tp:Get() and tr.channel_tp) or (ui.interrupt_channels:Get() and tr.channel_spell)
						if need_cancel and not tr.immune and not tr.invuln and not tr.taunted and not tr.out_of_game and (tr.hard_lock_end or 0) <= now + 0.15 and H.dist2d(mp, Entity.GetAbsOrigin(enemy)) <= r then
							if sid ~= "cold_snap" or (not tr.linken and not tr.lotus) then
								H.queue_invoke(me, sid, false, function()
									if H.is_target_eligible(enemy, me) then
										H.cast_order(me, sid, enemy, Entity.GetAbsOrigin(enemy), nil)
									end
								end)
								return
							end
						end
					end
				end
			end
		end
	end

	if ui.auto_dispel:Get() and not is_invis then
		local ok, ent, def = H.can_cast_action(me, "tornado", ui.dispel_invoke:Get())
		if ok and ent then
			local r = math.min(ui.dispel_range:Get(), H.spell_cast_range(me, ent, def, "tornado"))
			local lat = NetChannel.GetAvgLatency()
			for enemy, tr in pairs(state.enemies) do
				if tr.dispel_buff and not tr.immune and not tr.invuln and not tr.taunted and not tr.out_of_game and (tr.hard_lock_end or 0) <= now + 0.25 and (tr.cc_end or 0) <= now + 0.35 and not tr.dormant and H.dist2d(mp, Entity.GetAbsOrigin(enemy)) <= r then
					H.queue_invoke(me, "tornado", false, function()
						if H.is_target_eligible(enemy, me) then
							local aim = H.predict_intercept(me, enemy, 1000, 0.05 + lat, GameRules.GetGameTime()) or Entity.GetAbsOrigin(enemy)
							H.cast_order(me, "tornado", enemy, aim, nil)
						end
					end)
					return
				end
			end
		end
	end

	if ui.auto_alacrity:Get() and not is_invis and now >= state.manual_pause_until then
		local mana_pct = NPC.GetMana(me) / math.max(1, NPC.GetMaxMana(me)) * 100
		if mana_pct >= ui.alacrity_mana:Get() then
			local ok = H.can_cast_action(me, "alacrity", ui.alacrity_invoke:Get())
			if ok then
				local best_tgt, best_dmg = nil, -1
				local my_team = Entity.GetTeamNum(me)
				local function has_hostile_near(u)
					local up = Entity.GetAbsOrigin(u)
					if not up then return false end
					for h, htr in pairs(state.enemies) do
						if H.is_target_eligible(h, me) and not htr.dormant and H.dist2d(up, Entity.GetAbsOrigin(h)) <= 850 then
							return true
						end
					end
					for _, nu in ipairs(NPCs.GetAll() or {}) do
						if Entity.IsAlive(nu) and Entity.GetTeamNum(nu) ~= my_team then
							if (NPC.IsTower(nu) or (NPC.IsRoshan and NPC.IsRoshan(nu))) and H.dist2d(up, Entity.GetAbsOrigin(nu)) <= 850 then
								return true
							end
						end
					end
					return false
				end
				if ui.alacrity_ally:Get() then
					for _, ally in ipairs(Heroes.GetAll()) do
						if ally ~= me and Entity.GetTeamNum(ally) == my_team and Entity.IsAlive(ally) and not NPC.IsIllusion(ally)
							and not NPC.HasModifier(ally, "modifier_invoker_alacrity") and NPC.IsAttacking(ally)
							and H.dist2d(mp, Entity.GetAbsOrigin(ally)) <= 700 and has_hostile_near(ally)
						then
							local td = NPC.GetTrueDamage(ally) or 0
							if td > best_dmg then
								best_dmg = td
								best_tgt = ally
							end
						end
					end
				end
				if not best_tgt and not NPC.HasModifier(me, "modifier_invoker_alacrity") and NPC.IsAttacking(me) and has_hostile_near(me) then
					best_tgt = me
				end
				if best_tgt then
					H.queue_invoke(me, "alacrity", false, function()
						if Entity.IsAlive(best_tgt) then
							H.cast_order(me, "alacrity", best_tgt, Entity.GetAbsOrigin(best_tgt), nil)
						end
					end)
					return
				end
			end
		end
	end
end

function H.dynamic_opener_pair(me)
	local lv = state.orb_lv or H.orb_levels(me)
	local orb_sum = (lv.Q or 0) + (lv.W or 0) + (lv.E or 0)
	local pref
	if lv.W == 0 then
		pref = { "cold_snap", "forge_spirit", "ice_wall" }
	elseif lv.E == 0 or lv.W >= lv.E + 2 then
		pref = { "tornado", "emp", "cold_snap", "ice_wall", "alacrity" }
	elseif lv.E >= lv.W + 2 then
		if orb_sum < 12 then
			pref = { "cold_snap", "tornado", "forge_spirit", "chaos_meteor", "ice_wall", "alacrity" }
		else
			pref = { "tornado", "chaos_meteor", "cold_snap", "ice_wall", "emp", "deafening_blast" }
		end
	else
		pref = { "tornado", "emp", "cold_snap", "chaos_meteor", "ice_wall", "deafening_blast" }
	end
	local want = {}
	local good_abs = {}
	for _, sid in ipairs(pref) do
		local def = K.SPELLS[sid]
		if def and H.recipe_learned(def.recipe, lv) and H.dyn_spell_allowed(sid) then
			good_abs[def.ability] = true
			local ab = NPC.GetAbility(me, def.ability)
			if ab and Ability.GetCooldown(ab) <= 0.20 and want[1] ~= sid and want[2] ~= sid then
				want[#want + 1] = sid
				if #want >= 2 then break end
			end
		end
	end
	if #want < 2 then
		for _, sid in ipairs(pref) do
			local def = K.SPELLS[sid]
			if def and H.recipe_learned(def.recipe, lv) and H.dyn_spell_allowed(sid) then
				good_abs[def.ability] = true
				if want[1] ~= sid and want[2] ~= sid then
					want[#want + 1] = sid
					if #want >= 2 then break end
				end
			end
		end
	end
	return want, good_abs
end

function H.tick_precast(me, in_combo, now)
	if in_combo or state.farm_run or state.invoke_q or state.pending_cast then return end
	if H.is_hero_channelling(me) or NPC.IsStunned(me) then return end
	if H.is_ss_priority_active(now) then return end
	if now < state.manual_pause_until or now < (state.orb_manual_pause_until or 0) or now < (state.precast_pause_until or 0) or H.queue_len() >= 2 then return end
	local pm = ui.precast_mode:Get()
	if pm == 0 then return end
	if pm == 1 and not ui.precast_key:IsDown() then return end
	if NPC.HasState(me, Enum.ModifierState.MODIFIER_STATE_INVISIBLE) and pm ~= 1 then
		if not (NPC.HasModifier(me, "modifier_invoker_ghost_walk_self") or NPC.HasModifier(me, "modifier_invoker_ghost_walk")) then return end
		if now - (state.ghost_cast_at or 0) < 0.45 then return end
	end
	if pm == 3 then
		local mp = Entity.GetAbsOrigin(me)
		local combat_r = math.max(1500, ui.target_radius:Get() + 350)
		local near_combat = false
		for h, htr in pairs(state.enemies) do
			if H.is_target_eligible(h, me) and not NPC.IsIllusion(h) and not htr.dormant then
				local hp = H.target_pos(h, htr)
				if hp and H.dist2d(mp, hp) <= combat_r then
					near_combat = true
					break
				end
			end
		end
		if not near_combat then return end
	end
	local inv_ab = NPC.GetAbility(me, "invoker_invoke")
	if not inv_ab or Ability.GetCooldown(inv_ab) > 0.05 then return end

	local lv = state.orb_lv or H.orb_levels(me)
	local want = {}
	if state.active_slot == 0 then
		local dyn_want, good_abs = H.dynamic_opener_pair(me)
		if #dyn_want == 0 then return end
		local orb_sum = (lv.Q or 0) + (lv.W or 0) + (lv.E or 0)
		if (pm == 2 or pm == 3) and orb_sum < 16 then
			local d_name, f_name = H.slot_names(me)
			local function slot_ready_opener(aname)
				if not aname or not good_abs[aname] then return false end
				local ab = NPC.GetAbility(me, aname)
				return ab ~= nil and Ability.GetCooldown(ab) <= 4.0
			end
			if slot_ready_opener(d_name) and slot_ready_opener(f_name) then return end
			for _, sid in ipairs(dyn_want) do
				if not H.is_invoked(me, K.SPELLS[sid].ability) then
					H.queue_invoke(me, sid, false)
					return
				end
			end
			return
		end
		want = dyn_want
	else
		local sl = state.slots[state.active_slot]
		if sl and sl.actions then
			for _, aid in ipairs(sl.actions) do
				if K.SPELLS[aid] and H.recipe_learned(K.SPELLS[aid].recipe, lv) then
					local id_map = (aid == "cataclysm") and "sun_strike" or aid
					local ab = NPC.GetAbility(me, K.SPELLS[id_map].ability)
					if ab and Ability.GetCooldown(ab) <= 0.15 and want[1] ~= id_map and want[2] ~= id_map then
						want[#want + 1] = id_map
						if #want >= 2 then break end
					end
				end
			end
		end
	end
	if #want == 0 then return end
	if #want == 1 then
		local inv, sidx = H.is_invoked(me, K.SPELLS[want[1]].ability)
		if not inv or (ui.precast_d:Get() and sidx ~= 3) then
			H.queue_invoke(me, want[1], ui.precast_d:Get())
		end
		return
	end
	local s1, s2 = want[1], want[2]
	local d_name, f_name = H.slot_names(me)
	local a1, a2 = K.SPELLS[s1].ability, K.SPELLS[s2].ability
	if ui.precast_d:Get() then
		if d_name == a1 and f_name == a2 then return end
		if d_name ~= a2 and d_name ~= a1 then
			H.queue_invoke(me, s2, false)
		elseif d_name == a2 then
			H.queue_invoke(me, s1, true)
		elseif f_name ~= a2 then
			H.queue_invoke(me, s2, false)
		end
	else
		if (d_name == a1 or f_name == a1) and (d_name == a2 or f_name == a2) then return end
		if d_name ~= a1 and f_name ~= a1 then
			H.queue_invoke(me, s1, false)
		elseif d_name ~= a2 and f_name ~= a2 then
			H.queue_invoke(me, s2, false)
		end
	end
end

function H.tick_binds(me, now)
	if Input.IsInputCaptured() then return end
	if ui.builder_key:IsPressed() then
		state.builder_open = not state.builder_open
		if state.builder_open then
			state.builder_slot = H.clamp(state.active_slot or 0, 0, ui.slot_count:Get())
		end
	end
	if ui.slot_bind_d:IsPressed() then
		state.active_slot = 0
		H.reset_combo_run()
		H.save_store()
	end
	for i = 1, ui.slot_count:Get() do
		if ui.slot_binds[i]:IsPressed() then
			state.active_slot = i
			H.reset_combo_run()
			H.save_store()
		end
	end
	if ui.bind_self_ghost:IsPressed() then
		H.try_ghost_purge(me, now)
		local ok = H.can_cast_action(me, "ghost_walk", true)
		if ok then
			H.queue_invoke(me, "ghost_walk", false, function()
				H.cast_order(me, "ghost_walk", me, Entity.GetAbsOrigin(me), nil)
				state.ghost_cast_at = GameRules.GetGameTime()
				if ui.self_ghost_wex:Get() and (state.orb_lv and state.orb_lv.W or 0) > 0 then
					local w_ab = NPC.GetAbility(me, K.ORBS.W)
					if w_ab then
						for _ = 1, 3 do Ability.CastNoTarget(w_ab, false, false, false, "ivp_gw") end
					end
				end
			end)
		end
		return
	end
	if ui.bind_self_alacrity:IsPressed() then
		local ok = H.can_cast_action(me, "alacrity", true)
		if ok then
			H.queue_invoke(me, "alacrity", false, function()
				H.cast_order(me, "alacrity", me, Entity.GetAbsOrigin(me), nil)
			end)
		end
		return
	end
	for _, id in ipairs(K.BIND_SPELLS) do
		if ui.spell_binds[id]:IsPressed() then
			if id == "cataclysm" and not H.has_scepter(me) then
				return
			end
			local mode_ctl = ui.spell_bind_modes[id]
			local mode = mode_ctl and mode_ctl:Get() or 0
			local quick = (mode == 1) or (mode == 0 and ui.spell_bind_quick:Get())
			local cpos = Input.GetWorldCursorPos()
			local inv_id = (id == "cataclysm") and "sun_strike" or id
			H.queue_invoke(me, inv_id, ui.precast_d:Get(), function()
				if not quick then return end
				local ok, ent, def = H.can_cast_action(me, id, false)
				if not ok or not ent then return end
				local tgt = nil
				if def.target == "enemy" then
					tgt = Input.GetNearestHeroToCursor(Entity.GetTeamNum(me), Enum.TeamType.TEAM_ENEMY)
					if not H.is_target_eligible(tgt, me) then return end
				elseif def.target == "self" or def.target == "cataclysm" then
					tgt = me
				end
				if id == "ice_wall" and not H.has_quas_scepter(me) and ui.sb_wall_angled:Get() and cpos then
					if not H.ice_wall_hits_now(me, cpos, false) then
						state.quick_wall = { pos = H.copy_vec(cpos), expire_at = GameRules.GetGameTime() + 0.70 }
						return
					end
				end
				H.cast_order(me, id, tgt, cpos or Entity.GetAbsOrigin(me), nil)
			end)
			return
		end
	end
end

function H.ensure_render()
	if not R.font_b then
		R.font_b = Render.LoadFont("Inter", Enum.FontCreate.FONTFLAG_ANTIALIAS, Enum.FontWeight.BOLD)
		R.font_n = Render.LoadFont("Inter", Enum.FontCreate.FONTFLAG_ANTIALIAS, Enum.FontWeight.NORMAL)
	end
end

function H.img(path)
	if not path then return nil end
	local h = R.imgs[path]
	if h == nil then
		h = Render.LoadImage(path)
		R.imgs[path] = h
	end
	return h
end

function H.draw_action_icon(aid, x, y, sz, rounding, gray, alpha)
	local col = Color(255, 255, 255, alpha or 255)
	local gs = gray or 0
	local rnd = rounding or 0
	local pair = K.PAIRED_ITEMS and K.PAIRED_ITEMS[aid]
	if pair then
		local ihl = H.img(pair.left_icon)
		local ihr = H.img(pair.right_icon)
		local hw = math.floor(sz * 0.5)
		local rw = sz - hw
		if ihl then
			Render.Image(ihl, Vec2(x, y), Vec2(hw, sz), col, rnd, Enum.DrawFlags.RoundCornersLeft, Vec2(0, 0), Vec2(0.5, 1), gs)
		end
		if ihr then
			Render.Image(ihr, Vec2(x + hw, y), Vec2(rw, sz), col, rnd, Enum.DrawFlags.RoundCornersRight, Vec2(0.5, 0), Vec2(1, 1), gs)
		end
		Render.FilledRect(Vec2(x + hw, y + 1), Vec2(x + hw + 1, y + sz - 1), Color(16, 18, 22, math.min(220, alpha or 255)))
		return ihl ~= nil or ihr ~= nil
	end
	local ih = H.img(H.action_icon(aid))
	if ih then
		Render.Image(ih, Vec2(x, y), Vec2(sz, sz), col, rnd, Enum.DrawFlags.RoundCornersAll, Vec2(0, 0), Vec2(1, 1), gs)
		return true
	end
	return false
end

function H.primary_color()
	if Menu and Menu.Style then
		local c = Menu.Style("primary")
		if c then return c end
	end
	return Color(255, 78, 165, 255)
end

function H.register_hit(x, y, w, h, kind, payload)
	R.hitboxes[#R.hitboxes + 1] = { x = x, y = y, w = w, h = h, kind = kind, payload = payload }
end

function H.refresh_inv_rects(scr, now)
	if (now - R.inv_rects_at < 0.65) and R.inv_rects_w == scr.x then return end
	R.inv_rects_at = now
	R.inv_rects_w = scr.x
	R.inv_rects = {}
	local hud = Panorama.GetPanelByPath({ "DotaHud", "Hud", "HUDElements", "lower_hud" })
	for slot = 0, 5 do
		local name = "inventory_slot_" .. slot
		local p = hud and hud:FindChildTraverse(name) or Panorama.GetPanelByName(name, false)
		if p and p:IsValid() and p:IsVisible() then
			local b = p:GetBounds()
			if b and b.w and b.w > 12 and b.h > 12 and b.x >= 0 and b.x < scr.x and b.y >= 0 and b.y < scr.y then
				R.inv_rects[slot] = { x = b.x, y = b.y, w = b.w, h = b.h }
			end
		end
	end
end

function H.draw_inventory_badges(me, scr, now)
	if not ui.inv_item_badges:Get() or Menu.Opened() then return end
	H.refresh_inv_rects(scr, now)
	local accent = H.primary_color()
	local fsz = math.max(10, math.floor(scr.y / 96))
	local on_lbl = L("ivp_badge_on")
	local off_lbl = L("ivp_badge_off")
	local bw_fixed = math.max(28, math.floor(math.max(Render.TextSize(R.font_b, fsz, on_lbl).x, Render.TextSize(R.font_b, fsz, off_lbl).x) + 8))
	local alt_down = ui.inv_hotkey_toggle:Get() and Input.IsKeyDown(Enum.ButtonCode.KEY_LALT)
	for slot = 0, 5 do
		local b = R.inv_rects[slot]
		local it = NPC.GetItemByIndex(me, slot)
		if b and it then
			local info = K.HUD_ITEM_MAP[Ability.GetName(it)]
			if info then
				local on = H.is_hud_item_enabled(info.id, info.kind)
				local lbl = on and on_lbl or off_lbl
				local tsz = Render.TextSize(R.font_b, fsz, lbl)
				local bw = bw_fixed
				local bh = math.max(14, math.floor(tsz.y + 3))
				local bx = math.floor(b.x + b.w - bw - 1)
				local by = math.floor(b.y + 1)
				local hov = Input.IsCursorInRect(bx - 2, by - 2, bw + 4, bh + 4)
				Render.FilledRect(Vec2(bx, by), Vec2(bx + bw, by + bh), Color(10, 12, 16, 230), 3, Enum.DrawFlags.RoundCornersAll)
				if hov then
					Render.Rect(Vec2(bx, by), Vec2(bx + bw, by + bh), accent, 3, Enum.DrawFlags.RoundCornersAll, 1)
				end
				local tc = on and accent or Color(235, 235, 240, 235)
				Render.Text(R.font_b, fsz, lbl, Vec2(bx + (bw - tsz.x) * 0.5, by + (bh - tsz.y) * 0.5), tc)
				if alt_down then
					H.register_hit(b.x, b.y, b.w, b.h, "toggle_inv_item", { id = info.id, kind = info.kind })
				else
					H.register_hit(bx - 2, by - 2, bw + 4, bh + 4, "toggle_inv_item", { id = info.id, kind = info.kind })
				end
			end
		end
	end
end

function H.draw_ability_indicator(me)
	if not ui.hud_ability_ind:Get() then return end
	if ui.hide_under_menu:Get() and Menu.Opened() then return end
	local d_name = state.d_name
	local f_name = state.f_name
	if not d_name and not f_name then
		d_name, f_name = H.slot_names(me)
	end
	local d_id, f_id = nil, nil
	for id, def in pairs(K.SPELLS) do
		if id ~= "cataclysm" then
			if def.ability == d_name then d_id = id end
			if def.ability == f_name then f_id = id end
		end
	end
	local q_id = state.invoke_q and state.invoke_q.spell_id or nil
	if not d_id and not f_id and not q_id then return end
	local mp = Entity.GetAbsOrigin(me)
	local hbo = (NPC.GetHealthBarOffset and NPC.GetHealthBarOffset(me, true)) or 210
	hbo = H.clamp(tonumber(hbo) or 210, 140, 360)
	local sp, vis = Render.WorldToScreen(Vector(mp.x, mp.y, mp.z + hbo))
	if not vis or not sp then return end
	local sz = 20
	local cnt = (d_id and 1 or 0) + (f_id and 1 or 0) + (q_id and 1 or 0)
	local total_w = cnt * sz + math.max(0, cnt - 1) * 3 + 8
	local box_h = sz + 6
	local sx = math.floor(sp.x - total_w * 0.5)
	local sy = math.floor(sp.y - 72)
	Render.FilledRect(Vec2(sx, sy), Vec2(sx + total_w, sy + box_h), Color(14, 16, 18, 205), 5, Enum.DrawFlags.RoundCornersAll)
	Render.Rect(Vec2(sx, sy), Vec2(sx + total_w, sy + box_h), Color(255, 255, 255, 42), 5, Enum.DrawFlags.RoundCornersAll, 1)
	local cx = sx + 4
	for _, sid in ipairs({ d_id, f_id }) do
		if sid then
			local ih = H.img(K.SPELLS[sid].icon)
			if ih then
				Render.Image(ih, Vec2(cx, sy + 3), Vec2(sz, sz), Color(255, 255, 255, 255), 3, Enum.DrawFlags.RoundCornersAll, Vec2(0, 0), Vec2(1, 1), 0)
			end
			cx = cx + sz + 2
		end
	end
	if q_id then
		local ih = H.img(K.SPELLS[q_id].icon)
		if ih then
			Render.Image(ih, Vec2(cx + 2, sy + 3), Vec2(sz, sz), Color(255, 220, 120, 255), 3, Enum.DrawFlags.RoundCornersAll, Vec2(0, 0), Vec2(1, 1), 0)
			Render.Rect(Vec2(cx + 2, sy + 3), Vec2(cx + 2 + sz, sy + 3 + sz), Color(255, 200, 80, 240), 3, Enum.DrawFlags.RoundCornersAll, 1.5)
		end
	end
end

function H.draw_spell_bar(me, scr)
	if not ui.cd_panel:Get() then return end
	if ui.hide_under_menu:Get() and Menu.Opened() then return end
	local sc = ui.cd_scale:Get() / 100
	local sz = math.floor(32 * sc)
	local gap = math.floor(4 * sc)
	local pad = math.floor(6 * sc)
	local style = ui.cd_style:Get()
	local round_bg = (style == 0 and 2) or (style == 1 and 8) or 6
	local round_icon = (style == 0 and 0) or (style == 1 and 12) or 5
	local ext = ui.cd_format:Get() == 1
	local extra_h = ext and math.floor(11 * sc) or 0
	local levels = state.orb_lv or H.orb_levels(me)
	local only_cd = ui.cd_filter:Get() == 1
	local d_nm, f_nm = state.d_name, state.f_name

	local visible_spells = {}
	for _, id in ipairs(K.BAR_SPELLS) do
		local def = K.SPELLS[id]
		local ab = NPC.GetAbility(me, def.ability)
		local cd = ab and Ability.GetCooldown(ab) or 0
		if not only_cd or cd > 0.05 then
			visible_spells[#visible_spells + 1] = id
		end
	end
	if #visible_spells == 0 then return end

	local orient = ui.cd_orient:Get()
	local cols = (orient == 0 and #visible_spells) or (orient == 1 and 1) or math.min(5, #visible_spells)
	local rows = math.ceil(#visible_spells / math.max(1, cols))
	local cell_h = sz + extra_h
	local w = pad * 2 + cols * sz + (cols - 1) * gap
	local h = pad * 2 + rows * cell_h + (rows - 1) * gap
	if not state.cd_pos then
		state.cd_pos = { x = math.floor((scr.x - w) * 0.5), y = math.floor(scr.y - h - 185) }
	end
	local px = H.clamp(math.floor(state.cd_pos.x), 8, math.max(8, scr.x - w - 8))
	local py = H.clamp(math.floor(state.cd_pos.y), 8, math.max(8, scr.y - h - 8))
	Render.Blur(Vec2(px, py), Vec2(px + w, py + h), 0.9, 0.9, round_bg, Enum.DrawFlags.RoundCornersAll)
	Render.FilledRect(Vec2(px, py), Vec2(px + w, py + h), Color(14, 16, 18, 200), round_bg, Enum.DrawFlags.RoundCornersAll)
	Render.Rect(Vec2(px, py), Vec2(px + w, py + h), Color(255, 255, 255, 28), round_bg, Enum.DrawFlags.RoundCornersAll, 1)
	H.register_hit(px, py, w, h, "drag_cd", { ox = px, oy = py })

	for i, id in ipairs(visible_spells) do
		local def = K.SPELLS[id]
		local c = (i - 1) % cols
		local r = math.floor((i - 1) / cols)
		local ix = px + pad + c * (sz + gap)
		local iy = py + pad + r * (cell_h + gap)
		local ab = NPC.GetAbility(me, def.ability)
		local learned = H.recipe_learned(def.recipe, levels)
		local inv_slot = (d_nm == def.ability and 3) or (f_nm == def.ability and 4) or nil
		local inv = learned and (inv_slot ~= nil)
		local queuing = state.invoke_q and state.invoke_q.spell_id == id
		local cd = ab and Ability.GetCooldown(ab) or 0
		local ih = H.img(def.icon)
		local hov = Input.IsCursorInRect(ix, iy, sz, sz)
		if ih then
			Render.Image(ih, Vec2(ix, iy), Vec2(sz, sz), Color(255, 255, 255, learned and 255 or 130), round_icon, Enum.DrawFlags.RoundCornersAll, Vec2(0, 0), Vec2(1, 1), learned and 0.0 or 1.0)
		end
		if queuing then
			Render.Rect(Vec2(ix, iy), Vec2(ix + sz, iy + sz), Color(255, 205, 80, 240), round_icon, Enum.DrawFlags.RoundCornersAll, 1.5)
		elseif inv then
			Render.Rect(Vec2(ix, iy), Vec2(ix + sz, iy + sz), Color(111, 214, 111, 225), round_icon, Enum.DrawFlags.RoundCornersAll, 1.5)
		elseif hov then
			Render.Rect(Vec2(ix, iy), Vec2(ix + sz, iy + sz), Color(255, 255, 255, 165), round_icon, Enum.DrawFlags.RoundCornersAll, 1)
		end
		if learned and cd > 0.05 and ui.cd_show_cd:Get() then
			Render.FilledRect(Vec2(ix, iy), Vec2(ix + sz, iy + sz), Color(0, 0, 0, 155), round_icon, Enum.DrawFlags.RoundCornersAll)
			local txt = cd >= 10 and string.format("%d", math.ceil(cd)) or string.format("%.1f", cd)
			local tsz = Render.TextSize(R.font_b, math.floor(11 * sc), txt)
			Render.Text(R.font_b, math.floor(11 * sc), txt, Vec2(ix + (sz - tsz.x) * 0.5, iy + (sz - tsz.y) * 0.5), Color(240, 240, 242, 255))
		end
		if ext then
			local sub = inv and (inv_slot == 3 and "D" or "F") or table.concat(def.recipe)
			local ssz = Render.TextSize(R.font_n, math.floor(9 * sc), sub)
			local sc_col = inv and Color(111, 214, 111, 255) or Color(168, 174, 184, 230)
			Render.Text(R.font_n, math.floor(9 * sc), sub, Vec2(ix + (sz - ssz.x) * 0.5, iy + sz + math.floor(1 * sc)), sc_col)
		end
		if ui.cd_click_invoke:Get() and learned then
			H.register_hit(ix, iy, sz, sz, "invoke_spell", id)
		end
	end
end

function H.draw_combo_bar(me, scr)
	if not ui.combo_bar:Get() then return end
	if ui.hide_under_menu:Get() and Menu.Opened() then return end
	local sc = ui.combo_bar_scale:Get() / 100
	local count = ui.slot_count:Get()
	local btn_w = math.floor(24 * sc)
	local btn_h = math.floor(24 * sc)
	local gap = math.floor(4 * sc)
	local pad = math.floor(6 * sc)
	local status_h = ui.combo_bar_status:Get() and math.floor(18 * sc) or 0
	local sl_cur = state.active_slot > 0 and state.slots[state.active_slot] or nil
	local show_prev = ui.combo_bar_preview:Get() and sl_cur and sl_cur.actions and #sl_cur.actions > 0
	local prev_h = show_prev and math.floor(20 * sc) or 0
	local w = pad * 2 + (count + 2) * btn_w + (count + 1) * gap
	local h = pad * 2 + btn_h + status_h + prev_h
	if not state.bar_pos then
		state.bar_pos = { x = 36, y = 240 }
	end
	local px = H.clamp(math.floor(state.bar_pos.x), 8, math.max(8, scr.x - w - 8))
	local py = H.clamp(math.floor(state.bar_pos.y), 8, math.max(8, scr.y - h - 8))
	Render.Blur(Vec2(px, py), Vec2(px + w, py + h), 0.9, 0.9, 8, Enum.DrawFlags.RoundCornersAll)
	Render.FilledRect(Vec2(px, py), Vec2(px + w, py + h), Color(14, 16, 18, 200), 8, Enum.DrawFlags.RoundCornersAll)
	Render.Rect(Vec2(px, py), Vec2(px + w, py + h), Color(255, 255, 255, 28), 8, Enum.DrawFlags.RoundCornersAll, 1)
	H.register_hit(px, py, w, h, "drag_bar", { ox = px, oy = py })

	local fsz = math.floor(12 * sc)
	for idx = 0, count do
		local bx = px + pad + idx * (btn_w + gap)
		local by = py + pad
		local active = state.active_slot == idx
		local bg = active and Color(111, 214, 111, 75) or Color(255, 255, 255, 18)
		Render.FilledRect(Vec2(bx, by), Vec2(bx + btn_w, by + btn_h), bg, 5, Enum.DrawFlags.RoundCornersAll)
		Render.Rect(Vec2(bx, by), Vec2(bx + btn_w, by + btn_h), active and Color(111, 214, 111, 220) or Color(255, 255, 255, 32), 5, Enum.DrawFlags.RoundCornersAll, 1)
		local lbl = idx == 0 and "D" or tostring(idx)
		local tsz = Render.TextSize(R.font_b, fsz, lbl)
		Render.Text(R.font_b, fsz, lbl, Vec2(bx + (btn_w - tsz.x) * 0.5, by + (btn_h - tsz.y) * 0.5), Color(240, 240, 242, 255))
		H.register_hit(bx, by, btn_w, btn_h, "select_slot", idx)
	end

	local ex = px + pad + (count + 1) * (btn_w + gap)
	local ey = py + pad
	local e_bg = state.builder_open and Color(102, 181, 255, 80) or Color(255, 255, 255, 18)
	Render.FilledRect(Vec2(ex, ey), Vec2(ex + btn_w, ey + btn_h), e_bg, 5, Enum.DrawFlags.RoundCornersAll)
	local elbl = "+"
	local esz = Render.TextSize(R.font_b, fsz, elbl)
	Render.Text(R.font_b, fsz, elbl, Vec2(ex + (btn_w - esz.x) * 0.5, ey + (btn_h - esz.y) * 0.5), Color(240, 240, 242, 255))
	H.register_hit(ex, ey, btn_w, btn_h, "toggle_builder", true)

	local cur_y = py + pad + btn_h
	if status_h > 0 then
		local sn = state.active_slot == 0 and L("ivp_hud_dyn") or (L("ivp_hud_slot") .. " " .. state.active_slot)
		local mode_txt = ""
		if sl_cur then
			local si_tag = (sl_cur.smart_items ~= false) and L("ivp_hud_smart_items_on") or L("ivp_hud_smart_items_off")
			mode_txt = " | " .. (sl_cur.timed and L("ivp_hud_timed") or L("ivp_hud_strict")) .. " | " .. si_tag
		end
		local det = state.status_detail ~= "" and (": " .. state.status_detail) or ""
		local st_line = sn .. mode_txt .. " | " .. L(state.status_key) .. det
		Render.PushClip(Vec2(px + pad, cur_y), Vec2(px + w - pad, cur_y + status_h), false)
		Render.Text(R.font_n, math.floor(11 * sc), st_line, Vec2(px + pad, cur_y + math.floor(3 * sc)), Color(180, 184, 190, 255))
		Render.PopClip()
		cur_y = cur_y + status_h
	end
	if show_prev then
		local psz = math.floor(16 * sc)
		local pgap = math.floor(3 * sc)
		Render.PushClip(Vec2(px + pad, cur_y), Vec2(px + w - pad, cur_y + prev_h), false)
		for i, aid in ipairs(sl_cur.actions) do
			local ix = px + pad + (i - 1) * (psz + pgap)
			local iy = cur_y + math.floor(2 * sc)
			if H.draw_action_icon(aid, ix, iy, psz, 3, 0, 255) then
				local cur_step = state.wave and not state.wave.dynamic and state.wave.idx == i
				if cur_step then
					Render.Rect(Vec2(ix, iy), Vec2(ix + psz, iy + psz), Color(111, 214, 111, 235), 3, Enum.DrawFlags.RoundCornersAll, 1.5)
				end
			end
		end
		Render.PopClip()
	end
end

function H.queue_drop_target(bq, mx, from_idx)
	local step = bq.qsz + bq.gap
	local gap_idx = H.clamp(math.floor((mx - bq.x0 + step * 0.5) / step), 0, bq.count)
	local to_idx = (gap_idx >= from_idx) and gap_idx or (gap_idx + 1)
	return gap_idx, H.clamp(to_idx, 1, bq.count)
end

function H.finish_drag(mx, my)
	local dq = R.drag
	if not dq then return false end
	R.drag = nil
	if dq.kind == "reorder_queue" then
		local sl = state.slots[dq.slot]
		local bq = R.builder_queue
		if sl and sl.actions and bq and bq.slot == dq.slot and bq.count == #sl.actions and bq.count > 0 then
			if dq.from_idx >= 1 and dq.from_idx <= #sl.actions then
				local q_mid_y = bq.y0 + bq.qh * 0.5
				if math.abs(my - q_mid_y) <= math.max(90, bq.qh * 2.6) then
					local _, to_idx = H.queue_drop_target(bq, mx, dq.from_idx)
					if to_idx ~= dq.from_idx then
						local test, valid = H.build_reordered_actions(sl.actions, dq.from_idx, to_idx)
						if valid then
							sl.actions = test
							state.slots_customized = true
							H.save_store()
						end
					end
				end
			end
		end
		return true
	else
		local dx = mx - dq.sx
		local dy = my - dq.sy
		if dq.kind == "drag_cd" then
			state.cd_pos = { x = dq.ox + dx, y = dq.oy + dy }
		elseif dq.kind == "drag_bar" then
			state.bar_pos = { x = dq.ox + dx, y = dq.oy + dy }
		elseif dq.kind == "drag_builder" then
			state.builder_pos = { x = dq.ox + dx, y = dq.oy + dy }
		end
		H.save_store()
		return true
	end
end

function H.draw_builder(me, scr)
	if not state.builder_open then
		R.builder_rect = nil
		R.builder_queue = nil
		return
	end
	local sc = ui.builder_scale:Get() / 100
	local count = ui.slot_count:Get()
	if state.builder_slot > count then
		state.builder_slot = count
	end
	local pad = math.floor(10 * sc)
	local gap = math.floor(5 * sc)
	local isz = math.floor(32 * sc)
	local cols = 10
	local tw = math.floor(24 * sc)
	local th = math.floor(22 * sc)
	local tab_gap = math.floor(3 * sc)
	local w = math.max(math.floor(420 * sc), pad * 2 + cols * isz + (cols - 1) * gap, pad * 2 + (count + 1) * tw + count * tab_gap)
	local h = math.floor(355 * sc)
	if not state.builder_pos then
		state.builder_pos = { x = math.floor((scr.x - w) * 0.5), y = math.floor((scr.y - h) * 0.4) }
	end
	local px = H.clamp(math.floor(state.builder_pos.x), 8, math.max(8, scr.x - w - 8))
	local py = H.clamp(math.floor(state.builder_pos.y), 8, math.max(8, scr.y - h - 8))
	R.builder_rect = { x = px, y = py, w = w, h = h }
	Render.Blur(Vec2(px, py), Vec2(px + w, py + h), 0.95, 0.95, 10, Enum.DrawFlags.RoundCornersAll)
	Render.FilledRect(Vec2(px, py), Vec2(px + w, py + h), Color(14, 16, 18, 224), 10, Enum.DrawFlags.RoundCornersAll)
	Render.Rect(Vec2(px, py), Vec2(px + w, py + h), Color(255, 255, 255, 36), 10, Enum.DrawFlags.RoundCornersAll, 1)

	local header_h = math.floor(28 * sc)
	H.register_hit(px, py, w - math.floor(28 * sc), header_h, "drag_builder", { ox = px, oy = py })
	Render.Text(R.font_b, math.floor(13 * sc), L("ivp_hud_builder_title"), Vec2(px + pad, py + math.floor(7 * sc)), Color(240, 240, 242, 255))
	local cx = px + w - pad - math.floor(18 * sc)
	local cy = py + math.floor(5 * sc)
	Render.FilledRect(Vec2(cx, cy), Vec2(cx + math.floor(18 * sc), cy + math.floor(18 * sc)), Color(232, 98, 90, 90), 4, Enum.DrawFlags.RoundCornersAll)
	Render.Text(R.font_b, math.floor(11 * sc), "X", Vec2(cx + math.floor(5 * sc), cy + math.floor(2 * sc)), Color(240, 240, 242, 255))
	H.register_hit(cx, cy, math.floor(18 * sc), math.floor(18 * sc), "toggle_builder", false)

	local y = py + header_h + math.floor(4 * sc)
	for i = 0, count do
		local tx = px + pad + i * (tw + tab_gap)
		local sel = state.builder_slot == i
		local is_dyn = (i == 0)
		local t_bg = is_dyn and (sel and Color(225, 92, 62, 105) or Color(225, 92, 62, 28)) or (sel and Color(111, 214, 111, 80) or Color(255, 255, 255, 18))
		local t_bdr = is_dyn and (sel and Color(245, 118, 76, 240) or Color(235, 110, 72, 100)) or (sel and Color(111, 214, 111, 230) or Color(255, 255, 255, 30))
		Render.FilledRect(Vec2(tx, y), Vec2(tx + tw, y + th), t_bg, 5, Enum.DrawFlags.RoundCornersAll)
		Render.Rect(Vec2(tx, y), Vec2(tx + tw, y + th), t_bdr, 5, Enum.DrawFlags.RoundCornersAll, 1)
		local lbl = is_dyn and "D" or tostring(i)
		local ls = Render.TextSize(R.font_b, math.floor(11 * sc), lbl)
		Render.Text(R.font_b, math.floor(11 * sc), lbl, Vec2(tx + (tw - ls.x) * 0.5, y + (th - ls.y) * 0.5), Color(240, 240, 242, 255))
		H.register_hit(tx, y, tw, th, "builder_tab", i)
	end

	y = y + th + math.floor(8 * sc)
	if state.builder_slot == 0 then
		R.builder_queue = nil
		local on_cnt = 0
		for _, entry in ipairs(K.DYN_SPELLS) do
			if ui.dyn_spells:Get(entry.label) then
				on_cnt = on_cnt + 1
			end
		end
		local mh = math.floor(22 * sc)
		local title_txt = L("ivp_hud_dyn_title") .. " (" .. tostring(on_cnt) .. "/" .. tostring(#K.DYN_SPELLS) .. ")"
		Render.Text(R.font_b, math.floor(13 * sc), title_txt, Vec2(px + pad, y + math.floor(3 * sc)), Color(240, 240, 242, 255))
		local all_w = math.floor(88 * sc)
		local all_x = px + w - pad - all_w
		local need_all = on_cnt < #K.DYN_SPELLS
		Render.FilledRect(Vec2(all_x, y), Vec2(all_x + all_w, y + mh), need_all and Color(111, 214, 111, 75) or Color(255, 255, 255, 14), 5, Enum.DrawFlags.RoundCornersAll)
		Render.Rect(Vec2(all_x, y), Vec2(all_x + all_w, y + mh), need_all and Color(111, 214, 111, 210) or Color(255, 255, 255, 28), 5, Enum.DrawFlags.RoundCornersAll, 1)
		local als = Render.TextSize(R.font_b, math.floor(11 * sc), L("ivp_hud_dyn_all"))
		Render.Text(R.font_b, math.floor(11 * sc), L("ivp_hud_dyn_all"), Vec2(all_x + (all_w - als.x) * 0.5, y + (mh - als.y) * 0.5), need_all and Color(240, 240, 242, 255) or Color(150, 154, 162, 220))
		H.register_hit(all_x, y, all_w, mh, "dyn_enable_all", true)
		y = y + mh + math.floor(6 * sc)
		Render.Text(R.font_n, math.floor(11 * sc), L("ivp_hud_dyn_hint"), Vec2(px + pad, y), Color(160, 165, 175, 255))
		y = y + math.floor(18 * sc)

		local dcols = 5
		local drows = math.ceil(#K.DYN_SPELLS / dcols)
		local cg = math.floor(7 * sc)
		local rg = math.floor(12 * sc)
		local cw = math.floor((w - pad * 2 - (dcols - 1) * cg) / dcols)
		local ch = math.floor(82 * sc)
		local dsz = math.floor(48 * sc)
		local grid_w = dcols * cw + (dcols - 1) * cg
		local grid_h = drows * ch + (drows - 1) * rg
		local gx0 = px + math.floor((w - grid_w) * 0.5)
		local rem_h = (py + h - pad) - y
		local gy0 = y + math.max(0, math.floor((rem_h - grid_h) * 0.5))
		local f_lbl = math.floor(10 * sc)
		local f_bdg = math.floor(9 * sc)
		for i, entry in ipairs(K.DYN_SPELLS) do
			local c = (i - 1) % dcols
			local r = math.floor((i - 1) / dcols)
			local bx = gx0 + c * (cw + cg)
			local by = gy0 + r * (ch + rg)
			local on = ui.dyn_spells:Get(entry.label) == true
			local hov = Input.IsCursorInRect(bx, by, cw, ch)
			local bg = on and Color(111, 214, 111, hov and 46 or 24) or Color(232, 98, 90, hov and 42 or 18)
			local bdr = on and Color(111, 214, 111, hov and 245 or 180) or Color(232, 98, 90, hov and 220 or 115)
			Render.FilledRect(Vec2(bx, by), Vec2(bx + cw, by + ch), bg, 6, Enum.DrawFlags.RoundCornersAll)
			Render.Rect(Vec2(bx, by), Vec2(bx + cw, by + ch), bdr, 6, Enum.DrawFlags.RoundCornersAll, hov and 1.5 or 1)
			local ix = bx + math.floor((cw - dsz) * 0.5)
			local iy = by + math.floor(6 * sc)
			H.draw_action_icon(entry.id, ix, iy, dsz, 5, on and 0 or 0.92, on and 255 or 95)
			local btxt = on and L("ivp_badge_on") or L("ivp_badge_off")
			local bsz = Render.TextSize(R.font_b, f_bdg, btxt)
			local bw = bsz.x + math.floor(6 * sc)
			local bh = bsz.y + math.floor(2 * sc)
			local bpx = ix + dsz - bw + math.floor(2 * sc)
			local bpy = iy - math.floor(2 * sc)
			Render.FilledRect(Vec2(bpx, bpy), Vec2(bpx + bw, bpy + bh), on and Color(30, 128, 56, 225) or Color(155, 42, 42, 225), 3, Enum.DrawFlags.RoundCornersAll)
			Render.Text(R.font_b, f_bdg, btxt, Vec2(bpx + math.floor(3 * sc), bpy + math.floor(1 * sc)), Color(245, 245, 248, 255))
			local sname = L("ivp_act_" .. entry.id)
			local nsz = Render.TextSize(R.font_n, f_lbl, sname)
			local ly = iy + dsz + math.floor(5 * sc)
			Render.PushClip(Vec2(bx + 2, ly - 1), Vec2(bx + cw - 2, by + ch - 2), false)
			Render.Text(R.font_n, f_lbl, sname, Vec2(bx + math.max(3, math.floor((cw - nsz.x) * 0.5)), ly), on and Color(235, 238, 242, 255) or Color(145, 148, 156, 220))
			Render.PopClip()
			H.register_hit(bx, by, cw, ch, "toggle_dyn_spell", entry.label)
		end
		return
	end
	local sl = state.slots[state.builder_slot]
	if not sl then
		sl = { timed = true, smart_items = true, actions = {} }
		state.slots[state.builder_slot] = sl
	end

	local mw = math.floor(136 * sc)
	local mh = math.floor(22 * sc)
	Render.FilledRect(Vec2(px + pad, y), Vec2(px + pad + mw, y + mh), sl.timed and Color(111, 214, 111, 70) or Color(255, 190, 90, 70), 5, Enum.DrawFlags.RoundCornersAll)
	Render.Text(R.font_b, math.floor(11 * sc), sl.timed and L("ivp_hud_timed") or L("ivp_hud_strict"), Vec2(px + pad + math.floor(7 * sc), y + math.floor(4 * sc)), Color(240, 240, 242, 255))
	H.register_hit(px + pad, y, mw, mh, "toggle_timed", state.builder_slot)

	local si_on = sl.smart_items ~= false
	local sx = px + pad + mw + math.floor(6 * sc)
	local sw = math.floor(156 * sc)
	Render.FilledRect(Vec2(sx, y), Vec2(sx + sw, y + mh), si_on and Color(102, 181, 255, 75) or Color(255, 175, 80, 75), 5, Enum.DrawFlags.RoundCornersAll)
	Render.Text(R.font_b, math.floor(11 * sc), si_on and L("ivp_hud_smart_items_on") or L("ivp_hud_smart_items_off"), Vec2(sx + math.floor(7 * sc), y + math.floor(4 * sc)), Color(240, 240, 242, 255))
	H.register_hit(sx, y, sw, mh, "toggle_smart_items", state.builder_slot)

	local cl_w = math.floor(74 * sc)
	local cl_x = px + w - pad - cl_w
	Render.FilledRect(Vec2(cl_x, y), Vec2(cl_x + cl_w, y + mh), Color(232, 98, 90, 65), 5, Enum.DrawFlags.RoundCornersAll)
	local cls = Render.TextSize(R.font_b, math.floor(11 * sc), L("ivp_hud_clear"))
	Render.Text(R.font_b, math.floor(11 * sc), L("ivp_hud_clear"), Vec2(cl_x + (cl_w - cls.x) * 0.5, y + math.floor(4 * sc)), Color(240, 240, 242, 255))
	H.register_hit(cl_x, y, cl_w, mh, "clear_slot", state.builder_slot)

	y = y + mh + math.floor(8 * sc)
	Render.Text(R.font_n, math.floor(11 * sc), L("ivp_hud_queue"), Vec2(px + pad, y), Color(160, 165, 175, 255))
	y = y + math.floor(16 * sc)
	local qh = math.floor(40 * sc)
	Render.FilledRect(Vec2(px + pad, y), Vec2(px + w - pad, y + qh), Color(255, 255, 255, 10), 6, Enum.DrawFlags.RoundCornersAll)
	local acts = sl.actions or {}
	local dq = (R.drag and R.drag.kind == "reorder_queue" and R.drag.slot == state.builder_slot) and R.drag or nil
	local d_qsz, d_mx, d_my = isz, 0, 0
	if #acts == 0 then
		R.builder_queue = nil
		Render.Text(R.font_n, math.floor(11 * sc), L("ivp_hud_empty"), Vec2(px + pad + math.floor(8 * sc), y + math.floor(12 * sc)), Color(130, 134, 142, 255))
	else
		local qsz = math.min(isz, math.floor((w - pad * 2 - (#acts - 1) * gap - 8) / math.max(1, #acts)))
		local qx0 = px + pad + math.floor(4 * sc)
		local ay0 = y + math.floor((qh - qsz) * 0.5)
		d_qsz = qsz
		R.builder_queue = { slot = state.builder_slot, x0 = qx0, y0 = y, ay0 = ay0, qsz = qsz, gap = gap, qh = qh, count = #acts }
		for i, aid in ipairs(acts) do
			local ax = qx0 + (i - 1) * (qsz + gap)
			local ay = ay0
			local is_src = dq and dq.from_idx == i
			H.draw_action_icon(aid, ax, ay, qsz, 5, is_src and 0.5 or 0, is_src and 85 or 255)
			if not dq and Input.IsCursorInRect(ax, ay, qsz, qsz) then
				Render.Rect(Vec2(ax, ay), Vec2(ax + qsz, ay + qsz), Color(120, 200, 255, 220), 5, Enum.DrawFlags.RoundCornersAll, 1.5)
			end
			H.register_hit(ax, ay, qsz, qsz, "queue_action", i)
		end
		if dq and dq.from_idx >= 1 and dq.from_idx <= #acts then
			d_mx, d_my = Input.GetCursorPos()
			local gap_idx, to_idx = H.queue_drop_target(R.builder_queue, d_mx, dq.from_idx)
			local _, valid = H.build_reordered_actions(acts, dq.from_idx, to_idx)
			local bar_x = math.floor(qx0 + gap_idx * (qsz + gap) - gap * 0.5)
			local bar_col = valid and Color(111, 235, 130, 240) or Color(235, 88, 82, 240)
			Render.FilledRect(Vec2(bar_x - 1, y + 3), Vec2(bar_x + 2, y + qh - 3), bar_col, 1, Enum.DrawFlags.RoundCornersAll)
			dq.valid = valid
		end
	end

	y = y + qh + math.floor(10 * sc)
	Render.Text(R.font_n, math.floor(11 * sc), L("ivp_hud_palette"), Vec2(px + pad, y), Color(160, 165, 175, 255))
	y = y + math.floor(16 * sc)

	local pal = {}
	for _, id in ipairs(K.SPELL_ORDER) do pal[#pal + 1] = id end
	for _, id in ipairs(K.PALETTE_ITEMS) do pal[#pal + 1] = id end
	for i, aid in ipairs(pal) do
		local c = (i - 1) % cols
		local r = math.floor((i - 1) / cols)
		local ix = px + pad + c * (isz + gap)
		local iy = y + r * (isz + gap)
		local can_add = H.can_add_action_to_slot(acts, aid)
		H.draw_action_icon(aid, ix, iy, isz, 5, can_add and 0 or 0.85, can_add and 255 or 105)
		if can_add and Input.IsCursorInRect(ix, iy, isz, isz) then
			Render.Rect(Vec2(ix, iy), Vec2(ix + isz, iy + isz), Color(111, 214, 111, 220), 5, Enum.DrawFlags.RoundCornersAll, 1.5)
		end
		H.register_hit(ix, iy, isz, isz, "add_action", aid)
	end
	if dq and dq.aid then
		local fx = math.floor(d_mx - d_qsz * 0.5)
		local fy = math.floor(d_my - d_qsz * 0.5)
		local bcol = (dq.valid ~= false) and Color(111, 235, 130, 245) or Color(235, 88, 82, 245)
		H.draw_action_icon(dq.aid, fx, fy, d_qsz, 5, 0, 235)
		Render.Rect(Vec2(fx, fy), Vec2(fx + d_qsz, fy + d_qsz), bcol, 5, Enum.DrawFlags.RoundCornersAll, 1.8)
	end
end

function H.ground_z(x, y, fallback_z)
	if World and World.GetGroundZ then
		local z = World.GetGroundZ(x, y)
		if type(z) == "number" and z > -4000 and z < 4000 then
			return z
		end
	end
	return fallback_z or 128
end

function H.farm_point_traversable(pt)
	if not GridNav or not GridNav.IsTraversable then return true end
	return GridNav.IsTraversable(pt) == true
end

function H.farm_stand_clear(pt)
	if not H.farm_point_traversable(pt) then return false end
	if Trees and Trees.InRadius then
		local trs = Trees.InRadius(pt, 26, true)
		if type(trs) == "table" and #trs > 0 then
			return false
		end
	end
	return true
end

function H.farm_point_in_box(pt, box, pad)
	if not box or not box.min or not box.max then return false end
	local p = pad or 0
	return pt.x >= (box.min.x - p) and pt.x <= (box.max.x + p)
		and pt.y >= (box.min.y - p) and pt.y <= (box.max.y + p)
end

function H.seg_dist2d(ax, ay, bx, by, cx, cy, dx, dy)
	local function ccw(px, py, qx, qy, rx, ry)
		return (rx - px) * (qy - py) - (ry - py) * (qx - px)
	end
	local d1 = ccw(cx, cy, dx, dy, ax, ay)
	local d2 = ccw(cx, cy, dx, dy, bx, by)
	local d3 = ccw(ax, ay, bx, by, cx, cy)
	local d4 = ccw(ax, ay, bx, by, dx, dy)
	if ((d1 > 0 and d2 < 0) or (d1 < 0 and d2 > 0)) and ((d3 > 0 and d4 < 0) or (d3 < 0 and d4 > 0)) then
		return 0
	end
	local function pt_seg(px, py, x1, y1, x2, y2)
		local vx, vy = x2 - x1, y2 - y1
		local l2 = vx * vx + vy * vy
		local t = l2 > 0.0001 and H.clamp(((px - x1) * vx + (py - y1) * vy) / l2, 0, 1) or 0
		local qx, qy = x1 + vx * t, y1 + vy * t
		local ex, ey = px - qx, py - qy
		return math.sqrt(ex * ex + ey * ey)
	end
	return math.min(
		pt_seg(ax, ay, cx, cy, dx, dy),
		pt_seg(bx, by, cx, cy, dx, dy),
		pt_seg(cx, cy, ax, ay, bx, by),
		pt_seg(dx, dy, ax, ay, bx, by)
	)
end

function H.build_farm_spots(now)
	state.farm_build_at = now
	local camps = {}
	local function add_camp(cx, cy, fz, box, ctype)
		if not cx or not cy or (math.abs(cx) <= 1 and math.abs(cy) <= 1) then return end
		for _, ex in ipairs(camps) do
			local dx, dy = ex.pos.x - cx, ex.pos.y - cy
			if dx * dx + dy * dy < 32400 then
				if not ex.box and box then ex.box = box end
				return
			end
		end
		local cz = H.ground_z(cx, cy, fz)
		camps[#camps + 1] = {
			pos = Vector(cx, cy, cz),
			box = box,
			ctype = type(ctype) == "number" and ctype or 1,
		}
	end

	if Camps and Camps.GetAll then
		local raw_camps = Camps.GetAll()
		if type(raw_camps) == "table" then
			for _, camp in ipairs(raw_camps) do
				local ctype = Camp and Camp.GetType and Camp.GetType(camp) or nil
				local box = Camp and Camp.GetCampBox and Camp.GetCampBox(camp) or nil
				local orig = Entity.GetAbsOrigin(camp)
				local cx, cy, fz = nil, nil, 128
				if box and box.min and box.max then
					cx = (box.min.x + box.max.x) * 0.5
					cy = (box.min.y + box.max.y) * 0.5
					fz = box.min.z or 128
				elseif orig and (math.abs(orig.x) > 1 or math.abs(orig.y) > 1) then
					cx, cy, fz = orig.x, orig.y, orig.z or 128
				end
				add_camp(cx, cy, fz, box, ctype)
			end
		end
	end
	if JungleCampsManager and type(JungleCampsManager.camps) == "table" then
		for _, jc in ipairs(JungleCampsManager.camps) do
			local p = jc.position_
			local box = jc.box
			local cx, cy, fz = nil, nil, 128
			if p and (math.abs(p.x) > 1 or math.abs(p.y) > 1) then
				cx, cy, fz = p.x, p.y, p.z or 128
			elseif box and box.min and box.max then
				cx = (box.min.x + box.max.x) * 0.5
				cy = (box.min.y + box.max.y) * 0.5
				fz = box.min.z or 128
			end
			add_camp(cx, cy, fz, box, jc.camp_type)
		end
	end
	local jc_cnt = (JungleCampsManager and type(JungleCampsManager.camps) == "table") and #JungleCampsManager.camps or 0
	local raw_cnt = (Camps and Camps.GetAll) and #(Camps.GetAll() or {}) or 0
	state.farm_camp_count = math.max(#camps, jc_cnt, raw_cnt)
	if #camps < 2 then
		state.farm_spots = {}
		return
	end

	local candidates = {}
	local sides = { 1, -1 }
	local d_offs = { 200, 180, 220, 160, 240 }
	local p_offs = { 0, -75, 75, -140, 140, -210, 210 }
	for i = 1, #camps - 1 do
		local a = camps[i]
		for j = i + 1, #camps do
			local b = camps[j]
			local dx, dy = b.pos.x - a.pos.x, b.pos.y - a.pos.y
			local d2 = dx * dx + dy * dy
			local d = math.sqrt(d2)
			if d >= 240 and d <= 2250 and math.abs(a.pos.z - b.pos.z) <= 340 then
				local rx, ry = dx / d, dy / d
				local mx, my = (a.pos.x + b.pos.x) * 0.5, (a.pos.y + b.pos.y) * 0.5
				local direct = true
				if mx >= 2000 and mx <= 4800 and my >= -1600 and my <= 400 and math.abs(dx) > math.abs(dy) * 1.55 then
					direct = false
				end
				if direct and d > 1220 then
					for k = 1, #camps do
						if k ~= i and k ~= j then
							local c = camps[k]
							if math.abs(c.pos.z - a.pos.z) <= 190 and math.abs(c.pos.z - b.pos.z) <= 190 then
								local cx, cy = c.pos.x - a.pos.x, c.pos.y - a.pos.y
								local proj = (cx * rx + cy * ry) / d
								if proj > 0.20 and proj < 0.80 then
									local perp = math.abs(cx * ry - cy * rx)
									if perp < 260 then
										direct = false
										break
									end
								end
							end
						end
					end
				end
				if direct then
					local min_z = math.min(a.pos.z, b.pos.z)
					local dz_pair = math.abs(a.pos.z - b.pos.z)
					local is_dire_top_river = (mx >= -1800 and mx <= 2600 and my >= 6400)
					local low_camp = (a.pos.z <= b.pos.z) and a.pos or b.pos
					local high_camp = (a.pos.z <= b.pos.z) and b.pos or a.pos
					local is_rad_bounty = (mx >= 400 and mx <= 4400 and my >= -5400 and my <= -2400)
						and min_z <= 192 and dz_pair >= 64 and d >= 850 and d <= 2250
						and high_camp.x > low_camp.x + 150 and high_camp.y > low_camp.y + 100
					local is_dir_bounty = (mx >= -4400 and mx <= -400 and my >= 2400 and my <= 5400)
						and min_z <= 192 and dz_pair >= 64 and d >= 850 and d <= 2250
						and low_camp.x > high_camp.x + 150 and low_camp.y > high_camp.y + 100
					local bounty_side = is_rad_bounty and "rad" or (is_dir_bounty and "dir" or nil)
					local best_pair = nil
					if not bounty_side and not is_dire_top_river and d > 1950 then
					elseif is_dire_top_river then
						local wrx, wry = rx, ry
						if wrx < 0 then wrx, wry = -wrx, -wry end
						local fx, fy = -wry, wrx
						if fy < 0 then fx, fy = -fx, -fy end
						for _, ox in ipairs({ -180, -240, -120, -300, -60 }) do
							for _, oy in ipairs({ -260, -220, -300, -180, -340 }) do
								for _, d_off in ipairs({ 200, 190, 210 }) do
									local wc_x, wc_y = mx + ox, my + oy
									local sx, sy = wc_x - fx * d_off, wc_y - fy * d_off
									local sz = H.ground_z(sx, sy, min_z)
									local stand = Vector(sx, sy, sz)
									if H.farm_stand_clear(stand) and math.abs(sz - min_z) <= 220 then
										local s_open = 0
										for k = 0, 7 do
											local ang = k * 0.78539816
											local px, py = sx + math.cos(ang) * 36, sy + math.sin(ang) * 36
											if H.farm_point_traversable(Vector(px, py, H.ground_z(px, py, sz))) then
												s_open = s_open + 1
											end
										end
										if s_open >= 2 then
											local w_cx, w_cy = sx + fx * 200, sy + fy * 200
											local w_clear = 0
											for _, wt_off in ipairs({ -480, -320, -160, 0, 160, 320, 480 }) do
												local wx, wy = w_cx + wrx * wt_off, w_cy + wry * wt_off
												local wz = H.ground_z(wx, wy, sz)
												local wpt = Vector(wx, wy, wz)
												if math.abs(wz - sz) <= 200 and H.farm_point_traversable(wpt) then
													if not Trees or not Trees.InRadius or #Trees.InRadius(wpt, 36, true) == 0 then
														w_clear = w_clear + 1
													end
												end
											end
											local sc = 12.0 + s_open * 0.55 + w_clear * 0.70
												- math.abs(ox + 180) / 140
												- math.abs(oy + 260) / 140
												+ (d_off == 200 and 0.4 or 0)
											if not best_pair or sc > best_pair.score then
												best_pair = {
													i = i,
													j = j,
													d = d,
													score = sc,
													stand = stand,
													wall_cx = w_cx,
													wall_cy = w_cy,
													fx = fx,
													fy = fy,
													camp_a = a.pos,
													camp_b = b.pos,
													hits_both = true,
												}
											end
										end
									end
								end
							end
						end
					else
						local is_river_bank = (min_z <= 40 and dz_pair >= 64)
						local slides = bounty_side and { 0, -80, 80, -160, 160, -240, 240 } or { 0, -120, 120, -240, 240 }
						if not bounty_side and d > 940 then
							local se = math.min(580, math.max(180, d * 0.5 - 105))
							slides[#slides + 1] = se
							slides[#slides + 1] = -se
						end
						local use_p_offs = bounty_side and { 0, -60, 60, -120, 120, -180, 180, -240, 240 } or p_offs
						local use_d_offs = bounty_side and { 200, 180, 220 } or d_offs
						for _, slide in ipairs(slides) do
							local da_w = math.abs(-d * 0.5 - slide)
							local db_w = math.abs(d * 0.5 - slide)
							local near_w = math.min(da_w, db_w)
							local far_w = math.max(da_w, db_w)
							local max_nw = bounty_side and 1180 or 980
							local max_fw = bounty_side and 1350 or 1060
							if near_w <= max_nw and far_w <= max_fw then
								local hits_both = far_w <= (bounty_side and 720 or 660)
								for _, p_off in ipairs(use_p_offs) do
									local wc_x = mx + rx * slide + (-ry) * p_off
									local wc_y = my + ry * slide + rx * p_off
									for _, sgn in ipairs(sides) do
										local fx, fy = -ry * sgn, rx * sgn
										local wrx, wry = -fy, fx
										for _, d_off in ipairs(use_d_offs) do
											local sx, sy = wc_x - fx * d_off, wc_y - fy * d_off
											local sz = H.ground_z(sx, sy, (a.pos.z + b.pos.z) * 0.5)
											local stand = Vector(sx, sy, sz)
											if H.farm_stand_clear(stand) and (math.abs(sz - a.pos.z) <= 300 or math.abs(sz - b.pos.z) <= 300) then
												local s_open = 0
												local s_room = 0
												for k = 0, 7 do
													local ang = k * 0.78539816
													local px, py = sx + math.cos(ang) * 36, sy + math.sin(ang) * 36
													local pt36 = Vector(px, py, H.ground_z(px, py, sz))
													if H.farm_point_traversable(pt36) then
														s_open = s_open + 1
													end
													local rx90, ry90 = sx + math.cos(ang) * 90, sy + math.sin(ang) * 90
													local pt90 = Vector(rx90, ry90, H.ground_z(rx90, ry90, sz))
													if H.farm_point_traversable(pt90) and (not Trees or not Trees.InRadius or #Trees.InRadius(pt90, 32, true) == 0) then
														s_room = s_room + 1
													end
												end
												if s_open >= 1 then
													local stand_wide_clear = (not Trees or not Trees.InRadius or #Trees.InRadius(stand, 56, true) == 0)
													local w_clear = 0
													local w_cx, w_cy = sx + fx * 200, sy + fy * 200
													for _, wt_off in ipairs({ -480, -320, -160, 0, 160, 320, 480 }) do
														local wx, wy = w_cx + wrx * wt_off, w_cy + wry * wt_off
														local wz = H.ground_z(wx, wy, sz)
														local wpt = Vector(wx, wy, wz)
														if math.abs(wz - sz) <= 185 and H.farm_point_traversable(wpt) then
															local t_ok = not Trees or not Trees.InRadius or #Trees.InRadius(wpt, 58, true) == 0
															if t_ok then
																w_clear = w_clear + 1
															end
														end
													end
													local w_cz = H.ground_z(w_cx, w_cy, sz)
													local rb_bonus = 0
													if is_river_bank and not bounty_side then
														if sz <= min_z + 44 then rb_bonus = rb_bonus + 2.0 end
														if w_cz <= min_z + 52 then rb_bonus = rb_bonus + 1.6 end
														local w_pt = Vector(w_cx, w_cy, w_cz)
														local d_low = H.dist2d(w_pt, low_camp)
														local d_high = H.dist2d(w_pt, high_camp)
														if d_low < d_high and (d_high - d_low) >= 60 and (d_high - d_low) <= 340 then
															rb_bonus = rb_bonus + 1.2
														end
													elseif bounty_side then
														if sz >= min_z + 32 then rb_bonus = rb_bonus + 1.2 end
														if math.abs(slide) <= 80 then rb_bonus = rb_bonus + 0.6 end
													end
													local in_a = H.farm_point_in_box(stand, a.box, 24)
													local in_b = H.farm_point_in_box(stand, b.box, 24)
													local sc = s_open * 0.45 + s_room * 0.65 + w_clear * 0.85
														+ (stand_wide_clear and 2.6 or 0)
														- math.max(0, d - 700) / 140
														- math.max(0, dz_pair - 145) / 100
														+ (hits_both and 4.5 or 0)
														+ (d_off == 200 and 0.6 or 0)
														+ (slide == 0 and 0.35 or 0)
														+ (p_off == 0 and 0.25 or 0)
														- math.abs(p_off) / 480
														+ ((not in_a and not in_b) and 1.8 or -1.6)
														+ ((math.abs(sz - a.pos.z) <= 145 and math.abs(sz - b.pos.z) <= 145) and 1.4 or 0)
														+ (a.ctype + b.ctype) * 0.45
														+ rb_bonus
													if not best_pair or sc > best_pair.score then
														best_pair = {
															i = i,
															j = j,
															d = d,
															score = sc,
															stand = stand,
															wall_cx = w_cx,
															wall_cy = w_cy,
															fx = fx,
															fy = fy,
															camp_a = a.pos,
															camp_b = b.pos,
															hits_both = hits_both,
															bounty_side = bounty_side,
														}
													end
												end
											end
										end
									end
								end
							end
						end
					end
					if best_pair then
						candidates[#candidates + 1] = best_pair
					end
				end
			end
		end
	end

	table.sort(candidates, function(x, y)
		return x.score > y.score
	end)

	local selected = {}
	local used_cnt = {}
	local function add_candidate(c, allow_share, skip_seg)
		local sx, sy, sz = c.stand.x, c.stand.y, c.stand.z
		local fx, fy = c.fx, c.fy
		local wrx, wry = -fy, fx
		local wcx, wcy = sx + fx * 200, sy + fy * 200
		local wcz = H.ground_z(wcx, wcy, sz)
		local wpos = Vector(wcx, wcy, wcz)
		local p0x, p0y = wcx - wrx * 600, wcy - wry * 600
		local p1x, p1y = wcx + wrx * 600, wcy + wry * 600
		local min_st = allow_share and 340 or 380
		local min_wc = allow_share and 380 or 460
		local min_seg = allow_share and 110 or 280
		for _, ex in ipairs(selected) do
			if ex.camp_i == c.i and ex.camp_j == c.j then
				return false
			end
			if skip_seg then
				if H.dist2d(ex.stand, c.stand) < 260 or H.dist2d(ex.wall_center, wpos) < 280 then
					return false
				end
			elseif H.dist2d(ex.stand, c.stand) < min_st
				or H.dist2d(ex.wall_center, wpos) < min_wc
				or H.seg_dist2d(ex.w_x0, ex.w_y0, ex.w_x1, ex.w_y1, p0x, p0y, p1x, p1y) < min_seg
			then
				return false
			end
		end
		local strip_near, strip_far, strip_mid = {}, {}, {}
		for idx, t in ipairs({ -600, -400, -200, 0, 200, 400, 600 }) do
			local bx, by = wcx + wrx * t, wcy + wry * t
			local nx, ny = bx - fx * 105, by - fy * 105
			local rx, ry = bx + fx * 105, by + fy * 105
			strip_near[idx] = Vector(nx, ny, H.ground_z(nx, ny, wcz) + 10)
			strip_far[idx] = Vector(rx, ry, H.ground_z(rx, ry, wcz) + 10)
			strip_mid[idx] = Vector(bx, by, H.ground_z(bx, by, wcz) + 12)
		end
		local ring_pts = {}
		for k = 0, 18 do
			local ang = (k / 18) * (math.pi * 2)
			local px, py = sx + math.cos(ang) * 44, sy + math.sin(ang) * 44
			ring_pts[k + 1] = Vector(px, py, H.ground_z(px, py, sz) + 10)
		end
		local ax0, ay0 = sx + fx * 48, sy + fy * 48
		local ax1, ay1 = sx + fx * 118, sy + fy * 118
		local alx, aly = sx + fx * 94 - wrx * 18, sy + fy * 94 - wry * 18
		local arx, ary = sx + fx * 94 + wrx * 18, sy + fy * 94 + wry * 18
		local tdx, tdy = sx + fx * 138, sy + fy * 138
		selected[#selected + 1] = {
			id = #selected + 1,
			camp_i = c.i,
			camp_j = c.j,
			stand = c.stand,
			stand_draw = Vector(sx, sy, sz + 10),
			fx = fx,
			fy = fy,
			camp_a = c.camp_a,
			camp_b = c.camp_b,
			hits_both = c.hits_both,
			bounty_side = c.bounty_side,
			camp_a_draw = Vector(c.camp_a.x, c.camp_a.y, c.camp_a.z + 12),
			camp_b_draw = Vector(c.camp_b.x, c.camp_b.y, c.camp_b.z + 12),
			wall_center = wpos,
			w_x0 = p0x,
			w_y0 = p0y,
			w_x1 = p1x,
			w_y1 = p1y,
			strip_near = strip_near,
			strip_far = strip_far,
			strip_mid = strip_mid,
			ring_pts = ring_pts,
			arrow_start = Vector(ax0, ay0, H.ground_z(ax0, ay0, sz) + 12),
			arrow_tip = Vector(ax1, ay1, H.ground_z(ax1, ay1, sz) + 12),
			arrow_left = Vector(alx, aly, H.ground_z(alx, aly, sz) + 12),
			arrow_right = Vector(arx, ary, H.ground_z(arx, ary, sz) + 12),
			turn_dot = Vector(tdx, tdy, H.ground_z(tdx, tdy, sz) + 12),
		}
		used_cnt[c.i] = (used_cnt[c.i] or 0) + 1
		used_cnt[c.j] = (used_cnt[c.j] or 0) + 1
		return true
	end

	for _, c in ipairs(candidates) do
		if (used_cnt[c.i] or 0) == 0 and (used_cnt[c.j] or 0) == 0 then
			add_candidate(c)
		end
	end
	for _, c in ipairs(candidates) do
		local ui_c = used_cnt[c.i] or 0
		local uj_c = used_cnt[c.j] or 0
		if (ui_c == 0 or uj_c == 0) and ui_c < 2 and uj_c < 2 and c.d <= 1550 then
			local mx_c = (c.camp_a.x + c.camp_b.x) * 0.5
			local my_c = (c.camp_a.y + c.camp_b.y) * 0.5
			local in_dire_tri = (mx_c >= 2000 and mx_c <= 4800 and my_c >= -1600 and my_c <= 400)
			add_candidate(c, (not in_dire_tri) and c.hits_both == true)
		end
	end
	local rad_bounty_added, dir_bounty_added = false, false
	for _, ex in ipairs(selected) do
		if ex.bounty_side == "rad" then rad_bounty_added = true end
		if ex.bounty_side == "dir" then dir_bounty_added = true end
	end
	local rad_best_c, rad_best_d = nil, math.huge
	local dir_best_c, dir_best_d = nil, math.huge
	for _, c in ipairs(candidates) do
		if not rad_bounty_added and c.bounty_side == "rad" and c.d < rad_best_d then
			rad_best_d = c.d
			rad_best_c = c
		elseif not dir_bounty_added and c.bounty_side == "dir" and c.d < dir_best_d then
			dir_best_d = c.d
			dir_best_c = c
		end
	end
	if not rad_bounty_added then
		if rad_best_c and add_candidate(rad_best_c, true, true) then
			rad_bounty_added = true
		else
			for _, c in ipairs(candidates) do
				if c.bounty_side == "rad" and add_candidate(c, true, true) then
					rad_bounty_added = true
					break
				end
			end
		end
	end
	if not dir_bounty_added then
		if dir_best_c and add_candidate(dir_best_c, true, true) then
			dir_bounty_added = true
		else
			for _, c in ipairs(candidates) do
				if c.bounty_side == "dir" and add_candidate(c, true, true) then
					dir_bounty_added = true
					break
				end
			end
		end
	end
	if ui.debug:Get() and (not rad_bounty_added or not dir_bounty_added) then
		for idx_c, cp in ipairs(camps) do
			if (cp.pos.x >= -1000 and cp.pos.x <= 5500 and cp.pos.y >= -6500 and cp.pos.y <= -1500)
				or (cp.pos.x >= -5500 and cp.pos.x <= 1000 and cp.pos.y >= 1500 and cp.pos.y <= 6500)
			then
				H.log(string.format("bounty debug camp #%d x=%.0f y=%.0f z=%.0f", idx_c, cp.pos.x, cp.pos.y, cp.pos.z))
			end
		end
	end

	state.farm_spots = selected
	H.log("farm spots built: " .. tostring(#selected) .. " from " .. tostring(#camps) .. " camps (bounty rad=" .. tostring(rad_bounty_added) .. " dir=" .. tostring(dir_bounty_added) .. ")")
end

function H.ensure_farm_spots(now)
	local jc_cnt = (JungleCampsManager and type(JungleCampsManager.camps) == "table") and #JungleCampsManager.camps or 0
	local raw_cnt = (Camps and Camps.GetAll) and #(Camps.GetAll() or {}) or 0
	local max_cnt = math.max(jc_cnt, raw_cnt)
	if state.farm_spots ~= nil and max_cnt <= (state.farm_camp_count or 0) then return end
	if now - (state.farm_build_at or 0) < 1.5 then return end
	H.build_farm_spots(now)
end

function H.farm_spot_has_alive_creeps(me, spot, now)
	local cache = state.farm_creeps_cache
	if cache[spot.id] and (now - cache[spot.id].at < 0.25) then
		return cache[spot.id].alive
	end
	if not cache._units_at or (now - cache._units_at >= 0.25) then
		local rad = math.max(1800, (ui.iw_farm_range and ui.iw_farm_range:Get() or 1400) + 700)
		local list = {}
		for _, u in ipairs(Entity.GetUnitsInRadius(me, rad, Enum.TeamType.TEAM_ENEMY, false, true) or {}) do
			if Entity.IsAlive(u) and NPC.IsNeutral(u) then
				local p = Entity.GetAbsOrigin(u)
				if p then list[#list + 1] = p end
			end
		end
		cache._units = list
		cache._units_at = now
	end
	local alive = false
	for _, p in ipairs(cache._units or {}) do
		if H.dist2d(p, spot.camp_a) <= 460 or H.dist2d(p, spot.camp_b) <= 460 or H.dist2d(p, spot.wall_center) <= 680 then
			alive = true
			break
		end
	end
	cache[spot.id] = { at = now, alive = alive }
	return alive
end

function H.draw_ice_wall_farm(me, scr, now)
	if not ui.iw_farm_enable:Get() or not Entity.IsAlive(me) then return end
	if ui.hide_under_menu:Get() and Menu.Opened() then return end
	H.ensure_farm_spots(now)
	local spots = state.farm_spots
	if not spots or #spots == 0 then return end

	local mp = Entity.GetAbsOrigin(me)
	local show_r = ui.iw_farm_range:Get()
	local only_alive = ui.iw_farm_only_alive:Get()
	local c_pick = ui.iw_farm_color:Get()
	local br, bg, bb, ba = (c_pick and c_pick.r or 88), (c_pick and c_pick.g or 214), (c_pick and c_pick.b or 255), (c_pick and c_pick.a or 220)
	local alpha_mul = (ui.iw_farm_alpha:Get() or 75) / 100
	local hfx, hfy = H.hero_forward_2d(me)
	local quas_scep = H.has_quas_scepter(me)
	local active_fr = state.farm_run

	local function proj_ok(pt)
		local sp, vis = Render.WorldToScreen(pt)
		if not sp then return nil, false end
		if sp.x < -600 or sp.x > scr.x + 600 or sp.y < -600 or sp.y > scr.y + 600 then
			return nil, false
		end
		return sp, vis == true
	end

	for _, spot in ipairs(spots) do
		local is_active = active_fr and active_fr.spot and active_fr.spot.id == spot.id
		local d = H.dist2d(mp, spot.stand)
		if (d <= show_r and (not only_alive or H.farm_spot_has_alive_creeps(me, spot, now))) or is_active then
			local fade = is_active and 1.0 or (H.clamp((show_r - d) / math.max(150, show_r * 0.35), 0.08, 1.0) * alpha_mul)
			local on_stand = d <= 24
			local aligned = on_stand and hfx ~= nil and ((hfx * spot.fx + hfy * spot.fy) >= 0.992)

			local fr, fg, fb = br, bg, bb
			if is_active then
				fr, fg, fb = 111, 214, 111
			elseif aligned then
				fr, fg, fb = 95, 235, 130
			end
			local line_a = math.floor(H.clamp(ba * fade, 0, 255))
			local fill_a = math.floor(H.clamp(((aligned or is_active) and 72 or 44) * fade, 0, 255))
			local wall_fill = Color(fr, fg, fb, fill_a)
			local wall_line = Color(fr, fg, fb, line_a)
			local wall_mid = Color(fr, fg, fb, math.floor(line_a * 0.45))

			local sn, sf, sm = {}, {}, {}
			local any_vis = false
			for i = 1, 7 do
				local p1, v1 = proj_ok(spot.strip_near[i])
				local p2, v2 = proj_ok(spot.strip_far[i])
				local p3, v3 = proj_ok(spot.strip_mid[i])
				sn[i], sf[i], sm[i] = p1, p2, p3
				if v1 or v2 or v3 then any_vis = true end
			end

			if any_vis then
				local lw = (aligned or is_active) and 2.5 or 1.8
				for i = 1, 6 do
					if sn[i] and sn[i + 1] and sf[i] and sf[i + 1] then
						Render.FilledTriangle({ sn[i], sn[i + 1], sf[i + 1] }, wall_fill)
						Render.FilledTriangle({ sn[i], sf[i + 1], sf[i] }, wall_fill)
					end
					if sn[i] and sn[i + 1] then Render.Line(sn[i], sn[i + 1], wall_line, lw) end
					if sf[i] and sf[i + 1] then Render.Line(sf[i], sf[i + 1], wall_line, lw) end
					if sm[i] and sm[i + 1] then Render.Line(sm[i], sm[i + 1], wall_mid, 1.0) end
				end
				if sn[1] and sf[1] then Render.Line(sn[1], sf[1], wall_line, lw) end
				if sn[7] and sf[7] then Render.Line(sn[7], sf[7], wall_line, lw) end
				local ca_sp, ca_v = proj_ok(spot.camp_a_draw)
				local cb_sp, cb_v = proj_ok(spot.camp_b_draw)
				if ca_sp and ca_v then
					Render.Circle(ca_sp, 7, wall_line, 1.5, 0, 1.0, false, 16)
					Render.FilledCircle(ca_sp, 2.5, wall_line, 0, 1.0, 12)
				end
				if cb_sp and cb_v then
					Render.Circle(cb_sp, 7, wall_line, 1.5, 0, 1.0, false, 16)
					Render.FilledCircle(cb_sp, 2.5, wall_line, 0, 1.0, 12)
				end

				if not quas_scep or is_active then
					local sc = proj_ok(spot.stand_draw)
					local sr, sg, sb = br, bg, bb
					if on_stand or is_active then sr, sg, sb = 95, 235, 130 end
					local stand_fill = Color(sr, sg, sb, math.floor(H.clamp((on_stand and 75 or 38) * fade, 0, 255)))
					local stand_line = Color(sr, sg, sb, line_a)
					local s_ring = {}
					local ring_ok = true
					for i = 1, 19 do
						local rp = proj_ok(spot.ring_pts[i])
						if not rp then ring_ok = false; break end
						s_ring[i] = rp
					end
					if sc and ring_ok then
						for i = 1, 18 do
							Render.FilledTriangle({ sc, s_ring[i], s_ring[i + 1] }, stand_fill)
						end
						Render.PolyLine(s_ring, stand_line, on_stand and 2.4 or 1.8)
						Render.FilledCircle(sc, 4, stand_line, 0, 1.0, 16)
					end

					local tr, tg, tb = br, bg, bb
					if aligned then
						tr, tg, tb = 95, 235, 130
					elseif on_stand then
						tr, tg, tb = 255, 208, 82
					end
					local turn_col = Color(tr, tg, tb, line_a)
					if not quas_scep then
						local as = proj_ok(spot.arrow_start)
						local at = proj_ok(spot.arrow_tip)
						local al = proj_ok(spot.arrow_left)
						local ar = proj_ok(spot.arrow_right)
						local td, td_vis = proj_ok(spot.turn_dot)
						if as and at then
							Render.Line(as, at, turn_col, 2.5)
							if al and ar then
								Render.FilledTriangle({ at, al, ar }, turn_col)
							end
						end
						if td and td_vis then
							Render.Circle(td, 8, turn_col, 2.0, 0, 1.0, false, 20)
							Render.FilledCircle(td, 3, Color(255, 255, 255, line_a), 0, 1.0, 16)
						end
					end

					if sc and fade > 0.30 then
						local lbl = aligned and L("ivp_farm_ready") or (on_stand and L("ivp_farm_turn") or L("ivp_farm_stand"))
						if is_active then
							local ph = active_fr.phase
							if ph == "move_stand" then lbl = L("ivp_farm_move")
							elseif ph == "turn_wall" then lbl = L("ivp_farm_wall")
							elseif ph == "cast_hammer" then lbl = L("ivp_farm_hammer")
							elseif ph == "done" then lbl = L("ivp_farm_ready") end
						end
						local lsz = Render.TextSize(R.font_b, 11, lbl)
						local pw = math.floor(lsz.x + 12)
						local ph = math.floor(lsz.y + 4)
						local px = math.floor(sc.x - pw * 0.5)
						local py = math.floor(sc.y + 16)
						local bg_a = math.floor(H.clamp(210 * fade, 0, 255))
						Render.FilledRect(Vec2(px, py), Vec2(px + pw, py + ph), Color(12, 15, 20, bg_a), 4, Enum.DrawFlags.RoundCornersAll)
						Render.Rect(Vec2(px, py), Vec2(px + pw, py + ph), turn_col, 4, Enum.DrawFlags.RoundCornersAll, 1)
						Render.Text(R.font_b, 11, lbl, Vec2(px + 6, py + 2), Color(tr, tg, tb, line_a))
					end
				end
			end
		end
	end
end

function H.tick_ice_wall_farm(me, in_combo, now)
	if in_combo or Input.IsInputCaptured() or not ui.iw_farm_key:IsDown() then
		state.farm_run = nil
		return
	end
	if H.is_hero_channelling(me) then return end
	if NPC.IsStunned(me) or NPC.IsSilenced(me) then return end
	if H.is_ss_priority_active(now) then return end

	H.ensure_farm_spots(now)
	local spots = state.farm_spots
	if not spots or #spots == 0 then return end

	local mp = Entity.GetAbsOrigin(me)
	local fr = state.farm_run
	if not fr then
		local best_spot, best_d = nil, math.huge
		local max_pick = math.max(1200, ui.iw_farm_range:Get())
		for _, spot in ipairs(spots) do
			local d = H.dist2d(mp, spot.stand)
			if d <= max_pick then
				local has_cr = H.farm_spot_has_alive_creeps(me, spot, now)
				local sc = d - (has_cr and 350 or 0)
				if sc < best_d then
					best_d = sc
					best_spot = spot
				end
			end
		end
		if not best_spot then return end
		fr = {
			spot = best_spot,
			phase = H.dist2d(mp, best_spot.stand) <= 16 and "turn_wall" or "move_stand",
			started_at = now,
			last_order_at = 0,
			held = false,
		}
		state.farm_run = fr
	end

	local spot = fr.spot
	local allow_inv = ui.iw_farm_auto_invoke:Get()
	if (fr.phase == "move_stand" or fr.phase == "turn_wall") and allow_inv then
		if not state.invoke_q and not H.is_invoked(me, K.SPELLS.ice_wall.ability) then
			H.queue_invoke(me, "ice_wall", false)
		end
	end

	if fr.phase == "move_stand" then
		fr.held = false
		local d_st = H.dist2d(mp, spot.stand)
		if d_st <= 14 then
			local player = Players.GetLocal()
			if player and H.queue_len() < 3 then
				Player.HoldPosition(player, me, false, false, false, "ivp_farm")
				fr.held = true
				fr.last_order_at = now
			end
			fr.phase = "turn_wall"
		elseif now - fr.last_order_at >= 0.14 and H.queue_len() < 3 then
			NPC.MoveTo(me, spot.stand, false, false, false, false, "ivp_farm")
			fr.last_order_at = now
		end
		return
	end

	if fr.phase == "turn_wall" then
		if H.has_quas_scepter(me) then
			local ok, ent = H.can_cast_action(me, "ice_wall", allow_inv)
			if ok and ent then
				if H.is_invoked(me, K.SPELLS.ice_wall.ability) then
					local aim_v = { start_pos = spot.strip_mid[2], end_pos = spot.strip_mid[6] }
					H.cast_order(me, "ice_wall", nil, spot.wall_center, aim_v)
					state.last_farm_wall_at = now
					state.last_cast_at = now
					if ui.iw_farm_hammer:Get() then
						fr.phase = "cast_hammer"
						fr.hammer_at = now + 0.35
					else
						fr.phase = "done"
					end
				elseif allow_inv and not state.invoke_q then
					H.queue_invoke(me, "ice_wall", false)
				end
			end
			return
		end

		local d_st = H.dist2d(mp, spot.stand)
		if d_st > 26 then
			fr.phase = "move_stand"
			fr.held = false
			return
		end
		if state.invoke_q or not H.is_invoked(me, K.SPELLS.ice_wall.ability) then
			if not fr.held and NPC.IsRunning(me) and H.queue_len() < 2 then
				local player = Players.GetLocal()
				if player then
					Player.HoldPosition(player, me, false, false, false, "ivp_farm")
					fr.held = true
				end
			end
			if allow_inv and not state.invoke_q then
				H.queue_invoke(me, "ice_wall", false)
			end
			return
		end
		local ok, ent = H.can_cast_action(me, "ice_wall", false)
		if not ok or not ent then
			local iw_ab = NPC.GetAbility(me, K.SPELLS.ice_wall.ability)
			if iw_ab and Ability.GetCooldown(iw_ab) > 2.0 then
				fr.phase = "done"
			end
			return
		end
		local hfx, hfy = H.hero_forward_2d(me)
		local dot = hfx and (hfx * spot.fx + hfy * spot.fy) or -1
		if dot < 0.996 then
			fr.held = false
			if now - fr.last_order_at >= 0.07 and H.queue_len() < 3 then
				H.turn_hero_to(me, spot.fx, spot.fy, now, "ivp_farm")
				fr.last_order_at = now
			end
			return
		end
		Ability.CastNoTarget(ent, false, false, false, "ivp_farm")
		state.last_farm_wall_at = now
		state.last_cast_at = now
		if ui.iw_farm_hammer:Get() then
			fr.phase = "cast_hammer"
			fr.hammer_at = now + 0.35
		else
			fr.phase = "done"
		end
		return
	end

	if fr.phase == "cast_hammer" then
		if now < (fr.hammer_at or 0) then return end
		if H.queue_len() >= 3 then return end
		for _, hid in ipairs({ "starforge", "meteor_hammer" }) do
			local ok_h, ent_h, def_h = H.can_cast_action(me, hid, false)
			if ok_h and ent_h and def_h then
				local r_h = H.spell_cast_range(me, ent_h, def_h, hid)
				local hx = spot.stand.x + spot.fx * 135
				local hy = spot.stand.y + spot.fy * 135
				local h_pos = Vector(hx, hy, H.ground_z(hx, hy, spot.stand.z))
				if H.dist2d(mp, h_pos) > r_h - 15 then
					local nx, ny, dl = H.norm2d(spot.wall_center.x - mp.x, spot.wall_center.y - mp.y)
					if dl > r_h - 15 and dl > 1 then
						local cx = mp.x + nx * (r_h - 15)
						local cy = mp.y + ny * (r_h - 15)
						h_pos = Vector(cx, cy, H.ground_z(cx, cy, mp.z))
					else
						h_pos = spot.wall_center
					end
				end
				Ability.CastPosition(ent_h, h_pos, false, false, false, "ivp_farm", false)
				state.last_cast_at = now
				fr.phase = "done"
				return
			end
		end
		fr.phase = "done"
	end
end

function H.ss_raw_damage(me, target)
	local elv = (state.orb_lv and state.orb_lv.E) or 0
	if elv <= 0 then return 0 end
	local dmg = 135 + 40 * H.clamp(elv, 1, 9)
	local spell_amp = (NPC.GetModifierProperty(me, Enum.ModifierFunction.MODIFIER_PROPERTY_SPELL_AMPLIFY_PERCENTAGE) or 0)
		+ (NPC.GetModifierPropertyHighest(me, Enum.ModifierFunction.MODIFIER_PROPERTY_SPELL_AMPLIFY_PERCENTAGE_UNIQUE) or 0)
	local out_amp = NPC.GetModifierProperty(me, Enum.ModifierFunction.MODIFIER_PROPERTY_TOTALDAMAGEOUTGOING_PERCENTAGE) or 0
	local mult = H.clamp(1 + spell_amp / 100, 0, 4.0) * H.clamp(1 + out_amp / 100, 0, 4.0)
	if target and Entity.IsNPC(target) and not Entity.IsDormant(target) then
		local inc = NPC.GetModifierProperty(target, Enum.ModifierFunction.MODIFIER_PROPERTY_INCOMING_DAMAGE_PERCENTAGE) or 0
		mult = mult * H.clamp(1 + inc / 100, 0.1, 3.0)
	end
	return dmg * mult
end

function H.ss_split_count(me, pos, target)
	if not pos then return 1 end
	local my_team = Entity.GetTeamNum(me)
	local cnt = 0
	for _, u in ipairs(NPCs.GetAll() or {}) do
		if u and Entity.IsAlive(u) and not Entity.IsDormant(u) and Entity.GetTeamNum(u) ~= my_team
			and not NPC.IsWaitingToSpawn(u) and not NPC.IsStructure(u)
			and (Entity.IsHero(u) or NPC.IsCreep(u))
			and not NPC.HasState(u, Enum.ModifierState.MODIFIER_STATE_INVULNERABLE)
		then
			local up = Entity.GetAbsOrigin(u)
			if up and H.dist2d(pos, up) <= 185 then
				cnt = cnt + 1
			end
		end
	end
	return math.max(1, cnt)
end

function H.ss_eff_hp(target, delay_s)
	local hp = Entity.GetHealth(target)
	local regen = NPC.GetHealthRegen and NPC.GetHealthRegen(target) or 0
	local bar = NPC.GetBarriers and NPC.GetBarriers(target) or nil
	local b_all = (bar and bar.all and bar.all.current) or 0
	return hp + math.max(0, regen) * (delay_s or 1.7) + math.max(0, b_all)
end

function H.find_fountain_pos(me, want_enemy)
	for _, u in ipairs(NPCs.GetAll() or {}) do
		if u and Entity.IsAlive(u) then
			local un = NPC.GetUnitName(u)
			if un and (un == "dota_fountain" or un:find("fountain")) then
				if Entity.IsSameTeam(u, me) ~= want_enemy then
					return Entity.GetAbsOrigin(u)
				end
			end
		end
	end
	return nil
end

function H.ss_fog_eff_hp(hero, rem, now)
	if not hero or not Entity.IsNPC(hero) or not Entity.IsAlive(hero) then return nil, true end
	if not Entity.IsDormant(hero) then
		return H.ss_eff_hp(hero, rem), false
	end
	local mem = state.enemy_hp_mem[hero]
	if not mem or mem.in_fountain or (now - (mem.at or 0)) > 35.0 then
		return nil, true
	end
	local elapsed = math.max(0, now - mem.at) + math.max(0, rem or 1.7)
	local est_hp = math.min(mem.max_hp, mem.hp + (mem.regen + 1.5) * elapsed) + mem.barrier + 15
	return est_hp, true
end

function H.resolve_tp_hero(me, tp_s, base_dmg, now)
	local my_f = H.find_fountain_pos(me, false)
	if my_f and tp_s.pos and H.dist2d(my_f, tp_s.pos) <= 1500 then
		return nil, true
	end
	if tp_s.hero and Entity.IsNPC(tp_s.hero) and Entity.IsHero(tp_s.hero) then
		if Entity.IsSameTeam(tp_s.hero, me) then
			return nil, true
		end
		if not Entity.IsDormant(tp_s.hero) then
			local htr = state.enemies[tp_s.hero]
			if htr and htr.channel_tp and (htr.tp_end or 0) > now then
				tp_s.end_at = htr.tp_end
			end
		end
		return tp_s.hero, false
	end
	for h, htr in pairs(state.enemies) do
		if htr.channel_tp and not htr.dormant and Entity.IsAlive(h) and math.abs((htr.tp_end or 0) - tp_s.end_at) <= 0.95 then
			tp_s.hero = h
			if (htr.tp_end or 0) > now then
				tp_s.end_at = htr.tp_end
			end
			return h, false
		end
	end
	for _, tp_st in pairs(state.tp_starts) do
		if math.abs((tp_st.created_at or 0) - (tp_s.created_at or 0)) <= 0.45 then
			if tp_st.hero and Entity.IsNPC(tp_st.hero) and Entity.IsHero(tp_st.hero) then
				if Entity.IsSameTeam(tp_st.hero, me) then
					return nil, true
				end
				tp_s.hero = tp_st.hero
				return tp_st.hero, false
			elseif tp_st.pos then
				local best_h, best_d, second_d = nil, math.huge, math.huge
				for h, mem in pairs(state.enemy_hp_mem) do
					if Entity.IsNPC(h) and Entity.IsAlive(h) and Entity.IsDormant(h) and not mem.in_fountain and mem.pos then
						local age = now - (mem.at or 0)
						if age <= 30.0 then
							local d = H.dist2d(tp_st.pos, mem.pos)
							if d <= math.max(900, age * 480 + 400) then
								if d < best_d then
									second_d = best_d
									best_d = d
									best_h = h
								elseif d < second_d then
									second_d = d
								end
							end
						end
					end
				end
				if best_h and (second_d == math.huge or best_d < second_d * 0.55) then
					tp_s.hero = best_h
					return best_h, false
				end
			end
		end
	end
	local en_f = H.find_fountain_pos(me, true)
	if en_f and tp_s.pos and H.dist2d(en_f, tp_s.pos) <= 1500 then
		local single_h, cnt = nil, 0
		for h, mem in pairs(state.enemy_hp_mem) do
			if Entity.IsNPC(h) and Entity.IsAlive(h) and Entity.IsDormant(h) and not mem.in_fountain then
				if (now - (mem.at or 0)) <= 25.0 and mem.hp <= base_dmg * 1.15 then
					single_h = h
					cnt = cnt + 1
				end
			end
		end
		if cnt == 1 and single_h then
			tp_s.hero = single_h
			return single_h, false
		end
	end
	return nil, false
end

function H.ss_mana_ok(me, min_pct)
	local max_m = math.max(1, NPC.GetMaxMana(me))
	local cur_m = NPC.GetMana(me)
	return cur_m >= 175 and (cur_m / max_m * 100) >= min_pct
end

function H.ss_target_blocked(h)
	local nm = NPC.GetUnitName(h)
	return state.ss_blocked[h] == true or (nm ~= nil and state.ss_blocked[nm] == true)
end

function H.ss_mode_allows(mode, eff_hp, dmg)
	if mode == 0 then return true end
	if mode == 1 then return dmg >= eff_hp end
	return dmg * 1.35 >= eff_hp
end

function H.ss_allies_overkilling(me, target, eff_dmg)
	if not ui.ss_anti_overkill:Get() then return false end
	local tp = Entity.GetAbsOrigin(target)
	if not tp then return false end
	local my_team = Entity.GetTeamNum(me)
	local dmg = eff_dmg or H.ss_raw_damage(me, target)
	local hp = Entity.GetHealth(target)
	local allies, hitting = 0, false
	for _, h in ipairs(Heroes.GetAll()) do
		if h ~= me and Entity.GetTeamNum(h) == my_team and Entity.IsAlive(h) and not NPC.IsIllusion(h) then
			if H.dist2d(Entity.GetAbsOrigin(h), tp) <= 380 then
				allies = allies + 1
				if NPC.IsAttacking(h) then
					hitting = true
				end
			end
		end
	end
	return allies >= 1 and (allies >= 2 or hitting) and hp <= math.max(120, dmg * 0.35)
end

function H.ss_safe_around_me(me, now)
	local r = ui.ss_safety_rad:Get()
	if r <= 0 then return true end
	local mp = Entity.GetAbsOrigin(me)
	for h, tr in pairs(state.enemies) do
		if H.is_target_eligible(h, me) and not tr.dormant then
			local hp = H.target_pos(h, tr)
			if hp and H.dist2d(mp, hp) <= r then
				return false
			end
		end
	end
	return true
end

function H.ss_in_camera(pos)
	if not pos then return false end
	if Humanizer and type(Humanizer.IsInServerCameraBounds) == "function" then
		return Humanizer.IsInServerCameraBounds(pos) == true
	end
	local _, vis = Render.WorldToScreen(pos)
	return vis == true
end

function H.ss_client_cam_pos()
	if Humanizer and type(Humanizer.GetClientCameraPos) == "function" then
		return Humanizer.GetClientCameraPos()
	end
	return nil
end

function H.ss_move_camera(pos)
	if not pos or not Engine or type(Engine.ExecuteCommand) ~= "function" then return false end
	Engine.ExecuteCommand(string.format("dota_camera_set_lookatpos %.0f %.0f", pos.x, pos.y))
	return true
end

function H.tick_ss_camera(me, now)
	local pend = state.ss_cam_pending_cast
	local sess = state.ss_cam_session
	if pend then
		local cam_ok = H.ss_in_camera(pend.pos)
		local timed_out = now >= (pend.moved_at + 0.65)
		local ready_fire = (now >= pend.fire_at and (cam_ok or not ui.ss_cam_only:Get()))
		if ready_fire then
			state.ss_cam_pending_cast = nil
			local ok_fire = H.cast_ss_or_cata(pend.me, pend.is_cata, pend.pos, pend.target, pend.kind, now, pend.allow_invoke, true)
			if ok_fire and sess then
				sess.return_at = now + 1.75 + ui.ss_cam_return_delay:Get()
			elseif not ok_fire then
				state.ss_cam_session = nil
			end
		elseif timed_out then
			state.ss_cam_pending_cast = nil
			state.ss_cam_session = nil
		end
	end
	sess = state.ss_cam_session
	if not sess then return end
	if not ui.ss_cam_move:Get() then
		state.ss_cam_session = nil
		state.ss_cam_pending_cast = nil
		return
	end
	local cam = H.ss_client_cam_pos()
	if cam and sess.target_pos then
		local d = H.dist2d(cam, sess.target_pos)
		if d <= 450 or H.ss_in_camera(sess.target_pos) then
			sess.settled = true
		elseif sess.settled and d > 700 and (not sess.return_at or now < sess.return_at) then
			state.ss_cam_session = nil
			state.ss_cam_pending_cast = nil
			return
		end
	elseif H.ss_in_camera(sess.target_pos) then
		sess.settled = true
	end
	if sess.return_at then
		if now >= sess.return_at then
			if ui.ss_cam_return:Get() and sess.return_pos then
				H.ss_move_camera(sess.return_pos)
			end
			state.ss_cam_session = nil
			state.ss_cam_pending_cast = nil
		end
	elseif now >= (sess.fail_at or (now + 4.5)) then
		if ui.ss_cam_return:Get() and sess.return_pos then
			H.ss_move_camera(sess.return_pos)
		end
		state.ss_cam_session = nil
		state.ss_cam_pending_cast = nil
	end
end

function H.cast_ss_or_cata(me, is_cata, pos, target, kind, now, allow_invoke, bypass_cam)
	local inv, _ = H.is_invoked(me, "invoker_sun_strike")
	local inv_ab = NPC.GetAbility(me, "invoker_invoke")
	if not inv and (not allow_invoke or not inv_ab or Ability.GetCooldown(inv_ab) > 0.05) then
		return false
	end
	if not bypass_cam and not is_cata and kind ~= "manual" and pos and not H.ss_in_camera(pos) then
		if not ui.ss_cam_move:Get() then
			if ui.ss_cam_only:Get() then return false end
		elseif state.ss_cam_pending_cast or (now - (state.ss_cam_last_at or -99) < ui.ss_cam_cd:Get()) then
			if ui.ss_cam_only:Get() then return false end
		else
			local before = H.ss_client_cam_pos()
			if H.ss_move_camera(pos) then
				state.ss_cam_last_at = now
				state.ss_cam_session = {
					return_pos = before and H.copy_vec(before) or nil,
					target_pos = H.copy_vec(pos),
					moved_at = now,
					return_at = nil,
					fail_at = now + 4.5,
					settled = false,
				}
				if inv then
					state.ss_cam_pending_cast = {
						me = me,
						is_cata = false,
						pos = H.copy_vec(pos),
						target = target,
						kind = kind,
						allow_invoke = allow_invoke,
						moved_at = now,
						fire_at = now + 0.10,
					}
					state.ss_priority_until = now + 0.55
					return true
				end
			elseif ui.ss_cam_only:Get() then
				return false
			end
		end
	end
	state.ss_priority_until = now + 0.55
	local function do_fire()
		local ent = NPC.GetAbility(me, "invoker_sun_strike")
		if not ent or Ability.GetCooldown(ent) > 0.05 or not Ability.IsCastable(ent, NPC.GetMana(me)) then
			return
		end
		local t_now = GameRules.GetGameTime()
		if is_cata then
			Ability.CastTarget(ent, me, false, false, true, "ivp_ss")
			state.ss_last_cast_at = t_now
			state.last_cast_at = t_now
			if ui.cata_refresher:Get() then
				state.pending_cata_refresh = t_now + 0.24
			end
			return
		end
		local aim = pos
		if target and state.enemies[target] and (kind == "moving" or kind == "manual") then
			local tr = state.enemies[target]
			if not tr.dormant then
				aim = H.sun_strike_aim(me, target, tr, t_now) or aim
			end
		end
		if not aim then return end
		Ability.CastPosition(ent, aim, false, false, false, "ivp_ss", false)
		state.ss_last_cast_at = t_now
		state.last_cast_at = t_now
		if state.ss_cam_session and not state.ss_cam_session.return_at then
			state.ss_cam_session.return_at = t_now + 1.75 + ui.ss_cam_return_delay:Get()
		end
		state.active_ss = {
			target = target,
			pos = H.copy_vec(aim),
			cast_at = t_now,
			land_at = t_now + 1.70,
			end_at = t_now + 1.85,
			expire_at = t_now + 1.85,
		}
		if target and kind == "moving" then
			state.ss_shots[#state.ss_shots + 1] = { target = target, fire_at = t_now, check_at = t_now + 2.25, hit = false }
		end
	end
	if inv then
		do_fire()
		return true
	end
	return H.queue_invoke(me, "sun_strike", false, do_fire, true)
end

function H.tick_auto_ss(me, in_combo, now)
	for i = #state.ss_shots, 1, -1 do
		local sh = state.ss_shots[i]
		if now >= sh.check_at then
			if not sh.hit and sh.target and state.enemies[sh.target] then
				local tr = state.enemies[sh.target]
				tr.ss_misses = (tr.ss_misses or 0) + 1
				if ui.ss_dodge_pause:Get() and tr.ss_misses >= 2 then
					tr.ss_paused_until = now + 35
				end
			end
			table.remove(state.ss_shots, i)
		end
	end
	for idx, tp_s in pairs(state.tp_spots) do
		if now > tp_s.end_at + 1.0 then
			state.tp_spots[idx] = nil
		end
	end
	for idx, tp_st in pairs(state.tp_starts) do
		if now > tp_st.end_at + 1.0 then
			state.tp_starts[idx] = nil
		end
	end

	if state.pending_cata_refresh and now >= state.pending_cata_refresh then
		state.pending_cata_refresh = nil
		if not in_combo and H.queue_len() < 3 and not H.is_hero_channelling(me) and not NPC.IsStunned(me) then
			local ss_ab = NPC.GetAbility(me, "invoker_sun_strike")
			if ss_ab and Ability.GetCooldown(ss_ab) > 2.0 then
				local ok_r, ref_ent = H.can_cast_action(me, "refresher", false, false)
				if ok_r and ref_ent then
					Ability.CastNoTarget(ref_ent, false, false, false, "ivp_ss")
					state.ss_last_cast_at = now - 0.55
					return
				end
			end
		end
	end

	if in_combo or state.farm_run or state.invoke_q or state.pending_cast then return end
	if now < state.manual_pause_until or now - (state.ss_last_cast_at or 0) < 0.75 or H.queue_len() >= 3 then return end
	if H.is_hero_channelling(me) or NPC.IsStunned(me) or NPC.IsSilenced(me) then return end
	if NPC.HasState(me, Enum.ModifierState.MODIFIER_STATE_INVISIBLE) and not ui.ss_in_invis:Get() then return end
	if (state.orb_lv and state.orb_lv.E or 0) <= 0 then return end
	local ss_ab = NPC.GetAbility(me, "invoker_sun_strike")
	if not ss_ab or Ability.GetCooldown(ss_ab) > 0.08 then return end

	local base_dmg = H.ss_raw_damage(me, nil)
	local scep = H.has_scepter(me)

	if scep and ui.cata_enable:Get() and H.ss_mana_ok(me, ui.cata_min_mana:Get()) then
		local cata_cnt = 0
		local cata_mode = ui.cata_mode:Get()
		for h, tr in pairs(state.enemies) do
			if H.is_target_eligible(h, me) and not NPC.IsIllusion(h) and not tr.dormant and not tr.unkillable and not H.ss_target_blocked(h) then
				local eff = H.ss_eff_hp(h, 1.75)
				local cata_dmg = H.ss_raw_damage(me, h) * 1.15
				local disabled_ok = (tr.disable_end - now) >= 1.55 or (tr.hard_lock_end - now) >= 1.55
				local torn_ok = ui.cata_tornado:Get() and tr.cyclone_end > now and math.abs((tr.cyclone_end - now) - 1.75) <= 0.35
				if (disabled_ok or torn_ok) and H.ss_mode_allows(cata_mode, eff, cata_dmg) then
					cata_cnt = cata_cnt + 1
				end
			end
		end
		if cata_cnt >= ui.cata_min_heroes:Get() then
			if H.cast_ss_or_cata(me, true, Entity.GetAbsOrigin(me), nil, "cata", now, ui.cata_self_invoke:Get()) then
				return
			end
		end
	end

	if not ui.ss_enable:Get() then return end
	if scep and not ui.ss_with_scepter:Get() then return end
	if not H.ss_mana_ok(me, ui.ss_min_mana:Get()) then return end
	if not H.ss_safe_around_me(me, now) then return end

	local allow_inv = ui.ss_self_invoke:Get()
	if ui.ss_landing:Get() and ui.ss_land_tp:Get() then
		local need_inv = not H.is_invoked(me, "invoker_sun_strike")
		local one_way = H.clamp(NetChannel.GetAvgLatency() * 0.5, 0.01, 0.08)
		local target_rem = 1.70 + 0.05 + one_way + (need_inv and 0.14 or 0.0)
		for idx, tp_s in pairs(state.tp_spots) do
			if not tp_s.fired and tp_s.pos then
				local tp_hero, is_ally_tp = H.resolve_tp_hero(me, tp_s, base_dmg, now)
				if is_ally_tp then
					state.tp_spots[idx] = nil
				else
					local rem = tp_s.end_at - now
					if rem <= target_rem + 0.04 and rem >= target_rem - 0.18 and (now - tp_s.created_at) >= 0.70 then
						local allow_tp = true
						if ui.ss_land_lethal:Get() then
							allow_tp = false
							if tp_hero and Entity.IsNPC(tp_hero) and Entity.IsAlive(tp_hero) and not NPC.IsIllusion(tp_hero) and not H.ss_target_blocked(tp_hero) then
								local htr = state.enemies[tp_hero]
								if not (htr and htr.unkillable) then
									local split = H.ss_split_count(me, tp_s.pos, tp_hero)
									local dmg = H.ss_raw_damage(me, tp_hero) / split
									local eff, is_fog = H.ss_fog_eff_hp(tp_hero, rem, now)
									if eff and dmg >= eff and (is_fog or not H.ss_allies_overkilling(me, tp_hero, dmg)) then
										allow_tp = true
									end
								end
							end
						elseif tp_hero and H.ss_target_blocked(tp_hero) then
							allow_tp = false
						end
						if allow_tp and H.cast_ss_or_cata(me, false, tp_s.pos, tp_hero, "tp", now, allow_inv) then
							tp_s.fired = true
							return
						end
					end
				end
			end
		end
	end

	for h, tr in pairs(state.enemies) do
		if H.is_target_eligible(h, me) and not NPC.IsIllusion(h) and not tr.dormant and not tr.unkillable and not H.ss_target_blocked(h) then
			local pos = H.target_pos(h, tr)
			local raw_dmg = H.ss_raw_damage(me, h)
			local eff = H.ss_eff_hp(h, 1.75)
			if pos then
				if ui.ss_landing:Get() and ui.ss_land_cyclone:Get() and tr.landing_end > now then
					local rem = tr.landing_end - now
					if rem >= 1.55 and rem <= 1.92 then
						local split = H.ss_split_count(me, pos, h)
						local dmg = raw_dmg / split
						if (not ui.ss_land_lethal:Get() or dmg >= eff) and not H.ss_allies_overkilling(me, h, dmg) then
							if H.cast_ss_or_cata(me, false, pos, h, "landing", now, allow_inv) then
								return
							end
						end
					end
				end

				if ui.ss_controlled:Get() and not tr.invuln then
					local split = H.ss_split_count(me, pos, h)
					local dmg = raw_dmg / split
					if not H.ss_allies_overkilling(me, h, dmg) then
						local fire_ctrl = false
						if ui.ss_hard_always:Get() and (tr.hard_lock_end - now) >= 1.55 then
							fire_ctrl = true
						elseif ui.ss_channel:Get() and tr.channel_spell and not tr.channel_tp and H.ss_mode_allows(ui.ss_ctrl_mode:Get(), eff, dmg) then
							fire_ctrl = true
						elseif (tr.disable_end - now) >= 1.60 and H.ss_mode_allows(ui.ss_ctrl_mode:Get(), eff, dmg) then
							fire_ctrl = true
						end
						if fire_ctrl then
							if H.cast_ss_or_cata(me, false, pos, h, "ctrl", now, allow_inv) then
								return
							end
						end
					end
				end

				if ui.ss_moving:Get() and not tr.invuln and (tr.cyclone_end or 0) <= now then
					local dodge_ok = not ui.ss_dodge_pause:Get() or now >= (tr.ss_paused_until or 0)
					if dodge_ok and now >= (tr.zigzag_until or 0) then
						if tr.straight_since and (now - tr.straight_since) >= ui.ss_walk_time:Get() then
							local aim = H.sun_strike_aim(me, h, tr, now)
							if aim then
								local split = H.ss_split_count(me, aim, h)
								local dmg = raw_dmg / split
								if dmg >= eff and not H.ss_allies_overkilling(me, h, dmg) then
									if H.cast_ss_or_cata(me, false, aim, h, "moving", now, allow_inv) then
										return
									end
								end
							end
						elseif tr.idle_since and (now - tr.idle_since) >= ui.ss_idle_time:Get() then
							local split = H.ss_split_count(me, pos, h)
							local dmg = raw_dmg / split
							if dmg >= eff and not H.ss_allies_overkilling(me, h, dmg) then
								if H.cast_ss_or_cata(me, false, pos, h, "moving", now, allow_inv) then
									return
								end
							end
						end
					end
				end
			end
		end
	end

	if ui.ss_roshan:Get() or ui.ss_tormentor:Get() then
		if not state._boss_scan_at or now - state._boss_scan_at >= 0.25 then
			state._boss_scan_at = now
			for _, u in ipairs(NPCs.GetAll() or {}) do
				if Entity.IsAlive(u) then
					local is_rosh = ui.ss_roshan:Get() and NPC.IsRoshan and NPC.IsRoshan(u)
					local is_torm = ui.ss_tormentor:Get() and NPC.IsTormentor and NPC.IsTormentor(u)
					if is_rosh or is_torm then
						local hp = Entity.GetHealth(u)
						local b = state.boss_dps[u]
						if not b then
							state.boss_dps[u] = { hp = hp, at = now, dps = 0 }
						else
							local dt = now - b.at
							if dt >= 0.20 then
								local inst_dps = math.max(0, (b.hp - hp) / dt)
								b.dps = b.dps * 0.55 + inst_dps * 0.45
								b.hp = hp
								b.at = now
							end
							if b.dps >= 45 and hp > 0 and (hp - b.dps * 1.72) <= base_dmg then
								local bp = Entity.GetAbsOrigin(u)
								if bp and H.cast_ss_or_cata(me, false, bp, nil, "boss", now, allow_inv) then
									return
								end
							end
						end
					end
				end
			end
		end
	end
end

function H.refresh_topbar_rects(me, scr, now)
	local has_any = R.topbar_rects and R.topbar_rects[0] ~= nil
	local ttl = has_any and 0.75 or 0.45
	if (now - (R.topbar_rects_at or 0) < ttl) and R.topbar_rects_w == scr.x then return end
	R.topbar_rects_at = now
	R.topbar_rects_w = scr.x
	R.topbar_rects = {}
	local is_rad = Entity.GetTeamNum(me) == Enum.TeamNum.TEAM_RADIANT
	local mid_x = scr.x * 0.50
	local found = {}
	local seen_x = {}
	local function add_hero_img(img)
		if not img or not img:IsValid() or not img:IsVisible() then return end
		local b = img:GetBounds()
		if not b or not b.w or not b.h or b.w <= 20 or b.h <= 15 or b.y < 0 or b.y >= 140 then return end
		local side_ok = is_rad and (b.x >= mid_x) or (not is_rad and (b.x + b.w) <= mid_x)
		if not side_ok or b.x < 0 or (b.x + b.w) > scr.x then return end
		local kx = math.floor(b.x / 6)
		if not seen_x[kx] then
			seen_x[kx] = true
			found[#found + 1] = { x = b.x, y = b.y, w = b.w, h = b.h }
		end
	end
	local function scan_node(node, depth)
		if not node or not node:IsValid() or depth > 3 then return end
		local n = node:GetChildCount() or 0
		for i = 0, n - 1 do
			local ch = node:GetChild(i)
			if ch and ch:IsValid() and ch:IsVisible() then
				if ch:GetID() == "HeroImage" then
					add_hero_img(ch)
				else
					local hi = ch:FindChildTraverse("HeroImage")
					if hi and hi:IsValid() then
						add_hero_img(hi)
					elseif depth < 3 then
						scan_node(ch, depth + 1)
					end
				end
			end
		end
	end
	local c_names = is_rad
		and { "TopBarDirePlayersContainer", "TopBarDirePlayers" }
		or { "TopBarRadiantPlayersContainer", "TopBarRadiantPlayers" }
	local tb_root = Panorama.GetPanelByPath({ "DotaHud", "Hud", "HUDElements", "topbar" })
	for _, cname in ipairs(c_names) do
		local c = Panorama.GetPanelByPath({ "DotaHud", "Hud", "HUDElements", "topbar", cname })
			or (tb_root and tb_root:FindChildTraverse(cname))
		if c and c:IsValid() then
			scan_node(c, 0)
			if #found >= 5 then break end
		end
	end
	if #found < 5 and tb_root and tb_root:IsValid() then
		local prefix = is_rad and "DirePlayer" or "RadiantPlayer"
		for k = 0, 9 do
			local p = tb_root:FindChildTraverse(prefix .. k)
			if p and p:IsValid() and p:IsVisible() then
				add_hero_img(p:FindChildTraverse("HeroImage") or p)
			end
		end
	end
	table.sort(found, function(a, b) return a.x < b.x end)
	for idx = 1, math.min(5, #found) do
		R.topbar_rects[idx - 1] = found[idx]
	end
end

function H.draw_auto_ss(me, scr, now)
	local ss_exp = state.active_ss and (state.active_ss.end_at or state.active_ss.expire_at)
	if ui.ss_visual:Get() and ss_exp and state.active_ss.pos and now < ss_exp then
		local pos = state.active_ss.pos
		local ring = {}
		local ring_ok = true
		for k = 0, 16 do
			local ang = (k / 16) * (math.pi * 2)
			local px, py = pos.x + math.cos(ang) * 175, pos.y + math.sin(ang) * 175
			local sp = Render.WorldToScreen(Vector(px, py, pos.z + 10))
			if not sp then ring_ok = false; break end
			ring[k + 1] = sp
		end
		if ring_ok then
			Render.PolyLine(ring, Color(255, 168, 64, 220), 2.2)
		end
		local c_sp, c_vis = Render.WorldToScreen(Vector(pos.x, pos.y, pos.z + 16))
		if c_sp and c_vis then
			local rem = math.max(0, ss_exp - now)
			local txt = string.format("%.1fs", rem)
			local tsz = Render.TextSize(R.font_b, 12, txt)
			Render.Text(R.font_b, 12, txt, Vec2(c_sp.x - tsz.x * 0.5, c_sp.y - tsz.y * 0.5), Color(255, 224, 150, 255))
		end
	end

	if not ui.ss_quick_bar:Get() then return end
	if ui.hide_under_menu:Get() and Menu.Opened() then return end
	if (state.orb_lv and state.orb_lv.E or 0) <= 0 then return end

	H.refresh_topbar_rects(me, scr, now)
	local enemy_players = {}
	for _, player in ipairs(Players.GetAll()) do
		local ah = Player.GetAssignedHero(player)
		if ah and not Entity.IsSameTeam(me, ah) and Entity.IsHero(ah) and not NPC.IsIllusion(ah) then
			local ts = Player.GetPlayerTeamSlot(player)
			if type(ts) == "number" and ts >= 0 and ts <= 4 then
				enemy_players[#enemy_players + 1] = { hero = ah, slot = ts }
			end
		end
	end
	if #enemy_players == 0 then return end
	table.sort(enemy_players, function(a, b) return a.slot < b.slot end)

	local sc = H.clamp(scr.y / 1080, 0.72, 1.35)
	local fb_pw = 58 * sc
	local fb_gap = 2 * sc
	local fb_cg = 136 * sc
	local fb_ph = 40 * sc
	local fb_tw = fb_pw * 5 + fb_gap * 4
	local on_right = Entity.GetTeamNum(me) == Enum.TeamNum.TEAM_RADIANT
	local fb_x0 = on_right and (scr.x * 0.5 + fb_cg * 0.5) or (scr.x * 0.5 - fb_cg * 0.5 - fb_tw)

	local ss_ab = NPC.GetAbility(me, "invoker_sun_strike")
	local ss_cd = ss_ab and Ability.GetCooldown(ss_ab) or 99
	local ss_mana_ok = NPC.GetMana(me) >= 175
	local ss_ready = ss_cd <= 0.1 and ss_mana_ok
	local icon_sz = math.floor(14 * sc)
	local pill_h = math.floor(18 * sc)
	local pill_w = math.floor(54 * sc)
	local ss_img = H.img(K.SPELLS.sun_strike.icon)

	for _, ep in ipairs(enemy_players) do
		local h = ep.hero
		local slot = ep.slot
		local rect = R.topbar_rects[slot]
		local px, py, pw, ph
		if rect then
			px, py, pw, ph = rect.x, rect.y, rect.w, rect.h
		else
			px = fb_x0 + slot * (fb_pw + fb_gap)
			py = 2 * sc
			pw = fb_pw
			ph = fb_ph
		end
		local x = math.floor(px + (pw - pill_w) * 0.5)
		local y = math.floor(py + ph + 4 * sc)

		local alive = Entity.IsAlive(h)
		local blocked = H.ss_target_blocked(h)
		local tr = state.enemies[h]
		local hp = alive and Entity.GetHealth(h) or 0
		local pos = tr and H.target_pos(h, tr) or (not Entity.IsDormant(h) and Entity.GetAbsOrigin(h) or nil)
		local split = pos and H.ss_split_count(me, pos, h) or 1
		local raw_dmg = H.ss_raw_damage(me, h)
		local dmg = raw_dmg / split
		local eff_hp = alive and H.ss_eff_hp(h, 1.70) or 99999
		local killable = alive and not blocked and ss_ready and dmg >= eff_hp

		local hovered = Input.IsCursorInRect(x, y, pill_w, pill_h)
		local bg_col = Color(14, 16, 22, hovered and 235 or 198)
		local bd_col = Color(255, 255, 255, 38)
		local txt = "SS"
		local txt_col = Color(220, 224, 232, 235)
		if blocked then
			bd_col = Color(232, 82, 82, 220)
			txt = "OFF"
			txt_col = Color(232, 98, 90, 240)
		elseif not alive then
			txt = "--"
			txt_col = Color(130, 134, 142, 165)
		elseif killable then
			bg_col = Color(24, 62, 38, hovered and 245 or 215)
			bd_col = Color(95, 235, 130, 245)
			txt = split > 1 and ("K/" .. split) or "KILL"
			txt_col = Color(115, 248, 150, 255)
		elseif ss_cd > 0.1 then
			txt = string.format("%ds", math.ceil(ss_cd))
			txt_col = Color(175, 180, 190, 210)
		elseif split > 1 then
			bd_col = Color(255, 196, 110, 175)
			txt = "x/" .. split
			txt_col = Color(255, 210, 130, 240)
		elseif hovered then
			bd_col = Color(255, 196, 110, 240)
			txt_col = Color(255, 220, 150, 255)
		end

		Render.Blur(Vec2(x, y), Vec2(x + pill_w, y + pill_h), 0.85, 0.85, 5, Enum.DrawFlags.RoundCornersAll)
		Render.FilledRect(Vec2(x, y), Vec2(x + pill_w, y + pill_h), bg_col, 5, Enum.DrawFlags.RoundCornersAll)
		Render.Rect(Vec2(x, y), Vec2(x + pill_w, y + pill_h), bd_col, 5, Enum.DrawFlags.RoundCornersAll, killable and 1.6 or 1.0)
		if ss_img then
			local iy = y + math.floor((pill_h - icon_sz) * 0.5)
			Render.Image(ss_img, Vec2(x + 3, iy), Vec2(icon_sz, icon_sz), Color(255, 255, 255, (alive and not blocked and ss_ready) and 255 or 125), 3, Enum.DrawFlags.RoundCornersAll, Vec2(0, 0), Vec2(1, 1), (not alive or blocked) and 0.85 or 0)
		end
		local tx = x + 5 + icon_sz
		local tsz = Render.TextSize(R.font_b, math.max(9, math.floor(10 * sc)), txt)
		local ty = y + math.floor((pill_h - tsz.y) * 0.5)
		Render.Text(R.font_b, math.max(9, math.floor(10 * sc)), txt, Vec2(tx + math.floor((pill_w - icon_sz - 7 - tsz.x) * 0.5), ty), txt_col)
		H.register_hit(x, y, pill_w, pill_h, "ss_portrait", h)
	end
end

function H.draw_target_ring(me)
	if not ui.target_indicator:Get() then return end
	local t = state.locked_target
	local now = GameRules.GetGameTime()
	if not H.is_target_fog_valid(t, me, now) then return end
	local tr = state.enemies[t]
	local pos = H.target_pos(t, tr)
	if not pos then return end
	local sp, vis = Render.WorldToScreen(pos)
	if vis and sp then
		if tr and tr.dormant then
			Render.Circle(sp, 22, Color(242, 178, 72, 220), 2.0, 0, 1.0, false, 32)
			Render.Text(R.font_n, 11, L("ivp_hud_fow"), Vec2(sp.x - 14, sp.y - 38), Color(242, 178, 72, 240))
		else
			Render.Circle(sp, 22, Color(232, 98, 90, 210), 2.0, 0, 1.0, false, 32)
		end
	end
end

function H.sync_hero_binds(me)
	local is_invoker = me ~= nil and NPC.GetUnitName(me) == K.HERO_NAME
	local on = ui.enable:Get()
	local show_island = is_invoker and on
	local allow_bind = on and (me == nil or is_invoker)
	local pm_eq1 = ui.precast_mode:Get() == 1
	local sig = (show_island and 1 or 0) + (allow_bind and 2 or 0) + (pm_eq1 and 4 or 0)
	if state.binds_hero_sig == sig then return end
	state.binds_hero_sig = sig
	local binds = {
		ui.combo_key, ui.cursor_key, ui.precast_key, ui.builder_key,
		ui.slot_bind_d, ui.bind_self_ghost, ui.bind_self_alacrity, ui.iw_farm_key,
	}
	for i = 1, K.MAX_SLOTS do
		binds[#binds + 1] = ui.slot_binds[i]
	end
	for _, id in ipairs(K.BIND_SPELLS) do
		binds[#binds + 1] = ui.spell_binds[id]
	end
	for _, b in ipairs(binds) do
		if b then
			b:ShowInBindIsland(show_island)
			b:Disabled(not allow_bind or (b == ui.precast_key and not pm_eq1))
		end
	end
end

local script = {}

function script.OnUpdate()
	local me = Heroes.GetLocal()
	H.sync_hero_binds(me)
	if not ui.enable:Get() then return end
	if not me or NPC.GetUnitName(me) ~= K.HERO_NAME then return end
	H.load_store()
	if not Entity.IsAlive(me) or GameRules.IsPaused() then return end

	local now = GameRules.GetGameTime()
	state.orb_lv = H.orb_levels(me)
	state.d_name, state.f_name = H.slot_names(me)
	H.update_enemies(me, now)
	H.tick_binds(me, now)
	H.tick_invoke(me, now)

	if state.quick_wall then
		if now >= state.quick_wall.expire_at then
			state.quick_wall = nil
			state.wall_turn = nil
		else
			local wr = H.align_ice_wall(me, nil, state.quick_wall.pos, nil, now, false)
			if wr == "cast" then
				H.cast_order(me, "ice_wall", nil, state.quick_wall.pos, nil)
				state.quick_wall = nil
			elseif wr == "skip" then
				state.quick_wall = nil
			end
		end
	end

	local captured = Input.IsInputCaptured()
	local combo_down = (not captured) and ui.combo_key:IsDown()
	local cursor_down = (not captured) and ui.cursor_key:IsDown()
	local in_combo = combo_down or cursor_down

	if in_combo and not state.was_in_combo then
		if state.invoke_q and not state.invoke_q.is_auto_ss then
			state.invoke_q = nil
		end
		state.quick_wall = nil
		state.farm_run = nil
		state.pending_cast = nil
		state.wave = nil
		state.tornado_missed = nil
		state.combo_ghost_fired = false
	end

	if in_combo then
		state.was_in_combo = true
		if cursor_down then
			if ui.cursor_follow:Get() or not state.locked_cursor then
				state.locked_cursor = H.copy_vec(Input.GetWorldCursorPos())
			end
			H.tick_combo(me, nil, true, now)
		else
			state.locked_cursor = nil
			local target = H.select_target(me)
			H.tick_combo(me, target, false, now)
		end
	else
		if state.was_in_combo then
			H.try_combo_end_ghost(me, "release", now)
			state.was_in_combo = false
		end
		H.reset_combo_run()
		state.locked_target = nil
		if state.invoke_q then
			state.status_key = "ivp_st_invoke"
			state.status_detail = H.action_display_name(state.invoke_q.spell_id)
		else
			state.status_key = "ivp_st_idle"
			state.status_detail = ""
		end
	end

	H.tick_automation(me, in_combo, now)
	H.tick_ss_camera(me, now)
	H.tick_auto_ss(me, in_combo, now)
	H.tick_ice_wall_farm(me, in_combo, now)
	H.tick_precast(me, in_combo, now)
	H.tick_auto_orbs(me, in_combo, now)
	H.tick_forged_utility(me, in_combo, now)
end

function script.OnDraw()
	if not ui.enable:Get() then return end
	local me = Heroes.GetLocal()
	if not me or NPC.GetUnitName(me) ~= K.HERO_NAME then return end
	H.load_store()
	local now = GameRules.GetGameTime()
	H.ensure_render()
	R.frame_id = (R.frame_id or 0) + 1
	local scr = Render.ScreenSize()
	local mx, my = Input.GetCursorPos()
	local lmb_down = Input.IsKeyDown(Enum.ButtonCode.KEY_MOUSE1, true) == true
	if lmb_down and not R.lmb_was_down and not R.drag and state.builder_open and R.builder_queue and R.builder_queue.slot == state.builder_slot then
		local bq = R.builder_queue
		local sl = state.slots[state.builder_slot]
		if sl and sl.actions and bq.count == #sl.actions and my >= bq.y0 and my <= bq.y0 + bq.qh then
			local step = bq.qsz + bq.gap
			for idx = 1, bq.count do
				local ax = bq.x0 + (idx - 1) * step
				if mx >= ax and mx <= ax + bq.qsz then
					R.drag = {
						kind = "reorder_queue",
						slot = state.builder_slot,
						from_idx = idx,
						aid = sl.actions[idx],
						sx = mx,
						sy = my,
						started_frame = R.frame_id,
					}
					break
				end
			end
		end
	end
	if R.drag and not lmb_down and (R.frame_id - (R.drag.started_frame or 0)) >= 2 then
		H.finish_drag(mx, my)
	end
	R.lmb_was_down = lmb_down
	if R.swallow and not lmb_down and not R.drag then
		R.swallow = false
	end
	R.hitboxes = {}
	if R.drag then
		local dx = mx - R.drag.sx
		local dy = my - R.drag.sy
		if R.drag.kind == "drag_cd" then
			state.cd_pos = { x = R.drag.ox + dx, y = R.drag.oy + dy }
		elseif R.drag.kind == "drag_bar" then
			state.bar_pos = { x = R.drag.ox + dx, y = R.drag.oy + dy }
		elseif R.drag.kind == "drag_builder" then
			state.builder_pos = { x = R.drag.ox + dx, y = R.drag.oy + dy }
		end
	end
	H.draw_ice_wall_farm(me, scr, now)
	H.draw_auto_ss(me, scr, now)
	H.draw_target_ring(me)
	H.draw_ability_indicator(me)
	H.draw_inventory_badges(me, scr, now)
	H.draw_spell_bar(me, scr)
	H.draw_combo_bar(me, scr)
	H.draw_builder(me, scr)
end

function script.OnKeyEvent(data)
	if not ui.enable:Get() then return true end
	local me = Heroes.GetLocal()
	if not me or NPC.GetUnitName(me) ~= K.HERO_NAME then return true end
	local is_lmb = data.key == Enum.ButtonCode.KEY_MOUSE1
	local is_rmb = data.key == Enum.ButtonCode.KEY_MOUSE2
	if is_lmb or is_rmb then
		if data.event == Enum.EKeyEvent.EKeyEvent_KEY_UP then
			if is_lmb and R.drag then
				local mx, my = Input.GetCursorPos()
				H.finish_drag(mx, my)
				R.swallow = false
				return false
			end
			if R.swallow then
				R.swallow = false
				return false
			end
		elseif data.event == Enum.EKeyEvent.EKeyEvent_KEY_DOWN then
			if is_lmb and R.drag then
				R.swallow = true
				return false
			end
			if is_rmb and R.drag then
				R.drag = nil
				R.swallow = true
				return false
			end
			if is_lmb and R.swallow then
				return false
			end
			local mx, my = Input.GetCursorPos()
			local captured = Input.IsInputCaptured()
			local br = state.builder_open and R.builder_rect or nil
			local over_builder = br ~= nil and mx >= br.x and mx <= br.x + br.w and my >= br.y and my <= br.y + br.h
			if not captured or over_builder then
				for i = #R.hitboxes, 1, -1 do
					local hb = R.hitboxes[i]
					if mx >= hb.x and mx <= hb.x + hb.w and my >= hb.y and my <= hb.y + hb.h then
						if hb.kind == "toggle_inv_item" and is_lmb then
							local clk = os.clock()
							local same_id = (R.last_hud_toggle_id == hb.payload.id)
							local dt_t = clk - (R.last_hud_toggle_at or 0)
							if dt_t >= (same_id and 0.20 or 0.08) then
								H.toggle_hud_item(hb.payload.id, hb.payload.kind)
								R.last_hud_toggle_at = clk
								R.last_hud_toggle_id = hb.payload.id
							end
							R.swallow = true
							return false
						elseif hb.kind == "toggle_builder" and is_lmb then
							local clk = os.clock()
							if clk - (R.last_ui_toggle_at or 0) >= 0.14 then
								state.builder_open = hb.payload == true and (not state.builder_open) or false
								if state.builder_open then
									state.builder_slot = H.clamp(state.active_slot or 0, 0, ui.slot_count:Get())
								end
								R.last_ui_toggle_at = clk
							end
							R.swallow = true
							return false
						elseif hb.kind == "select_slot" and is_lmb then
							state.active_slot = hb.payload
							H.reset_combo_run()
							H.save_store()
							R.swallow = true
							return false
						elseif hb.kind == "builder_tab" and is_lmb then
							state.builder_slot = hb.payload
							state.active_slot = hb.payload
							H.reset_combo_run()
							H.save_store()
							R.swallow = true
							return false
						elseif hb.kind == "toggle_dyn_spell" and is_lmb then
							local clk = os.clock()
							local same_lbl = (R.last_dyn_toggle_lbl == hb.payload)
							local dt_d = clk - (R.last_dyn_toggle_at or 0)
							if dt_d >= (same_lbl and 0.16 or 0.06) then
								local cur = ui.dyn_spells:Get(hb.payload) == true
								ui.dyn_spells:Set(hb.payload, not cur)
								R.last_dyn_toggle_at = clk
								R.last_dyn_toggle_lbl = hb.payload
							end
							R.swallow = true
							return false
						elseif hb.kind == "dyn_enable_all" and is_lmb then
							local clk = os.clock()
							if clk - (R.last_ui_toggle_at or 0) >= 0.14 then
								for _, entry in ipairs(K.DYN_SPELLS) do
									ui.dyn_spells:Set(entry.label, true)
								end
								R.last_ui_toggle_at = clk
							end
							R.swallow = true
							return false
						elseif hb.kind == "toggle_timed" and is_lmb then
							local clk = os.clock()
							if clk - (R.last_ui_toggle_at or 0) >= 0.14 then
								local sl = state.slots[hb.payload]
								if sl then
									sl.timed = not sl.timed
									state.slots_customized = true
									H.save_store()
								end
								R.last_ui_toggle_at = clk
							end
							R.swallow = true
							return false
						elseif hb.kind == "toggle_smart_items" and is_lmb then
							local clk = os.clock()
							if clk - (R.last_ui_toggle_at or 0) >= 0.14 then
								local sl = state.slots[hb.payload]
								if sl then
									sl.smart_items = sl.smart_items == false
									state.slots_customized = true
									H.save_store()
								end
								R.last_ui_toggle_at = clk
							end
							R.swallow = true
							return false
						elseif hb.kind == "clear_slot" and is_lmb then
							local sl = state.slots[hb.payload]
							if sl then
								sl.actions = {}
								state.slots_customized = true
								H.save_store()
							end
							R.swallow = true
							return false
						elseif hb.kind == "add_action" and is_lmb then
							local sl = state.slots[state.builder_slot]
							if sl and H.can_add_action_to_slot(sl.actions, hb.payload) then
								sl.actions[#sl.actions + 1] = hb.payload
								state.slots_customized = true
								H.save_store()
							end
							R.swallow = true
							return false
						elseif hb.kind == "queue_action" then
							local sl = state.slots[state.builder_slot]
							if sl and sl.actions and hb.payload >= 1 and hb.payload <= #sl.actions then
								if is_lmb then
									R.drag = {
										kind = "reorder_queue",
										slot = state.builder_slot,
										from_idx = hb.payload,
										aid = sl.actions[hb.payload],
										sx = mx,
										sy = my,
										started_frame = R.frame_id,
									}
								elseif is_rmb then
									table.remove(sl.actions, hb.payload)
									sl.actions = H.sanitize_slot_actions(sl.actions)
									state.slots_customized = true
									H.save_store()
								end
							end
							R.swallow = true
							return false
						elseif hb.kind == "invoke_spell" and is_lmb then
							H.queue_invoke(me, hb.payload, ui.precast_d:Get())
							R.swallow = true
							return false
						elseif hb.kind == "ss_portrait" then
							local th = hb.payload
							if th and Entity.IsNPC(th) then
								if is_rmb then
									local nm = NPC.GetUnitName(th)
									if nm then
										state.ss_blocked[nm] = not state.ss_blocked[nm]
									end
								elseif is_lmb and Entity.IsAlive(th) then
									local now = GameRules.GetGameTime()
									local tr = state.enemies[th]
									local aim = tr and not tr.dormant and H.sun_strike_aim(me, th, tr, now) or (tr and tr.last_seen_pos) or Entity.GetAbsOrigin(th)
									if aim then
										H.cast_ss_or_cata(me, false, aim, th, "manual", now, true)
									end
								end
							end
							R.swallow = true
							return false
						elseif (hb.kind == "drag_cd" or hb.kind == "drag_bar" or hb.kind == "drag_builder") and is_lmb then
							R.drag = { kind = hb.kind, sx = mx, sy = my, ox = hb.payload.ox, oy = hb.payload.oy, started_frame = R.frame_id }
							R.swallow = true
							return false
						end
					end
				end
				if over_builder then
					R.swallow = true
					return false
				end
			end
		end
	end
	return true
end

function script.OnPrepareUnitOrders(data)
	if not data or not ui.enable:Get() then return true end
	local me = Heroes.GetLocal()
	if not me or NPC.GetUnitName(me) ~= K.HERO_NAME then return true end
	local now = GameRules.GetGameTime()
	local id = data.identifier
	local is_ivp = id and tostring(id):sub(1, 4) == "ivp_"
	if not is_ivp then
		local ordered_forges = {}
		local seen_f = {}
		if H.is_my_forge(me, data.npc) then
			ordered_forges[#ordered_forges + 1] = data.npc
			seen_f[data.npc] = true
		end
		if data.orderIssuer == Enum.PlayerOrderIssuer.DOTA_ORDER_ISSUER_SELECTED_UNITS or not data.npc then
			local pl = data.player or Players.GetLocal()
			local sel = pl and Player.GetSelectedUnits(pl) or nil
			if sel then
				for _, u in ipairs(sel) do
					if not seen_f[u] and H.is_my_forge(me, u) then
						ordered_forges[#ordered_forges + 1] = u
						seen_f[u] = true
					end
				end
			end
		end
		if #ordered_forges > 0 then
			if data.order == Enum.UnitOrder.DOTA_UNIT_ORDER_ATTACK_TARGET and data.target and Entity.IsNPC(data.target) and Entity.IsAlive(data.target) and not Entity.IsSameTeam(me, data.target) then
				for _, u in ipairs(ordered_forges) do
					state.forge_targets[u] = { target = data.target, at = now }
				end
			elseif data.order == Enum.UnitOrder.DOTA_UNIT_ORDER_MOVE_TO_POSITION
				or data.order == Enum.UnitOrder.DOTA_UNIT_ORDER_MOVE_TO_TARGET
				or data.order == Enum.UnitOrder.DOTA_UNIT_ORDER_STOP
				or data.order == Enum.UnitOrder.DOTA_UNIT_ORDER_HOLD_POSITION
				or data.order == Enum.UnitOrder.DOTA_UNIT_ORDER_ATTACK_MOVE
			then
				for _, u in ipairs(ordered_forges) do
					state.forge_targets[u] = nil
				end
			end
		end
	end
	local is_me_order = (data.npc == me)
	if not is_me_order and not data.npc and not is_ivp then
		if data.orderIssuer == Enum.PlayerOrderIssuer.DOTA_ORDER_ISSUER_HERO_ONLY then
			is_me_order = true
		elseif data.ability then
			local ab_nm = Ability.GetName(data.ability)
			if ab_nm and NPC.GetAbility(me, ab_nm) == data.ability then
				is_me_order = true
			end
		end
	end
	if is_me_order and not is_ivp then
		if data.order == Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_NO_TARGET
			or data.order == Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_POSITION
			or data.order == Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_TARGET
			or data.order == Enum.UnitOrder.DOTA_UNIT_ORDER_VECTOR_TARGET_POSITION
			or data.order == Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_TOGGLE
		then
			local ab_name = data.ability and Ability.GetName(data.ability) or ""
			local captured_m = Input.IsInputCaptured()
			local combo_down = (not captured_m) and (ui.combo_key:IsDown() or ui.cursor_key:IsDown())
			if not combo_down and state.invoke_q and not state.invoke_q.is_auto_ss then
				state.invoke_q = nil
			end
			local orb_p = math.max(ui.manual_pause:Get(), ui.default_orb_delay:Get())
			if ab_name == K.ORBS.Q or ab_name == K.ORBS.W or ab_name == K.ORBS.E then
				state.orb_manual_pause_until = math.max(state.orb_manual_pause_until or 0, now + orb_p)
				state.precast_pause_until = math.max(state.precast_pause_until or 0, now + math.max(3.5, ui.manual_pause:Get() * 2.0))
				state.orb_burst = nil
				state.moving_since = nil
			elseif ab_name == "invoker_invoke" then
				state.orb_manual_pause_until = math.max(state.orb_manual_pause_until or 0, now + orb_p)
				state.precast_pause_until = math.max(state.precast_pause_until or 0, now + math.max(6.0, ui.manual_pause:Get() * 3.5))
				state.orb_burst = nil
			else
				state.manual_pause_until = now + ui.manual_pause:Get()
				state.orb_manual_pause_until = math.max(state.orb_manual_pause_until or 0, now + orb_p)
				state.precast_pause_until = math.max(state.precast_pause_until or 0, now + math.max(2.5, ui.manual_pause:Get() * 1.5))
			end
		end
	end
	if is_me_order and (data.order == Enum.UnitOrder.DOTA_UNIT_ORDER_ATTACK_TARGET or data.order == Enum.UnitOrder.DOTA_UNIT_ORDER_ATTACK_MOVE) then
		if ui.auto_orbs:Get() and ui.exort_attack:Get() and ui.orb_allowed:Get("Exort") and (state.orb_lv.E or 0) > 0 then
			if not (ui.orb_no_invis:Get() and (NPC.HasState(me, Enum.ModifierState.MODIFIER_STATE_INVISIBLE) or NPC.HasModifier(me, "modifier_invoker_ghost_walk_self") or NPC.HasModifier(me, "modifier_invoker_ghost_walk"))) then
				if not state.invoke_q and not state.pending_cast and not state.wall_turn and now >= state.manual_pause_until and now >= (state.orb_manual_pause_until or 0) then
					local captured = Input.IsInputCaptured()
					local in_combo = (not captured) and (ui.combo_key:IsDown() or ui.cursor_key:IsDown())
					local om = ui.orb_mode:Get()
					if (om == 1 or (om == 0 and not in_combo) or (om == 2 and in_combo)) and not (in_combo and (now - (state.last_combo_cast_at or 0)) < 0.80) then
						state.orb_burst = { orb = "E", until_at = now + 0.45 }
						local cur = H.active_orbs(me)
						local ec = 0
						for _, o in ipairs(cur) do
							if o == "E" then ec = ec + 1 end
						end
						if ec < 3 and now - state.last_orb_press_at >= 0.02 and H.queue_len() < 3 then
							local orb_ab = NPC.GetAbility(me, K.ORBS.E)
							if orb_ab and Ability.GetLevel(orb_ab) > 0 then
								Ability.CastNoTarget(orb_ab, false, false, false, "ivp_autoorb")
								state.last_orb_kind = "E"
								state.last_orb_kind_at = now
								state.last_orb_press_at = now
								state.last_orb_switch_at = now
							end
						end
					end
				end
			end
		end
	end
	return true
end

function script.OnProjectile(data)
	if not ui.enable:Get() or not data then return end
	local me = Heroes.GetLocal()
	if not me or NPC.GetUnitName(me) ~= K.HERO_NAME then return end
	if data.source == me and data.isAttack then
		state.last_atk_launch_at = GameRules.GetGameTime()
	end
end

function script.OnUnitInventoryUpdated(npc)
	local me = Heroes.GetLocal()
	if me and npc == me then
		R.inv_rects_at = 0
	end
end

function script.OnEntityHurt(data)
	if not ui.enable:Get() or not data then return end
	local me = Heroes.GetLocal()
	if not me or NPC.GetUnitName(me) ~= K.HERO_NAME then return end
	if data.source == me and data.target and (data.damage or 0) >= 80 then
		for _, sh in ipairs(state.ss_shots) do
			if not sh.hit and sh.target == data.target then
				sh.hit = true
				local tr = state.enemies[sh.target]
				if tr then
					tr.ss_misses = 0
					tr.ss_paused_until = 0
				end
			end
		end
	end
end

function script.OnParticleCreate(data)
	if not ui.enable:Get() then return end
	local me = Heroes.GetLocal()
	if not me or NPC.GetUnitName(me) ~= K.HERO_NAME then return end
	local fn = data and (data.fullName or data.name) or nil
	if fn and H.is_escape_particle(fn) then
		local ent = data.entity or data.entityForModifiers
		if ent ~= me then
			local now = GameRules.GetGameTime()
			state.fog_escapes[data.index] = { ent = ent, until_at = now + 2.5 }
			H.mark_fog_escape(nil, ent)
		end
	end
	if fn then
		local lfn = tostring(fn):lower()
		if lfn:find("teleport_end") then
			local ent = data.entity or data.entityForModifiers
			if not ent or not Entity.IsSameTeam(ent, me) then
				local now = GameRules.GetGameTime()
				state.tp_spots[data.index] = {
					pos = data.position and H.copy_vec(data.position) or nil,
					hero = (ent and Entity.IsHero(ent)) and ent or nil,
					created_at = now,
					end_at = now + 3.0,
					fired = false,
				}
			end
		elseif lfn:find("teleport_start") then
			local ent = data.entity or data.entityForModifiers
			if not ent or not Entity.IsSameTeam(ent, me) then
				local now = GameRules.GetGameTime()
				state.tp_starts[data.index] = {
					pos = data.position and H.copy_vec(data.position) or nil,
					hero = (ent and Entity.IsHero(ent)) and ent or nil,
					created_at = now,
					end_at = now + 3.0,
				}
			end
		end
	end
end

function script.OnParticleUpdate(data)
	if not ui.enable:Get() then return end
	local me = Heroes.GetLocal()
	if not me or NPC.GetUnitName(me) ~= K.HERO_NAME then return end
	if data and data.controlPoint == 0 and data.position then
		local esc = state.fog_escapes[data.index]
		if esc and GameRules.GetGameTime() <= esc.until_at then
			H.mark_fog_escape(data.position, esc.ent)
		end
		local tp_s = state.tp_spots[data.index]
		if tp_s and not tp_s.pos then
			tp_s.pos = H.copy_vec(data.position)
		end
		local tp_st = state.tp_starts[data.index]
		if tp_st and not tp_st.pos then
			tp_st.pos = H.copy_vec(data.position)
		end
	end
end

function script.OnParticleUpdateFallback(data)
	if not ui.enable:Get() then return end
	local me = Heroes.GetLocal()
	if not me or NPC.GetUnitName(me) ~= K.HERO_NAME then return end
	if data and data.controlPoint == 0 and data.position then
		local tp_s = state.tp_spots[data.index]
		if tp_s and not tp_s.pos then
			tp_s.pos = H.copy_vec(data.position)
		end
		local tp_st = state.tp_starts[data.index]
		if tp_st and not tp_st.pos then
			tp_st.pos = H.copy_vec(data.position)
		end
	end
end

function script.OnParticleUpdateEntity(data)
	if not ui.enable:Get() then return end
	local me = Heroes.GetLocal()
	if not me or NPC.GetUnitName(me) ~= K.HERO_NAME then return end
	if not data or not data.index then return end
	local tp_s = state.tp_spots[data.index]
	local tp_st = state.tp_starts[data.index]
	if not tp_s and not tp_st then return end
	local ent = data.entity
	if ent and Entity.IsNPC(ent) then
		if Entity.IsSameTeam(ent, me) then
			state.tp_spots[data.index] = nil
			state.tp_starts[data.index] = nil
			return
		end
		if Entity.IsHero(ent) then
			if tp_s and not tp_s.hero then tp_s.hero = ent end
			if tp_st and not tp_st.hero then tp_st.hero = ent end
		end
	end
	if data.position then
		if tp_s and not tp_s.pos then tp_s.pos = H.copy_vec(data.position) end
		if tp_st and not tp_st.pos then tp_st.pos = H.copy_vec(data.position) end
	end
end

function script.OnParticleDestroy(data)
	if not ui.enable:Get() then return end
	local me = Heroes.GetLocal()
	if not me or NPC.GetUnitName(me) ~= K.HERO_NAME then return end
	if data and data.index then
		state.fog_escapes[data.index] = nil
		state.tp_spots[data.index] = nil
		state.tp_starts[data.index] = nil
	end
end

function script.OnGameEnd()
	H.reset_combo_run()
	state.binds_hero_sig = nil
	state.tornado_missed = nil
	state.orb_manual_pause_until = 0
	state.ss_cam_last_at = -99
	state.ss_cam_session = nil
	state.ss_cam_pending_cast = nil
	H.sync_hero_binds(nil)
	state.enemies = {}
	state.fog_escapes = {}
	state.tp_spots = {}
	state.tp_starts = {}
	state.enemy_hp_mem = {}
	state.ss_shots = {}
	state.ss_blocked = {}
	state.boss_dps = {}
	state.wall_skip_until = 0
	state.ss_last_cast_at = 0
	state.ss_priority_until = 0
	state.pending_cata_refresh = nil
	state.farm_run = nil
	state.cached_bears = {}
	state.my_summons = { forges = {}, illus = {}, at = 0 }
	state.forge_targets = {}
	state.forge_spread_at = {}
	state.locked_target = nil
	state.farm_spots = nil
	state.farm_build_at = 0
	state.farm_camp_count = 0
	state.farm_creeps_cache = {}
	state.last_farm_wall_at = 0
	state.last_combo_cast_at = 0
	state.atos_flight = nil
	R.inv_rects = {}
	R.inv_rects_at = 0
	R.topbar_rects = {}
	R.topbar_rects_at = 0
end

return script
