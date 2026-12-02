# Retro Typewriter — 软件架构与核心技术论证 (ARCHITECTURE)

> 文档版本：v1.0 (Phase 0 Baseline)  
> 最低部署目标：iOS 17.0（iPhone 优先，兼容 iPad 自适应，架构预留 macOS 扩展能力）  
> 核心架构范式：Feature-based MVVM + 解耦 Core Engines + Local-First SwiftData

---

## 1. 总体分层架构

```text
┌────────────────────────────────────────────────────────────────────────┐
│  App Layer (RetroTypewriterApp / AppRouter / AppEnvironment)           │
└───────────────────────────────┬────────────────────────────────────────┘
                                │ Dependency Injection (Protocol-backed)
┌───────────────────────────────▼────────────────────────────────────────┐
│  Features Layer (Feature-based MVVM, SwiftUI Views + @Observable VM)   │
│  Onboarding | Home | Editor | Journal | Letters | Postcards | Studio   │
│  Export | Settings                                                     │
└───────────────────────────────┬────────────────────────────────────────┘
                                │
┌───────────────────────────────▼────────────────────────────────────────┐
│  Engines Layer (与业务页面完全解耦的可复用核心能力)                        │
│  TypewriterEngine (Orchestrator)                                       │
│  ├─ TextInputEngine       (UIKit UITextView 桥接 + IME/硬件键盘隔离)      │
│  ├─ AnimationEngine       (非阻塞事件总线 + 2.5D 机械状态机)               │
│  ├─ SoundEngine           (AVAudioEngine 预加载低延迟混音)                │
│  ├─ HapticEngine          (Core Haptics + UIKit 自动降级)               │
│  ├─ InkRenderEngine       (Core Text 确定性油墨绘制)                     │
│  ├─ ThemeEngine           (Manifest 驱动主题/素材注册表)                  │
│  └─ DocumentRenderEngine  (共享排版度量 + 离线高清 PNG/JPEG/PDF 导出)     │
└───────────────────────────────┬────────────────────────────────────────┘
                                │
┌───────────────────────────────▼────────────────────────────────────────┐
│  Services & Core Layer                                                 │
│  DocumentRepository (SwiftData) | FileStorageService (FileManager)     │
│  ExportService | NotificationService (Phase 6) | EntitlementService    │
│  DesignSystem (DesignTokens) | Localization (String Catalog)           │
└────────────────────────────────────────────────────────────────────────┘
```

---

## 2. 项目目录结构（与 Section 16 对齐）

```text
RetroTypewriter/
├── App/
│   ├── RetroTypewriterApp.swift
│   ├── AppRouter.swift
│   └── AppEnvironment.swift
├── Core/
│   ├── DesignSystem/         # DesignTokens、PaperSurfaceView、通用组件
│   ├── Models/               # SwiftData @Model 与纯值类型领域 DTO
│   ├── Persistence/          # ModelContainer 配置、迁移 SchemaPlan、自动保存协调器
│   ├── FileStorage/          # 照片与导出临时文件管理、孤立文件 GC、校验和
│   ├── Localization/         # String Catalog 辅助与本地写作提示源
│   └── Utilities/            # SplitMix64 确定性随机、节流器、性能时钟
├── Engines/
│   ├── TypewriterEngine/     # 统一编排器 + DocumentEditingConfiguration
│   ├── TextInputEngine/      # UITextView Representable + 自定义复古英文键盘
│   ├── SoundEngine/          # AVAudioEngine 缓冲池 + AudioSession 中断管理
│   ├── HapticEngine/         # CHHapticEngine + UIImpactFeedbackGenerator 降级
│   ├── AnimationEngine/      # 机械动画状态机与 2.5D 分层渲染器
│   ├── InkRenderEngine/      # Core Text / CGContext 确定性油墨与字符公差渲染
│   ├── ThemeEngine/          # AssetCatalog + JSON Manifest 解析 + 主题切换
│   └── DocumentRenderEngine/ # 预览与离线导出共享排版与分页渲染
├── Features/
│   ├── Onboarding/
│   ├── Home/
│   ├── Editor/
│   ├── Journal/
│   ├── Letters/
│   ├── Postcards/
│   ├── Studio/
│   ├── Export/
│   └── Settings/
├── Services/
│   ├── DocumentRepository/
│   ├── ExportService/
│   ├── NotificationService/  # Phase 6 预留协议实现
│   └── PurchaseService/      # EntitlementService + StoreKit 2 预留协议
├── Resources/
│   ├── Assets.xcassets/
│   ├── Themes/               # Typewriters / Papers / Inks / Envelopes JSON & 共享贴图
│   ├── Fonts/                # Courier Prime / Special Elite / Noto Serif SC / LXGW WenKai Lite
│   ├── Sounds/               # 预加载 WAV/CAF 音效包
│   ├── Templates/            # 8 信件模板 + 5 明信片模板 JSON
│   └── Localizable.xcstrings
├── Tests/                    # XCTest / Swift Testing 单元测试
├── UITests/                  # XCUITest 核心用户流程回归
└── Docs/                     # 全部产品与工程设计文档
```

