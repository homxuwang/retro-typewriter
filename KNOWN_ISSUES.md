# KNOWN_ISSUES.md — 已知问题、环境限制与待核查事项

> 最后更新：2026-12-06（Phase 6 — v1.1.0 商业化与进阶体验就绪）

---

## 1. 环境与工具链限制

| ID | 级别 | 描述 | 影响范围 | 缓解 / 解决路径 |
|---|---|---|---|---|
| **KI-001** | 高（环境约束） | 当前云端沙箱为 Ubuntu 24.04 Linux，未安装 Xcode、Swift SDK 或 iOS Simulator，无法在当前容器本地执行 `xcodebuild` / XCTest / XCUITest / Instruments / StoreKit 真机沙箱。 | 真机手感、Instruments 性能审计、StoreKit 沙箱与 TestFlight 签名归档 | 已通过 GitHub Actions `macos-15` CI（Xcode 16.4，Run `#47718592541`）完成 0 警告 **38/38 单测 + 3/3 端到端 XCUITest + Release Generic iOS 编译**全绿验证；真机实测与签名上传由开发者在本机 Mac 完成。 |
| **KI-008** | 低（上架前置配置） | StoreKit 2 线上商品 `com.homxuwang.retrotypewriter.pro.lifetime` 与可选 iCloud CloudKit 容器需在 Apple Developer / App Store Connect 后台创建并绑定至正式 Team 签名后方可线上交易/跨设备同步。 | v1.1.0 正式发布前配置 | 本机 Xcode 可直接将 Scheme 的 StoreKit Configuration 指向 `RetroTypewriter/Resources/RetroTypewriter.storekit` 无网零账号测试完整购买/恢复/退款流程；CloudKit 默认关闭（Local-First）。 |
| **KI-006** | 已解决 | GitHub 账号邮箱验证完成，`git push` 403 限制已解除，CI 流水线持续绿灯通过。 | — | 已关闭（2026-12-01）。 |

---

## 2. 竞品与外部信息待核查项

| ID | 级别 | 描述 | 影响范围 | 解决路径 |
|---|---|---|---|---|
| **KI-002** | 低 | 在 2026-12-01 的公开网页调研中，未能匹配到确切名为 **Plumetra** 的 iOS App Store 公开页面。 | `Docs/COMPETITOR_ANALYSIS.md` | 请开发者按目标地区 App Store 核查该产品名称或提供链接，如有补充随时更新竞品分析。 |

---

## 3. 素材与后续可选增强项

| ID | 级别 | 描述 | 影响阶段 | 建议方案 |
|---|---|---|---|---|
| **KI-003** | 低（可选增强） | 真实录制的机械打字机干声采样（`key_01..06.caf` 等）尚未入库；当前 `MechanicalSoundSynthesizer` 物理建模 PCM 基线叠加 `AVAudioUnitTimePitch` 已支持 3 款机型差异化音色与低延迟并发播放，零版权风险。 | Phase 5 / Phase 6 可选升级 | 后续如需进一步提升拟真度，仅需将真实录音 `key_01..06.caf` 等放入 `RetroTypewriter/Resources/Sounds/`，引擎会自动优先加载无需改动代码。 |
| **KI-004** | 已解决 | 3 套 MVP 字体方案均已商业合规入库：`CourierPrime-Regular/Italic.ttf` (SIL OFL 1.1)、`SpecialElite-Regular.ttf` (Apache-2.0)、`LXGWWenKaiLite-Regular.ttf` (SIL OFL 1.1)，并配置系统宋体/苹方级联防缺字，许可证文件已随 App 打包并在设置页致谢中动态展示。 | — | 已关闭（2026-12-06，Phase 4）。 |
| **KI-005** | 已解决 | 全部 MVP 原创视觉资产（3 打字机、6 纸张、5 油墨、4 信封、3 火漆、6 邮票、3 动态邮戳、8 心情、5 天气、12 贴纸、8 信件模板、5 明信片模板）均已以原创矢量 + 配置驱动交付完毕。 | — | 已关闭（2026-12-06，Phase 4）。 |
| **KI-007** | 低（提醒） | `LXGWWenKaiLite-Regular.ttf` 体积约 13.9 MB，符合 `DECISIONS.md` 约 15 MB 字体预算，App 整体包体保持轻量；若后续需要进一步压减首包体积，可在 Phase 5/6 对高频 6,763 汉字做子集化。 | Phase 5 / Phase 6 | 当前单字重 Lite 版兼顾简繁体覆盖与清晰度，建议真机实测确认效果后决定是否子集化。 |
