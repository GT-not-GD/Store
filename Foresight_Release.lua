-- Not Foresight | Made by Pantheon

local SCRIPT = "Not Foresight"

local CFG = {
    AUTHOR = "Pantheon",
    FOV_MIN = 10, FOV_MAX = 180, FOV_DEFAULT = 35,
    ULT_MOD_MAX       = 15,
    ULT_CAST_LINK     = 1.0,
    ULT_GRACE         = 0.15,
    ULT_PROTECT_HEROES = { bebop = true, haze = true, mcginnis = true, mo_krill = true, seven = true },
    PROTECT           = { { key = "infernus_flame_dash", slot = 2, hero = "infernus", name = "Flame Dash",
                            ability = "ability_flame_dash", mods = { "modifier_flamedash" }, guard = 0.80 },
                          { key = "abrams_shoulder_charge", slot = 2, hero = "abrams", name = "Shoulder Charge",
                            ability = "citadel_ability_bull_charge", mods = { "modifier_citadel_bull_charging" }, guard = 1.20 },
                          { key = "apollo_flawless_advance", slot = 3, hero = "apollo", name = "Flawless Advance",
                            ability = "ability_fencer_lunge", guard = 0.80,
                            particle = "particles/abilities/fencer/fencer_lunge_dash.vpcf" },
                          { key = "calico_ava", slot = 3, hero = "calico", name = "Ava", ability = "ability_nano_catform",
                            mods = { "modifier_nano_catform", "modifier_catform" }, guard = 0.50 },
                          { key = "dynamo_aurora", slot = 3, hero = "dynamo", name = "Rejuvenating Aurora",
                            ability = "citadel_ability_nikuman", mods = { "modifier_nikuman" }, guard = 0.30 },
                          { key = "haze_smoke_bomb", slot = 2, hero = "haze", name = "Smoke Bomb", ability = "ability_smoke_bomb",
                            mods = { "ability_smoke_bomb/smokebomb_modifier_invis" }, guard = 0.50 },
                          { key = "kelvin_arctic_beam", slot = 3, hero = "kelvin", name = "Arctic Beam", ability = "ability_icebeam",
                            mods = { "ability_icebeam/icebeaming" }, guard = 0.30 },
                          { key = "yamato_power_slash", slot = 1, hero = "yamato", name = "Power Slash",
                            ability = "citadel_ability_power_slash", guard = 0.60 } },
    ULT_UNSTOP_HEROES = { bebop = true, haze = true, mo_krill = true },
    ULT_CAST_FNS      = { "is_casting_haze_ult", "is_casting_krill_ult", "is_casting_seven_ult" },
    VIEW_CLOSE        = 125,
    VIEW_POINT_MIN    = 200,
    VIEW_NO_CLOSE     = { abrams_charge = true, abrams_seismic = true, apollo_lunge = true, apollo_ult = true,
                          baba_bench = true, billy_rising_ram = true, calico_leaping_slash = true, danny_chimera = true,
                          ivy_stone_form = true, lash_ground_strike = true, mirage_tornado = true, mo_krill_burrow = true,
                          shiv_slice = true, silver_boot_kick = true, silver_wolf_leap = true, viscous_goo_ball = true,
                          item_phantom_strike = true, item_warp_stone = true },
    VIEW_PATH_MIN     = 40,
    VIEW_PATH_STEP    = 0.03,
    VIEW_LATE         = 0.08,
    VIEW_HIT_GAP      = 0.07,
    VIEW_WATCH_MAX    = 15,
    VIEW_FREE         = { apollo_ult_dash = true, bebop_sticky = true, billy_chain_gang = true, danny_salvo = true,
                          doorman_hotel = true, geist_life_drain = true, infernus_combustion = true, item_knockdown = true,
                          lash_death_slam = true, mcginnis_wall = true, mirage_djinn_mark = true, rem_naptime = true,
                          seven_static = true, vyper_venom = true, yamato_flying_slash = true, wraith_tk = true },
    FACING_MIN_DIST   = 100,
    LINE_MIN_DIST     = 40,
    LEAD              = 0.12,
    LEAD_FAST         = 0.08,
    LEAD_FAST_DIST    = 200,
    LEAD_FAST_DELAY   = 0.05,
    MIN_FIRE_DELAY    = 0.02,
    LATENCY_SCALE     = 1.0,
    LATENCY_MIN       = 0.015,
    LATENCY_MAX       = 0.35,
    PING              = { panel = "net_basic_ping", every = 0.1, find_every = 2.0, tick_base = 3.2, tick_samples = 40, tick_pct = 0.75, tick_max = 40 },
    RETRY_INTERVAL    = 0.15,
    RETRY_MAX         = 5,
    PARRY_CD_DEFAULT  = 2.0,
    SHOT_MEMORY       = 0.3,
    DUR_MIN_DEFAULT   = 0.3,
    DUR_UNKNOWN       = 0.05,
    LOS_NEAR          = 200,
    COLLISION_HULL    = 75,
    COLLISION_MIN_VEL = 10,
    MAX_PENDING_AHEAD = 15.0,
    DEDUP_WINDOW      = 0.3,
    POSITION_WAIT     = 0.5,
    CYL_ORI_WAIT      = 0.1,
    CYL_PROBE         = 8,
    CYL_PROBE_BACK    = 64,
    CYL_SOLID_FRAC    = 0.02,
    CYL_NORMAL_MIN    = 0.5,
    FLOOR_MIN_DZ      = 80,
    DIVE_MIN_LEN      = 60,
    LOS_LATE_DELAY    = 0.5,
    APPROACH_MIN_SPEED = 150,
    LAND_GRACE        = 0.3,
    REACH_MOVING      = 300,
    EXPIRE_REARM      = 0.5,
    EXPIRE_MAX        = 10,
    SWEEP_GRACE       = 0.3,
    BODY_HIT          = 60,
    HULL_FRONT        = 20,
    BALLISTIC_LEAD    = 0.30,
    BALLISTIC_MAX_T   = 6.0,
    BALLISTIC_TRACE_DT = 0.05,
    TRAIL_ARM         = 0.6,
    STRIP_PASS        = 150,
    TARGET_HIT        = 80,
    BULLET_SPEED      = 9000,
    TARGET_LAG        = 0.05,
    TARGET_VEL_WINDOW = 0.15,
    PROJ_DIR_SCANS    = 3,
    PROJ_TRAVEL_SLACK = 60,
    GROUND_SIM_RANGE  = 1200,
    HERO_SCAN_FRAMES  = 20,
    STATE_SCAN_FRAMES = 2,
    PROJ_SCAN_FRAMES  = 2,
    SCAN_GAP          = 0.010,
    DIVE_MIN_FALL     = 200,
    MELEE_FRAMES      = 3,
    UI_REFRESH        = 1.0,
    STEP_ERR_GAP      = 10.0,
    THREAT_SHOW       = 2.5,
    THREAT_FADE       = 0.5,
    READY_POP         = 0.25,
    READY_WIDTH       = 1.3,
    READY_SHOW        = 2.5,
    THREAT_QUIET      = { "covered by the previous reaction", "Enable is off", "turned off in menu", "paused (" },
    THREATS_MAX       = 5,
    ITEM_HERO         = "items",
    ITEM_TIERS        = 4,
    HOMING_MAX_ANGLE  = 15,
    HOMING_HIT        = { base = 50, lag = 0.04 },
    HOMING_SWITCH     = 1.5,
    AREA_ITEMS        = { { "upgrade_tech_range", 0.30 }, { "upgrade_patrons_blessing", 0.40 }, { "upgrade_divine_barrier", 0.10 },
                          { "upgrade_aoe_root", 0.08 }, { "upgrade_guardian_ward", 0.08 }, { "upgrade_rescue_beam", 0.06 },
                          { "upgrade_spirit_burn", 0.06 }, { "upgrade_target_stun", 0.05 }, { "upgrade_health_nova", 0.05 },
                          { "upgrade_magic_reach", 0.20, true }, { "upgrade_bulletshredimbue", 0.22, true } },
    AREA_REFRESH      = 1.0,
    PRIORITY_DEFAULT  = 4,
    DEFENSES          = { { id = "Counterspell", image = "panorama/images/items/vitality/counterspell_psd.vtex_c" },
                          { id = "Ethereal Shift", item = "upgrade_self_bubble", name = "Ethereal Shift",
                            lead = 0.00, cover = 4.00, image = "panorama/images/items/spirit/ethereal_shift_psd.vtex_c" },
                          { id = "Unstoppable", item = "upgrade_unstoppable", name = "Unstoppable", filter = true, ult_ok = true, no_vs = "NO_UNSTOP",
                            lead = 0.00, cover = 0.75, image = "panorama/images/items/vitality/unstoppable_psd.vtex_c" },
                          { id = "Warp Stone", item = "upgrade_warp_stone", name = "Warp Stone", key = "Warp Stone", dirs = "full", dir = 2, range = 433, escape = true, move = true, no_vs = "NO_WARP",
                            lead = 0.00, cover = 0.50, image = "panorama/images/items/vitality/warp_stone_psd.vtex_c" },
                          { id = "Hero Ability", image = "panorama/images/hud/abilities/ability_activate_psd.vtex_c" } },
    COVER             = { { state = "INVULNERABLE", name = "invulnerable" },
                          { state = "UNSTOPPABLE", name = "Unstoppable" } },
    BLOCK             = { all = { "STUNNED", "IS_ASLEEP" }, parry = { "PARRY_DISABLED" },
                          ability = { "SILENCED", "SILENCED_HIDDEN", "SIGNATURE_ABILITIES_DISABLED" },
                          item = { "ITEMS_DISABLED", "MUTED" }, move = { "SILENCE_MOVEMENT_ABILITES", "IMMOBILIZED", "CHAINED" } },
    BLOCK_MODS        = { move = { "ability_punkgoat_tether/tether" } },
    NO_WARP           = { seven_static = true, bebop_sticky = true, vyper_venom = true, mirage_djinn_mark = true,
                          yamato_flying_slash = true, item_knockdown = true, item_slowing_hex = true, item_disarming_hex = true,
                          item_cursed_relic = true, item_spirit_sap = true, item_decay = true, item_focus_lens = true,
                          item_rusted_barrel = true, apollo_ult_dash = true, lash_death_slam = true, doorman_hotel = true,
                          doorman_hotel_cast = true, baba_ult = true, danny_ult = true, geist_life_drain = true,
                          mcginnis_wall = true },
    NO_DODGE          = { mirage_tornado = { item_decay = true } },
    DEF_ORDER         = { "Counterspell", "Hero Ability", "Warp Stone", "Ethereal Shift", "Unstoppable" },
    ORDER_VS          = { dynamo_singularity = { "Warp Stone", "Hero Ability", "Ethereal Shift", "Unstoppable",
                                                 "Counterspell" } },
    EFFECT_NAMES      = { { "stun", "Stun" }, { "sleep", "Sleep" }, { "silence", "Silence" }, { "root", "Root" },
                          { "disarm", "Disarm" }, { "slow", "Slow" }, { "displace", "Knockup / Push / Pull" } },
    EFFECT_OFF        = { slow = true },
    DODGES            = { { key = "apollo_riposte", hero = "apollo", slot = 2, name = "Riposte", lead = 0.00, cover = 0.75, face = true },
                          { key = "calico_return", hero = "calico", slot = 4, name = "Return to Shadows", lead = 0.00, cover = 3.00 },
                          { key = "dynamo_quantum", hero = "dynamo", slot = 2, name = "Quantum Entanglement", lead = 0.00, cover = 1.40, dirs = "full", dir = 2, range = 394, move = true, alt = "Bring Allies" },
                          { key = "ivy_stone_form", hero = "ivy", slot = 3, name = "Stone Form", lead = 0.20, cover = 3.00 },
                          { key = "mina_sanguine_retreat", hero = "mina", slot = 2, name = "Sanguine Retreat", lead = 0.00, cover = 0.65, dirs = "full", dir = 2, range = 354, move = true, win = { 0.07, 0.72 } },
                          { key = "mirage_tornado", hero = "mirage", slot = 2, name = "Dust Devil", lead = 0.20, cover = 0.85, dirs = "flat", dir = 1, hold = 1.10, range = 787, move = true, win = { 0.16, 1.00 }, move_at = 0.10, speed = 900 },
                          { key = "pocket_satchel", hero = "pocket", slot = 3, name = "Enchanter's Satchel", lead = 0.35, cover = 1.50 } },
    TIER_ICONS        = { "\u{f1b2}", "\u{f1b3}", "\u{f3a5}", "\u{f521}" },
    ACT_ICONS         = { defenses = "\u{f3ed}", items = "\u{f290}", abilities = "\u{f0e7}", protect = "\u{f023}" },
    HEADER_COLOR      = "\aFFFFFF",
    SET_ICONS         = { general = "\u{f1de}", visuals = "\u{f53f}", tools = "\u{f0ad}", enable = "\u{f011}",
                          view_angle = "\u{f06e}", cooldown = "\u{f017}", threats = "\u{f071}" },
    DODGE_LEAD_MAX    = 0.6,
    HP_MIN            = 10,
    DIRS              = { full = { { "Aim" }, { "Up 75\u{00B0}", -75, 0 }, { "Smart Dodge", "smart" }, { "Smart Engage", "engage" } },
                          flat = { { "Aim" }, { "Smart Dodge", "smart" }, { "Smart Engage", "engage" } } },
    MODES             = { "Aim", "Up 75\u{00B0}", "Smart Dodge", "Smart Engage" },
    SMART             = { min = 0.4, z = 40, pitch = { full = -25, flat = 0 }, steps = 16, body = 40, line_w = 150,
                          area_r = 300, cone_pad = 10, pitches = { full = { -25, -10, 0 } }, eye = 70, open = 0.9,
                          head = 80, roof = 400, hull = { r = 18, h = 72, foot = 6 }, steps_indoor = 24,
                          up_at = { 25, 45, 70, 100, 140, 190, 250 }, reach_w = 0.5, roof_bonus = 10000,
                          roof_margin = 20, roof_probe = { { 0, 0 }, { 70, 0 }, { -70, 0 }, { 0, 70 }, { 0, -70 } } },
    WARP_AIM_WAIT     = 0.08,
    WARP_AIM_HOLD     = 0.05,
    DODGE_CHECK       = 0.3,
    WINDOW            = { step = 0.02, horizon = 2.5, pad = 0.03, aim = 0.02 },
    FACE              = { min = 90, hold = 0.80, pitch = 45 },
    AIM_MODES         = { { name = "Silent", type = "SILENT" },
                          { name = "Smooth", type = "DEFAULT", smooth = 35, pre = true } },
    AIM_SMOOTH_WAIT   = 0.30,
    PREAIM_AHEAD      = 0.35,
    PREAIM_DROP       = 0.40,
}

local CS_BUTTON           = InputBitMask_t.IN_ABILITY_HELD
local CS_ABILITY          = "upgrade_counterspell"
local MELEE_PARRY_ABILITY = "citadel_ability_melee_parry"
local MELEE_PARRY_MOD     = "citadel_ability_melee_parry/modifier_citadel_parry"

local SENSOR = { none = {} }

local LOS_TRACE = { with = 0x1C1003, exclude = 0, as = 0, object_set = 7, group = 4 }

CFG.PARTICLE_IGNORE_PREFIX = { "particles/weapon_fx/", "particles/generic/", "particles/trooper/", "particles/npc/" }

-- >>> GENERATED DATA >>>
local HEROES = {
    abrams = { name = "Abrams", ids = { "hero_atlas", "hero_bull" }, icon = "panorama/images/heroes/bull_sm_psd.vtex_c" },
    apollo = { name = "Apollo", ids = { "hero_fencer", "hero_apollo" }, icon = "panorama/images/heroes/fencer_sm_psd.vtex_c" },
    bebop = { name = "Bebop", ids = { "hero_bebop" }, icon = "panorama/images/heroes/bebop_sm_psd.vtex_c" },
    billy = { name = "Billy", ids = { "hero_punkgoat" }, icon = "panorama/images/heroes/punkgoat_sm_psd.vtex_c" },
    calico = { name = "Calico", ids = { "hero_nano" }, icon = "panorama/images/heroes/nano_sm_psd.vtex_c" },
    celeste = { name = "Celeste", ids = { "hero_unicorn" }, icon = "panorama/images/heroes/unicorn_sm_psd.vtex_c" },
    doorman = { name = "Doorman", ids = { "hero_doorman", "hero_doorman_alt" }, icon = "panorama/images/heroes/doorman_sm_psd.vtex_c" },
    drifter = { name = "Drifter", ids = { "hero_drifter" }, icon = "panorama/images/heroes/drifter_sm_psd.vtex_c" },
    dynamo = { name = "Dynamo", ids = { "hero_dynamo" }, icon = "panorama/images/heroes/sumo_sm_psd.vtex_c" },
    grey_talon = { name = "Grey Talon", ids = { "hero_orion" }, icon = "panorama/images/heroes/archer_sm_psd.vtex_c" },
    haze = { name = "Haze", ids = { "hero_haze" }, icon = "panorama/images/heroes/haze_sm_psd.vtex_c" },
    holiday = { name = "Holliday", ids = { "hero_astro" }, icon = "panorama/images/heroes/astro_sm_psd.vtex_c" },
    infernus = { name = "Infernus", ids = { "hero_inferno" }, icon = "panorama/images/heroes/inferno_sm_psd.vtex_c" },
    ivy = { name = "Ivy", ids = { "hero_tengu" }, icon = "panorama/images/heroes/tengu_sm_psd.vtex_c" },
    kelvin = { name = "Kelvin", ids = { "hero_kelvin" }, icon = "panorama/images/heroes/kelvin_sm_psd.vtex_c" },
    geist = { name = "Lady Geist", ids = { "hero_ghost" }, icon = "panorama/images/heroes/spectre_sm_psd.vtex_c" },
    lash = { name = "Lash", ids = { "hero_lash" }, icon = "panorama/images/heroes/lash_sm_psd.vtex_c" },
    mcginnis = { name = "McGinnis", ids = { "hero_forge" }, icon = "panorama/images/heroes/engineer_sm_psd.vtex_c" },
    mina = { name = "Mina", ids = { "hero_vampirebat" }, icon = "panorama/images/heroes/vampirebat_sm_psd.vtex_c" },
    mirage = { name = "Mirage", ids = { "hero_mirage" }, icon = "panorama/images/heroes/mirage_sm_psd.vtex_c" },
    mo_krill = { name = "Mo & Krill", ids = { "hero_krill" }, icon = "panorama/images/heroes/digger_sm_psd.vtex_c" },
    paige = { name = "Paige", ids = { "hero_bookworm" }, icon = "panorama/images/heroes/bookworm_sm_psd.vtex_c" },
    paradox = { name = "Paradox", ids = { "hero_chrono" }, icon = "panorama/images/heroes/chrono_sm_psd.vtex_c" },
    pocket = { name = "Pocket", ids = { "hero_synth" }, icon = "panorama/images/heroes/synth_sm_psd.vtex_c" },
    rem = { name = "Rem", ids = { "hero_familiar" }, icon = "panorama/images/heroes/familiar_sm_psd.vtex_c" },
    seven = { name = "Seven", ids = { "hero_gigawatt" }, icon = "panorama/images/heroes/gigawatt_sm_psd.vtex_c" },
    shiv = { name = "Shiv", ids = { "hero_shiv" }, icon = "panorama/images/heroes/shiv_sm_psd.vtex_c" },
    sinclair = { name = "Sinclair", ids = { "hero_magician" }, icon = "panorama/images/heroes/magician_sm_psd.vtex_c" },
    venator = { name = "Venator", ids = { "hero_priest" }, icon = "panorama/images/heroes/priest_sm_psd.vtex_c" },
    victor = { name = "Victor", ids = { "hero_frank" }, icon = "panorama/images/heroes/frank_sm_psd.vtex_c" },
    vindicta = { name = "Vindicta", ids = { "hero_hornet" }, icon = "panorama/images/heroes/hornet_sm_png.vtex_c" },
    viscous = { name = "Viscous", ids = { "hero_viscous" }, icon = "panorama/images/heroes/viscous_sm_psd.vtex_c" },
    vyper = { name = "Vyper", ids = { "hero_viper" }, icon = "panorama/images/heroes/kali_sm_psd.vtex_c" },
    warden = { name = "Warden", ids = { "hero_warden" }, icon = "panorama/images/heroes/warden_sm_psd.vtex_c" },
    wraith = { name = "Wraith", ids = { "hero_wraith" }, icon = "panorama/images/heroes/wraith_sm_psd.vtex_c" },
    yamato = { name = "Yamato", ids = { "hero_yamato" }, icon = "panorama/images/heroes/yamato_sm_psd.vtex_c" },
    silver = { name = "Silver", ids = { "hero_werewolf" }, icon = "panorama/images/heroes/werewolf_sm_psd.vtex_c" },
    baba = { name = "Baba", ids = { "hero_baba" }, icon = "panorama/images/heroes/baba_sm_psd.vtex_c" },
    danny = { name = "Deadman Danny", ids = { "hero_deadpack" }, icon = "panorama/images/heroes/deadpack_sm_psd.vtex_c" },
    nurse = { name = "Nurse Harrow", ids = { "hero_nurse" }, icon = "panorama/images/heroes/nurse_sm_psd.vtex_c" },
    ratking = { name = "Rat King", ids = { "hero_ratking" }, icon = "panorama/images/heroes/ratking_sm_psd.vtex_c" },
    solomon = { name = "Solomon", ids = { "hero_chessmaster" }, icon = "panorama/images/heroes/chessmaster_sm_psd.vtex_c" },
    violet = { name = "Violet", ids = { "hero_artist" }, icon = "panorama/images/heroes/artist_sm_psd.vtex_c" },
}

local ABILITIES = {
    abrams_charge = {
        hero = "abrams", slot = 2, name = "Shoulder Charge", priority = 7, aim = "facing", los = true, min_range = 180,
        fov = 35, close_width = 200,
        body_dz = 180,
        timing = { track = { window = 1.4, trigger = 500, travel = 1200, while_state = "MODIFIER_STATE_CHARGING",
                             reach = { contact = 100, ends = 1.42, speed = 720, windup = 0.03 } } }, offset = -1.05,
        signals = {
            { kind = "particle",       id = "particles/abilities/abrams/abrams_charge.vpcf" },
            { kind = "enemy_modifier", pattern = "citadel_ability_bull_charge/modifier_citadel_bull_charging" },
        },
    },
    abrams_seismic = {
        hero = "abrams", slot = 4, name = "Seismic Impact", aim = "none", range = 3000, los = true,
        grow = { radius = 354, ability = "citadel_ability_bull_leap", radius_prop = "ImpactRadius", items = { radius = true } },
        timing = { dive = { radius = 400, lookahead = 0.3, window = 4 } },
        signals = {
            { kind = "particle", id = "particles/abilities/abrams/abrams_leap_dive.vpcf" },
            { kind = "particle", id = "particles/abilities/abrams/abrams_leap_start.vpcf" },
        },
    },
    apollo_lunge = {
        hero = "apollo", slot = 3, default = false, name = "Flawless Advance", aim = "facing", width = 180, range = 1500, los = true,
        vertical = { eye = 60, body = 90, radius = 60 },
        timing = { track = { window = 1.7, trigger = 970, not_before = 0.40, while_state = "MODIFIER_STATE_FORCE_CAN_PARRY" } },
        signals = {
            { kind = "particle", id = "particles/abilities/fencer/fencer_lunge_sword_charge.vpcf" },
        },
    },
    apollo_riposte = {
        hero = "apollo", slot = 2, name = "Riposte", aim = "facing", width = 300, range = 1450, los = true, los_near = 40,
        min_range = 350,
        timing = { delay = 0 },
        signals = {
            { kind = "sound", name = "Fencer.Riposte.Counterattack.Cast", timing = { travel = 2900, base = -0.05 } },
        },
    },
    apollo_sigil = {
        hero = "apollo", slot = 1, default = false, name = "Disengaging Sigil", aim = "none", range = 220, los = true, los_near = 40,
        timing = { delay = 0 },
        signals = {
            { kind = "particle", id = "particles/abilities/fencer/fencer_sigil.vpcf", positioned = true, cp = 0, zone_hit = 0.50 },
            { kind = "sound", name = "Fencer.Sigil.Cast.Delay", aim = "area", area = { forward = 0, radius = 100 },
              range = 110, timing = { delay = 0.30 } },
        },
    },
    apollo_ult = {
        hero = "apollo", slot = 4, name = "Itani Lo Sahn (Dash)", ultimate = true, aim = "facing", width = 620, line_back = 250,
        range = 1500, los = true, los_near = 40,
        vertical = { eye = 80, body = 90, radius = 300 },
        timing = { track = { window = 10.0, trigger = 1400, not_before = 1.40, while_state = "MODIFIER_STATE_BUSY_WITH_ACTION" } },
        signals = {
            { kind = "enemy_modifier", pattern = "ability_fencer_ultimate/fencer_ult_cast_delay", exact = true },
            { kind = "particle", id = "particles/abilities/fencer/fencer_ultimate.vpcf" },
        },
    },
    apollo_ult_dash = {
        hero = "apollo", slot = 4, name = "Itani Lo Sahn (Mark)", ultimate = true, aim = "none", range = 1500, los = false,
        timing = { delay = 0.85 },
        signals = {
            { kind = "self_modifier", pattern = "ability_fencer_ultimate/cursed", exact = true, require_caster = true },
        },
    },
    baba_bench = {
        hero = "baba", slot = 2, name = "Granny Long Legs", aim = "none", range = 1500, flat = true, los = true, los_near = 40,
        max_dz = 1600, floor_check = true,
        timing = { track = { window = 0.74, trigger = 330, not_before = 0.45, predict_at = 0.65,
                             impact = { at = 0.84, per_height = 0.00024, lead = 0.10, me = true } } },
        attacks = { "Heavy Melee", "Light Melee" }, attacks_on = { "Heavy Melee" }, fov = 60, side_margin = 55,
        signals = {
            { kind = "particle", id = "particles/abilities/baba/baba_anim_witching_hour_ground_pound_charge.vpcf",
              attack = "Heavy Melee" },
            { kind = "sound", name = "Baba.Bench.Kick.Start.Light", attack = "Light Melee", aim = "facing", range = 304,
              max_dz = 150, timing = { delay = 0.30 } },
            { kind = "anim", name = "ability_bench_melee_lfoot_start", attack = "Light Melee", aim = "facing", range = 304,
              max_dz = 150, timing = { delay = 0.28 } },
        },
    },
    baba_brew = {
        hero = "baba", slot = 3, default = false, name = "Baba's Brew", aim = "none", range = 260, damage_radius = 260, los = true,
        flat = true, max_dz = 345,
        grow = { radius = 236, ability = "ability_baba_hexing_brew",
                 radius_cp = { ["particles/abilities/baba/baba_hexing_brew_explode.vpcf"] = 1,
                               ["particles/abilities/baba/baba_hexing_brew_explode_fire.vpcf"] = 1,
                               ["particles/abilities/baba/baba_hexing_brew_explode_barrier.vpcf"] = 1 }, items = { radius = true } },
        timing = { delay = 0 },
        signals = {
            { kind = "bullet", weapons = { "ability_baba_hexing_brew_throw" }, ballistic = { speed = 1306, gravity = 1515 },
              mark_is = { names = { "Baba.Hex.Brew.Switch.Silence", "Baba.Hex.Brew.Switch.Fire" }, within = 5 } },
            { kind = "sound", name = "Baba.Hex.Brew.Switch.Barrier", mark = true },
            { kind = "sound", name = "Baba.Hex.Brew.Switch.Silence", mark = true },
            { kind = "sound", name = "Baba.Hex.Brew.Switch.Fire", mark = true },
        },
    },
    baba_threadsap = {
        hero = "baba", slot = 1, name = "Threadsap", aim = "none", range = 160, los = true, los_near = 40,
        timing = { delay = 0 },
        signals = {
            { kind = "particle", id = "particles/abilities/baba/baba_bubbling_brew_projectile_yarn_pnt.vpcf",
              positioned = true, cp = 0, fuse = { pull = 0.86 } },
        },
    },
    baba_ult = {
        hero = "baba", slot = 4, name = "Feed the Birds", ultimate = true, aim = "none", range = 5000, los = false,
        timing = { delay = 1.10 },
        signals = {
            { kind = "particle", id = "particles/abilities/baba/baba_homing_pigeon_final_tick.vpcf", on_me = true },
        },
    },
    bebop_hook = {
        hero = "bebop", slot = 3, name = "Grapple Arm", priority = 10, aim = "shot", range = 1230, los = true,
        recheck_dir = true,
        width = 150,
        vertical = { eye = 90, body = 100, radius = 40, ground = 0, reach = 40 },
        grow = { range = 1181, ability = "citadel_ability_hook", range_prop = "AbilityCastRange", items = { range = true } },
        timing = { delay = 0.0 },
        signals = {
            { kind = "particle", id = "particles/abilities/bebop/bebop_hook_precast.vpcf", timing = { travel = 3300, base = 0.13 },
              instant_within = 250 },
            { kind = "bullet",   weapons = { "citadel_ability_hook", "bebop_hook", "ability_hook", "hook" }, timing = { travel = 3300 },
              fly = { speed = 3300, arrive = 0.25 } },
            { kind = "particle", id = "particles/abilities/bebop/bebop_hook_charge.vpcf" },
        },
    },
    bebop_sticky = {
        hero = "bebop", slot = 2, default = false, name = "Sticky Bomb", aim = "none", range = 1500, damage_radius = 335, los = true,
        timing = { from_duration = { min = 0.5, fallback = 3.5 } },
        signals = {
            { kind = "self_modifier", pattern = "citadel_ability_sticky_bomb/modifier_citadel_sticky_bomb_attached", exact = true, require_caster = true },
            { kind = "target_modifier", pattern = "citadel_ability_sticky_bomb/modifier_citadel_sticky_bomb_attached", exact = true },
        },
    },
    bebop_uppercut = {
        hero = "bebop", slot = 1, name = "Exploding Uppercut", aim = "area", range = 265,
        area = { forward = 90, radius = 200 }, timing = { delay = 0.24 },
        signals = {
            { kind = "particle", id = "particles/abilities/bebop/bebop_uppercut_activate.vpcf" },
        },
    },
    billy_bashdown = {
        hero = "billy", slot = 1, name = "Bashdown", priority = 6, aim = "none",
        range = 1800, damage_radius = 625, timing = { delay = 0.36 }, offset = 0.2,
        signals = { { kind = "particle", id = "particles/abilities/punkgoat/punkgoat_bashdown_bat.vpcf" } },
    },
    billy_chain_gang = {
        hero = "billy", slot = 4, name = "Chain Gang", aim = "none", timing = { from_duration = { min = 0.5, fallback = 2.45, caster_modifier = "ability_punkgoat_tether/waiting_for_pull" } },
        signals = {
            { kind = "self_modifier", pattern = "ability_punkgoat_tether/tether" },
        },
    },
    billy_rising_ram = {
        hero = "billy", slot = 2, default = false, name = "Rising Ram", aim = "collision", los = true, hull = 75, close_width = 200,
        body_dz = 200,
        timing = { travel = 1400 }, offset = -0.2,
        signals = {
            { kind = "particle", id = "particles/abilities/punkgoat/punkgoat_dash.vpcf" },
            { kind = "state", state = "MODIFIER_STATE_BUSY_WITH_ACTION", range = 250, timing = { delay = 0.33 } },
        },
    },
    calico_gloom_bombs = {
        hero = "calico", slot = 1, default = false, name = "Gloom Bombs", aim = "shot", fov = 40, range = 400, timing = { delay = 0.0 },
        signals = {
            { kind = "projectile", class = "C_CitadelProjectile", particles = { "nano_cluster_grenade" } },
        },
    },
    calico_leaping_slash = {
        hero = "calico", slot = 2, name = "Leaping Slash", aim = "none", range = 175, flat = true, max_dz = 160, los = false,
        timing = { delay = 0.0 },
        signals = {
            { kind = "particle", id = "particles/abilities/nano/nano_dash_instant.vpcf", positioned = true, cp = 1,
              instant = true },
        },
    },
    calico_return = {
        hero = "calico", slot = 4, name = "Return to Shadows", ultimate = true, aim = "none", range = 2000, los = true,
        damage_radius = 300, timing = { delay = 3.02 },
        signals = {
            { kind = "enemy_modifier", pattern = "ability_nano_shadow_pulse/channeling", range = 3000 },
            { kind = "particle", id = "particles/abilities/nano/nano_ultimate_shadow_form.vpcf", range = 3000 },
        },
    },
    celeste_light_eater = {
        hero = "celeste", slot = 1, default = false, name = "Light Eater", aim = "facing", fov = 70, side_margin = 135, side_shift = 29, back_margin = 0, close_width = 200, range = 425,
        vertical = { eye = 80, body = 90, cone = 45 },
        grow = { range = 394, ability = "ability_unicorn_radiantblast", range_prop = "AbilityCastRange", items = { range = true } },
        timing = { delay = 0.28 },
        custom = function(det, ctx)
            if det.caster and ctx.try(det.caster, "has_particle", "particles/abilities/unicorn/unicorn_ball_charge.vpcf") then
                return false, "holding the ultimate (ball charge), not Light Eater"
            end
            return true
        end,
        signals = {
            { kind = "state", state = "MODIFIER_STATE_BUSY_WITH_ACTION" },
        },
    },
    celeste_radiant_daggers = {
        hero = "celeste", slot = 3, default = false, name = "Radiant Daggers", aim = "none", los = false, range = 335, damage_radius = 335, offset = 0.2,
        flat = true, floor_check = true,
        timing = { delay = 0 },
        signals = {
            { kind = "particle", id = "particles/abilities/unicorn/unicorn_daggers_target.vpcf", positioned = true, zone_hit = 1.40 },
        },
    },
    celeste_shining_wonder = {
        recheck_dir = true,
        hero = "celeste", slot = 4, name = "Shining Wonder", ultimate = true, aim = "shot", width = 190, range = 3000, los = true,
        min_range = 260,
        vertical = { eye = 90, body = 125, radius = 45, ground = 0, reach = 65, margin_below = 10 },
        timing = { delay = 0.0 },
        signals = {
            { kind = "bullet", weapons = { "ability_unicorn_dazzlingorb" }, timing = { travel = 2200, base = -0.04 }, fly = { speed = 2200 } },
            { kind = "enemy_modifier", pattern = "ability_unicorn_dazzlingorb/daz_orb", timing = { travel = 2200, base = -0.04 } },
        },
    },
    danny_chimera = {
        hero = "danny", slot = 2, name = "Chimera Mk1", aim = "none", range = 3000, los = true, los_near = 40,
        timing = { track = { window = 1.4, trigger = 360, dive_line = { arrive = 0.6, min_speed = 400, max_dz = 250 } } },
        signals = {
            { kind = "sound", name = "Deadpack.Chimera.Dive.Start" },
            { kind = "particle", id = "particles/abilities/airheart/airheart_chimera_mark_takeoff.vpcf" },
        },
    },
    danny_salvo = {
        hero = "danny", slot = 1, default = false, name = "Strix Salvo", aim = "none", range = 3000, los = false,
        timing = { delay = 0.31 },
        signals = {
            { kind = "self_modifier", pattern = "ability_deadpack_chargeblast/mine_aura/mine_trigger_marker", exact = true,
              require_caster = true, mark_is = { names = { "Deadpack.Salvo.Cast" }, within = 2.0 } },
            { kind = "sound", name = "Deadpack.Salvo.Cast", mark = true },
        },
    },
    danny_ult = {
        hero = "danny", slot = 4, name = "Close The Deal", ultimate = true, aim = "none", target_pick = { cone = 50, range = 450, tie = 6 },
        range = 450, los = true, los_near = 40,
        timing = { delay = 0.45 },
        signals = {
            { kind = "sound", name = "Deadpack.Deal.Closer.Cast.Delay" },
            { kind = "enemy_modifier", pattern = "ability_deadpack_ultimate/castdelay", exact = true },
        },
    },
    doorman_bell = {
        hero = "doorman", slot = 1, default = false, name = "Call Bell", aim = "none", los = false, range = 225, flat = true, min_range = 650,
        grow = { radius = 217, ability = "ability_doorman_bomb", radius_cp = { ["particles/abilities/doorman/doorman_bell_explode.vpcf"] = 1 }, items = { radius = true } },
        timing = { delay = 0 },
        signals = {
            { kind = "bullet", weapons = { "citadel_weapon_doorman_set" }, target_class = "CDoormanBombProjectile", instant = true },
        },
    },
    doorman_cart = {
        hero = "doorman", slot = 3, name = "Luggage Cart", aim = "shot", width = 188, range = 900, flat = true,
        body_dz_above = 150,
        ground_path = { class = "C_Projectile_Doorman_Cart_Projectile", spawn = 0.40, speed = 1000, gravity = 1000,
                        climb = 45, half = 125, tall = 70, match = 30, travel = 787, spawn_ahead = 90 },
        grow = { range = 787, ability = "ability_doorman_luggage_cart", range_prop = "AbilityCastRange", items = { range = true } },
        timing = { travel = 1300, base = 0.2, closing = true },
        signals = {
            { kind = "particle", id = "particles/abilities/doorman/doorman_cart_projectile_cast.vpcf", range = 300 },
            { kind = "projectile", class = "C_Projectile_Doorman_Cart_Projectile", timing = { travel = 1300 },
              max_travel = 787, alive = true,
              ground_sim = 0.35, rearm = true, closing = true },
        },
    },
    doorman_hotel = {
        hero = "doorman", slot = 4, name = "Hotel Guest (Check-out)", priority = 6, aim = "none", offset = -0.2,
        timing = { from_duration = { min = 4.0, fallback = 6.5 } },
        signals = {
            { kind = "self_modifier", pattern = "ability_doorman_hotel/damage_timer", while_active = true },
        },
    },
    doorman_hotel_cast = {
        hero = "doorman", slot = 4, default = false, name = "Hotel Guest (Check-in)", ultimate = true, aim = "facing", fov = 90, side_margin = 50,
        back_margin = 0, range = 1500, los = true, los_near = 40, target_pick = { cone = 60, range = 330, tie = 6 },
        timing = { track = { window = 10.0, trigger = 330 } },
        signals = {
            { kind = "sound", name = "Doorman.Hotel.Select" },
            { kind = "sound", name = "Doorman.Hotel.Deselect", cancels = true },
        },
    },
    drifter_mark = {
        recheck_dir = true,
        hero = "drifter", slot = 2, name = "Stalker's Mark", aim = "shot", width = 150, range = 3000, los = true,
        vertical = { eye = 90, body = 92, radius = 16, ground = 1.5, reach = 27 },
        timing = { travel = 5300, base = 0.15 },
        signals = {
            { kind = "state", state = "MODIFIER_STATE_IN_ABILITY_ALLOW_ZOOM" },
            { kind = "bullet", weapons = { "drifter_shadow_mark" }, timing = { travel = 5300 }, instant = true, fly = { speed = 5300 } },
        },
    },
    drifter_night = {
        hero = "drifter", slot = 4, name = "Eternal Night", aim = "none", range = 3000, los = false,
        cast_check = { state = "MODIFIER_STATE_BUSY_WITH_ACTION", modifier = "drifter_darkness/modifier_drifter_darkness_caster" },
        timing = { travel = 3900, base = 1.00 },
        signals = {
            { kind = "particle", id = "particles/abilities/drifter/drifter_anim_darkness_cast.vpcf" },
        },
    },
    drifter_rend = {
        hero = "drifter", slot = 1, default = false, name = "Rend", aim = "release", fov = 50, side_margin = 55, range = 700, damage_radius = 700,
        vertical = { eye = 80, body = 90, cone = 25 },
        timing = { delay = 0.40 },
        signals = {
            { kind = "particle", id = "particles/abilities/drifter/drifter_claw_channel.vpcf" },
        },
    },
    dynamo_kinetic_pulse = {
        hero = "dynamo", slot = 1, default = false, name = "Kinetic Pulse", aim = "shot", width = 560, range = 700, damage_radius = 650,
        body_dz = 250,
        grow = { radius = 630, ability = "citadel_ability_stomp", radius_prop = "StompRange", no_width = true, items = { radius = true } },
        timing = { travel = 2200, base = 0.40 },
        signals = {
            { kind = "sound", name = "Dynamo.A4.Singularity.Cast", mark = true },
            { kind = "state", state = "MODIFIER_STATE_BUSY_WITH_ACTION",
              mark_not = { names = { "Dynamo.A4.Singularity.Cast" }, within = 0.3 } },
            { kind = "state", state = "MODIFIER_STATE_BUSY_WITH_ACTION", aim = "area", area = { forward = 50, radius = 350 },
              range = 400, timing = { delay = 0 }, mark_not = { names = { "Dynamo.A4.Singularity.Cast" }, within = 0.3 } },
            { kind = "projectile", class = "C_Projectile_Stomp_Projectile", timing = { travel = 2200 } },
        },
    },
    dynamo_singularity = {
        hero = "dynamo", slot = 4, name = "Singularity", aim = "none", range = 300, los = false,
        grow = { radius = 276, duration = 2.75, ability = "citadel_ability_self_vacuum", radius_prop = "VacuumRadius",
                 duration_prop = "AbilityChannelTime", radius_cp = { ["particles/abilities/dynamo/dynamo_singularity_enemy.vpcf"] = 1 },
                 items = { radius = true } },
        timing = { delay = 0 },
        signals = {
            { kind = "state", state = "MODIFIER_STATE_BUSY_WITH_ACTION" },
            { kind = "particle", id = "particles/abilities/dynamo/dynamo_singularity_enemy.vpcf", range = 1200,
              timing = { track = { window = 2.75, trigger = 320 } } },
        },
    },
    geist_essence_bomb = {
        hero = "geist", slot = 1, default = false, name = "Essence Bomb", aim = "none", range = 290, damage_radius = 290, los = true,
        grow = { radius = 276, ability = "ability_blood_bomb", radius_cp = { ["particles/abilities/ghost/ghost_blood_bomb_warning.vpcf"] = 2 }, items = { radius = true } },
        timing = { delay = 0 },
        signals = {
            { kind = "particle", id = "particles/abilities/ghost/ghost_blood_bomb_warning.vpcf", positioned = true, zone_hit = 0.65 },
        },
    },
    geist_life_drain = {
        hero = "geist", slot = 2, default = false, name = "Life Drain", aim = "none", timing = { delay = 0 },
        signals = {
            { kind = "self_modifier", pattern = "modifier_life_drain" },
            { kind = "self_modifier", pattern = "ghost_life_drain" },
        },
    },
    geist_malice = {
        recheck_dir = true,
        hero = "geist", slot = 3, default = false, name = "Malice", aim = "shot", width = 130, range = 3000, los = true,
        vertical = { eye = 90, body = 105, radius = 28, ground = 3, reach = 30 },
        grow = { angle = 6, ability = "ability_blood_shards", angle_prop = "SpreadAngleDegrees" },
        timing = { travel = 4800 },
        signals = {
            { kind = "state", state = "MODIFIER_STATE_IN_ABILITY_ALLOW_ZOOM" },
            { kind = "state", state = "MODIFIER_STATE_IN_ABILITY_ALLOW_ZOOM", aim = "area", area = { forward = 80, radius = 110 },
              range = 200, timing = { delay = 0 } },
            { kind = "bullet", weapons = { "ability_blood_shards" }, instant = true, fly = { speed = 4800 } },
        },
    },
    geist_soul_exchange = {
        hero = "geist", slot = 4, name = "Soul Exchange", aim = "none", range = 600, los = false,
        timing = { delay = 0 },
        signals = {
            { kind = "particle", id = "particles/abilities/ghost/ghost_blood_exchange_tgt_screen.vpcf", on_me = true },
        },
    },
    grey_talon_charged_shot = {
        recheck_dir = true,
        hero = "grey_talon", slot = 1, name = "Charged Shot", aim = "shot", width = 120, range = 3000, min_range = 635, los = true,
        vertical = { eye = 90, body = 132, radius = 5, ground = 7, reach = 24 },
        timing = { delay = 0 },
        signals = {
            { kind = "bullet", weapons = { "ability_charged_shot" }, instant = true, timing = { travel = 9500 }, fly = { speed = 9500 } },
        },
    },
    grey_talon_owl = {
        hero = "grey_talon", slot = 4, name = "Guided Owl", aim = "none", range = 450, los = true,
        timing = { delay = 0 }, offset = 0.325,
        signals = {
            { kind = "projectile", class = "C_Citadel_Projectile_Guided_Arrow", approach = true, rearm = true },
        },
    },
    haze_dagger = {
        recheck_dir = true,
        hero = "haze", slot = 1, name = "Sleep Dagger", priority = 9, aim = "shot", width = 125,
        vertical = { eye = 100, body = 90, radius = 30, ground = 6, aim_bias = 0.6 },
        range = 3000, los = true, timing = { travel = 4800, base = 0.05 },
        signals = {
            { kind = "state", state = "MODIFIER_STATE_IN_ABILITY_ALLOW_ZOOM" },
            { kind = "bullet", weapons = { "ability_sleep_dagger" }, timing = { travel = 4800 }, instant = true, fly = { speed = 4800 } },
        },
    },
    holiday_lasso = {
        recheck_dir = true,
        hero = "holiday", slot = 4, name = "Spirit Lasso", aim = "release", width = 150, range = 885, damage_radius = 885, los = true,
        vertical = { eye = 90, body = 108, radius = 30, ground = 1, reach = 32 },
        timing = { travel = 4700, base = 0.45 },
        cast_check = { state = "MODIFIER_STATE_IN_ABILITY_ALLOW_ZOOM" },
        signals = {
            { kind = "particle", id = "particles/abilities/astro/astro_lasso_preview.vpcf" },
            { kind = "bullet", weapons = { "ability_gravity_lasso" }, aim = "shot", timing = { travel = 4700 }, instant = true,
              fly = { speed = 4700 } },
        },
    },
    holiday_powder_keg = {
        hero = "holiday", slot = 1, default = false, name = "Powder Keg", aim = "none", range = 270, los = true,
        timing = { delay = 0 },
        signals = {
            { kind = "projectile", class = "CItemExplosiveBarrel", approach = true, rearm = true },
        },
    },
    infernus_combustion = {
        hero = "infernus", slot = 4, name = "Concussive Combustion", aim = "none", range = 1800, damage_radius = 520, los = true,
        grow = { radius = 472, ability = "ability_fire_bomb", items = { radius = true } },
        timing = { from_duration = { min = 0.5, fallback = 3.25 } },
        signals = {
            { kind = "particle", id = "particles/abilities/inferno/inferno_fire_bomb_charge.vpcf", timing = { delay = 3.25 } },
            { kind = "enemy_modifier", pattern = "ability_fire_bomb/modifier_progressbar" },
            { kind = "self_modifier", pattern = "ability_fire_bomb/modifier_progressbar" },
        },
    },
    infernus_napalm = {
        hero = "infernus", slot = 1, default = false, name = "Napalm", aim = "facing", fov = 40, side_margin = 40, front_only = true, range = 820, los = true,
        vertical = { eye = 80, body = 90, cone = 20 },
        timing = { travel = 3500 },
        signals = {
            { kind = "state", state = "MODIFIER_STATE_IN_ABILITY_ALLOW_ZOOM" },
        },
    },
    item_alchemical_fire = {
        hero = "items", tier = 3, default = false, icon = "panorama/images/items/weapon/alchemical_fire_psd.vtex_c", name = "Alchemical Fire", aim = "none", range = 394, damage_radius = 394, flat = true, los = true,
        timing = { delay = 0 },
        signals = {
            { kind = "bullet", weapons = { "upgrade_thermal_detonator" }, ballistic = { speed = 1600, gravity = 820 } },
            { kind = "state", state = "MODIFIER_STATE_BUSY_WITH_ACTION", with_particle = "particles/items/alchemical_fire_preview.vpcf",
              range = 320, instant = true, target_pick = { cone = 33, tie = 4 } },
        },
    },
    item_arctic_blast = {
        hero = "items", tier = 4, icon = "panorama/images/items/spirit/arctic_blast_psd.vtex_c", name = "Arctic Blast", aim = "none", range = 660, damage_radius = 660, min_range = 200, flat = true,
        max_dz = 276, los = true, offset = -0.12,
        grow = { radius = 630, factor = true },
        timing = { travel = 918 },
        signals = {
            { kind = "enemy_modifier", pattern = "upgrade_arctic_blast/modifier_item_arctic_blast_aoe", exact = true },
        },
    },
    item_capacitor = {
        hero = "items", tier = 4, icon = "panorama/images/items/weapon/capacitor_psd.vtex_c", name = "Capacitor", aim = "shot", width = 100, range = 2000, los = true,
        vertical = { eye = 80, body = 90, radius = 30, ground = 1.5, reach = 25 },
        timing = { travel = 4200, base = 0 },
        signals = {
            { kind = "bullet", weapons = { "upgrade_capacitor" }, instant = true },
            { kind = "state", state = "MODIFIER_STATE_IN_ABILITY_ALLOW_ZOOM", item_ready = "upgrade_capacitor",
              range = 630, timing = { travel = 4200, base = 0.18 } },
        },
    },
    item_cold_front = {
        hero = "items", tier = 2, default = false, icon = "panorama/images/items/spirit/cold_front_psd.vtex_c", name = "Cold Front", aim = "none", range = 424, damage_radius = 424, min_range = 160, flat = true,
        max_dz = 276, los = true, offset = -0.21,
        grow = { radius = 394, factor = true },
        timing = { travel = 525 },
        signals = {
            { kind = "enemy_modifier", pattern = "upgrade_cold_front/modifier_item_cold_front_aoe", exact = true },
        },
    },
    item_cursed_relic = {
        hero = "items", tier = 4, icon = "panorama/images/items/spirit/curse_psd.vtex_c", name = "Cursed Relic", aim = "none", range = 2000, los = false,
        timing = { delay = 0 },
        signals = {
            { kind = "projectile", class = "C_CitadelTrackedProjectile", item = "upgrade_glitch", homing = { arrive = 0.40 }, alive = true, instant = true },
            { kind = "state", state = "MODIFIER_STATE_BUSY_WITH_ACTION", with_particle = "particles/upgrades/upgrade_glitch_projectile_preview.vpcf",
              range = 320, instant = true, target_pick = { cone = 33, tie = 4 } },
        },
    },
    item_decay = {
        hero = "items", tier = 3, default = false, icon = "panorama/images/items/spirit/decay_psd.vtex_c", name = "Decay", aim = "none", range = 2000, los = false,
        timing = { delay = 0 },
        signals = {
            { kind = "projectile", class = "C_CitadelTrackedProjectile", item = "upgrade_rupture", homing = { arrive = 0.40 }, alive = true, instant = true },
            { kind = "state", state = "MODIFIER_STATE_BUSY_WITH_ACTION", with_particle = "particles/upgrades/rupture_projectile_preview.vpcf",
              range = 160, instant = true, target_pick = { cone = 40, tie = 4 } },
        },
    },
    item_disarming_hex = {
        hero = "items", tier = 3, icon = "panorama/images/items/spirit/disarming_hex_psd.vtex_c", name = "Disarming Hex", aim = "none", range = 2000, los = false,
        timing = { delay = 0 },
        signals = {
            { kind = "projectile", class = "C_CitadelTrackedProjectile", item = "upgrade_greater_withering_whip", homing = { arrive = 0.40 }, alive = true, instant = true },
            { kind = "state", state = "MODIFIER_STATE_BUSY_WITH_ACTION", with_particle = "particles/upgrades/disarming_hex_preview.vpcf",
              range = 312, instant = true, target_pick = { cone = 33, tie = 4 } },
        },
    },
    item_focus_lens = {
        hero = "items", tier = 4, icon = "panorama/images/items/spirit/focus_lens_psd.vtex_c", name = "Focus Lens", aim = "none", range = 2000, los = false,
        timing = { delay = 0 },
        signals = {
            { kind = "projectile", class = "C_CitadelTrackedProjectile", item = "upgrade_focus_lens", homing = { arrive = 0.40 }, alive = true, instant = true },
            { kind = "state", state = "MODIFIER_STATE_BUSY_WITH_ACTION", with_particle = "particles/upgrades/focus_lens_projectile_preview.vpcf",
              range = 500, instant = true, target_pick = { cone = 33, tie = 4 } },
        },
    },
    item_knockdown = {
        hero = "items", tier = 3, icon = "panorama/images/items/spirit/knockdown_psd.vtex_c", name = "Knockdown", aim = "none", range = 2000, los = false, offset = -0.25,
        timing = { from_duration = { min = 0.5, fallback = 2.0 } },
        signals = {
            { kind = "self_modifier", pattern = "upgrade_target_stun/modifier_citadel_delayed_stun", exact = true },
        },
    },
    item_phantom_strike = {
        hero = "items", tier = 4, icon = "panorama/images/items/vitality/phantom_strike_psd.vtex_c", name = "Phantom Strike", aim = "none", range = 150, los = false, offset = -0.10,
        timing = { delay = 0.36 },
        signals = {
            { kind = "particle", id = "particles/upgrades/phantom_strike_cast.vpcf", positioned = true, cp = 3 },
        },
    },
    item_rusted_barrel = {
        hero = "items", tier = 1, default = false, icon = "panorama/images/items/spirit/rusted_barrel_psd.vtex_c", name = "Rusted Barrel", aim = "none", range = 2000, los = false,
        timing = { delay = 0 },
        signals = {
            { kind = "projectile", class = "C_CitadelTrackedProjectile", item = "upgrade_withering_whip", homing = { arrive = 0.40 }, alive = true, instant = true },
            { kind = "state", state = "MODIFIER_STATE_BUSY_WITH_ACTION", with_particle = "particles/upgrades/rusted_magazine_preview.vpcf",
              range = 312, instant = true, target_pick = { cone = 33, tie = 4 } },
        },
    },
    item_silence_wave = {
        hero = "items", tier = 3, icon = "panorama/images/items/spirit/silence_glyph_psd.vtex_c", name = "Silence Wave", aim = "none", width = 240, range = 2000, los = true,
        vertical = { eye = 90, above = 260, below = 30 },
        timing = { delay = 0 },
        signals = {
            { kind = "projectile", class = "C_CitadelProjectile", item = "upgrade_targeted_silence",
              pass = { radius = 125, grow = 0.075, arrive = 0.40, flat = true, above = 260, below = 30 }, instant = true },
            { kind = "state", state = "MODIFIER_STATE_IN_ABILITY_ALLOW_ZOOM", item_ready = "upgrade_targeted_silence",
              range = 550, aim = "shot", timing = { travel = 2200, base = 0 } },
        },
    },
    item_slowing_hex = {
        hero = "items", tier = 2, icon = "panorama/images/items/spirit/slowing_hex_psd.vtex_c", name = "Slowing Hex", aim = "none", range = 2000, los = false,
        timing = { delay = 0 },
        signals = {
            { kind = "projectile", class = "C_CitadelTrackedProjectile", item = "upgrade_containment", homing = { arrive = 0.40 }, alive = true, instant = true },
            { kind = "state", state = "MODIFIER_STATE_BUSY_WITH_ACTION", with_particle = "particles/upgrades/upgrade_containment_projectile_preview.vpcf",
              range = 630, instant = true, target_pick = { cone = 33, tie = 4 } },
        },
    },
    item_spirit_sap = {
        hero = "items", tier = 2, default = false, icon = "panorama/images/items/spirit/spirit_sap_psd.vtex_c", name = "Spirit Sap", aim = "none", range = 2000, los = false,
        timing = { delay = 0 },
        signals = {
            { kind = "projectile", class = "C_CitadelTrackedProjectile", item = "upgrade_spirit_sap", homing = { arrive = 0.40 }, alive = true, instant = true },
            { kind = "state", state = "MODIFIER_STATE_BUSY_WITH_ACTION", with_particle = "particles/upgrades/spirit_sap_preview.vpcf",
              range = 500, instant = true, target_pick = { cone = 33, tie = 4 } },
        },
    },
    item_vortex_web = {
        hero = "items", tier = 4, icon = "panorama/images/items/spirit/vortex_web_psd.vtex_c", name = "Vortex Web", aim = "none", range = 509, damage_radius = 509, los = true,
        grow = { radius = 509, factor = true },
        timing = { delay = 0 },
        signals = {
            { kind = "projectile", class = "C_CitadelProjectile", item = "upgrade_aoe_root", arc = { gravity = 780, initial = true, los_point = 16 } },
            { kind = "state", state = "MODIFIER_STATE_BUSY_WITH_ACTION", with_particle = "particles/upgrades/aoe_root_preview.vpcf",
              range = 470, instant = true, target_pick = { cone = 33, tie = 4 } },
        },
    },
    item_warp_stone = {
        hero = "items", tier = 3, icon = "panorama/images/items/vitality/warp_stone_psd.vtex_c", name = "Warp Stone", aim = "none", range = 236, los = true,
        timing = { delay = 0 },
        signals = {
            { kind = "sound", name = "Mods.Weapon.Warp.Stone.Cast", after_move = { wait = 0.04 }, instant = true },
        },
    },
    ivy_air_drop = {
        hero = "ivy", slot = 4, name = "Air Drop", aim = "none", range = 820, damage_radius = 820, flat = true, los = true,
        timing = { delay = 0 },
        signals = {
            { kind = "bullet", weapons = { "citadel_ability_tengu_airlift" }, ballistic = { speed = 1030, gravity = 1250 } },
        },
    },
    ivy_stone_form = {
        hero = "ivy", slot = 3, name = "Stone Form", aim = "none", range = 2000, los = false,
        timing = { track = { window = 2.00, trigger = 260, not_before = 0.55, predict_at = 1.27,
                             fall = { lead = 0.35, min_drop = 60, min_vz = 50 } } },
        signals = {
            { kind = "particle", id = "particles/abilities/tengu/tengu_stone_form_model.vpcf" },
        },
    },
    ivy_thorns = {
        hero = "ivy", slot = 1, default = false, name = "Entangling Thorns", aim = "none", range = 250, damage_radius = 250, flat = true, los = false,
        grow = { radius = 236, ability = "citadel_ability_tengu_urn", radius_cp = { ["particles/abilities/tengu/tengu_grenade_explode.vpcf"] = 1 }, items = { radius = true } },
        timing = { delay = 0 },
        signals = {
            { kind = "bullet", weapons = { "citadel_ability_tengu_urn" }, ballistic = { speed = 1805, gravity = 1215 } },
        },
    },
    kelvin_grenade = {
        hero = "kelvin", slot = 1, default = false, name = "Frost Grenade", priority = 5, aim = "none", range = 290, damage_radius = 290, flat = true, los = true,
        grow = { radius = 256, ability = "ability_ice_grenade", radius_cp = { ["particles/abilities/kelvin/kelvin_ice_grenade_explode_v2.vpcf"] = 1 }, items = { radius = true } },
        timing = { delay = 0 },
        signals = {
            { kind = "bullet", weapons = { "ability_ice_grenade" }, ballistic = { speed = 1610, gravity = 820 } },
        },
    },
    lash_death_slam = {
        hero = "lash", slot = 4, name = "Death Slam", aim = "none", range = 900, los = false,
        grow = { range = 787, ability = "citadel_ability_lash_ultimate", range_prop = "AbilityCastRange", items = { range = true } },
        timing = { from_state = { state = "MODIFIER_STATE_APPLY_VERTICAL_DRAG", at = 1.45, fallback = 1.14 } },
        cast_check = { state = "MODIFIER_STATE_APPLY_VERTICAL_DRAG" },
        signals = {
            { kind = "self_modifier", pattern = "citadel_ability_lash_ultimate/lockon", require_caster = true },
        },
    },
    lash_flog = {
        hero = "lash", slot = 3, default = false, name = "Flog", aim = "facing", fov = 40, side_margin = 55, side_shift = 40, back_margin = 0, range = 820, los = true,
        vertical = { eye = 80, body = 90, cone = 20 },
        los_near = 40,
        grow = { angle = 40, ability = "ability_lash_flog", angle_prop = "TargetingConeAngle" },
        timing = { delay = 0 },
        signals = {
            { kind = "state", state = "MODIFIER_STATE_IN_ABILITY_ALLOW_ZOOM" },
        },
    },
    lash_ground_strike = {
        hero = "lash", slot = 1, name = "Ground Strike", aim = "facing", fov = 130, side_margin = 60, body_contact = 150,
        range = 470, los = false,
        timing = { land = { arrive = 0.5, window = 1.5 } },
        signals = {
            { kind = "particle", id = "particles/abilities/lash/lash_ground_strike_preview_cone_projection_v2.vpcf",
              positioned = true, cp = 3, cp_yaw = true, instant = true, range = 3000 },
        },
    },
    mcginnis_wall = {
        hero = "mcginnis", slot = 3, default = false, name = "Spectral Wall", aim = "none", los = false, timing = { delay = 0 },
        signals = {
            { kind = "ability_cast", ability = "citadel_ability_fissure_wall", range = 2700, instant = true,
              timing = { sweep = { speed = 1100, start = -30, max = 2000, depth = 200, half_length = 600, lead = 0.1,
                                   stop_particle = "particles/abilities/engineer/engineer_wall.vpcf" } } },
            { kind = "self_modifier", pattern = "citadel_ability_fissure_wall/slow", require_caster = true },
        },
    },
    mina_rake = {
        hero = "mina", slot = 1, name = "Rake", aim = "facing", fov = 60, side_margin = 40, back_margin = 0, range = 430, los_near = 40,
        vertical = { eye = 80, body = 90, cone = 30 },
        timing = { delay = 0 },
        signals = {
            { kind = "state", state = "MODIFIER_STATE_IN_ABILITY_ALLOW_ZOOM", instant = true },
        },
    },
    mirage_djinn_mark = {
        hero = "mirage", slot = 3, default = false, name = "Djinn's Mark", aim = "none",
        timing = { expire = { before = 0.35 } },
        signals = {
            { kind = "self_modifier", pattern = "mirage_sand_phantom/modifier_mirage_sand_phantom_proc/modifier_mirage_sand_phantom_passive_victim",
              exact = true, require_caster = true },
        },
    },
    mirage_scarabs = {
        recheck_dir = true,
        hero = "mirage", slot = 1, default = false, name = "Fire Scarabs", aim = "shot", width = 175, range = 3000,
        vertical = { eye = 90, body = 67, radius = 65, ground = 1.5, reach = 50 },
        timing = { travel = 4000, base = 0.05 },
        signals = {
            { kind = "state", state = "MODIFIER_STATE_IN_ABILITY_ALLOW_ZOOM" },
            { kind = "bullet", weapons = { "mirage_fire_beetles" }, instant = true, timing = { travel = 4000 }, fly = { speed = 4000 } },
        },
    },
    mirage_tornado = {
        hero = "mirage", slot = 2, name = "Dust Devil", aim = "facing", width = 440, range = 900,
        recheck_dir = true,
        body_dz = 250,
        timing = { travel = 950, base = -0.12 },
        signals = {
            { kind = "enemy_modifier", pattern = "mirage_tornado/modifier_mirage_tornado_aura", exact = true },
            { kind = "state", state = "MODIFIER_STATE_BUSY_WITH_ACTION", aim = "area", area = { forward = 0, radius = 260 },
              range = 300, instant = true, timing = { delay = 0 } },
            { kind = "state", state = "MODIFIER_STATE_CHARGING", aim = "none", range = 1300,
              timing = { track = { window = 0.95, trigger = 220, pass = { radius = 220, arrive = 0.2 } } } },
        },
    },
    mo_krill_burrow = {
        hero = "mo_krill", slot = 2, name = "Burrow", aim = "none", damage_radius = 240, los = false,
        grow = { radius = 197, duration = 5, ability = "ability_burrow", duration_prop = "AbilityChannelTime", delay = true, items = { radius = true } },
        timing = { delay = 4.85 },
        cast_check = { state = "MODIFIER_STATE_DIGGER_BURROW_CHANNEL", modifier = "ability_burrow/modifier_spin" },
        signals = {
            { kind = "state", state = "MODIFIER_STATE_DIGGER_BURROW_CHANNEL", range = 3000 },
            { kind = "enemy_modifier", pattern = "ability_burrow/modifier_spin", exact = true, range = 240,
              timing = { delay = 0 } },
        },
    },
    mo_krill_sand = {
        hero = "mo_krill", slot = 3, name = "Sand Blast", aim = "facing", fov = 40, side_margin = 90, back_margin = 10, range = 1000,
        vertical = { eye = 80, body = 90, cone = 20 },
        grow = { range = 984, ability = "ability_throw_sand", range_prop = "AbilityCastRange", items = { range = true } },
        timing = { delay = 0 },
        signals = {
            { kind = "sound", name = "MoKrill.Sandblast.Cast", instant = true },
        },
    },
    mo_krill_scorn = {
        hero = "mo_krill", slot = 1, default = false, name = "Scorn", aim = "area", area = { forward = 0, radius = 360 }, range = 370, los = false,
        grow = { radius = 354, ability = "ability_intimidate", items = { radius = true } },
        timing = { delay = 0.20 },
        signals = {
            { kind = "sound", name = "MoKrill.Scorn.Cast" },
        },
    },
    paige_bookwyrm = {
        hero = "paige", slot = 1, default = false, name = "Bookwyrm", aim = "none", range = 180, damage_radius = 220, flat = true, los = true,
        grow = { radius = 157, ability = "ability_bookworm_dragonfire", length = 787, length_prop = "DragonTravelRange",
                 radius_cp = { ["particles/abilities/bookworm/bookworm_dragonfire_spawn.vpcf"] = 1 } },
        timing = { delay = 0 },
        signals = {
            { kind = "bullet", weapons = { "ability_bookworm_dragonfire" },
              ballistic = { speed = 1010, gravity = 820, trail = { start = 0.30, speed = 560, length = 900 } } },
        },
    },
    paige_charge = {
        hero = "paige", slot = 4, name = "Rallying Charge", ultimate = true, aim = "facing", width = 485, line_back = 50,
        range = 3000, los = false, max_dz = 280,
        timing = { travel = 2100, base = 0.55 },
        signals = {
            { kind = "particle", id = "particles/abilities/bookworm/bookworm_ultimate_channel_cast.vpcf", aim = "none",
              strip_zone = { start = 0.62, speed = 1900, length = 3000,
                             fix = "particles/abilities/bookworm/bookworm_ultimate_cast.vpcf" } },
        },
    },
    paige_read = {
        hero = "paige", slot = 3, name = "Captivating Read", aim = "none", range = 320, damage_radius = 320, flat = true,
        floor_check = true, max_dz = 315, los = true, offset = 0.2,
        grow = { radius = 295, ability = "ability_bookworm_aoemagic", radius_cp = { ["particles/abilities/bookworm/bookworm_aoe.vpcf"] = 2 } },
        timing = { delay = 0 },
        signals = {
            { kind = "particle", id = "particles/abilities/bookworm/bookworm_aoe.vpcf", positioned = true, cp = 1, zone_hit = 1.29 },
        },
    },
    paradox_carbine = {
        hero = "paradox", slot = 3, name = "Kinetic Carbine", aim = "facing", width = 120, range = 3000, los = true, los_near = 40,
        offset = 0.34,
        vertical = { eye = 90, body = 95, radius = 20 },
        timing = { track = { window = 6.5, trigger = 3000 } },
        signals = {
            { kind = "enemy_modifier", pattern = "modifier_chrono_kinetic_carbine" },
            { kind = "sound", name = "Chrono.KineticCarbine.Cast", cancels = true },
        },
    },
    paradox_pulse_grenade = {
        hero = "paradox", slot = 1, default = false, name = "Pulse Grenade", aim = "none", range = 240, damage_radius = 240, los = true,
        timing = { delay = 0 },
        signals = {
            { kind = "bullet", weapons = { "citadel_ability_chrono_pulse_grenade" }, ballistic = { speed = 1590, gravity = 800 } },
        },
    },
    paradox_swap = {
        recheck_dir = true,
        hero = "paradox", slot = 4, name = "Paradoxical Swap", aim = "facing", width = 130, range = 1025,
        vertical = { eye = 90, body = 125, radius = 19, ground = 1, reach = 32, below_extra = 20 },
        grow = { range = 984, ability = "citadel_ability_chrono_swap", range_prop = "AbilityCastRange", items = { range = true } },
        timing = { travel = 4500, base = 0.05 },
        signals = {
            { kind = "state", state = "MODIFIER_STATE_IN_ABILITY_ALLOW_ZOOM",
              not_after = { particle = "particles/abilities/chrono/chrono_time_wall_charge.vpcf", within = 0.3 } },
            { kind = "bullet", weapons = { "citadel_ability_chrono_swap" }, aim = "shot", instant = true, timing = { travel = 4500 },
              fly = { speed = 4500 } },
        },
    },
    paradox_time_wall = {
        hero = "paradox", slot = 2, default = false, name = "Time Wall", aim = "none", range = 200, flat = true, los = false,
        grow = { radius = 315, ability = "citadel_ability_chrono_time_wall", radius_prop = "TimeWallWidth", no_width = true, items = { radius = true } },
        timing = { delay = 0.20 },
        custom = function(det, ctx)
            local o, m = det.origin, ctx.me.origin
            if not o or not m then return true end
            local dz = m.z - (o.z - 111)
            if dz < -60 or dz > 200 then return false, string.format("height %.0f from the wall base", dz) end
            local yaw = det.caster and ctx.yaw(det.caster)
            if not yaw then return true end
            local r = math.rad(yaw)
            local fx, fy = math.cos(r), math.sin(r)
            local dx, dy = m.x - o.x, m.y - o.y
            local depth, side = math.abs(dx * fx + dy * fy), math.abs(dx * fy - dy * fx)
            local lim = 185 + (ctx.grow_r and ctx.grow_r(det.ability) or 0) / 2
            if side > lim then return false, string.format("beside the wall (%.0f along it > %.0f)", side, lim) end
            if depth > 50 then return false, string.format("not touching the wall (%.0f from it > 50)", depth) end
            return true
        end,
        signals = {
            { kind = "particle", id = "particles/abilities/chrono/chrono_time_wall_charge.vpcf", positioned = true, cp = 0 },
        },
    },
    pocket_affliction = {
        hero = "pocket", slot = 4, name = "Affliction", aim = "none", range = 1000, los = true, offset = 0.475,
        grow = { radius = 354, ability = "synth_affliction",
                 radius_cp = { ["particles/abilities/pocket/pocket_affliction_cast.vpcf"] = 2 }, items = { radius = true } },
        timing = { track = { window = 0.58, trigger = 400, predict_at = 0.60 } },
        signals = {
            { kind = "particle", id = "particles/abilities/pocket/pocket_affliction_cast.vpcf" },
        },
    },
    pocket_barrage = {
        hero = "pocket", slot = 1, default = false, name = "Barrage", aim = "none", width = 400, range = 200, los = true, lockout = 2.3,
        recheck_dir = true,
        grow = { radius = 177, ability = "synth_barrage",
                 radius_cp = { ["particles/abilities/pocket/pocket_barrage_explosion.vpcf"] = 1 }, items = { radius = true } },
        timing = { delay = 0 },
        signals = {
            { kind = "sound", name = "Pocket.Barrage.Start", aim = "facing", range = 650, timing = { travel = 2400, base = 0.31 } },
            { kind = "bullet", weapons = { "synth_barrage" }, ballistic = { speed = 2400, gravity = 0 } },
        },
    },
    pocket_flying_cloak = {
        hero = "pocket", slot = 2, default = false, name = "Flying Cloak", aim = "none", range = 2500, los = true,
        timing = { delay = 0 },
        signals = {
            { kind = "projectile", class = "C_TrackedProjectile_Synth_PlasmaFlux", pass = { radius = 210, arrive = 0.45 } },
            { kind = "sound", name = "Pocket.Cloak.Cast", aim = "area", area = { forward = 70, radius = 205 }, range = 330, instant = true },
        },
    },
    pocket_satchel = {
        hero = "pocket", slot = 3, default = false, name = "Enchanter's Satchel", aim = "none", range = 1500, los = true,
        grow = { radius = 472, duration = 1.5, ability = "synth_pulse", duration_prop = "AbilityChannelTime",
                 radius_cp = { ["particles/abilities/pocket/pocket_satchel.vpcf"] = 2 },
                 duration_modifier = "synth_pulse/modifier_synth_pulse_escape", items = { radius = true } },
        timing = { track = { window = 1.51, trigger = 500, not_before = 0.78 } },
        cast_check = { state = "MODIFIER_STATE_INVULNERABLE" },
        signals = {
            { kind = "particle", id = "particles/abilities/pocket/pocket_satchel.vpcf" },
        },
    },
    rem_naptime = {
        hero = "rem", slot = 4, name = "Naptime", ultimate = true, aim = "none", los = false, offset = 0.215,
        timing = { after_particle = { particle = "particles/abilities/familiar/familiar_naptime_cone_indicator.vpcf", at = 1.66 } },
        signals = {
            { kind = "self_modifier", pattern = "ability_familiar_ability01/staring", exact = true, require_caster = true, while_active = true },
        },
    },
    rem_pillow = {
        hero = "rem", slot = 1, default = false, name = "Pillow Toss", aim = "none", width = 420, range = 215, los = true,
        grow = { radius = 197, ability = "ability_familiar_ability02",
                 radius_cp = { ["particles/abilities/familiar/familiar_pillow_explode.vpcf"] = 1 }, items = { radius = true } },
        timing = { delay = 0 },
        signals = {
            { kind = "projectile", class = "C_CitadelProjectile", particles = { "familiar_pillow_projectile" }, arc = { gravity = 400 } },
            { kind = "sound", name = "Familiar.Pillow.Cast", aim = "facing", range = 350, timing = { delay = 0.20 } },
        },
    },
    seven_static = {
        hero = "seven", slot = 2, name = "Static Charge", aim = "none", range = 1500, damage_radius = 230, los = true,
        grow = { radius = 197, ability = "citadel_ability_static_charge", radius_prop = "ShockRadius", items = { radius = true } },
        timing = { from_duration = { min = 0.5, fallback = 3.5 } },
        signals = {
            { kind = "self_modifier", pattern = "citadel_ability_static_charge/modifier_citadel_staticcharge", exact = true, require_caster = true },
            { kind = "target_modifier", pattern = "citadel_ability_static_charge/modifier_citadel_staticcharge", exact = true },
        },
    },
    shiv_dagger = {
        recheck_dir = true,
        hero = "shiv", slot = 1, default = false, name = "Serrated Knives", aim = "shot", width = 110, range = 3000, min_range = 430, los = true,
        vertical = { eye = 90, body = 120, radius = 3, ground = 5, reach = 23 },
        timing = { travel = 5000 },
        signals = {
            { kind = "sound", name = "Shiv.Dagger.Cast", aim = "facing", instant = true },
            { kind = "bullet", weapons = { "citadel_ability_shiv_dagger" }, instant = true, fly = { speed = 5000 } },
        },
    },
    shiv_kill = {
        hero = "shiv", slot = 4, name = "Killing Blow", ultimate = true, aim = "facing", width = 320, range = 900, los = true,
        vertical = { eye = 50, body = 300, radius = 150, floor = 60 },
        grow = { range = 472, ability = "citadel_ability_shiv_killing_blow", range_prop = "AbilityCastRange", items = { range = true } },
        timing = { delay = 0 },
        signals = {
            { kind = "sound", name = "Shiv.Flash.Leap", instant = true },
            { kind = "enemy_modifier", pattern = "citadel_ability_shiv_killing_blow/modifier_citadel_shiv_killingblow_leap", exact = true },
        },
    },
    shiv_slice = {
        hero = "shiv", slot = 2, default = false, name = "Slice and Dice", aim = "release", width = 260, line_back = 40, range = 690, los = true,
        vertical = { eye = 50, body = 90, radius = 80, floor = 60 },
        grow = { range = 472, ability = "citadel_ability_shiv_dash", range_prop = "DashRange", items = { range = true } },
        timing = { travel = 1900, base = 0.18 },
        signals = {
            { kind = "anim", name = "ability_dash_start" },
        },
    },
    silver_bola = {
        recheck_dir = true,
        hero = "silver", form = "Human", slot = 3, name = "Entangling Bola", aim = "shot", width = 200, range = 3000, los = true,
        vertical = { eye = 90, body = 115, radius = 35, ground = 1, reach = 38 },
        timing = { travel = 3500 },
        signals = {
            { kind = "sound", name = "Werewolf.Netshot.Cast.Delay", aim = "release", timing = { travel = 3500, base = 0.20 } },
            { kind = "bullet", weapons = { "ability_werewolf_netshot" }, instant = true, fly = { speed = 3500 } },
        },
    },
    silver_boot_kick = {
        hero = "silver", form = "Human", slot = 2, name = "Boot Kick", aim = "facing", width = 215, range = 800, los = true,
        vertical = { eye = 50, body = 150, radius = 80, floor = 60 }, log_aim = true,
        timing = { track = { window = 0.65, trigger = 450,
                             reach = { contact = 220, ends = 0.62, speed = 1100, windup = 0.26 } } },
        signals = {
            { kind = "sound", name = "Werewolf.Boot.Kick.Cast" },
            { kind = "enemy_modifier", pattern = "ability_werewolf_kickflip/leaping", exact = true,
              timing = { track = { window = 0.38, trigger = 450, reach = { contact = 220, ends = 0.36, speed = 1100 } } } },
        },
    },
    silver_wolf_leap = {
        hero = "silver", form = "Wolf", slot = 2, default = false, name = "Mauling Leap", aim = "release", width = 280, range = 1000, los = true,
        vertical = { eye = 50, body = 200, radius = 90, floor = 60 }, log_aim = true,
        timing = { track = { window = 0.95, trigger = 780,
                             reach = { contact = 150, ends = 0.92, speed = 1100, windup = 0.36, timed = true, early = 0.15 } } },
        signals = {
            { kind = "sound", name = "Werewolf.Mauling.Leap.Cast" },
            { kind = "enemy_modifier", pattern = "ability_werewolf_maulingleap/leaping", exact = true,
              timing = { track = { window = 0.58, trigger = 780,
                                   reach = { contact = 150, ends = 0.56, speed = 1100, timed = true, early = 0.15 } } } },
        },
    },
    silver_wolf_tail = {
        hero = "silver", form = "Wolf", slot = 3, default = false, name = "Tail Whack", aim = "none", range = 430, los = true, los_near = 40,
        timing = { delay = 0 },
        signals = {
            { kind = "sound", name = "Werewolf.Tail.Whack.Cast", instant = true },
            { kind = "anim", name = "ability_tail_whack", instant = true },
        },
    },
    silver_wolf_throat = {
        hero = "silver", form = "Wolf", slot = 1, default = false, name = "Go for the Throat", aim = "facing", fov = 40, side_margin = 85,
        back_margin = 0, range = 320, los_near = 40,
        vertical = { eye = 80, body = 90, cone = 20 },
        timing = { delay = 0 },
        signals = {
            { kind = "sound", name = "Werewolf.Bite.Cast", instant = true },
        },
    },
    sinclair_bolt = {
        hero = "sinclair", slot = 1, name = "Vexing Bolt", aim = "none", range = 160, los = true, los_near = 40,
        timing = { delay = 0 },
        signals = {
            { kind = "projectile", class = "CCitadel_Projectile_MagicBolt", pass = { radius = 150, arrive = 0.3 }, range = 3000 },
            { kind = "particle", id = "particles/abilities/magician/magician_bolt_redirect.vpcf", positioned = true,
              line = { from = 0, to = 1, speed = 1580 }, range = 3000 },
        },
    },
    sinclair_hex = {
        hero = "sinclair", slot = 3, name = "Rabbit Hex", aim = "none", range = 256, damage_radius = 256, flat = true, floor_check = true,
        max_dz = 240,
        los = true, los_near = 40, offset = 0.2,
        grow = { radius = 236, ability = "ability_magician_animalhexarea",
                 radius_cp = { ["particles/abilities/magician/magician_hex_area_warning.vpcf"] = 2 }, items = { radius = true } },
        timing = { delay = 0 },
        signals = {
            { kind = "particle", id = "particles/abilities/magician/magician_hex_area_warning.vpcf", positioned = true, cp = 1,
              zone_hit = 0.90, range = 3000 },
        },
    },
    sinclair_ult = {
        hero = "sinclair", slot = 4, name = "Audience Participation", ultimate = true, aim = "none",
        copies_ult = { modifier = "ability_magician_copyult/copyult_informtargetultcopied", window = 15 },
        timing = { delay = 0 },
        signals = {},
    },
    venator_grenade = {
        hero = "venator", slot = 1, default = false, name = "Consecrating Grenade", aim = "none", range = 200, width = 160, los = true, los_near = 40,
        vertical = { above = 115, below = 40, eye = 90 },
        aoe_contact = { radius = 200, body = 60 },
        grow = { radius = 177, ability = "ability_priest_flashbang", no_width = true,
                 radius_cp = { ["particles/abilities/priest/priest_flashbang_explosion.vpcf"] = 1 }, items = { radius = true } },
        timing = { delay = 0 },
        signals = {
            { kind = "sound", name = "Priest.Grenade.Cast", aim = "shot", range = 2000, timing = { travel = 2250, base = -0.12 } },
            { kind = "particle", id = "particles/abilities/priest/priest_flashbang_bounce.vpcf", positioned = true, cp = 0,
              bounce = { speed = 1080, gravity = 550, life = 0.5 }, range = 3000 },
        },
    },
    venator_gutshot = {
        hero = "venator", slot = 2, name = "Gutshot", aim = "facing", fov = 60, side_margin = 59, side_shift = 36, back_margin = 30,
        close_radius = 115, range = 450, log_aim = true,
        los = true, los_near = 40,
        vertical = { eye = 80, body = 90, cone = 30 },
        timing = { delay = 0 },
        signals = {
            { kind = "sound", name = "Priest.Slugshot.Cast.Delay", instant = true },
        },
    },
    venator_ira_domini = {
        hero = "venator", slot = 4, name = "Ira Domini", ultimate = true, aim = "facing", width = 120, range = 3000, los = true,
        los_near = 40,
        offset = 0.34,
        vertical = { eye = 90, body = 95, radius = 20 },
        timing = { track = { window = 6, trigger = 3000, while_state = "MODIFIER_STATE_WEAPONSWAP" } },
        signals = {
            { kind = "state", state = "MODIFIER_STATE_WEAPONSWAP" },
            { kind = "sound", name = "Priest.Witching.Hour.Cycle.Stop" },
            { kind = "sound", name = "Priest.Witching.Hour.Fire", cancels = true },
        },
    },
    victor_pain_battery = {
        hero = "victor", slot = 1, name = "Pain Battery", aim = "facing", fov = 30, side_margin = 0, side_shift = 40, back_margin = 0,
        range = 1200, los = true, los_near = 40, log_aim = true,
        vertical = { eye = 100, body = 90, radius = 22 },
        timing = { delay = 0 },
        signals = {
            { kind = "sound", name = "Frank.Pain.Battery.Cast", instant = true },
        },
    },
    victor_revive = {
        hero = "victor", slot = 4, name = "Shocking Reanimation", ultimate = true, aim = "none", range = 3000, damage_radius = 730,
        flat = true, max_dz = 590,
        timing = { from_duration = { min = 0.5, fallback = 3.0 } },
        signals = {
            { kind = "enemy_modifier", pattern = "ability_frank_revive/reviving", exact = true },
        },
    },
    vindicta_crow = {
        hero = "vindicta", slot = 3, default = false, name = "Crow Familiar", aim = "shot", fov = 22, range = 3000, min_range = 400, los = true,
        vertical = { body = 90, radius = 30 },
        timing = { delay = 0 },
        signals = {
            { kind = "bullet", weapons = { "citadel_ability_hornet_sting" }, instant = true, timing = { travel = 4500 }, fly = { speed = 4500 } },
        },
    },
    vindicta_execute = {
        hero = "vindicta", slot = 4, name = "Assassinate", ultimate = true, aim = "none", range = 6000, los = true, offset = 0.34,
        lockout = 3.2,
        timing = { delay = 0 },
        signals = {
            { kind = "particle", id = "particles/abilities/hornet/hornet_assassinate_laser_sight.vpcf",
              aim_point = { cp = 1, radius = 60, body = 100, ["repeat"] = 3.4 } },
        },
    },
    vindicta_stake = {
        hero = "vindicta", slot = 1, name = "Stake", aim = "none", range = 385, damage_radius = 385, los = true,
        grow = { radius = 354, ability = "citadel_ability_hornet_chain", radius_prop = "CaptureRadius",
                 radius_cp = { ["particles/abilities/hornet/hornet_grenade_explode.vpcf"] = 1 }, items = { radius = true } },
        timing = { delay = 0 },
        signals = {
            { kind = "bullet", weapons = { "citadel_ability_hornet_chain" }, ballistic = { speed = 1610, gravity = 825 } },
            { kind = "state", state = "MODIFIER_STATE_IN_ABILITY_ALLOW_ZOOM", aim = "none", instant = true,
              aim_ballistic = { speed = 1610, gravity = 825, eye = 95 },
              only_after = { particle = "particles/abilities/hornet/hornet_chain_preview.vpcf", within = 3.0 } },
        },
    },
    viscous_goo_ball = {
        hero = "viscous", slot = 4, name = "Goo Ball", ultimate = true, aim = "none", range = 3000, los = true,
        timing = { track = { window = 11.5, trigger = 3000, pass = { radius = 110, arrive = 0.3, above = 130, below = 110 }, rearm = 1.5,
                             while_state = "MODIFIER_STATE_ROLLING_BALL" } },
        signals = {
            { kind = "enemy_modifier", pattern = "viscous_goo_bowling_ball/viscous_rolling_resist", exact = true },
        },
    },
    viscous_puddle = {
        hero = "viscous", slot = 3, name = "Puddle Punch", aim = "none", range = 650, los = false,
        grow = { radius = 157, ability = "viscous_telepunch",
                 radius_cp = { ["particles/abilities/viscous/viscous_puddle_punch_telegraph.vpcf"] = 2 }, items = { radius = true } },
        timing = { delay = 0 },
        signals = {
            { kind = "particle", id = "particles/abilities/viscous/viscous_puddle_punch_telegraph.vpcf", positioned = true,
              cp = 1, zone_hit = 0.67, cylinder = { radius = 157.5, half = 216.5, body_r = 28, body = { 0, 40, 80 },
                                                    radius_prop = "Radius", half_prop = "PunchHalfHeight" } },
        },
    },
    viscous_splatter = {
        hero = "viscous", slot = 1, default = false, name = "Splatter", aim = "none", range = 220, los = true,
        grow = { radius = 197, ability = "viscous_goo_grenade",
                 radius_cp = { ["particles/abilities/viscous/goo_grenade_explode.vpcf"] = 1,
                               ["particles/abilities/viscous/goo_grenade_skip.vpcf"] = 1 }, items = { radius = true } },
        timing = { delay = 0 },
        signals = {
            { kind = "projectile", class = "C_Citadel_Projectile_Viscous_GooGrenade", arc = { gravity = 820 }, rearm = true },
        },
    },
    vyper_bola = {
        hero = "vyper", slot = 4, name = "Petrifying Bola", ultimate = true, aim = "none", range = 490, los = true,
        flat = true, max_dz = 370, floor_check = true,
        grow = { radius = 472, ability = "ability_viper_petrifybola",
                 radius_cp = { ["particles/abilities/viper/viper_petrify_aoe_explode.vpcf"] = 1 } },
        timing = { delay = 0 },
        signals = {
            { kind = "bullet", weapons = { "ability_viper_petrifybola" }, ballistic = { speed = 2100, gravity = 0 }, instant = true },
        },
    },
    vyper_screwjab = {
        recheck_dir = true,
        hero = "vyper", slot = 1, default = false, name = "Screwjab Dagger", aim = "shot", width = 125,
        vertical = { eye = 100, body = 90, radius = 30, ground = 6, aim_bias = 0.6 },
        range = 3000, los = true, timing = { travel = 4600, base = 0.05 },
        signals = {
            { kind = "state", state = "MODIFIER_STATE_IN_ABILITY_ALLOW_ZOOM" },
            { kind = "bullet", weapons = { "ability_viper_debuffdagger" }, timing = { travel = 4600 }, instant = true, fly = { speed = 4600 } },
        },
    },
    vyper_venom = {
        hero = "vyper", slot = 2, name = "Lethal Venom", aim = "none", los = false,
        timing = { from_duration = { min = 0.5, fallback = 3.0 } },
        signals = {
            { kind = "self_modifier", pattern = "ability_viper_venom/viper_venom_modifier_subclass", exact = true, require_caster = true },
        },
    },
    warden_binding = {
        hero = "warden", slot = 3, name = "Binding Word", aim = "none", range = 787, damage_radius = 787, los = false, offset = 0.2,
        timing = { delay = 0 },
        signals = {
            { kind = "particle", id = "particles/abilities/warden/warden_keep_out_aoe_enemy.vpcf", positioned = true, cp = 0,
              zone_hit = 2.80, range = 80 },
        },
    },
    warden_flask = {
        hero = "warden", slot = 1, default = false, name = "Alchemical Flask", aim = "none", range = 225, los = true,
        grow = { radius = 217, ability = "ability_warden_crowd_control",
                 radius_cp = { ["particles/abilities/warden/warden_flask_grenade.vpcf"] = 1 }, items = { radius = true } },
        timing = { delay = 0 },
        signals = {
            { kind = "projectile", class = "C_CitadelProjectile", arc = { gravity = 800 } },
            { kind = "state", state = "MODIFIER_STATE_IN_ABILITY_ALLOW_ZOOM", aim = "none", instant = true,
              aim_ballistic = { speed = 800, up = 275, gravity = 800, eye = 90, forward = 30, launch = 0.11, timed = true } },
        },
    },
    wraith_cards = {
        hero = "wraith", slot = 1, name = "Card Trick", aim = "none", range = 3000, los = true,
        timing = { delay = 0 },
        signals = {
            { kind = "projectile", class = "C_CitadelTrackedProjectile", pass = { radius = 80, arrive = 0.35 }, rearm = true },
            { kind = "sound", name = "Wraith.CardTrick.Cast", aim = "area", area = { forward = 120, radius = 200 },
              range = 330, instant = true },
        },
    },
    wraith_tk = {
        hero = "wraith", slot = 4, name = "Telekinesis", ultimate = true, aim = "none", range = 1500, los = false,
        timing = { delay = 0.30 },
        signals = {
            { kind = "particle", id = "particles/abilities/wraith/wraith_psychic_lift_cast.vpcf", on_me = true },
        },
    },
    yamato_crimson = {
        hero = "yamato", slot = 3, name = "Crimson Slash", aim = "release", fov = 130, side_margin = 0, back_margin = 0,
        range = 545, los = true, los_near = 40,
        vertical = { eye = 80, body = 90, cone = 65 },
        timing = { delay = 0.30 },
        signals = {
            { kind = "sound", name = "Yamato.CrimsonSlash.Cast" },
        },
    },
    yamato_flying_slash = {
        hero = "yamato", slot = 2, name = "Flying Slash", aim = "none", range = 1700, los = false, offset = -0.25,
        timing = { from_duration = { min = 0.32, fallback = 0.5 } },
        signals = {
            { kind = "self_modifier", pattern = "citadel_ability_flying_strike/homing", exact = true },
            { kind = "self_modifier", pattern = "citadel_ability_flying_strike/target", exact = true,
              timing = { delay = 0.90 } },
        },
    },
    yamato_power_slash = {
        hero = "yamato", slot = 1, name = "Power Slash", aim = "facing", width = 180, range = 1000, los = true,
        vertical = { eye = 80, body = 90, radius = 50 },
        grow = { radius = 866, ability = "citadel_ability_power_slash", radius_prop = "SlashLength", no_width = true, items = { radius = true } },
        timing = { track = { window = 1.5, trigger = 900, not_before = 0.68, while_state = "MODIFIER_STATE_POWER_SLASHING" } },
        signals = {
            { kind = "state", state = "MODIFIER_STATE_POWER_SLASHING" },
        },
    },
}

CFG.EFFECTS = {
    ability_artist_bamboogrove = { "silence", "slow" },
    ability_artist_rollingprojectile = { "slow" },
    ability_artist_tether = { "stun", "root", "displace" },
    ability_baba_bench_run = { "slow" },
    ability_baba_bubbling_brew = { "displace" },
    ability_baba_hexing_brew = { "silence" },
    ability_baba_ultimate_2 = { "slow" },
    ability_bebop_stickybomb2 = { "slow" },
    ability_blood_shards = { "slow" },
    ability_boho_channeltether = { "root", "slow" },
    ability_boho_skipgrenade = { "slow" },
    ability_bookworm_aoemagic = { "root", "slow" },
    ability_bookworm_knightbarrier = { "disarm", "displace" },
    ability_bookworm_knightcharge = { "stun", "displace" },
    ability_bounce_pad = { "stun", "displace" },
    ability_burrow = { "displace" },
    ability_chessmaster_forkpiece = { "root", "displace" },
    ability_chessmaster_queen = { "stun", "slow", "displace" },
    ability_chessmaster_throwbishop = { "slow" },
    ability_crackshot = { "slow" },
    ability_deadpack_chargeblast = { "slow" },
    ability_deadpack_rocketeer = { "stun", "displace" },
    ability_deadpack_ultimate = { "stun" },
    ability_doorman_bomb = { "slow" },
    ability_doorman_hotel = { "stun", "silence", "disarm", "slow" },
    ability_doorman_luggage_cart = { "stun" },
    ability_explosive_barrel = { "displace" },
    ability_familiar_ability01 = { "sleep", "silence", "disarm", "slow" },
    ability_familiar_ability02 = { "slow", "displace" },
    ability_fencer_riposte = { "stun", "slow", "displace" },
    ability_fencer_throwblade = { "disarm", "slow" },
    ability_fencer_ultimate = { "silence", "disarm", "displace" },
    ability_fire_bomb = { "stun" },
    ability_frank_painaura = { "slow" },
    ability_frank_revive = { "stun", "slow" },
    ability_frank_shocktarget2 = { "slow" },
    ability_gravity_lasso = { "displace" },
    ability_guided_arrow = { "stun" },
    ability_health_swap = { "silence", "slow" },
    ability_ice_dome = { "slow" },
    ability_ice_grenade = { "slow" },
    ability_icebeam = { "slow" },
    ability_icepath = { "displace" },
    ability_immobilize_trap = { "silence", "root", "disarm", "slow" },
    ability_incendiary_projectile = { "slow" },
    ability_kali_dust_storm = { "slow" },
    ability_kali_trappers_bolo = { "stun", "root", "slow" },
    ability_lash_flog = { "slow" },
    ability_life_drain = { "silence" },
    ability_magician_bigbolt = { "slow" },
    ability_magician_stage = { "slow" },
    ability_nano_clustergrenade = { "displace" },
    ability_nano_pounce = { "slow" },
    ability_nano_pounce_instant = { "slow" },
    ability_nano_shadow_step = { "silence", "slow" },
    ability_necro_coffin = { "root", "slow" },
    ability_necro_gravestone = { "root", "slow", "displace" },
    ability_necro_haunt = { "slow" },
    ability_necro_hauntingskull = { "slow" },
    ability_necro_wither = { "slow" },
    ability_necro_zombiewall = { "root", "slow" },
    ability_nurse_fear = { "slow", "displace" },
    ability_perched_predator = { "displace" },
    ability_power_jump = { "slow" },
    ability_priest_beartrap = { "root" },
    ability_priest_knockback = { "stun", "displace" },
    ability_priest_silencebomb = { "slow" },
    ability_priest_smokegrenade = { "slow" },
    ability_priest_weaponswap = { "displace" },
    ability_punkgoat_goatflip = { "displace" },
    ability_punkgoat_tether = { "silence", "disarm", "slow", "displace" },
    ability_punkgoat_ult = { "displace" },
    ability_ratking_scrap_grenade = { "slow" },
    ability_ratking_standard_bearer = { "slow", "displace" },
    ability_scrap_blast = { "slow" },
    ability_sleep_dagger = { "sleep", "slow" },
    ability_stacking_damage = { "slow" },
    ability_throw_sand = { "disarm", "slow" },
    ability_trapper_fear = { "slow" },
    ability_trapper_fear1 = { "slow" },
    ability_trapper_poisonjar = { "slow" },
    ability_trapper_spidershield = { "slow" },
    ability_trapper_webwall = { "silence", "slow" },
    ability_ult_combo = { "stun" },
    ability_unicorn_dazzlingorb = { "slow" },
    ability_unicorn_prismaticguard = { "silence" },
    ability_vampirebat_batswarm = { "silence" },
    ability_vampirebat_lovebites = { "slow" },
    ability_viper_debuffdagger = { "slow" },
    ability_viper_hookdagger = { "slow" },
    ability_viper_petrifybola = { "slow" },
    ability_warden_crowd_control = { "slow" },
    ability_warden_lock_down = { "silence", "root" },
    ability_warden_riot_protocol = { "silence", "disarm" },
    ability_werewolf_cripplingslash = { "disarm", "slow", "displace" },
    ability_werewolf_kickflip = { "root", "disarm", "slow" },
    ability_werewolf_netshot = { "root", "slow" },
    ability_werewolf_trackingbomb = { "slow" },
    ability_wrecker_salvage = { "stun" },
    ability_wrecker_teleport = { "slow" },
    ability_wrecker_ultimate = { "stun", "displace" },
    ability_wrecking_ball = { "stun", "displace" },
    cadence_ability_crescendo = { "silence", "disarm" },
    cadence_ability_lullaby = { "sleep" },
    cadence_ability_silencecontraptions = { "slow" },
    citadel_ability_bebop_laser_beam = { "slow" },
    citadel_ability_bull_charge = { "stun", "root", "slow", "displace" },
    citadel_ability_bull_leap = { "stun", "silence", "disarm", "displace" },
    citadel_ability_card_toss = { "slow" },
    citadel_ability_charged_tackle = { "displace" },
    citadel_ability_chrono_kinetic_carbine = { "slow" },
    citadel_ability_chrono_pulse_grenade = { "slow" },
    citadel_ability_chrono_swap = { "displace" },
    citadel_ability_chrono_time_wall = { "slow" },
    citadel_ability_fissure_wall = { "slow", "displace" },
    citadel_ability_flying_strike = { "slow" },
    citadel_ability_hook = { "root", "slow" },
    citadel_ability_hornet_chain = { "disarm", "slow", "displace" },
    citadel_ability_kali_spinning_blade = { "slow" },
    citadel_ability_lash_down_strike = { "slow", "displace" },
    citadel_ability_lash_ultimate = { "stun", "slow", "displace" },
    citadel_ability_lightning_ball = { "slow" },
    citadel_ability_power_slash = { "silence", "disarm", "slow" },
    citadel_ability_psychic_lift = { "stun", "silence", "disarm", "slow", "displace" },
    citadel_ability_rocket_barrage = { "disarm", "slow" },
    citadel_ability_self_vacuum = { "displace" },
    citadel_ability_shiv_dagger = { "slow" },
    citadel_ability_static_charge = { "stun" },
    citadel_ability_static_charge_v2 = { "stun" },
    citadel_ability_stomp = { "slow", "displace" },
    citadel_ability_storm_cloud = { "displace" },
    citadel_ability_tengu_airlift = { "silence", "slow" },
    citadel_ability_tengu_stone_form = { "stun", "displace" },
    citadel_ability_tengu_urn = { "root", "slow" },
    citadel_ability_tier2boss_aoe_wave = { "silence", "disarm", "slow" },
    citadel_ability_tier3boss_aoe_wave = { "silence", "disarm", "slow" },
    citadel_ability_tier3boss_drop_bombs = { "silence", "disarm", "slow" },
    citadel_ability_uppercut = { "displace" },
    citadel_ability_vandal_overflow = { "stun", "displace" },
    citadel_ability_vandal_surge = { "stun", "displace" },
    citadel_ability_wrecker_bouldergrenade = { "stun", "displace" },
    citadel_ability_wrecker_garbage_suck = { "slow", "displace" },
    drifter_blood_blast = { "silence" },
    fathom_breach = { "displace" },
    fathom_lurkers_ambush = { "slow" },
    gunslinger_knockbackblast = { "stun", "slow" },
    gunslinger_rocket_launcher = { "displace" },
    gunslinger_sleep_bomb = { "sleep" },
    mirage_sand_phantom = { "stun", "slow" },
    mirage_tornado = { "slow", "displace" },
    operative_blindside = { "slow" },
    operative_revelation = { "slow" },
    rutger_force_field = { "silence", "slow", "displace" },
    rutger_pulse = { "slow" },
    rutger_rocket = { "displace" },
    super_neutral_charge = { "stun" },
    synth_barrage = { "slow" },
    synth_pulse = { "slow" },
    thumper_ability_2 = { "slow" },
    thumper_ability_4 = { "displace" },
    trooper_boss_grenade = { "stun" },
    upgrade_aoe_root = { "slow" },
    upgrade_aoe_silence = { "silence" },
    upgrade_arctic_blast = { "slow" },
    upgrade_boxing_glove = { "slow" },
    upgrade_capacitor = { "slow" },
    upgrade_close_quarter_combat = { "slow" },
    upgrade_cold_front = { "slow" },
    upgrade_colossus = { "slow" },
    upgrade_containment = { "slow" },
    upgrade_crushing_fists = { "stun" },
    upgrade_eldritch_shot = { "slow" },
    upgrade_focus_lens = { "silence" },
    upgrade_full_spectrum = { "slow" },
    upgrade_glass_cannon = { "slow" },
    upgrade_glitch = { "silence", "disarm" },
    upgrade_greater_withering_whip = { "disarm" },
    upgrade_haunting_scream = { "silence", "disarm" },
    upgrade_imbued_ability = { "slow" },
    upgrade_long_range_slowing_tech = { "slow" },
    upgrade_magic_slow = { "slow" },
    upgrade_mod_disruptor = { "silence" },
    upgrade_mystic_reverb = { "slow" },
    upgrade_mystical_piano = { "stun" },
    upgrade_phantom_strike = { "disarm", "slow", "displace" },
    upgrade_prism_blast = { "displace" },
    upgrade_proc_silence = { "silence" },
    upgrade_quarantine = { "silence", "disarm" },
    upgrade_rocket_booster = { "slow", "displace" },
    upgrade_self_bubble = { "displace" },
    upgrade_slowing_bullets = { "slow" },
    upgrade_slowing_tech = { "slow" },
    upgrade_stasis_bomb = { "stun", "displace" },
    upgrade_target_stun = { "stun" },
    upgrade_targeted_silence = { "silence" },
    upgrade_ultimate_burst = { "stun", "slow" },
    upgrade_unstable_concoction = { "stun" },
    upgrade_weighted_shots = { "slow" },
    viscous_goo_bowling_ball = { "stun", "displace" },
    viscous_goo_grenade = { "slow" },
    viscous_restorative_goo = { "displace" },
    viscous_telepunch = { "slow", "displace" },
    yakuza_fealty = { "root" },
    yakuza_shakedown_target = { "root" },
    item_alchemical_fire = {  },
    item_arctic_blast = { "slow" },
    item_capacitor = { "slow" },
    item_cold_front = { "slow" },
    item_cursed_relic = { "silence", "disarm" },
    item_decay = {  },
    item_disarming_hex = { "disarm" },
    item_focus_lens = { "silence" },
    item_knockdown = { "stun" },
    item_phantom_strike = { "disarm", "slow", "displace" },
    item_rusted_barrel = {  },
    item_silence_wave = { "silence" },
    item_slowing_hex = { "slow" },
    item_spirit_sap = {  },
    item_vortex_web = { "slow" },
    item_warp_stone = {  },
}
CFG.NO_UNSTOP = {
    apollo_lunge = true, bebop_sticky = true, calico_leaping_slash = true, calico_return = true,
    celeste_light_eater = true, celeste_radiant_daggers = true, drifter_mark = true, drifter_night = true,
    geist_essence_bomb = true, grey_talon_charged_shot = true, item_alchemical_fire = true, item_decay = true,
    item_rusted_barrel = true, item_spirit_sap = true, item_warp_stone = true, mina_rake = true,
    mirage_scarabs = true, mo_krill_scorn = true, paige_bookwyrm = true, pocket_affliction = true,
    pocket_flying_cloak = true, shiv_kill = true, shiv_slice = true, sinclair_bolt = true, sinclair_hex = true,
    sinclair_ult = true, venator_grenade = true, vindicta_crow = true, vindicta_execute = true, vyper_venom = true,
    yamato_crimson = true,
}
CFG.THREAT_EFFECTS = {
    abrams_charge = { "stun", "root", "slow", "displace" },
    abrams_seismic = { "stun", "silence", "disarm", "displace" },
    apollo_riposte = { "stun", "slow", "displace" },
    apollo_sigil = { "disarm", "slow" },
    apollo_ult = { "silence", "disarm", "displace" },
    apollo_ult_dash = { "silence", "disarm", "displace" },
    baba_bench = { "slow" },
    baba_brew = { "silence" },
    baba_threadsap = { "displace" },
    baba_ult = { "slow" },
    bebop_hook = { "root", "slow" },
    bebop_uppercut = { "displace" },
    billy_bashdown = { "displace" },
    billy_chain_gang = { "silence", "disarm", "slow", "displace" },
    billy_rising_ram = { "displace" },
    calico_gloom_bombs = { "displace" },
    celeste_shining_wonder = { "slow" },
    danny_chimera = { "stun", "displace" },
    danny_salvo = { "slow" },
    danny_ult = { "stun" },
    doorman_bell = { "slow" },
    doorman_cart = { "stun" },
    doorman_hotel = { "stun", "silence", "disarm", "slow" },
    doorman_hotel_cast = { "stun", "silence", "disarm", "slow" },
    drifter_rend = { "silence" },
    dynamo_kinetic_pulse = { "slow", "displace" },
    dynamo_singularity = { "displace" },
    geist_life_drain = { "silence" },
    geist_malice = { "slow" },
    geist_soul_exchange = { "silence", "slow" },
    grey_talon_owl = { "stun" },
    haze_dagger = { "sleep", "slow" },
    holiday_lasso = { "displace" },
    holiday_powder_keg = { "displace" },
    infernus_combustion = { "stun" },
    infernus_napalm = { "slow" },
    item_arctic_blast = { "slow" },
    item_capacitor = { "slow" },
    item_cold_front = { "slow" },
    item_cursed_relic = { "silence", "disarm" },
    item_disarming_hex = { "disarm" },
    item_focus_lens = { "silence" },
    item_knockdown = { "stun" },
    item_phantom_strike = { "disarm", "slow", "displace" },
    item_silence_wave = { "silence" },
    item_slowing_hex = { "slow" },
    item_vortex_web = { "slow" },
    ivy_air_drop = { "silence", "slow" },
    ivy_stone_form = { "stun", "displace" },
    ivy_thorns = { "root", "slow" },
    kelvin_grenade = { "slow" },
    lash_death_slam = { "stun", "slow", "displace" },
    lash_flog = { "slow" },
    lash_ground_strike = { "slow", "displace" },
    mcginnis_wall = { "slow", "displace" },
    mirage_djinn_mark = { "stun", "slow" },
    mirage_tornado = { "slow", "displace" },
    mo_krill_burrow = { "displace" },
    mo_krill_sand = { "disarm", "slow" },
    paige_charge = { "stun", "displace" },
    paige_read = { "root", "slow" },
    paradox_carbine = { "slow" },
    paradox_pulse_grenade = { "slow" },
    paradox_swap = { "displace" },
    paradox_time_wall = { "slow" },
    pocket_barrage = { "slow" },
    pocket_satchel = { "slow" },
    rem_naptime = { "sleep", "silence", "disarm", "slow" },
    rem_pillow = { "slow", "displace" },
    seven_static = { "stun" },
    shiv_dagger = { "slow" },
    venator_gutshot = { "stun", "displace" },
    venator_ira_domini = { "displace" },
    victor_pain_battery = { "slow" },
    victor_revive = { "stun", "slow" },
    vindicta_stake = { "disarm", "slow", "displace" },
    viscous_goo_ball = { "stun", "displace" },
    viscous_puddle = { "slow", "displace" },
    viscous_splatter = { "slow" },
    vyper_bola = { "slow" },
    vyper_screwjab = { "slow" },
    warden_binding = { "silence", "root" },
    warden_flask = { "slow" },
    wraith_cards = { "slow" },
    wraith_tk = { "stun", "silence", "disarm", "slow", "displace" },
    yamato_flying_slash = { "slow" },
    yamato_power_slash = { "silence", "disarm", "slow" },
}
-- <<< GENERATED DATA <<<

local ACTIVE = {}
do
    local VOCAB = {
        ability = { hero = "string", name = "string", priority = "number", ultimate = "boolean", aim = "string",
                    range = "number", los = "boolean", hull = "number", damage_radius = "number", fov = "number",
                    width = "number", close_width = "number", area = "table", pending = "boolean", slot = "number", form = "string",
                    side_margin = "number", front_only = "boolean", back_margin = "number", body_contact = "number", line_back = "number",
                    los_near = "number",
                    min_range = "number", flat = "boolean", floor_check = "boolean", max_dz = "number", lockout = "number",
                    target_pick = "table", attacks = "table", attacks_on = "table",
                    copies_ult = "table", close_radius = "number", side_shift = "number",
                    vertical = "table",
                    body_dz = "number",
                    body_dz_above = "number",
                    recheck_dir = "boolean",
                    ground_path = "table",
                    aoe_contact = "table",
                    log_aim = "boolean",
                    grow = "table", cast_check = "table", tier = "number", icon = "string",
                    timing = "table", offset = "number", default = "boolean", custom = "function", signals = "table" },
        aim     = { none = true, facing = true, shot = true, release = true, collision = true, area = true },
        timing  = { delay = "number", from_duration = "table", travel = "number", dive = "table", track = "table",
                    base = "number", closing = "boolean",
                    extra = "table",
                    land = "table",
                    from_state = "table",
                    sweep = "table",
                    expire = "table",
                    after_particle = "table" },
        timing_kinds = { "delay", "from_duration", "travel", "dive", "track", "land", "from_state", "sweep", "expire",
                         "after_particle" },
        after_particle = { particle = "string", at = "number" },
        expire  = { before = "number" },
        sweep   = { speed = "number", start = "number", max = "number", depth = "number", half_length = "number",
                    lead = "number", stop_particle = "string" },
        from_state = { state = "string", at = "number", fallback = "number" },
        land    = { arrive = "number", window = "number" },
        ballistic = { speed = "number", gravity = "number", trail = "table" },
        trail   = { start = "number", speed = "number", length = "number" },
        strip_zone = { start = "number", speed = "number", length = "number", fix = "string" },
        grow    = { radius = "number", duration = "number", ability = "string", radius_cp = "table", radius_prop = "string",
                    range = "number", range_prop = "string",
                    duration_modifier = "string", duration_prop = "string", no_width = "boolean",
                    angle = "number", angle_prop = "string",
                    length = "number", length_prop = "string",
                    delay = "boolean", items = "table", factor = "boolean" },
        grow_items = { radius = "boolean", range = "boolean", length = "boolean" },
        area    = { forward = "number", radius = "number" },
        cast_check = { state = "string", modifier = "string" },
        from_duration = { min = "number", fallback = "number", caster_modifier = "string" },
        dive    = { radius = "number", lookahead = "number", window = "number" },
        track   = { window = "number", trigger = "number", travel = "number", min_speed = "number",
                    not_before = "number", predict_at = "number", pass = "table", fall = "table",
                    dive_line = "table",
                    rearm = "number",
                    reach = "table",
                    impact = "table",
                    while_state = "string" },
        reach   = { contact = "number", ends = "number", speed = "number", windup = "number", timed = "boolean",
                    early = "number" },
        fall    = { lead = "number", min_drop = "number", min_vz = "number" },
        impact  = { at = "number", per_height = "number", lead = "number", me = "boolean" },
        signal  = {
            particle       = { required = { id = "string" }, optional = { positioned = "boolean", on_me = "boolean", zone_hit = "number",
                                                                         strip_zone = "table", line = "table", bounce = "table",
                                                                         aim_point = "table", cylinder = "table",
                                                                         cp = "number", cp_yaw = "boolean", fuse = "table" } },
            bullet         = { required = { weapons = "table" }, optional = { target_class = "string", target_hit = "number", ballistic = "table",
                                                                         fly = "table" } },
            enemy_modifier = { required = { pattern = "string" }, optional = { exact = "boolean" } },
            target_modifier = { required = { pattern = "string" }, optional = { exact = "boolean" } },
            self_modifier  = { required = { pattern = "string" }, optional = { require_caster = "boolean", while_active = "boolean",
                                                                               exact = "boolean" } },
            state          = { required = { state = "string" }, optional = { with_particle = "string", item_ready = "string" } },
            ability_cast   = { required = { ability = "string" } },
            sound          = { required = { name = "string" }, optional = { cancels = "boolean", mark = "boolean", after_move = "table" } },
            anim           = { required = { name = "string" } },
            projectile     = { required = { class = "string" }, optional = { particles = "table", approach = "boolean", rearm = "boolean",
                                                                             pass = "table", arc = "table",
                                                                             max_travel = "number", travel_slack = "number",
                                                                             ground_sim = "number", closing = "boolean",
                                                                             alive = "boolean", item = "string", homing = "table" } },
        },
        signal_common = { range = "number", timing = "table", instant = "boolean", aim = "string", area = "table",
                          instant_within = "number", attack = "string", max_dz = "number",
                          not_after = "table", only_after = "table", aim_ballistic = "table", mark_is = "table",
                          mark_not = "table", target_pick = "table" },
    }

    local function data_error(key, fmt, ...)
        print(string.format("[%s] DATA ERROR %s: " .. fmt, SCRIPT, key, ...))
    end

    local function check_fields(key, where, t, ...)
        local ok, sets = true, { ... }
        for field, value in pairs(t) do
            local want
            for _, allowed in ipairs(sets) do want = want or allowed[field] end
            if want == nil then
                data_error(key, "unknown field '%s' in %s", tostring(field), where); ok = false
            elseif type(value) ~= want then
                data_error(key, "field '%s' in %s must be %s, got %s", field, where, want, type(value)); ok = false
            end
        end
        return ok
    end

    local function validate_timing(key, where, t)
        if type(t) ~= "table" then data_error(key, "%s: missing timing", where); return false end
        local ok = check_fields(key, where, t, VOCAB.timing)
        local n = 0
        for _, k in ipairs(VOCAB.timing_kinds) do if t[k] ~= nil then n = n + 1 end end
        if n ~= 1 then data_error(key, "%s needs exactly one of delay / from_duration / travel / dive / track / land / from_state / sweep / expire / after_particle", where); ok = false end
        if t.base ~= nil and t.travel == nil then data_error(key, "%s: base only works together with travel", where); ok = false end
        if t.closing ~= nil and t.travel == nil then data_error(key, "%s: closing only works together with travel", where); ok = false end
        if t.extra ~= nil then
            if t.delay == nil then data_error(key, "%s: extra only works together with delay", where); ok = false end
            for i, d in ipairs(type(t.extra) == "table" and t.extra or {}) do
                if type(d) ~= "number" or d <= (t.delay or 0) then
                    data_error(key, "%s.extra[%d] must be a number greater than delay", where, i); ok = false
                end
            end
        end
        if type(t.track) == "table" then
            ok = check_fields(key, where .. ".track", t.track, VOCAB.track) and ok
            for _, f in ipairs({ "window", "trigger" }) do
                if type(t.track[f]) ~= "number" then data_error(key, "%s.track needs %s", where, f); ok = false end
            end
            local ws = t.track.while_state
            if type(ws) == "string" and not (EModifierState and EModifierState[ws]) then
                data_error(key, "%s.track.while_state '%s' does not exist in EModifierState", where, ws); ok = false
            end
            local r = t.track.reach
            if type(r) == "table" then
                ok = check_fields(key, where .. ".track.reach", r, VOCAB.reach) and ok
                for _, f in ipairs({ "contact", "ends", "speed" }) do
                    if type(r[f]) ~= "number" then data_error(key, "%s.track.reach needs %s", where, f); ok = false end
                end
            end
            local fl = t.track.fall
            if type(fl) == "table" then
                ok = check_fields(key, where .. ".track.fall", fl, VOCAB.fall) and ok
                for _, f in ipairs({ "lead", "min_drop", "min_vz" }) do
                    if type(fl[f]) ~= "number" then data_error(key, "%s.track.fall needs %s", where, f); ok = false end
                end
                if type(t.track.predict_at) ~= "number" then
                    data_error(key, "%s.track.fall needs predict_at", where); ok = false
                end
            end
            local im = t.track.impact
            if type(im) == "table" then
                ok = check_fields(key, where .. ".track.impact", im, VOCAB.impact) and ok
                if type(im.at) ~= "number" then data_error(key, "%s.track.impact needs at", where); ok = false end
            end
        end
        if type(t.from_duration) == "table" then
            ok = check_fields(key, where .. ".from_duration", t.from_duration, VOCAB.from_duration) and ok
            if type(t.from_duration.fallback) ~= "number" then data_error(key, "%s.from_duration needs fallback", where); ok = false end
        end
        if type(t.travel) == "number" and t.travel <= 0 then data_error(key, "%s.travel (speed) must be > 0", where); ok = false end
        if type(t.dive) == "table" then
            ok = check_fields(key, where .. ".dive", t.dive, VOCAB.dive) and ok
            for f in pairs(VOCAB.dive) do
                if type(t.dive[f]) ~= "number" then data_error(key, "%s.dive needs %s", where, f); ok = false end
            end
        end
        if type(t.expire) == "table" then
            ok = check_fields(key, where .. ".expire", t.expire, VOCAB.expire) and ok
            if type(t.expire.before) ~= "number" then data_error(key, "%s.expire needs before", where); ok = false end
        end
        if type(t.sweep) == "table" then
            ok = check_fields(key, where .. ".sweep", t.sweep, VOCAB.sweep) and ok
            for _, f in ipairs({ "speed", "start", "max", "depth", "half_length", "lead" }) do
                if type(t.sweep[f]) ~= "number" then data_error(key, "%s.sweep needs %s", where, f); ok = false end
            end
        end
        if type(t.after_particle) == "table" then
            ok = check_fields(key, where .. ".after_particle", t.after_particle, VOCAB.after_particle) and ok
            if type(t.after_particle.particle) ~= "string" or type(t.after_particle.at) ~= "number" then
                data_error(key, "%s.after_particle needs particle and at", where); ok = false
            end
        end
        if type(t.from_state) == "table" then
            ok = check_fields(key, where .. ".from_state", t.from_state, VOCAB.from_state) and ok
            for f in pairs(VOCAB.from_state) do
                if t.from_state[f] == nil then data_error(key, "%s.from_state needs %s", where, f); ok = false end
            end
            local st = t.from_state.state
            if type(st) == "string" and not (EModifierState and EModifierState[st]) then
                data_error(key, "%s.from_state: state '%s' does not exist in EModifierState", where, st); ok = false
            end
        end
        if type(t.land) == "table" then
            ok = check_fields(key, where .. ".land", t.land, VOCAB.land) and ok
            for f in pairs(VOCAB.land) do
                if type(t.land[f]) ~= "number" then data_error(key, "%s.land needs %s", where, f); ok = false end
            end
        end
        return ok
    end

    local function validate_ability(key, a)
        local ok = check_fields(key, "ability", a, VOCAB.ability)
        if not HEROES[a.hero] and a.hero ~= CFG.ITEM_HERO then data_error(key, "unknown hero '%s'", tostring(a.hero)); ok = false end
        if (a.hero == CFG.ITEM_HERO) ~= (type(a.tier) == "number") then data_error(key, "items need tier (and only items have one)"); ok = false end
        if type(a.name) ~= "string" then data_error(key, "missing name"); ok = false end
        if not VOCAB.aim[a.aim] then data_error(key, "aim '%s' is not one of none/facing/shot/release/collision/area", tostring(a.aim)); ok = false end
        if a.copies_ult ~= nil and (type(a.copies_ult) ~= "table" or type(a.copies_ult.modifier) ~= "string"
                or type(a.copies_ult.window) ~= "number") then
            data_error(key, "copies_ult needs { modifier = name, window = s }"); ok = false
        end
        if a.cast_check then
            ok = check_fields(key, "cast_check", a.cast_check, VOCAB.cast_check) and ok
            local st = a.cast_check.state
            if st and not (EModifierState and EModifierState[st]) then
                data_error(key, "cast_check: state '%s' does not exist in EModifierState", st); ok = false
            end
            if not st and not a.cast_check.modifier then data_error(key, "cast_check needs state and/or modifier"); ok = false end
        end
        if type(a.grow) == "table" then
            ok = check_fields(key, "grow", a.grow, VOCAB.grow) and ok
            local g = a.grow
            if g.radius == nil and g.duration == nil and g.range == nil and g.angle == nil and g.length == nil then
                data_error(key, "grow needs radius, duration, range, angle and/or length"); ok = false
            end
            if g.range ~= nil and not (g.ability and g.range_prop) then
                data_error(key, "grow.range needs ability and range_prop"); ok = false
            end
            if g.angle ~= nil and not (g.ability and g.angle_prop) then
                data_error(key, "grow.angle needs ability and angle_prop"); ok = false
            end
            if g.length ~= nil and not (g.ability and g.length_prop) then
                data_error(key, "grow.length needs ability and length_prop"); ok = false
            end
            if g.delay and g.duration == nil then
                data_error(key, "grow.delay needs duration"); ok = false
            end
            if g.factor and (g.radius == nil or g.ability) then
                data_error(key, "grow.factor needs radius and no ability"); ok = false
            end
            if g.items then
                ok = check_fields(key, "grow.items", g.items, VOCAB.grow_items) and ok
                if not g.ability then data_error(key, "grow.items needs ability"); ok = false end
            end
        end
        if a.aim == "area" then
            if type(a.area) ~= "table" then
                data_error(key, "aim 'area' needs area = { forward = u, radius = u }"); ok = false
            else
                ok = check_fields(key, "area", a.area, VOCAB.area) and ok
                if type(a.area.forward) ~= "number" or type(a.area.radius) ~= "number" or a.area.radius <= 0 then
                    data_error(key, "area needs forward and radius > 0"); ok = false
                end
            end
        elseif a.area ~= nil then
            data_error(key, "field 'area' only works with aim = 'area'"); ok = false
        end
        if a.range ~= nil and type(a.range) == "number" and a.range <= 0 then data_error(key, "range must be > 0"); ok = false end
        if a.damage_radius ~= nil and type(a.damage_radius) == "number" and a.damage_radius <= 0 then data_error(key, "damage_radius must be > 0"); ok = false end
        if type(a.fov) == "number" and (a.fov < CFG.FOV_MIN or a.fov > CFG.FOV_MAX) then
            data_error(key, "fov must be %d..%d", CFG.FOV_MIN, CFG.FOV_MAX); ok = false
        end
        ok = validate_timing(key, "timing", a.timing) and ok

        if a.attacks_on ~= nil then
            local names = {}
            for _, n in ipairs(type(a.attacks) == "table" and a.attacks or {}) do names[n] = true end
            for _, n in ipairs(a.attacks_on) do
                if not names[n] then data_error(key, "attacks_on '%s' is not in attacks", tostring(n)); ok = false end
            end
        end
        if (a.pending or a.copies_ult) and type(a.signals) == "table" and #a.signals == 0 then return ok end
        if type(a.signals) ~= "table" or #a.signals == 0 then
            data_error(key, "no signals"); return false
        end
        for i, s in ipairs(a.signals) do
            local where = "signal #" .. i
            local spec = VOCAB.signal[s.kind]
            if not spec then
                data_error(key, "%s: kind '%s' unknown", where, tostring(s.kind)); ok = false
            else
                local copy = {}
                for f, v in pairs(s) do if f ~= "kind" then copy[f] = v end end
                ok = check_fields(key, where, copy, spec.required, spec.optional or {}, VOCAB.signal_common) and ok
                if s.aim ~= nil and not VOCAB.aim[s.aim] then data_error(key, "%s: aim '%s' is not valid", where, tostring(s.aim)); ok = false end
                if s.aim == "area" and (type(s.area) ~= "table" or type(s.area.forward) ~= "number" or type(s.area.radius) ~= "number") then
                    data_error(key, "%s: aim area needs area = { forward, radius }", where); ok = false
                end
                if s.attack ~= nil then
                    local known = false
                    for _, n in ipairs(type(a.attacks) == "table" and a.attacks or {}) do if n == s.attack then known = true end end
                    if not known then data_error(key, "%s: attack '%s' is not in attacks", where, s.attack); ok = false end
                end
                for f in pairs(spec.required) do
                    local v = s[f]
                    if v == nil or v == "" or (type(v) == "table" and #v == 0) then
                        data_error(key, "%s (%s) has no identifier '%s'", where, s.kind, f); ok = false
                    end
                end
                if s.timing ~= nil then ok = validate_timing(key, where .. ".timing", s.timing) and ok end
                if type(s.aim_point) == "table" and (type(s.aim_point.cp) ~= "number" or type(s.aim_point.radius) ~= "number") then
                    data_error(key, "%s: aim_point needs { cp = n, radius = u }", where); ok = false
                end
                if type(s.bounce) == "table" and (not s.positioned or type(s.bounce.speed) ~= "number"
                        or type(s.bounce.gravity) ~= "number" or type(s.bounce.life) ~= "number") then
                    data_error(key, "%s: bounce needs positioned = true and { speed, gravity, life }", where); ok = false
                end
                if type(s.line) == "table" and (not s.positioned or type(s.line.from) ~= "number"
                        or type(s.line.to) ~= "number" or type(s.line.speed) ~= "number") then
                    data_error(key, "%s: line needs positioned = true and { from = cp, to = cp, speed = u/s }", where); ok = false
                end
                if type(s.arc) == "table" and type(s.arc.gravity) ~= "number" then
                    data_error(key, "%s: arc needs { gravity = u/s2 }", where); ok = false
                end
                if type(s.pass) == "table" and s.kind == "projectile" and (type(s.pass.radius) ~= "number" or type(s.pass.arrive) ~= "number") then
                    data_error(key, "%s: pass needs { radius = u, arrive = s }", where); ok = false
                end
                if s.homing ~= nil and (type(s.homing) ~= "table" or type(s.homing.arrive) ~= "number" or type(s.item) ~= "string") then
                    data_error(key, "%s: homing needs { arrive = s } and item = \"upgrade_...\"", where); ok = false
                end
                if type(s.only_after) == "table" and (type(s.only_after.particle) ~= "string" or type(s.only_after.within) ~= "number") then
                    data_error(key, "%s: only_after needs { particle = id, within = s }", where); ok = false
                end
                if type(s.mark_is) == "table" and (type(s.mark_is.names) ~= "table" or type(s.mark_is.within) ~= "number") then
                    data_error(key, "%s: mark_is needs { names = { ... }, within = s }", where); ok = false
                end
                if type(s.mark_not) == "table" and (type(s.mark_not.names) ~= "table" or type(s.mark_not.within) ~= "number") then
                    data_error(key, "%s: mark_not needs { names = { ... }, within = s }", where); ok = false
                end
                if type(s.after_move) == "table" and type(s.after_move.wait) ~= "number" then
                    data_error(key, "%s: after_move needs { wait = s }", where); ok = false
                end
                if type(s.not_after) == "table" and (type(s.not_after.particle) ~= "string" or type(s.not_after.within) ~= "number") then
                    data_error(key, "%s: not_after needs { particle = id, within = s }", where); ok = false
                end
                if type(s.strip_zone) == "table" then
                    ok = check_fields(key, where .. ".strip_zone", s.strip_zone, VOCAB.strip_zone) and ok
                    for _, f in ipairs({ "start", "speed", "length" }) do
                        if type(s.strip_zone[f]) ~= "number" then data_error(key, "%s.strip_zone needs %s", where, f); ok = false end
                    end
                    if not a.width then data_error(key, "%s.strip_zone needs the ability field width", where); ok = false end
                end
                if type(s.ballistic) == "table" then
                    local b = s.ballistic
                    ok = check_fields(key, where .. ".ballistic", b, VOCAB.ballistic) and ok
                    for _, f in ipairs({ "speed", "gravity" }) do
                        if type(b[f]) ~= "number" then data_error(key, "%s.ballistic needs %s", where, f); ok = false end
                    end
                    if type(b.trail) == "table" then
                        ok = check_fields(key, where .. ".ballistic.trail", b.trail, VOCAB.trail) and ok
                        for _, f in ipairs({ "start", "speed", "length" }) do
                            if type(b.trail[f]) ~= "number" then data_error(key, "%s.ballistic.trail needs %s", where, f); ok = false end
                        end
                        if type(b.trail.speed) == "number" and b.trail.speed <= 0 then
                            data_error(key, "%s.ballistic.trail.speed must be > 0", where); ok = false
                        end
                    end
                end
                if s.range ~= nil and type(s.range) == "number" and s.range <= 0 then data_error(key, "%s: range must be > 0", where); ok = false end
                if s.kind == "state" and type(s.state) == "string" then
                    local sid = EModifierState and EModifierState[s.state]
                    if sid == nil then data_error(key, "%s: state '%s' does not exist in EModifierState", where, s.state); ok = false end
                    s.state_id = sid
                end
                local ident = s.id or s.pattern or s.state or s.ability or ((s.kind == "sound" or s.kind == "anim") and s.name)
                    or (type(s.particles) == "table" and s.particles[1]) or s.class
                    or (type(s.weapons) == "table" and s.weapons[1]) or "?"
                s.label = s.kind .. ":" .. tostring(ident):match("([^/]+)$")
            end
        end
        return ok
    end

    local errors = 0
    for key, a in pairs(ABILITIES) do
        if validate_ability(key, a) then
            a.key      = key
            a.priority = a.priority or CFG.PRIORITY_DEFAULT
            if a.los == nil then a.los = true end
            if a.default == nil then a.default = true end
            ACTIVE[key] = a
        else
            errors = errors + 1
        end
    end
    if errors > 0 then
        print(string.format("[%s] %d ability(ies) disabled by data errors (see above)", SCRIPT, errors))
    end
end

local HERO_BY_ID       = {}
local PARTICLE_INDEX   = {}
local BULLET_INDEX     = {}
local PROJ_INDEX       = {}
local ENEMY_MOD_SIGS   = {}
SENSOR.target_mod_sigs, SENSOR.target_mod_memo = {}, {}
local SELF_MOD_SIGS    = {}
local STATE_SIGS       = {}
local ABILITY_SIGS     = {}
SENSOR.anim_by_name = {}
SENSOR.sound_sigs, SENSOR.sound_by_name, SENSOR.sound_by_hash = {}, {}, nil
SENSOR.sweep_stop = {}

for hk, h in pairs(HEROES) do
    for _, id in ipairs(h.ids) do HERO_BY_ID[id] = hk end
end

do
    local function index_add(idx, k, a, s)
        local list = idx[k]
        if not list then list = {}; idx[k] = list end
        for _, x in ipairs(list) do if x.a == a then return end end
        list[#list + 1] = { a = a, s = s }
    end

    for _, a in pairs(ACTIVE) do
        for _, s in ipairs(a.signals) do
            local e = { a = a, s = s }
            if s.kind == "particle" then
                index_add(PARTICLE_INDEX, s.id, a, s)
                local short = s.id:match("([^/]+)$")
                if short and short ~= s.id then index_add(PARTICLE_INDEX, short, a, s) end
            elseif s.kind == "bullet" then
                for _, w in ipairs(s.weapons) do index_add(BULLET_INDEX, w, a, s) end
            elseif s.kind == "projectile" then
                local list = PROJ_INDEX[s.class] or {}
                PROJ_INDEX[s.class] = list
                list[#list + 1] = e
            elseif s.kind == "enemy_modifier" then
                ENEMY_MOD_SIGS[#ENEMY_MOD_SIGS + 1] = e
            elseif s.kind == "target_modifier" then
                SENSOR.target_mod_sigs[#SENSOR.target_mod_sigs + 1] = e
            elseif s.kind == "self_modifier" then
                SELF_MOD_SIGS[#SELF_MOD_SIGS + 1] = e
            elseif s.kind == "state" then
                STATE_SIGS[#STATE_SIGS + 1] = e
            elseif s.kind == "ability_cast" then
                ABILITY_SIGS[#ABILITY_SIGS + 1] = e
            elseif s.kind == "anim" then
                local l = SENSOR.anim_by_name[s.name] or {}
                SENSOR.anim_by_name[s.name] = l
                l[#l + 1] = e
            elseif s.kind == "sound" then
                SENSOR.sound_sigs[#SENSOR.sound_sigs + 1] = e
                local list = SENSOR.sound_by_name[s.name] or {}
                SENSOR.sound_by_name[s.name] = list
                list[#list + 1] = e
            end
            local tm = s.timing or a.timing
            if tm.sweep and tm.sweep.stop_particle then SENSOR.sweep_stop[tm.sweep.stop_particle] = a end
        end
    end
end

local sqrt, max, min, deg, rad, cos, sin, acos = math.sqrt, math.max, math.min, math.deg, math.rad, math.cos, math.sin, math.acos
local fmt = string.format

local cfg = {
    enable = true,
    ult_protection = true, view_angle = 180, show_threats = false, show_cooldown = true,
    cd_size = 65, cd_shape = 1, cd_text = false, cd_opacity = 100,
    cd_style = 1, cd_tilt = 20, cd_texture = true, cd_word = 1,
    hero = {}, ability = {}, opt = {},
    tune = {},
    dodge = {}, dodge_ms = {}, def_order = {}, def_on = {},
    tier = {}, act = { items = true, abilities = true },
}
for n = 1, CFG.ITEM_TIERS do cfg.tier[n] = true end
for _, d in ipairs(CFG.DODGES) do cfg.dodge[d.key], cfg.dodge_ms[d.key] = true, 0 end
for i, id in ipairs(CFG.DEF_ORDER) do cfg.def_order[i], cfg.def_on[id] = id, true end
cfg.unstop, cfg.dir, cfg.face, cfg.aim_mode, cfg.hp, cfg.hp_th, cfg.alt = {}, {}, {}, 0, {}, {}, {}
cfg.protect = {}
cfg.own, cfg.own_order, cfg.own_on, cfg.own_dodge = {}, {}, {}, {}
for _, pa in ipairs(CFG.PROTECT) do cfg.protect[pa.key] = true end
for _, list in ipairs({ CFG.DEFENSES, CFG.DODGES }) do
    for _, d in ipairs(list) do if d.dirs then cfg.dir[d.key] = d.dir or 0 end end
end
for _, en in ipairs(CFG.EFFECT_NAMES) do cfg.unstop[en[1]] = not CFG.EFFECT_OFF[en[1]] end
for hk in pairs(HEROES) do cfg.hero[hk] = true end
cfg.hero[CFG.ITEM_HERO] = true
for key, a in pairs(ACTIVE) do
    cfg.ability[key] = a.default
    cfg.tune[key] = { range = a.range, damage_radius = a.damage_radius, offset = a.offset or 0, fov = a.fov, width = a.width,
                      close_width = a.close_width, min_range = a.min_range, side_margin = a.side_margin,
                      body_contact = a.body_contact,
                      area_forward = a.area and a.area.forward, area_radius = a.area and a.area.radius }
    cfg.opt[key] = {}
    if a.attacks then
        cfg.opt[key].attacks = {}
        for _, n in ipairs(a.attacks) do cfg.opt[key].attacks[n] = false end
        for _, n in ipairs(a.attacks_on or a.attacks) do cfg.opt[key].attacks[n] = true end
    end
end

local now, frame = 0, 0
local me = { pawn = nil, handle = nil, origin = nil, hero_id = nil }
local enemies = { by_handle = {}, present = {}, scanned_at = -1 }
local ping_lead = CFG.LATENCY_MIN
local melee_ready     = true
local parry_cd        = CFG.PARRY_CD_DEFAULT
local ult_busy        = false
local ability_cd_until = {}
local RT = { state_t = -1e9, proj_t = -1e9, cfg_t = -1e9 }
RT.dodge_by_hero, RT.def_by_id = {}, {}
for _, d in ipairs(CFG.DODGES) do RT.dodge_by_hero[d.hero] = d end
RT.protect_by_hero, RT.protect_particle = {}, {}
for _, pa in ipairs(CFG.PROTECT) do
    RT.protect_by_hero[pa.hero] = pa
    if pa.particle then RT.protect_particle[pa.particle] = pa.key end
end
for _, e in ipairs(CFG.DEFENSES) do RT.def_by_id[e.id] = e end
RT.shot_memory     = {}
local pending         = {}
local retry           = { btn = nil, at = 0, n = 0 }
local shown_threats   = {}
local cd_icon          = { remaining = 0, total = 0, owned = false }
local state_seen      = {}
RT.state_onset     = {}
SENSOR.onset_states = {}
for _, a in pairs(ACTIVE) do
    local function watch(t) if t and t.from_state then SENSOR.onset_states[EModifierState[t.from_state.state]] = true end end
    watch(a.timing)
    for _, sg in ipairs(a.signals) do watch(sg.timing) end
end
function RT.state_onset_of(h, state_name)
    local m = h and RT.state_onset[h]
    return m and m[EModifierState[state_name]] or nil
end
RT.dives           = {}
local arc_zones       = {}
local ballistic_impact
RT.tracks          = {}
RT.lands           = {}
RT.sweeps          = {}
RT.view_watch      = {}
RT.lockout = {}
RT.live_r, RT.live_d = {}, {}
RT.grow_wait = {}
RT.grow_cp_names, RT.grow_mod_names = {}, {}
RT.grow_cache = {}
RT.area_cache, RT.live_sig = {}, {}
RT.recent_particle = {}
RT.strip_fix_names = {}
RT.strip_fix_wait  = {}
RT.copy_mods = {}
for _, a in pairs(ACTIVE) do
    if a.copies_ult then RT.copy_mods[a.copies_ult.modifier] = a end
    for _, s in ipairs(a.signals) do
        if s.strip_zone and s.strip_zone.fix then RT.strip_fix_names[s.strip_zone.fix] = a end
        if s.not_after then RT.recent_particle[s.not_after.particle] = false end
        if s.only_after then RT.recent_particle[s.only_after.particle] = false end
        local tm = s.timing or a.timing
        if tm and tm.after_particle then RT.recent_particle[tm.after_particle.particle] = false end
    end
    local g = a.grow
    if g then
        for pname, cp in pairs(g.radius_cp or {}) do
            local l = RT.grow_cp_names[pname] or {}
            RT.grow_cp_names[pname] = l
            l[#l + 1] = { a = a, cp = cp }
        end
        if g.duration_modifier then
            local l = RT.grow_mod_names[g.duration_modifier] or {}
            RT.grow_mod_names[g.duration_modifier] = l
            l[#l + 1] = a
        end
    end
end
RT.expires         = {}
local proj_track      = {}
RT.proj_seen       = {}
RT.positioned_wait = {}

local function log(f, ...)  print(fmt("[%s %.2f] ", SCRIPT, now) .. fmt(f, ...)) end

RT.step_err = {}
function RT.run(name, fn, ...)
    local ok, r = pcall(fn, ...)
    if ok then return r end
    local msg = tostring(r)
    local e = RT.step_err[name]
    if not e or e.msg ~= msg or now - e.t >= CFG.STEP_ERR_GAP or now < e.t then
        RT.step_err[name] = { msg = msg, t = now }
        log("[ERROR] %s: %s (the other steps keep running)", name, msg)
    end
    return nil
end

local try
do
    local function call(obj, method, ...) return obj[method](obj, ...) end
    function try(obj, method, ...)
        if obj == nil then return nil end
        local ok, v = pcall(call, obj, method, ...)
        if ok then return v end
        return nil
    end
end

function RT.field(obj, k) return obj[k] end

local function valid(e)
    return e ~= nil and try(e, "valid") == true
end

local function dist3(a, b)
    local dx, dy, dz = a.x - b.x, a.y - b.y, a.z - b.z
    return sqrt(dx * dx + dy * dy + dz * dz)
end

local function hero_key_of(ent)
    return HERO_BY_ID[try(ent, "get_name") or ""]
end

local function scan_enemies()
    local list = entity_list.by_class_name("C_CitadelPlayerPawn", entity_list.team_filter.enemy) or {}
    local present, by_handle = {}, {}
    for _, p in ipairs(list) do
        if valid(p) then
            local h  = try(p, "get_handle")
            local hk = hero_key_of(p)
            if h then by_handle[h] = { pawn = p, hero = hk, handle = h }; present[CFG.ITEM_HERO] = true end
            if hk then present[hk] = true end
        end
    end
    local changed = {}
    for hk in pairs(HEROES) do
        if (present[hk] == true) ~= (enemies.present[hk] == true) then changed[hk] = present[hk] == true end
    end
    enemies.present, enemies.by_handle, enemies.scanned_at = present, by_handle, frame
    return changed
end

local on_heroes_changed

local function refresh_enemies()
    local changed = scan_enemies()
    if on_heroes_changed then on_heroes_changed(changed) end
end

local function enemy_info(handle)
    if handle == nil then return nil end
    local info = enemies.by_handle[handle]
    if not info and enemies.scanned_at ~= frame then
        refresh_enemies()
        info = enemies.by_handle[handle]
    end
    return info
end

RT.copied = {}
function RT.is_hero(info, hero)
    if not info then return false end
    if info.hero == hero or hero == CFG.ITEM_HERO then return true end
    local c = info.handle and RT.copied[info.handle]
    return c ~= nil and c.hero == hero and now < c.until_t
end
function RT.hero_present(hero)
    if enemies.present[hero] then return true end
    for h, c in pairs(RT.copied) do
        if c.hero == hero and now < c.until_t and enemies.by_handle[h] then return true end
    end
    return false
end
function RT.menu_hero(det)
    local a = det.ability
    if a.hero == CFG.ITEM_HERO then return a.hero end
    local ci = det.caster_handle and enemies.by_handle[det.caster_handle]
    if ci and ci.hero ~= a.hero and RT.is_hero(ci, a.hero) then return ci.hero end
    return a.hero
end

local function nearest_enemy_of(hero)
    local best, best_d
    for _, info in pairs(enemies.by_handle) do
        if RT.is_hero(info, hero) then
            local o = try(info.pawn, "get_origin")
            if o and me.origin then
                local d = dist3(o, me.origin)
                if not best_d or d < best_d then best, best_d = info.pawn, d end
            end
        end
    end
    return best
end

function RT.area_items(pawn)
    local h = try(pawn, "get_handle")
    if not h then return nil end
    local c = RT.area_cache[h]
    if c and now - c.t <= CFG.AREA_REFRESH then return c end
    if RT.area_ids == nil then
        local ok, ids = pcall(function()
            local t = {}
            for i, it in ipairs(CFG.AREA_ITEMS) do t[i] = utils.subclass_id(it[1]) end
            return t
        end)
        RT.area_ids = (ok and #ids == #CFG.AREA_ITEMS) and ids or false
    end
    local res = {}
    if RT.area_ids then
        local ok, r = pcall(function() return { pawn:has_item_by_id(table.unpack(RT.area_ids)) } end)
        if ok then res = r end
    end
    local keep, imb, sig, names = 1, 1, {}, {}
    for i, it in ipairs(CFG.AREA_ITEMS) do
        local has = res[i] == true
        sig[i] = has and "1" or "0"
        if has then
            names[#names + 1] = it[1]
            if it[3] then imb = imb * (1 - it[2]) else keep = keep * (1 - it[2]) end
        end
    end
    local prev = c and c.sig
    c = { t = now, sig = table.concat(sig), ratio = (2 - keep) / (2 - keep * imb), mult = 2 - keep }
    RT.area_cache[h] = c
    if c.sig ~= prev and (prev or #names > 0) then
        local info = enemies.by_handle[h]
    end
    return c
end

local function grow_live(a)
    local g = a.grow
    local r, d = RT.live_r[a.key], RT.live_d[a.key]
    if g.ability and HERO_LIB and HERO_LIB.get_ability then
        local c = RT.grow_cache[a.key]
        if not c or now - c.t > 1.0 then
            c = { t = now }
            local pawn = nearest_enemy_of(a.hero)
            local ok, ab = pcall(HERO_LIB.get_ability, pawn, g.ability)
            local gi = g.items
            local ai = gi and pawn and RT.area_items(pawn)
            local k = ai and ai.ratio or 1
            c.sig = ai and ai.sig
            if ok and ab then
                local vr = try(ab, "get_scaled_property", g.radius_prop or "Radius")
                local vd = g.duration_prop and try(ab, "get_scaled_property", g.duration_prop)
                local vg = g.range_prop and try(ab, "get_scaled_property", g.range_prop)
                local va = g.angle_prop and try(ab, "get_scaled_property", g.angle_prop)
                local vl = g.length_prop and try(ab, "get_scaled_property", g.length_prop)
                c.r = type(vr) == "number" and vr * ((gi and gi.radius) and k or 1) or nil
                c.d = type(vd) == "number" and vd or nil
                c.g = type(vg) == "number" and vg * ((gi and gi.range) and k or 1) or nil
                c.a = type(va) == "number" and va or nil
                c.l = type(vl) == "number" and vl * ((gi and gi.length) and k or 1) or nil
            end
            RT.grow_cache[a.key] = c
        end
        if r and g.items and RT.live_sig[a.key] ~= c.sig then r = nil end
        if c.r and (not r or c.r > r) then r = c.r end
        if c.d and (not d or c.d > d) then d = c.d end
    elseif g.factor then
        local c = RT.grow_cache[a.key]
        if not c or now - c.t > 1.0 then
            local pawn = nearest_enemy_of(a.hero)
            local ai = pawn and RT.area_items(pawn)
            c = { t = now, r = ai and g.radius * ai.mult or nil }
            RT.grow_cache[a.key] = c
        end
        if c.r and (not r or c.r > r) then r = c.r end
    end
    return r, d
end

local function grow_r(a)
    if not a.grow or not a.grow.radius then return 0 end
    local r = grow_live(a)
    return r and max(0, r - a.grow.radius) or 0
end

local function grow_rng(a)
    if not a.grow or not a.grow.range then return 0 end
    grow_live(a)
    local c = RT.grow_cache[a.key]
    return (c and c.g) and max(0, c.g - a.grow.range) or 0
end

local function grow_d(a)
    if not a.grow or not a.grow.duration then return 0 end
    local _, d = grow_live(a)
    return d and max(0, d - a.grow.duration) or 0
end

function RT.grow_ang(a)
    if not a.grow or not a.grow.angle then return 0 end
    grow_live(a)
    local c = RT.grow_cache[a.key]
    return (c and c.a) and max(0, c.a - a.grow.angle) or 0
end
function RT.grow_len(a)
    if not a.grow or not a.grow.length then return 0 end
    grow_live(a)
    local c = RT.grow_cache[a.key]
    return (c and c.l) and max(0, c.l - a.grow.length) or 0
end
function RT.grow_fan(a, o)
    local ex = RT.grow_ang(a)
    if ex <= 0 or not o then return 0 end
    local d = sqrt((me.origin.x - o.x) ^ 2 + (me.origin.y - o.y) ^ 2)
    return 2 * d * math.tan(rad(ex / 2))
end

function RT.cooldown_left(ab)
    local cd = try(ab, "get_cooldown")
    return type(cd) == "number" and cd or 0
end

local function ability_ready(ab)
    return RT.cooldown_left(ab) <= 0
end

RT.item_id_of = {}
function RT.item_id(name)
    local id = RT.item_id_of[name]
    if id == nil then
        local ok, v = pcall(utils.subclass_id, name)
        id = ok and v or false
        RT.item_id_of[name] = id
    end
    return id
end

function RT.item_ready(pawn, name)
    local id = RT.item_id(name)
    if not id then return false end
    if try(pawn, "has_item_by_id", id) ~= true then return false end
    local ab = try(pawn, "get_ability_by_id", id)
    return not ab or ability_ready(ab)
end

function RT.xyz(ent, k) local v = ent[k]; return v.x, v.y, v.z end
function RT.field_vec(ent, k)
    local ok, x, y, z = pcall(RT.xyz, ent, k)
    if ok and type(x) == "number" and type(y) == "number" and type(z) == "number" then return Vector(x, y, z) end
    return nil
end

local function counterspell_state()
    local cs = try(me.pawn, "get_ability", CS_ABILITY)
    if not cs then return "not owned" end
    return ability_ready(cs) and "ready" or "cooldown"
end

function RT.parry_active()
    return try(me.pawn, "has_modifier_state", EModifierState.MODIFIER_STATE_PARRY_ACTIVE) == true
        or try(me.pawn, "has_modifier", MELEE_PARRY_MOD) == true
end

function RT.ab_ready(ab)
    local ok, r = pcall(HERO_LIB.is_ability_ready, ab)
    if ok and type(r) == "boolean" then return r end
    return ability_ready(ab)
end

RT.block_seen = {}
function RT.covered_by()
    if not me.pawn then return nil end
    for _, c in ipairs(CFG.COVER) do
        local id = EModifierState["MODIFIER_STATE_" .. c.state]
        if id and try(me.pawn, "has_modifier_state", id) == true then return c.name end
    end
    return nil
end

function RT.blocked_why(kind, move)
    local p = me.pawn
    if not p then return nil end
    for _, group in ipairs({ "all", kind, move and "move" or nil }) do
        for _, st in ipairs(CFG.BLOCK[group] or SENSOR.none) do
            local id = EModifierState["MODIFIER_STATE_" .. st]
            if id and try(p, "has_modifier_state", id) == true then return st end
        end
        for _, mn in ipairs(CFG.BLOCK_MODS[group] or SENSOR.none) do
            if try(p, "has_modifier", mn) == true then return mn end
        end
    end
    return nil
end

function RT.note_once(tag, msg, ...)
    if not RT.block_seen[tag] or now - RT.block_seen[tag] >= 1 then
        RT.block_seen[tag] = now
    end
end

function RT.my_hp()
    local okp, f = pcall(HERO_LIB.get_health_percent, me.pawn)
    if okp and type(f) == "number" and f > 0 then return f <= 1 and f * 100 or f end
    local h = try(me.pawn, "get_health")
    local m = try(me.pawn, "get_max_health")
    if type(h) == "number" and type(m) == "number" and m > 0 then return h / m * 100 end
    return nil
end

function RT.hp_ok(key, name)
    local lim = cfg.hp[key] or 100
    if lim >= 100 then return true end
    local hp = RT.my_hp()
    if not hp then return true end
    if hp <= lim then return true end
    RT.note_once("HP " .. key, "%s: health %.0f%% is above the %d%% limit: trying the next defense",
        name or key, hp, lim)
    return nil
end

function RT.note_block(name, st)
    local k = name .. "|" .. st
    if not RT.block_seen[k] or now - RT.block_seen[k] >= 1 then
        RT.block_seen[k] = now
    end
end

function RT.note_skip(name, what)
    local k = name .. "|skip|" .. what
    if not RT.block_seen[k] or now - RT.block_seen[k] >= 1 then
        RT.block_seen[k] = now
    end
end

function RT.protect_scan()
    RT.protect_why, RT.protect_name = nil, nil
    local pa = RT.protect_by_hero[HERO_BY_ID[me.hero_id or ""] or ""]
    if not pa or not cfg.protect[pa.key] or cfg.act.protect == false or not me.pawn then
        RT.protect_cd = nil
        return
    end
    local oka, ab = pcall(HERO_LIB.get_ability, me.pawn, pa.ability)
    if not oka then ab = nil end
    local why
    for _, mn in ipairs(pa.mods or SENSOR.none) do
        if try(me.pawn, "has_modifier", mn) == true or
            try(me.pawn, "has_modifier", pa.ability .. "/" .. mn) == true then why = mn; break end
    end
    if ab then
        if not why then
            local okc, casting = pcall(HERO_LIB.is_ability_in_cast_delay, ab)
            if okc and casting == true then why = "casting" end
        end
        if not why then
            local okh, chan = pcall(HERO_LIB.is_channeling_ability, ab)
            if okh and chan == true then why = "channeling" end
        end
        if not why then
            local okt, tog = pcall(RT.field, ab, "m_bToggleState")
            if okt and tog == true then why = "toggled on" end
        end
        local cd = try(ab, "get_cooldown")
        if type(cd) == "number" then
            if cd > 0 and (RT.protect_cd or 0) <= 0 then RT.protect_t = now end
            RT.protect_cd = cd
        end
    end
    if not why and pa.guard and RT.protect_t and now - RT.protect_t <= pa.guard then
        why = fmt("%.2fs after the cast", now - RT.protect_t)
    end
    RT.protect_why, RT.protect_name, RT.protect_key = why, pa.name, pa.key
end

function RT.protect_busy()
    if not RT.protect_why then return nil end
    RT.note_once("PROTECT " .. (RT.protect_key or "?"), "holding everything: you are using %s (%s)",
        RT.protect_name, RT.protect_why)
    return RT.protect_name
end

function RT.my_dodge(a, det)
    local d = RT.dodge_by_hero[HERO_BY_ID[me.hero_id or ""] or ""]
    if not d or not RT.dodge_on(a, d) or not me.pawn then return nil, "none" end
    local skip = a and CFG.NO_DODGE[d.key]
    if skip and skip[a.key] then RT.note_skip(d.name, a.name); return nil, "not used vs this" end
    local ab = try(me.pawn, "get_ability_by_slot", d.slot - 1)
    if not ab then return nil, "not owned" end
    if not RT.ab_ready(ab) then return nil, "not ready" end
    local blk = RT.blocked_why("ability", d.move)
    if blk then RT.note_block(d.name, blk); return nil, "blocked" end
    if not RT.hp_ok(d.key, d.name) then return nil, "health" end
    if d.win and a and det and not RT.window_ok(d, ab, a, det) then return nil, "window" end
    return d, ab
end

function RT.item_ability(name)
    local id = RT.item_id(name)
    if not id or try(me.pawn, "has_item_by_id", id) ~= true then return nil end
    return try(me.pawn, "get_ability_by_id", id)
end

RT.eff_cache = {}
function RT.threat_effects(a, det)
    if a.hero == CFG.ITEM_HERO then return CFG.EFFECTS and CFG.EFFECTS[a.key] end
    if not a.slot or not det then return nil end
    local c = (valid(det.caster) and det.caster) or (det.caster_handle and entity_list.by_handle(det.caster_handle))
    if not valid(c) then return nil end
    local ck = tostring(det.caster_handle or try(c, "get_handle")) .. "|" .. a.slot
    local name = RT.eff_cache[ck]
    if name == nil then
        local ok, ab = pcall(HERO_LIB.get_ability_by_slot, c, a.slot - 1)
        name = ok and ab and try(ab, "get_name") or false
        RT.eff_cache[ck] = name
    end
    return name and CFG.EFFECTS and CFG.EFFECTS[name] or nil
end

function RT.effects_match(a, det)
    for _, e in ipairs(RT.threat_effects(a, det) or SENSOR.none) do
        if cfg.unstop[e] then return true end
    end
    return false
end

function RT.defense_ready(id, a, det)
    if not me.pawn then return nil end
    if id == "Hero Ability" then return RT.my_dodge(a, det) end
    local e = RT.def_by_id[id]
    if not e or not e.item then return nil end
    if e.filter and not RT.own(a) and not (a and RT.effects_match(a, det)) then return nil end
    if e.no_vs and a and CFG[e.no_vs][a.key] then return nil end
    if not RT.hp_ok(e.id, e.name or e.id) then return nil end
    local ab = RT.item_ability(e.item)
    if not ab or not RT.ab_ready(ab) then return nil end
    local blk = RT.blocked_why("item", e.move)
    if blk then RT.note_block(e.name, blk); return nil end
    if e.escape and a and det then
        local mode = RT.smart_mode(e)
        if mode and not RT.smart_plan(e, a, det, mode, ab) then return nil end
    end
    return e, ab
end

function RT.def_enabled(id)
    if not cfg.def_on[id] then return false end
    if id == "Hero Ability" then return cfg.act.abilities ~= false end
    return cfg.act.items ~= false
end

function RT.own(a)
    return a ~= nil and cfg.own[a.key] == true
end

function RT.dodge_on(a, d)
    if RT.own(a) then
        local t = cfg.own_dodge[a.key]
        return not (t and t[d.key] == false)
    end
    return cfg.dodge[d.key] == true
end

RT.tids = {}
function RT.threat_ids(key)
    local t = RT.tids[key]
    if t then return t end
    t = {}
    for _, id in ipairs(CFG.DEF_ORDER) do
        local e = RT.def_by_id[id]
        if not (e and e.no_vs and CFG[e.no_vs][key]) then t[#t + 1] = id end
    end
    RT.tids[key] = t
    return t
end

function RT.fix_order(key, list)
    local allowed, order, seen = {}, {}, {}
    for _, id in ipairs(RT.threat_ids(key)) do allowed[id] = true end
    for _, id in ipairs(list or SENSOR.none) do
        if allowed[id] and not seen[id] then order[#order + 1], seen[id] = id, true end
    end
    for _, id in ipairs(RT.threat_ids(key)) do
        if not seen[id] then order[#order + 1] = id end
    end
    return order
end

function RT.threat_order(a)
    if RT.own(a) then return cfg.own_order[a.key] or RT.threat_ids(a.key) end
    return (a and CFG.ORDER_VS[a.key]) or cfg.def_order
end

function RT.threat_on(a, id)
    if not RT.own(a) then return RT.def_enabled(id) end
    if id == "Hero Ability" then return true end
    local t = cfg.own_on[a.key]
    return not (t and t[id] == false)
end

function RT.own_text(key)
    local off = {}
    for _, id in ipairs(RT.threat_ids(key)) do
        if id ~= "Hero Ability" and cfg.own_on[key] and cfg.own_on[key][id] == false then off[#off + 1] = id end
    end
    for _, d in ipairs(CFG.DODGES) do
        if cfg.own_dodge[key] and cfg.own_dodge[key][d.key] == false then off[#off + 1] = HEROES[d.hero].name end
    end
    return fmt("%s | off: %s", table.concat(cfg.own_order[key] or RT.threat_ids(key), " > "),
        #off > 0 and table.concat(off, ", ") or "none")
end

function RT.alt_ready(a, det)
    for _, id in ipairs(RT.threat_order(a)) do
        if id ~= "Counterspell" and RT.threat_on(a, id) and RT.defense_ready(id, a, det) then return true end
    end
    return false
end

function RT.unstop_ready(a, det)
    for _, e in ipairs(CFG.DEFENSES) do
        if e.ult_ok and RT.threat_on(a, e.id) and RT.defense_ready(e.id, a, det) then return true end
    end
    return false
end

function RT.ult_unstop_ok(a, det)
    if not CFG.ULT_UNSTOP_HEROES[HERO_BY_ID[me.hero_id or ""] or ""] then return false end
    return RT.unstop_ready(a, det)
end

function RT.pick_defense(a, det)
    local cs = counterspell_state()
    local busy, fallback
    local ult_lock = (cfg.ult_protection and ult_busy) or RT.protect_why ~= nil
    local order = RT.threat_order(a)
    if RT.own(a) then
        RT.note_once("OWN " .. a.key, "own defenses: %s", RT.own_text(a.key))
    elseif order ~= cfg.def_order then
        RT.note_once("ORDER " .. a.key, "fixed defense order: %s", table.concat(order, " > "))
    end
    for _, id in ipairs(order) do
        local e = RT.def_by_id[id]
        if RT.threat_on(a, id) and not (ult_lock and not (e and e.ult_ok)) then
            if id == "Counterspell" then
                if cs == "ready" and melee_ready
                    and RT.hp_ok("Counterspell", "Counterspell") then
                    local blk = RT.blocked_why("parry")
                    if not blk then return "cs", nil, nil, cs end
                    RT.note_block("Counterspell", blk)
                end
            else
                if busy == nil then busy = RT.parry_active() end
                if not busy then
                    local d, ab = RT.defense_ready(id, a, det)
                    if d then return "dodge", d, ab, cs end
                    if id == "Hero Ability" and ab == "window" then fallback = true end
                end
            end
        end
    end
    if fallback then
        local d, ab = RT.my_dodge(a)
        if d then
            local k = d.name .. "|anyway"
            if not RT.block_seen[k] or now - RT.block_seen[k] >= 1 then
                RT.block_seen[k] = now
            end
            return "dodge", d, ab, cs
        end
    end
    return nil, nil, nil, cs
end

function RT.dodge_lead(t)
    if t.fire_at - now > CFG.DODGE_LEAD_MAX then return 0 end
    local kind, d = RT.pick_defense(t.ability, t.det)
    if kind ~= "dodge" then return 0 end
    return d.lead - (cfg.dodge_ms[d.key] or 0) / 1000
end

function RT.threat_shape(a, det)
    local sig = det and det.sig or SENSOR.none
    if sig.kind == "bullet" or sig.kind == "projectile" then return "line" end
    local aim_k = sig.aim or (a and a.aim)
    if aim_k == "shot" or aim_k == "collision" then return "line" end
    if aim_k == "facing" and ((a and a.width) or sig.width) then return "line" end
    return "area"
end

function RT.hull_reach(yaw, pitch, dist)
    local o, H = me.origin, CFG.SMART.hull
    local cp, up = max(0.05, cos(rad(pitch))), -sin(rad(pitch))
    local from = Vector(o.x, o.y, o.z + H.foot)
    local len = dist / cp
    local to = Vector(from.x + cos(rad(yaw)) * cp * len, from.y + sin(rad(yaw)) * cp * len, from.z + up * len)
    local ok, tr = pcall(function()
        return trace.hull(from, to, Vector(-H.r, -H.r, 0), Vector(H.r, H.r, H.h), LOS_TRACE.with, LOS_TRACE.exclude,
            LOS_TRACE.as, LOS_TRACE.object_set, LOS_TRACE.group, RT.no_stop, true)
    end)
    if not ok or not tr or type(tr.fraction) ~= "number" then return RT.free_dist(yaw, dist) end
    return tr.fraction * dist
end

function RT.free_dist(yaw, r)
    local o = me.origin
    local from = Vector(o.x, o.y, o.z + CFG.SMART.z)
    local to = Vector(from.x + cos(rad(yaw)) * r, from.y + sin(rad(yaw)) * r, from.z)
    local ok, tr = pcall(RT.trace, from, to)
    local f = ok and tr and tr.fraction or 1
    return f * r
end

function RT.caster_mod_remaining(det, name)
    local c = RT.caster_pos(det)
    if not c then return nil end
    for _, m in ipairs(try(c, "get_modifiers") or SENSOR.none) do
        if try(m, "get_name") == name then
            local rem = try(m, "get_remaining_duration")
            if type(rem) == "number" and rem > 0 then return rem end
        end
    end
    return nil
end

function RT.caster_pos(det)
    local c = (valid(det.caster) and det.caster) or (det.caster_handle and entity_list.by_handle(det.caster_handle))
    if not valid(c) and det.ability and det.ability.hero ~= CFG.ITEM_HERO then c = nearest_enemy_of(det.ability.hero) end
    return valid(c) and c or nil, valid(c) and try(c, "get_origin") or nil
end

function RT.threat_zone(a, det)
    local o, S = me.origin, CFG.SMART
    local tn = cfg.tune[a.key] or SENSOR.none
    local c, cpos = RT.caster_pos(det)
    local shape = RT.threat_shape(a, det)
    if shape == "line" then
        local src = cpos or det.origin
        if not src then return nil end
        local dv, ux, uy = det.dir, nil, nil
        if dv and dv.x * dv.x + dv.y * dv.y > 1e-4 then ux, uy = dv.x, dv.y else ux, uy = o.x - src.x, o.y - src.y end
        local l = sqrt(ux * ux + uy * uy)
        if l < 1 then return nil end
        ux, uy = ux / l, uy / l
        local hw = (tn.width or S.line_w) / 2 + S.body
        return { shape = "line", center = src, inside = function(p)
            local dx, dy = p.x - src.x, p.y - src.y
            return dx * ux + dy * uy > -S.body and math.abs(dy * ux - dx * uy) < hw
        end }
    end
    local center = (det.fixed_origin and det.origin) or (valid(det.follow) and try(det.follow, "get_origin")) or cpos or det.origin
    if not center then return nil end
    local r = (tn.damage_radius and (tn.damage_radius + grow_r(a))) or tn.range or S.area_r
    r = r + S.body
    local fov = ((det.sig and det.sig.aim) or a.aim) == "facing" and tn.fov or nil
    local yaw
    if fov and c then
        local ok, y = pcall(RT.eye_yaw, c)
        yaw = ok and y or nil
        if not yaw then local ang = try(c, "get_angles"); yaw = ang and ang.yaw end
    end
    return { shape = (fov and yaw) and "cone" or "circle", center = center, inside = function(p)
        local dx, dy = p.x - center.x, p.y - center.y
        if dx * dx + dy * dy > r * r then return false end
        if fov and yaw then return math.abs((deg(math.atan(dy, dx)) - yaw + 540) % 360 - 180) <= fov / 2 + S.cone_pad end
        return true
    end }
end

function RT.dodge_range(d, ab)
    local base = d.range or 400
    for _, get in ipairs({ function() return ab:get_cast_range() end,
                           function() return ab:get_scaled_property("AbilityCastRange") end }) do
        local ok, v = pcall(get)
        if ok and type(v) == "number" and v >= base * 0.5 and v <= base * 4 then return v end
    end
    return base
end

function RT.homing_src(det)
    if not (det and det.proj_handle and det.sig and det.sig.homing) then return nil end
    local ent = entity_list.by_handle(det.proj_handle)
    local pos = (valid(ent) and try(ent, "get_origin")) or det.origin
    if not pos then return nil end
    local ok, sp = pcall(RT.field, ent, "m_flProjectileSpeed")
    local speed = ok and type(sp) == "number" and sp > 1 and sp or nil
    if not speed then
        local tr = proj_track[det.proj_handle]
        local v = (tr and tr.vel) or det.dir
        speed = v and sqrt(v.x * v.x + v.y * v.y + v.z * v.z) or 0
    end
    if speed < CFG.APPROACH_MIN_SPEED then return nil end
    return { pos = pos, speed = speed }
end

function RT.window_arrival(d, src, yaw, pitch, path, lag)
    local W, o, body = CFG.WINDOW, me.origin, RT.homing_radius(src.speed)
    local px, py, pz, v = src.pos.x, src.pos.y, src.pos.z, src.speed
    local walk = RT.my_vel() or Vector(0, 0, 0)
    local cp = cos(rad(pitch))
    local ux, uy, uz = cos(rad(yaw)) * cp, sin(rad(yaw)) * cp, -sin(rad(pitch))
    local mv = d.speed or 0
    local t0 = lag + (d.move_at or d.win[1])
    local t1 = mv > 0 and t0 + path / mv or t0
    local t = 0
    while t <= W.horizon do
        local sd = t <= t0 and 0 or (min(t, t1) - t0) * mv
        local tw = min(t, t0)
        local dx, dy, dz = o.x + walk.x * tw + ux * sd - px, o.y + walk.y * tw + uy * sd - py, o.z + uz * sd - pz
        local l = sqrt(dx * dx + dy * dy + dz * dz)
        if l <= body + v * W.step then return t + max(0, l - body) / v end
        local k = v * W.step / l
        px, py, pz = px + dx * k, py + dy * k, pz + dz * k
        t = t + W.step
    end
    return nil
end

function RT.window_fit(d, src, yaw, pitch, path, aimed)
    if not (d.win and src) then return true end
    local lag = aimed and CFG.WINDOW.aim or 0
    local t = RT.window_arrival(d, src, yaw, pitch, path, lag)
    return t ~= nil and t >= lag + d.win[1] and t <= lag + d.win[2] - CFG.WINDOW.pad, t and t - lag
end

function RT.fixed_dir(d)
    local dir = d.dirs and CFG.DIRS[d.dirs][(cfg.dir[d.key] or 0) + 1]
    if RT.smart_mode(d) then dir = d.dirs == "full" and CFG.DIRS.full[2] or CFG.DIRS.flat[1] end
    if dir and type(dir[2]) == "number" then return (RT.cam_yaw or 0) + dir[3], dir[2], true end
    return RT.cam_yaw or 0, 0, false
end

function RT.fixed_path(d, ab, yaw, pitch)
    local range = ab and RT.dodge_range(d, ab) or d.range or 400
    local cp = cos(rad(math.abs(pitch)))
    local horiz = range * cp
    return min(RT.free_dist(yaw, horiz), horiz) / max(0.05, cp)
end

function RT.window_ok(d, ab, a, det)
    local src = RT.homing_src(det)
    if not src then return true end
    local mode = RT.smart_mode(d)
    local lo, hi
    if mode then
        local plan, plo, phi = RT.smart_plan(d, a, det, mode, ab)
        if plan then return true end
        lo, hi = plo, phi
    end
    local yaw, pitch, aimed = RT.fixed_dir(d)
    local fit, t = RT.window_fit(d, src, yaw, pitch, RT.fixed_path(d, ab, yaw, pitch), aimed)
    if fit then return true end
    if t then lo, hi = min(lo or t, t), max(hi or t, t) end
    local k = d.name .. "|window"
    if not RT.block_seen[k] or now - RT.block_seen[k] >= 1 then
        RT.block_seen[k] = now
    end
    return false
end

function RT.aim_reach(yaw, pitch, range)
    local o = me.origin
    local back, h = RT.cam_back or 0, RT.cam_h or CFG.SMART.eye
    local ux, uy = cos(rad(yaw)), sin(rad(yaw))
    local cp, up = max(0.05, cos(rad(pitch))), -sin(rad(pitch))
    local from = Vector(o.x, o.y, o.z + h + min(80, back * up / cp))
    local len = range / cp
    local to = Vector(from.x + ux * cp * len, from.y + uy * cp * len, from.z + up * len)
    local ok, tr = pcall(RT.trace, from, to)
    local f = ok and tr and tr.fraction or 1
    return f * range
end

function RT.indoor()
    if RT.indoor_t == now then return RT.indoor_v end
    local o, S = me.origin, CFG.SMART
    local hits, roof = 0, nil
    for _, off in ipairs(S.roof_probe) do
        local from = Vector(o.x + off[1], o.y + off[2], o.z + S.head)
        local ok, tr = pcall(RT.trace, from, Vector(from.x, from.y, from.z + S.roof))
        if ok and tr and type(tr.fraction) == "number" and tr.fraction < 1 then
            hits = hits + 1
            local h = S.head + tr.fraction * S.roof
            if not roof or h < roof then roof = h end
        end
    end
    RT.indoor_t, RT.indoor_v = now, hits >= 2
    RT.roof_v = RT.indoor_v and roof or nil
    return RT.indoor_v
end

function RT.dodge_reach(d, yaw, range)
    local S = CFG.SMART
    local p0 = S.pitch[d.dirs] or 0
    local list = S.pitches[d.dirs] or { p0 }
    local roofed = #list > 1 and RT.indoor() and RT.roof_v
    if roofed then
        local alt = RT.roof_v - S.hull.foot + S.roof_margin
        for _, dh in ipairs(S.up_at) do
            local pu = -deg(math.atan(alt, dh))
            local horiz = range * cos(rad(math.abs(pu)))
            if horiz >= dh then
                local r = min(RT.hull_reach(yaw, pu, horiz), horiz, RT.aim_reach(yaw, pu, range))
                if r >= dh and r >= horiz * S.min then return r, pu, horiz, true end
            end
        end
        list = { 0, -10, -25 }
    end
    local best_r, best_p, best_h
    for i, pt in ipairs(list) do
        local horiz = range * cos(rad(math.abs(pt)))
        local r = min(RT.hull_reach(yaw, pt, horiz), horiz, RT.aim_reach(yaw, pt, range))
        if not best_r or r > best_r * 1.05 then best_r, best_p, best_h = r, pt, horiz end
        if i == 1 and r >= horiz * S.open then break end
    end
    return best_r, best_p, best_h
end

function RT.smart_plan(d, a, det, mode, ab, nowin)
    local o, S = me.origin, CFG.SMART
    if not o or not a or not det then return nil end
    det.plans = det.plans or {}
    local key = (d.key or d.id) .. "|" .. mode .. (nowin and "|nw" or "")
    local cached = det.plans[key]
    if cached and cached.t == now then return cached.plan, cached.lo, cached.hi end
    local src = not nowin and d.win and RT.homing_src(det)
    local lo, hi
    local z = RT.threat_zone(a, det)
    local _, enemy = RT.caster_pos(det)
    enemy = enemy or (z and z.center)
    local range = ab and RT.dodge_range(d, ab) or d.range or 400
    local cands = {}
    local steps = RT.indoor() and S.steps_indoor or S.steps
    for i = 0, steps - 1 do cands[#cands + 1] = i * 360 / steps end
    if z then cands[#cands + 1] = deg(math.atan(o.y - z.center.y, o.x - z.center.x)) end
    if enemy then cands[#cands + 1] = deg(math.atan(enemy.y - o.y, enemy.x - o.x)) end
    local best_out, best_any
    for _, yaw in ipairs(cands) do
        local reach, pitch, horiz, roof = RT.dodge_reach(d, yaw, range)
        local fit, arr = true, nil
        if reach >= horiz * S.min then
            fit, arr = RT.window_fit(d, src, yaw, pitch, reach / max(0.05, cos(rad(math.abs(pitch)))), true)
            if arr then lo, hi = min(lo or arr, arr), max(hi or arr, arr) end
        end
        if reach >= horiz * S.min and fit then
            local land = Vector(o.x + cos(rad(yaw)) * reach, o.y + sin(rad(yaw)) * reach, o.z)
            local de = enemy and sqrt((land.x - enemy.x) ^ 2 + (land.y - enemy.y) ^ 2) or 0
            local score = (mode == "engage" and -de or de) + reach * S.reach_w + (roof and S.roof_bonus or 0)
            if src and arr then score = min(arr - d.win[1], d.win[2] - arr) * 1e5 + score end
            local cand = { yaw = yaw, pitch = pitch, de = de, score = score, reach = reach, arr = arr, roof = roof }
            if src or roof or not z or not z.inside(land) then
                if not best_out or score > best_out.score then best_out = cand end
            elseif not best_any or score > best_any.score then
                best_any = cand
            end
        end
    end
    local plan
    if best_out then
        plan = { yaw = best_out.yaw, pitch = best_out.pitch, out = true, label = fmt("%s (%s, out, %.0fu from him, range %.0fu, reach %.0fu)",
            mode == "engage" and "Smart Engage" or "Smart Dodge", z and z.shape or "?", best_out.de, range, best_out.reach) }
    elseif best_any and not d.escape then
        plan = { yaw = best_any.yaw, pitch = best_any.pitch, out = false, label = fmt("%s (%s, still inside, %.0fu from him, range %.0fu, reach %.0fu)",
            mode == "engage" and "Smart Engage" or "Smart Dodge", z and z.shape or "?", best_any.de, range, best_any.reach) }
    end
    local pick = best_out or (not d.escape and best_any) or nil
    if plan then plan.label = plan.label .. fmt(", camera %.0fu up %.0fu back%s", RT.cam_h or CFG.SMART.eye, RT.cam_back or 0,
        pick and pick.roof and fmt(", out through the roof (%.0fu up)", RT.roof_v or 0)
        or (d.dirs == "full" and RT.indoor() and ", indoor: flat" or "")) end
    if plan and src then
        plan.label = plan.label .. fmt(", hit %.2fs after the cast, inside %.2f-%.2fs", pick.arr or -1, d.win[1], d.win[2])
    end
    det.plans[key] = { t = now, plan = plan, lo = lo, hi = hi }
    return plan, lo, hi
end

function RT.smart_mode(d)
    local dir = d.dirs and CFG.DIRS[d.dirs][(cfg.dir[d.key] or 0) + 1]
    return dir and (dir[2] == "smart" or dir[2] == "engage") and dir[2] or nil
end

function RT.aim_kind()
    return CFG.AIM_MODES[(cfg.aim_mode or 0) + 1] or CFG.AIM_MODES[1]
end

function RT.warp_step(cmd)
    local w = RT.warp
    if not w or not me.pawn then RT.warp = nil; return end
    local m = RT.aim_kind()
    local okt, atype = pcall(function() return aim.type[m.type] end)
    local ang = Angle(w.pitch, w.yaw, 0)
    local ok, st = pcall(function()
        return cmd:aim({ aim_angle = ang, aim_type = (okt and atype) or 2, smooth = m.smooth, ability_ent = w.ab })
    end)
    if w.cast_at then
        if now - w.cast_at >= (w.hold or w.d.hold or CFG.WARP_AIM_HOLD) then RT.warp = nil end
        return
    end
    if w.pre then
        if now > (w.fire_at or 0) + CFG.PREAIM_DROP then
            RT.warp = nil
        end
        return
    end
    local ready = ok and st == aim.status.READY
    if ready or not ok or now - w.t >= (m.smooth and CFG.AIM_SMOOTH_WAIT or CFG.WARP_AIM_WAIT) then
        if not ready and m.type ~= "SILENT" then
            pcall(function() return cmd:aim({ aim_angle = ang, aim_type = aim.type.SILENT, ability_ent = w.ab }) end)
            w.fell_back = true
        end
        local alt = RT.dodge_alt(w.d)
        local okc = HERO_LIB and HERO_LIB.cast_ability and pcall(HERO_LIB.cast_ability, cmd, me.pawn, w.ab, alt)
        if not okc and w.d.slot then cmd:press(InputBitMask_t["IN_ABILITY" .. w.d.slot] | (alt and InputBitMask_t.IN_ALT_CAST or 0)) end
        w.cast_at = now
        RT.dodge_check = { d = w.d, ab = w.ab, at = now + CFG.DODGE_CHECK,
            how = okc and "cast_ability" or (w.d.slot and "button" or "FAILED") }
    end
end

function RT.face_dir(det)
    local o = me.origin
    if not o or not det or not RT.cam_yaw then return nil end
    local _, src = RT.caster_pos(det)
    src = src or det.origin
    if not src then return nil end
    local dx, dy = src.x - o.x, src.y - o.y
    local hd = sqrt(dx * dx + dy * dy)
    if hd < 1 then return nil end
    local yaw = deg(math.atan(dy, dx))
    local off = math.abs((yaw - RT.cam_yaw + 540) % 360 - 180)
    if off <= CFG.FACE.min then return nil, off end
    local F = CFG.FACE
    local pitch = math.floor(max(-F.pitch, min(F.pitch, -deg(math.atan((src.z + 40) - (o.z + 64), hd)))) + 0.5)
    return yaw, pitch, off
end

function RT.aim_plan(d, ab, t)
    if d.face and cfg.face[d.key] and t and t.det then
        local fy, fp, off = RT.face_dir(t.det)
        if fy then return fp, fy, fmt("Face the Attacker (was %.0f deg away)", off), CFG.FACE.hold end
    end
    local dir = d.dirs and CFG.DIRS[d.dirs][(cfg.dir[d.key] or 0) + 1]
    local yaw
    local mode = RT.smart_mode(d)
    if mode then
        local plan = RT.smart_plan(d, t and t.ability, t and t.det, mode, ab)
        if not plan and d.win and t then plan = RT.smart_plan(d, t.ability, t.det, mode, ab, true) end
        if plan then
            dir, yaw = { plan.label, plan.pitch or CFG.SMART.pitch[d.dirs], 0 }, plan.yaw
        else
            dir = d.dirs == "full" and CFG.DIRS.full[2] or CFG.DIRS.flat[1]
        end
    end
    if dir and dir[2] then return dir[2], yaw or ((RT.cam_yaw or 0) + dir[3]), dir[1] end
end

function RT.preaim(cmd, list)
    if RT.warp then return end
    for _, t in ipairs(list) do
        local due = t.fire_at - RT.dodge_lead(t)
        if due > now and due - now <= CFG.PREAIM_AHEAD then
            local kind, d, ab = RT.pick_defense(t.ability, t.det)
            if kind == "dodge" and RT.aim_kind().pre then
                local pitch, yaw, label = RT.aim_plan(d, ab, t)
                if pitch then
                    RT.warp = { d = d, ab = ab, t = now, pitch = pitch, yaw = yaw, dir = label,
                        pre = true, fire_at = due }
                    return
                end
            end
        end
    end
end

function RT.dodge_alt(d)
    if d.alt and cfg.alt[d.key] then
        return true
    end
    return nil
end

function RT.cast_dodge(cmd, d, ab, t)
    local w = RT.warp
    if w and w.pre and w.d == d then
        w.pre, w.fire_at = nil, nil
        RT.dodge_until, RT.dodge_name = now + d.cover, d.name
        return
    end
    local pitch, yaw, label, hold = RT.aim_plan(d, ab, t)
    if pitch then
        RT.warp = { d = d, ab = ab, t = now, pitch = pitch, yaw = yaw, dir = label, hold = hold }
        RT.dodge_until, RT.dodge_name = now + d.cover, d.name
        return
    end
    local alt = RT.dodge_alt(d)
    local ok = HERO_LIB and HERO_LIB.cast_ability and pcall(HERO_LIB.cast_ability, cmd, me.pawn, ab, alt)
    if not ok and d.slot then cmd:press(InputBitMask_t["IN_ABILITY" .. d.slot] | (alt and InputBitMask_t.IN_ALT_CAST or 0)) end
    if not d.filter then RT.dodge_until, RT.dodge_name = now + d.cover, d.name end
    RT.dodge_check = { d = d, ab = ab, at = now + CFG.DODGE_CHECK,
        how = ok and "cast_ability" or (d.slot and "button" or "FAILED (no cast_ability for items)") }
end

function RT.dodge_verify()
    local c = RT.dodge_check
    if not c or now < c.at then return end
    RT.dodge_check = nil
    local cd = RT.cooldown_left(c.ab)
    local okc, casting = pcall(HERO_LIB.is_ability_in_cast_delay, c.ab)
    local okr, ready = pcall(HERO_LIB.is_ability_ready, c.ab)
end

local function update_melee_parry()
    local ab = try(me.pawn, "get_ability", MELEE_PARRY_ABILITY)
    if not ab then melee_ready = true; return end
    local len = try(ab, "get_scaled_property", "AbilityCooldown")
    if type(len) == "number" and len > 0.1 then parry_cd = len + 0.05 end
    local cd = try(ab, "get_cooldown")
    local was = melee_ready
    melee_ready = (cd == nil) or ability_ready(ab)
    if melee_ready and not was then
        for k, t in pairs(ability_cd_until) do
            if t > now then ability_cd_until[k] = now end
        end
    end
end

local function update_latency()
    local K = CFG.PING
    if RT.ping_t and now >= RT.ping_t and now - RT.ping_t < K.every then return end
    RT.ping_t = now
    local pnl = RT.ping_pnl
    if pnl and try(pnl, "is_valid") ~= true then pnl = nil end
    if not pnl and (RT.ping_find == nil or now < RT.ping_find or now - RT.ping_find >= K.find_every) then
        RT.ping_find = now
        local okp, p = pcall(panorama.get_panel_by_id, K.panel)
        pnl = okp and p or nil
    end
    RT.ping_pnl = pnl
    local rtt, src = nil, "none"
    if pnl and try(pnl, "is_visible") == true then
        local txt = try(pnl, "get_text")
        local n = type(txt) == "string" and tonumber(txt:match("%d+"))
        if n then rtt, src = n / 1000, "hud" end
    end
    local okc, c = pcall(entity_list.local_controller)
    local okb, tb = pcall(RT.field, c, "m_nTickBase")
    local okt, tc = pcall(global_vars.tickcount)
    local oki, ipt = pcall(global_vars.interval_per_tick)
    if okc and okb and type(tb) == "number" and okt and type(tc) == "number" and oki and type(ipt) == "number" and ipt > 0 then
        local d = tb - tc
        if d >= 0 and d <= K.tick_max then
            local w = RT.tick_win or {}
            RT.tick_win = w
            w[#w + 1] = d
            if #w > K.tick_samples then table.remove(w, 1) end
            local s = {}
            for i = 1, #w do s[i] = w[i] end
            table.sort(s)
            RT.tick_est = s[max(1, math.ceil(#s * K.tick_pct))]
            if not rtt then rtt, src = max(RT.tick_est - K.tick_base, 0) * ipt, "ticks" end
        end
    end
    RT.ping, RT.ping_src = rtt or 0, src
    ping_lead = min(max(RT.ping * CFG.LATENCY_SCALE, CFG.LATENCY_MIN), CFG.LATENCY_MAX)
end

RT.my_ult_mods = {}

function RT.note_my_mod(name)
    local un = me.ult_name
    if not (un and un ~= "" and name:sub(1, #un + 1) == un .. "/") then return end
    if now - (me.ult_cast_t or -1e9) > CFG.ULT_CAST_LINK then return end
    RT.my_ult_mods[name] = now
end

function RT.ult_cast_why(ab)
    if HERO_LIB.is_ability_in_cast_delay(ab) then return "cast delay" end
    if HERO_LIB.is_channeling_ability(ab) then return "channeling" end
end

local function ult_busy_reason()
    local p = me.pawn
    local slot4 = (EAbilitySlots_t and EAbilitySlots_t.ESlot_Signature_4) or 3
    local ab = try(p, "get_ability_by_slot", slot4)
    local ult_h = ab and try(ab, "get_handle")
    me.ult_name = ab and try(ab, "get_name") or me.ult_name
    local why
    for _, fn in ipairs(CFG.ULT_CAST_FNS) do
        if not why and HERO_LIB and HERO_LIB[fn] then
            local ok, r = pcall(HERO_LIB[fn], p)
            if ok and r == true then why = fn end
        end
    end
    if ab then
        local cd = try(ab, "get_cooldown")
        if type(cd) == "number" then
            if cd > 0 and (me.ult_cd_prev or 0) <= 0 then me.ult_cast_t = now end
            me.ult_cd_prev = cd
        end
        if not why then
            local ok, r = pcall(RT.ult_cast_why, ab)
            if ok and r then why = r end
        end
        if not why then
            local ok2, tog = pcall(RT.field, ab, "m_bToggleState")
            if ok2 and tog == true then why = "toggled on" end
        end
    end
    if why then me.ult_cast_t = now; return why end
    local un = me.ult_name
    local pre = un and un ~= "" and un .. "/"
    for _, m in ipairs(try(p, "get_modifiers") or SENSOR.none) do
        local name = try(m, "get_name") or ""
        local seen = RT.my_ult_mods[name]
        if seen and now - seen <= CFG.ULT_MOD_MAX then return "effect " .. name end
        local left = try(m, "get_remaining_duration")
        if left and left > 0 and left <= CFG.ULT_MOD_MAX then
            local mab = try(m, "get_ability")
            local mh = mab and try(mab, "get_handle")
            if (ult_h and mh == ult_h)
                or (not mh and pre and name:sub(1, #pre) == pre) then
                return "effect " .. name
            end
        end
    end
    return nil
end

local function update_ult_busy()
    local why
    if cfg.ult_protection and cfg.act.protect ~= false and me.pawn and CFG.ULT_PROTECT_HEROES[HERO_BY_ID[me.hero_id or ""] or ""] then
        local ok, r = pcall(ult_busy_reason)
        why = ok and r or nil
    end
    if why then me.ult_busy_t = now end
    local was = ult_busy
    ult_busy = why ~= nil or (cfg.ult_protection and now - (me.ult_busy_t or -1e9) <= CFG.ULT_GRACE) or false
    me.ult_why = why
end

function RT.no_stop() return false end
function RT.trace(a, b)
    return trace.line(a, b, LOS_TRACE.with, LOS_TRACE.exclude, LOS_TRACE.as, LOS_TRACE.object_set, LOS_TRACE.group, RT.no_stop)
end

local function has_los(from, near)
    if dist3(from, me.origin) < (near or CFG.LOS_NEAR) then return true end
    local o = me.origin
    local ok, clear = pcall(function()
        local function ray(h)
            local tr = RT.trace(Vector(o.x, o.y, o.z + h), Vector(from.x, from.y, from.z + h))
            return tr ~= nil and tr.fraction > 0.95
        end
        return ray(50) or ray(80)
    end)
    if not ok then return true end
    return clear
end

function RT.point_los(p)
    local o = me.origin
    local ok, clear = pcall(function()
        local function ray(h)
            local tr = RT.trace(Vector(p.x, p.y, p.z), Vector(o.x, o.y, o.z + h))
            return tr ~= nil and tr.fraction > 0.97
        end
        return ray(40) or ray(70)
    end)
    if not ok then return true end
    return clear
end

local function ability_dist(a, from)
    local dx, dy, dz = me.origin.x - from.x, me.origin.y - from.y, me.origin.z - from.z
    local h = sqrt(dx * dx + dy * dy)
    if a.flat then return h, h, dz end
    return sqrt(h * h + dz * dz), h, dz
end

local function floor_between(from)
    local o = me.origin
    if math.abs(o.z - from.z) < CFG.FLOOR_MIN_DZ then return false end
    local ok, blocked = pcall(function()
        local function column(x, y)
            local tr = RT.trace(Vector(x, y, from.z + 20), Vector(x, y, o.z + 40))
            return tr ~= nil and tr.fraction < 0.95
        end
        return column(o.x, o.y) and column(from.x, from.y)
    end)
    return ok and blocked
end

function RT.ground_path(from, gp, ux, uy, left, vz0)
    local o = me.origin
    local speed, grav, dt = gp.speed or 1400, gp.gravity or 800, gp.dt or 0.03
    local climb, half, tall, m = gp.climb or 45, gp.half or 125, gp.tall or 70, gp.match or 30
    local ok, pass, why, th = pcall(function()
        local function line(ax, ay, az, bx, by, bz)
            return RT.trace(Vector(ax, ay, az), Vector(bx, by, bz))
        end
        local function ground(x, y, top)
            local tr = line(x, y, top, x, y, top - 3000)
            if tr and tr.fraction < 1 and tr.hit_pos then return tr.hit_pos.z end
            return nil
        end
        local x, y = from.x, from.y
        local gz0 = ground(x, y, from.z + 30)
        local z, vz, air, t, closest = gz0 or from.z, 0, false, 0, nil
        if gz0 and from.z - gz0 > climb then z, vz, air = from.z, vz0 or 0, true end
        while t < (gp.max_time or 2.5) and (air or left > 0) do
            local nx, ny = x + ux * speed * dt, y + uy * speed * dt
            local h = air and 30 or climb
            local tr = line(x, y, z + h, nx, ny, z + h)
            if tr and tr.fraction < 1 then
                return false, fmt("cart hits a wall %.0fu ahead%s", t * speed + speed * dt * tr.fraction, air and " (falling)" or "")
            end
            local gz = ground(nx, ny, z + h)
            local nz = z
            if air then
                vz = vz - grav * dt
                nz = z + vz * dt
                if gz and nz <= gz then nz, air, vz = gz, false, 0 end
            elseif gz and gz < z - climb then
                air = true
            elseif gz then
                nz = gz
            end
            if not air then left = left - speed * dt end
            local sx, sy = nx - x, ny - y
            local s2 = sx * sx + sy * sy
            local k = s2 > 0 and max(0, min(1, ((o.x - x) * sx + (o.y - y) * sy) / s2)) or 0
            local lat = sqrt((o.x - x - sx * k) ^ 2 + (o.y - y - sy * k) ^ 2)
            if lat <= half then
                local cz = z + (nz - z) * k
                if cz <= o.z + 90 + m and cz + tall >= o.z - m then return true, nil, t + dt * k end
                local dz = cz - o.z
                if not closest or math.abs(dz) < math.abs(closest) then closest = dz end
            end
            x, y, z, t = nx, ny, nz, t + dt
        end
        if closest then
            return false, fmt("cart passes %.0fu %s me", math.abs(closest), closest > 0 and "over" or "under")
        end
        return false, "cart path misses me"
    end)
    if not ok then return true end
    return pass, why, th
end

function RT.path_blocked(from, r, e, along, h, g, reach)
    local stop = along - (reach or CFG.HULL_FRONT)
    if stop <= 0 then return nil end
    local ux, uy, zs = cos(r), sin(r), e + (h - e) * stop / along
    local ok, frac = pcall(function()
        local tr = RT.trace(Vector(from.x, from.y, e - g), Vector(from.x + ux * stop, from.y + uy * stop, zs - g))
        return tr and tr.fraction
    end)
    if ok and type(frac) == "number" and frac < 1 then return along - stop * frac end
    return nil
end

function RT.vertical_ok(a, caster, from, r, src, shot_pitch)
    local vt = a.vertical
    local pitch = vt and (shot_pitch or (src == "eye" and valid(caster) and RT.enemy_pitch(caster)))
    if not pitch then return true end
    if not shot_pitch and vt.aim_bias then pitch = pitch + vt.aim_bias end
    local eye = shot_pitch and 0 or (vt.eye or 90)
    local along = (me.origin.x - from.x) * cos(r) + (me.origin.y - from.y) * sin(r)
    if along <= 0 then return true end
    if vt.cone then
        local e = from.z + eye
        local a_lo = deg(math.atan(me.origin.z - e, along))
        local a_hi = deg(math.atan(me.origin.z + (vt.body or 90) - e, along))
        local el = -pitch
        if el >= a_lo - vt.cone and el <= a_hi + vt.cone then return true end
        return false, fmt("aim %.0f deg up, my body is %.0f..%.0f deg (cone +-%d)", el, a_lo, a_hi, vt.cone)
    end
    if vt.body then
        local el = -rad(pitch)
        local c, sn = cos(el), math.sin(el)
        local e = from.z + eye
        local h = e + along * sn / max(c, 1e-3)
        local lo, hi = me.origin.z, me.origin.z + vt.body
        local before = vt.ground and RT.path_blocked(from, r, e, along, h, vt.ground - (vt.below_extra or 0), vt.reach)
        if before then
            return false, fmt("path hits the ground/wall %.0fu before me (%.0f over my feet, pitch %.1f)", before, h - lo, pitch)
        end
        if h >= lo and h <= hi then return true end
        local q = h > hi and hi or lo
        local miss = math.abs(along * sn - (q - e) * c)
        if miss <= vt.radius + (h < lo and (vt.below_extra or 0) + (vt.margin_below or 0) or 0) then return true end
        if vt.floor and h < lo and math.abs(me.origin.z - from.z) <= vt.floor then return true end
        return false, fmt("aim misses my body by %.0f (> %d; passes %.0f %s my %s, pitch %.0f)", miss, vt.radius,
            math.abs(h - q), h > hi and "over" or "under", h > hi and "head" or "feet", pitch)
    end
    local dz = from.z + eye - along * math.tan(rad(pitch)) - me.origin.z
    local extra = vt.spread and along * math.tan(rad(vt.spread)) or 0
    if dz > vt.above + extra or dz < -(vt.below + extra) then
        return false, fmt("aim height %.0f over my feet (allowed -%.0f..%.0f, pitch %.0f)", dz, vt.below + extra,
            vt.above + extra, pitch)
    end
    return true
end

function RT.eye_pitch(ent)
    local eye = ent.m_angEyeAngles
    if eye == nil or type(eye) == "number" then return nil end
    return type(eye.pitch) == "number" and eye.pitch or nil
end
function RT.enemy_pitch(ent)
    local ok, p = pcall(RT.eye_pitch, ent)
    if ok and p then
        p = (p + 180) % 360 - 180
        return max(-89, min(89, p))
    end
    return nil
end

function RT.eye_yaw(ent)
    local eye = ent.m_angEyeAngles
    if eye == nil or type(eye) == "number" then return nil end
    local y, p = eye.yaw, eye.pitch
    if type(y) ~= "number" or (y == 0 and (p == 0 or p == nil)) then return nil end
    return y
end
local function enemy_yaw(ent)
    local ok, yaw = pcall(RT.eye_yaw, ent)
    if ok and yaw then return yaw, "eye" end
    local ang = try(ent, "get_angles")
    if ang and type(ang.yaw) == "number" then return ang.yaw, "abs" end
    return nil, nil
end

function RT.target_pick_ok(det, a, reach)
    local tp = det.sig.target_pick or a.target_pick
    local c = det.caster
    local o = valid(c) and try(c, "get_origin")
    local yaw = c and enemy_yaw(c)
    if not o or not yaw then return true end
    local rng = reach or (det.sig.target_pick and tp.range) or cfg.tune[a.key].range or tp.range
    local function off(p)
        local dx, dy = p.x - o.x, p.y - o.y
        local diff = (deg(math.atan(dy, dx)) - yaw + 540) % 360 - 180
        return math.abs(diff), sqrt(dx * dx + dy * dy)
    end
    local my_ang = off(me.origin)
    if my_ang > tp.cone then return false, fmt("aim %.0f deg away from me > cone %d", my_ang, tp.cone) end
    for _, pawn in ipairs(entity_list.by_class_name("C_CitadelPlayerPawn", entity_list.team_filter.friend) or {}) do
        local po = valid(pawn) and try(pawn, "get_handle") ~= me.handle and try(pawn, "is_alive") == true
            and try(pawn, "get_origin")
        if po then
            local ang, d = off(po)
            if (not rng or d <= rng) and ang < my_ang - (tp.tie or 0) then
                return false, fmt("ally closer to his aim (%.0f deg, %.0fu) than me (%.0f deg)", ang, d, my_ang)
            end
        end
    end
    return true
end

function RT.aim_landing(spec, pawn, walls)
    local o = valid(pawn) and try(pawn, "get_origin")
    local yaw, src = enemy_yaw(pawn)
    local pitch = RT.enemy_pitch(pawn)
    if not o or not yaw or src ~= "eye" or not pitch then return nil end
    local pr, yr = rad(pitch), rad(yaw)
    local vx, vy, vz = cos(pr) * cos(yr) * spec.speed, cos(pr) * sin(yr) * spec.speed, -math.sin(pr) * spec.speed + (spec.up or 0)
    local sp = sqrt(vx * vx + vy * vy + vz * vz)
    local fw = spec.forward or 0
    return ballistic_impact({ speed = sp, gravity = spec.gravity },
        Vector(o.x + cos(yr) * fw, o.y + sin(yr) * fw, o.z + (spec.eye or 90)), Vector(vx / sp, vy / sp, vz / sp), walls)
end

local function in_cone(from, dx, dy, fov)
    local tx, ty = me.origin.x - from.x, me.origin.y - from.y
    local tl, dl = sqrt(tx * tx + ty * ty), sqrt(dx * dx + dy * dy)
    if tl < CFG.FACING_MIN_DIST or dl < 1e-6 then return true, nil end
    local c = (dx * tx + dy * ty) / (tl * dl)
    if c > 1 then c = 1 elseif c < -1 then c = -1 end
    return c >= cos(rad(fov / 2)), deg(acos(c))
end

local function in_line(from, dx, dy, width, back)
    local tx, ty = me.origin.x - from.x, me.origin.y - from.y
    if sqrt(tx * tx + ty * ty) < CFG.LINE_MIN_DIST then return true, 0 end
    if tx * dx + ty * dy < -(back or 0) then return false, nil end
    local lateral = math.abs(tx * dy - ty * dx)
    return lateral <= width / 2, lateral
end

local function ability_fov(a) return (cfg.tune[a.key].fov or CFG.FOV_DEFAULT) + RT.grow_ang(a) end

local function collision_miss(from, vel)
    local vl = sqrt(vel.x * vel.x + vel.y * vel.y + vel.z * vel.z)
    local vx, vy, vz = vel.x / vl, vel.y / vl, vel.z / vl
    local tx, ty, tz = me.origin.x - from.x, me.origin.y - from.y, me.origin.z - from.z
    local along = tx * vx + ty * vy + tz * vz
    if along < 0 then return math.huge end
    local cx, cy, cz = from.x + vx * along - me.origin.x, from.y + vy * along - me.origin.y, from.z + vz * along - me.origin.z
    return sqrt(cx * cx + cy * cy + cz * cz)
end

local function segment_dist(a, b, p)
    local vx, vy, vz = b.x - a.x, b.y - a.y, b.z - a.z
    local wx, wy, wz = p.x - a.x, p.y - a.y, p.z - a.z
    local l2 = vx * vx + vy * vy + vz * vz
    local k = l2 > 0 and max(0, math.min(1, (wx * vx + wy * vy + wz * vz) / l2)) or 0
    local dx, dy, dz = wx - vx * k, wy - vy * k, wz - vz * k
    return sqrt(dx * dx + dy * dy + dz * dz), k * sqrt(l2)
end

local function cast_key(a, det) return a.key .. "|" .. tostring(det.caster_handle) end

local function reject_facing(angle, src, fov)
    return false, fmt("facing %s > %.0f (FOV %d, %s)", angle and fmt("%.0f", angle) or "?", fov / 2, fov, src or "?")
end

function RT.line_width(a, o)
    local width = cfg.tune[a.key].width
    if width and not (a.grow and a.grow.no_width) then width = width + 2 * grow_r(a) end
    if width then width = width + RT.grow_fan(a, o) end
    return width
end

local function direction_rule(det, a, late)
    local aim = det.sig.aim or a.aim
    if aim == "release" and late and det.dir then aim = "shot" end
    if det.on_self or aim == "none" then return true end
    local t = det.sig.timing or a.timing
    if (aim == "release" or t.track or t.land or t.sweep) and not late then return true end

    local caster = det.caster
    local from = det.origin
    if valid(caster) then from = try(caster, "get_origin") or from end
    local fov = ability_fov(a)

    if aim == "area" then
        if not valid(caster) or not from then return true end
        local yaw, src = enemy_yaw(caster)
        if not yaw then return true end
        local tn, r = cfg.tune[a.key], rad(yaw)
        local sa = det.sig.aim == "area" and det.sig.area
        local fw, rr = sa and sa.forward or tn.area_forward, sa and sa.radius or (tn.area_radius + grow_r(a))
        local cx, cy = from.x + cos(r) * fw, from.y + sin(r) * fw
        local dx, dy = me.origin.x - cx, me.origin.y - cy
        local d = sqrt(dx * dx + dy * dy)
        if d <= rr then return true end
        return false, fmt("area %.0f > %.0f (forward %.0f, %s)", d, rr, fw, src)
    end

    if aim == "shot" then
        local hl = det.dir and sqrt(det.dir.x * det.dir.x + det.dir.y * det.dir.y) or 0
        if hl > 1e-3 then
            local o = det.dir_from or from
            local function shot_vertical()
                if not (a.vertical and det.dir_from) then return true end
                local dl = sqrt(hl * hl + det.dir.z * det.dir.z)
                local sp = -deg(math.asin(max(-1, min(1, det.dir.z / dl))))
                return RT.vertical_ok(a, caster, o, math.atan(det.dir.y, det.dir.x), "shot", sp)
            end
            local width = RT.line_width(a, o)
            if width then
                local ok, lateral = in_line(o, det.dir.x / hl, det.dir.y / hl, width, a.line_back)
                if ok then return shot_vertical() end
                if not lateral then return false, "behind the shot line" end
                return false, fmt("shot line offset %.0f > %.0f (width %d)", lateral, width / 2, width)
            end
            local ok, ang = in_cone(o, det.dir.x, det.dir.y, fov)
            local why
            if ok then ok, why = shot_vertical() end
            RT.shot_memory[cast_key(a, det)] = { t = now, ok = ok, angle = ang }
            if ok then return true end
            if why then return false, why end
            return reject_facing(ang, "shot", fov)
        end
        local m = RT.shot_memory[cast_key(a, det)]
        if m and now - m.t <= CFG.SHOT_MEMORY then
            if m.ok then return true end
            return reject_facing(m.angle, "shot memory", fov)
        end
    elseif aim == "collision" and valid(caster) and from then
        local vel = try(caster, "get_velocity")
        if vel and sqrt(vel.x * vel.x + vel.y * vel.y) >= CFG.COLLISION_MIN_VEL then
            local w = cfg.tune[a.key].width
            if w then w = w + 2 * grow_r(a) end
            local hull = w and w / 2 or a.hull or CFG.COLLISION_HULL
            local miss = collision_miss(from, vel)
            if miss <= hull then return true end
            return false, fmt("collision miss %s > hull %.0f", miss == math.huge and "behind" or fmt("%.0f", miss), hull)
        end
    end

    local yaw, src
    if det.aim_yaw and det.fixed_origin and det.origin then
        yaw, src, from = det.aim_yaw, "particle", det.origin
        local bc = cfg.tune[a.key].body_contact
        local c = bc and valid(caster) and try(caster, "get_origin")
        if c and dist3(c, from) >= CFG.DIVE_MIN_LEN then
            local miss = segment_dist(c, from, me.origin)
            if miss <= bc then return true end
        end
    else
        if not valid(caster) or not from then return true end
        yaw, src = enemy_yaw(caster)
    end
    if not yaw then return true end
    local r = rad(yaw)
    local width = RT.line_width(a, from)
    if width then
        local ok, lateral = in_line(from, cos(r), sin(r), width, a.line_back)
        if not ok and a.aoe_contact and valid(caster) then
            local ac, ux, uy = a.aoe_contact, cos(r), sin(r)
            local pitch = src == "eye" and RT.enemy_pitch(caster) or nil
            local best, best_al
            for _, pawn in ipairs(entity_list.by_class_name("C_CitadelPlayerPawn", entity_list.team_filter.friend) or {}) do
                local o = valid(pawn) and try(pawn, "get_handle") ~= me.handle
                    and try(pawn, "is_alive") == true and try(pawn, "get_origin")
                if o then
                    local tx, ty = o.x - from.x, o.y - from.y
                    local al, lat = tx * ux + ty * uy, math.abs(tx * uy - ty * ux)
                    local zok = true
                    if pitch and a.vertical then
                        local dz = from.z + (a.vertical.eye or 90) - al * math.tan(rad(pitch)) - o.z
                        zok = dz <= a.vertical.above and dz >= -a.vertical.below
                    end
                    if al > 0 and lat <= ac.body and zok and (not best_al or al < best_al) then best, best_al = o, al end
                end
            end
            if best then
                local d = dist3(best, me.origin)
                if d <= ac.radius + grow_r(a) then
                    return true
                end
            end
        end
        if ok then
            return RT.vertical_ok(a, caster, from, r, src)
        end
        if not lateral then return false, fmt("behind the line (%s)", src) end
        return false, fmt("line offset %.0f > %.0f (width %d, %s)", lateral, width / 2, width, src)
    end
    local sm = cfg.tune[a.key].side_margin
    if sm then
        local tx, ty = me.origin.x - from.x, me.origin.y - from.y
        local dx, dy = cos(r), sin(r)
        local fwd, lat = tx * dx + ty * dy, math.abs(tx * dy - ty * dx - (a.side_shift or 0))
        local back = a.front_only and 0 or -(a.back_margin or sm)
        if not a.front_only and sqrt(tx * tx + ty * ty) < (a.close_radius or CFG.FACING_MIN_DIST)
            and (a.back_margin == nil or fwd >= back) then return RT.vertical_ok(a, caster, from, r, src) end
        local limit = max(0, fwd) * math.tan(rad(fov / 2)) + sm
        if fwd >= back and lat <= limit then return RT.vertical_ok(a, caster, from, r, src) end
        if fwd < back then return false, fmt("behind the cone (%.0f, %s)", -fwd, src) end
        return false, fmt("cone side %.0f > %.0f (ahead %.0f, FOV %d + margin %d, %s)", lat, limit, fwd, fov, sm, src)
    end
    local ok, ang = in_cone(from, cos(r), sin(r), fov)
    if ok then return RT.vertical_ok(a, caster, from, r, src) end
    local cw = cfg.tune[a.key].close_width
    if cw then
        local ok2, lateral = in_line(from, cos(r), sin(r), cw)
        if ok2 then return RT.vertical_ok(a, caster, from, r, src) end
        local ok3, why = reject_facing(ang, src, fov)
        return ok3, why .. (lateral and fmt(" | line %.0f > %.0f", lateral, cw / 2) or " | behind")
    end
    return reject_facing(ang, src, fov)
end

local function sig_timing(det) return det.sig.timing or det.ability.timing end
local function sig_range(det)
    local r = det.sig.range or cfg.tune[det.ability.key].range
    return r and r + grow_r(det.ability) + grow_rng(det.ability) or nil
end

local function base_delay(det, a)
    if det.raw_delay then return det.raw_delay end
    local iw = det.sig.instant_within
    if iw and det.origin and dist3(det.origin, me.origin) <= iw then
        det.instant_now = true
        return 0
    end
    local t = sig_timing(det)
    if t.delay then
        return t.delay + ((a.grow and a.grow.delay and t == a.timing) and grow_d(a) or 0)
    end
    if t.dive or t.track or t.land or t.sweep or t.expire then return 0 end
    if t.after_particle then
        local tp = RT.recent_particle[t.after_particle.particle]
        local elapsed = (tp and now - tp < t.after_particle.at + 1) and (now - tp) or 0
        return max(0, t.after_particle.at - elapsed)
    end
    if t.from_state then
        local on = RT.state_onset_of(det.caster_handle, t.from_state.state)
        if on then return max(0, t.from_state.at - (now - on)) end
        return t.from_state.fallback
    end
    if t.travel then
        if not det.origin then return t.base or 0 end
        local d = dist3(det.origin, me.origin)
        local dx, dy
        if cfg.tune[a.key].width then
            if det.dir and (det.dir.x ~= 0 or det.dir.y ~= 0) then dx, dy = det.dir.x, det.dir.y
            else
                local yaw = valid(det.caster) and enemy_yaw(det.caster)
                if yaw then dx, dy = cos(rad(yaw)), sin(rad(yaw)) end
            end
            if dx then
                local l = sqrt(dx * dx + dy * dy)
                local fwd = ((me.origin.x - det.origin.x) * dx + (me.origin.y - det.origin.y) * dy) / l
                d = max(0, fwd)
            end
        end
        local speed = t.travel
        if t.closing then
            if not dx then dx, dy = me.origin.x - det.origin.x, me.origin.y - det.origin.y end
            local v = RT.toward_speed(dx, dy)
            if v > 0 then speed, det.closing_v = speed + v, v end
        end
        return (t.base or 0) + d / speed
    end
    local fd  = t.from_duration
    if fd.caster_modifier then
        local rem = RT.caster_mod_remaining(det, fd.caster_modifier)
        if rem then return rem end
    end
    local dur = det.duration
    local mn  = fd.min or CFG.DUR_MIN_DEFAULT
    if type(dur) ~= "number" or dur <= CFG.DUR_UNKNOWN then return fd.fallback end
    if dur < mn then return nil, fmt("duration %.2f < min %.2f", dur, mn) end
    return dur
end

RT.custom_ctx = {}

local function los_now(det, a)
    local t = sig_timing(det)
    if t.track or t.land or t.dive or t.sweep then return false end
    local raw = base_delay(det, a)
    return not (raw and raw > CFG.LOS_LATE_DELAY)
end

local function evaluate(det)
    local a = det.ability
    if not cfg.enable then return false, "enable", "Enable is off" end
    if not melee_ready and not RT.alt_ready(a, det) then
        return false, "paused", "paused (melee parry on cooldown)"
    end
    local mh = RT.menu_hero(det)
    if not enemies.present[mh] then return false, "hero", "hero not present" end
    if not cfg.hero[mh] then return false, "hero", "hero off in menu" end
    if a.tier and cfg.tier[a.tier] == false then return false, "hero", "tier off in menu" end
    if not cfg.ability[a.key] then return false, "ability", "ability off in menu" end
    local atk = det.sig and det.sig.attack
    if atk and cfg.opt[a.key].attacks and cfg.opt[a.key].attacks[atk] == false then
        return false, "ability", fmt("%s off in menu", atk)
    end
    local cd = ability_cd_until[a.key]
    if cd and now < cd then return false, "cooldown", fmt("ability cooldown %.2fs left", cd - now) end
    local lo = RT.lockout[a.key]
    if lo and now < lo then return false, "cooldown", fmt("lockout %.2fs left (already reacted to this cast)", lo - now) end

    if not det.on_self and det.origin then
        local d = ability_dist(a, det.origin)
        local range = sig_range(det)
        if range and d > range then return false, "range", fmt("range %.0f > %.0f", d, range) end
        local mn = cfg.tune[a.key].min_range
        local md = det.min_dist or d
        if mn and md < mn then
            return false, "range", fmt("too close %.0f < min range %.0f%s", md, mn, det.min_dist and " (shooter to target)" or "")
        end
        if a.los and los_now(det, a) and not has_los(det.los_origin or det.origin, a.los_near) then
            return false, "los", fmt("no line of sight (dist %.0f)", d)
        end
        local mdz = det.sig and det.sig.max_dz or a.max_dz
        if mdz and math.abs(me.origin.z - det.origin.z) > mdz then
            return false, "range", fmt("height %.0f > max %.0f", me.origin.z - det.origin.z, mdz)
        end
        if a.floor_check and floor_between(det.origin) then
            return false, "floor", fmt("solid floor between (vert %.0f)", me.origin.z - det.origin.z)
        end
    end

    local oa = det.sig and det.sig.only_after
    if oa then
        local t = RT.recent_particle[oa.particle]
        if not t or now - t > oa.within then
            return false, "signal", fmt("no %s in the last %.1fs", oa.particle:match("([^/]+)$") or oa.particle, oa.within)
        end
    end
    local mi = det.sig and det.sig.mark_is
    if mi then
        local m = RT.sound_mark[a.key]
        local okm = m and now - m.t <= mi.within and (not m.ch or not det.caster_handle or m.ch == det.caster_handle)
        if okm then
            okm = false
            for _, nm in ipairs(mi.names) do if nm == m.name then okm = true end end
        end
        if not okm then
            return false, "signal", fmt("last mark %s (needs %s)", m and m.name or "none", table.concat(mi.names, "/"))
        end
    end
    local mn = det.sig and det.sig.mark_not
    if mn then
        local m = RT.sound_mark[a.key]
        if m and now - m.t <= mn.within and (not m.ch or not det.caster_handle or m.ch == det.caster_handle) then
            for _, nm in ipairs(mn.names) do
                if nm == m.name then
                    return false, "signal", fmt("right after %s (%.2fs): another ability", m.name, now - m.t)
                end
            end
        end
    end
    local na = det.sig and det.sig.not_after
    if na then
        local t = RT.recent_particle[na.particle]
        if t and now - t <= na.within then
            return false, "signal", fmt("right after %s (%.2fs): another ability", na.particle:match("([^/]+)$") or na.particle, now - t)
        end
    end

    local ok, why = direction_rule(det, a, false)
    if not ok then return false, "facing", why end
    if (det.sig.target_pick or a.target_pick) and not sig_timing(det).track then
        local okt, whyt = RT.target_pick_ok(det, a)
        if not okt then return false, "facing", whyt end
    end

    if cfg.ult_protection and ult_busy and not RT.ult_unstop_ok(a, det) then
        return false, "ult", "ult protection (casting own ultimate)"
    end

    local raw, why_t = base_delay(det, a)
    if not raw then return false, "timing", why_t end

    if a.custom then
        RT.custom_ctx.me, RT.custom_ctx.now, RT.custom_ctx.enemies, RT.custom_ctx.try = me, now, enemies, try
        RT.custom_ctx.yaw = enemy_yaw
        RT.custom_ctx.grow_r = grow_r
        local okc, c_ok, c_why = pcall(a.custom, det, RT.custom_ctx)
        if not okc then return false, "custom", "custom error: " .. tostring(c_ok) end
        if not c_ok then return false, "custom", c_why or "custom rule" end
    end
    return true, nil, nil, raw
end

local function ent_has_modifier(ent, name)
    if try(ent, "has_modifier", name) == true then return true end
    local list = try(ent, "get_modifiers")
    if type(list) ~= "table" or #list == 0 then return nil end
    for _, m in ipairs(list) do
        if try(m, "get_name") == name then return true end
    end
    return false
end
local function self_has_modifier(name) return ent_has_modifier(me.pawn, name) end

local function cast_alive(a, det)
    local cc = a.cast_check
    if not cc or not det.caster_handle then return true end
    local ent = entity_list.by_handle(det.caster_handle)
    if not valid(ent) then return nil end
    local known = false
    if cc.state then
        local on = try(ent, "has_modifier_state", EModifierState[cc.state])
        if on == true then return true end
        if on == false then known = true end
    end
    if cc.modifier then
        local has = ent_has_modifier(ent, cc.modifier)
        if has == true then return true end
        if has == false then known = true end
    end
    if known then return false end
    return nil
end

function RT.view_ok(det)
    local fov = cfg.view_angle or 360
    if fov >= 360 or CFG.VIEW_FREE[det.ability.key] or det.view_ground or not RT.cam_yaw or not me.origin then return true end
    local known = false
    local function sees(p, close, close_seen)
        if not p then return false end
        local dx, dy = p.x - me.origin.x, p.y - me.origin.y
        if dx * dx + dy * dy <= close * close then
            if close_seen then known = true end
            return close_seen
        end
        known = true
        local gap = (deg(math.atan(dy, dx)) - RT.cam_yaw) % 360
        return min(gap, 360 - gap) <= fov / 2
    end
    local c = (valid(det.caster) and det.caster) or (det.caster_handle and entity_list.by_handle(det.caster_handle))
    local dash = CFG.VIEW_NO_CLOSE[det.ability.key]
    if dash and det.view_start_close then return true end
    if sees(valid(c) and try(c, "get_origin") or nil, dash and CFG.VIEW_PATH_MIN or CFG.VIEW_CLOSE, not dash) then return true end
    if sees(det.origin, CFG.VIEW_POINT_MIN) then return true end
    if valid(det.follow) and sees(try(det.follow, "get_origin"), CFG.VIEW_POINT_MIN) then return true end
    if det.view_at then
        local t_end = min(det.view_hit_at or now, now + CFG.BALLISTIC_MAX_T)
        local t = now
        while t < t_end do
            if sees(det.view_at(t), CFG.VIEW_PATH_MIN) then return true end
            t = t + CFG.VIEW_PATH_STEP
        end
        if sees(det.view_at(t_end), CFG.VIEW_PATH_MIN) then return true end
    end
    if det.view_ent then
        local pe = entity_list.by_handle(det.view_ent)
        if valid(pe) and sees(try(pe, "get_origin"), CFG.VIEW_PATH_MIN) then return true end
    end
    return not known
end

function RT.view_merge(x, y)
    if not x or not y then return end
    if x.view_seen == false and y.view_seen ~= false then x.view_seen = true end
    if y.view_seen == false and x.view_seen ~= false then y.view_seen = true end
end

function RT.view_step()
    local w = RT.view_watch
    for i = #w, 1, -1 do
        local det = w[i]
        local into = det.view_into
        if det.view_seen ~= false or now - det.time > CFG.VIEW_WATCH_MAX or (det.view_hit_at and now > det.view_hit_at)
            or (into and (into.view_closed or into.view_seen ~= false)) then
            table.remove(w, i)
        elseif RT.view_ok(det) then
            det.view_seen = true
            if into then into.view_seen = true end
            table.remove(w, i)
            if not det.view_closed and not into then
            end
        end
    end
end

function RT.view_wait(t)
    if now < (t.view_until or 0) then return true end
    local det = t.det
    if not det.view_ent or det.view_hit_at or now - det.time > CFG.VIEW_WATCH_MAX then return false end
    local pe = entity_list.by_handle(det.view_ent)
    local p = valid(pe) and try(pe, "get_origin")
    if not p then return false end
    local r = sig_range(det)
    if r and dist3(p, me.origin) > r then return false end
    det.los_origin = p
    return true
end

function RT.view_until(det, fire_at)
    return max(fire_at, det.view_hit_at and det.view_hit_at - CFG.VIEW_HIT_GAP or fire_at + CFG.VIEW_LATE)
end

function RT.arc_at(from, dir, speed, gravity, t0, t_end)
    local dl = dir and sqrt(dir.x * dir.x + dir.y * dir.y + dir.z * dir.z) or 0
    if not from or dl < 1e-6 then return nil end
    local ux, uy, uz = dir.x / dl, dir.y / dl, dir.z / dl
    return function(at)
        local t = max(0, min(at or now, t_end) - t0)
        return Vector(from.x + speed * ux * t, from.y + speed * uy * t, from.z + speed * uz * t - gravity * t * t / 2)
    end
end

local function late_check(t)
    local a, det = t.ability, t.det
    if not cfg.enable then return false, "Enable is off" end
    if not melee_ready and RT.pick_defense(a, det) ~= "dodge" then return false, "paused (melee parry on cooldown)" end
    if not cfg.hero[RT.menu_hero(det)] or not cfg.ability[a.key] or (a.tier and cfg.tier[a.tier] == false) then
        return false, "turned off in menu"
    end
    local cov = RT.covered_by()
    if cov then return false, fmt("already protected (%s)", cov) end
    local prot = RT.protect_busy()
    if prot and not RT.unstop_ready(a, det) then return false, fmt("protecting your %s", prot) end
    local hlim = cfg.hp_th[a.key] or 100
    if hlim < 100 then
        local hp = RT.my_hp()
        if hp and hp > hlim then
            return false, fmt("health %.0f%% is above this ability's %d%% limit", hp, hlim)
        end
    end
    local cd = ability_cd_until[a.key]
    if cd and now < cd then return false, "covered by the previous reaction" end
    if RT.dodge_until and now < RT.dodge_until then
        return false, fmt("covered by the previous reaction (%s)", RT.dodge_name)
    end
    if det.zone_recheck and not det.zone_recheck() then return false, "left the path @hit" end
    if cfg.ult_protection and ult_busy and not RT.ult_unstop_ok(a, det) then return false, "ult protection (casting own ultimate)" end
    if det.sig.kind ~= "bullet" and det.sig.kind ~= "projectile" and cast_alive(a, det) == false then
        return false, "cast cancelled (caster no longer casting)"
    end
    if det.sig.while_active and det.mod_name and self_has_modifier(det.mod_name) == false then
        return false, fmt("%s is gone (escaped before the hit)", det.mod_name)
    end

    if det.caster_handle and not det.on_self then
        local ent = entity_list.by_handle(det.caster_handle)
        if valid(ent) then det.caster = ent end
    end
    local aim = det.sig.aim or a.aim
    if aim == "release" or aim == "area" then
        local ok, why = direction_rule(det, a, true)
        if not ok then return false, why .. " @release" end
    elseif a.recheck_dir then
        local ok, why = direction_rule(det, a, true)
        if not ok then return false, why .. " @hit" end
    end
    if a.los and not det.on_self then
        local o = det.los_origin or (det.fixed_origin and det.origin)
            or (valid(det.follow) and try(det.follow, "get_origin")) or (valid(det.caster) and try(det.caster, "get_origin"))
        if o and not has_los(o, a.los_near) then
            return false, fmt("no line of sight @hit (dist %.0f)", dist3(o, me.origin))
        end
    end
    if det.sig.alive and det.proj_handle then
        local pe = entity_list.by_handle(det.proj_handle)
        if not valid(pe) then return false, "projectile is gone @hit" end
    end
    if a.body_dz and not det.on_self and valid(det.caster) then
        local co = try(det.caster, "get_origin")
        if co and math.abs(me.origin.z - co.z) > a.body_dz then
            return false, fmt("height %.0f from his body > %d @hit", me.origin.z - co.z, a.body_dz)
        end
    end
    if a.ground_path and not det.on_self then
        local gp, start, ux, uy, vz0 = a.ground_path, nil, nil, nil, 0
        local left = (gp.travel or 787) + grow_rng(a)
        local p = RT.find_owned_projectile and RT.find_owned_projectile(gp.class, det.caster)
        if p then
            start = try(p, "get_origin")
            local h = try(p, "get_handle")
            local tr = h and proj_track[h]
            local born = h and ((RT.proj_seen[h] and RT.proj_seen[h].start) or (tr and tr.start))
            if start and tr and tr.vel and tr.vel.x * tr.vel.x + tr.vel.y * tr.vel.y > 2500 then
                local l = sqrt(tr.vel.x * tr.vel.x + tr.vel.y * tr.vel.y)
                ux, uy, vz0 = tr.vel.x / l, tr.vel.y / l, tr.vel.z or 0
            elseif start and born and (start.x - born.x) ^ 2 + (start.y - born.y) ^ 2 > 400 then
                local l = sqrt((start.x - born.x) ^ 2 + (start.y - born.y) ^ 2)
                ux, uy = (start.x - born.x) / l, (start.y - born.y) / l
            end
            if start and born then left = left - sqrt((start.x - born.x) ^ 2 + (start.y - born.y) ^ 2) end
        elseif now - (det.time or now) >= (gp.spawn or 0.35) then
            return false, "projectile is gone @hit"
        end
        if not ux then
            local dl = det.dir and sqrt(det.dir.x * det.dir.x + det.dir.y * det.dir.y) or 0
            if dl > 1e-3 then
                ux, uy = det.dir.x / dl, det.dir.y / dl
            else
                local yaw = valid(det.caster) and enemy_yaw(det.caster)
                if yaw then ux, uy = cos(rad(yaw)), sin(rad(yaw)) end
            end
        end
        if not start and ux and valid(det.caster) then
            local co = try(det.caster, "get_origin")
            if co then start = Vector(co.x + ux * (gp.spawn_ahead or 90), co.y + uy * (gp.spawn_ahead or 90), co.z) end
        end
        if start and ux then
            local ok, why = RT.ground_path(start, gp, ux, uy, left, vz0)
            if not ok then return false, why .. " @hit" end
        end
    end
    if a.body_dz_above and not det.on_self and valid(det.caster) then
        local co = try(det.caster, "get_origin")
        if co and me.origin.z - co.z > a.body_dz_above then
            return false, fmt("%.0fu above his body > %d @hit", me.origin.z - co.z, a.body_dz_above)
        end
    end
    local radius = cfg.tune[a.key].damage_radius
    if radius then radius = radius + grow_r(a) end
    if radius and not det.on_self and (det.fixed_origin or valid(det.follow) or valid(det.caster)) then
        local o = det.fixed_origin and det.origin
            or (valid(det.follow) and try(det.follow, "get_origin")) or try(det.caster, "get_origin")
        if o then
            local d, h, dz = ability_dist(a, o)
            if d > radius then return false, fmt("hit radius %.0f > %.0f @hit (horiz %.0f, vert %.0f)", d, radius, h, dz) end
            if a.max_dz and math.abs(dz) > a.max_dz then return false, fmt("height %.0f > max %.0f @hit", dz, a.max_dz) end
            if a.floor_check and floor_between(o) then return false, fmt("solid floor between @hit (vert %.0f)", dz) end
        end
    end
    if det.view_seen == false and not RT.view_ok(det) then
        return false, fmt("out of view (never inside the %d deg View Angle before the hit)", cfg.view_angle)
    end
    return true
end

local add_shown_threat

local function fire_delay(raw, det)
    local lead = CFG.LEAD
    local d = det.origin and dist3(det.origin, me.origin)
    if (d and d < CFG.LEAD_FAST_DIST) or raw <= CFG.LEAD_FAST_DELAY then lead = CFG.LEAD_FAST end
    return max((det.sig.instant or det.instant_now) and 0 or CFG.MIN_FIRE_DELAY,
        raw + cfg.tune[det.ability.key].offset - ping_lead - lead)
end

local function schedule(det, raw)
    local a = det.ability
    local wait = fire_delay(raw, det)
    for _, t in ipairs(pending) do
        if t.ability == a and math.abs(now + wait - t.fire_at) <= CFG.DEDUP_WINDOW then
            RT.view_merge(t.det, det)
            if now + wait < t.fire_at - 0.005 then
                if t.det ~= det then t.det.view_into = det end
                t.fire_at, t.det = now + wait, det
                t.view_until = RT.view_until(det, t.fire_at)
                t.weak = t.weak and a.aim == "shot" and det.dir == nil
            else
                if det.dir and not t.det.dir then
                    t.det.dir, t.det.dir_from, t.weak = det.dir, det.dir_from, false
                end
                if t.det ~= det then det.view_into = t.det end
            end
            return
        end
    end
    pending[#pending + 1] = {
        ability = a, det = det, fire_at = now + wait,
        weak = a.aim == "shot" and det.dir == nil,
        view_until = RT.view_until(det, now + wait),
    }
end

local function cancel_weak(a, caster_handle, why)
    for i = #pending, 1, -1 do
        local t = pending[i]
        if t.ability == a and t.weak and t.det.caster_handle == caster_handle then
            table.remove(pending, i)
        end
    end
end

local function start_dive(det, spec)
    local k = cast_key(det.ability, det)
    RT.view_merge(RT.dives[k] and RT.dives[k].det, det)
    RT.dives[k] = { det = det, until_t = now + spec.window, spec = spec }
end

local function step_all(list, check)
    for k, x in pairs(list) do check(k, x) end
end

local function dive_step()
    for k, d in pairs(RT.dives) do
        local ent = d.det.caster_handle and entity_list.by_handle(d.det.caster_handle)
        if now > d.until_t or not valid(ent) or try(ent, "is_alive") ~= true then
            RT.dives[k] = nil
        else
            local pos, vel = try(ent, "get_origin"), try(ent, "get_velocity")
            if pos and vel and vel.z < -CFG.DIVE_MIN_FALL then
                local t = (pos.z - me.origin.z) / -vel.z
                local lx, ly = pos.x + vel.x * t - me.origin.x, pos.y + vel.y * t - me.origin.y
                local dr = d.spec.radius + grow_r(d.det.ability)
                if t <= d.spec.lookahead + ping_lead and lx * lx + ly * ly <= dr * dr then
                    RT.dives[k] = nil
                    d.det.caster, d.det.origin = ent, pos
                    schedule(d.det, 0)
                end
            end
        end
    end
end

local function land_check(k, L)
    local det, a = L.det, L.det.ability
    local ent = det.caster_handle and entity_list.by_handle(det.caster_handle)
    if now > L.until_t or not valid(ent) or try(ent, "is_alive") ~= true then
        RT.lands[k] = nil
        return
    end
    if L.done then return end
    local pos = try(ent, "get_origin")
    if not pos or not det.origin then return end
    det.caster = ent
    local v = try(ent, "get_velocity")
    local speed = v and sqrt(v.x * v.x + v.y * v.y + v.z * v.z) or 0
    if L.prev and now - L.prev.t > 1e-3 then
        speed = max(speed, dist3(pos, L.prev.pos) / (now - L.prev.t))
    end
    L.prev = { pos = pos, t = now }
    local function eta(d)
        if d < CFG.DIVE_MIN_LEN then return 0 end
        if speed < 1 then return math.huge end
        return d / speed
    end
    local arrive = L.spec.arrive
    local path = dist3(pos, det.origin)

    local bc = cfg.tune[a.key].body_contact
    if bc and path >= CFG.DIVE_MIN_LEN then
        local miss, along = segment_dist(pos, det.origin, me.origin)
        if miss <= bc then
            local te = eta(along)
            if te <= arrive then
                L.done = true
                schedule(det, 0)
                return
            end
        end
    end

    local te = eta(path)
    if te == 0 then
        L.landed_at = L.landed_at or now
        if now - L.landed_at > CFG.LAND_GRACE then
            L.done = true
            return
        end
    end
    if te > arrive then
        L.last = te == math.huge and fmt("not moving yet (%.0fu to the landing point)", path)
            or fmt("landing in %.2fs (%.0fu, speed %.0f)", te, path, speed)
        return
    end
    local d = ability_dist(a, det.origin)
    local range = cfg.tune[a.key].range
    if range and d > range then
        L.last = fmt("lands %.0fu from me > range %.0f", d, range)
        return
    end
    local ok, why = direction_rule(det, a, true)
    if not ok then L.last = why; return end
    L.done = true
    schedule(det, 0)
end

local function start_land(det, spec)
    local k = cast_key(det.ability, det)
    local L = RT.lands[k]
    if L then
        RT.view_merge(L.det, det)
        L.det.origin, L.det.aim_yaw = det.origin, det.aim_yaw
    else
        L = { det = det, until_t = now + spec.window, spec = spec }
        RT.lands[k] = L
    end
    land_check(k, L)
end

local function sweep_check(k, S)
    local det, a, sp = S.det, S.det.ability, S.spec
    local t_end = S.t0 + (sp.max - sp.start) / sp.speed + CFG.SWEEP_GRACE
    if now > t_end then
        RT.sweeps[k] = nil
        return
    end
    if S.done then return end
    local s = min(sp.max, sp.start + sp.speed * (now - S.t0))
    local O, dx, dy = det.origin, det.dir.x, det.dir.y
    local tx, ty = me.origin.x - O.x, me.origin.y - O.y
    local along, side = tx * dx + ty * dy, math.abs(tx * dy - ty * dx)
    if side > sp.half_length then S.last = fmt("%.0fu to the side > %.0f", side, sp.half_length); return end
    if along - sp.depth > sp.max then S.last = fmt("I am beyond the max range (%.0f > %.0f)", along - sp.depth, sp.max); return end
    if s > along + sp.depth then S.last = fmt("preview already passed me (%.0f > %.0f)", s, along + sp.depth); return end
    if s + sp.speed * sp.lead < along - sp.depth then
        S.last = fmt("preview at %.0f, my zone starts at %.0f", s, along - sp.depth)
        return
    end
    S.done = true
    schedule(det, 0)
end

local function start_sweep(det, spec)
    if not det.dir or not det.origin then return end
    local k = cast_key(det.ability, det)
    RT.view_merge(RT.sweeps[k] and RT.sweeps[k].det, det)
    RT.sweeps[k] = { det = det, t0 = now, spec = spec }
    sweep_check(k, RT.sweeps[k])
end

local function self_modifier_remaining(name, mod)
    local m = try(me.pawn, "get_modifier", name)
    if not m then
        local short = name:match("([^/]+)$")
        if short and short ~= name then m = try(me.pawn, "get_modifier", short) end
    end
    local rem = m and try(m, "get_remaining_duration")
    if type(rem) == "number" then return rem end
    rem = mod and try(mod, "get_remaining_duration")
    if type(rem) == "number" then return rem end
    local list = try(me.pawn, "get_modifiers")
    if type(list) == "table" then
        local short = name:match("([^/]+)$")
        for _, x in ipairs(list) do
            local n = try(x, "get_name")
            if n == name or n == short then
                rem = try(x, "get_remaining_duration")
                if type(rem) == "number" then return rem end
            end
        end
    end
    return nil
end

local function expire_check(k, E)
    if E.removed then
        RT.expires[k] = nil
        return
    end
    local rem = self_modifier_remaining(E.det.mod_name, E.det.mod)
    if rem == nil then
        if now - (E.read_t or E.t0) > CFG.EXPIRE_MAX then
            RT.expires[k] = nil
        end
        return
    end
    E.read_t = now
    if E.fired and rem > E.fired_rem + CFG.EXPIRE_REARM then
        E.fired = false
    end
    if not E.fired and rem <= E.spec.before then
        E.fired, E.fired_rem = true, rem
        schedule(E.det, 0)
    end
end

local function expire_removed(name)
    for _, E in pairs(RT.expires) do
        if E.det.mod_name == name then E.removed = true end
    end
end

local function start_expire(det, spec)
    if not det.mod_name then return end
    local k = det.ability.key .. "|" .. det.mod_name
    RT.view_merge(RT.expires[k] and RT.expires[k].det, det)
    if not RT.expires[k] then
        RT.expires[k] = { det = det, spec = spec, t0 = now }
    end
    expire_check(k, RT.expires[k])
end

local function sweep_stop(a)
    for k, S in pairs(RT.sweeps) do
        if S.det.ability == a then
            RT.sweeps[k] = nil
        end
    end
end

function RT.track_reach_ok(tr, ent, pos, a)
    local r = tr.spec.reach
    local dx, dy = me.origin.x - pos.x, me.origin.y - pos.y
    local dh = sqrt(dx * dx + dy * dy)
    local contact = r.contact + grow_r(a)
    if dh <= contact then return true, 0 end
    local ux, uy = dx / dh, dy / dh
    local el = now - tr.t0
    local v = try(ent, "get_velocity")
    local sp = v and sqrt(v.x * v.x + v.y * v.y) or 0
    local closing, t_move, wait = nil, nil, 0
    if sp < CFG.REACH_MOVING then
        wait = max(0, (r.windup or 0) - el)
        closing, t_move = r.speed, r.ends - max(el, r.windup or 0)
    else
        closing, t_move = v.x * ux + v.y * uy, r.ends - el
    end
    local mv = valid(me.pawn) and try(me.pawn, "get_velocity")
    if mv then closing = closing - (mv.x * ux + mv.y * uy) end
    local left = dh - contact
    if t_move > 0 and closing > 0 and left <= closing * t_move then return true, wait + left / closing end
    return false, fmt("can't reach: %.0fu to contact, closing %.0f u/s, %.2fs of dash left", left, closing, max(0, t_move))
end

local function track_check(k, tr)
    local det, a = tr.det, tr.det.ability
    local ent = det.caster_handle and entity_list.by_handle(det.caster_handle)
    if now > tr.until_t + grow_d(a) or not valid(ent) or try(ent, "is_alive") ~= true then
        RT.tracks[k] = nil
        return
    end
    local pos = try(ent, "get_origin")
    if not pos then return end
    det.caster, det.origin = ent, pos
    if tr.spec.while_state then
        local on = try(ent, "has_modifier_state", EModifierState[tr.spec.while_state])
        if on == true then tr.state_seen = true
        elseif on == false and tr.state_seen then
            RT.tracks[k] = nil
            return
        end
    end
    if tr.spec.pass then
        if tr.pause_until and now < tr.pause_until then return end
        local r, dx, dy = tr.spec.pass.radius, me.origin.x - pos.x, me.origin.y - pos.y
        local dh = sqrt(dx * dx + dy * dy)
        local v = try(ent, "get_velocity")
        local sp = v and sqrt(v.x * v.x + v.y * v.y) or 0
        local te
        if dh <= r then te = 0
        elseif sp > 50 then
            local along = (dx * v.x + dy * v.y) / sp
            local miss = math.abs(dx * v.y - dy * v.x) / sp
            if along > 0 and miss <= r then te = (along - sqrt(r * r - miss * miss)) / sp end
        end
        local dzp = me.origin.z - pos.z
        local ps = tr.spec.pass
        if te and te <= ps.arrive and ((ps.above and dzp > ps.above) or (ps.below and dzp < -ps.below)) then
            tr.last = fmt("height %.0f outside -%d..+%d (%.0fu)", dzp, ps.below or 0, ps.above or 0, dh)
            if not tr.h_logged or now - tr.h_logged > 0.5 then
                tr.h_logged = now
            end
        elseif te and te <= tr.spec.pass.arrive then
            if tr.spec.rearm then tr.pause_until = now + tr.spec.rearm else RT.tracks[k] = nil end
            schedule(det, 0)
        else
            tr.last = te and fmt("reaches me in %.2fs", te) or fmt("not coming at me (%.0fu, speed %.0f)", dh, sp)
        end
        return
    end
    if tr.spec.not_before and now - tr.t0 < tr.spec.not_before + grow_d(a) then
        tr.last = fmt("waiting (%.2fs < not_before %.2fs)", now - tr.t0, tr.spec.not_before + grow_d(a))
        return
    end
    if tr.spec.dive_line then
        local dl = tr.spec.dive_line
        local function dive_impact()
            local p = valid(ent) and try(ent, "get_origin")
            local v = p and try(ent, "get_velocity")
            local sp = v and sqrt(v.x * v.x + v.y * v.y + v.z * v.z) or 0
            if not v or sp < (dl.min_speed or 400) or v.z > 0 then return nil, sp end
            local hit, t, how = ballistic_impact({ speed = sp, gravity = dl.gravity or 0 }, p, v, true)
            if not hit then return nil, sp end
            local dh = sqrt((hit.x - me.origin.x) ^ 2 + (hit.y - me.origin.y) ^ 2)
            local dzh = me.origin.z - hit.z
            local trig = (cfg.tune[a.key].trigger or tr.spec.trigger) + grow_r(a)
            local near = dh <= trig and not (dl.max_dz and math.abs(dzh) > dl.max_dz)
            return hit, t, how, dh, dzh, near
        end
        local hit, t, how, dh, dzh, near = dive_impact()
        if not hit then
            tr.last = fmt("not diving yet / no impact (speed %.0f)", t or 0)
        elseif not near then
            tr.last = fmt("impact %.0fu away, vert %.0f (%s in %.2fs)", dh, dzh, how, t)
        elseif t > dl.arrive then
            tr.last = fmt("impact near me in %.2fs (%s)", t, how)
        else
            RT.tracks[k] = nil
            det.origin, det.fixed_origin, det.los_origin = hit, true, hit
            det.zone_recheck = function()
                local h2, t2, how2, dh2, dz2, near2 = dive_impact()
                if h2 and not near2 then
                end
                return h2 == nil or near2
            end
            schedule(det, t)
        end
        return
    end
    local mo = (tr.t_hit and tr.spec.impact.me) and RT.my_pos_at(tr.t_hit) or me.origin
    local dzt = a.flat and 0 or (pos.z - mo.z)
    local d = sqrt((pos.x - mo.x) ^ 2 + (pos.y - mo.y) ^ 2 + dzt * dzt)
    if tr.spec.predict_at then
        local v = try(ent, "get_velocity")
        local left = max(0, tr.spec.predict_at - (now - tr.t0))
        local fall = tr.spec.fall
        if fall then
            local h, vz = pos.z - mo.z, v and v.z or 0
            if h > (fall.min_drop or 60) then
                left = vz < -fall.min_vz and max(left, h / -vz) or nil
            end
            tr.fall_left = left
        end
        if v and left then
            local px, py = pos.x + v.x * left, pos.y + v.y * left
            local dzf = fall and 0 or dzt
            d = sqrt((px - mo.x) ^ 2 + (py - mo.y) ^ 2 + dzf * dzf)
        end
    end
    local trigger = (cfg.tune[a.key].trigger or tr.spec.trigger) + grow_r(a)
    local speed
    if tr.spec.min_speed then
        local v = try(ent, "get_velocity")
        speed = v and sqrt(v.x * v.x + v.y * v.y) or 0
    end
    local reach_ok, reach_why = true, nil
    if tr.spec.reach and d <= trigger then reach_ok, reach_why = RT.track_reach_ok(tr, ent, pos, a) end
    local reach_eta = reach_ok and type(reach_why) == "number" and reach_why or nil
    if tr.spec.fall and not tr.fall_left then
        tr.last = "up in the air, not coming down yet"
    elseif tr.spec.fall and tr.fall_left > tr.spec.fall.lead then
        tr.last = fmt("lands in %.2fs (presses at %.2fs)", tr.fall_left, tr.spec.fall.lead)
    elseif d > trigger then
        tr.last = fmt("distance %.0f > trigger %.0f", d, trigger)
    elseif not reach_ok then
        tr.last = reach_why
    elseif speed and speed < tr.spec.min_speed then
        tr.last = fmt("speed %.0f < %.0f (still charging)", speed, tr.spec.min_speed)
    else
        local ok, why = direction_rule(det, a, true)
        if ok and a.target_pick then ok, why = RT.target_pick_ok(det, a, trigger) end
        if ok then
            RT.tracks[k] = nil
            local raw = 0
            if reach_eta and tr.spec.reach.timed then
                raw = max(0, reach_eta - (tr.spec.reach.early or 0))
            elseif speed and speed > 0 then raw = d / speed
            elseif tr.spec.travel then raw = d / tr.spec.travel end
            schedule(det, raw)
        else
            tr.last = why
        end
    end
end

local function start_track(det, spec)
    local window = (type(det.duration) == "number" and det.duration > CFG.DUR_UNKNOWN) and det.duration or spec.window
    local im, t_hit, above = spec.impact, nil, 0
    if im then
        above = det.origin and max(0, det.origin.z - me.origin.z) or 0
        t_hit = im.at + (im.per_height or 0) * above
        window = max(window, t_hit - (im.lead or 0))
    end
    local k = cast_key(det.ability, det)
    local cur = RT.tracks[k]
    RT.view_merge(cur and cur.det, det)
    if cur and cur.until_t >= now + window - 0.05 then return end
    RT.tracks[k] = { det = det, until_t = now + window, spec = spec, last = nil, t0 = now, t_hit = t_hit and now + t_hit }
    if t_hit then
    end
    track_check(k, RT.tracks[k])
end

local function handle(det)
    if not me.origin then return end
    local ok, rule, why, raw = evaluate(det)
    if not ok then
        if rule == "facing" and det.dir then cancel_weak(det.ability, det.caster_handle, "real shot: " .. why) end
        return
    end
    if CFG.VIEW_NO_CLOSE[det.ability.key] and det.view_start_close == nil then
        local c = (valid(det.caster) and det.caster) or (det.caster_handle and entity_list.by_handle(det.caster_handle))
        local o = valid(c) and try(c, "get_origin")
        det.view_start_close = o ~= nil and (o.x - me.origin.x) ^ 2 + (o.y - me.origin.y) ^ 2 <= CFG.VIEW_CLOSE * CFG.VIEW_CLOSE
    end
    det.view_seen = RT.view_ok(det)
    if not det.view_seen then
        RT.view_watch[#RT.view_watch + 1] = det
    end
    local t = sig_timing(det)
    if t.dive then start_dive(det, t.dive)
    elseif t.land then start_land(det, t.land)
    elseif t.sweep then start_sweep(det, t.sweep)
    elseif t.expire then start_expire(det, t.expire)
    elseif t.track then start_track(det, t.track)
    else
        schedule(det, raw)
        for _, d in ipairs(t.extra or SENSOR.none) do schedule(det, raw - t.delay + d) end
    end
end

local function react(cmd, t)
    local a = t.ability
    local kind, d, ab, cs = RT.pick_defense(a, t.det)
    local label = kind == "cs" and "Counterspell" or (d and d.name)
    RT.cover = kind == "dodge" and d.cover or parry_cd

    if not kind then
        if add_shown_threat then
            add_shown_threat(t, "ignored", not RT.threat_on(a, "Counterspell")
                and "Counterspell off for this ability" or fmt("no defense ready (Counterspell %s)", cs))
        end
        return false
    end

    if kind == "cs" then
        cmd:press(CS_BUTTON)
        retry.btn, retry.at, retry.n = CS_BUTTON, now + CFG.RETRY_INTERVAL, 0
    else
        RT.cast_dodge(cmd, d, ab, t)
    end
    ability_cd_until[a.key] = now + RT.cover
    if a.lockout then RT.lockout[a.key] = now + a.lockout end
    if add_shown_threat then add_shown_threat(t, "used", label == "Counterspell" and "Counterspell used" or (label .. " used")) end
    return true
end

local function retry_step(cmd)
    if not retry.btn or now < retry.at then return false end
    local stop = retry.n >= CFG.RETRY_MAX or not melee_ready
        or try(me.pawn, "has_modifier_state", EModifierState.MODIFIER_STATE_PARRY_ACTIVE) == true
        or try(me.pawn, "has_modifier", MELEE_PARRY_MOD) == true
        or (retry.btn == CS_BUTTON and counterspell_state() ~= "ready")
    if stop then retry.btn = nil; return false end
    cmd:press(retry.btn)
    retry.n, retry.at = retry.n + 1, now + CFG.RETRY_INTERVAL
    return true
end

local function process_due(cmd)
    if #pending == 0 then return end
    RT.preaim(cmd, pending)
    local due = {}
    for i = #pending, 1, -1 do
        local t = pending[i]
        local due_at = t.fire_at - RT.dodge_lead(t)
        if now >= due_at and t.det.view_seen == false and not RT.view_ok(t.det) and RT.view_wait(t) then
            if not t.view_logged then
                t.view_logged = true
                if t.det.view_ent and not t.det.view_hit_at then
                else
                end
            end
        elseif now >= due_at then
            table.remove(pending, i)
            due[#due + 1] = t
        elseif t.fire_at - now > CFG.MAX_PENDING_AHEAD then
            table.remove(pending, i)
        end
    end
    table.sort(due, function(x, y) return x.ability.priority > y.ability.priority end)
    local pressed = false
    for _, t in ipairs(due) do
        t.det.view_closed = true
        local ok, why = late_check(t)
        if not ok then
            if add_shown_threat then add_shown_threat(t, "ignored", why) end
        elseif pressed then
            ability_cd_until[t.ability.key] = now + (RT.cover or parry_cd)
        else
            pressed = react(cmd, t)
        end
    end
end

local ui = { hero = {}, ability = {}, tune = {} }

local function bind(widget, setter)
    widget:SetCallback(function(w) setter(w:Get()) end, true)
end

function ui.bold_text(s)
    local r = s:gsub("%u", function(c) return utf8.char(0x1D5D4 + c:byte() - 65) end)
    r = r:gsub("%d", function(c) return utf8.char(0x1D7EC + c:byte() - 48) end)
    return r
end

function ui.set_header(g, name, icon)
    local l = g:Label(name, icon)
    pcall(l.ForceLocalization, l, CFG.HEADER_COLOR .. ui.bold_text(name))
    return l
end

local tab_settings = Menu.Create("Foresight", "", "Foresight", "Settings")
local tab_root     = tab_settings:Parent()
local grp_general  = tab_settings:Create(string.rep("\u{2800}", 1), Enum.GroupSide.FullWidth)
ui.set_header(grp_general, "GENERAL", CFG.SET_ICONS.general)
local grp_visual   = tab_settings:Create(string.rep("\u{2800}", 2), Enum.GroupSide.FullWidth)
ui.set_header(grp_visual, "VISUALS", CFG.SET_ICONS.visuals)
pcall(function() tab_root:Parent():Parent():Icon("\u{f06e}") end)

ui.enable = grp_general:Switch("Enable", true, CFG.SET_ICONS.enable)
ui.enable:ToolTip("Turns Foresight on or off.\nMade by " .. CFG.AUTHOR .. ".")
ui.view_angle = grp_general:Slider("View Angle", 10, 360, cfg.view_angle, "%d\u{00B0}")
pcall(ui.view_angle.Icon, ui.view_angle, CFG.SET_ICONS.view_angle)
ui.view_default = cfg.view_angle
ui.view_angle:ToolTip("Reacts only to threats seen inside this angle.\n\u{2022}  Enemies within 125u and areas under you always count\n\u{2022}  360\u{00B0} \u{2014} off")
function ui.reset_sliders_all()
    local n = 0
    for _, fn in ipairs(ui.reset_fns or {}) do
        if pcall(fn, true) then n = n + 1 end
    end
    if ui.sync_mirrors then ui.sync_mirrors() end
    log("[RESET ALL] sliders of %d abilities back to the code defaults (switches unchanged)", n)
end
ui.reset_all = grp_general:Button("Reset All Ability Sliders", function() ui.reset_sliders_all() end)
ui.reset_all:ToolTip("Resets every slider to its default.\n\u{2022}  Extra Delay, Reach, Size and Direction\n\u{2022}  Switches stay as they are")
function ui.reset_switches_all()
    local nh, na = 0, 0
    for key, w in pairs(ui.protect or {}) do
        pcall(w.Set, w, true)
        cfg.protect[key] = true
    end
    for hk, w in pairs(ui.hero) do
        pcall(w.Set, w, true)
        ui.hero_apply[hk](true)
        nh = nh + 1
    end
    for key, w in pairs(ui.ability) do
        local d = ACTIVE[key].default
        pcall(w.Set, w, d)
        cfg.ability[key] = d
        ui.td_reset(key)
        local mc = ui.attacks and ui.attacks[key]
        if mc then pcall(mc.Set, mc, ACTIVE[key].attacks_on or ACTIVE[key].attacks); RT.read_attacks(key, mc) end
        na = na + 1
    end
    for key, w in pairs(ui.dodge or {}) do
        pcall(w.Set, w, true)
        cfg.dodge[key] = true
        na = na + 1
    end
    for id, w in pairs(ui.def_rows or {}) do
        pcall(w.Set, w, true)
        cfg.def_on[id] = true
        na = na + 1
    end
    if ui.unstop then
        pcall(ui.unstop.Set, ui.unstop, ui.unstop_default)
        RT.read_unstop(ui.unstop)
    end
    for _, dw in ipairs(ui.dirw or {}) do
        if dw.row then pcall(dw.w.Set, dw.w, dw.default); dw.apply(dw.default) end
    end
    for _, h in ipairs(ui.headers or {}) do
        pcall(h.sw.Set, h.sw, true)
        h.apply(true)
    end
    ui.sync_mirrors()
    log("[RESET ALL] on/off switches of %d heroes and %d abilities/items back to the defaults (sliders unchanged)", nh, na)
end
ui.reset_switches = grp_general:Button("Reset All Ability Switches", function() ui.reset_switches_all() end)
ui.reset_switches:ToolTip("Resets every on/off switch to its default.\n\u{2022}  Heroes, abilities, items and Activator\n\u{2022}  Sliders stay as they are")
ui.reset_everything = grp_general:Button("Reset All", function()
    ui.reset_switches_all()
    ui.reset_sliders_all()
    for _, x in ipairs({ { "enable", true }, { "ult", true, "ult_protection" }, { "view_angle", ui.view_default },
                         { "show_cooldown", true }, { "show_threats", false } }) do
        pcall(ui[x[1]].Set, ui[x[1]], x[2])
        cfg[x[3] or x[1]] = x[2]
    end
    if ui.reset_cd_fn then ui.reset_cd_fn() end
    if ui.def_order and ui.def_items then
        pcall(ui.def_order.Update, ui.def_order, ui.def_items, true)
        RT.read_defenses(ui.def_order)
    end
    if ui.mode_bind then pcall(ui.mode_bind.Set, ui.mode_bind, Enum.ButtonCode.KEY_NONE) end
    RT.show_mode()
    log("[RESET ALL] every setting back to the defaults (General, Visuals, Activator, Heroes, Items)")
end)
ui.reset_everything:ToolTip("Resets EVERYTHING to the defaults.\n\u{2022}  General and Visuals (Cooldown Tracker included)\n\u{2022}  Activator: priority order, items, abilities, directions, key\n\u{2022}  Heroes and Items: every switch and slider")

ui.show_cooldown = grp_visual:Switch("Cooldown Tracker", true, CFG.SET_ICONS.cooldown)
ui.show_cooldown:ToolTip("Shows when your next defense is ready.\n\u{2022}  Ready \u{2014} any defense on in Activator is ready\n\u{2022}  Countdown \u{2014} until the first one is back\n\u{2022}  Open the menu and drag it to move it")
do
    local gear = ui.show_cooldown:Gear("Cooldown Tracker")
    ui.cd_style = gear:Combo("Style", { "Icon", "Text" }, cfg.cd_style)
    ui.cd_style:ToolTip("How the tracker looks.\n\u{2022}  Icon \u{2014} item icon with the cooldown\n\u{2022}  Text \u{2014} the word only, filling up as it recharges")
    ui.cd_word = gear:Combo("Word", { "READY", "COUNTER" }, cfg.cd_word)
    ui.cd_word:ToolTip("Word shown by the Text style and on the Icon when ready.")
    ui.cd_size = gear:Slider("Size", 24, 160, cfg.cd_size, "%d px")
    ui.cd_tilt = gear:Slider("Tilt", -30, 30, cfg.cd_tilt, "%d\u{00B0}")
    ui.cd_tilt:ToolTip("Slope of the word and the Icon.\n\u{2022}  Positive \u{2014} rising to the right\n\u{2022}  The health bar uses 12")
    ui.cd_opacity = gear:Slider("Opacity", 10, 100, cfg.cd_opacity, "%d%%")
    ui.cd_shape = gear:Combo("Shape", { "Square", "Circle" }, cfg.cd_shape)
    ui.cd_shape:ToolTip("Shape of the Icon style.")
    ui.cd_text = gear:Switch("Show Seconds", cfg.cd_text)
    ui.cd_texture = gear:Switch("Texture", true)
    ui.cd_texture:ToolTip("Fills the letters with the health bar texture.")
    local cd_defaults = {}
    for _, k in ipairs({ "cd_style", "cd_word", "cd_size", "cd_tilt", "cd_opacity", "cd_shape", "cd_text", "cd_texture" }) do
        cd_defaults[k] = cfg[k]
    end
    function ui.reset_cd_fn()
        for k, v in pairs(cd_defaults) do
            pcall(ui[k].Set, ui[k], v)
            cfg[k] = v
        end
        cd_icon.pos = nil
        pcall(function() db.foresight_cd_icon = nil end)
        log("[ICON] settings and position back to the defaults")
    end
    local reset_cd = gear:Button("Reset to defaults", function() ui.reset_cd_fn() end)
    reset_cd:ToolTip("Resets every Cooldown Tracker setting and its position.")
end
ui.show_threats = grp_visual:Switch("Threat Indicators", false, CFG.SET_ICONS.threats)
ui.show_threats:ToolTip("Shows on screen what happened to each threat.\n\u{2022}  Green \u{2014} defense used\n\u{2022}  Gray \u{2014} ignored, with the reason")
bind(ui.enable,        function(v) cfg.enable = v; if not v then pending = {}; retry.btn = nil end end)
bind(ui.view_angle,    function(v) cfg.view_angle = v end)
bind(ui.show_threats,  function(v) cfg.show_threats = v end)
bind(ui.show_cooldown, function(v) cfg.show_cooldown = v end)
bind(ui.cd_size,       function(v) cfg.cd_size = v end)
bind(ui.cd_shape,      function(v) cfg.cd_shape = v end)
bind(ui.cd_text,       function(v) cfg.cd_text = v end)
bind(ui.cd_opacity,    function(v) cfg.cd_opacity = v end)
bind(ui.cd_style,      function(v) cfg.cd_style = v end)
bind(ui.cd_word,       function(v) cfg.cd_word = v end)
bind(ui.cd_tilt,       function(v) cfg.cd_tilt = v end)
bind(ui.cd_texture,    function(v) cfg.cd_texture = v end)

do
    local function sorted_keys(t)
        local k = {}
        for key in pairs(t) do k[#k + 1] = key end
        table.sort(k)
        return k
    end

    local hero_keys = sorted_keys(HEROES)
    table.sort(hero_keys, function(x, y) return HEROES[x].name:lower() < HEROES[y].name:lower() end)

    ui.tab_activator = tab_root:Create("Activator")
    local tab_heroes = tab_root:Create("Heroes")
    ui.tab_items = tab_root:Create("Items")
    CFG.BET_ABILITIES = { venator_ira_domini = true, paradox_carbine = true, lash_death_slam = true, apollo_ult = true,
        vindicta_execute = true, doorman_hotel_cast = true, item_warp_stone = true, grey_talon_owl = true }
    CFG.HERO_GROUP_ID = { abrams = 1, apollo = 2, baba = 3, bebop = 4, billy = 5, calico = 6, celeste = 7, danny = 8,
        doorman = 9, drifter = 10, dynamo = 11, grey_talon = 12, haze = 13, holiday = 14, infernus = 15, ivy = 16,
        kelvin = 17, geist = 18, lash = 19, mcginnis = 20, mina = 21, mirage = 22, mo_krill = 23, nurse = 24, paige = 25,
        paradox = 26, pocket = 27, ratking = 28, rem = 29, seven = 30, shiv = 31, silver = 32, sinclair = 33, solomon = 34,
        venator = 35, victor = 36, vindicta = 37, violet = 38, viscous = 39, vyper = 40, warden = 41, wraith = 42,
        yamato = 43 }
    ui.HP_TIP_TH = "Only reacts to this ability while your health is at or below this.\n\u{2022}  100%% \u{2014} always\n\u{2022}  above it nothing is used against it: no parry, no dodge, no item"
    ui.HP_TIP = "Only used while your health is at or below this.\n\u{2022}  100%% \u{2014} always\n\u{2022}  50%% \u{2014} saved for when you are at half health or less"
    ui.BET_TIP = "BET MODE\nNo warning before the hit.\n\u{2022}  Parries at the most likely moment\n\u{2022}  May miss or waste the Counterspell"
    ui.DELAY_TIP = "Parries later than the calibrated moment.\n\u{2022}  0 \u{2014} calibrated"
    ui.ATTACKS_TIP = "Which of this ability's attacks to parry."
    ui.DIR_TIP = "Where the dodge sends you.\n\u{2022}  Aim \u{2014} where you are aiming\n\u{2022}  Up 75\u{00B0} \u{2014} up and forward\n\u{2022}  Smart Dodge \u{2014} out of the hit area, then away from the enemy\n\u{2022}  Smart Engage \u{2014} out of the hit area, then toward the enemy\nAim Mode says whether your camera turns."
    ui.DIR_TIP_FLAT = "Where the dodge sends you.\n\u{2022}  Aim \u{2014} where you are aiming\n\u{2022}  Smart Dodge \u{2014} out of the hit area, then away from the enemy\n\u{2022}  Smart Engage \u{2014} out of the hit area, then toward the enemy\nAim Mode says whether your camera turns."
    ui.AIM_TIP = "How your hero is pointed before every defense that aims.\n\u{2022}  Silent \u{2014} aims without moving your screen\n\u{2022}  Smooth \u{2014} your camera turns little by little, starting before the dodge when there is time\nApplies to the dodges that move you, Warp Stone and Apollo's Riposte."
    ui.DIR_TIP_ROW = "Where the dodge sends you.\n\u{2022}  Off \u{2014} never used\n\u{2022}  Aim \u{2014} where you are aiming\n\u{2022}  Up 75\u{00B0} \u{2014} up and forward\n\u{2022}  Smart Dodge \u{2014} out of the hit area, then away from the enemy\n\u{2022}  Smart Engage \u{2014} out of the hit area, then toward the enemy\nAim Mode says whether your camera turns."
    ui.OWN_TIP = "Uses its own defenses instead of the Activator.\n\u{2022}  Off \u{2014} follows the Activator (rows greyed)\n\u{2022}  On \u{2014} only the rows below count, even what the Activator has off"
    ui.ORDER_TIP = "Order in which defenses are tried against this.\n\u{2022}  Left \u{2014} first; drag an icon to reorder\n\u{2022}  Green \u{2014} on (switch them in Items and Abilities)\n\u{2022}  Hero Ability \u{2014} your hero's dodge"
    ui.ITEMS_TIP = "Items used against this.\n\u{2022}  Click an icon to turn it on or off\n\u{2022}  Only items that can work here are shown"
    ui.ABIL_TIP = "Hero dodges used against this.\n\u{2022}  Click a hero to turn the dodge on or off\n\u{2022}  Only the hero you play can dodge"
    ui.MODE_TIP = "Key that cycles the dodge mode of Warp Stone, Mina and Mirage.\n\u{2022}  Aim, Up 75\u{00B0}, Smart Dodge, Smart Engage\n\u{2022}  Mirage uses Aim for Up 75\u{00B0}\n\u{2022}  The current mode shows in the bind list"
    ui.hspec, ui.egrey, ui.hero_apply, ui.reset_by_key, ui.mirrors, ui.egroups = {}, {}, {}, {}, {}, {}
    ui.attacks = {}
    function RT.read_attacks(key, w)
        for _, n in ipairs(ACTIVE[key].attacks) do
            local ok, v = pcall(w.Get, w, n)
            if ok and type(v) == "boolean" then cfg.opt[key].attacks[n] = v end
        end
    end
    function RT.attacks_proxy(key, w)
        local list, p = ACTIVE[key].attacks, {}
        function p.Get()
            local on = {}
            for _, n in ipairs(list) do
                local ok, v = pcall(w.Get, w, n)
                if ok and v == true then on[#on + 1] = n end
            end
            return table.concat(on, ",")
        end
        function p.Set(_, s)
            local on = {}
            for n in tostring(s):gmatch("[^,]+") do on[#on + 1] = n end
            pcall(w.Set, w, on)
        end
        function p.SetCallback(_, fn) w:SetCallback(function() fn(p) end) end
        return p
    end
    local used_names = {}
    ui.headers = {}
    function ui.header(g, name, icon, tip, greyed, set)
        local sw = g:Switch(name, true, icon)
        sw:ToolTip(tip)
        pcall(sw.ForceLocalization, sw, ui.bold_text(name))
        local h = { sw = sw }
        function h.apply(v)
            h.last = v
            set(v)
            for _, w in ipairs(greyed) do pcall(w.Disabled, w, not v) end
        end
        bind(sw, h.apply)
        ui.headers[#ui.headers + 1] = h
        return h
    end
    function ui.row_tip(key)
        local t = CFG.ORDER_VS[key] and fmt("Defenses are tried in a fixed order here, ignoring the Order in the "
            .. "Activator:\n\u{2022}  %s", table.concat(CFG.ORDER_VS[key], " \u{203A} "))
        if CFG.BET_ABILITIES[key] then t = t and (ui.BET_TIP .. "\n\n" .. t) or ui.BET_TIP end
        return t
    end

    function ui.hp_slider(gear, key, th)
        local w = gear:Slider("Below HP", CFG.HP_MIN, 100, 100, "%d%%")
        pcall(w.ForceLocalization, w, "Use Below HP")
        w:ToolTip(th and ui.HP_TIP_TH or ui.HP_TIP)
        bind(w, function(v) (th and cfg.hp_th or cfg.hp)[key] = v end)
        local t = th and "hp_th" or "hp"
        ui[t] = ui[t] or {}
        ui[t][key] = w
        return w
    end

    function ui.hp_gear(w, key, th)
        local gear = w:Gear("Health")
        local hp = ui.hp_slider(gear, key, th)
        local store = th and cfg.hp_th or cfg.hp
        local function reset(quiet)
            pcall(hp.Set, hp, 100)
            store[key] = 100
            if not quiet then log("[RESET] %s: sliders back to the code defaults", key) end
        end
        ui.reset_fns = ui.reset_fns or {}
        ui.reset_fns[#ui.reset_fns + 1] = reset
        gear:Button("Reset to defaults", function() reset(false) end)
        return gear
    end

    ui.tdef, ui.dodge_tips = {}, {}
    for _, d in ipairs(CFG.DODGES) do
        local hn = HEROES[d.hero].name
        ui.dodge_tips[hn] = fmt("%s %d \u{00B7} %s", hn, d.slot, d.name)
    end

    function ui.unstop_static(key)
        local list = CFG.THREAT_EFFECTS[key]
        if not list then return true end
        for _, e in ipairs(list) do if cfg.unstop[e] then return true end end
        return false
    end

    function ui.td_state(key)
        local a = ACTIVE[key]
        local own = cfg.own[key] == true
        local st = { own = own, on = {}, dodge = {} }
        if own then
            st.order = RT.fix_order(key, cfg.own_order[key])
        else
            st.order = RT.fix_order(key, CFG.ORDER_VS[key] or cfg.def_order)
        end
        for _, id in ipairs(RT.threat_ids(key)) do
            if id ~= "Hero Ability" then
                local v
                if own then
                    v = RT.threat_on(a, id)
                else
                    v = RT.def_enabled(id) and (not RT.def_by_id[id].filter or ui.unstop_static(key))
                end
                st.on[id] = v == true
            end
        end
        local any = false
        for _, d in ipairs(CFG.DODGES) do
            local v
            if own then v = RT.dodge_on(a, d) else v = cfg.dodge[d.key] == true end
            st.dodge[d.key] = v == true
            any = any or v == true
        end
        if own then st.on["Hero Ability"] = any else st.on["Hero Ability"] = RT.def_enabled("Hero Ability") end
        return st
    end

    function ui.td_items(key, kind, st)
        local items, sig = {}, {}
        local function add(id, img, on)
            items[#items + 1] = { id, img, on, nameId = id, imagePath = img, isEnabled = on }
            sig[#sig + 1] = id .. (on and "+" or "-")
        end
        if kind == "order" then
            for _, id in ipairs(st.order) do add(id, RT.def_by_id[id].image, st.on[id] == true) end
        elseif kind == "items" then
            for _, e in ipairs(CFG.DEFENSES) do
                if e.id ~= "Hero Ability" and st.on[e.id] ~= nil then add(e.id, e.image, st.on[e.id] == true) end
            end
        else
            for _, d in ipairs(CFG.DODGES) do
                local h = HEROES[d.hero]
                add(h.name, h.icon, st.dodge[d.key] == true)
            end
        end
        return items, table.concat(sig, ",")
    end

    function ui.td_sig(w)
        local ok, ids = pcall(w.List, w)
        if not ok or type(ids) ~= "table" then return "" end
        local sig = {}
        for _, id in ipairs(ids) do
            local okg, v = pcall(w.Get, w, id)
            sig[#sig + 1] = tostring(id) .. ((okg and v == true) and "+" or "-")
        end
        return table.concat(sig, ",")
    end

    function ui.td_push(key)
        local td = ui.tdef[key]
        if not td then return end
        local st = ui.td_state(key)
        for _, r in ipairs(td.rows) do
            local items, sig = ui.td_items(key, r.kind, st)
            if (r.want or ui.td_sig(r.w)) ~= sig then
                pcall(r.w.Update, r.w, items, true)
                for _, it in ipairs(items) do
                    local ok, v = pcall(r.w.Get, r.w, it[1])
                    if not ok or v ~= it[3] then pcall(r.w.Set, r.w, it[1], it[3]) end
                end
            end
            r.want = sig
            if r.dis ~= not st.own then
                r.dis = not st.own
                pcall(r.w.Disabled, r.w, r.dis)
            end
        end
    end

    function ui.td_gsig()
        local p = { table.concat(cfg.def_order, ">") }
        for _, e in ipairs(CFG.DEFENSES) do p[#p + 1] = RT.def_enabled(e.id) and "1" or "0" end
        for _, d in ipairs(CFG.DODGES) do p[#p + 1] = cfg.dodge[d.key] and "1" or "0" end
        for _, en in ipairs(CFG.EFFECT_NAMES) do p[#p + 1] = cfg.unstop[en[1]] and "1" or "0" end
        return table.concat(p)
    end

    function ui.td_push_all(force)
        local g = ui.td_gsig()
        if not force and g == ui.td_last then return end
        ui.td_last = g
        for key in pairs(ui.tdef) do
            if force or not cfg.own[key] then ui.td_push(key) end
        end
    end

    function ui.td_read(key, r)
        if r.kind == "order" then
            local ok, ids = pcall(r.w.List, r.w)
            if ok and type(ids) == "table" and #ids > 0 then cfg.own_order[key] = RT.fix_order(key, ids) end
        elseif r.kind == "items" then
            local t = cfg.own_on[key] or {}
            cfg.own_on[key] = t
            for _, id in ipairs(RT.threat_ids(key)) do
                if id ~= "Hero Ability" then
                    local ok, v = pcall(r.w.Get, r.w, id)
                    if ok and type(v) == "boolean" then t[id] = v end
                end
            end
        else
            local t = cfg.own_dodge[key] or {}
            cfg.own_dodge[key] = t
            for _, d in ipairs(CFG.DODGES) do
                local ok, v = pcall(r.w.Get, r.w, HEROES[d.hero].name)
                if ok and type(v) == "boolean" then t[d.key] = v end
            end
        end
    end

    function ui.td_save(key)
        local s
        if cfg.own[key] then
            local x, d = {}, {}
            for _, id in ipairs(RT.threat_ids(key)) do
                if cfg.own_on[key] and cfg.own_on[key][id] == false then x[#x + 1] = id end
            end
            for _, dd in ipairs(CFG.DODGES) do
                if cfg.own_dodge[key] and cfg.own_dodge[key][dd.key] == false then d[#d + 1] = dd.key end
            end
            s = "o=" .. table.concat(RT.fix_order(key, cfg.own_order[key]), ">") .. ";x=" .. table.concat(x, ">")
                .. ";d=" .. table.concat(d, ">")
        end
        pcall(function() db["foresight_own_" .. key] = s end)
    end

    function ui.td_load(key)
        local okr, s = pcall(function() return db["foresight_own_" .. key] end)
        if not okr or type(s) ~= "string" then return false end
        local o, x, d = s:match("^o=([^;]*);x=([^;]*);d=(.*)$")
        if not o then return false end
        local function split(t)
            local r = {}
            for part in t:gmatch("[^>]+") do r[#r + 1] = part end
            return r
        end
        cfg.own_order[key] = RT.fix_order(key, split(o))
        local on, dg = {}, {}
        for _, id in ipairs(RT.threat_ids(key)) do if id ~= "Hero Ability" then on[id] = true end end
        for _, id in ipairs(split(x)) do if on[id] then on[id] = false end end
        for _, dd in ipairs(CFG.DODGES) do dg[dd.key] = true end
        for _, k in ipairs(split(d)) do if dg[k] then dg[k] = false end end
        cfg.own_on[key], cfg.own_dodge[key] = on, dg
        return true
    end

    function ui.td_set_own(key, v)
        v = v == true
        if (cfg.own[key] == true) == v then return end
        if v then
            local st = ui.td_state(key)
            local on, dg = {}, {}
            for id, x in pairs(st.on) do if id ~= "Hero Ability" then on[id] = x end end
            for k, x in pairs(st.dodge) do dg[k] = x end
            cfg.own[key] = true
            cfg.own_order[key], cfg.own_on[key], cfg.own_dodge[key] = st.order, on, dg
        else
            cfg.own[key] = nil
            cfg.own_order[key], cfg.own_on[key], cfg.own_dodge[key] = nil, nil, nil
        end
        ui.td_save(key)
        ui.td_push(key)
    end

    function ui.td_changed(key, r)
        local sig = ui.td_sig(r.w)
        if sig == "" or sig == r.want then return end
        r.want = sig
        if cfg.own[key] then
            local was = RT.own_text(key)
            ui.td_read(key, r)
            local now_text = RT.own_text(key)
            if now_text ~= was then
                ui.td_save(key)
            end
        end
        ui.td_push(key)
    end

    function ui.td_register(key, w)
        local td = ui.tdef[key]
        if not td then
            td = { own = {}, rows = {} }
            ui.tdef[key] = td
        end
        td.own[#td.own + 1] = w.own
        for _, kind in ipairs({ "order", "items", "abil" }) do
            local r = { w = w[kind], kind = kind }
            td.rows[#td.rows + 1] = r
            r.w:SetCallback(function() ui.td_changed(key, r) end)
        end
    end

    function ui.td_init(key, w)
        local ok, v = pcall(w.own.Get, w.own)
        if ok and v == true then
            cfg.own[key] = true
            if not ui.td_load(key) then
                for _, r in ipairs(ui.tdef[key].rows) do ui.td_read(key, r) end
                ui.td_save(key)
            end
        end
        w.own:SetCallback(function(x)
            local okg, vv = pcall(x.Get, x)
            if okg then ui.td_set_own(key, vv == true) end
        end)
    end

    function ui.td_reset(key)
        local td = ui.tdef[key]
        if not td then return end
        for _, sw in ipairs(td.own) do pcall(sw.Set, sw, false) end
        ui.td_set_own(key, false)
    end

    function ui.def_widgets(gear, a, w)
        local st = ui.td_state(a.key)
        w.own = gear:Switch("Own Defenses", false)
        w.own:ToolTip(ui.OWN_TIP)
        w.order = gear:MultiSelect("Order", (ui.td_items(a.key, "order", st)), true)
        pcall(w.order.DragAllowed, w.order, true)
        w.order:ToolTip(ui.ORDER_TIP)
        w.items = gear:MultiSelect("Items", (ui.td_items(a.key, "items", st)), true)
        pcall(w.items.DragAllowed, w.items, false)
        w.items:ToolTip(ui.ITEMS_TIP)
        w.abil = gear:MultiSelect("Abilities", (ui.td_items(a.key, "abil", st)), true)
        pcall(w.abil.DragAllowed, w.abil, false)
        w.abil:ToolTip(ui.ABIL_TIP)
        pcall(w.abil.UpdateToolTips, w.abil, ui.dodge_tips)
    end

    function ui.gear_widgets(gear, a, spec)
        local w = {}
        ui.def_widgets(gear, a, w)
        w.hp = gear:Slider("Below HP", CFG.HP_MIN, 100, 100, "%d%%")
        pcall(w.hp.ForceLocalization, w.hp, "Use Below HP")
        w.hp:ToolTip(ui.HP_TIP_TH)
        if a.attacks then
            w.attacks = gear:MultiCombo("Attacks", a.attacks, a.attacks_on or a.attacks)
            w.attacks:ToolTip(ui.ATTACKS_TIP)
        end
        if not spec.items_only then
            w.offset = gear:Slider("Added Delay", 0, 3000, 0, "%d ms")
            pcall(w.offset.ForceLocalization, w.offset, "Extra Delay")
            w.offset:ToolTip(ui.DELAY_TIP)
        end
        if spec.reach_tip and not spec.items_only then
            w.reach = gear:Slider("Reach", 50, 200, 100, "%d%%")
            w.reach:ToolTip(spec.reach_tip)
        end
        if spec.size_tip and not spec.items_only then
            w.size = gear:Slider("Size", 50, 200, 100, "%d%%")
            w.size:ToolTip(spec.size_tip)
        end
        return w
    end

    function ui.ability_row(g, a, label, greyed, icon, no_gear)
        local sw = icon and g:Switch(label, a.default, icon) or g:Switch(label, a.default)
        if CFG.BET_ABILITIES[a.key] and not icon then pcall(sw.Icon, sw, "\u{f522}") end
        local rtip = ui.row_tip(a.key)
        if rtip then sw:ToolTip(rtip) end
        ui.ability[a.key] = sw
        local spec = { key = a.key, label = label, default = a.default, items_only = no_gear }
        bind(sw, function(v) cfg.ability[a.key] = v end)

        greyed[#greyed + 1] = sw
        local gear = sw:Gear("Reaction")
        greyed[#greyed + 1] = gear

        local t = cfg.tune[a.key]
        local external = false
        for _, s in ipairs(a.signals) do if s.kind ~= "self_modifier" then external = true end end
        local track_spec = a.timing.track
        for _, s in ipairs(a.signals) do
            if not track_spec and s.timing and s.timing.track then track_spec = s.timing.track end
        end
        local function fl(x) return x and math.floor(x) or nil end
        local base = {
            range = external and fl(a.range) or a.range,
            damage_radius = external and fl(a.damage_radius) or a.damage_radius,
            fov = fl(a.fov), width = fl(a.width), side_margin = fl(a.side_margin), close_width = fl(a.close_width),
            body_contact = fl(a.body_contact), area_forward = a.area and fl(a.area.forward),
            area_radius = a.area and fl(a.area.radius), trigger = track_spec and fl(track_spec.trigger),
        }
        for _, k in ipairs({ "range", "damage_radius", "close_width", "body_contact" }) do
            if base[k] == 0 then base[k] = nil end
        end
        t.min_range = fl(a.min_range)
        if t.min_range == 0 then t.min_range = nil end
        local off_ms = math.floor((a.offset or 0) * 1000 + 0.5)
        local point = false
        for _, s in ipairs(a.signals) do
            if s.positioned or s.ballistic or s.arc or s.fuse or s.target_class or s.aim_ballistic or s.line
                or s.bounce or s.cylinder then point = true end
        end
        local SHAPE = { "width", "fov", "side_margin", "close_width", "area_forward", "area_radius", "body_contact" }
        local reach_keys, size_keys
        if point then
            reach_keys = { "trigger" }
            size_keys = { "range", "damage_radius", table.unpack(SHAPE) }
        elseif a.aim == "none" then
            reach_keys = { "range" }
            size_keys = { "damage_radius", "trigger", table.unpack(SHAPE) }
        else
            reach_keys = { "range", "damage_radius", "trigger" }
            size_keys = SHAPE
        end
        local NAMES = { range = "Range", damage_radius = "Hit Radius", trigger = "Trigger Distance", width = "Width",
            fov = "FOV", side_margin = "Side Margin", close_width = "Close Width", area_forward = "Area Forward",
            area_radius = "Area Radius", body_contact = "Body Contact" }
        local function listing(keys)
            local parts = {}
            for _, k in ipairs(keys) do
                if base[k] then
                    if k == "fov" then
                        parts[#parts + 1] = fmt("%s %d\u{00B0}", NAMES[k], base[k])
                    else
                        parts[#parts + 1] = fmt("%s %d m", NAMES[k], math.floor(base[k] / 39.37 + 0.5))
                    end
                end
            end
            return parts
        end
        local reach_list, size_list = listing(reach_keys), listing(size_keys)
        if #reach_list > 0 then
            spec.reach_tip = "How far it reaches.\n\u{2022}  100% \u{2014} calibrated: " .. table.concat(reach_list, ", ")
        end
        if #size_list > 0 then
            spec.size_tip = "How big the hit area is.\n\u{2022}  100% \u{2014} calibrated: " .. table.concat(size_list, ", ")
        end

        local tune = {}
        if gear then
            local w = ui.gear_widgets(gear, a, spec)
            ui.td_register(a.key, w)
            ui.td_init(a.key, w)
            bind(w.hp, function(v) cfg.hp_th[a.key] = v end)
            ui.hp_th = ui.hp_th or {}
            ui.hp_th[a.key] = w.hp
            if w.attacks then
                ui.attacks[a.key] = w.attacks
                w.attacks:SetCallback(function(mw) RT.read_attacks(a.key, mw) end, true)
            end
            tune.offset, tune.reach, tune.size = w.offset, w.reach, w.size
        end
        local key_name = a.key
        local function apply(extra_ms, reach_pct, size_pct)
            for k, v in pairs(base) do t[k] = v end
            if reach_pct ~= 100 then
                for _, k in ipairs(reach_keys) do if base[k] then t[k] = base[k] * reach_pct / 100 end end
            end
            if size_pct ~= 100 then
                for _, k in ipairs(size_keys) do if base[k] then t[k] = base[k] * size_pct / 100 end end
            end
            if t.fov then t.fov = min(t.fov, 170) end
            t.offset = (off_ms + extra_ms) / 1000
            t.reach_pct, t.size_pct, t.extra_ms = reach_pct, size_pct, extra_ms
        end
        local function read(g)
            local function get(w, d)
                if not w then return d end
                if g then return g(w, d) end
                local ok, v = pcall(w.Get, w)
                return (ok and type(v) == "number") and v or d
            end
            local e, r, z = get(tune.offset, 0), get(tune.reach, 100), get(tune.size, 100)
            if e ~= t.extra_ms or r ~= t.reach_pct or z ~= t.size_pct then
                apply(e, r, z)
            end
        end
        apply(0, 100, 100)
        tune.sync = read
        if tune.offset then bind(tune.offset, function() read() end) end
        if tune.reach then bind(tune.reach, function() read() end) end
        if tune.size then bind(tune.size, function() read() end) end
        ui.tune[a.key] = tune

        local function reset_sliders(quiet)
            local hpw = (ui.hp_th or {})[a.key]
            if hpw then pcall(hpw.Set, hpw, 100) end
            cfg.hp_th[a.key] = 100
            if tune.offset then pcall(tune.offset.Set, tune.offset, 0) end
            if tune.reach then pcall(tune.reach.Set, tune.reach, 100) end
            if tune.size then pcall(tune.size.Set, tune.size, 100) end
            apply(0, 100, 100)
            if not quiet then log("[RESET] %s: sliders back to the code defaults", key_name) end
        end
        ui.reset_fns = ui.reset_fns or {}
        ui.reset_fns[#ui.reset_fns + 1] = reset_sliders
        ui.reset_by_key[a.key] = reset_sliders
        if gear then
            gear:Button("Reset to defaults", function() reset_sliders(false); ui.td_reset(a.key); ui.sync_mirrors() end)
        end
        return spec
    end

    local next_group_id = 100
    for _, hk in ipairs(hero_keys) do
        local h = HEROES[hk]
        local gid = CFG.HERO_GROUP_ID[hk]
        if not gid then next_group_id = next_group_id + 1; gid = next_group_id end
        local g = tab_heroes:Create(string.rep("\u{2800}", gid), Enum.GroupSide.FullWidth)
        local mine = {}
        for _, a in pairs(ACTIVE) do if a.hero == hk then mine[#mine + 1] = a end end
        if #mine > 0 then
            table.sort(mine, function(x, y)
                local fx, fy = x.form or "", y.form or ""
                if fx ~= fy then return fx < fy end
                local sx, sy = x.slot or 99, y.slot or 99
                if sx ~= sy then return sx < sy end
                return x.name < y.name
            end)
            local hname = h.name:upper()
            local hsw = g:Switch(hname, true, h.icon)
            local htip = "Turn off to ignore all of " .. h.name .. "'s abilities."
            hsw:ToolTip(htip)
            pcall(hsw.ForceLocalization, hsw, ui.bold_text(hname))
            ui.hero[hk] = hsw
            ui.hspec[hk] = { gid = gid, hname = hname, icon = h.icon, tip = htip, list = {} }
            used_names[hname] = true
            local greyed = {}
            for _, a in ipairs(mine) do
                local label = a.slot and fmt("%s%d \u{00B7} %s", a.form and (a.form .. " ") or "", a.slot, a.name) or a.name
                if used_names[label] then label = a.name .. " (" .. h.name .. ")" end
                used_names[label] = true
                local spec = ui.ability_row(g, a, label, greyed)
                local hl = ui.hspec[hk].list
                hl[#hl + 1] = spec
            end
            ui.hero_apply[hk] = function(v)
                cfg.hero[hk] = v
                for _, w in ipairs(greyed) do pcall(w.Disabled, w, not v) end
                for _, w in ipairs(ui.egrey[hk] or {}) do pcall(w.Disabled, w, not v) end
            end
            bind(hsw, ui.hero_apply[hk])
        else
            g:Label(ui.bold_text(h.name:upper()), h.icon)
            g:Label("Coming Soon")
            ui.hspec[hk] = { gid = gid, hname = h.name:upper(), icon = h.icon, soon = true }
        end
    end

    function ui.sync_mirrors()
        for _, m in ipairs(ui.mirrors) do
            local okh, vh = pcall(m.h.Get, m.h)
            local oke, ve = pcall(m.e.Get, m.e)
            if okh and oke and vh ~= nil then
                if vh ~= m.last then
                    m.last = vh
                    if ve ~= vh then pcall(m.e.Set, m.e, vh) end
                elseif ve ~= nil and ve ~= m.last then
                    m.last = ve
                    pcall(m.h.Set, m.h, ve)
                    m.apply(ve)
                end
            end
        end
    end

    function ui.mirror(h, e, apply)
        if not h or not e then return end
        local m = { h = h, e = e, apply = apply }
        local ok, v = pcall(h.Get, h)
        if ok and v ~= nil then m.last = v; pcall(e.Set, e, v) end
        ui.mirrors[#ui.mirrors + 1] = m
        h:SetCallback(function(w)
            local okw, vw = pcall(w.Get, w)
            if okw and vw ~= nil and vw ~= m.last then m.last = vw; pcall(e.Set, e, vw) end
        end)
        e:SetCallback(function(w)
            local okw, vw = pcall(w.Get, w)
            if okw and vw ~= nil and vw ~= m.last then m.last = vw; pcall(h.Set, h, vw); apply(vw) end
        end)
    end

    function ui.show_enemies()
        local any = false
        for hk, g in pairs(ui.egroups) do
            local here = enemies.present[hk] == true
            any = any or here
            pcall(g.Visible, g, here)
        end
        if ui.enone then pcall(ui.enone.Visible, ui.enone, not any) end
    end

    ui.tab_enemies = tab_root:Create("Enemies")
    ui.enone = ui.tab_enemies:Create(string.rep("\u{2800}", 100), Enum.GroupSide.FullWidth)
    ui.enone:Label("No enemies detected")
    for _, hk in ipairs(hero_keys) do
        local s = ui.hspec[hk]
        local g = ui.tab_enemies:Create(string.rep("\u{2800}", s.gid), Enum.GroupSide.FullWidth)
        ui.egroups[hk] = g
        if s.soon then
            g:Label(ui.bold_text(s.hname), s.icon)
            g:Label("Coming Soon")
        else
            local hsw = g:Switch(s.hname, true, s.icon)
            hsw:ToolTip(s.tip)
            pcall(hsw.ForceLocalization, hsw, ui.bold_text(s.hname))
            ui.mirror(ui.hero[hk], hsw, ui.hero_apply[hk])
            local grey = {}
            ui.egrey[hk] = grey
            for _, sp in ipairs(s.list) do
                local key, tn = sp.key, ui.tune[sp.key]
                local sw = g:Switch(sp.label, sp.default)
                if CFG.BET_ABILITIES[key] then pcall(sw.Icon, sw, "\u{f522}") end
                local ertip = ui.row_tip(key)
                if ertip then sw:ToolTip(ertip) end
                ui.mirror(ui.ability[key], sw, function(v) cfg.ability[key] = v end)
                local gear = sw:Gear("Reaction")
                grey[#grey + 1] = sw
                grey[#grey + 1] = gear
                local w = ui.gear_widgets(gear, ACTIVE[key], sp)
                local function resync() tn.sync() end
                ui.td_register(key, w)
                ui.mirror(ui.tdef[key].own[1], w.own, function(v) ui.td_set_own(key, v == true) end)
                ui.mirror(ui.hp_th[key], w.hp, function(v) cfg.hp_th[key] = v end)
                if w.attacks then
                    ui.mirror(RT.attacks_proxy(key, ui.attacks[key]), RT.attacks_proxy(key, w.attacks),
                        function() RT.read_attacks(key, ui.attacks[key]) end)
                end
                ui.mirror(tn.offset, w.offset, resync)
                if w.reach then ui.mirror(tn.reach, w.reach, resync) end
                if w.size then ui.mirror(tn.size, w.size, resync) end
                gear:Button("Reset to defaults", function()
                    ui.reset_by_key[key](false)
                    ui.td_reset(key)
                    ui.sync_mirrors()
                end)
            end
            ui.hero_apply[hk](cfg.hero[hk] ~= false)
        end
    end
    ui.show_enemies()

    for tier = 1, CFG.ITEM_TIERS do
        local list = {}
        for _, a in pairs(ACTIVE) do if a.hero == CFG.ITEM_HERO and a.tier == tier then list[#list + 1] = a end end
        table.sort(list, function(x, y) return x.name < y.name end)
        local g = ui.tab_items:Create(string.rep("\u{2800}", tier), Enum.GroupSide.FullWidth)
        local name = "TIER " .. tier
        if #list == 0 then
            g:Label(ui.bold_text(name), CFG.TIER_ICONS[tier])
            g:Label("Coming Soon")
        else
            local greyed = {}
            local h = ui.header(g, name, CFG.TIER_ICONS[tier],
                "Turn off to ignore all Tier " .. tier .. " items.", greyed,
                function(v) cfg.tier[tier] = v end)
            for _, a in ipairs(list) do ui.ability_row(g, a, a.name, greyed, a.icon, true) end
            local ok, v = pcall(h.sw.Get, h.sw)
            h.apply(not ok or v ~= false)
        end
    end
end
function RT.read_defenses(w)
    local okl, ids = pcall(w.List, w)
    local order, seen, found = {}, {}, 0
    if okl and type(ids) == "table" then
        for _, id in ipairs(ids) do
            if type(id) == "string" and RT.def_by_id[id] and not seen[id] then
                order[#order + 1], seen[id], found = id, true, found + 1
            end
        end
    end
    for _, id in ipairs(CFG.DEF_ORDER) do
        if not seen[id] then order[#order + 1] = id end
    end
    local was = table.concat(cfg.def_order, " > ")
    cfg.def_order = order
    if found > 0 then
        local saved = table.concat(order, ">")
        pcall(function() if db.foresight_priority ~= saved then db.foresight_priority = saved end end)
    end
    local s = table.concat(order, " > ")
    if s ~= was or (found == 0 and not RT.def_empty_logged) then
        if found == 0 then RT.def_empty_logged = true end
    end
    RT.sync_ticks(w)
end

function RT.sync_ticks(w)
    if not w or RT.tick_busy then return end
    RT.tick_busy = true
    for _, e in ipairs(CFG.DEFENSES) do
        local want = RT.def_enabled(e.id)
        local ok, v = pcall(w.Get, w, e.id)
        if not ok or v ~= want then pcall(w.Set, w, e.id, want) end
    end
    RT.tick_busy = false
    if ui.td_push_all then ui.td_push_all() end
end

function RT.load_priority(w)
    local okr, s = pcall(function() return db.foresight_priority end)
    if not okr or type(s) ~= "string" or s == "" then return end
    local list = {}
    for id in s:gmatch("[^>]+") do list[#list + 1] = id end
    local order, seen = {}, {}
    for _, id in ipairs(list) do
        if RT.def_by_id[id] and not seen[id] then order[#order + 1], seen[id] = id, true end
    end
    for _, id in ipairs(CFG.DEF_ORDER) do
        if not seen[id] then order[#order + 1] = id end
    end
    local okl, cur = pcall(w.List, w)
    if okl and type(cur) == "table" and table.concat(cur, ">") == table.concat(order, ">") then return end
    local items = {}
    for _, id in ipairs(order) do
        local e = RT.def_by_id[id]
        items[#items + 1] = { e.id, e.image, true, nameId = e.id, imagePath = e.image, isEnabled = true }
    end
    pcall(w.Update, w, items, true)
end

function RT.read_unstop(w)
    local any = false
    for _, en in ipairs(CFG.EFFECT_NAMES) do
        local ok, v = pcall(w.Get, w, en[2])
        if ok and type(v) == "boolean" then cfg.unstop[en[1]] = v end
        any = any or cfg.unstop[en[1]] == true
    end
    for _, e in ipairs(CFG.DEFENSES) do
        if e.filter and cfg.def_on[e.id] ~= any then
            cfg.def_on[e.id] = any
            RT.sync_ticks(ui.def_order)
        end
    end
    if ui.td_push_all then ui.td_push_all() end
end

function RT.mode_of(dw, v)
    local dd = CFG.DIRS[dw.dirs][dw.row and v or v + 1]
    for m, n in ipairs(CFG.MODES) do if dd and n == dd[1] then return m end end
    return nil
end

function RT.current_mode()
    for _, dw in ipairs(ui.dirw) do
        local ok, v = pcall(dw.w.Get, dw.w)
        if ok and type(v) == "number" and dw.dirs == "full" and not (dw.row and v == 0) then
            local m = RT.mode_of(dw, v)
            if m then return m end
        end
    end
    return 1
end

function RT.show_mode()
    if ui.mode_bind then pcall(ui.mode_bind.Properties, ui.mode_bind, "Dodge Mode", CFG.MODES[RT.current_mode()]) end
end

function RT.cycle_modes()
    local name = CFG.MODES[RT.current_mode() % #CFG.MODES + 1]
    for _, dw in ipairs(ui.dirw) do
        local ok, v = pcall(dw.w.Get, dw.w)
        if not (dw.row and ok and v == 0) then
            local idx = 1
            for i, dd in ipairs(CFG.DIRS[dw.dirs]) do if dd[1] == name then idx = i end end
            local nv = dw.row and idx or idx - 1
            pcall(dw.w.Set, dw.w, nv)
            dw.apply(nv)
        end
    end
    RT.show_mode()
end

function ui.delay_gear(sw, key, dirs, dir0, face, alt)
    local gear = sw:Gear("Dodge")
    local dcb
    if dirs then
        local names = {}
        for _, dd in ipairs(CFG.DIRS[dirs]) do names[#names + 1] = dd[1] end
        dcb = gear:Combo("Direction", names, dir0 or 0)
        dcb:ToolTip(dirs == "flat" and ui.DIR_TIP_FLAT or ui.DIR_TIP)
        ui.dirw[#ui.dirw + 1] = { w = dcb, apply = function(v) cfg.dir[key] = v end, default = dir0 or 0, dirs = dirs }
        bind(dcb, ui.dirw[#ui.dirw].apply)
    end
    local hp = ui.hp_slider(gear, key)
    local ms = gear:Slider("Added Delay", -math.floor(CFG.DODGE_LEAD_MAX * 1000), 3000, 0, "%d ms")
    pcall(ms.ForceLocalization, ms, "Extra Delay")
    ms:ToolTip("Moves the dodge from the calibrated moment.\n\u{2022}  negative \u{2014} earlier (up to 0.6 s before the hit)\n\u{2022}  0 \u{2014} calibrated\n\u{2022}  positive \u{2014} later")
    bind(ms, function(v) cfg.dodge_ms[key] = v end)
    ui.dodge_ms[key] = ms
    local fs
    if face then
        fs = gear:Switch("Face the Attacker", false)
        fs:ToolTip("Turns to the attacker before casting when your back is to the hit.\n\u{2022}  Off \u{2014} casts facing where you look")
        bind(fs, function(v) cfg.face[key] = v end)
        ui.face = ui.face or {}
        ui.face[key] = fs
    end
    local als
    if alt then
        als = gear:Switch(alt, false)
        als:ToolTip("Casts with Alternate Cast so nearby allies come with you.\n\u{2022}  Uses the game's Alternate Cast, whatever key it is bound to\n\u{2022}  Off \u{2014} only you move")
        bind(als, function(v) cfg.alt[key] = v end)
        ui.alt = ui.alt or {}
        ui.alt[key] = als
    end
    local function reset(quiet)
        pcall(ms.Set, ms, 0)
        cfg.dodge_ms[key] = 0
        pcall(hp.Set, hp, 100)
        cfg.hp[key] = 100
        if fs then pcall(fs.Set, fs, false); cfg.face[key] = false end
        if als then pcall(als.Set, als, false); cfg.alt[key] = false end
        if dcb then pcall(dcb.Set, dcb, dir0 or 0); cfg.dir[key] = dir0 or 0 end
        if not quiet then log("[RESET] %s: sliders back to the code defaults", key) end
    end
    ui.reset_fns[#ui.reset_fns + 1] = reset
    gear:Button("Reset to defaults", function() reset(false) end)
    return gear
end

do
    local tab = ui.tab_activator
    local gp = tab:Create(string.rep("\u{2800}", 1), Enum.GroupSide.FullWidth)
    ui.set_header(gp, "DEFENSES", CFG.ACT_ICONS.defenses)
    ui.dodge, ui.dodge_ms, ui.def_rows, ui.dirw = {}, {}, {}, {}
    ui.reset_fns = ui.reset_fns or {}
    local items = {}
    for _, id in ipairs(CFG.DEF_ORDER) do
        local e = RT.def_by_id[id]
        items[#items + 1] = { e.id, e.image, true, nameId = e.id, imagePath = e.image, isEnabled = true }
    end
    ui.def_items = items
    ui.def_order = gp:MultiSelect("Order", items, true)
    pcall(ui.def_order.DragAllowed, ui.def_order, true)
    RT.load_priority(ui.def_order)
    ui.def_order:ToolTip("Order in which defenses are tried.\n\u{2022}  Left \u{2014} first; drag an icon to reorder\n\u{2022}  Green \u{2014} on (switch them in Items and Abilities)\n\u{2022}  Hero Ability \u{2014} your hero's dodge")
    ui.def_order:SetCallback(function(w) RT.read_defenses(w) end, true)
    do
        local names = {}
        for _, m in ipairs(CFG.AIM_MODES) do names[#names + 1] = m.name end
        ui.aim_mode = gp:Combo("Aim Mode", names, 0)
        ui.aim_mode:ToolTip(ui.AIM_TIP)
        bind(ui.aim_mode, function(v) cfg.aim_mode = v end)
    end
    local okb, mb = pcall(function() return gp:Bind("Dodge Mode Key", Enum.ButtonCode.KEY_NONE) end)
    if okb and mb then
        ui.mode_bind = mb
        pcall(mb.ToolTip, mb, ui.MODE_TIP)
        pcall(mb.ShowInBindIsland, mb, true)
    else
        log("[MENU] Dodge Mode Key not created: %s", tostring(mb))
    end

    local gi = tab:Create(string.rep("\u{2800}", 2), Enum.GroupSide.FullWidth)
    local grey_i = {}
    local hi = ui.header(gi, "ITEMS", CFG.ACT_ICONS.items,
        "Turn off to never use the items below.\n\u{2022}  Counterspell included", grey_i,
        function(v) cfg.act.items = v; RT.sync_ticks(ui.def_order) end)
    for _, e in ipairs(CFG.DEFENSES) do
        if e.filter then
            local names, on = {}, {}
            for _, en in ipairs(CFG.EFFECT_NAMES) do
                names[#names + 1] = en[2]
                if cfg.unstop[en[1]] then on[#on + 1] = en[2] end
            end
            ui.unstop_default = on
            ui.unstop = gi:MultiCombo(e.id .. " Effects", names, on)
            pcall(ui.unstop.Image, ui.unstop, e.image)
            pcall(ui.unstop.ForceLocalization, ui.unstop, e.id)
            ui.unstop:ToolTip("Used only against threats with a ticked effect.\n\u{2022}  Effects come from the game data\n\u{2022}  None ticked \u{2014} off")
            ui.unstop:SetCallback(function(w) RT.read_unstop(w) end, true)
            grey_i[#grey_i + 1] = ui.unstop
            grey_i[#grey_i + 1] = ui.hp_gear(ui.unstop, e.id)
        elseif e.dirs then
            local names = { "Off" }
            for _, dd in ipairs(CFG.DIRS[e.dirs]) do names[#names + 1] = dd[1] end
            local cb = gi:Combo(e.id .. " Direction", names, (e.dir or 0) + 1)
            pcall(cb.Image, cb, e.image)
            pcall(cb.ForceLocalization, cb, e.id)
            cb:ToolTip(ui.DIR_TIP_ROW)
            ui.dirw[#ui.dirw + 1] = { w = cb, apply = function(v)
                local on = v ~= 0
                cfg.dir[e.key] = on and (v - 1) or 0
                if cfg.def_on[e.id] ~= on then cfg.def_on[e.id] = on; RT.sync_ticks(ui.def_order) end
            end, default = (e.dir or 0) + 1, row = true, dirs = e.dirs }
            bind(cb, ui.dirw[#ui.dirw].apply)
            grey_i[#grey_i + 1] = cb
            grey_i[#grey_i + 1] = ui.hp_gear(cb, e.key or e.id)
        elseif e.id ~= "Hero Ability" then
            local sw = gi:Switch(e.id, true, e.image)
            sw:ToolTip(e.item and fmt("Uses %s as a defense when you own it.", e.id)
                or "Uses Counterspell as a defense.\n\u{2022}  Abilities with Own Defenses on use their own choice")
            bind(sw, function(v) cfg.def_on[e.id] = v; RT.sync_ticks(ui.def_order) end)
            ui.def_rows[e.id] = sw
            grey_i[#grey_i + 1] = sw
            grey_i[#grey_i + 1] = ui.hp_gear(sw, e.id)
        end
    end

    local ga = tab:Create(string.rep("\u{2800}", 3), Enum.GroupSide.FullWidth)
    local grey_a = {}
    local ha = ui.header(ga, "ABILITIES", CFG.ACT_ICONS.abilities,
        "Turn off to never use the hero dodges below.", grey_a,
        function(v) cfg.act.abilities = v; RT.sync_ticks(ui.def_order) end)
    for _, d in ipairs(CFG.DODGES) do
        local h = HEROES[d.hero]
        local sw = ga:Switch(fmt("%s \u{00B7} %d \u{00B7} %s", h.name, d.slot, d.name), true, h.icon)
        pcall(sw.ForceLocalization, sw, fmt("%d \u{00B7} %s", d.slot, d.name))
        sw:ToolTip(fmt("Dodges with %s when you play %s.", d.name, h.name))
        bind(sw, function(v) cfg.dodge[d.key] = v; ui.td_push_all() end)
        ui.dodge[d.key] = sw
        grey_a[#grey_a + 1] = sw
        grey_a[#grey_a + 1] = ui.delay_gear(sw, d.key, d.dirs, d.dir, d.face, d.alt)
    end
    local gpr = tab:Create(string.rep("\u{2800}", 4), Enum.GroupSide.FullWidth)
    local grey_p = {}
    local hp = ui.header(gpr, "PROTECTION", CFG.ACT_ICONS.protect,
        "Turn off to never hold the parry for your own abilities.", grey_p,
        function(v) cfg.act.protect = v end)
    ui.ult = gpr:Switch("Ult Protection", true, "\u{f005}")
    ui.ult:ToolTip("Protects your ultimate.\n\u{2022}  Never parries or dodges while it is casting, channeling or active\n\u{2022}  Bebop, Haze, McGinnis, Mo & Krill, Seven\n\u{2022}  Bebop, Haze, Mo & Krill \u{2014} Unstoppable still allowed")
    bind(ui.ult, function(v) cfg.ult_protection = v; if not v then ult_busy = false end end)
    grey_p[#grey_p + 1] = ui.ult
    ui.protect = {}
    local plist = {}
    for i, pa in ipairs(CFG.PROTECT) do plist[i] = pa end
    table.sort(plist, function(x, y)
        local nx, ny = HEROES[x.hero].name, HEROES[y.hero].name
        if nx ~= ny then return nx < ny end
        return x.slot < y.slot
    end)
    for _, pa in ipairs(plist) do
        local h = HEROES[pa.hero]
        local sw = gpr:Switch(fmt("%s \u{00B7} %s", h.name, pa.name), true, h.icon)
        pcall(sw.ForceLocalization, sw, fmt("%d \u{00B7} %s", pa.slot, pa.name))
        sw:ToolTip(fmt("Protects your %s while you play %s.\n\u{2022}  Never parries or dodges while it is being used",
            pa.name, h.name))
        bind(sw, function(v) cfg.protect[pa.key] = v end)
        ui.protect[pa.key] = sw
        grey_p[#grey_p + 1] = sw
    end

    for _, h in ipairs({ hi, ha, hp }) do
        local ok, v = pcall(h.sw.Get, h.sw)
        h.apply(not ok or v ~= false)
    end
    RT.show_mode()
    ui.td_push_all(true)
end

local function refresh_cfg()
    local function g(w, cur) local ok, v = pcall(w.Get, w); if ok and v ~= nil then return v end return cur end
    cfg.enable = g(ui.enable, cfg.enable)
    cfg.ult_protection = g(ui.ult, cfg.ult_protection)
    for key, w in pairs(ui.protect or {}) do cfg.protect[key] = g(w, cfg.protect[key]) end
    cfg.view_angle = g(ui.view_angle, cfg.view_angle)
    cfg.show_threats, cfg.show_cooldown = g(ui.show_threats, cfg.show_threats), g(ui.show_cooldown, cfg.show_cooldown)
    cfg.cd_size, cfg.cd_shape = g(ui.cd_size, cfg.cd_size), g(ui.cd_shape, cfg.cd_shape)
    cfg.cd_text = g(ui.cd_text, cfg.cd_text)
    cfg.cd_opacity = g(ui.cd_opacity, cfg.cd_opacity)
    cfg.cd_style, cfg.cd_tilt = g(ui.cd_style, cfg.cd_style), g(ui.cd_tilt, cfg.cd_tilt)
    cfg.cd_word = g(ui.cd_word, cfg.cd_word)
    cfg.cd_texture = g(ui.cd_texture, cfg.cd_texture)
    for hk, w in pairs(ui.hero) do cfg.hero[hk] = g(w, cfg.hero[hk]) end
    for key, w in pairs(ui.ability) do cfg.ability[key] = g(w, cfg.ability[key]) end
    for key, td in pairs(ui.tdef or {}) do
        local v = g(td.own[1], cfg.own[key] == true)
        if (v == true) ~= (cfg.own[key] == true) then ui.td_set_own(key, v == true) end
    end
    for key, w in pairs(ui.attacks) do RT.read_attacks(key, w) end
    for _, tune in pairs(ui.tune) do tune.sync(g) end
    for key, w in pairs(ui.dodge) do cfg.dodge[key] = g(w, cfg.dodge[key]) end
    for id, w in pairs(ui.def_rows) do cfg.def_on[id] = g(w, cfg.def_on[id]) end
    if ui.unstop then RT.read_unstop(ui.unstop) end
    RT.show_mode()
    for _, dw in ipairs(ui.dirw) do
        local v = g(dw.w, nil)
        if type(v) == "number" then dw.apply(v) end
    end
    for _, h in ipairs(ui.headers) do
        local v = g(h.sw, h.last)
        if v ~= h.last then h.apply(v) end
    end
    for key, w in pairs(ui.dodge_ms) do cfg.dodge_ms[key] = g(w, cfg.dodge_ms[key]) end
    for key, w in pairs(ui.face or {}) do cfg.face[key] = g(w, cfg.face[key]) end
    for key, w in pairs(ui.alt or {}) do cfg.alt[key] = g(w, cfg.alt[key]) end
    if ui.aim_mode then cfg.aim_mode = g(ui.aim_mode, cfg.aim_mode) end
    for key, w in pairs(ui.hp or {}) do cfg.hp[key] = g(w, cfg.hp[key]) end
    for key, w in pairs(ui.hp_th or {}) do cfg.hp_th[key] = g(w, cfg.hp_th[key]) end
    RT.read_defenses(ui.def_order)
    ui.sync_mirrors()
    ui.td_push_all()
end

on_heroes_changed = function(changed)
    for hk, here in pairs(changed) do
    end
    if next(changed) then ui.show_enemies() end
end

add_shown_threat = function(t, kind, why)
    if kind == "ignored" then
        for _, q in ipairs(CFG.THREAT_QUIET) do if why:find(q, 1, true) then return end end
        local short = "Ignored"
        if why:find("already protected", 1, true) then short = "Ignored: already protected"
        elseif why:find("Counterspell off", 1, true) then short = "Ignored: Counterspell off here"
        elseif why:find("ult protection", 1, true) then short = "Ignored: ult protection"
        elseif why:find("cancelled", 1, true) then short = "Ignored: cast cancelled"
        elseif why:find("line of sight", 1, true) then short = "Ignored: wall"
        elseif why:find("not ready", 1, true) or why:find("no defense ready", 1, true) then
            short = "Ignored: no defense ready"
        elseif why:find("out of view", 1, true) then short = "Ignored: out of view"
        elseif why:find("gone", 1, true) or why:find("left", 1, true) or why:find("@", 1, true) then short = "Ignored: out of the hit"
        end
        why = short
    end
    local det, d = t.det, nil
    local o = det and ((valid(det.caster) and try(det.caster, "get_origin")) or det.origin)
    if o and me.origin then d = dist3(o, me.origin) end
    shown_threats[#shown_threats + 1] = { a = t.ability, kind = kind, text = why, dist = d,
        expires = now + CFG.THREAT_SHOW }
    if #shown_threats > CFG.THREATS_MAX then table.remove(shown_threats, 1) end
end

local font = nil
local function get_font()
    if font == nil then
        local ok, f = pcall(Render.LoadFont, "Arial", Enum.FontCreate.FONTFLAG_ANTIALIAS, 400)
        font = (ok and f) or false
    end
    return font or nil
end

local function text(size, s, x, y, col)
    local f = get_font()
    if f then Render.Text(f, size, s, Vec2(x, y), col) end
end

local function draw_threats(t, sw, sh)
    for i = #shown_threats, 1, -1 do
        if t > shown_threats[i].expires then table.remove(shown_threats, i) end
    end
    local x, y0, w, h, gap = sw * 0.5 - 200, sh * 0.3, 400, 44, 8
    for i, th in ipairs(shown_threats) do
        local y = y0 + (i - 1) * (h + gap)
        local r, g, b = 100, 220, 100
        if th.kind == "ignored" then r, g, b = 150, 150, 150 end
        local alpha = math.floor(max(0, min(1, (th.expires - t) / CFG.THREAT_FADE)) * 255)
        Render.FilledRect(Vec2(x, y), Vec2(x + w, y + h), Color(30, 30, 30, math.floor(alpha * 0.8)), 5)
        Render.FilledRect(Vec2(x, y), Vec2(x + 5, y + h), Color(r, g, b, alpha))
        local hero = HEROES[th.a.hero] and HEROES[th.a.hero].name or (th.a.hero == CFG.ITEM_HERO and "Item") or th.a.hero
        text(16, fmt("%s \u{00B7} %s%s", hero, th.a.name, th.dist and fmt(" \u{00B7} %.0fu", th.dist) or ""),
            x + 15, y + 4, Color(255, 255, 255, alpha))
        text(14, th.text, x + 15, y + 24, Color(r, g, b, alpha))
    end
end

CFG.CS_ICON_PATH = "panorama/images/items/vitality/counterspell_psd.vtex_c"
CFG.CD_POS_DEFAULT = { 0.2340, 0.6105 }

function cd_icon.colors(alpha, on_cd)
    return Color(20, 35, 4, alpha),
        (not on_cd and cd_icon.owned) and Color(255, 239, 215, alpha) or Color(110, 110, 110, alpha)
end

function cd_icon.scale(sh)
    local ok, sc = pcall(Render.UIScale)
    return (ok and type(sc) == "number" and sc > 0) and sc or sh / 1080
end

function cd_icon.screen_pos(sw, sh)
    if not cd_icon.pos then
        cd_icon.pos = { CFG.CD_POS_DEFAULT[1], CFG.CD_POS_DEFAULT[2] }
        pcall(function()
            local x, y = tostring(db.foresight_cd_icon or ""):match("^([%d%.]+);([%d%.]+)$")
            if x then cd_icon.pos = { tonumber(x), tonumber(y) } end
        end)
    end
    return cd_icon.pos[1] * sw, cd_icon.pos[2] * sh
end

function cd_icon.drag_step(cx, cy, hw, hh, sw, sh, menu_open)
    if not menu_open then cd_icon.drag = nil; return cx, cy end
    local okm, m = pcall(input.cursor_pos)
    local okd, down = pcall(input.is_down, Enum.ButtonCode.KEY_MOUSE1)
    if not (okm and m and okd) then return cx, cy end
    if not cd_icon.drag then
        local okp, pressed = pcall(input.is_pressed, Enum.ButtonCode.KEY_MOUSE1)
        if okp and pressed and math.abs(m.x - cx) <= hw and math.abs(m.y - cy) <= hh then
            cd_icon.drag = { dx = m.x - cx, dy = m.y - cy }
        end
        return cx, cy
    end
    if down then
        cx = min(max(m.x - cd_icon.drag.dx, 0), sw)
        cy = min(max(m.y - cd_icon.drag.dy, 0), sh)
        cd_icon.pos = { cx / sw, cy / sh }
    else
        cd_icon.drag = nil
        if cd_icon.pos then
            local px, py = cd_icon.pos[1], cd_icon.pos[2]
            pcall(function() db.foresight_cd_icon = fmt("%.4f;%.4f", px, py) end)
        end
    end
    return cx, cy
end

function cd_icon.hud_font()
    if cd_icon.font_hud == nil then
        cd_icon.font_hud = false
        local ok, f = pcall(Render.LoadGameFont, "Radiance", Enum.FontCreate.FONTFLAG_ANTIALIAS, 700)
        if ok and f then
            local okt, ts = pcall(Render.TextSize, f, 20, "READY")
            if okt and ts and ts.x > 0 then cd_icon.font_hud = f end
        end
        if not cd_icon.font_hud then
            local ok2, f2 = pcall(Render.LoadFont, "Arial", Enum.FontCreate.FONTFLAG_ANTIALIAS, 800)
            cd_icon.font_hud = (ok2 and f2) or false
        end
    end
    return cd_icon.font_hud or get_font()
end

function cd_icon.pop_scale()
    local el = cd_icon.ready_at and (now - cd_icon.ready_at) or math.huge
    if el < 0 or el >= CFG.READY_POP then return 1 end
    local q = el / CFG.READY_POP - 1
    return 0.55 + 0.45 * (1 + 2.70158 * q * q * q + 1.70158 * q * q)
end

function cd_icon.letters(cx, cy, size, scale)
    local f = cd_icon.hud_font()
    if not f then return nil end
    local word = cd_icon.word()
    local base = 20
    local w0 = base * 0.68 * #word
    local okt, ts = pcall(Render.TextSize, f, base, word)
    if okt and ts and ts.x > 0 then w0 = ts.x end
    local fs = max(8, base * cd_icon.word_px(size) / w0 * scale)
    local tw, th = w0 * fs / base, fs
    if okt and ts and ts.y > 0 then th = ts.y * fs / base end
    local tx, ty = cx - tw / 2, cy - th / 2
    local slope = math.tan(rad(cfg.cd_tilt or 12))
    local letters, px = {}, tx
    local y0, y1 = math.huge, -math.huge
    for i = 1, #word do
        local ch = word:sub(i, i)
        local lw = tw / #word
        local okl, ls = pcall(Render.TextSize, f, fs, ch)
        if okl and ls and ls.x > 0 then lw = ls.x end
        local ly = ty - (px + lw / 2 - cx) * slope
        letters[i] = { ch = ch, x = px, y = ly, w = lw }
        y0, y1 = min(y0, ly), max(y1, ly + th)
        px = px + lw
    end
    return f, fs, letters, max(1, fs * 0.06), tx, y0, px, y1
end

function cd_icon.layer(f, fs, letters, dx, dy, col)
    for _, L in ipairs(letters) do Render.Text(f, fs, L.ch, Vec2(L.x + dx, L.y + dy), col) end
end

CFG.OUTLINE_DIRS = { { -1, 0 }, { 1, 0 }, { 0, -1 }, { 0, 1 }, { -1, -1 }, { 1, 1 }, { -1, 1 }, { 1, -1 } }

function cd_icon.outline(f, fs, letters, o, a)
    for i = 2, 1, -1 do cd_icon.layer(f, fs, letters, o * i + o, o * i + o, Color(12, 12, 12, math.floor(a * 0.93))) end
    for _, d in ipairs(CFG.OUTLINE_DIRS) do
        cd_icon.layer(f, fs, letters, d[1] * o, d[2] * o, Color(20, 35, 4, a))
    end
end

CFG.READY_GLYPHS = {
    ["R"] = { adv = 651, d = "M546 395C546 257 440 188 302 188H81C84 222 85 278 85 358V683C85 765 84 822 81 860H238C236 822 235 765 235 684V605H295L448 860H632C587 802 555 763 523 714L430 565C483 545 546 503 546 395ZM394 403C394 469 343 498 290 498H235V307H294C347 307 394 338 394 403Z" },
    ["E"] = { adv = 538, d = "M81 860H321C392 860 435 860 474 862V734C435 736 391 736 320 736H235V575H297C367 575 410 575 451 578V451C410 453 366 453 297 453H235V311H296C381 311 422 311 457 314L480 185C423 188 376 188 319 188H81C84 230 84 285 84 359V689C84 731 83 785 81 860Z" },
    ["A"] = { adv = 703, d = "M10 860H158L212 727H466L520 860H693C661 804 637 756 605 688L368 178H323L97 678C60 759 43 800 10 860ZM256 617 337 411 421 617Z" },
    ["D"] = { adv = 709, d = "M81 860H326C502 860 662 724 662 521C662 326 515 188 327 188H81C84 223 85 278 85 356V681C85 763 84 820 81 860ZM236 736V312H307C424 312 510 399 510 524C510 646 430 736 308 736Z" },
    ["Y"] = { adv = 655, d = "M250 860H406C403 818 403 768 403 710V568L557 324C596 263 629 213 647 188H480C466 215 448 248 434 271L333 440L230 268C215 241 200 217 188 188H8C26 211 64 270 91 312L252 569V709C252 757 251 805 250 860Z" },
    ["C"] = { adv = 634, d = "M47 525C47 723 195 871 400 871C471 871 528 863 573 849V702C532 723 475 741 414 741C294 741 199 648 199 524C199 405 289 307 414 307C473 307 532 325 567 353V201C521 187 473 176 402 176C203 176 47 323 47 525Z" },
    ["O"] = { adv = 809, d = "M47 522C47 722 201 872 406 872C607 872 762 725 762 526C762 328 608 176 403 176C201 176 47 324 47 522ZM201 524C201 395 286 300 404 300C522 300 608 397 608 525C608 653 524 748 406 748C286 748 201 653 201 524Z" },
    ["U"] = { adv = 707, d = "M232 188H75C77 227 77 296 77 374V596C77 761 180 871 355 871C523 871 631 770 631 596V374C631 302 631 233 633 188H477C480 238 480 309 480 373V598C480 691 433 741 354 741C277 741 229 693 229 599V373C229 301 229 233 232 188Z" },
    ["N"] = { adv = 739, d = "M81 860H231C229 822 228 777 228 721V469L610 868H656C654 823 653 774 653 717V359C653 308 654 252 657 188H507C510 247 510 305 510 361V572L128 177H81C84 244 84 308 84 363V718C84 775 84 821 81 860Z" },
    ["T"] = { adv = 629, d = "M235 860H394C392 823 390 766 390 686V439C390 385 390 341 391 313H431C497 313 551 314 598 317L602 186C565 187 507 188 433 188H198C129 188 73 188 29 186V317C76 314 131 313 195 313H236C238 349 238 392 238 439V686C238 755 237 811 235 860Z" },
    ["0"] = { adv = 580, d = "M44 526C44 700 119 868 289 868C455 868 535 706 535 529C535 356 459 187 289 187C125 187 44 346 44 526ZM195 528C195 386 228 305 289 305C351 305 384 387 384 528C384 669 352 750 289 750C228 750 195 670 195 528Z" },
    ["1"] = { adv = 526, d = "M236 860H388C386 838 386 804 386 758V314C386 260 386 206 388 187H322C250 222 155 263 92 287L111 404C154 384 191 369 238 350V757C238 785 238 818 236 860Z" },
    ["2"] = { adv = 548, d = "M70 860H504V728C461 732 433 733 390 733H279C397 631 486 524 486 401C486 269 409 182 253 182C183 182 119 195 77 219V369C105 333 143 317 212 317C276 317 320 359 320 425C320 530 197 667 70 759Z" },
    ["3"] = { adv = 552, d = "M83 843C115 855 167 870 238 870C382 870 476 790 476 670C476 593 423 537 335 510C413 483 460 426 460 356C460 248 372 181 242 181C183 181 124 194 89 210V336C122 316 166 302 214 302C269 302 311 335 311 382C311 429 264 464 206 464C191 464 179 463 162 462V578C179 576 195 575 210 575C269 575 326 607 326 657C326 715 277 747 209 747C163 747 114 733 83 715Z" },
    ["4"] = { adv = 540, d = "M278 859 421 860C419 835 418 813 418 784V691C466 691 503 691 526 692V587C497 589 465 589 418 589V187H372L17 626V691H280V784C280 818 280 841 278 859ZM280 589H151L281 420Z" },
    ["5"] = { adv = 548, d = "M58 838C98 854 159 870 228 870C361 870 476 789 476 641C476 524 392 443 265 443C244 443 229 445 216 448L227 311H362C389 311 418 312 445 313V184C418 185 395 187 356 187H193C159 187 137 186 115 185L94 459C91 500 87 516 83 562C111 554 148 552 184 552C268 552 317 593 317 649C317 708 266 744 194 744C136 744 88 720 58 701Z" },
    ["6"] = { adv = 553, d = "M36 637C36 765 146 869 276 869C411 869 521 776 521 645C521 528 437 426 317 426C288 426 258 431 226 454C273 354 390 231 459 187H288C153 296 36 452 36 637ZM181 641C181 588 223 543 281 543C339 543 382 590 382 645C382 698 348 747 283 747C221 747 181 697 181 641Z" },
    ["7"] = { adv = 542, d = "M51 320C74 317 130 317 166 317H330L124 760C102 806 81 844 71 860H238C246 837 269 784 282 754L447 354C460 322 508 216 522 186C499 187 464 188 418 188H174C130 188 72 188 49 186Z" },
    ["8"] = { adv = 555, d = "M51 679C51 792 157 867 281 867C406 867 512 790 512 673C512 600 466 531 387 508C447 479 490 421 490 360C490 269 408 188 282 188C167 188 72 260 72 367C72 433 107 484 176 510C98 533 51 608 51 679ZM201 376C201 334 234 298 281 298C328 298 362 333 362 378C362 427 327 450 291 461C245 454 201 419 201 376ZM184 658C184 598 226 572 268 560C334 574 377 604 377 660C377 706 337 749 281 749C227 749 184 707 184 658Z" },
    ["9"] = { adv = 553, d = "M517 410C517 282 407 178 277 178C142 178 32 271 32 402C32 519 116 621 236 621C265 621 295 616 327 593C280 693 163 816 94 860H265C400 751 517 595 517 410ZM372 406C372 459 330 504 272 504C214 504 171 457 171 402C171 349 205 300 270 300C332 300 372 350 372 406Z" },
    ["."] = { adv = 292, d = "M53 774C53 827 97 870 149 870C202 870 247 826 247 774C247 720 203 677 150 677C98 677 53 721 53 774Z" },
}

CFG.READY_TEX_PATH = "panorama/images/hud/healthbar/healthbar_fill_texture_png.vtex_c"
CFG.READY_SVG = {
    top = 188, base = 860,
    pad = 220,
    stroke = 120,
    shadow = 130,
}

CFG.READY_DANCE = { period = 0.4, step = 0.3, amp = 1 / 30 }
CFG.READY_WORDS = { "READY", "COUNTER" }

function cd_icon.word() return CFG.READY_WORDS[(cfg.cd_word or 0) + 1] or "READY" end

function cd_icon.glyph(i, w) return CFG.READY_GLYPHS[(w or cd_icon.word()):sub(i, i)] end

cd_icon.units = {}
function cd_icon.word_units(w)
    w = w or cd_icon.word()
    local W = cd_icon.units[w]
    if W then return W end
    W = 0
    for i = 1, #w do W = W + cd_icon.glyph(i, w).adv end
    cd_icon.units[w] = W
    return W
end

function cd_icon.word_px(size)
    return size * CFG.READY_WIDTH * cd_icon.word_units() / cd_icon.word_units("READY")
end

function cd_icon.svg_text(mode, wpx, tilt, fill, li)
    local S, g = CFG.READY_SVG, cd_icon.glyph(li)
    local t = rad(tilt)
    local hw, hh = g.adv / 2 + S.pad, (S.base - S.top) / 2 + S.pad
    local CW = 2 * (hw * math.abs(cos(t)) + hh * math.abs(sin(t)))
    local CH = 2 * (hw * math.abs(sin(t)) + hh * math.abs(cos(t)))
    local k = wpx / cd_icon.word_units()
    local pw, ph = math.max(8, math.ceil(CW * k)), math.max(8, math.ceil(CH * k))
    local path = fmt('<path d="%s"/>', g.d)
    local place = fmt('translate(%.1f %.1f) rotate(%.2f) translate(%.1f %.1f)', CW / 2, CH / 2, -tilt, -g.adv / 2,
        -(S.top + S.base) / 2)
    local body
    if mode == "mask" then
        body = fmt('<g transform="%s" fill="#FFFFFF">%s</g>', place, path)
    elseif mode == "fill" then
        body = fmt('<g transform="%s" fill="%s">%s</g>', place, fill, path)
    else
        body = fmt('<g transform="translate(%d %d)"><g transform="%s" fill="#0C0C0C" fill-opacity="0.93" stroke="#0C0C0C" ' ..
            'stroke-opacity="0.93" stroke-width="%d" stroke-linejoin="round">%s</g></g>', S.shadow, S.shadow, place,
            S.stroke, path)
            .. fmt('<g transform="%s" fill="#142304" stroke="#142304" stroke-width="%d" stroke-linejoin="round">%s</g>',
                place, S.stroke, path)
            .. fmt('<g transform="%s" fill="%s">%s</g>', place, fill, path)
    end
    return fmt('<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %.1f %.1f">%s</svg>',
        pw, ph, CW, CH, body), pw, ph
end

function cd_icon.svg_image(mode, wpx, tilt, fill, li)
    if cd_icon.svg_bad then return nil end
    local key = fmt("%s|%d|%d|%s|%s%d", mode, wpx, tilt, fill or "", cd_icon.word():sub(li, li), li)
    cd_icon.svg_cache = cd_icon.svg_cache or {}
    local c = cd_icon.svg_cache[key]
    if c then return c.h, c.w, c.ht end
    local svg, pw, ph = cd_icon.svg_text(mode, wpx, tilt, fill, li)
    local ok, h = pcall(Render.LoadSvgString, svg, Vec2(pw, ph), "foresight_ready_" .. key)
    if not ok or not h or h == 0 then
        cd_icon.svg_bad = true
        log("[READY] SVG letters not available (%s); using the text letters", ok and "no image" or tostring(h))
        return nil
    end
    cd_icon.svg_cache[key] = { h = h, w = pw, ht = ph }
    return h, pw, ph
end

function cd_icon.layout(wpx)
    local word = cd_icon.word()
    local c = cd_icon.lay
    if c and c.word == word and c.wpx == wpx then return c.out, c.k end
    local W = cd_icon.word_units()
    local k, x, out = wpx / W, -W / 2, {}
    for i = 1, #word do
        local adv = cd_icon.glyph(i).adv
        out[i] = { x0 = x * k, x1 = (x + adv) * k, xc = (x + adv / 2) * k }
        x = x + adv
    end
    cd_icon.lay = { word = word, wpx = wpx, out = out, k = k }
    return out, k
end

function cd_icon.dance(i, t)
    local D = CFG.READY_DANCE
    local u = (math.floor(t / D.step) * D.step / D.period) % 2
    if u > 1 then u = 2 - u end
    if i % 2 == 1 then u = 1 - u end
    if u <= 0.5 then return 1 - 2 * u, 2 * u end
    return 1 - 2 * u, 2 - 2 * u
end

function cd_icon.fill_rt(i, wpx, tilt, x, y, s, a, u, xc, mask, pw, ph)
    local tex = cfg.cd_texture
    if tex and cd_icon.tex_img == nil then
        local h = Render.LoadImage(CFG.READY_TEX_PATH)
        cd_icon.tex_img = (h and h ~= 0) and h or false
    end
    if tex and not cd_icon.tex_img then error("texture image not found") end
    local R = pw + ph
    local uq = math.floor(min(u, R) * 2 + 0.5) / 2
    local key = fmt("%d|%d|%d|%.1f|%s|%s", pw, ph, tilt, uq, tostring(tex), cd_icon.word():sub(i, i))
    cd_icon.rts = cd_icon.rts or {}
    local r = cd_icon.rts[i]
    if not r then
        r = { rt = Render.FindOrCreateRT("foresight_ready_tex_" .. i, pw, ph), size = pw .. "x" .. ph }
        cd_icon.rts[i] = r
    elseif r.key ~= key then
        if r.size ~= pw .. "x" .. ph then Render.ResizeRT(r.rt, pw, ph); r.size = pw .. "x" .. ph end
        Render.MarkDirtyRT(r.rt)
    end
    if r.key ~= key or r.geo_wpx ~= wpx or r.geo_xc ~= xc then
        local t = rad(tilt)
        local dx, dy, nx, ny = cos(t), -sin(t), sin(t), cos(t)
        local q = {
            Vec2(pw / 2 + dx * -R + nx * -R, ph / 2 + dy * -R + ny * -R),
            Vec2(pw / 2 + dx * uq + nx * -R, ph / 2 + dy * uq + ny * -R),
            Vec2(pw / 2 + dx * uq + nx * R, ph / 2 + dy * uq + ny * R),
            Vec2(pw / 2 + dx * -R + nx * R, ph / 2 + dy * -R + ny * R),
        }
        local ww, wh = wpx * math.abs(dx) + ph * math.abs(nx), wpx * math.abs(dy) + ph * math.abs(ny)
        r.tri1, r.tri2, r.verts = { q[1], q[2], q[3] }, { q[1], q[3], q[4] }, nil
        if tex then
            local v = {}
            for j = 1, 4 do
                local wx, wy = xc * dx + q[j].x - pw / 2, xc * dy + q[j].y - ph / 2
                v[j] = Vertex(q[j], Vec2(0.5 + wx / ww, 0.5 + wy / wh))
            end
            r.verts = v
        end
        r.geo_wpx, r.geo_xc = wpx, xc
    end
    r.key, r.mask = key, mask
    if not r.draw then
        cd_icon.cream = cd_icon.cream or Color(255, 239, 215, 255)
        cd_icon.white = cd_icon.white or Color(255, 255, 255, 255)
        r.draw = function()
            Render.FilledTriangle(r.tri1, cd_icon.cream)
            Render.FilledTriangle(r.tri2, cd_icon.cream)
            if r.verts then Render.TexturedPoly(r.verts, cd_icon.tex_img, cd_icon.white) end
            Render.ApplyMaskRT(r.mask)
        end
    end
    if r.px ~= x or r.py ~= y then r.pos, r.px, r.py = Vec2(x, y), x, y end
    if r.ca ~= a then r.col, r.ca = Color(255, 255, 255, a), a end
    Render.RenderRT(r.draw, r.rt, r.pos, r.col, s)
end

function cd_icon.letter_fill(i, wpx, tilt, x, y, s, a, u, xc)
    if cd_icon.tex_bad then return false end
    local mask, pw, ph = cd_icon.svg_image("mask", wpx, tilt, nil, i)
    if not mask then return false end
    local ok, err = pcall(cd_icon.fill_rt, i, wpx, tilt, x, y, s, a, u, xc, mask, pw, ph)
    if not ok then
        cd_icon.tex_bad = true
        log("[READY] health bar texture not available (%s); plain cream letters", tostring(err))
        return false
    end
    return true
end

cd_icon.boxes = {}
function cd_icon.svg_draw(cx, cy, size, scale, a, done)
    local tilt = math.floor((cfg.cd_tilt or 12) + 0.5)
    local wpx = math.floor(cd_icon.word_px(size) / 2 + 0.5) * 2
    local lay, k = cd_icon.layout(wpx)
    local t = rad(tilt)
    local dx, dy, nx, ny = cos(t), -sin(t), sin(t), cos(t)
    local fillx = done >= 1 and math.huge or (lay[1].x0 + (lay[#lay].x1 - lay[1].x0) * done)
    local amp = (done > 0 and done < 1) and max(1, 1000 * k * CFG.READY_DANCE.amp) or 0
    for i, L in ipairs(lay) do
        local img, pw, ph = cd_icon.svg_image("base", wpx, tilt, done >= 1 and "#FFEFD7" or "#333333", i)
        if not img then return false end
        local ox, oy = 0, 0
        if amp > 0 then
            ox, oy = cd_icon.dance(i, now)
            ox, oy = ox * amp, oy * amp
        end
        local dw, dh = pw * scale, ph * scale
        local x = cx + ((L.xc + ox) * dx + oy * nx) * scale - dw / 2
        local y = cy + ((L.xc + ox) * dy + oy * ny) * scale - dh / 2
        local c = cd_icon.boxes[i]
        if not c then
            c = {}
            cd_icon.boxes[i] = c
        end
        if c.x ~= x or c.y ~= y then c.pos, c.x, c.y = Vec2(x, y), x, y end
        if c.dw ~= dw or c.dh ~= dh then c.size, c.dw, c.dh = Vec2(dw, dh), dw, dh end
        if c.a ~= a then c.col, c.a = Color(255, 255, 255, a), a end
        Render.Image(img, c.pos, c.size, c.col)
        local f = done >= 1 and 1 or max(0, min(1, (fillx - L.x0) / (L.x1 - L.x0)))
        if f > 0 and not (done >= 1 and not cfg.cd_texture) then
            if not cd_icon.letter_fill(i, wpx, tilt, x, y, scale, a, fillx - L.xc, L.xc) and done < 1 then
                local fimg = cd_icon.svg_image("fill", wpx, tilt, "#FFEFD7", i)
                if fimg and pcall(Render.PushClip, Vec2(x, y), Vec2(x + dw * f, y + dh), true) then
                    Render.Image(fimg, c.pos, c.size, c.col)
                    pcall(Render.PopClip)
                end
            end
        end
    end
    return true
end

function cd_icon.secs_text(secs)
    return secs >= 10 and fmt("%d", math.floor(secs)) or fmt("%.1f", secs)
end

function cd_icon.secs_label(f, sfs, s, sx, sy, alpha)
    local sh = max(1, sfs * 0.06)
    for j = 1, 4 do
        local d = CFG.OUTLINE_DIRS[j]
        Render.Text(f, sfs, s, Vec2(sx + d[1] * sh, sy + d[2] * sh), Color(20, 35, 4, alpha))
    end
    Render.Text(f, sfs, s, Vec2(sx + sh * 2, sy + sh * 2), Color(12, 12, 12, alpha))
    Render.Text(f, sfs, s, Vec2(sx, sy), Color(255, 239, 215, alpha))
end

function cd_icon.svg_secs(cx, cy, size, alpha, secs)
    local f = cd_icon.hud_font()
    if not f then return end
    local W = cd_icon.word_units()
    local wpx = cd_icon.word_px(size)
    local em = 1000 * wpx / W
    local t = rad(cfg.cd_tilt or 12)
    local sfs = em * 0.55
    local sx = cx + (wpx / 2) * cos(t) + em * 0.15
    local sy = cy - (wpx / 2) * sin(t) - sfs / 2
    cd_icon.secs_label(f, sfs, cd_icon.secs_text(secs), sx, sy, alpha)
end

function cd_icon.draw_ready(cx, cy, size, op)
    local left = CFG.READY_SHOW - (now - cd_icon.ready_at)
    if left <= 0 then cd_icon.ready_at = nil; return end
    local a = math.floor(max(0, min(1, left / CFG.THREAT_FADE)) * 255 * op)
    if cd_icon.svg_draw(cx, cy, size, cd_icon.pop_scale(), a, 1) then return end
    local f, fs, letters, o = cd_icon.letters(cx, cy, size, cd_icon.pop_scale())
    if not f then return end
    cd_icon.outline(f, fs, letters, o, a)
    cd_icon.layer(f, fs, letters, 0, 0, Color(255, 239, 215, a))
end

function cd_icon.draw_text(cx, cy, size, op, done, alpha, secs)
    local scale = done >= 1 and cd_icon.pop_scale() or 1
    if cd_icon.svg_draw(cx, cy, size, scale, alpha, done) then
        if secs then cd_icon.svg_secs(cx, cy, size, alpha, secs) end
        return
    end
    local f, fs, letters, o, x0, y0, x1, y1 = cd_icon.letters(cx, cy, size, scale)
    if not f then return end
    if secs then
        local L = letters[#letters]
        local sx = x1 + fs * 0.15
        local sy = L.y + fs * 0.4 - (sx - (L.x + L.w / 2)) * math.tan(rad(cfg.cd_tilt or 12))
        cd_icon.secs_label(f, fs * 0.55, cd_icon.secs_text(secs), sx, sy, alpha)
    end
    cd_icon.outline(f, fs, letters, o, alpha)
    cd_icon.layer(f, fs, letters, 0, 0, Color(51, 51, 51, alpha))
    if done <= 0 then return end
    local cream = Color(255, 239, 215, alpha)
    if done >= 1 then cd_icon.layer(f, fs, letters, 0, 0, cream); return end
    local edge = x0 + (x1 - x0) * done
    if pcall(Render.PushClip, Vec2(x0 - o * 4, y0 - o * 4), Vec2(edge, y1 + o * 4), true) then
        cd_icon.layer(f, fs, letters, 0, 0, cream)
        pcall(Render.PopClip)
    else
        for _, L in ipairs(letters) do
            if L.x + L.w <= edge then Render.Text(f, fs, L.ch, Vec2(L.x, L.y), cream) end
        end
    end
end

function cd_icon.icon_secs(cx, cy, size, alpha, rem)
    local s = cd_icon.secs_text(rem)
    local fs = max(10, size * 0.38)
    local tw, th = fs * 0.55 * #s, fs
    local f = cd_icon.hud_font()
    if not f then return end
    local okt, ts = pcall(Render.TextSize, f, fs, s)
    if okt and ts then tw, th = ts.x, ts.y end
    local sh = max(1, fs * 0.06)
    Render.Text(f, fs, s, Vec2(cx - tw / 2 + sh, cy - th / 2 + sh), Color(12, 12, 12, alpha))
    Render.Text(f, fs, s, Vec2(cx - tw / 2, cy - th / 2), Color(255, 239, 215, alpha))
end

function cd_icon.icon_shape(half, circle)
    local pts = {}
    if circle then
        for j = 0, 47 do
            local a = 2 * math.pi * j / 48
            pts[#pts + 1] = { half * cos(a), half * sin(a) }
        end
        return pts
    end
    local r = max(3, half * 0.2)
    for _, c in ipairs({ { 1, 1 }, { -1, 1 }, { -1, -1 }, { 1, -1 } }) do
        local a0 = math.atan(c[2], c[1]) - math.pi / 4
        for j = 0, 4 do
            local a = a0 + (math.pi / 2) * j / 4
            pts[#pts + 1] = { c[1] * (half - r) + r * cos(a), c[2] * (half - r) + r * sin(a) }
        end
    end
    return pts
end

function cd_icon.draw_icon_tilted(cx, cy, size, circle, alpha, op, on_cd, rem)
    local half, tilt = size / 2, cfg.cd_tilt or 0
    local t = rad(tilt)
    local dx, dy, nx, ny = cos(t), -sin(t), sin(t), cos(t)
    local function at(lx, ly) return Vec2(cx + lx * dx + ly * nx, cy + lx * dy + ly * ny) end
    local shape = cd_icon.icon_shape(half, circle)
    local function fill(col)
        for j = 2, #shape - 1 do
            Render.FilledTriangle({ at(shape[1][1], shape[1][2]), at(shape[j][1], shape[j][2]),
                at(shape[j + 1][1], shape[j + 1][2]) }, col)
        end
    end
    if circle then Render.FilledCircle(Vec2(cx, cy), half, Color(20, 20, 20, alpha)) else fill(Color(20, 20, 20, alpha)) end
    local drew = false
    if cd_icon.img then
        local v = {}
        for j, q in ipairs(shape) do v[j] = Vertex(at(q[1], q[2]), Vec2(0.5 + q[1] / size, 0.5 + q[2] / size)) end
        drew = pcall(Render.TexturedPoly, v, cd_icon.img, Color(255, 255, 255, alpha), on_cd and 1.0 or 0.0)
    end
    if not drew then fill(Color(120, 80, 200, alpha)) end
    if on_cd then
        local frac = cd_icon.total > 0 and max(0, min(1, rem / cd_icon.total)) or 1
        local shade = Color(0, 0, 0, math.floor(170 * op))
        if circle then
            Render.FilledCircle(Vec2(cx, cy), half, shade, (270 + 360 * (1 - frac) - tilt) % 360, frac, 48)
        else
            local a0, steps, prev = rad(270 + 360 * (1 - frac)), max(2, math.ceil(frac * 120)), nil
            for j = 0, steps do
                local a = a0 + 2 * math.pi * frac * j / steps
                local ca, sa = cos(a), sin(a)
                local d = half / max(math.abs(ca), math.abs(sa))
                local q = at(ca * d, sa * d)
                if prev then Render.FilledTriangle({ at(0, 0), prev, q }, shade) end
                prev = q
            end
        end
        if cfg.cd_text then cd_icon.icon_secs(cx, cy, size, alpha, rem) end
    end
    local frame, mid = cd_icon.colors(alpha, on_cd)
    if circle then
        Render.Circle(Vec2(cx, cy), half, frame, 6)
        Render.Circle(Vec2(cx, cy), half, mid, 2)
        return
    end
    for _, st in ipairs({ { frame, 6 }, { mid, 2 } }) do
        for j = 1, #shape do
            local a, b = shape[j], shape[j % #shape + 1]
            Render.Line(at(a[1], a[2]), at(b[1], b[2]), st[1], st[2])
        end
    end
end

local function draw_cooldown(sw, sh)
    local ok_menu, menu_open = pcall(Menu.Opened)
    menu_open = ok_menu and menu_open == true
    if not cd_icon.owned and not menu_open then return end
    local cx, cy = cd_icon.screen_pos(sw, sh)
    local size = cfg.cd_size * cd_icon.scale(sh)
    local text_style = cfg.cd_style == 1
    local hw = text_style and cd_icon.word_px(size) / 2 or size / 2
    local hh = text_style and size * 0.35 or size / 2
    cx, cy = cd_icon.drag_step(cx, cy, hw, hh, sw, sh, menu_open)
    local rem = cd_icon.owned and cd_icon.remaining or 0
    local on_cd = rem > 0
    local op = max(0.1, min(1, (cfg.cd_opacity or 100) / 100))
    local alpha = math.floor((cd_icon.owned and 255 or 110) * op)

    if text_style then
        local done = 1
        if not cd_icon.owned then done = 0
        elseif on_cd then done = cd_icon.total > 0 and max(0, min(1, 1 - rem / cd_icon.total)) or 0 end
        cd_icon.draw_text(cx, cy, size, op, done, alpha, (cfg.cd_text and on_cd) and rem or nil)
        if menu_open then
            text(12, cd_icon.owned and "Drag to move" or "No defense \u{00B7} drag to move", cx - hw, cy + hh + 3,
                Color(200, 200, 200, 200))
        end
        return
    end

    local x, y, half = cx - size / 2, cy - size / 2, size / 2
    local circle = cfg.cd_shape == 1
    local round = circle and half or max(3, size * 0.1)

    if cd_icon.img == nil then
        local okl, h = pcall(Render.LoadImage, CFG.CS_ICON_PATH)
        cd_icon.img = (okl and h and h ~= 0) and h or false
    end
    if math.abs(cfg.cd_tilt or 0) >= 0.5 then
        cd_icon.draw_icon_tilted(cx, cy, size, circle, alpha, op, on_cd, rem)
    else
    if circle then Render.FilledCircle(Vec2(cx, cy), half, Color(20, 20, 20, alpha))
    else Render.FilledRect(Vec2(x, y), Vec2(x + size, y + size), Color(20, 20, 20, alpha), round) end
    local drew = false
    if cd_icon.img then
        drew = pcall(Render.Image, cd_icon.img, Vec2(x, y), Vec2(size, size), Color(255, 255, 255, alpha), round,
            Enum.DrawFlags.None, Vec2(0, 0), Vec2(1, 1), on_cd and 1.0 or 0.0)
    end
    if not drew then
        local c = Color(120, 80, 200, alpha)
        if circle then Render.FilledCircle(Vec2(cx, cy), half - 2, c)
        else Render.FilledRect(Vec2(x + 2, y + 2), Vec2(x + size - 2, y + size - 2), c, round) end
        text(max(10, size * 0.3), "CS", cx - size * 0.17, cy - size * 0.17, Color(255, 255, 255, alpha))
    end

    if on_cd then
        local frac = cd_icon.total > 0 and max(0, min(1, rem / cd_icon.total)) or 1
        local shade = Color(0, 0, 0, math.floor(170 * op))
        local start = (270 + 360 * (1 - frac)) % 360
        if circle then
            Render.FilledCircle(Vec2(cx, cy), half, shade, start, frac, 48)
        else
            local clipped = pcall(Render.PushClip, Vec2(x, y), Vec2(x + size, y + size), true)
            Render.FilledCircle(Vec2(cx, cy), clipped and size * 0.75 or half, shade, start, frac, 48)
            if clipped then pcall(Render.PopClip) end
        end
        if cfg.cd_text then cd_icon.icon_secs(cx, cy, size, alpha, rem) end
    end

    local frame, mid = cd_icon.colors(alpha, on_cd)
    if circle then
        Render.Circle(Vec2(cx, cy), half, frame, 6)
        Render.Circle(Vec2(cx, cy), half, mid, 2)
    else
        Render.Rect(Vec2(x, y), Vec2(x + size, y + size), frame, round, Enum.DrawFlags.None, 6)
        Render.Rect(Vec2(x, y), Vec2(x + size, y + size), mid, round, Enum.DrawFlags.None, 2)
    end
    end
    if cd_icon.ready_at and cd_icon.owned and not on_cd then cd_icon.draw_ready(cx, cy, size, op) end
    if menu_open then
        text(12, cd_icon.owned and "Drag to move" or "No defense \u{00B7} drag to move", x, y + size + 3,
            Color(200, 200, 200, 200))
    end
end

function RT.defense_cooldowns(cs)
    local n, best = 0, math.huge
    for _, id in ipairs(cfg.def_order) do
        if RT.def_enabled(id) then
            local r, ab
            if id == "Counterspell" then
                if cs then r = max(0, RT.cooldown_left(cs)) end
            elseif id == "Hero Ability" then
                local d = RT.dodge_by_hero[HERO_BY_ID[me.hero_id or ""] or ""]
                if d and cfg.dodge[d.key] then ab = try(me.pawn, "get_ability_by_slot", d.slot - 1) end
            else
                local e = RT.def_by_id[id]
                if e and e.item and not e.filter then ab = RT.item_ability(e.item) end
            end
            if ab then
                if RT.ab_ready(ab) then
                    r = 0
                else
                    local left = RT.cooldown_left(ab)
                    if left > 0 then r = left end
                end
            end
            if r then
                n = n + 1
                if r < best then best = r end
            end
        end
    end
    return n, best
end

local function update_cd_icon()
    local cs = try(me.pawn, "get_ability", CS_ABILITY)
    local n, rem = RT.defense_cooldowns(cs)
    cd_icon.owned = cs ~= nil or n > 0
    if not cd_icon.owned then return end
    if n == 0 then rem = RT.cooldown_left(cs) end
    if rem > 0 and (cd_icon.remaining <= 0 or rem > cd_icon.total) then cd_icon.total = rem end
    if rem <= 0 and cd_icon.remaining > 0 then cd_icon.ready_at = now end
    cd_icon.remaining = rem
end

local function origin_of(ent) return valid(ent) and try(ent, "get_origin") or nil end

local function detection(e, caster, extra)
    local det = {
        ability = e.a, sig = e.s, signal = e.s.label, caster = caster,
        caster_handle = valid(caster) and try(caster, "get_handle") or nil,
        origin = origin_of(caster), time = now,
    }
    if extra then for k, v in pairs(extra) do det[k] = v end end
    return det
end

SENSOR.ignored, SENSOR.by_particle = {}, {}
local function ignored_particle(name)
    local v = SENSOR.ignored[name]
    if v ~= nil then return v end
    v = false
    for _, p in ipairs(CFG.PARTICLE_IGNORE_PREFIX) do
        if name:sub(1, #p) == p then v = true; break end
    end
    SENSOR.ignored[name] = v
    return v
end

local function particle_caster(ent, hero)
    if valid(ent) then
        local h = try(ent, "get_handle")
        if h == me.handle then return false end
        local info = enemy_info(h)
        if info then return RT.is_hero(info, hero) and ent or nearest_enemy_of(hero) end
        if hero_key_of(ent) then return false end
    end
    return nearest_enemy_of(hero)
end

local function trail_hit(z, r)
    local tr = z.trail
    local len = tr.length + ((z.e and not z.strip) and RT.grow_len(z.e.a) or 0)
    local dx, dy = me.origin.x - z.point.x, me.origin.y - z.point.y
    local along = dx * z.ux + dy * z.uy
    local lat = math.abs(dx * z.uy - dy * z.ux)
    if lat > r then return nil end
    if z.strip then
        if along < -z.back or along > tr.length then return nil end
        local t0 = z.t_hit + tr.start
        local s_now = (now - t0) * tr.speed
        if s_now > along + CFG.STRIP_PASS then return nil end
        local sp = min(max(along, 0), tr.length)
        return max(t0 + max(0, along) / tr.speed, now), Vector(z.point.x + z.ux * sp, z.point.y + z.uy * sp, z.point.z)
    end
    local half = sqrt(r * r - lat * lat)
    local s1, s2 = along - half, along + half
    if s2 < 0 or s1 > len then return nil end
    local t0 = z.t_hit + tr.start
    local t_contact = t0 + max(0, s1) / tr.speed
    local s_now = max(0, (now - t0) * tr.speed)
    if s_now > s2 then return nil end
    local sp = min(max(along, 0), tr.length)
    return max(t_contact, now), Vector(z.point.x + z.ux * sp, z.point.y + z.uy * sp, z.point.z)
end

function RT.cyl_where(z, m)
    local c = z.cyl
    local best, best_lat, best_out
    for _, h in ipairs(c.body) do
        local vx, vy, vz = m.x - z.point.x, m.y - z.point.y, m.z + h - z.point.z
        local along = vx * c.dx + vy * c.dy + vz * c.dz
        local rx, ry, rz = vx - along * c.dx, vy - along * c.dy, vz - along * c.dz
        local lat = sqrt(rx * rx + ry * ry + rz * rz)
        local out = max(0, -along, along - c.length)
        local score = max(lat - c.radius, out)
        if not best or score < best then best, best_lat, best_out = score, lat, out end
    end
    return best_lat, best_out
end

function RT.cyl_inside(z, m)
    local lat, out = RT.cyl_where(z, m or me.origin)
    return out <= z.cyl.body_r and lat <= z.cyl.radius + z.cyl.body_r
end

function RT.my_pos_at(t)
    local o = me.origin
    local v = valid(me.pawn) and try(me.pawn, "get_velocity")
    local dt = max(0, t - now)
    return Vector(o.x + (v and v.x or 0) * dt, o.y + (v and v.y or 0) * dt, o.z)
end

local function zone_check(i)
    local z = arc_zones[i]
    if not z then return end
    local t_end = z.t_hit + (z.trail and (z.trail.start + (z.trail.length + (z.strip and 0 or RT.grow_len(z.e.a))) / z.trail.speed) or 0)
    if now >= t_end then table.remove(arc_zones, i); return end
    local a = z.e.a
    local r = cfg.tune[a.key].range
    if z.strip then r = (cfg.tune[a.key].width or a.width) / 2 end
    if r then r = r + grow_r(a) end
    local inside, t_hit, origin
    if z.trail then
        if r then t_hit, origin = trail_hit(z, r) end
        inside = t_hit ~= nil and t_hit - now <= CFG.TRAIL_ARM
            and not (a.max_dz and math.abs(me.origin.z - z.point.z) > a.max_dz)
    elseif z.cyl then
        inside = RT.cyl_inside(z)
        t_hit, origin = z.t_hit, z.point
    else
        local dx, dy = me.origin.x - z.point.x, me.origin.y - z.point.y
        local d = a.flat and sqrt(dx * dx + dy * dy) or dist3(z.point, me.origin)
        inside = ((not r) or d <= r) and not (a.max_dz and math.abs(me.origin.z - z.point.z) > a.max_dz)
        t_hit, origin = z.t_hit, z.point
    end
    if inside and not z.inside then
        local recheck
        if z.cyl then
            recheck = function() return RT.cyl_inside(z, RT.my_pos_at(z.t_hit)) end
        elseif z.recheck_point then
            recheck = function()
                local rr = cfg.tune[a.key].range
                if rr then rr = rr + grow_r(a) end
                local ddx, ddy = me.origin.x - z.point.x, me.origin.y - z.point.y
                local dd = a.flat and sqrt(ddx * ddx + ddy * ddy) or dist3(z.point, me.origin)
                return (not rr or dd <= rr) and not (a.max_dz and math.abs(me.origin.z - z.point.z) > a.max_dz)
            end
        elseif z.trail then
            recheck = function()
                local rr = cfg.tune[a.key].range
                if z.strip then rr = (cfg.tune[a.key].width or a.width) / 2 end
                if rr then rr = rr + grow_r(a) end
                return rr ~= nil and trail_hit(z, rr) ~= nil
                    and not (a.max_dz and math.abs(me.origin.z - z.point.z) > a.max_dz)
            end
        end
        handle(detection(z.e, z.caster, { origin = origin, fixed_origin = true, los_origin = z.point,
            raw_delay = max(0, t_hit - now - CFG.BALLISTIC_LEAD), zone_recheck = recheck,
            view_ground = z.ground, view_at = z.view_at, view_hit_at = t_hit }))
    end
    z.inside = inside
end

local function start_strip(e, caster)
    local o = valid(caster) and try(caster, "get_origin")
    local yaw = valid(caster) and enemy_yaw(caster)
    if not o or not yaw then return false end
    local r = rad(yaw)
    local sz = e.s.strip_zone
    local t0 = now
    arc_zones[#arc_zones + 1] = { e = e, caster = caster, point = o, t_hit = now, inside = false, strip = true,
        trail = sz, ux = cos(r), uy = sin(r), back = e.a.line_back or 0,
        view_at = function(at)
            local s = min(max(0, ((at or now) - t0 - sz.start) * sz.speed), sz.length)
            return Vector(o.x + cos(r) * s, o.y + sin(r) * s, o.z)
        end }
    zone_check(#arc_zones)
    return true
end

local function zone_step()
    for i = #arc_zones, 1, -1 do zone_check(i) end
end

RT.fuses = {}
function RT.fuse_point(e, caster, point)
    local f
    for _, g in ipairs(RT.fuses) do
        if g.e.a == e.a and g.caster == caster and now - g.t_last <= 0.3 then f = g end
    end
    if not f then
        f = { e = e, caster = caster, pts = {}, t_first = now, pull = now + e.s.fuse.pull, inside = false }
        RT.fuses[#RT.fuses + 1] = f
    end
    f.pts[#f.pts + 1] = { p = point, t = now }
    f.t_last = now
end

function RT.fuse_next(f)
    local a = f.e.a
    local r = cfg.tune[a.key].range
    if not r then return nil end
    r = r + grow_r(a)
    local back = f.e.s.fuse.back or 1
    local best, best_t
    for _, q in ipairs(f.pts) do
        local te = f.pull + (f.t_last - q.t) * back
        if te >= now - 0.02 and (not best_t or te < best_t) then
            local hd = sqrt((q.p.x - me.origin.x) ^ 2 + (q.p.y - me.origin.y) ^ 2)
            local lo, hi = me.origin.z, me.origin.z + 90
            local dz = q.p.z < lo and (lo - q.p.z) or (q.p.z > hi and (q.p.z - hi) or 0)
            if sqrt(hd * hd + dz * dz) <= r then best, best_t = q.p, te end
        end
    end
    return best, best_t
end

function RT.fuse_step()
    if #RT.fuses == 0 or not me.origin then return end
    for i = #RT.fuses, 1, -1 do
        local f = RT.fuses[i]
        local back = f.e.s.fuse.back or 1
        if now > f.pull + (f.t_last - f.t_first) * back + 0.1 then
            table.remove(RT.fuses, i)
        elseif now - f.t_last >= 0.08 or now >= f.pull - 0.1 then
            local p, te = RT.fuse_next(f)
            local inside = p ~= nil and te - now <= CFG.TRAIL_ARM
            if inside and not f.inside then
                local oz = p.z
                if oz > me.origin.z + 90 then oz = oz - 90 elseif oz >= me.origin.z then oz = me.origin.z end
                local o = Vector(p.x, p.y, oz)
                handle(detection(f.e, f.caster, { origin = o, fixed_origin = true, los_origin = p, view_ground = true, view_hit_at = te,
                    raw_delay = max(0, te - now - CFG.BALLISTIC_LEAD),
                    zone_recheck = function() return (RT.fuse_next(f)) ~= nil end }))
            end
            f.inside = inside
        end
    end
end

RT.flights = {}
RT.sound_mark = {}
function RT.flight_step()
    if #RT.flights == 0 or not me.origin then return end
    for i = #RT.flights, 1, -1 do
        local f = RT.flights[i]
        local el = now - f.t0
        local tip = f.speed * el
        local vx, vy, vz = me.origin.x - f.from.x, me.origin.y - f.from.y, me.origin.z + 45 - f.from.z
        local along = vx * f.dir.x + vy * f.dir.y + vz * f.dir.z
        if el > 2.5 or tip > f.reach + 60 or along < tip - 40 then
            table.remove(RT.flights, i)
        else
            local px, py, pz = f.from.x + f.dir.x * along, f.from.y + f.dir.y * along, f.from.z + f.dir.z * along
            local lat = sqrt((me.origin.x - px) ^ 2 + (me.origin.y - py) ^ 2)
            local half = f.cone and max(f.half, max(0, along) * f.cone) or f.half
            local vt = f.e.a.vertical
            local body, r = (vt and vt.body) or 90, (vt and vt.radius) or 40
            local inside = along > 0 and along <= f.reach and lat <= half
                and pz >= me.origin.z - r and pz <= me.origin.z + body + r
            local t_hit = max(0, (along - tip) / f.speed)
            if inside and t_hit <= f.arrive then
                if not f.fired then
                    f.fired = true
                    handle(detection(f.e, f.caster, { origin = f.from, dir = f.dir, dir_from = f.from, raw_delay = t_hit,
                        view_hit_at = now + t_hit, view_at = function(at)
                            local s = min(f.speed * ((at or now) - f.t0), f.reach)
                            return Vector(f.from.x + f.dir.x * s, f.from.y + f.dir.y * s, f.from.z + f.dir.z * s)
                        end }))
                end
            elseif not inside then
                f.fired = false
            end
        end
    end
end

callback.on_animation_start:set(function(ent, clip)
    if not me.origin or not clip then return end
    now = global_vars.curtime()
    local list = SENSOR.anim_by_name[clip.name]
    if list and valid(ent) then
        local info = enemy_info(try(ent, "get_handle"))
        if info then
            for _, e in ipairs(list) do
                if RT.is_hero(info, e.a.hero) then handle(detection(e, ent)) end
            end
        end
    end
end)

local function sound_sensor(ev)
    if #SENSOR.sound_sigs == 0 then return end
    if not SENSOR.sound_by_hash then
        local map, all = {}, true
        for name, list in pairs(SENSOR.sound_by_name) do
            local ok, h = pcall(function() return sound.hash(name) end)
            if ok and h then map[h] = list else all = false end
        end
        if all then SENSOR.sound_by_hash = map end
    end
    local list = SENSOR.sound_by_hash and SENSOR.sound_by_hash[ev.soundevent_hash]
    if not SENSOR.sound_by_hash then
        local ok, nm = pcall(function() return sound.name(ev.soundevent_hash) end)
        list = ok and nm and SENSOR.sound_by_name[nm] or nil
    end
    if not list then return end
    for _, e in ipairs(list) do
        local caster = particle_caster(ev.source, e.a.hero)
        if caster ~= false and e.s.cancels then
            local ch = valid(caster) and try(caster, "get_handle")
            for i = #pending, 1, -1 do
                local t = pending[i]
                if t.ability == e.a and (not ch or t.det.caster_handle == ch) then
                    table.remove(pending, i)
                end
            end
            for k, tr in pairs(RT.tracks) do
                if tr.det.ability == e.a and (not ch or tr.det.caster_handle == ch) then
                    RT.tracks[k] = nil
                end
            end
            for _, ap in pairs(RT.aimpts) do
                if ap.e.a == e.a then ap.armed, ap.on = true, false end
            end
        elseif caster ~= false and e.s.mark then
            RT.sound_mark[e.a.key] = { name = e.s.name, t = now, ch = valid(caster) and try(caster, "get_handle") or nil }
        elseif caster ~= false and e.s.after_move then
            RT.after_move[#RT.after_move + 1] = { e = e, caster = caster, t = now, from = origin_of(caster) }
        elseif caster ~= false then
            handle(detection(e, caster))
        end
    end
end

RT.after_move = {}
function RT.scan_after_move()
    for i = #RT.after_move, 1, -1 do
        local it = RT.after_move[i]
        if now - it.t >= it.e.s.after_move.wait then
            table.remove(RT.after_move, i)
            local o = origin_of(it.caster)
            if o and it.from then
                local d0, d1 = dist3(it.from, me.origin), dist3(o, me.origin)
                if d1 < d0 then
                    handle(detection(it.e, it.caster))
                else
                end
            end
        end
    end
end

callback.on_start_sound:set(function(ev)
    if not me.origin or not ev then return end
    now = global_vars.curtime()
    sound_sensor(ev)
end)

callback.on_particle_destroy:set(function(event)
    if event and RT.aimpts[event.index] then RT.aimpts[event.index] = nil end
end)

callback.on_particle_create:set(function(data)
    if not me.origin or not data then return end
    local name = data.name
    if not name or name == "" or ignored_particle(name) then return end
    now = global_vars.curtime()
    if RT.protect_particle[name] and valid(data.entity) and try(data.entity, "get_handle") == me.handle then
        RT.protect_t = now
    end

    if SENSOR.sweep_stop[name] then sweep_stop(SENSOR.sweep_stop[name]) end
    if RT.recent_particle[name] ~= nil then RT.recent_particle[name] = now end
    if data.index and RT.grow_cp_names[name] then
        for _, it in ipairs(RT.grow_cp_names[name]) do RT.grow_wait[data.index] = { a = it.a, cp = it.cp, t = now } end
    end
    local fa = RT.strip_fix_names[name]
    if fa and data.index then
        local c = particle_caster(data.entity, fa.hero)
        if c then RT.strip_fix_wait[data.index] = { a = fa, caster = c, t = now } end
    end
    local list = SENSOR.by_particle[name]
    if list == nil then
        list = PARTICLE_INDEX[name] or PARTICLE_INDEX[name:match("([^/]+)$") or ""] or false
        SENSOR.by_particle[name] = list
    end
    if not list then return end
    for _, e in ipairs(list) do
        local caster
        if e.s.on_me then
            local h = valid(data.entity) and try(data.entity, "get_handle")
            caster = (h == me.handle) and nearest_enemy_of(e.a.hero) or false
        else
            caster = particle_caster(data.entity, e.a.hero)
        end
        if caster ~= false then
            if e.s.aim_point and data.index then
                RT.aimpts[data.index] = { e = e, caster = caster, on = false, armed = true }
            elseif e.s.positioned and data.index then
                local w = RT.positioned_wait[data.index] or { entries = {}, t = now }
                RT.positioned_wait[data.index] = w
                w.entries[#w.entries + 1] = { e = e, caster = caster }
            elseif e.s.strip_zone and not start_strip(e, caster) then
                handle(detection(e, caster))
            elseif not e.s.strip_zone then
                handle(detection(e, caster))
            end
        end
    end
end)

local function strip_fix(event)
    local w = RT.strip_fix_wait[event.index]
    if not w then return end
    if now - w.t > 1.0 then RT.strip_fix_wait[event.index] = nil; return end
    local q = event.position
    if event.control_point == 1 then w.cp1 = Vector(q.x, q.y, q.z) end
    if event.control_point ~= 2 or not w.cp1 then return end
    RT.strip_fix_wait[event.index] = nil
    local dx, dy = q.x - w.cp1.x, q.y - w.cp1.y
    local l = sqrt(dx * dx + dy * dy)
    if l < 1 then return end
    for i, z in ipairs(arc_zones) do
        if z.strip and z.e.a == w.a and z.caster == w.caster then
            local turn = deg(acos(max(-1, min(1, (z.ux * dx + z.uy * dy) / l))))
            z.point = Vector(w.cp1.x, w.cp1.y, z.point.z)
            z.ux, z.uy = dx / l, dy / l
            zone_check(i)
        end
    end
end

RT.aimpts = {}
function RT.aim_point_update(event)
    local ap = RT.aimpts[event.index]
    if not ap or event.control_point ~= ap.e.s.aim_point.cp then return end
    local q, spec = event.position, ap.e.s.aim_point
    local hd = sqrt((q.x - me.origin.x) ^ 2 + (q.y - me.origin.y) ^ 2)
    local lo, hi = me.origin.z, me.origin.z + (spec.body or 90)
    local dz = q.z < lo and (lo - q.z) or (q.z > hi and (q.z - hi) or 0)
    local on = sqrt(hd * hd + dz * dz) <= spec.radius
    local rp = spec["repeat"]
    local ready = not rp or not ap.next_t or now >= ap.next_t
    if on and ready and (rp or (not ap.on and ap.armed)) then
        ap.armed = false
        if rp then ap.next_t = now + rp end
        handle(detection(ap.e, ap.caster))
    elseif not on and ap.on then
        ap.armed = true
    end
    ap.on = on
end

local function particle_position(event)
    if not event or not me.origin then return end
    if not event.has_position then RT.cyl_orientation(event); return end
    local idx = event.index
    if RT.aimpts[idx] then now = global_vars.curtime(); RT.aim_point_update(event) end
    if RT.strip_fix_wait[idx] then now = global_vars.curtime(); strip_fix(event) end
    local gw = RT.grow_wait[idx]
    if gw and event.control_point == gw.cp then
        RT.grow_wait[idx] = nil
        local v = event.position.x
        if gw.a.grow.items then
            local pawn = nearest_enemy_of(gw.a.hero)
            local ai = pawn and RT.area_items(pawn)
            RT.live_sig[gw.a.key] = ai and ai.sig
        end
        if type(v) == "number" and v > 1 and v ~= RT.live_r[gw.a.key] then
            RT.live_r[gw.a.key] = v
        end
    end
    local w = RT.positioned_wait[idx]
    if not w then return end
    now = global_vars.curtime()
    local pos = event.position
    local keep = {}
    for _, it in ipairs(w.entries) do
        local s = it.e.s
        if s.bounce and (not s.cp or event.control_point == s.cp) and not (event.has_orientation and event.orientation
                and type(event.orientation.yaw) == "number") then
            keep[#keep + 1] = it
        elseif s.bounce and (not s.cp or event.control_point == s.cp) then
            local pr, yr = rad(event.orientation.pitch or 0), rad(event.orientation.yaw)
            local dir = Vector(cos(pr) * cos(yr), cos(pr) * sin(yr), -math.sin(pr))
            local from = Vector(pos.x, pos.y, pos.z)
            local hit, t, how = ballistic_impact(s.bounce, from, dir, it.e.a.los)
            if hit then
                arc_zones[#arc_zones + 1] = { e = it.e, caster = it.caster, point = hit, t_hit = now + t, inside = false,
                    recheck_point = true, view_at = RT.arc_at(from, dir, s.bounce.speed, s.bounce.gravity or 0, now, now + t) }
                zone_check(#arc_zones)
            end
        elseif s.bounce then
            keep[#keep + 1] = it
        elseif s.line then
            it.cps = it.cps or {}
            local c = event.control_point
            if c == s.line.from or c == s.line.to then it.cps[c] = Vector(pos.x, pos.y, pos.z) end
            local a0, a1 = it.cps[s.line.from], it.cps[s.line.to]
            if a0 and a1 then
                local dir = Vector(a1.x - a0.x, a1.y - a0.y, a1.z - a0.z)
                local hit, t, how = ballistic_impact({ speed = s.line.speed, gravity = 0 }, a0, dir,
                    it.e.a.los)
                if hit then
                    arc_zones[#arc_zones + 1] = { e = it.e, caster = it.caster, point = hit, t_hit = now + t, inside = false,
                        recheck_point = true, view_at = RT.arc_at(a0, dir, s.line.speed, 0, now, now + t) }
                    zone_check(#arc_zones)
                else
                end
            else
                keep[#keep + 1] = it
            end
        elseif s.cp and event.control_point ~= s.cp then
            keep[#keep + 1] = it
        elseif s.cylinder then
            if event.has_position and pos and not it.cyl_pos then it.cyl_pos, it.cyl_t = Vector(pos.x, pos.y, pos.z), now end
            local o = event.has_orientation and event.orientation
            if o and type(o.pitch) == "number" then it.cyl_ori = o end
            if it.cyl_pos and it.cyl_ori then RT.cyl_start(it, "orientation") else keep[#keep + 1] = it end
        else
            local point = Vector(pos.x, pos.y, pos.z)
            if s.fuse then
                RT.fuse_point(it.e, it.caster, point)
            elseif s.zone_hit then
                local z = { e = it.e, caster = it.caster, point = point, t_hit = now + s.zone_hit, inside = false, ground = true }
                arc_zones[#arc_zones + 1] = z
                zone_check(#arc_zones)
            else
                local extra = { origin = point, fixed_origin = true }
                if s.cp_yaw and event.has_orientation and event.orientation and type(event.orientation.yaw) == "number" then
                    extra.aim_yaw = event.orientation.yaw
                end
                handle(detection(it.e, it.caster, extra))
            end
        end
    end
    if #keep > 0 then w.entries = keep else RT.positioned_wait[idx] = nil end
end
callback.on_particle_update:set(particle_position)
callback.on_particle_update_transform:set(particle_position)

function RT.cyl_surface(q, c)
    local dirs = { { 0, 0, 1 }, { 0, 0, -1 }, { 1, 0, 0 }, { -1, 0, 0 }, { 0, 1, 0 }, { 0, -1, 0 } }
    local best, best_frac, best_side
    for _, u in ipairs(dirs) do
        local ok, frac, nx, ny, nz = pcall(function()
            local a = Vector(q.x + u[1] * CFG.CYL_PROBE, q.y + u[2] * CFG.CYL_PROBE, q.z + u[3] * CFG.CYL_PROBE)
            local b = Vector(q.x - u[1] * CFG.CYL_PROBE_BACK, q.y - u[2] * CFG.CYL_PROBE_BACK, q.z - u[3] * CFG.CYL_PROBE_BACK)
            local tr = RT.trace(a, b)
            local n = tr and tr.normal
            return tr and tr.fraction, n and n.x, n and n.y, n and n.z
        end)
        local has_n = ok and type(nx) == "number" and type(ny) == "number" and type(nz) == "number" and (nx ~= 0 or ny ~= 0 or nz ~= 0)
        local facing = not has_n or (nx * u[1] + ny * u[2] + nz * u[3]) >= CFG.CYL_NORMAL_MIN
        if ok and type(frac) == "number" and frac >= CFG.CYL_SOLID_FRAC and frac < 1 and facing then
            local dir = has_n and { nx, ny, nz } or u
            local side = c ~= nil and ((c.x - q.x) * dir[1] + (c.y - q.y) * dir[2] + (c.z - q.z) * dir[3]) > 0
            if not best or (side and not best_side) or (side == best_side and frac < best_frac) then
                best, best_frac, best_side = dir, frac, side
            end
        end
    end
    return best
end

function RT.cyl_prop(it, name)
    local a = it.e.a
    if not name or not (a.grow and a.grow.ability) then return nil end
    local pawn = valid(it.caster) and hero_key_of(it.caster) == a.hero and it.caster or nearest_enemy_of(a.hero)
    local ok, v = pcall(function()
        local ab = HERO_LIB.get_ability(pawn, a.grow.ability)
        return ab and ab:get_scaled_property(name)
    end)
    if not ok or type(v) ~= "number" or v <= 0 then return nil end
    return v < 20 and v * 39.37 or v
end

function RT.cyl_start(it, src)
    local s, point, o = it.e.s, it.cyl_pos, it.cyl_ori
    local dx, dy, dz
    if o then
        local pr, yr = rad(o.pitch or -90), rad(o.yaw or 0)
        dx, dy, dz = cos(pr) * cos(yr), cos(pr) * sin(yr), -math.sin(pr)
    else
        local u = RT.cyl_surface(point, valid(it.caster) and try(it.caster, "get_origin") or nil)
        if u then dx, dy, dz = u[1], u[2], u[3] else dx, dy, dz, src = 0, 0, 1, "assumed floor" end
    end
    local c = s.cylinder
    local radius = RT.cyl_prop(it, c.radius_prop)
    local rsrc = radius and "game" or "data"
    radius = radius or (c.radius + grow_r(it.e.a))
    local half = RT.cyl_prop(it, c.half_prop)
    local hsrc = half and "game" or "data"
    half = half or c.half
    local z = { e = it.e, caster = it.caster, point = point, t_hit = it.cyl_t + s.zone_hit, inside = false, ground = true,
                cyl = { dx = dx, dy = dy, dz = dz, radius = radius, length = 2 * half, body_r = c.body_r, body = c.body } }
    local lat, out = RT.cyl_where(z, me.origin)
    arc_zones[#arc_zones + 1] = z
    zone_check(#arc_zones)
end

function RT.cyl_orientation(event)
    local w = RT.positioned_wait[event.index]
    local o = event.has_orientation and event.orientation
    if not w or not o or type(o.pitch) ~= "number" then return end
    now = global_vars.curtime()
    local keep = {}
    for _, it in ipairs(w.entries) do
        local s = it.e.s
        if s.cylinder and (not s.cp or event.control_point == s.cp) then
            it.cyl_ori = o
            if it.cyl_pos then RT.cyl_start(it, "orientation") else keep[#keep + 1] = it end
        else
            keep[#keep + 1] = it
        end
    end
    if #keep > 0 then w.entries = keep else RT.positioned_wait[event.index] = nil end
end

function RT.cyl_timeout(w)
    local keep
    for i, it in ipairs(w.entries) do
        if it.cyl_pos and now - it.cyl_t >= CFG.CYL_ORI_WAIT then
            keep = keep or table.move(w.entries, 1, i - 1, 1, {})
            RT.cyl_start(it, "surface")
        elseif keep then
            keep[#keep + 1] = it
        end
    end
    if keep then w.entries = keep end
end

SENSOR.target_classes = {}
for _, list in pairs(BULLET_INDEX) do
    for _, e in ipairs(list) do
        if e.s.target_class then
            local heroes = SENSOR.target_classes[e.s.target_class] or {}
            SENSOR.target_classes[e.s.target_class] = heroes
            heroes[e.a.hero] = true
        end
    end
end
SENSOR.target_hist = {}
local function track_targets()
    local alive = {}
    for cls, heroes in pairs(SENSOR.target_classes) do
        local wanted = false
        for hero in pairs(heroes) do
            if RT.hero_present(hero) then wanted = true; break end
        end
        local ok, list
        if wanted then ok, list = pcall(entity_list.by_class_name, cls, entity_list.team_filter.enemy) end
        if ok and type(list) == "table" then
            for _, ent in ipairs(list) do
                local h = try(ent, "get_handle")
                local pos = h and try(ent, "get_origin")
                if pos then
                    alive[h] = true
                    local hist = SENSOR.target_hist[h] or {}
                    SENSOR.target_hist[h] = hist
                    hist[#hist + 1] = { pos = Vector(pos.x, pos.y, pos.z), t = now }
                    while #hist > 2 and now - hist[1].t > CFG.TARGET_VEL_WINDOW do table.remove(hist, 1) end
                end
            end
        end
    end
    for h in pairs(SENSOR.target_hist) do if not alive[h] then SENSOR.target_hist[h] = nil end end
end

local function target_velocity(h)
    local hist = SENSOR.target_hist[h]
    if not hist or #hist < 2 then return nil end
    local a, b = hist[1], hist[#hist]
    local dt = b.t - a.t
    if dt < 0.02 then return nil end
    return Vector((b.pos.x - a.pos.x) / dt, (b.pos.y - a.pos.y) / dt, (b.pos.z - a.pos.z) / dt)
end

local function bullet_target(s, from, dir)
    if not from or not dir then return nil end
    local dl = sqrt(dir.x * dir.x + dir.y * dir.y + dir.z * dir.z)
    if dl < 1e-6 then return nil end
    local ok, list = pcall(entity_list.by_class_name, s.target_class, entity_list.team_filter.enemy)
    if not ok or type(list) ~= "table" then return nil end
    local best, best_pos, best_info
    for _, ent in ipairs(list) do
        local h = valid(ent) and try(ent, "get_handle")
        local now_pos = h and try(ent, "get_origin")
        if now_pos then
            local v = target_velocity(h)
            local horizon = dist3(from, now_pos) / CFG.BULLET_SPEED + CFG.TARGET_LAG
            local pred = v and Vector(now_pos.x + v.x * horizon, now_pos.y + v.y * horizon, now_pos.z + v.z * horizon) or now_pos
            for _, pos in ipairs({ now_pos, pred }) do
                local vx, vy, vz = pos.x - from.x, pos.y - from.y, pos.z - from.z
                local along = (vx * dir.x + vy * dir.y + vz * dir.z) / dl
                if along > 0 then
                    local perp = sqrt(math.max(0, vx * vx + vy * vy + vz * vz - along * along))
                    if not best or perp < best then best, best_pos, best_info = perp, pred, { now_pos = now_pos, v = v } end
                end
            end
        end
    end
    if best and best <= (s.target_hit or CFG.TARGET_HIT) then
        local i = best_info
        return Vector(best_pos.x, best_pos.y, best_pos.z)
    end
    return nil, best
end

ballistic_impact = function(spec, from, dir, walls)
    if not from or not dir then return nil end
    local dl = sqrt(dir.x * dir.x + dir.y * dir.y + dir.z * dir.z)
    if dl < 1e-6 then return nil end
    local v, g = spec.speed, spec.gravity
    local ux, uy, uz = dir.x / dl, dir.y / dl, dir.z / dl
    local bx, by, bz = me.origin.x, me.origin.y, me.origin.z + 40
    local ground = me.origin.z
    local dt, t = 0.01, 0
    local lx, ly, lz, lt = from.x, from.y, from.z, 0
    local function blocked(px, py, pz)
        if not walls then return nil end
        local ok, tr = pcall(RT.trace, Vector(lx, ly, lz), Vector(px, py, pz))
        if ok and tr and type(tr.fraction) == "number" and tr.fraction < 0.99 then
            local f = tr.fraction
            return Vector(lx + (px - lx) * f, ly + (py - ly) * f, lz + (pz - lz) * f), lt + (t - lt) * f
        end
        lx, ly, lz, lt = px, py, pz, t
        return nil
    end
    local life = spec.life
    local was_above = false
    while t <= (life or CFG.BALLISTIC_MAX_T) do
        local px, py, pz = from.x + v * ux * t, from.y + v * uy * t, from.z + v * uz * t - g * t * t / 2
        local hit_me = (px - bx) ^ 2 + (py - by) ^ 2 + (pz - bz) ^ 2 <= CFG.BODY_HIT ^ 2
        local lands = not life and was_above and pz <= ground and v * uz - g * t < 0
        if pz > ground then was_above = true end
        if hit_me or lands or t - lt >= CFG.BALLISTIC_TRACE_DT then
            local wp, wt = blocked(px, py, pz)
            if wp then return wp, wt, "wall" end
        end
        if hit_me then return Vector(px, py, pz), t, "direct" end
        if lands then return Vector(px, py, ground), t, "lands" end
        if life and t + dt > life then return Vector(px, py, pz), t, "fuse" end
        t = t + dt
    end
    return nil
end

callback.on_bullet_create:set(function(data)
    if not me.origin or not data or not valid(data.shooter) then return end
    now = global_vars.curtime()
    local weapon = data.weapon_name or ""

    local list = BULLET_INDEX[weapon]
    if not list then return end
    local info = enemy_info(try(data.shooter, "get_handle"))
    if not info then return end
    for _, e in ipairs(list) do
        if RT.is_hero(info, e.a.hero) then
            local from = data.start_pos or origin_of(data.shooter)
            if e.s.ballistic then
                local hit, t, how = ballistic_impact(e.s.ballistic, from, data.direction, e.a.los)
                if hit then
                    local z = { e = e, caster = data.shooter, point = hit, t_hit = now + t, inside = false,
                                view_at = RT.arc_at(from, data.direction, e.s.ballistic.speed, e.s.ballistic.gravity, now, now + t) }
                    local tr, dr = e.s.ballistic.trail, data.direction
                    local hl = dr and sqrt(dr.x * dr.x + dr.y * dr.y) or 0
                    if tr and hl > 1e-6 then
                        z.trail, z.ux, z.uy = tr, dr.x / hl, dr.y / hl
                    end
                    arc_zones[#arc_zones + 1] = z
                    zone_check(#arc_zones)
                else
                end
            elseif e.s.target_class then
                local target, miss = bullet_target(e.s, from, data.direction)
                if target then
                    handle(detection(e, data.shooter, { origin = target, fixed_origin = true, min_dist = dist3(from, target) }))
                else
                end
            else
                handle(detection(e, data.shooter, { origin = from, dir = data.direction, dir_from = from }))
                local d = data.direction
                local dl = (e.s.fly and d) and sqrt(d.x * d.x + d.y * d.y + d.z * d.z) or 0
                if dl > 1e-6 then
                    local tn = cfg.tune[e.a.key]
                    RT.flights[#RT.flights + 1] = {
                        e = e, caster = data.shooter, from = from, dir = Vector(d.x / dl, d.y / dl, d.z / dl), t0 = now,
                        speed = e.s.fly.speed, arrive = e.s.fly.arrive or 0.25,
                        half = tn.width and tn.width / 2 or 40,
                        cone = (not tn.width) and math.tan(rad(ability_fov(e.a) / 2)) or nil,
                        reach = (tn.range or 3000) + grow_rng(e.a),
                    }
                end
            end
        end
    end
end)

local function matching(sigs, name)
    local out, seen = nil, nil
    for _, e in ipairs(sigs) do
        local hit = e.s.exact and name == e.s.pattern or (not e.s.exact and name:find(e.s.pattern, 1, true))
        if hit and not (seen and seen[e.a]) then
            out, seen = out or {}, seen or {}
            seen[e.a] = true
            out[#out + 1] = e
        end
    end
    return out
end

SENSOR.memo_self, SENSOR.memo_enemy = {}, {}

callback.on_add_modifier:set(function(mod, target, owner)
    if not me.origin or not mod or not valid(target) then return end
    local name = try(mod, "get_name")
    if not name then return end
    now = global_vars.curtime()
    local th = try(target, "get_handle")
    local cu = RT.copy_mods[name]
    if cu then
        local oh = valid(owner) and try(owner, "get_handle") or nil
        local oi = oh and enemies.by_handle[oh]
        local thero = (th == me.handle) and HERO_BY_ID[me.hero_id or ""] or hero_key_of(target)
        if oi and oi.hero == cu.hero and thero and thero ~= cu.hero and cfg.ability[cu.key] and cfg.hero[cu.hero] then
            RT.copied[oh] = { hero = thero, until_t = now + cu.copies_ult.window }
        end
    end
    local grown = RT.grow_mod_names[name]
    for _, a in ipairs(grown or SENSOR.none) do
        local dur = try(mod, "get_remaining_duration")
        if type(dur) == "number" and dur > 0.05 and dur ~= RT.live_d[a.key] then
            RT.live_d[a.key] = dur
        end
    end

    if th == me.handle then
        local owner_h = valid(owner) and try(owner, "get_handle") or nil
        if owner_h == me.handle then
            RT.note_my_mod(name)
            return
        end
        local owner_info = owner_h and enemy_info(owner_h) or nil
        local owner_hero = owner_info and owner_info.hero

        local list = SENSOR.memo_self[name]
        if list == nil then list = matching(SELF_MOD_SIGS, name) or false; SENSOR.memo_self[name] = list end
        if not list then return end
        for _, e in ipairs(list) do
            if owner_hero and not RT.is_hero(owner_info, e.a.hero) then
            elseif e.s.require_caster and not RT.is_hero(owner_info, e.a.hero) then
            else
                handle(detection(e, owner_info and owner or nil,
                    { on_self = true, duration = try(mod, "get_remaining_duration"), mod_name = name, mod = mod }))
            end
        end
        return
    end

    local info = enemy_info(th)
    if not info then
        if #SENSOR.target_mod_sigs == 0 then return end
        local list = SENSOR.target_mod_memo[name]
        if list == nil then list = matching(SENSOR.target_mod_sigs, name) or false; SENSOR.target_mod_memo[name] = list end
        if not list then return end
        local oi = valid(owner) and enemy_info(try(owner, "get_handle")) or nil
        local tp = origin_of(target)
        for _, e in ipairs(list) do
            if RT.is_hero(oi, e.a.hero) and tp then
                handle(detection(e, owner, { duration = try(mod, "get_remaining_duration"), origin = tp, follow = target }))
            end
        end
        return
    end

    local list = SENSOR.memo_enemy[name]
    if list == nil then list = matching(ENEMY_MOD_SIGS, name) or false; SENSOR.memo_enemy[name] = list end
    if not list then return end
    for _, e in ipairs(list) do
        if RT.is_hero(info, e.a.hero) then
            handle(detection(e, target, { duration = try(mod, "get_remaining_duration") }))
        end
    end
end)

callback.on_remove_modifier:set(function(mod, target)
    if not mod or not me.handle or not valid(target) or try(target, "get_handle") ~= me.handle then return end
    local name = try(mod, "get_name")
    if name and next(RT.expires) then expire_removed(name) end
end)

local function scan_states()
    if next(SENSOR.onset_states) then
        for h, info in pairs(enemies.by_handle) do
            local m = RT.state_onset[h] or {}
            RT.state_onset[h] = m
            for sid in pairs(SENSOR.onset_states) do
                if try(info.pawn, "has_modifier_state", sid) == true then m[sid] = m[sid] or now else m[sid] = nil end
            end
        end
    end
    if #STATE_SIGS == 0 then return end
    for i, e in ipairs(STATE_SIGS) do
        local ss = state_seen[i]
        if not ss then
            ss = {}
            state_seen[i] = ss
        end
        for h, info in pairs(enemies.by_handle) do
            if RT.is_hero(info, e.a.hero) then
                local on = try(info.pawn, "has_modifier_state", e.s.state_id) == true
                if on and not ss[h] then
                    local ab = e.s.aim_ballistic
                    if e.s.with_particle and try(info.pawn, "has_particle", e.s.with_particle) ~= true then
                    elseif e.s.item_ready and not RT.item_ready(info.pawn, e.s.item_ready) then
                    elseif ab then
                        local hit, t, how = RT.aim_landing(ab, info.pawn, e.a.los)
                        if hit then
                            local rd = ab.timed and max(0, t + (ab.launch or 0) - CFG.BALLISTIC_LEAD) or nil
                            handle(detection(e, info.pawn, { origin = hit, fixed_origin = true, los_origin = hit, raw_delay = rd }))
                        end
                    else
                        handle(detection(e, info.pawn,
                            { duration = try(info.pawn, "get_modifier_state_remaining_duration", e.s.state_id) }))
                    end
                end
                ss[h] = on or nil
            end
        end
    end
end

local function projectile_owner(ent)
    local ok, o = pcall(RT.field, ent, "m_hOwnerEntity")
    if not ok or o == nil then return nil end
    if type(o) == "number" then
        if o == 0 then return nil end
        o = entity_list.by_handle(o)
    end
    return valid(o) and o or nil
end

function RT.find_owned_projectile(class, caster)
    local ch = valid(caster) and try(caster, "get_handle")
    if not ch then return nil end
    for _, ent in ipairs(entity_list.by_class_name(class, entity_list.team_filter.enemy) or {}) do
        local o = valid(ent) and projectile_owner(ent)
        if o and try(o, "get_handle") == ch then return ent end
    end
    return nil
end

RT.item_ids, RT.proj_items = nil, {}
function RT.proj_item(ent, h)
    if RT.item_ids == nil then
        RT.item_ids = {}
        for _, a in pairs(ACTIVE) do
            for _, s in ipairs(a.signals) do
                if s.item and type(utils) == "table" and type(utils.subclass_id) == "function" then
                    local ok, id = pcall(utils.subclass_id, s.item)
                    if ok and id then RT.item_ids[id] = s.item end
                end
            end
        end
    end
    local c = RT.proj_items[h]
    if c == nil then
        local ok, id = pcall(RT.field, ent, "m_abilityID")
        c = ok and (RT.item_ids[id] or RT.item_ids[tonumber(id) or -1]) or false
        RT.proj_items[h] = c
    end
    return c or nil
end

function RT.homing_eta(ent, pos, vel, seen)
    local hl = vel and sqrt(vel.x * vel.x + vel.y * vel.y) or 0
    if hl < CFG.APPROACH_MIN_SPEED then return nil end
    local function ang(p)
        local dx, dy = p.x - pos.x, p.y - pos.y
        local l = sqrt(dx * dx + dy * dy)
        if l < 1 then return 0 end
        return deg(acos(max(-1, min(1, (dx * vel.x + dy * vel.y) / (l * hl)))))
    end
    local mine = ang(me.origin)
    if mine > CFG.HOMING_MAX_ANGLE then return nil, fmt("flying %.0f deg away from me", mine), "away" end
    local ally
    for _, pawn in ipairs(entity_list.by_class_name("C_CitadelPlayerPawn", entity_list.team_filter.friend) or {}) do
        local po = valid(pawn) and try(pawn, "get_handle") ~= me.handle and try(pawn, "is_alive") == true
            and try(pawn, "get_origin")
        local a = po and ang(po)
        if a and (not ally or a < ally) then ally = a end
    end
    if ally and ally < mine then
        if seen then seen.homing_ally = true end
        return nil, fmt("flying at an ally (%.1f deg) not me (%.1f deg)", ally, mine), "ally"
    end
    if ally and seen and seen.homing_ally and mine > ally - CFG.HOMING_SWITCH then
        return nil, fmt("still flying at the ally (%.1f deg, me %.1f deg: needs %.1f deg less)", ally, mine, CFG.HOMING_SWITCH), "switch"
    end
    local ok, sp = pcall(RT.field, ent, "m_flProjectileSpeed")
    local speed = (ok and type(sp) == "number" and sp > 1) and sp or sqrt(vel.x * vel.x + vel.y * vel.y + vel.z * vel.z)
    local d = dist3(pos, me.origin)
    return max(0, d - RT.homing_radius(speed)) / RT.closing_speed(speed, pos, d)
end

function RT.homing_radius(speed)
    return CFG.HOMING_HIT.base + speed * CFG.HOMING_HIT.lag
end

function RT.my_vel()
    local v = try(me.pawn, "get_velocity")
    if v and type(v.x) == "number" then return v end
    return nil
end

function RT.toward_speed(dx, dy)
    local v = RT.my_vel()
    local l = sqrt(dx * dx + dy * dy)
    if not v or l < 1e-6 then return 0 end
    return max(0, -(v.x * dx + v.y * dy) / l)
end

function RT.closing_speed(speed, pos, d)
    local v = RT.my_vel()
    if not v or d < 1 then return speed end
    local o = me.origin
    return max(speed * 0.3, speed + ((pos.x - o.x) * v.x + (pos.y - o.y) * v.y) / d)
end

local function projectile_particles(ent)
    local names = {}
    local parts = try(ent, "get_particles")
    if type(parts) == "table" then
        for _, p in pairs(parts) do
            if type(p) == "table" and type(p.name) == "string" then names[#names + 1] = p.name end
        end
    end
    return names
end

local function projectile_matches(s, names)
    if not s.particles then return true end
    for _, n in ipairs(names) do
        for _, req in ipairs(s.particles) do
            if n:find(req, 1, true) then return true end
        end
    end
    return false
end

SENSOR.names, SENSOR.names_t = {}, -1e9
local function ability_owner_info(ent, name)
    local owner = projectile_owner(ent)
    local info = owner and enemies.by_handle[try(owner, "get_handle") or -1]
    if info or not name then return info end
    if now - SENSOR.names_t >= 5.0 then
        SENSOR.names_t = now
        local map = {}
        for _, inf in pairs(enemies.by_handle) do
            for slot = 0, 3 do
                local ab = try(inf.pawn, "get_ability_by_slot", slot)
                if not ab and HERO_LIB and HERO_LIB.get_ability_by_slot then
                    local ok, r = pcall(HERO_LIB.get_ability_by_slot, inf.pawn, slot)
                    ab = ok and r or nil
                end
                local n = ab and try(ab, "get_name")
                if n then map[n] = inf end
            end
        end
        SENSOR.names = map
    end
    return SENSOR.names[name]
end

SENSOR.ents, SENSOR.t, SENSOR.on = {}, -1, {}
local function scan_ability_casts()
    if #ABILITY_SIGS == 0 then return end
    local wanted, any = {}, false
    for _, e in ipairs(ABILITY_SIGS) do
        if RT.hero_present(e.a.hero) then wanted[e.s.ability] = true; any = true end
    end
    if not any then return end
    if now - SENSOR.t >= 1.0 then
        SENSOR.t = now
        local ok, list = pcall(entity_list.get_all)
        if ok and type(list) == "table" then
            local found = {}
            for _, ent in ipairs(list) do
                local cls = try(ent, "get_class_name")
                if cls and cls:find("Ability", 1, true) then
                    local name = try(ent, "get_name")
                    if name and wanted[name] then
                        local info = ability_owner_info(ent, name)
                        local h = try(ent, "get_handle")
                        if info and h then found[h] = { ent = ent, info = info, name = name } end
                    end
                end
            end
            SENSOR.ents = found
            for h in pairs(SENSOR.on) do if not found[h] then SENSOR.on[h] = nil end end
        end
    end
    for h, c in pairs(SENSOR.ents) do
        local cd = valid(c.ent) and try(c.ent, "get_cooldown")
        local on = type(cd) == "number" and cd > 0
        local was = SENSOR.on[h]
        SENSOR.on[h] = on
        if on and was == false then
            local pawn = c.info.pawn
            local o, yaw = try(pawn, "get_origin"), enemy_yaw(pawn)
            if o and yaw then
                local r = rad(yaw)
                for _, e in ipairs(ABILITY_SIGS) do
                    if e.s.ability == c.name and RT.is_hero(c.info, e.a.hero) then
                        handle(detection(e, pawn, { origin = Vector(o.x, o.y, o.z), fixed_origin = true,
                            dir = Vector(cos(r), sin(r), 0), dir_from = Vector(o.x, o.y, o.z) }))
                    end
                end
            end
        end
    end
end

local function scan_projectiles()
    local alive = {}
    for class, entries in pairs(PROJ_INDEX) do
        local list = entity_list.by_class_name(class, entity_list.team_filter.enemy) or {}
        for _, ent in ipairs(list) do
            local h = valid(ent) and try(ent, "get_handle") or nil
            local pos = h and try(ent, "get_origin")
            local vel, ready = h and try(ent, "get_velocity"), true
            if pos and not (vel and vel.x * vel.x + vel.y * vel.y > 1) then
                vel = nil
                local tr = proj_track[h]
                if not tr then
                    proj_track[h] = { pos = pos, t = now, n = 0, start = pos }
                    ready = false
                else
                    local dx, dy, dz, dt = pos.x - tr.pos.x, pos.y - tr.pos.y, pos.z - tr.pos.z, now - tr.t
                    if dx * dx + dy * dy > 4 and dt > 0 then
                        tr.vel = Vector(dx / dt, dy / dt, dz / dt)
                        if dt >= CFG.TARGET_VEL_WINDOW then tr.pos, tr.t = pos, now end
                    elseif dt >= 0.5 then
                        tr.vel, tr.pos, tr.t = nil, pos, now
                    end
                    vel = tr.vel
                    if not vel then
                        tr.n = tr.n + 1
                        ready = tr.n >= CFG.PROJ_DIR_SCANS
                    end
                end
            end
            if pos and ready then
                alive[h] = true
                local seen = RT.proj_seen[h] or {}
                RT.proj_seen[h] = seen
                seen.start = seen.start or (proj_track[h] and proj_track[h].start) or pos
                local d = dist3(pos, me.origin)
                local names, owner, owner_info
                local oh = seen.owner_h
                if oh == nil then
                    local ow = projectile_owner(ent)
                    oh = ow and try(ow, "get_handle") or nil
                    seen.owner_h = oh
                end
                local pre = oh and enemies.by_handle[oh]
                for _, e in ipairs(entries) do
                    if not ((pre and not RT.is_hero(pre, e.a.hero)) or (not oh and not RT.hero_present(e.a.hero))) then
                        local range = e.s.range or cfg.tune[e.a.key].range
                        local coming = true
                        if e.s.approach then
                            coming = vel ~= nil and vel.x * vel.x + vel.y * vel.y >= CFG.APPROACH_MIN_SPEED ^ 2
                                and (vel.x * (me.origin.x - pos.x) + vel.y * (me.origin.y - pos.y)
                                + vel.z * (me.origin.z - pos.z)) > 0
                        end
                        local pass_t, arc_hit, cv
                        local item_ok = not e.s.item or RT.proj_item(ent, h) == e.s.item
                        if not item_ok then coming = false end
                        if coming and e.s.homing then
                            local eta, why, kind = RT.homing_eta(ent, pos, vel, seen)
                            coming = eta ~= nil and eta <= e.s.homing.arrive
                            if coming then pass_t = eta end
                            if not eta and why and seen.homing_logged ~= kind then
                                seen.homing_logged = kind
                            end
                        end
                        if e.s.arc and item_ok then
                            coming = false
                            local from, dir, el = pos, vel, 0
                            if e.s.arc.initial then
                                local p0, v0 = RT.field_vec(ent, "m_vInitialPosition"), RT.field_vec(ent, "m_vInitialVelocity")
                                local hv = v0 and sqrt(v0.x * v0.x + v0.y * v0.y) or 0
                                if p0 and hv > 1 then
                                    from, dir = p0, v0
                                    el = sqrt((pos.x - p0.x) ^ 2 + (pos.y - p0.y) ^ 2) / hv
                                end
                            end
                            local v2 = dir and (dir.x * dir.x + dir.y * dir.y + dir.z * dir.z) or 0
                            if v2 > 100 then
                                local hit, t = ballistic_impact({ speed = sqrt(v2), gravity = e.s.arc.gravity }, from, dir,
                                    e.a.los)
                                if t then t = max(0, t - el) end
                                local r = sig_range({ sig = e.s, ability = e.a })
                                local hd, _, hdz = 0, 0, 0
                                if hit then hd, _, hdz = ability_dist(e.a, hit) end
                                local seen_ok = true
                                if hit and e.s.arc.los_point then
                                    local tf = t + el
                                    local ix, iy, iz = dir.x, dir.y, dir.z - e.s.arc.gravity * tf
                                    local il = sqrt(ix * ix + iy * iy + iz * iz)
                                    local bk = il > 1 and e.s.arc.los_point / il or 0
                                    seen_ok = RT.point_los(Vector(hit.x - ix * bk, hit.y - iy * bk, hit.z - iz * bk))
                                    if not seen_ok and not seen.los_logged then
                                        seen.los_logged = true
                                    end
                                end
                                if hit and seen_ok and t <= CFG.TRAIL_ARM and (not r or hd <= r) and not (e.a.max_dz and math.abs(hdz) > e.a.max_dz) then
                                    coming, pass_t, arc_hit = true, max(0, t - CFG.BALLISTIC_LEAD), hit
                                end
                            end
                        end
                        if e.s.pass and item_ok then
                            coming = false
                            local flat = e.s.pass.flat
                            local vz = vel and (flat and 0 or vel.z) or 0
                            local v2 = vel and (vel.x * vel.x + vel.y * vel.y + vz * vz) or 0
                            if v2 > 1 then
                                local cx, cy, cz = me.origin.x - pos.x, me.origin.y - pos.y, flat and 0 or (me.origin.z + 40 - pos.z)
                                local ts = (cx * vel.x + cy * vel.y + cz * vz) / v2
                                local r = e.s.pass.radius + (e.s.pass.grow or 0)
                                    * (sqrt((pos.x - seen.start.x) ^ 2 + (pos.y - seen.start.y) ^ 2) + max(0, ts) * sqrt(v2))
                                local mx, my, mz = cx - vel.x * ts, cy - vel.y * ts, cz - vz * ts
                                local miss2 = mx * mx + my * my + mz * mz
                                local hz = flat and (pos.z + vel.z * max(0, ts) - me.origin.z)
                                local high_ok = not hz or ((not e.s.pass.above or hz <= e.s.pass.above)
                                    and (not e.s.pass.below or hz >= -e.s.pass.below))
                                if high_ok and miss2 <= r * r and (ts > 0 or cx * cx + cy * cy + cz * cz <= r * r) then
                                    local tc = max(0, ts - sqrt(r * r - miss2) / sqrt(v2))
                                    if tc <= e.s.pass.arrive then coming, pass_t = true, tc end
                                end
                            end
                        end
                        if e.s.ground_sim and e.a.ground_path then
                            coming = false
                            local hl = vel and sqrt(vel.x * vel.x + vel.y * vel.y) or 0
                            if hl > 50 and dist3(pos, me.origin) <= (CFG.GROUND_SIM_RANGE or 1200) then
                                local gp = e.a.ground_path
                                local left = (gp.travel or 787) + grow_rng(e.a)
                                    - sqrt((pos.x - seen.start.x) ^ 2 + (pos.y - seen.start.y) ^ 2)
                                local hit, _, th = RT.ground_path(pos, gp, vel.x / hl, vel.y / hl, left, vel.z or 0)
                                if hit and th and e.s.closing then
                                    local v = RT.toward_speed(vel.x, vel.y)
                                    if v > 0 then
                                        local sp = gp.speed or 1400
                                        th, cv = th * sp / (sp + v), v
                                    end
                                end
                                if hit and th and th <= e.s.ground_sim then coming, pass_t = true, th end
                            end
                        end
                        if coming and e.s.max_travel and vel and not arc_hit then
                            local hl = sqrt(vel.x * vel.x + vel.y * vel.y)
                            if hl > 1 then
                                local left = e.s.max_travel + grow_rng(e.a) - sqrt((pos.x - seen.start.x) ^ 2 + (pos.y - seen.start.y) ^ 2)
                                local along = ((me.origin.x - pos.x) * vel.x + (me.origin.y - pos.y) * vel.y) / hl
                                if along > left + (e.s.travel_slack or CFG.PROJ_TRAVEL_SLACK) then
                                    coming = false
                                end
                            end
                        end
                        local inside = (arc_hit or not range or d <= range) and coming
                        local st = seen[e.a]
                        if e.s.rearm and st and not inside and not st.out then
                            st.out = true
                        end
                        if inside and (st == nil or (e.s.rearm and st.out)) then
                            names = names or projectile_particles(ent)
                            if projectile_matches(e.s, names) then
                                seen[e.a] = { t = now, out = false }
                                if owner == nil then
                                    owner = projectile_owner(ent) or false
                                    owner_info = owner and enemy_info(try(owner, "get_handle")) or nil
                                end
                                if owner and not owner_info then
                                elseif owner_info and not RT.is_hero(owner_info, e.a.hero) then
                                else
                                    local caster = owner_info and owner or nearest_enemy_of(e.a.hero)
                                    if arc_hit then
                                        handle(detection(e, caster, { origin = arc_hit, fixed_origin = true, los_origin = arc_hit,
                                            raw_delay = pass_t, view_ent = h, view_hit_at = now + pass_t + CFG.BALLISTIC_LEAD }))
                                    else
                                        handle(detection(e, caster, { origin = pos, dir = vel, dir_from = pos, los_origin = pos,
                                            raw_delay = pass_t, proj_handle = h, view_ent = h, closing_v = cv,
                                            view_hit_at = pass_t and now + pass_t or nil }))
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
    end
    for h in pairs(RT.proj_seen) do if not alive[h] then RT.proj_seen[h] = nil end end
    for h in pairs(RT.proj_items) do if not alive[h] then RT.proj_items[h] = nil end end
    for h, tr in pairs(proj_track) do
        if not alive[h] and now - tr.t > 1.0 then proj_track[h] = nil end
    end
end

local function reset_runtime()
    RT.aimpts = {}
    pending, retry.btn, shown_threats = {}, nil, {}
    RT.shot_memory, state_seen, RT.dives, RT.tracks, RT.proj_seen, RT.positioned_wait = {}, {}, {}, {}, {}, {}
    RT.lands, RT.state_onset, RT.sweeps, RT.expires = {}, {}, {}, {}
    RT.lockout, RT.flights, RT.fuses, RT.sound_mark, RT.after_move = {}, {}, {}, {}, {}
    RT.my_ult_mods, me.ult_cast_t, me.ult_cd_prev, me.ult_busy_t = {}, nil, nil, nil
    RT.live_r, RT.live_d, RT.grow_cache, RT.grow_wait = {}, {}, {}, {}
    RT.proj_items, RT.view_watch = {}, {}
    RT.dodge_until, RT.dodge_check, RT.eff_cache, RT.warp = nil, nil, {}, nil
    RT.protect_t, RT.protect_cd, RT.protect_why = nil, nil, nil
end

function RT.positioned_step()
    for idx, w in pairs(RT.positioned_wait) do
        RT.cyl_timeout(w)
        if #w.entries == 0 then
            RT.positioned_wait[idx] = nil
        elseif now - w.t > CFG.POSITION_WAIT then
            RT.positioned_wait[idx] = nil
        end
    end
end

callback.on_frame:set(function()
    now = global_vars.curtime()
    frame = frame + 1

    local lp = entity_list.local_pawn()
    if not valid(lp) or try(lp, "is_alive") ~= true then
        if me.pawn then reset_runtime() end
        me.pawn, me.handle, me.origin = nil, nil, nil
        return
    end
    local h = try(lp, "get_handle")
    local hid = try(lp, "get_name")
    if hid and hid ~= me.hero_id then
        if me.hero_id then
            RT.my_ult_mods, me.ult_cast_t, me.ult_cd_prev, me.ult_busy_t = {}, nil, nil, nil
            me.ult_name = nil
        end
        me.hero_id = hid
    end
    me.pawn, me.handle, me.origin = lp, h, try(lp, "get_origin")
    if not me.origin then return end

    if enemies.scanned_at < 0 or frame % CFG.HERO_SCAN_FRAMES == 0 then RT.run("refresh_enemies", refresh_enemies) end
    RT.run("update_latency", update_latency)
    if frame == 1 or frame % CFG.MELEE_FRAMES == 0 then RT.run("update_melee_parry", update_melee_parry) end
    if now - RT.cfg_t >= CFG.UI_REFRESH or now < RT.cfg_t then
        RT.cfg_t = now
        RT.run("refresh_cfg", refresh_cfg)
    end
    RT.run("update_ult_busy", update_ult_busy)
    if RT.dodge_check then RT.run("dodge_verify", RT.dodge_verify) end
    if ui.mode_bind then
        local okp, pressed = pcall(ui.mode_bind.IsPressed, ui.mode_bind)
        if okp and pressed then RT.run("cycle_modes", RT.cycle_modes) end
    end
    RT.run("update_cd_icon", update_cd_icon)
    if frame % CFG.STATE_SCAN_FRAMES == 0 or now - RT.state_t >= CFG.SCAN_GAP or now < RT.state_t then
        RT.state_t = now
        RT.run("scan_states", scan_states)
        RT.run("scan_ability_casts", scan_ability_casts)
    end
    if frame % CFG.PROJ_SCAN_FRAMES == 0 or now - RT.proj_t >= CFG.SCAN_GAP or now < RT.proj_t then
        RT.proj_t = now
        RT.run("scan_projectiles", scan_projectiles)
    end
    if RT.after_move[1] then RT.run("scan_after_move", RT.scan_after_move) end
    if next(SENSOR.target_classes) then RT.run("track_targets", track_targets) end
    RT.run("positioned_wait", RT.positioned_step)
    if frame % 300 == 0 then
        for k, m in pairs(RT.shot_memory) do if now - m.t > CFG.SHOT_MEMORY then RT.shot_memory[k] = nil end end
        SENSOR.memo_self, SENSOR.memo_enemy = {}, {}
        SENSOR.target_mod_memo, SENSOR.ignored, SENSOR.by_particle = {}, {}, {}
    end
end)

callback.on_pre_createmove:set(function(cmd)
    local okc, ca = pcall(RT.field, cmd, "ang_camera_angles")
    if okc and ca then
        local oky, cy = pcall(RT.field, ca, "yaw")
        if oky and type(cy) == "number" then RT.cam_yaw = cy end
    end
    if not me.origin then return end
    local okp, cpos = pcall(RT.field, cmd, "vec_camera_position")
    if okp and cpos and type(cpos.z) == "number" then
        local dz, bk = cpos.z - me.origin.z, sqrt((cpos.x - me.origin.x) ^ 2 + (cpos.y - me.origin.y) ^ 2)
        if dz > 0 and dz < 250 and bk < 400 then RT.cam_h, RT.cam_back = dz, bk end
    end
    now = global_vars.curtime()
    if RT.run("retry_step", retry_step, cmd) then return end
    RT.run("dive_step", dive_step)
    RT.run("tracks", step_all, RT.tracks, track_check)
    RT.run("lands", step_all, RT.lands, land_check)
    RT.run("sweeps", step_all, RT.sweeps, sweep_check)
    RT.run("expires", step_all, RT.expires, expire_check)
    RT.run("zone_step", zone_step)
    RT.run("flight_step", RT.flight_step)
    RT.run("fuse_step", RT.fuse_step)
    if RT.view_watch[1] then RT.run("view_step", RT.view_step) end
    RT.run("protect_scan", RT.protect_scan)
    RT.run("process_due", process_due, cmd)
end)

callback.on_createmove:set(function(cmd)
    if RT.warp then RT.warp_step(cmd) end
end)

callback.on_draw:set(function()
    if not cfg.enable or not me.pawn then return end
    local t = global_vars.curtime()
    local ok, size = pcall(Render.ScreenSize)
    local sw, sh = 1920, 1080
    if ok and size then sw, sh = size.x, size.y end
    if cfg.show_threats and #shown_threats > 0 then draw_threats(t, sw, sh) end
    if cfg.show_cooldown then draw_cooldown(sw, sh) end
end)

callback.on_scripts_loaded:set(function()
    now, frame = 0, 0
    me.pawn, me.handle, me.origin, me.hero_id = nil, nil, nil, nil
    enemies.by_handle, enemies.present, enemies.scanned_at = {}, {}, -1
    ability_cd_until = {}
    arc_zones = {}
    melee_ready, parry_cd, ult_busy = true, CFG.PARRY_CD_DEFAULT, false
    reset_runtime()
    refresh_cfg()
end)

