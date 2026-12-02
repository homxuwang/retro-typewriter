# PROGRESS.md — Retro Typewriter 开发进度追踪

> 最后更新：2026-12-01  
> 当前阶段：**Phase 1 — 核心打字机引擎（代码已完成，等待 GitHub 邮箱验证后重跑 macOS CI 及真机验收）**

---

## 阶段总进度

| 阶段 | 状态 | 说明 |
|---|---|---|
| **Phase 0：产品与技术设计** | **已完成 · 已验收归档** | `d799d84` 已推送至 `main` |
| **Phase 1：核心打字机引擎** | **代码完成 · 待 CI 终验与人工验收** | 全部引擎、编辑器、SwiftData、PNG 导出与 5 套单元测试已实现；首轮 macOS CI 捕获的 1 处 API 标签错误已本地修复，待 GitHub 邮箱验证解锁 `git push` 后触发 CI 全绿验收 |
| **Phase 2：日记模块与书桌首页** | 未开始（等待 Phase 1 验收确认） | — |
| **Phase 3：信件、明信片与完整导出** | 未开始 | — |
| **Phase 4：视觉素材、Studio 与体验优化** | 未开始 | — |
| **Phase 5：MVP 验收与上架准备** | 未开始 | — |
| **Phase 6：商业化与后续迭代** | 未开始 | — |

---

## Phase 1 交付明细

- [x] **P1.1 工程脚手架与 CI**：`project.yml`（XcodeGen）、`.github/workflows/ios-ci.yml`（`macos-15`）、`Assets.xcassets`、`PrivacyInfo.xcprivacy`、中英双语 `Localizable.xcstrings`、`CourierPrime` (SIL OFL 1.1) 入库
- [x] **P1.2 设计系统与纸张表面**：`DesignTokens.swift`、`ColorHex.swift`、`PaperRenderer.swift` / `PaperSurfaceView`（Warm Ivory & Cream Lined）
- [x] **P1.3 本地持久化与自动保存**：`RetroSchemaV1.swift` + `RetroMigrationPlan`、`PersistenceController.swift`、`SwiftDataDocumentRepository`、`AutoSaveCoordinator.swift`
- [x] **P1.4 配置驱动主题目录**：`AssetDescriptor.swift`、`ThemeCatalog.swift`、`Resources/Themes/{typewriters,papers,inks,fonts}.json`
- [x] **P1.5 统一文本输入引擎**：`TextDiffAnalyzer.swift`（中文 IME `markedText` 隔离 + 大段粘贴批处理 + 行末铃声）、`TypewriterTextView.swift`（TextKit 1 像素对齐 `InkOverlayView` + 真实打字机划除模式）、`RetroMechanicalKeyboardView.swift`（复古英文机械键盘 `UIInputView` + 一键切回系统键盘）
- [x] **P1.6 确定性油墨引擎**：`DeterministicPRNG.swift`（SplitMix64 + CJK 幅度收紧）、`FontSchemeResolver.swift`（Core Text CJK 级联回退）、`InkRenderEngine.swift`
- [x] **P1.7 机械动画、音效与触觉**：`TypewriterAnimationState.swift`、`TypewriterMachineView.swift`（Classic Black 2.5D 分层机身）、`TypewriterSoundEngine` + `MechanicalSoundSynthesizer`（`.ambient` 不打断音乐）、`TypewriterHapticEngine`（Core Haptics + UIKit 自动降级）
- [x] **P1.8 统一编辑器与离线 PNG 导出**：`TypewriterEngine.swift`、`DocumentRenderEngine.swift`、`TypewriterEditorViewModel.swift`、`TypewriterEditorView.swift`、`EditorSheets.swift`、`AppEnvironment.swift`、`RetroTypewriterApp.swift`
- [x] **P1.9 单元测试与 UI 测试骨架**：`DeterministicInkTests`、`TextDiffAnalyzerTests`、`DocumentPersistenceTests`、`ThemeCatalogTests`、`DocumentRenderEngineTests`、`RetroTypewriterUITests`
- [ ] **P1.10 macOS CI 绿灯复验 & 真机人工验收**（当前被 GitHub 邮箱验证 403 阻塞推送，见 `KNOWN_ISSUES.md` KI-006）
