# 青川剑影 · Godot 4 项目

用 Godot 4.6.3 打开本文件夹即可运行（第一次打开会导入素材，需要几分钟）。
制作计划、阶段验收标准和发布前检查见 [3D production plan](PRODUCTION_PLAN.md)。

## 现在有什么

3D 版有 14 个地区、33 种敌人和首领、八类兵器的连招（含远射的弓）、36 门武学（含身法）、十三个门派，
以及多结局剧情、商店、装备、残页与秘籍、任务志、世界地图和自动存档。

## 结构

| 文件 | 作用 |
| --- | --- |
| `scripts/main.gd` | 载入地区、主角、镜头、天空和光照，负责在地区之间赶路 |
| `scripts/ui.gd` | 界面：血条内力条、招式栏、对话、志（江湖事、武学、装备、侠客、设置）、地图、标题、战败、结局 |
| `scripts/game.gd` | 自动加载 `Game`：存档、数据表、规则（攻防、升级、武学重数、装备、名声） |
| `scripts/story.gd` | `Story`：全部对话、商店、任务志、结局 |
| `scripts/world.gd` | `World`：一个地区里正在进行的战斗（敌人、刷怪点、剧情触发、出口、掉落） |
| `scripts/hero.gd` | 主角移动、兵器连招、翻滚与武学 |
| `scripts/gear.gd`, `loot.gd` | `Gear`：装备的成色（精工、妙品、神品）、精铁和淬炼；`Loot`：落在地上、飞向主角的银子、精铁和装备 |
| `scripts/chest.gd` | 试剑洞的宝箱（楼层、洞主和计时在 `world.gd`） |
| `scripts/wilds.gd` | `Wilds`：镇外各地的巡游队伍、跟班，以及每张地图一名的精英头目（位置、名字、强弱、多久再来） |
| `scripts/guide.gd` | `Guide`：自动寻路。每条任务通向哪里写在 `Story.quests()` 的 `to` 和 `at` |
| `scripts/hit_number.gd` | `HitNumber`：伤害数字，重击金色，会心盖在一笔朱砂上，新的把旧的往上顶 |
| `scripts/enemy.gd` | `Enemy`：敌人的行动、出招预警、精英、首领 |
| `scripts/area.gd` | `GameArea`：地区的基类（出口、人物、刷怪点、触发点、天色） |
| `scripts/town.gd` | 青川镇 |
| `scripts/wild_area.gd` | 镇外的十三个地区 |
| `scripts/bamboo_camp.gd`, `wolf_armor.gd` | 竹海山寨、道路和赵铁背的盔甲 |
| `scripts/weapon_pose.gd` | 双爪起手式、左手握拳、长兵器的双手握姿 |
| `scripts/duel_stride.gd` | 锁定时的侧步、后退与双腿姿态 |
| `scripts/npc.gd` | `Npc`：能交谈的人物，头顶「！」表示有新话要说 |
| `scripts/looks.gd`, `wuxia_body.gd` | 人物服装和兵器模型 |
| `scripts/fx.gd`, `kit.gd` | 招式光效、飘字；建模工具和材质 |
| `scripts/audio.gd` | 自动加载 `Sfx`：音效和背景音乐。用 `assets/audio` 里的录音（出处见 `CREDITS.md`），缺的由代码生成；战斗和首领战会切换配乐 |
| `scripts/touch.gd` | 手机上的摇杆和按钮（攻、闪、四个招式、药、换兵器、锁定） |
| `shaders/` | 战斗预警、水面、远山、竹林地面、战旗、火焰和出口的着色器 |
| `scripts/quality.gd` | 自动加载 `Q`：画质三档，手机和电脑各一套，帧率低时自动降档 |
| `scripts/controls.gd` | 自动加载 `Controls`：键盘、鼠标、手柄的按键 |
| `scripts/dummy.gd` | 武馆木桩，可以练招 |
| `scripts/warmup.gd` | 「准备中」：启动时把招式、敌人、特效各画一遍，并选画质 |
| `scripts/stock.gd` | `Stock`：在后台先读好相邻地图要用的模型和贴图（清单在 `data/map_stock.json`） |
| `scripts/update.gd` | `Update`：设置页的「检查更新」 |
| `data/*.json` | 从网页版导出的武学、兵器、装备、敌人数据 |

## 操作

- 电脑：WASD 移动，Shift 疾跑，J 或鼠标左键出招，空格翻滚，U I O L 四个招式，H 金创药，Q 换兵器，E 交谈，G 寻路，M 地图，Esc 打开「志」。
- 手机上用左下摇杆移动，推到底疾跑，右下点「攻」「闪」和招式按钮，拖动屏幕转视角。
- 按 R、按下手柄右摇杆或点「锁定」瞄准视野内的敌人，再按解除。手柄按住 LB 疾跑。锁定后可以面朝敌人侧移或后退。
- 出青川镇南门后往东进竹海。沿路找到悬挂狼旗的山寨，赵铁背的血条下方会提示招式和应对方式。
- 金色双线表示可迎击拼招，红色斜纹表示要闪避。在「志 → 设置」中可分别关闭战斗闪光、镜头震动和特写镜头。

