# 青川剑影 · Godot 4 项目

用 Godot 4.6 打开本文件夹即可运行（第一次打开会导入素材，需要几分钟）。

## 结构

| 文件 | 作用 |
| --- | --- |
| `scripts/main.gd` | 载入当前地区、主角、镜头、光照和界面（暂停菜单、提示、帧率） |
| `scripts/game.gd` | 自动加载 `Game`：存档、数据表、全局信号、碰撞层 |
| `scripts/quality.gd` | 自动加载 `Q`：画质三档，手机和电脑各一套，帧率低时自动降档 |
| `scripts/controls.gd` | 自动加载 `Controls`：键盘、鼠标、手柄的按键 |
| `scripts/actor.gd` | `Actor`：所有能挨打的东西（主角、敌人、木桩）的血量和受击 |
| `scripts/hero.gd` | 主角：移动、三段剑招、翻滚 |
| `scripts/area.gd` | `GameArea`：地区的基类 |
| `scripts/town.gd` | 青川镇 |
| `scripts/npc.gd` | `Npc`：镇民（编号、名字、台词） |
| `scripts/dummy.gd` | 武馆木桩，可以练剑 |
| `scripts/wuxia_body.gd`, `kit.gd`, `fx.gd` | 人物服装、建模工具、飘字 |
| `data/*.json` | 从网页版导出的武学、兵器、装备、敌人数据 |

## 接下来移植时

- **新地区**：新建脚本继承 `GameArea`，在 `build()` 里搭场景并设置 `spawn`，再加进 `main.gd` 的 `AREAS`。
- **敌人**：继承 `Actor`，`team = "foe"`，数值读 `Game.enemies[编号]`。主角的剑已经会打中所有别队的 `Actor`。
- **武学**：数值在 `Game.skills`，冷却和内力消耗沿用网页版字段（`cd`、`q`）。
- **更新数据表**：改完 `web-version.html` 后运行
  `node godot/tools/extract_web_data.js web-version.html godot/data`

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
