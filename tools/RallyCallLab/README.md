# RallyCallLab 0.3.0

适用于时光服 Camelot 16001。可独立运行，无需安装 RallyCall，不会替换全局字体。

## 从源码准备探针

在本目录使用 Python 3.9 或更高版本执行 `python3 tools/fetch_font.py`。脚本下载文楷 1.530 并核对 SHA-256。已有字体只校验，不覆盖。离线时可把相同版本的字体放入 `Fonts/WenKai.ttf` 再运行校验。

将 `RallyCallLab.toc`、`Lab.lua`、`Perf.lua`、`Panel.lua` 和包含字体与许可证的 `Fonts/` 复制到游戏的 `Interface/AddOns/RallyCallLab/`。不要把整个仓库复制到游戏里。报告和游戏保存数据只留在本机，导出时建议使用本目录下的 `reports/`。

修改正式插件的控件尺寸后，同步核对 `Lab.lua` 中的真实布局样本，保持压力样本的对照条件。运行 `lua5.1 tests/smoke.lua` 验证探针与性能诊断流程。

## 对照流程

1. 输入 `/rclab run` 运行真实布局，等「样本完成」，再输入 `/rclab stress` 运行极限压力。也可使用底部同名按钮。字体对照跟随最近启动的模式。运行中不要改动显示设置。每批为 5 种配置、6 档局部缩放和 8 个合成场景。切换「字体对照」可看字形，「像素对照」检查边框与图标。字体配置包括游戏当前标准路径、GameFontNormal、霞鹜文楷、可选的 RurutiaSuite 字体和 ARKai_C。未安装 RurutiaSuite 时会跳过 48 项，不需要为此另装插件。
2. 若已安装 RallyCall，打开实际列表再输入 `/rclab scan`。橙色表示滚动区域内或外的截断候选，正常省略也会标记。移动窗口后需要重新检测，关闭 Lab 清除标记。`/rclab check` 只记录当前快照，附带已加载的原生招募编辑区宽度与滚动范围，不打开 Lab。无需发布或更新招募。
3. 报告页只显示最近结果。用 `/reload` 或正常退出保存最近 20 份到 WTF/Account/对应账号/SavedVariables/RallyCallLab.lua。报告不含聊天、队员名或正文，不自动上传。分享时仅提供该文件，避免分享整个 WTF 或包含账号的路径。可在源码目录运行 `python3 tools/read_reports.py 输入文件 输出目录` 提取去重后的文本和 CSV。
4. Windows 对照优先用相同游戏版本、语言和同一份 Lab，先按原设置跑一批，再尽量匹配 Mac 的 2 px/UI 单位。对比内置文楷的同一字号和局部缩放；游戏路径同名不保证文件相同。请注明是否自行替换了游戏字体。只有像素对照页面的局部截图可用于比较清晰度。

## 可选性能诊断（按需观测）

`Perf.lua` 提供独立、按需启停的轻量游戏性能观测，不依赖也不修改正式插件代码。待机时不会挂载 `OnUpdate`。全程不调用强制 GC，不修改 `scriptProfile` 或任何用户设置。

### 常用命令

- `/rclab perf`：打开实验室并切换到「性能诊断」页，查看当前观测状态与可用 API 能力。
- `/rclab perf start [阈值ms] [阶段]`：按需启动观测并记录初始基线快照（不打开实验室窗口）。默认尖峰阈值 `33.3ms`，例如 `/rclab perf start 50 基线`。
- `/rclab perf mark [阶段名]`：在运行中记录阶段快照，统计上一阶段帧数、均帧/峰值、尖峰次数、RallyCall 与 Lab 内存变化及可用 CPU 指标。
- `/rclab perf stop [阶段名]`：立即卸载 `OnUpdate`、记录结束快照并保存完整报告到 `RallyCallLabDB`。
- `/rclab perf snap [阶段名]`：仅采集单次即时快照，不启动 `OnUpdate`，不打开实验室窗口。
- `/rclab perf status`：查看当前观测状态或待机提示，不触发内存/CPU 统计接口。

### 建议观测流程

1. 先保持 RallyCall 关闭，运行 `/rclab perf start`（或在「性能诊断」页点击「开始观测」后立即关闭实验室窗口，减少自身绘制干扰）。
2. 待机 10–15 秒后执行 `/rclab perf mark 待机`。
3. 打开 `/rally` 并执行待验证操作（切换活动、手动/自动刷新、滚动、筛选、打开招募等），每个节点执行 `/rclab perf mark <阶段名>`。
4. 关闭 RallyCall 静置片刻，执行 `/rclab perf stop`。
5. 在「报告」页查看结果，或 `/reload` 后用 `python3 tools/read_reports.py 输入文件 输出目录` 导出 `perf-*.txt`。

### 性能指标与边界

- **内存**：仅在 `start`/`mark`/`stop`/`snap` 阶段边界调用 `UpdateAddOnMemoryUsage` 与 `GetAddOnMemoryUsage`（不在每帧 `OnUpdate` 中轮询），同时输出 `RallyCall` 与 `RallyCallLab` 内存及阶段差值。API 缺失或不可用时自动降级为 `不可用`。
- **可用 CPU**：优先只读检测 `C_AddOnProfiler`（若客户端提供且启用）；旧版 `UpdateAddOnCPUUsage`/`GetAddOnCPUUsage` 仅在用户已手动开启 `scriptProfile` 时读取，绝不自动改写 CVar。如需旧版累计 CPU 耗时，可自行在游戏内 `/console scriptProfile 1` 后 `/reload`，测完后改回 `0` 并 `/reload`。两者均不可用时报告仍正常记录内存与帧时间尖峰。
- **帧时间与尖峰**：仅在观测运行期间通过单帧 `OnUpdate` 以 O(1) 计数统计总帧数、均帧、最小/最大帧时间、`>=33.3ms` / `>=50ms` / `>=100ms` 分档以及自定义阈值尖峰明细（附时间戳、所属阶段与 `RallyCallPanel` 可见状态）。每次阶段快照若触发内存/CPU 查询，会自动跳过紧随其后的 1 帧，避免把探针自身采样耗时误计为游戏尖峰。
- **容量与隐私**：单次会话最多保留 40 条阶段快照与 40 条尖峰明细（总计数与全局峰值仍完整统计），报告仅保存性能数值与阶段标签，不含玩家名、聊天或招募正文。

## 结果边界

overflow 为严格样本违反宽高限制或发生截断，review 表示长文本可能需要省略，skip 为无法测量。真实布局按普通小队列表的队长名 118 和两行说明 353 × 34 测量。压力模式只把两者收窄至 90 和 140，保留相同文本。报告里 truncated 为客户端截断标记，drawnH 为文字高度。悬浮提示需要在 RallyCall 列表上单独核对完整姓名和说明。合成场景不等于真实列表。测量依赖当前客户端，不能自动判断观感。切换分辨率或游戏 UI 缩放会中止当前批次。源码测试使用 Lua 5.1 执行 tests/smoke.lua，仅验证模拟流程。

Fonts/WenKai.ttf 是未修改的 [LXGW WenKai Regular](https://github.com/lxgw/LxgwWenKai)，许可见 Fonts/OFL.txt。其他字体只引用游戏或已有插件资源，未包含在包中。
