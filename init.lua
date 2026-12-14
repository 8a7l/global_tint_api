-- SPDX-License-Identifier: GPL-3.0-only
-- Copyright (C) 2026 8a7l
-- mods/global_tint_api/init.lua
-- Ядро API. Нічого не знає про чат-команди.
-- Ефекти композитуються (Porter-Duff "over") за пріоритетом:
-- вищий priority = вищий шар = сильніший вплив. User tint — найнижчий шар (priority 0).

global_tint = {}
local player_data = {} -- [player_name] = { user = {...}, effects = { [mod_name] = {...} } }
local hud_ids = {}

-- Hex "#RRGGBB" → {r, g, b} у діапазоні 0..1
local function hex_to_rgb(hex)
    hex = hex:gsub("#", "")
    return {
        tonumber(hex:sub(1, 2), 16) / 255,
        tonumber(hex:sub(3, 4), 16) / 255,
        tonumber(hex:sub(5, 6), 16) / 255,
    }
end

-- {r, g, b} (0..1) → "#RRGGBB"
local function rgb_to_hex(rgb)
    return string.format("#%02X%02X%02X",
        math.floor(rgb[1] * 255 + 0.5),
        math.floor(rgb[2] * 255 + 0.5),
        math.floor(rgb[3] * 255 + 0.5))
end

-- Збирає всі активні шари (user + mods), повертає
-- {color = "#RRGGBB", percent = 0..100} або nil.
-- Порядок: низький пріоритет → високий (останній = найвищий шар).
-- Формула: Porter-Duff "over" (новий шар поверх накопиченого).
local function compose(data)
    local layers = {}

    if data.user then
        table.insert(layers, {
            color = data.user.color,
            alpha = data.user.percent / 100,
            priority = 0,    -- user tint — найнижчий шар
            time = 0,
        })
    end

    for _, effect in pairs(data.effects) do
        table.insert(layers, {
            color = effect.color,
            alpha = effect.percent / 100,
            priority = effect.priority,
            time = effect.time,
        })
    end

    if #layers == 0 then return nil end

    -- Сортування: менший priority → більший. При рівних — раніший → пізніший.
    table.sort(layers, function(a, b)
        if a.priority ~= b.priority then
            return a.priority < b.priority
        end
        return a.time < b.time
    end)

    -- Накопичення: спочатку 0 (порожньо), кожен шар кладемо ЗВЕРХУ
    local out = { 0, 0, 0 }
    local alpha = 0

    for _, layer in ipairs(layers) do
        local a = layer.alpha
        if a > 0 then
            local rgb = hex_to_rgb(layer.color)
            local new_alpha = a + alpha * (1 - a)
            for i = 1, 3 do
                out[i] = (rgb[i] * a + out[i] * alpha * (1 - a)) / new_alpha
            end
            alpha = new_alpha
        end
    end

    if alpha <= 0 then return nil end

    return {
        color = rgb_to_hex(out),
        percent = alpha * 100,
    }
end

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

    local result = compose(data)
    if not result then return end

    local alpha = math.floor((result.percent / 100) * 255 + 0.5)
    alpha = math.max(1, math.min(255, alpha))

    local tex = "global_tint_white.png^[colorize:" .. result.color
             .. "^[opacity:" .. alpha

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
-- priority: число (чим більше, тим вищий шар; user tint має priority 0)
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