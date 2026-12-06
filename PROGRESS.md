# PROGRESS.md — Retro Typewriter 开发进度追踪

> 最后更新：2026-12-05  
> 当前阶段：**Phase 2 — 日记模块与书桌首页（Xcode 16.4 CI 编译通过 + 18/18 单元测试全绿，等待真机人工验收）**

---

## 阶段总进度

| 阶段 | 状态 | 说明 |
|---|---|---|
| **Phase 0：产品与技术设计** | **已完成 · 已验收归档** | `d799d84` 已推送至 `main` |
| **Phase 1：核心打字机引擎** | **已完成 · 已验收通过** | Xcode 16.4 CI 0 警告编译通过，13/13 单测通过 |
| **Phase 2：日记模块与书桌首页** | **CI 验证通过 · 待真机人工验收** | GitHub Actions `macos-15`（Xcode 16.4，Run `#47602360821`）编译通过，7 套单元测试共 **18/18 全部通过**（随后已顺手消除 `PhotosPicker` 3 条 Swift 6 并发提示） |
| **Phase 3：信件、明信片与完整导出** | 未开始（等待 Phase 2 人工验收确认） | — |
| **Phase 4：视觉素材、Studio 与体验优化** | 未开始 | — |
| **Phase 5：MVP 验收与上架准备** | 未开始 | — |
| **Phase 6：商业化与后续迭代** | 未开始 | — |

---

## Phase 2 交付明细

- [x] **P2.1 主导航与首次引导**：`AppRouter.swift`、`MainShellView.swift`（iPhone 4-Tab Bar / iPad `NavigationSplitView` 自适应 + 全屏统一编辑器 `fullScreenCover`）、`OnboardingView.swift`（3 步可跳过，含真实可试敲机械键帽）
- [x] **P2.2 书桌首页 (`Home`)**：`HomeDeskViewModel.swift`、`HomeDeskView.swift`（时段问候、今日日期、今日手绘心情徽章、Hero 打字机书桌与 1 步开始/继续创作、三大快捷文具入口、可开关/切换的本地写作提示便签、最近作品书架）
- [x] **P2.3 原创手绘心情与天气资产**：`VintageArtworkViews.swift`（8 种原创手绘水彩光晕心情矢量 + 5 种手绘线条天气矢量 + `MoodPickerSheet`，零系统 Emoji）
- [x] **P2.4 本地写作提示与照片沙箱存储**：`WritingPromptLibrary.swift`（8 条离线中英双语提示）、`FileStorageService.swift`（`<Application Support>/RetroTypewriter/Media/` 相对路径存储、2400px/480px 缩放、重绘剥离 GPS EXIF、SHA-256 校验和、两阶段安全删除与孤立目录 GC）
- [x] **P2.5 治愈系日记模块 (`Journal`)**：统一编辑器升级日记元数据薄条（心情/天气/日期/自定义标签/`PhotosUI` 照片/收藏）、`JournalViewModel.swift`、`JournalCalendarView.swift`（月历手绘心情标识 + 同日多篇支持）、`JournalTimelineView.swift`（全文搜索 + 心情/标签/收藏筛选 + 拍立得缩略图）、`JournalDetailView.swift`（确定性油墨只读预览 + 编辑/收藏/复制/PNG & 多页 A4 PDF 导出/删除二次确认）
- [x] **P2.6 Phase 2 配套 Tab 与双语**：`CorrespondenceHubView.swift`、`StudioRootView.swift`、`Localizable.xcstrings`（扩展至 136 条中英双语键值）
- [x] **P2.7 单元测试与 CI 验证**：新增 `FileStorageServiceTests` (2)、`JournalManagementTests` (2) 及 A4 PDF 多页导出单测 (1)，全量 **18/18 通过**
- [ ] **P2.8 开发者本机 Mac / iPhone 真机人工验收**（等待确认后启动 Phase 3）
