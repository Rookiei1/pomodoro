# Pomodoro — 极简专注番茄钟 for iPhone

一款简洁、无干扰的原生 iPhone 番茄工作法计时器，基于 SwiftUI 构建。

## 特性

- **极简专注表盘**：支持「专注 / 短休 / 长休」三阶段切换與自动流转，基于目标结束时间戳秒级校准，锁屏与切后台不丢秒。
- **快捷专注标签**：一键选择「深度工作」「阅读」「学习」「编程」或自定义专注事项。
- **统计与复盘**：实时统计今日番茄数、今日专注分钟、连续专注天数（Streak）与最近 7 天专注时长柱状图。
- **本地优先与隐私**：无广告、无账号、无需联网，支持 JSON 导出备份。

## 构建与测试

工程配置由 [XcodeGen](https://github.com/yonaskolb/XcodeGen) 从 `project.yml` 生成：

```bash
brew install xcodegen
xcodegen generate
open Pomodoro.xcodeproj
```

自动化测试与 TestFlight 发布说明见 [RELEASE.md](RELEASE.md)。