- 连击有「气势」：六连、十二连、二十连，出手各重一成，挨打即散。一场打完会有一句「战评」（甲、乙、丙），少受伤、连击长则评得高，甲和乙另有赏银。
- 自动寻路：点任务旁的「寻路」、按 G 或按下手柄左摇杆，主角会自己走到任务要去的地方，跨地区也行。附近有敌人就停下，打完接着走；推摇杆或再点一次就停。「志 → 江湖事」里每条任务旁都有「前往」。
- 敌人倒下会掉银子、精铁和带成色的装备，自己飞到手里。同一件只留更好的，差的熔成精铁。找铁匠阿虎淬炼，兵器可到 +10，从不失败，回炉退还全部精铁。
- 镇外每张地图都有几队四处走动的敌人，还有一名精英头目。小地图上的红菱是头目的营地，不在大路边上。打倒必掉装备和精铁，再走过五张地图才会回来。头目按首领的路数出手：有霸体，会冲锋、震地，半血时进入第二重；血量和伤害跟着主角的攻击与等级走。
- 试剑洞每清一批敌人算一层，每五层有洞主把守，血条下记着用时和最快纪录，洞色和敌人也随之改变。每打倒 25 个敌人出一只宝箱。
- 武学认兵器：剑招要持剑，刀招要持刀，弓、枪、大刀、棍、双剑、双爪同理。身法、疗伤、护体和拳脚招式（如裂石拳、旋风腿、穿云指）不限兵器。学会一招而手上没有合用的兵器时，会得到一件粗制的。
- 按 Q 换兵器或在「志 → 装备」中换上另一类兵器，招式栏会随之切换。默认保留燕回步，优先放入已学会且能用的兵器招式，空位再补通用招式。在「志 → 武学」中调整的排法会按兵器类别保存，换回同类兵器时恢复，调息时间照常计算。
- 首领战要打三到五分钟，头目约半分钟：血量按主角的攻击、兵器和武学的修为来定，练得再高也不会一碰就倒。剧情首领每进一重，主角在从容、江湖、宗师难度分别回复 35%、20%、10% 气血。江湖和宗师的首领与头目会更快追击、收招，剑雨会封住退路，向施招者一侧突围更安全。下手更重，一套连打之后才露出真正的空当。拉开距离太久会跃到身边，血少时会添新招、唤来帮手。难度可在「志 → 设置」里改。
- 首领战的读招与反击：每一招先有各自的声响，再蓄势、定住、刀光一闪才落下；重招之后必有破绽，不会接着连打。首领二重起，震地之后外圈还有一击，绿圈里才安全；连斩的第三刀会故意慢半拍。这两样头目会先教。血剩一成半时首领使出一次绝招，招尽力竭跪地。剧情首领四周立着三根石柱，引他突进撞上去，他会晕一阵。首领叫来帮手时自己退到一旁等着。看身上的裂纹、火星和黑烟就知道他还剩多少血。
- 手感：命中时只有出招的和挨打的两人顿一下，旁人照常动；闪身和出手早按一点也算数；自己的重招收势大半之后才能闪身。战中服药要站定片刻，闪身或挨打会打断，药不会少。气血过六成时一击打不死，疗伤后才会再有这一次机会。倒在剧情首领手下，选「原地再战」立刻重打。
- 同道共战：每一波开始时，每人补给三瓶金创药，最多带九瓶。
- 门派争锋里，主角的普攻和招式都能打箭楼，单人去打效果较低，带着小兵打更快；远处放箭比贴身打慢。写着「受护」的箭楼要先攻破外面那座。瞄着谁，谁脚下就有一个圈。
- 青川镇的木桩吃所有招式，也会冒伤害数字和受击效果。
- 第一次启动会出现「准备中」，先把招式和敌人画一遍，并测一测机器跑得多快，选好画质记下来。以后启动很快。
- 「志 → 设置 → 版本」写着当前版本，点「检查更新」会去看有没有新版。网页版重新载入即可；手机和电脑会打开新版的下载，装在旧版上面，存档会保留。
- 身边没有敌人时赶路快三成。视野外的敌人起手时，屏幕边缘的箭头会变亮变大；挨打时，红弧指着来招的方向。
- 在「志 → 江湖事」里查看当前兵器的试招进度。在木桩上打出连招收尾、迎击拼招、完成一次完美闪避，每类兵器首次完成后获得一份金创药和八点兵器心得。
- 在「志 → 设置」里调整键盘主键、触屏布局和对话提示字号。两个主键冲突时会互换。按键单独保存在 `user://keys.cfg`。
- 存档受损时，标题界面会暂停自动保存。若上次备份可用，可选择恢复。请保留新版本的存档并用相应版本的游戏打开。重开前请另行备份重要进度。

