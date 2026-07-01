# CCStatus

macOS 菜单栏工具，看一眼就知道 Claude Code 在干嘛。

A macOS menu bar utility that tells you what Claude Code is doing at a glance.

---

一个 90×56 的浮动胶囊，通过颜色显示 Claude Code 的实时状态：🔵运行中 · 🟡等待输入 · 🔴无响应 · 🟢空闲/完成 · ⚪离线。

A 90×56 floating capsule. Color tells the status: 🔵Running · 🟡Waiting · 🔴Stale · 🟢Done · ⚪Offline.

## 运行 / Run

```bash
swift run CCStatus
```

## 打包 / Build .app

```bash
./build-app.sh
```

## 要求 / Requirements

- macOS 14+, Swift 6.0

## License

MIT
