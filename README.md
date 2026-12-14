# Global Tint API

A lightweight, lag-free API for Minetest/Luanti that allows mods to apply screen tint effects (color overlays) using the HUD.

Effects are **composited** using alpha-blending (Porter-Duff "over") in priority order. Higher priority means a higher layer — stronger influence. The player's personal tint (if set via the UI mod) is the lowest layer (priority 0).

## Features
* **Zero server lag:** Uses HUD overlays instead of modifying node textures or using globalsteps.
* **Compositing:** Multiple effects stack naturally — a 30% rain over a 12% player tint produces ~38% mixed tint, not a hard override.
* **Priority ordering:** Mods set priorities; higher priority = drawn on top = stronger influence. Equal priorities are resolved by insertion time (later wins).
* **Player fallback:** When no mod effects are active, the player's personal tint is used as the sole layer.
* **Dark color optimized:** Designed to work with dark/saturated hex colors to act as cinematic filters without washing out the screen.

## Compositing model

Layers are sorted by `priority` (ascending) and composited using the standard "over" formula:

```
new_alpha = a + alpha * (1 - a)
new_color = (layer_color * a + acc_color * alpha * (1 - a)) / new_alpha
```

The resulting alpha is always < 100% (mathematically guaranteed for a, b ≤ 1). The player's own tint acts as `priority = 0`; any mod effect with `priority ≥ 0` is drawn on top of it.

## For Developers

To use this API in your mod, add `depends = global_tint_api` to your `mod.conf`.

### Functions

**Add or update an effect:**
```lua
global_tint.add_effect(player, mod_name, color_hex, percent, priority)
```
* `player`: The player object.
* `mod_name`: A unique string ID for your effect (e.g., `"weather_mod:rain"`).
* `color_hex`: The hex color string (e.g., `"#4040A0"`). Use dark colors!
* `percent`: Opacity from 1 to 100.
* `priority`: An integer (default 50). Higher = drawn on top. Use a negative value to place the effect below the player's own tint.

**Remove an effect:**
```lua
global_tint.remove_effect(player, mod_name)
```

### Example

```lua
-- When it starts raining
global_tint.add_effect(player, "weather_mod:rain", "#4040A0", 30, 50)

-- When the rain stops
global_tint.remove_effect(player, "weather_mod:rain")
```

## License

- **Code:** GPL-3.0-only (Copyright (C) 2026 8a7l)
- **Textures/Graphics:** CC-BY-SA-4.0 (Copyright (C) 2026 8a7l)

You are free to use, modify, and distribute this mod under the terms of these licenses.