## 3D development checks

Use Godot 4.6.3 from the repository root on Linux. The test runner puts each scene's saves and logs in its own temporary directory. It checks movement, lock-on, combo timing, arts, comfort options and area entries. The weapon scene checks the hand attachments, the direction of all seven families at contact, both claw sets, two-handed spear grips and every armed enemy. The Bamboo Sea scene checks the camp entrance, Zhao’s attacks, retry and the rewards saved after joining, sparing or killing him. The crowd scene stresses combat. A separate walkthrough casts all 33 arts and checks the lesson flow. Six more runs, side by side, cover loot, gear grades and tempering (`loot_t.gd`), the floors, keepers and chest of the trial cave (`depth_t.gd`), and the auto-walk (`guide_t.gd`), which walks to every person, trigger, camp and exit of each map. `wilds_t.gd` meets every patrol rule and the named elite of each map. `wield_t.gd` tries every art with every weapon and checks the harder bosses, `dummy_t.gd` casts the arts at the practice post, `stock_t.gd` compares map building with and without the files read ahead (run it with `QC_WRITE=1` after changing what a map uses, to write `data/map_stock.json` again), and `update_t.gd` presses the update button against a stand-in server. Set `QC_GUIDE_PART=town` to walk a map from all its roads.

All 14 areas share their landmark with the illustrated edition. Open the map to see the local name. A jade diamond on the minimap marks the landmark, including when the structure is outside the camera view. The area test checks each landmark and its map label. To capture each arrival and a closer look at each landmark in a fresh Linux profile, run

```bash
out=$(mktemp -d)
XDG_DATA_HOME="$out/data" QC_LANDMARKS="$out" godot --path godot --fixed-fps 30 \
  --resolution 960x540 --rendering-method gl_compatibility res://tests/areas3d.tscn
echo "$out"
```

Hold a charging art and steer with movement or the camera. Release to cast along the last displayed direction. The jade rim marks first impact, the ice crystals mark individual eruptions, and the small lotus marks a self-heal. A chime signals full power. A shrinking bar or ring shows how long a second press remains available.

The aim scene checks the six charged arts, steering, interrupted casts, repeat costs, follow-up timing, English and Chinese prompts, and five attacks in both open and blocked lanes. To capture the charge poses in English with keyboard hints and Chinese with touch controls, run the following from the repository root.

```bash
out=$(mktemp -d)
XDG_DATA_HOME="$out/data" QC_GUIDE_SHOTS="$out" godot --path godot --fixed-fps 60 \
  --resolution 1280x720 -- --quality=2 --run=res://tests/aim_review.gd
echo "$out"
```

Bosses show their next move and a timing bar under their health. Yellow attacks allow a clash. Watch for a second set of red lanes between the first ten blades in the last stage. The boss scene checks all sixteen bosses, impact timing, the Broken Stele Valley sunset encounter, cover and interrupted volleys. The review captures the seal, fan, both radial waves, the hotbar during a follow-up, and the martial arts menu. Run it from the repository root.

```bash
out=$(mktemp -d)
XDG_DATA_HOME="$out/data" QC_BOSS_FRAMES="$out" godot --path godot --fixed-fps 30 \
  --resolution 1280x720 -- --area=valley --quality=2 --run=res://tests/boss_review.gd
echo "$out"
```

The protection scene writes malformed data and verifies that the title, pause and area loading paths leave it intact. Run it only through the isolated runner. The reach scene checks the first strike of all seven families and both claw sets at the training post, including the edges of the hit range, a doorway and a pillar. It also exercises the desktop close handler during audio playback. The runner rejects script errors, leaked objects and missing completion markers.

`scripts/save_file.gd` stages and verifies writes in the user data directory. A changed save rotates the previous verified data into `save.json.bak`. Explicit recovery archives damaged bytes before replacing the file. Keep separate backups of important saves, especially before testing a reset or an upgrade.

```bash
godot --headless --path godot --import
bash godot/tools/check_3d.sh
```

To compare the combat view on a display, start a separate run with fresh save data. The scripted duel places two enemies in town for a repeatable view. The game writes saves even during a review.

