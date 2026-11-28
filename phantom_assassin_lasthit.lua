local pa_lasthit = {}

-- Система партиклей для радиусов (из disruptor.lua)
local RadiusType = {DOTA=1,SOLID_GLOW=2,SOLID=3,DOTTED=4,FADE=5,DUST=6,FOG=7,PULSE=8,WAVES=9,LINK=10,INFINITY=11,ROUNDED=12,SLIDE=13}
local particle_names = {
    [RadiusType.DOTA]="materials/ui_mouseactions/range_display.vpcf",
    [RadiusType.SOLID_GLOW]="materials/radius_particle/glow_solid.vpcf",
    [RadiusType.SOLID]="materials/radius_particle/solid.vpcf",
    [RadiusType.DOTTED]="materials/radius_particle/dotted_finish.vpcf",
    [RadiusType.FADE]="materials/radius_particle/fade_finish.vpcf",
    [RadiusType.DUST]="materials/radius_particle/dust.vpcf",
    [RadiusType.FOG]="materials/radius_particle/fog.vpcf",
    [RadiusType.PULSE]="particles/new_particle_radius/new_particle_radius_1.vpcf",
    [RadiusType.WAVES]="particles/new_particle_radius/new_particle_radius_2.vpcf",
    [RadiusType.LINK]="particles/new_particle_radius/new_particle_radius_3.vpcf",
    [RadiusType.INFINITY]="particles/new_particle_radius/new_particle_radius_4.vpcf",
    [RadiusType.ROUNDED]="particles/new_particle_radius/new_particle_radius_5.vpcf",
    [RadiusType.SLIDE]="particles/new_particle_radius/new_particle_radius_6.vpcf"
}

-- Система отслеживания кастов (аналогично mkdodge.lua)
local castData = {} -- Таблица для хранения данных кастования
local lastCastEntity = nil -- Последний кастующий юнит
local ignoredCreeps = {} -- Таблица игнорируемых крипов после отмены каста

--#region UI
local tab = Menu.Create("Heroes", "Hero List", "Phantom Assassin", "PA Авто Ластхит")
local group = tab:Create("Основные")
local ui = {}
ui.enabled = group:Switch("Включить Авто Ластхит", true, "\u{1F5E1}")
ui.hotkey = group:Bind("Клавиша Ластхита", Enum.ButtonCode.KEY_NONE)

-- Настройки урона (упрощенные)
local damage_group = tab:Create("Настройки Урона")
ui.enable_cast_monitoring = damage_group:Switch("Включить Мониторинг Каста", true)
ui.enable_cast_monitoring:ToolTip("Отслеживать анимацию каста и автоматически отменять если цель будет убита")
ui.cast_start_threshold = damage_group:Slider("Начальный Порог HP (%)", 50, 200, 120)
ui.cast_start_threshold:ToolTip("Процент от урона кортика для проверки в начале каста")
ui.cast_end_threshold = damage_group:Slider("Конечный Порог HP (%)", 30, 150, 100)
ui.cast_end_threshold:ToolTip("Процент от урона кортика для проверки перед завершением каста")
ui.tick_threshold = damage_group:Slider("Порог Тиков для Отмены", 3, 20, 8)
ui.tick_threshold:ToolTip("Количество тиков до автоматической отмены каста")
ui.use_max_damage = damage_group:Switch("Использовать Макс Урон", true)
ui.use_max_damage:ToolTip("Использовать максимальный потенциальный урон")

-- Настройки дальности
local range_group = tab:Create("Настройки Дальности")
ui.min_range = range_group:Slider("Минимальная Дальность", 0, 500, 300)
ui.min_range:ToolTip("Не использовать кортик если крип ближе этого расстояния (0 = отключено)")
ui.max_range_override = range_group:Slider("Переопределить Макс Дальность", 0, 1200, 0)
ui.max_range_override:ToolTip("Переопределить дальность кортика (0 = использовать дальность способности)")

-- Настройки крипов
local creep_group = tab:Create("Настройки Крипов")
ui.target_enemy_creeps = creep_group:Switch("Атаковать Вражеских Крипов", true)
ui.target_enemy_creeps:ToolTip("Атаковать вражеских лейн крипов")
ui.target_neutral_creeps = creep_group:Switch("Атаковать Нейтральных Крипов", false)
ui.target_neutral_creeps:ToolTip("Атаковать нейтральных крипов")

-- Настройки приоритетов
local priority_group = tab:Create("Настройки Приоритетов")
ui.prioritize_flagbearer = priority_group:Switch("Приоритет Знаменосцев", true)
ui.prioritize_flagbearer:ToolTip("Знаменосцы имеют наивысший приоритет (дают больше золота)")
ui.prioritize_siege = priority_group:Switch("Приоритет Осадных Крипов", true)
ui.prioritize_siege:ToolTip("Осадные крипы (катапульты) имеют высокий приоритет")
ui.prioritize_ranged = priority_group:Switch("Приоритет Рейнж Крипов", true)
ui.prioritize_ranged:ToolTip("Рейнж крипы имеют приоритет выше мили крипов")
ui.flagbearer_priority = priority_group:Slider("Приоритет Знаменосцев", 1, 10, 10)
ui.flagbearer_priority:ToolTip("Значение приоритета для знаменосцев (выше = больше приоритета)")
ui.siege_priority = priority_group:Slider("Приоритет Осадных", 1, 10, 9)
ui.siege_priority:ToolTip("Значение приоритета для осадных крипов")
ui.ranged_priority = priority_group:Slider("Приоритет Рейнж", 1, 10, 8)
ui.ranged_priority:ToolTip("Значение приоритета для рейнж крипов")
ui.melee_priority = priority_group:Slider("Приоритет Мили", 1, 10, 5)
ui.melee_priority:ToolTip("Значение приоритета для мили крипов")
ui.neutral_priority = priority_group:Slider("Приоритет Нейтралов", 1, 10, 3)
ui.neutral_priority:ToolTip("Значение приоритета для нейтральных крипов")

-- Настройки отладки
local debug_group = tab:Create("Отладка")
ui.debug_mode = debug_group:Switch("Режим Отладки", false)
ui.debug_mode:ToolTip("Показывать отладочную информацию в консоли\nРАБОТАЕТ только при нажатой клавише ластхита")

-- Настройки визуализации
local visual_group = tab:Create("Настройки Визуализации")

-- Создаем массивы для типов радиусов (как в disruptor.lua)
local radiusTypes = {}
local radiusTypeKeys = {}

