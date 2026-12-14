# Global Tint API

A lightweight, lag-free API for Minetest/Luanti that allows mods to apply screen tint effects (color overlays) using the HUD. 

It uses a **priority-based layer system** to prevent conflicts between different mods and the player's own preferences.

## Features
* **Zero server lag:** Uses HUD overlays instead of modifying node textures or using globalsteps.
* **Priority system:** Mods can set priorities (e.g., weather has higher priority than a biome effect). If two effects collide, the one with the higher priority wins.
* **Player fallback:** If no mod effects are active, the API automatically restores the player's personal tint (if they have one set via the UI mod).
* **Dark color optimized:** Designed to work with dark/saturated hex colors to act as cinematic filters without washing out the screen.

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
* `percent`: Transparency from 1 to 100.
* `priority`: An integer (default 50). Higher numbers override lower numbers.

**Remove an effect:**
```lua
global_tint.remove_effect(player, mod_name)
```

## License

- **Code:** GPL-3.0-only (Copyright (C) 2026 8a7l)
- **Textures/Graphics:** CC-BY-SA-4.0 (Copyright (C) 2026 8a7l)

You are free to use, modify, and distribute this mod under the terms of these licenses.