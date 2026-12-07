# DECISIONS.md — 产品与技术架构决策记录 (ADR)

本文件记录 Phase 0 及后续阶段中所有关键架构决策与合理默认值。凡标注“待确认”的默认值，均可在人工验收时调整。

---

## ADR-001：Linux 云端沙箱与 iOS 编译测试双闭环方案
- **日期**：2026-12-01 | **状态**：待人工确认
- **背景**：当前云端开发沙箱为 Ubuntu 24.04 Linux，无法运行 macOS Xcode、iOS SDK 或 iOS Simulator。
- **决策**：
  1. 自 Phase 1 起采用 `XcodeGen` (`project.yml`) 声明式维护工程结构，避免手工编辑 `.pbxproj` 引发冲突；
  2. 推荐配置 GitHub Actions `macos-15` CI 自动运行 `xcodegen generate` + `xcodebuild build-for-testing` + Simulator 单元测试；
  3. 手感、中文输入法、Core Haptics、音频延迟、60 FPS 动画与真机视觉体验统一由开发者在本机 Mac + 真机按 `Docs/ACCEPTANCE_TESTS.md` 实测验收。
- **备选方案**：完全依赖开发者本机拉取代码后在 Xcode 手动编译与跑测（若不希望使用 GitHub Actions macOS 额度）。

## ADR-002：采用 2.5D 分层渲染而非重度 3D (SceneKit / RealityKit)
- **日期**：2026-12-01 | **状态**：已采纳（符合总指令 Section 8.1）
- **决策**：打字机外观采用 10 层 2.5D 分层架构（矢量几何 + 3 张可平铺通用微纹理 + JSON 主题色板），静态层启用离屏缓存，动态层仅驱动字锤、色带、滚轴纹路与键帽。
- **理由**：在显著降低个人开发者 3D 建模/贴图成本、内存占用与发热的同时，更容易达成统一温润的编辑部插画美学，且扩充 3+ 款机型零新增视图代码。

## ADR-003：权威 `UITextView` 桥接 + `markedTextRange` 隔离保障中文 IME
- **日期**：2026-12-01 | **状态**：已采纳
- **决策**：使用 `UIViewRepresentable` 封装 `TypewriterTextView` 作为文本编辑唯一权威源；当 `markedTextRange != nil` 时抑制上屏音效与字锤动画；超过 4 字符的单次增量判定为批量粘贴，改为触发单次卷纸反馈而非逐字动画。
- **理由**：彻底规避中文拼音、日文假名输入重字/候选崩溃问题，同时原生获得外接蓝牙键盘、选区复制粘贴与 UndoManager。

## ADR-004：确定性油墨渲染采用“纯 Unicode + 持久化 `renderSeed` + Core Text 同步绘制”
- **日期**：2026-12-01 | **状态**：已采纳
- **决策**：`Document` 持久化 `renderSeed: Int64`（按 bitPattern 转 `UInt64` 喂给 SplitMix64）；编辑器内采用 `UITextView`（已提交文字透明、组合态可见）+ 对齐行片段的 `InkOverlayLayer`；预览与导出共用同一 `InkRenderEngine` 与 Core Text 排版规则。
- **理由**：保证正文可自由编辑与全文搜索、CJK 断行与字体回退 100% 正确、每次打开和导出字迹完全一致。

## ADR-005：默认中英文字体组合与安装包体积控制
- **日期**：2026-12-01 | **状态**：默认采纳（待确认体积偏好）
- **决策**：3 套 MVP 字体方案选用商业授权明确的开源字体组合：
  1. `Courier Prime` (SIL OFL 1.1) + `Noto Serif SC` Regular（精简/常用子集）
  2. `Special Elite` (Apache 2.0) + `Noto Serif SC` Regular
  3. `Courier Prime` + `LXGW WenKai Lite` (SIL OFL 1.1)  
  所有方案配置 `CTFontDescriptor` 级联回退至 Apple 系统 `PingFang SC` / `New York` / `Courier New`，防止任何生僻字缺字。
