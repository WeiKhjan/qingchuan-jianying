# Qingchuan · Shadow of the Sword — 3D production plan

## The experience

A stranger arrives at a sunlit market. In a few seconds the player should see where to go, feel the weight of the sword, and recognize when to challenge a cut or slip past a dangerous attack. The same visual language must carry through a moonlit boss duel on a small screen. Aim for a stylized, painterly wuxia RPG with precise action controls. Keep the existing story, saves, equipment identities, bilingual text and offline play.

Scope is the Godot 4.6.3 project in this directory. Use the current seven weapon families, 14 entries in Main.AREAS, three quality settings and existing import pipeline. Leave the Classic and Godot 2D projects alone. Do not regenerate the JSON from the browser game as this would discard Godot-only content. Treat desktop, mobile and web as distinct render targets.

## Execution status

The current 3D playtest covers the seven priorities below. The reference route runs from the town's training post through Bamboo Sea to Zhao and back. See [3D development checks](README.md#3d-development-checks) for isolated test runs and repeatable captures.

| Priority | Changes in this build | Remaining review |
| --- | --- | --- |
| 1. Save integrity and combat rules | Validate a staged save before replacing the active file. Keep one backup. Offer recovery for damaged data, protect newer versions and confirm resets. Solid cover stops ordinary strikes, target lock and projectile paths. All seven weapon families use hand-specific grips. | Interrupt real writes on a device. Check low storage, upgrade continuity, stairs and partial cover. |
| 2. Character and equipment | Layered collars, sash, jade fittings, boots, facial hair and shaped blades distinguish outfits and equipment. Both sets of claws point past the knuckles. Enemies enter at their combat scale. | Review hand and garment intersections, silhouette and faces in motion. Bespoke models and additional levels of detail remain art work. |
| 3. Animation | Sample weapon trails at the animated hands, including three claw tips. Lean into thrusts and heavy cuts. Drive footsteps from distance travelled and add secondary motion to clothing and hair. | Compare animation, visible reach, hit effects and damage at 30 and 60 fps. Weapon arcs include intentional extra reach. |
| 4. Scenery | Add a distant pagoda and trees, detail at the town gate, revised lighting, drifting leaves in Bamboo Sea and at the temple, rain at the dock and marsh, and snow in Kunlun. The low preset omits local weather. | Compare all 14 locations at dusk and in motion. Check water edges and distant props on a phone. |
| 5. Enemies and progression | Space enemy wind-ups, circle when obstructed and allow wounded agile enemies a defensive step. Track a finisher at a training post, clash and perfect dodge separately for each family. Completing a set awards one salve and 8 mastery XP once. | Have new players attempt the route without hints. Record retries, damage taken, unused arts and whether they recognize the two attack warnings. |
| 6. Camera, sound and interface | Limit cinematic cuts behind cover. Mix weapon-specific impacts with quieter ambience during combat. Add three touch layouts, 16 remappable primary keys, larger dialogue and prompts, and menu focus navigation. | Test controllers, key layouts, touch reach, menu wrapping and both languages on physical devices. |
| 7. Performance and packaging | Batch repeated scenery and weather. F3 adds a 95th percentile frame interval readout. Release automation checks captures and exported desktop data before publication and compares web chunks with the original files. | Profile actual GPUs and test native installers, signing and updates. Run the device matrix below before release. |

The Linux test suite passed 603 assertions across protection (93), reach (32), duels (137), weapon poses (275) and the camp (66). It also loaded and saved all 14 areas and completed a crowd combat run. The reach fixture puts a post 5 cm inside and outside the configured first-hit distance, including the post radius. It repeats the test through a doorway, with a closer target and behind a pillar. The fixture evaluates the damage decision independently of the animation.

### Earlier work on the reference route

