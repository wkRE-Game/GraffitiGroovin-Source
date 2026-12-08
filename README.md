# Friday Night Funkin': Graffiti Groovin' v2.0.0 — Reverse-Engineered Source & Mobile Port

基于 **Psych Engine `0.5.2h`** 对 `Graffiti Groovin' v2.0.0` 进行 1:1 逆向还原的完整源码工程，并新增了完整的 **Android / 移动端触屏移植**、**GLSL ES 1.00 着色器兼容**与 **Android 15 ARM64 LuaJIT 适配**。

---

## 主要特性 / Features

- **1:1 逆向还原**：完整复现 Week 1 / Week 2（`Beat-it`、`Rushdown`、`Freakpunk` 等）、剧情/自由游玩界面、画廊（Art Gallery）、过场动画（hxvlc）、自定义血条与战斗闪避/攻击系统、修复 Mora 翻转 `FlxAnimate` 滑步问题。
- **移动端触屏移植（Mobile & Touch Port）**：
  - 全菜单触控支持（标题页、主菜单、剧情模式、自由游玩、画廊、制作人员、设置菜单与子界面）。
  - **Hitbox 布局**：支持将闪避条设置在 Hitbox **上方**或**下方**（可在 `Options -> Mobile and Touch` 切换）。
  - **Official 官方布局**：底部 4 键布局，中间内置圆形半透明白底 + 纯白 Skarlet 闪避/攻击预告动画按键，在战斗提示阶段提前播放对应动作。
  - **右上角暂停按钮**：PC / 移动端及所有操作模式下常驻可用。
- **Android 深度优化**：
  - 全部 `.frag` 与 `.hx` 着色器适配 **GLSL ES 1.00**。
  - 默认开启 GPU 纹理缓存（`cacheOnGPU`）与状态切换安全内存回收。
  - 采用支持 Android 15 64 位地址空间的 `AnDevGo/linc_luajit_largs`。
  - 支持高 DPI（`allow-high-dpi="true"`）与 6 档分辨率桌面图标。

---

## 环境要求 / Requirements