- **理由**：商业发布 100% 合规，兼顾英文真实打字机与中文文艺/手写书信审美，并将总字体包体积控制在 ~15 MB 左右。

## ADR-006：统一 `Document` + 独立 1-to-0..1 业务 Metadata 实体模型
- **日期**：2026-12-01 | **状态**：已采纳
- **决策**：采用 `Document` 作为日记、信件、明信片的统一主实体，分别按需关联 `JournalMetadata`、`LetterMetadata`、`PostcardMetadata`，所有大型照片仅存 `Application Support/RetroTypewriter/Media/` 并以相对路径记录在 `DocumentAttachment`。
- **理由**：首页最近作品、全文搜索、收藏、统一编辑器与统一导出引擎只需操作 `Document`，大幅降低复杂度；相对路径防止系统容器路径变更失效；Optional 关系为 Phase 6 可选 CloudKit 同步预留兼容基础。

## ADR-007：默认键盘模式与真实打字机模式默认值
- **日期**：2026-12-01 | **状态**：默认采纳
- **决策**：新安装用户默认 `keyboardMode = .system`、`realisticModeEnabled = false`、`writingPromptsEnabled = true`、`soundEnabled = true`（`soundVolume = 0.8`）、`hapticsEnabled = true`。
- **理由**：确保中文与全球用户首次打开即可无缝输入母语且支持自由修改；复古英文机械键盘与真实打字机模式在编辑器与设置中提供一键快捷切换。

## ADR-008：音频会话采用 `.ambient` 混音模式
- **日期**：2026-12-01 | **状态**：已采纳
- **决策**：`SoundEngine` 默认配置 `AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])`。
- **理由**：遵循 Section 8.4，不强制打断用户正在聆听的音乐或播客，同时自动响应 iPhone 静音拨片并处理来电中断恢复。

## ADR-009：MVP 商业化与默认 Bundle ID / 部署目标约定
- **日期**：2026-12-01 | **状态**：待人工确认
- **默认值**：
  - 最低系统版本：`iOS 17.0`
  - 默认建议 Bundle ID：`com.homxuwang.retrotypewriter`（可在 Phase 1 启动前按你的 Apple Developer Team 调整）
  - MVP 阶段所有基础核心与首批素材开放体验，代码层面预留 `EntitlementService` + StoreKit 2 接口（Phase 6 正式启用一次性买断 Pro，建议 \$6.99–\$9.99，永不锁死用户既有日记）。

## ADR-010：编辑器采用显式 TextKit 1 (`NSLayoutManager`) 锁定 `InkOverlayView` 像素对齐
- **日期**：2026-12-01 | **状态**：已采纳（Phase 1 实装）
- **决策**：`InkBackedTypewriterTextView` 显式构造 `NSTextStorage + NSLayoutManager + NSTextContainer`（TextKit 1），将已提交字符前景色设为 `.clear`、IME `markedTextStyle` 设为可见下划线油墨色，由 `InkOverlayView` 仅枚举可见视口内的 `lineFragment` 并通过 `NSLayoutManager.location(forGlyphAt:)` 获取精确基线，调用 `InkRenderEngine.drawDeterministicLine(...)` 绘制确定性油墨。
- **理由**：避免 TextKit 2 隐式降级或双排版漂移，实现光标、选区高亮、中文拼音下划线与确定性油墨的 0px 对齐，并天然支持 10,000+ 字符视口裁剪。

## ADR-011：`SoundEngine` 内置物理建模 PCM 合成基线并支持真实录音无缝热替换
- **日期**：2026-12-01 | **状态**：已采纳（Phase 1 实装）
- **决策**：在真实录制音效包入库前，`MechanicalSoundSynthesizer` 于启动期预生成 6 组略有差异的按键、空格、退格、回车、黄铜铃声、卷纸与退纸 PCM 缓冲；若 `Resources/Sounds/` 中存在 `key_01..06.caf/.wav` 等真实采样，`TypewriterSoundEngine` 自动优先解码替换。
- **理由**：保证 Phase 1 开箱即具备零版权风险、低延迟、可重叠播放的真实感机械音效体验，且后续升级工作室录音零代码改动。

