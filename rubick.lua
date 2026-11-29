local Rubick = {}
local Constants = {}
local AbilityCatalog = { Rows = {}, Upgrades = {} }
local Settings = {}
local Theme = { colors = {}, font = nil, blurWidget = nil }
local Images = { cache = {} }
local Abilities = {}
local Units = { selfStates = { tick = -1 } }
local Geometry = {}
local Inventory = { byName = {}, bySlot = {}, ACTIVE_SLOT = {} }
local OrderGate = { tick = -1, issuedThisTick = 0, locks = {}, lastCast = nil, manualCast = nil, pendingCast = nil, unpaused = false, queueing = false }
local InputWatch = { lastInput = -math.huge }
local MotionTracker = { samples = {} }
local Orders = {}
local Knowledge = { learnedControl = {}, EMPTY = {}, cataclysmBlocked = false }
local CastTracker = { lastCasts = {}, chargeCounts = {}, castNames = {}, toggleStates = {}, inPhase = {}, phaseEnds = {}, cooldownUses = {} }
local StealPriority = { order = {}, rankOf = {}, scores = {}, baseScores = {}, seededUnits = {} }
local QueueLearning = { bias = {} }
local StealLocks = { names = {} }
local StolenLedger = { learnedCapacity = nil, emptyHeroes = {}, unknownSteal = nil, acquired = {}, savedCooldownEnd = {}, lastCooldownEnd = {}, lastRefresh = {}, lastCastAt = {}, pending = {}, initialized = false, predictedDrop = nil, entries = {}, capacity = 1, slotCheck = nil, refreshKeepsSlot = false, slotSpells = {} }
local Threat = {}
local SafeLanding = {}
local Mobility = { pendingJump = nil }
local Approach = {}
local LinkensBreaker = {}
local StealPlanner = {}
local AutoSteal = { reportedLocks = {} }
local PrePosition = {}
local DamageModel = {}
local DamageAudit = { window = nil }
local Pending = { entries = {} }
local KillSteal = { preview = {}, sequence = nil, claimedProcs = {} }
local Shields = {}
local CastGuard = { active = nil, lastCancel = {} }
local CooldownMemory = { byHero = {} }
local TelekinesisLand = { handled = {}, preview = nil, lifts = {}, repeats = {} }
local DelayedStrike = {}
local Effects = { pending = {} }
local Disabler = {}
local AutoCliff = { pending = {} }
local Vendetta = { reported = false }
local ControlRenewal = { locks = {} }
local Interrupt = {}
local AntiInitiation = { tracks = {}, events = {} }
local AllySaves = {}
local StolenCaster = { followUp = nil, cataclysmCheck = nil }
local Refresher = {}
local KhandaAbuse = { state = "idle", previousCooldown = 0, procAt = nil, deadline = 0, splitAt = 0, combineStart = 0, nextRetry = 0, disabled = false, checkedPhylactery = false, reported = {}, cooldownStrikes = 0, returnSlot = nil }
local ItemSwap = { moves = {} }
local Skillshots = { inFlight = {}, hookOrigin = nil, allyHookOrigins = {} }
local ChargePattern = { recent = {}, plans = {}, batch = nil }
local Combo = { target = nil, wasActive = false, auditPending = false, readySince = {}, dormantSince = nil, controlHold = nil, gates = {} }
local Summons = { lastOrders = {}, manualUntil = {} }
local RadiusRenderer = { particles = {}, used = {} }
local StealWindow = { open = false, x = 320, y = 180, layout = nil, drag = nil, pressed = {}, releaseFrames = {} }
local Overlay = {}
local Session = { heroIndex = nil }

Constants.HERO_NAME = "npc_dota_hero_rubick"
Constants.STOLEN_SLOT_PLACEHOLDERS = { rubick_empty1 = true, rubick_empty2 = true }
Constants.ORDER_IDENTIFIER = "rubick"
Constants.CONFIG_NAME = "rubick"
Constants.MENU_FIRST_TAB = "Heroes"
Constants.MENU_SECTION = "Hero List"
Constants.MENU_HERO_TAB = "Rubick"
Constants.MENU_SETTINGS_TAB = "Rubick+"

Constants.MAX_ABILITY_SLOT = 34
Constants.MAIN_ITEM_SLOTS = { 0, 1, 2, 3, 4, 5 }
Constants.ACTIVE_ITEM_SLOTS = { 0, 1, 2, 3, 4, 5, 16 }
Constants.CARRIED_ITEM_SLOTS = { 0, 1, 2, 3, 4, 5, 6, 7, 8, 16 }
Constants.SPLIT_ITEM_SLOTS = { 0, 1, 2, 3, 4, 5, 6, 7, 8 }
Constants.BACKPACK_ITEM_SLOTS = { 6, 7, 8 }
Constants.ORDER_LOCK_PADDING = 0.3
Constants.MANUAL_INPUT_WINDOW = 0.3
Constants.EXTERNAL_CAST_WATCH = 0.6
Constants.MANUAL_CAST_TIMEOUT = 2.5
Constants.MANUAL_STALL_TIME = 0.3
Constants.MANUAL_WALK_EPSILON = 5
Constants.PIPELINE_LEAD = 0.05
Constants.CHARGE_CONFIRM_WINDOW = 0.4
Constants.CHARGE_UNIT_RADIUS = 60
Constants.MOVE_ORDER_LOCK = 0.25
Constants.ATTACK_ORDER_LOCK = 0.5
Constants.ITEM_ORDER_LOCK = 0.4
Constants.LINKENS_BREAK_LOCK = 0.6
Constants.FACING_TOLERANCE = 0.03
Constants.APPROACH_WALK_FACTOR = 0.9
Constants.MIN_BLINK_DISTANCE = 150
Constants.SHORT_WALK_GAP = 250
Constants.BLINK_REACH_MARGIN = 50
Constants.PATH_DETOUR_FACTOR = 1.5
Constants.PATH_DETOUR_EXTRA = 150
Constants.LANDING_HEIGHT_TOLERANCE = 100
Constants.LANDING_VALIDATION_LIMIT = 12
Constants.LANDING_DIRECTIONS = 72
Constants.LANDING_RING_FACTORS = { 1.0, 0.85, 0.7 }
Constants.LANDING_DANGER_STEP = 1
Constants.THREAT_RANGE_CAP = 1600
Constants.GLOBAL_RANGE = 25000

Constants.SPELL_STEAL_PROJECTILE_SPEED = 1500
Constants.STEAL_CONFIRM_TIMEOUT = 1.5
Constants.STEAL_LANDING_PADDING = 0.05
Constants.REFRESH_REPEAT_GUARD = 30
Constants.UNRANKED = math.huge
Constants.LOCKED_RANK = -100
Constants.READY_RANK = -50
Constants.KILL_FIT_RANK = -3
Constants.SAVE_FIT_RANK = -2.5
Constants.CONTROL_FIT_RANK = -2
Constants.DAMAGE_FIT_RANK = -1
Constants.READY_COOLDOWN = 0.5
Constants.BASE_QUEUE_THRESHOLD = 40
Constants.DRAG_THRESHOLD = 4
Constants.RELEASE_FRAMES = 3
Constants.QUEUE_TIEBREAK = 0.001
Constants.SAVE_STEAL_RANGE = 1000
Constants.ANY_KNOWN_STEAL_RANK = 5
Constants.ANY_UNKNOWN_STEAL_RANK = 6
Constants.QUEUE_BIAS_LIMIT = 200
Constants.QUEUE_MOVE_STEP = 10

Constants.POINT_DELAY_TOLERANCE = 0.35
Constants.HEALTH_PREDICTION_DELAY = 0.25
Constants.PENDING_GRACE = 0.35
Constants.ETHEREAL_LAND_MARGIN = 0.03
Constants.CONTROL_HOLD_TIME = 1.5
Constants.CONTROL_HOLD_REACH = 350
Constants.PROJECTILE_SPEED_KEYS = { "projectile_speed", "blast_speed", "bolt_speed" }
Constants.CAST_READY = -1
Constants.CAST_RESULT_REASONS = { [14] = "mana", [15] = "cooldown", [61] = "cooldown", [16] = "unlearned", [60] = "hidden" }
Constants.GATE_REASONS = { "cast", "range", "mana", "cooldown", "unlearned", "hidden", "usable", "locked", "gate", "silenced", "muted", "disabled", "ethereal", "khanda", "displaced", "blocked", "shield", "chain" }
Constants.GATE_IDLE_REASONS = { cooldown = true, unlearned = true, hidden = true }
Constants.FADE_BOLT_BOUNCE_FACTOR = 0.94
Constants.FADE_BOLT_SIMULATIONS = 96
Constants.FADE_BOLT_MAX_STARTERS = 12
Constants.FADE_BOLT_MAX_HOPS = 24
Constants.MAX_PREDICTION_TIME = 2.5
Constants.MOTION_SAMPLE_INTERVAL = 0.03
Constants.MOTION_HISTORY = 0.7
Constants.MOTION_WINDOW = 0.1
Constants.MOTION_MAX_SPEED = 1500
Constants.MOTION_JUMP_MARGIN = 150
Constants.MOTION_STEADY_SPAN = 0.45
Constants.MOTION_STEADY_MIN_SPEED = 150
Constants.MOTION_STEADY_COSINE = 0.94
Constants.MOTION_STEADY_SPEED_RATIO = 0.75
Constants.INTERCEPT_ITERATIONS = 3
Constants.AUDIT_GRACE = 6
Constants.STATIONARY_MIN_SPEED = 100
Constants.LANDING_EARLY_TOLERANCE = 0.05
Constants.LANDING_LATE_MARGIN = 0.1
Constants.LIFT_FALL_TIME = 0.3
Constants.CATACLYSM_CHECK_TIMEOUT = 3
Constants.CATACLYSM_COOLDOWN_RATIO = 0.42
Constants.CATACLYSM_STATIONARY_TOLERANCE = 50
Constants.BAR_GAP = 2
Constants.SHIELD_SAFETY = 0.08
Constants.KILL_SEQUENCE_TIMEOUT = 3
Constants.CAST_MOMENT_MARGIN = 0.03
Constants.CAST_GUARD_START = 0.25
Constants.CAST_GUARD_GRACE = 0.5
Constants.CAST_GUARD_LOCK = 0.25
Constants.CAST_START_WINDOW = 0.3
Constants.CAST_USE_TOLERANCE = 0.05
Constants.AREA_CANCEL_MARGIN = 100
Constants.CAST_CANCEL_COOLDOWN = 2
Constants.COMBO_READY_GRACE = 5
Constants.STALE_RECORD_AGE = 20
Constants.SELF_BUFF_RANGE = 900
Constants.CAST_MOMENT_MAX_WAIT = 1
Constants.BLINK_LEAD_TIME = 0.1
Constants.JUMP_SETTLE_TIME = 0.3
Constants.JUMP_MOVED_DISTANCE = 50
Constants.SKILLSHOT_MARGIN = 0.15
Constants.DRAG_ARRIVAL_TOLERANCE = 0.05
Constants.HOOK_PULL_WINDOW = 1.5
Constants.PULL_MIN_SPEED = 900
Constants.PULL_ANGLE_COSINE = 0.94
Constants.LINE_BLOCK_MARGIN = 20
Constants.LINE_BLOCK_SEARCH = 400
Constants.LINE_TARGET_ZONE = 30
Constants.MIN_LINE_RADIUS = 25
Constants.CHARGE_PATTERN_MARGIN = 20
Constants.CHARGE_MEMORY_TIME = 2
Constants.CHARGE_PLAN_TIME = 3
Constants.CHARGE_PLAN_DRIFT = 150
Constants.CAST_TIME_TOLERANCE = 0.15
Constants.DELAYED_COOLDOWN_WINDOW = 10
Constants.DELAYED_COOLDOWN_MODIFIERS = {
	spirit_breaker_charge_of_darkness = "modifier_spirit_breaker_charge_of_darkness",
	pangolier_gyroshell = "modifier_pangolier_gyroshell",
	primal_beast_onslaught = "modifier_primal_beast_onslaught_windup",
	snapfire_mortimer_kisses = "modifier_snapfire_mortimer_kisses",
	hoodwink_sharpshooter = "modifier_hoodwink_sharpshooter_windup",
	earth_spirit_rolling_boulder = "modifier_earth_spirit_rolling_boulder_caster",
	phoenix_icarus_dive = "modifier_phoenix_icarus_dive",
	magnataur_skewer = "modifier_magnataur_skewer_movement",
	huskar_life_break = "modifier_huskar_life_break_charge",
}
Constants.SELF_MOTION_MODIFIERS = {
	"modifier_spirit_breaker_charge_of_darkness",
	"modifier_pangolier_gyroshell",
	"modifier_earth_spirit_rolling_boulder_caster",
	"modifier_magnataur_skewer_movement",
	"modifier_mirana_leap",
	"modifier_phoenix_icarus_dive",
	"modifier_primal_beast_onslaught_windup",
	"modifier_primal_beast_onslaught_movement_adjustable",
	"modifier_void_spirit_astral_step_caster",
	"modifier_huskar_life_break_charge",
	"modifier_monkey_king_bounce_leap",
	"modifier_morphling_waveform",
	"modifier_faceless_void_time_walk",
	"modifier_dawnbreaker_celestial_hammer_movement",
	"modifier_hoodwink_sharpshooter_windup",
	"modifier_snapfire_mortimer_kisses",
}
Constants.SWAP_PENALTY = 6
Constants.SWAP_GAIN_MARGIN = 2
Constants.SWAP_ORDER_LOCK = 0.5
Constants.KHANDA_COOLDOWN_STRIKES = 2
Constants.EFFECT_CONFIRM_WINDOW = 0.35
Constants.DELAYED_MIN_TIME = 0.5
Constants.NO_EVIDENCE_PENALTY = 0.5
Constants.EMPTY_STEAL_COOLDOWN = 10
Constants.WINDOW_FIT_RANK = -2.8
Constants.STOLEN_CAST_POINT = 0.15
Constants.STEAL_TIME_ALLOWANCE = 0.6
Constants.SLOT_CHECK_DELAY = 0.3
Constants.HOOK_ARRIVAL_RADIUS = 300
Constants.HOOK_ORIGIN_TOLERANCE = 0.1
Constants.CHARGE_PATTERN_STEPS = 12
Constants.LAND_REPEAT_DELAY = 0.2
Constants.LAND_REPEAT_MARGIN = 0.05
Constants.LANDING_REACTION = 0.15
Constants.LIFT_MEMORY = 1.5
Constants.UNKNOWN_STEAL_WINDOW = 3
Constants.COMBO_DORMANT_GRACE = 1
Constants.COMBO_RELEASE_MARGIN = 600
Constants.MOVE_REPEAT_TOLERANCE = 150
Constants.LIFT_POINT_TOLERANCE = 50
Constants.LIFT_SPOT_RADIUS = 250
Constants.PERSIST_COVER_FRACTION = 0.5
Constants.CHAIN_EARLY_WINDOW = 0.3
Constants.KHANDA_SPLIT_WAIT = 1
Constants.SWAP_RESTORE_DISTANCE = 1600
Constants.SWAP_CONTROL_BONUS = 100
Constants.HOOK_DRAG_SPEED = 1600
Constants.SUMMON_ORDER_INTERVAL = 1
Constants.SUMMON_MANUAL_PAUSE = 3
Constants.CHARGE_ABILITY = "spirit_breaker_charge_of_darkness"
Constants.CHARGE_MODIFIER = "modifier_spirit_breaker_charge_of_darkness"
Constants.CHARGE_TARGET_MODIFIERS = { "modifier_spirit_breaker_charge_of_darkness_target", "modifier_spirit_breaker_charge_of_darkness_vision" }
Constants.CHARGE_RECENT_USE = 8
Constants.CHARGE_MIN_SPEED = 650
Constants.CHARGE_HEADING_COSINE = 0.9
Constants.GROUP_SIDE_LEFT = Enum.GroupSide and Enum.GroupSide.Left or nil
Constants.GROUP_SIDE_RIGHT = Enum.GroupSide and Enum.GroupSide.Right or nil
Constants.AREA_BONUS_KEY = "bonus_aoe"
Constants.LINE_HEIGHT = 80
Constants.LINE_SCREEN_BOUND = 4
Constants.LINE_BASE_ALPHA = 0.35
Constants.LINE_DASH_FACTOR = 3.5

Constants.ALLY_ANCHOR_RADIUS = 1500
Constants.LAND_DIRECTIONS = 16
Constants.CLIFF_RING_FRACTIONS = { 0.4, 0.6, 0.8, 1.0 }
Constants.CLIFF_DIRECTIONS = 24
Constants.CLIFF_LAND_MARGIN = 50
Constants.CLIFF_CAST_SLACK = 100
Constants.CLIFF_ENEMY_CLEARANCE = 600
Constants.CLIFF_CLAIM_WINDOW = 3
Constants.CLIFF_DEFAULT_RISE = 256
Constants.VENDETTA_MODIFIER = "modifier_nyx_assassin_vendetta"
Constants.VENDETTA_ABILITY = "nyx_assassin_vendetta"
Constants.VENDETTA_CAST_WINDOW = 0.5

Constants.JUMP_SAMPLE_WINDOW = 0.35
Constants.JUMP_REACTION_WINDOW = 0.8
Constants.LIFT_IGNORE_WINDOW = 0.6
Constants.APPEAR_JUMP_WINDOW = 0.6

Constants.AREA_RADIUS_FACTOR = 0.9
Constants.LINE_HULL_PADDING = 40
Constants.BLINK_CAST_MARGIN = 60
Constants.FOLLOW_UP_WINDOW = 0.8

Constants.KHANDA_NAME = "item_angels_demise"
Constants.PHYLACTERY_NAME = "item_phylactery"
Constants.KHANDA_COMPONENTS = { "item_phylactery", "item_soul_booster" }
Constants.KHANDA_COMBINE_RETRY = 0.5
Constants.KHANDA_COMBINE_TIMEOUT = 3
Constants.KHANDA_PROC_WINDOW = 1
Constants.KHANDA_HOLD_GRACE = 0.35
Constants.PROC_ITEMS = { "item_angels_demise", "item_phylactery" }

Constants.TELEKINESIS_MODIFIER = "modifier_rubick_telekinesis"
Constants.HOOK_MODIFIER = "modifier_pudge_meat_hook"
Constants.SCEPTER_ITEM = "item_ultimate_scepter"
Constants.SCEPTER_MODIFIERS = { "modifier_item_ultimate_scepter", "modifier_item_ultimate_scepter_consumed", "modifier_item_ultimate_scepter_consumed_alchemist" }
Constants.SPELL_STEAL_MODIFIER = "modifier_rubick_spell_steal"
Constants.ETHEREAL_MODIFIER = "modifier_item_ethereal_blade_ethereal"
Constants.REFLECT_MODIFIERS = { "modifier_item_lotus_orb_active", "modifier_antimage_counterspell" }
Constants.TELEPORT_MODIFIERS = { "modifier_teleporting" }
Constants.TELEKINESIS_BLOCKING_MODIFIERS = { "modifier_enigma_black_hole_pull", "modifier_faceless_void_chronosphere_freeze", "modifier_legion_commander_duel" }

Constants.UNSTEALABLE_ABILITIES = {
	invoker_quas = true,
	invoker_wex = true,
	invoker_exort = true,
	invoker_invoke = true,
	tinker_rearm = true,
	earth_spirit_stone_caller = true,
	monkey_king_mischief = true,
	meepo_megameepo = true,
	naga_siren_reel_in = true,
	marci_special_delivery = true,
	ringmaster_summon_unicycle = true,
	ringmaster_funhouse_mirror = true,
	ringmaster_strongman_tonic = true,
	ringmaster_whoopee_cushion = true,
}

Constants.STEALABLE_TOGGLES = {
	pudge_rot = true,
	witch_doctor_voodoo_restoration = true,
	largo_amphibian_rhapsody = true,
}

Constants.MODIFIER_CAST_MARKS = {
	modifier_storm_spirit_ball_lightning = "storm_spirit_ball_lightning",
}

Constants.BLINK_ITEMS = {
	item_blink = true,
	item_overwhelming_blink = true,
	item_swift_blink = true,
	item_arcane_blink = true,
	item_fallen_sky = true,
}

Constants.JUMP_ABILITIES = {
	antimage_blink = true,
	queenofpain_blink = true,
	faceless_void_time_walk = true,
	void_spirit_astral_step = true,
	phantom_assassin_phantom_strike = true,
	riki_blink_strike = true,
	storm_spirit_ball_lightning = true,
	morphling_waveform = true,
	puck_ethereal_jaunt = true,
	mirana_leap = true,
	slark_pounce = true,
	sandking_burrowstrike = true,
	magnataur_skewer = true,
	pangolier_swashbuckle = true,
	primal_beast_onslaught = true,
	earth_spirit_rolling_boulder = true,
	ember_spirit_activate_fire_remnant = true,
}

Constants.MOBILITY_PROFILES = {
	antimage_blink = { kind = "pointBlink" },
	queenofpain_blink = { kind = "pointBlink" },
	faceless_void_time_walk = { kind = "pointBlink", rangeKeys = { "range" } },
	void_spirit_astral_step = { kind = "pointBlink", rangeKeys = { "max_travel_distance" } },
	morphling_waveform = { kind = "pointBlink" },
	sandking_burrowstrike = { kind = "pointBlink" },
	magnataur_skewer = { kind = "pointBlink", rangeKeys = { "range" } },
	mirana_leap = { kind = "forwardLeap", rangeKeys = { "leap_distance" } },
	slark_pounce = { kind = "forwardLeap", rangeKeys = { "pounce_distance" } },
}

Constants.SAVE_PROFILES = {
	dazzle_shallow_grave = { target = "ally" },
	oracle_false_promise = { target = "ally" },
	winter_wyvern_cold_embrace = { target = "ally" },
	abaddon_aphotic_shield = { target = "ally" },
	legion_commander_press_the_attack = { target = "ally" },
	treant_living_armor = { target = "ally" },
	omniknight_purification = { target = "ally" },
	omniknight_guardian_angel = { target = "area" },
	abaddon_borrowed_time = { target = "self" },
	weaver_time_lapse = { target = "self" },
}

Constants.SPECIAL_PROFILES = {
	invoker_sun_strike = "globalPoint",
	zuus_thundergods_wrath = "globalNoTarget",
	pudge_meat_hook = "firstHit",
	mirana_arrow = "firstHit",
	rattletrap_hookshot = "firstHit",
	windrunner_shackleshot = "unit",
	techies_land_mines = "chargePattern",
}

Constants.DAMAGE_FORMULAS = {
	antimage_mana_void = { kind = "missingMana", perKey = "mana_void_damage_per_mana", splash = true },
	necrolyte_reapers_scythe = { kind = "missingHealth", perKey = "damage_per_health" },
	huskar_life_break = { kind = "currentHealthFraction", perKey = "health_damage" },
	skywrath_mage_arcane_bolt = { kind = "casterIntellect", baseKey = "bolt_damage", perKey = "int_multiplier" },
	centaur_double_edge = { kind = "casterStrengthPercent", baseKey = "edge_damage", perKey = "strength_damage" },
}

Constants.PULL_TO_CASTER = {
	pudge_meat_hook = true,
}

Constants.FIRST_HIT_BLOCKERS = {
	pudge_meat_hook = "any",
	rattletrap_hookshot = "any",
	mirana_arrow = "enemy",
}

Constants.CHARGE_PATTERNS = {
	techies_land_mines = { spacingKey = "placement_radius", armKeys = { "activation_delay", "proximity_threshold" }, unitPattern = "land_mine" },
}

Constants.PERSISTENT_AREAS = {
	skywrath_mage_mystic_flare = "duration",
}

Constants.MANUAL_ABILITIES = {
	ancient_apparition_ice_blast = true,
}

Constants.EFFECT_PROFILES = {
	rubick_telekinesis = { kind = "lift", durationKeys = { "lift_duration" }, still = true, disable = true },
	item_sheepstick = { kind = "hex", durationKeys = { "sheep_duration" }, disable = true },
	item_cyclone = { kind = "cyclone", durationKeys = { "cyclone_duration" }, still = true, disable = true, invulnerable = true },
	item_wind_waker = { kind = "cyclone", durationKeys = { "cyclone_duration" }, still = true, disable = true, invulnerable = true },
	item_abyssal_blade = { kind = "stun", durationKeys = { "stun_duration" }, still = true, disable = true },
	item_rod_of_atos = { kind = "root", durationKeys = { "duration" }, still = true },
	item_gungir = { kind = "root", durationKeys = { "duration" }, still = true },
	item_orchid = { kind = "silence", durationKeys = { "silence_duration" } },
	item_bloodthorn = { kind = "silence", durationKeys = { "silence_duration" } },
	invoker_tornado = { kind = "cyclone", durationKeys = { "lift_duration" }, still = true, disable = true, invulnerable = true },
	shadow_demon_disruption = { kind = "banish", durationKeys = { "disruption_duration" }, still = true, disable = true, invulnerable = true },
	obsidian_destroyer_astral_imprisonment = { kind = "banish", durationKeys = { "prison_duration" }, still = true, disable = true, invulnerable = true },
	kunkka_x_marks_the_spot = { kind = "mark", durationKeys = { "duration" } },
}

Constants.CYCLONE_MODIFIERS = { "modifier_eul_cyclone", "modifier_brewmaster_storm_cyclone", "modifier_invoker_tornado", "modifier_shadow_demon_disruption", "modifier_obsidian_destroyer_astral_imprisonment_prison" }

Constants.HEX_ABILITIES = {
	lion_voodoo = true,
	shadow_shaman_voodoo = true,
}

Constants.EFFECT_STATES = {
	stun = "MODIFIER_STATE_STUNNED",
	hex = "MODIFIER_STATE_HEXED",
	root = "MODIFIER_STATE_ROOTED",
	silence = "MODIFIER_STATE_SILENCED",
	cyclone = "MODIFIER_STATE_INVULNERABLE",
	banish = "MODIFIER_STATE_INVULNERABLE",
}

Constants.DISPLACEMENT_ABILITIES = {
	rubick_telekinesis = true,
	pudge_meat_hook = true,
	rattletrap_hookshot = true,
	dark_seer_vacuum = true,
	magnataur_skewer = true,
	magnataur_reverse_polarity = true,
	vengefulspirit_nether_swap = true,
	earth_spirit_geomagnetic_grip = true,
	tusk_walrus_kick = true,
	batrider_flaming_lasso = true,
	beastmaster_primal_roar = true,
	invoker_tornado = true,
}

Constants.CONTROL_ABILITIES = {
	faceless_void_chronosphere = true,
	enigma_black_hole = true,
	tidehunter_ravage = true,
	legion_commander_duel = true,
	doom_bringer_doom = true,
	pudge_dismember = true,
	pudge_meat_hook = true,
	batrider_flaming_lasso = true,
	winter_wyvern_winters_curse = true,
	lion_voodoo = true,
	shadow_shaman_voodoo = true,
	shadow_shaman_shackles = true,
	crystal_maiden_frostbite = true,
	treant_overgrowth = true,
	meepo_earthbind = true,
	ember_spirit_searing_chains = true,
	death_prophet_silence = true,
	skywrath_mage_ancient_seal = true,
	disruptor_static_storm = true,
	disruptor_glimpse = true,
	invoker_cold_snap = true,
	naga_siren_song_of_the_siren = true,
	beastmaster_primal_roar = true,
	bane_nightmare = true,
	dark_seer_vacuum = true,
	rattletrap_hookshot = true,
	vengefulspirit_nether_swap = true,
	earth_spirit_geomagnetic_grip = true,
	obsidian_destroyer_astral_imprisonment = true,
	shadow_demon_disruption = true,
}

Constants.TOP_TIER_ABILITIES = {
	enigma_black_hole = true,
	faceless_void_chronosphere = true,
	magnataur_reverse_polarity = true,
	tidehunter_ravage = true,
	earthshaker_echo_slam = true,
	puck_dream_coil = true,
	mars_arena_of_blood = true,
	warlock_rain_of_chaos = true,
	disruptor_static_storm = true,
	treant_overgrowth = true,
	dark_seer_vacuum = true,
	nevermore_requiem = true,
	antimage_blink = true,
	queenofpain_blink = true,
}

local function IntegerOrNil(value)
	if type(value) ~= "number" then
		return nil
	end
	return math.tointeger(value)
end

Constants.BEHAVIOR_NO_TARGET = IntegerOrNil(Enum.AbilityBehavior.DOTA_ABILITY_BEHAVIOR_NO_TARGET)
Constants.BEHAVIOR_UNIT_TARGET = IntegerOrNil(Enum.AbilityBehavior.DOTA_ABILITY_BEHAVIOR_UNIT_TARGET)
Constants.BEHAVIOR_POINT = IntegerOrNil(Enum.AbilityBehavior.DOTA_ABILITY_BEHAVIOR_POINT)
Constants.BEHAVIOR_CHANNELLED = IntegerOrNil(Enum.AbilityBehavior.DOTA_ABILITY_BEHAVIOR_CHANNELLED)
Constants.BEHAVIOR_TOGGLE = IntegerOrNil(Enum.AbilityBehavior.DOTA_ABILITY_BEHAVIOR_TOGGLE)
Constants.BEHAVIOR_PASSIVE = IntegerOrNil(Enum.AbilityBehavior.DOTA_ABILITY_BEHAVIOR_PASSIVE)
Constants.BEHAVIOR_VECTOR_TARGETING = IntegerOrNil(Enum.AbilityBehavior.DOTA_ABILITY_BEHAVIOR_VECTOR_TARGETING)
Constants.TARGET_TEAM_ENEMY = IntegerOrNil(Enum.TargetTeam.DOTA_UNIT_TARGET_TEAM_ENEMY)
Constants.TARGET_TEAM_FRIENDLY = IntegerOrNil(Enum.TargetTeam.DOTA_UNIT_TARGET_TEAM_FRIENDLY)
Constants.DAMAGE_PHYSICAL = Enum.DamageTypes.DAMAGE_TYPE_PHYSICAL
Constants.DAMAGE_MAGICAL = Enum.DamageTypes.DAMAGE_TYPE_MAGICAL
Constants.DAMAGE_PURE = Enum.DamageTypes.DAMAGE_TYPE_PURE
Constants.MODIFIER_STATE = Enum.ModifierState
Constants.KEY_MOUSE_LEFT = Enum.ButtonCode.KEY_MOUSE1
Constants.KEY_MOUSE_RIGHT = Enum.ButtonCode.KEY_MOUSE2
Constants.KEY_MOUSE_MIDDLE = Enum.ButtonCode.KEY_MOUSE3
Constants.KEY_SHIFT_LEFT = Enum.ButtonCode.KEY_LSHIFT
Constants.KEY_SHIFT_RIGHT = Enum.ButtonCode.KEY_RSHIFT
Constants.KEY_ESCAPE = Enum.ButtonCode.KEY_ESCAPE
Constants.KEY_EVENT_DOWN = Enum.EKeyEvent.EKeyEvent_KEY_DOWN
Constants.KEY_EVENT_UP = Enum.EKeyEvent.EKeyEvent_KEY_UP
Constants.WINDOW_MOUSE_KEYS = {}
for _, key in ipairs({ Constants.KEY_MOUSE_LEFT, Constants.KEY_MOUSE_RIGHT, Constants.KEY_MOUSE_MIDDLE }) do
	Constants.WINDOW_MOUSE_KEYS[key] = true
end
Constants.TEAM_ENEMY = Enum.TeamType.TEAM_ENEMY
Constants.TEAM_FRIEND = Enum.TeamType.TEAM_FRIEND
Constants.DRAW_FLAGS_NONE = Enum.DrawFlags and Enum.DrawFlags.None or 0
Constants.ATTACH_FOLLOW = Enum.ParticleAttachment.PATTACH_ABSORIGIN_FOLLOW
Constants.ATTACH_WORLD = Enum.ParticleAttachment.PATTACH_WORLDORIGIN
Constants.ORDER_DISASSEMBLE = Enum.UnitOrder.DOTA_UNIT_ORDER_DISASSEMBLE_ITEM or 18
Constants.ORDER_COMBINE_LOCK = Enum.UnitOrder.DOTA_UNIT_ORDER_SET_ITEM_COMBINE_LOCK or 32
Constants.ORDER_MOVE_ITEM = Enum.UnitOrder.DOTA_UNIT_ORDER_MOVE_ITEM or 19
Constants.ORDER_CAST_TOGGLE = Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_TOGGLE or 9
Constants.INTERRUPTING_ORDERS = {}
for _, name in ipairs({ "DOTA_UNIT_ORDER_MOVE_TO_POSITION", "DOTA_UNIT_ORDER_MOVE_TO_TARGET", "DOTA_UNIT_ORDER_ATTACK_MOVE", "DOTA_UNIT_ORDER_ATTACK_TARGET", "DOTA_UNIT_ORDER_CAST_POSITION", "DOTA_UNIT_ORDER_CAST_TARGET", "DOTA_UNIT_ORDER_CAST_TARGET_TREE", "DOTA_UNIT_ORDER_CAST_NO_TARGET", "DOTA_UNIT_ORDER_HOLD_POSITION", "DOTA_UNIT_ORDER_DROP_ITEM", "DOTA_UNIT_ORDER_GIVE_ITEM", "DOTA_UNIT_ORDER_PICKUP_ITEM", "DOTA_UNIT_ORDER_PICKUP_RUNE", "DOTA_UNIT_ORDER_STOP", "DOTA_UNIT_ORDER_MOVE_TO_DIRECTION", "DOTA_UNIT_ORDER_PATROL", "DOTA_UNIT_ORDER_VECTOR_TARGET_POSITION" }) do
	local value = Enum.UnitOrder[name]
	if value then
		Constants.INTERRUPTING_ORDERS[value] = true
	end
end
Constants.BEHAVIOR_IMMEDIATE = Enum.AbilityBehavior.DOTA_ABILITY_BEHAVIOR_IMMEDIATE or 2048
Constants.ORDER_ISSUER_PASSED_UNIT = Enum.PlayerOrderIssuer and Enum.PlayerOrderIssuer.DOTA_ORDER_ISSUER_PASSED_UNIT_ONLY or 3
Constants.ORDER_ISSUER_SELECTED = Enum.PlayerOrderIssuer and Enum.PlayerOrderIssuer.DOTA_ORDER_ISSUER_SELECTED_UNITS or 0
Constants.SPELL_AMPLIFY_PROPERTY = Enum.ModifierFunction and Enum.ModifierFunction.MODIFIER_PROPERTY_SPELL_AMPLIFY_PERCENTAGE or nil
Constants.SPELL_AMPLIFY_UNIQUE_PROPERTY = Enum.ModifierFunction and Enum.ModifierFunction.MODIFIER_PROPERTY_SPELL_AMPLIFY_PERCENTAGE_UNIQUE or nil
Constants.AOE_CONSTANT_PROPERTY = Enum.ModifierFunction and Enum.ModifierFunction.MODIFIER_PROPERTY_AOE_BONUS_CONSTANT or nil
Constants.AOE_STACKING_PROPERTY = Enum.ModifierFunction and Enum.ModifierFunction.MODIFIER_PROPERTY_AOE_BONUS_CONSTANT_STACKING or nil
Constants.AOE_PERCENT_PROPERTY = Enum.ModifierFunction and Enum.ModifierFunction.MODIFIER_PROPERTY_AOE_BONUS_PERCENTAGE or nil
Constants.ORDER_CAST_TARGET = Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_TARGET
Constants.ORDER_CAST_POSITION = Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_POSITION
Constants.CAST_ORDERS = {
	[Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_POSITION] = true,
	[Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_TARGET] = true,
	[Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_NO_TARGET] = true,
}

Constants.CONTROL_STATES = { "MODIFIER_STATE_STUNNED", "MODIFIER_STATE_HEXED", "MODIFIER_STATE_SILENCED", "MODIFIER_STATE_ROOTED", "MODIFIER_STATE_FEARED", "MODIFIER_STATE_TAUNTED", "MODIFIER_STATE_NIGHTMARED", "MODIFIER_STATE_FROZEN" }
Constants.DISABLE_STATE_NAMES = { "MODIFIER_STATE_STUNNED", "MODIFIER_STATE_HEXED", "MODIFIER_STATE_FROZEN", "MODIFIER_STATE_NIGHTMARED", "MODIFIER_STATE_FEARED", "MODIFIER_STATE_TAUNTED" }
Constants.DISABLE_STATES = {}
Constants.TIMELINE_STATES = {}
for _, stateName in ipairs(Constants.DISABLE_STATE_NAMES) do
	local state = Constants.MODIFIER_STATE[stateName]
	if state then
		Constants.DISABLE_STATES[state] = true
		Constants.TIMELINE_STATES[state] = true
	end
end
Constants.SELF_DISABLE_STATES = {}
for _, stateName in ipairs({ "MODIFIER_STATE_STUNNED", "MODIFIER_STATE_HEXED", "MODIFIER_STATE_FROZEN", "MODIFIER_STATE_NIGHTMARED", "MODIFIER_STATE_FEARED" }) do
	local state = Constants.MODIFIER_STATE[stateName]
	if state then
		Constants.SELF_DISABLE_STATES[state] = true
	end
end
Constants.STILL_STATES = {}
for _, stateName in ipairs({ "MODIFIER_STATE_STUNNED", "MODIFIER_STATE_FROZEN", "MODIFIER_STATE_ROOTED", "MODIFIER_STATE_NIGHTMARED" }) do
	local state = Constants.MODIFIER_STATE[stateName]
	if state then
		Constants.STILL_STATES[state] = true
	end
end
Constants.UNTARGETABLE_STATES = {}
for _, stateName in ipairs({ "MODIFIER_STATE_INVULNERABLE", "MODIFIER_STATE_OUT_OF_GAME", "MODIFIER_STATE_UNTARGETABLE", "MODIFIER_STATE_UNTARGETABLE_ENEMY" }) do
	local state = Constants.MODIFIER_STATE[stateName]
	if state then
		Constants.UNTARGETABLE_STATES[#Constants.UNTARGETABLE_STATES + 1] = state
	end
end
Constants.INVULNERABLE_STATES = {}
for _, stateName in ipairs({ "MODIFIER_STATE_INVULNERABLE", "MODIFIER_STATE_OUT_OF_GAME" }) do
	local state = Constants.MODIFIER_STATE[stateName]
	if state then
		Constants.INVULNERABLE_STATES[state] = true
		Constants.TIMELINE_STATES[state] = true
	end
end
Constants.DEATH_PREVENTING_MODIFIERS = { "modifier_dazzle_shallow_grave", "modifier_oracle_false_promise_timer", "modifier_abaddon_borrowed_time", "modifier_item_aeon_disk_buff", "modifier_skeleton_king_reincarnation_scepter_active" }
Constants.ROOT_STATE = Constants.MODIFIER_STATE.MODIFIER_STATE_ROOTED
Constants.ROOT_STATES = {}
if Constants.ROOT_STATE then
	Constants.TIMELINE_STATES[Constants.ROOT_STATE] = true
	Constants.ROOT_STATES[Constants.ROOT_STATE] = true
end
Constants.IMMUNE_STATES = {}
for _, stateName in ipairs({ "MODIFIER_STATE_MAGIC_IMMUNE", "MODIFIER_STATE_DEBUFF_IMMUNE" }) do
	local state = Constants.MODIFIER_STATE[stateName]
	if state then
		Constants.IMMUNE_STATES[state] = true
		Constants.TIMELINE_STATES[state] = true
	end
end

Constants.LAND_MODE_ENEMIES = 0
Constants.LAND_MODE_ALLIES = 1
Constants.LAND_MODE_TOWER = 2
Constants.LAND_MODE_STOLEN_AREA = 3

Constants.COMBO_STEAL_DAMAGE = 0
Constants.COMBO_STEAL_CONTROL = 1
Constants.COMBO_STEAL_MIXED = 2

Constants.COMBO_CONTROL_TARGET = 0
Constants.COMBO_CONTROL_ALL = 1

Constants.KHANDA_MODE_COMBO = 0
Constants.KHANDA_MODE_ALWAYS = 1

Constants.COMBO_TARGET_CURSOR = 0
Constants.COMBO_TARGET_NEAREST = 1
Constants.COMBO_TARGET_LOWEST_HEALTH = 2
Constants.COMBO_TARGET_LOWEST_HEALTH_PERCENT = 3
Constants.COMBO_TARGET_EASIEST_KILL = 4
Constants.COMBO_LOCK_FIXED = 0
Constants.COMBO_LOCK_FREE = 1
Constants.COMBO_SWITCH_MARGINS = {
	[Constants.COMBO_TARGET_CURSOR] = 150,
	[Constants.COMBO_TARGET_NEAREST] = 150,
	[Constants.COMBO_TARGET_LOWEST_HEALTH] = 100,
	[Constants.COMBO_TARGET_LOWEST_HEALTH_PERCENT] = 0.05,
	[Constants.COMBO_TARGET_EASIEST_KILL] = 150,
}

local function SpellIcon(name)
	return "panorama/images/spellicons/" .. name .. "_png.vtex_c"
end

local function ItemIcon(name)
	return "panorama/images/items/" .. (string.gsub(name, "^item_", "")) .. "_png.vtex_c"
end

local function HeroImage(unitName)
	return "panorama/images/heroes/" .. unitName .. "_png.vtex_c"
end

Constants.APPROACH_CATALOG = {
	{ id = "item_blink", icon = ItemIcon("item_blink"), enabled = true, kind = "blink", rangeKeys = { "blink_range" }, fallbackRange = 1200 },
	{ id = "item_overwhelming_blink", icon = ItemIcon("item_overwhelming_blink"), enabled = true, kind = "blink", rangeKeys = { "blink_range" }, fallbackRange = 1200 },
	{ id = "item_swift_blink", icon = ItemIcon("item_swift_blink"), enabled = true, kind = "blink", rangeKeys = { "blink_range" }, fallbackRange = 1200 },
	{ id = "item_arcane_blink", icon = ItemIcon("item_arcane_blink"), enabled = true, kind = "blink", rangeKeys = { "blink_range" }, fallbackRange = 1200 },
	{ id = "stolen", icon = SpellIcon("antimage_blink"), enabled = true, kind = "stolen" },
	{ id = "item_fallen_sky", icon = ItemIcon("item_fallen_sky"), enabled = false, kind = "blink", rangeKeys = { "blink_range", "range" }, fallbackRange = 1200 },
	{ id = "item_force_staff", icon = ItemIcon("item_force_staff"), enabled = true, kind = "selfTarget", rangeKeys = { "push_length" }, fallbackRange = 600 },
	{ id = "item_hurricane_pike", icon = ItemIcon("item_hurricane_pike"), enabled = true, kind = "selfTarget", rangeKeys = { "push_length" }, fallbackRange = 600 },
	{ id = "item_force_boots", icon = ItemIcon("item_force_boots"), enabled = true, kind = "selfTarget", rangeKeys = { "push_length" }, fallbackRange = 600 },
	{ id = "item_ogre_seal_totem", icon = ItemIcon("item_ogre_seal_totem"), enabled = true, kind = "forwardJump", rangeKeys = { "leap_distance", "distance" }, fallbackRange = 400 },
	{ id = "item_pogo_stick", icon = ItemIcon("item_pogo_stick"), enabled = true, kind = "forwardJump", rangeKeys = { "leap_distance", "distance" }, fallbackRange = 300 },
	{ id = "item_phase_boots", icon = ItemIcon("item_phase_boots"), enabled = true, kind = "speed" },
	{ id = "item_spider_legs", icon = ItemIcon("item_spider_legs"), enabled = true, kind = "speed" },
	{ id = "item_woodland_striders", icon = ItemIcon("item_woodland_striders"), enabled = true, kind = "speed" },
	{ id = "item_ninja_gear", icon = ItemIcon("item_ninja_gear"), enabled = false, kind = "speed" },
}

Constants.LINKENS_CATALOG = {
	{ id = "rubick_fade_bolt", icon = SpellIcon("rubick_fade_bolt"), enabled = true },
	{ id = "item_force_staff", icon = ItemIcon("item_force_staff"), enabled = true },
	{ id = "item_hurricane_pike", icon = ItemIcon("item_hurricane_pike"), enabled = true },
	{ id = "item_rod_of_atos", icon = ItemIcon("item_rod_of_atos"), enabled = true },
	{ id = "item_dagon", icon = ItemIcon("item_dagon_5"), enabled = true },
	{ id = "item_orchid", icon = ItemIcon("item_orchid"), enabled = false },
	{ id = "item_bloodthorn", icon = ItemIcon("item_bloodthorn"), enabled = false },
	{ id = "item_ethereal_blade", icon = ItemIcon("item_ethereal_blade"), enabled = false },
	{ id = "item_sheepstick", icon = ItemIcon("item_sheepstick"), enabled = false },
	{ id = "item_heavens_halberd", icon = ItemIcon("item_heavens_halberd"), enabled = false },
	{ id = "item_nullifier", icon = ItemIcon("item_nullifier"), enabled = false },
	{ id = "rubick_telekinesis", icon = SpellIcon("rubick_telekinesis"), enabled = false },
}

Constants.KILL_CATALOG = {
	{ id = "rubick_fade_bolt", icon = SpellIcon("rubick_fade_bolt"), enabled = true },
	{ id = "rubick_telekinesis", icon = SpellIcon("rubick_telekinesis"), enabled = true },
	{ id = "item_dagon", icon = ItemIcon("item_dagon_5"), enabled = true },
	{ id = "item_ethereal_blade", icon = ItemIcon("item_ethereal_blade"), enabled = true },
	{ id = "item_shivas_guard", icon = ItemIcon("item_shivas_guard"), enabled = true },
	{ id = "stolen", icon = SpellIcon("rubick_spell_steal"), enabled = true },
	{ id = "item_angels_demise", icon = ItemIcon("item_angels_demise"), enabled = true },
	{ id = "item_phylactery", icon = ItemIcon("item_phylactery"), enabled = true },
}

Constants.PROC_SOURCE_IDS = { item_angels_demise = true, item_phylactery = true }
Constants.SILENCE_AMPLIFIERS = { item_orchid = true, item_bloodthorn = true }

Constants.DISABLE_CATALOG = {
	{ id = "rubick_telekinesis", icon = SpellIcon("rubick_telekinesis"), enabled = true, piercesImmunity = false },
	{ id = "stolen", icon = SpellIcon("rubick_spell_steal"), enabled = true, piercesImmunity = false },
	{ id = "item_sheepstick", icon = ItemIcon("item_sheepstick"), enabled = true, piercesImmunity = false },
	{ id = "item_cyclone", icon = ItemIcon("item_cyclone"), enabled = true, piercesImmunity = false },
	{ id = "item_wind_waker", icon = ItemIcon("item_wind_waker"), enabled = true, piercesImmunity = false },
	{ id = "item_orchid", icon = ItemIcon("item_orchid"), enabled = true, piercesImmunity = false },
	{ id = "item_bloodthorn", icon = ItemIcon("item_bloodthorn"), enabled = true, piercesImmunity = false },
	{ id = "item_abyssal_blade", icon = ItemIcon("item_abyssal_blade"), enabled = true, piercesImmunity = true },
	{ id = "item_rod_of_atos", icon = ItemIcon("item_rod_of_atos"), enabled = false, piercesImmunity = false },
}

Constants.DANGEROUS_CAST_CATALOG = {
	{ id = "enigma_black_hole", icon = SpellIcon("enigma_black_hole"), enabled = true },
	{ id = "faceless_void_chronosphere", icon = SpellIcon("faceless_void_chronosphere"), enabled = true },
	{ id = "magnataur_reverse_polarity", icon = SpellIcon("magnataur_reverse_polarity"), enabled = true },
	{ id = "tidehunter_ravage", icon = SpellIcon("tidehunter_ravage"), enabled = true },
	{ id = "earthshaker_echo_slam", icon = SpellIcon("earthshaker_echo_slam"), enabled = true },
	{ id = "puck_dream_coil", icon = SpellIcon("puck_dream_coil"), enabled = true },
	{ id = "mars_arena_of_blood", icon = SpellIcon("mars_arena_of_blood"), enabled = true },
	{ id = "lion_finger_of_death", icon = SpellIcon("lion_finger_of_death"), enabled = true },
	{ id = "lina_laguna_blade", icon = SpellIcon("lina_laguna_blade"), enabled = true },
	{ id = "doom_bringer_doom", icon = SpellIcon("doom_bringer_doom"), enabled = true },
	{ id = "necrolyte_reapers_scythe", icon = SpellIcon("necrolyte_reapers_scythe"), enabled = true },
	{ id = "legion_commander_duel", icon = SpellIcon("legion_commander_duel"), enabled = true },
	{ id = "batrider_flaming_lasso", icon = SpellIcon("batrider_flaming_lasso"), enabled = true },
	{ id = "axe_berserkers_call", icon = SpellIcon("axe_berserkers_call"), enabled = true },
	{ id = "zuus_thundergods_wrath", icon = SpellIcon("zuus_thundergods_wrath"), enabled = false },
	{ id = "warlock_rain_of_chaos", icon = SpellIcon("warlock_rain_of_chaos"), enabled = true },
	{ id = "sandking_epicenter", icon = SpellIcon("sandking_epicenter"), enabled = true },
	{ id = "bane_fiends_grip", icon = SpellIcon("bane_fiends_grip"), enabled = true },
	{ id = "shadow_shaman_shackles", icon = SpellIcon("shadow_shaman_shackles"), enabled = true },
	{ id = "pudge_dismember", icon = SpellIcon("pudge_dismember"), enabled = true },
	{ id = "crystal_maiden_freezing_field", icon = SpellIcon("crystal_maiden_freezing_field"), enabled = true },
	{ id = "witch_doctor_death_ward", icon = SpellIcon("witch_doctor_death_ward"), enabled = true },
}

Constants.COMBO_CATALOG = {
	{ id = "rubick_telekinesis", icon = SpellIcon("rubick_telekinesis"), enabled = true, delivery = "target", disable = "hard" },
	{ id = "item_sheepstick", icon = ItemIcon("item_sheepstick"), enabled = true, delivery = "target", disable = "hard" },
	{ id = "item_abyssal_blade", icon = ItemIcon("item_abyssal_blade"), enabled = true, delivery = "target", disable = "hard", piercesImmunity = true },
	{ id = "item_cyclone", icon = ItemIcon("item_cyclone"), enabled = true, delivery = "target", disable = "cyclone", setup = true },
	{ id = "item_wind_waker", icon = ItemIcon("item_wind_waker"), enabled = true, delivery = "target", disable = "cyclone", setup = true },
	{ id = "item_orchid", icon = ItemIcon("item_orchid"), enabled = true, delivery = "target", disable = "silence" },
	{ id = "item_bloodthorn", icon = ItemIcon("item_bloodthorn"), enabled = true, delivery = "target", disable = "silence" },
	{ id = "item_rod_of_atos", icon = ItemIcon("item_rod_of_atos"), enabled = true, delivery = "target", disable = "root" },
	{ id = "item_gungir", icon = ItemIcon("item_gungir"), enabled = true, delivery = "point", disable = "root" },
	{ id = "item_veil_of_discord", icon = ItemIcon("item_veil_of_discord"), enabled = true, delivery = "point" },
	{ id = "item_ethereal_blade", icon = ItemIcon("item_ethereal_blade"), enabled = true, delivery = "target", ethereal = true },
	{ id = "item_shivas_guard", icon = ItemIcon("item_shivas_guard"), enabled = true, delivery = "noTarget", damage = true },
	{ id = "item_dagon", icon = ItemIcon("item_dagon_5"), enabled = true, delivery = "target", damage = true },
	{ id = "rubick_fade_bolt", icon = SpellIcon("rubick_fade_bolt"), enabled = true, delivery = "target", damage = true },
	{ id = "stolen", icon = SpellIcon("rubick_spell_steal"), enabled = true },
	{ id = "steal", icon = "panorama/images/heroes/icons/npc_dota_hero_rubick_png.vtex_c", enabled = true },
}

Constants.RENEWAL_CATALOG = {}
for _, entry in ipairs(Constants.COMBO_CATALOG) do
	if entry.disable == "hard" or entry.id == "stolen" then
		Constants.RENEWAL_CATALOG[#Constants.RENEWAL_CATALOG + 1] = entry
	end
end
Constants.RENEWAL_LOCK_REACTION = 0.15
Constants.RENEWAL_LATE_TOLERANCE = 0.25

Constants.BLINK_PURPOSE_STEAL = "rubick_spell_steal"
Constants.BLINK_PURPOSE_KILL = "kill"
Constants.BLINK_PURPOSE_COMBO = "combo"
Constants.BLINK_SPELL_CATALOG = {}
for _, entry in ipairs(Constants.DANGEROUS_CAST_CATALOG) do
	if Constants.SPECIAL_PROFILES[entry.id] == nil then
		Constants.BLINK_SPELL_CATALOG[#Constants.BLINK_SPELL_CATALOG + 1] = { id = entry.id, icon = entry.icon, enabled = false }
	end
end

Constants.SWAP_CATALOG = {
	{ id = "item_refresher", icon = ItemIcon("item_refresher"), enabled = true },
	{ id = "item_dagon", icon = ItemIcon("item_dagon_5"), enabled = true },
	{ id = "item_ethereal_blade", icon = ItemIcon("item_ethereal_blade"), enabled = true },
	{ id = "item_sheepstick", icon = ItemIcon("item_sheepstick"), enabled = true },
	{ id = "item_orchid", icon = ItemIcon("item_orchid"), enabled = true },
	{ id = "item_bloodthorn", icon = ItemIcon("item_bloodthorn"), enabled = true },
	{ id = "item_rod_of_atos", icon = ItemIcon("item_rod_of_atos"), enabled = true },
	{ id = "item_gungir", icon = ItemIcon("item_gungir"), enabled = true },
	{ id = "item_shivas_guard", icon = ItemIcon("item_shivas_guard"), enabled = true },
	{ id = "item_veil_of_discord", icon = ItemIcon("item_veil_of_discord"), enabled = true },
	{ id = "item_cyclone", icon = ItemIcon("item_cyclone"), enabled = true },
	{ id = "item_wind_waker", icon = ItemIcon("item_wind_waker"), enabled = true },
	{ id = "item_force_staff", icon = ItemIcon("item_force_staff"), enabled = false },
	{ id = "item_hurricane_pike", icon = ItemIcon("item_hurricane_pike"), enabled = false },
	{ id = "item_glimmer_cape", icon = ItemIcon("item_glimmer_cape"), enabled = false },
	{ id = "item_lotus_orb", icon = ItemIcon("item_lotus_orb"), enabled = false },
	{ id = "item_black_king_bar", icon = ItemIcon("item_black_king_bar"), enabled = false },
	{ id = "item_blink", icon = ItemIcon("item_blink"), enabled = false },
	{ id = "item_arcane_blink", icon = ItemIcon("item_arcane_blink"), enabled = false },
	{ id = "item_overwhelming_blink", icon = ItemIcon("item_overwhelming_blink"), enabled = false },
	{ id = "item_swift_blink", icon = ItemIcon("item_swift_blink"), enabled = false },
}

Constants.RADIUS_STYLE_NAMES = { "Solid", "Solid Glow", "Dotted", "Fade", "Rounded", "Dota" }
Constants.RADIUS_STYLE_FALLBACK_PATHS = {
	["Solid"] = "materials/radius_particle/solid.vpcf",
	["Solid Glow"] = "materials/radius_particle/glow_solid.vpcf",
	["Dotted"] = "materials/radius_particle/dotted_finish.vpcf",
	["Fade"] = "materials/radius_particle/fade_finish.vpcf",
	["Rounded"] = "particles/new_particle_radius/new_particle_radius_5.vpcf",
	["Dota"] = "materials/ui_mouseactions/range_display.vpcf",
}

Constants.DRAW_FEATURE_STEAL_ICON = "Spell over enemy"
Constants.DRAW_FEATURE_STEAL_RANGE = "Steal range"
Constants.DRAW_FEATURE_GUARD_RANGE = "Anti-initiation radius"
Constants.DRAW_FEATURE_KILL = "Kill steal"
Constants.DRAW_FEATURE_LANDING = "Landing point"
Constants.DRAW_FEATURE_COMBO = "Full combo"

local function IndexCatalog(catalog)
	local byId = {}
	for _, entry in ipairs(catalog) do
		byId[entry.id] = entry
	end
	return byId
end

Constants.APPROACH_BY_ID = IndexCatalog(Constants.APPROACH_CATALOG)
Constants.DISABLE_BY_ID = IndexCatalog(Constants.DISABLE_CATALOG)
Constants.COMBO_BY_ID = IndexCatalog(Constants.COMBO_CATALOG)
Constants.BLINK_SPELL_BY_ID = IndexCatalog(Constants.BLINK_SPELL_CATALOG)

local function MultiSelectItems(catalog)
	local items = {}
	for index, entry in ipairs(catalog) do
		items[index] = { entry.id, entry.icon, entry.enabled }
	end
	return items
end

local function OrderedMultiSelect(parent, name, catalog)
	local widget = parent:MultiSelect(name, MultiSelectItems(catalog), true)
	widget:DragAllowed(true)
	return widget
end

local ownMenuTab

local function OwnMenuTab()
	if ownMenuTab == nil then
		ownMenuTab = false
		local okSecond, secondTab = pcall(Menu.Find, Constants.MENU_FIRST_TAB, Constants.MENU_SECTION, Constants.MENU_HERO_TAB)
		if okSecond and secondTab then
			local ok, tab = pcall(function()
				return secondTab:Find(Constants.MENU_SETTINGS_TAB) or secondTab:Create(Constants.MENU_SETTINGS_TAB)
			end)
			ownMenuTab = ok and tab or false
		end
		if not ownMenuTab then
			local ok, tab = pcall(Menu.Create, Constants.MENU_FIRST_TAB, Constants.MENU_SECTION, Constants.MENU_HERO_TAB, Constants.MENU_SETTINGS_TAB)
			ownMenuTab = ok and tab or false
		end
	end
	return ownMenuTab
end

local function CreateGroup(name, side)
	local tab = side and OwnMenuTab()
	if tab then
		local ok, group = pcall(function()
			return tab:Create(name, side)
		end)
		if ok and group then
			return group
		end
	end
	return Menu.Create(Constants.MENU_FIRST_TAB, Constants.MENU_SECTION, Constants.MENU_HERO_TAB, Constants.MENU_SETTINGS_TAB, name)
end

local function SecondsFormat(offLabel)
	return function(value)
		if value == 0 then
			return offLabel
		end
		return value .. " s"
	end
end

do
	local stealGroup = CreateGroup("Spell Steal", Constants.GROUP_SIDE_LEFT)
	Settings.autoSteal = stealGroup:Switch("Auto steal", true)
	Settings.autoSteal:Image(SpellIcon("rubick_spell_steal"))
	Settings.autoSteal:ToolTip("Steals spells by priority queue. The queue is built from enemy spells at game start and can be edited in the window")
	local stealGear = Settings.autoSteal:Gear("Steal settings")
	Settings.windowBind = stealGear:Bind("Priority window", Enum.ButtonCode.KEY_F7 or Enum.ButtonCode.BUTTON_CODE_INVALID)
	Settings.windowBind:Icon("\u{f0cb}")
	Settings.reserveStolen = stealGear:Switch("Outside combo, don't give up stolen spells on cooldown", true)
	Settings.reserveStolen:Icon("\u{f023}")
	Settings.reserveStolen:ToolTip("Outside combo, a stolen queued spell isn't swapped for a lower-priority spell even if it's on cooldown. In combo, stolen spells on cooldown are always swapped")
	Settings.usedCooldown = stealGear:Slider("Considered used at cooldown from", 0, 90, 10, "%d s")
	Settings.usedCooldown:ToolTip("When the option above is off: a stolen spell with cooldown longer than this can be replaced by any spell from the queue")
	Settings.refreshToProtect = stealGear:Switch("Re-steal to protect slot", true)
	Settings.refreshToProtect:Icon("\u{f3ed}")
	Settings.refreshToProtect:ToolTip("With Aghanim's: if a new steal would knock out a higher-priority spell, re-steal it first so the other one gets replaced")
	Settings.stealBeforeRefresh = stealGear:Switch("Steal first, re-steal after", false)
	Settings.stealBeforeRefresh:Icon("\u{f362}")
	Settings.stealBeforeRefresh:ToolTip("To protect a slot: take the new spell first, then steal back the knocked-out higher-priority spell with the next steal. Off: re-steal first, then take the new one")
	Settings.refreshBelow = stealGear:Slider("Refresh if remaining time is under", 0, 180, 45, SecondsFormat("Off"))
	Settings.refreshBelow:ToolTip("Enemy recast a spell you're holding and the steal has less than this left: steal again to refresh it")
	Settings.fillEmptyWithUltimate = stealGear:Switch("Empty slot: any ultimate", false)
	Settings.fillEmptyWithUltimate:Icon("\u{f005}")
	Settings.stealRangeMargin = stealGear:Slider("Range margin", 0, 300, 40)
	Settings.stealRangeMargin:ToolTip("Blink lands this much deeper into steal range so the steal happens instantly even if the enemy moved. When the enemy is already in range, steal goes off at full range")
	Settings.stealInvisible = stealGear:Switch("Steal while invisible", true)
	Settings.stealInvisible:Image(ItemIcon("item_invis_sword"))
	Settings.stealInvisible:ToolTip("Off: while Rubick is invisible, auto steal and approaching enemy casts are paused so stealing doesn't break invisibility. Holding combo steals as usual")
	Settings.stealApproach = stealGear:Switch("Approach to steal", true)
	Settings.stealApproach:Image(ItemIcon("item_blink"))
	Settings.stealApproachExtra = stealGear:Slider("Steal: approach margin", 0, 1500, 300)
	Settings.stealApproachExtra:ToolTip("The script won't approach an enemy farther than steal range + ready blink range + this value")
	Settings.stealOnCast = stealGear:Switch("Steal on cast", true)
	Settings.stealOnCast:Icon("\u{f252}")
	Settings.stealOnCast:ToolTip("Enemy started casting a queued spell within steal range: Spell Steal fires right after their cast point, taking the spell before they can use anything else")
	Settings.prePosition = stealGear:Switch("Approach while enemy is casting", true)
	Settings.prePosition:Icon("\u{f70c}")
	Settings.prePosition:ToolTip("Enemy started casting a queued spell outside steal range: the script moves or blinks to a safe point in advance")
	Settings.windowShowHidden = stealGear:Switch("Hidden spells in window", false)
	Settings.windowShowHidden:Icon("\u{f070}")
	Settings.queueLearning = stealGear:Switch("Queue learns from edits", true)
	Settings.queueLearning:Icon("\u{f5dc}")
	Settings.queueLearning:ToolTip("Not lists but adjustments to spell weights are saved: whatever you raise, remove or add in the window will be in its place right away next game")
	Settings.reserveStolen:SetCallback(function(widget)
		Settings.usedCooldown:Disabled(widget:Get())
	end, true)
	Settings.refreshToProtect:SetCallback(function(widget)
		Settings.stealBeforeRefresh:Disabled(not widget:Get())
	end, true)


	stealGroup:Button("Open priority window", function()
		StealWindow.Toggle()
	end)
	stealGroup:Button("Rebuild queue", function()
		StealPriority.Reset()
	end, true, 0.5)
	stealGroup:Button("Clear queue", function()
		StealPriority.Clear()
	end, true, 0.5)
	stealGroup:Button("Remove all locks", function()
		StealLocks.Clear()
	end)
	stealGroup:Button("Reset queue learning", function()
		QueueLearning.Reset()
	end)

	local shieldGroup = CreateGroup("Shields and immunity", Constants.GROUP_SIDE_RIGHT)
	Settings.shieldRespect = shieldGroup:Switch("Don't cast into BKB, Lotus and Counterspell", true)
	Settings.shieldRespect:Image(ItemIcon("item_black_king_bar"))
	Settings.shieldRespect:ToolTip("Spells that don't pierce BKB wait for it to end and land exactly when it wears off. Targeted spells aren't cast into Lotus or Anti-Mage's Counterspell and go right after them. Kill steal still fires if damage through BKB is enough to kill")
	Settings.breakLinkens = shieldGroup:Switch("Break Linken's", true)
	Settings.breakLinkens:Image(ItemIcon("item_sphere"))
	Settings.breakLinkens:ToolTip("Linken's is popped right before a key targeted spell so that spell lands right after")
	local linkensGear = Settings.breakLinkens:Gear("Break with")
	Settings.linkensBreakers = OrderedMultiSelect(linkensGear, "Order", Constants.LINKENS_CATALOG)
	Settings.cancelCasts = shieldGroup:Switch("Cancel cast if target escaped", true)
	Settings.cancelCasts:Icon("\u{f05e}")
	Settings.cancelCasts:ToolTip("During cast point the target used BKB, Lotus or Counterspell, became invulnerable or left the AoE: the cast is cancelled and the spell doesn't go on cooldown")
	local cancelGear = Settings.cancelCasts:Gear("Settings")
	Settings.cancelManualCasts = cancelGear:Switch("Also cancel my manual casts", true)
	Settings.cancelManualCasts:ToolTip("For manual targeted casts: cancel if the target shielded or became invulnerable during cast point")

	local stolenGroup = CreateGroup("Stolen abilities", Constants.GROUP_SIDE_RIGHT)
	Settings.autoArea = stolenGroup:Switch("Auto AoE with stolen", false)
	Settings.autoArea:Image(SpellIcon("enigma_black_hole"))
	Settings.autoArea:ToolTip("Automatically casts stolen AoE and line spells at the point with the most heroes")
	local autoAreaGear = Settings.autoArea:Gear("Settings")
	Settings.autoAreaMinimum = autoAreaGear:Slider("Min. heroes", 1, 5, 3)
	Settings.autoAreaBlink = autoAreaGear:Switch("Blink to cast point", true)
	Settings.autoAreaBlink:Image(ItemIcon("item_blink"))
	Settings.allySaves = stolenGroup:Switch("Save allies with stolen", true)
	Settings.allySaves:Image(SpellIcon("dazzle_shallow_grave"))
	Settings.allySaves:ToolTip("Stolen Shallow Grave, False Promise, Cold Embrace and similar: on an ally or yourself at low HP while taking damage")
	local savesGear = Settings.allySaves:Gear("Settings")
	Settings.allySaveHealth = savesGear:Slider("HP below", 5, 60, 25, "%d%%")
	Settings.allySaveShard = savesGear:Switch("Shard: lift ally with Telekinesis", true)
	Settings.allySaveShard:Image(SpellIcon("rubick_telekinesis"))
	Settings.refresherCombo = stolenGroup:Switch("Refresher after stolen ultimate", true)
	Settings.arrivalTraps = stolenGroup:Switch("Mines on enemy arrival point", true)
	Settings.arrivalTraps:Image(SpellIcon("techies_land_mines"))
	Settings.arrivalTraps:ToolTip("Stolen Techies mines are placed in a triangle around where the enemy will end up: under yourself as soon as a hook catches the enemy, and at the Telekinesis landing point. Telekinesis throws the enemy where all mines will be. Works without combo too. In combo, mines are also placed around a stunned enemy")
	Settings.playWithAllies = stolenGroup:Switch("Play around allies", true)
	Settings.playWithAllies:Image(SpellIcon("pudge_meat_hook"))
	Settings.playWithAllies:ToolTip("Outside combo, stolen delayed spells and Skywrath's ultimate also land on allied control: stuns, roots, Eul's, Pudge hook. Mines are placed around the point where an allied Pudge will pull the enemy")
	Settings.cataclysmMinimum = stolenGroup:Slider("Cataclysm from N enemies", 1, 5, 2)
	Settings.cataclysmMinimum:ToolTip("With Aghanim's, stolen Sun Strike is used as Cataclysm only if this many enemies are standing still and the target is among them. Otherwise a regular Sun Strike at a point, e.g. the Telekinesis landing point. Kill steal uses Cataclysm only if a regular one isn't enough")
	Settings.refresherCombo:Image(ItemIcon("item_refresher"))

	local itemsGroup = CreateGroup("Items", Constants.GROUP_SIDE_RIGHT)
	Settings.khandaAbuse = itemsGroup:Switch("Khanda: extra Phylactery proc", true)
	Settings.khandaAbuse:Image(ItemIcon(Constants.KHANDA_NAME))
	Settings.khandaAbuse:ToolTip("After Khanda procs, disassembles it, the next spell procs Phylactery, then Khanda is reassembled")
	local khandaGear = Settings.khandaAbuse:Gear("Settings")
	Settings.khandaMode = khandaGear:Combo("When", { "Only in combo", "After any spell" }, Constants.KHANDA_MODE_COMBO)
	Settings.khandaTimeout = khandaGear:Slider("Wait for Phylactery spell up to", 2, 15, 6, "%d s")
	Settings.khandaTimeout:ToolTip("How long Khanda can stay disassembled if no spell for Phylactery was cast. As soon as Phylactery procs, Khanda is reassembled immediately. Until Phylactery appears in inventory, targeted spells in combo wait for it, while items and steals continue")
	Settings.itemSwap = itemsGroup:Switch("Swap items", true)
	Settings.itemSwap:Icon("\u{f362}")
	Settings.itemSwap:ToolTip("A listed item in inventory went on a long cooldown and a listed item is in the backpack: they swap places. The game gives an item moved from backpack a 6 s cooldown, so swap only happens if the inventory cooldown is noticeably longer. Higher-listed items go to inventory first; in combo, control items first. Out of combat, when the stashed item is ready, the layout is restored")
	local swapGear = Settings.itemSwap:Gear("Which items")
	Settings.swapItems = OrderedMultiSelect(swapGear, "Items to swap", Constants.SWAP_CATALOG)

	local approachGroup = CreateGroup("Approach", Constants.GROUP_SIDE_LEFT)
	Settings.approachItems = OrderedMultiSelect(approachGroup, "Items and stolen blinks", Constants.APPROACH_CATALOG)
	Settings.safeLanding = approachGroup:Switch("Safe jump point", true)
	Settings.safeLanding:Icon("\u{f3ed}")
	Settings.safeLanding:ToolTip("Jump to max range outside enemy attack and spell radii. Steal, cast approach and kill steal only jump/move where nobody but the target can reach; no such point - no jump. In combo, jumping to its target goes to the safest of the valid points")
	Settings.safetyPadding = approachGroup:Slider("Margin from enemy radii", 0, 400, 60)
	Settings.landingArc = approachGroup:Slider("Jump point deviation", 0, 120, 30, "%d°")
	Settings.landingArc:ToolTip("The jump point is searched only within this sector on your side of the target, straight line first. Points in trees, on different height and without a path to the target are discarded")
	Settings.approachSpareLocked = approachGroup:Switch("Don't use locked blinks", true)
	Settings.approachSpareLocked:Icon("\u{f023}")
	Settings.approachSpareLocked:ToolTip("A stolen blink locked in the priority window (e.g. Anti-Mage's blink for escape) isn't used for approaching")
	Settings.blinkListedOnly = approachGroup:Switch("Blink only for selected", false)
	Settings.blinkListedOnly:Image(ItemIcon("item_blink"))
	Settings.blinkListedOnly:ToolTip("Jump (blink, Force and similar) is used only if needed for what's checked in the gear: steal, kill steal, a listed stolen spell or other stolen spells. Works for auto AoE, stolen in combo, steal, approaching enemy casts and kill steal. Doesn't affect combo's own approach to the target, it has its own toggle. Nothing checked: no jumps")
	local blinkGear = Settings.blinkListedOnly:Gear("Blink for")
	Settings.blinkForSteal = blinkGear:Switch("For steal (Spell Steal)", false)
	Settings.blinkForSteal:Image(SpellIcon("rubick_spell_steal"))
	Settings.blinkForSteal:ToolTip("Blink approach for stealing and for approaching a queued enemy cast")
	Settings.blinkForKill = blinkGear:Switch("For kill steal", false)
	Settings.blinkForKill:Image(SpellIcon("rubick_fade_bolt"))
	Settings.blinkForKill:ToolTip("Approach for kill steal")
	Settings.blinkForOtherStolen = blinkGear:Switch("For other stolen spells", false)
	Settings.blinkForOtherStolen:Icon("\u{f005}")
	Settings.blinkForOtherStolen:ToolTip("Stolen spells not in the list below. A listed spell only follows its own checkbox")
	Settings.blinkSpells = blinkGear:MultiSelect("Stolen from list", MultiSelectItems(Constants.BLINK_SPELL_CATALOG), true)

	local killGroup = CreateGroup("Kill steal", Constants.GROUP_SIDE_LEFT)
	Settings.killSteal = killGroup:Switch("Auto kill steal", true)
	Settings.killSteal:Image(SpellIcon("rubick_fade_bolt"))
	local killGear = Settings.killSteal:Gear("Kill steal settings")
	Settings.killSources = OrderedMultiSelect(killGear, "Sources", Constants.KILL_CATALOG)
	Settings.killCombine = killGear:Switch("Combine sources", true)
	Settings.killCombine:Icon("\u{f067}")
	Settings.killChain = killGear:Switch("Via Fade Bolt bounces", true)
	Settings.killChain:Image(SpellIcon("rubick_fade_bolt"))
	Settings.killChainChance = killGear:Slider("Min. chance via bounces", 50, 100, 85, "%d%%")
	Settings.killGlobal = killGear:Switch("Global stolen (Sun Strike, Zeus)", true)
	Settings.killGlobal:Image(SpellIcon("invoker_sun_strike"))
	Settings.killStealToKill = killGear:Switch("Steal spell to kill", false)
	Settings.killStealToKill:Image(SpellIcon("rubick_spell_steal"))
	Settings.killKeepTop = killGear:Switch("Don't use queue spell #1", true)
	Settings.killKeepTop:Icon("\u{f005}")
	Settings.killApproach = killGear:Switch("Approach for kill steal", false)
	Settings.killApproach:Image(ItemIcon("item_blink"))
	Settings.killSkipAegis = killGear:Switch("Skip target with Aegis", true)
	Settings.killSkipAegis:Image(ItemIcon("item_aegis"))
	Settings.killMargin = killGear:Slider("Damage margin", 0, 30, 3, "%d%%")
	Settings.damageAudit = killGear:Switch("Damage breakdown after combo to console", false)
	Settings.damageAudit:Icon("\u{f080}")
	Settings.damageAudit:ToolTip("After combo, damage on the target per source is printed to the console: how much the script calculated and how much actually went through")
	killGroup:Button("Damage breakdown on visible enemies", function()
		local me = Session.LocalRubick()
		if me then
			DamageAudit.PrintPrediction(Session.BuildContext(me))
		end
	end)

	local telekinesisGroup = CreateGroup("Telekinesis", Constants.GROUP_SIDE_RIGHT)
	Settings.autoLand = telekinesisGroup:Switch("Auto landing", true)
	Settings.autoLand:Image(SpellIcon("rubick_telekinesis_land"))
	local landGear = Settings.autoLand:Gear("Where to throw")
	Settings.landMode = landGear:Combo("Mode", { "Max enemies in stun", "Towards allies", "Under own tower", "Into stolen AoE zone" }, Constants.LAND_MODE_ENEMIES)
	Settings.landMinimumEnemies = landGear:Slider("Min. enemies for stun", 1, 4, 1)
	Settings.landPreferStolenArea = landGear:Switch("Throw into ready stolen AoE zone", true)
	Settings.autoCliff = telekinesisGroup:Switch("Auto cliff", false)
	Settings.autoCliff:Image(SpellIcon("rubick_telekinesis"))
	Settings.autoCliff:ToolTip("Enemy in Telekinesis range, and within throw radius there's higher ground with no other enemies nearby: the script lifts and throws them onto it. Doesn't work while combo is held")
	local cliffGear = Settings.autoCliff:Gear("Cliff")
	Settings.cliffRise = cliffGear:Slider("Min. height difference", 128, 512, Constants.CLIFF_DEFAULT_RISE)
	Settings.cliffRise:ToolTip("How much higher the throw point must be than the ground under the enemy. Lower: throws onto gentle slopes too, higher: only real cliffs")
	Settings.landingStrike = telekinesisGroup:Switch("Stolen delayed spells in control window", true)
	Settings.landingStrike:Image(SpellIcon("invoker_sun_strike"))
	Settings.landingStrike:ToolTip("Sun Strike, Torrent, LSA, Cataclysm and other stolen delayed spells land where the enemy is guaranteed to be: Telekinesis landing point, end of Eul's, stun, root, Kunkka X Marks return. Outside combo, windows from your own control, and with «Play around allies» also from allied control")

	local disableGroup = CreateGroup("Disables", Constants.GROUP_SIDE_RIGHT)
	Settings.antiInitiation = disableGroup:Switch("Anti-initiation", true)
	Settings.antiInitiation:Image(ItemIcon("item_blink"))
	Settings.antiInitiation:ToolTip("Enemy jumped with blink or teleport near you or an ally: instant disable")
	local guardGear = Settings.antiInitiation:Gear("Settings")
	Settings.guardRadius = guardGear:Slider("Guard radius", 300, 1600, 900)
	Settings.guardAllies = guardGear:Switch("Protect allies", true)
	Settings.guardAllies:Icon("\u{f0c0}")
	Settings.guardJumpDistance = guardGear:Slider("Min. jump distance", 250, 1200, 400)
	Settings.guardResponses = OrderedMultiSelect(guardGear, "Respond with", Constants.DISABLE_CATALOG)
	Settings.guardCharge = guardGear:Switch("Interrupt Bara charge", true)
	Settings.guardCharge:Image(SpellIcon("spirit_breaker_charge_of_darkness"))
	Settings.guardCharge:ToolTip("Bara is charging you or an ally: as soon as he's in range, the first ready option from «Respond with» goes at him: Telekinesis, Eul's, hex, stolen control")
	Settings.interruptChannels = disableGroup:Switch("Interrupt channels and TP", true)
	Settings.interruptChannels:Image(ItemIcon("item_tpscroll"))
	local channelGear = Settings.interruptChannels:Gear("Channels")
	Settings.interruptAnyChannel = channelGear:Switch("Any channel", true)
	Settings.interruptTeleports = channelGear:Switch("Teleports", true)
	Settings.interruptCasts = disableGroup:Switch("Interrupt dangerous casts", true)
	Settings.interruptCasts:Image(SpellIcon("faceless_void_chronosphere"))
	local castGear = Settings.interruptCasts:Gear("Casts")
	Settings.interruptCastList = castGear:MultiSelect("Spells", MultiSelectItems(Constants.DANGEROUS_CAST_CATALOG), true)
	Settings.interruptReaction = castGear:Slider("Reaction margin", 0, 300, 60, "%d ms")
	Settings.interrupters = OrderedMultiSelect(disableGroup, "Interrupt channels and casts with", Constants.DISABLE_CATALOG)
	Settings.controlRenewal = disableGroup:Switch("Renew control outside combo", true)
	Settings.controlRenewal:Image(SpellIcon("rubick_telekinesis"))
	Settings.controlRenewal:ToolTip("Enemy is stunned, hexed or under Telekinesis (yours or allied) with just enough time left for the next control to travel: it's cast to chain seamlessly. Follows the «Chain stun» rules from combo settings. Doesn't touch free enemies, enemies with Linken's or with unknown duration. Doesn't work while combo is held. Don't enable together with stock «Auto Control Renewal»: they cast over each other")
	local renewalGear = Settings.controlRenewal:Gear("Control renewal")
	Settings.renewalControls = OrderedMultiSelect(renewalGear, "Renew with", Constants.RENEWAL_CATALOG)
	Settings.renewalControls:ToolTip("Order matters: the first ready option that fits the timing is used. «stolen» - any stolen stuns, hexes and similar")

	local comboGroup = CreateGroup("Combo", Constants.GROUP_SIDE_LEFT)
	Settings.comboBind = comboGroup:Bind("Combo", Enum.ButtonCode.BUTTON_CODE_INVALID)
	Settings.comboBind:Image(SpellIcon("rubick_telekinesis"))
	local comboGear = Settings.comboBind:Gear("Combo settings")
	Settings.comboSteps = OrderedMultiSelect(comboGear, "Order", Constants.COMBO_CATALOG)
	Settings.comboSteps:ToolTip("Control goes first. Ethereal Blade always goes before Dagon, Fade Bolt, Shiva's and stolen magic damage, regardless of their places in the list: such damage is timed to land after the blade. While the stun is a couple of steps out of range, damage waits for it no longer than 1.5 s")
	Settings.comboChain = comboGear:Switch("Chain stun", true)
	Settings.comboChain:Icon("\u{f0c1}")
	Settings.comboChain:ToolTip("Next control is cast to land exactly at the end of the current one: cast point, turn rate and projectile travel are accounted for. Allied stuns count too")
	Settings.comboChainMargin = comboGear:Slider("Chain stun: ping margin", 0, 250, 60, "%d ms")
	Settings.comboApproach = comboGear:Switch("Approach and blink to cast", true)
	Settings.comboApproach:Image(ItemIcon("item_blink"))
	Settings.comboApproachExtra = comboGear:Slider("Combo: approach margin", 0, 1500, 300)
	Settings.comboApproachExtra:ToolTip("Target is chosen within range of combo spells and items, even those on cooldown, + blink range + this value. The chosen target is kept up to 600 farther, and the script approaches it itself")
	Settings.comboAttack = comboGear:Switch("Attack between casts", true)
	Settings.comboAttack:Icon("\u{f71c}")
	Settings.comboSummons = comboGear:Switch("Summoned units attack target", true)
	Settings.comboSummons:Icon("\u{f0c0}")
	Settings.comboSummons:ToolTip("In combo, golem, spirits, wolves, brewlings, illusions and other units you control attack the combo target. A unit you gave an order to yourself is left alone for 3 s")
	Settings.comboAreaMinimum = comboGear:Slider("Min. heroes for stolen AoE", 1, 5, 1)
	Settings.comboControlMode = comboGear:Combo("Control", { "Combo target", "All enemies" }, Constants.COMBO_CONTROL_TARGET)
	Settings.comboControlMode:ToolTip("Combo target: all control chained on the target. All enemies: each next control goes to a nearby enemy not under control, combo target first if free")
	Settings.noDelays = comboGroup:Switch("No delays", true)
	Settings.noDelays:Icon("\u{f0e7}")
	Settings.noDelays:ToolTip("Next order is queued behind the cast while Rubick is still in cast animation: no pause waiting for cast confirmation. Applies everywhere: combo, kill steal, steal, control")
	Settings.comboTargetMode = comboGroup:Combo("Target selection", { "Closest to cursor", "Closest to me", "Lowest HP", "Lowest HP %", "Easiest to kill" }, Constants.COMBO_TARGET_CURSOR)
	Settings.comboTargetMode:Icon("\u{f05b}")
	Settings.comboTargetLock = comboGroup:Combo("Combo target lock", { "Fixed", "Free" }, Constants.COMBO_LOCK_FIXED)
	Settings.comboTargetLock:Icon("\u{f023}")
	Settings.comboTargetLock:ToolTip("Fixed: target is chosen on press and kept while alive, visible and not too far; also kept for a second in fog. Free: target is recalculated every tick but only switches to a noticeably better one")
	Settings.comboLine = comboGroup:Switch("Line to target", true)
	Settings.comboLine:Icon("\u{f061}")
	local lineGear = Settings.comboLine:Gear("Line style")
	Settings.comboLineColor = lineGear:ColorPicker("Line color", Color(255, 96, 72, 235))
	Settings.comboLineWidth = lineGear:Slider("Line width", 2, 10, 4)
	Settings.comboLineSpeed = lineGear:Slider("Animation speed", 0, 400, 160)
	Settings.comboLinePreview = lineGear:Switch("Show target before pressing", false)
	Settings.comboSteal = comboGroup:Switch("Steal in combo", true)
	Settings.comboSteal:Image(SpellIcon("rubick_spell_steal"))
	Settings.comboSteal:ToolTip("In combo, stolen spells on cooldown are immediately swapped for the next suitable enemy spell. Ready stolen spells are used first. Spells locked in the priority window are never replaced")
	local comboStealGear = Settings.comboSteal:Gear("Combo steal mode")
	Settings.comboStealMode = comboStealGear:Combo("What to steal", { "Damage", "Control", "Mixed" }, Constants.COMBO_STEAL_MIXED)
	Settings.comboStealMode:ToolTip("Mixed: kill, save ally, stun, deal damage, in this order")
	Settings.comboStealAny = comboStealGear:Switch("Empty draft: steal anything", true)
	Settings.comboStealAny:Icon("\u{f074}")
	Settings.comboStealAny:ToolTip("Combo only: slots empty or stolen on cooldown and Spell Steal ready — steals any known enemy spell, and if nothing is visible, from an enemy who cast out of vision. Outside combo only the queue is stolen")

	local drawGroup = CreateGroup("Drawing", Constants.GROUP_SIDE_RIGHT)
	Settings.drawFeatures = drawGroup:MultiCombo("Show", { Constants.DRAW_FEATURE_STEAL_ICON, Constants.DRAW_FEATURE_STEAL_RANGE, Constants.DRAW_FEATURE_GUARD_RANGE, Constants.DRAW_FEATURE_KILL, Constants.DRAW_FEATURE_COMBO, Constants.DRAW_FEATURE_LANDING }, { Constants.DRAW_FEATURE_STEAL_ICON, Constants.DRAW_FEATURE_STEAL_RANGE, Constants.DRAW_FEATURE_KILL, Constants.DRAW_FEATURE_COMBO, Constants.DRAW_FEATURE_LANDING })
	Settings.radiusStyle = drawGroup:Combo("Radius style", Constants.RADIUS_STYLE_NAMES, 0)
	Settings.rangeColor = drawGroup:ColorPicker("Steal range color", Color(120, 190, 255, 200))
	Settings.guardColor = drawGroup:ColorPicker("Anti-initiation radius color", Color(255, 120, 90, 160))
	Settings.landingColor = drawGroup:ColorPicker("Landing point color", Color(255, 196, 64, 220))
	Settings.drawOnlyRanked = drawGroup:Switch("Over enemy only from queue", false)
	Settings.drawOnlyRanked:Icon("\u{f0b0}")
	local iconLabel = drawGroup:Label("Icon over enemy")
	iconLabel:Icon("\u{f03e}")
	local iconGear = iconLabel:Gear("Position")
	Settings.overheadIconSize = iconGear:Slider("Size", 16, 48, 26)
	Settings.overheadOffsetX = iconGear:Slider("Icon offset X", -200, 200, 0)
	Settings.overheadOffsetY = iconGear:Slider("Icon offset Y", -200, 200, 70)
	local killBarLabel = drawGroup:Label("Kill bar")
	killBarLabel:Icon("\u{f7e4}")
	local killBarGear = killBarLabel:Gear("Style")
	Settings.killBarWidth = killBarGear:Slider("Width", 20, 200, 100)
	Settings.killBarHeight = killBarGear:Slider("Height", 2, 16, 6)
	Settings.killBarOffsetX = killBarGear:Slider("Bar offset X", -200, 200, 0)
	Settings.killBarOffsetY = killBarGear:Slider("Bar offset Y", -200, 200, 24)
	Settings.killBarReady = killBarGear:ColorPicker("Color: can kill", Color(80, 220, 110, 255))
	Settings.killBarPartial = killBarGear:ColorPicker("Color: not enough damage", Color(230, 70, 70, 255))
	Settings.killBarBackground = killBarGear:ColorPicker("Background color", Color(0, 0, 0, 170))
	Settings.killBarNumbers = killBarGear:Switch("Numbers: missing damage", true)
	Settings.comboBarReady = killBarGear:ColorPicker("Color: combo kills", Color(90, 170, 255, 255))
	Settings.comboBarPartial = killBarGear:ColorPicker("Color: combo not enough", Color(170, 110, 220, 255))
	Settings.comboBarAttacks = killBarGear:Slider("Attacks in full combo", 0, 6, 1)
	Settings.comboBarAttacks:ToolTip("How many auto attacks to count in the second bar if attacks between casts are enabled in combo")
	Settings.windowScale = drawGroup:Slider("Priority window scale", 70, 160, 100, "%d%%")
	Settings.windowUltTimers = drawGroup:Switch("Enemy ult timers in window", true)
	Settings.windowUltTimers:Icon("\u{f017}")
	Settings.windowUltTimers:ToolTip("Cooldowns are remembered while the enemy is visible. In fog the timer keeps running and is marked with ~")

	local tab = OwnMenuTab() or Menu.Find(Constants.MENU_FIRST_TAB, Constants.MENU_SECTION, Constants.MENU_HERO_TAB, Constants.MENU_SETTINGS_TAB)
	if tab then
		pcall(function()
			tab:Image(SpellIcon("rubick_spell_steal"))
		end)
	end
end


Theme.KEYS = { "main_background", "additional_background", "popup_background", "group_background", "primary", "primary_widgets_text", "section_group_text", "outline", "separator", "shadow", "text_shadow" }

Theme.FALLBACKS = {
	main_background = Color(18, 20, 26, 238),
	additional_background = Color(28, 31, 40, 250),
	popup_background = Color(28, 31, 40, 250),
	group_background = Color(36, 40, 50, 255),
	primary = Color(120, 190, 255, 255),
	primary_widgets_text = Color(232, 234, 240, 255),
	section_group_text = Color(140, 146, 160, 255),
	outline = Color(58, 64, 80, 255),
	separator = Color(58, 64, 80, 255),
	shadow = Color(0, 0, 0, 110),
	text_shadow = Color(0, 0, 0, 140),
}

function Theme.Normalize(value)
	if value == nil then
		return nil
	end
	local ok, red, green, blue, alpha = pcall(function()
		return value.r, value.g, value.b, value.a
	end)
	if not ok or type(red) ~= "number" or type(green) ~= "number" or type(blue) ~= "number" then
		return nil
	end
	if type(alpha) ~= "number" then
		alpha = nil
	end
	local fractional = red <= 1 and green <= 1 and blue <= 1 and (alpha == nil or alpha <= 1)
	local scale = fractional and 255 or 1
	return Color(math.floor(red * scale + 0.5), math.floor(green * scale + 0.5), math.floor(blue * scale + 0.5), alpha and math.floor(alpha * scale + 0.5) or 255)
end

function Theme.Sync()
	local okAll, all = pcall(Menu.Style)
	local colors = {}
	for _, key in ipairs(Theme.KEYS) do
		local ok, value = pcall(Menu.Style, key)
		local color = ok and Theme.Normalize(value) or nil
		if not color and okAll and type(all) == "table" then
			color = Theme.Normalize(all[key])
		end
		colors[key] = color
	end
	Theme.colors = colors
end

function Theme.Color(key)
	return Theme.colors[key] or Theme.FALLBACKS[key]
end

function Theme.IsUsableFont(font)
	if type(font) ~= "number" or font == 0 then
		return false
	end
	local ok, size = pcall(Render.TextSize, font, 14, "Ag")
	return ok and size ~= nil and size.x > 0
end

function Theme.Font()
	if Theme.font then
		return Theme.font
	end
	if type(LIB_RENDER) == "table" and Theme.IsUsableFont(LIB_RENDER.default_font) then
		Theme.font = LIB_RENDER.default_font
	else
		Theme.font = Render.LoadFont("MuseoSansEx", Enum.FontCreate.FONTFLAG_ANTIALIAS, 500)
	end
	return Theme.font
end

function Theme.BlurStrength()
	if Theme.blurWidget == nil then
		Theme.blurWidget = Menu.Find("SettingsHidden", "", "", "", "Visual", "Menu Blur Factor") or false
	end
	if not Theme.blurWidget then
		return nil
	end
	local factor = Theme.blurWidget:Get()
	if type(factor) ~= "number" or factor <= 0 then
		return nil
	end
	if factor > 1 then
		factor = factor / 100
	end
	return math.max(0.1, factor * 2.5)
end

function Theme.WithAlpha(color, alpha)
	return Color(color.r, color.g, color.b, alpha)
end


function Images.Load(path)
	local handle = Images.cache[path]
	if not handle then
		handle = Render.LoadImage(path)
		Images.cache[path] = handle
	end
	return handle
end


function Abilities.Name(ability)
	if not ability then
		return ""
	end
	local ok, name = pcall(Ability.GetName, ability)
	if ok and type(name) == "string" then
		return name
	end
	return ""
end

function Abilities.IsItemName(name)
	return string.sub(name, 1, 5) == "item_"
end

function Abilities.Level(ability)
	local ok, level = pcall(Ability.GetLevel, ability)
	if ok and type(level) == "number" then
		return level
	end
	return 0
end

function Abilities.UnusableReason(ability)
	if not ability then
		return "usable"
	end
	local name = Abilities.Name(ability)
	if name == "" then
		return "usable"
	end
	if not Abilities.IsItemName(name) and Abilities.Level(ability) <= 0 then
		return "unlearned"
	end
	local ok, result = pcall(Ability.CanBeExecuted, ability)
	if not ok then
		return "usable"
	end
	if result == Constants.CAST_READY then
		return nil
	end
	return Constants.CAST_RESULT_REASONS[result] or "usable"
end

function Abilities.IsUsable(ability)
	return Abilities.UnusableReason(ability) == nil
end

function Abilities.Cooldown(ability)
	local ok, cooldown = pcall(Ability.GetCooldown, ability)
	if ok and type(cooldown) == "number" then
		return cooldown
	end
	return 0
end

function Abilities.SinceLastUse(ability)
	local ok, value = pcall(Ability.SecondsSinceLastUse, ability)
	if ok and type(value) == "number" then
		return value
	end
	return -1
end

function Abilities.Special(ability, key)
	local ok, value = pcall(Ability.GetLevelSpecialValueFor, ability, key)
	if ok and type(value) == "number" then
		return value
	end
	return 0
end

function Abilities.FirstSpecial(ability, keys)
	for _, key in ipairs(keys or {}) do
		local value = Abilities.Special(ability, key)
		if value > 0 then
			return value
		end
	end
	return 0
end

function Abilities.HasBehavior(ability, flag)
	if not flag then
		return false
	end
	local ok, value = pcall(Ability.GetBehavior, ability)
	local behavior = ok and IntegerOrNil(value) or nil
	return behavior ~= nil and (behavior & flag) ~= 0
end

function Abilities.TargetsTeam(ability, teamFlag)
	local ok, value = pcall(Ability.GetTargetTeam, ability)
	local team = ok and IntegerOrNil(value) or nil
	return team ~= nil and teamFlag ~= nil and (team & teamFlag) ~= 0
end

function Abilities.CastRange(me, ability)
	local ok, range = pcall(Ability.GetCastRange, ability)
	if not ok or type(range) ~= "number" then
		range = 0
	end
	return range
end

function Abilities.Charges(ability)
	local ok, charges = pcall(Ability.GetCurrentCharges, ability)
	if ok and type(charges) == "number" then
		return charges
	end
	return 0
end

function Abilities.CastPoint(ability)
	local ok, value = pcall(Ability.GetCastPoint, ability, true)
	if ok and type(value) == "number" then
		return value
	end
	return 0
end

function Abilities.IsStealable(ability)
	local okAttributes, attributes = pcall(Ability.IsAttributes, ability)
	local okPassive, passive = pcall(Ability.IsPassive, ability)
	local okInnate, innate = pcall(Ability.IsInnate, ability)
	if (okAttributes and attributes) or (okPassive and passive) or (okInnate and innate) then
		return false
	end
	local name = Abilities.Name(ability)
	if name == "" or Constants.UNSTEALABLE_ABILITIES[name] or string.find(name, "^special_bonus") or string.find(name, "^generic_hidden") then
		return false
	end
	return Constants.STEALABLE_TOGGLES[name] == true or not Abilities.HasBehavior(ability, Constants.BEHAVIOR_TOGGLE)
end

function Abilities.IsHidden(ability)
	local ok, hidden = pcall(Ability.IsHidden, ability)
	return ok and hidden == true
end

function Abilities.IsChannelling(ability)
	local ok, channelling = pcall(Ability.IsChannelling, ability)
	return ok and channelling == true
end

function Abilities.IsInPhase(ability)
	local ok, phase = pcall(Ability.IsInAbilityPhase, ability)
	return ok and phase == true
end

function Abilities.DisplayName(name)
	local localized = GameLocalizer.FindAbility(name)
	if type(localized) == "string" and localized ~= "" then
		return localized
	end
	return (string.gsub(name, "_", " "))
end


function Units.Position(unit)
	if not unit then
		return nil
	end
	local ok, position = pcall(Entity.GetAbsOrigin, unit)
	if ok then
		return position
	end
	return nil
end

function Units.Index(unit)
	if not unit then
		return nil
	end
	return Entity.GetIndex(unit)
end

function Units.HasState(unit, stateName)
	local state = Constants.MODIFIER_STATE[stateName]
	return state ~= nil and NPC.HasState(unit, state)
end

function Units.HasAnyState(unit, states)
	for state in pairs(states) do
		if NPC.HasState(unit, state) then
			return true
		end
	end
	return false
end

function Units.SelfBlocker(ability)
	local owner = Effects.Owner(ability)
	if not owner then
		return nil
	end
	local tick = GlobalVars.GetServerTick()
	local states = Units.selfStates
	if states.tick ~= tick then
		states.tick = tick
		states.disabled = Units.HasAnyState(owner, Constants.SELF_DISABLE_STATES)
		states.silenced = Units.HasState(owner, "MODIFIER_STATE_SILENCED")
		states.muted = Units.HasState(owner, "MODIFIER_STATE_MUTED")
	end
	if states.disabled then
		return "disabled"
	end
	if Abilities.IsItemName(Abilities.Name(ability)) then
		return states.muted and "muted" or nil
	end
	return states.silenced and "silenced" or nil
end

function Units.IsHardDisabled(unit)
	return Units.HasAnyState(unit, Constants.DISABLE_STATES) or NPC.HasModifier(unit, Constants.TELEKINESIS_MODIFIER)
end

function Units.IsStill(unit)
	for state in pairs(Constants.STILL_STATES) do
		if NPC.HasState(unit, state) then
			return true
		end
	end
	return NPC.HasModifier(unit, Constants.TELEKINESIS_MODIFIER) or Effects.Remaining(unit, GameRules.GetGameTime(), "still", true) > 0
end

function Units.Property(unit, property, highest)
	if not property then
		return 0
	end
	local ok, value = pcall(highest and NPC.GetModifierPropertyHighest or NPC.GetModifierProperty, unit, property)
	if ok and type(value) == "number" then
		return value
	end
	return 0
end

function Units.CastRangeBonus(unit)
	local ok, reported = pcall(NPC.GetCastRangeBonus, unit)
	if not ok or type(reported) ~= "number" then
		return 0
	end
	return reported
end

function Units.IsRooted(unit)
	return Units.HasState(unit, "MODIFIER_STATE_ROOTED")
end

function Units.IsSilenced(unit)
	return Units.HasState(unit, "MODIFIER_STATE_SILENCED")
end

function Units.IsUntargetable(unit)
	for _, state in ipairs(Constants.UNTARGETABLE_STATES) do
		if NPC.HasState(unit, state) then
			return true
		end
	end
	return false
end

function Units.IsSpellImmune(unit)
	return Units.HasState(unit, "MODIFIER_STATE_MAGIC_IMMUNE")
end

function Units.IsMagicImmune(unit)
	return Units.HasState(unit, "MODIFIER_STATE_MAGIC_IMMUNE") or Units.HasState(unit, "MODIFIER_STATE_DEBUFF_IMMUNE")
end

function Units.Velocity(unit)
	local ok, velocity = pcall(Entity.GetField, unit, "m_vecVelocity")
	if ok and velocity ~= nil then
		local okFields, x, y = pcall(function()
			return velocity.x, velocity.y
		end)
		if okFields and type(x) == "number" and type(y) == "number" and (x ~= 0 or y ~= 0) then
			return Vector(x, y, 0)
		end
	end
	return MotionTracker.Velocity(unit) or Vector(0, 0, 0)
end

function MotionTracker.Reset()
	MotionTracker.samples = {}
end

function MotionTracker.Observe(context)
	local seen = {}
	for _, hero in ipairs(context.enemies) do
		local heroIndex = Entity.GetIndex(hero)
		local position = Units.Position(hero)
		if position then
			seen[heroIndex] = true
			local list = MotionTracker.samples[heroIndex] or {}
			local last = list[#list]
			if last and position:Distance2D(last.position) > Constants.MOTION_MAX_SPEED * (context.now - last.time) + Constants.MOTION_JUMP_MARGIN then
				list = {}
				last = nil
			end
			if not last or context.now - last.time >= Constants.MOTION_SAMPLE_INTERVAL then
				list[#list + 1] = { time = context.now, position = position }
			end
			while #list > 0 and context.now - list[1].time > Constants.MOTION_HISTORY do
				table.remove(list, 1)
			end
			MotionTracker.samples[heroIndex] = list
		end
	end
	for heroIndex in pairs(MotionTracker.samples) do
		if not seen[heroIndex] then
			MotionTracker.samples[heroIndex] = nil
		end
	end
end

function MotionTracker.SampleAt(list, time)
	for index = #list, 1, -1 do
		if list[index].time <= time then
			return list[index]
		end
	end
	return nil
end

function MotionTracker.VelocityBetween(list, fromTime, toTime)
	local first, second = MotionTracker.SampleAt(list, fromTime), MotionTracker.SampleAt(list, toTime)
	if not first or not second or second.time - first.time < Constants.MOTION_WINDOW * 0.8 then
		return nil
	end
	local span = second.time - first.time
	return Vector((second.position.x - first.position.x) / span, (second.position.y - first.position.y) / span, 0)
end

function MotionTracker.Velocity(unit)
	local list = MotionTracker.samples[Units.Index(unit)]
	local newest = list and list[#list]
	if not newest then
		return nil
	end
	return MotionTracker.VelocityBetween(list, newest.time - Constants.MOTION_WINDOW, newest.time)
end

function MotionTracker.Steady(unit)
	local list = MotionTracker.samples[Units.Index(unit)]
	local newest = list and list[#list]
	if not newest or newest.time - list[1].time < Constants.MOTION_STEADY_SPAN then
		return false
	end
	local recent = MotionTracker.VelocityBetween(list, newest.time - Constants.MOTION_WINDOW, newest.time)
	local earlier = MotionTracker.VelocityBetween(list, newest.time - Constants.MOTION_STEADY_SPAN, newest.time - Constants.MOTION_STEADY_SPAN + Constants.MOTION_WINDOW * 1.5)
	if not recent or not earlier then
		return false
	end
	local recentSpeed = math.sqrt(recent.x * recent.x + recent.y * recent.y)
	local earlierSpeed = math.sqrt(earlier.x * earlier.x + earlier.y * earlier.y)
	if recentSpeed < Constants.MOTION_STEADY_MIN_SPEED or earlierSpeed < Constants.MOTION_STEADY_MIN_SPEED then
		return false
	end
	local cosine = (recent.x * earlier.x + recent.y * earlier.y) / (recentSpeed * earlierSpeed)
	local ratio = math.min(recentSpeed, earlierSpeed) / math.max(recentSpeed, earlierSpeed)
	return cosine >= Constants.MOTION_STEADY_COSINE and ratio >= Constants.MOTION_STEADY_SPEED_RATIO
end

function Units.StateDurations(unit)
	local ok, durations = pcall(NPC.GetStatesDuration, unit, Constants.TIMELINE_STATES)
	if ok and type(durations) == "table" then
		return durations
	end
	return nil
end

function Units.ActiveStateRemaining(unit, states)
	local durations
	local longest = 0
	for state in pairs(states) do
		if NPC.HasState(unit, state) then
			durations = durations or Units.StateDurations(unit)
			local value = durations and durations[state]
			if type(value) == "number" and value > 0 then
				longest = math.max(longest, value)
			else
				longest = math.huge
			end
		end
	end
	return longest
end

function Units.DisableRemaining(unit, now)
	local remaining = math.max(Units.ActiveStateRemaining(unit, Constants.DISABLE_STATES), Effects.Remaining(unit, now, "disable", false))
	local lift = TelekinesisLand.lifts[Units.Index(unit)]
	if lift and lift.stunEnd and now < lift.stunEnd then
		remaining = math.max(remaining, lift.stunEnd - now)
	end
	local drag = Skillshots.Drag(unit, now)
	if drag then
		remaining = math.max(remaining < math.huge and remaining or 0, drag.arriveTime - now)
	end
	if remaining <= 0 and Units.IsHardDisabled(unit) then
		return math.huge
	end
	return remaining
end

function Units.StationaryRemaining(unit, now)
	local remaining = math.max(Units.ActiveStateRemaining(unit, Constants.STILL_STATES), Effects.Remaining(unit, now, "still", true))
	local flight = TelekinesisLand.Flight(unit, now)
	if flight then
		local held = math.max(0, flight.settle - now)
		if flight.settle >= flight.landTime then
			return math.max(remaining, held)
		end
		if flight.holding then
			return held
		end
		return math.min(remaining, held)
	end
	if Skillshots.Drag(unit, now) then
		return 0
	end
	return remaining
end

function Units.StaysWithin(unit, now, delay, radius)
	local stationary = Units.StationaryRemaining(unit, now)
	if stationary >= delay then
		return true
	end
	local ok, speed = pcall(NPC.GetMoveSpeed, unit)
	if not ok or type(speed) ~= "number" then
		speed = 0
	end
	return stationary > 0 and stationary + radius / math.max(speed, Constants.STATIONARY_MIN_SPEED) >= delay
end

function Shields.ModifierRemaining(unit, names, now)
	local remaining = 0
	for _, name in ipairs(names) do
		local modifier = NPC.GetModifier(unit, name)
		if modifier then
			local ok, dieTime = pcall(Modifier.GetDieTime, modifier)
			if ok and type(dieTime) == "number" and dieTime > now then
				remaining = math.max(remaining, dieTime - now)
			elseif not ok or type(dieTime) ~= "number" or dieTime <= 0 then
				remaining = math.huge
			end
		end
	end
	return remaining
end

function Shields.CounterspellRemaining(unit)
	local counterspell = NPC.GetAbility(unit, "antimage_counterspell")
	if not counterspell then
		return 0
	end
	local sinceUse = Abilities.SinceLastUse(counterspell)
	if sinceUse < 0 then
		return 0
	end
	return math.max(0, Knowledge.SpecialOrCatalog(counterspell, "antimage_counterspell", "duration") - sinceUse)
end

function Shields.ReflectRemaining(unit, now)
	local remaining = math.max(Shields.ModifierRemaining(unit, Constants.REFLECT_MODIFIERS, now), Shields.CounterspellRemaining(unit))
	if remaining <= 0 and NPC.IsMirrorProtected(unit) then
		return math.huge
	end
	return remaining
end

function Shields.Reflects(unit, now, timeUntilHit)
	local reflect = Shields.ReflectRemaining(unit, now)
	return reflect > 0 and reflect > timeUntilHit - Constants.SHIELD_SAFETY
end

function Shields.ImmuneRemaining(unit)
	return Units.ActiveStateRemaining(unit, Constants.IMMUNE_STATES)
end

function Shields.Blocks(context, ability, target, targeted, pierces, control)
	local respect = Settings.shieldRespect:Get()
	if not pierces then
		local immune = Shields.ImmuneRemaining(target)
		if immune > 0 and (control or respect or Units.IsSpellImmune(target)) and immune > Units.TimeToLand(context, ability, target) - Constants.SHIELD_SAFETY then
			return true
		end
	end
	return targeted and respect and Shields.Reflects(target, context.now, Abilities.CastPoint(ability) + NPC.GetTimeToFace(context.me, target))
end

function Shields.AreaExcludes(name, hero)
	if Knowledge.PiercesImmunity(name) or not Units.IsMagicImmune(hero) then
		return false
	end
	return Units.IsSpellImmune(hero) or Knowledge.IsControl(name) or Settings.shieldRespect:Get()
end

function Units.TimeToLand(context, ability, target)
	local position = Units.Position(target)
	local distance = position and context.myPosition:Distance2D(position) or 0
	local time = Abilities.CastPoint(ability) + NPC.GetTimeToFace(context.me, target)
	local speed = Knowledge.Speed(ability)
	if speed <= 0 then
		speed = Abilities.Special(ability, "projectile_speed")
	end
	if speed > 0 then
		time = time + distance / speed
	end
	return time + Knowledge.Delay(ability)
end

function Units.PredictPosition(unit, delay)
	local position = Units.Position(unit)
	if not position then
		return nil
	end
	local now = GameRules.GetGameTime()
	local flight = TelekinesisLand.Flight(unit, now)
	if flight and now + delay >= flight.fallStart then
		return flight.point
	end
	local drag = not flight and Skillshots.Drag(unit, now)
	if drag then
		if now + delay >= drag.arriveTime then
			return drag.arrival
		end
		local fraction = delay / (drag.arriveTime - now)
		return Vector(position.x + (drag.arrival.x - position.x) * fraction, position.y + (drag.arrival.y - position.y) * fraction, position.z)
	end
	if Units.IsStill(unit) then
		return position
	end
	local velocity = Units.Velocity(unit)
	local time = math.max(0, math.min(delay, Constants.MAX_PREDICTION_TIME))
	return Vector(position.x + velocity.x * time, position.y + velocity.y * time, position.z)
end

function Units.Intercept(origin, unit, castDelay, speed)
	local position = Units.Position(unit)
	if not position then
		return nil, castDelay
	end
	local lead = castDelay + (speed > 0 and origin:Distance2D(position) / speed or 0)
	local aim = Units.PredictPosition(unit, lead)
	for _ = 2, Constants.INTERCEPT_ITERATIONS do
		if not aim or speed <= 0 then
			break
		end
		lead = castDelay + origin:Distance2D(aim) / speed
		aim = Units.PredictPosition(unit, lead)
	end
	return aim, lead
end

function Units.AttackRange(unit)
	return NPC.GetAttackRange(unit) + NPC.GetAttackRangeBonus(unit) + NPC.GetHullRadius(unit)
end

function Units.HealthFraction(unit)
	local maximum = Entity.GetMaxHealth(unit)
	if maximum <= 0 then
		return 1
	end
	return Entity.GetHealth(unit) / maximum
end

function Units.CountNear(list, position, radius, excludedUnit)
	local excludedIndex = Units.Index(excludedUnit)
	local count = 0
	for _, unit in ipairs(list) do
		local unitPosition = Units.Position(unit)
		if unitPosition and Entity.GetIndex(unit) ~= excludedIndex and unitPosition:Distance2D(position) <= radius then
			count = count + 1
		end
	end
	return count
end

function Units.IsBusy(me)
	if NPC.IsChannellingAbility(me) or NPC.HasAnyModifier(me, Constants.SELF_MOTION_MODIFIERS) then
		return true
	end
	for slot = 0, Constants.MAX_ABILITY_SLOT do
		local ability = NPC.GetAbilityByIndex(me, slot)
		if ability and (Abilities.IsInPhase(ability) or Abilities.IsChannelling(ability)) then
			return true
		end
	end
	return false
end


function Geometry.Ground(x, y, fallbackZ)
	local ok, z = pcall(World.GetGroundZ, x, y)
	if ok and type(z) == "number" then
		return Vector(x, y, z)
	end
	return Vector(x, y, fallbackZ or 0)
end

function Geometry.IsTraversable(position)
	if type(GridNav) ~= "table" or type(GridNav.IsTraversable) ~= "function" then
		return true
	end
	local ok, walkable = pcall(GridNav.IsTraversable, position)
	return not ok or walkable ~= false
end

function Geometry.CanWalk(from, to)
	if type(GridNav) ~= "table" or type(GridNav.IsTraversableFromTo) ~= "function" then
		return true
	end
	local ok, reachable = pcall(GridNav.IsTraversableFromTo, from, to, false)
	return not ok or reachable ~= false
end

function Geometry.Along(origin, directionX, directionY, distance)
	return Vector(origin.x + directionX * distance, origin.y + directionY * distance, origin.z)
end

function Geometry.Direction(from, to)
	local offsetX, offsetY = to.x - from.x, to.y - from.y
	local length = math.sqrt(offsetX * offsetX + offsetY * offsetY)
	if length < 1e-3 then
		return 0, 0, 0
	end
	return offsetX / length, offsetY / length, length
end

function Geometry.PointToSegment(origin, directionX, directionY, length, point)
	local relativeX, relativeY = point.x - origin.x, point.y - origin.y
	local along = relativeX * directionX + relativeY * directionY
	local across = math.abs(relativeX * directionY - relativeY * directionX)
	return along, across
end


Inventory.ACTIVE_SLOT = {}
for _, slot in ipairs(Constants.ACTIVE_ITEM_SLOTS) do
	Inventory.ACTIVE_SLOT[slot] = true
end

function Inventory.Refresh(me)
	local byName, bySlot = {}, {}
	for _, slot in ipairs(Constants.CARRIED_ITEM_SLOTS) do
		local item = NPC.GetItemByIndex(me, slot)
		if item then
			local name = Abilities.Name(item)
			bySlot[slot] = { item = item, name = name }
			if name ~= "" and Inventory.ACTIVE_SLOT[slot] then
				byName[name] = item
				if string.find(name, "^item_dagon") then
					byName.item_dagon = item
				end
			end
		end
	end
	Inventory.byName = byName
	Inventory.bySlot = bySlot
end

function Inventory.Get(id)
	return Inventory.byName[id]
end

function Inventory.FindCarried(name)
	for _, slot in ipairs(Constants.CARRIED_ITEM_SLOTS) do
		local entry = Inventory.bySlot[slot]
		if entry and entry.name == name then
			return entry.item, slot
		end
	end
	return nil, nil
end

function Inventory.FreeSlots(slots)
	local free = 0
	for _, slot in ipairs(slots) do
		if not Inventory.bySlot[slot] then
			free = free + 1
		end
	end
	return free
end

function Inventory.IsActiveSlot(slot)
	return Inventory.ACTIVE_SLOT[slot] == true
end

local function PointInRect(x, y, rect)
	return rect ~= nil and x >= rect[1] and x <= rect[3] and y >= rect[2] and y <= rect[4]
end

local function Resolve(me, id)
	if Abilities.IsItemName(id) then
		return Inventory.Get(id)
	end
	return NPC.GetAbility(me, id)
end


function OrderGate.Reset()
	OrderGate.locks = {}
	OrderGate.externalCast = nil
	OrderGate.lastCast = nil
	OrderGate.manualCast = nil
	OrderGate.pendingCast = nil
	OrderGate.moveTarget = nil
	OrderGate.unpaused = false
	OrderGate.queueing = false
end

function OrderGate.Latency()
	if type(NetChannel) ~= "table" or not Enum.Flow then
		return 0
	end
	local ok, latency = pcall(NetChannel.GetAvgLatency, Enum.Flow.FLOW_OUTGOING)
	if ok and type(latency) == "number" and latency > 0 then
		return latency
	end
	return 0
end

function OrderGate.Ready(now, ability)
	local tick = GlobalVars.GetServerTick()
	if tick ~= OrderGate.tick then
		OrderGate.tick = tick
		OrderGate.issuedThisTick = 0
	end
	if OrderGate.issuedThisTick > 0 or (OrderGate.manualCast ~= nil and not OrderGate.unpaused) or ChargePattern.HoldsOrders(ability) then
		return false
	end
	if ability and Units.SelfBlocker(ability) then
		return false
	end
	local pending = OrderGate.pendingCast
	if pending then
		if Abilities.IsInPhase(pending.ability) then
			pending.started = true
		elseif pending.started or now >= pending.expireTime or Abilities.Cooldown(pending.ability) > 0 then
			OrderGate.pendingCast = nil
		else
			return false
		end
	end
	if not Humanizer.IsSafeToCastOrder() then
		return false
	end
	return Humanizer.OrdersCanBeCastedThisTick() > 0
end

function OrderGate.Unpaused(action)
	local previous = OrderGate.unpaused
	OrderGate.unpaused = true
	local ok, result = pcall(action)
	OrderGate.unpaused = previous
	if not ok then
		error(result, 0)
	end
	return result
end

function OrderGate.IsLocked(key, now)
	return (OrderGate.locks[key] or 0) > now
end

function OrderGate.Commit(key, now, duration)
	OrderGate.issuedThisTick = OrderGate.issuedThisTick + 1
	OrderGate.locks[key] = now + duration
	if OrderGate.queueing and OrderGate.lastCast then
		OrderGate.lastCast.pipelined = true
	end
end

function OrderGate.CanCast(ability, now)
	return OrderGate.Ready(now, ability) and not OrderGate.IsLocked(Entity.GetIndex(ability), now)
end

function OrderGate.QueueFlag(ability)
	if ability and Abilities.HasBehavior(ability, Constants.BEHAVIOR_IMMEDIATE) then
		return false
	end
	return OrderGate.queueing or (ability ~= nil and ChargePattern.Queues(ability))
end

function OrderGate.PhaseLeft(cast, now)
	local castPoint = Abilities.CastPoint(cast.ability)
	local left = CastGuard.TimeLeft(cast.ability, now)
	if cast.phaseSeenAt then
		left = math.min(left, cast.phaseSeenAt + castPoint - now)
	end
	return left
end

function OrderGate.OpenPipeline(context)
	local cast = OrderGate.lastCast
	if not Settings.noDelays:Get() or not cast or cast.pipelined or NPC.IsChannellingAbility(context.me) or NPC.HasAnyModifier(context.me, Constants.SELF_MOTION_MODIFIERS) then
		return false
	end
	if not Abilities.IsInPhase(cast.ability) or Abilities.HasBehavior(cast.ability, Constants.BEHAVIOR_CHANNELLED) then
		return false
	end
	return OrderGate.PhaseLeft(cast, context.now) <= OrderGate.Latency() + Constants.PIPELINE_LEAD
end

function OrderGate.CastCompleted(cast, now)
	if Abilities.Cooldown(cast.ability) > 0 then
		return true
	end
	local sinceUse = Abilities.SinceLastUse(cast.ability)
	return sinceUse >= 0 and now - sinceUse >= cast.issuedAt - Constants.CAST_USE_TOLERANCE
end

function OrderGate.ReleaseCast(cast)
	Pending.CancelCast(cast)
	StolenLedger.CancelCast(cast)
	Effects.CancelCast(cast)
	ChargePattern.CancelCast(cast)
	OrderGate.locks[cast.abilityIndex] = nil
	if OrderGate.pendingCast and OrderGate.pendingCast.ability == cast.ability then
		OrderGate.pendingCast = nil
	end
	if OrderGate.lastCast == cast then
		OrderGate.lastCast = nil
	end
end

function OrderGate.VerifyLastCast(now)
	local cast = OrderGate.lastCast
	if not cast then
		return
	end
	if Abilities.Name(cast.ability) == "" then
		OrderGate.lastCast = nil
	elseif OrderGate.CastCompleted(cast, now) then
		OrderGate.lastCast = nil
	elseif Abilities.IsInPhase(cast.ability) then
		cast.started = true
		cast.phaseSeenAt = cast.phaseSeenAt or now
	elseif cast.started then
		OrderGate.ReleaseCast(cast)
	end
end

function OrderGate.NoteManualCast(order, position, now)
	if Constants.CAST_ORDERS[order.order] and order.ability then
		OrderGate.manualCast = { ability = order.ability, issuedAt = now, lastPosition = position, movedAt = now }
	elseif OrderGate.Interrupts(order) then
		OrderGate.manualCast = nil
	end
end

function OrderGate.VerifyManualCast(context)
	local cast = OrderGate.manualCast
	if not cast then
		return
	end
	local position = Units.Position(context.me)
	if OrderGate.CastCompleted(cast, context.now) or context.now - cast.issuedAt > Constants.MANUAL_CAST_TIMEOUT or not position then
		OrderGate.manualCast = nil
		return
	end
	if Abilities.IsInPhase(cast.ability) or not cast.lastPosition or position:Distance2D(cast.lastPosition) > Constants.MANUAL_WALK_EPSILON then
		cast.movedAt = context.now
	elseif context.now - cast.movedAt > Constants.MANUAL_STALL_TIME then
		OrderGate.manualCast = nil
		return
	end
	cast.lastPosition = position
end

function OrderGate.Interrupts(order)
	if order.queue == true or not Constants.INTERRUPTING_ORDERS[order.order] then
		return false
	end
	return not (order.ability and Abilities.HasBehavior(order.ability, Constants.BEHAVIOR_IMMEDIATE))
end

function OrderGate.NoteExternal(order, now)
	if not OrderGate.Interrupts(order) then
		return
	end
	local cast = OrderGate.lastCast
	if cast and not OrderGate.CastCompleted(cast, now) then
		OrderGate.ReleaseCast(cast)
	end
	ChargePattern.ReleaseBatch()
end

function OrderGate.NoteExternalCast(order, now)
	local name = Abilities.Name(order.ability)
	if Constants.DISABLE_BY_ID[name] or Knowledge.IsControl(name) then
		OrderGate.externalCast = { name = name, issuedAt = now, reported = false }
	end
end

function OrderGate.NoteOwn(label, now)
	local external = OrderGate.externalCast
	if external and not external.reported and now - external.issuedAt <= Constants.EXTERNAL_CAST_WATCH then
		external.reported = true
		print("Own " .. label .. " after " .. external.name)
	end
end

function InputWatch.IsOwnBind(key)
	for _, bind in ipairs({ Settings.comboBind, Settings.windowBind }) do
		local ok, first, second = pcall(bind.Buttons, bind)
		if ok and (first == key or second == key) then
			return true
		end
	end
	return false
end

function InputWatch.Note(key, event, now)
	if (event == Constants.KEY_EVENT_DOWN or event == Constants.KEY_EVENT_UP) and not InputWatch.IsOwnBind(key) then
		InputWatch.lastInput = now
	end
end

function InputWatch.IsManual(now)
	return now - InputWatch.lastInput <= Constants.MANUAL_INPUT_WINDOW
end


function Orders.IsReady(ability, now)
	return Abilities.IsUsable(ability) and not OrderGate.IsLocked(Entity.GetIndex(ability), now)
end

function Orders.CanCast(ability, now)
	return Abilities.IsUsable(ability) and OrderGate.CanCast(ability, now)
end

function Orders.CastBlocker(ability, now)
	local reason = Abilities.UnusableReason(ability)
	if reason then
		return reason
	end
	if OrderGate.IsLocked(Entity.GetIndex(ability), now) then
		return "locked"
	end
	local selfReason = Units.SelfBlocker(ability)
	if selfReason then
		return selfReason
	end
	if not OrderGate.Ready(now, ability) then
		return "gate"
	end
	return nil
end

function Orders.Commit(ability, now)
	local abilityIndex = Entity.GetIndex(ability)
	local queuedDelay = OrderGate.queueing and OrderGate.Latency() + Constants.PIPELINE_LEAD or 0
	OrderGate.Commit(abilityIndex, now, Abilities.CastPoint(ability) + Constants.ORDER_LOCK_PADDING)
	OrderGate.NoteOwn(Abilities.Name(ability), now)
	if Abilities.CastPoint(ability) > 0 then
		OrderGate.pendingCast = { ability = ability, expireTime = now + Constants.CAST_START_WINDOW + OrderGate.Latency() + queuedDelay }
	end
	OrderGate.lastCast = { ability = ability, abilityIndex = abilityIndex, abilityName = Abilities.Name(ability), issuedAt = now, started = false }
	StolenLedger.MarkCast(ability, now)
	OrderGate.locks.attack = nil
	OrderGate.locks.move = nil
	return true
end

function Orders.CastTarget(ability, target, now)
	Ability.CastTarget(ability, target, OrderGate.QueueFlag(ability), false, true, Constants.ORDER_IDENTIFIER)
	CastGuard.Watch(ability, { target = target }, now)
	Effects.Record(ability, target, nil, now)
	return Orders.Commit(ability, now)
end

function Orders.CastPosition(ability, position, now)
	Ability.CastPosition(ability, position, OrderGate.QueueFlag(ability), false, true, Constants.ORDER_IDENTIFIER, false)
	Effects.Record(ability, nil, position, now)
	return Orders.Commit(ability, now)
end

function Orders.CastNoTarget(ability, now)
	Ability.CastNoTarget(ability, OrderGate.QueueFlag(ability), false, true, Constants.ORDER_IDENTIFIER)
	return Orders.Commit(ability, now)
end

function Orders.MoveTo(me, position, now)
	if OrderGate.IsLocked("move", now) then
		return OrderGate.moveTarget ~= nil and OrderGate.moveTarget:Distance2D(position) <= Constants.MOVE_REPEAT_TOLERANCE
	end
	if not OrderGate.Ready(now) then
		return false
	end
	NPC.MoveTo(me, position, OrderGate.QueueFlag(nil), false, false, false, Constants.ORDER_IDENTIFIER)
	OrderGate.Commit("move", now, Constants.MOVE_ORDER_LOCK)
	OrderGate.NoteOwn("move", now)
	OrderGate.moveTarget = position
	return true
end

function Orders.Attack(context, target)
	local targetIndex = Entity.GetIndex(target)
	if (OrderGate.IsLocked("attack", context.now) and OrderGate.attackTarget == targetIndex) or not OrderGate.Ready(context.now) then
		return false
	end
	Player.AttackTarget(context.player, context.me, target, OrderGate.QueueFlag(nil), false, true, Constants.ORDER_IDENTIFIER)
	OrderGate.Commit("attack", context.now, Constants.ATTACK_ORDER_LOCK)
	OrderGate.NoteOwn("attack", context.now)
	OrderGate.attackTarget = targetIndex
	OrderGate.locks.move = nil
	return true
end

function Orders.ItemOrder(context, orderType, target, item)
	if not OrderGate.Ready(context.now) then
		return false
	end
	local ok = pcall(Player.PrepareUnitOrders, context.player, orderType, target, Vector(0, 0, 0), item, Constants.ORDER_ISSUER_PASSED_UNIT, context.me, false, false, false, true, Constants.ORDER_IDENTIFIER)
	if ok then
		OrderGate.Commit("item" .. Entity.GetIndex(item), context.now, Constants.ITEM_ORDER_LOCK)
	end
	return ok
end

function Orders.Toggle(context, ability)
	local ok = pcall(Player.PrepareUnitOrders, context.player, Constants.ORDER_CAST_TOGGLE, nil, Vector(0, 0, 0), ability, Constants.ORDER_ISSUER_PASSED_UNIT, context.me, OrderGate.QueueFlag(ability), false, false, true, Constants.ORDER_IDENTIFIER)
	if not ok then
		return false
	end
	return Orders.Commit(ability, context.now)
end

function Orders.MoveItem(context, item, slot)
	return Orders.ItemOrder(context, Constants.ORDER_MOVE_ITEM, slot, item)
end

function CastGuard.Watch(ability, info, now)
	if Abilities.CastPoint(ability) <= 0 then
		return
	end
	info.ability = ability
	info.name = Abilities.Name(ability)
	info.issuedAt = now
	info.expireTime = now + Abilities.CastPoint(ability) + Constants.CAST_GUARD_GRACE
	CastGuard.active = info
end

function CastGuard.TimeLeft(ability, now)
	local ok, castStart = pcall(Ability.GetCastStartTime, ability)
	if not ok or type(castStart) ~= "number" or castStart <= 0 then
		return Abilities.CastPoint(ability)
	end
	return math.max(0, castStart + Abilities.CastPoint(ability) - now)
end

function CastGuard.TargetBroken(context, info, timeLeft)
	local target = info.target
	if not Entity.IsAlive(target) or Entity.IsDormant(target) or Units.IsUntargetable(target) then
		return true
	end
	if Entity.IsSameTeam(target, context.me) then
		return false
	end
	if Settings.shieldRespect:Get() and Shields.Reflects(target, context.now, timeLeft) then
		return true
	end
	if Knowledge.PiercesImmunity(info.name) then
		return false
	end
	local immune = Shields.ImmuneRemaining(target)
	return immune > 0 and (Knowledge.IsControl(info.name) or Settings.shieldRespect:Get() or Units.IsSpellImmune(target)) and immune > timeLeft - Constants.SHIELD_SAFETY
end

function CastGuard.AreaBroken(context, info)
	for _, hero in ipairs(context.enemies) do
		local position = not Shields.AreaExcludes(info.name, hero) and Units.Position(hero) or nil
		if position and position:Distance2D(info.center) <= info.radius + Constants.AREA_CANCEL_MARGIN then
			return false
		end
	end
	return true
end

function CastGuard.Tick(context)
	local info = CastGuard.active
	if not info then
		return
	end
	if context.now > info.expireTime or not Abilities.IsInPhase(info.ability) then
		if context.now > info.issuedAt + Constants.CAST_GUARD_START then
			CastGuard.active = nil
		end
		return
	end
	if not Settings.cancelCasts:Get() or (info.manual and not Settings.cancelManualCasts:Get()) then
		return
	end
	local abilityIndex = Entity.GetIndex(info.ability)
	if context.now < (CastGuard.lastCancel[abilityIndex] or -math.huge) + Constants.CAST_CANCEL_COOLDOWN then
		return
	end
	local timeLeft = CastGuard.TimeLeft(info.ability, context.now)
	local broken = (info.target and CastGuard.TargetBroken(context, info, timeLeft)) or (info.center and CastGuard.AreaBroken(context, info)) or (info.lifeOf ~= nil and not Entity.IsAlive(info.lifeOf))
	if broken then
		Player.HoldPosition(context.player, context.me, false, false, true, Constants.ORDER_IDENTIFIER)
		OrderGate.locks[abilityIndex] = context.now + Constants.CAST_GUARD_LOCK
		CastGuard.lastCancel[abilityIndex] = context.now
		CastGuard.active = nil
	end
end


function Knowledge.Row(name)
	return AbilityCatalog.Rows[name] or Knowledge.EMPTY
end

function Knowledge.Profile(name)
	return Constants.SPECIAL_PROFILES[name]
end

function Knowledge.Mobility(name)
	return Constants.MOBILITY_PROFILES[name]
end

function Knowledge.Save(name)
	return Constants.SAVE_PROFILES[name]
end

function Knowledge.IsControl(name)
	return Knowledge.Row(name).control ~= nil or Constants.CONTROL_ABILITIES[name] == true or Knowledge.learnedControl[name] == true
end

function Knowledge.IsManualOnly(name)
	return Knowledge.Row(name).followUp == true or Constants.MANUAL_ABILITIES[name] == true
end

function Knowledge.EffectProfile(name)
	local profile = Constants.EFFECT_PROFILES[name]
	if profile then
		return profile
	end
	if not Knowledge.IsControl(name) or Abilities.IsItemName(name) then
		return nil
	end
	if Constants.HEX_ABILITIES[name] then
		return { kind = "hex", durationKeys = { "duration" }, disable = true }
	end
	local keys = {}
	for _, key in ipairs(Knowledge.Row(name).control or Knowledge.EMPTY) do
		keys[#keys + 1] = key
	end
	keys[#keys + 1] = "duration"
	keys[#keys + 1] = "stun_duration"
	return { kind = "stun", durationKeys = keys, still = true, disable = true }
end

function Knowledge.IsDamage(name)
	if Constants.DAMAGE_FORMULAS[name] then
		return true
	end
	local row = Knowledge.Row(name)
	return row.damage ~= nil and row.damageType ~= nil
end

function Knowledge.IsOffensive(name)
	return Knowledge.IsDamage(name) or Knowledge.IsControl(name)
end

function Knowledge.IsUltimate(name)
	return Knowledge.Row(name).ultimate == true
end

function Knowledge.PiercesImmunity(name)
	return Knowledge.Row(name).piercesImmunity == true
end

function Knowledge.CatalogValue(name, key, level)
	local entry = (AbilityCatalog.Upgrades[name] or Knowledge.EMPTY)[key]
	if not entry then
		return 0, nil
	end
	local base = entry.base or Knowledge.EMPTY
	if #base == 0 then
		return 0, entry
	end
	return base[math.max(1, math.min(level, #base))], entry
end

function Knowledge.HasScepter(me)
	local okItem, item = pcall(NPC.GetItem, me, Constants.SCEPTER_ITEM, true)
	if okItem and item then
		return true
	end
	return NPC.HasAnyModifier(me, Constants.SCEPTER_MODIFIERS) == true
end

function Knowledge.OwnsUpgrade(me, upgrade)
	if upgrade == "scepter" then
		return Knowledge.HasScepter(me)
	end
	if upgrade == "shard" then
		return NPC.HasShard(me) == true
	end
	local talent = NPC.GetAbility(me, upgrade)
	return talent ~= nil and Abilities.Level(talent) > 0
end

function Knowledge.UpgradedSpecial(me, ability, key)
	local value = Abilities.Special(ability, key)
	local base, entry = Knowledge.CatalogValue(Abilities.Name(ability), key, Abilities.Level(ability))
	if not entry or not entry.upgrade then
		return value
	end
	if Knowledge.OwnsUpgrade(me, entry.upgrade) then
		return math.max(value, base + entry.bonus)
	end
	return base
end

function Knowledge.SpecialOrCatalog(ability, name, key)
	if ability then
		local value = Abilities.Special(ability, key)
		if value > 0 then
			return value
		end
	end
	return (Knowledge.CatalogValue(name, key, ability and Abilities.Level(ability) or 1))
end

function Knowledge.CataclysmAvailable(me, ability)
	if Knowledge.cataclysmBlocked or Abilities.Name(ability) ~= "invoker_sun_strike" then
		return false
	end
	return Knowledge.UpgradedSpecial(me, ability, "cataclysm_count") > 0
end

function Knowledge.Radius(ability)
	return Abilities.FirstSpecial(ability, Knowledge.Row(Abilities.Name(ability)).radius)
end

function Knowledge.CuriosityStacks(me)
	local okModifiers, modifiers = pcall(NPC.GetModifiers, me)
	if not okModifiers or type(modifiers) ~= "table" then
		return 0
	end
	for _, modifier in ipairs(modifiers) do
		local okName, modifierName = pcall(Modifier.GetName, modifier)
		if okName and type(modifierName) == "string" and string.find(modifierName, "curiosity", 1, true) then
			local okStacks, stacks = pcall(Modifier.GetStackCount, modifier)
			if okStacks and type(stacks) == "number" then
				return stacks
			end
		end
	end
	return 0
end

function Knowledge.Curiosity(me)
	local curiosity = NPC.GetAbility(me, "rubick_curiosity")
	local areaBonus = curiosity and Abilities.Special(curiosity, "current_aoe_bonus") or 0
	if areaBonus <= 0 then
		local stacks = Knowledge.CuriosityStacks(me)
		if stacks > 0 then
			areaBonus = stacks * Knowledge.SpecialOrCatalog(curiosity, "rubick_curiosity", "curiosity_aoe_bonus")
		end
	end
	return areaBonus
end

function Knowledge.AreaBonus(me)
	local itemBonus = 0
	for _, item in pairs(Inventory.byName) do
		itemBonus = math.max(itemBonus, Abilities.Special(item, Constants.AREA_BONUS_KEY))
	end
	local engineBonus = Units.Property(me, Constants.AOE_CONSTANT_PROPERTY, true) + Units.Property(me, Constants.AOE_STACKING_PROPERTY, false)
	return math.max(engineBonus, (Knowledge.Curiosity(me)) + itemBonus)
end

function Knowledge.EffectiveRadius(me, ability)
	local radius = Knowledge.Radius(ability)
	if radius > 0 and Knowledge.Row(Abilities.Name(ability)).radiusBonus then
		radius = (radius + Knowledge.AreaBonus(me)) * (1 + Units.Property(me, Constants.AOE_PERCENT_PROPERTY, false) / 100)
	end
	return radius
end

function Knowledge.Width(ability)
	return Abilities.FirstSpecial(ability, Knowledge.Row(Abilities.Name(ability)).width)
end

function Knowledge.Length(ability)
	return Abilities.FirstSpecial(ability, Knowledge.Row(Abilities.Name(ability)).length)
end

function Knowledge.Delay(ability)
	return Abilities.FirstSpecial(ability, Knowledge.Row(Abilities.Name(ability)).delay)
end

function Knowledge.Speed(ability)
	return Abilities.FirstSpecial(ability, Knowledge.Row(Abilities.Name(ability)).speed)
end

Knowledge.DAMAGE_TYPES = { magical = Constants.DAMAGE_MAGICAL, pure = Constants.DAMAGE_PURE, physical = Constants.DAMAGE_PHYSICAL }

function Knowledge.DamageType(ability)
	local ok, damageType = pcall(Ability.GetDamageType, ability)
	if ok and (damageType == Constants.DAMAGE_MAGICAL or damageType == Constants.DAMAGE_PURE or damageType == Constants.DAMAGE_PHYSICAL) then
		return damageType
	end
	return Knowledge.DAMAGE_TYPES[Knowledge.Row(Abilities.Name(ability)).damageType]
end

function Knowledge.FormulaDamage(ability, formula, victim, caster)
	local per = Abilities.Special(ability, formula.perKey)
	local base = formula.baseKey and Abilities.Special(ability, formula.baseKey) or 0
	if formula.kind == "missingMana" then
		return per * math.max(0, NPC.GetMaxMana(victim) - NPC.GetMana(victim))
	end
	if formula.kind == "missingHealth" then
		return per * math.max(0, Entity.GetMaxHealth(victim) - Entity.GetHealth(victim))
	end
	if formula.kind == "currentHealthFraction" then
		return per * Entity.GetHealth(victim)
	end
	if formula.kind == "casterIntellect" then
		return base + per * (caster and Hero.GetIntellectTotal(caster) or 0)
	end
	return base + per / 100 * (caster and Hero.GetStrengthTotal(caster) or 0)
end

function Knowledge.RawDamage(ability, victim, caster)
	local name = Abilities.Name(ability)
	local formula = Constants.DAMAGE_FORMULAS[name]
	if formula then
		return Knowledge.FormulaDamage(ability, formula, victim, caster)
	end
	local damage = 0
	for _, key in ipairs(Knowledge.Row(name).damage or {}) do
		local value
		if key == "AbilityDamage" then
			local ok, staticDamage = pcall(Ability.GetDamage, ability)
			value = ok and type(staticDamage) == "number" and staticDamage or 0
		else
			value = Abilities.Special(ability, key)
		end
		damage = math.max(damage, value)
	end
	return damage
end

function Knowledge.BaseScore(ability)
	local name = Abilities.Name(ability)
	local score = 0
	if Constants.TOP_TIER_ABILITIES[name] then
		score = score + 100
	end
	if Knowledge.IsUltimate(name) then
		score = score + 40
	end
	if Knowledge.IsControl(name) then
		score = score + 35
	end
	if Knowledge.Mobility(name) or Knowledge.Save(name) then
		score = score + 40
	end
	if Knowledge.Row(name).radius then
		score = score + 10
	end
	local damage = 0
	for _, key in ipairs(Knowledge.Row(name).damage or {}) do
		if key ~= "AbilityDamage" then
			damage = math.max(damage, Abilities.Special(ability, key))
		end
	end
	return score + math.min(30, damage / 20)
end

function Knowledge.Learn(modifier)
	local okDebuff, debuff = pcall(Modifier.IsDebuff, modifier)
	if not okDebuff or not debuff then
		return
	end
	local okAbility, ability = pcall(Modifier.GetAbility, modifier)
	if not okAbility or not ability then
		return
	end
	local name = Abilities.Name(ability)
	if name == "" or Knowledge.learnedControl[name] then
		return
	end
	local okState, enabled = pcall(Modifier.GetState, modifier)
	local mask = okState and IntegerOrNil(enabled) or nil
	if not mask then
		return
	end
	for _, stateName in ipairs(Constants.CONTROL_STATES) do
		local state = Constants.MODIFIER_STATE[stateName]
		if state and (mask >> state) & 1 == 1 then
			Knowledge.learnedControl[name] = true
			return
		end
	end
end


function CastTracker.Reset()
	CastTracker.lastCasts = {}
	CastTracker.chargeCounts = {}
	CastTracker.castNames = {}
	CastTracker.toggleStates = {}
	CastTracker.inPhase = {}
	CastTracker.phaseEnds = {}
	CastTracker.cooldownUses = {}
end

function CastTracker.Record(heroIndex, ability, castTime)
	local name = Abilities.Name(ability)
	local names = CastTracker.castNames[heroIndex]
	if not names then
		names = {}
		CastTracker.castNames[heroIndex] = names
	end
	names[name] = true
	local current = CastTracker.lastCasts[heroIndex]
	if current and castTime <= current.castTime + 0.05 then
		return
	end
	CastTracker.lastCasts[heroIndex] = { name = name, ability = ability, castTime = castTime }
end

function CastTracker.ObserveModifier(unit, modifier)
	local okName, modifierName = pcall(Modifier.GetName, modifier)
	local abilityName = okName and Constants.MODIFIER_CAST_MARKS[modifierName]
	local me = abilityName and Session.LocalRubick()
	if not me or not unit or Entity.IsSameTeam(unit, me) or not NPC.IsHero(unit) or NPC.IsIllusion(unit) then
		return
	end
	local ability = NPC.GetAbility(unit, abilityName)
	if not ability then
		return
	end
	local okCreated, created = pcall(Modifier.GetCreationTime, modifier)
	CastTracker.Record(Entity.GetIndex(unit), ability, okCreated and type(created) == "number" and created or GameRules.GetGameTime())
end

function CastTracker.ObservePhase(ability, abilityIndex, now)
	if Abilities.IsInPhase(ability) then
		CastTracker.inPhase[abilityIndex] = true
	elseif CastTracker.inPhase[abilityIndex] then
		CastTracker.inPhase[abilityIndex] = nil
		CastTracker.phaseEnds[abilityIndex] = now
	end
end

function CastTracker.UseTime(abilityIndex, cooldownStart)
	local known = CastTracker.cooldownUses[abilityIndex]
	if known and math.abs(known.cooldownStart - cooldownStart) <= Constants.CAST_TIME_TOLERANCE then
		return known.castTime
	end
	local castTime = cooldownStart
	local started = CastTracker.phaseEnds[abilityIndex]
	if started and cooldownStart >= started - Constants.CAST_TIME_TOLERANCE and cooldownStart - started <= Constants.DELAYED_COOLDOWN_WINDOW then
		castTime = math.min(started, cooldownStart)
		CastTracker.phaseEnds[abilityIndex] = nil
	end
	CastTracker.cooldownUses[abilityIndex] = { cooldownStart = cooldownStart, castTime = castTime }
	return castTime
end

function CastTracker.ObserveCasterModifiers(hero, heroIndex)
	for abilityName, modifierName in pairs(Constants.DELAYED_COOLDOWN_MODIFIERS) do
		local modifier = NPC.GetModifier(hero, modifierName)
		local ability = modifier and NPC.GetAbility(hero, abilityName)
		if ability then
			local ok, created = pcall(Modifier.GetCreationTime, modifier)
			if ok and type(created) == "number" then
				CastTracker.phaseEnds[Entity.GetIndex(ability)] = created
				CastTracker.Record(heroIndex, ability, created)
			end
		end
	end
end

function CastTracker.Observe(hero, now)
	local heroIndex = Entity.GetIndex(hero)
	CastTracker.ObserveCasterModifiers(hero, heroIndex)
	for slot = 0, Constants.MAX_ABILITY_SLOT do
		local ability = NPC.GetAbilityByIndex(hero, slot)
		if ability and Abilities.IsStealable(ability) then
			local abilityIndex = Entity.GetIndex(ability)
			CastTracker.ObservePhase(ability, abilityIndex, now)
			local sinceUse = Abilities.SinceLastUse(ability)
			if sinceUse >= 0 then
				CastTracker.Record(heroIndex, ability, CastTracker.UseTime(abilityIndex, now - sinceUse))
			end
			local okCharges, charges = pcall(Ability.GetCurrentCharges, ability)
			if okCharges and type(charges) == "number" then
				local previousCharges = CastTracker.chargeCounts[abilityIndex]
				if previousCharges and charges < previousCharges then
					CastTracker.Record(heroIndex, ability, now)
				end
				CastTracker.chargeCounts[abilityIndex] = charges
			end
			if Abilities.HasBehavior(ability, Constants.BEHAVIOR_TOGGLE) then
				local okToggle, toggled = pcall(Ability.GetToggleState, ability)
				if okToggle and type(toggled) == "boolean" then
					local previousToggle = CastTracker.toggleStates[abilityIndex]
					if previousToggle ~= nil and previousToggle ~= toggled then
						CastTracker.Record(heroIndex, ability, now)
					end
					CastTracker.toggleStates[abilityIndex] = toggled
				end
			end
		end
	end
end

function CastTracker.LastCastName(hero)
	local record = CastTracker.lastCasts[Entity.GetIndex(hero)]
	return record and record.name or nil
end

function CastTracker.WasCast(hero, name)
	local names = CastTracker.castNames[Entity.GetIndex(hero)]
	return names ~= nil and names[name] == true
end

function CastTracker.PhaseAbility(hero)
	for slot = 0, Constants.MAX_ABILITY_SLOT do
		local ability = NPC.GetAbilityByIndex(hero, slot)
		if ability and Abilities.IsInPhase(ability) and Abilities.IsStealable(ability) then
			return ability
		end
	end
	return nil
end

function CooldownMemory.Reset()
	CooldownMemory.byHero = {}
end

function CooldownMemory.Observe(me, now)
	for _, hero in pairs(Heroes.GetAll()) do
		if not Entity.IsSameTeam(hero, me) and not NPC.IsIllusion(hero) and not Entity.IsDormant(hero) then
			local heroIndex = Entity.GetIndex(hero)
			local memory = CooldownMemory.byHero[heroIndex]
			if not memory then
				memory = {}
				CooldownMemory.byHero[heroIndex] = memory
			end
			for slot = 0, Constants.MAX_ABILITY_SLOT do
				local ability = NPC.GetAbilityByIndex(hero, slot)
				if ability and Abilities.Level(ability) > 0 and Abilities.IsStealable(ability) then
					memory[Abilities.Name(ability)] = now + Abilities.Cooldown(ability)
				end
			end
		end
	end
end

function CooldownMemory.Remaining(hero, name, now)
	local memory = CooldownMemory.byHero[Entity.GetIndex(hero)]
	local readyAt = memory and memory[name]
	if not readyAt then
		return nil
	end
	return math.max(0, readyAt - now)
end

function StealPriority.Rebuild()
	local rankOf = {}
	for index, name in ipairs(StealPriority.order) do
		rankOf[name] = index
	end
	StealPriority.rankOf = rankOf
end

function StealPriority.Reset()
	StealPriority.order = {}
	StealPriority.rankOf = {}
	StealPriority.scores = {}
	StealPriority.baseScores = {}
	StealPriority.seededUnits = {}
end

function StealPriority.Clear()
	StealPriority.order = {}
	StealPriority.rankOf = {}
end

function StealPriority.Rank(name)
	return StealPriority.rankOf[name]
end

function StealPriority.Insert(name, score)
	if StealPriority.rankOf[name] then
		return
	end
	StealPriority.scores[name] = score
	local position = #StealPriority.order + 1
	for index, existing in ipairs(StealPriority.order) do
		if (StealPriority.scores[existing] or 0) < score then
			position = index
			break
		end
	end
	table.insert(StealPriority.order, position, name)
	StealPriority.Rebuild()
end

function StealPriority.SeedHero(hero)
	local unitName = NPC.GetUnitName(hero)
	if unitName == Constants.HERO_NAME or StealPriority.seededUnits[unitName] then
		return false
	end
	local found = false
	local picks = {}
	for slot = 0, Constants.MAX_ABILITY_SLOT do
		local ability = NPC.GetAbilityByIndex(hero, slot)
		if ability and Abilities.IsStealable(ability) then
			found = true
			local name = Abilities.Name(ability)
			local base = Knowledge.BaseScore(ability)
			StealPriority.baseScores[name] = base
			local score = base + QueueLearning.Bias(name)
			if score >= Constants.BASE_QUEUE_THRESHOLD then
				picks[#picks + 1] = { name = name, score = score }
			end
		end
	end
	if not found then
		return false
	end
	StealPriority.seededUnits[unitName] = true
	table.sort(picks, function(first, second)
		return first.score > second.score
	end)
	for _, pick in ipairs(picks) do
		StealPriority.Insert(pick.name, pick.score)
	end
	return true
end

function StealPriority.Seed(me)
	local changed = false
	for _, hero in pairs(Heroes.GetAll()) do
		if not Entity.IsSameTeam(hero, me) and not NPC.IsIllusion(hero) and StealPriority.SeedHero(hero) then
			changed = true
		end
	end
	return changed
end

function StealPriority.Remove(name)
	local index = StealPriority.rankOf[name]
	if index then
		table.remove(StealPriority.order, index)
		StealPriority.Rebuild()
	end
end

function StealPriority.Toggle(name)
	if StealPriority.rankOf[name] then
		StealPriority.Remove(name)
		return
	end
	StealPriority.order[#StealPriority.order + 1] = name
	StealPriority.Rebuild()
end

function StealPriority.MoveBefore(name, targetIndex)
	local fromIndex = StealPriority.rankOf[name]
	if not fromIndex then
		return
	end
	table.remove(StealPriority.order, fromIndex)
	if targetIndex > fromIndex then
		targetIndex = targetIndex - 1
	end
	targetIndex = math.max(1, math.min(targetIndex, #StealPriority.order + 1))
	table.insert(StealPriority.order, targetIndex, name)
	StealPriority.Rebuild()
end

function StealPriority.Promote(name)
	if not StealPriority.rankOf[name] then
		table.insert(StealPriority.order, 1, name)
		StealPriority.Rebuild()
		return
	end
	StealPriority.MoveBefore(name, 1)
end

function StealLocks.Load()
	StealLocks.names = {}
	for name in string.gmatch(Config.ReadString(Constants.CONFIG_NAME, "locked", ""), "[^,]+") do
		StealLocks.names[name] = true
	end
end

function StealLocks.Save()
	local names = {}
	for name in pairs(StealLocks.names) do
		names[#names + 1] = name
	end
	table.sort(names)
	Config.WriteString(Constants.CONFIG_NAME, "locked", table.concat(names, ","))
end

function StealLocks.IsLocked(name)
	return StealLocks.names[name] == true
end

function StealLocks.Toggle(name)
	StealLocks.names[name] = not StealLocks.names[name] or nil
	StealLocks.Save()
end

function StealLocks.Clear()
	StealLocks.names = {}
	StealLocks.Save()
end

function QueueLearning.Load()
	QueueLearning.bias = {}
	for name, value in string.gmatch(Config.ReadString(Constants.CONFIG_NAME, "queue_bias", ""), "([^,:]+):([^,]+)") do
		local number = tonumber(value)
		if number then
			QueueLearning.bias[name] = number
		end
	end
end

function QueueLearning.Save()
	local parts = {}
	for name, value in pairs(QueueLearning.bias) do
		parts[#parts + 1] = string.format("%s:%g", name, value)
	end
	table.sort(parts)
	Config.WriteString(Constants.CONFIG_NAME, "queue_bias", table.concat(parts, ","))
end

function QueueLearning.Reset()
	QueueLearning.bias = {}
	QueueLearning.Save()
end

function QueueLearning.Bias(name)
	if not Settings.queueLearning:Get() then
		return 0
	end
	return QueueLearning.bias[name] or 0
end

function QueueLearning.Set(name, value)
	value = math.max(-Constants.QUEUE_BIAS_LIMIT, math.min(Constants.QUEUE_BIAS_LIMIT, value))
	QueueLearning.bias[name] = math.abs(value) >= 0.5 and math.floor(value * 10 + 0.5) / 10 or nil
	QueueLearning.Save()
end

function QueueLearning.Score(name)
	return (StealPriority.baseScores[name] or 0) + QueueLearning.Bias(name)
end

function QueueLearning.Applies(name)
	return Settings.queueLearning:Get() and StealPriority.baseScores[name] ~= nil
end

function QueueLearning.OnAdd(name)
	if QueueLearning.Applies(name) and QueueLearning.Score(name) < Constants.BASE_QUEUE_THRESHOLD then
		QueueLearning.Set(name, Constants.BASE_QUEUE_THRESHOLD - StealPriority.baseScores[name] + 1)
	end
end

function QueueLearning.OnRemove(name)
	if QueueLearning.Applies(name) and QueueLearning.Score(name) >= Constants.BASE_QUEUE_THRESHOLD then
		QueueLearning.Set(name, Constants.BASE_QUEUE_THRESHOLD - StealPriority.baseScores[name] - 1)
	end
end

function QueueLearning.OnMove(name)
	local index = StealPriority.Rank(name)
	if not index or not QueueLearning.Applies(name) then
		return
	end
	local above = StealPriority.order[index - 1]
	local below = StealPriority.order[index + 1]
	local upperBound = above and QueueLearning.Score(above) or math.huge
	local lowerBound = below and QueueLearning.Score(below) or -math.huge
	local score = QueueLearning.Score(name)
	if score < upperBound and score > lowerBound then
		return
	end
	local target
	if above and below then
		target = (upperBound + lowerBound) / 2
	elseif below then
		target = lowerBound + Constants.QUEUE_MOVE_STEP
	elseif above then
		target = upperBound - Constants.QUEUE_MOVE_STEP
	else
		return
	end
	QueueLearning.Set(name, math.max(target, Constants.BASE_QUEUE_THRESHOLD) - StealPriority.baseScores[name])
end


function StolenLedger.Reset()
	StolenLedger.learnedCapacity = nil
	StolenLedger.emptyHeroes = {}
	StolenLedger.acquired = {}
	StolenLedger.savedCooldownEnd = {}
	StolenLedger.lastCooldownEnd = {}
	StolenLedger.lastRefresh = {}
	StolenLedger.lastCastAt = {}
	StolenLedger.pending = {}
	StolenLedger.unknownSteal = nil
	StolenLedger.initialized = false
	StolenLedger.predictedDrop = nil
	StolenLedger.entries = {}
	StolenLedger.capacity = 1
	StolenLedger.slotSpells = {}
end

function StolenLedger.Capacity(me)
	local signal = Knowledge.HasScepter(me)
	local learned = StolenLedger.learnedCapacity
	if learned and learned.signal == signal then
		return learned.capacity
	end
	return signal and 2 or 1
end

function StolenLedger.Learn(me)
	local signal = Knowledge.HasScepter(me)
	local learned = StolenLedger.learnedCapacity
	if learned and learned.signal == signal then
		return
	end
	StolenLedger.learnedCapacity = { signal = signal, capacity = 1 }
	if signal then
		print("Stolen slots: 1 while the scepter check says 2")
	end
end

function StolenLedger.ReadHeld(me)
	local held = {}
	local slotSpells = {}
	for slot = 0, Constants.MAX_ABILITY_SLOT do
		local ability = NPC.GetAbilityByIndex(me, slot)
		if ability then
			local okStolen, stolen = pcall(Ability.IsStolen, ability)
			local name = Abilities.Name(ability)
			if okStolen and stolen and not Abilities.IsHidden(ability) and not Constants.STOLEN_SLOT_PLACEHOLDERS[name] then
				local spellName = name
				local spell = ability
				if Knowledge.Row(name).followUp then
					spellName = StolenLedger.slotSpells[slot]
					spell = spellName and NPC.GetAbility(me, spellName)
				end
				if spell then
					held[#held + 1] = { ability = spell, name = spellName, slot = slot, cooldown = Abilities.Cooldown(spell) }
					slotSpells[slot] = spellName
				end
			end
		end
	end
	StolenLedger.slotSpells = slotSpells
	return held
end

function StolenLedger.DropOrder(held)
	table.sort(held, function(first, second)
		return first.slot > second.slot
	end)
	return held
end

function StolenLedger.Signature(entries)
	local names = {}
	for _, entry in ipairs(entries) do
		names[#names + 1] = entry.name
	end
	table.sort(names)
	return table.concat(names, ",")
end

function StolenLedger.CheckRefreshSlot(now)
	local check = StolenLedger.slotCheck
	if not check or now < check.checkTime then
		return
	end
	StolenLedger.slotCheck = nil
	local entries = StolenLedger.entries
	if not StolenLedger.refreshKeepsSlot and #entries >= 2 and entries[1].name == check.name and StolenLedger.Signature(entries) == check.signature then
		StolenLedger.refreshKeepsSlot = true
		print("Spell Steal refresh keeps the slot: protect refresh off")
	end
end

function StolenLedger.RegisterSteal(me, target, now, knownName, unknown)
	local expectedName = not unknown and (knownName or CastTracker.LastCastName(target)) or nil
	local myPosition, targetPosition = Units.Position(me), Units.Position(target)
	if not expectedName then
		StolenLedger.unknownSteal = { hero = target, heroIndex = Entity.GetIndex(target), issuedAt = now }
		return
	end
	if not myPosition or not targetPosition then
		return
	end
	local previousRefresh = StolenLedger.lastRefresh[expectedName]
	if StolenLedger.acquired[expectedName] then
		StolenLedger.lastRefresh[expectedName] = now
	end
	StolenLedger.pending[#StolenLedger.pending + 1] = { expectedName = expectedName, issuedAt = now, distance = myPosition:Distance2D(targetPosition), previousRefresh = previousRefresh }
end

function StolenLedger.CancelCast(cast)
	if cast.abilityName ~= "rubick_spell_steal" then
		return
	end
	for index = #StolenLedger.pending, 1, -1 do
		local pending = StolenLedger.pending[index]
		if pending.issuedAt == cast.issuedAt and not pending.castTime then
			StolenLedger.lastRefresh[pending.expectedName] = pending.previousRefresh
			table.remove(StolenLedger.pending, index)
		end
	end
	local unknown = StolenLedger.unknownSteal
	if unknown and unknown.issuedAt == cast.issuedAt then
		StolenLedger.unknownSteal = nil
	end
end

function StolenLedger.ProcessPending(me, now)
	local steal = NPC.GetAbility(me, "rubick_spell_steal")
	local sinceUse = steal and Abilities.SinceLastUse(steal) or -1
	local castTime = sinceUse >= 0 and now - sinceUse or nil
	for index = #StolenLedger.pending, 1, -1 do
		local pending = StolenLedger.pending[index]
		if not pending.castTime then
			if castTime and castTime >= pending.issuedAt - Constants.STEAL_LANDING_PADDING then
				pending.castTime = castTime
				pending.landTime = castTime + pending.distance / Constants.SPELL_STEAL_PROJECTILE_SPEED + Constants.STEAL_LANDING_PADDING
			elseif now - pending.issuedAt > Constants.STEAL_CONFIRM_TIMEOUT then
				table.remove(StolenLedger.pending, index)
			end
		elseif now >= pending.landTime then
			local acquiredTime = StolenLedger.acquired[pending.expectedName]
			if acquiredTime and acquiredTime < pending.castTime then
				StolenLedger.acquired[pending.expectedName] = pending.landTime
				StolenLedger.slotCheck = { name = pending.expectedName, checkTime = now + Constants.SLOT_CHECK_DELAY, signature = StolenLedger.Signature(StolenLedger.entries) }
			end
			table.remove(StolenLedger.pending, index)
		end
	end
end

function StolenLedger.Sync(me, now)
	local held = StolenLedger.ReadHeld(me)
	local present = {}
	local appeared = 0
	local appearedName
	for _, entry in ipairs(held) do
		present[entry.name] = true
		if not StolenLedger.acquired[entry.name] then
			if StolenLedger.initialized then
				StolenLedger.acquired[entry.name] = now
				appeared = appeared + 1
				appearedName = entry.name
			else
				StolenLedger.acquired[entry.name] = now - entry.slot * 0.001
			end
		end
	end
	local dropped = {}
	for name in pairs(StolenLedger.acquired) do
		if not present[name] then
			dropped[#dropped + 1] = name
		end
	end
	for _, name in ipairs(dropped) do
		StolenLedger.acquired[name] = nil
		StolenLedger.savedCooldownEnd[name] = StolenLedger.lastCooldownEnd[name]
	end
	if appeared == 1 and #dropped == 1 and StolenLedger.predictedDrop and dropped[1] ~= StolenLedger.predictedDrop then
		print(string.format("Steal drop mismatch expected %s got %s", StolenLedger.predictedDrop, dropped[1]))
	end
	if StolenLedger.initialized and appeared == 1 and #dropped == 1 and #held == 1 then
		StolenLedger.Learn(me)
	end
	StolenLedger.initialized = true
	StolenLedger.LearnUnknown(me, appeared == 1 and appearedName or nil, now)
	StolenLedger.ProcessPending(me, now)
	local lastCooldownEnd = {}
	for _, entry in ipairs(held) do
		entry.acquiredTime = StolenLedger.acquired[entry.name]
		lastCooldownEnd[entry.name] = now + entry.cooldown
	end
	StolenLedger.lastCooldownEnd = lastCooldownEnd
	StolenLedger.capacity = StolenLedger.Capacity(me)
	StolenLedger.entries = StolenLedger.DropOrder(held)
	StolenLedger.predictedDrop = #held >= StolenLedger.capacity and held[1].name or nil
	StolenLedger.CheckRefreshSlot(now)
	return StolenLedger.entries
end

function StolenLedger.StealCastSince(me, time, now)
	local steal = NPC.GetAbility(me, "rubick_spell_steal")
	local sinceUse = steal and Abilities.SinceLastUse(steal) or -1
	return sinceUse >= 0 and now - sinceUse >= time - Constants.STEAL_LANDING_PADDING
end

function StolenLedger.LearnUnknown(me, appearedName, now)
	local unknown = StolenLedger.unknownSteal
	if not unknown then
		return
	end
	if appearedName then
		CastTracker.lastCasts[unknown.heroIndex] = { name = appearedName, ability = NPC.GetAbility(unknown.hero, appearedName), castTime = unknown.issuedAt }
		StolenLedger.unknownSteal = nil
	elseif now - unknown.issuedAt > Constants.UNKNOWN_STEAL_WINDOW then
		if StolenLedger.StealCastSince(me, unknown.issuedAt, now) then
			StolenLedger.emptyHeroes[unknown.heroIndex] = now + Constants.EMPTY_STEAL_COOLDOWN
		end
		StolenLedger.unknownSteal = nil
	end
end

function StolenLedger.SavedCooldown(name, now)
	local savedEnd = StolenLedger.savedCooldownEnd[name]
	if not savedEnd then
		return 0
	end
	return math.max(0, savedEnd - now)
end

function StolenLedger.Remaining(me, entry, now)
	local dieTimes = {}
	local okModifiers, modifiers = pcall(NPC.GetModifiers, me)
	if okModifiers and type(modifiers) == "table" then
		for _, modifier in ipairs(modifiers) do
			local okName, modifierName = pcall(Modifier.GetName, modifier)
			if okName and modifierName == Constants.SPELL_STEAL_MODIFIER then
				dieTimes[#dieTimes + 1] = Modifier.GetDieTime(modifier)
			end
		end
	end
	if #dieTimes == 1 and #StolenLedger.entries == 1 then
		return dieTimes[1] - now
	end
	local steal = NPC.GetAbility(me, "rubick_spell_steal")
	local duration = steal and Abilities.Special(steal, "duration") or 0
	local acquiredTime = StolenLedger.acquired[entry.name] or entry.acquiredTime
	if duration <= 0 or not acquiredTime then
		return math.huge
	end
	return acquiredTime + duration - now
end

function StolenLedger.MarkCast(ability, now)
	StolenLedger.lastCastAt[Abilities.Name(ability)] = now
end

function Threat.RadiusOf(enemy)
	local radius = Units.AttackRange(enemy)
	for slot = 0, Constants.MAX_ABILITY_SLOT do
		local ability = NPC.GetAbilityByIndex(enemy, slot)
		if ability and Abilities.Level(ability) > 0 and not Abilities.IsHidden(ability) and Abilities.Cooldown(ability) <= 0 and not Abilities.HasBehavior(ability, Constants.BEHAVIOR_PASSIVE) then
			local name = Abilities.Name(ability)
			if Knowledge.IsOffensive(name) then
				local reach
				if Abilities.HasBehavior(ability, Constants.BEHAVIOR_NO_TARGET) and not Abilities.HasBehavior(ability, Constants.BEHAVIOR_POINT) then
					reach = Knowledge.Radius(ability)
				else
					local castRange = Abilities.CastRange(enemy, ability)
					if castRange > 0 and castRange < Constants.GLOBAL_RANGE then
						reach = castRange + Knowledge.Radius(ability)
					end
				end
				if reach and reach > radius then
					radius = math.min(reach, Constants.THREAT_RANGE_CAP)
				end
			end
		end
	end
	return radius
end

function Threat.Build(context)
	if context.threats then
		return context.threats
	end
	local threats = {}
	for _, enemy in ipairs(context.enemies) do
		local position = Units.Position(enemy)
		if position and not Units.IsHardDisabled(enemy) then
			threats[#threats + 1] = { position = position, radius = Threat.RadiusOf(enemy), index = Entity.GetIndex(enemy) }
		end
	end
	context.threats = threats
	return threats
end

function SafeLanding.Danger(point, threats, padding)
	local danger = 0
	for _, threat in ipairs(threats) do
		local depth = threat.radius + padding - point:Distance2D(threat.position)
		if depth > 0 then
			danger = danger + depth
		end
	end
	return danger
end

function SafeLanding.ThreatenedByOthers(context, point, target)
	if not Settings.safeLanding:Get() then
		return false
	end
	local targetIndex = Units.Index(target)
	local fightIndex = Combo.IsActive() and Units.Index(Combo.target) or nil
	local padding = Settings.safetyPadding:Get()
	for _, threat in ipairs(Threat.Build(context)) do
		if threat.index ~= targetIndex and threat.index ~= fightIndex and point:Distance2D(threat.position) < threat.radius + padding then
			return true
		end
	end
	return false
end

function SafeLanding.Order(candidates)
	table.sort(candidates, function(first, second)
		local firstSafe, secondSafe = first.danger <= 0, second.danger <= 0
		if firstSafe ~= secondSafe then
			return firstSafe
		end
		if first.ring ~= second.ring then
			return first.ring < second.ring
		end
		if not firstSafe then
			local firstDanger = math.floor(first.danger / Constants.LANDING_DANGER_STEP + 0.5)
			local secondDanger = math.floor(second.danger / Constants.LANDING_DANGER_STEP + 0.5)
			if firstDanger ~= secondDanger then
				return firstDanger < secondDanger
			end
		end
		if first.deviation ~= second.deviation then
			return first.deviation < second.deviation
		end
		return first.travel < second.travel
	end)
	return candidates
end

function SafeLanding.Valid(point, anchor)
	if not Geometry.IsTraversable(point) then
		return false
	end
	if math.abs(point.z - anchor.z) > Constants.LANDING_HEIGHT_TOLERANCE then
		return false
	end
	if type(GridNav) ~= "table" then
		return true
	end
	if type(GridNav.IsTraversableFromTo) == "function" then
		local ok, reachable = pcall(GridNav.IsTraversableFromTo, point, anchor, false)
		if ok and reachable == false then
			return false
		end
	end
	if type(GridNav.BuildPath) == "function" then
		local ok, path = pcall(GridNav.BuildPath, point, anchor, false)
		if ok and type(path) == "table" and #path > 1 then
			local length, previous = 0, point
			for _, node in ipairs(path) do
				length = length + previous:Distance2D(node)
				previous = node
			end
			if length > point:Distance2D(anchor) * Constants.PATH_DETOUR_FACTOR + Constants.PATH_DETOUR_EXTRA then
				return false
			end
		end
	end
	return true
end

function SafeLanding.Find(context, targetPosition, actionRange, reach, spareTarget)
	local origin = context.myPosition
	local anchor = Geometry.Ground(targetPosition.x, targetPosition.y, targetPosition.z)
	if not Settings.safeLanding:Get() then
		local straight = targetPosition:Extend2D(origin, math.max(actionRange - Constants.BLINK_CAST_MARGIN, 0))
		local landing = Geometry.Ground(straight.x, straight.y, straight.z)
		local travel = origin:Distance2D(landing)
		if travel <= reach and travel >= Constants.MIN_BLINK_DISTANCE and SafeLanding.Valid(landing, anchor) then
			return landing
		end
		return nil
	end
	local towardX, towardY, separation = Geometry.Direction(targetPosition, origin)
	local maxDeviation = math.rad(Settings.landingArc:Get())
	local threats = Threat.Build(context)
	local padding = Settings.safetyPadding:Get()
	local candidates = {}
	for ringIndex, factor in ipairs(Constants.LANDING_RING_FACTORS) do
		local distance = actionRange * factor - Constants.BLINK_CAST_MARGIN
		if distance > 0 then
			for direction = 0, Constants.LANDING_DIRECTIONS - 1 do
				local angle = direction / Constants.LANDING_DIRECTIONS * math.pi * 2
				local directionX, directionY = math.cos(angle), math.sin(angle)
				local deviation = 0
				if separation > 0 then
					deviation = math.acos(math.max(-1, math.min(1, directionX * towardX + directionY * towardY)))
				end
				if deviation <= maxDeviation + 1e-6 then
					local point = Geometry.Ground(targetPosition.x + directionX * distance, targetPosition.y + directionY * distance, targetPosition.z)
					local travel = origin:Distance2D(point)
					if travel <= reach and travel >= Constants.MIN_BLINK_DISTANCE and Geometry.IsTraversable(point) and not (spareTarget and SafeLanding.ThreatenedByOthers(context, point, spareTarget)) then
						candidates[#candidates + 1] = { point = point, ring = ringIndex, travel = travel, deviation = deviation, danger = SafeLanding.Danger(point, threats, padding) }
					end
				end
			end
		end
	end
	local ordered = SafeLanding.Order(candidates)
	for index = 1, math.min(#ordered, Constants.LANDING_VALIDATION_LIMIT) do
		if SafeLanding.Valid(ordered[index].point, anchor) then
			return ordered[index].point
		end
	end
	return nil
end

function Mobility.ItemReach(me, item, entry)
	for _, key in ipairs(entry.rangeKeys or {}) do
		local value = Abilities.Special(item, key)
		if value > 0 then
			if entry.kind == "blink" then
				return value + Units.CastRangeBonus(me) - Constants.BLINK_REACH_MARGIN
			end
			return value
		end
	end
	return entry.fallbackRange or 0
end

function Mobility.StolenReach(me, ability, profile)
	if profile.rangeKeys then
		local value = Abilities.FirstSpecial(ability, profile.rangeKeys)
		if value > 0 then
			return value
		end
	end
	return Abilities.CastRange(me, ability)
end

function Mobility.Available(ability, now, ignoreCooldown)
	if ignoreCooldown then
		return Abilities.IsItemName(Abilities.Name(ability)) or Abilities.Level(ability) > 0
	end
	return Orders.IsReady(ability, now)
end

function Mobility.Allows(purpose)
	if purpose == nil or not Settings.blinkListedOnly:Get() then
		return true
	end
	if purpose == Constants.BLINK_PURPOSE_STEAL then
		return Settings.blinkForSteal:Get()
	end
	if purpose == Constants.BLINK_PURPOSE_KILL then
		return Settings.blinkForKill:Get()
	end
	if Constants.BLINK_SPELL_BY_ID[purpose] then
		return Settings.blinkSpells:Get(purpose)
	end
	return Settings.blinkForOtherStolen:Get()
end

function Mobility.Options(context, ignoreCooldown, purpose)
	local options = {}
	if not Mobility.Allows(purpose) then
		return options
	end
	local spareLocked = Settings.approachSpareLocked:Get()
	for _, id in ipairs(Settings.approachItems:ListEnabled()) do
		local entry = Constants.APPROACH_BY_ID[id]
		if entry and entry.kind == "stolen" then
			for _, held in ipairs(StolenLedger.entries) do
				local profile = Knowledge.Mobility(held.name)
				if profile and Mobility.Available(held.ability, context.now, ignoreCooldown) and not (spareLocked and StealLocks.IsLocked(held.name)) then
					local kind = profile.kind == "pointBlink" and "blink" or profile.kind
					options[#options + 1] = { ability = held.ability, kind = kind, reach = Mobility.StolenReach(context.me, held.ability, profile) }
				end
			end
		elseif entry then
			local item = Inventory.Get(id)
			if item and Mobility.Available(item, context.now, ignoreCooldown) then
				options[#options + 1] = { ability = item, kind = entry.kind, reach = Mobility.ItemReach(context.me, item, entry) }
			end
		end
	end
	return options
end

function Mobility.BlinkReach(context, ignoreCooldown, purpose)
	local reach = 0
	for _, option in ipairs(Mobility.Options(context, ignoreCooldown, purpose)) do
		if option.kind == "blink" then
			reach = math.max(reach, option.reach)
		end
	end
	return reach
end

function Mobility.ReadyBlink(context, purpose)
	for _, option in ipairs(Mobility.Options(context, false, purpose)) do
		if option.kind == "blink" then
			return option.ability, option.reach
		end
	end
	return nil, 0
end

function Approach.Walk(context, targetPosition, actionRange)
	for _, id in ipairs(Settings.approachItems:ListEnabled()) do
		local entry = Constants.APPROACH_BY_ID[id]
		if entry and entry.kind == "speed" then
			local item = Inventory.Get(id)
			if item and Orders.CanCast(item, context.now) then
				return Orders.CastNoTarget(item, context.now)
			end
		end
	end
	return Orders.MoveTo(context.me, targetPosition:Extend2D(context.myPosition, actionRange * Constants.APPROACH_WALK_FACTOR), context.now)
end

function Mobility.Note(ability, purpose)
	print(Abilities.Name(ability) .. " for " .. (purpose or Constants.BLINK_PURPOSE_COMBO))
end

function Mobility.Jump(context, ability, landing, purpose)
	Orders.CastPosition(ability, landing, context.now)
	Mobility.pendingJump = { position = landing, origin = context.myPosition, expireTime = context.now + Constants.JUMP_SETTLE_TIME + OrderGate.Latency() }
	Mobility.Note(ability, purpose)
	return true
end

function Mobility.SettledPosition(position, now)
	local jump = Mobility.pendingJump
	if not jump or not position then
		return position
	end
	if now > jump.expireTime or position:Distance2D(jump.origin) > Constants.JUMP_MOVED_DISTANCE then
		Mobility.pendingJump = nil
		return position
	end
	return Vector(jump.position.x, jump.position.y, jump.position.z)
end

function Approach.LeadPosition(context, target, ability)
	return Units.PredictPosition(target, Abilities.CastPoint(ability) + OrderGate.Latency() + Constants.BLINK_LEAD_TIME) or Units.Position(target)
end

function Approach.MaxDistance(context, actionRange, extra)
	return actionRange + Mobility.BlinkReach(context) + extra
end

function Approach.UseMobility(context, target, targetPosition, actionRange, gap, safeOnly, purpose)
	local spareTarget = safeOnly and target or nil
	for _, option in ipairs(Mobility.Options(context, false, purpose)) do
		if OrderGate.CanCast(option.ability, context.now) then
			if option.kind == "blink" then
				local landing = SafeLanding.Find(context, Approach.LeadPosition(context, target, option.ability), actionRange, option.reach, spareTarget)
				if landing then
					return Mobility.Jump(context, option.ability, landing, purpose)
				end
			elseif (option.kind == "selfTarget" or option.kind == "forwardJump" or option.kind == "forwardLeap") and gap <= option.reach and gap >= option.reach * 0.5 and not (spareTarget and SafeLanding.ThreatenedByOthers(context, context.myPosition:Extend2D(targetPosition, option.reach), spareTarget)) then
				if NPC.GetTimeToFacePosition(context.me, targetPosition) > Constants.FACING_TOLERANCE then
					return Orders.MoveTo(context.me, targetPosition, context.now)
				end
				if option.kind == "selfTarget" then
					Orders.CastTarget(option.ability, context.me, context.now)
				else
					Orders.CastNoTarget(option.ability, context.now)
				end
				Mobility.Note(option.ability, purpose)
				return true
			end
		end
	end
	return false
end

function Approach.Reach(context, target, actionRange, options)
	local targetPosition = Units.Position(target)
	if not targetPosition then
		return false
	end
	local gap = context.myPosition:Distance2D(targetPosition) - actionRange
	if gap <= 0 then
		return false
	end
	local extra = options.extra or 0
	local allowMobility = options.allowMobility ~= false
	local safeOnly = options.safeOnly == true
	local walkBlocked = safeOnly and SafeLanding.ThreatenedByOthers(context, targetPosition:Extend2D(context.myPosition, actionRange * Constants.APPROACH_WALK_FACTOR), target)
	if gap <= math.min(extra, Constants.SHORT_WALK_GAP) then
		return not walkBlocked and Approach.Walk(context, targetPosition, actionRange)
	end
	local landingMargin = options.landingMargin or 0
	if allowMobility and Approach.UseMobility(context, target, targetPosition, actionRange - landingMargin, gap + landingMargin, safeOnly, options.purpose) then
		return true
	end
	if extra > 0 and not walkBlocked then
		return Approach.Walk(context, targetPosition, actionRange)
	end
	return false
end

function Approach.StealReach(context)
	if not Settings.stealApproach:Get() then
		return 0
	end
	return Mobility.BlinkReach(context, false, Constants.BLINK_PURPOSE_STEAL) + Settings.stealApproachExtra:Get()
end

function LinkensBreaker.Find(context)
	if not Settings.breakLinkens:Get() then
		return nil, 0
	end
	for _, id in ipairs(Settings.linkensBreakers:ListEnabled()) do
		local ability = Resolve(context.me, id)
		if ability and Orders.IsReady(ability, context.now) then
			return ability, Abilities.CastRange(context.me, ability)
		end
	end
	return nil, 0
end

function LinkensBreaker.Try(context, hero, excludedAbility)
	local heroIndex = Entity.GetIndex(hero)
	if not Settings.breakLinkens:Get() or OrderGate.IsLocked("linkens" .. heroIndex, context.now) then
		return false
	end
	local position = Units.Position(hero)
	if not position then
		return false
	end
	local distance = context.myPosition:Distance2D(position)
	for _, id in ipairs(Settings.linkensBreakers:ListEnabled()) do
		local ability = Resolve(context.me, id)
		if ability and ability ~= excludedAbility and Orders.CanCast(ability, context.now) and distance <= Abilities.CastRange(context.me, ability) then
			Orders.CastTarget(ability, hero, context.now)
			OrderGate.locks["linkens" .. heroIndex] = context.now + Constants.LINKENS_BREAK_LOCK
			return true
		end
	end
	return false
end

function StealPlanner.StateValue(entries, capacity)
	local ranks = {}
	for _, entry in ipairs(entries) do
		ranks[#ranks + 1] = entry.rank
	end
	table.sort(ranks)
	for index = #ranks + 1, capacity do
		ranks[index] = Constants.UNRANKED
	end
	return ranks
end

function StealPlanner.Compare(first, second)
	for index = 1, math.max(#first, #second) do
		local left = first[index] or Constants.UNRANKED
		local right = second[index] or Constants.UNRANKED
		if left < right then
			return -1
		end
		if left > right then
			return 1
		end
	end
	return 0
end

function StealPlanner.Apply(entries, capacity, candidate, time)
	local result = {}
	local refreshed = false
	for _, entry in ipairs(entries) do
		if entry.name == candidate.name then
			result[#result + 1] = { name = entry.name, rank = entry.rank, acquiredTime = time }
			refreshed = true
		else
			result[#result + 1] = entry
		end
	end
	if not refreshed then
		if #result >= capacity then
			local oldestIndex = 1
			for index = 2, #result do
				if result[index].acquiredTime < result[oldestIndex].acquiredTime then
					oldestIndex = index
				end
			end
			table.remove(result, oldestIndex)
		end
		result[#result + 1] = { name = candidate.name, rank = candidate.rank, acquiredTime = time }
	end
	return result
end

function StealPlanner.IsHeld(entries, name)
	for _, entry in ipairs(entries) do
		if entry.name == name then
			return true
		end
	end
	return false
end

function StealPlanner.BuildState(held, rankFunction)
	local state = {}
	for index, entry in ipairs(held) do
		state[index] = { name = entry.name, rank = rankFunction(entry), acquiredTime = index }
	end
	return state
end

function StealPlanner.Choose(state, capacity, candidates, now, allowTwoStep, stealFirst)
	local bestValue = StealPlanner.StateValue(state, capacity)
	local bestCandidate, bestSteps
	for _, candidate in ipairs(candidates) do
		local value = StealPlanner.StateValue(StealPlanner.Apply(state, capacity, candidate, now), capacity)
		if StealPlanner.Compare(value, bestValue) < 0 then
			bestValue, bestCandidate, bestSteps = value, candidate, 1
		end
	end
	if allowTwoStep and capacity > 1 then
		for _, first in ipairs(candidates) do
			if StealPlanner.IsHeld(state, first.name) then
				local refreshed = StealPlanner.Apply(state, capacity, first, now)
				for _, second in ipairs(candidates) do
					if second.name ~= first.name then
						local value = StealPlanner.StateValue(StealPlanner.Apply(refreshed, capacity, second, now + 0.01), capacity)
						if StealPlanner.Compare(value, bestValue) < 0 then
							bestValue, bestCandidate, bestSteps = value, stealFirst and second or first, 2
						end
					end
				end
			end
		end
	end
	return bestCandidate, bestSteps
end

function StealPlanner.ChooseRefresh(context, candidates)
	local threshold = Settings.refreshBelow:Get()
	if threshold <= 0 then
		return nil
	end
	for _, entry in ipairs(context.stolen) do
		local refreshedAt = StolenLedger.lastRefresh[entry.name] or -math.huge
		local wanted = StealPriority.Rank(entry.name) ~= nil or StealLocks.IsLocked(entry.name)
		if wanted and context.now - refreshedAt > Constants.REFRESH_REPEAT_GUARD and StolenLedger.Remaining(context.me, entry, context.now) < threshold then
			for _, candidate in ipairs(candidates) do
				if candidate.name == entry.name then
					return candidate
				end
			end
		end
	end
	return nil
end

function AutoSteal.TargetAllowed(hero, now)
	if NPC.GetUnitName(hero) == Constants.HERO_NAME or Units.IsUntargetable(hero) then
		return false
	end
	return not (Settings.shieldRespect:Get() and Shields.ReflectRemaining(hero, now) > 0)
end

function AutoSteal.FallbackRank(context, record)
	if not Settings.comboStealAny:Get() then
		return nil
	end
	if not record then
		return Constants.ANY_UNKNOWN_STEAL_RANK, true, true
	end
	if StolenLedger.SavedCooldown(record.name, context.now) > Constants.READY_COOLDOWN or StealPlanner.IsHeld(context.stolen, record.name) then
		if context.now - (record.castTime or context.now) > Constants.STALE_RECORD_AGE then
			return Constants.ANY_UNKNOWN_STEAL_RANK, true, true
		end
		return nil
	end
	return Constants.ANY_KNOWN_STEAL_RANK, false, true
end

function AutoSteal.ComboJunkRank(entry)
	if Settings.comboStealAny:Get() and entry.cooldown <= Constants.READY_COOLDOWN then
		return Constants.ANY_KNOWN_STEAL_RANK
	end
	return Constants.UNRANKED
end

function AutoSteal.QueueHeldRank(entry)
	if StealLocks.IsLocked(entry.name) then
		return Constants.LOCKED_RANK
	end
	local rank = StealPriority.Rank(entry.name) or Constants.UNRANKED
	if rank ~= Constants.UNRANKED and not Settings.reserveStolen:Get() and entry.cooldown > Settings.usedCooldown:Get() then
		return Constants.UNRANKED
	end
	return rank
end

function AutoSteal.QueueCandidateRank(context, record)
	if StealLocks.IsLocked(record.name) and StealPlanner.IsHeld(context.stolen, record.name) then
		return Constants.LOCKED_RANK
	end
	local rank = StealPriority.Rank(record.name)
	if not rank and Settings.fillEmptyWithUltimate:Get() and #context.stolen < context.stealCapacity and Knowledge.IsUltimate(record.name) then
		rank = #StealPriority.order + 1
	end
	if not rank then
		return nil
	end
	if not Settings.reserveStolen:Get() and StolenLedger.SavedCooldown(record.name, context.now) > Settings.usedCooldown:Get() then
		return nil
	end
	return rank
end

function AutoSteal.StealRange(me, steal)
	local ok, base = pcall(Ability.GetCastRange, steal)
	if not ok or type(base) ~= "number" then
		base = 0
	end
	return math.max(base, Knowledge.UpgradedSpecial(me, steal, "cast_range_scepter") + Units.CastRangeBonus(me))
end

function AutoSteal.Range(context, steal)
	return AutoSteal.StealRange(context.me, steal)
end

function AutoSteal.ApproachOptions(hero)
	return { extra = Settings.stealApproachExtra:Get(), landingMargin = Settings.stealRangeMargin:Get(), safeOnly = not (Combo.IsActive() and Combo.target == hero), purpose = Constants.BLINK_PURPOSE_STEAL }
end

function AutoSteal.HasCastEvidence(hero)
	for slot = 0, Constants.MAX_ABILITY_SLOT do
		local ability = NPC.GetAbilityByIndex(hero, slot)
		if ability and Abilities.IsStealable(ability) and Abilities.Cooldown(ability) > 0 then
			return true
		end
	end
	return false
end

function AutoSteal.HasSpells(hero)
	for slot = 0, Constants.MAX_ABILITY_SLOT do
		local ability = NPC.GetAbilityByIndex(hero, slot)
		if ability and Abilities.Level(ability) > 0 and Abilities.IsStealable(ability) then
			return true
		end
	end
	return false
end

function AutoSteal.UnknownAllowed(context, hero)
	return (StolenLedger.emptyHeroes[Entity.GetIndex(hero)] or -math.huge) <= context.now and AutoSteal.HasSpells(hero)
end

function AutoSteal.Candidates(context, range, rankFunction, includeUnknown)
	local reach = range + Approach.StealReach(context)
	local hasBreaker = LinkensBreaker.Find(context) ~= nil
	local candidates = {}
	for _, hero in ipairs(context.enemies) do
		local heroIndex = Entity.GetIndex(hero)
		local record = CastTracker.lastCasts[heroIndex]
		local position = Units.Position(hero)
		local known = record ~= nil
		if (known or (includeUnknown and AutoSteal.UnknownAllowed(context, hero))) and position and AutoSteal.TargetAllowed(hero, context.now) and (hasBreaker or not NPC.IsLinkensProtected(hero)) then
			local distance = context.myPosition:Distance2D(position)
			if distance <= reach then
				local rank, unknown, fallback = rankFunction(record, hero)
				if rank and not known and not AutoSteal.HasCastEvidence(hero) then
					rank = rank + Constants.NO_EVIDENCE_PENALTY
				end
				if rank then
					local blind = not known or unknown == true
					candidates[#candidates + 1] = { hero = hero, name = blind and ("unknown" .. heroIndex) or record.name, record = record, rank = rank, distance = distance, unknown = blind, fallback = fallback == true }
				end
			end
		end
	end
	table.sort(candidates, function(first, second)
		if first.rank ~= second.rank then
			return first.rank < second.rank
		end
		return first.distance < second.distance
	end)
	return candidates
end

function AutoSteal.Execute(context, steal, candidate, range)
	local hero = candidate.hero
	if NPC.IsLinkensProtected(hero) then
		local breaker, breakerRange = LinkensBreaker.Find(context)
		if not breaker then
			return false
		end
		if candidate.distance <= breakerRange then
			return LinkensBreaker.Try(context, hero)
		end
		if not Settings.stealApproach:Get() then
			return false
		end
		return Approach.Reach(context, hero, breakerRange, AutoSteal.ApproachOptions(hero))
	end
	if candidate.distance > range then
		if candidate.fallback or not Settings.stealApproach:Get() then
			return false
		end
		return Approach.Reach(context, hero, range, AutoSteal.ApproachOptions(hero))
	end
	Orders.CastTarget(steal, hero, context.now)
	StolenLedger.RegisterSteal(context.me, hero, context.now, nil, candidate.unknown)
	return true
end

function AutoSteal.EnemyCastTime(ability)
	local ok, castStart = pcall(Ability.GetCastStartTime, ability)
	if not ok or type(castStart) ~= "number" then
		return nil
	end
	return castStart + Abilities.CastPoint(ability)
end

function AutoSteal.CastMoment(context, steal, range, rankFunction, heldRankFunction)
	if not Settings.stealOnCast:Get() then
		return nil
	end
	local state
	for _, hero in ipairs(context.enemies) do
		local ability = CastTracker.PhaseAbility(hero)
		local position = Units.Position(hero)
		if ability and position and AutoSteal.TargetAllowed(hero, context.now) and not NPC.IsLinkensProtected(hero) and context.myPosition:Distance2D(position) <= range then
			local name = Abilities.Name(ability)
			local rank = rankFunction({ name = name, ability = ability }, hero)
			local castTime = AutoSteal.EnemyCastTime(ability)
			if rank and castTime and castTime - context.now <= Constants.CAST_MOMENT_MAX_WAIT then
				state = state or StealPlanner.BuildState(context.stolen, heldRankFunction)
				if StealPlanner.Choose(state, context.stealCapacity, { { hero = hero, name = name, rank = rank } }, context.now, false) then
					local completion = context.now + Abilities.CastPoint(steal) + NPC.GetTimeToFace(context.me, hero) + OrderGate.Latency()
					if completion < castTime + Constants.CAST_MOMENT_MARGIN then
						return "wait"
					end
					Orders.CastTarget(steal, hero, context.now)
					StolenLedger.RegisterSteal(context.me, hero, context.now, name)
					return "cast"
				end
			end
		end
	end
	return nil
end

function AutoSteal.Run(context, rankFunction, heldRankFunction, allowTwoStep, allowRefresh, includeUnknown, stealFirst)
	return OrderGate.Unpaused(function()
		return AutoSteal.Attempt(context, rankFunction, heldRankFunction, allowTwoStep, allowRefresh, includeUnknown, stealFirst)
	end)
end

function AutoSteal.Attempt(context, rankFunction, heldRankFunction, allowTwoStep, allowRefresh, includeUnknown, stealFirst)
	local steal = NPC.GetAbility(context.me, "rubick_spell_steal")
	if not steal or not Orders.CanCast(steal, context.now) then
		return false
	end
	local range = AutoSteal.Range(context, steal)
	local moment = AutoSteal.CastMoment(context, steal, range, rankFunction, heldRankFunction)
	if moment then
		return moment == "cast"
	end
	local candidates = AutoSteal.Candidates(context, range, rankFunction, includeUnknown)
	if #candidates == 0 then
		return false
	end
	local state = StealPlanner.BuildState(context.stolen, heldRankFunction)
	local candidate = StealPlanner.Choose(state, context.stealCapacity, candidates, context.now, allowTwoStep and not StolenLedger.refreshKeepsSlot, stealFirst)
	if not candidate and allowRefresh then
		candidate = StealPlanner.ChooseRefresh(context, candidates)
	end
	if not candidate then
		AutoSteal.ReportLockBlock(context, candidates, heldRankFunction)
		return false
	end
	return AutoSteal.Execute(context, steal, candidate, range)
end

function AutoSteal.ReportLockBlock(context, candidates, heldRankFunction)
	local lockedNames = {}
	local unlocked = StealPlanner.BuildState(context.stolen, function(entry)
		local rank = heldRankFunction(entry)
		if rank == Constants.LOCKED_RANK then
			lockedNames[#lockedNames + 1] = entry.name
			return StealPriority.Rank(entry.name) or Constants.UNRANKED
		end
		return rank
	end)
	local wanted = #lockedNames > 0 and StealPlanner.Choose(unlocked, context.stealCapacity, candidates, context.now, false)
	if not wanted then
		return
	end
	for _, name in ipairs(lockedNames) do
		local key = name .. ">" .. wanted.name
		if not AutoSteal.reportedLocks[key] then
			AutoSteal.reportedLocks[key] = true
			print("Steal of " .. wanted.name .. " blocked by locked " .. name)
		end
	end
end

function AutoSteal.Suppressed(context)
	if Vendetta.Holds(context) then
		return true
	end
	if not Units.HasState(context.me, "MODIFIER_STATE_INVISIBLE") then
		AutoSteal.invisibleReported = false
		return false
	end
	if Settings.stealInvisible:Get() or Combo.IsActive() then
		return false
	end
	if not AutoSteal.invisibleReported then
		AutoSteal.invisibleReported = true
		print("Auto steal paused by invisibility")
	end
	return true
end

function AutoSteal.Tick(context)
	if not Settings.autoSteal:Get() or (Combo.IsActive() and Settings.comboSteal:Get()) or AutoSteal.Suppressed(context) then
		return false
	end
	return AutoSteal.Run(context, function(record)
		return AutoSteal.QueueCandidateRank(context, record)
	end, AutoSteal.QueueHeldRank, Settings.refreshToProtect:Get(), true, false, Settings.stealBeforeRefresh:Get())
end

function AutoSteal.KillPotential(context, ability)
	local damageType = Knowledge.DamageType(ability)
	if not damageType then
		return false
	end
	local profile = DamageModel.Profile(context)
	local amplification = profile.amplification + profile.stolenBonus
	local pierces = Knowledge.PiercesImmunity(Abilities.Name(ability))
	for _, victim in ipairs(context.enemies) do
		if KillSteal.TargetAllowed(victim) and not (damageType ~= Constants.DAMAGE_PHYSICAL and not pierces and Units.IsSpellImmune(victim)) then
			local raw = DamageModel.VictimRaw(context, ability, victim)
			if raw > 0 and DamageModel.Apply(raw * amplification, damageType, victim) >= DamageModel.Required(victim) then
				return true
			end
		end
	end
	return false
end

function AutoSteal.AffectsTarget(name, target)
	return target == nil or not Units.IsMagicImmune(target) or Knowledge.PiercesImmunity(name)
end

function AutoSteal.AllyNeedsSave(context)
	if not Settings.allySaves:Get() then
		return false
	end
	local threshold = Settings.allySaveHealth:Get() / 100
	if AllySaves.InDanger(context, context.me, threshold) then
		return true
	end
	for _, ally in ipairs(context.allies) do
		local position = Units.Position(ally)
		if position and position:Distance2D(context.myPosition) <= Constants.SAVE_STEAL_RANGE and AllySaves.InDanger(context, ally, threshold) then
			return true
		end
	end
	return false
end

function AutoSteal.FitsWindow(context, name, ability, target)
	local shape = target and StolenCaster.Shape(context.me, ability)
	if not shape or StolenCaster.Category({ name = name, ability = ability }, shape) ~= "delayed" then
		return false
	end
	local required = StolenCaster.RequiredStill(ability, shape, math.min(Abilities.CastPoint(ability), Constants.STOLEN_CAST_POINT))
	return Units.StationaryRemaining(target, context.now) >= required + Constants.STEAL_TIME_ALLOWANCE
end

function AutoSteal.FitRank(context, name, ability, target, mode)
	if Knowledge.IsManualOnly(name) then
		return nil
	end
	local isDamage = Knowledge.IsDamage(name)
	local wantsDamage = mode ~= Constants.COMBO_STEAL_CONTROL
	if isDamage and wantsDamage and AutoSteal.KillPotential(context, ability) then
		return Constants.KILL_FIT_RANK
	end
	if isDamage and wantsDamage and AutoSteal.FitsWindow(context, name, ability, target) then
		return Constants.WINDOW_FIT_RANK
	end
	if mode == Constants.COMBO_STEAL_MIXED and Knowledge.Save(name) and AutoSteal.AllyNeedsSave(context) then
		return Constants.SAVE_FIT_RANK
	end
	if not AutoSteal.AffectsTarget(name, target) then
		return nil
	end
	if Knowledge.IsControl(name) and mode ~= Constants.COMBO_STEAL_DAMAGE then
		return Constants.CONTROL_FIT_RANK
	end
	if isDamage and wantsDamage then
		return Constants.DAMAGE_FIT_RANK
	end
	return nil
end

function AutoSteal.HasFightUse(context, entry)
	if Knowledge.Save(entry.name) or Constants.MANUAL_ABILITIES[entry.name] then
		return true
	end
	local shape = StolenCaster.Shape(context.me, entry.ability)
	return shape ~= nil and (Knowledge.IsOffensive(entry.name) or StolenCaster.GENERIC_KINDS[shape.kind] == true or shape.kind == "unit")
end

function AutoSteal.ComboHeldRank(context, entry)
	if StealLocks.IsLocked(entry.name) then
		return Constants.LOCKED_RANK
	end
	if entry.cooldown <= Constants.READY_COOLDOWN and AutoSteal.HasFightUse(context, entry) then
		local since = Combo.readySince[entry.name]
		if not since then
			since = context.now
			Combo.readySince[entry.name] = since
		end
		if context.now - since <= Constants.COMBO_READY_GRACE then
			return Constants.READY_RANK
		end
		return Constants.UNRANKED
	end
	Combo.readySince[entry.name] = nil
	return AutoSteal.ComboJunkRank(entry)
end

function AutoSteal.ComboCandidateRank(context, record, target, mode)
	if record and StolenLedger.SavedCooldown(record.name, context.now) <= Constants.READY_COOLDOWN then
		local fit = AutoSteal.FitRank(context, record.name, record.ability, target, mode)
		if fit then
			return fit + (StealPriority.Rank(record.name) or #StealPriority.order + 1) * Constants.QUEUE_TIEBREAK
		end
	end
	return AutoSteal.FallbackRank(context, record)
end

function AutoSteal.ComboTick(context, target)
	if not Settings.comboSteal:Get() then
		return false
	end
	local mode = Settings.comboStealMode:Get()
	return AutoSteal.Run(context, function(record)
		return AutoSteal.ComboCandidateRank(context, record, target, mode)
	end, function(entry)
		return AutoSteal.ComboHeldRank(context, entry)
	end, false, false, Settings.comboStealAny:Get())
end

function AutoSteal.StealToKill(context)
	if not Settings.killStealToKill:Get() or not Settings.autoSteal:Get() then
		return false
	end
	local candidateRank = function(record)
		if StolenLedger.SavedCooldown(record.name, context.now) > Constants.READY_COOLDOWN or not Knowledge.IsDamage(record.name) then
			return nil
		end
		if AutoSteal.KillPotential(context, record.ability) then
			return Constants.KILL_FIT_RANK
		end
		return nil
	end
	local heldRank = function(entry)
		if StealLocks.IsLocked(entry.name) then
			return Constants.LOCKED_RANK
		end
		if Settings.reserveStolen:Get() and StealPriority.Rank(entry.name) then
			return -10
		end
		if entry.cooldown <= Constants.READY_COOLDOWN and Knowledge.IsDamage(entry.name) and AutoSteal.KillPotential(context, entry.ability) then
			return Constants.KILL_FIT_RANK
		end
		return StealPriority.Rank(entry.name) or Constants.UNRANKED
	end
	return AutoSteal.Run(context, candidateRank, heldRank, false, false)
end

function PrePosition.Tick(context)
	if not Settings.prePosition:Get() or not Settings.autoSteal:Get() or not Settings.stealApproach:Get() or (Combo.IsActive() and Settings.comboSteal:Get()) or AutoSteal.Suppressed(context) then
		return false
	end
	local steal = NPC.GetAbility(context.me, "rubick_spell_steal")
	if not steal or Abilities.Level(steal) <= 0 or Abilities.Cooldown(steal) > 1 then
		return false
	end
	local range = AutoSteal.Range(context, steal)
	local limit = range + Approach.StealReach(context)
	local state = StealPlanner.BuildState(context.stolen, AutoSteal.QueueHeldRank)
	for _, hero in ipairs(context.enemies) do
		local position = Units.Position(hero)
		if position and AutoSteal.TargetAllowed(hero, context.now) then
			local distance = context.myPosition:Distance2D(position)
			if distance > range and distance <= limit then
				local ability = CastTracker.PhaseAbility(hero)
				if ability then
					local record = { name = Abilities.Name(ability), ability = ability }
					local rank = AutoSteal.QueueCandidateRank(context, record)
					if rank and StealPlanner.Choose(state, context.stealCapacity, { { hero = hero, name = record.name, rank = rank } }, context.now, false) then
						return OrderGate.Unpaused(function()
							return Approach.Reach(context, hero, range, AutoSteal.ApproachOptions(hero))
						end)
					end
				end
			end
		end
	end
	return false
end

DamageModel.DAMAGE_STEP_IDS = { rubick_fade_bolt = true, rubick_telekinesis = true, item_dagon = true, item_ethereal_blade = true, item_shivas_guard = true }

function DamageModel.SpellAmplification(me)
	local base = 0
	local okBase, baseValue = pcall(NPC.GetBaseSpellAmp, me)
	if okBase and type(baseValue) == "number" then
		base = baseValue > 1 and baseValue / 100 or baseValue
	end
	local stacking = Units.Property(me, Constants.SPELL_AMPLIFY_PROPERTY, false) / 100
	local unique = Units.Property(me, Constants.SPELL_AMPLIFY_UNIQUE_PROPERTY, true) / 100
	return 1 + base + stacking + unique
end

function DamageModel.StolenBonus(me)
	local steal = NPC.GetAbility(me, "rubick_spell_steal")
	if not steal then
		return 0
	end
	return Knowledge.UpgradedSpecial(me, steal, "spell_amp_percent") / 100
end

function DamageModel.Profile(context)
	if not context.damageProfile then
		context.damageProfile = { amplification = DamageModel.SpellAmplification(context.me), stolenBonus = DamageModel.StolenBonus(context.me) }
	end
	return context.damageProfile
end

function DamageModel.EffectiveHealth(hero)
	local health = Entity.GetHealth(hero) + NPC.GetHealthRegen(hero) * Constants.HEALTH_PREDICTION_DELAY
	local barriers = NPC.GetBarriers(hero)
	if barriers then
		health = health + (barriers.magic and barriers.magic.current or 0) + (barriers.all and barriers.all.current or 0)
	end
	return health
end

function DamageModel.Required(hero)
	return (DamageModel.EffectiveHealth(hero) - Pending.Amount(hero)) * (1 + Settings.killMargin:Get() / 100)
end

function DamageModel.Apply(amplifiedDamage, damageType, victim, magicMultiplier)
	if damageType == Constants.DAMAGE_PURE then
		return amplifiedDamage
	end
	if damageType == Constants.DAMAGE_PHYSICAL then
		return amplifiedDamage * NPC.GetArmorDamageMultiplier(victim)
	end
	return amplifiedDamage * (magicMultiplier or NPC.GetMagicalArmorDamageMultiplier(victim))
end

function DamageModel.Blocked(source, immune)
	return immune and source.damageType ~= Constants.DAMAGE_PHYSICAL and not source.piercesImmunity
end

function DamageModel.Final(profile, source, victim, magicMultiplier, rawOverride)
	local amplification = profile.amplification + (source.stolen and profile.stolenBonus or 0)
	return DamageModel.Apply((rawOverride or source.raw(victim)) * amplification, source.damageType, victim, magicMultiplier)
end

function DamageModel.SplashPrimary(context, ability, victim, reach, allowed)
	local formula = Constants.DAMAGE_FORMULAS[Abilities.Name(ability)]
	local victimPosition = Units.Position(victim)
	if not formula or not formula.splash or not victimPosition then
		return nil, nil
	end
	local radius = Knowledge.EffectiveRadius(context.me, ability)
	local best, bestRaw
	for _, candidate in ipairs(context.enemies) do
		local position = Units.Position(candidate)
		if position and position:Distance2D(victimPosition) <= radius and (not reach or context.myPosition:Distance2D(position) <= reach) and (not allowed or allowed(candidate)) then
			local raw = Knowledge.RawDamage(ability, candidate, context.me)
			if not best or raw > bestRaw then
				best, bestRaw = candidate, raw
			end
		end
	end
	return best, bestRaw
end

function DamageModel.VictimRaw(context, ability, victim)
	local _, splashRaw = DamageModel.SplashPrimary(context, ability, victim)
	return splashRaw or Knowledge.RawDamage(ability, victim, context.me)
end

function DamageModel.ReadyProcs(enabledIds)
	local procs = {}
	for _, name in ipairs(Constants.PROC_ITEMS) do
		if not enabledIds or enabledIds[name] then
			local item = Inventory.Get(name)
			if item and Abilities.Cooldown(item) <= 0 then
				local raw = Knowledge.SpecialOrCatalog(item, name, "bonus_spell_damage")
				if raw > 0 then
					procs[#procs + 1] = { name = name, raw = raw }
				end
			end
		end
	end
	return procs
end

function DamageModel.ProcDamage(profile, procs, victim, magicMultiplier)
	local total = 0
	for _, proc in ipairs(procs) do
		total = total + DamageModel.Apply(proc.raw * profile.amplification, Constants.DAMAGE_MAGICAL, victim, magicMultiplier)
	end
	return total
end

function DamageModel.ComboPlan(context)
	if context.comboPlan then
		return context.comboPlan
	end
	local plan = { sources = {}, silence = 0, silenceName = nil, steal = false }
	for _, id in ipairs(Settings.comboSteps:ListEnabled()) do
		if id == "stolen" then
			for _, entry in ipairs(StolenLedger.entries) do
				if Orders.IsReady(entry.ability, context.now) then
					plan.sources[#plan.sources + 1] = KillSteal.StolenSource(context, entry.ability, true)
				end
			end
		elseif id == "steal" then
			plan.steal = true
		elseif Constants.SILENCE_AMPLIFIERS[id] then
			local item = Inventory.Get(id)
			if item and Orders.IsReady(item, context.now) then
				local fraction = Abilities.Special(item, "silence_damage_percent") / 100
				if fraction > plan.silence then
					plan.silence, plan.silenceName = fraction, Abilities.Name(item)
				end
			end
		elseif DamageModel.DAMAGE_STEP_IDS[id] then
			local ability = Resolve(context.me, id)
			if ability and Orders.IsReady(ability, context.now) then
				plan.sources[#plan.sources + 1] = KillSteal.KnownSource(context, id, ability)
			end
		end
	end
	plan.procs = DamageModel.ReadyProcs(nil)
	plan.khandaAbuse = false
	for _, proc in ipairs(plan.procs) do
		if proc.name == Constants.KHANDA_NAME and Settings.khandaAbuse:Get() and not KhandaAbuse.disabled then
			plan.khandaAbuse = true
		end
	end
	plan.attacks = Settings.comboAttack:Get() and Settings.comboBarAttacks:Get() or 0
	context.comboPlan = plan
	return plan
end

function DamageModel.BestStealable(context, victim, profile, magicMultiplier, immune)
	local steal = NPC.GetAbility(context.me, "rubick_spell_steal")
	if not steal or not Orders.IsReady(steal, context.now) then
		return nil, 0
	end
	local reach = AutoSteal.Range(context, steal) + Approach.StealReach(context)
	local bestName, bestDamage = nil, 0
	for _, hero in ipairs(context.enemies) do
		local record = CastTracker.lastCasts[Entity.GetIndex(hero)]
		local position = Units.Position(hero)
		if record and position and context.myPosition:Distance2D(position) <= reach and AutoSteal.TargetAllowed(hero, context.now) and Knowledge.IsDamage(record.name) and not StealPlanner.IsHeld(context.stolen, record.name) and StolenLedger.SavedCooldown(record.name, context.now) <= Constants.READY_COOLDOWN then
			local damageType = Knowledge.DamageType(record.ability)
			if damageType and not (immune and damageType ~= Constants.DAMAGE_PHYSICAL and not Knowledge.PiercesImmunity(record.name)) then
				local damage = DamageModel.Apply(DamageModel.VictimRaw(context, record.ability, victim) * (profile.amplification + profile.stolenBonus), damageType, victim, magicMultiplier)
				if damage > bestDamage then
					bestName, bestDamage = record.name, damage
				end
			end
		end
	end
	return bestName, bestDamage
end

function DamageModel.AttackDamage(context, victim)
	local okMinimum, minimum = pcall(NPC.GetTrueDamage, context.me)
	local okMaximum, maximum = pcall(NPC.GetTrueMaximumDamage, context.me)
	if not okMinimum or type(minimum) ~= "number" then
		return 0
	end
	if not okMaximum or type(maximum) ~= "number" then
		maximum = minimum
	end
	return (minimum + maximum) / 2 * NPC.GetArmorDamageMultiplier(victim)
end

function DamageModel.ComboPotential(context, victim)
	local plan = DamageModel.ComboPlan(context)
	local profile = DamageModel.Profile(context)
	local magicMultiplier = NPC.GetMagicalArmorDamageMultiplier(victim)
	local immune = Units.IsSpellImmune(victim)
	local debuffImmune = Units.IsMagicImmune(victim)
	local ethereal = 1
	for _, source in ipairs(plan.sources) do
		if source.etherealAmplification and not debuffImmune and not NPC.HasModifier(victim, Constants.ETHEREAL_MODIFIER) then
			ethereal = 1 + source.etherealAmplification
		end
	end
	local breakdown, total, abilityHits = {}, 0, 0
	local function add(name, amount)
		breakdown[name] = (breakdown[name] or 0) + amount
		total = total + amount
	end
	for _, source in ipairs(plan.sources) do
		if not DamageModel.Blocked(source, immune) then
			local damage = DamageModel.Final(profile, source, victim, magicMultiplier)
			if source.damageType == Constants.DAMAGE_MAGICAL then
				damage = damage * ethereal
			end
			add(source.name, damage)
			if source.triggersProc then
				abilityHits = abilityHits + 1
			end
		end
	end
	if plan.steal then
		local stealName, stealDamage = DamageModel.BestStealable(context, victim, profile, magicMultiplier, immune)
		if stealName then
			add(stealName, stealDamage * ethereal)
			abilityHits = abilityHits + 1
		end
	end
	if abilityHits > 0 and not immune then
		for _, proc in ipairs(plan.procs) do
			add(proc.name, DamageModel.ProcDamage(profile, { proc }, victim, magicMultiplier) * ethereal)
		end
		if plan.khandaAbuse and abilityHits > 1 then
			local phylacteryRaw = Knowledge.SpecialOrCatalog(nil, Constants.PHYLACTERY_NAME, "bonus_spell_damage")
			add(Constants.PHYLACTERY_NAME, DamageModel.ProcDamage(profile, { { raw = phylacteryRaw } }, victim, magicMultiplier) * ethereal)
		end
	end
	if plan.attacks > 0 and ethereal == 1 then
		add("attack", plan.attacks * DamageModel.AttackDamage(context, victim))
	end
	if plan.silence > 0 and not debuffImmune then
		add(plan.silenceName, total * plan.silence * magicMultiplier)
	end
	return { total = total, breakdown = breakdown }
end

function Pending.Reset()
	Pending.entries = {}
end

function Pending.Add(hero, amount, expireTime, isEthereal, ability, now, impactTime)
	local heroIndex = Entity.GetIndex(hero)
	local list = Pending.entries[heroIndex]
	if not list then
		list = {}
		Pending.entries[heroIndex] = list
	end
	list[#list + 1] = { amount = amount, expireTime = expireTime, healthAtCast = Entity.GetHealth(hero), isEthereal = isEthereal, abilityIndex = Units.Index(ability), issuedAt = now, impactTime = impactTime }
end

function Pending.CancelCast(cast)
	local abilityIndex = cast.abilityIndex
	for heroIndex, list in pairs(Pending.entries) do
		for index = #list, 1, -1 do
			if list[index].abilityIndex == abilityIndex and list[index].issuedAt == cast.issuedAt then
				table.remove(list, index)
			end
		end
		if #list == 0 then
			Pending.entries[heroIndex] = nil
		end
	end
end

function Pending.Prune(now)
	for heroIndex, list in pairs(Pending.entries) do
		for index = #list, 1, -1 do
			if list[index].expireTime <= now then
				table.remove(list, index)
			end
		end
		if #list == 0 then
			Pending.entries[heroIndex] = nil
		end
	end
end

function Pending.Amount(hero)
	local list = Pending.entries[Entity.GetIndex(hero)]
	if not list then
		return 0
	end
	local health = Entity.GetHealth(hero)
	local total = 0
	for _, entry in ipairs(list) do
		if health > entry.healthAtCast - entry.amount * 0.5 then
			total = total + entry.amount
		end
	end
	return total
end

function Pending.EtherealImpact(hero)
	if NPC.HasModifier(hero, Constants.ETHEREAL_MODIFIER) then
		return nil
	end
	local latest
	for _, entry in ipairs(Pending.entries[Entity.GetIndex(hero)] or {}) do
		if entry.isEthereal and entry.impactTime and (not latest or entry.impactTime > latest) then
			latest = entry.impactTime
		end
	end
	return latest
end

function Pending.EtherealInFlight(hero)
	if NPC.HasModifier(hero, Constants.ETHEREAL_MODIFIER) then
		return false
	end
	local list = Pending.entries[Entity.GetIndex(hero)]
	if not list then
		return false
	end
	for _, entry in ipairs(list) do
		if entry.isEthereal then
			return true
		end
	end
	return false
end

function KillSteal.TargetAllowed(hero)
	if not NPC.IsKillable(hero) or Units.IsUntargetable(hero) or NPC.HasAnyModifier(hero, Constants.DEATH_PREVENTING_MODIFIERS) then
		return false
	end
	return not (Settings.killSkipAegis:Get() and NPC.HasAegis(hero))
end

function KillSteal.PrimaryAttributeTotal(me)
	local attributes = Enum.Attributes
	local primary = Hero.GetPrimaryAttribute(me)
	if attributes and primary == attributes.DOTA_ATTRIBUTE_STRENGTH then
		return Hero.GetStrengthTotal(me)
	end
	if attributes and primary == attributes.DOTA_ATTRIBUTE_AGILITY then
		return Hero.GetAgilityTotal(me)
	end
	return Hero.GetIntellectTotal(me)
end

function KillSteal.KnownSource(context, id, ability)
	local damage
	local source = { ability = ability, id = id, name = Abilities.Name(ability), damageType = Constants.DAMAGE_MAGICAL, delivery = "target", range = Abilities.CastRange(context.me, ability), radius = 0, castDelay = Abilities.CastPoint(ability), travelSpeed = 0, triggersProc = not Abilities.IsItemName(id) }
	if id == "item_ethereal_blade" then
		local multiplier = Abilities.Special(ability, "blast_stat_multiplier")
		damage = Abilities.Special(ability, "blast_damage_base") + multiplier * KillSteal.PrimaryAttributeTotal(context.me)
		source.etherealAmplification = math.abs(Abilities.Special(ability, "ethereal_damage_bonus")) / 100
		source.travelSpeed = Abilities.Special(ability, "projectile_speed")
	elseif id == "rubick_telekinesis" then
		damage = Knowledge.UpgradedSpecial(context.me, ability, "landing_damage")
		source.castDelay = source.castDelay + Abilities.Special(ability, "lift_duration")
	elseif id == "item_shivas_guard" then
		damage = Abilities.Special(ability, "blast_damage")
		source.delivery = "noTarget"
		source.radius = Abilities.Special(ability, "blast_radius")
		source.travelSpeed = Abilities.Special(ability, "blast_speed")
		source.range = 0
	else
		damage = Abilities.Special(ability, "damage")
	end
	if damage <= 0 then
		return nil
	end
	source.raw = function()
		return damage
	end
	return source
end

KillSteal.DELIVERY_BY_SHAPE = { unit = "target", circlePoint = "point", circleSelf = "noTarget", line = "line", globalPoint = "globalPoint", globalNoTarget = "globalNoTarget" }

function KillSteal.StolenSource(context, ability, forCombo)
	local name = Abilities.Name(ability)
	if not forCombo and Settings.killKeepTop:Get() and StealPriority.Rank(name) == 1 then
		return nil
	end
	if not Knowledge.IsDamage(name) or Abilities.HasBehavior(ability, Constants.BEHAVIOR_CHANNELLED) then
		return nil
	end
	local damageType = Knowledge.DamageType(ability)
	local shape = StolenCaster.Shape(context.me, ability)
	if not damageType or not shape then
		return nil
	end
	local delivery = KillSteal.DELIVERY_BY_SHAPE[shape.kind]
	if not delivery then
		return nil
	end
	if not forCombo and (delivery == "globalPoint" or delivery == "globalNoTarget") and not Settings.killGlobal:Get() then
		return nil
	end
	return {
		ability = ability,
		id = "stolen",
		name = name,
		stolen = true,
		piercesImmunity = Knowledge.PiercesImmunity(name),
		triggersProc = true,
		damageType = damageType,
		delivery = delivery,
		shape = shape,
		range = shape.range or shape.length or 0,
		radius = shape.radius or 0,
		lineRadius = shape.lineRadius or 0,
		blockers = shape.blockers,
		castDelay = Abilities.CastPoint(ability) + (shape.delay or 0),
		travelSpeed = shape.speed or 0,
		firstHit = shape.firstHit,
		splash = Constants.DAMAGE_FORMULAS[name] ~= nil and Constants.DAMAGE_FORMULAS[name].splash == true,
		raw = function(victim)
			return DamageModel.VictimRaw(context, ability, victim)
		end,
	}
end

function KillSteal.CataclysmSource(source)
	local strikes = source.shape.cataclysm.count * source.shape.cataclysm.damageFactor
	local variant = {}
	for key, value in pairs(source) do
		variant[key] = value
	end
	variant.delivery = "cataclysm"
	variant.alternate = true
	variant.raw = function(victim)
		return source.raw(victim) * strikes
	end
	return variant
end

function KillSteal.DistinctAbilities(entries)
	local result, positionOf = {}, {}
	for _, entry in ipairs(entries) do
		local abilityIndex = Entity.GetIndex(entry.source.ability)
		local position = positionOf[abilityIndex]
		if not position then
			result[#result + 1] = entry
			positionOf[abilityIndex] = #result
		elseif entry.damage > result[position].damage then
			result[position] = entry
		end
	end
	return result
end

function KillSteal.Sources(context)
	local sources = {}
	local procIds = {}
	for name, expiry in pairs(KillSteal.claimedProcs) do
		if expiry <= context.now then
			KillSteal.claimedProcs[name] = nil
		end
	end
	for _, id in ipairs(Settings.killSources:ListEnabled()) do
		if id == "stolen" then
			for _, entry in ipairs(StolenLedger.entries) do
				if Orders.IsReady(entry.ability, context.now) then
					local source = KillSteal.StolenSource(context, entry.ability, false)
					sources[#sources + 1] = source
					if source and source.shape.cataclysm then
						sources[#sources + 1] = KillSteal.CataclysmSource(source)
					end
				end
			end
		elseif Constants.PROC_SOURCE_IDS[id] then
			procIds[id] = not KillSteal.claimedProcs[id]
		else
			local ability = Resolve(context.me, id)
			if ability and Orders.IsReady(ability, context.now) then
				sources[#sources + 1] = KillSteal.KnownSource(context, id, ability)
			end
		end
	end
	return sources, DamageModel.ReadyProcs(procIds)
end

function KillSteal.OnPath(origin, directionX, directionY, length, position, reach)
	if not position then
		return false
	end
	local along, across = Geometry.PointToSegment(origin, directionX, directionY, length, position)
	return along > 0 and along < length - Constants.LINE_TARGET_ZONE and across <= reach
end

function KillSteal.LineBlocked(context, origin, targetPosition, lineRadius, target, blockers, timing)
	local directionX, directionY, length = Geometry.Direction(origin, targetPosition)
	if length <= 0 then
		return false
	end
	local middle = Vector((origin.x + targetPosition.x) / 2, (origin.y + targetPosition.y) / 2, origin.z)
	local targetIndex = Entity.GetIndex(target)
	local myIndex = Entity.GetIndex(context.me)
	local teamType = blockers == "enemy" and Constants.TEAM_ENEMY or Enum.TeamType.TEAM_BOTH
	for _, unit in pairs(NPCs.InRadius(middle, length / 2 + lineRadius + Constants.LINE_BLOCK_SEARCH, context.myTeam, teamType, false, true)) do
		local unitIndex = Entity.GetIndex(unit)
		local position = Units.Position(unit)
		if position and unitIndex ~= targetIndex and unitIndex ~= myIndex and Entity.IsAlive(unit) and not NPC.IsStructure(unit) and not NPC.IsWard(unit) then
			local reach = lineRadius + NPC.GetHullRadius(unit) + Constants.LINE_BLOCK_MARGIN
			if KillSteal.OnPath(origin, directionX, directionY, length, position, reach) then
				return true
			end
			local along = Geometry.PointToSegment(origin, directionX, directionY, length, position)
			local passTime = timing.delay + (timing.speed > 0 and math.max(0, along) / timing.speed or 0)
			if KillSteal.OnPath(origin, directionX, directionY, length, Units.PredictPosition(unit, passTime), reach) then
				return true
			end
		end
	end
	return false
end

function KillSteal.Aim(context, source, victim, distance)
	local position = Units.Position(victim)
	if not position then
		return nil
	end
	if source.delivery == "target" and source.splash then
		local primary, raw = DamageModel.SplashPrimary(context, source.ability, victim, source.range, function(candidate)
			return not NPC.IsLinkensProtected(candidate) and (source.piercesImmunity or not Units.IsSpellImmune(candidate)) and not (Settings.shieldRespect:Get() and Shields.Reflects(candidate, context.now, Abilities.CastPoint(source.ability) + NPC.GetTimeToFace(context.me, candidate)))
		end)
		if not primary then
			return nil
		end
		local primaryDistance = context.myPosition:Distance2D(Units.Position(primary))
		return { kind = "target", unit = primary, raw = raw, delay = source.castDelay + (source.travelSpeed > 0 and primaryDistance / source.travelSpeed or 0) }
	end
	if source.delivery == "target" then
		if distance > source.range then
			return nil
		end
		if NPC.IsLinkensProtected(victim) then
			return nil, true
		end
		if Settings.shieldRespect:Get() and Shields.Reflects(victim, context.now, Abilities.CastPoint(source.ability) + NPC.GetTimeToFace(context.me, victim)) then
			return nil
		end
		return { kind = "target", delay = source.castDelay + (source.travelSpeed > 0 and distance / source.travelSpeed or 0) }
	end
	if source.delivery == "noTarget" then
		if distance > source.radius * Constants.AREA_RADIUS_FACTOR then
			return nil
		end
		return { kind = "noTarget", delay = source.castDelay + (source.travelSpeed > 0 and distance / source.travelSpeed or 0) }
	end
	if source.delivery == "globalNoTarget" then
		return { kind = "noTarget", delay = source.castDelay }
	end
	if source.delivery == "cataclysm" then
		if not Units.StaysWithin(victim, context.now, source.castDelay, math.max(0, source.radius + NPC.GetHullRadius(victim) - source.shape.cataclysm.maxRange)) then
			return nil
		end
		return { kind = "cataclysm", delay = source.castDelay }
	end
	if Skillshots.PullIncoming(victim, context.now) or TelekinesisLand.Airborne(victim, context.now, source.castDelay + (source.travelSpeed > 0 and distance / source.travelSpeed or 0)) then
		return nil
	end
	if StolenCaster.DisplacementHeld(context, source.ability, source.name, victim) then
		return nil
	end
	local disabled = Units.StaysWithin(victim, context.now, source.castDelay, source.radius)
	local velocity = Units.Velocity(victim)
	local speed = math.sqrt(velocity.x * velocity.x + velocity.y * velocity.y)
	local moving = speed > 60 or TelekinesisLand.Flight(victim, context.now) ~= nil or Skillshots.Drag(victim, context.now) ~= nil
	local runner = StolenCaster.SteadyRunner(context, victim)
	if source.delivery == "globalPoint" then
		local predicted = Units.PredictPosition(victim, source.castDelay)
		if not predicted or (not disabled and moving and not runner and source.castDelay > 1.0) then
			return nil
		end
		return { kind = "position", position = predicted, delay = source.castDelay }
	end
	if source.delivery == "point" then
		if source.shape and source.shape.persist and not Units.StaysWithin(victim, context.now, source.castDelay + source.shape.persist * Constants.PERSIST_COVER_FRACTION, source.radius) then
			return nil
		end
		if not disabled and source.castDelay > Constants.POINT_DELAY_TOLERANCE and (moving and not runner and source.castDelay > 1.0) then
			return nil
		end
		local predicted = Units.PredictPosition(victim, source.castDelay)
		if not predicted or context.myPosition:Distance2D(predicted) > source.range + source.radius * 0.5 then
			return nil
		end
		return { kind = "position", position = predicted, delay = source.castDelay }
	end
	local predicted, lead = Units.Intercept(context.myPosition, victim, source.castDelay + NPC.GetTimeToFacePosition(context.me, position), source.travelSpeed)
	if not predicted or context.myPosition:Distance2D(predicted) > source.range then
		return nil
	end
	if source.firstHit and KillSteal.LineBlocked(context, context.myPosition, predicted, source.lineRadius, victim, source.blockers, { delay = source.castDelay, speed = source.travelSpeed }) then
		return nil
	end
	return { kind = "position", position = predicted, delay = lead }
end

function KillSteal.Execute(context, source, victim, aim)
	if aim.kind == "target" then
		return Orders.CastTarget(source.ability, aim.unit or victim, context.now)
	end
	if aim.kind == "noTarget" then
		return Orders.CastNoTarget(source.ability, context.now)
	end
	if aim.kind == "cataclysm" then
		return StolenCaster.CastCataclysm(context, source.ability)
	end
	Skillshots.Track(victim, context.now + aim.delay, Skillshots.Pulls(source.name))
	Orders.CastPosition(source.ability, aim.position, context.now)
	CastGuard.Watch(source.ability, { lifeOf = victim }, context.now)
	return true
end

function KillSteal.AbuseReady(procs)
	if not Settings.khandaAbuse:Get() or KhandaAbuse.disabled or KhandaAbuse.state ~= "idle" or Inventory.FreeSlots(Constants.SPLIT_ITEM_SLOTS) < 1 then
		return false
	end
	for _, proc in ipairs(procs) do
		if proc.name == Constants.KHANDA_NAME then
			return true
		end
	end
	return false
end

function KillSteal.Plan(context, victim, sources, procs)
	local position = Units.Position(victim)
	if not position then
		return nil
	end
	local profile = DamageModel.Profile(context)
	local distance = context.myPosition:Distance2D(position)
	local magicMultiplier = NPC.GetMagicalArmorDamageMultiplier(victim)
	local immune = Units.IsSpellImmune(victim)
	local required = DamageModel.Required(victim)
	local procDamage = immune and 0 or DamageModel.ProcDamage(profile, procs, victim, magicMultiplier)
	local potential = 0
	local procUsed = false
	local reachable = {}
	local approachSource, linkensSource
	for _, source in ipairs(sources) do
		if not DamageModel.Blocked(source, immune) then
			local damage = DamageModel.Final(profile, source, victim, magicMultiplier)
			local withProc = damage + (source.triggersProc and procDamage or 0)
			if not source.alternate then
				potential = potential + damage
			end
			procUsed = procUsed or source.triggersProc
			local aim, linkensBlocked = KillSteal.Aim(context, source, victim, distance)
			if aim then
				local castDamage = aim.raw and DamageModel.Final(profile, source, victim, magicMultiplier, aim.raw) or damage
				local procHere = source.triggersProc and (aim.unit == nil or aim.unit == victim)
				reachable[#reachable + 1] = { source = source, damage = castDamage, withProc = castDamage + (procHere and procDamage or 0), aim = aim }
			elseif linkensBlocked and withProc >= required and not linkensSource then
				linkensSource = source
			elseif source.delivery == "target" and withProc >= required and not approachSource then
				approachSource = source
			end
		end
	end
	if procUsed then
		potential = potential + procDamage
	end
	KillSteal.preview[Entity.GetIndex(victim)] = { potential = potential, required = required }
	if required <= 0 or Pending.EtherealInFlight(victim) then
		return nil
	end
	for _, entry in ipairs(reachable) do
		if entry.withProc >= required then
			return { cast = { source = entry.source, damage = entry.withProc, aim = entry.aim } }
		end
	end
	local distinct = KillSteal.DistinctAbilities(reachable)
	if Settings.killCombine:Get() and #distinct > 1 then
		local ethereal, firstAbility
		local abilityCount = 0
		for _, entry in ipairs(distinct) do
			if entry.source.etherealAmplification then
				ethereal = entry
			end
			if entry.source.triggersProc then
				abilityCount = abilityCount + 1
				firstAbility = firstAbility or entry
			end
		end
		local multiplier = 1
		if ethereal and not Units.IsMagicImmune(victim) and not NPC.HasModifier(victim, Constants.ETHEREAL_MODIFIER) then
			multiplier = 1 + ethereal.source.etherealAmplification
		end
		local total = 0
		for _, entry in ipairs(distinct) do
			if entry.source.damageType == Constants.DAMAGE_MAGICAL then
				total = total + entry.damage * multiplier
			elseif entry.source.damageType == Constants.DAMAGE_PURE or not ethereal then
				total = total + entry.damage
			end
		end
		if abilityCount > 0 then
			total = total + procDamage * multiplier
		end
		local sequence = false
		if total < required and abilityCount > 1 and not immune and KillSteal.AbuseReady(procs) then
			local phylacteryRaw = Knowledge.SpecialOrCatalog(nil, Constants.PHYLACTERY_NAME, "bonus_spell_damage")
			total = total + DamageModel.ProcDamage(profile, { { raw = phylacteryRaw } }, victim, magicMultiplier) * multiplier
			sequence = true
		end
		if total >= required then
			local first = ethereal or (sequence and firstAbility) or distinct[1]
			local damage = first.damage * multiplier + (first.source.triggersProc and procDamage * multiplier or 0)
			return { cast = { source = first.source, damage = damage, aim = first.aim }, sequence = sequence }
		end
	end
	if linkensSource and Settings.breakLinkens:Get() then
		return { breakLinkens = linkensSource }
	end
	if approachSource and Settings.killApproach:Get() then
		return { approach = approachSource }
	end
	return nil
end

function KillSteal.BoltTargetable(unit)
	return Entity.IsAlive(unit) and not NPC.IsStructure(unit) and not NPC.IsWard(unit) and not NPC.IsCourier(unit) and not Units.IsUntargetable(unit)
end

function KillSteal.BoltGraph(context, radius)
	local neighbors = {}
	return function(unit)
		local unitIndex = Entity.GetIndex(unit)
		local list = neighbors[unitIndex]
		if list then
			return list
		end
		list = {}
		local position = Units.Position(unit)
		if position then
			for _, candidate in pairs(NPCs.InRadius(position, radius, context.myTeam, Constants.TEAM_ENEMY, false, true)) do
				if Entity.GetIndex(candidate) ~= unitIndex and KillSteal.BoltTargetable(candidate) then
					list[#list + 1] = candidate
				end
			end
		end
		neighbors[unitIndex] = list
		return list
	end
end

function KillSteal.ChainChance(neighborsOf, starter, target, baseDamage, hopFactor, magicMultiplier, required)
	local targetIndex = Entity.GetIndex(target)
	local successes = 0
	for _ = 1, Constants.FADE_BOLT_SIMULATIONS do
		local hit = { [Entity.GetIndex(starter)] = true }
		local current = starter
		for hop = 1, Constants.FADE_BOLT_MAX_HOPS do
			local options = {}
			for _, unit in ipairs(neighborsOf(current)) do
				if not hit[Entity.GetIndex(unit)] then
					options[#options + 1] = unit
				end
			end
			if #options == 0 then
				break
			end
			local nextUnit = options[math.random(#options)]
			local nextIndex = Entity.GetIndex(nextUnit)
			hit[nextIndex] = true
			if nextIndex == targetIndex then
				if baseDamage * hopFactor ^ hop * magicMultiplier >= required then
					successes = successes + 1
				end
				break
			end
			current = nextUnit
		end
	end
	return successes / Constants.FADE_BOLT_SIMULATIONS
end

function KillSteal.TryChain(context, amplification)
	local fadeBolt = NPC.GetAbility(context.me, "rubick_fade_bolt")
	if not fadeBolt or not Orders.CanCast(fadeBolt, context.now) then
		return false
	end
	local radius = Knowledge.EffectiveRadius(context.me, fadeBolt)
	local baseDamage = Abilities.Special(fadeBolt, "damage") * amplification
	if radius <= 0 or baseDamage <= 0 then
		return false
	end
	local reduction = Abilities.Special(fadeBolt, "jump_damage_reduction_pct")
	local hopFactor = reduction > 0 and 1 - reduction / 100 or Constants.FADE_BOLT_BOUNCE_FACTOR
	local range = Abilities.CastRange(context.me, fadeBolt)
	local threshold = Settings.killChainChance:Get() / 100
	local neighborsOf = KillSteal.BoltGraph(context, radius)
	for _, hero in ipairs(context.enemies) do
		local heroPosition = Units.Position(hero)
		local required = DamageModel.Required(hero)
		local magicMultiplier = NPC.GetMagicalArmorDamageMultiplier(hero)
		if heroPosition and context.myPosition:Distance2D(heroPosition) > range and required > 0 and KillSteal.TargetAllowed(hero) and not Units.IsSpellImmune(hero) and baseDamage * hopFactor * magicMultiplier >= required then
			local starters = {}
			for _, unit in pairs(NPCs.InRadius(context.myPosition, range, context.myTeam, Constants.TEAM_ENEMY, false, true)) do
				local unitPosition = Units.Position(unit)
				if unitPosition and KillSteal.BoltTargetable(unit) and not Units.IsSpellImmune(unit) and not NPC.IsLinkensProtected(unit) and unitPosition:Distance2D(heroPosition) <= radius * Constants.FADE_BOLT_MAX_HOPS then
					starters[#starters + 1] = { unit = unit, distance = unitPosition:Distance2D(heroPosition) }
				end
			end
			table.sort(starters, function(first, second)
				return first.distance < second.distance
			end)
			for starterIndex = 1, math.min(#starters, Constants.FADE_BOLT_MAX_STARTERS) do
				local starter = starters[starterIndex].unit
				if KillSteal.ChainChance(neighborsOf, starter, hero, baseDamage, hopFactor, magicMultiplier, required) >= threshold then
					Pending.Add(hero, baseDamage * hopFactor * magicMultiplier, context.now + Abilities.CastPoint(fadeBolt) + Constants.PENDING_GRACE * 4, false, fadeBolt, context.now)
					return Orders.CastTarget(fadeBolt, starter, context.now)
				end
			end
		end
	end
	return false
end

function KillSteal.Commit(context, victim, plan, procs)
	local cast = plan.cast
	local isEthereal = cast.source.etherealAmplification ~= nil
	Pending.Add(victim, cast.damage, context.now + cast.aim.delay + Constants.PENDING_GRACE, isEthereal, cast.source.ability, context.now, isEthereal and context.now + cast.aim.delay + NPC.GetTimeToFace(context.me, victim) or nil)
	if plan.sequence then
		KillSteal.sequence = { victimIndex = Entity.GetIndex(victim), expireTime = context.now + Constants.KILL_SEQUENCE_TIMEOUT }
	end
	if cast.source.triggersProc then
		for _, proc in ipairs(procs) do
			KillSteal.claimedProcs[proc.name] = context.now + cast.aim.delay + Constants.PENDING_GRACE
		end
	end
end

function KillSteal.ExpireSequence(context)
	local sequence = KillSteal.sequence
	if not sequence then
		return
	end
	local alive = false
	for _, hero in ipairs(context.enemies) do
		if Entity.GetIndex(hero) == sequence.victimIndex then
			alive = true
		end
	end
	if not alive or context.now > sequence.expireTime then
		KillSteal.sequence = nil
	end
end

function KillSteal.Tick(context)
	KillSteal.preview = {}
	if not Settings.killSteal:Get() then
		KillSteal.sequence = nil
		return false
	end
	KillSteal.ExpireSequence(context)
	local sources, procs = KillSteal.Sources(context)
	local approachPlan
	if #sources > 0 then
		for _, victim in ipairs(context.enemies) do
			if KillSteal.TargetAllowed(victim) then
				local plan = KillSteal.Plan(context, victim, sources, procs)
				if plan and plan.cast and OrderGate.CanCast(plan.cast.source.ability, context.now) then
					KillSteal.Commit(context, victim, plan, procs)
					return KillSteal.Execute(context, plan.cast.source, victim, plan.cast.aim)
				end
				if plan and plan.breakLinkens and LinkensBreaker.Try(context, victim, plan.breakLinkens.ability) then
					return true
				end
				if plan and plan.approach and not approachPlan then
					approachPlan = { victim = victim, source = plan.approach }
				end
			end
		end
	end
	if Settings.killChain:Get() and KillSteal.TryChain(context, DamageModel.Profile(context).amplification) then
		return true
	end
	if approachPlan then
		return Approach.Reach(context, approachPlan.victim, approachPlan.source.range, { extra = 0, landingMargin = Settings.stealRangeMargin:Get(), safeOnly = not (Combo.IsActive() and Combo.target == approachPlan.victim), purpose = Constants.BLINK_PURPOSE_KILL })
	end
	return AutoSteal.StealToKill(context)
end

function DamageAudit.Begin(context, target)
	if not Settings.damageAudit:Get() or not target then
		DamageAudit.window = nil
		return
	end
	local potential = DamageModel.ComboPotential(context, target)
	DamageAudit.window = { targetIndex = Entity.GetIndex(target), unitName = NPC.GetUnitName(target), predicted = potential.breakdown, predictedTotal = potential.total, observed = {}, endTime = nil, gates = Combo.gates }
end

function DamageAudit.OnHurt(data)
	local window = DamageAudit.window
	if not window or type(data) ~= "table" or type(data.damage) ~= "number" then
		return
	end
	local me = Heroes.GetLocal()
	if not me or Units.Index(data.source) ~= Entity.GetIndex(me) or Units.Index(data.target) ~= window.targetIndex then
		return
	end
	local name = data.ability and Abilities.Name(data.ability) or ""
	if name == "" then
		name = "attack"
	end
	window.observed[name] = (window.observed[name] or 0) + data.damage
end

function DamageAudit.Tick(context)
	local window = DamageAudit.window
	if not window then
		return
	end
	if Combo.IsActive() then
		window.endTime = nil
		return
	end
	if not window.endTime then
		window.endTime = context.now + Constants.AUDIT_GRACE
		return
	end
	if context.now >= window.endTime then
		DamageAudit.Print(window)
		DamageAudit.window = nil
	end
end

function DamageAudit.Line(name, value)
	return string.format("%-32s: %d", name, math.floor(value + 0.5))
end

function DamageAudit.SortedNames(first, second)
	local names, seen = {}, {}
	for _, list in ipairs({ first, second }) do
		for name in pairs(list) do
			if not seen[name] then
				seen[name] = true
				names[#names + 1] = name
			end
		end
	end
	table.sort(names)
	return names
end

function DamageAudit.Print(window)
	print(string.format("%-32s: %s", "audit " .. window.unitName, "predicted observed"))
	local observedTotal = 0
	for _, name in ipairs(DamageAudit.SortedNames(window.predicted, window.observed)) do
		local observed = window.observed[name] or 0
		observedTotal = observedTotal + observed
		print(string.format("%-32s: %d %d", name, math.floor((window.predicted[name] or 0) + 0.5), math.floor(observed + 0.5)))
	end
	print(string.format("%-32s: %d %d", "total", math.floor(window.predictedTotal + 0.5), math.floor(observedTotal + 0.5)))
	DamageAudit.PrintGates(window.gates)
end

function DamageAudit.PrintGates(gates)
	for _, entry in ipairs(Constants.COMBO_CATALOG) do
		local counts = gates[entry.id]
		if counts and not counts.cast then
			local parts = {}
			local informative = false
			for _, reason in ipairs(Constants.GATE_REASONS) do
				if counts[reason] then
					parts[#parts + 1] = reason .. " " .. counts[reason]
					informative = informative or not Constants.GATE_IDLE_REASONS[reason]
				end
			end
			if informative then
				print(string.format("%-32s: %s", "gate " .. entry.id, table.concat(parts, " ")))
			end
		end
	end
end

function DamageAudit.PrintKillSources(context, hero, sources)
	local unitName = NPC.GetUnitName(hero)
	if not Settings.killSteal:Get() then
		print(string.format("%-32s: %s", unitName .. " killsteal", "off"))
		return
	end
	print(DamageAudit.Line(unitName .. " killsteal sources", #sources))
	local position = Units.Position(hero)
	local distance = position and context.myPosition:Distance2D(position) or math.huge
	local profile = DamageModel.Profile(context)
	local magicMultiplier = NPC.GetMagicalArmorDamageMultiplier(hero)
	local immune = Units.IsSpellImmune(hero)
	for _, source in ipairs(sources) do
		local damage = DamageModel.Blocked(source, immune) and 0 or DamageModel.Final(profile, source, hero, magicMultiplier)
		local aim, linkensBlocked = KillSteal.Aim(context, source, hero, distance)
		local status = aim and "reachable" or (linkensBlocked and "linken" or "unreachable")
		print(string.format("%-32s: %d %s", source.name, math.floor(damage + 0.5), status))
	end
end

function DamageAudit.PrintPrediction(context)
	local sources = KillSteal.Sources(context)
	for _, hero in ipairs(context.enemies) do
		local potential = DamageModel.ComboPotential(context, hero)
		local unitName = NPC.GetUnitName(hero)
		print(DamageAudit.Line(unitName .. " required", DamageModel.Required(hero)))
		print(DamageAudit.Line(unitName .. " combo", potential.total))
		for _, name in ipairs(DamageAudit.SortedNames(potential.breakdown, {})) do
			print(DamageAudit.Line(name, potential.breakdown[name]))
		end
		DamageAudit.PrintKillSources(context, hero, sources)
	end
end
function AutoCliff.Reset()
	AutoCliff.pending = {}
end

function AutoCliff.Prune(now)
	for heroIndex, claim in pairs(AutoCliff.pending) do
		if now > claim.issuedAt + Constants.CLIFF_CLAIM_WINDOW then
			AutoCliff.pending[heroIndex] = nil
		end
	end
end

function AutoCliff.Better(candidate, best)
	if not best then
		return true
	end
	if candidate.blocked ~= best.blocked then
		return candidate.blocked
	end
	if candidate.rise ~= best.rise then
		return candidate.rise > best.rise
	end
	return candidate.distance < best.distance
end

function AutoCliff.Find(context, hero, origin, radius)
	local floor = Geometry.Ground(origin.x, origin.y, origin.z).z
	local minimumRise = Settings.cliffRise:Get()
	local best
	for _, fraction in ipairs(Constants.CLIFF_RING_FRACTIONS) do
		for direction = 0, Constants.CLIFF_DIRECTIONS - 1 do
			local angle = direction / Constants.CLIFF_DIRECTIONS * math.pi * 2
			local point = Geometry.Ground(origin.x + math.cos(angle) * radius * fraction, origin.y + math.sin(angle) * radius * fraction, origin.z)
			local rise = point.z - floor
			if rise >= minimumRise and Geometry.IsTraversable(point) and Units.CountNear(context.enemies, point, Constants.CLIFF_ENEMY_CLEARANCE, hero) == 0 then
				local candidate = { point = point, rise = rise, blocked = not Geometry.CanWalk(point, origin), distance = origin:Distance2D(point) }
				if AutoCliff.Better(candidate, best) then
					best = candidate
				end
			end
		end
	end
	return best and best.point or nil
end

function AutoCliff.LandPoint(context, hero, liftCreated, maxDistance)
	local heroIndex = Entity.GetIndex(hero)
	local claim = AutoCliff.pending[heroIndex]
	if not claim then
		return nil
	end
	AutoCliff.pending[heroIndex] = nil
	if liftCreated > claim.issuedAt + Constants.CLIFF_CLAIM_WINDOW then
		return nil
	end
	local origin = Units.Position(hero)
	if not origin then
		return nil
	end
	return AutoCliff.Find(context, hero, origin, maxDistance - Constants.CLIFF_LAND_MARGIN)
end

function AutoCliff.Tick(context)
	AutoCliff.Prune(context.now)
	if not Settings.autoCliff:Get() or Combo.IsActive() or Vendetta.Holds(context) then
		return false
	end
	local telekinesis = NPC.GetAbility(context.me, "rubick_telekinesis")
	if not telekinesis or not Orders.CanCast(telekinesis, context.now) then
		return false
	end
	local maxDistance = Knowledge.UpgradedSpecial(context.me, telekinesis, "max_land_distance")
	local reach = maxDistance - Constants.CLIFF_LAND_MARGIN - Constants.CLIFF_CAST_SLACK
	local range = Abilities.CastRange(context.me, telekinesis)
	local candidates = {}
	for _, hero in ipairs(context.enemies) do
		local position = Units.Position(hero)
		if position and not AutoCliff.pending[Entity.GetIndex(hero)] and not NPC.HasModifier(hero, Constants.TELEKINESIS_MODIFIER) then
			local distance = context.myPosition:Distance2D(position)
			if distance <= range then
				candidates[#candidates + 1] = { hero = hero, position = position, distance = distance }
			end
		end
	end
	table.sort(candidates, function(first, second)
		return first.distance < second.distance
	end)
	for _, candidate in ipairs(candidates) do
		if AutoCliff.Find(context, candidate.hero, candidate.position, reach) and Disabler.Try(context, candidate.hero, { "rubick_telekinesis" }, math.huge) then
			AutoCliff.pending[Entity.GetIndex(candidate.hero)] = { issuedAt = context.now }
			return true
		end
	end
	return false
end

function TelekinesisLand.Reset()
	TelekinesisLand.handled = {}
	TelekinesisLand.preview = nil
	TelekinesisLand.lifts = {}
	TelekinesisLand.repeats = {}
end

function TelekinesisLand.FallDuration(me)
	local telekinesis = NPC.GetAbility(me, "rubick_telekinesis")
	local fallDuration = telekinesis and Abilities.Special(telekinesis, "fall_duration") or 0
	if fallDuration <= 0 then
		return Constants.LIFT_FALL_TIME
	end
	return fallDuration
end

function TelekinesisLand.Track(hero, modifier, fallDuration)
	local heroIndex = Entity.GetIndex(hero)
	local created = Modifier.GetCreationTime(modifier)
	local lift = TelekinesisLand.lifts[heroIndex]
	if not lift or lift.created ~= created then
		local origin = Units.Position(hero)
		lift = { created = created, hero = hero, origin = origin, point = origin, decided = false }
		TelekinesisLand.lifts[heroIndex] = lift
	end
	lift.landTime = Modifier.GetDieTime(modifier)
	lift.fallStart = lift.landTime - fallDuration
	lift.stunEnd = lift.landTime
	lift.expireTime = lift.landTime + Constants.LIFT_MEMORY
	return lift
end

function TelekinesisLand.OwnModifier(hero, myIndex)
	local modifier = NPC.GetModifier(hero, Constants.TELEKINESIS_MODIFIER)
	if modifier and Units.Index(Modifier.GetCaster(modifier)) == myIndex then
		return modifier
	end
	return nil
end

function TelekinesisLand.Observe(context)
	local fallDuration = TelekinesisLand.FallDuration(context.me)
	local myIndex = Entity.GetIndex(context.me)
	local seen = {}
	for _, hero in ipairs(context.enemies) do
		local modifier = TelekinesisLand.OwnModifier(hero, myIndex)
		if modifier then
			seen[Entity.GetIndex(hero)] = true
			TelekinesisLand.Track(hero, modifier, fallDuration)
		end
	end
	for heroIndex, lift in pairs(TelekinesisLand.lifts) do
		if not seen[heroIndex] and context.now > (lift.expireTime or 0) then
			TelekinesisLand.lifts[heroIndex] = nil
		end
	end
end

function TelekinesisLand.Decide(lift, point)
	lift.point = point or lift.origin
	lift.decided = true
end

function TelekinesisLand.FinalPoint(lift, now)
	if lift.decided or now >= lift.fallStart then
		return lift.point
	end
	return nil
end

function TelekinesisLand.SettleTime(lift, now)
	local point = TelekinesisLand.FinalPoint(lift, now)
	if point and lift.origin and point:Distance2D(lift.origin) <= Constants.LIFT_POINT_TOLERANCE then
		return lift.landTime
	end
	return lift.fallStart
end

function TelekinesisLand.Flight(unit, now)
	local lift = TelekinesisLand.lifts[Units.Index(unit)]
	if lift and lift.landTime and now < lift.landTime then
		return { fallStart = lift.fallStart, landTime = lift.landTime, settle = TelekinesisLand.SettleTime(lift, now), point = TelekinesisLand.FinalPoint(lift, now), holding = true }
	end
	local entry = Effects.PendingLift(unit, now)
	if entry and not (lift and lift.created >= entry.start - Constants.EFFECT_CONFIRM_WINDOW) then
		local fallStart = entry.finish - Constants.LIFT_FALL_TIME
		return { fallStart = fallStart, landTime = entry.finish, settle = fallStart, point = nil, holding = entry.start <= now + Constants.EFFECT_CONFIRM_WINDOW }
	end
	return nil
end

function TelekinesisLand.Airborne(hero, now, delay)
	local lift = TelekinesisLand.lifts[Units.Index(hero)]
	if lift and lift.landTime then
		return now + delay < lift.landTime - Constants.LANDING_EARLY_TOLERANCE
	end
	return Effects.PendingLift(hero, now + delay + Constants.LANDING_EARLY_TOLERANCE) ~= nil
end

function TelekinesisLand.AllyAnchor(context, origin)
	local sumX, sumY, count = 0, 0, 0
	for _, hero in ipairs(context.allies) do
		local position = Units.Position(hero)
		if position and position:Distance2D(origin) <= Constants.ALLY_ANCHOR_RADIUS then
			sumX, sumY, count = sumX + position.x, sumY + position.y, count + 1
		end
	end
	if count == 0 then
		return nil
	end
	return Vector(sumX / count, sumY / count, origin.z)
end

function TelekinesisLand.TowerAnchor(context, origin)
	local nearest, nearestDistance
	for _, tower in pairs(Towers.GetAll()) do
		local position = Units.Position(tower)
		if position and Entity.IsAlive(tower) and Entity.IsSameTeam(tower, context.me) then
			local distance = position:Distance2D(origin)
			if not nearest or distance < nearestDistance then
				nearest, nearestDistance = position, distance
			end
		end
	end
	return nearest
end

function TelekinesisLand.Candidates(origin, maxDistance)
	local candidates = { origin }
	for _, fraction in ipairs({ 0.5, 1.0 }) do
		for direction = 0, Constants.LAND_DIRECTIONS - 1 do
			local angle = direction / Constants.LAND_DIRECTIONS * math.pi * 2
			candidates[#candidates + 1] = Vector(origin.x + math.cos(angle) * maxDistance * fraction, origin.y + math.sin(angle) * maxDistance * fraction, origin.z)
		end
	end
	return candidates
end

function TelekinesisLand.ClosestTo(candidates, anchor)
	local best, bestDistance
	for _, candidate in ipairs(candidates) do
		local distance = candidate:Distance2D(anchor)
		if not best or distance < bestDistance then
			best, bestDistance = candidate, distance
		end
	end
	return best
end

function TelekinesisLand.ChooseEnemyPoint(context, hero, maxDistance, stunRadius)
	local origin = Units.Position(hero)
	if not origin then
		return nil
	end
	local candidates = TelekinesisLand.Candidates(origin, maxDistance)
	local preferred = TelekinesisLand.ModePoint(context, hero, origin, candidates, stunRadius)
	return TelekinesisLand.FitMines(context, candidates, preferred) or preferred
end

function TelekinesisLand.FitMines(context, candidates, preferred)
	for _, entry in ipairs(StolenLedger.entries) do
		local shape = Orders.IsReady(entry.ability, context.now) and StolenCaster.Shape(context.me, entry.ability)
		if shape and shape.kind == "chargePattern" and shape.spacing > 0 then
			local anchor = preferred or context.myPosition
			local best, bestCount, bestDistance
			for _, candidate in ipairs(candidates) do
				local _, count = ChargePattern.Choose(context, candidate, shape, {})
				local distance = candidate:Distance2D(anchor)
				if not best or count > bestCount or (count == bestCount and distance < bestDistance) then
					best, bestCount, bestDistance = candidate, count, distance
				end
			end
			if best and bestCount > 0 then
				return best
			end
		end
	end
	return nil
end

function TelekinesisLand.ModePoint(context, hero, origin, candidates, stunRadius)
	local mode = Settings.landMode:Get()
	if mode == Constants.LAND_MODE_STOLEN_AREA or Settings.landPreferStolenArea:Get() then
		local center = StolenCaster.ReadyAreaCenter(context, hero)
		if center then
			return TelekinesisLand.ClosestTo(candidates, center)
		end
		if mode == Constants.LAND_MODE_STOLEN_AREA then
			mode = Constants.LAND_MODE_ENEMIES
		end
	end
	if mode == Constants.LAND_MODE_ENEMIES then
		local best, bestCount = nil, -1
		for _, candidate in ipairs(candidates) do
			local count = Units.CountNear(context.enemies, candidate, stunRadius, hero)
			if count > bestCount then
				best, bestCount = candidate, count
			end
		end
		if bestCount >= Settings.landMinimumEnemies:Get() then
			return best
		end
		mode = Constants.LAND_MODE_ALLIES
	end
	if mode == Constants.LAND_MODE_ALLIES then
		local anchor = TelekinesisLand.AllyAnchor(context, origin)
		if anchor then
			return TelekinesisLand.ClosestTo(candidates, anchor)
		end
	end
	local tower = TelekinesisLand.TowerAnchor(context, origin)
	if tower then
		return TelekinesisLand.ClosestTo(candidates, tower)
	end
	return nil
end

function TelekinesisLand.ChooseAllyPoint(context, ally, maxDistance)
	local origin = Units.Position(ally)
	if not origin then
		return nil
	end
	local threats = Threat.Build(context)
	local best, bestDanger
	for _, candidate in ipairs(TelekinesisLand.Candidates(origin, maxDistance)) do
		local danger = SafeLanding.Danger(candidate, threats, 0)
		if not best or danger < bestDanger then
			best, bestDanger = candidate, danger
		end
	end
	return best
end

function TelekinesisLand.Reachable(origin, point, maxDistance)
	if not point or not origin or maxDistance <= 0 or origin:Distance2D(point) <= maxDistance then
		return point
	end
	return origin:Extend2D(point, maxDistance)
end

function TelekinesisLand.Leaving(lift, now)
	if not lift.origin or not lift.landTime or now >= lift.landTime then
		return false
	end
	local point = TelekinesisLand.FinalPoint(lift, now)
	if point then
		return point:Distance2D(lift.origin) > Constants.LIFT_POINT_TOLERANCE
	end
	return Settings.autoLand:Get()
end

function TelekinesisLand.CastLeavesSpot(me, order, now)
	if order.order ~= Constants.ORDER_CAST_POSITION or not order.position or not order.ability then
		return false
	end
	local okStolen, stolen = pcall(Ability.IsStolen, order.ability)
	local origin = Units.Position(me)
	if not okStolen or not stolen or not origin then
		return false
	end
	local shape = StolenCaster.Shape(me, order.ability)
	local directionX, directionY, length = Geometry.Direction(origin, order.position)
	for _, lift in pairs(TelekinesisLand.lifts) do
		if TelekinesisLand.Leaving(lift, now) then
			local point = TelekinesisLand.FinalPoint(lift, now)
			if not (point and order.position:Distance2D(point) <= Constants.LIFT_SPOT_RADIUS) then
				if order.position:Distance2D(lift.origin) <= Constants.LIFT_SPOT_RADIUS then
					return true
				end
				if shape and shape.kind == "line" and length > 0 then
					local along, across = Geometry.PointToSegment(origin, directionX, directionY, math.max(length, shape.length or 0), lift.origin)
					if along > 0 and across <= (shape.lineRadius or 0) + Constants.LIFT_SPOT_RADIUS * 0.5 then
						return true
					end
				end
			end
		end
	end
	return false
end

function TelekinesisLand.MarkManual(context, point)
	local myIndex = Entity.GetIndex(context.me)
	local fallDuration = TelekinesisLand.FallDuration(context.me)
	local telekinesis = NPC.GetAbility(context.me, "rubick_telekinesis")
	local maxDistance = telekinesis and Knowledge.UpgradedSpecial(context.me, telekinesis, "max_land_distance") or 0
	for _, group in ipairs({ { list = context.enemies, tracked = true }, { list = context.allies, tracked = false } }) do
		for _, hero in ipairs(group.list) do
			local modifier = TelekinesisLand.OwnModifier(hero, myIndex)
			if modifier then
				local heroIndex = Entity.GetIndex(hero)
				TelekinesisLand.handled[heroIndex] = Modifier.GetCreationTime(modifier)
				TelekinesisLand.repeats[heroIndex] = nil
				if group.tracked then
					local lift = TelekinesisLand.Track(hero, modifier, fallDuration)
					TelekinesisLand.Decide(lift, TelekinesisLand.Reachable(lift.origin, point, maxDistance))
				end
			end
		end
	end
end

function TelekinesisLand.RepeatLand(context, land)
	for heroIndex, planned in pairs(TelekinesisLand.repeats) do
		local modifier = NPC.GetModifier(planned.hero, Constants.TELEKINESIS_MODIFIER)
		local lift = TelekinesisLand.lifts[heroIndex]
		if not modifier or Modifier.GetCreationTime(modifier) ~= planned.created or not lift or context.now >= (lift.fallStart or 0) - Constants.LAND_REPEAT_MARGIN then
			TelekinesisLand.repeats[heroIndex] = nil
		elseif context.now >= planned.dueTime then
			TelekinesisLand.repeats[heroIndex] = nil
			return Orders.CastPosition(land, planned.point, context.now)
		end
	end
	return false
end

function TelekinesisLand.Tick(context)
	local land = NPC.GetAbility(context.me, "rubick_telekinesis_land")
	local telekinesis = NPC.GetAbility(context.me, "rubick_telekinesis")
	if not land or not telekinesis or not Orders.CanCast(land, context.now) then
		return false
	end
	local maxDistance = Knowledge.UpgradedSpecial(context.me, telekinesis, "max_land_distance")
	local stunRadius = Knowledge.EffectiveRadius(context.me, telekinesis)
	if maxDistance <= 0 then
		return false
	end
	local myIndex = Entity.GetIndex(context.me)
	if TelekinesisLand.RepeatLand(context, land) then
		return true
	end
	for _, group in ipairs({ { list = context.enemies, ally = false }, { list = context.allies, ally = true } }) do
		for _, hero in ipairs(group.list) do
			local modifier = TelekinesisLand.OwnModifier(hero, myIndex)
			if modifier then
				local heroIndex = Entity.GetIndex(hero)
				local creationTime = Modifier.GetCreationTime(modifier)
				if TelekinesisLand.handled[heroIndex] ~= creationTime then
					TelekinesisLand.handled[heroIndex] = creationTime
					local point
					if group.ally then
						point = TelekinesisLand.ChooseAllyPoint(context, hero, maxDistance)
					else
						point = AutoCliff.LandPoint(context, hero, creationTime, maxDistance)
						if point then
							TelekinesisLand.Decide(TelekinesisLand.Track(hero, modifier, TelekinesisLand.FallDuration(context.me)), point)
						elseif Settings.autoLand:Get() then
							point = TelekinesisLand.ChooseEnemyPoint(context, hero, maxDistance, stunRadius)
							TelekinesisLand.Decide(TelekinesisLand.Track(hero, modifier, TelekinesisLand.FallDuration(context.me)), point)
						end
					end
					if point then
						TelekinesisLand.preview = { point = point, radius = stunRadius, expireTime = Modifier.GetDieTime(modifier) }
						TelekinesisLand.repeats[heroIndex] = { hero = hero, point = point, created = creationTime, dueTime = context.now + Constants.LAND_REPEAT_DELAY }
						return Orders.CastPosition(land, point, context.now)
					end
				end
			end
		end
	end
	return false
end

function Effects.Reset()
	Effects.pending = {}
end

function Effects.Duration(ability, profile)
	return Abilities.FirstSpecial(ability, profile.durationKeys)
end

function Effects.Owner(ability)
	local ok, owner = pcall(Ability.GetOwner, ability)
	if ok then
		return owner
	end
	return nil
end

function Effects.Add(hero, profile, start, duration, name, issuedAt)
	local heroIndex = Units.Index(hero)
	if not heroIndex or duration <= 0 then
		return
	end
	local list = Effects.pending[heroIndex]
	if not list then
		list = {}
		Effects.pending[heroIndex] = list
	end
	list[#list + 1] = { hero = hero, name = name, kind = profile.kind, still = profile.still == true, disable = profile.disable == true, invulnerable = profile.invulnerable == true, start = start, finish = start + duration, point = Units.Position(hero), confirmed = false, issuedAt = issuedAt }
end

function Effects.Record(ability, target, position, now)
	local name = Abilities.Name(ability)
	local profile = Knowledge.EffectProfile(name)
	if not profile then
		return
	end
	local duration = Effects.Duration(ability, profile)
	local owner = Effects.Owner(ability)
	local start = now + Abilities.CastPoint(ability) + OrderGate.Latency()
	if target then
		if (owner and Entity.IsSameTeam(target, owner)) or NPC.IsLinkensProtected(target) then
			return
		end
		Effects.Add(target, profile, start, duration, name, now)
		return
	end
	if not position or not owner then
		return
	end
	local radius = Knowledge.EffectiveRadius(owner, ability)
	local landing = start + Knowledge.Delay(ability)
	for _, hero in pairs(Heroes.GetAll()) do
		local heroPosition = Units.Position(hero)
		if heroPosition and not Entity.IsSameTeam(hero, owner) and Entity.IsAlive(hero) and not Entity.IsDormant(hero) and heroPosition:Distance2D(position) <= radius then
			Effects.Add(hero, profile, landing, duration, name, now)
		end
	end
end

function Effects.CancelCast(cast)
	local name = cast.abilityName
	for heroIndex, list in pairs(Effects.pending) do
		for index = #list, 1, -1 do
			if list[index].name == name and list[index].issuedAt == cast.issuedAt then
				table.remove(list, index)
			end
		end
		if #list == 0 then
			Effects.pending[heroIndex] = nil
		end
	end
end

function Effects.Confirmed(entry)
	if entry.kind == "lift" then
		return NPC.HasModifier(entry.hero, Constants.TELEKINESIS_MODIFIER)
	end
	if entry.kind == "stun" and not Abilities.IsItemName(entry.name) then
		for _, controlState in ipairs(Constants.CONTROL_STATES) do
			if Units.HasState(entry.hero, controlState) then
				return true
			end
		end
		return false
	end
	local stateName = Constants.EFFECT_STATES[entry.kind]
	if not stateName then
		return true
	end
	return Units.HasState(entry.hero, stateName)
end

function Effects.Refine(entry)
	if entry.kind ~= "stun" or Abilities.IsItemName(entry.name) then
		return
	end
	entry.still = Units.HasAnyState(entry.hero, Constants.STILL_STATES)
	entry.disable = Units.HasAnyState(entry.hero, Constants.DISABLE_STATES)
end

function Effects.Observe(context)
	for heroIndex, list in pairs(Effects.pending) do
		for index = #list, 1, -1 do
			local entry = list[index]
			if context.now > entry.finish or not Entity.IsAlive(entry.hero) or (entry.confirmed and not Effects.Confirmed(entry)) then
				table.remove(list, index)
			elseif not entry.confirmed and context.now > entry.start + Constants.EFFECT_CONFIRM_WINDOW then
				if Effects.Confirmed(entry) then
					entry.confirmed = true
					Effects.Refine(entry)
				else
					table.remove(list, index)
				end
			end
		end
		if #list == 0 then
			Effects.pending[heroIndex] = nil
		end
	end
end

function Effects.Remaining(unit, now, field, startLimit)
	local list = Effects.pending[Units.Index(unit)]
	local remaining = 0
	if list then
		for _, entry in ipairs(list) do
			if entry[field] and (startLimit == false or entry.start <= now + Constants.EFFECT_CONFIRM_WINDOW) then
				remaining = math.max(remaining, entry.finish - now)
			end
		end
	end
	return remaining
end

function Effects.HasMark(hero, now)
	local list = Effects.pending[Units.Index(hero)]
	if list then
		for _, entry in ipairs(list) do
			if entry.kind == "mark" and entry.finish > now then
				return true
			end
		end
	end
	return false
end

function Effects.PendingLift(hero, time)
	local list = Effects.pending[Units.Index(hero)]
	local found
	if list then
		for _, entry in ipairs(list) do
			if entry.kind == "lift" and entry.finish > time and (not found or entry.finish > found.finish) then
				found = entry
			end
		end
	end
	return found
end

function Effects.Windows(hero, now)
	local windows = {}
	local list = Effects.pending[Units.Index(hero)]
	local position = Units.Position(hero)
	if not list or not position then
		return windows
	end
	for _, entry in ipairs(list) do
		if entry.kind == "mark" then
			windows[#windows + 1] = { point = entry.point, from = entry.finish, to = entry.finish, mark = true }
		elseif entry.still and entry.kind ~= "lift" then
			windows[#windows + 1] = { point = position, from = entry.invulnerable and entry.finish or math.max(entry.start, now), to = entry.finish }
		end
	end
	return windows
end

function DelayedStrike.Hold(windows, window, holdUntil)
	if window.from >= holdUntil then
		return
	end
	if window.to > holdUntil then
		window.to = holdUntil
		window.noEscape = true
	end
	windows[#windows + 1] = window
end

function DelayedStrike.Windows(context, hero, anySource)
	local windows = {}
	local position = Units.Position(hero)
	local hooked = position ~= nil and NPC.HasModifier(hero, Constants.HOOK_MODIFIER)
	if not hooked and Skillshots.PullIncoming(hero, context.now) then
		return windows
	end
	local lift = TelekinesisLand.lifts[Units.Index(hero)]
	if lift and lift.landTime and context.now < (lift.expireTime or 0) then
		local point = TelekinesisLand.FinalPoint(lift, context.now)
		if point then
			windows[#windows + 1] = { point = point, from = lift.landTime, to = lift.landTime, origin = lift.origin }
		end
		local settle = TelekinesisLand.SettleTime(lift, context.now)
		if lift.origin and context.now < settle then
			windows[#windows + 1] = { point = lift.origin, from = context.now, to = settle, noEscape = settle < lift.landTime, controlWasted = true }
		end
	end
	local flight = not lift and TelekinesisLand.Flight(hero, context.now)
	local holdUntil = flight and flight.settle or math.huge
	for _, window in ipairs(Effects.Windows(hero, context.now)) do
		if window.mark then
			windows[#windows + 1] = window
		else
			DelayedStrike.Hold(windows, window, holdUntil)
		end
	end
	hooked = hooked and not lift
	if hooked then
		local arrival = Skillshots.HookArrival(context, hero)
		if arrival then
			local reach = context.now + position:Distance2D(arrival) / Constants.HOOK_DRAG_SPEED
			windows[#windows + 1] = { point = arrival, from = reach, to = reach }
		end
	end
	if anySource and position and not lift then
		if not hooked then
			local still = Units.ActiveStateRemaining(hero, Constants.STILL_STATES)
			if still > 0 then
				DelayedStrike.Hold(windows, { point = position, from = context.now, to = context.now + math.min(still, Constants.MAX_PREDICTION_TIME) }, holdUntil)
			end
		end
		for _, name in ipairs(Constants.CYCLONE_MODIFIERS) do
			local modifier = NPC.GetModifier(hero, name)
			local ok, dieTime = pcall(Modifier.GetDieTime, modifier)
			if modifier and ok and type(dieTime) == "number" and dieTime > context.now then
				windows[#windows + 1] = { point = position, from = dieTime, to = dieTime }
			end
		end
	end
	return DelayedStrike.AfterInvulnerability(context, hero, windows)
end

function DelayedStrike.AfterInvulnerability(context, hero, windows)
	local shielded = Units.ActiveStateRemaining(hero, Constants.INVULNERABLE_STATES)
	if shielded <= 0 then
		return windows
	end
	local shieldEnd = context.now + shielded
	local open = {}
	for _, window in ipairs(windows) do
		if window.to >= shieldEnd - Constants.LANDING_EARLY_TOLERANCE then
			window.from = math.max(window.from, shieldEnd)
			open[#open + 1] = window
		end
	end
	return open
end

function DelayedStrike.ImpactTime(context, ability, shape, window, hero)
	local distance = context.myPosition:Distance2D(window.point)
	local start = Abilities.CastPoint(ability) + NPC.GetTimeToFacePosition(context.me, window.point)
	if shape.kind == "line" then
		if not window.origin or distance > shape.range or (shape.speed or 0) <= 0 then
			return nil
		end
		local travel = (shape.delay or 0) + distance / shape.speed
		if shape.firstHit then
			local directionX, directionY = Geometry.Direction(context.myPosition, window.point)
			local crossesLift = KillSteal.OnPath(context.myPosition, directionX, directionY, distance, window.origin, shape.lineRadius + NPC.GetHullRadius(hero) + Constants.LINE_BLOCK_MARGIN)
			if crossesLift or KillSteal.LineBlocked(context, context.myPosition, window.point, shape.lineRadius, hero, shape.blockers, { delay = start, speed = shape.speed }) then
				return nil
			end
		end
		return context.now + start + travel
	end
	if shape.kind ~= "globalPoint" and shape.kind ~= "circlePoint" then
		return nil
	end
	if shape.kind == "circlePoint" and distance > shape.range + shape.radius * 0.5 then
		return nil
	end
	if shape.persist then
		local begin = context.now + start + (shape.delay or 0)
		local covered = math.min(begin + shape.persist, DelayedStrike.Latest(hero, shape, window)) - math.max(begin, window.from)
		if covered < shape.persist * Constants.PERSIST_COVER_FRACTION then
			return nil
		end
		return math.max(begin, window.from)
	end
	if (shape.delay or 0) <= 0 then
		return nil
	end
	return context.now + start + shape.delay
end

function DelayedStrike.Latest(hero, shape, window)
	if window.noEscape then
		return window.to
	end
	return window.to + DelayedStrike.Escape(hero, shape)
end

function DelayedStrike.Fits(entry, shape, window, hero, impactTime)
	if impactTime < window.from - Constants.LANDING_EARLY_TOLERANCE or impactTime > DelayedStrike.Latest(hero, shape, window) then
		return false
	end
	if not Knowledge.IsControl(entry.name) then
		return true
	end
	return not window.controlWasted and impactTime >= window.to - Constants.CHAIN_EARLY_WINDOW
end

function DelayedStrike.Escape(hero, shape)
	local ok, speed = pcall(NPC.GetMoveSpeed, hero)
	if not ok or type(speed) ~= "number" then
		speed = 0
	end
	local radius = shape.kind == "line" and shape.lineRadius or (shape.radius or 0)
	return Constants.LANDING_REACTION + radius / math.max(speed, Constants.STATIONARY_MIN_SPEED)
end

function DelayedStrike.Worth(hero)
	return Entity.IsAlive(hero) and not Entity.IsDormant(hero) and DamageModel.Required(hero) > 0
end

function DelayedStrike.TryHero(context, hero, anySource)
	if not DelayedStrike.Worth(hero) then
		return false
	end
	local windows = DelayedStrike.Windows(context, hero, anySource)
	if #windows == 0 then
		return false
	end
	for _, entry in ipairs(StolenLedger.entries) do
		local ability = entry.ability
		if Knowledge.IsOffensive(entry.name) and Orders.CanCast(ability, context.now) then
			local shape = StolenCaster.Shape(context.me, ability)
			for _, window in ipairs(windows) do
				local impactTime = shape and DelayedStrike.ImpactTime(context, ability, shape, window, hero)
				if impactTime and DelayedStrike.Fits(entry, shape, window, hero, impactTime) then
					Skillshots.Track(hero, impactTime, false)
					if shape.cataclysm and StolenCaster.CataclysmWorth(context, shape, impactTime - context.now, hero) then
						return StolenCaster.CastCataclysm(context, ability)
					end
					Orders.CastPosition(ability, window.point, context.now)
					CastGuard.Watch(ability, { lifeOf = hero }, context.now)
					return true
				end
			end
		end
	end
	return false
end

function DelayedStrike.Tick(context)
	if not Settings.landingStrike:Get() or Vendetta.Holds(context) then
		return false
	end
	local anySource = Settings.playWithAllies:Get()
	for _, hero in ipairs(context.enemies) do
		if DelayedStrike.TryHero(context, hero, anySource) then
			return true
		end
	end
	return false
end

function Skillshots.Reset()
	Skillshots.inFlight = {}
	Skillshots.hookOrigin = nil
	Skillshots.allyHookOrigins = {}
end

function Skillshots.ObserveHooks(context)
	for _, entry in ipairs(StolenLedger.entries) do
		if Constants.PULL_TO_CASTER[entry.name] then
			local sinceUse = Abilities.SinceLastUse(entry.ability)
			if sinceUse >= 0 and sinceUse <= Constants.HOOK_PULL_WINDOW then
				local castTime = context.now - sinceUse
				local origin = Skillshots.hookOrigin
				if not origin or math.abs(origin.time - castTime) > Constants.HOOK_ORIGIN_TOLERANCE then
					Skillshots.hookOrigin = { position = context.myPosition, time = castTime }
				end
			end
		end
	end
	for _, ally in ipairs(context.allies) do
		for name in pairs(Constants.PULL_TO_CASTER) do
			local ability = NPC.GetAbility(ally, name)
			local sinceUse = ability and Abilities.SinceLastUse(ability) or -1
			if sinceUse >= 0 and sinceUse <= Constants.HOOK_PULL_WINDOW then
				local allyIndex = Entity.GetIndex(ally)
				local castTime = context.now - sinceUse
				local origin = Skillshots.allyHookOrigins[allyIndex]
				if not origin or math.abs(origin.time - castTime) > Constants.HOOK_ORIGIN_TOLERANCE then
					Skillshots.allyHookOrigins[allyIndex] = { position = Units.Position(ally), time = castTime }
				end
			end
		end
	end
end

function Skillshots.Drag(unit, now)
	local modifier = NPC.GetModifier(unit, Constants.HOOK_MODIFIER)
	local position = Units.Position(unit)
	if not modifier or not position then
		return nil
	end
	local okCaster, caster = pcall(Modifier.GetCaster, modifier)
	local casterIndex = okCaster and Units.Index(caster) or nil
	if not casterIndex then
		return nil
	end
	local me = Heroes.GetLocal()
	local origin = Skillshots.allyHookOrigins[casterIndex]
	if me and casterIndex == Entity.GetIndex(me) then
		origin = Skillshots.hookOrigin
	end
	local arrival = Units.Position(caster)
	if origin and origin.position and now - origin.time <= Constants.HOOK_PULL_WINDOW then
		arrival = origin.position
	end
	if not arrival then
		return nil
	end
	return { arrival = arrival, arriveTime = now + position:Distance2D(arrival) / Constants.HOOK_DRAG_SPEED }
end

function Skillshots.HookArrival(context, target)
	local modifier = NPC.GetModifier(target, Constants.HOOK_MODIFIER)
	local okCaster, caster = pcall(Modifier.GetCaster, modifier)
	local casterIndex = modifier and okCaster and Units.Index(caster) or nil
	if casterIndex and casterIndex ~= Entity.GetIndex(context.me) then
		if not Settings.playWithAllies:Get() or not Entity.IsSameTeam(caster, context.me) then
			return nil
		end
		local drag = Skillshots.Drag(target, context.now)
		return drag and drag.arrival
	end
	local origin = Skillshots.hookOrigin
	local recent = origin ~= nil and context.now - origin.time <= Constants.HOOK_PULL_WINDOW
	if Skillshots.PulledToward(context, target) then
		return recent and origin.position or context.myPosition
	end
	local position = Units.Position(target)
	if recent and position and position:Distance2D(origin.position) <= Constants.HOOK_ARRIVAL_RADIUS then
		return origin.position
	end
	return nil
end

function Skillshots.Pulls(name)
	return Constants.DISPLACEMENT_ABILITIES[name] == true
end

function Skillshots.Track(target, impactTime, pulls)
	local index = Units.Index(target)
	if not index then
		return
	end
	local entry = Skillshots.inFlight[index]
	if not entry then
		entry = { strike = -math.huge, pull = -math.huge }
		Skillshots.inFlight[index] = entry
	end
	if pulls then
		entry.pull = math.max(entry.pull, impactTime)
	else
		entry.strike = math.max(entry.strike, impactTime)
	end
end

function Skillshots.PendingImpact(target, now, field)
	local entry = Skillshots.inFlight[Units.Index(target)]
	local impactTime = entry and entry[field]
	if impactTime and now <= impactTime + Constants.SKILLSHOT_MARGIN then
		return impactTime
	end
	return nil
end

function Skillshots.PullIncoming(target, now)
	return Skillshots.PendingImpact(target, now, "pull") ~= nil
end

function Skillshots.MoveDelay(context, ability, name, target)
	local position = Units.Position(target)
	local delay = Abilities.CastPoint(ability) + (position and NPC.GetTimeToFacePosition(context.me, position) or 0)
	if name == "rubick_telekinesis" then
		return delay + Abilities.Special(ability, "lift_duration") - TelekinesisLand.FallDuration(context.me)
	end
	local speed = Knowledge.Speed(ability)
	if speed > 0 and position then
		delay = delay + context.myPosition:Distance2D(position) / speed
	end
	return delay
end

function Skillshots.LiftsAtArrival(context, target, ability, name)
	if name ~= "rubick_telekinesis" then
		return false
	end
	local drag = Skillshots.Drag(target, context.now)
	return drag ~= nil and context.now + Abilities.CastPoint(ability) + OrderGate.Latency() >= drag.arriveTime - Constants.DRAG_ARRIVAL_TOLERANCE
end

function Skillshots.BlocksDisplacement(context, target, ability, name)
	if Skillshots.PullIncoming(target, context.now) then
		return true
	end
	if NPC.HasModifier(target, Constants.HOOK_MODIFIER) and not Skillshots.LiftsAtArrival(context, target, ability, name) then
		return true
	end
	local strike = Skillshots.PendingImpact(target, context.now, "strike")
	return strike ~= nil and context.now + Skillshots.MoveDelay(context, ability, name, target) < strike + Constants.SKILLSHOT_MARGIN
end

function Skillshots.PulledToward(context, target)
	if NPC.HasModifier(target, Constants.HOOK_MODIFIER) then
		return true
	end
	local entry = Skillshots.inFlight[Units.Index(target)]
	local impactTime = entry and entry.pull
	local position = Units.Position(target)
	if not impactTime or not position or context.now < impactTime - Constants.SKILLSHOT_MARGIN or context.now > impactTime + Constants.HOOK_PULL_WINDOW then
		return false
	end
	local velocity = Units.Velocity(target)
	local speed = math.sqrt(velocity.x * velocity.x + velocity.y * velocity.y)
	if speed < Constants.PULL_MIN_SPEED then
		return false
	end
	local towardX, towardY = Geometry.Direction(position, context.myPosition)
	return (velocity.x * towardX + velocity.y * towardY) / speed >= Constants.PULL_ANGLE_COSINE
end

function Disabler.TryStolen(context, hero)
	for _, entry in ipairs(StolenLedger.entries) do
		if Knowledge.IsControl(entry.name) and Orders.CanCast(entry.ability, context.now) then
			local plan = StolenCaster.Plan(context, entry.ability, { target = hero, minimum = 1, allowBlink = false })
			if plan then
				return StolenCaster.Execute(context, entry.ability, plan, { target = hero })
			end
		end
	end
	return false
end

function Disabler.Try(context, hero, responseIds, deadline)
	local position = Units.Position(hero)
	if not position or NPC.IsLinkensProtected(hero) or Units.IsUntargetable(hero) then
		return false
	end
	local distance = context.myPosition:Distance2D(position)
	local reaction = Settings.interruptReaction:Get() / 1000
	for _, id in ipairs(responseIds) do
		if id == "stolen" then
			if Disabler.TryStolen(context, hero) then
				return true
			end
		else
			local entry = Constants.DISABLE_BY_ID[id]
			local ability = Resolve(context.me, id)
			local valid = entry ~= nil and ability ~= nil and Orders.CanCast(ability, context.now) and distance <= Abilities.CastRange(context.me, ability)
			if valid and not entry.piercesImmunity and Units.IsMagicImmune(hero) then
				valid = false
			end
			if valid and Settings.shieldRespect:Get() and Shields.ReflectRemaining(hero, context.now) > 0 then
				valid = false
			end
			if valid and id == "rubick_telekinesis" and NPC.HasAnyModifier(hero, Constants.TELEKINESIS_BLOCKING_MODIFIERS) then
				valid = false
			end
			if valid then
				local needed = Abilities.CastPoint(ability) + NPC.GetTimeToFace(context.me, hero) + reaction
				if context.now + needed <= deadline then
					return Orders.CastTarget(ability, hero, context.now)
				end
			end
		end
	end
	return false
end

function Interrupt.Deadline(context, hero, animationAbility, animationCastPoint)
	if Settings.interruptChannels:Get() then
		if Settings.interruptTeleports:Get() and NPC.HasAnyModifier(hero, Constants.TELEPORT_MODIFIERS) then
			return math.huge
		end
		if NPC.IsChannellingAbility(hero) then
			if Settings.interruptAnyChannel:Get() then
				return math.huge
			end
			local channelled = NPC.GetChannellingAbility(hero)
			if channelled and Settings.interruptCastList:Get(Abilities.Name(channelled)) then
				return math.huge
			end
		end
	end
	if not Settings.interruptCasts:Get() then
		return nil
	end
	for _, name in ipairs(Settings.interruptCastList:ListEnabled()) do
		local ability = NPC.GetAbility(hero, name)
		if ability and Abilities.IsInPhase(ability) then
			return Ability.GetCastStartTime(ability) + Abilities.CastPoint(ability)
		end
	end
	if animationAbility and Settings.interruptCastList:Get(Abilities.Name(animationAbility)) then
		return context.now + animationCastPoint
	end
	return nil
end

function Interrupt.SyncCastList(me)
	local items, seen = {}, {}
	for _, hero in pairs(Heroes.GetAll()) do
		if not Entity.IsSameTeam(hero, me) and not NPC.IsIllusion(hero) then
			for slot = 0, Constants.MAX_ABILITY_SLOT do
				local ability = NPC.GetAbilityByIndex(hero, slot)
				local name = ability and Abilities.Name(ability) or ""
				if name ~= "" and not seen[name] and not Abilities.HasBehavior(ability, Constants.BEHAVIOR_PASSIVE) and (Knowledge.IsControl(name) or Knowledge.IsUltimate(name) or Abilities.HasBehavior(ability, Constants.BEHAVIOR_CHANNELLED)) then
					seen[name] = true
					items[#items + 1] = { name, SpellIcon(name), true }
				end
			end
		end
	end
	if #items > 0 then
		pcall(function()
			Settings.interruptCastList:Update(items, true, false)
		end)
	end
end

function Interrupt.TryHero(context, hero, animationAbility, animationCastPoint)
	local deadline = Interrupt.Deadline(context, hero, animationAbility, animationCastPoint)
	if not deadline then
		return false
	end
	return Disabler.Try(context, hero, Settings.interrupters:ListEnabled(), deadline)
end

function Interrupt.Tick(context)
	if not Settings.interruptChannels:Get() and not Settings.interruptCasts:Get() then
		return false
	end
	for _, hero in ipairs(context.enemies) do
		if Interrupt.TryHero(context, hero, nil, 0) then
			return true
		end
	end
	return false
end

function AntiInitiation.Reset()
	AntiInitiation.tracks = {}
	AntiInitiation.events = {}
end

function AntiInitiation.UsedMobilityRecently(hero, now)
	for _, slot in ipairs(Constants.ACTIVE_ITEM_SLOTS) do
		local item = NPC.GetItemByIndex(hero, slot)
		if item and Constants.BLINK_ITEMS[Abilities.Name(item)] then
			local sinceUse = Abilities.SinceLastUse(item)
			if sinceUse >= 0 and sinceUse <= Constants.APPEAR_JUMP_WINDOW then
				return true
			end
		end
	end
	local record = CastTracker.lastCasts[Entity.GetIndex(hero)]
	return record ~= nil and Constants.JUMP_ABILITIES[record.name] == true and now - record.castTime <= Constants.APPEAR_JUMP_WINDOW
end

function AntiInitiation.Observe(context)
	local seen = {}
	for _, hero in ipairs(context.enemies) do
		local heroIndex = Entity.GetIndex(hero)
		local position = Units.Position(hero)
		if position then
			seen[heroIndex] = true
			local track = AntiInitiation.tracks[heroIndex]
			local lifted = NPC.HasModifier(hero, Constants.TELEKINESIS_MODIFIER)
			local liftedAt = lifted and context.now or (track and track.liftedAt or -math.huge)
			local jumped
			if track then
				jumped = context.now - track.time <= Constants.JUMP_SAMPLE_WINDOW and track.position:Distance2D(position) >= Settings.guardJumpDistance:Get()
			else
				jumped = AntiInitiation.UsedMobilityRecently(hero, context.now)
			end
			if jumped and context.now - liftedAt > Constants.LIFT_IGNORE_WINDOW then
				AntiInitiation.events[heroIndex] = { hero = hero, position = position, time = context.now }
			end
			AntiInitiation.tracks[heroIndex] = { position = position, time = context.now, liftedAt = liftedAt }
		end
	end
	for heroIndex in pairs(AntiInitiation.tracks) do
		if not seen[heroIndex] then
			AntiInitiation.tracks[heroIndex] = nil
		end
	end
end

function AntiInitiation.Threatens(context, position)
	local radius = Settings.guardRadius:Get()
	if context.myPosition:Distance2D(position) <= radius then
		return true
	end
	if not Settings.guardAllies:Get() then
		return false
	end
	for _, ally in ipairs(context.allies) do
		local allyPosition = Units.Position(ally)
		if allyPosition and allyPosition:Distance2D(position) <= radius then
			return true
		end
	end
	return false
end

function AntiInitiation.Speed(hero)
	local velocity = Units.Velocity(hero)
	local ok, moveSpeed = pcall(NPC.GetMoveSpeed, hero)
	if not ok or type(moveSpeed) ~= "number" then
		moveSpeed = 0
	end
	return math.max(math.sqrt(velocity.x * velocity.x + velocity.y * velocity.y), moveSpeed)
end

function AntiInitiation.IsCharging(hero)
	if NPC.HasModifier(hero, Constants.CHARGE_MODIFIER) then
		return true
	end
	local ability = NPC.GetAbility(hero, Constants.CHARGE_ABILITY)
	local sinceUse = ability and Abilities.SinceLastUse(ability) or -1
	return sinceUse >= 0 and sinceUse <= Constants.CHARGE_RECENT_USE and AntiInitiation.Speed(hero) >= Constants.CHARGE_MIN_SPEED
end

function AntiInitiation.ChargeTarget(context, hero)
	local friends = { context.me }
	if Settings.guardAllies:Get() then
		for _, ally in ipairs(context.allies) do
			friends[#friends + 1] = ally
		end
	end
	local heroIndex = Entity.GetIndex(hero)
	for _, friend in ipairs(friends) do
		for _, name in ipairs(Constants.CHARGE_TARGET_MODIFIERS) do
			local modifier = NPC.GetModifier(friend, name)
			local ok, caster = pcall(Modifier.GetCaster, modifier)
			if modifier and ok and Units.Index(caster) == heroIndex then
				return friend
			end
		end
	end
	local position = Units.Position(hero)
	local velocity = Units.Velocity(hero)
	local speed = math.sqrt(velocity.x * velocity.x + velocity.y * velocity.y)
	if not position or speed <= 0 then
		return nil
	end
	local best, bestAlignment
	for _, friend in ipairs(friends) do
		local friendPosition = Units.Position(friend)
		if friendPosition then
			local directionX, directionY = Geometry.Direction(position, friendPosition)
			local alignment = (velocity.x * directionX + velocity.y * directionY) / speed
			if alignment >= Constants.CHARGE_HEADING_COSINE and (not best or alignment > bestAlignment) then
				best, bestAlignment = friend, alignment
			end
		end
	end
	return best
end

function AntiInitiation.TryCharges(context)
	if not Settings.guardCharge:Get() then
		return false
	end
	for _, hero in ipairs(context.enemies) do
		if not Units.IsHardDisabled(hero) and AntiInitiation.IsCharging(hero) then
			local target = AntiInitiation.ChargeTarget(context, hero)
			local position = Units.Position(hero)
			local targetPosition = target and Units.Position(target)
			if position and targetPosition then
				local arrival = context.now + position:Distance2D(targetPosition) / math.max(AntiInitiation.Speed(hero), Constants.CHARGE_MIN_SPEED)
				if Disabler.Try(context, hero, Settings.guardResponses:ListEnabled(), arrival) then
					return true
				end
			end
		end
	end
	return false
end

function AntiInitiation.Tick(context)
	if not Settings.antiInitiation:Get() then
		AntiInitiation.events = {}
		return false
	end
	if AntiInitiation.TryCharges(context) then
		return true
	end
	for heroIndex, event in pairs(AntiInitiation.events) do
		local hero = event.hero
		local expired = context.now - event.time > Constants.JUMP_REACTION_WINDOW or not Entity.IsAlive(hero) or Entity.IsDormant(hero)
		if expired or Units.IsHardDisabled(hero) or not AntiInitiation.Threatens(context, event.position) then
			AntiInitiation.events[heroIndex] = nil
		elseif Disabler.Try(context, hero, Settings.guardResponses:ListEnabled(), math.huge) then
			AntiInitiation.events[heroIndex] = nil
			return true
		end
	end
	return false
end

function AllySaves.InDanger(context, hero, threshold)
	if Units.HealthFraction(hero) >= threshold then
		return false
	end
	local okDamage, recent = pcall(Hero.GetRecentDamage, hero)
	if okDamage and type(recent) == "number" and recent > 0 then
		return true
	end
	local position = Units.Position(hero)
	return position ~= nil and Units.CountNear(context.enemies, position, 700) > 0
end

function AllySaves.Tick(context)
	if not Settings.allySaves:Get() then
		return false
	end
	local threshold = Settings.allySaveHealth:Get() / 100
	local people = { context.me }
	for _, ally in ipairs(context.allies) do
		people[#people + 1] = ally
	end
	for _, entry in ipairs(StolenLedger.entries) do
		local profile = Knowledge.Save(entry.name)
		if profile and Orders.CanCast(entry.ability, context.now) then
			if profile.target == "self" then
				if AllySaves.InDanger(context, context.me, threshold) then
					return Orders.CastNoTarget(entry.ability, context.now)
				end
			elseif profile.target == "area" then
				local radius = Knowledge.Radius(entry.ability)
				for _, person in ipairs(people) do
					local position = Units.Position(person)
					if position and position:Distance2D(context.myPosition) <= radius and AllySaves.InDanger(context, person, threshold) then
						return Orders.CastNoTarget(entry.ability, context.now)
					end
				end
			else
				local range = Abilities.CastRange(context.me, entry.ability)
				for _, person in ipairs(people) do
					local position = Units.Position(person)
					if position and position:Distance2D(context.myPosition) <= range and AllySaves.InDanger(context, person, threshold) then
						return Orders.CastTarget(entry.ability, person, context.now)
					end
				end
			end
		end
	end
	if Settings.allySaveShard:Get() and NPC.HasShard(context.me) then
		local telekinesis = NPC.GetAbility(context.me, "rubick_telekinesis")
		if telekinesis and Orders.CanCast(telekinesis, context.now) then
			local range = Abilities.CastRange(context.me, telekinesis)
			for _, ally in ipairs(context.allies) do
				local position = Units.Position(ally)
				if position and position:Distance2D(context.myPosition) <= range and AllySaves.InDanger(context, ally, threshold) and Units.CountNear(context.enemies, position, 600) > 0 then
					return Orders.CastTarget(telekinesis, ally, context.now)
				end
			end
		end
	end
	return false
end
function ControlRenewal.Reset()
	ControlRenewal.locks = {}
end

function ControlRenewal.Targets(context)
	local targets = {}
	for _, hero in ipairs(context.enemies) do
		local remaining = Units.DisableRemaining(hero, context.now)
		if remaining > 0 and (ControlRenewal.locks[Entity.GetIndex(hero)] or -math.huge) <= context.now and not NPC.IsLinkensProtected(hero) and not Units.IsUntargetable(hero) then
			targets[#targets + 1] = { hero = hero, remaining = remaining }
		end
	end
	table.sort(targets, function(first, second)
		return first.remaining < second.remaining
	end)
	return targets
end

function ControlRenewal.Fits(context, ability, hero)
	local remaining = Units.DisableRemaining(hero, context.now)
	return Combo.ChainAllows(context, ability, hero) and Units.TimeToLand(context, ability, hero) <= remaining + Constants.RENEWAL_LATE_TOLERANCE
end

function ControlRenewal.Cast(context, id, hero)
	if id == "stolen" then
		return StolenCaster.TryAbilities(context, { target = hero, minimum = 1, allowBlink = false, category = "control", fits = ControlRenewal.Fits })
	end
	return ControlRenewal.Fits(context, Resolve(context.me, id), hero) and Combo.TryFixed(context, id, hero, nil)
end

function ControlRenewal.Lock(context, hero)
	local cast = OrderGate.lastCast
	local landing = cast and Units.TimeToLand(context, cast.ability, hero) or 0
	ControlRenewal.locks[Entity.GetIndex(hero)] = context.now + landing + Constants.RENEWAL_LOCK_REACTION
	print("Renewal " .. (cast and cast.abilityName or ""))
end

function ControlRenewal.Tick(context)
	if not Settings.controlRenewal:Get() or Combo.IsActive() or Vendetta.Holds(context) then
		return false
	end
	local ids = Settings.renewalControls:ListEnabled()
	for _, target in ipairs(ControlRenewal.Targets(context)) do
		for _, id in ipairs(ids) do
			if ControlRenewal.Cast(context, id, target.hero) then
				ControlRenewal.Lock(context, target.hero)
				return true
			end
		end
	end
	return false
end
function Vendetta.Active(context)
	if NPC.HasModifier(context.me, Constants.VENDETTA_MODIFIER) then
		return true
	end
	local castAt = StolenLedger.lastCastAt[Constants.VENDETTA_ABILITY]
	return castAt ~= nil and context.now - castAt <= Constants.VENDETTA_CAST_WINDOW
end

function Vendetta.Holds(context)
	if not Vendetta.Active(context) then
		Vendetta.reported = false
		return false
	end
	if not Vendetta.reported then
		Vendetta.reported = true
		print("Casts wait for the Vendetta attack")
	end
	return true
end

function Refresher.Tick(context)
	if not Settings.refresherCombo:Get() or not Combo.IsActive() then
		return false
	end
	local refresher = Inventory.Get("item_refresher") or Inventory.Get("item_refresher_shard")
	if not refresher or not Orders.CanCast(refresher, context.now) then
		return false
	end
	for _, entry in ipairs(StolenLedger.entries) do
		local castAt = StolenLedger.lastCastAt[entry.name]
		if castAt and context.now - castAt < 3 and Knowledge.IsUltimate(entry.name) and Knowledge.IsOffensive(entry.name) and entry.cooldown > 5 then
			return Orders.CastNoTarget(refresher, context.now)
		end
	end
	return false
end

function ItemSwap.SwapName(name)
	if string.find(name, "^item_dagon") then
		return "item_dagon"
	end
	return name
end

function ItemSwap.Reset()
	ItemSwap.moves = {}
end

function ItemSwap.IsControl(name)
	local step = Constants.COMBO_BY_ID[ItemSwap.SwapName(name)]
	return step ~= nil and step.disable ~= nil
end

function ItemSwap.InCombat(context)
	if Combo.IsActive() then
		return true
	end
	for _, hero in ipairs(context.enemies) do
		local position = Units.Position(hero)
		if position and position:Distance2D(context.myPosition) <= Constants.SWAP_RESTORE_DISTANCE then
			return true
		end
	end
	return false
end

function ItemSwap.Remember(slot, originalName, placedName)
	for index, move in ipairs(ItemSwap.moves) do
		if move.slot == slot then
			if move.originalName == placedName then
				table.remove(ItemSwap.moves, index)
			else
				move.placedName = placedName
			end
			return
		end
	end
	ItemSwap.moves[#ItemSwap.moves + 1] = { slot = slot, originalName = originalName, placedName = placedName }
end

function ItemSwap.Restore(context)
	for index, move in ipairs(ItemSwap.moves) do
		local placed = Inventory.bySlot[move.slot]
		local original, originalSlot = Inventory.FindCarried(move.originalName)
		if not placed or placed.name ~= move.placedName or not original or Inventory.IsActiveSlot(originalSlot) then
			table.remove(ItemSwap.moves, index)
			return false
		end
		if Abilities.Cooldown(original) <= 0 and Orders.MoveItem(context, original, move.slot) then
			table.remove(ItemSwap.moves, index)
			OrderGate.locks.swap = context.now + Constants.SWAP_ORDER_LOCK
			return true
		end
	end
	return false
end

function ItemSwap.Tick(context)
	if not Settings.itemSwap:Get() or KhandaAbuse.state ~= "idle" or OrderGate.IsLocked("swap", context.now) then
		return false
	end
	if not ItemSwap.InCombat(context) and ItemSwap.Restore(context) then
		return true
	end
	local ranks = {}
	for index, id in ipairs(Settings.swapItems:ListEnabled()) do
		ranks[id] = index
	end
	local slow
	for _, slot in ipairs(Constants.MAIN_ITEM_SLOTS) do
		local entry = Inventory.bySlot[slot]
		if entry and ranks[ItemSwap.SwapName(entry.name)] then
			local remaining = Abilities.Cooldown(entry.item)
			if remaining > 0 and (not slow or remaining > slow.remaining) then
				slow = { slot = slot, remaining = remaining, name = entry.name }
			end
		end
	end
	if not slow then
		return false
	end
	local preferControl = Combo.IsActive()
	local best
	for _, slot in ipairs(Constants.BACKPACK_ITEM_SLOTS) do
		local entry = Inventory.bySlot[slot]
		local rank = entry and ranks[ItemSwap.SwapName(entry.name)]
		if rank then
			local available = math.max(Constants.SWAP_PENALTY, Abilities.Cooldown(entry.item))
			local order = rank + ((preferControl and not ItemSwap.IsControl(entry.name)) and Constants.SWAP_CONTROL_BONUS or 0)
			if slow.remaining > available + Constants.SWAP_GAIN_MARGIN and (not best or order < best.order) then
				best = { item = entry.item, name = entry.name, order = order }
			end
		end
	end
	if not best or not Orders.MoveItem(context, best.item, slow.slot) then
		return false
	end
	ItemSwap.Remember(slow.slot, slow.name, best.name)
	OrderGate.locks.swap = context.now + Constants.SWAP_ORDER_LOCK
	return true
end

function KhandaAbuse.Reset()
	KhandaAbuse.state = "idle"
	KhandaAbuse.previousCooldown = nil
	KhandaAbuse.procAt = nil
	KhandaAbuse.reported = {}
	KhandaAbuse.deadline = 0
	KhandaAbuse.splitAt = 0
	KhandaAbuse.combineStart = 0
	KhandaAbuse.nextRetry = 0
	KhandaAbuse.checkedPhylactery = false
	KhandaAbuse.cooldownStrikes = 0
	KhandaAbuse.returnSlot = nil
end

function KhandaAbuse.ReportOnce(key, message)
	if not KhandaAbuse.reported[key] then
		KhandaAbuse.reported[key] = true
		print(message)
	end
end

function KhandaAbuse.ModeAllows()
	if Settings.khandaMode:Get() == Constants.KHANDA_MODE_ALWAYS or KillSteal.sequence ~= nil then
		return true
	end
	return Combo.IsActive()
end

function KhandaAbuse.AwaitsPhylactery(context)
	if not Settings.khandaAbuse:Get() or KhandaAbuse.disabled then
		return false
	end
	if KhandaAbuse.state == "split" then
		return Inventory.FindCarried(Constants.PHYLACTERY_NAME) == nil and context.now - KhandaAbuse.splitAt <= math.min(Constants.KHANDA_SPLIT_WAIT, 2 * OrderGate.Latency() + Constants.KHANDA_HOLD_GRACE)
	end
	return KhandaAbuse.state == "idle" and KhandaAbuse.procAt ~= nil and context.now - KhandaAbuse.procAt <= Constants.KHANDA_PROC_WINDOW and KhandaAbuse.ModeAllows() and Inventory.FreeSlots(Constants.SPLIT_ITEM_SLOTS) >= 1
end

function KhandaAbuse.HoldsProc(context, ability)
	local name = Abilities.Name(ability)
	return not Abilities.IsItemName(name) and not Knowledge.IsControl(name) and Abilities.HasBehavior(ability, Constants.BEHAVIOR_UNIT_TARGET) and KhandaAbuse.AwaitsPhylactery(context)
end

function KhandaAbuse.IsCombineLocked(item)
	local ok, locked = pcall(Item.IsCombineLocked, item)
	return ok and locked == true
end

function KhandaAbuse.Unlock(context, item)
	if Orders.ItemOrder(context, Constants.ORDER_COMBINE_LOCK, 0, item) then
		return true
	end
	return Orders.ItemOrder(context, Constants.ORDER_COMBINE_LOCK, nil, item)
end

function KhandaAbuse.StartCombine(context)
	KhandaAbuse.state = "combine"
	KhandaAbuse.combineStart = context.now
	KhandaAbuse.nextRetry = 0
end

function KhandaAbuse.CheckPhylactery(context, slot, cooldown)
	KhandaAbuse.checkedPhylactery = true
	if not Inventory.IsActiveSlot(slot) then
		KhandaAbuse.ReportOnce("backpack", "Khanda abuse skipped: phylactery came out in the backpack")
		KhandaAbuse.StartCombine(context)
		return false
	end
	if cooldown > 0 then
		KhandaAbuse.cooldownStrikes = KhandaAbuse.cooldownStrikes + 1
		if KhandaAbuse.cooldownStrikes >= Constants.KHANDA_COOLDOWN_STRIKES then
			KhandaAbuse.disabled = true
			print("Khanda abuse unavailable: phylactery keeps khanda cooldown")
		end
		KhandaAbuse.StartCombine(context)
		return false
	end
	KhandaAbuse.cooldownStrikes = 0
	return true
end

function KhandaAbuse.TickIdle(context)
	local khanda, slot = Inventory.FindCarried(Constants.KHANDA_NAME)
	if khanda and not Inventory.IsActiveSlot(slot) and KhandaAbuse.returnSlot then
		local returnSlot = KhandaAbuse.returnSlot
		KhandaAbuse.returnSlot = nil
		return Orders.MoveItem(context, khanda, returnSlot)
	end
	if not khanda or not Inventory.IsActiveSlot(slot) then
		KhandaAbuse.previousCooldown = nil
		return false
	end
	KhandaAbuse.returnSlot = nil
	local cooldown = Abilities.Cooldown(khanda)
	if cooldown > 0 and KhandaAbuse.previousCooldown ~= nil and KhandaAbuse.previousCooldown <= 0 then
		KhandaAbuse.procAt = context.now
	end
	KhandaAbuse.previousCooldown = cooldown
	if not KhandaAbuse.procAt or cooldown <= 0 then
		return false
	end
	if not KhandaAbuse.ModeAllows() then
		if context.now - KhandaAbuse.procAt > Constants.KHANDA_PROC_WINDOW then
			KhandaAbuse.procAt = nil
		end
		return false
	end
	if context.now - KhandaAbuse.procAt > Constants.KHANDA_PROC_WINDOW then
		KhandaAbuse.procAt = nil
		KhandaAbuse.ReportOnce("window", "Khanda proc missed: no split order within the proc window")
		return false
	end
	if Inventory.FreeSlots(Constants.SPLIT_ITEM_SLOTS) < 1 then
		KhandaAbuse.ReportOnce("slots", "Khanda abuse skipped: no free inventory or backpack slot")
		return false
	end
	if Orders.ItemOrder(context, Constants.ORDER_DISASSEMBLE, khanda, khanda) then
		KhandaAbuse.procAt = nil
		KhandaAbuse.state = "split"
		KhandaAbuse.splitAt = context.now
		KhandaAbuse.deadline = context.now + Settings.khandaTimeout:Get()
		KhandaAbuse.checkedPhylactery = false
		KhandaAbuse.returnSlot = slot
		return true
	end
	return false
end

function KhandaAbuse.TickSplit(context)
	local phylactery, slot = Inventory.FindCarried(Constants.PHYLACTERY_NAME)
	if not phylactery then
		if context.now - KhandaAbuse.splitAt > Constants.KHANDA_SPLIT_WAIT then
			KhandaAbuse.StartCombine(context)
		end
		return false
	end
	local cooldown = Abilities.Cooldown(phylactery)
	if not KhandaAbuse.checkedPhylactery and not KhandaAbuse.CheckPhylactery(context, slot, cooldown) then
		return false
	end
	if cooldown > 0 or not Inventory.IsActiveSlot(slot) or context.now > KhandaAbuse.deadline then
		KhandaAbuse.StartCombine(context)
	end
	return false
end

function KhandaAbuse.TickCombine(context)
	if Inventory.FindCarried(Constants.KHANDA_NAME) then
		KhandaAbuse.state = "idle"
		KhandaAbuse.previousCooldown = Abilities.Cooldown((Inventory.FindCarried(Constants.KHANDA_NAME)))
		return false
	end
	if context.now < KhandaAbuse.nextRetry then
		return false
	end
	for _, name in ipairs(Constants.KHANDA_COMPONENTS) do
		local item = Inventory.FindCarried(name)
		if item and KhandaAbuse.IsCombineLocked(item) then
			KhandaAbuse.nextRetry = context.now + Constants.KHANDA_COMBINE_RETRY
			return KhandaAbuse.Unlock(context, item)
		end
	end
	if context.now - KhandaAbuse.combineStart > Constants.KHANDA_COMBINE_TIMEOUT then
		for _, name in ipairs(Constants.KHANDA_COMPONENTS) do
			local item = Inventory.FindCarried(name)
			if item and KhandaAbuse.IsCombineLocked(item) then
				KhandaAbuse.ReportOnce("unlock", "Khanda did not recombine: components stay combine locked")
			end
		end
		KhandaAbuse.state = "idle"
	end
	return false
end

function KhandaAbuse.Tick(context)
	if not Settings.khandaAbuse:Get() or KhandaAbuse.disabled then
		return false
	end
	if KhandaAbuse.state == "idle" then
		return KhandaAbuse.TickIdle(context)
	end
	if KhandaAbuse.state == "split" then
		return KhandaAbuse.TickSplit(context)
	end
	return KhandaAbuse.TickCombine(context)
end

function StolenCaster.Reset()
	StolenCaster.followUp = nil
	StolenCaster.cataclysmCheck = nil
end

StolenCaster.GENERIC_KINDS = { selfBuff = true, selfCast = true, toggle = true }
StolenCaster.AREA_KINDS = { circleSelf = true, circlePoint = true, line = true, globalPoint = true, globalNoTarget = true, chargePattern = true, toggle = true }

function StolenCaster.Shape(me, ability)
	local name = Abilities.Name(ability)
	if name == "" or Abilities.IsHidden(ability) or Knowledge.IsManualOnly(name) or Abilities.HasBehavior(ability, Constants.BEHAVIOR_VECTOR_TARGETING) or Abilities.HasBehavior(ability, Constants.BEHAVIOR_PASSIVE) then
		return nil
	end
	if Abilities.HasBehavior(ability, Constants.BEHAVIOR_TOGGLE) then
		if Constants.STEALABLE_TOGGLES[name] then
			return { kind = "toggle", radius = Knowledge.EffectiveRadius(me, ability) }
		end
		return nil
	end
	if Knowledge.Mobility(name) or Knowledge.Save(name) then
		return nil
	end
	local profile = Knowledge.Profile(name)
	local radius = Knowledge.EffectiveRadius(me, ability)
	local delay = Knowledge.Delay(ability)
	local speed = Knowledge.Speed(ability)
	if profile == "globalPoint" then
		local cataclysm
		if Knowledge.CataclysmAvailable(me, ability) then
			cataclysm = {
				count = Knowledge.UpgradedSpecial(me, ability, "cataclysm_count"),
				damageFactor = Knowledge.SpecialOrCatalog(ability, name, "cataclysm_damage_pct") / 100,
				maxRange = Knowledge.SpecialOrCatalog(ability, name, "cataclysm_max_range"),
			}
		end
		return { kind = "globalPoint", radius = radius, delay = delay, range = Constants.GLOBAL_RANGE, cataclysm = cataclysm }
	end
	if profile == "globalNoTarget" then
		return { kind = "globalNoTarget", range = Constants.GLOBAL_RANGE }
	end
	local castRange = Abilities.CastRange(me, ability)
	local width = Knowledge.Width(ability)
	local length = Knowledge.Length(ability)
	if profile == "chargePattern" then
		local pattern = Constants.CHARGE_PATTERNS[name]
		local armDelay = 0
		for _, key in ipairs(pattern.armKeys) do
			armDelay = armDelay + Abilities.Special(ability, key)
		end
		return { kind = "chargePattern", range = castRange, radius = radius, spacing = Abilities.Special(ability, pattern.spacingKey), armDelay = armDelay, unitPattern = pattern.unitPattern }
	end
	if profile == "firstHit" then
		if length <= 0 then
			length = castRange
		end
		return { kind = "line", range = castRange > 0 and castRange or length, length = length, lineRadius = math.max(width > 0 and width or radius, Constants.MIN_LINE_RADIUS), speed = speed, delay = delay, firstHit = true, blockers = Constants.FIRST_HIT_BLOCKERS[name] or "any" }
	end
	if Abilities.HasBehavior(ability, Constants.BEHAVIOR_UNIT_TARGET) then
		if Abilities.TargetsTeam(ability, Constants.TARGET_TEAM_ENEMY) then
			return { kind = "unit", range = castRange, radius = radius, delay = delay, speed = speed }
		end
		if Abilities.TargetsTeam(ability, Constants.TARGET_TEAM_FRIENDLY) then
			return { kind = "selfCast" }
		end
		return nil
	end
	if Abilities.HasBehavior(ability, Constants.BEHAVIOR_POINT) then
		if width > 0 then
			return { kind = "line", range = castRange > 0 and castRange or length, length = length > 0 and length or castRange, lineRadius = width, speed = speed, delay = delay }
		end
		if radius > 0 and length > 0 and speed > 0 then
			return { kind = "line", range = castRange > 0 and castRange or length, length = length, lineRadius = radius, speed = speed, delay = delay }
		end
		if radius > 0 then
			return { kind = "circlePoint", range = castRange, radius = radius, delay = delay, persist = StolenCaster.Persist(ability, name) }
		end
		return nil
	end
	if Abilities.HasBehavior(ability, Constants.BEHAVIOR_NO_TARGET) and radius > 0 then
		return { kind = "circleSelf", radius = radius, delay = delay }
	end
	if Abilities.HasBehavior(ability, Constants.BEHAVIOR_NO_TARGET) then
		return { kind = "selfBuff" }
	end
	return nil
end

function StolenCaster.Persist(ability, name)
	local key = Constants.PERSISTENT_AREAS[name]
	local duration = key and Abilities.Special(ability, key) or 0
	if duration > 0 then
		return duration
	end
	return nil
end

function StolenCaster.RequiredStill(ability, shape, castPoint)
	if shape.kind == "chargePattern" then
		return shape.armDelay
	end
	return castPoint + (shape.delay or 0) + (shape.persist or 0) * Constants.PERSIST_COVER_FRACTION
end

function StolenCaster.AreaCandidates(context, radius, reachOrigin, reachRadius, positionOf)
	local positions = {}
	for _, hero in ipairs(context.enemies) do
		local position = positionOf(hero)
		if position then
			positions[#positions + 1] = position
		end
	end
	local candidates = {}
	for firstIndex = 1, #positions do
		candidates[#candidates + 1] = positions[firstIndex]
		for secondIndex = firstIndex + 1, #positions do
			local first, second = positions[firstIndex], positions[secondIndex]
			if first:Distance2D(second) <= radius * 2 then
				candidates[#candidates + 1] = Vector((first.x + second.x) / 2, (first.y + second.y) / 2, (first.z + second.z) / 2)
			end
		end
	end
	local reachable = {}
	for _, candidate in ipairs(candidates) do
		local distance = reachOrigin:Distance2D(candidate)
		if distance <= reachRadius then
			reachable[#reachable + 1] = candidate
		elseif distance - reachRadius <= radius then
			reachable[#reachable + 1] = reachOrigin:Extend2D(candidate, reachRadius)
		end
	end
	return reachable
end

function StolenCaster.BestArea(context, radius, reachOrigin, reachRadius, requiredHero, positionOf)
	positionOf = positionOf or Units.Position
	local effectiveRadius = radius * Constants.AREA_RADIUS_FACTOR
	local requiredIndex = Units.Index(requiredHero)
	local best, bestCount, bestSpread
	for _, center in ipairs(StolenCaster.AreaCandidates(context, effectiveRadius, reachOrigin, reachRadius, positionOf)) do
		local count, spread = 0, 0
		local coversRequired = requiredIndex == nil
		for _, hero in ipairs(context.enemies) do
			local position = positionOf(hero)
			if position then
				local distance = position:Distance2D(center)
				if distance <= effectiveRadius then
					count = count + 1
					spread = math.max(spread, distance)
					if Entity.GetIndex(hero) == requiredIndex then
						coversRequired = true
					end
				end
			end
		end
		if coversRequired and (not best or count > bestCount or (count == bestCount and spread < bestSpread)) then
			best, bestCount, bestSpread = center, count, spread
		end
	end
	return best, bestCount or 0
end

function StolenCaster.BestLine(context, ability, shape, origin, requiredHero, name)
	local castDelay = Abilities.CastPoint(ability) + (shape.delay or 0)
	local halfWidth = shape.lineRadius + Constants.LINE_HULL_PADDING
	local requiredIndex = Units.Index(requiredHero)
	local best
	for _, aimHero in ipairs(context.enemies) do
		local current = Units.Position(aimHero)
		if current and not Shields.AreaExcludes(name, aimHero) and not Skillshots.PullIncoming(aimHero, context.now) then
			local aim, lead = Units.Intercept(origin, aimHero, castDelay + NPC.GetTimeToFacePosition(context.me, current), shape.speed or 0)
			if aim and TelekinesisLand.Airborne(aimHero, context.now, lead) then
				aim = nil
			end
			local directionX, directionY, aimDistance = 0, 0, 0
			if aim then
				directionX, directionY, aimDistance = Geometry.Direction(origin, aim)
			end
			if aim and aimDistance > 1 and aimDistance <= shape.length then
				local count, coversRequired = 0, requiredIndex == nil
				if shape.firstHit then
					if not KillSteal.LineBlocked(context, origin, aim, shape.lineRadius, aimHero, shape.blockers, { delay = castDelay, speed = shape.speed or 0 }) then
						count = 1
						coversRequired = coversRequired or Entity.GetIndex(aimHero) == requiredIndex
					end
				else
					for _, hero in ipairs(context.enemies) do
						local position = not Shields.AreaExcludes(name, hero) and Units.PredictPosition(hero, lead) or nil
						if position then
							local along, across = Geometry.PointToSegment(origin, directionX, directionY, shape.length, position)
							if along >= 0 and along <= shape.length and across <= halfWidth then
								count = count + 1
								if Entity.GetIndex(hero) == requiredIndex then
									coversRequired = true
								end
							end
						end
					end
				end
				if count > 0 and coversRequired and (not best or count > best.count or (count == best.count and aimDistance < best.distance)) then
					best = { count = count, distance = aimDistance, directionX = directionX, directionY = directionY, aim = aim, hero = aimHero, impactTime = context.now + lead }
				end
			end
		end
	end
	if not best then
		return nil, 0, nil
	end
	local castDistance = math.min(shape.range > 0 and shape.range or shape.length, math.max(best.distance, 200))
	return best, best.count, Geometry.Along(origin, best.directionX, best.directionY, castDistance)
end

function StolenCaster.PositionOf(name, delay, hold, radius)
	return function(hero)
		if Shields.AreaExcludes(name, hero) or Skillshots.PullIncoming(hero, GameRules.GetGameTime()) then
			return nil
		end
		if hold and not Units.StaysWithin(hero, GameRules.GetGameTime(), delay + hold, radius) then
			return nil
		end
		return Units.PredictPosition(hero, delay)
	end
end

function StolenCaster.PlanUnit(context, ability, shape, options, name)
	local target = options.target
	local targetPosition = Units.Position(target)
	if not targetPosition then
		return nil, nil
	end
	local primary = DamageModel.SplashPrimary(context, ability, target, shape.range, function(candidate)
		return not NPC.IsLinkensProtected(candidate) and not Shields.Blocks(context, ability, candidate, true, Knowledge.PiercesImmunity(name), Knowledge.IsControl(name))
	end)
	if primary then
		return { cast = "target", unit = primary }, shape.range
	end
	if NPC.IsLinkensProtected(target) or Shields.Blocks(context, ability, target, true, Knowledge.PiercesImmunity(name), Knowledge.IsControl(name)) then
		return nil, shape.range
	end
	if context.myPosition:Distance2D(targetPosition) <= shape.range then
		return { cast = "target", unit = target }, shape.range
	end
	if options.allowBlink then
		local blink, reach = Mobility.ReadyBlink(context, name)
		local landing = blink and SafeLanding.Find(context, Approach.LeadPosition(context, target, blink), shape.range, reach)
		if landing then
			return { blink = blink, position = landing }, shape.range
		end
	end
	return nil, shape.range
end

function StolenCaster.PlanGlobalNoTarget(context, ability, shape, options)
	if #context.enemies >= (options.minimum or 1) and (not options.target or Units.Position(options.target)) then
		return { cast = "noTarget" }, nil
	end
	return nil, nil
end

function StolenCaster.PlanGlobalPoint(context, ability, shape, options, name)
	local target = options.target
	local delay = Abilities.CastPoint(ability) + (shape.delay or 0)
	if shape.cataclysm and StolenCaster.CataclysmWorth(context, shape, delay, target, options.minimum) then
		return { cast = "cataclysm" }, nil
	end
	local position = target and (Units.StaysWithin(target, context.now, delay, shape.radius) or StolenCaster.SteadyRunner(context, target)) and StolenCaster.PositionOf(name, delay)(target)
	if position then
		return { cast = "position", position = position, aimTarget = target, impactTime = context.now + delay }, nil
	end
	return nil, nil
end

function StolenCaster.SteadyRunner(context, target)
	return TelekinesisLand.Flight(target, context.now) == nil and Skillshots.Drag(target, context.now) == nil and not Effects.HasMark(target, context.now) and MotionTracker.Steady(target)
end

function StolenCaster.CataclysmWorth(context, shape, delay, target, minimum)
	local targetIndex = Units.Index(target)
	local stationary, coversTarget = 0, targetIndex == nil
	for _, hero in ipairs(context.enemies) do
		if not Shields.AreaExcludes("invoker_sun_strike", hero) and Units.StaysWithin(hero, context.now, delay, math.max(0, shape.radius + NPC.GetHullRadius(hero) - shape.cataclysm.maxRange)) then
			stationary = stationary + 1
			if Entity.GetIndex(hero) == targetIndex then
				coversTarget = true
			end
		end
	end
	return coversTarget and stationary >= math.max(Settings.cataclysmMinimum:Get(), minimum or 1)
end

function StolenCaster.PlanCircleSelf(context, ability, shape, options, name)
	local target = options.target
	local minimum = options.minimum or 1
	local origin = context.myPosition
	local positionOf = StolenCaster.PositionOf(name, Abilities.CastPoint(ability) + (shape.delay or 0))
	local _, count = StolenCaster.BestArea(context, shape.radius, origin, 0, target, positionOf)
	if count >= minimum then
		return { cast = "noTarget" }, shape.radius
	end
	if options.allowBlink then
		local blink, reach = Mobility.ReadyBlink(context, name)
		if blink then
			local center, blinkCount = StolenCaster.BestArea(context, shape.radius, origin, reach, target, positionOf)
			local anchorSource = Units.Position(target) or center
			local anchor = anchorSource and Geometry.Ground(anchorSource.x, anchorSource.y, anchorSource.z)
			if center and blinkCount >= minimum and origin:Distance2D(center) > Constants.MIN_BLINK_DISTANCE and SafeLanding.Valid(Geometry.Ground(center.x, center.y, center.z), anchor) then
				return { blink = blink, position = center }, shape.radius
			end
		end
	end
	return nil, shape.radius
end

function StolenCaster.PlanCirclePoint(context, ability, shape, options, name)
	local target = options.target
	local minimum = options.minimum or 1
	local origin = context.myPosition
	local delay = Abilities.CastPoint(ability) + (shape.delay or 0)
	local positionOf = StolenCaster.PositionOf(name, delay, shape.persist and shape.persist * Constants.PERSIST_COVER_FRACTION, shape.radius)
	local center, count = StolenCaster.BestArea(context, shape.radius, origin, shape.range, target, positionOf)
	if center and count >= minimum then
		return { cast = "position", position = center, aimTarget = target, impactTime = context.now + delay }, shape.range
	end
	if options.allowBlink then
		local blink, reach = Mobility.ReadyBlink(context, name)
		if blink then
			local farCenter, farCount = StolenCaster.BestArea(context, shape.radius, origin, shape.range + reach, target, positionOf)
			local landing = farCenter and farCount >= minimum and SafeLanding.Find(context, farCenter, shape.range, reach)
			if landing then
				return { blink = blink, position = landing }, shape.range
			end
		end
	end
	return nil, shape.range
end

function StolenCaster.PlanLine(context, ability, shape, options, name)
	local line, count, castPosition = StolenCaster.BestLine(context, ability, shape, context.myPosition, options.target, name)
	if line and count >= (options.minimum or 1) then
		return { cast = "position", position = castPosition, aimTarget = line.hero, impactTime = line.impactTime }, shape.range
	end
	return nil, shape.range
end

function StolenCaster.PlanChargePattern(context, ability, shape, options, name)
	local target = options.target
	if not target or shape.spacing <= 0 then
		return nil, shape.range
	end
	local anchor, fixed = ChargePattern.Anchor(context, target, shape, true)
	if not anchor then
		return nil, shape.range
	end
	local point = ChargePattern.NextPoint(context, name, anchor, shape)
	if point then
		return { cast = "position", position = point, chargeName = name }, shape.range
	end
	if fixed then
		return nil, nil
	end
	return nil, math.max(shape.range - ChargePattern.Circumradius(shape), 0)
end

function StolenCaster.EnemyWithin(context, radius, target)
	local targetPosition = Units.Position(target)
	if targetPosition then
		return context.myPosition:Distance2D(targetPosition) <= radius
	end
	return Units.CountNear(context.enemies, context.myPosition, radius) > 0
end

function StolenCaster.PlanSelfCast(context, ability, shape, options)
	if StolenCaster.EnemyWithin(context, Constants.SELF_BUFF_RANGE, options.target) then
		return { cast = "target", unit = context.me }, nil
	end
	return nil, nil
end

function StolenCaster.PlanSelfBuff(context, ability, shape, options)
	if StolenCaster.EnemyWithin(context, Constants.SELF_BUFF_RANGE, options.target) then
		return { cast = "noTarget" }, nil
	end
	return nil, nil
end

function StolenCaster.PlanToggle(context, ability, shape)
	local okState, toggled = pcall(Ability.GetToggleState, ability)
	local active = okState and toggled == true
	local enemiesNear = shape.radius > 0 and Units.CountNear(context.enemies, context.myPosition, shape.radius) > 0
	if active ~= enemiesNear then
		return { cast = "toggle" }, nil
	end
	return nil, nil
end

StolenCaster.PLANNERS = {
	unit = StolenCaster.PlanUnit,
	globalNoTarget = StolenCaster.PlanGlobalNoTarget,
	globalPoint = StolenCaster.PlanGlobalPoint,
	circleSelf = StolenCaster.PlanCircleSelf,
	circlePoint = StolenCaster.PlanCirclePoint,
	line = StolenCaster.PlanLine,
	chargePattern = StolenCaster.PlanChargePattern,
	selfCast = StolenCaster.PlanSelfCast,
	selfBuff = StolenCaster.PlanSelfBuff,
	toggle = StolenCaster.PlanToggle,
}

function StolenCaster.Plan(context, ability, options)
	local name = Abilities.Name(ability)
	local shape = StolenCaster.Shape(context.me, ability)
	if not shape then
		return nil, nil
	end
	if not StolenCaster.GENERIC_KINDS[shape.kind] and shape.kind ~= "unit" and not Knowledge.IsOffensive(name) then
		return nil, nil
	end
	return StolenCaster.PLANNERS[shape.kind](context, ability, shape, options, name)
end

function StolenCaster.Execute(context, ability, plan, options)
	if plan.blink then
		Mobility.Jump(context, plan.blink, plan.position, Abilities.Name(ability))
		StolenCaster.followUp = { abilityIndex = Entity.GetIndex(ability), expireTime = context.now + Constants.FOLLOW_UP_WINDOW, target = options.target }
		return true
	end
	if plan.cast == "target" then
		return Orders.CastTarget(ability, plan.unit, context.now)
	end
	if plan.cast == "cataclysm" then
		return StolenCaster.CastCataclysm(context, ability)
	end
	if plan.cast == "toggle" then
		return Orders.Toggle(context, ability)
	end
	local issued, center
	local chargesBefore = Abilities.Charges(ability)
	if plan.cast == "noTarget" then
		issued, center = Orders.CastNoTarget(ability, context.now), context.myPosition
	else
		issued, center = Orders.CastPosition(ability, plan.position, context.now), plan.position
	end
	if plan.aimTarget and plan.impactTime then
		Skillshots.Track(plan.aimTarget, plan.impactTime, Skillshots.Pulls(Abilities.Name(ability)))
		CastGuard.Watch(ability, { lifeOf = plan.aimTarget }, context.now)
	end
	if plan.chargeName then
		ChargePattern.Remember(plan.chargeName, plan.position, context.now)
		ChargePattern.Track(ability, context.now, chargesBefore, plan.position, context.myTeam)
		OrderGate.locks[Entity.GetIndex(ability)] = context.now + Abilities.CastPoint(ability)
	end
	StolenCaster.WatchArea(context, ability, center, options)
	return issued
end

function StolenCaster.WatchArea(context, ability, center, options)
	local shape = StolenCaster.Shape(context.me, ability)
	if not shape or (shape.kind ~= "circleSelf" and shape.kind ~= "circlePoint") or (shape.radius or 0) <= 0 then
		return
	end
	CastGuard.Watch(ability, { center = center, radius = shape.radius * Constants.AREA_RADIUS_FACTOR, minimum = options.minimum or 1, requiredTarget = options.target, delay = shape.delay or 0 }, context.now)
end

function StolenCaster.CastCataclysm(context, ability)
	local issued
	if Abilities.HasBehavior(ability, Constants.BEHAVIOR_UNIT_TARGET) then
		issued = Orders.CastTarget(ability, context.me, context.now)
	else
		issued = Orders.CastPosition(ability, context.myPosition, context.now)
	end
	StolenCaster.cataclysmCheck = { abilityIndex = Entity.GetIndex(ability), issuedAt = context.now, expected = Knowledge.SpecialOrCatalog(ability, "invoker_sun_strike", "cataclysm_cooldown") }
	return issued
end

function StolenCaster.VerifyCataclysm(context)
	local check = StolenCaster.cataclysmCheck
	if not check then
		return
	end
	if context.now - check.issuedAt > Constants.CATACLYSM_CHECK_TIMEOUT then
		StolenCaster.cataclysmCheck = nil
		return
	end
	for _, entry in ipairs(StolenLedger.entries) do
		if Entity.GetIndex(entry.ability) == check.abilityIndex and entry.cooldown > 0 then
			StolenCaster.cataclysmCheck = nil
			local okLength, length = pcall(Ability.GetCooldownLength, entry.ability)
			local observed = entry.cooldown
			if okLength and type(length) == "number" and length > 0 then
				observed = length
			end
			if observed < check.expected * Constants.CATACLYSM_COOLDOWN_RATIO then
				Knowledge.cataclysmBlocked = true
				print("Cataclysm unavailable: stolen Sun Strike went on its normal cooldown")
			end
			return
		end
	end
end

function StolenCaster.WouldOverlap(context, entry, shape, options)
	if not options.target or not Knowledge.IsControl(entry.name) then
		return false
	end
	if options.fits then
		return not options.fits(context, entry.ability, options.target)
	end
	if options.avoidOverlap ~= true or shape.kind ~= "unit" or Knowledge.IsDamage(entry.name) then
		return false
	end
	return not Combo.ChainAllows(context, entry.ability, options.target)
end

function StolenCaster.Category(entry, shape)
	if not shape then
		return nil
	end
	if shape.kind == "chargePattern" or shape.kind == "globalPoint" then
		return "delayed"
	end
	if shape.kind == "circlePoint" and (shape.persist or Abilities.CastPoint(entry.ability) + (shape.delay or 0) >= Constants.DELAYED_MIN_TIME) then
		return "delayed"
	end
	if Knowledge.IsControl(entry.name) then
		return "control"
	end
	return "other"
end

function StolenCaster.Eligible(context, entry, shape, options)
	if not shape then
		return false
	end
	if options.category and StolenCaster.Category(entry, shape) ~= options.category then
		return false
	end
	if options.kinds and not options.kinds[shape.kind] then
		return false
	end
	if options.setupNeed and not Combo.SetupFits(context, entry.ability, options.setupNeed) then
		return false
	end
	if options.holdProcs and KhandaAbuse.HoldsProc(context, entry.ability) then
		return false
	end
	if options.magicNotBefore and StolenCaster.LandsBeforeEthereal(context, entry, shape, options) then
		return false
	end
	return not options.areaOnly or StolenCaster.AREA_KINDS[shape.kind] == true
end

function StolenCaster.LandsBeforeEthereal(context, entry, shape, options)
	if not Knowledge.IsDamage(entry.name) or Knowledge.DamageType(entry.ability) ~= Constants.DAMAGE_MAGICAL then
		return false
	end
	local position = Units.Position(options.target)
	local distance = position and context.myPosition:Distance2D(position) or 0
	local delay = Abilities.CastPoint(entry.ability) + (shape.delay or 0)
	if (shape.speed or 0) > 0 then
		delay = delay + distance / shape.speed
	end
	return context.now + delay < options.magicNotBefore + Constants.ETHEREAL_LAND_MARGIN
end

function StolenCaster.DisplacementHeld(context, ability, name, target)
	return target ~= nil and Constants.DISPLACEMENT_ABILITIES[name] == true and Skillshots.BlocksDisplacement(context, target, ability, name)
end

function StolenCaster.TryAbilities(context, options)
	local shortestRange
	for _, entry in ipairs(StolenLedger.entries) do
		local ability = entry.ability
		if Orders.CanCast(ability, context.now) and not StolenCaster.DisplacementHeld(context, ability, entry.name, options.target) then
			local shape = StolenCaster.Shape(context.me, ability)
			if shape and shape.kind == "unit" and options.target and NPC.IsLinkensProtected(options.target) and Knowledge.IsControl(entry.name) and Settings.breakLinkens:Get() then
				local targetPosition = Units.Position(options.target)
				if targetPosition and context.myPosition:Distance2D(targetPosition) <= shape.range and LinkensBreaker.Try(context, options.target, ability) then
					return true, nil
				end
			end
			if StolenCaster.Eligible(context, entry, shape, options) and not StolenCaster.WouldOverlap(context, entry, shape, options) then
				local plan, range = StolenCaster.Plan(context, ability, options)
				if plan then
					return StolenCaster.Execute(context, ability, plan, options), nil
				end
				if range and range > 0 and range < Constants.GLOBAL_RANGE and (not shortestRange or range < shortestRange) then
					shortestRange = range
				end
			end
		end
	end
	return false, shortestRange
end

function StolenCaster.ReadyAreaCenter(context, liftedHero)
	for _, entry in ipairs(StolenLedger.entries) do
		if Orders.IsReady(entry.ability, context.now) and Knowledge.IsOffensive(entry.name) then
			local shape = StolenCaster.Shape(context.me, entry.ability)
			if shape and (shape.kind == "circlePoint" or shape.kind == "circleSelf") then
				local reach = shape.kind == "circlePoint" and shape.range or 0
				local center = StolenCaster.BestArea(context, shape.radius, context.myPosition, reach, nil, function(hero)
					if Entity.GetIndex(hero) == Units.Index(liftedHero) then
						return nil
					end
					return Units.Position(hero)
				end)
				if center then
					return center
				end
			end
		end
	end
	return nil
end

function StolenCaster.TickFollowUp(context)
	local followUp = StolenCaster.followUp
	if not followUp then
		return false
	end
	if context.now > followUp.expireTime then
		StolenCaster.followUp = nil
		return false
	end
	for _, entry in ipairs(StolenLedger.entries) do
		local ability = entry.ability
		if Entity.GetIndex(ability) == followUp.abilityIndex and Orders.CanCast(ability, context.now) then
			local plan = StolenCaster.Plan(context, ability, { target = followUp.target, minimum = 1, allowBlink = false })
			if plan then
				StolenCaster.followUp = nil
				return StolenCaster.Execute(context, ability, plan, {})
			end
		end
	end
	return false
end

function StolenCaster.TickAuto(context)
	if not Settings.autoArea:Get() or Vendetta.Holds(context) then
		return false
	end
	local issued = StolenCaster.TryAbilities(context, { minimum = Settings.autoAreaMinimum:Get(), allowBlink = Settings.autoAreaBlink:Get(), areaOnly = true })
	return issued
end

function ChargePattern.Reset()
	ChargePattern.recent = {}
	ChargePattern.plans = {}
	ChargePattern.batch = nil
end

function ChargePattern.Track(ability, issuedAt, chargesBefore, point, team)
	local abilityIndex = Entity.GetIndex(ability)
	local batch = ChargePattern.batch
	if not batch or batch.abilityIndex ~= abilityIndex then
		local abilityName = Abilities.Name(ability)
		local pattern = Constants.CHARGE_PATTERNS[abilityName]
		batch = { ability = ability, abilityIndex = abilityIndex, abilityName = abilityName, startCharges = chargesBefore, orders = {}, team = team, unitPattern = pattern and pattern.unitPattern }
		ChargePattern.batch = batch
	end
	batch.orders[#batch.orders + 1] = { issuedAt = issuedAt, point = point, expireTime = issuedAt + 2 * OrderGate.Latency() + Constants.CHARGE_CONFIRM_WINDOW }
end

function ChargePattern.UnitAt(batch, point)
	if not batch.unitPattern or not point then
		return false
	end
	local ok, units = pcall(NPCs.InRadius, point, Constants.CHARGE_UNIT_RADIUS, batch.team, Constants.TEAM_FRIEND, false, true)
	if ok and type(units) == "table" then
		for _, unit in pairs(units) do
			local unitName = NPC.GetUnitName(unit)
			if type(unitName) == "string" and string.find(unitName, batch.unitPattern, 1, true) then
				return true
			end
		end
	end
	return false
end

function ChargePattern.Confirmed(batch)
	local confirmed = math.min(math.max(0, batch.startCharges - Abilities.Charges(batch.ability)), #batch.orders)
	while confirmed < #batch.orders and ChargePattern.UnitAt(batch, batch.orders[confirmed + 1].point) do
		confirmed = confirmed + 1
	end
	return confirmed
end

function ChargePattern.Unconfirmed(batch)
	return batch ~= nil and ChargePattern.Confirmed(batch) < #batch.orders
end

function ChargePattern.Queues(ability)
	local batch = ChargePattern.batch
	return ChargePattern.Unconfirmed(batch) and batch.abilityIndex == Entity.GetIndex(ability)
end

function ChargePattern.HoldsOrders(ability)
	local batch = ChargePattern.batch
	return ChargePattern.Unconfirmed(batch) and (ability == nil or batch.abilityIndex ~= Entity.GetIndex(ability))
end

function ChargePattern.Observe(context)
	local batch = ChargePattern.batch
	if not batch then
		return
	end
	local confirmed = ChargePattern.Confirmed(batch)
	if confirmed >= #batch.orders then
		ChargePattern.batch = nil
	elseif context.now > batch.orders[confirmed + 1].expireTime then
		ChargePattern.ReleaseBatch()
	end
end

function ChargePattern.ReleaseBatch()
	local batch = ChargePattern.batch
	if not batch then
		return
	end
	for index = ChargePattern.Confirmed(batch) + 1, #batch.orders do
		ChargePattern.Forget(batch.abilityName, batch.orders[index].issuedAt)
	end
	ChargePattern.batch = nil
end

function ChargePattern.Forget(name, issuedAt)
	for index = #ChargePattern.recent, 1, -1 do
		local entry = ChargePattern.recent[index]
		if entry.name == name and entry.time == issuedAt then
			table.remove(ChargePattern.recent, index)
		end
	end
end

function ChargePattern.Circumradius(shape)
	return (shape.spacing + Constants.CHARGE_PATTERN_MARGIN) / math.sqrt(3)
end

function ChargePattern.Anchor(context, target, shape, allowStationary)
	local arrival = Skillshots.HookArrival(context, target)
	if arrival then
		return arrival, true
	end
	local lift = TelekinesisLand.lifts[Units.Index(target)]
	if lift and lift.landTime and context.now < lift.landTime then
		local point = TelekinesisLand.FinalPoint(lift, context.now)
		return point, point ~= nil
	end
	if allowStationary and Units.StaysWithin(target, context.now, shape.armDelay, shape.radius * 0.5) then
		return Units.PredictPosition(target, shape.armDelay), false
	end
	return nil, false
end

function ChargePattern.Vertices(anchor, radius, angle)
	local vertices = {}
	for vertex = 0, 2 do
		local direction = angle + vertex * math.pi * 2 / 3
		vertices[#vertices + 1] = Geometry.Ground(anchor.x + math.cos(direction) * radius, anchor.y + math.sin(direction) * radius, anchor.z)
	end
	return vertices
end

function ChargePattern.Choose(context, anchor, shape, placed)
	local radius = ChargePattern.Circumradius(shape)
	local best, bestCount, bestReach
	for step = 0, Constants.CHARGE_PATTERN_STEPS - 1 do
		local vertices = ChargePattern.Vertices(anchor, radius, step / Constants.CHARGE_PATTERN_STEPS * math.pi * 2 / 3)
		local count, reach = 0, 0
		for _, point in ipairs(vertices) do
			local distance = context.myPosition:Distance2D(point)
			reach = math.max(reach, distance)
			if distance <= shape.range and ChargePattern.Clear(point, placed, shape.spacing) then
				count = count + 1
			end
		end
		if not best or count > bestCount or (count == bestCount and reach < bestReach) then
			best, bestCount, bestReach = vertices, count, reach
		end
	end
	return best, bestCount
end

function ChargePattern.Tick(context)
	if not Settings.arrivalTraps:Get() or Vendetta.Holds(context) then
		return false
	end
	for _, entry in ipairs(StolenLedger.entries) do
		if Orders.CanCast(entry.ability, context.now) then
			local shape = StolenCaster.Shape(context.me, entry.ability)
			if shape and shape.kind == "chargePattern" and shape.spacing > 0 then
				for _, hero in ipairs(context.enemies) do
					local anchor, fixed = ChargePattern.Anchor(context, hero, shape, false)
					local point = anchor and fixed and ChargePattern.NextPoint(context, entry.name, anchor, shape)
					if point then
						return StolenCaster.Execute(context, entry.ability, { cast = "position", position = point, chargeName = entry.name }, {})
					end
				end
			end
		end
	end
	return false
end

function ChargePattern.Remember(name, position, now)
	ChargePattern.recent[#ChargePattern.recent + 1] = { name = name, position = position, time = now }
	local plan = ChargePattern.plans[name]
	if plan then
		plan.expireTime = now + Constants.CHARGE_PLAN_TIME
	end
end

function ChargePattern.CancelCast(cast)
	ChargePattern.Forget(cast.abilityName, cast.issuedAt)
end

function ChargePattern.Placed(context, name, anchor, shape)
	local placed = {}
	for index = #ChargePattern.recent, 1, -1 do
		local entry = ChargePattern.recent[index]
		if context.now - entry.time > Constants.CHARGE_MEMORY_TIME then
			table.remove(ChargePattern.recent, index)
		elseif entry.name == name then
			placed[#placed + 1] = entry.position
		end
	end
	local ok, units = pcall(NPCs.InRadius, anchor, shape.range + shape.spacing * 2, context.myTeam, Constants.TEAM_FRIEND, false, true)
	if ok and type(units) == "table" then
		for _, unit in pairs(units) do
			local unitName = NPC.GetUnitName(unit)
			local position = Units.Position(unit)
			if position and type(unitName) == "string" and string.find(unitName, shape.unitPattern, 1, true) then
				placed[#placed + 1] = position
			end
		end
	end
	return placed
end

function ChargePattern.Clear(point, placed, spacing)
	for _, position in ipairs(placed) do
		if point:Distance2D(position) < spacing then
			return false
		end
	end
	return true
end

function ChargePattern.Plan(context, name, anchor, shape, placed)
	local plan = ChargePattern.plans[name]
	if plan and context.now <= plan.expireTime and plan.anchor:Distance2D(anchor) <= Constants.CHARGE_PLAN_DRIFT then
		return plan.vertices
	end
	local vertices = ChargePattern.Choose(context, anchor, shape, placed)
	ChargePattern.plans[name] = { anchor = anchor, vertices = vertices, expireTime = context.now + Constants.CHARGE_PLAN_TIME }
	return vertices
end

function ChargePattern.NextPoint(context, name, anchor, shape)
	local placed = ChargePattern.Placed(context, name, anchor, shape)
	local best, bestDistance
	for _, point in ipairs(ChargePattern.Plan(context, name, anchor, shape, placed)) do
		local distance = context.myPosition:Distance2D(point)
		if distance <= shape.range and Geometry.IsTraversable(point) and ChargePattern.Clear(point, placed, shape.spacing) and (not best or distance < bestDistance) then
			best, bestDistance = point, distance
		end
	end
	return best
end

function Combo.IsActive()
	return Settings.comboBind:IsDown()
end

function Combo.TrackActivation()
	local active = Combo.IsActive()
	if active and not Combo.wasActive then
		Combo.target = nil
		Combo.dormantSince = nil
		Combo.auditPending = true
		Combo.readySince = {}
		Combo.gates = {}
		Combo.controlHold = nil
	end
	Combo.wasActive = active
end

function Combo.NoteGate(id, reason)
	local counts = Combo.gates[id]
	if not counts then
		counts = {}
		Combo.gates[id] = counts
	end
	counts[reason] = (counts[reason] or 0) + 1
end

function Combo.StepRange(context, id)
	local ability = Resolve(context.me, id)
	if not ability or (not Abilities.IsItemName(id) and Abilities.Level(ability) <= 0) then
		return 0
	end
	return Abilities.CastRange(context.me, ability)
end

function Combo.ReachRange(context)
	if context.comboReachRange then
		return context.comboReachRange
	end
	local range = Units.AttackRange(context.me)
	for _, id in ipairs(Settings.comboSteps:ListEnabled()) do
		if id == "stolen" then
			for _, entry in ipairs(StolenLedger.entries) do
				local shape = StolenCaster.Shape(context.me, entry.ability)
				local reach = shape and (shape.range or shape.radius) or 0
				if reach < Constants.GLOBAL_RANGE then
					range = math.max(range, reach)
				end
			end
		elseif id ~= "steal" then
			range = math.max(range, Combo.StepRange(context, id))
		end
	end
	context.comboReachRange = range + Mobility.BlinkReach(context, true) + Settings.comboApproachExtra:Get()
	return context.comboReachRange
end

function Combo.Score(context, hero, position, mode, cursor)
	if mode == Constants.COMBO_TARGET_NEAREST then
		return context.myPosition:Distance2D(position)
	end
	if mode == Constants.COMBO_TARGET_LOWEST_HEALTH then
		return Entity.GetHealth(hero)
	end
	if mode == Constants.COMBO_TARGET_LOWEST_HEALTH_PERCENT then
		return Units.HealthFraction(hero)
	end
	if mode == Constants.COMBO_TARGET_EASIEST_KILL then
		return DamageModel.Required(hero) - DamageModel.ComboPotential(context, hero).total
	end
	return cursor and cursor:Distance2D(position) or context.myPosition:Distance2D(position)
end

function Combo.SelectTarget(context, current)
	local mode = Settings.comboTargetMode:Get()
	local reach = Combo.ReachRange(context)
	local cursor
	if mode == Constants.COMBO_TARGET_CURSOR then
		local ok, position = pcall(Input.GetWorldCursorPos)
		cursor = ok and position or nil
	end
	local currentIndex = current and Entity.GetIndex(current)
	local best, bestScore, currentScore
	for _, hero in ipairs(context.enemies) do
		local position = Units.Position(hero)
		local isCurrent = Entity.GetIndex(hero) == currentIndex
		if position and (isCurrent or not Units.IsUntargetable(hero)) and context.myPosition:Distance2D(position) <= reach then
			local score = Combo.Score(context, hero, position, mode, cursor)
			if isCurrent then
				currentScore = score
			end
			if not best or score < bestScore then
				best, bestScore = hero, score
			end
		end
	end
	if currentScore and bestScore > currentScore - (Constants.COMBO_SWITCH_MARGINS[mode] or 0) then
		return current
	end
	return best
end

function Combo.IsTracked(target)
	return target ~= nil and Entity.IsAlive(target) and not Entity.IsDormant(target)
end

function Combo.Holds(context, target)
	if target == nil or not Entity.IsAlive(target) then
		return false
	end
	if Entity.IsDormant(target) then
		Combo.dormantSince = Combo.dormantSince or context.now
		return context.now - Combo.dormantSince <= Constants.COMBO_DORMANT_GRACE
	end
	Combo.dormantSince = nil
	local position = Units.Position(target)
	return position ~= nil and context.myPosition:Distance2D(position) <= Combo.ReachRange(context) + Constants.COMBO_RELEASE_MARGIN
end

function Combo.AcquireTarget(context)
	local current = Combo.target
	if not Combo.Holds(context, current) then
		current = nil
		Combo.dormantSince = nil
	elseif Entity.IsDormant(current) or Settings.comboTargetLock:Get() == Constants.COMBO_LOCK_FIXED then
		return current
	end
	Combo.target = Combo.SelectTarget(context, current) or current
	return Combo.target
end

function Combo.DisplayTarget(context)
	if Combo.IsActive() then
		if Combo.IsTracked(Combo.target) then
			return Combo.target
		end
		return nil
	end
	if Settings.comboLinePreview:Get() then
		return Combo.SelectTarget(context)
	end
	return nil
end

function Combo.ChainAllows(context, ability, target)
	local remaining = Units.DisableRemaining(target, context.now)
	if remaining <= 0 then
		return true
	end
	if not Settings.comboChain:Get() then
		return false
	end
	return remaining <= Units.TimeToLand(context, ability, target) + Settings.comboChainMargin:Get() / 1000
end

function Combo.ImpactDelay(context, ability, step, target, distance)
	local delay = Abilities.CastPoint(ability)
	if step.delivery ~= "noTarget" then
		delay = delay + NPC.GetTimeToFace(context.me, target)
	end
	local speed = Abilities.FirstSpecial(ability, Constants.PROJECTILE_SPEED_KEYS)
	if speed > 0 then
		delay = delay + distance / speed
	end
	return delay
end

function Combo.LandsBeforeEthereal(context, ability, step, target, etherealImpact)
	if not etherealImpact then
		return false
	end
	local position = Units.Position(target)
	local distance = position and context.myPosition:Distance2D(position) or 0
	return context.now + Combo.ImpactDelay(context, ability, step, target, distance) < etherealImpact + Constants.ETHEREAL_LAND_MARGIN
end

function Combo.BlockReason(context, step, ability, target, etherealImpact)
	if step.ethereal and (etherealImpact ~= nil or NPC.HasModifier(target, Constants.ETHEREAL_MODIFIER)) then
		return "ethereal"
	end
	if step.damage and Combo.LandsBeforeEthereal(context, ability, step, target, etherealImpact) then
		return "ethereal"
	end
	if KhandaAbuse.HoldsProc(context, ability) then
		return "khanda"
	end
	if StolenCaster.DisplacementHeld(context, ability, step.id, target) then
		return "displaced"
	end
	if step.id == "rubick_telekinesis" and NPC.HasAnyModifier(target, Constants.TELEKINESIS_BLOCKING_MODIFIERS) then
		return "blocked"
	end
	if Shields.Blocks(context, ability, target, step.delivery == "target", step.piercesImmunity == true, step.disable ~= nil) then
		return "shield"
	end
	if step.disable == "hard" and not Combo.ChainAllows(context, ability, target) then
		return "chain"
	end
	if (step.disable == "silence" and Units.IsSilenced(target)) or (step.disable == "root" and (Units.IsRooted(target) or Units.IsHardDisabled(target))) then
		return "disabled"
	end
	return nil
end

function Combo.TryStep(context, step, ability, target, distance)
	local range = Abilities.CastRange(context.me, ability)
	if step.delivery == "target" then
		if distance <= range then
			Orders.CastTarget(ability, target, context.now)
			if step.ethereal then
				local travel = Combo.ImpactDelay(context, ability, step, target, distance)
				Pending.Add(target, 0, context.now + travel + Constants.PENDING_GRACE, true, ability, context.now, context.now + travel)
			end
			Combo.NoteGate(step.id, "cast")
			return true, range
		end
		Combo.NoteGate(step.id, "range")
		return false, range
	end
	local radius = Abilities.FirstSpecial(ability, { "radius", "blast_radius", "debuff_radius", "area_of_effect", "aoe" })
	if step.delivery == "point" then
		if distance <= range + radius * 0.5 then
			Combo.NoteGate(step.id, "cast")
			return Orders.CastPosition(ability, Units.Position(target), context.now), range
		end
		Combo.NoteGate(step.id, "range")
		return false, range
	end
	if radius > 0 and distance <= radius then
		Combo.NoteGate(step.id, "cast")
		return Orders.CastNoTarget(ability, context.now), radius
	end
	Combo.NoteGate(step.id, "range")
	return false, radius
end

function Combo.WithoutTarget(context)
	for _, id in ipairs(Settings.comboSteps:ListEnabled()) do
		if id == "stolen" then
			if StolenCaster.TryAbilities(context, { minimum = Settings.comboAreaMinimum:Get(), allowBlink = false, areaOnly = true, avoidOverlap = true, holdProcs = true }) then
				return true
			end
		elseif id == "steal" then
			if AutoSteal.ComboTick(context, nil) then
				return true
			end
		end
	end
	return false
end

function Combo.StepKind(step)
	if step.setup then
		return "setup"
	end
	if step.disable == "hard" then
		return "control"
	end
	return "other"
end

function Combo.TryFixed(context, id, target, etherealImpact)
	local step = Constants.COMBO_BY_ID[id]
	local ability = Resolve(context.me, id)
	local position = Units.Position(target)
	if not step or not ability or not position then
		return false, nil
	end
	local reason = Orders.CastBlocker(ability, context.now) or Combo.BlockReason(context, step, ability, target, etherealImpact)
	if reason then
		Combo.NoteGate(id, reason)
		return false, nil
	end
	local distance = context.myPosition:Distance2D(position)
	local keyDisable = step.disable ~= nil and step.delivery == "target" and distance <= Abilities.CastRange(context.me, ability)
	if keyDisable and Settings.breakLinkens:Get() and NPC.IsLinkensProtected(target) and LinkensBreaker.Try(context, target, ability) then
		return true, nil
	end
	return Combo.TryStep(context, step, ability, target, distance)
end

function Combo.ReadyDelayed(context)
	local need
	for _, entry in ipairs(StolenLedger.entries) do
		if Orders.CanCast(entry.ability, context.now) then
			local shape = StolenCaster.Shape(context.me, entry.ability)
			if StolenCaster.Category(entry, shape) == "delayed" and not shape.persist then
				need = math.min(need or math.huge, StolenCaster.RequiredStill(entry.ability, shape, Abilities.CastPoint(entry.ability)))
			end
		end
	end
	return need
end

function Combo.SetupFits(context, ability, need)
	local profile = Knowledge.EffectProfile(Abilities.Name(ability))
	if not profile or not profile.still then
		return false
	end
	local duration = Effects.Duration(ability, profile)
	if profile.invulnerable then
		return duration >= need
	end
	return duration + Constants.LANDING_REACTION >= need
end

function Combo.NoteRange(shortest, range)
	if range and range > 0 and range < Constants.GLOBAL_RANGE and (not shortest or range < shortest) then
		return range
	end
	return shortest
end

function Combo.TryDelayed(context, target, steps, enabled)
	if not enabled.stolen then
		return false, nil
	end
	return StolenCaster.TryAbilities(context, { target = target, minimum = 1, allowBlink = false, category = "delayed", kinds = { chargePattern = true }, holdProcs = true })
end

function Combo.ControlTargets(context, target)
	local targets = { target }
	if Settings.comboControlMode:Get() ~= Constants.COMBO_CONTROL_ALL then
		return targets
	end
	local others = {}
	local targetIndex = Entity.GetIndex(target)
	for _, hero in ipairs(context.enemies) do
		local position = Units.Position(hero)
		if position and Entity.GetIndex(hero) ~= targetIndex and not Units.IsUntargetable(hero) then
			others[#others + 1] = { hero = hero, distance = context.myPosition:Distance2D(position) }
		end
	end
	table.sort(others, function(first, second)
		return first.distance < second.distance
	end)
	for _, other in ipairs(others) do
		targets[#targets + 1] = other.hero
	end
	return targets
end

function Combo.TryControl(context, target, steps, enabled, etherealImpact)
	local shortestRange
	local candidates = Combo.ControlTargets(context, target)
	for _, id in ipairs(steps) do
		local step = Constants.COMBO_BY_ID[id]
		if id == "stolen" or (step and Combo.StepKind(step) == "control") then
			for _, candidate in ipairs(candidates) do
				local issued, range
				if id == "stolen" then
					issued, range = StolenCaster.TryAbilities(context, { target = candidate, minimum = Settings.comboAreaMinimum:Get(), allowBlink = Settings.comboApproach:Get() and candidate == target, avoidOverlap = true, category = "control", holdProcs = true })
				else
					issued, range = Combo.TryFixed(context, id, candidate, etherealImpact)
				end
				if issued then
					return true, nil
				end
				if candidate == target then
					shortestRange = Combo.NoteRange(shortestRange, range)
				end
			end
		end
	end
	return false, shortestRange
end

function Combo.TryBurst(context, target, steps, enabled, etherealImpact)
	local shortestRange
	for _, id in ipairs(steps) do
		local issued, range = false, nil
		if id == "stolen" then
			issued, range = StolenCaster.TryAbilities(context, { target = target, minimum = Settings.comboAreaMinimum:Get(), allowBlink = Settings.comboApproach:Get(), avoidOverlap = true, category = "other", holdProcs = true, magicNotBefore = etherealImpact })
		elseif id ~= "steal" then
			local step = Constants.COMBO_BY_ID[id]
			if step and Combo.StepKind(step) == "other" then
				issued, range = Combo.TryFixed(context, id, target, etherealImpact)
			end
		end
		if issued then
			return true, nil
		end
		shortestRange = Combo.NoteRange(shortestRange, range)
	end
	return false, shortestRange
end

function Combo.TrySteal(context, target, steps, enabled)
	if enabled.steal and AutoSteal.ComboTick(context, target) then
		return true, nil
	end
	return false, nil
end

function Combo.TrySetup(context, target, steps, enabled, etherealImpact)
	local need = Combo.ReadyDelayed(context)
	if not need or Units.StationaryRemaining(target, context.now) >= need then
		return false, nil
	end
	local shortestRange
	for _, id in ipairs(steps) do
		local issued, range = false, nil
		if id == "stolen" then
			issued, range = StolenCaster.TryAbilities(context, { target = target, minimum = 1, allowBlink = false, avoidOverlap = true, category = "control", setupNeed = need, holdProcs = true })
		else
			local step = Constants.COMBO_BY_ID[id]
			local ability = Resolve(context.me, id)
			if step and ability and (step.setup or step.disable == "hard" or step.disable == "root") and Combo.SetupFits(context, ability, need) and Combo.ChainAllows(context, ability, target) then
				issued, range = Combo.TryFixed(context, id, target, etherealImpact)
			end
		end
		if issued then
			return true, nil
		end
		shortestRange = Combo.NoteRange(shortestRange, range)
	end
	return false, shortestRange
end

function Combo.DelayedFallback(context, target)
	return Units.StationaryRemaining(target, context.now) <= 0 and not TelekinesisLand.Airborne(target, context.now, 0)
end

function Combo.TryDelayedFallback(context, target, steps, enabled, etherealImpact)
	if not enabled.stolen or not Combo.DelayedFallback(context, target) then
		return false, nil
	end
	return StolenCaster.TryAbilities(context, { target = target, minimum = Settings.comboAreaMinimum:Get(), allowBlink = false, avoidOverlap = true, category = "delayed", holdProcs = true, magicNotBefore = etherealImpact })
end

function Combo.EtherealFirst(steps)
	local etherealIndex, firstDamageIndex
	for index, id in ipairs(steps) do
		local step = Constants.COMBO_BY_ID[id]
		if id == "item_ethereal_blade" then
			etherealIndex = index
		elseif not firstDamageIndex and (id == "stolen" or (step and step.damage)) then
			firstDamageIndex = index
		end
	end
	if not etherealIndex or not firstDamageIndex or etherealIndex < firstDamageIndex then
		return steps
	end
	local ordered = {}
	for index, id in ipairs(steps) do
		if index == firstDamageIndex then
			ordered[#ordered + 1] = "item_ethereal_blade"
		end
		if index ~= etherealIndex then
			ordered[#ordered + 1] = id
		end
	end
	return ordered
end

function Combo.CanCloseIn(context)
	if Settings.comboAttack:Get() then
		return true
	end
	return Settings.comboApproach:Get() and (Settings.comboApproachExtra:Get() > 0 or Mobility.ReadyBlink(context) ~= nil)
end

function Combo.ControlOutOfRange(context, target, steps)
	local position = Units.Position(target)
	if not position or not Combo.CanCloseIn(context) then
		return false
	end
	local distance = context.myPosition:Distance2D(position)
	for _, id in ipairs(steps) do
		local step = Constants.COMBO_BY_ID[id]
		local ability = step and step.disable == "hard" and Resolve(context.me, id) or nil
		if ability and Orders.IsReady(ability, context.now) and not Units.SelfBlocker(ability) and not Combo.BlockReason(context, step, ability, target, nil) then
			local gap = distance - Abilities.CastRange(context.me, ability)
			if gap > 0 and gap <= Constants.CONTROL_HOLD_REACH then
				return true
			end
		end
	end
	return false
end

function Combo.HoldsBurst(context, target, steps)
	if not Combo.ControlOutOfRange(context, target, steps) then
		Combo.controlHold = nil
		return false
	end
	local targetIndex = Entity.GetIndex(target)
	local hold = Combo.controlHold
	if not hold or hold.targetIndex ~= targetIndex then
		hold = { targetIndex = targetIndex, since = context.now }
		Combo.controlHold = hold
	end
	return context.now - hold.since <= Constants.CONTROL_HOLD_TIME
end

Combo.PHASES = { Combo.TryDelayed, Combo.TryControl, Combo.TryBurst, Combo.TrySteal, Combo.TrySetup, Combo.TryDelayedFallback }

function Combo.Tick(context)
	if not Combo.IsActive() then
		Combo.target = nil
		Combo.dormantSince = nil
		return false
	end
	local target = Combo.AcquireTarget(context)
	if Combo.auditPending and target then
		Combo.auditPending = false
		DamageAudit.Begin(context, target)
	end
	local steps = Combo.EtherealFirst(Settings.comboSteps:ListEnabled())
	local enabled = {}
	for _, id in ipairs(steps) do
		enabled[id] = true
	end
	local targetPosition = Combo.IsTracked(target) and Units.Position(target) or nil
	if Vendetta.Holds(context) then
		if targetPosition and not Units.IsUntargetable(target) and Effects.Remaining(target, context.now, "invulnerable", false) <= 0 then
			return Orders.Attack(context, target)
		end
		return false
	end
	if targetPosition and enabled.stolen and DelayedStrike.TryHero(context, target, true) then
		return true
	end
	if not targetPosition or Units.IsUntargetable(target) or Effects.Remaining(target, context.now, "invulnerable", false) > 0 then
		return Combo.WithoutTarget(context)
	end
	local etherealImpact = Pending.EtherealImpact(target)
	local holdBurst = Combo.HoldsBurst(context, target, steps)
	local shortestRange
	for _, phase in ipairs(Combo.PHASES) do
		if phase ~= Combo.TryBurst or not holdBurst then
			local issued, range = phase(context, target, steps, enabled, etherealImpact)
			if issued then
				return true
			end
			shortestRange = Combo.NoteRange(shortestRange, range)
		end
	end
	local distance = context.myPosition:Distance2D(targetPosition)
	if Settings.comboApproach:Get() and shortestRange and distance > shortestRange then
		if Approach.Reach(context, target, shortestRange, { extra = Settings.comboApproachExtra:Get() }) then
			return true
		end
	end
	if Settings.comboAttack:Get() then
		return Orders.Attack(context, target)
	end
	return false
end

function Summons.Reset()
	Summons.lastOrders = {}
	Summons.manualUntil = {}
end

function Summons.NoteManual(order, myIndex, now)
	local units = { order.npc }
	if order.orderIssuer == Constants.ORDER_ISSUER_SELECTED then
		local ok, selected = pcall(Player.GetSelectedUnits, order.player)
		if ok and type(selected) == "table" then
			units = selected
		end
	end
	for _, unit in pairs(units) do
		local unitIndex = Units.Index(unit)
		if unitIndex and unitIndex ~= myIndex then
			Summons.manualUntil[unitIndex] = now + Constants.SUMMON_MANUAL_PAUSE
		end
	end
end

function Summons.IsControlled(unit, playerId)
	local ok, controlled = pcall(NPC.IsControllableByPlayer, unit, playerId)
	return ok and controlled == true
end

function Summons.Collect(context)
	local units = {}
	local okPlayer, playerId = pcall(Player.GetPlayerID, context.player)
	local okUnits, all = pcall(NPCs.GetAll)
	if not okPlayer or type(playerId) ~= "number" or not okUnits or type(all) ~= "table" then
		return units
	end
	local myIndex = Entity.GetIndex(context.me)
	for _, unit in pairs(all) do
		if Entity.GetIndex(unit) ~= myIndex and Entity.IsSameTeam(unit, context.me) and Entity.IsAlive(unit) and not Entity.IsDormant(unit) and not NPC.IsCourier(unit) and not NPC.IsWard(unit) and not NPC.IsStructure(unit) and Summons.IsControlled(unit, playerId) then
			units[#units + 1] = unit
		end
	end
	return units
end

function Summons.Reaches(unit, target)
	local position = Units.Position(unit)
	local targetPosition = Units.Position(target)
	if not position or not targetPosition then
		return false
	end
	local ok, speed = pcall(NPC.GetMoveSpeed, unit)
	if ok and type(speed) == "number" and speed > 0 then
		return true
	end
	return position:Distance2D(targetPosition) <= Units.AttackRange(unit) + NPC.GetHullRadius(target)
end

function Summons.Tick(context)
	local target = Combo.target
	if not Settings.comboSummons:Get() or not Combo.IsTracked(target) or Units.IsUntargetable(target) or not OrderGate.Ready(context.now) then
		return false
	end
	local targetIndex = Entity.GetIndex(target)
	for _, unit in ipairs(Summons.Collect(context)) do
		local unitIndex = Entity.GetIndex(unit)
		local last = Summons.lastOrders[unitIndex]
		local fresh = last ~= nil and last.targetIndex == targetIndex and context.now - last.time < Constants.SUMMON_ORDER_INTERVAL
		if not fresh and (Summons.manualUntil[unitIndex] or -math.huge) <= context.now and Summons.Reaches(unit, target) then
			Player.AttackTarget(context.player, unit, target, false, false, true, Constants.ORDER_IDENTIFIER)
			OrderGate.Commit("summon" .. unitIndex, context.now, 0)
			Summons.lastOrders[unitIndex] = { targetIndex = targetIndex, time = context.now }
			return true
		end
	end
	return false
end

function RadiusRenderer.ParticlePath()
	local styleName = Constants.RADIUS_STYLE_NAMES[Settings.radiusStyle:Get() + 1] or Constants.RADIUS_STYLE_NAMES[1]
	if type(LIB_HEROES_DATA) == "table" and type(LIB_HEROES_DATA.particles_path_for_radius) == "table" then
		local path = LIB_HEROES_DATA.particles_path_for_radius[styleName]
		if type(path) == "string" and path ~= "" then
			return path
		end
	end
	return Constants.RADIUS_STYLE_FALLBACK_PATHS[styleName]
end

function RadiusRenderer.BeginFrame()
	RadiusRenderer.used = {}
end

function RadiusRenderer.Destroy(key)
	local particle = RadiusRenderer.particles[key]
	if particle then
		Particle.Destroy(particle.index)
		RadiusRenderer.particles[key] = nil
	end
end

function RadiusRenderer.DestroyAll()
	for key in pairs(RadiusRenderer.particles) do
		RadiusRenderer.Destroy(key)
	end
end

function RadiusRenderer.EndFrame()
	for key in pairs(RadiusRenderer.particles) do
		if not RadiusRenderer.used[key] then
			RadiusRenderer.Destroy(key)
		end
	end
end

function RadiusRenderer.Draw(key, owner, position, radius, color)
	RadiusRenderer.used[key] = true
	local path = RadiusRenderer.ParticlePath()
	if not path then
		return
	end
	local ownerIndex = Units.Index(owner)
	local particle = RadiusRenderer.particles[key]
	if particle and (particle.path ~= path or particle.ownerIndex ~= ownerIndex) then
		RadiusRenderer.Destroy(key)
		particle = nil
	end
	if not particle then
		local index
		if owner then
			index = Particle.Create(path, Constants.ATTACH_FOLLOW, owner)
		else
			index = Particle.Create(path, Constants.ATTACH_WORLD)
		end
		if not index then
			return
		end
		particle = { index = index, path = path, ownerIndex = ownerIndex }
		RadiusRenderer.particles[key] = particle
	end
	if position and (not particle.position or particle.position:Distance2D(position) > 1) then
		Particle.SetControlPoint(particle.index, 0, Geometry.Ground(position.x, position.y, position.z) + Vector(0, 0, 8))
		particle.position = position
	end
	local signature = string.format("%d:%d:%d:%d:%d", math.floor(radius), math.floor(color.r), math.floor(color.g), math.floor(color.b), math.floor(color.a))
	if particle.signature ~= signature then
		Particle.SetControlPoint(particle.index, 1, Vector(color.r, color.g, color.b))
		Particle.SetControlPoint(particle.index, 2, Vector(radius, color.a, 0))
		Particle.SetControlPoint(particle.index, 3, Vector(1, 0, 0))
		particle.signature = signature
	end
end

function StealWindow.Text(size, text, x, y, color)
	local font = Theme.Font()
	local shadow = Theme.Color("text_shadow")
	if shadow.a > 0 then
		Render.Text(font, size, text, Vec2(x + 1, y + 1), shadow)
	end
	Render.Text(font, size, text, Vec2(x, y), color)
end

function StealWindow.TextExtent(size, text)
	return Render.TextSize(Theme.Font(), size, text)
end

function StealWindow.CenteredText(size, text, centerX, centerY, color)
	local extent = StealWindow.TextExtent(size, text)
	StealWindow.Text(size, text, centerX - extent.x / 2, centerY - extent.y / 2, color)
end

function StealWindow.Load()
	StealWindow.x = Config.ReadInt(Constants.CONFIG_NAME, "window_x", 320)
	StealWindow.y = Config.ReadInt(Constants.CONFIG_NAME, "window_y", 180)
end

function StealWindow.SavePosition()
	Config.WriteInt(Constants.CONFIG_NAME, "window_x", math.floor(StealWindow.x))
	Config.WriteInt(Constants.CONFIG_NAME, "window_y", math.floor(StealWindow.y))
end

function StealWindow.ResetInput()
	StealWindow.drag = nil
	StealWindow.pressed = {}
	StealWindow.releaseFrames = {}
end

function StealWindow.Toggle()
	StealWindow.open = not StealWindow.open
	StealWindow.ResetInput()
end

function StealWindow.Close()
	StealWindow.open = false
	StealWindow.ResetInput()
end

function StealWindow.Rows(me)
	local rows = {}
	local seenUnits = {}
	local showHidden = Settings.windowShowHidden:Get()
	for _, hero in pairs(Heroes.GetAll()) do
		local unitName = NPC.GetUnitName(hero)
		if not Entity.IsSameTeam(hero, me) and not NPC.IsIllusion(hero) and unitName ~= Constants.HERO_NAME and not seenUnits[unitName] then
			seenUnits[unitName] = true
			local abilities, seenNames = {}, {}
			for slot = 0, Constants.MAX_ABILITY_SLOT do
				local ability = NPC.GetAbilityByIndex(hero, slot)
				if ability and Abilities.IsStealable(ability) then
					local name = Abilities.Name(ability)
					if not seenNames[name] and (showHidden or not Abilities.IsHidden(ability) or CastTracker.WasCast(hero, name)) then
						seenNames[name] = true
						abilities[#abilities + 1] = { name = name, ability = ability }
					end
				end
			end
			rows[#rows + 1] = { hero = hero, unitName = unitName, playerId = Hero.GetPlayerID(hero), abilities = abilities, lastCast = CastTracker.LastCastName(hero) }
		end
	end
	table.sort(rows, function(first, second)
		return first.playerId < second.playerId
	end)
	return rows
end

function StealWindow.CooldownOf(hero, name, ability, now)
	if hero and Entity.IsDormant(hero) then
		local remaining = CooldownMemory.Remaining(hero, name, now)
		if remaining then
			return remaining, true
		end
		return 0, false
	end
	if not ability then
		return 0, false
	end
	return Abilities.Cooldown(ability), false
end

function StealWindow.ShortSeconds(seconds)
	if seconds >= 10 then
		return tostring(math.floor(seconds + 0.5))
	end
	return string.format("%.1f", seconds)
end

function StealWindow.IsUltimate(name, ability)
	if Knowledge.IsUltimate(name) then
		return true
	end
	local ok, ultimate = pcall(Ability.IsUltimate, ability)
	return ok and ultimate == true
end

function StealWindow.UltTimers(rows, now)
	local ults = {}
	for _, row in ipairs(rows) do
		for _, entry in ipairs(row.abilities) do
			if StealWindow.IsUltimate(entry.name, entry.ability) then
				local remaining, estimated = StealWindow.CooldownOf(row.hero, entry.name, entry.ability, now)
				ults[#ults + 1] = { hero = row.hero, unitName = row.unitName, name = entry.name, remaining = remaining, estimated = estimated }
			end
		end
	end
	table.sort(ults, function(first, second)
		if first.remaining ~= second.remaining then
			return first.remaining < second.remaining
		end
		return first.name < second.name
	end)
	return ults
end

function StealWindow.BuildLayout(me, now)
	local scale = (Menu.Scale() or 100) / 100 * Settings.windowScale:Get() / 100
	local metrics = {
		scale = scale,
		padding = math.floor(10 * scale),
		header = math.floor(30 * scale),
		icon = math.floor(34 * scale),
		gap = math.floor(5 * scale),
		label = math.floor(20 * scale),
		titleSize = math.floor(15 * scale),
		textSize = math.floor(13 * scale),
		badgeSize = math.floor(11 * scale),
		rounding = 5 * scale,
		cellRounding = 3 * scale,
	}
	metrics.heroWidth = math.floor(metrics.icon * 1.78)
	local rows = StealWindow.Rows(me)
	local abilityByName, heroByName = {}, {}
	local maxAbilities = 1
	for _, row in ipairs(rows) do
		maxAbilities = math.max(maxAbilities, #row.abilities)
		for _, entry in ipairs(row.abilities) do
			abilityByName[entry.name] = entry.ability
			heroByName[entry.name] = row.hero
		end
	end
	local gridWidth = metrics.heroWidth + metrics.gap * 2 + maxAbilities * (metrics.icon + metrics.gap) - metrics.gap
	local width = math.max(math.floor(400 * scale), metrics.padding * 2 + gridWidth)
	local screen = Render.ScreenSize()
	StealWindow.x = math.max(0, math.min(StealWindow.x, screen.x - width))
	StealWindow.y = math.max(0, math.min(StealWindow.y, screen.y - (StealWindow.lastHeight or 0)))
	local x, y = StealWindow.x, StealWindow.y
	local layout = { metrics = metrics, rows = rows, grid = {}, strip = {}, held = {}, ults = {}, width = width, abilityByName = abilityByName }
	local cursor = y + metrics.header + metrics.padding
	if Settings.windowUltTimers:Get() then
		local ults = StealWindow.UltTimers(rows, now)
		if #ults > 0 then
			local iconSize = math.floor(metrics.icon * 0.8)
			local heroSize = math.floor(iconSize * 1.78)
			local textWidth = math.floor(metrics.icon * 1.3)
			local itemWidth = heroSize + iconSize + textWidth + metrics.gap * 3
			local perRow = math.max(1, math.floor((width - metrics.padding * 2 + metrics.gap) / itemWidth))
			layout.ultLabel = { x + metrics.padding, cursor }
			cursor = cursor + metrics.label
			for index, ult in ipairs(ults) do
				local column = (index - 1) % perRow
				local line = math.floor((index - 1) / perRow)
				local itemX = x + metrics.padding + column * itemWidth
				local itemY = cursor + line * (iconSize + metrics.gap)
				ult.heroRect = { itemX, itemY, itemX + heroSize, itemY + iconSize }
				ult.iconRect = { itemX + heroSize + metrics.gap, itemY, itemX + heroSize + metrics.gap + iconSize, itemY + iconSize }
				ult.textPosition = { ult.iconRect[3] + metrics.gap, itemY + (iconSize - metrics.textSize) / 2 }
				layout.ults[index] = ult
			end
			cursor = cursor + math.ceil(#ults / perRow) * (iconSize + metrics.gap) - metrics.gap + metrics.padding
		end
	end
	for rowIndex, row in ipairs(rows) do
		local rowY = cursor + (rowIndex - 1) * (metrics.icon + metrics.gap)
		row.heroRect = { x + metrics.padding, rowY, x + metrics.padding + metrics.heroWidth, rowY + metrics.icon }
		for abilityIndex, entry in ipairs(row.abilities) do
			local cellX = x + metrics.padding + metrics.heroWidth + metrics.gap * 2 + (abilityIndex - 1) * (metrics.icon + metrics.gap)
			layout.grid[#layout.grid + 1] = { name = entry.name, ability = entry.ability, hero = row.hero, rect = { cellX, rowY, cellX + metrics.icon, rowY + metrics.icon }, lastCast = row.lastCast == entry.name }
		end
	end
	cursor = cursor + math.max(#rows, 1) * (metrics.icon + metrics.gap) - metrics.gap + metrics.padding
	layout.separatorY = cursor
	cursor = cursor + metrics.padding
	layout.stripLabel = { x + metrics.padding, cursor }
	cursor = cursor + metrics.label
	local perRow = math.max(1, math.floor((width - metrics.padding * 2 + metrics.gap) / (metrics.icon + metrics.gap)))
	local order = StealPriority.order
	for index, name in ipairs(order) do
		local column = (index - 1) % perRow
		local line = math.floor((index - 1) / perRow)
		local cellX = x + metrics.padding + column * (metrics.icon + metrics.gap)
		local cellY = cursor + line * (metrics.icon + metrics.gap)
		layout.strip[index] = { name = name, index = index, ability = abilityByName[name], hero = heroByName[name], rect = { cellX, cellY, cellX + metrics.icon, cellY + metrics.icon } }
	end
	layout.stripArea = { x + metrics.padding, cursor, x + width - metrics.padding, cursor + math.max(1, math.ceil(#order / perRow)) * (metrics.icon + metrics.gap) - metrics.gap }
	cursor = layout.stripArea[4] + metrics.padding
	layout.heldLabel = { x + metrics.padding, cursor }
	cursor = cursor + metrics.label
	local entries = StolenLedger.entries
	local capacity = math.max(StolenLedger.capacity, 1)
	local bySlot = {}
	for _, entry in ipairs(entries) do
		bySlot[#bySlot + 1] = entry
	end
	table.sort(bySlot, function(first, second)
		return first.slot < second.slot
	end)
	local dropName = #entries >= capacity and entries[1] and entries[1].name or nil
	for slotIndex = 1, capacity do
		local cellX = x + metrics.padding + (slotIndex - 1) * (metrics.icon + metrics.gap * 4)
		local entry = bySlot[slotIndex]
		layout.held[slotIndex] = { entry = entry, dropsNext = entry ~= nil and entry.name == dropName, rect = { cellX, cursor, cellX + metrics.icon, cursor + metrics.icon } }
	end
	cursor = cursor + metrics.icon + metrics.textSize + metrics.padding
	layout.footer = { x + metrics.padding, cursor }
	cursor = cursor + metrics.label
	layout.hint = { x + metrics.padding, cursor }
	cursor = cursor + metrics.label
	layout.rect = { x, y, x + width, cursor }
	layout.header = { x, y, x + width, y + metrics.header }
	layout.close = { x + width - metrics.header, y, x + width, y + metrics.header }
	StealWindow.lastHeight = cursor - y
	return layout
end

function StealWindow.InsertionIndex(cursorX, cursorY)
	local strip = StealWindow.layout and StealWindow.layout.strip or {}
	if #strip == 0 then
		return nil
	end
	local best, bestDistance
	for _, item in ipairs(strip) do
		local centerX = (item.rect[1] + item.rect[3]) / 2
		local centerY = (item.rect[2] + item.rect[4]) / 2
		local distance = math.abs(cursorX - centerX) + math.abs(cursorY - centerY) * 2
		if not best or distance < bestDistance then
			best, bestDistance = item, distance
		end
	end
	if cursorX > (best.rect[1] + best.rect[3]) / 2 then
		return best.index + 1
	end
	return best.index
end

function StealWindow.FinishDrag(cursorX, cursorY)
	local drag = StealWindow.drag
	StealWindow.drag = nil
	if not drag then
		return
	end
	if drag.kind == "strip" and drag.moved then
		local targetIndex = StealWindow.InsertionIndex(cursorX, cursorY)
		if targetIndex then
			StealPriority.MoveBefore(drag.name, targetIndex)
			QueueLearning.OnMove(drag.name)
		end
	elseif drag.kind == "window" then
		StealWindow.SavePosition()
	end
end

function StealWindow.UpdateDrag(cursorX, cursorY)
	local drag = StealWindow.drag
	if not drag then
		return
	end
	if drag.kind == "window" then
		StealWindow.x = cursorX - drag.offsetX
		StealWindow.y = cursorY - drag.offsetY
	elseif math.abs(cursorX - drag.startX) + math.abs(cursorY - drag.startY) > Constants.DRAG_THRESHOLD then
		drag.moved = true
	end
end

function StealWindow.UserToggle(name)
	StealPriority.Toggle(name)
	if StealPriority.Rank(name) then
		QueueLearning.OnAdd(name)
	else
		QueueLearning.OnRemove(name)
	end
end

function StealWindow.UserPromote(name)
	local wasQueued = StealPriority.Rank(name) ~= nil
	StealPriority.Promote(name)
	if not wasQueued then
		QueueLearning.OnAdd(name)
	end
	QueueLearning.OnMove(name)
end

function StealWindow.UserRemove(name)
	StealPriority.Remove(name)
	QueueLearning.OnRemove(name)
end

function StealWindow.IsLockGesture(key)
	if key == Constants.KEY_MOUSE_MIDDLE then
		return true
	end
	return key == Constants.KEY_MOUSE_LEFT and (Input.IsKeyDown(Constants.KEY_SHIFT_LEFT) or Input.IsKeyDown(Constants.KEY_SHIFT_RIGHT))
end

function StealWindow.Press(key, cursorX, cursorY)
	local layout = StealWindow.layout
	if not layout then
		return
	end
	local isLeft = key == Constants.KEY_MOUSE_LEFT
	local isRight = key == Constants.KEY_MOUSE_RIGHT
	local lockGesture = StealWindow.IsLockGesture(key)
	if PointInRect(cursorX, cursorY, layout.close) then
		if isLeft then
			StealWindow.Close()
		end
		return
	end
	for _, item in ipairs(layout.strip) do
		if PointInRect(cursorX, cursorY, item.rect) then
			if lockGesture then
				StealLocks.Toggle(item.name)
			elseif isLeft then
				StealWindow.drag = { kind = "strip", name = item.name, startX = cursorX, startY = cursorY, moved = false }
			elseif isRight then
				StealWindow.UserRemove(item.name)
			end
			return
		end
	end
	for _, cell in ipairs(layout.grid) do
		if PointInRect(cursorX, cursorY, cell.rect) then
			if lockGesture then
				StealLocks.Toggle(cell.name)
			elseif isLeft then
				StealWindow.UserToggle(cell.name)
			elseif isRight then
				StealWindow.UserPromote(cell.name)
			end
			return
		end
	end
	for _, slot in ipairs(layout.held) do
		if slot.entry and PointInRect(cursorX, cursorY, slot.rect) then
			if lockGesture then
				StealLocks.Toggle(slot.entry.name)
			end
			return
		end
	end
	if isLeft and PointInRect(cursorX, cursorY, layout.header) then
		StealWindow.drag = { kind = "window", offsetX = cursorX - StealWindow.x, offsetY = cursorY - StealWindow.y }
	end
end

function StealWindow.MouseDown(key, cursorX, cursorY)
	local press = StealWindow.pressed[key]
	if press then
		return not press.consumed
	end
	local consumed = StealWindow.WantsMouse(cursorX, cursorY)
	StealWindow.pressed[key] = { consumed = consumed }
	StealWindow.releaseFrames[key] = 0
	if consumed and not StealWindow.drag then
		StealWindow.Press(key, cursorX, cursorY)
	end
	return not consumed
end

function StealWindow.MouseUp(key, cursorX, cursorY)
	local press = StealWindow.pressed[key]
	StealWindow.pressed[key] = nil
	StealWindow.releaseFrames[key] = nil
	if key == Constants.KEY_MOUSE_LEFT and StealWindow.drag then
		StealWindow.FinishDrag(cursorX, cursorY)
		return false
	end
	if press then
		return not press.consumed
	end
	return not StealWindow.WantsMouse(cursorX, cursorY)
end

function StealWindow.SyncButtons(cursorX, cursorY)
	for key in pairs(StealWindow.pressed) do
		if Input.IsKeyDown(key) then
			StealWindow.releaseFrames[key] = 0
		else
			local frames = (StealWindow.releaseFrames[key] or 0) + 1
			StealWindow.releaseFrames[key] = frames
			if frames >= Constants.RELEASE_FRAMES then
				StealWindow.MouseUp(key, cursorX, cursorY)
			end
		end
	end
end

function StealWindow.HandleKey(key, event)
	if not StealWindow.open then
		return true
	end
	if key == Constants.KEY_ESCAPE then
		if event == Constants.KEY_EVENT_DOWN then
			StealWindow.Close()
			return false
		end
		return true
	end
	if not Constants.WINDOW_MOUSE_KEYS[key] then
		return true
	end
	local cursorX, cursorY = Input.GetCursorPos()
	if event == Constants.KEY_EVENT_DOWN then
		return StealWindow.MouseDown(key, cursorX, cursorY)
	end
	if event == Constants.KEY_EVENT_UP then
		return StealWindow.MouseUp(key, cursorX, cursorY)
	end
	return true
end

function StealWindow.DrawBadge(metrics, rect, rank, accent, textColor)
	local text = tostring(rank)
	local extent = StealWindow.TextExtent(metrics.badgeSize, text)
	local badgeWidth = math.max(extent.x + 6 * metrics.scale, metrics.badgeSize + 3 * metrics.scale)
	local badgeHeight = metrics.badgeSize + 3 * metrics.scale
	local left = rect[3] - badgeWidth
	Render.FilledRect(Vec2(left, rect[2]), Vec2(rect[3], rect[2] + badgeHeight), accent, metrics.cellRounding)
	Render.Text(Theme.Font(), metrics.badgeSize, text, Vec2(left + (badgeWidth - extent.x) / 2, rect[2] + (badgeHeight - extent.y) / 2), textColor)
end

function StealWindow.DrawCooldown(metrics, palette, rect, ability, name, hero, now)
	if not ability then
		return
	end
	local cooldown, estimated = StealWindow.CooldownOf(hero, name, ability, now)
	if cooldown <= 0 then
		return
	end
	local okLength, length = pcall(Ability.GetCooldownLength, ability)
	local fraction = 1
	if okLength and type(length) == "number" and length > 0 then
		fraction = math.min(1, cooldown / length)
	end
	local height = (rect[4] - rect[2]) * fraction
	Render.FilledRect(Vec2(rect[1], rect[4] - height), Vec2(rect[3], rect[4]), Color(0, 0, 0, 150), metrics.cellRounding)
	local text = (estimated and "~" or "") .. StealWindow.ShortSeconds(cooldown)
	StealWindow.CenteredText(metrics.badgeSize + 2, text, (rect[1] + rect[3]) / 2, (rect[2] + rect[4]) / 2, estimated and palette.muted or palette.text)
end

function StealWindow.DrawLock(metrics, rect, accent, glyphColor)
	local size = metrics.badgeSize + 3 * metrics.scale
	local left, bottom = rect[1], rect[4]
	local top = bottom - size
	Render.FilledRect(Vec2(left, top), Vec2(left + size, bottom), accent, metrics.cellRounding)
	Render.Rect(Vec2(left + size * 0.32, top + size * 0.16), Vec2(left + size * 0.68, top + size * 0.62), glyphColor, size * 0.18, Constants.DRAW_FLAGS_NONE, math.max(1, 1.2 * metrics.scale))
	Render.FilledRect(Vec2(left + size * 0.22, top + size * 0.46), Vec2(left + size * 0.78, top + size * 0.86), glyphColor, math.max(1, metrics.scale))
end

function StealWindow.DrawCell(metrics, palette, name, rect, style)
	local size = rect[3] - rect[1]
	Render.FilledRect(Vec2(rect[1], rect[2]), Vec2(rect[3], rect[4]), palette.cell, metrics.cellRounding)
	local active = style.rank ~= nil or style.forceActive
	Render.Image(Images.Load(SpellIcon(name)), Vec2(rect[1], rect[2]), Vec2(size, size), Color(255, 255, 255, active and (style.alpha or 255) or 115), metrics.cellRounding, Constants.DRAW_FLAGS_NONE, Vec2(0, 0), Vec2(1, 1), active and 0 or 1)
	StealWindow.DrawCooldown(metrics, palette, rect, style.cooldownAbility, name, style.cooldownHero, style.now)
	if style.rank then
		Render.Rect(Vec2(rect[1], rect[2]), Vec2(rect[3], rect[4]), palette.accent, metrics.cellRounding, Constants.DRAW_FLAGS_NONE, 1.5 * metrics.scale)
		StealWindow.DrawBadge(metrics, rect, style.rank, palette.accent, palette.badgeText)
	end
	if style.warning then
		Render.FilledRect(Vec2(rect[1], rect[4] - 3 * metrics.scale), Vec2(rect[3], rect[4]), palette.warning, metrics.cellRounding)
	end
	if style.marker then
		Render.FilledCircle(Vec2((rect[1] + rect[3]) / 2, rect[4] - 4 * metrics.scale), 2.5 * metrics.scale, palette.accent)
	end
	if StealLocks.IsLocked(name) then
		StealWindow.DrawLock(metrics, rect, palette.accent, palette.badgeText)
	end
	if style.hovered then
		Render.Rect(Vec2(rect[1] - 1, rect[2] - 1), Vec2(rect[3] + 1, rect[4] + 1), palette.text, metrics.cellRounding, Constants.DRAW_FLAGS_NONE, 1)
	end
end

function StealWindow.Palette()
	local background = Theme.Color("main_background")
	return {
		background = background,
		header = Theme.colors.additional_background or Theme.colors.popup_background or Theme.Color("additional_background"),
		cell = Theme.Color("group_background"),
		accent = Theme.WithAlpha(Theme.Color("primary"), 255),
		text = Theme.Color("primary_widgets_text"),
		muted = Theme.Color("section_group_text"),
		outline = Theme.Color("outline"),
		separator = Theme.Color("separator"),
		shadow = Theme.Color("shadow"),
		badgeText = Theme.WithAlpha(background, 255),
		warning = Color(255, 150, 60, 255),
	}
end

function StealWindow.FormatSeconds(seconds)
	local total = math.max(0, math.floor(seconds + 0.5))
	return string.format("%d:%02d", math.floor(total / 60), total % 60)
end

function StealWindow.Draw(me, now)
	if not StealWindow.open then
		return
	end
	local cursorX, cursorY = Input.GetCursorPos()
	StealWindow.SyncButtons(cursorX, cursorY)
	StealWindow.UpdateDrag(cursorX, cursorY)
	local layout = StealWindow.BuildLayout(me, now)
	StealWindow.layout = layout
	local metrics = layout.metrics
	local palette = StealWindow.Palette()
	local drag = StealWindow.drag
	local pointerFree = drag == nil
	local rect = layout.rect
	local topLeft, bottomRight = Vec2(rect[1], rect[2]), Vec2(rect[3], rect[4])
	local blur = Theme.BlurStrength()
	if blur and palette.background.a < 255 then
		Render.Blur(topLeft, bottomRight, blur, 1.0, metrics.rounding, Constants.DRAW_FLAGS_NONE)
	end
	if palette.shadow.a > 0 then
		Render.Shadow(topLeft, bottomRight, palette.shadow, 16 * metrics.scale, metrics.rounding)
	end
	Render.FilledRect(topLeft, bottomRight, palette.background, metrics.rounding)
	local header = layout.header
	Render.FilledRect(Vec2(header[1], header[2]), Vec2(header[3], header[4]), palette.header, metrics.rounding)
	Render.FilledRect(Vec2(header[1], (header[2] + header[4]) / 2), Vec2(header[3], header[4]), palette.header)
	Render.Rect(topLeft, bottomRight, palette.outline, metrics.rounding, Constants.DRAW_FLAGS_NONE, 1)
	local iconSize = math.floor(metrics.header * 0.6)
	local iconTop = header[2] + (metrics.header - iconSize) / 2
	Render.Image(Images.Load(SpellIcon("rubick_spell_steal")), Vec2(header[1] + metrics.padding, iconTop), Vec2(iconSize, iconSize), Color(255, 255, 255, 255), metrics.cellRounding)
	local title = "Steal priority"
	local titleExtent = StealWindow.TextExtent(metrics.titleSize, title)
	StealWindow.Text(metrics.titleSize, title, header[1] + metrics.padding * 1.6 + iconSize, header[2] + (metrics.header - titleExtent.y) / 2, palette.text)
	local close = layout.close
	local closeColor = PointInRect(cursorX, cursorY, close) and palette.accent or palette.muted
	local crossSize = metrics.header * 0.18
	local crossX, crossY = (close[1] + close[3]) / 2, (close[2] + close[4]) / 2
	Render.Line(Vec2(crossX - crossSize, crossY - crossSize), Vec2(crossX + crossSize, crossY + crossSize), closeColor, 1.5 * metrics.scale)
	Render.Line(Vec2(crossX - crossSize, crossY + crossSize), Vec2(crossX + crossSize, crossY - crossSize), closeColor, 1.5 * metrics.scale)

	if layout.ultLabel then
		StealWindow.Text(metrics.textSize, "Enemy ultimates", layout.ultLabel[1], layout.ultLabel[2], palette.muted)
		for _, ult in ipairs(layout.ults) do
			local heroRect, iconRect = ult.heroRect, ult.iconRect
			Render.Image(Images.Load(HeroImage(ult.unitName)), Vec2(heroRect[1], heroRect[2]), Vec2(heroRect[3] - heroRect[1], heroRect[4] - heroRect[2]), Color(255, 255, 255, ult.estimated and 130 or 255), metrics.cellRounding)
			Render.Image(Images.Load(SpellIcon(ult.name)), Vec2(iconRect[1], iconRect[2]), Vec2(iconRect[3] - iconRect[1], iconRect[4] - iconRect[2]), Color(255, 255, 255, 255), metrics.cellRounding, Constants.DRAW_FLAGS_NONE, Vec2(0, 0), Vec2(1, 1), ult.remaining > 0 and 1 or 0)
			local text, color = "ready", palette.accent
			if ult.remaining > 0 then
				text = (ult.estimated and "~" or "") .. StealWindow.ShortSeconds(ult.remaining)
				color = ult.estimated and palette.muted or palette.text
			end
			StealWindow.Text(metrics.textSize, text, ult.textPosition[1], ult.textPosition[2], color)
		end
	end

	local hoveredName
	if #layout.rows == 0 then
		StealWindow.Text(metrics.textSize, "No enemies found", header[1] + metrics.padding, header[4] + metrics.padding, palette.muted)
	end
	for _, row in ipairs(layout.rows) do
		local heroRect = row.heroRect
		Render.Image(Images.Load(HeroImage(row.unitName)), Vec2(heroRect[1], heroRect[2]), Vec2(heroRect[3] - heroRect[1], heroRect[4] - heroRect[2]), Color(255, 255, 255, Entity.IsAlive(row.hero) and 255 or 110), metrics.cellRounding)
	end
	for _, cell in ipairs(layout.grid) do
		local hovered = pointerFree and PointInRect(cursorX, cursorY, cell.rect)
		if hovered then
			hoveredName = cell.name
		end
		StealWindow.DrawCell(metrics, palette, cell.name, cell.rect, { rank = StealPriority.Rank(cell.name), marker = cell.lastCast, hovered = hovered, cooldownAbility = cell.ability, cooldownHero = cell.hero, now = now })
	end

	Render.Line(Vec2(rect[1] + metrics.padding, layout.separatorY), Vec2(rect[3] - metrics.padding, layout.separatorY), palette.separator, 1)
	StealWindow.Text(metrics.textSize, "Queue: drag to reorder, RMB to remove", layout.stripLabel[1], layout.stripLabel[2], palette.muted)
	local draggingStrip = drag ~= nil and drag.kind == "strip" and drag.moved
	if #layout.strip == 0 then
		StealWindow.Text(metrics.textSize, "Empty: click spells above", layout.stripArea[1], layout.stripArea[2] + (metrics.icon - metrics.textSize) / 2, palette.muted)
	end
	for _, item in ipairs(layout.strip) do
		local hovered = pointerFree and PointInRect(cursorX, cursorY, item.rect)
		if hovered then
			hoveredName = item.name
		end
		local isDragged = draggingStrip and drag.name == item.name
		StealWindow.DrawCell(metrics, palette, item.name, item.rect, { rank = item.index, hovered = hovered, alpha = isDragged and 90 or 255, cooldownAbility = item.ability, cooldownHero = item.hero, now = now })
	end
	if draggingStrip then
		local targetIndex = StealWindow.InsertionIndex(cursorX, cursorY)
		local anchor = layout.strip[math.min(targetIndex, #layout.strip)]
		if anchor then
			local markerX = targetIndex > #layout.strip and anchor.rect[3] + metrics.gap / 2 or anchor.rect[1] - metrics.gap / 2
			Render.Line(Vec2(markerX, anchor.rect[2] - 2), Vec2(markerX, anchor.rect[4] + 2), palette.accent, 2 * metrics.scale)
		end
		Render.Image(Images.Load(SpellIcon(drag.name)), Vec2(cursorX - metrics.icon / 2, cursorY - metrics.icon / 2), Vec2(metrics.icon, metrics.icon), Color(255, 255, 255, 200), metrics.cellRounding)
	end

	StealWindow.Text(metrics.textSize, StolenLedger.capacity > 1 and "Stolen: orange will be replaced on next steal" or "Stolen", layout.heldLabel[1], layout.heldLabel[2], palette.muted)
	for _, slot in ipairs(layout.held) do
		local entry = slot.entry
		if entry then
			local hovered = pointerFree and PointInRect(cursorX, cursorY, slot.rect)
			if hovered then
				hoveredName = entry.name
			end
			StealWindow.DrawCell(metrics, palette, entry.name, slot.rect, { rank = StealPriority.Rank(entry.name), forceActive = true, warning = slot.dropsNext and StolenLedger.capacity > 1, hovered = hovered, cooldownAbility = entry.ability, now = now })
			local remaining = StolenLedger.Remaining(me, entry, now)
			if remaining < math.huge then
				StealWindow.CenteredText(metrics.badgeSize, StealWindow.FormatSeconds(remaining), (slot.rect[1] + slot.rect[3]) / 2, slot.rect[4] + metrics.textSize * 0.6, palette.muted)
			end
		else
			Render.FilledRect(Vec2(slot.rect[1], slot.rect[2]), Vec2(slot.rect[3], slot.rect[4]), palette.cell, metrics.cellRounding)
			Render.Rect(Vec2(slot.rect[1], slot.rect[2]), Vec2(slot.rect[3], slot.rect[4]), palette.outline, metrics.cellRounding, Constants.DRAW_FLAGS_NONE, 1)
		end
	end

	local footer = "LMB: add/remove from queue   RMB: make #1"
	local footerColor = palette.muted
	if hoveredName then
		local rank = StealPriority.Rank(hoveredName)
		footer = Abilities.DisplayName(hoveredName) .. (rank and ("  #" .. rank) or "") .. (StealLocks.IsLocked(hoveredName) and "  locked" or "")
		footerColor = palette.text
	end
	StealWindow.Text(metrics.textSize, footer, layout.footer[1], layout.footer[2], footerColor)
	StealWindow.Text(metrics.textSize, "MMB or Shift+LMB: lock   ESC: close", layout.hint[1], layout.hint[2], palette.muted)
end

function StealWindow.WantsMouse(cursorX, cursorY)
	return StealWindow.open and (StealWindow.drag ~= nil or (StealWindow.layout ~= nil and PointInRect(cursorX, cursorY, StealWindow.layout.rect)))
end

function Overlay.Anchor(hero)
	local origin = Units.Position(hero)
	if not origin then
		return nil, false
	end
	return Render.WorldToScreen(Vector(origin.x, origin.y, origin.z + NPC.GetHealthBarOffset(hero)))
end

function Overlay.DrawIcon(hero, anchor, accent, badgeText)
	local size = Settings.overheadIconSize:Get()
	local name = CastTracker.LastCastName(hero)
	local rank = name and StealPriority.Rank(name) or nil
	if not name or (not rank and Settings.drawOnlyRanked:Get()) then
		return
	end
	local left = anchor.x + Settings.overheadOffsetX:Get() - size / 2
	local top = anchor.y - Settings.overheadOffsetY:Get() - size
	Render.Image(Images.Load(SpellIcon(name)), Vec2(left, top), Vec2(size, size), Color(255, 255, 255, rank and 255 or 170), 3, Constants.DRAW_FLAGS_NONE, Vec2(0, 0), Vec2(1, 1), rank and 0 or 1)
	if rank then
		local metrics = { scale = size / 26, badgeSize = math.max(9, math.floor(size * 0.42)), cellRounding = 3 }
		Render.Rect(Vec2(left, top), Vec2(left + size, top + size), accent, 3, Constants.DRAW_FLAGS_NONE, 1.5)
		StealWindow.DrawBadge(metrics, { left, top, left + size, top + size }, rank, accent, badgeText)
	end
end

function Overlay.DrawBar(left, top, fraction, fillColor, text)
	local width, height = Settings.killBarWidth:Get(), Settings.killBarHeight:Get()
	Render.FilledRect(Vec2(left, top), Vec2(left + width, top + height), Settings.killBarBackground:Get(), 2)
	Render.FilledRect(Vec2(left, top), Vec2(left + width * fraction, top + height), fillColor, 2)
	if text then
		StealWindow.CenteredText(math.max(10, height + 6), text, left + width / 2, top + height / 2, Theme.Color("primary_widgets_text"))
	end
end

function Overlay.BarText(potential, required, lethalText)
	if not Settings.killBarNumbers:Get() then
		return nil
	end
	if potential >= required then
		return lethalText
	end
	return tostring(math.ceil(required - potential))
end

function Overlay.BarLeft(anchor)
	return anchor.x + Settings.killBarOffsetX:Get() - Settings.killBarWidth:Get() / 2
end

function Overlay.DrawKillBar(hero, anchor)
	local preview = KillSteal.preview[Entity.GetIndex(hero)]
	if not preview or preview.required <= 0 or preview.potential <= 0 then
		return nil
	end
	local top = anchor.y - Settings.killBarOffsetY:Get()
	local fraction = math.min(1, preview.potential / preview.required)
	Overlay.DrawBar(Overlay.BarLeft(anchor), top, fraction, fraction >= 1 and Settings.killBarReady:Get() or Settings.killBarPartial:Get(), Overlay.BarText(preview.potential, preview.required, "KS"))
	return top + Settings.killBarHeight:Get()
end

function Overlay.DrawComboBar(context, hero, anchor, below)
	local required = DamageModel.Required(hero)
	if required <= 0 then
		return
	end
	local potential = DamageModel.ComboPotential(context, hero).total
	if potential <= 0 then
		return
	end
	local top = below and below + Constants.BAR_GAP or anchor.y - Settings.killBarOffsetY:Get()
	local fraction = math.min(1, potential / required)
	Overlay.DrawBar(Overlay.BarLeft(anchor), top, fraction, fraction >= 1 and Settings.comboBarReady:Get() or Settings.comboBarPartial:Get(), Overlay.BarText(potential, required, "KO"))
end

function Overlay.DrawComboLine(context)
	local target = Combo.DisplayTarget(context)
	local targetPosition = Units.Position(target)
	if not target or not targetPosition then
		return
	end
	local lift = Vector(0, 0, Constants.LINE_HEIGHT)
	local from = Render.WorldToScreen(context.myPosition + lift)
	local to = Render.WorldToScreen(targetPosition + lift)
	local screen = Render.ScreenSize()
	local limitX, limitY = screen.x * Constants.LINE_SCREEN_BOUND, screen.y * Constants.LINE_SCREEN_BOUND
	if not from or not to or math.abs(from.x) > limitX or math.abs(to.x) > limitX or math.abs(from.y) > limitY or math.abs(to.y) > limitY then
		return
	end
	local offsetX, offsetY = to.x - from.x, to.y - from.y
	local length = math.sqrt(offsetX * offsetX + offsetY * offsetY)
	if length < 1 then
		return
	end
	local directionX, directionY = offsetX / length, offsetY / length
	local color = Settings.comboLineColor:Get()
	local width = Settings.comboLineWidth:Get()
	Render.Line(from, to, Theme.WithAlpha(color, math.floor(color.a * Constants.LINE_BASE_ALPHA)), width)
	local dash = width * Constants.LINE_DASH_FACTOR
	local period = dash * 2
	local position = (context.now * Settings.comboLineSpeed:Get()) % period - period
	while position < length do
		local startAt, endAt = math.max(position, 0), math.min(position + dash, length)
		if endAt > startAt then
			Render.Line(Vec2(from.x + directionX * startAt, from.y + directionY * startAt), Vec2(from.x + directionX * endAt, from.y + directionY * endAt), color, width)
		end
		position = position + period
	end
	Render.Circle(to, width * 3, color, math.max(1.5, width * 0.6))
end

function Overlay.Draw(context)
	local features = Settings.drawFeatures
	RadiusRenderer.BeginFrame()
	if features:Get(Constants.DRAW_FEATURE_STEAL_RANGE) then
		local steal = NPC.GetAbility(context.me, "rubick_spell_steal")
		if steal and Abilities.Level(steal) > 0 and Abilities.Cooldown(steal) <= 0 then
			RadiusRenderer.Draw("steal", context.me, nil, AutoSteal.StealRange(context.me, steal), Settings.rangeColor:Get())
		end
	end
	if features:Get(Constants.DRAW_FEATURE_GUARD_RANGE) and Settings.antiInitiation:Get() then
		RadiusRenderer.Draw("guard", context.me, nil, Settings.guardRadius:Get(), Settings.guardColor:Get())
	end
	local preview = TelekinesisLand.preview
	if preview and context.now > preview.expireTime then
		TelekinesisLand.preview = nil
		preview = nil
	end
	if preview and features:Get(Constants.DRAW_FEATURE_LANDING) then
		RadiusRenderer.Draw("landing", nil, preview.point, math.max(preview.radius, 60), Settings.landingColor:Get())
	end
	RadiusRenderer.EndFrame()
	if Settings.comboLine:Get() then
		Overlay.DrawComboLine(context)
	end
	local drawIcons = features:Get(Constants.DRAW_FEATURE_STEAL_ICON)
	local drawKill = features:Get(Constants.DRAW_FEATURE_KILL)
	local drawCombo = features:Get(Constants.DRAW_FEATURE_COMBO)
	if not drawIcons and not drawKill and not drawCombo then
		return
	end
	local accent = Theme.WithAlpha(Theme.Color("primary"), 255)
	local badgeText = Theme.WithAlpha(Theme.Color("main_background"), 255)
	for _, hero in ipairs(context.enemies) do
		local anchor, visible = Overlay.Anchor(hero)
		if anchor and visible then
			if drawIcons then
				Overlay.DrawIcon(hero, anchor, accent, badgeText)
			end
			local below
			if drawKill then
				below = Overlay.DrawKillBar(hero, anchor)
			end
			if drawCombo then
				Overlay.DrawComboBar(context, hero, anchor, below)
			end
		end
	end
end

function Session.Reset()
	CastTracker.Reset()
	Pending.Reset()
	OrderGate.Reset()
	TelekinesisLand.Reset()
	StolenLedger.Reset()
	AntiInitiation.Reset()
	StolenCaster.Reset()
	KhandaAbuse.Reset()
	StealPriority.Reset()
	RadiusRenderer.DestroyAll()
	KillSteal.preview = {}
	Combo.target = nil
	Combo.wasActive = false
	Combo.auditPending = false
	DamageAudit.window = nil
	Knowledge.cataclysmBlocked = false
	KillSteal.sequence = nil
	KillSteal.claimedProcs = {}
	CooldownMemory.Reset()
	CastGuard.active = nil
	CastGuard.lastCancel = {}
	Combo.readySince = {}
	Skillshots.Reset()
	ChargePattern.Reset()
	Effects.Reset()
	ItemSwap.Reset()
	Summons.Reset()
	MotionTracker.Reset()
	Combo.gates = {}
	Combo.controlHold = nil
	Units.selfStates = { tick = -1 }
	Mobility.pendingJump = nil
	AutoSteal.reportedLocks = {}
	AutoSteal.invisibleReported = false
	AutoCliff.Reset()
	ControlRenewal.Reset()
end

function Session.LocalRubick()
	if not Engine.IsInGame() then
		return nil
	end
	local me = Heroes.GetLocal()
	if not me or NPC.GetUnitName(me) ~= Constants.HERO_NAME then
		return nil
	end
	local heroIndex = Entity.GetIndex(me)
	if Session.heroIndex ~= heroIndex then
		Session.heroIndex = heroIndex
		Session.Reset()
	end
	return me
end

function Session.CollectHeroes(me, enemies)
	local result = {}
	for _, hero in pairs(Heroes.GetAll()) do
		if hero ~= me and Entity.IsSameTeam(hero, me) ~= enemies and Entity.IsAlive(hero) and not Entity.IsDormant(hero) and not NPC.IsIllusion(hero) and Units.Position(hero) then
			result[#result + 1] = hero
		end
	end
	return result
end

function Session.BuildContext(me)
	Inventory.Refresh(me)
	local now = GameRules.GetGameTime()
	return {
		me = me,
		player = Players.GetLocal(),
		myPosition = Mobility.SettledPosition(Units.Position(me), now),
		myTeam = Entity.GetTeamNum(me),
		now = now,
		enemies = Session.CollectHeroes(me, true),
		allies = Session.CollectHeroes(me, false),
		stolen = StolenLedger.entries,
		stealCapacity = StolenLedger.capacity,
	}
end

Session.PIPELINE = {
	AntiInitiation.Tick,
	StolenCaster.TickFollowUp,
	Interrupt.Tick,
	AllySaves.Tick,
	TelekinesisLand.Tick,
	ControlRenewal.Tick,
	KhandaAbuse.Tick,
	DelayedStrike.Tick,
	ChargePattern.Tick,
	KillSteal.Tick,
	Refresher.Tick,
	ItemSwap.Tick,
	AutoSteal.Tick,
	PrePosition.Tick,
	StolenCaster.TickAuto,
	AutoCliff.Tick,
	Combo.Tick,
	Summons.Tick,
}

function Rubick.OnUpdate()
	local me = Session.LocalRubick()
	if not me then
		return
	end
	local now = GameRules.GetGameTime()
	if StealPriority.Seed(me) then
		Interrupt.SyncCastList(me)
	end
	CooldownMemory.Observe(me, now)
	StolenLedger.Sync(me, now)
	local context = Session.BuildContext(me)
	if not context.myPosition then
		return
	end
	OrderGate.VerifyLastCast(context.now)
	OrderGate.VerifyManualCast(context)
	ChargePattern.Observe(context)
	MotionTracker.Observe(context)
	for _, hero in ipairs(context.enemies) do
		CastTracker.Observe(hero, context.now)
	end
	AntiInitiation.Observe(context)
	TelekinesisLand.Observe(context)
	Effects.Observe(context)
	Skillshots.ObserveHooks(context)
	StolenCaster.VerifyCataclysm(context)
	Combo.TrackActivation()
	DamageAudit.Tick(context)
	CastGuard.Tick(context)
	Pending.Prune(context.now)
	if not Entity.IsAlive(me) then
		return
	end
	local pipelined = Units.IsBusy(me)
	if pipelined and not OrderGate.OpenPipeline(context) then
		return
	end
	OrderGate.queueing = pipelined
	for _, tick in ipairs(Session.PIPELINE) do
		if tick(context) then
			break
		end
	end
	OrderGate.queueing = false
end

function Rubick.OnUnitAnimation(data)
	local unit = data.unit
	if not unit or not NPC.IsHero(unit) or not (Settings.interruptCasts:Get() or Settings.interruptChannels:Get()) then
		return
	end
	local me = Session.LocalRubick()
	if not me or Entity.IsSameTeam(unit, me) or not Entity.IsAlive(me) or Units.IsBusy(me) then
		return
	end
	local context = Session.BuildContext(me)
	if context.myPosition then
		Interrupt.TryHero(context, unit, NPC.GetAbilityByActivity(unit, data.activity), data.castpoint or 0)
	end
end

function Rubick.OnEntityHurt(data)
	DamageAudit.OnHurt(data)
end

function Rubick.OnModifierCreate(entity, modifier)
	if modifier then
		Knowledge.Learn(modifier)
		CastTracker.ObserveModifier(entity, modifier)
	end
end

function Rubick.OnPrepareUnitOrders(order)
	local me = Session.LocalRubick()
	if not me or not order or order.identifier == Constants.ORDER_IDENTIFIER then
		return true
	end
	local now = GameRules.GetGameTime()
	local manual = InputWatch.IsManual(now)
	if manual then
		Summons.NoteManual(order, Entity.GetIndex(me), now)
	end
	if Units.Index(order.npc) ~= Entity.GetIndex(me) then
		return true
	end
	if not manual and TelekinesisLand.CastLeavesSpot(me, order, now) then
		print("Blocked " .. Abilities.Name(order.ability) .. " at the lift spot")
		return false
	end
	OrderGate.NoteExternal(order, now)
	if not Constants.CAST_ORDERS[order.order] then
		if manual then
			OrderGate.NoteManualCast(order, nil, now)
		end
		return true
	end
	local abilityName = Abilities.Name(order.ability)
	if abilityName == "rubick_spell_steal" and order.target then
		StolenLedger.RegisterSteal(me, order.target, now)
	elseif abilityName == "rubick_telekinesis_land" then
		TelekinesisLand.MarkManual(Session.BuildContext(me), order.position)
	end
	if manual then
		OrderGate.NoteManualCast(order, Units.Position(me), now)
		OrderGate.pendingCast = nil
		if order.order == Constants.ORDER_CAST_TARGET and order.target and order.ability then
			CastGuard.Watch(order.ability, { target = order.target, manual = true }, now)
		end
	else
		OrderGate.NoteExternalCast(order, now)
	end
	return true
end

function Rubick.OnDraw()
	local me = Session.LocalRubick()
	if not me then
		RadiusRenderer.DestroyAll()
		return
	end
	if Settings.windowBind:IsPressed() and not Input.IsInputCaptured() then
		StealWindow.Toggle()
	end
	local context = Session.BuildContext(me)
	if Entity.IsAlive(me) and context.myPosition then
		Overlay.Draw(context)
	else
		RadiusRenderer.DestroyAll()
	end
	StealWindow.Draw(me, context.now)
end

function Rubick.OnKeyEvent(data)
	if Engine.IsInGame() then
		InputWatch.Note(data.key, data.event, GameRules.GetGameTime())
	end
	return StealWindow.HandleKey(data.key, data.event)
end

function Rubick.OnThemeUpdate()
	Theme.Sync()
end

function Rubick.OnGameEnd()
	Session.heroIndex = nil
	Session.Reset()
	StealWindow.Close()
end

StealWindow.Load()
StealLocks.Load()
QueueLearning.Load()
Theme.Sync()

AbilityCatalog.Rows = {
	abaddon_aphotic_shield = { damage = { "damage_absorb" }, damageType = "magical", radius = { "radius" }, radiusBonus = true },
	abaddon_borrowed_time = { ultimate = true },
	abaddon_death_coil = { damage = { "self_damage", "self_damage_enemy_target" }, damageType = "magical", speed = { "missile_speed" } },
	abyssal_underlord_cancel_dark_rift = { followUp = true },
	abyssal_underlord_dark_portal = { length = { "minimum_distance" }, radius = { "hull_radius" }, ultimate = true },
	abyssal_underlord_firestorm = { damage = { "wave_damage", "burn_damage" }, damageType = "magical", radius = { "radius" }, radiusBonus = true },
	abyssal_underlord_pit_of_malice = { damage = { "pit_damage" }, damageType = "magical", radius = { "radius" }, radiusBonus = true },
	alchemist_acid_spray = { damage = { "damage" }, damageType = "physical", radius = { "radius" }, radiusBonus = true },
	alchemist_berserk_potion = { speed = { "projectile_speed" } },
	alchemist_chemical_rage = { ultimate = true },
	alchemist_unstable_concoction = { control = { "min_stun", "max_stun" }, damageType = "physical", radius = { "radius" }, radiusBonus = true },
	alchemist_unstable_concoction_throw = { control = { "min_stun", "max_stun" }, radius = { "midair_explosion_radius" }, radiusBonus = true, speed = { "projectile_speed" } },
	ancient_apparition_chilling_touch = { damage = { "damage" }, damageType = "magical" },
	ancient_apparition_cold_feet = { control = { "stun_duration" }, damageType = "magical" },
	ancient_apparition_ice_blast = { damage = { "AbilityDamage" }, damageType = "magical", piercesImmunity = true, radius = { "radius_min", "radius_grow", "radius_max" }, radiusBonus = true, speed = { "speed" }, ultimate = true },
	ancient_apparition_ice_blast_release = { followUp = true, ultimate = true },
	ancient_apparition_ice_vortex = { damageType = "magical", radius = { "radius" }, radiusBonus = true },
	antimage_mana_void = { control = { "mana_void_ministun" }, damageType = "magical", radius = { "mana_void_aoe_radius" }, radiusBonus = true, ultimate = true },
	arc_warden_flux = { damageType = "magical" },
	arc_warden_magnetic_field = { radius = { "radius", "rune_pull_radius", "rune_activate_radius_buffer" }, radiusBonus = true },
	arc_warden_spark_wraith = { control = { "ministun_duration" }, damage = { "spark_damage_base" }, damageType = "magical", delay = { "base_activation_delay" }, radius = { "radius" }, radiusBonus = true, speed = { "wraith_speed_base" } },
	arc_warden_tempest_double = { ultimate = true },
	axe_battle_hunger = { damageType = "pure" },
	axe_berserkers_call = { piercesImmunity = true, radius = { "radius" }, radiusBonus = true },
	axe_culling_blade = { damage = { "damage" }, damageType = "pure", piercesImmunity = true, radius = { "speed_aoe" }, radiusBonus = true, speed = { "speed_duration" }, ultimate = true },
	bane_brain_sap = { damage = { "brain_sap_damage" }, damageType = "pure", piercesImmunity = true },
	bane_enfeeble = { damage = { "enfeeble_tick_damage", "damage_tick_rate" }, damageType = "pure" },
	bane_fiends_grip = { channelled = true, control = { "fiend_grip_tick_interval", "fiend_grip_mana_drain" }, damage = { "fiend_grip_damage" }, damageType = "pure", piercesImmunity = true, ultimate = true },
	bane_nightmare = { control = { "nightmare_invuln_time" }, radius = { "vector_render_radius" }, speed = { "walk_speed" } },
	batrider_firefly = { damageType = "magical", radius = { "radius", "tree_radius" }, radiusBonus = true },
	batrider_flamebreak = { control = { "stun_duration" }, damage = { "damage_impact" }, damageType = "magical", length = { "knockback_distance" }, radius = { "explosion_radius", "collision_radius" }, radiusBonus = true, speed = { "speed" } },
	batrider_flaming_lasso = { damage = { "damage" }, damageType = "magical", length = { "drag_distance" }, piercesImmunity = true, ultimate = true },
	batrider_sticky_napalm = { damage = { "damage", "application_damage" }, damageType = "magical", radius = { "radius" }, radiusBonus = true },
	beastmaster_primal_roar = { damage = { "damage", "side_damage" }, damageType = "magical", length = { "push_distance" }, piercesImmunity = true, radius = { "damage_radius" }, radiusBonus = true, ultimate = true },
	beastmaster_summon_raptor = { control = { "dive_root_duration" }, damage = { "dive_damage" }, damageType = "magical", radius = { "attack_radius", "roaming_radius" }, radiusBonus = true },
	beastmaster_summon_razorback = { damage = { "boar_base_damage" }, damageType = "physical" },
	beastmaster_wild_axes = { damage = { "axe_damage" }, damageType = "magical", length = { "range" }, radius = { "radius", "spread" }, radiusBonus = true },
	bloodseeker_blood_bath = { control = { "silence_duration" }, damage = { "damage" }, damageType = "pure", delay = { "delay" }, radius = { "radius" }, radiusBonus = true },
	bloodseeker_bloodrage = { damageType = "pure", piercesImmunity = true },
	bloodseeker_rupture = { damage = { "damage_cap_amount" }, damageType = "pure", piercesImmunity = true, ultimate = true },
	bounty_hunter_jinada = { damage = { "bonus_damage" }, damageType = "physical", piercesImmunity = true },
	bounty_hunter_shuriken_toss = { damage = { "bonus_damage" }, damageType = "magical", radius = { "bounce_aoe" }, speed = { "speed" }, width = { "passthrough_width" } },
	bounty_hunter_track = { piercesImmunity = true, radius = { "bonus_gold_radius" }, radiusBonus = true, ultimate = true },
	bounty_hunter_wind_walk = { control = { "stun_duration" } },
	brewmaster_cinder_brew = { damage = { "total_ignite_damage", "barrel_impact_damage" }, damageType = "magical", speed = { "projectile_speed" }, width = { "projectile_width", "barrel_width" } },
	brewmaster_primal_split = { ultimate = true },
	brewmaster_primal_split_cancel = { followUp = true },
	brewmaster_thunder_clap = { damage = { "damage" }, damageType = "magical", radius = { "radius" }, radiusBonus = true },
	bristleback_hairball = { radius = { "radius" }, radiusBonus = true, speed = { "projectile_speed" } },
	bristleback_quill_spray = { damage = { "quill_base_damage" }, damageType = "physical", piercesImmunity = true, radius = { "radius" }, radiusBonus = true, speed = { "projectile_speed" } },
	bristleback_viscous_nasal_goo = { speed = { "goo_speed" } },
	broodmother_insatiable_hunger = { damage = { "bonus_damage" }, damageType = "physical", radius = { "aura_radius" }, radiusBonus = true },
	broodmother_spawn_spiderlings = { damage = { "damage", "damage_bonus" }, damageType = "magical", speed = { "projectile_speed" }, ultimate = true },
	broodmother_spin_web = { radius = { "radius" }, radiusBonus = true },
	broodmother_spin_web_destroy = { followUp = true },
	broodmother_sticky_snare = { channelled = true, control = { "root_duration" }, damageType = "magical", delay = { "formation_delay" }, width = { "width" } },
	centaur_double_edge = { damage = { "edge_damage", "strength_damage" }, damageType = "magical", radius = { "radius" }, radiusBonus = true },
	centaur_hoof_stomp = { control = { "stun_duration" }, damage = { "stomp_damage" }, damageType = "magical", radius = { "radius" }, radiusBonus = true },
	centaur_mount = { length = { "melee_attack_range" }, piercesImmunity = true },
	centaur_stampede = { damage = { "strength_damage" }, damageType = "magical", radius = { "radius" }, radiusBonus = true, ultimate = true },
	centaur_work_horse = { length = { "melee_attack_range" }, piercesImmunity = true },
	chaos_knight_chaos_bolt = { control = { "stun_min", "stun_max" }, damage = { "damage_min" }, damageType = "magical", length = { "fake_bolt_distance" }, speed = { "chaos_bolt_speed" } },
	chaos_knight_phantasm = { ultimate = true },
	chaos_knight_reality_rift = { length = { "pull_distance" } },
	chen_divine_favor = { radius = { "aura_radius" }, radiusBonus = true },
	chen_hand_of_god = { ultimate = true },
	chen_holy_persuasion = { damage = { "damage_bonus" }, piercesImmunity = true },
	chen_penitence = { damage = { "damage" }, damageType = "pure", speed = { "speed" } },
	clinkz_burning_army = { damageType = "physical", length = { "range" } },
	clinkz_burning_barrage = { channelled = true, damageType = "physical", length = { "range" }, piercesImmunity = true, width = { "projectile_width" } },
	clinkz_scepter = { followUp = true },
	clinkz_searing_arrows = { damage = { "damage_bonus" }, damageType = "physical", piercesImmunity = true },
	clinkz_strafe = { piercesImmunity = true, radius = { "strafe_skeleton_radius" }, radiusBonus = true },
	clinkz_wind_walk = { ultimate = true },
	crystal_maiden_crystal_clone = { delay = { "anim_delay" }, length = { "hop_distance" }, radius = { "frostbite_radius" }, radiusBonus = true },
	crystal_maiden_crystal_nova = { damage = { "nova_damage" }, damageType = "magical", radius = { "radius" }, radiusBonus = true },
	crystal_maiden_freezing_field = { channelled = true, damage = { "damage" }, damageType = "magical", radius = { "radius", "explosion_radius" }, radiusBonus = true, ultimate = true },
	crystal_maiden_freezing_field_stop = { followUp = true, ultimate = true },
	crystal_maiden_frostbite = { damageType = "magical" },
	dark_seer_ion_shell = { damageType = "magical", radius = { "radius" }, radiusBonus = true },
	dark_seer_surge = { speed = { "speed_boost" } },
	dark_seer_vacuum = { damage = { "damage" }, damageType = "magical", radius = { "radius", "radius_tree" }, radiusBonus = true },
	dark_seer_wall_of_replica = { damage = { "wall_damage" }, piercesImmunity = true, ultimate = true, width = { "width" } },
	dark_willow_bedlam = { damageType = "magical", radius = { "attack_radius", "roaming_radius" }, radiusBonus = true, speed = { "travel_speed" }, ultimate = true },
	dark_willow_bramble_maze = { damageType = "magical", delay = { "latch_creation_delay" }, length = { "placement_range", "latch_range" } },
	dark_willow_cursed_crown = { control = { "stun_duration" }, delay = { "delay" }, radius = { "stun_radius" }, radiusBonus = true },
	dark_willow_shadow_realm = { damage = { "damage" }, damageType = "magical" },
	dark_willow_terrorize = { damageType = "magical", radius = { "destination_radius" }, radiusBonus = true, speed = { "destination_travel_speed" }, ultimate = true },
	dawnbreaker_celestial_hammer = { damage = { "hammer_damage", "burn_damage" }, damageType = "magical", length = { "range" }, radius = { "projectile_radius", "flare_radius", "hammer_aoe_radius" }, radiusBonus = true, speed = { "projectile_speed" } },
	dawnbreaker_converge = { followUp = true },
	dawnbreaker_fire_wreath = { control = { "smash_stun_duration", "sweep_stun_duration" }, damage = { "swipe_damage", "smash_damage" }, damageType = "physical", piercesImmunity = true, radius = { "swipe_radius", "smash_radius" }, radiusBonus = true },
	dawnbreaker_land = { followUp = true },
	dawnbreaker_solar_guardian = { channelled = true, control = { "land_stun_duration" }, damage = { "base_damage", "land_damage" }, damageType = "magical", length = { "max_offset_distance" }, piercesImmunity = true, radius = { "radius" }, radiusBonus = true, ultimate = true },
	dazzle_nothl_projection = { control = { "poison_touch_hex" }, speed = { "initial_travel_speed" }, ultimate = true },
	dazzle_nothl_projection_end = { followUp = true },
	dazzle_poison_touch = { damage = { "damage" }, damageType = "physical", length = { "end_distance" }, radius = { "start_radius", "end_radius" }, radiusBonus = true, speed = { "projectile_speed" } },
	dazzle_shadow_wave = { damage = { "damage" }, damageType = "physical", piercesImmunity = true, radius = { "bounce_radius", "damage_radius" }, radiusBonus = true },
	death_prophet_carrion_swarm = { damage = { "damage" }, damageType = "magical", length = { "range" }, radius = { "start_radius", "end_radius" }, radiusBonus = true, speed = { "speed" } },
	death_prophet_exorcism = { damage = { "average_damage" }, damageType = "physical", length = { "max_distance", "give_up_distance" }, piercesImmunity = true, radius = { "radius" }, radiusBonus = true, speed = { "spirit_speed" }, ultimate = true },
	death_prophet_silence = { radius = { "radius" }, radiusBonus = true, speed = { "projectile_speed" } },
	death_prophet_spirit_siphon = { damage = { "damage" }, damageType = "magical" },
	disruptor_glimpse = { damageType = "magical" },
	disruptor_kinetic_fence = { radius = { "radius" }, radiusBonus = true, width = { "wall_width" } },
	disruptor_kinetic_field = { radius = { "radius" }, radiusBonus = true },
	disruptor_static_storm = { damageType = "magical", radius = { "radius" }, radiusBonus = true, ultimate = true },
	disruptor_thunder_strike = { damage = { "strike_damage" }, damageType = "magical", radius = { "radius" }, radiusBonus = true },
	doom_bringer_doom = { damage = { "damage" }, damageType = "pure", piercesImmunity = true, ultimate = true },
	doom_bringer_infernal_blade = { control = { "ministun_duration" }, damage = { "burn_damage" }, damageType = "magical" },
	doom_bringer_scorched_earth = { damageType = "magical", radius = { "radius" }, radiusBonus = true },
	dragon_knight_breathe_fire = { damage = { "damage" }, damageType = "magical", length = { "range" }, radius = { "start_radius", "end_radius" }, radiusBonus = true, speed = { "speed" } },
	dragon_knight_dragon_tail = { control = { "stun_duration" }, damage = { "damage" }, damageType = "magical", radius = { "aoe" }, radiusBonus = true, speed = { "projectile_speed" } },
	dragon_knight_elder_dragon_form = { damageType = "magical", radius = { "ranged_splash_radius" }, radiusBonus = true, ultimate = true },
	dragon_knight_fireball = { damage = { "damage" }, damageType = "magical", radius = { "radius" }, radiusBonus = true },
	drow_ranger_frost_arrows = { damage = { "damage" }, damageType = "physical" },
	drow_ranger_glacier = { damage = { "damage_bonus" }, damageType = "magical", length = { "knockback_distance" }, radius = { "ramp_radius" }, speed = { "z_speed_override" }, width = { "shard_width" } },
	drow_ranger_multishot = { channelled = true, damageType = "physical", length = { "arrow_range_multiplier" }, piercesImmunity = true, speed = { "arrow_speed" }, width = { "arrow_width" } },
	drow_ranger_wave_of_silence = { control = { "silence_duration" }, length = { "wave_length" }, speed = { "wave_speed" }, width = { "wave_width" } },
	earth_spirit_boulder_smash = { damage = { "rock_damage" }, damageType = "magical", length = { "unit_distance", "rock_distance" }, radius = { "radius" }, radiusBonus = true, speed = { "speed" } },
	earth_spirit_geomagnetic_grip = { damage = { "rock_damage" }, damageType = "magical", length = { "total_pull_distance" }, radius = { "radius" }, radiusBonus = true, speed = { "speed" } },
	earth_spirit_magnetize = { control = { "silence_duration" }, damageType = "magical", delay = { "rock_explosion_delay" }, piercesImmunity = true, radius = { "cast_radius", "rock_explosion_radius" }, radiusBonus = true, ultimate = true },
	earth_spirit_petrify = { damage = { "damage" }, damageType = "magical", radius = { "aoe" }, radiusBonus = true },
	earth_spirit_rolling_boulder = { control = { "stun_duration" }, damage = { "damage", "damage_str" }, damageType = "magical", delay = { "delay" }, length = { "distance" }, radius = { "radius" }, speed = { "speed" } },
	earthshaker_echo_slam = { damage = { "echo_slam_echo_damage", "echo_slam_initial_damage" }, damageType = "magical", radius = { "echo_slam_damage_range", "echo_slam_echo_range" }, radiusBonus = true, ultimate = true },
	earthshaker_fissure = { control = { "stun_duration" }, damage = { "fissure_damage" }, damageType = "magical", radius = { "fissure_radius", "free_pathing_application_radius" } },
	elder_titan_ancestral_spirit = { damage = { "pass_damage", "damage_creeps" }, damageType = "magical", piercesImmunity = true, radius = { "radius" }, radiusBonus = true, speed = { "speed" } },
	elder_titan_earth_splitter = { damageType = "magical", length = { "crack_distance" }, piercesImmunity = true, speed = { "speed" }, ultimate = true, width = { "crack_width", "vision_width" } },
	elder_titan_echo_stomp = { channelled = true, control = { "initial_stun_duration", "sleep_duration" }, damage = { "stomp_damage", "wake_damage_limit" }, damageType = "physical", radius = { "radius" }, radiusBonus = true },
	elder_titan_return_spirit = { followUp = true },
	ember_spirit_activate_fire_remnant = { damage = { "damage" }, damageType = "magical", radius = { "radius" }, radiusBonus = true, speed = { "speed_multiplier" } },
	ember_spirit_fire_remnant = { damage = { "damage" }, damageType = "magical", radius = { "radius" }, radiusBonus = true, speed = { "speed_multiplier" }, ultimate = true },
	ember_spirit_flame_guard = { damageType = "magical", radius = { "passive_radius", "radius" }, radiusBonus = true },
	ember_spirit_searing_chains = { damageType = "magical", radius = { "radius" }, radiusBonus = true },
	ember_spirit_sleight_of_fist = { damage = { "bonus_hero_damage" }, damageType = "physical", piercesImmunity = true, radius = { "radius" }, radiusBonus = true },
	enchantress_bunny_hop = { length = { "hop_distance" } },
	enchantress_enchant = { damage = { "enchant_damage" } },
	enchantress_impetus = { damageType = "pure" },
	enchantress_little_friends = { control = { "root_base_duration", "root_per_target" }, radius = { "radius" }, radiusBonus = true },
	enchantress_natures_attendants = { radius = { "radius" }, radiusBonus = true },
	enigma_black_hole = { channelled = true, damage = { "damage" }, damageType = "pure", piercesImmunity = true, radius = { "radius" }, radiusBonus = true, ultimate = true },
	enigma_demonic_conversion = { damage = { "eidelon_base_damage", "eidolon_damage_spread" }, damageType = "physical", length = { "eidolon_attack_range" } },
	enigma_malefice = { control = { "stun_duration", "stun_instances" }, damage = { "damage" }, damageType = "magical" },
	enigma_midnight_pulse = { damage = { "base_damage" }, damageType = "magical", piercesImmunity = true, radius = { "radius" }, radiusBonus = true },
	faceless_void_chronosphere = { piercesImmunity = true, radius = { "radius" }, radiusBonus = true, ultimate = true },
	faceless_void_time_dilation = { damageType = "magical", radius = { "radius" }, radiusBonus = true },
	faceless_void_time_walk = { length = { "range" }, speed = { "speed" } },
	faceless_void_time_walk_reverse = { followUp = true, speed = { "speed" } },
	furion_curse_of_the_forest = { damageType = "magical", length = { "range" }, radius = { "radius", "range" }, radiusBonus = true },
	furion_force_of_nature = { damage = { "treant_damage", "treant_bonus_hero_damage" }, radius = { "area_of_effect" }, radiusBonus = true },
	furion_sprout = { damage = { "sprout_damage" }, damageType = "magical", radius = { "sprout_damage_radius" }, radiusBonus = true },
	furion_teleportation = { damageType = "physical" },
	furion_wrath_of_nature = { damage = { "damage" }, damageType = "magical", ultimate = true },
	grimstroke_dark_artistry = { damage = { "damage" }, damageType = "magical", length = { "vector_reticle_distance" }, radius = { "start_radius", "end_radius", "vector_reticle_radius" }, radiusBonus = true, speed = { "projectile_speed" } },
	grimstroke_dark_portrait = { piercesImmunity = true },
	grimstroke_ink_creature = { damage = { "pop_damage" }, damageType = "magical", speed = { "speed" } },
	grimstroke_return = { followUp = true },
	grimstroke_soul_chain = { piercesImmunity = true, radius = { "chain_latch_radius" }, radiusBonus = true, ultimate = true },
	grimstroke_spirit_walk = { control = { "max_stun" }, damageType = "magical", radius = { "radius" }, radiusBonus = true },
	gyrocopter_call_down = { damage = { "damage", "tracking_missile_damage" }, damageType = "magical", delay = { "strike_delay" }, radius = { "radius" }, radiusBonus = true, ultimate = true },
	gyrocopter_flak_cannon = { damageType = "physical", piercesImmunity = true, radius = { "radius" }, radiusBonus = true, speed = { "projectile_speed" } },
	gyrocopter_homing_missile = { control = { "stun_duration" }, damage = { "hit_damage", "hero_damage" }, damageType = "magical", length = { "max_distance" }, speed = { "speed" } },
	gyrocopter_rocket_barrage = { damage = { "rocket_damage" }, damageType = "magical", radius = { "radius" } },
	hoodwink_acorn_shot = { damage = { "acorn_shot_damage" }, damageType = "physical", delay = { "bounce_delay" }, length = { "bounce_range" }, radius = { "bounce_range" }, radiusBonus = true, speed = { "projectile_speed" } },
	hoodwink_bushwhack = { damage = { "total_damage" }, damageType = "magical", radius = { "trap_radius" }, radiusBonus = true, speed = { "projectile_speed" } },
	hoodwink_decoy = { control = { "decoy_stun_duration" }, radius = { "decoy_detonate_radius" }, radiusBonus = true, speed = { "projectile_speed" } },
	hoodwink_hunters_boomerang = { damage = { "damage" }, damageType = "magical", radius = { "radius", "spread" }, radiusBonus = true, speed = { "speed" } },
	hoodwink_scurry = { radius = { "radius" }, radiusBonus = true },
	hoodwink_sharpshooter = { damageType = "magical", length = { "arrow_range", "recoil_distance" }, speed = { "arrow_speed" }, ultimate = true, width = { "arrow_width" } },
	hoodwink_sharpshooter_release = { followUp = true, ultimate = true },
	huskar_burning_spear = { damage = { "burn_damage" }, damageType = "magical" },
	huskar_inner_fire = { control = { "disarm_duration" }, damage = { "damage" }, damageType = "magical", length = { "knockback_distance" }, radius = { "radius" }, radiusBonus = true },
	huskar_life_break = { damageType = "magical", piercesImmunity = true, speed = { "charge_speed" }, ultimate = true },
	invoker_alacrity = { damage = { "bonus_damage" }, damageType = "physical" },
	invoker_chaos_meteor = { damage = { "main_damage" }, damageType = "magical", length = { "travel_distance" }, radius = { "area_of_effect" }, radiusBonus = true, speed = { "travel_speed" } },
	invoker_cold_snap = { control = { "freeze_duration", "freeze_cooldown" }, damage = { "freeze_damage", "damage_trigger" }, damageType = "magical" },
	invoker_deafening_blast = { control = { "disarm_duration" }, damage = { "damage" }, damageType = "magical", length = { "travel_distance" }, radius = { "radius_start", "radius_end" }, radiusBonus = true, speed = { "travel_speed" } },
	invoker_emp = { damageType = "magical", delay = { "delay" }, radius = { "area_of_effect" }, radiusBonus = true },
	invoker_forge_spirit = { damage = { "spirit_damage" }, length = { "spirit_attack_range" } },
	invoker_ghost_walk = { radius = { "area_of_effect" } },
	invoker_ice_wall = { damageType = "magical", delay = { "glacier_formation_delay" }, length = { "wall_place_distance", "wall_total_length" }, radius = { "wall_total_length" }, radiusBonus = true, speed = { "glacier_formation_speed" }, width = { "wall_width" } },
	invoker_sun_strike = { damage = { "damage" }, damageType = "pure", delay = { "delay" }, piercesImmunity = true, radius = { "area_of_effect" }, radiusBonus = true },
	invoker_tornado = { control = { "lift_duration" }, damage = { "base_damage", "wex_damage" }, damageType = "magical", length = { "travel_distance" }, radius = { "twister_radius", "area_of_effect" }, radiusBonus = true, speed = { "travel_speed" } },
	jakiro_dual_breath = { damage = { "burn_damage" }, damageType = "magical", delay = { "fire_delay" }, radius = { "start_radius", "end_radius" }, radiusBonus = true, speed = { "speed" } },
	jakiro_ice_path = { control = { "stun_duration" }, damage = { "damage" }, damageType = "magical", delay = { "path_delay" }, radius = { "path_radius" }, radiusBonus = true },
	jakiro_ice_path_detonate = { followUp = true },
	jakiro_liquid_fire = { damage = { "damage" }, damageType = "magical", radius = { "radius" }, radiusBonus = true },
	jakiro_liquid_ice = { damage = { "damage", "bonus_instance_damage_from_other_abilities" }, damageType = "magical" },
	jakiro_macropyre = { damage = { "damage" }, damageType = "magical", ultimate = true, width = { "path_width" } },
	juggernaut_blade_fury = { damage = { "blade_fury_damage", "blade_fury_damage_tick" }, damageType = "magical", radius = { "blade_fury_radius" }, radiusBonus = true },
	juggernaut_healing_ward = { radius = { "healing_ward_aura_radius" }, radiusBonus = true },
	juggernaut_omni_slash = { damage = { "bonus_damage" }, damageType = "physical", piercesImmunity = true, radius = { "omni_slash_radius" }, ultimate = true },
	juggernaut_swift_slash = { damageType = "physical", piercesImmunity = true },
	keeper_of_the_light_blinding_light = { damage = { "damage" }, damageType = "magical", length = { "knockback_distance" }, radius = { "radius" }, radiusBonus = true },
	keeper_of_the_light_illuminate = { channelled = true, damage = { "total_damage" }, damageType = "magical", length = { "range" }, radius = { "radius" }, radiusBonus = true, speed = { "speed" } },
	keeper_of_the_light_illuminate_end = { followUp = true },
	keeper_of_the_light_spirit_form = { ultimate = true },
	keeper_of_the_light_will_o_wisp = { damage = { "wisp_damage" }, damageType = "magical", radius = { "radius" }, radiusBonus = true },
	kez_echo_slash = { damage = { "katana_echo_damage", "echo_hero_damage" }, damageType = "physical", length = { "katana_distance", "travel_distance" }, radius = { "katana_radius" }, radiusBonus = true },
	kez_falcon_rush = { damage = { "base_echo_damage" }, length = { "rush_range" }, speed = { "rush_speed" } },
	kez_grappling_claw = { length = { "land_distance" }, speed = { "projectile_speed" } },
	kez_kazurai_katana = { damageType = "physical", piercesImmunity = true },
	kez_raptor_dance = { damage = { "base_damage" }, damageType = "pure", piercesImmunity = true, radius = { "radius" }, radiusBonus = true, ultimate = true },
	kez_ravens_veil = { piercesImmunity = true, radius = { "blast_radius" }, radiusBonus = true, speed = { "blast_speed" }, ultimate = true },
	kez_shodo_sai = { control = { "stun_duration", "parry_stun_duration" }, piercesImmunity = true, speed = { "speed_penalty" } },
	kez_shodo_sai_parry_cancel = { followUp = true },
	kez_talon_toss = { control = { "silence_duration" }, damage = { "damage" }, damageType = "physical", speed = { "speed" } },
	kunkka_ghostship = { control = { "stun_duration" }, damage = { "AbilityDamage" }, damageType = "magical", length = { "ghostship_distance" }, speed = { "ghostship_speed" }, ultimate = true, width = { "ghostship_width" } },
	kunkka_return = { followUp = true },
	kunkka_tidal_wave = { damage = { "damage" }, damageType = "magical", length = { "knockback_distance" }, radius = { "radius" }, radiusBonus = true, speed = { "speed" } },
	kunkka_tidebringer = { damage = { "damage_bonus", "cleave_damage" }, damageType = "physical", length = { "cleave_distance" }, width = { "cleave_starting_width" } },
	kunkka_torrent = { control = { "stun_duration" }, damage = { "torrent_damage" }, damageType = "magical", delay = { "delay" }, radius = { "radius" }, radiusBonus = true },
	kunkka_x_marks_the_spot = { length = { "fow_range" } },
	largo_amphibian_rhapsody = { damageType = "magical", radius = { "radius" }, radiusBonus = true, ultimate = true },
	largo_catchy_lick = { control = { "pull_duration" }, damage = { "damage" }, damageType = "magical", length = { "pull_distance" } },
	largo_croak_of_genius = { damageType = "magical", length = { "max_distance" } },
	largo_frogstomp = { control = { "stun_duration" }, damageType = "magical", delay = { "delay" }, radius = { "radius" }, radiusBonus = true },
	largo_song_double_time = { radius = { "radius" }, radiusBonus = true },
	largo_song_fight_song = { damage = { "burst_damage", "magic_damage_bonus" }, damageType = "magical", radius = { "radius" }, radiusBonus = true },
	largo_song_good_vibrations = { radius = { "radius" }, radiusBonus = true },
	legion_commander_duel = { piercesImmunity = true, ultimate = true },
	legion_commander_overwhelming_odds = { damage = { "damage" }, damageType = "magical", radius = { "radius" }, radiusBonus = true },
	leshrac_diabolic_edict = { damage = { "damage" }, damageType = "pure", piercesImmunity = true, radius = { "radius" }, radiusBonus = true },
	leshrac_greater_lightning_storm = { radius = { "radius" }, radiusBonus = true },
	leshrac_lightning_storm = { damage = { "damage" }, damageType = "magical", radius = { "radius" }, radiusBonus = true },
	leshrac_pulse_nova = { damage = { "damage" }, damageType = "magical", radius = { "radius" }, radiusBonus = true, ultimate = true },
	leshrac_split_earth = { damage = { "AbilityDamage" }, damageType = "magical", delay = { "delay" }, radius = { "radius" }, radiusBonus = true },
	lich_chain_frost = { damage = { "damage", "bonus_jump_damage" }, damageType = "magical", length = { "jump_range" }, radius = { "jump_range" }, radiusBonus = true, speed = { "initial_projectile_speed" }, ultimate = true },
	lich_frost_nova = { damage = { "damage", "aoe_damage" }, damageType = "magical", radius = { "radius", "aoe_damage" }, radiusBonus = true },
	lich_frost_shield = { damage = { "damage" }, damageType = "magical", radius = { "radius" }, radiusBonus = true },
	lich_ice_spire = { radius = { "aura_radius" }, radiusBonus = true },
	lich_sinister_gaze = { channelled = true },
	life_stealer_consume = { followUp = true, ultimate = true },
	life_stealer_control = { followUp = true },
	life_stealer_infest = { damage = { "damage" }, damageType = "magical", radius = { "radius" }, radiusBonus = true, ultimate = true },
	life_stealer_open_wounds = { radius = { "spread_radius" }, radiusBonus = true },
	lina_dragon_slave = { damage = { "dragon_slave_damage" }, damageType = "magical", length = { "dragon_slave_distance" }, width = { "dragon_slave_width_initial" } },
	lina_flame_cloak = { speed = { "zchangespeed" } },
	lina_laguna_blade = { damage = { "damage" }, damageType = "magical", delay = { "damage_delay" }, ultimate = true },
	lina_light_strike_array = { control = { "light_strike_array_stun_duration" }, damage = { "light_strike_array_damage" }, damageType = "magical", delay = { "light_strike_array_delay_time" }, radius = { "light_strike_array_aoe" }, radiusBonus = true },
	lion_finger_of_death = { damage = { "damage", "punch_bonus_damage_base" }, damageType = "magical", delay = { "damage_delay" }, length = { "punch_attack_range", "cleave_distance" }, ultimate = true, width = { "cleave_starting_width" } },
	lion_impale = { damage = { "damage" }, damageType = "magical", speed = { "speed" }, width = { "width" } },
	lion_mana_drain = { channelled = true },
	lone_druid_entangle = { control = { "entangle_duration" }, damage = { "damage" }, damageType = "magical", piercesImmunity = true, radius = { "active_radius" }, radiusBonus = true },
	lone_druid_savage_roar = { radius = { "radius" }, radiusBonus = true },
	lone_druid_true_form = { ultimate = true },
	luna_eclipse = { damageType = "magical", radius = { "radius" }, radiusBonus = true, ultimate = true },
	luna_lucent_beam = { control = { "stun_duration" }, damage = { "beam_damage" }, damageType = "magical" },
	luna_lunar_orbit = { damage = { "rotating_glaives_collision_damage" }, damageType = "physical", piercesImmunity = true, radius = { "rotating_glaives_movement_radius", "rotating_glaives_movement_radius_expand_speed_scale", "rotating_glaives_hit_radius" }, speed = { "rotating_glaives_speed" } },
	lycan_howl = { radius = { "radius" }, radiusBonus = true },
	lycan_shapeshift = { speed = { "speed" }, ultimate = true },
	lycan_summon_wolves = { damage = { "wolf_damage" } },
	lycan_wolf_bite = { length = { "lifesteal_range", "attack_range" }, radius = { "lifesteal_range" }, radiusBonus = true },
	magnataur_empower = { length = { "cleave_distance" }, width = { "cleave_starting_width" } },
	magnataur_horn_toss = { control = { "stun_duration" }, damage = { "damage" }, damageType = "magical", radius = { "radius" }, radiusBonus = true },
	magnataur_reverse_polarity = { control = { "hero_stun_duration" }, damage = { "polarity_damage" }, damageType = "magical", piercesImmunity = true, radius = { "pull_radius" }, radiusBonus = true, ultimate = true },
	magnataur_shockwave = { control = { "pull_duration" }, damage = { "shock_damage" }, damageType = "magical", length = { "pull_distance" }, speed = { "shock_speed" }, width = { "shock_width" } },
	magnataur_skewer = { damage = { "skewer_damage" }, damageType = "magical", length = { "range" }, radius = { "skewer_radius", "tree_radius" }, radiusBonus = true, speed = { "skewer_speed" } },
	marci_bodyguard = { damage = { "bonus_damage" }, damageType = "physical" },
	marci_companion_run = { damage = { "impact_damage" }, damageType = "magical", length = { "max_jump_distance", "target_abort_distance" }, radius = { "landing_radius", "vector_preview_radius" }, radiusBonus = true },
	marci_grapple = { damage = { "impact_damage" }, damageType = "magical", radius = { "landing_radius" }, radiusBonus = true },
	marci_unleash = { damage = { "pulse_damage" }, damageType = "magical", radius = { "pulse_radius" }, radiusBonus = true, ultimate = true },
	mars_arena_of_blood = { damage = { "spear_damage" }, damageType = "magical", radius = { "radius" }, radiusBonus = true, ultimate = true, width = { "width" } },
	mars_bulwark = { length = { "redirect_range", "redirect_close_range" }, radius = { "redirect_close_range" }, radiusBonus = true, speed = { "redirect_speed_penatly" } },
	mars_gods_rebuke = { damage = { "bonus_damage_vs_heroes" }, damageType = "physical", length = { "knockback_distance" }, radius = { "radius" }, radiusBonus = true },
	mars_spear = { control = { "stun_duration" }, damage = { "damage" }, damageType = "magical", length = { "spear_range", "knockback_distance" }, speed = { "spear_speed" }, width = { "spear_width" } },
	medusa_gorgon_grasp = { damage = { "damage", "damage_pers" }, damageType = "physical", delay = { "delay" }, radius = { "radius", "radius_grow" }, radiusBonus = true },
	medusa_mystic_snake = { damage = { "snake_damage" }, damageType = "magical", radius = { "radius" }, radiusBonus = true, speed = { "initial_speed" } },
	medusa_split_shot = { piercesImmunity = true },
	medusa_stone_gaze = { damage = { "bonus_physical_damage" }, piercesImmunity = true, radius = { "radius" }, radiusBonus = true, speed = { "speed_boost" }, ultimate = true },
	meepo_earthbind = { radius = { "radius", "megameepo_net_offset" }, radiusBonus = true, speed = { "speed" } },
	meepo_megameepo = { damage = { "poof_damage_factor" }, length = { "end_knockback_distance" }, radius = { "radius" }, radiusBonus = true },
	meepo_megameepo_fling = { damage = { "fling_damage" }, damageType = "magical", radius = { "fling_radius" }, radiusBonus = true },
	meepo_petrify = { piercesImmunity = true },
	meepo_poof = { damage = { "poof_damage" }, damageType = "magical", radius = { "radius" }, radiusBonus = true },
	mirana_arrow = { control = { "arrow_min_stun", "arrow_max_stun" }, damage = { "arrow_bonus_damage" }, damageType = "magical", length = { "arrow_range" }, speed = { "arrow_speed" }, width = { "arrow_width" } },
	mirana_invis = { delay = { "fade_delay" }, ultimate = true },
	mirana_leap = { length = { "leap_distance" }, speed = { "leap_speed" } },
	mirana_starfall = { damage = { "damage" }, damageType = "magical", radius = { "starfall_radius", "starfall_secondary_radius" }, radiusBonus = true },
	monkey_king_boundless_strike = { control = { "stun_duration" }, damage = { "strike_flat_damage" }, damageType = "physical", radius = { "strike_radius" }, radiusBonus = true },
	monkey_king_primal_spring = { channelled = true, damage = { "impact_damage" }, damageType = "magical", radius = { "impact_radius" }, radiusBonus = true },
	monkey_king_primal_spring_early = { followUp = true },
	monkey_king_tree_dance = { control = { "unperched_stunned_duration" }, damage = { "jump_damage_cooldown" }, length = { "give_up_distance", "ground_jump_distance" }, speed = { "leap_speed" } },
	monkey_king_untransform = { followUp = true },
	monkey_king_wukongs_command = { damageType = "physical", radius = { "first_radius", "second_radius" }, radiusBonus = true, ultimate = true },
	morphling_adaptive_strike_agi = { control = { "stun_min", "stun_max" }, damage = { "damage_base", "damage_min" }, damageType = "magical", speed = { "projectile_speed" } },
	morphling_morph_replicate = { followUp = true, ultimate = true },
	morphling_replicate = { piercesImmunity = true, ultimate = true },
	morphling_waveform = { damage = { "AbilityDamage" }, damageType = "magical", speed = { "speed" }, width = { "width" } },
	muerta_dead_shot = { control = { "ricochet_fear_duration" }, damage = { "damage" }, damageType = "magical", radius = { "radius", "ricochet_radius_start", "ricochet_radius_end" }, radiusBonus = true, speed = { "speed" } },
	muerta_ofrenda_destroy = { followUp = true },
	muerta_pierce_the_veil = { damageType = "magical", ultimate = true },
	muerta_spectral_slug = { damage = { "damage" }, damageType = "magical", length = { "knockback_distance" }, speed = { "projectile_speed" } },
	muerta_the_calling = { control = { "silence_duration" }, damage = { "damage" }, damageType = "magical", length = { "dead_zone_distance" }, radius = { "hit_radius" }, radiusBonus = true, speed = { "speed_initial" } },
	naga_siren_ensnare = { length = { "fake_ensnare_distance" }, speed = { "net_speed" } },
	naga_siren_reel_in = { channelled = true, followUp = true, piercesImmunity = true, radius = { "radius" }, radiusBonus = true },
	naga_siren_reel_in_ad = { followUp = true },
	naga_siren_song_of_the_siren = { radius = { "radius" }, radiusBonus = true, ultimate = true },
	naga_siren_song_of_the_siren_cancel = { followUp = true, ultimate = true },
	necrolyte_death_pulse = { damage = { "AbilityDamage" }, damageType = "magical", radius = { "area_of_effect" }, radiusBonus = true, speed = { "projectile_speed" } },
	necrolyte_death_seeker = { damageType = "magical" },
	necrolyte_ghost_shroud = { radius = { "slow_aoe" }, radiusBonus = true },
	necrolyte_reapers_scythe = { control = { "stun_duration" }, damageType = "magical", ultimate = true },
	necrolyte_sadist_stop = { followUp = true },
	nevermore_frenzy = { radius = { "soul_collection_radius" }, speed = { "cast_speed_pct" } },
	nevermore_requiem = { damage = { "AbilityDamage" }, damageType = "magical", radius = { "requiem_radius" }, radiusBonus = true, speed = { "requiem_line_speed" }, ultimate = true, width = { "requiem_line_width_start" } },
	nevermore_shadowraze1 = { damage = { "shadowraze_damage" }, damageType = "magical", length = { "shadowraze_range" }, radius = { "shadowraze_radius" }, radiusBonus = true },
	nevermore_shadowraze2 = { damage = { "shadowraze_damage" }, damageType = "magical", length = { "shadowraze_range" }, radius = { "shadowraze_radius" }, radiusBonus = true },
	nevermore_shadowraze3 = { damage = { "shadowraze_damage" }, damageType = "magical", length = { "shadowraze_range" }, radius = { "shadowraze_radius" }, radiusBonus = true },
	night_stalker_crippling_fear = { damageType = "magical", radius = { "radius" }, radiusBonus = true },
	night_stalker_darkness = { damage = { "bonus_damage" }, damageType = "physical", ultimate = true },
	night_stalker_void = { damage = { "damage", "invisible_damage_tickrate" }, damageType = "magical" },
	nyx_assassin_burrow = { radius = { "carapace_radius" }, radiusBonus = true },
	nyx_assassin_impale = { damage = { "impale_damage" }, damageType = "magical", length = { "length" }, speed = { "speed" }, width = { "width" } },
	nyx_assassin_jolt = { damageType = "magical" },
	nyx_assassin_spiked_carapace = { control = { "stun_duration" } },
	nyx_assassin_unburrow = { followUp = true },
	nyx_assassin_vendetta = { damage = { "bonus_damage" }, damageType = "pure", piercesImmunity = true, ultimate = true },
	obsidian_destroyer_arcane_orb = { damageType = "pure" },
	obsidian_destroyer_astral_imprisonment = { damage = { "damage" }, damageType = "magical" },
	obsidian_destroyer_sanity_eclipse = { damage = { "base_damage" }, damageType = "magical", radius = { "radius" }, radiusBonus = true, ultimate = true },
	ogre_magi_bloodlust = { radius = { "multicast_bloodlust_aoe" }, radiusBonus = true },
	ogre_magi_fireblast = { control = { "stun_duration" }, damage = { "fireblast_damage" }, damageType = "magical", delay = { "multicast_delay" } },
	ogre_magi_ignite = { damage = { "burn_damage" }, damageType = "magical", delay = { "multicast_delay" }, radius = { "ignite_multicast_aoe" }, radiusBonus = true, speed = { "projectile_speed" } },
	ogre_magi_smash = { damage = { "damage" }, damageType = "magical", radius = { "multicast_fireshield_aoe" }, radiusBonus = true, speed = { "projectile_speed" } },
	ogre_magi_unrefined_fireblast = { control = { "stun_duration" }, damage = { "base_damage" }, damageType = "magical", delay = { "multicast_delay" } },
	omniknight_guardian_angel = { radius = { "radius" }, radiusBonus = true, ultimate = true },
	omniknight_hammer_of_purity = { damage = { "base_damage", "bonus_damage" }, damageType = "pure", piercesImmunity = true },
	omniknight_purification = { damageType = "pure", piercesImmunity = true, radius = { "radius" }, radiusBonus = true },
	oracle_false_promise = { radius = { "radius" }, radiusBonus = true, ultimate = true },
	oracle_fortunes_end = { channelled = true, damage = { "damage" }, damageType = "magical", radius = { "radius" }, radiusBonus = true, speed = { "bolt_speed" } },
	oracle_purifying_flames = { damage = { "damage", "damage_modifier" }, damageType = "magical" },
	oracle_rain_of_destiny = { damage = { "damage" }, damageType = "magical", radius = { "radius" }, radiusBonus = true },
	pangolier_gyroshell = { control = { "stun_duration" }, damage = { "AbilityDamage" }, damageType = "physical", radius = { "radius", "hit_radius", "knockback_radius" }, radiusBonus = true, ultimate = true },
	pangolier_gyroshell_stop = { followUp = true, ultimate = true },
	pangolier_rollup = { control = { "stun_duration" }, damageType = "magical", radius = { "radius", "hit_radius", "knockback_radius" }, radiusBonus = true },
	pangolier_rollup_stop = { followUp = true },
	pangolier_shield_crash = { damage = { "damage" }, damageType = "physical", length = { "jump_horizontal_distance" }, radius = { "radius" }, radiusBonus = true },
	pangolier_swashbuckle = { damage = { "damage", "damage_penalty" }, damageType = "physical", length = { "dash_range", "range" }, piercesImmunity = true, radius = { "start_radius", "end_radius" }, radiusBonus = true, speed = { "dash_speed" } },
	phantom_assassin_fan_of_knives = { damageType = "physical", piercesImmunity = true, radius = { "radius" }, radiusBonus = true, speed = { "projectile_speed" } },
	phantom_assassin_phantom_strike = { piercesImmunity = true },
	phantom_assassin_stifling_dagger = { damage = { "base_damage" }, damageType = "physical", speed = { "dagger_speed" } },
	phantom_lancer_doppelwalk = { delay = { "delay" }, radius = { "target_aoe" }, radiusBonus = true },
	phantom_lancer_phantom_edge = { damageType = "physical", length = { "max_distance" } },
	phantom_lancer_spirit_lance = { damage = { "lance_damage" }, damageType = "magical", length = { "fake_lance_distance" }, speed = { "lance_speed" } },
	phoenix_fire_spirits = { damageType = "magical", radius = { "radius" }, radiusBonus = true, speed = { "spirit_speed" } },
	phoenix_icarus_dive = { damageType = "magical", length = { "dash_length" }, radius = { "hit_radius" }, radiusBonus = true, width = { "dash_width" } },
	phoenix_icarus_dive_stop = { followUp = true },
	phoenix_launch_fire_spirit = { damageType = "magical", radius = { "radius" }, radiusBonus = true, speed = { "spirit_speed" } },
	phoenix_sun_ray = { damage = { "base_damage", "hp_perc_damage" }, damageType = "magical", radius = { "radius" }, radiusBonus = true },
	phoenix_sun_ray_stop = { followUp = true },
	phoenix_sun_ray_toggle_move = { followUp = true },
	phoenix_supernova = { control = { "stun_duration" }, damageType = "magical", piercesImmunity = true, radius = { "aura_radius" }, radiusBonus = true, ultimate = true },
	primal_beast_onslaught = { control = { "stun_duration" }, damage = { "knockback_damage" }, damageType = "physical", length = { "max_distance", "knockback_distance" }, radius = { "knockback_radius" }, speed = { "charge_speed" } },
	primal_beast_onslaught_release = { followUp = true },
	primal_beast_pulverize = { channelled = true, control = { "ministun" }, damage = { "damage" }, damageType = "magical", piercesImmunity = true, radius = { "splash_radius" }, radiusBonus = true, ultimate = true },
	primal_beast_rock_throw = { control = { "stun_duration" }, damage = { "base_damage" }, damageType = "physical", length = { "fragment_impact_distance" }, radius = { "impact_radius", "fragment_impact_radius" }, radiusBonus = true },
	primal_beast_trample = { damage = { "base_damage" }, damageType = "magical", length = { "step_distance" }, radius = { "effect_radius" }, radiusBonus = true },
	primal_beast_uproar = { damage = { "damage_limit", "damage_min" }, radius = { "radius" }, radiusBonus = true },
	puck_dream_coil = { control = { "stun_duration", "coil_stun_duration" }, damage = { "coil_initial_damage", "coil_break_damage" }, damageType = "magical", radius = { "coil_radius" }, radiusBonus = true, ultimate = true },
	puck_ethereal_jaunt = { followUp = true },
	puck_illusory_orb = { damage = { "damage" }, damageType = "magical", length = { "max_distance", "vector_reticle_distance" }, radius = { "radius" }, radiusBonus = true, speed = { "orb_speed" } },
	puck_phase_shift = { channelled = true },
	puck_waning_rift = { control = { "silence_duration" }, damage = { "damage" }, damageType = "magical", length = { "max_distance" }, radius = { "radius" }, radiusBonus = true },
	pudge_dismember = { channelled = true, damage = { "dismember_damage", "strength_damage" }, damageType = "magical", piercesImmunity = true, ultimate = true },
	pudge_eject = { followUp = true },
	pudge_meat_hook = { damage = { "damage" }, damageType = "pure", piercesImmunity = true, speed = { "hook_speed" }, width = { "hook_width" } },
	pudge_rot = { damage = { "rot_damage" }, damageType = "magical", radius = { "rot_radius" }, radiusBonus = true },
	pugna_life_drain = { channelled = true, damageType = "magical", ultimate = true },
	pugna_nether_blast = { damage = { "structure_damage_mod", "blast_damage" }, damageType = "magical", delay = { "delay" }, radius = { "radius" }, radiusBonus = true },
	pugna_nether_ward = { damage = { "base_damage" }, damageType = "magical", length = { "self_restoration_range" }, radius = { "radius", "self_restoration_range" }, radiusBonus = true },
	queenofpain_scream_of_pain = { damage = { "damage" }, damageType = "magical", radius = { "area_of_effect" }, radiusBonus = true, speed = { "projectile_speed" } },
	queenofpain_shadow_strike = { damage = { "strike_damage" }, damageType = "magical", speed = { "projectile_speed" } },
	queenofpain_sonic_wave = { damage = { "damage" }, damageType = "pure", length = { "distance", "knockback_distance" }, piercesImmunity = true, radius = { "starting_aoe", "final_aoe" }, speed = { "speed" }, ultimate = true },
	rattletrap_battery_assault = { damage = { "damage" }, damageType = "magical", radius = { "radius", "overclocking_radius" }, radiusBonus = true },
	rattletrap_hookshot = { damage = { "damage" }, damageType = "magical", piercesImmunity = true, radius = { "latch_radius", "stun_radius", "radius_ally" }, speed = { "speed" }, ultimate = true },
	rattletrap_overclocking = { piercesImmunity = true, radius = { "battery_assault_radius", "cogs_radius" } },
	rattletrap_power_cogs = { damage = { "damage" }, damageType = "magical", length = { "push_length", "trigger_distance" }, piercesImmunity = true, radius = { "cogs_radius", "cogs_radius_overclock" }, speed = { "projectile_speed" } },
	rattletrap_rocket_flare = { damage = { "damage" }, damageType = "magical", radius = { "radius" }, radiusBonus = true, speed = { "speed" } },
	razor_eye_of_the_storm = { damage = { "damage" }, damageType = "physical", piercesImmunity = true, radius = { "radius" }, radiusBonus = true, ultimate = true },
	razor_plasma_field = { damage = { "damage_min" }, damageType = "magical", radius = { "radius" }, radiusBonus = true },
	razor_static_link = { length = { "drain_length" }, piercesImmunity = true, radius = { "radius" }, speed = { "speed" } },
	riki_blink_strike = { damage = { "bonus_damage" }, damageType = "physical", piercesImmunity = true },
	riki_smoke_screen = { radius = { "radius" }, radiusBonus = true },
	riki_tricks_of_the_trade = { channelled = true, damageType = "physical", piercesImmunity = true, radius = { "radius" }, radiusBonus = true },
	ringmaster_impalement = { damage = { "damage_impact" }, damageType = "magical", speed = { "dagger_speed" }, width = { "dagger_width" } },
	ringmaster_spotlight = { damageType = "magical", radius = { "radius", "sweep_radius" }, radiusBonus = true, speed = { "initial_speed" } },
	ringmaster_strongman_tonic = { speed = { "projectile_speed" } },
	ringmaster_summon_unicycle = { damage = { "damage_grace_period" }, length = { "knockback_distance" }, radius = { "impact_radius" }, speed = { "tree_impact_speed_divisor" } },
	ringmaster_tame_the_beasts = { channelled = true, control = { "fear_duration_min", "fear_duration_max" }, damage = { "damage_min" }, damageType = "magical", width = { "start_width" } },
	ringmaster_tame_the_beasts_crack = { damageType = "magical", followUp = true },
	ringmaster_the_box = { length = { "leap_distance" }, speed = { "leap_speed" } },
	ringmaster_wheel = { control = { "wheel_stun" }, damage = { "aura_damage", "explosion_damage" }, damageType = "magical", length = { "knockback_distance" }, radius = { "mesmerize_radius", "knockback_radius" }, radiusBonus = true, speed = { "projectile_speed" }, ultimate = true },
	ringmaster_whoopee_cushion = { length = { "leap_distance" }, radius = { "fart_cloud_radius" }, speed = { "leap_speed" } },
	rubick_fade_bolt = { damage = { "damage" }, damageType = "magical", radius = { "radius" }, radiusBonus = true },
	rubick_spell_steal = { piercesImmunity = true, speed = { "projectile_speed" }, ultimate = true },
	rubick_telekinesis = { control = { "stun_duration", "lift_duration" }, length = { "max_land_distance" }, radius = { "radius" }, radiusBonus = true },
	rubick_telekinesis_land = { radius = { "radius" }, radiusBonus = true },
	rubick_telekinesis_land_self = { radius = { "radius" }, radiusBonus = true },
	sandking_burrowstrike = { damage = { "AbilityDamage" }, damageType = "magical", speed = { "burrow_speed" }, width = { "burrow_width" } },
	sandking_epicenter = { damage = { "epicenter_damage" }, damageType = "magical", radius = { "epicenter_radius_base", "epicenter_radius_increment" }, radiusBonus = true, ultimate = true },
	sandking_sand_storm = { damage = { "damage_tick_rate", "sand_storm_damage" }, damageType = "magical", delay = { "fade_delay" }, radius = { "sand_storm_radius" }, radiusBonus = true },
	sandking_scorpion_strike = { damageType = "physical", radius = { "radius", "inner_radius" }, radiusBonus = true },
	shadow_demon_demonic_cleanse = { damage = { "purge_damage" }, piercesImmunity = true },
	shadow_demon_demonic_purge = { damage = { "purge_damage" }, damageType = "magical", piercesImmunity = true, ultimate = true },
	shadow_demon_disruption = { damage = { "illusion_flat_damage" } },
	shadow_demon_disseminate = { radius = { "radius" }, radiusBonus = true },
	shadow_demon_shadow_poison = { damage = { "hit_damage" }, damageType = "magical", radius = { "radius" }, radiusBonus = true, speed = { "speed" } },
	shadow_demon_shadow_poison_release = { followUp = true },
	shadow_shaman_ether_shock = { damage = { "damage" }, damageType = "magical", length = { "end_distance" }, radius = { "start_radius", "end_radius" }, radiusBonus = true },
	shadow_shaman_mass_serpent_ward = { damageType = "physical", piercesImmunity = true, radius = { "spawn_radius" }, ultimate = true },
	shadow_shaman_shackles = { channelled = true, damage = { "total_damage" }, damageType = "magical" },
	shadow_shaman_urnaconda = { damage = { "impact_damage" }, piercesImmunity = true, radius = { "impact_radius" }, speed = { "speed" } },
	shredder_chakram = { damage = { "pass_damage" }, damageType = "pure", radius = { "radius" }, radiusBonus = true, speed = { "speed" }, ultimate = true },
	shredder_flamethrower = { damageType = "magical", length = { "length" }, radius = { "length" }, radiusBonus = true, width = { "width" } },
	shredder_return_chakram = { followUp = true, ultimate = true },
	shredder_return_chakram_2 = { followUp = true },
	shredder_timber_chain = { damage = { "damage" }, damageType = "pure", radius = { "chain_radius", "radius" }, speed = { "speed" } },
	shredder_whirling_death = { damage = { "whirling_damage", "tree_damage_scale" }, damageType = "pure", radius = { "whirling_radius" }, radiusBonus = true },
	silencer_curse_of_the_silent = { damage = { "damage", "application_damage" }, damageType = "magical", radius = { "radius" }, radiusBonus = true },
	silencer_glaives_of_wisdom = { control = { "silence_duration" }, damageType = "magical" },
	silencer_global_silence = { piercesImmunity = true, ultimate = true },
	silencer_last_word = { damage = { "damage" }, damageType = "magical" },
	skeleton_king_bone_guard = { damage = { "talent_skeleton_damage", "skeleton_bonus_hero_damage" }, damageType = "physical", piercesImmunity = true },
	skeleton_king_hellfire_blast = { control = { "blast_stun_duration" }, damage = { "damage", "blast_dot_damage" }, damageType = "magical", speed = { "blast_speed" } },
	skeleton_king_reincarnation = { radius = { "slow_radius" }, radiusBonus = true, ultimate = true },
	skywrath_mage_arcane_bolt = { damage = { "bolt_damage" }, damageType = "magical", speed = { "bolt_speed" } },
	skywrath_mage_concussive_shot = { damage = { "damage" }, damageType = "magical", radius = { "launch_radius", "slow_radius" }, radiusBonus = true, speed = { "speed" } },
	skywrath_mage_mystic_flare = { damage = { "damage" }, damageType = "magical", radius = { "radius" }, radiusBonus = true, ultimate = true },
	slardar_amplify_damage = { piercesImmunity = true, radius = { "puddle_radius" }, radiusBonus = true, ultimate = true },
	slardar_slithereen_crush = { control = { "stun_duration" }, damage = { "crush_damage" }, damageType = "physical", radius = { "crush_radius", "puddle_radius" }, radiusBonus = true },
	slardar_sprint = { speed = { "speed_burst_max_duration" } },
	slark_dark_pact = { damage = { "total_damage" }, damageType = "magical", delay = { "delay" }, radius = { "radius" }, radiusBonus = true },
	slark_depth_shroud = { radius = { "radius" }, radiusBonus = true },
	slark_pounce = { damageType = "magical", length = { "pounce_distance" }, radius = { "pounce_radius" }, speed = { "pounce_speed" } },
	slark_saltwater_shiv = { damageType = "physical" },
	slark_shadow_dance = { delay = { "activation_delay" }, ultimate = true },
	snapfire_firesnap_cookie = { control = { "impact_stun_duration" }, damage = { "impact_damage" }, damageType = "magical", delay = { "self_cast_delay" }, length = { "jump_horizontal_distance" }, radius = { "impact_radius" }, radiusBonus = true, speed = { "projectile_speed" } },
	snapfire_lil_shredder = { damage = { "damage" }, damageType = "physical" },
	snapfire_mortimer_kisses = { damage = { "burn_damage" }, damageType = "magical", delay = { "delay_after_last_projectile" }, radius = { "impact_radius" }, radiusBonus = true, speed = { "projectile_speed" }, ultimate = true, width = { "projectile_width" } },
	snapfire_scatterblast = { damage = { "damage" }, damageType = "magical", length = { "point_blank_range" }, speed = { "blast_speed" }, width = { "blast_width_initial" } },
	snapfire_spit_creep = { control = { "stun_duration" }, damage = { "burn_damage" }, damageType = "magical", radius = { "impact_radius" }, radiusBonus = true, speed = { "projectile_speed" }, width = { "projectile_width" } },
	sniper_assassinate = { damage = { "damage" }, damageType = "magical", speed = { "projectile_speed" }, ultimate = true },
	sniper_concussive_grenade = { damage = { "damage" }, damageType = "magical", length = { "knockback_distance" }, radius = { "radius" }, radiusBonus = true },
	sniper_shrapnel = { damage = { "shrapnel_damage" }, damageType = "magical", delay = { "damage_delay" }, radius = { "radius" }, radiusBonus = true },
	sniper_take_aim_stop = { followUp = true },
	spectre_haunt = { piercesImmunity = true, ultimate = true },
	spectre_shadow_step = { piercesImmunity = true },
	spectre_spectral_dagger = { damage = { "damage" }, damageType = "magical", radius = { "dagger_radius", "path_radius" }, radiusBonus = true, speed = { "speed" } },
	spirit_breaker_charge_of_darkness = { control = { "stun_duration" }, radius = { "bash_radius" }, radiusBonus = true },
	spirit_breaker_nether_strike = { damage = { "damage" }, damageType = "magical", piercesImmunity = true, ultimate = true },
	spirit_breaker_planar_pocket = { radius = { "radius" }, radiusBonus = true },
	storm_spirit_ball_lightning = { damage = { "AbilityDamage" }, damageType = "magical", radius = { "ball_lightning_aoe" }, radiusBonus = true, ultimate = true },
	storm_spirit_electric_vortex = { length = { "electric_vortex_pull_distance", "electric_vortex_pull_tether_range" } },
	storm_spirit_static_remnant = { damage = { "static_remnant_damage" }, damageType = "magical", delay = { "static_remnant_delay" }, radius = { "static_remnant_radius", "static_remnant_damage_radius" }, radiusBonus = true, speed = { "static_remnant_travel_speed" } },
	sven_gods_strength = { damage = { "gods_strength_damage" }, ultimate = true },
	sven_storm_bolt = { control = { "bolt_stun_duration" }, damage = { "AbilityDamage" }, damageType = "magical", radius = { "bolt_aoe" }, radiusBonus = true, speed = { "bolt_speed" } },
	sven_warcry = { radius = { "radius" }, radiusBonus = true },
	techies_focused_detonate = { damageType = "magical", radius = { "radius" } },
	techies_land_mines = { damage = { "damage", "outer_damage" }, damageType = "magical", delay = { "activation_delay" }, radius = { "radius", "placement_radius" }, radiusBonus = true, ultimate = true },
	techies_minefield_sign = { damageType = "none", radius = { "aura_radius", "trigger_radius" }, radiusBonus = true },
	techies_reactive_tazer = { control = { "disarm_duration" }, damage = { "damage" }, damageType = "magical", radius = { "explosion_radius" }, radiusBonus = true },
	techies_reactive_tazer_stop = { followUp = true },
	techies_sticky_bomb = { damage = { "damage" }, damageType = "magical", radius = { "radius", "explosion_radius" }, radiusBonus = true, speed = { "speed" } },
	techies_suicide = { control = { "stun_duration" }, damage = { "damage" }, damageType = "magical", radius = { "radius" }, radiusBonus = true },
	templar_assassin_meditation_end = { followUp = true },
	templar_assassin_meld = { damage = { "bonus_damage" }, damageType = "physical", piercesImmunity = true },
	templar_assassin_psionic_trap = { damage = { "trap_bonus_damage", "extra_damage" }, damageType = "magical", radius = { "trap_radius" }, radiusBonus = true, ultimate = true },
	templar_assassin_refraction = { damage = { "bonus_damage" }, damageType = "physical", piercesImmunity = true },
	templar_assassin_self_trap = { followUp = true },
	templar_assassin_trap = { followUp = true },
	templar_assassin_trap_teleport = { channelled = true, damage = { "extra_damage" } },
	terrorblade_demon_zeal = { radius = { "radius" }, radiusBonus = true },
	terrorblade_metamorphosis = { damage = { "bonus_damage" }, damageType = "physical" },
	terrorblade_reflection = { length = { "range" }, radius = { "range" }, radiusBonus = true },
	terrorblade_sunder = { ultimate = true },
	terrorblade_terror_wave = { control = { "fear_duration" }, damage = { "damage" }, damageType = "magical" },
	tidehunter_anchor_smash = { damageType = "physical", length = { "additional_range" }, radius = { "additional_range" }, radiusBonus = true },
	tidehunter_dead_in_the_water = { damageType = "magical", length = { "chain_length" }, speed = { "projectile_speed" } },
	tidehunter_gush = { damage = { "gush_damage" }, damageType = "magical", speed = { "projectile_speed" } },
	tidehunter_kraken_shell = { damage = { "damage_cleanse" } },
	tidehunter_ravage = { damage = { "AbilityDamage" }, damageType = "magical", radius = { "radius" }, radiusBonus = true, speed = { "speed" }, ultimate = true },
	tinker_deploy_turrets = { damage = { "drop_damage", "missile_damage" }, damageType = "magical", delay = { "drop_delay" }, length = { "drop_knockback_distance", "missile_target_range" }, radius = { "drop_aoe_radius", "turret_placement_radius", "radius_explosion" }, radiusBonus = true, speed = { "missile_speed" }, width = { "missile_width" } },
	tinker_keen_teleport = { channelled = true, length = { "minimun_distance", "maximum_distance" } },
	tinker_laser = { damage = { "laser_damage" }, damageType = "pure" },
	tinker_march_of_the_machines = { damage = { "damage" }, damageType = "magical", length = { "distance" }, radius = { "radius", "collision_radius", "splash_radius" }, radiusBonus = true, speed = { "speed" } },
	tinker_rearm = { channelled = true, ultimate = true },
	tinker_warp_grenade = { damage = { "damage" }, damageType = "magical", length = { "max_distance" } },
	tiny_avalanche = { control = { "stun_duration" }, damage = { "avalanche_damage" }, damageType = "magical", radius = { "radius" }, radiusBonus = true, speed = { "projectile_speed" } },
	tiny_toss = { damage = { "toss_damage" }, damageType = "magical", radius = { "grab_radius", "radius" } },
	tiny_toss_tree = { damage = { "bonus_damage" }, damageType = "physical", length = { "range" }, radius = { "splash_radius" }, radiusBonus = true, speed = { "speed" } },
	tiny_tree_channel = { channelled = true, damageType = "physical", length = { "range" }, piercesImmunity = true, radius = { "splash_radius", "tree_grab_radius" }, radiusBonus = true, speed = { "speed" } },
	tiny_tree_grab = { damage = { "bonus_damage", "bonus_damage_buildings" }, damageType = "physical", length = { "attack_range", "splash_range" }, piercesImmunity = true, radius = { "splash_range" }, radiusBonus = true, width = { "splash_width" } },
	treant_leech_seed = { damage = { "leech_damage" }, damageType = "magical", radius = { "radius" }, radiusBonus = true, speed = { "projectile_speed" } },
	treant_natures_grasp = { damageType = "magical", delay = { "initial_latch_delay" }, length = { "latch_range" }, radius = { "latch_range" }, radiusBonus = true },
	treant_overgrowth = { damage = { "damage" }, damageType = "magical", piercesImmunity = true, radius = { "radius" }, radiusBonus = true, ultimate = true },
	troll_warlord_battle_trance = { length = { "range" }, radius = { "range" }, radiusBonus = true, ultimate = true },
	troll_warlord_whirling_axes_melee = { damage = { "damage" }, damageType = "magical", length = { "max_range" }, radius = { "hit_radius" }, radiusBonus = true },
	troll_warlord_whirling_axes_ranged = { damage = { "axe_damage" }, damageType = "magical", length = { "axe_range" }, speed = { "axe_speed" }, width = { "axe_width" } },
	tusk_drinking_buddies = { control = { "pull_duration" }, length = { "max_distance" } },
	tusk_ice_shards = { damageType = "magical", width = { "shard_width" } },
	tusk_ice_shards_stop = { followUp = true },
	tusk_launch_snowball = { followUp = true },
	tusk_snowball = { control = { "stun_duration" }, damage = { "snowball_damage", "snowball_damage_bonus" }, damageType = "magical", radius = { "snowball_windup_radius", "snowball_radius", "snowball_grab_radius" }, radiusBonus = true, speed = { "snowball_speed" } },
	tusk_tag_team = { damage = { "bonus_damage" }, damageType = "physical", radius = { "radius" }, radiusBonus = true },
	tusk_walrus_kick = { damage = { "damage" }, damageType = "magical", length = { "push_length" }, piercesImmunity = true },
	tusk_walrus_punch = { damage = { "bonus_damage" }, length = { "push_length" }, piercesImmunity = true, ultimate = true },
	undying_decay = { damage = { "decay_damage" }, damageType = "magical", radius = { "radius" }, radiusBonus = true },
	undying_flesh_golem = { damageType = "magical", ultimate = true },
	undying_soul_rip = { damageType = "magical", radius = { "radius" }, radiusBonus = true },
	undying_tombstone = { control = { "tombstone_stun_penalty" }, damageType = "physical", radius = { "radius", "tombstone_grab_radius" }, radiusBonus = true },
	ursa_earthshock = { damage = { "AbilityDamage" }, damageType = "magical", length = { "hop_distance" }, radius = { "shock_radius" }, radiusBonus = true },
	ursa_enrage = { piercesImmunity = true, ultimate = true },
	vengefulspirit_magic_missile = { control = { "magic_missile_stun" }, damage = { "magic_missile_damage" }, damageType = "magical", speed = { "magic_missile_speed" } },
	vengefulspirit_nether_swap = { damage = { "damage" }, damageType = "magical", piercesImmunity = true, ultimate = true },
	vengefulspirit_wave_of_terror = { damage = { "damage" }, damageType = "magical", speed = { "wave_speed" }, width = { "wave_width" } },
	venomancer_noxious_plague = { damage = { "impact_damage", "damage_tick_rate" }, damageType = "magical", radius = { "debuff_radius" }, radiusBonus = true, speed = { "projectile_speed" }, ultimate = true },
	venomancer_plague_ward = { damageType = "physical", piercesImmunity = true },
	venomancer_snakebite = { damage = { "base_damage", "tick_damage" }, damageType = "magical" },
	venomancer_venomous_gale = { damage = { "strike_damage", "tick_damage" }, damageType = "magical", radius = { "radius" }, radiusBonus = true, speed = { "speed" } },
	viper_nethertoxin = { damageType = "magical", radius = { "radius" }, radiusBonus = true, speed = { "projectile_speed" } },
	viper_nose_dive = { damageType = "magical", radius = { "corrosive_radius" }, radiusBonus = true, speed = { "dive_speed" } },
	viper_poison_attack = { damage = { "damage" }, damageType = "magical" },
	viper_viper_strike = { damage = { "damage" }, damageType = "magical", piercesImmunity = true, speed = { "projectile_speed" }, ultimate = true },
	visage_grave_chill = { radius = { "radius" }, radiusBonus = true },
	visage_soul_assumption = { damage = { "soul_base_damage", "soul_charge_damage" }, damageType = "magical", radius = { "radius" }, radiusBonus = true, speed = { "bolt_speed" } },
	visage_stone_form_self_cast = { control = { "stun_delay", "stun_duration" }, damage = { "stun_damage" }, delay = { "stun_delay" }, radius = { "stun_radius" }, radiusBonus = true },
	visage_summon_familiars = { damageType = "physical", length = { "familiar_attack_range", "back_distance" }, ultimate = true },
	visage_summon_familiars_stone_form = { control = { "stun_delay", "stun_duration" }, damage = { "stun_damage" }, damageType = "magical", delay = { "stun_delay" }, followUp = true, radius = { "stun_radius" }, radiusBonus = true },
	void_spirit_aether_remnant = { control = { "pull_duration" }, damage = { "impact_damage" }, damageType = "magical", delay = { "activation_delay" }, length = { "remnant_watch_distance" }, radius = { "start_radius", "end_radius", "radius" }, radiusBonus = true, speed = { "projectile_speed" } },
	void_spirit_astral_step = { damage = { "pop_damage" }, damageType = "magical", delay = { "pop_damage_delay" }, length = { "max_travel_distance" }, piercesImmunity = true, radius = { "radius" }, radiusBonus = true, ultimate = true },
	void_spirit_dissimilate = { damage = { "AbilityDamage" }, damageType = "magical", radius = { "destination_fx_radius", "damage_radius" }, radiusBonus = true },
	void_spirit_resonant_pulse = { damage = { "damage" }, damageType = "magical", radius = { "radius" }, radiusBonus = true, speed = { "speed" } },
	warlock_rain_of_chaos = { control = { "stun_duration", "stun_delay" }, delay = { "stun_delay" }, piercesImmunity = true, radius = { "aoe" }, radiusBonus = true, ultimate = true },
	warlock_shadow_word = { damage = { "damage" }, damageType = "magical", radius = { "spell_aoe" }, radiusBonus = true },
	warlock_upheaval = { channelled = true, damageType = "magical", radius = { "aoe" }, radiusBonus = true },
	weaver_geminate_attack = { damage = { "bonus_damage" }, damageType = "physical", delay = { "delay" }, piercesImmunity = true },
	weaver_shukuchi = { damage = { "damage" }, damageType = "magical", radius = { "radius" }, radiusBonus = true, speed = { "speed" } },
	weaver_the_swarm = { damage = { "damage" }, damageType = "physical", radius = { "radius", "spawn_radius" }, radiusBonus = true, speed = { "speed" } },
	weaver_time_lapse = { ultimate = true },
	windrunner_focusfire = { piercesImmunity = true, ultimate = true },
	windrunner_gale_force = { radius = { "radius" }, radiusBonus = true },
	windrunner_powershot = { channelled = true, damage = { "powershot_damage" }, damageType = "magical", length = { "arrow_range" }, speed = { "arrow_speed" }, width = { "arrow_width", "tree_width" } },
	windrunner_shackleshot = { control = { "fail_stun_duration", "stun_duration" }, length = { "shackle_distance" }, speed = { "arrow_speed" } },
	winter_wyvern_arctic_burn = { damageType = "magical", radius = { "tree_destruction_radius" }, radiusBonus = true },
	winter_wyvern_splinter_blast = { damage = { "damage" }, damageType = "magical", radius = { "split_radius" }, radiusBonus = true, speed = { "projectile_speed" } },
	winter_wyvern_winters_curse = { piercesImmunity = true, radius = { "radius" }, radiusBonus = true, ultimate = true },
	wisp_relocate = { delay = { "cast_delay" }, ultimate = true },
	wisp_spirits = { damage = { "creep_damage", "hero_damage" }, damageType = "magical", length = { "max_range" }, radius = { "hero_hit_radius", "explode_radius", "hit_radius" } },
	wisp_tether = { length = { "latch_distance" }, radius = { "radius" }, radiusBonus = true, speed = { "latch_speed" } },
	wisp_tether_break = { followUp = true },
	witch_doctor_death_ward = { channelled = true, damage = { "damage" }, damageType = "pure", piercesImmunity = true, ultimate = true },
	witch_doctor_maledict = { damage = { "bonus_damage" }, damageType = "magical", radius = { "radius" }, radiusBonus = true, speed = { "spread_speed" } },
	witch_doctor_paralyzing_cask = { damage = { "base_damage", "bounce_bonus_damage" }, damageType = "magical", delay = { "bounce_delay" }, length = { "bounce_range" }, radius = { "bounce_range" }, radiusBonus = true, speed = { "speed" } },
	witch_doctor_voodoo_restoration = { damageType = "magical", radius = { "radius" }, radiusBonus = true },
	zuus_arc_lightning = { damage = { "arc_damage" }, damageType = "magical", radius = { "radius" }, radiusBonus = true },
	zuus_cloud = { damageType = "magical", radius = { "cloud_radius" }, radiusBonus = true },
	zuus_heavenly_jump = { damage = { "damage" }, damageType = "magical", length = { "hop_distance", "range" }, radius = { "range" }, radiusBonus = true },
	zuus_lightning_bolt = { control = { "ministun_duration" }, damage = { "damage" }, damageType = "magical", radius = { "spread_aoe" }, radiusBonus = true },
	zuus_lightning_hands = { damageType = "magical" },
	zuus_thundergods_wrath = { damage = { "damage" }, damageType = "magical", ultimate = true },
}

AbilityCatalog.Upgrades = {
	antimage_counterspell = {
		duration = { base = { 1.3 } },
	},
	invoker_sun_strike = {
		cataclysm_count = { base = { 0 }, upgrade = "scepter", bonus = 2 },
		cataclysm_damage_pct = { base = { 75 } },
		cataclysm_min_range = { base = { 90 } },
		cataclysm_max_range = { base = { 180 } },
		cataclysm_cooldown = { base = { 90 } },
		damage = { base = { 175, 225, 275, 325, 375, 425, 475, 525, 575, 625, 675 } },
		delay = { base = { 1.7 } },
		area_of_effect = { base = { 175 } },
	},
	item_angels_demise = {
		bonus_spell_damage = { base = { 250 } },
	},
	item_phylactery = {
		bonus_spell_damage = { base = { 150 } },
	},
	rubick_curiosity = {
		curiosity_aoe_bonus = { base = { 2 } },
		curiosity_modifier_amp = { base = { 0.3 } },
	},
	rubick_spell_steal = {
		spell_amp_percent = { base = { 0 }, upgrade = "special_bonus_unique_rubick_5", bonus = 40 },
		stolen_spell_cooldown_percent = { base = { 10, 20, 30 } },
		cast_range_scepter = { base = { 0 }, upgrade = "scepter", bonus = 1400 },
	},
	rubick_telekinesis = {
		landing_damage = { base = { 0 }, upgrade = "special_bonus_unique_rubick_8", bonus = 325 },
		stun_duration = { base = { 0.9, 1.1, 1.3, 1.5 } },
		lift_duration = { base = { 0.95, 1.2, 1.45, 1.7 } },
		fall_duration = { base = { 0.3, 0.3, 0.3, 0.3 } },
		max_land_distance = { base = { 375, 375, 375, 375 }, upgrade = "shard", bonus = 225 },
	},
}

return Rubick
