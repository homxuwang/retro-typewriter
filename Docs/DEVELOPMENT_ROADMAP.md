# Retro Typewriter — 分阶段开发路线图与任务拆解 (DEVELOPMENT_ROADMAP)

> 文档版本：v1.0 (Phase 0 Baseline)  
> 纪律要求：**严格分阶段执行；每个阶段完成后必须完成编译验证、测试验收与文档更新，经开发者人工确认后方可进入下一阶段。**

---

## 1. 阶段总览（对齐 Section 19）

| 阶段 | 名称 | 核心里程碑目标 | 关键退出门槛（Exit Gate） |
|---|---|---|---|
| **Phase 0** | 产品与技术设计 | 12 份设计文档 + 6 份项目管理文档齐备，技术难题论证清晰，环境检查完成 | 开发者人工审阅并批准 Phase 0 文档与 ADR 决策 |
| **Phase 1** | 核心打字机引擎 | 工程可编译运行；1 款高质量打字机；中英输入与自定义英文键盘；声画触与确定性油墨；自动保存与基础 PNG 导出 | 真机/模拟器实测输入流畅无重字、油墨一致、导出无裁切、核心单测全绿 |
| **Phase 2** | 日记模块与书桌首页 | 完整 Home 书桌、日记 CRUD、8 心情/5 天气、月历/时间轴、搜索筛选、照片附件、详情与编辑 | 连续记录、筛选搜索、退后台恢复与删除清理全部验收通过 |
| **Phase 3** | 信件与明信片 + 完整导出 | 8 信件模板、装封与火漆流程、5 明信片模板与 3D 双面翻转、完整 PNG/JPEG/多页 A4 PDF 与系统分享 | 信件换主题不丢字、双面明信片与多页 PDF 导出零裁切 |
| **Phase 4** | 视觉素材、Studio 与体验优化 | 3 款打字机、完整 6 纸/5 墨/3 字体/12 贴纸、Studio、深色模式、iPad 布局、中英国际化、Accessibility | 视觉一致性审计通过、无占位素材、iPad 与深色模式验收通过 |
| **Phase 5** | MVP 验收与上架准备 | 全量功能/性能/崩溃/长文导出回归测试、隐私政策、`PrivacyInfo.xcprivacy`、App Icon/截图方案与 TestFlight 准备 | 满足全部 Section 20 验收清单，交由开发者手动确认发布 |
| **Phase 6** | 商业化及后续迭代 | 按 MVP 反馈迭代：StoreKit 2 买断内购、高级素材包、CloudKit 同步、应用锁、未来信件、环境音、小组件、macOS | 按版本迭代规划执行 |

---

## 2. 逐阶段详细任务拆解 (WBS)

### Phase 0 — 产品与技术设计（当前阶段）
- [x] P0.1 本地开发环境与仓库状态检查（OS / Git / Xcode / Simulator）
- [x] P0.2 竞品分析与开源/字体许可证核查
- [x] P0.3 输出 12 份 `Docs/` 完整设计与工程规范文档
- [x] P0.4 输出 6 份根目录项目管理文档（`AGENTS.md`, `README.md`, `CHANGELOG.md`, `PROGRESS.md`, `DECISIONS.md`, `KNOWN_ISSUES.md`）
- [ ] P0.5 **人工验收与签字确认**（停止点）

### Phase 1 — 核心打字机引擎
- [ ] P1.1 工程脚手架初始化：`project.yml`（XcodeGen）+ App / Tests / UITests Targets + GitHub Actions `macos-15` CI 工作流 + `Localizable.xcstrings` 骨架
- [ ] P1.2 `Core/DesignSystem`：`DesignTokens`（色板、排版、间距、阴影、动效）与基础 `PaperSurfaceView`
- [ ] P1.3 `Core/Models` & `Core/Persistence`：`RetroSchemaV1` SwiftData 实体定义、`DocumentRepository`、`AutoSaveCoordinator`
- [ ] P1.4 `Engines/TextInputEngine`：
  - `TypewriterTextView`（UIKit `UITextView` 桥接，完整隔离 `markedTextRange`、批量粘贴检测、外接键盘支持、普通/真实打字机模式）
  - 自定义复古英文 QWERTY 机械键盘（`UIInputView` 切换，大小写/数字标点/长按连删）
- [ ] P1.5 `Engines/InkRenderEngine`：SplitMix64 确定性算法 + Core Text 行片段缓存绘制 + 经典黑/褪色黑油墨 + `Courier Prime` & `Noto Serif SC` 级联字体
- [ ] P1.6 `Engines/AnimationEngine` & `Engines/TypewriterEngine`：Classic Black 2.5D 分层机械视图 + 非阻塞事件总线（按键、字锤、色带、滑架、回车拨杆、行末铃声、进退纸）
- [ ] P1.7 `Engines/SoundEngine` & `Engines/HapticEngine`：`AVAudioEngine` 多样本低延迟混音（`.ambient` 不打断音乐）+ `CHHapticEngine` / UIKit 降级
- [ ] P1.8 `Engines/DocumentRenderEngine`（基础版）：共享排版度量 + 原始比例高清 PNG 离线导出 + 系统分享
- [ ] P1.9 Phase 1 单元测试（确定性油墨、IME 增量解析、批量粘贴节流、自动保存恢复）与人工真机验收

