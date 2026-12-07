# CHANGELOG.md — Retro Typewriter 变更日志

格式参考 [Keep a Changelog](https://keepachangelog.com/zh-CN/1.1.0/)。

---

## [Unreleased]

### Phase 6 — 商业化与进阶体验迭代 (v1.1.0, 2026-12-06)
#### Added
- 实现生产级 StoreKit 2 一次性买断服务 `StoreKit2EntitlementService`（`com.homxuwang.retrotypewriter.pro.lifetime`，含交易监听、恢复购买与退款同步）、编辑部风格 `ProUpgradeSheet` 及本地测试配置 `RetroTypewriter.storekit`（已从正式 App Bundle 中排除），确保写作过程零弹窗、用户既有作品永不锁死。
- 纯配置驱动扩展典藏版 Pro 素材：新增 2 款典藏打字机（酒红丝绒 `tw_burgundy_velvet`、午夜黄铜 `tw_midnight_brass`，合计 5 款）与 2 款限定纸张（烟粉笺纸 `paper_rose_blush`、燕麦亚麻 `paper_oatmeal_linen`，合计 8 款）；原有 MVP 全部素材永久免费。
- 实现 Face ID / Touch ID 应用锁 `AppLockService` 与复古火漆隐私幕帘 `AppLockOverlayView`（支持设备密码优雅降级，退后台自动锁定），并本地化 `NSFaceIDUsageDescription`。
- 实现“写给未来的自己”时光信件封存流程：`FutureLetterNotificationService`（纯本地 `UserNotifications` 定时提醒）、`EnvelopeCustomizationView` 解封日期选择器及 `LetterPreviewView` 时光封存幕帘（支持二次确认提前拆封）。
- 实现零版权实时合成环境白噪音引擎 `AmbientSoundEngine`（窗外细雨 / 壁炉轻响 / 午后咖啡馆，`.ambient` 混音不打断音乐），接入设置页与编辑器定制抽屉。
- 新增可选 iCloud 私有同步就绪检查服务 `CloudSyncService`（默认关闭，坚守 Local-First）；`Localizable.xcstrings` 扩至 366 条双语键值；新增 `Phase6CommercialAndRitualsTests`（5 项单测），Xcode 16.4 CI（Run `#47718592541`）0 警告一次通过 **38/38 单测 + 3/3 XCUITest + Release Generic iOS 归档编译**。

### Phase 5 — MVP 验收与 App Store 上架准备 (v1.0.0, 2026-12-06)
#### Added
- 绘制并合入原创 `1024×1024` 不透明 RGB 复古打字机应用图标 `AppIcon-1024.png` 至 `AppIcon.appiconset`。
- 新增 `InfoPlist.xcstrings` 实现应用显示名（`Retro Typewriter` / `复古打字机`）与系统相册写入权限提示的中英双语本地化，并将 `MARKETING_VERSION` 升级至 `1.0.0`。
- 新增发布级回归与压力测试 `Tests/Phase5ReleaseReadinessTests.swift`（10,000 字多页 A4 PDF、500 篇文档库搜索筛选基准、Schema 迁移计划、`PrivacyInfo.xcprivacy` 零追踪零收集校验、随包开源许可证核查）。
- 实现 3 条端到端 `UITests/RetroTypewriterUITests.swift`（配合 `--uitesting` 内存沙箱隔离与可访问性标识），在 iOS Simulator（iPhone SE 小屏）上完整验证冷启动引导、编辑器定制/贴纸/导出、4 Tab 导航、打字机橱窗与设置致谢页。
- 升级 `.github/workflows/ios-ci.yml` 增加 XCUITest 与 `Release` 泛型 iOS 归档编译校验，Run `#47709080647` 达成 **0 警告、33/33 单元测试通过、3/3 端到端 UI 测试通过、Release 归档编译通过**。
- 输出中英双语隐私政策 `Docs/PRIVACY_POLICY.md`、完整 App Store 上架与 TestFlight 手册 `Docs/APP_STORE_SUBMISSION.md`，并更新 `README.md`。

### Phase 4 — 视觉素材、Studio 与体验优化 (2026-12-06)
#### Added
- 补齐全部 MVP 主题与字体资产：3 款打字机（`tw_classic_black`、`tw_cream_white`、`tw_sage_green`）、6 款纸张（新增泛黄羊皮纸与草本方格纸）、5 款油墨、3 套商业合规字体方案（入库 `SpecialElite-Regular.ttf` Apache-2.0 与 `LXGWWenKaiLite-Regular.ttf` SIL OFL 1.1 及完整许可证文本）。
- 升级 `TypewriterSoundEngine` 引入 `AVAudioMixerNode -> AVAudioUnitTimePitch` 多声道变调拓扑与 `playAuditionSequence`，赋予 3 款机型独立机械音色与试听体验。
- 新增 12 款原创 Core Graphics 复古手帐贴纸（`stickers.json` + `StickerArtworkViews.swift`）与归一化 `[0, 1]` 坐标交互装饰层（拖拽、缩放、旋转、删除，不阻塞打字），与只读详情页及离屏 PNG/JPEG/A4 PDF/明信片正反面导出 100% 共享渲染管线。
- 扩展统一编辑器 `EditorSettingsSheet`（3 打字机 / 6 纸张 / 5 油墨 / 3 字体零丢字切换）与顶部贴纸抽屉入口，并在 `HomeDeskView` 增加打字机快速切换入口。
- 新增 `TypewriterPickerSheet` 横向 2.5D 打字机陈列橱窗；将 `StudioRootView` 升级为完整文具素材库（含纸墨字体实时试写条）；新增完整分组式 `SettingsView` 与动态读取内置许可证文件的 `AcknowledgementsView`。
- 新增 StoreKit 2 权限边界 `Services/PurchaseService/EntitlementService.swift`（MVP 默认全解锁，保证用户既有作品永不受限）。
- 扩充 `Localizable.xcstrings` 至 308 条中英双语键值；新增 `Phase4AssetsAndDecorationsTests`（5 项单测），Xcode 16.4 CI（Run `#47692876016`）0 警告通过且全量 **28/28 单元测试通过**。
#### Fixed
- 修复多声道 `AVAudioPlayerNode` 池直接连接单输入 `AVAudioUnitTimePitch` 导致前 7 个音频节点断开的问题（经由 `AVAudioMixerNode` 汇流并增加多声道连击回归单测）。

### Phase 3 — 信件与明信片 + 完整导出系统 (2026-12-06)
#### Added
- 新增全配置化信件与明信片素材 Manifest：2 款信纸（纯棉信纸、复古航空信纸）、4 款信封、3 款火漆印章、6 款邮票、3 款动态日期邮戳、8 款信件模板、5 款明信片模板。
- 实现 Core Graphics 共享矢量文具渲染 `StationeryArtworkViews.swift`（6 枚齿孔插画邮票、3 款动态日期邮戳、3 款立体火漆浮雕与可开合互动信封）及 `VintagePhotoFilter.swift`（5 款 CoreImage 复古滤镜），并新增 `waxSealStamp` 火漆盖章音效。
- 扩展统一 `TypewriterEditorView` / `TypewriterEditorViewModel` 支持 `.letter`（收件人/寄件人/落款与换模板零丢字）与 `.postcard`（正面照片/模板/滤镜 ⇄ 背面统一打字机引擎书写与邮票/邮戳/地址设置）。
- 实现复古信件完整创作仪式：`LetterTemplatePickerView` → 统一编辑器 → `LetterPreviewView` → `EnvelopeCustomizationView`（折纸装封 + 火漆盖章动效与音效）。
- 实现双面明信片 `PostcardFrontEditorPanel` 与 `PostcardPreviewView`（支持 3D 翻转与 Reduce Motion 淡入降级），并升级 `CorrespondenceHubView` 为完整信封卡片与双列明信片收藏页。
- 实现 `CorrespondenceRenderEngine.swift` 与统一 `CorrespondenceExportSheet.swift`：支持原始比例 PNG/JPEG、4:5 社交图、多页 A4 PDF、明信片正面/背面/正反组合长图/双页 PDF 与系统分享。
- 扩充 `Localizable.xcstrings` 至 243 条中英双语键值；新增 `CorrespondenceFlowTests` 与 `CorrespondenceRenderTests`，全量 23/23 单元测试通过。

### Phase 2 — 日记模块与书桌首页 (2026-12-05)
#### Added
- 实现自适应四入口主架构 `MainShellView`（iPhone 4-Tab Bar / iPad `NavigationSplitView`）、`AppRouter` 与 3 步可跳过复古引导页 `OnboardingView`（含可试敲机械键）。
- 实现温暖书桌首页 `HomeDeskView` / `HomeDeskViewModel`（时段问候、今日日期、今日手绘心情、Hero 打字机 1 步开始/继续创作、日记/信件/明信片快捷入口、可切换本地写作提示便签与最近作品书架）。
- 新增 8 种原创手绘水彩光晕心情矢量与 5 种手绘线条天气矢量（`VintageArtworkViews.swift`、`MoodPickerSheet`，零系统 Emoji）。
- 实现本地沙箱照片存储服务 `FileStorageService`（相对路径、自动缩放与缩略图、重绘剥离 GPS EXIF、SHA-256 校验、两阶段安全删除与孤立目录清理）与离线双语 `WritingPromptLibrary`。
- 升级统一 `TypewriterEditorView` 支持日记元数据薄条（心情/天气/日期/标签/`PhotosUI` 照片/收藏），并扩展 `DocumentRenderEngine` 支持多页 A4 PDF 离线导出。
- 实现治愈系日记模块：`JournalCalendarView`（月历心情标识 + 同日多篇）、`JournalTimelineView`（全文搜索 + 心情/标签/收藏筛选 + 拍立得缩略图）、`JournalDetailView`（确定性油墨只读视图 + 编辑/收藏/复制/PNG & PDF 导出/确认删除）。
- 新增 Phase 2 配套 `CorrespondenceHubView`（信件/明信片草稿入口）、`StudioRootView`（默认纸墨、音效触觉、写作提示开关、深浅外观切换），并将 `Localizable.xcstrings` 扩充至 136 条中英双语键值。
- 新增 `FileStorageServiceTests`、`JournalManagementTests` 与多页 A4 PDF 导出单测；Xcode 16.4 CI（Run `#47602360821`）**18/18 单元测试全部通过**。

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
