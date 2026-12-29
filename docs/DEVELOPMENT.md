# Development notes

## Project

| Path | What is there |
| --- | --- |
| `scripts/nearby_secrets.luau` | When and about what he writes, the circles, what counts as taken, what his menu does. |
| `scripts/lib/nearby_secrets/config.luau` | Buttons and the numbers that are not in his menu. The rest is `GROUPS` and `SETTINGS` in the script. |
| `scripts/lib/nearby_secrets/words.luau` | Every text, English and Russian. |
| `scripts/lib/nearby_secrets/places.luau` | The places, made by `tools/pick.py`. |
| `scripts/lib/nearby_secrets/menu.luau` | His menu. |
| `scripts/lib/nearby_secrets/ui_kit*` | VISE's UI kit, copied and changed by `tools/ui.sh` and `tools/ui.pl`. |
| `scripts/lib/nearby_secrets/letters.*`, `lookout.png` | Russian letters for the menu (`tools/font.ps1`) and his picture (`tools/avatar.ps1`). |
| `src/messages.hpp` | His conversation: what the game's natives answer about it, and sending. |
| `src/plugin.cpp` | The hooks, memory, and the events between the plugin and the script. |
| `src/script_call.hpp` | How the game's function that runs script functions is recognised, hooked by someone else or not. |
| `tests/run.sh <folder with luau>` | Runs the script against a stand-in for the game. |
| `tests/menu.sh <folder with luau> <output folder>` | Walks through the menu with the real UI kit; `tests/frames.ps1` makes pictures of it. |
| `tests/messages_test.cpp` | Runs `messages.hpp` on a made-up script heap; `build.sh` builds and starts it. |
| `tools/` | How the places were read from the game's files. |
| `build.sh`, `release/pack.sh` | The plugin; the ZIP and its SHA-256 in `dist/`. |

Version: `VERSION` in `nearby_secrets.luau`, `kModVersion` in `plugin.cpp`, then `release/`, `CHANGELOG.md`, both READMEs and the bug report template.

## His messages

The game's scripts ask natives about every message: its record (`_GET_TEXT_MESSAGE_DATA`), its conversation (`_GET_MESSAGE_THREAD_DATA`), who takes part, its place (`_GET_LINKED_ITEMS`) and the words on the place (`_GET_LINKED_KEYS`). The plugin answers for messages numbered `0x57F.....`, a serial number. Those of the first build were `0x57E.....`, in a conversation for each character; the version of the data is another one now, so the game's update code drops them. A message with a place has the flag `0x04000000`.

