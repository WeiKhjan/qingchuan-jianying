# 青川剑影 2D · Godot 4 卡通版

《青川剑影》的 Godot 2D 版沿用网页版的剧情和数据，角色、场景、招式与界面都以俯视角绘制。
双爪的五式连击和长兵器的突刺取自 3D 版的动作数据。音效和配乐的来源见 [CREDITS.md](CREDITS.md)。

用 Godot 4.4.1 打开本文件夹即可运行。首次打开会导入音频和字体。

## 现在有什么

- 14 个地区，包括青川镇、竹海、临江渡、唐门和昆仑。临江渡与黑水泽有阵雨，竹海营地入口有狼旗。
- 33 种敌人和首领，16 把兵器，七类连招，33 门武学，12 个门派。
- 商店、装备、残页与秘籍、名声、任务志、世界地图、九个结局。
- 存档位于 Godot 用户目录的 `qcjy_save_v1.json`。文件写入后校验，保留上一份有效存档为 `.bak`。
  标题页可恢复备份。恢复或重开前会另存损坏的原件。遇到更高版本或无法读取的存档时停止写入。

## 江湖地标

14 个地区各有一处地标。按 M 打开江湖地图可查看当地地标的名字，小地图上的青色菱形标出它的位置。比如在青川镇找七星灯井，在临江渡看赤风舟。断碑谷的碑文会在日落时逐字暗下。

在 Linux 上用 Godot 4.4.1 导入项目后，可从仓库根目录运行以下命令，分别截取各地的入口和地标。

```bash
out=$(mktemp -d)
XDG_DATA_HOME="$out/data" QC2D_DISPOSABLE=1 QC_LANDMARKS=1 QC2D_SHOTS="$out" \
  godot --path godot2d --fixed-fps 60 --resolution 1280x720 res://tests/review2d.tscn
echo "$out"
```

## 试招

1. 在青川镇找铁匠阿虎，花 120 两买精铁爪。刺客也可能掉落。柳青萝的两条剧情路线都能获得血蝎爪。
2. 走到铁铺南边的红靶木桩前，按住攻击打完整套连招。双爪第五重的收势击中敌人时回复气血。
3. 遇到金色双线预警，在对手即将命中时迎面攻击可拼招。红色斜纹范围要翻滚躲避。首领血条下会提示应对方式。
4. 打出木桩收势、拼招和身法后，首次完成该类兵器的试招可得一份金创药和八点心得。在「志 → 江湖志」查看进度。

## 结构

| 文件 | 作用 |
| --- | --- |
| `scripts/main.gd` | 搭起画面（世界视口、镜头、光照层、界面层），建造 14 个地区，人物、出口、触发点、赶路、输入、主循环 |
| `scripts/combat.gd` | 战斗：主角的连招、翻滚与「身法」、33 门武学、敌人的行动和出招、暗器、毒、掉落、升级（`main.gd` 继承它） |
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
| `tests/` | 自动测试：校验存档、战斗、场景和操作，生成横竖屏截图 |

世界按屏幕的真实分辨率画（最多约 240 万像素；描边另加柔边抗锯齿），界面按 960×540 排版后缩放；镜头的远近在 `main.gd` 的 `ZB`。

## 操作

- 默认按键为 WASD 或方向键移动，J 出招（按住连击），K 或空格翻滚，U I O L 施展武学，H 用药，Q 换兵器，R 锁定或解锁，E 交谈，M 地图，Esc 打开「志」，F 全屏。
- 手机上拖动左侧摇杆，点右下角「攻」「闪」「药」「锁」和四个招式按钮。靠近人物时「攻」变为「谈」。点小地图打开世界地图。
- 在「志 → 设置」可切换触屏按钮的位置，调大正文，关闭受击闪光、镜头晃动、风雨或特写。选择操作后按字母键即可改键，已占用的按键会互换，Esc 取消。键位单独保存在 `user://keys.cfg`。
- F3 显示每秒帧数、最近一秒的第 95 百分位帧耗时、世界渲染比例与场上敌人数。请在目标设备上实测。

## 测试

在仓库根目录运行以下命令。脚本会创建独立的临时用户目录并打印日志位置，原有存档不受影响。

```sh
godot --headless --path godot2d --import
bash godot2d/tools/check_2d.sh
# Linux 有 Xvfb、xauth、Mesa 和 Python 3 时，还可执行带截图的完整检查
bash godot2d/tools/check_2d.sh --shots
```

自动检查包括存档确认与恢复、墙体遮挡、武器朝向和距离、锁定、练习奖励、设置和 14 个地区。
战斗测试会逐项运行所有武学的第一、五、十重，以及各把兵器和敌人。带截图时还会验证十二个 PNG 文件的完整性和尺寸。
截图中的首领招式和装备为测试场景预设。构图、动画衔接、设备性能和实际触控体验仍需人工检查。
可用环境变量 `GODOT` 指定引擎路径，用 `QC2D_SHOTS` 指定截图输出目录。

## 改内容

- **数值、地区数据**：2D 专用的双爪等扩展放在 `scripts/data.gd`，动作由 `godot/tools/bake_poses2d.gd` 烘焙。基础数据 `scripts/data_gen.gd` 是用 `tools/extract_data.js` 从当前的 `web-version.html`
  一次性导出的（脚本里按行号取代码，网页版改动后要先对好行号）。
- **对话**：在 `scripts/dlg.gd` 里改，一个函数 `d_<名字>()` 就是一段对话。
- **加了新的中文字**：运行 `python3 godot2d/tools/subset_fonts.py <字体文件夹>`，
  文件夹里要有 `NotoSansSC-500.ttf`、`NotoSansSC-700.ttf` 和 `MaShanZheng.ttf`。

## 打包

`export_presets.cfg` 里有 Windows、macOS、Linux、安卓和网页五个导出设置，导出时不带 `tools/` 和 `tests/`。
使用兼容渲染器（GL Compatibility）。

推送 2D 相关改动到 `main` 或 `claude/godot-2d` 后，`.github/workflows/godot2d-web.yml` 先执行带截图的完整检查，再运行以下任务。

- 打包网页版并发布到 Cloudflare Pages（https://qingchuan-jianying-2d.pages.dev）。手机上点「新的江湖」会自动全屏；
  iPhone 的 Safari 不支持网页全屏，用「添加到主屏幕」打开即是全屏。
- 打包 Windows、Mac、Linux 和安卓 APK，放到 GitHub 的「godot2d-preview」预发布版里供下载。
  设置了 `ANDROID_KEYSTORE_BASE64` 等密钥时 APK 用正式签名，否则用缓存里固定的调试签名。

本地打网页版：`GODOT=/path/to/godot tools/web_build.sh`（在 `godot2d/` 里运行，输出到 `../build2d/site`）。
