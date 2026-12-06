# PROGRESS.md — Retro Typewriter 开发进度追踪

> 最后更新：2026-12-06  
> 当前阶段：**Phase 3 — 信件与明信片 + 完整导出系统（Xcode 16.4 CI 编译通过 + 23/23 单元测试全绿，等待真机人工验收）**

---

## 阶段总进度

| 阶段 | 状态 | 说明 |
|---|---|---|
| **Phase 0：产品与技术设计** | **已完成 · 已验收归档** | `d799d84` 已推送至 `main` |
| **Phase 1：核心打字机引擎** | **已完成 · 已验收通过** | Xcode 16.4 CI 0 警告编译通过，13/13 单测通过 |
| **Phase 2：日记模块与书桌首页** | **已完成 · 已验收通过** | Xcode 16.4 CI 0 警告编译通过，18/18 单测通过 |
| **Phase 3：信件、明信片与完整导出** | **CI 验证通过 · 待真机人工验收** | GitHub Actions `macos-15`（Xcode 16.4）编译通过，9 套单元测试共 **23/23 全部通过**（已消除 3 条 Swift 6 `pdfOut` 并发提示并复验零警告） |
| **Phase 4：视觉素材、Studio 与体验优化** | 未开始（等待 Phase 3 人工验收确认） | — |
| **Phase 5：MVP 验收与上架准备** | 未开始 | — |
| **Phase 6：商业化与后续迭代** | 未开始 | — |

---

## Phase 3 交付明细

- [x] **P3.1 主题与模板 Manifest 配置化**：新增 2 款信纸（纯棉信纸、复古航空信纸）、4 款信封、3 款火漆印章、6 款邮票、3 款动态日期邮戳、8 款信件模板、5 款明信片模板 JSON 并接入 `ThemeCatalog`
- [x] **P3.2 原创共享矢量文具与复古滤镜**：`StationeryArtworkViews.swift`（Core Graphics 共享齿孔邮票/动态日期邮戳/有机蜡质火漆/互动信封）+ `VintagePhotoFilter.swift`（5 款 CoreImage 非破坏式复古照片滤镜）+ 火漆压印音效 `waxSealStamp`
- [x] **P3.3 统一编辑器信件与明信片模式**：零重复编辑器！`TypewriterEditorView` 支持 `.letter`（收件人/寄件人/落款薄抽屉 + 一键装封，换模板换纸零丢字）与 `.postcard`（正面照片/模板/滤镜编辑 ⇄ 背面统一打字机引擎书写 + 邮票/邮戳/地址定制）
- [x] **P3.4 复古信件完整仪式流程**：`LetterTemplatePickerView`（8 模板）→ 统一编辑器 → `LetterPreviewView` → `EnvelopeCustomizationView`（4 信封 / 3 火漆 / 6 邮票 + 折纸装封盖章动画与音效）→ 导出分享
- [x] **P3.5 双面明信片与 3D 翻转预览**：`PostcardFrontEditorPanel` + `PostcardPreviewView`（3D Y 轴翻转，Reduce Motion 自动降级淡入切换）
- [x] **P3.6 完整信件与明信片收藏页**：`CorrespondenceHubView`（信件/明信片分段 + 全部/草稿/已完成/收藏筛选 + 信封卡片与双列明信片照片架），并与 `HomeDeskView` 双向联通
- [x] **P3.7 完整离线导出与单元测试**：`CorrespondenceRenderEngine.swift` + `CorrespondenceExportSheet.swift`（原始比例 PNG/JPEG、4:5 社交分享图、多页 A4 PDF、明信片正面/背面/正反组合图/双页 PDF、保存相册与系统分享）；`Localizable.xcstrings` 扩至 243 条双语键值；新增 `CorrespondenceFlowTests` (3) 与 `CorrespondenceRenderTests` (2)，全量 **23/23 通过**
- [ ] **P3.8 开发者本机 Mac / iPhone 真机人工验收**（等待确认后启动 Phase 4）