---

## 3. 八大核心技术难点深度论证（Section 22 重点要求）

### 3.1 如何实现高质量机械打字机动画（2.5D 分层 + 非阻塞事件驱动）
- **核心原则**：**文本数据是唯一权威源（Single Source of Truth），动画只是事件驱动的表现层。** 无论用户手速多快，动画绝不能阻塞主线程输入或丢字。
- **2.5D 分层装配架构**：将打字机拆为 10 个独立图层（按 Z 轴由底至顶）：
  1. `ChassisBackLayer`（机身底座与纸槽背景）
  2. `PlatenRollerLayer`（黑色/深灰橡胶滚轴，带径向高光与旋转刻度条纹）
  3. `PaperStageLayer`（承载油墨文本与装饰的真实纸张，随打字/回车做轻量平移与进纸位移）
  4. `PaperBailLayer`（金属压纸横杆与两个小胶轮，覆盖于纸张上方建立前后纵深）
  5. `RulerScaleLayer`（毫米/字符标尺刻度条）
  6. `RibbonVibratorLayer`（色带与金属导向叉，每次击打瞬间上抬 4pt 露出字迹后回落）
  7. `TypebarBasketLayer`（扇形金属字锤槽与动态击打字锤：采用 2–3 枚复用字锤按扇形角度瞬时弹出，40ms 触纸 + 65ms 回弹，避免 40 个独立重型 View 重绘）
  8. `CarriageReturnLeverLayer`（左侧金属回车拨杆，回车或点击时向内摆动）
  9. `ChassisFrontLayer`（机身前盖、烤漆高光与金属细边）
  10. `KeyboardDeckLayer`（仅自定义复古英文机械键盘模式显示，键帽按压下沉 2.5pt 并收缩底部阴影）
- **高性能渲染保障**：
  - 静态机身与金属质感层使用 `.drawingGroup()`（Metal 离屏光栅化缓存），只有字锤、色带、滚轴纹路与当前按压键帽在敲击时做 GPU 变换（`offset` / `scaleEffect` / `rotationEffect`），保持 60 FPS 与极低能耗。
  - 引入 `TypewriterEventBus`（轻量单向事件枚举：`keyStrike(char, column)`, `space`, `backspace`, `marginBell`, `carriageReturn`, `batchPaste(count)`, `paperLoad`, `paperEject`）。快速输入时，字锤动画采用“覆盖重触发（interruptible）”而非队列排队积压。

### 3.2 如何保证原生输入法（尤其是中文 IME）与机械动画兼容
这是几乎所有海外打字机 App 在中文环境下崩溃或重字的根源。我们采用以下严格机制：
1. **权威 `UITextView` 桥接（`TextInputEngine`）**：
   - 使用 `UIViewRepresentable` 封装定制 `TypewriterTextView: UITextView`。原生获得 iOS 全语种输入法、中文拼音/五笔/手写、日文假名、韩文组合、语音输入、系统选区、长按复制粘贴、UndoManager 以及外接蓝牙/妙控物理键盘支持。
