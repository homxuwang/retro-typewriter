# PROGRESS.md — Retro Typewriter 开发进度追踪

> 最后更新：2026-12-06  
> 当前阶段：**Phase 5 — MVP 验收与 App Store 上架准备（Xcode 16.4 CI 0 警告：33/33 单测 + 3/3 端到端 XCUITest + Release Generic iOS 归档编译全绿，等待开发者真机终验与手动提审）**

---

## 阶段总进度

| 阶段 | 状态 | 说明 |
|---|---|---|
| **Phase 0：产品与技术设计** | **已完成 · 已验收归档** | `d799d84` 已推送至 `main` |
| **Phase 1：核心打字机引擎** | **已完成 · 已验收通过** | Xcode 16.4 CI 0 警告编译通过，13/13 单测通过 |
| **Phase 2：日记模块与书桌首页** | **已完成 · 已验收通过** | Xcode 16.4 CI 0 警告编译通过，18/18 单测通过 |
| **Phase 3：信件、明信片与完整导出** | **已完成 · 已验收通过** | Xcode 16.4 CI 0 警告编译通过，23/23 单测通过 |
| **Phase 4：视觉素材、Studio 与体验优化** | **已完成 · 已验收通过** | Xcode 16.4 CI 0 警告编译通过，28/28 单测通过 |
| **Phase 5：MVP 验收与上架准备** | **CI 全量验证通过 · 待真机终验与手动提审** | GitHub Actions `macos-15`（Xcode 16.4，Run `#47709080647`）0 警告通过：**33/33 单元测试 + 3/3 端到端 XCUITest（iPhone SE 小屏实测）+ Release Generic iOS 归档编译 (`BUILD SUCCEEDED`)** |
| **Phase 6：商业化与后续迭代** | 待启动（MVP 上架验证后按需推进） | 已预留 `EntitlementService` + StoreKit 2 扩展点 |

---

## Phase 5 交付明细

- [x] **P5.1 全量功能回归、压力测试与端到端 XCUITest 自动化**：
  - 新增 `Tests/Phase5ReleaseReadinessTests.swift`（5 项发布级单测：10,000+ 中英混排字符多页 A4 PDF 与粘贴节流、500 篇 SwiftData 日记库搜索/筛选性能基准、Schema 与迁移注册校验、随包 `PrivacyInfo.xcprivacy` 零追踪零收集校验、全部 3 套商业字体与许可证文本完整性）
  - 实现 3 条端到端 `UITests/RetroTypewriterUITests.swift`（含 `--uitesting` 内存隔离与 `--skip-onboarding` 启动参数），覆盖首次引导跳过、1 步写日记 → 定制主题 → 贴纸抽屉 → 离屏导出 → 退出、4 Tab 切换 → 书桌换打字机 → Settings → 开源字体致谢页全路径
  - 升级 `.github/workflows/ios-ci.yml` 完整执行 **Unit Tests + XCUITests + Release Generic iOS Build** 三重门槛，Run `#47709080647` **0 警告全绿通过**
- [x] **P5.2 原创 1024×1024 App Icon 入库**：
  - 绘制并合入不透明 RGB `1024×1024`（无 Alpha 通道）复古打字机图标 `AppIcon-1024.png` 至 `AppIcon.appiconset`
- [x] **P5.3 隐私合规与系统权限双语终审**：
  - 新增 `InfoPlist.xcstrings` 完整本地化 `CFBundleDisplayName`（`Retro Typewriter` / `复古打字机`）与 `NSPhotoLibraryAddUsageDescription`
  - 代码静态隐私审计通过：0 `URLSession`、0 第三方统计/广告/追踪 SDK、0 `WKWebView`、0 `TODO`/`FIXME`；`MARKETING_VERSION` 升至 `1.0.0`
  - 输出可直接托管上线的中英双语隐私政策 `Docs/PRIVACY_POLICY.md`
- [x] **P5.4 App Store 上架资产包与 TestFlight 发布手册**：
  - 输出 `Docs/APP_STORE_SUBMISSION.md`（中英应用名/副标题/宣传语/关键词/长描述/4+ 分级/Privacy Nutrition Label 填报对照、6 张视觉截图故事板、本机 Mac Archive → TestFlight 与真机 Instruments 性能实测手册）
  - 更新根目录 `README.md` 为 `v1.0.0` 完整工程说明
- [ ] **P5.5 开发者本机 Mac + 真机 Instruments 终验与手动提审 TestFlight / App Store**（严禁自动发布，交由开发者人工确认）