- **Sending** calls the game's own function, `shared` `0x6E57ED`, on the story script's turn. Sound, notification and the unread mark are the game's. Deleting the oldest one is `0x32271C`.
- **One conversation on both phones.** The game puts a conversation on the phone of each of its people (`0x6E57ED` when a message comes, `0x36185A` after a load), and `story000` makes a reminder for each. So the plugin names Jason, Lucia and the stand-in there. To the phone's screens (`gamemodes`) three people are a group, with their number and names on it, so those get two: the stand-in first, as the first one who is not the player is the other side, and the one played now. The plugin tells who asks by the program in the call frame (`0x08`).
- **Several places.** The screens take the first place of a message and no more (`gamemodes` `0x2CC7C3`, `0x104D..`). A message without words is only its place, so a text about several areas is the text with the first of them and then a message for each of the others, sent without sound and notification. The script keeps those with the line `place`.
- **One circle, one place to choose.** The plugin knows the chosen message by its place, so two messages about one area are kept a few centimetres apart, and `retire` takes the place out of the older one as soon as the phone is away.
- **How far it is** is part of the words on the place. The phone reads them when it opens the conversation, so `keep_distances` renews them while the phone is away, eight every half second, and all of them as it comes out. It is measured to the middle of the circle. `text_set` uses the same slot again for the same number.
- **Opening it from the notification.** The phone's button (`shared` `0x7EE9EA`) does nothing while `MOBILE::_CAN_PED_ENTER_MOBILE_PHONE_STATE` is false, as it is while a thing is being picked up. `hands_full` holds a message back until then on foot; the log says `found_here1 waited 2.4 s for free hands`.
- **The messages' object** is found by its class in the script heap. After a save is loaded again the old one stays in memory for a while; the live one is marked in three unused bytes when the game's own code works with it.
- **His name.** The game names a conversation only if the other side is among the contacts, so a known contact stands in, and his name and picture are put in where the game asks because of our message (seen in the script's call frames).
- **Choosing the place** sets a waypoint in the game. The plugin sees that it is ours, swallows it and tells the script, which draws the circle.
- **What is chosen.** The game shows it only by the button hint and its waypoint. Ours has two words for a place, and the plugin changes them in an open conversation as `gamemodes` `func_2CD64E` does for the game's places: the label at `0x10` of the card, then `_EVENTS_UI_NOTIFY_OBJECT_CHANGED`. The card is found in the script heap by its class and its label, so every message has labels of its own.
- **The save.** Our slots come after all of the game's, and the data's version number is a different one. The game's update code then makes room when an old save is loaded, and drops our messages when a save is loaded without the mod. What the messages said is in `scripts/.data/nearby_secrets.json`.

Everything is hooked or nothing. A function VISE cannot hook at that moment (`VISE_ERR_UNAVAILABLE`, a thread is in its first bytes) is tried again every second for a minute, and until all are in place the hooks go on to the game. If one is not as expected or taken, the plugin takes the others out and answers `nearby-secrets:hello` with `nearby-secrets:off` and the reason.

**Without the plugin** (`screen` in the script) he writes on the screen: no answer after six questions, or `off`. Everything but the conversation works, as the script finds the places and draws the circles itself. The plugin is still asked once a minute, and he goes back to the phone when it answers. A text the phone does not take is shown on the screen too.

The function that runs script functions (`0x03DE1F10`) is called, not hooked, and others hook it: the native renderer of VODKA Continued puts a jump over its first 14 bytes (`native/crates/hustler-pc/src/scene/natives.rs`). So a jump there is fine as long as the code after it is the game's, except for the load of thread-local data, which runners rewrite. The log then says `the function at 3DE1F10 is hooked by the runner or another mod`; if it is not recognised, the log has its bytes.

## Kinds of place

`t` something to sell in a building, `o` the same on the street, `g` a gang's place, `l` a drug lab, `w` a watch, `v` a car of Randy's list where it always stands, `k` a card, `m` a magazine, `u` a find under water, `b` a doubloon, `a` street art, `s` a WAiNK spot. `c` is a car seen nearby; it is made at run time. A place is its letter, a four-character id made from its kind and rounded position, x y z, and how to tell that it was taken. Ids are what is saved, so they must not change: cards, magazines and underwater finds still have theirs made with the letter `k`.

Areas: places closer than 50 m to the first one share an area. The circle has a radius of 90 m; its middle is 10 to 35 m off the first place, by a turn and distance taken from the place's id.

The styles and ranges of map marks are in `data.rpf`, `data/ui/loose/map/data/blip_data`. A search area is on the minimap up to 35 m, with the shops' range (`0xEECD11C8`) up to 300 m. A search area's own icon goes when the player is far or inside, so a second blip of the same style (`0xDE4F6F5C`, a purple magnifying glass) with `0x56AB5357`, which has no limit and stays on the edge, stands in the middle of the circle at all times; where both show, one covers the other. Do not change the picture or the colour, and do not use `blip_style_location` for it: that style is always white, and over the glass it looked like another icon.

Names and descriptions in the menu follow the game's own texts: `openrage-cli gta6 text find <data.rpf> <words>` shows them in all languages.

## Is it there, is it taken

- Goods: the interior exists and the entity set with the thing is active in it (`IS_INTERIOR_ENTITY_SET_ACTIVE`). Taken: the object was seen lying there and is gone with the player within 4 m in the same interior. Five seconds next to an empty spot cross it out, but only once the game has told us of some thing lying in its place (`sees`): until then its silence proves nothing.
- Gang's places and labs: the game has a list of places with their state. `_FIND_CLOSEST_LOCATION_OF_TYPE` with type 0 gives the closest of any type (the handler looks a type up and takes all when there is none); `_IS_UNAVAILABLE_CONTENT_LOCATION` is for what the story has not opened, `_IS_DISCOVERED_CONTENT_LOCATION` for what is on the map. No tip if the game's list has nothing within 60 m. Found: discovered. The 20 Kitty Litter labs never get on the map; the game puts a burnt building in the place of a destroyed one, and `IS_IPL_ACTIVE_HASH` of it (from CompletionistVI, after the place in `places.luau`) says so at any distance.
- Goods and watches also ask for the place they are in: silent if it is not open yet, and for goods if it is a shop to rob.
- Goods within 60 m of a gang's place or a lab, and watches within 30 m, belong to it (`base`). `covered` keeps them out of texts and names: while the place is to be found only the place is named, and later nothing. With hideouts or labs switched off they are named like any others. An area with nothing else left counts as done.
- Collectibles: `_COLLECTABLE_GET_NUM_FOUND` of the item.
- Watches and doubloons: the game's count goes up by one with the player within 15 m.
- Cars: the story nodes of Randy's list (`vise.story.flow_active_node`). Taken: the player is in that car.

## Random tips

`speak_at_random` runs after so many hours of the game's clock since the last one (`random_from`). An older save turns the clock back, and the count starts from there. It draws the kind first and then one of its areas, or nearly every tip would be a trading card. The area is further than 400 m, not marked and not written about lately, and passes the same checks as a tip nearby. Goods indoors pass only if the interior can be asked about from where the player is. The lines are `far_t`, `far_k` and so on.

## What is kept

`scripts/.data/nearby_secrets.json`. `EDITION` in the script is the number of what is kept: raise it, and everything but the settings is forgotten once.

## The reminders, and an empty conversation

`tend` in the script asks the plugin for both after each message of his, each black screen and each change in the menu, and every five minutes, never with the phone out. The scripts below are in the program `shared` `0x08D17348`.

- **Reminders.** The home screen shows the list of an object of the class `0xE44199CED817E6F0`: at `0x18` a dictionary of the characters' lists (`0x7BD93274EDF8583F`), 80 bytes a reminder. `0x2659D9 (picture, name, text, app)` makes one, `0x54EF09 (object, character, reminder)` adds it, `0x54F0FB (object, id, app, 0)` takes it out. The app is `0xDE4C1007`, Messages. The lists are not in the save, so he is put there again after each load.
- **Opening his conversation** takes an object that tells the app which one, and no function of the game makes it for others. The class `0xBA1A76B5C6390D00` of `gamemodes.story000` `0x0E8E47D1` makes a reminder with such an object for each conversation with unread messages (`0x15E3A0`) and takes it out when they are read (`0x15E9C8`). Both want an object that holds a message's number at `0x08`; `0x13E1F0 (list, index)` of `shared` makes one from the list of a conversation. So the plugin has the game do it for his last message, puts the same object into his own reminder and has the game take its own out. If that does not work, the reminder opens the list of conversations.
- While he is there, the game's own reminder of his unread messages is taken out: one of him is enough.
- **The conversation.** `nearby-secrets:forget` makes the plugin forget what the script has said about the messages; those that are not defined again are deleted, eight at a time, by the game's own `0x32271C`. With the last one the conversation goes. He writes nothing until it is done.

## The phone and the menu

With the phone out, the menu's presses reach the phone too, and its button hints are drawn over the menu. So `nearby-secrets:away` calls the game's own way to put it away, `0x94F07D` of `shared`, on the object that holds the phone (`0xA9F90F25011700E2`), and the menu opens when `MOBILE::_IS_PED_MOBILE_PHONE_ACTIVE` says it is gone, or after four seconds. `phone.is_open()` of VISE knows only its home screen.

The menu's backdrop is without the kit's palms: their picture ends in the middle of the screen. 360 sprites are all a frame has, a letter is one: `tests/menu.sh` stops at 352.

## Tips on the screen

Only `vise.gameui.notice("tip", ...)`. `VISE::_SHOW_HINT` covers the screen and takes the buttons until its time is over; waiting there for the phone to be put away meant waiting forever.

## Where the places come from

1. `catalog_price_sp` has a section of sell prices. `catalog_sp` ties an item to its model by `model64`. A model counts if its item is of the goods group and has a sell price (`prices.py`, `link.py`).
2. `houses.py` finds interiors that hold such models. Nearly all of them are in entity sets (`sets.py`), and each copy of an interior lists the sets it has on (`instances.py`). Of 238 interiors, 44 have the goods laid out.
3. The cars, their places and nodes are in the decompiled `story000` script (`randy.py`).
4. Gang's places, labs, watches, cards, magazines, underwater finds, doubloons, street art and WAiNK spots are from CompletionistVI, only those the game can tell as found.
5. `pick.py` puts it together.

The scripts in `tools/` are a record of the work, not a finished pipeline.

## Reading vise.log

| Line | Meaning |
| --- | --- |
| `nearby secrets 1.1.0: his conversation is ready` | The plugin has its hooks. |
| `nearby secrets: 1.1.0: ready, 1061 places in 853 areas, contact true` | The script is set up. |
| `nearby secrets: plugin 1.1.0` | They talk to each other. |
| `nearby secrets: he writes on the screen: ...` | No phone for him, and why. The line of the plugin before it says more. |
| `nearby secrets: tip t2 about AbCd, 90 km/h` | A tip, its line and areas. |
| `nearby secrets: message 57F00001 sent, 1 of his in the save data, stand-in ...` | The game took it. 0 means it is not in the save data. |
| `nearby secrets: keeps quiet: a mission` / `may write again` | Something is near, but this is not the moment: a cutscene, a mission or the police. |
| `nearby secrets: gAbCd is place 0123ABCD: open` | What the game says of a gang's place or a lab: open, known, not open yet, not in the game's list. |
| `nearby secrets: menu opened` | His menu. The UI kit's own lines start with `ui_kit:`. |
| `nearby secrets: tip far_k1 about AbCd` | A random tip. |
| `nearby secrets: no random tip: nothing he is sure about` | Every place that is switched on is found, marked, told lately or cannot be checked. Tried again in 30 s. |
| `nearby secrets: 8 old message(s) deleted` | From the save's data, see above. |
| `nearby secrets: he is among the reminders, opening his conversation` | Added or already there. `opening the list`: the game's handler was of no help, see above. |
| `nearby secrets: reminders: ...` | Why not. |
| `nearby secrets: message ... waits: ...` | Not possible right now, tried again. |
| `nearby secrets: chosen in the phone: AbCd on` | The player chose the place. |
| `nearby secrets: message ... chosen, 1 open card(s) changed` | Its words on the screen were changed. 0: the card was not found. |
| `nearby secrets: was done before: lAbCd` | A place on the map that the game says is done; its circle goes. |
| `nearby secrets: circles drawn again: 2` | After a loading screen or a cutscene. |
| `nearby secrets: nothing at tAbCd, but no thing was ever seen` | Not crossed out, see above. |
| `nearby secrets: found tAbCd` / `empty tAbCd` | Taken / nothing was there. |