```bash
out=$(mktemp -d)
XDG_DATA_HOME="$out/data" godot --path godot --fixed-fps 30 --resolution 1280x720 \
  -- --shots="$out/desktop" --quality=2 --views=ui_duel --frames=8
XDG_DATA_HOME="$out/phone-data" godot --path godot --fixed-fps 30 --resolution 960x540 \
  --rendering-method mobile -- --shots="$out/phone" --phone --quality=1 --views=ui_hud,ui_duel --frames=6
XDG_DATA_HOME="$out/bamboo-data" godot --path godot --fixed-fps 30 --resolution 1280x720 \
  -- --shots="$out/bamboo" --area=bamboo --quality=2 --views=camp,road,ui_zhao --frames=9
test -s "$out/desktop/ui_duel.png" && test -s "$out/phone/ui_duel.png" && \
  test -s "$out/bamboo/ui_zhao.png" && echo "$out"
```

On a headless Linux machine, insert `xvfb-run -a` before `godot` in the capture commands. Check the logs for shader errors. Inspect the framing, HUD margins and warning patterns in the captures. The ui_zhao view isolates Zhao’s ground slam. Play through the gate to check the full encounter with both escorts. Use a real phone to assess touch comfort and performance.

To review materials with the same cameras, use `--area=town --views=plaza,hero,gate` for dry paving and cloth, then `--area=dock --views=river,quay` for the rain and boats. Repeat with `--rendering-method gl_compatibility` before the double dash to check the web renderer. The dock and marsh keep wet ground at low quality. Nearby moving rain rings appear at quality 1 and above on desktop and quality 2 on mobile.

## 改内容

- **新地区**：在 `wild_area.gd` 里加一个 `_build_<编号>()`，再加进 `main.gd` 的 `AREAS` 和 `ui.gd` 的地图表。
- **对话**：在 `story.gd` 的 `node()` 里加一条；选项的动作见文件开头的说明。
- **敌人、武学、装备的数值** 直接编辑 `godot/data` 里的 JSON。网页版提取脚本会覆盖 3D 版独有的内容。
- **不看标题直接进某个地区**（调试用）：`godot --path godot -- --area=bamboo`

## 画质与性能

- 游戏里按 F3（或在暂停菜单里）显示帧率和帧间隔的第 95 百分位数（毫秒），F2 切换画质。
- 手机用单独的一套设置：阴影更小、不开体积雾和环境光遮蔽、花草更少、灯笼不投影。
- 在电脑上想看手机设置的效果：`godot --path godot --rendering-method mobile -- --phone --quality=1`

## 打包

推送相关改动到 `godot` 或 `main` 分支后，`.github/workflows/godot-build.yml` 先运行 3D 测试，再导出 Windows、Mac、Linux、安卓。发布前还会检查三个桌面版的数据包、安卓压缩包和 19 张必需的截图。网页版部署前会验证分块压缩后的数据。

Windows、Linux 和安卓的着色器在打包时就编译好（`export_presets.cfg` 里的 `shader_baker`），所以这几个导出要在虚拟屏幕和软件显卡上进行，加 `--headless` 会悄悄跳过这一步。macOS 和网页版不支持，靠「准备中」来补。

`tools/stamp_version.sh` 把提交时间写进 `project.godot` 当版本号，发布时另放一份 `version.txt`，「检查更新」读的就是它。

安卓签名：在仓库 Settings > Secrets 里加上以下三项后，APK 用正式签名；不加则用保存在 Actions 缓存里的固定签名。两种情况用的都是优化过的 release 引擎。

- `ANDROID_KEYSTORE_BASE64`：密钥库文件的 base64
- `ANDROID_KEYSTORE_USER`：别名
- `ANDROID_KEYSTORE_PASSWORD`：密码

## Godot-only content

The files in `data/` were first extracted from the browser game by
`tools/extract_web_data.js`. A few things have since been added by hand and
exist only in the Godot version: the claw weapon class `talon` (血蝎爪法) in
`data/weapon_classes.json`, its weapons `w15` 精铁爪 and `w16` 血蝎爪 in
`data/gear.json`, and its entry in `data/skill_notes.json` and `data/drops.json`.
The longer story is Godot-only too: the bosses `zuoshi`, `wuxiang` and `jianchi`
in `data/enemies.json` and `data/enemy_looks.json`, the accessory `a8` 无相令 in
`data/gear.json`, the area 鬼哭崖 (`cliff`), and the new scenes in `scripts/story.gd`.
Running the extractor again would overwrite these files, so re-add those
entries afterwards (or add them to the browser game first).

## Languages

The game's text is written in Chinese in the scripts and data. English lives in
`data/en.json` (Chinese text -> English) and is applied by `scripts/lang.gd`
just before text is shown, so new Chinese text only needs a new entry there;
text with no entry stays Chinese. Players switch on the title screen or in
志 → 设置. English uses the Caladea typeface (`assets/fonts`, SIL OFL).