### 1. Haxe 版本
- **Haxe**: **`4.3.7`**（[官方下载](https://haxe.org/download/version/4.3.7/)）

### 2. 需要安装的 Haxelib 依赖库

| 库名 (`haxelib`) | 版本 / 来源 | 备注 |
| :--- | :--- | :--- |
| `lime` | **`8.3.0`** | 核心构建框架 |
| `openfl` | **`9.5.0`** | 渲染与资源系统 |
| `flixel` | **`5.8.0`** | HaxeFlixel 引擎 |
| `flixel-addons` | **`3.2.3`** | Flixel 扩展组件 |
| `flixel-ui` | **`2.6.5`** | 编辑器 UI 组件 |
| `flxanimate` | **`git`** (`https://github.com/Dot-Stuff/flxanimate`) | Commit: `768740a56b26aa0c072720e0d1236b94afe68e3e` |
| `hxvlc` | **`2.2.4`** | MP4 过场视频播放（libVLC） |
| `hscript` | **`2.7.0`** | HScript 脚本支持 |
| `hxcpp` | **`4.3.2`** | C++ 编译后端 |
| `format` | **`3.8.0`** | 数据格式依赖 |
| `hxp` | **`1.3.2`** | Lime 构建脚本依赖 |
| `tjson` | **`1.4.0`** | 宽松 JSON 解析 |
| `noisehx` | **`0.0.1`** | 柏林噪声（镜头晃动，[madhoe/noisehx](https://github.com/madhoe/noisehx)） |
| `discord_rpc` | **`git`** (`https://github.com/Aidan63/linc_discord-rpc`) | 仅桌面端，Commit: `2d83fa863ef0c1eace5f1cf67c3ac315d1a3a8a5` |
| `linc_luajit` | **`git`** (`https://github.com/AnDevGo/linc_luajit_largs`) | **Android 15 ARM64 必须使用此分支**，Commit: `77bd5697c752e9edaac0e3ab5b215945da84aa99` |

---

## 快速安装依赖 / Setup

### 方式 A：使用 `hmm` 一键安装（推荐）
仓库根目录已附带 [`hmm.json`](./hmm.json)：
```bash
haxelib install hmm
haxelib run hmm setup
hmm install
```

### 方式 B：手动通过 `haxelib` 安装
```bash
haxelib install lime 8.3.0
haxelib install openfl 9.5.0
haxelib install flixel 5.8.0
haxelib install flixel-addons 3.2.3
haxelib install flixel-ui 2.6.5
haxelib install hxvlc 2.2.4
haxelib install hscript 2.7.0
haxelib install hxcpp 4.3.2
haxelib install format 3.8.0
haxelib install hxp 1.3.2
haxelib install tjson 1.4.0
haxelib install noisehx 0.0.1

haxelib git flxanimate https://github.com/Dot-Stuff/flxanimate main 768740a56b26aa0c072720e0d1236b94afe68e3e
haxelib git discord_rpc https://github.com/Aidan63/linc_discord-rpc master 2d83fa863ef0c1eace5f1cf67c3ac315d1a3a8a5
haxelib git linc_luajit https://github.com/AnDevGo/linc_luajit_largs main 77bd5697c752e9edaac0e3ab5b215945da84aa99

haxelib run lime setup
```

> [!IMPORTANT]
> **`AnDevGo/linc_luajit_largs` 编译补丁说明（重要）**：
> 上游 `linc_luajit_largs`（`77bd5697`）存在两处小语法问题，安装后需手动修正两处即可通过 Windows / Android 编译：
> 1. **`source/llua/Lua.hx`**（约第 232–247 行）：
>    - 将 `public function remove_callback(...)` 改为 `public static function remove_callback(...)`。
>    - 将 `register_hxtrace` 中缺失的 `print_function` 调用替换为 `Lua.init_callbacks(l);`。
> 2. **`project/luajit/include/lua.h`**：
>    - 删除第 14–35 行（位于 `typedef struct lua_State` 之前的占位 `hx_trace` / `printlib` / `register_hxtrace_*` 声明）以及第 102–107 行重复定义的 `static const struct luaL_Reg printlib []`。
> 3. 若使用项目本地 `.haxelib/` 仓库而非全局仓库，注意检查 `project/Build.xml` 中 `${haxelib:linc_luajit}` 是否能正确解析到本地目录。

---

## 编译说明 / Building

### Windows（64 位）
需安装 **Visual Studio 2022 Build Tools**（勾选「使用 C++ 的桌面开发」与 Windows SDK）：
```bash
haxelib run lime build windows
```
输出目录：`export/release/windows/bin/GraffitiGroovin.exe`

### Android（APK，支持 `arm64-v8a` / `armeabi-v7a`）
推荐环境：
- **JDK**: JDK 17（例如 Eclipse Adoptium Temurin 17）
- **Android SDK**: API Level `33`（Android 13）
- **Android NDK**: **`21.4.7075529`**（已在 `Project.xml` 中配置 Gradle `8.13` + AGP `8.12.0`）

先通过 `lime setup android` 配置 SDK / NDK / JDK 路径，然后生成本地签名证书（`.keystore` 已加入 `.gitignore`，请自行生成）：
```bash
keytool -genkeypair -v -keystore graffiti-release.keystore -alias graffiti -keyalg RSA -keysize 2048 -validity 10000 -storepass graffiti -keypass graffiti
```
执行正式版构建：
```bash
haxelib run lime build android
```
输出路径：`export/release/android/bin/app/build/outputs/apk/release/GraffitiGroovin-release.apk`

> 如果仅需编译 Debug 包测试，可直接运行 `haxelib run lime build android -debug`（无需 `.keystore`）。

---

## 致谢 / Credits

- **Graffiti Groovin' Original Team** — 原版 Mod 美术、音乐、谱面与核心玩法
- **Shadow Mario & Psych Engine Team** — Psych Engine `0.5.2h` 引擎底座
- **AnDevGo / MAJigsaw77** — [`linc_luajit_largs`](https://github.com/AnDevGo/linc_luajit_largs) / `hxluajit` / `hxvlc`
- **PARevamped / Crossed Out NM** — 移动端触屏布局与闪避按键交互参考
