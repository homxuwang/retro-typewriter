# PROGRESS.md — Retro Typewriter 开发进度追踪

> 最后更新：2026-12-06  
> 当前阶段：**Phase 6 — 商业化与进阶体验迭代 (v1.1.0，Xcode 16.4 CI 0 警告：38/38 单测 + 3/3 端到端 XCUITest + Release Generic iOS 归档编译一次全绿，等待真机人工终验)**

---

## 阶段总进度

| 阶段 | 状态 | 说明 |
|---|---|---|
| **Phase 0：产品与技术设计** | **已完成 · 已验收归档** | `d799d84` 已推送至 `main` |
| **Phase 1：核心打字机引擎** | **已完成 · 已验收通过** | Xcode 16.4 CI 0 警告编译通过，13/13 单测通过 |
| **Phase 2：日记模块与书桌首页** | **已完成 · 已验收通过** | Xcode 16.4 CI 0 警告编译通过，18/18 单测通过 |
| **Phase 3：信件、明信片与完整导出** | **已完成 · 已验收通过** | Xcode 16.4 CI 0 警告编译通过，23/23 单测通过 |
| **Phase 4：视觉素材、Studio 与体验优化** | **已完成 · 已验收通过** | Xcode 16.4 CI 0 警告编译通过，28/28 单测通过 |
| **Phase 5：MVP 验收与上架准备 (v1.0.0)** | **已完成 · 已验收通过** | Xcode 16.4 CI 0 警告编译通过，33/33 单测 + 3/3 XCUITest + Release 编译全绿 |
| **Phase 6：商业化与进阶迭代 (v1.1.0)** | **CI 全量验证通过 · 待真机人工终验** | GitHub Actions `macos-15`（Xcode 16.4，Run `#47718592541`）0 警告一次通过：**38/38 单元测试 + 3/3 端到端 XCUITest + Release Generic iOS 归档编译 (`BUILD SUCCEEDED`)** |

---

## Phase 6 交付明细 (v1.1.0)

- [x] **P6.1 StoreKit 2 一次性买断 Studio Pro**：
  - 实现 `StoreKit2EntitlementService`（商品 `com.homxuwang.retrotypewriter.pro.lifetime`，`Product.products`、`purchase()`、`Transaction.currentEntitlements`、实时 `Transaction.updates` 监听退款/家庭共享、`AppStore.sync()` 恢复购买），保留 `FreeMVPStoreEntitlementService` 用于单测与离线模拟
  - 新增本地测试目录 `RetroTypewriter/Resources/RetroTypewriter.storekit`（已在 `project.yml` 排除出正式 App 包体，杜绝审核误打包）
  - 实现克制温润的 `ProUpgradeSheet`，严格遵守“写作过程零付费弹窗、既有日记/信件/明信片永不锁死”红线
- [x] **P6.2 Pro 典藏版配置驱动扩展素材**：
  - 零视图复制！纯 JSON Manifest 扩展 **2 款 Pro 典藏打字机**（酒红丝绒 `tw_burgundy_velvet` `-20¢`、午夜黄铜 `tw_midnight_brass` `-75¢`，合计 5 款机型）与 **2 款 Pro 限定纸张**（烟粉笺纸 `paper_rose_blush`、燕麦亚麻 `paper_oatmeal_linen`，合计 8 款纸张）；原有 3 款 MVP 机型与 6 款 MVP 纸张永久免费
- [x] **P6.3 Face ID / Touch ID 应用锁**：
  - 新增 `AppLockService`（`LocalAuthentication`，支持面容 ID / 触控 ID 与设备密码优雅降级）与复古火漆幕帘 `AppLockOverlayView`，集成于 `MainShellView` 后台返回自动加锁；补齐中英 `NSFaceIDUsageDescription`
- [x] **P6.4 “写给未来的自己”时光信件封存与本地解封提醒**：
  - 复用 `LetterMetadata.unlockAt`（零 Schema 破坏性迁移），新增 `FutureLetterState` 与纯本地 `FutureLetterNotificationService`（`UserNotifications` 约定日早 9:00 轻柔提醒）；在 `EnvelopeCustomizationView` 新增时光封存开关与日期选择器，在 `LetterPreviewView` 实现时光信封幕帘与带二次确认的“提前拆封”自主权
- [x] **P6.5 治愈系实时合成环境白噪音**：
  - 新增零版权程序化 PCM 无缝循环音频引擎 `AmbientSoundEngine`（窗外细雨 / 壁炉轻响 / 午后咖啡馆，`.ambient` + `.mixWithOthers` 与打字声及背景音乐和谐混音），接入 `SettingsView` 与编辑器 `EditorSettingsSheet`
- [x] **P6.6 可选 iCloud 私有同步就绪检查与回归测试**：
  - 新增 `CloudSyncService`（默认严格关闭的 Local-First 开关与 `ubiquityIdentityToken` 就绪检测）；`Localizable.xcstrings` 扩至 **366 条**中英键值；新增 `Phase6CommercialAndRitualsTests`（5 项单测），CI Run `#47718592541` **38/38 单测 + 3/3 XCUITest + Release 归档编译 0 警告全绿**
- [ ] **P6.7 开发者本机 Mac + 真机人工验收**（含 StoreKit 本地配置沙箱购买/恢复测试、Face ID、时光信件本地通知与环境音听感）
