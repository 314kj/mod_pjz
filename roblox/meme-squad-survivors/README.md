# Hamster Havoc ✦ Spark Squad (working title)

Roblox wave-survival game (genre like Brotato, own design): you fight fat, derpy hamsters in outfits.
Look: neon idol-stage (deep purple, magenta/cyan glow, sparkles). Plan doc: https://claude.ai/artifact/CxJamauzVJAjTqCCygyMVa

## Play it

1. `python build.py` makes `HamsterHavoc.rbxlx`
2. Open it in Roblox Studio and press Play.
3. Lobby menu: Play (Solo / Friends / Public), Pets, Talent (account level), Maps, Market, Store.

## Systems

| Area | What's in it | Main file |
| --- | --- | --- |
| Stats | 14 stats, "Sanity" (สติ) replaces Luck and boosts rarity rolls | `Shared/Stats.luau`, `Shared/Rarity.luau` |
| Items | 630 items = 30 families x 21 prefixes, 4 tiers, drawbacks, 10 special effects | `Shared/Items.luau` |
| Weapons | 12 weapons x 4 tiers, fuse 2 same -> next tier, 6 traits with set bonuses | `Shared/Weapons.luau` |
| Enemies | 13 hamster types with outfits + skills that unlock and speed up by wave, elites, 4 bosses every 10 waves | `Shared/Enemies.luau`, `Modules/HamsterBuilder.luau` |
| Runs | waves, shop (lock / reroll / sell / fuse), level-up cards, revive, AFK auto-play from wave 30 (VIP: 20) | `Modules/RunManager.luau` |
| Modes | Solo XP x1, Friends x1.5, Public x2 (enemies tougher) | `Shared/Meta.luau`, `Modules/LobbyService.luau` |
| Account | no class pick: account level -> talent points, several profiles to try builds | `Modules/DataService.luau` |
| Pets | 32 tiers chick -> round dragon, each built from different parts, help in runs, feed to level, fuse 3 -> 1, gift, market | `Shared/Pets.luau`, `Shared/PetBuilder.luau`, `Modules/PetService.luau` |
| Maps | 10 themed boards, unlock with coins or Robux | `Modules/MapBuilder.luau` |
| Robux | rare item packs 5/10/20 (used at next run start), coins, Star egg (odds shown, PolicyService check), revive, map unlocks, VIP + profile slot passes | `Modules/Monetization.luau` |
| Launch reward | first 500 players (global DataStore counter, UpdateAsync): 100 Shiny eggs, 100,000 coins, 1 random unowned map (25,000 coins if they own all); "You are player #N" popup + map unbox. Studio uses a separate counter key | `Modules/Pioneer.luau` |
| UI | lobby screens, HUD, trait badges, item cards with per-family patterns | `StarterPlayerScripts/Client.client.luau`, `UI/Kit.luau` |

## Before publishing

- Create the developer products and game passes in Creator Dashboard, then put their ids in `Shared/Meta.luau` (`Meta.Products`). While an id is 0, Studio gives the item free for testing; live servers say "not on sale".
- Turn on Game Settings > Security > Enable Studio Access to API Services to test saving, gifts and the market.
- Saves have no session lock yet (fine for testing; add one before a big launch).
