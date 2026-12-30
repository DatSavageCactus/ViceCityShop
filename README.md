# ViceCityShop

> **You need [ViceCityHelmets](https://github.com/DatSavageCactus/ViceCityHelmets) 1.0.0 as well.** Install it first. Without it the counter opens, but the helmets say "Not installed".

**A helmet and GoPro counter at Two Wheel Fury for GTA VI on PC.** By DatSavageCactus.

This is version 1.0.3, for offline story mode.

## What it does

- **Two Wheel Fury sells helmets.** Walk up to the counter, hold LT at the clerk and press Y (right mouse button on a keyboard, then the key it shows). Point at a helmet to try it on, take it to keep it.
- **38 helmets,** 19 for Jason and 19 for Lucia, and a GoPro for the top or either side of your helmet if you have [ViceCityGoPros](https://github.com/DatSavageCactus/ViceCityGoPros).
- **What you take is yours.** It's in the wardrobe from then on, for each character on their own. Both start with a matte black sport helmet. Pick one you own at the counter to swap to it.
- **The shop looks the part,** with helmets and cameras on the counter, the shelf and the walls.

Everything is free for now.

**Also in the zip: HintsRight.** The game's own button hints sometimes jump from the bottom right to the bottom left, over the minimap, and stay there. We don't know what makes the game do that, and the shop doesn't seem to be the reason. `mods\HintsRight.asi` puts them back on the right within about a second. The shop works without it, so leave it out if you don't want it.

## Requirements

- GTA VI 1.0.2.1. Other versions aren't supported.
- **[ViceCityHelmets](https://github.com/DatSavageCactus/ViceCityHelmets) 1.0.0,** and everything it needs: VISE 1.0.1 with its `scripts\lib` files, and ViceHook. Its page has the links.
- Optional: [ViceCityGoPros](https://github.com/DatSavageCactus/ViceCityGoPros) 1.0.0, for the GoPro at the counter.

It has only been played on Linux with VODKA 0.9.2.

## Install

1. Close the game, back up your saves and install ViceCityHelmets.
2. Download the zip from [Releases](https://github.com/DatSavageCactus/ViceCityShop/releases) and extract it into the folder that holds `vodka.exe`, so its `scripts` and `mods` folders merge with yours.
3. Start the game. `vise.log` should say `Two Wheel Fury shop: 1.0.3 ready`.

## Removing it

Delete `scripts\TwoWheelFuryShop.luau` and `mods\HintsRight.asi`. ViceCityHelmets then lists every helmet in the wardrobe.

## Known issues, to be fixed later

- No "press Y" hint shows when you focus on the clerk with LT. Press Y anyway and the shop opens.

## If something is wrong

- **"Not installed" in the menu:** ViceCityHelmets, or ViceCityGoPros on the GoPros page, is missing or didn't start.
- **The counter doesn't answer:** it closes while you're wanted, in a vehicle, or if the clerk ran off. Look for `Two Wheel Fury shop` in `vise.log`.
- **The button hints still end up on the left:** `mods\HintsRight.log` says what it saw and did. Please send it along in an [issue](https://github.com/DatSavageCactus/ViceCityShop/issues).

## Credits and license

MIT License, see [LICENSE](LICENSE). Helmet names and hashes come from [Kerosene](https://github.com/ACDevkit/Kerosene) (MIT). It runs on [VISE](https://github.com/letilav0/VISE). Thank you.

This is a fan project. It isn't made or endorsed by Rockstar Games, Take-Two or GoPro.
