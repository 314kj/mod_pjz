# Meme Squad Survivors (prototype)

Roblox wave-survival game in the Brotato style, built around original meme/content enemies.
Plan doc: https://claude.ai/artifact/CxJamauzVJAjTqCCygyMVa

## Play the prototype

1. `python build.py` (makes `MemeSquadSurvivors.rbxlx`)
2. Open `MemeSquadSurvivors.rbxlx` in Roblox Studio, press **Play** (F5).
3. Weapons fire on their own. Dodge, collect the gold orbs, buy in the shop between waves.

## What's in it

| File | What it does |
| --- | --- |
| `src/ReplicatedStorage/Config.luau` | All numbers: waves, enemies, weapons, shop prices |
| `src/ServerScriptService/GameServer.server.luau` | Arena, wave loop, enemy AI, auto weapons, XP/coins, shop server |
| `src/StarterPlayer/StarterPlayerScripts/ClientUI.client.luau` | HUD + shop UI |

Loop: Lobby 10s, then Wave N (20s + 5s per wave, max 60s), then Shop 20s. Boss "Ban Hammer" every 5th wave. Win at wave 20.
Enemies: Lag Spike, Clickbait, Toxic Chat, Ad Popup. Weapons: Mic Blaster (start), Confetti Cannon, Ring Light, Like Bomb, Hype Horn.

## Let Claude edit the game live (Studio MCP)

1. Update Roblox Studio to the latest version.
2. In Studio: **Assistant > ... > Manage MCP Servers > Enable Studio as MCP server**, then turn on **Claude Code** under Quick connect.
3. Or start Claude Code from this folder: `.mcp.json` here already points at `%LOCALAPPDATA%\Roblox\mcp.bat`.

Rojo users: `default.project.json` maps the same `src/` tree.