## ADR-012：8 种心情与 5 种天气采用原创代码手绘矢量 + 水彩光晕（零系统 Emoji）
- **日期**：2026-12-05 | **状态**：已采纳（Phase 2 实装）
- **决策**：在 `VintageArtworkViews.swift` 中通过 SwiftUI `Canvas` 统一绘制暖棕细线（`#5C4A3D`）与柔和复古水彩光晕的 8 种心情及 5 种天气图标，同时服务于首页、日历微标、时间轴、编辑器与详情页。
- **理由**：彻底规避普通系统 Emoji 破坏复古编辑部视觉一致性的问题，保证任意分辨率清晰无锯齿、零外部版权风险且包体增量为 0 KB。

## ADR-013：生活照片采用 `FileStorageService` 相对路径 + 重绘剥离 EXIF + 两阶段安全删除
- **日期**：2026-12-05 | **状态**：已采纳（Phase 2 实装）
- **决策**：相册选图经 `UIGraphicsImageRenderer` 重绘缩放为 ≤2400px 主图与 ≤480px 缩略图写入 `<Application Support>/RetroTypewriter/Media/<documentID>/`，SwiftData 仅记录相对路径与 SHA-256 校验和；删除作品时先提交 SwiftData 事务成功后再删除磁盘目录，并辅以冷启动延迟孤立目录清理（10 分钟安全期）。
- **理由**：防止 SwiftData SQLite 膨胀、自动剥离照片 GPS 隐私元数据、避免 iOS 容器路径更新导致破图，并确保数据库异常回滚时绝不误删磁盘照片。

## ADR-014：邮票、动态日期邮戳、火漆与明信片正反面共用 Core Graphics 绘制管线
- **日期**：2026-12-06 | **状态**：已采纳（Phase 3 实装）
- **决策**：`StationeryRenderer` 与 `CorrespondenceRenderEngine.drawPostcardFront/Back` 均采用 Core Graphics + Core Text 实现，SwiftUI 实时预览通过 `Canvas.withCGContext` 直接调用同一绘制函数，与离线 PNG/JPEG/PDF 导出共享 100% 相同渲染逻辑。
- **理由**：彻底消除预览与导出之间的版式/字迹/邮票位置差异，保证 300 DPI PDF 矢量清晰锐利且包体零位图膨胀。

## ADR-015：明信片正面采用 CoreImage 非破坏式复古滤镜
- **日期**：2026-12-06 | **状态**：已采纳（Phase 3 实装）
- **决策**：沙箱中始终保存清晰原图（已剥离 GPS EXIF），`PostcardMetadata.filterID` 仅存储滤镜标识，预览与导出时按需经 `VintagePhotoFilter` 实时渲染。
- **理由**：用户可无限次来回切换 5 种滤镜而不产生多次 JPEG 压缩画质劣化。

## ADR-016：多声道打字音效经由 `AVAudioMixerNode` 汇流至 `AVAudioUnitTimePitch` 实现机型差异化音色
- **日期**：2026-12-06 | **状态**：已采纳（Phase 4 实装）
- **决策**：`TypewriterSoundEngine` 采用 `playerNodes[0..7] -> subMixerNode (AVAudioMixerNode) -> pitchNode (AVAudioUnitTimePitch) -> mainMixerNode` 拓扑，由机型 Manifest 的 `pitchShiftCents` 实时驱动音色特征（Classic Black `0¢`、Cream Ivory `+55¢`、Sage Green `-45¢`），并提供 `playAuditionSequence` 试听节奏。
- **理由**：`AVAudioUnitTimePitch` 仅具备单输入总线，前置 `AVAudioMixerNode` 可确保全部 8 路并发声道永不断连，同时无需重复打包 3 套大体积音频即可提供清晰可辨的机型声学差异。

