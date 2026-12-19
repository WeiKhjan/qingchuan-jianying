# Credits

## Music

All by Kevin MacLeod (incompetech.com), licensed under Creative Commons:
By Attribution 4.0 — https://creativecommons.org/licenses/by/4.0/
The pieces were trimmed and levelled for the game (`tools/audio/make_audio.py`).

| In the game | Piece | File |
|---|---|---|
| Town | "Shenyang" | `assets/audio/music/town.ogg` |
| Open country | "Guzheng City" | `assets/audio/music/wild.ogg` |
| Dark places | "Eastern Thought" | `assets/audio/music/dark.ogg` |
| Fights | "Mountain Emperor" | `assets/audio/music/battle.ogg` |
| Boss fights | "Big Mojo" | `assets/audio/music/boss.ogg` |

## Sound effects

Cut from these packs on OpenGameArt.org, all released as CC0 (public domain).
The sounds were trimmed, layered and in places re-pitched for the game.

| Pack | Author | Used for |
|---|---|---|
| "20 Sword Sound Effects (Attacks and Clashes)" | StarNinjas | blade swings, clashes, parries |
| "37 hits/punches" | Independent.nu | blows, falls, heavy impacts |
| "Swishes Sound Pack" | artisticdude | staff and fist swings |
| "RPG Sound Pack" | artisticdude | cloth, coins, metal, magic, menu clicks |
| "Fantozzi's Footsteps (Grass/Sand & Stone)" | Fantozzi | footsteps |

Bells, the level-up chime and the warning tone are generated in code.

## Animation

- Universal Animation Library and Universal Animation Library 2 by Quaternius
  (quaternius.com), CC0. `assets/chars/mann.glb` and `assets/chars/ual2_set.glb`
  (the sword, melee, throw, kip-up and idle clips the game uses, trimmed from the pack
  with `tools/trim_glb.py`).
- `assets/chars/spear_mocap.glb`: spear thrusts and the lunge, captured for this game
  from reference video with our own pose-tracking and retargeting tool. It holds only
  joint rotations on the Quaternius rig, no video.

## Art and fonts

See `README.md` (Poly Haven models and textures, CC0; Ma Shan Zheng and
Caladea fonts, SIL Open Font License).

## Engine and Steam

- Godot Engine 4.6 (MIT licence), godotengine.org.
- The Steam build adds GodotSteam (MIT licence, codeberg.org/godotsteam/godotsteam) and
  Valve's Steamworks libraries. Each Steam build carries `LICENSES.txt` with the full notices
  (`steam/LICENSES.txt` plus GodotSteam's own licence).
