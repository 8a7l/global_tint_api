-- SPDX-License-Identifier: GPL-3.0-only
-- Copyright (C) 2026 8a7l
-- mods/global_tint_api/init.lua
-- Це ядро. Воно нічого не знає про чат-команди.

global_tint = {}
local player_data = {} -- [player_name] = { user = {...}, effects = { [mod_name] = {...} } }
local hud_ids = {}

-- Внутрішня функція для перемальовування екрана
local function update_player_hud(player)
    local name = player:get_player_name()
    
    -- Прибираємо старий HUD
    if hud_ids[name] then
        player:hud_remove(hud_ids[name])
        hud_ids[name] = nil
    end

    local data = player_data[name]
    if not data then return end

    -- 1. Знаходимо найвищий пріоритет серед ефектів модів
    local best_effect = nil
    local best_priority = -1
    
    for mod_name, effect in pairs(data.effects) do
        if effect.priority > best_priority then
            best_priority = effect.priority
            best_effect = effect
        elseif effect.priority == best_priority then
            -- Якщо пріоритети рівні, перемагає той, що додано пізніше
            if effect.time > best_effect.time then
                best_effect = effect
            end
        end
    end

    -- 2. Вирішуємо, що малювати: ефект мода чи базовий фільтр гравця
    local active_color = nil
    local active_percent = 0

    if best_effect then
        active_color = best_effect.color
        active_percent = best_effect.percent
    elseif data.user then
        active_color = data.user.color
        active_percent = data.user.percent
    end

    -- 3. Малюємо HUD
    if active_color and active_percent > 0 then
        local alpha = math.floor((active_percent / 100) * 255)
        alpha = math.max(1, math.min(255, alpha))
        
        local tex = "global_tint_white.png^[colorize:" .. active_color .. "^[opacity:" .. alpha
        
        hud_ids[name] = player:hud_add({
            type = "image",
            text = tex,
            position = {x = 0.5, y = 0.5},
            alignment = {x = 0, y = 0},
            offset = {x = 0, y = 0},
            scale = {x = -100, y = -100},
            z_index = -400,
            hideable = false,
        })
    end
end

-- Ініціалізація даних для гравця
function global_tint.init_player(player)
    local name = player:get_player_name()
    if not player_data[name] then
        player_data[name] = { user = nil, effects = {} }
    end
end

-- API: Встановити базовий фільтр гравця (викликається з UI-моду)
function global_tint.set_user_tint(player, color_hex, percent)
    local name = player:get_player_name()
    global_tint.init_player(player)
    
    if color_hex == "" or percent <= 0 then
        player_data[name].user = nil
    else
        player_data[name].user = { color = color_hex, percent = percent }
    end
    update_player_hud(player)
end

-- API: Додати тимчасовий ефект від іншого моду
-- mod_name: унікальне ім'я (наприклад, "weather_mod:rain")
-- priority: число (чим більше, тим важливіше)
function global_tint.add_effect(player, mod_name, color_hex, percent, priority)
    local name = player:get_player_name()
    global_tint.init_player(player)
    
    player_data[name].effects[mod_name] = {
        color = color_hex,
        percent = percent,
        priority = priority or 50,
        time = core.get_us_time() -- для вирішення конфліктів при рівних пріоритетах
    }
    update_player_hud(player)
end

-- API: Прибрати ефект моду
function global_tint.remove_effect(player, mod_name)
    local name = player:get_player_name()
    if player_data[name] and player_data[name].effects[mod_name] then
        player_data[name].effects[mod_name] = nil
        update_player_hud(player)
    end
end

-- Очищення при виході гравця
function global_tint.on_leave(player)
    local name = player:get_player_name()
    player_data[name] = nil
    hud_ids[name] = nil
end