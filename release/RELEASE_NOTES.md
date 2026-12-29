## GTA VI Nearby Secrets 1.1.0

**You pass something worth a look, and your phone buzzes.** A contact called Lookout texts you when a collectible, hidden loot, a gang hideout or a drug lab is close by. This version adds support for VODKA Continued, tells you how far each place is, and keeps the tips coming when the phone isn't available.

**Supported launchers**
- **VODKA** 0.8 or newer
- **[VODKA Continued](https://codefloe.com/ClemEsBot1/vodka-continued)** 1.1.2 or newer (new)

**Also needed:** GTA VI build **1.0.2.1** and **[VISE](https://github.com/letilav0/VISE/releases/latest) 0.9.1 or newer**.

### What's new since 1.0.0
- **VODKA Continued.** The mod could take the game for a different build and turn itself off, with `not build 1.0.2.1` in the log. The cause was a hook of the experimental native renderer, and the mod now accepts it.
- **Distance.** Every place in a text says how far it is in a straight line, as of when you take the phone out. Meters or feet, as set in the game.
- **Tips without the phone.** If the mod can't get into the phone, Lookout writes on the screen. Briefly hold R3 and D-pad left to circle his last place. Before, the whole mod went silent.
- **A second chance at startup.** If the game is busy when the mod connects to the phone, it tries again for a minute.
- **A clearer log.** `vise.log` says exactly why the phone can't be reached.

**About the native renderer:** VODKA Continued doesn't officially support mods with it yet, so the normal renderer is the one to use. With native there may be no texts about cars for Randy.

### Install or update
1. Install/update VISE (in the launcher: **Mods → VISE**).
2. Close the game and extract `nearby-secrets-v1.1.0.zip` into the launcher's folder, next to `vodka.exe` or `vodka-continued.exe`. When updating, replace the old files. Your settings, finds and circles stay.
3. Start the game and look for `nearby secrets: 1.1.0: ready` in `vise.log`.

Full guide: [README](https://github.com/utachiwana/gta6-nearby-secrets#readme) ([по-русски](https://github.com/utachiwana/gta6-nearby-secrets/blob/main/README.ru.md)). Problems: open an issue, name your launcher and attach the `nearby secrets` lines of `vise.log`.

SHA-256 of the ZIP is in `SHA256SUMS.txt`.

More mods by the author: [Load Where Saved](https://github.com/utachiwana/gta6-load-where-saved), [Honest Races](https://github.com/utachiwana/gta6-honest-races).

<sub>Unofficial fan mod. Not affiliated with, endorsed by or sponsored by Rockstar Games or Take-Two Interactive. "Grand Theft Auto" and "GTA" are trademarks of their respective owners. No game files are included.</sub>
