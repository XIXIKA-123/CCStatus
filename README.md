# CCStatus

macOS 菜单栏小工具，实时显示 Claude Code 的运行状态和会话时长。

A macOS menu bar utility that shows Claude Code session status and elapsed time at a glance.

---

**90×56px 浮动胶囊** · 颜色区分状态 · 自动检测 Claude Code 进程

**90×56px floating capsule** · color-coded by status · auto-detects Claude Code process

| 状态 Status | 颜色 Color |
|---|---|
| Running / Thinking / Processing | 🔵 Blue |
| Waiting (等待输入) | 🟡 Yellow |
| Stale (无变化超10分钟) | 🔴 Red |
| Active / Done | 🟢 Green |
| Offline | ⚪ Gray |

## Run

```bash
swift run ClaudeCodeStatusFloat
```

菜单栏出现 `CC` 图标，点击可显示/隐藏面板、授权辅助功能、设置开机启动。

A `CC` icon appears in the menu bar. Click to show/hide the panel, grant Accessibility permission, or toggle launch at login.

## Build .app

```bash
./build-app.sh
```

生成 `build/ClaudeCodeStatusFloat.app`，可拖入 `/Applications`。

Generates `build/ClaudeCodeStatusFloat.app`, ready to drop into `/Applications`.

## Requirements

- macOS 14+
- Swift 6.0+
- Accessibility permission (optional, improves window/project detection)

## License

MIT
