# Progress

The repository is public: keep personal details out of these notes. Work also happens on GitHub from other sessions, so fetch `main` first.

## 2027-01-01, later: wildlife, one menu for everything, friends without mods (live)

Built and checked in the real game. New ids in `MODS` in `index.html`: `wildlife` and `tungmenu`.

| Folder | Id | Name |
|---|---|---|
| `wildlife` | `wildlife` | Tung Tung Wildlife Sahur |
| `wildlife-off` | `wildlife` | the same one asleep: with Mods Off it turns the animals back into normal ones |
| `menu` | `tungmenu` | Tung Tung Tweak Tweak |

### Wishes from the user
- A friend without mods who joins by LAN must see everything that can be seen.
- Every key can be changed, every part of the screen can be moved, everything can be set. Minimal and clean, no bright colours.
- Work with the "Eaglercraft Mod Studio" skill: no placeholders, nothing half finished.

### Friends without mods
- New items or entities would throw them out. So only the game's own things are used: the phone is a `nautilus_shell` with components, the
  animals are invisible normal animals carrying `item_display` pieces. `guests()` in `boost.js` makes the versions match.
- Players with mods see the textures and models through `assets/minecraft/items/*.json`, the others see pieces made of blocks.
- The minimap and the other extras only exist in a game that has the mods.

### Wildlife
- `animals.js` holds the animals, `build.js` makes the files (run by `tools/wildlands/build.js`) and `bodies.lua`. Don't edit `bodies.lua`.
- **No function files (`*.mcfunction`) in the pack:** the world crashes on opening. Lua sends the commands instead.
- Checks on entities need `minecraft:entity_type`, `minecraft:flags` and so on as names.

### The menu
- `tools/shared/kit.lua` goes into every mod. Use it for settings (`K.toggle`, `K.slider`, `K.choice`), keys (`K.key`) and parts of the screen
  (`K.spot`, `K.draw`). Colours come from `K.look`. The mods hand their pages to the menu with events.
- Colours with see-through 0 are drawn solid, so `alpha()` never goes below 1.
- On a slow computer a click or a whole drag fits between two pictures. Don't count on the mouse having hovered first.
- The 3D phone draws its screen flat on the picture first, and what it covers is gone. `Solid.taken` keeps it off the parts in use.

### Checked
All animals on a game with mods, deer, raccoon, bear, ducks and squirrel for a LAN guest without any, breeding, drops, a tamed raccoon's gifts, no wildlife next to villagers, no
measurable loss of speed, Mods Off and On again, a new survival world from the Play-button copy. Menu: every page, colour, slider, key change,
moving, hiding, Reset all, kept after a reload, the button on the pause screen.

### Not checked
A real Chromebook and a real `about:blank`, a LAN guest on another network, taming by hand with real fish, worlds that still hold the old
phone item, a phone crafted by a guest.

## 2027-01-01: everything below is live

Mods live in `tools/<folder>/`, and `node tools/pack-mods.js` makes `mods/<id>.zip`:

| Folder | Id | Name |
|---|---|---|
| `phone` | `blockphone` | Tung Tung Ring Ring |
| `speed` | `potatoboost` | Tung Tung Turbo Potato |
| `survival` | `bettersurvival` | Tung Tung Survival Sahur |
| `landloader` | `landloader` | Tung Tung Chunk Muncher |
| `wildlands` | `wildlands.pack` | Tung Tung Mega Mountains |

### Wishes from the user
- Every mod name has "Tung" plus something funny about what it does.
- Calls always show the actual player: their skin and armour, holding the phone, framed like a real front camera (face and chest, never the
  whole body). No webcam.
- Calls work from anywhere in the same world or server, and you can walk while you talk.
- You spawn with a phone and keep it when you die. Nothing the phone does shows in the chat.
- All mods together must not get in each other's way.

### Phone
- **Calls:** voice, skin, pose and a picture of the surroundings go straight from game to game (WebRTC in `boost.js`, `friends`). Private
  messages (`/msg`, hidden) carry only the signals and an 8x8 face, so the ringing phone already shows who it is.
- **Camera:** `BLOCK` and `EYES` in `lib/os.lua` set the framing. You see yourself mirrored, friends don't.
- **Skins:** the game keeps the profile in `_eaglercraftX.p`. Without one it picks another skin and name at every start, so `Boost.self()`
  saves one. It never changes an existing profile.
- **Phone item:** `handOut()` in `main.lua` runs on the world's host and looks again each time the world opens, because with Mods Off the
  game throws the item away.
- **Limits:** both friends need this version. Calls connect directly, so the friend's game learns your internet address, and some school
  networks may block it. Ordinary servers don't know the phone item.

### Land, villages and buildings
- Rebuild: `node tools/wildlands/unpack.js <game.html> <folder>`, then `node tools/wildlands/build.js <folder> mods/wildlands.pack`.
- `index.html` puts the pack into the game's files, on the normal link and for the Play button. No iframe for the game.
- The land's data stays in with Mods Off, or its worlds would not open. Old worlds keep their land. The game asks once before opening one.
- This game can't update old building files: anything but DataVersion 4903 fails ("Couldn't load structure"). `packs.js` converts them.
- All buildings share one list of places, so none overlap. MVS (Voyager) is built in, credited in `mods/CREDITS.md`. Towns & Towers,
  Structory, Explorify and Tidal Towns may not be passed on, so players add their own files with "Add mods".
- Java mods (Sodium, JEI, Create, shaders ...) can't run here. Terralith and Biomes O' Plenty would fight the mountains.

### Speed
- The game tells a world the view distance only when you join or leave the Options screen. So the speed mod goes to its largest distance
  (4 chunks) on the title screen. Otherwise distance it took away never came back.
- Lua mods need `"permissions"` in `metadata.json` (`gl`, `network`, `commands`), or those calls silently do nothing.

### Old button copies and the microphone (live)
- A button on another site can hold an old copy of `index.html` with an old list of mods. The last lines of `boost.js` swap such a copy for
  today's page, so nobody has to change the button. Checked with two old versions in a real `about:blank` pop-up.
- Real Chrome does ask for the microphone in `about:blank`. When it is blocked there, the red button on the call opens `mic.html`, a small
  window on the GitHub address that passes the sound on. It always waits for a click and shows who gets the sound.
- With a blocked microphone you still hear the other person.
- Known: with the phone open, the tops of the hearts are not drawn. Cause not found yet.

### Checked in the real game
Two players calling (ring, voice, mute, hang up, walking, pictures in chat, real skins, armour, surroundings), villager call, night,
1366x768, spawning and dying with the phone, Mods Off and On again, an older saved world, the Play-button setup (page copied from another
site), the live GitHub page (new world, phone, all mods on), all five building packs without errors, buildings and mountains in the world, view distance down and up.

### Not checked
A real `about:blank` pop-up (the test browser blocks them), a real Chromebook, a real microphone question, two players
on one real server (the two test games passed their messages through a local test server).