| Delivered | Evidence and remaining review |
| --- | --- |
| Costume, light and landscape | Skinned pleats, shoulder and back detail, woven hat, contact shadows, daylight lamp attenuation, atmospheric ridges, moving water and a clearer view from the dock. Review the shoulders, grip, hem and terrain intersections in motion before investing in bespoke models. |
| Controls, battle and camera | Jog at 4.5 m/s and sprint at 6.6 m/s. Lock with R, right-stick click or the combat touch button. The camera frames the fight from one side. Focus starts within 14 m and ends beyond 18 m, after sustained cover or when leaving the area. Try two opponents around a corner. |
| Animation and feedback | The locomotion rate follows speed and slow motion. Attacks start at a pose calculated from their contact time. Inputs survive brief impact pauses. Gold double lines mark a clash opportunity. Red hatching signals a dodge. Hit flashes, camera shake and close-ups have independent settings. The flash switch covers impact effects and edge pulses. Bright arts still require a separate review. |
| Bamboo Sea | Worn paths now follow the road data. The camp has a tiled gate, wolf standards, flank exits, a lodge and a clear boss spawn. Fires animate as several tongues of flame. The light at each area exit marks the 2.3 m travel radius. Check the route at dusk and at the lowest phone preset. |
| Lock-on movement | The hero keeps a guard while circling and retreating. A leg solver uses travel after collision resolution to time the feet. Check reversals, very tight circles, wall slides and weapon grips in motion. Slope adaptation and bespoke stops are still open. |
| Zhao | Bone-mounted armor, distinct wind-ups, a three-cut sequence and a blade-wave phase. Chinese and English cues name each threat and response under the boss bar. During boss fights or lock-on, notices replace the quest text under the health bar. Compare reaction times and cue legibility with two escorts active. |
| Camp checks | 66 assertions cover the entrance and spawn, leaving and reapproaching, defeat, retry, target-facing steps, ankle positions, phase openings, interrupts and save data for the three outcomes. The test forces lethal damage and clears enemies by script. It does not measure difficulty or prove that a new player can win. |
| Automated checks | `tools/check_3d.sh` also passed 137 duel assertions, including 30 combo entries across seven weapons and activation and recovery for 33 arts. All 14 areas constructed and saved their own IDs. A separate crowd test ran to completion. It uses extra health and closes travel gates so knockback cannot unload the arena. These checks run before the desktop and Android exports in the build workflow. |
| Build review | Godot 4.6.3. Reviewed Forward+, Mobile and Compatibility captures with software rendering. The Linux executable rendered a duel. The Windows archive and embedded resources were checked on Linux. Native Windows play and device performance remain unverified. |
| Save continuity | A separate headless run of the exported pack restored health, the equipped claw weapon and four arts from a pre-change test save. It made 30 transitions between town, bamboo, dock and temple. Origin and destination matched on every save and each sample showed zero orphan nodes. Repeat on device with late-game player saves before release. |

## Starting evidence and priorities before this pass

* The hero always runs at 6.6 m/s on full keyboard input. Shift and LB are advertised but unused. The world resets the animation speed chosen in physics. Some combo clips reach contact late when their playback rate hits the cap. Preserve combat data and correct the presentation clock.
* A basic attack chooses the closest body, including training posts. Mouse aiming always follows the camera. In a crowd, give players a deliberate alternative while preserving both defaults. The camera already has collision, zoom and optional cuts.
* Enemy wind-ups have a translucent base and growing fill. Yellow and red carry essential rules. Overlapping effects, uneven floors and color vision differences make color alone an unreliable instruction. Keep geometry and timing tied to the attack data.
* Reuse the skinned robe, procedural world, time of day and existing materials. Hero detail matters most from behind at 4.6 m. Water currently uses a flat standard material. Give moving water and cloth their own surface response. Avoid another full-screen effect.
* The combat runner prints progress even when an attacker is staggered. Supplement it with deterministic assertions. The screenshot workflow can warn and continue without images. Verify files and errors separately before approving a build.

## Milestone 1 · playable production pass

Execute in dependency order. Each item should be independently reversible and work in an existing save.

1. **Reference and tooling.** Pin the engine to CI, import twice, run combat3d, record the plaza, hero and gameplay camera. Establish software rendering for visual review. Keep test saves away from player data.
2. **Movement and timing.** Restore jog and sprint, analog walking and full-stick touch sprint. Keep maximum travel speed, dodge immunity and damage unchanged. Match cadence to speed and multiply by world slow motion once. Align contact markers with hit times, including fast spinning attacks. Check all combo entries and slow motion.
3. **Duel controls.** Add optional target lock on keyboard, right-stick click and touch. Acquire an enemy in view, favor the center, respect walls and drop on death, travel or lost range. Frame the duel with damped yaw, keep the saved zoom and free aim on release. Mark the selected opponent without hiding its health. Teach the interaction in both languages. Test with a closer rival and a practice post.
4. **Combat art direction.** Draw bounded warnings with a moving leading edge. Use distinct patterns for clash and dodge. Drive progress from the actual wind-up so stun, chill and hit stop stay legible. Allow a small input buffer through impact freezes. Preserve existing clash and perfect dodge rules. Exercise a duel with both warning types and verify cancellation.
5. **Character and setting.** Refine the traveling robe with silhouette, folds, contrasting borders and a recognizable back detail. Retain original equipment colors and skin weights. Ground characters in shade. Give rivers and pools layered ripples and grazing reflections. Maintain quality fallbacks. Check the market, a duel, and the dock at player distance and close up.
6. **Regression and handoff.** Re-import, run the new assertions and combat smoke, render desktop and phone settings, check for script/shader errors, and document controls and remaining risks. Compare equivalent frames. A screenshot is evidence of composition only.