### Phase 2 — 治愈系日记模块与书桌首页
- [ ] P2.1 主应用导航框架（iPhone 4-Tab Bar / iPad `NavigationSplitView` 骨架）+ 轻量 `Onboarding`
- [ ] P2.2 `Features/Home`：我的书桌（时段问候、当前打字机展示、今日心情徽章、≤2 次点击开始/继续创作、三大快捷入口、本地写作提示卡片、最近作品）
- [ ] P2.3 原创 8 种手绘心情与 5 种手绘天气矢量资产接入 + `MoodPickerView`
- [ ] P2.4 `Core/FileStorage`：照片压缩裁剪、剥离 GPS EXIF、本地相对路径存储与孤立文件 GC
- [ ] P2.5 `Features/Journal`：日记编辑器元数据槽（日期/心情/天气/标签/照片）、同日多篇支持、`JournalCalendarView`（月历心情标识）、`JournalTimelineView`、全文搜索、心情/标签/收藏筛选、`JournalDetailView`（复制/编辑/删除二次确认）
- [ ] P2.6 Phase 2 单元测试（搜索筛选、同日多篇、删除与文件清理）与人工验收

### Phase 3 — 复古信件、明信片与完整导出系统
- [ ] P3.1 `Features/Letters`：8 款信件模板 JSON + `LetterTemplatePickerView` + 复用统一编辑器（`.letter` 策略：收件人/寄件人/日期/标题/落款，换纸换主题不丢字）
- [ ] P3.2 `LetterPreviewView` + `EnvelopeCustomizationView`（4 信封 + 3 火漆 + 6 邮票 + 折纸装封与火漆盖章仪式动画）
- [ ] P3.3 `Features/Postcards`：5 款明信片模板 JSON + 正面编辑（`PhotosUI` + 复古滤镜 + 标题/地点/日期）+ 背面复用统一编辑器（左正文 + 右收件人/邮票/动态日期邮戳）
- [ ] P3.4 `PostcardPreviewView`（交互式 3D 翻转，支持 Reduce Motion 降级）
- [ ] P3.5 `Engines/DocumentRenderEngine`（完整版）+ `ExportPreviewView`：原始比例 PNG/JPEG、4:5 社交图、长文多页 A4 PDF、明信片正/背/拼图/双页 PDF、存相册与 Files、系统分享
- [ ] P3.6 Phase 3 单元测试（多页分页边界、明信片正反面渲染、信件切换主题内容保全）与人工验收

### Phase 4 — 视觉素材补齐、创作工作室与体验优化
- [ ] P4.1 `Engines/ThemeEngine` 完整数据驱动配置：补齐 Cream White & Sage Green 机型、全部 6 款纸张、5 款油墨、3 套字体（加入 `Special Elite` & `LXGW WenKai Lite`）
- [ ] P4.2 标准化坐标装饰贴纸系统（12 个原创贴纸、拖拽/缩放/旋转、`DocumentRenderEngine` 坐标一致导出）
- [ ] P4.3 `Features/Studio`（统一素材库陈列、音效试听、默认配置管理）+ `Features/Settings`（音效/触觉/键盘/真实模式/写作提示/外观/语言/隐私与开源许可页）
- [ ] P4.4 体验精修：深色模式（保留纸张与打字机材质）、iPad 完整自适应布局、中英 `Localizable.xcstrings` 100% 补全、VoiceOver / Reduce Motion / Dynamic Type 审查、动画与音效细节打磨
- [ ] P4.5 预留 `EntitlementService` 协议层（MVP 免费全开，不弹付费墙）
- [ ] P4.6 Phase 4 视觉与交互人工验收

### Phase 5 — MVP 验收与 App Store 上架准备
- [ ] P5.1 全量功能回归 + XCUITest 核心路径自动化测试（新建日记/写信/做明信片/导出）
- [ ] P5.2 真机性能专项审计（Instruments：10,000 字符编辑、500 篇文档列表流畅度、长文高分导出峰值内存、帧率与能耗）
- [ ] P5.3 隐私合规：`PrivacyInfo.xcprivacy`、`Info.plist` 权限文案（仅在保存相册时按需声明）、中英文隐私政策文档
- [ ] P5.4 上架资产准备：App Icon 方案、中英文 App Store 标题/副标题/关键词/描述、6.7"/6.5"/iPad 截图视觉方案、TestFlight 构建包说明
- [ ] P5.5 最终人工验收报告（**不自动发布，交由开发者确认提审**）

### Phase 6 — 商业化与后续迭代（MVP 上线验证后启动）
- [ ] P6.1 StoreKit 2 一次性买断 Pro 解锁（\$6.99–\$9.99）、恢复购买、交易监听与退款状态同步（保障已创作日记永不锁定）
- [ ] P6.2 高级机型 / 主题素材包（支持 On-Demand Resources 扩展）
- [ ] P6.3 可选 CloudKit 私有库同步与冲突处理
- [ ] P6.4 Face ID / Touch ID 应用锁（`LocalAuthentication`，明确界定应用锁与加密边界）
- [ ] P6.5 “写给未来的自己”本地封存日期与本地通知提醒
- [ ] P6.6 环境白噪音、节日限定主题、桌面小组件与 macOS 原生版本
