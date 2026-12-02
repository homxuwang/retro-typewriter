# PROGRESS.md — Retro Typewriter 开发进度追踪

> 最后更新：2026-12-01  
> 当前阶段：**Phase 1 — 核心打字机引擎（Xcode 16.4 CI 0 警告编译 + 13/13 单测全绿，等待真机人工验收）**

---

## 阶段总进度

| 阶段 | 状态 | 说明 |
|---|---|---|
| **Phase 0：产品与技术设计** | **已完成 · 已验收归档** | `d799d84` 已推送至 `main` |
| **Phase 1：核心打字机引擎** | **CI 验证通过 · 待真机人工验收** | GitHub Actions `macos-15`（Xcode 16.4 / iPhoneSimulator 18.5 SDK，Run `#46820009203`）0 警告编译通过，5 套单元测试共 **13/13 全部通过** |
| **Phase 2：日记模块与书桌首页** | 未开始（等待 Phase 1 人工验收确认） | — |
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
- [x] **P1.9 单元测试与 UI 测试骨架**：`DeterministicInkTests` (3)、`TextDiffAnalyzerTests` (6)、`DocumentPersistenceTests` (2)、`ThemeCatalogTests` (1)、`DocumentRenderEngineTests` (1) — **Xcode 16.4 CI 实测 13/13 通过**
- [ ] **P1.10 开发者本机 Mac / iPhone 真机人工验收**（等待人工确认后再进入 Phase 2）