## Milestone 2 · art and encounter production

After the first pass, run a review with an artist, animator and combat designer. Approve a short playable path from Qingchuan through Bamboo Sea to Zhao before multiplying assets.

### First playable route for review

| Beat | What the player should notice or learn | What to capture |
| --- | --- | --- |
| Arrive at the town well | Warm lanterns and sun pick out faces. The blue robe, visible blade and quest marker read against darker roofs. A turn toward the gate reveals the way out. | Time to first purposeful movement, conversation and exit. Save the same morning and dusk viewpoints at each preset. |
| Practice at the post | Hear the feet speed up before the sprint. See each of four sword strikes meet the target, then stop or roll cleanly. Lock ignores the post. | Record the first full chain, a repeated input during impact, a missed swing and a dodge cancel. Compare contact with the damage event. |
| Reach the bamboo road | Transition from open stone to broken green light. Retain visibility of the path through near foliage. Introduce a clash with one bandit, then a dodge against a heavy attack. | Count unnecessary camera corrections, unnoticed attacks and accidental interactions. Ask a tester to explain the patterns without a hint. |
| Face Zhao and his two allies | Use lock to select the priority threat, reposition and spend Qi. Establish a readable change of stance at a phase change. Preserve the option to join or leave. | Record defeat and retry, a victory with each moral choice, and the join route. Reload each branch and check the map clue, rewards, reputation and NPC state in `story.gd`. |
| Return to town | Equip a reward, change a bound art, save and reload. A player should recognize the updated equipment and next objective. | Compare the hero, HUD, gear and journal before and after reload, in both languages. |

Run the route on the current build before tuning. Use identical starting equipment and enemy groups for comparisons. For the sword and saber, compare recovery after the finisher. Check spear and glaive reach against narrow obstacles, staff stagger against a group, and twin blades and claws against a single mobile enemy. Preserve a reason to choose each family. Change one timing or resource cost per experiment. Keep difficulty adjustments separate from animation changes.

### Judging character scale

The standard bandit and the player use the same body scale. The brute uses 1.35× and Zhao uses 1.55× in combat. Elite variants receive a further 1.22× multiplier. Hats, shoulder armor and poses change the silhouette. The perspective camera makes a farther character occupy fewer pixels. Compare identical idle poses on level ground at equal depth before changing scale. Then check an actual duel at minimum, default and maximum zoom. Use the projected head and weapon position to judge attack readability. Enemies now appear at full size on the first frame. A short dust effect marks an arrival on higher quality settings.

### Production backlog and owners

| Workstream | Deliverable | Acceptance check |
| --- | --- | --- |
| Visual design | A palette sheet with warm lacquer, blue-green distance, ivory trim and ink shadows. Reserve red and gold warning patterns for danger. Set example exposures for morning, dusk, cave and night. | Review hero, interactable and enemy silhouettes at 360p, in grayscale and with common color-vision simulations. |
| Characters | Author distinct faces, hair, hands, garment layers and footwear for the hero, Zhao and sect masters. Make modular bodies with shared named sockets, two lower LODs, material atlas and licenses in CREDITS. | Turntables in all key lights. Check hand placement on seven weapons, robe penetration on rolls and silhouette at maximum zoom. |
| Animation | Author directional strafes, stops, turns, guards, anticipation and recovery on the existing skeleton. Add foot contact events, planted-foot IK where terrain warrants it, and secondary cloth motion with a cheap fallback. | Frame-step every chain at 30/60 fps and 0.25× speed. Contact within one physics tick of damage, foot drift under 5 cm per plant, no pose jumps on cancel. |
| Combat and progression | Playtest training post → first group → elite → boss. Teach one thing per encounter. Give every weapon a distinct spacing, risk and reward. Record time to kill, damage taken, retries, unused arts and resource starvation per difficulty in local test sessions. | At least 8 of 10 first-time testers can intentionally clash and dodge by the second encounter. Each weapon can beat the reference boss with starter-tier equipment. Tune outliers only after reviewing runs. |
| Camera and accessibility | Test tight doors, walls, multiple attackers, ultra-wide and portrait. Review the full-screen brightness of arts, add rebindable actions, subtitle scaling and combat cue intensity. Validate shake and cut toggles across new game and reload. | No blocked counter prompt, unwanted camera snap, unreadable subtitle or critical cue conveyed by audio or color alone. |
| Sound and feel | Separate cloth, footfall, wind-up, weapon contact and terrain layers. Duck ambience for clash and dialogue, cap repeated impacts, add haptic options. | Test headphones, phone speaker and mute. Check mixing for ten nearby foes and no clipped transients. |
| HUD and narrative | Review title, first mobile tutorial, dialogue portraits, ability slot changes, victory, defeat, map and save feedback as one journey. Audit Chinese/English wrapping and glyph coverage. | A new player can equip, bind, travel, retry, save and resume on each input type without outside instructions. |

