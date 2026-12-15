# 青川剑影 · Godot 4 项目

用 Godot 4.6 打开本文件夹即可运行（第一次打开会导入素材，需要几分钟）。

## 现在有什么

网页版的整个游戏已经移植过来：八个地区（青川镇、竹海、武当山、黑水泽、断碑谷、临江渡、少林寺、峨眉后山）、
21 种敌人和首领、六类兵器的连招、25 门武学（含第五重、第十重的变化）、八个门派、全部剧情对话和九个结局、
商店、装备、残页与秘籍、任务志、世界地图、存档。

## 结构

| 文件 | 作用 |
| --- | --- |
| `scripts/main.gd` | 载入地区、主角、镜头、天空和光照，负责在地区之间赶路 |
| `scripts/ui.gd` | 界面：血条内力条、招式栏、对话、志（江湖事、武学、装备、侠客、设置）、地图、标题、战败、结局 |
| `scripts/game.gd` | 自动加载 `Game`：存档、数据表、规则（攻防、升级、武学重数、装备、名声） |
| `scripts/story.gd` | `Story`：全部对话、商店、任务志、结局 |
| `scripts/world.gd` | `World`：一个地区里正在进行的战斗（敌人、刷怪点、剧情触发、出口、掉落） |
| `scripts/hero.gd` | 主角：移动、六类兵器连招、翻滚与「身法」、25 门武学 |
| `scripts/enemy.gd` | `Enemy`：敌人的行动、出招预警、精英、首领 |
| `scripts/area.gd` | `GameArea`：地区的基类（出口、人物、刷怪点、触发点、天色） |
| `scripts/town.gd` | 青川镇 |
| `scripts/wild_area.gd` | 镇外的七个地区 |
| `scripts/npc.gd` | `Npc`：能交谈的人物，头顶「！」表示有新话要说 |
| `scripts/looks.gd`, `wuxia_body.gd` | 人物服装和兵器模型 |
| `scripts/fx.gd`, `kit.gd` | 招式光效、飘字；建模工具和材质 |
| `scripts/audio.gd` | 自动加载 `Sfx`：音效和背景音乐。用 `assets/audio` 里的录音（出处见 `CREDITS.md`），缺的由代码生成；战斗和首领战会切换配乐 |
| `scripts/touch.gd` | 手机上的摇杆和按钮（攻、闪、四个招式、药、换兵器） |
| `scripts/quality.gd` | 自动加载 `Q`：画质三档，手机和电脑各一套，帧率低时自动降档 |
| `scripts/controls.gd` | 自动加载 `Controls`：键盘、鼠标、手柄的按键 |
| `scripts/dummy.gd` | 武馆木桩，可以练招 |
| `data/*.json` | 从网页版导出的武学、兵器、装备、敌人数据 |

## 操作

- 电脑：WASD 移动，Shift 疾跑，J 或鼠标左键出招，空格翻滚，U I O L 四个招式，H 金创药，Q 换兵器，E 交谈，M 地图，Esc 打开「志」。
- 手机：左下摇杆，右下「攻」「闪」和招式按钮，拖动屏幕转视角；横屏竖屏都可以。

## 改内容

- **新地区**：在 `wild_area.gd` 里加一个 `_build_<编号>()`，再加进 `main.gd` 的 `AREAS` 和 `ui.gd` 的地图表。
- **对话**：在 `story.gd` 的 `node()` 里加一条；选项的动作见文件开头的说明。
- **敌人、武学、装备的数值**：改完 `web-version.html` 后运行
  `node godot/tools/extract_web_data.js web-version.html godot/data`
- **不看标题直接进某个地区**（调试用）：`godot --path godot -- --area=bamboo`

## 画质与性能

- 游戏里按 F3（或在暂停菜单里）显示帧率，F2 切换画质。
- 手机用单独的一套设置：阴影更小、不开体积雾和环境光遮蔽、花草更少、灯笼不投影。
- 在电脑上想看手机设置的效果：`godot --path godot --rendering-method mobile -- --phone --quality=1`

## 打包

推送到 `godot` 分支后 `.github/workflows/godot-build.yml` 会导出 Windows、Mac、Linux、安卓，任何一个平台失败整个任务就会失败。

安卓签名：在仓库 Settings > Secrets 里加上以下三项后，会打出正式签名的 release 包；不加则打 debug 包，签名密钥保存在 Actions 缓存里。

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
