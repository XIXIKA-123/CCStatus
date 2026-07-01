# CCStatus

CCStatus is a small macOS status utility for Claude Code.

CCStatus 是一个用于观察 Claude Code 状态的轻量 macOS 工具。

It adds a `CC` item to the menu bar and shows a compact 90x56 floating panel, so you can tell what Claude Code is doing at a glance.

它会在菜单栏添加一个 `CC` 入口，并显示一个 90x56 的悬浮状态面板，让你一眼看出 Claude Code 当前在做什么。

## 功能概览 / What It Shows

CCStatus combines several signals:

CCStatus 会综合以下几类信号：

- Claude Code process detection  
  Claude Code 相关进程检测
- Terminal or editor window title inspection  
  终端或编辑器窗口标题检查
- Claude session file status  
  Claude 会话文件状态
- Claude transcript activity fallback  
  Claude transcript 活动回退判断

It then reduces those signals into a compact status card.

最后，它会把这些信号收敛成一个简洁的状态卡片。

## 状态说明 / Status Meanings

- `Running`: Claude Code is actively working  
  `Running`：Claude Code 正在执行任务
- `Waiting`: Claude Code is blocked on approval or user input  
  `Waiting`：Claude Code 正在等待审批或用户输入
- `Thinking`: reasoning-heavy activity was detected  
  `Thinking`：检测到了偏推理型活动
- `Processing`: non-idle work was detected from session activity  
  `Processing`：从会话活动中检测到非空闲工作
- `Done`: the current task appears complete or idle  
  `Done`：当前任务看起来已经完成或进入空闲
- `Active`: Claude Code is present, but detailed state is limited  
  `Active`：Claude Code 在运行，但可用细节有限
- `Stale`: Claude Code appears stuck or unchanged for too long  
  `Stale`：Claude Code 看起来卡住了，或长时间没有变化
- `Offline`: Claude Code is not running  
  `Offline`：Claude Code 没有运行
- `Unknown`: CCStatus is still collecting enough signal to classify  
  `Unknown`：CCStatus 仍在收集足够的信息来判断状态

The panel color changes with status, and the second line shows how long the current status has lasted.

面板颜色会随着状态变化，第二行会显示当前状态已经持续了多久。

## 菜单功能 / Menu

The menu bar item provides:

菜单栏入口包含以下菜单项：

- `Show / Hide`
- `Request Accessibility Permission`
- `Launch at Login`
- `Quit`

## 运行要求 / Requirements

- macOS 14+
- Swift 6.0
- Claude Code installed and actively used on the same machine  
  需要本机已安装并实际使用 Claude Code

## 权限说明 / Permissions

For the best results, grant Accessibility permission when prompted.

为了获得更好的检测效果，建议在提示时授予 Accessibility 权限。

Why it matters:

为什么需要这个权限：

- Without Accessibility, CCStatus can still detect Claude Code processes  
  没有 Accessibility 权限时，CCStatus 仍然可以检测 Claude Code 进程
- With Accessibility, it can also inspect terminal and editor window titles  
  有了 Accessibility 权限后，还可以读取终端和编辑器窗口标题
- That extra signal improves project name extraction and waiting/running detection  
  这些额外信号会提升项目名提取和 waiting/running 状态判断的准确性

## 源码运行 / Run From Source

```bash
swift run CCStatus
```

This launches the menu bar app directly from SwiftPM.

这会直接通过 SwiftPM 启动菜单栏应用。

## 打包应用 / Build The App Bundle

```bash
./build-app.sh
```

The script will:

这个脚本会：

- build the release binary  
  构建 release 二进制
- create `build/CCStatus.app`  
  创建 `build/CCStatus.app`
- copy `assets/AppIcon.icns`  
  复制 `assets/AppIcon.icns`
- write `Info.plist`  
  写入 `Info.plist`
- apply ad-hoc code signing  
  执行 ad-hoc 签名

After build, you can launch it with:

构建完成后，可以用下面的命令启动：

```bash
open build/CCStatus.app
```

## 项目结构 / Project Layout

```text
.
├── Sources/CCStatus
│   ├── CCStatusApp.swift
│   ├── DashboardViewModel.swift
│   ├── FloatingDashboardView.swift
│   ├── FloatingStatusPanel.swift
│   ├── LaunchAtLoginController.swift
│   └── StatusPollingService.swift
├── Sources/CCStatusCore
│   ├── AccessibilityWindowInspector.swift
│   ├── ActivityHeuristicEngine.swift
│   ├── Models.swift
│   ├── ProcessMonitor.swift
│   ├── SessionFileProbe.swift
│   ├── SessionStore.swift
│   └── TranscriptReader.swift
├── assets/AppIcon.icns
├── build-app.sh
├── Package.swift
└── README.md
```

## 说明 / Notes

- `build/` and `.build/` are generated output and are not source-of-truth  
  `build/` 和 `.build/` 都是生成产物，不是源文件
- The app bundle icon is sourced from `assets/AppIcon.icns`  
  app 图标来自 `assets/AppIcon.icns`
- The project uses Swift Package Manager only; there is no Xcode project checked in  
  该项目只使用 Swift Package Manager，没有提交 Xcode project

## License

MIT