## ADR-017：12 款手帐贴纸采用归一化 `[0, 1]` 坐标 + 共享 Core Graphics 管线，并解耦 StoreKit 2 权限边界
- **日期**：2026-12-06 | **状态**：已采纳（Phase 4 实装）
- **决策**：
  1. 所有装饰贴纸持久化为归一化 `[0.06, 0.94]` 坐标（`DecorationPlacement`），相对基准画布宽度 `420pt` 等比缩放，编辑器交互层、只读详情页与离屏 PNG/JPEG/A4 PDF/明信片正反面共用 `StickerRenderer.drawDecorations`，实现 100% 位置一致且不拦截底层文字输入；
  2. 新增 `EntitlementServiceProtocol` + `FreeMVPStoreEntitlementService` 隔离后续 StoreKit 2 内购扩展，并在协议层硬约束 `canEditExistingDocument` 恒为 `true`。
- **理由**：彻底消除不同屏幕尺寸与导出画幅下的贴纸偏移，同时保障 Local-First 承诺与后续商业化零侵入扩展。

## ADR-018：UI 自动化测试采用 `--uitesting` 内存隔离与 Release 归档编译双重 CI 门禁
- **日期**：2026-12-06 | **状态**：已采纳（Phase 5 实装）
- **决策**：
  1. `RetroTypewriterApp` 检测 `--uitesting` 启动参数时自动启用内存 `ModelContainer` 并支持 `--skip-onboarding`，确保 XCUITest 100% 可重复、零污染本地数据；
  2. GitHub Actions `macos-15` 流水线统一校验三项门槛：全量 XCTest（33 项）+ 全量 XCUITest（3 条核心用户路径）+ `Release` 泛型 iOS（`generic/platform=iOS`）编译归档就绪检查。
- **理由**：在不具备本机自动签名的 CI 环境中，最大化提前暴露 Release 优化编译、Asset Catalog 打包与 UI 回归问题，保障 TestFlight 归档一次成功。

## ADR-019：StoreKit 2 一次性买断与“写作零弹窗 + 既有作品永不锁死”商业红线
- **日期**：2026-12-06 | **状态**：已采纳（Phase 6 实装）
- **决策**：
  1. 采用 `StoreKit2EntitlementService` 管理一次性买断商品 `com.homxuwang.retrotypewriter.pro.lifetime`，本地开发附带 `RetroTypewriter.storekit` 测试配置并在 `project.yml` 中显式排除出正式 App Bundle；
  2. 编辑器 `EditorSettingsSheet` 仅展示当前已解锁机型与纸张，绝不在用户写作中弹出付费墙；付费入口仅温和呈现于 Studio 典藏横幅、Settings 及主动点击带 `PRO` 徽标的典藏素材时；
  3. 协议层硬保证 `canEditExistingDocument` 恒返回 `true`，任何历史日记、信件与明信片永不因权限变化被锁定。
- **理由**：契合慢生活治愈系工具的克制调性，避免订阅疲劳与破坏心流的付费打断，保护独立开发者长期口碑。

## ADR-020：零版权程序化环境白噪音、应用锁安全边界与无破坏性 Schema 演进
- **日期**：2026-12-06 | **状态**：已采纳（Phase 6 实装）
- **决策**：
  1. `AmbientSoundEngine` 采用纯程序化跨边界淡入淡出合成 PCM 缓冲（细雨粉红噪声、壁炉布朗噪声+微噼啪、咖啡馆低通环境声），独立 `.ambient` 混音，零版权风险且 0 KB 音频包体膨胀；
  2. Face ID / Touch ID 应用锁（`AppLockService`）、环境音偏好与可选 iCloud 同步偏好均以命名空间键值存入 `UserDefaults`，时光信件直接复用 `RetroSchemaV1.LetterMetadata.unlockAt`，实现 v1.0 → v1.1 **零 SwiftData 破坏性迁移**；
  3. 应用锁诚实界定为“设备级屏幕访问保护（依赖 iOS Data Protection 静态保护）”，不宣称自定义加密。
- **理由**：零迁移风险保护已升级老用户数据，零外部素材风险降低上架合规成本。



