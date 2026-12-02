# CHANGELOG.md — Retro Typewriter 变更日志

格式参考 [Keep a Changelog](https://keepachangelog.com/zh-CN/1.1.0/)。

---

## [Unreleased]

### Phase 1 — 核心打字机引擎 (2026-12-01)
#### Added
- 初始化 XcodeGen 工程配置（`project.yml`）、GitHub Actions `macos-15` iOS 编译测试工作流、`PrivacyInfo.xcprivacy`、`Assets.xcassets` 与中英双语 `Localizable.xcstrings`。
- 引入 SIL OFL 1.1 商业授权字体 `CourierPrime-Regular.ttf` / `CourierPrime-Italic.ttf` 及许可证文本。
- 实现 `Core/DesignSystem`（`DesignTokens`）与 `Core/Models`（`RetroSchemaV1` SwiftData 全量实体、`RetroMigrationPlan`、`PersistenceController`、`SwiftDataDocumentRepository`、`AutoSaveCoordinator`）。
- 实现 Manifest 配置驱动的 `ThemeEngine`（Classic Black 机型、2 款纸张、5 款油墨、1 套中英级联字体方案）。
- 实现 `TextInputEngine`（TextKit 1 像素对齐 `TypewriterTextView`、中文 IME `markedTextRange` 隔离、大段粘贴批处理节流、可选真实打字机划除模式、`RetroMechanicalKeyboardView` 自定义复古英文机械键盘）。
- 实现 `InkRenderEngine`（SplitMix64 确定性油墨 + CJK 安全幅度 + Core Text 绘制）与共享 `PaperRenderer`。
- 实现 `AnimationEngine`（Classic Black 2.5D 分层机械视图）、`SoundEngine`（`AVAudioEngine` 多通道 `.ambient` 混音 + 内置物理建模音效基线）与 `HapticEngine`（Core Haptics + UIKit 降级）。
- 实现 `DocumentRenderEngine` 离线高清 PNG 导出与 `Features/Editor`（编辑器主界面、设置抽屉、手稿箱切换/删除确认、导出预览与相册/系统分享）。
- 新增 5 套 XCTest 单元测试与 XCUITest 基线。
#### Fixed
- 修复 `HapticEngine.swift` 中 `CHHapticEngine.makePlayer(with:)` 参数标签；第二轮 GitHub Actions `macos-15`（Xcode 16.4 / iPhoneSimulator 18.5 SDK，Run `#46820009203`）0 警告编译通过且 13/13 单元测试全部通过（`TEST SUCCEEDED`）。

### Phase 0 — 产品与技术设计 (2026-12-01)
#### Added
- 完成工作目录与本地开发环境检查（记录 Linux 沙箱无 Xcode/Simulator 约束与双闭环验证策略）。
- 新增全部 12 份产品、设计、架构与验收基线文档：
  - `Docs/PRD.md`
  - `Docs/COMPETITOR_ANALYSIS.md`
  - `Docs/MVP_SCOPE.md`
  - `Docs/USER_FLOW.md`
  - `Docs/UI_UX_GUIDELINES.md`
  - `Docs/DESIGN_SYSTEM.md`
  - `Docs/ARCHITECTURE.md`
  - `Docs/DATA_MODEL.md`
  - `Docs/ASSET_MANIFEST.md`
  - `Docs/DEVELOPMENT_ROADMAP.md`
  - `Docs/ACCEPTANCE_TESTS.md`
  - `Docs/THIRD_PARTY_LICENSES.md`
- 新增全部 6 份项目管理与治理文档：
  - `AGENTS.md`、`README.md`、`PROGRESS.md`、`DECISIONS.md`、`KNOWN_ISSUES.md`、`CHANGELOG.md`。
- 完成 8 大核心技术难点论证与开源字体/开源参考项目首轮许可证审计。