### How to produce and approve assets

1. **Art direction** signs off on a scale reference, front and back silhouettes, four lighting keys and a one-page material guide before final modeling. Use ink-blue distance, jade for targeting, a pale garment edge and warm wood. Keep architecture and ground decoration quieter than fighters and attack warnings.
2. **Character art and animation** deliver editable sources, meter-scale glTF exports, consistent bind pose and bone names, weapon sockets, texture maps, LODs and rights information. Test one sword and one two-handed spear before making all variants. Preserve the existing rig while replacing a garment or clip so failures can be isolated.
3. **Gameplay engineering** records startup, contact, recovery, cancel and invulnerability windows separately. Validate animation markers against `hero.gd` and `wuxia_body.gd`. Let gameplay determine position and hits. Avoid moving a character twice through clip motion and physics. For enemies, compare `enemy.gd` attack geometry and the actual damage footprint with `shaders/warning.gdshader` on slopes.
4. **QA and design** review a short before/after recording, captured frame times, input logs and the save used to reproduce each issue. Accept a change only once the agreed camera views, timing tests and budget checks pass. If the budget slips, drop decorative variants and optional effects first. Keep timing, silhouette, touch targets, text and save integrity intact.

## Milestone 3 · world rollout and performance

Once the reference route meets its checks, build reusable prop kits. For every location capture arrival, a traversal turn, a fight and an exit. Verify collisions, quest gates, spawn visibility, return trips, music transitions and navigation after each pass.

* **Town, bamboo, mountain, temple** — layer rooflines, canopy movement and skyline silhouettes. Place landmarks at decision points. Keep high contrast behind NPCs and exits.
* **Marsh, dock, firefly** — check shoreline transitions, reed clusters, fireflies and mist. Keep reflections quieter near attack cues. Bound transparent overdraw.
* **Valley, cave, cliff** — distinguish walkable ground from drops, carve distant rock silhouettes and use pools of light to reveal danger. Check dark scenes on low-brightness displays.
* **Huashan, beggar, Tang, Kunlun** — separate faction architecture, movement and sound. Check snow highlights, hazard contrast and the route back to the main story.

Proposed budgets require real devices. Start with a 1080p midrange desktop on Forward+, 720p Android on Mobile and a laptop browser on Compatibility. Record device, driver, build, resolution, preset and save. Warm shaders, then collect three 90-second runs of the same market route and crowded fight. Target p95 frame times ≤16.7 ms desktop and ≤33.3 ms phone/web. Repeat after 20 minutes on battery. Flag regressions over 10% in draw calls, peak memory, first load or compressed download against the approved build. Profile CPU, GPU and texture residency separately. Batch repeated props, pool transient effects and reduce distant detail before lowering combat readability. Never use software renderer throughput as device performance.

## Milestone 4 · release candidate

1. Run clean imports, logic assertions and combat smoke checks before export. Require complete captures before publication. Save error logs, screenshots and commit IDs. Use the existing export filter only in a disposable CI build directory. Validate asset permissions and attribution for each new file.
2. Exercise all origins, major branches, endings, defeat, interrupted saves, prior-version saves, gamepad reconnect, touch safe areas, audio focus and suspend/resume. Repeat area changes 30 times and check for monotonic memory growth. Track repro steps, severity, owner and fixed build.
3. Test actual Windows, Linux, macOS, Android and browser builds on clean devices. Verify packaging, signing, offline behavior where supported and update continuity. Build release artifacts separately from development screenshots. Keep credentials in the release system.
4. Block release on crashes, progression loss, corrupt saves, missing assets, inaccessible essential controls or sustained performance misses. Require sign-off from design, art, engineering and QA. Archive the previous known-good build and test rollback with a copy of a real save before staged distribution.

## Planning the remaining work

Use one reviewable build per iteration. Start with one route and one boss. Measure the time to produce an approved outfit, animation set, environment kit and encounter. Estimate the remaining roster from those costs, allowing for shared rigs, props and retesting. Keep the first route playable during every rollout. Hold new content once the full map is traversable and spend the final cycle on performance, localization, packaging, save compatibility and release blockers. Set a launch date only after device results and team capacity are known.
