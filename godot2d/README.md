# 青川剑影 2D · Godot 4 卡通版

《青川剑影》的 2D 卡通画版本：剧情、地区、人物、武学、装备、任务和结局都与网页版
（仓库根目录的 `web-version.html`）一样，只是画面换成了俯视角的 2D 卡通画：圆润的造型、深色描边、左上方来光的明暗。
音效和配乐与 3D 的 Godot 版本（`godot/`）相同。

用 Godot 4.4 或更新的版本打开本文件夹即可运行（第一次打开会导入音频和字体，需要一点时间）。

## 现在有什么

- 八个地区：青川镇、竹海、武当山、黑水泽、断碑谷、临江渡、少林寺、峨眉后山，各有自己的地面、建筑、草木、灯火和雾气。
- 21 种敌人和首领（含精英、出招预警、首领登场特写），六类兵器的连招，25 门武学（第四、第五、第七、第十重的变化），八个门派。
- 全部剧情对话、商店、装备、残页与秘籍、名声、任务志、世界地图、九个结局、存档。
- 界面：血条内力条、任务提示、正邪条、小地图、首领血条、连击、伤害飘字、屏幕外敌人箭头、新手提示，
  手机上的摇杆和「攻」「闪」「药」四个招式按钮；横屏竖屏都可以。
- 人物、建筑、草木和招式光效全部由代码画成（圆角造型、描边和明暗），没有图片素材（图标除外）。

## 结构

| 文件 | 作用 |
| --- | --- |
| `scripts/main.gd` | 搭起画面（世界视口、镜头、光照层、界面层），建造八个地区，人物、出口、触发点、赶路、输入、主循环 |
| `scripts/combat.gd` | 战斗：主角的连招、翻滚与「身法」、25 门武学、敌人的行动和出招、暗器、毒、掉落、升级（`main.gd` 继承它） |
| `scripts/ui.gd` | 界面：HUD、触屏按钮、对话框、志（江湖志、武学、装备、人物、设置）、世界地图、标题、战败、结局 |
| `scripts/game.gd` | 自动加载 `G`：存档、属性、装备、武学重数、名声、任务志、结局 |
| `scripts/dlg.gd` | 自动加载 `Dlg`：全部对话 |
| `scripts/data.gd`, `data_gen.gd` | 自动加载 `D`：从网页版导出的数据表（武学、兵器、装备、敌人、地区）和剧情条件 |
| `scripts/audio.gd` | 自动加载 `A`：音效和配乐，用 `assets/audio` 里的录音（出处见 `CREDITS.md`）；钟声、升级和警示音由代码生成；战斗和首领战会切换配乐 |
| `scripts/chara.gd` | 卡通人物：服装、发型、帽子、兵器、出招姿势、受击、倒地 |
| `scripts/prop.gd` | 卡通景物：树、竹、岩石、房屋、牌坊、灯笼、篝火、碑、船…… |
| `scripts/fx.gd` | 招式光效、预警范围、粒子、暗器 |
| `scripts/glow.gd` | 灯火、萤火、飘雪、花瓣和雾气（叠加发光） |
| `shaders/ground.gdshader` | 地面：草地、泥路、石板、水面、木板 |
| `tools/extract_data.js` | 从 `web-version.html` 导出数据表（生成 `scripts/data_gen.gd` 用） |
| `tools/subset_fonts.py` | 把中文字体裁成游戏用到的字 |
| `tests/` | 自动测试：跑一遍剧情和八个地区并截图，逐一施展 25 门武学、每把兵器和每种敌人 |

世界按屏幕的真实分辨率画（最多约 240 万像素；描边另加柔边抗锯齿），界面按 960×540 排版后缩放；镜头的远近在 `main.gd` 的 `ZB`。

## 操作

- 电脑：WASD 移动，J 出招（按住连击），K 或空格翻滚，U I O L 四个招式，H 金创药，Q 换兵器，E 交谈，M 地图，Esc 打开「志」，F 全屏。
- 手机：左边拖动移动，右下「攻」（靠近人物时变成「谈」）、「闪」、「药」和招式按钮；点小地图打开世界地图。

## 测试

```
godot --path godot2d res://tests/test_play.tscn    # 剧情、八个地区、战斗、菜单、地图，截图在 tests/shots/
godot --path godot2d res://tests/test_all.tscn     # 25 门武学 × 三个重数、每把兵器、每种敌人
godot --path godot2d res://tests/test_arts.tscn    # 每门武学第十重的截图
godot --path godot2d res://tests/test_chars.tscn   # 所有人物四个方向的样子
```

## 改内容

- **数值、地区数据**：在 `scripts/data_gen.gd` 里直接改。这个文件是用 `tools/extract_data.js` 从当前的 `web-version.html`
  一次性导出的（脚本里按行号取代码，网页版改动后要先对好行号）。
- **对话**：在 `scripts/dlg.gd` 里改，一个函数 `d_<名字>()` 就是一段对话。
- **加了新的中文字**：运行 `python3 godot2d/tools/subset_fonts.py <字体文件夹>`，
  文件夹里要有 `NotoSansSC-500.ttf`、`NotoSansSC-700.ttf` 和 `MaShanZheng.ttf`。

## 打包

`export_presets.cfg` 里有 Windows、macOS、Linux、安卓和网页五个导出设置，导出时不带 `tools/` 和 `tests/`。
用的是兼容渲染器（GL Compatibility），网页和老手机都能跑。

推送到 `main` 或 `claude/godot-2d` 时，`.github/workflows/godot2d-web.yml` 会自动：

- 打包网页版并发布到 Cloudflare Pages（https://qingchuan-jianying-2d.pages.dev）。手机上点「新的江湖」会自动全屏；
  iPhone 的 Safari 不支持网页全屏，用「添加到主屏幕」打开即是全屏。
- 打包 Windows、Mac、Linux 和安卓 APK，放到 GitHub 的「godot2d-preview」预发布版里供下载。
  设置了 `ANDROID_KEYSTORE_BASE64` 等密钥时 APK 用正式签名，否则用缓存里固定的调试签名。

本地打网页版：`GODOT=/path/to/godot tools/web_build.sh`（在 `godot2d/` 里运行，输出到 `../build2d/site`）。
