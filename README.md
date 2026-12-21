# Judo Hub

A Roblox script hub (Luau) with an aim lock, team detection, ESP, projectile dodge, movement and show tools. For use in your own game and with friends only.

## Quick start (one line)

1. Get an executor. This repo does not include one - download Solara yourself from its official site, https://getsolara.dev/
2. Join the game, open the executor, paste this and press Execute:

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/Ju12224/judo-hub/main/loader.lua"))()
```

3. The hub window opens. Categories are on the left, pages along the top. Press **Setup Assistant** (bottom left) for a guided setup, or use the search box at the top.

## What is in this repo

The hub is one script split into four files so it is easier to browse. `loader.lua` downloads all four, joins them and runs them:

- `judo-hub-1-core.lua`, `judo-hub-2-features.lua`, `judo-hub-3-aim-esp.lua`, `judo-hub-4-ui.lua` - the four parts, in load order

## Notes

- Settings are saved in the executor's workspace folder (`judo-hub-settings.json`, `judo-aimlock.json`).
- Settings > "Reload hub now" re-downloads the latest version.
- Only use it where you have permission (your own game, or with the owner's OK).
