# 开发与打包

[English](DEVELOPMENT.md) · [返回集结号](../README.zh-CN.md)

## 按需构建 SoaringUI

首次运行测试前，先将 [SoaringUI](https://github.com/SoaringLabs/SoaringUI) 切换到 `SoaringUI.lock` 中的 revision，再运行 `python3 scripts/soaring_ui.py /path/to/SoaringUI`。打包时若缺少运行库，也可自动从同级 SoaringUI 目录或环境变量 `SOARINGUI_ROOT` 指向的目录构建。

`SoaringUI.json` 声明组件和纹理。生成的 `SoaringUI.lua` 放在 TOC 同级供本地测试，不纳入 Git。正式包和开发包都包含它，复用根目录的纹理和许可证，玩家无需额外安装。

当前内嵌 SoaringUI 1.2.0。升级时将相邻的 SoaringUI 仓库切换到目标版本，在 RallyCall 根目录执行 `python3 ../SoaringUI/scripts/soaringui.py upgrade . --dry-run` 预览差异，确认后将 `--dry-run` 换为 `--pin`。同步更新 `tests/run.lua` 的运行库版本断言，一起提交组件清单和锁文件，重新验证正式包与开发包。生成的 Lua 不提交。

设置抽屉用 `DS.transition` 同步控制遮罩和面板进度。面板宽 458，滑动距离 18。活动规则选择菜单会伸出页面，继续用宿主的 Surface 容纳它，避免被 Drawer 裁切。遮罩背景独立处理透明度预览。

使用 Lua 5.1 运行 `lua5.1 tests/run.lua` 验证功能，运行 `lua5.1 tests/run.lua . perf` 检查控件复用、成员读取、战斗及休眠行为。后者使用模拟时钟和客户端接口，实际耗时与内存需在游戏中测量。

运行 `python3 tests/test_package.py` 检查打包隔离。两种构建都不包含[独立测试探针 RallyCallLab](../tools/RallyCallLab/README.md)。

| 构建 | 命令 | 输出 |
| --- | --- | --- |
| 正式版 | `python3 scripts/package.py` | `dist/RallyCall-<版本>.zip` |
| 开发版 | `python3 scripts/package.py --dev` | `dist/dev/RallyCall-<版本>-dev.zip` |

对外分发只用正式版。它跟随客户端语言，优先显示游戏提供的活动名，缺失时使用内置翻译。两个版本共用插件目录和设置，同一时间只安装一个。正式版忽略已有的开发设置。

开发版在登录时读取语言测试设置。以下命令分别开启英文模拟预览、恢复跟随客户端，每次只执行一行。预览只替换插件展示的已知名称，游戏 API 和玩家原文保持不变。

```lua
/run RallyCallDB.devLocale="enUS"; RallyCallDB.apiPreview="enUS"; ReloadUI()
/run RallyCallDB.devLocale=nil; RallyCallDB.apiPreview=nil; ReloadUI()
```

解压后用 `lua5.1 tests/run.lua <插件目录> release` 验证正式版忽略开发设置，或用 `lua5.1 tests/run.lua <插件目录> preview` 验证开发版。新增正式 Lua 模块时，同步更新 TOC、打包脚本和打包测试中的模块清单。

## GitHub 和 CurseForge 发版

新建或修改 Release 前，先读[发版流程](releases/README.md)和[双语模板](releases/template.md)。将示例版本替换为目标版本，运行 `python3 scripts/release_notes.py docs/releases/vX.Y.Z.json`。核对英文和简体中文内容后，在 GitHub 使用生成的标题和正文发布。

CurseForge 文件的 Display Name 只填 `curseforge-display-name.txt` 生成的版本号，例如 `v0.1.3`。功能说明放在双语更新日志里。