2. **`markedTextRange` 精准隔离**：
   - 在 `textViewDidChange(_:)` 中，首先检查 `if textView.markedTextRange != nil`。
   - **当处于拼音/假名组合态（marked text 存在）时**：
     - 允许 `UITextView` 原生显示下划线候选文本（不强行覆写 `textView.text`，绝不破坏光标与候选框）；
     - **抑制**字锤击打动画与“上屏按键音”（可选极轻微的按键触感或完全静默，默认静默防重复爆音），直到用户点选候选词使 `markedTextRange == nil`。
   - **当 `markedTextRange == nil` 且文本相对上次提交快照发生差异时**：
     - 计算提交增量 `delta = newLength - previousCommittedLength`：
     - `delta == 1`（正常单字/单字母输入）：发射 `.keyStrike` 或 `.space` / `.carriageReturn`；
     - `delta == 2...4`（中文词汇一次上屏，如“今天”）：合并为 1 次主击打 + 短间隔轻量连击（最多 2 次，间隔 35ms），既有节奏感又不轰炸耳朵；
     - `delta > 4`（大段粘贴 / 语音整句输入）：判定为 `.batchPaste(delta)`，**不逐字触发动画与音效**，改为触发 1 次“卷纸进纸声”与平滑滚动，彻底杜绝粘贴 5,000 字卡死。
     - `delta < 0`（退格删除）：触发 1 次 `.backspace` 音效与短回退动画。
3. **双键盘模式无缝切换**：
   - 系统键盘模式：`textView.inputView = nil`。
   - 复古英文机械键盘模式：将自定义 SwiftUI/UIKit `RetroMechanicalKeyboardView` 通过 `UIInputView` 挂载到 `textView.inputView`，点击键帽通过 `UITextInput.insertText(_:)` / `deleteBackward()` 写入同一 `UITextView`。用户点切换键时调用 `textView.reloadInputViews()` 瞬时切换，光标位置与正文零损失。
4. **真实打字机模式（可选）实现**：
   - 不篡改 `UITextView` 底层数据安全，在 `shouldChangeTextIn` 委托中拦截普通退格（当 `realisticModeEnabled == true` 且非粘贴时）：可选择禁止删除或将目标字符标记为划除态（使用 `U+0336` 组合删除线或元数据标注区间），且随时切回普通模式后仍可完整编辑。

### 3.3 如何实现稳定、可编辑、可导出的油墨渲染（`InkRenderEngine`）
核心矛盾：**既要让用户像原生 `UITextView` 一样自由选中、移动光标、输入中文，又要呈现每个字符微弱的油墨浓淡、基线微偏、微旋转与边缘颗粒感，且重新打开和导出时 100% 一致。**

我们的工程解法是 **“双层同构 + 确定性种子 + Core Text 统一绘制”**：
1. **数据层纯净**：数据库仅存纯 Unicode `bodyText`（可全文搜索、可复制）+ 单个持久化 `renderSeed: UInt64`（创建文档时随机生成一次并永久存储）。
2. **确定性算法（SplitMix64）**：
   - 对文档中每个可渲染字形，由 `hash(renderSeed, utf16Offset, unicodeScalarValue)` 计算稳定伪随机数，导出：
     - `opacityMultiplier`（如经典黑 `0.86...0.96`，褪色黑 `0.62...0.84`）
     - `baselineJitterY`（拉丁字符 `±0.45pt`，CJK 字符收紧至 `±0.25pt` 保证整洁）
     - `rotationRadians`（拉丁字符 `±0.014 rad`，CJK 字符 `±0.006 rad`）
     - `doubleStrikeOffset`（极微弱 `0.15pt` 二次叠印模拟机械色带纤维渗透感）
   - 只要 `renderSeed` 与字符内容不变，无论重启 App、缩放预览还是导出 A4 PDF，**每一个字的深浅与微偏完全一致**。
