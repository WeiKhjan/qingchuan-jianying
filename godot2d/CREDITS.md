# Credits

The sound and music are the same as the 3D Godot version's (`godot/`).

## Music

All by Kevin MacLeod (incompetech.com), licensed under Creative Commons:
By Attribution 4.0 — https://creativecommons.org/licenses/by/4.0/
The pieces were trimmed and levelled for the game (`godot/tools/audio/make_audio.py`).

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

Bells, the level-up chime and the warning tone are generated in code.

## Fonts

Noto Sans SC and Ma Shan Zheng, SIL Open Font License, subset to the
characters the game uses (`tools/subset_fonts.py`).

## Art

All pixel art (characters, scenery, effects, interface) is drawn in code by
the scripts in `scripts/`; there are no image files besides the icon.

## Animation

The five paired-claw moves, spear and staff thrusts and the lunge (`scripts/poses_gen.gd`) are baked
from the 3D game's clips by `godot/tools/bake_poses2d.gd`. The thrusts were
captured from reference video with our pose-tracking tool. The claw poses
use Quaternius' Universal Animation Library 2 (CC0).
