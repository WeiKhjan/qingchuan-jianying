# 青川剑影 · Qingchuan: Shadow of the Sword

这个仓库里有三个版本 · Three versions live in this repository:

| 版本 Version | 文件夹 Folder | 在线试玩 Play in the browser | 下载 Downloads |
|---|---|---|---|
| 3D 版（Godot 4，主版本 · the main one） | [`godot/`](godot/) | https://qingchuan-jianying.aitomate.it.com | [Releases → godot-preview](../../releases/tag/godot-preview)（Windows / Mac / Linux / Android） |
| 2D 版（Godot 4） | [`godot2d/`](godot2d/) | https://qingchuan-jianying-2d.pages.dev | [Releases → godot2d-preview](../../releases/tag/godot2d-preview) |
| 经典网页版 · Classic (three.js) | `www/` | https://classic.qingchuan-jianying.pages.dev | 见下文 · see below |

3D 版的说明在 [`godot/README.md`](godot/README.md)，素材与音乐的出处在 [`godot/CREDITS.md`](godot/CREDITS.md)。

---

## 经典版 · 手机 App 项目

这是游戏《青川剑影》的手机 App 版本（Capacitor 9）。游戏完全离线运行：three.js 和马善政书法字体都已打包在 `www/` 里。

- `www/` 游戏本体（App 里实际加载的页面）
- `web-version.html` 网页版原文件；改游戏就改这个
- `android/` Android Studio 项目
- `ios/` Xcode 项目
- `.github/workflows/android-apk.yml` 推到 GitHub 后自动打包安卓安装文件（APK）

## 安卓：生成安装文件

**方法一：GitHub 自动打包（不用装任何软件）**
1. 把整个文件夹上传到一个 GitHub 仓库（可设为私有）。
2. 打开仓库的 Actions 页面，等 "Build Android APK" 跑完（约 5 到 10 分钟）。
3. 在那次运行的页面底部下载 `qingchuan-jianying-apk`，解压得到 `app-debug.apk`。
4. 把 APK 传到安卓手机上点开安装（第一次需要允许"安装未知来源应用"）。

**方法二：Android Studio**
1. 安装 Node.js 24 和 Android Studio。
2. 在本文件夹运行：`npm install`，然后 `npx cap sync android`，再 `npx cap open android`。
3. 在 Android Studio 里点 Build > Build APK(s)，或直接接上手机点 Run。

## iPhone

需要一台 Mac 和 Xcode：
1. `npm install`，`npx cap sync ios`，`npx cap open ios`。
2. 在 Xcode 的 Signing 里选你的 Apple ID，接上 iPhone 点 Run。免费 Apple ID 装的版本 7 天后要重新安装；要上 TestFlight 或 App Store 需要 Apple 开发者计划（每年 99 美元）。

## 上架商店前

- 把 `capacitor.config.json` 里的 `appId`（现在是 `app.qingchuan.jianying`）改成你自己的域名倒写，例如 `com.你的公司.qingchuan`，改完再 `npx cap sync`。
- Google Play 需要开发者账号（一次性 25 美元）和一个正式签名密钥；现在打出来的是调试版 APK，只适合自己和朋友安装测试。

## 修改游戏后更新 App

```
python3 tools/make_www.py web-version.html www/index.html
npx cap sync
```

## 授权

- three.js：MIT（`www/three-LICENSE.txt`）
- 马善政字体 Ma Shan Zheng：SIL Open Font License 1.1（`www/fonts/OFL-LICENSE.txt`）
- 人物身体与动作：Quaternius《Universal Animation Library》Standard，CC0 1.0 公共领域（Models by @Quaternius，`www/mann-LICENSE.txt`）。`mann.glb` 是精简后的版本（18 个动作），须与 `web-version.html` 放在同一文件夹。
- three.js GLTFLoader：MIT（同 three.js）
- 游戏内容、角色和故事均为原创。
