# PROGRESS.md — Retro Typewriter 开发进度追踪

> 最后更新：2026-12-06  
> 当前阶段：**Phase 4 — 视觉素材、Studio 与体验优化（Xcode 16.4 CI 0 警告编译通过 + 28/28 单元测试全绿，等待真机人工验收）**

---

## 阶段总进度

| 阶段 | 状态 | 说明 |
|---|---|---|
| **Phase 0：产品与技术设计** | **已完成 · 已验收归档** | `d799d84` 已推送至 `main` |
| **Phase 1：核心打字机引擎** | **已完成 · 已验收通过** | Xcode 16.4 CI 0 警告编译通过，13/13 单测通过 |
| **Phase 2：日记模块与书桌首页** | **已完成 · 已验收通过** | Xcode 16.4 CI 0 警告编译通过，18/18 单测通过 |
| **Phase 3：信件、明信片与完整导出** | **已完成 · 已验收通过** | Xcode 16.4 CI 0 警告编译通过，23/23 单测通过 |
| **Phase 4：视觉素材、Studio 与体验优化** | **CI 验证通过 · 待真机人工验收** | GitHub Actions `macos-15`（Xcode 16.4，Run `#47692876016`）0 警告编译通过，10 套单元测试共 **28/28 全部通过** |
| **Phase 5：MVP 验收与上架准备** | 未开始（等待 Phase 4 人工验收确认） | — |
| **Phase 6：商业化与后续迭代** | 未开始 | — |

---

## Phase 4 交付明细

- [x] **P4.1 全量 MVP 主题、字体与许可证入库**：
  - 完整交付 **3 款打字机**（Classic Black `0¢`、Cream Ivory `+55¢`、Sage Green `-45¢` 柔和方圆键帽）、**6 款纸张**（新增泛黄羊皮纸 `paper_aged_parchment` 与草本方格纸 `paper_botanical_grid`）、**5 款油墨**、**3 套字体方案**（新增 `SpecialElite-Regular.ttf` Apache-2.0 与 `LXGWWenKaiLite-Regular.ttf` SIL OFL 1.1，随包附带完整许可证并登记于 `Docs/THIRD_PARTY_LICENSES.md`）
- [x] **P4.2 机型差异化声学引擎与试听**：升级 `TypewriterSoundEngine` 为 `playerNodes -> AVAudioMixerNode -> AVAudioUnitTimePitch -> mainMixerNode` 稳定多声道拓扑，实现 3 款机型实时音色区分与 `playAuditionSequence` 试听节奏
- [x] **P4.3 12 款原创矢量贴纸与归一化 `[0, 1]` 装饰层**：新增 `stickers.json` 与 `StickerArtworkViews.swift`（3 款手撕胶带、干薰衣草、压花枯叶、黄铜回形针、复古车票、咖啡杯印、烫金星芒、迷你火漆心、复古日期签、瞌睡小猫），编辑器内支持自由拖拽/缩放/旋转/删除且不阻塞底层文字输入；只读详情页与离屏 PNG/JPEG/A4 PDF/明信片正反面导出共用同一 `StickerRenderer.drawDecorations` 管线
- [x] **P4.4 统一编辑器与书桌首页升级**：`EditorSettingsSheet` 扩展支持 3 打字机 / 6 纸张 / 5 油墨 / 3 字体实时切换且零丢字；编辑器顶部新增贴纸抽屉入口；书桌首页支持点击机型徽标直达打字机橱窗
- [x] **P4.5 完整 Typewriter Picker、Studio 素材库与 Settings 设置页**：
  - `TypewriterPickerSheet` 横向 2.5D 打字机陈列橱窗与音效试听
  - `StudioRootView` 升级为完整文具馆（3 打字机 / 6 纸张 / 5 色带与实时纸墨字体试写条 / 3 字体方案 / 4 信封 / 3 火漆 / 6 邮票 / 12 贴纸）
  - `SettingsView` 与 `AcknowledgementsView`（打字机手感、写作氛围、系统语言与无障碍说明、隐私与孤立缓存清理、动态加载全部开源字体许可证）
- [x] **P4.6 StoreKit 2 权限边界预留**：新增 `Services/PurchaseService/EntitlementService.swift`（`EntitlementServiceProtocol` + `FreeMVPStoreEntitlementService`），确保 MVP 全部基础素材免费解锁且用户既有作品永不锁死
- [x] **P4.7 双语本地化与单元测试**：`Localizable.xcstrings` 扩充至 **308 条** 中英双语键值；新增 `Tests/Phase4AssetsAndDecorationsTests.swift`（5 项单测），CI 实测 **28/28 全部通过，0 警告**
- [ ] **P4.8 开发者本机 Mac / iPhone 真机人工验收**（等待确认后启动 Phase 5）