3. **编辑器实时同构渲染（解决可编辑与油墨视觉共存）**：
   - 底层 `TypewriterTextView` 保持 `tintColor = inkColor`（显示原生光标与选区高亮），将已提交文字的前景色设为 `.clear`（仅在 `markedTextRange != nil` 时，对组合态文字使用可见半透明油墨色，保证拼音下划线清晰可见！）。
   - 紧贴 `UITextView` 下方（同坐标系、同 `textContainerInset`、同 `lineFragmentPadding`、同 `NSParagraphStyle`）叠加一层 `InkOverlayLayer`（自定义 `CALayer` / `UIView` 使用 **Core Text** 或遍历 `NSLayoutManager` / `NSTextLayoutManager` 行片段绘制）。
   - **长文本（≥10,000 字符）性能保障**：只渲染当前可见视口（`visibleRect` 向上下各预扩 1 屏）内的文本行，并按行缓存 `CGImage` / `CGLayer` 瓦片（按行内容哈希缓存，未修改的历史行零重绘！）。
4. **CJK 安全排版保障**：
   - 绝不手工按空格拆词或手工算字宽；所有断行、避头尾标点（kinsoku）、字体回退完全交给 Apple **Core Text (`CTFramesetter`) / TextKit 2** 处理。
   - 绘制时遍历每个 `CTLine` → `CTRun` → `glyph`，在不改变 `CTLine` 计算出的前进宽度（advance）的前提下，仅在每个字形原位施加微小的 `CGContext` 平移、微旋转与透明度绘制，从而在保留 100% 正确中英文混排、断行与标点挤压的同时呈现真实打字机油墨感。
5. **预览与导出 100% 一致**：
   - `DocumentRenderEngine` 直接调用同一个 `InkRenderEngine.drawText(...)` 函数向高分辨率 `CGContext`（PNG/JPEG）或 `UIGraphicsPDFRenderer`（矢量 PDF，文字保持清晰锐利且可选中或高 DPI 渲染）输出，彻底杜绝“预览和导出不一样”或“截图模糊裁切”。

### 3.4 如何复用日记、信件、明信片的编辑器
采用 **核心编辑器 + 策略配置（`DocumentEditingConfiguration`）** 模式，杜绝三套重复编辑器：
- **唯一核心视图**：`TypewriterEditorView` + `TypewriterEditorViewModel`。
- **差异点通过轻量 Slot 与 Configuration 注入**：

| 维度 | Journal（日记） | Letter（信件） | Postcard（明信片背面） |
|---|---|---|---|
| **纸张版式规则 (`PaperLayoutSpec`)** | 单栏纵向连续纸张（可自由加长分页） | 典雅信纸版式（较宽天头地脚 + 页边距） | 固定 3:2 比例背面左侧 54% 正文列（右侧为邮票/邮戳/地址槽） |
| **顶部上下文 Slot** | 日期 + 心情 + 天气 + 标签 + 照片入口 | 收件人 / 日期 / 信件标题折叠条 | 正面/背面切换胶囊 + 邮票/邮戳快捷入口 |
| **底部/末尾 Slot** | 照片贴纸预览条 | 落款署名行 + 「装入信封」主流程按钮 | 右栏收件人/地址输入区 |
| **完成动作** | 自动保存并归档至日记 | 进入 `Letter Preview` → `Envelope Customization` | 翻转进入 `Postcard Preview` → 导出 |
| **共享引擎** | **100% 共享** `TextInputEngine`、`AnimationEngine`、`SoundEngine`、`HapticEngine`、`InkRenderEngine`、`AutoSaveCoordinator` | 同左 | 同左 |

### 3.5 如何使用少量素材实现多种高质量打字机机型
- **核心思路：1 套共享机械几何骨架 + 少量共享通用金属/噪点贴图 + 纯配置 JSON 驱动外观。**
- 每台打字机由一个 `TypewriterThemeDescriptor`（JSON）完整定义：
  - `chassisPrimaryHex` / `chassisSecondaryHex` / `chassisHighlightGradient`（机身烤漆主色、阴影色、光泽度）
  - `keycapStyle`（`.vintageRoundRing` 复古圆形金属镶边键帽 / `.midCenturyCushion` 中世纪圆角枕形键帽）
  - `keycapFillHex` / `keycapRingHex` / `keycapLegendHex`
  - `metalFinish`（`.brushedChrome` / `.agedBrass` / `.matteGunmetal`）
  - `platenColorHex` / `accentStripeHex`
  - `animationProfile`（击打弹性刚度、回弹阻尼、滑架惯性系数）
  - `soundPackID` / `defaultPaperID` / `defaultInkID`