-- Заполняем ключи
for k, v in pairs(RadiusType) do
    radiusTypeKeys[#radiusTypeKeys + 1] = k
end

-- Сортируем ключи
table.sort(radiusTypeKeys)

-- Создаем читаемые названия (как в disruptor.lua с capitalize)
for i = 1, #radiusTypeKeys do
    local k = radiusTypeKeys[i]
    radiusTypes[#radiusTypes + 1] = string.capitalize((string.gsub(k, "_", " ")), true)
end

ui.particle_type = visual_group:Combo("Тип Партиклей", radiusTypes, 0)
ui.particle_type:ToolTip("Визуальный стиль для кругов дальности")
ui.range_color = visual_group:ColorPicker("Цвет Дальности", Color(0, 255, 0, 255))
ui.range_color:ToolTip("Цвет для кругов дальности кортика")
ui.draw_range = visual_group:Switch("Показать Дальность Кортика", false)
ui.draw_range:ToolTip("Показать дальность каста кортика")
ui.draw_targets = visual_group:Switch("Показать Валидные Цели", false)
ui.draw_targets:ToolTip("Подсвечивать валидные цели для ластхита\nЦвета: Красный=Знаменосцы, Золотой=Осадные, Зеленый=Рейнж, Синий=Мили, Оранжевый=Нейтралы\nБелое внешнее кольцо = Высокий приоритет (8+)")

-- ОТДЕЛЬНОЕ МЕНЮ ДЛЯ AUTO KRIT DAGGER
local krit_tab = Menu.Create("Heroes", "Hero List", "Phantom Assassin", "Auto Krit Dagger")
local krit_main_group = krit_tab:Create("Основные Настройки")
ui.mark_enabled = krit_main_group:Switch("Авто-каст при Mark of Death", true, "\u{1F527}")
ui.mark_enabled:ToolTip("Автоматически кидать кортик во врага с наименьшим HP при появлении Mark of Death")
ui.mark_min_mana = krit_main_group:Slider("Минимальная Мана (%)", 10, 90, 30)
ui.mark_min_mana:ToolTip("Минимальный процент маны для работы авто-каста")

local krit_target_group = krit_tab:Create("Настройки Целей")
ui.mark_only_heroes = krit_target_group:Switch("Только Герои", true)
ui.mark_only_heroes:ToolTip("Кидать кортик только в героев при Mark of Death")

local krit_debug_group = krit_tab:Create("Отладка")
ui.mark_debug = krit_debug_group:Switch("Отладка Mark of Death", false)
ui.mark_debug:ToolTip("Показывать отладочную информацию для авто-каста Mark of Death")

-- Переменные для партиклей
local range_particles = {}
local target_particles = {}
local last_particle_update = 0
local last_dagger_range = 0
local last_min_range = 0

-- Локальные переменные
local last_cast_time = 0
local CAST_DELAY = 0.1 -- Минимальная задержка между кастами

-- Переменные для анимированной UI панельки Mark of Death
local currentYOffset = 0
local targetYOffset = 0
local animationSpeed = 1
local colorAnimSpeed = 5
local colorAnimSpeed1 = 15
local rectCurrColor = Color(255, 0, 0, 0)
local letterCurrColor = Color(175, 175, 175, 0)
local currentRectX = nil
local currentRectW = nil
local interpSpeedX = 0.1
local initialized = false
local centerBg = nil
local abilityBevel = nil
local abilityButton = nil

-- Получение героя
local function GetMyHero()
    return Heroes.GetLocal()
end

-- Проверка что это Phantom Assassin
local function IsPhantomAssassin(hero)
    return hero and NPC.GetUnitName(hero) == "npc_dota_hero_phantom_assassin"
end

-- Получение способности Stifling Dagger
local function GetStiflingDagger(hero)
    return NPC.GetAbility(hero, "phantom_assassin_stifling_dagger")
end

-- Вспомогательные функции для анимированной UI панельки
local function Initialize()
    if initialized then
        return
    end
    centerBg = Panorama.GetPanelByName("center_bg")
    if not centerBg then
        return
    end
    -- Для кортика используем Ability0 (первая способность PA)
    local abilityPanel = Panorama.GetPanelByName("Ability0")
    if abilityPanel then
        abilityBevel = abilityPanel:FindChildTraverse("AbilityBevel")
        abilityButton = abilityPanel:FindChildTraverse("AbilityButton")
    end
    initialized = true
end

local function Approach(current, target, step)
    if (current < target) then
        return math.min(current + step, target)
    elseif (current > target) then
        return math.max(current - step, target)
    end
    return current
end

local function GetAbsolutePosition(panel)
    local x, y = 0, 0
    local cur = panel
    while cur do
        x = x + cur:GetXOffset()
        y = y + cur:GetYOffset()
        cur = cur:GetParent()
    end
    return x, y
end

local function GetAbsoluteBounds(panel)
    local x, y = GetAbsolutePosition(panel)
    local b = panel:GetBounds()
    local w = tonumber(b.w) or 0
    local h = tonumber(b.h) or 0
    return x, y, w, h
end

-- Определение типа крипа по имени
local function GetCreepType(creep)
    local unit_name = NPC.GetUnitName(creep) or ""
    unit_name = string.lower(unit_name)
    
    -- Проверяем на знаменосцев (наивысший приоритет)
    if string.find(unit_name, "flagbearer") then
        return "flagbearer"
    end
    
    -- Проверяем на осадные крипы (катапульты)
    if string.find(unit_name, "siege") or string.find(unit_name, "catapult") then
        return "siege"
    end
    
    -- Проверяем на рейнж крипы
    if string.find(unit_name, "ranged") then
        return "ranged"
    end
    
    -- Проверяем на мили крипы
    if string.find(unit_name, "melee") then
        return "melee"
    end
    
    -- Проверяем лейн крипы (если не попали в предыдущие категории)
    if NPC.IsLaneCreep(creep) then
        return "melee" -- По умолчанию считаем мили если не смогли определить
    end
    
    -- Все остальные считаем нейтралами
    return "neutral"
end

-- Получение приоритета крипа
local function GetCreepPriority(creep)
    local creep_type = GetCreepType(creep)
    
    if creep_type == "flagbearer" then
        return ui.prioritize_flagbearer:Get() and ui.flagbearer_priority:Get() or ui.melee_priority:Get()
    elseif creep_type == "siege" then
        return ui.prioritize_siege:Get() and ui.siege_priority:Get() or ui.melee_priority:Get()
    elseif creep_type == "ranged" then
        return ui.prioritize_ranged:Get() and ui.ranged_priority:Get() or ui.melee_priority:Get()
    elseif creep_type == "melee" then
        return ui.melee_priority:Get()
    elseif creep_type == "neutral" then
        return ui.neutral_priority:Get()
    end
    
    return 1 -- Дефолтный приоритет
end

-- Проверка наличия модификатора Mark of Death
local function HasMarkOfDeath(hero)
    return NPC.HasModifier(hero, "modifier_phantom_assassin_mark_of_death")
end

-- Получение всех вражеских целей в радиусе
local function GetEnemyTargets(hero, max_range)
    local hero_pos = Entity.GetAbsOrigin(hero)
    local all_entities = Entities.GetAll()
    local valid_enemies = {}
    
    for _, entity in pairs(all_entities) do
        if Entity.IsAlive(entity) and Entity.IsNPC(entity) then
            local npc = entity
            
            -- Проверяем что это враг
            if not Entity.IsSameTeam(hero, npc) then
                local is_hero = NPC.IsHero(npc)
                local is_valid_target = false
                
                -- Если настройка "только герои" включена, проверяем только героев
                if ui.mark_only_heroes:Get() then
                    if is_hero then
                        is_valid_target = true
                    end
                else
                    -- Принимаем героев, крипов и других юнитов
                    if is_hero or NPC.IsCreep(npc) or Entity.IsNPC(npc) then
                        is_valid_target = true
                    end
                end
                
                if is_valid_target then
                    local enemy_pos = Entity.GetAbsOrigin(npc)
                    local distance = (enemy_pos - hero_pos):Length2D()
                    
                    -- Проверяем дальность
                    if distance <= max_range then
                        table.insert(valid_enemies, npc)
                    end
                end
            end
        end
    end
    
    return valid_enemies
end

-- Поиск врага с наименьшим HP
local function FindLowestHPEnemy(hero, dagger_range)
    local enemies = GetEnemyTargets(hero, dagger_range)
    local lowest_enemy = nil
    local lowest_hp = math.huge
    
    local debug_active = ui.mark_debug:Get()
    
    if debug_active then
        print("=== MARK OF DEATH ПОИСК ЦЕЛЕЙ ===")
        print("Найдено врагов в радиусе: " .. #enemies)
    end
    
    for _, enemy in pairs(enemies) do
        local enemy_hp = Entity.GetHealth(enemy)
        local enemy_name = NPC.GetUnitName(enemy) or "неизвестный"
        local is_hero = NPC.IsHero(enemy)
        
        if debug_active then
            print("Враг: " .. enemy_name .. " | HP: " .. enemy_hp .. " | Герой: " .. tostring(is_hero))
        end
        
        if enemy_hp < lowest_hp then
            lowest_hp = enemy_hp
            lowest_enemy = enemy
            
            if debug_active then
                print("  -> НОВАЯ ЦЕЛЬ С НАИМЕНЬШИМ HP: " .. enemy_name .. " (" .. enemy_hp .. " HP)")
            end
        end
    end
    
    if debug_active then
        if lowest_enemy then
            local final_name = NPC.GetUnitName(lowest_enemy) or "неизвестный"
            print("ФИНАЛЬНАЯ ЦЕЛЬ: " .. final_name .. " с " .. lowest_hp .. " HP")
        else
            print("НЕ НАЙДЕНО ВАЛИДНЫХ ВРАГОВ")
        end
        print("================================")
    end
    
    return lowest_enemy
end

-- Расчет урона Stifling Dagger (упрощенный)
local function CalculateDaggerDamage(hero, dagger, target)
    local dagger_level = Ability.GetLevel(dagger)
    if dagger_level == 0 then return 0 end
    
    -- Базовый урон по уровням: 65/70/75/80
    local base_damage_table = {65, 70, 75, 80}
    local base_damage = base_damage_table[dagger_level]
    
    -- Урон от атаки по уровням: 30%/45%/60%/75%
    local attack_factor_table = {30, 45, 60, 75}
    local attack_factor = attack_factor_table[dagger_level]
    
    -- Получаем урон атаки героя
    local hero_damage
    if ui.use_max_damage:Get() then
        hero_damage = NPC.GetTrueMaximumDamage(hero)
    else
        hero_damage = NPC.GetTrueDamage(hero)
    end
    
    -- Общий урон = базовый урон + (урон атаки * коэффициент / 100)
    local total_damage = base_damage + (hero_damage * attack_factor / 100)
    
    -- Проверяем, является ли цель катапультой (осадный крип получает только 50% урона)
    if target then
        local target_type = GetCreepType(target)
        if target_type == "siege" then
            total_damage = total_damage * 0.5 -- 50% урона для катапульт
        end
    end
    
    return math.floor(total_damage)
end

-- Получение дальности Stifling Dagger
local function GetDaggerRange(dagger)
    local dagger_level = Ability.GetLevel(dagger)
    if dagger_level == 0 then return 0 end
    
    -- Дальность по уровням: 700/850/1000/1150
    local ranges = {700, 850, 1000, 1150}
    local base_range = ranges[dagger_level]
    
    -- Если установлен override, используем его
    local range_override = ui.max_range_override:Get()
    if range_override > 0 then
        return range_override
    end
    
    return base_range
end

-- Получение всех подходящих крипов
local function GetValidCreeps(hero)
    local all_entities = Entities.GetAll()
    local valid_creeps = {}
    
    for _, entity in pairs(all_entities) do
        if Entity.IsAlive(entity) and Entity.IsNPC(entity) then
            local npc = entity
            
            -- Проверяем что это крип
            if NPC.IsCreep(npc) then
                local is_enemy = not Entity.IsSameTeam(hero, npc)
                local is_lane_creep = NPC.IsLaneCreep(npc)
                local is_neutral = not is_lane_creep
                
                -- Проверяем настройки типов крипов
                local should_target = false
                if is_enemy and is_lane_creep and ui.target_enemy_creeps:Get() then
                    should_target = true
                elseif is_neutral and ui.target_neutral_creeps:Get() then
                    should_target = true
                end
                
                if should_target then
                    table.insert(valid_creeps, npc)
                end
            end
        end
    end
    
    return valid_creeps
end

-- Проверка можно ли добить крипа (упрощенная)
local function CanLastHitCreep(creep, hero, dagger)
    local creep_hp = Entity.GetHealth(creep)
    if creep_hp <= 0 then return false end
    
    -- Рассчитываем урон
    local dagger_damage = CalculateDaggerDamage(hero, dagger, creep)
    
    -- Используем начальный порог для проверки
    local threshold_percent = ui.cast_start_threshold:Get() / 100
    local effective_damage_threshold = dagger_damage * threshold_percent
    
    return creep_hp <= effective_damage_threshold, dagger_damage
end

-- Функция для добавления крипа в список игнорируемых
local function AddIgnoredCreep(creep)
    if creep and Entity.IsAlive(creep) then
        local creep_hp = Entity.GetHealth(creep)
        ignoredCreeps[creep] = {
            hp = creep_hp,
            time = GameRules.GetGameTime()
        }
        
        local debug_active = ui.debug_mode:Get() and ui.hotkey:IsDown()
        if debug_active then
            local creep_name = NPC.GetUnitName(creep) or "неизвестный"
            print("ДОБАВЛЯЮ В ИГНОР: " .. creep_name .. " с HP: " .. creep_hp)
        end
    end
end

-- Функция для проверки, игнорируется ли крип
local function IsCreepIgnored(creep)
    if not creep or not Entity.IsAlive(creep) then
        return false
    end
    
    local ignore_data = ignoredCreeps[creep]
    if not ignore_data then
        return false
    end
    
    local current_hp = Entity.GetHealth(creep)
    local stored_hp = ignore_data.hp
    
    -- Убираем из списка игнорируемых только если HP стало НИЖЕ сохраненного (учитываем регенерацию)
    if current_hp < stored_hp then
        ignoredCreeps[creep] = nil
        
        local debug_active = ui.debug_mode:Get() and ui.hotkey:IsDown()
        if debug_active then
            local creep_name = NPC.GetUnitName(creep) or "неизвестный"
            print("УБИРАЮ ИЗ ИГНОРА: " .. creep_name .. " (HP уменьшилось: " .. stored_hp .. " -> " .. current_hp .. ")")
        end
        
        return false
    end
    
    -- Также убираем из списка если прошло слишком много времени (10 секунд)
    local current_time = GameRules.GetGameTime()
    if current_time - ignore_data.time > 10 then
        ignoredCreeps[creep] = nil
        
        local debug_active = ui.debug_mode:Get() and ui.hotkey:IsDown()
        if debug_active then
            local creep_name = NPC.GetUnitName(creep) or "неизвестный"
            print("УБИРАЮ ИЗ ИГНОРА: " .. creep_name .. " (прошло слишком много времени)")
        end
        
        return false
    end
    
    return true
end

-- Функция для очистки мертвых крипов из списка игнорируемых
local function CleanupIgnoredCreeps()
    for creep, _ in pairs(ignoredCreeps) do
        if not creep or not Entity.IsAlive(creep) then
            ignoredCreeps[creep] = nil
        end
    end
end

-- Поиск лучшей цели для ластхита
local function FindBestLastHitTarget(hero, dagger, dagger_damage, dagger_range)
    local hero_pos = Entity.GetAbsOrigin(hero)
    local valid_creeps = GetValidCreeps(hero)
    local min_range = ui.min_range:Get()
    
    local best_creep = nil
    local best_priority = -1
    local best_distance = math.huge
    
    -- Debug только при нажатом hotkey
    local debug_active = ui.debug_mode:Get() and ui.hotkey:IsDown()
    
    if debug_active then
        print("=== PA ЛАСТХИТ ОТЛАДКА ===")
        print("Позиция героя: " .. tostring(hero_pos))
        print("Дальность кортика: " .. dagger_range)
        print("Мин дальность: " .. min_range)
        print("Найдено валидных крипов: " .. #valid_creeps)
        print("Учитывать 50% урона по катапультам: ДА")
    end
    
    for _, creep in pairs(valid_creeps) do
        local creep_pos = Entity.GetAbsOrigin(creep)
        local distance = (creep_pos - hero_pos):Length2D()
        local creep_hp = Entity.GetHealth(creep)
        local creep_type = GetCreepType(creep)
        local creep_priority = GetCreepPriority(creep)
        
        -- Проверяем, не игнорируется ли этот крип
        if IsCreepIgnored(creep) then
            if debug_active then
                local creep_name = NPC.GetUnitName(creep) or "неизвестный"
                print("ИГНОРИРУЮ КРИПА: " .. creep_name .. " (в списке игнорируемых)")
            end
            goto continue
        end
        
        -- Рассчитываем урон для конкретного крипа
        local can_kill, actual_dagger_damage = CanLastHitCreep(creep, hero, dagger)
        local threshold = math.floor(actual_dagger_damage * ui.cast_start_threshold:Get() / 100)
        
        if debug_active then
            local creep_name = NPC.GetUnitName(creep) or "неизвестный"
            local damage_note = ""
            if creep_type == "siege" then
                damage_note = " (50% урона)"
            end
            print("Крип: " .. creep_name .. " | Тип: " .. creep_type .. " | Приоритет: " .. creep_priority .. " | HP: " .. creep_hp .. " | Урон: " .. actual_dagger_damage .. damage_note .. " | Расстояние: " .. string.format("%.0f", distance) .. " | Можно убить: " .. tostring(can_kill) .. " (порог: " .. threshold .. ")")
        end
        
        -- Проверяем дальность: больше минимальной (если не 0), но меньше максимальной
        local min_range_check = (ui.min_range:Get() == 0) or (distance > min_range)
        if min_range_check and distance <= dagger_range then
            -- Проверяем можно ли добить
            if can_kill then
                -- Выбираем по приоритету, затем по расстоянию
                local should_select = false
                
                if creep_priority > best_priority then
                    -- Выше приоритет
                    should_select = true
                elseif creep_priority == best_priority and distance < best_distance then
                    -- Тот же приоритет, но ближе
                    should_select = true
                end
                
                if should_select then
                    best_priority = creep_priority
                    best_distance = distance
                    best_creep = creep
                    
                    if debug_active then
                        print("  -> НОВАЯ ЛУЧШАЯ ЦЕЛЬ: " .. (NPC.GetUnitName(creep) or "неизвестный") .. " (приоритет: " .. creep_priority .. ", расстояние: " .. string.format("%.0f", distance) .. ")")
                    end
                end
            end
        elseif debug_active then
            if not min_range_check and ui.min_range:Get() > 0 then
                print("  -> СЛИШКОМ БЛИЗКО (расстояние: " .. string.format("%.0f", distance) .. ", мин: " .. min_range .. ")")
            elseif distance > dagger_range then
                print("  -> СЛИШКОМ ДАЛЕКО (расстояние: " .. string.format("%.0f", distance) .. ")")
            end
        end
        
        ::continue::
    end
    
    if debug_active then
        if best_creep then
            local final_damage = CalculateDaggerDamage(hero, dagger, best_creep)
            print("ФИНАЛЬНАЯ ЦЕЛЬ: " .. (NPC.GetUnitName(best_creep) or "неизвестный") .. " (приоритет: " .. best_priority .. ", расстояние: " .. string.format("%.0f", best_distance) .. ", урон: " .. final_damage .. ")")
        else
            print("НЕ НАЙДЕНО ВАЛИДНЫХ ЦЕЛЕЙ")
        end
        print("========================")
    end
    
    return best_creep
end

-- Проверка глобальных настроек
local function CheckGlobalSettings()
    -- Проверяем основные настройки если они существуют
    if CreepsMain and not CreepsMain:Get() then
        return false
    end
    
    if LastHitHelper and not LastHitHelper:Get() then
        return false
    end
    
    if GlobalSettings and not GlobalSettings:Get() then
        return false
    end
    
    return true
end

-- Функция для проверки анимации каста Stifling Dagger
local function IsStiflingDaggerCast(unit, sequenceName, activity)
    if not unit or not IsPhantomAssassin(unit) then
        return false
    end
    
    -- Проверяем по имени последовательности
    if sequenceName and string.find(string.lower(sequenceName), "stiflingdagger") then
        return true
    end
    
    -- Проверяем по activity (1510 согласно примеру)
    if activity == 1510 then
        return true
    end
    
    return false
end

-- Функция для отмены каста через HoldPosition (модифицированная)
local function CancelCast(hero, target)
    local player = Players.GetLocal()
    if player and hero then
        Player.HoldPosition(player, hero, false, false, true)
        
        -- Добавляем цель в список игнорируемых
        if target then
            AddIgnoredCreep(target)
        end
        
        local debug_active = ui.debug_mode:Get() and ui.hotkey:IsDown()
        if debug_active then
            local target_name = target and NPC.GetUnitName(target) or "неизвестная"
            print("ОТМЕНЯЮ КАСТ КОРТИКА - цель больше недоступна: " .. target_name)
        end
    end
end

-- Проверка HP цели на разных стадиях каста
local function CheckTargetHP(target, hero, dagger, stage)
    if not target or not Entity.IsAlive(target) then
        return false
    end
    
    local target_hp = Entity.GetHealth(target)
    if target_hp <= 0 then
        return false
    end
    
    local dagger_damage = CalculateDaggerDamage(hero, dagger, target)
    local threshold_percent
    
    if stage == "start" then
        threshold_percent = ui.cast_start_threshold:Get() / 100
    else -- "end"
        threshold_percent = ui.cast_end_threshold:Get() / 100
    end
    
    local effective_threshold = dagger_damage * threshold_percent
    
    local debug_active = ui.debug_mode:Get() and ui.hotkey:IsDown()
    if debug_active then
        local target_name = NPC.GetUnitName(target) or "неизвестный"
        print("ПРОВЕРКА HP [" .. stage .. "]: " .. target_name .. " | HP: " .. target_hp .. " | Порог: " .. math.floor(effective_threshold) .. " | Урон: " .. dagger_damage)
    end
    
    return target_hp <= effective_threshold
end

-- Основная функция ластхита (модифицированная)
local function PerformLastHit()
    if not ui.enabled:Get() then return end
    
    local hero = GetMyHero()
    if not IsPhantomAssassin(hero) or not Entity.IsAlive(hero) then
        return
    end
    
    -- Debug только при нажатом hotkey
    local debug_active = ui.debug_mode:Get() and ui.hotkey:IsDown()
    
    -- Проверяем нажатие клавиши
    if not ui.hotkey:IsDown() then
        return
    end
    
    -- Проверяем глобальные настройки
    if not CheckGlobalSettings() then
        return
    end
    
    -- Получаем способность
    local dagger = GetStiflingDagger(hero)
    if not dagger then
        if debug_active then
            print("Кортик не найден!")
        end
        return
    end
    
    -- Проверяем готовность способности
    if not Ability.IsReady(dagger) then
        if debug_active then
            print("Кортик не готов!")
        end
        return
    end
    
    -- Проверяем ману
    local mana_cost = Ability.GetManaCost(dagger)
    local current_mana = NPC.GetMana(hero)
    if current_mana < mana_cost then
        if debug_active then
            print("Недостаточно маны! Нужно: " .. mana_cost .. ", есть: " .. current_mana)
        end
        return
    end
    
    -- Проверяем задержку между кастами
    local current_time = GameRules.GetGameTime()
    if current_time - last_cast_time < CAST_DELAY then
        return
    end
    
    -- Рассчитываем урон и дальность
    local dagger_range = GetDaggerRange(dagger)
    
    if dagger_range == 0 then
        if debug_active then
            print("Дальность кортика = 0 (способность не изучена)")
        end
        return
    end
    
    -- Ищем цель
    local target = FindBestLastHitTarget(hero, dagger, nil, dagger_range)
    
    if target then
        -- Проверяем начальный порог HP
        if ui.enable_cast_monitoring:Get() then
            if not CheckTargetHP(target, hero, dagger, "start") then
                if debug_active then
                    local target_name = NPC.GetUnitName(target) or "неизвестный"
                    print("ЦЕЛЬ " .. target_name .. " НЕ ПОДХОДИТ ПО НАЧАЛЬНОМУ ПОРОГУ HP")
                end
                return
            end
        end
        
        -- Кастуем dagger
        Ability.CastTarget(dagger, target)
        last_cast_time = current_time
        
        if debug_active then
            local target_name = NPC.GetUnitName(target) or "неизвестный"
            local final_damage = CalculateDaggerDamage(hero, dagger, target)
            print("КАСТУЮ КОРТИК на " .. target_name .. " на " .. final_damage .. " урона!")
        end
    end
end

-- Основная функция авто-каста при Mark of Death
local function PerformMarkOfDeathCast()
    if not ui.mark_enabled:Get() then return end
    
    local hero = GetMyHero()
    if not IsPhantomAssassin(hero) or not Entity.IsAlive(hero) then
        return
    end
    
    -- Проверяем наличие модификатора Mark of Death
    if not HasMarkOfDeath(hero) then
        return
    end
    
    local debug_active = ui.mark_debug:Get()
    
    if debug_active then
        print("=== MARK OF DEATH АКТИВЕН ===")
    end
    
    -- Получаем способность
    local dagger = GetStiflingDagger(hero)
    if not dagger then
        if debug_active then
            print("Кортик не найден!")
        end
        return
    end
    
    -- Проверяем готовность способности
    if not Ability.IsReady(dagger) then
        if debug_active then
            print("Кортик не готов!")
        end
        return
    end
    
    -- Проверяем ману
    local mana_cost = Ability.GetManaCost(dagger)
    local current_mana = NPC.GetMana(hero)
    local max_mana = NPC.GetMaxMana(hero)
    local mana_percent = (current_mana / max_mana) * 100
    local required_mana_percent = ui.mark_min_mana:Get()
    
    if mana_percent < required_mana_percent then
        if debug_active then
            print("Недостаточно маны! Нужно: " .. required_mana_percent .. "%, есть: " .. string.format("%.1f", mana_percent) .. "%")
        end
        return
    end
    
    if current_mana < mana_cost then
        if debug_active then
            print("Недостаточно маны для каста! Нужно: " .. mana_cost .. ", есть: " .. current_mana)
        end
        return
    end
    
    -- Проверяем задержку между кастами
    local current_time = GameRules.GetGameTime()
    if current_time - last_cast_time < CAST_DELAY then
        return
    end
    
    -- Получаем дальность кортика
    local dagger_range = GetDaggerRange(dagger)
    
    if dagger_range == 0 then
        if debug_active then
            print("Дальность кортика = 0 (способность не изучена)")
        end
        return
    end
    
    -- Ищем врага с наименьшим HP
    local target = FindLowestHPEnemy(hero, dagger_range)
    
    if target then
        -- Кастуем dagger
        Ability.CastTarget(dagger, target)
        last_cast_time = current_time
        
        if debug_active then
            local target_name = NPC.GetUnitName(target) or "неизвестный"
            local target_hp = Entity.GetHealth(target)
            print("КАСТУЮ КОРТИК ПО MARK OF DEATH на " .. target_name .. " с " .. target_hp .. " HP!")
        end
    else
        if debug_active then
            print("Нет валидных целей в радиусе!")
        end
    end
end

-- Очистка всех партиклей
local function ClearAllParticles()
    -- Очистка партиклей радиусов
    for _, particle in pairs(range_particles) do
        if particle then
            Particle.Destroy(particle)
        end
    end
    range_particles = {}
    
    -- Очистка партиклей целей
    for _, particle in pairs(target_particles) do
        if particle then
            Particle.Destroy(particle)
        end
    end
    target_particles = {}
end

-- Создание партикля радиуса
local function CreateRangeParticle(position, radius, color, key)
    local selIdx = ui.particle_type:Get() + 1
    local selectedKey = radiusTypeKeys[selIdx]
    local radiusType = RadiusType[selectedKey]
    local particleName = particle_names[radiusType]
    
    -- Debug только при нажатом hotkey
    local debug_active = ui.debug_mode:Get() and ui.hotkey:IsDown()
    
    if debug_active then
        print("Создаю партикль радиуса: " .. key .. " | Тип: " .. selectedKey .. " | Файл: " .. particleName)
        print("Позиция: " .. tostring(position) .. " | Радиус: " .. radius .. " | Цвет: " .. tostring(color))
    end
    
    local particle = Particle.Create(particleName, Enum.ParticleAttachment.PATTACH_WORLDORIGIN, nil)
    if particle then
        Particle.SetControlPoint(particle, 0, position)
        Particle.SetControlPoint(particle, 1, Vector(color.r, color.g, color.b))
        Particle.SetControlPoint(particle, 2, Vector(radius, color.a, 0))
        Particle.SetControlPoint(particle, 3, Vector(1, 0, 0))
        
        if debug_active then
            print("Партикль радиуса успешно создан: " .. key)
        end
    else
        if debug_active then
            print("ОШИБКА создания партикля радиуса: " .. key)
        end
    end
    
    return particle
end

-- Создание партикля для цели
local function CreateTargetParticle(position, radius, color, key)
    local particleName = particle_names[RadiusType.SOLID_GLOW] -- Используем SOLID_GLOW для целей
    
    -- Debug только при нажатом hotkey
    local debug_active = ui.debug_mode:Get() and ui.hotkey:IsDown()
    
    if debug_active then
        print("Создаю партикль цели: " .. key .. " | Файл: " .. particleName)
    end
    
    local particle = Particle.Create(particleName, Enum.ParticleAttachment.PATTACH_WORLDORIGIN, nil)
    if particle then
        Particle.SetControlPoint(particle, 0, position)
        Particle.SetControlPoint(particle, 1, Vector(color.r, color.g, color.b))
        Particle.SetControlPoint(particle, 2, Vector(radius, color.a, 0))
        Particle.SetControlPoint(particle, 3, Vector(1, 0, 0))
        
        if debug_active then
            print("Партикль цели успешно создан: " .. key)
        end
    else
        if debug_active then
            print("ОШИБКА создания партикля цели: " .. key)
        end
    end
    
    return particle
end

-- Отрисовка отладочной информации и анимированной панельки
local function DrawDebugInfo()
    if not ui.enabled:Get() then 
        ClearAllParticles()
        return 
    end
    
    -- Получаем героя в начале функции
    local hero = GetMyHero()
    if not IsPhantomAssassin(hero) or not Entity.IsAlive(hero) then
        ClearAllParticles()
        return
    end
    
    -- Визуализация работает только при зажатом бинде
    local show_visuals = ui.hotkey:IsDown()
    if show_visuals then
        local dagger = GetStiflingDagger(hero)
        if dagger then 
            local hero_pos = Entity.GetAbsOrigin(hero)
            local dagger_range = GetDaggerRange(dagger)
            local min_range = ui.min_range:Get()
            local current_time = GameRules.GetGameTime()
            
            -- Обновляем партикли радиусов только при изменении настроек или значений
            local range_settings_changed = (dagger_range ~= last_dagger_range) or (min_range ~= last_min_range)
            
            if ui.draw_range:Get() then
                if range_settings_changed or not range_particles["max_range"] then
                    -- Очищаем старые партикли радиусов
                    for key, particle in pairs(range_particles) do
                        if particle then
                            Particle.Destroy(particle)
                        end
                    end
                    range_particles = {}
                    
                    local range_color = ui.range_color:Get()
                    
                    -- Создаем новые партикли радиусов
                    local max_range_particle = CreateRangeParticle(hero_pos, dagger_range, range_color, "max_range")
                    if max_range_particle then
                        range_particles["max_range"] = max_range_particle
                    end
                    
                    -- Создаем партикль минимальной дальности только если она > 0
                    if min_range > 0 then
                        local min_range_color = Color(255, 100, 100, range_color.a)
                        local min_range_particle = CreateRangeParticle(hero_pos, min_range, min_range_color, "min_range")
                        if min_range_particle then
                            range_particles["min_range"] = min_range_particle
                        end
                    end
                    
                    last_dagger_range = dagger_range
                    last_min_range = min_range
                else
                    -- Обновляем позицию существующих партиклей радиусов
                    for key, particle in pairs(range_particles) do
                        if particle then
                            Particle.SetControlPoint(particle, 0, hero_pos)
                        end
                    end
                end
            else
                -- Очищаем партикли радиусов если отключена настройка
                for key, particle in pairs(range_particles) do
                    if particle then
                        Particle.Destroy(particle)
                    end
                end
                range_particles = {}
            end
            
            -- Обновляем партикли целей каждые 0.1 секунды
            if ui.draw_targets:Get() and (current_time - last_particle_update) > 0.1 then
                -- Очищаем старые партикли целей
                for key, particle in pairs(target_particles) do
                    if particle then
                        Particle.Destroy(particle)
                    end
                end
                target_particles = {}
                
                local valid_creeps = GetValidCreeps(hero)
                
                for i, creep in pairs(valid_creeps) do
                    local creep_pos = Entity.GetAbsOrigin(creep)
                    local distance = (creep_pos - hero_pos):Length2D()
                    
                    local min_range_check = (min_range == 0) or (distance > min_range)
                    if min_range_check and distance <= dagger_range then
                        local creep_type = GetCreepType(creep)
                        local creep_priority = GetCreepPriority(creep)
                        
                        local can_kill = CanLastHitCreep(creep, hero, dagger)
                        
                        if can_kill then
                            -- Цвет зависит от типа крипа
                            local circle_color
                            if creep_type == "flagbearer" then
                                circle_color = Color(255, 0, 0, 255) -- Красный для знаменосцев
                            elseif creep_type == "siege" then
                                circle_color = Color(255, 215, 0, 255) -- Золотой для осадных
                            elseif creep_type == "ranged" then
                                circle_color = Color(0, 255, 0, 255) -- Зеленый для рейнж
                            elseif creep_type == "melee" then
                                circle_color = Color(0, 200, 255, 255) -- Синий для мили
                            else -- neutral
                                circle_color = Color(255, 165, 0, 255) -- Оранжевый для нейтралов
                            end
                            
                            -- Основной круг для цели
                            local target_key = "target_" .. tostring(i)
                            local target_particle = CreateTargetParticle(creep_pos, 50, circle_color, target_key)
                            if target_particle then
                                target_particles[target_key] = target_particle
                            end
                            
                            -- Дополнительный круг для высокого приоритета
                            if creep_priority >= 8 then
                                local priority_key = "priority_" .. tostring(i)
                                local priority_particle = CreateTargetParticle(creep_pos, 70, Color(255, 255, 255, 150), priority_key)
                                if priority_particle then
                                    target_particles[priority_key] = priority_particle
                                end
                            end
                        else
                            -- Желтый круг для целей в радиусе но которых нельзя добить
                            local invalid_key = "invalid_" .. tostring(i)
                            local invalid_particle = CreateTargetParticle(creep_pos, 50, Color(255, 255, 0, 100), invalid_key)
                            if invalid_particle then
                                target_particles[invalid_key] = invalid_particle
                            end
                        end
                    end
                end
                
                last_particle_update = current_time
            end
        else
            ClearAllParticles()
        end
    else
        ClearAllParticles()
    end
    
    -- АНИМИРОВАННАЯ ПАНЕЛЬКА ДЛЯ MARK OF DEATH (всегда работает)
    local selectedUnits = Player.GetSelectedUnits(Players.GetLocal())
    if not selectedUnits then return end

    local isSelectedMain = false
    for _, u in ipairs(selectedUnits) do
        if u == hero then
            isSelectedMain = true
            break
        end
    end
    if not isSelectedMain then return end

    if not initialized then
        Initialize()
    end
    if not (initialized and centerBg and abilityBevel and abilityButton) then
        return
    end

    local isEnabled = ui.mark_enabled:Get()
    
    local x_cb, y_cb, w_cb, h_cb = GetAbsoluteBounds(centerBg)
    local x_bevel, y_bevel, w_bevel, h_bevel = GetAbsoluteBounds(abilityBevel)
    local x_btn, y_btn, w_btn, h_btn = GetAbsoluteBounds(abilityButton)

    if (currentRectX == nil) then
        currentRectX = x_bevel
    end
    if (currentRectW == nil) then
        currentRectW = w_bevel
    end

    local halfRectH = 5
    local actualYBot = y_cb
    local actualYTop = actualYBot - 3

    local blackRectX = currentRectX
    local blackRectY = actualYTop + currentYOffset
    local blackRectW = currentRectW
    local blackRectH = actualYBot - blackRectY

    local isTextVisible = Input.IsCursorInRect(blackRectX, blackRectY, blackRectW, blackRectH)
    local targetRectAlpha = 135

    -- Проверяем, полностью ли растянута панель
    local eps = 0.1
    local isFullyExpanded = (math.abs(currentRectX - x_btn) < eps) and (math.abs(currentRectW - w_btn) < eps)
    
    -- Текст появляется только если панель полностью растянута
    local targetLetterAlpha = (isTextVisible and isFullyExpanded) and 255 or 0

    rectCurrColor.a = Approach(rectCurrColor.a, targetRectAlpha, colorAnimSpeed)
    letterCurrColor.a = Approach(letterCurrColor.a, targetLetterAlpha, colorAnimSpeed1)

    if rectCurrColor.a == 0 then
        return
    end

    local desiredRectRGB = isEnabled and {r=0,g=255,b=0} or {r=255,g=0,b=0}
    rectCurrColor.r = Approach(rectCurrColor.r, desiredRectRGB.r, colorAnimSpeed)
    rectCurrColor.g = Approach(rectCurrColor.g, desiredRectRGB.g, colorAnimSpeed)
    rectCurrColor.b = Approach(rectCurrColor.b, desiredRectRGB.b, colorAnimSpeed)

    local colorRectX = currentRectX
    local colorRectY = (actualYTop - halfRectH) + currentYOffset
    local colorRectW = currentRectW
    local colorRectH = halfRectH

    -- Логика раскрытия всегда работает при enabled
    local isHoverAnyRect = false
    if (Input.IsCursorInRect(blackRectX, blackRectY, blackRectW, blackRectH) or 
        Input.IsCursorInRect(colorRectX, colorRectY, colorRectW, colorRectH)) then
        isHoverAnyRect = true
    end

    local vertDone = math.abs(currentYOffset - 0) < eps

    if (isHoverAnyRect and isFullyExpanded) then
        targetYOffset = -20
    else
        targetYOffset = 0
    end

    local targetRectX, targetRectW
    if isHoverAnyRect then
        targetRectX = x_btn
        targetRectW = w_btn
    elseif (not isHoverAnyRect and not vertDone) then
        targetRectX = x_btn
        targetRectW = w_btn
    else
        targetRectX = x_bevel
        targetRectW = w_bevel
    end

    currentRectX = currentRectX + ((targetRectX - currentRectX) * interpSpeedX)
    currentRectW = currentRectW + ((targetRectW - currentRectW) * interpSpeedX)

    if (currentYOffset > targetYOffset) then
        currentYOffset = math.max(currentYOffset - animationSpeed, targetYOffset)
    elseif (currentYOffset < targetYOffset) then
        currentYOffset = math.min(currentYOffset + animationSpeed, targetYOffset)
    end

    local lineColor = Color(0, 0, 0, math.min(125, math.floor(rectCurrColor.a)))
    local lineStart = Vec2(currentRectX, actualYTop + currentYOffset)
    local lineEnd = Vec2(currentRectX + currentRectW, actualYBot)
    Render.FilledRect(lineStart, lineEnd, lineColor, 0, Enum.DrawFlags.None)

    local fullX = currentRectX
    local fullY = (actualYTop - halfRectH) + currentYOffset
    local fullW = currentRectW
    local fullH = halfRectH

    Render.FilledRect(Vec2(fullX, fullY), Vec2(fullX + fullW, fullY + fullH), rectCurrColor, 3, Enum.DrawFlags.RoundCornersTop)
    Render.Shadow(Vec2(fullX + 1, fullY + 1), Vec2(fullX + fullW - 3, fullY + fullH), rectCurrColor, 20)
    
    -- Показываем текст всегда, но с анимированной альфой
    if letterCurrColor.a > 0 then
        local topY = actualYTop + currentYOffset
        local bottomY = actualYBot
        local midY = (topY + bottomY) * 0.5

        local statusText = isEnabled and "ON" or "OFF"
        local size = Render.TextSize(1, 20, statusText)
        local textX = (currentRectX + (currentRectW * 0.5)) - (size.x * 0.5)
        local textY = midY - (size.y * 0.5)

        Render.Text(1, 20, statusText, Vec2(textX, textY), letterCurrColor)
    end

    -- Обработка клика на черный прямоугольник для переключения Mark of Death
    if Input.IsCursorInRect(blackRectX, blackRectY, blackRectW, blackRectH) and Input.IsKeyDownOnce(Enum.ButtonCode.KEY_MOUSE1) then
        ui.mark_enabled:Set(not isEnabled)
    end
end

-- Обновление (модифицированное для добавления мониторинга кастов)
function pa_lasthit.OnUpdate()
    -- Очищаем мертвых крипов из списка игнорируемых
    CleanupIgnoredCreeps()
    
    PerformLastHit()
    PerformMarkOfDeathCast()
    
    -- Мониторинг активных кастов (аналогично mkdodge.lua)
    if ui.enable_cast_monitoring:Get() then
        local hero = GetMyHero()
        if hero and IsPhantomAssassin(hero) and Entity.IsAlive(hero) then
            local dagger = GetStiflingDagger(hero)
            
            if dagger and Ability.IsInAbilityPhase(dagger) then
                if not castData[hero] then
                    castData[hero] = { tickCount = 0, target = nil, shouldCancel = false }
                end
                
                castData[hero].tickCount = castData[hero].tickCount + 1
                
                local debug_active = ui.debug_mode:Get() and ui.hotkey:IsDown()
                if debug_active then
                    print("Dagger casting tick: " .. castData[hero].tickCount)
                end
                
                -- Проверяем цель на разных стадиях каста
                if castData[hero].target then
                    local target = castData[hero].target
                    
                    -- Проверяем что цель еще жива
                    if not Entity.IsAlive(target) then
                        if debug_active then
                            print("ЦЕЛЬ МЕРТВА - отменяем каст")
                        end
                        CancelCast(hero, target)
                        castData[hero] = nil
                        return
                    end
                    
                    -- Проверяем финальный порог HP перед завершением каста
                    if castData[hero].tickCount >= ui.tick_threshold:Get() then
                        if not CheckTargetHP(target, hero, dagger, "end") then
                            if debug_active then
                                local target_name = NPC.GetUnitName(target) or "неизвестный"
                                print("ЦЕЛЬ " .. target_name .. " НЕ ПОДХОДИТ ПО ФИНАЛЬНОМУ ПОРОГУ HP - отменяем каст")
                            end
                            CancelCast(hero, target)
                            castData[hero] = nil
                            return
                        end
                    end
                end
            else
                -- Способность больше не в фазе каста
                castData[hero] = nil
            end
        end
    end
end

-- Отрисовка
function pa_lasthit.OnDraw()
    DrawDebugInfo()
end

-- Очистка при завершении
function pa_lasthit.OnGameEnd()
    ClearAllParticles()
    -- Очищаем все данные при завершении игры
    castData = {}
    ignoredCreeps = {}
end

-- Callbacks для UI
ui.enabled:SetCallback(function(enabled)
    if not enabled then
        ClearAllParticles()
        -- Очищаем данные кастов при отключении
        castData = {}
        -- Очищаем список игнорируемых крипов при отключении
        ignoredCreeps = {}
    end
end)

ui.draw_range:SetCallback(function(enabled)
    if not enabled then
        -- Очищаем только партикли радиусов
        for _, particle in pairs(range_particles) do
            if particle then
                Particle.Destroy(particle)
            end
        end
        range_particles = {}
    end
end)

ui.draw_targets:SetCallback(function(enabled)
    if not enabled then
        -- Очищаем только партикли целей
        for _, particle in pairs(target_particles) do
            if particle then
                Particle.Destroy(particle)
            end
        end
        target_particles = {}
    end
end)

-- Callback для смены типа партикля
ui.particle_type:SetCallback(function()
    -- Пересоздаем все партикли радиусов при смене типа
    for _, particle in pairs(range_particles) do
        if particle then
            Particle.Destroy(particle)
        end
    end
    range_particles = {}
    last_dagger_range = -1 -- Принудительно обновляем
end)

-- Callback для смены цвета
ui.range_color:SetCallback(function()
    -- Пересоздаем партикли радиусов при смене цвета
    for _, particle in pairs(range_particles) do
        if particle then
            Particle.Destroy(particle)
        end
    end
    range_particles = {}
    last_dagger_range = -1 -- Принудительно обновляем
end)

-- Callbacks для Mark of Death настроек
ui.mark_enabled:SetCallback(function(enabled)
    if not enabled then
        print("Mark of Death авто-каст отключен")
    else
        print("Mark of Death авто-каст включен")
    end
end)

-- Callbacks для мониторинга кастов
ui.enable_cast_monitoring:SetCallback(function(enabled)
    if not enabled then
        -- Очищаем данные кастов при отключении мониторинга
        castData = {}
        -- Очищаем список игнорируемых крипов при отключении мониторинга
        ignoredCreeps = {}
        print("Мониторинг каста кортика отключен")
    else
        print("Мониторинг каста кортика включен")
    end
end)

-- Поиск основных настроек (если они существуют)
local CreepsMain = Menu.Find("Heroes", "Hero List", "Settings", "Creeps", "Main")
local LastHitHelper = Menu.Find("Heroes", "Hero List", "Settings", "Last Hit Helper", "Enabled") 
local GlobalSettings = Menu.Find("Heroes", "Hero List", "Settings", "Global Settings", "Enabled")
--#endregion UI

-- Обработчик анимации юнитов (аналогично mkdodge.lua)
function pa_lasthit.OnUnitAnimation(animation)
    if not ui.enable_cast_monitoring:Get() then
        return
    end
    
    local unit = animation.unit
    if not unit then return end
    
    local hero = GetMyHero()
    if not hero or unit ~= hero then return end
    
    local sequenceName = animation.sequenceName
    local activity = animation.activity
    
    local debug_active = ui.debug_mode:Get() and ui.hotkey:IsDown()
    
    -- Проверяем что это каст Stifling Dagger
    if IsStiflingDaggerCast(unit, sequenceName, activity) then
        if debug_active then
            print("=== ОБНАРУЖЕН КАСТ STIFLING DAGGER ===")
            print("Sequence: " .. tostring(sequenceName))
            print("Activity: " .. tostring(activity))
            print("Castpoint: " .. tostring(animation.castpoint))
        end
        
        -- Инициализируем данные каста
        if not castData[unit] then
            castData[unit] = {
                tickCount = 0,
                target = nil,
                startTime = GameRules.GetGameTime(),
                shouldCancel = false
            }
            
            -- Пытаемся найти цель каста (последняя выбранная цель)
            local dagger = GetStiflingDagger(hero)
            if dagger then
                local dagger_range = GetDaggerRange(dagger)
                local potential_target = FindBestLastHitTarget(hero, dagger, nil, dagger_range)
                if potential_target then
                    castData[unit].target = potential_target
                    
                    if debug_active then
                        local target_name = NPC.GetUnitName(potential_target) or "неизвестный"
                        print("ЦЕЛЬ КАСТА: " .. target_name)
                    end
                end
            end
        end
        
        lastCastEntity = unit
    end
end

return pa_lasthit 