- **共享纹理贴图仅需 3 张极小可平铺 PNG（总计 < 150 KB）**：
  1. `tex_enamel_micrograin.png`（机身烤漆细微磨砂颗粒，overlay 混合）
  2. `tex_brushed_metal.png`（压纸杆、拨杆与键帽镶边拉丝金属质感）
  3. `tex_rubber_platen.png`（滚轴橡胶微颗粒）
- **收益**：新增 1 台打字机只需编写 1 份 ~40 行 JSON 配置 + 1 张缩略预览图（或程序直出），**零新增 SwiftUI 视图代码**。

### 3.6 如何保证未来主题素材持续扩展（`ThemeEngine` + `AssetCatalog`）
- 全部 12 类素材均实现统一元数据协议 `AssetDescriptor`：
  `id`, `type`, `localizedNameKey`, `resourcePath`, `previewPath`, `version`, `author`, `licenseID`, `isFree`, `isPro`, `minSchemaVersion`, `source (.bundled | .onDemand | .localPack)`。
- 启动时 `AssetCatalog` 扫描 `Resources/Themes/catalog_index.json` 并加载全部内置素材包；未来引入 Pro 素材包或节日主题时，只需注册 `RemotePackProvider`（基于 Apple On-Demand Resources 或 CDN ZIP 校验解压至 Application Support），业务层与引擎层代码**零修改**。
- 装饰贴纸坐标使用相对于纸张内容区的标准化坐标 `normalizedX ∈ [0, 1]`、`normalizedY ∈ [0, 1]`、`scale`、`rotation`、`pageIndex`，保证在 iPhone SE、iPhone 16 Pro Max、iPad 与 A4 300 DPI PDF 上位置完全一致。

### 3.7 如何控制个人开发者的开发及维护成本
1. **零后端 & 零第三方运行时依赖**：省去服务器费用、账号风控、鉴权接口、SDK 升级崩溃与隐私合规审查负担。
2. **纯 Swift 原生技术栈**：SwiftUI + SwiftData + Core Text + AVFoundation + Core Haptics，全部属于 Apple 长期稳定一等公民框架。
3. **代码工程可维护性**：
   - 使用 `XcodeGen` (`project.yml`) 声明式管理 Xcode 工程，避免 AI 与人工协同修改 `.pbxproj` 冲突；
   - 将无 UI 依赖的核心算法（确定性油墨计算、文本事件增量解析、分页计算、主题校验、数据模型逻辑）拆分至可独立单元测试的模块，确保每阶段改动可快速回归验证。
4. **美术与音效精准投入**：通过“程序化材质 + 参数化打字机”压缩 70% 美术工作量，把预算和精力集中在最能提升商业颜值的点睛资产上（手绘心情、邮票、火漆、真实机械采样）。

### 3.8 如何保证产品具有商业上架级别的视觉体验
1. **克制的编辑部美学（Editorial Analog）**：严格执行 `DesignTokens`，用留白、暖色投影、纸张微纹与衬线/等宽字体的节奏对比建立高级感。
2. **“触感”贯穿始终**：点击键帽有阴影收缩与声/触同步、纸张切换有真实换纸微动效、信件装封有折纸与火漆压印、明信片有 3D 物理翻转。
3. **零占位交付原则**：每个 Phase 验收前检查所有空态、暗色模式、中英文长短文案、小屏与大屏适配，绝不用“Coming Soon”或占位色块敷衍。
4. **所见即所得的高清社交分享图**：4:5 与 A4 PDF 导出自带精致暖色纸面与柔和边框留白，用户发到小红书/Instagram 即可获得自带复古滤镜的作品感，形成自然传播。

---

## 4. 本地开发环境检查与构建验证策略

### 4.1 Phase 0 环境实测结果（2026-12-01）
| 检查项 | 实测结果 | 说明 |
|---|---|---|
| 当前工作目录 | `/home/antigravity/homxuwang/retro-typewriter` | 空仓库，仅含 `.git`，`main` 分支无历史提交 |
| 操作系统 | Ubuntu 24.04.5 LTS (`x86_64` Linux) | 云端开发沙箱，非 macOS |
| Git | `git 2.56.1`，已绑定 `origin -> github.com/homxuwang/retro-typewriter.git` | 可正常提交与推送 |
| Xcode / `xcodebuild` / `swift` / `simctl` | **未安装（Linux 不可运行 Xcode/iOS SDK）** | 无法在当前沙箱内本地编译 iOS 目标或启动 iOS 模拟器 |
| 辅助工具 | `python3`, `node`, `gh`, `jq` 可用 | 可用于 JSON 校验、资源脚本与 GitHub PR/CI 管理 |

### 4.2 跨环境编译与验收协作策略（详见 `DECISIONS.md` ADR-001）
由于云端容器为 Linux，自 Phase 1 起采用 **“双闭环验证策略”**：
1. **自动化 macOS CI（推荐配置）**：在仓库加入 `.github/workflows/ios-ci.yml`（运行于 GitHub Hosted `macos-15` + Xcode），每次 Push 自动通过 `xcodegen generate` 生成工程，执行 `xcodebuild build-for-testing` 与 iOS Simulator 单元测试，真实产出编译与测试日志，绝不伪造结果。
2. **开发者本机 Xcode 真机/模拟器验收**：视觉质感、中文输入法手感、Core Haptics 触觉、低延迟音效混音、60 FPS 动画与照片/分享系统弹窗，统一在你的 Mac + iPhone/iPad 真机上按 `ACCEPTANCE_TESTS.md` 逐项实测验收。

---

## 5. 技术风险与缓解方案

| 风险 ID | 风险描述 | 严重度 | 缓解策略 |
|---|---|---|---|
| **R-01** | 中文 IME 组合态触发重复字符、重复音效或光标错位 | 高 | 严格以 `UITextView` 为唯一输入权威源，通过 `markedTextRange != nil` 隔离事件，Phase 1 编写 IME 单元测试并做真机拼音实测。 |
| **R-02** | `InkOverlayLayer` 与底层 `UITextView` 排版出现 1–2px 漂移导致选区高亮错位 | 高 | 两者共享同一 `NSAttributedString`、`UIFont`、`NSParagraphStyle`、`textContainerInset` 与 `lineFragmentPadding`；且直接复用 `UITextView.layoutManager` / `textLayoutManager` 的行片段坐标，不另起一套不同步的换行算法。 |
| **R-03** | 10,000 字符长文实时油墨重绘导致掉帧或导出 OOM | 中高 | 编辑器仅绘制可见视口 + 按行内容哈希缓存瓦片；导出采用分块/逐页 `autoreleasepool` 渲染，大图限制峰值像素尺寸（如最大长边 3600px），避免内存尖峰。 |
| **R-04** | 中文字体文件过大导致 App 安装包膨胀（如完整 Noto Serif SC 单个字体可达 20MB+） | 中 | 采用 **LXGW WenKai Lite** + **Noto Serif SC Regular（按 GB2312 + 常用繁体/标点精选子集或精简版本）**，目标全字体包控制在 12–18 MB 内，缺字平滑回退至系统 `PingFang SC` / `STSong`。 |
| **R-05** | 快速连续打字时音频播放延迟或爆音/破音 | 中 | 使用 `AVAudioEngine` + 多个预分配 `AVAudioPlayerNode` 轮转池，PCM 缓冲启动即解码驻留内存，配置温和软限幅与随机音高微调（±1.5%）。 |
| **R-06** | 当前云端沙箱无本地 Xcode 导致阶段内即时编译反馈变慢 | 中 | 通过 GitHub Actions `macos-15` CI 自动编译跑测 + 本机 Xcode 联合验证，确保每阶段提交均经过真实 Xcode 工具链检验。 |
