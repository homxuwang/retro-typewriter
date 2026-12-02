# Retro Typewriter — 信息架构与用户流程 (USER_FLOW)

> 文档版本：v1.0 (Phase 0 Baseline)  
> 覆盖范围：Section 14 全部 21 个核心页面的信息架构、导航关系与端到端用户流程。

---

## 1. 全局信息架构 (Information Architecture)

```text
Retro Typewriter (iOS 17+)
├── [首次启动] Onboarding (可跳过，完成后写入 hasCompletedOnboarding)
└── [主框架] MainShell (iPhone: 4-Tab Bar / iPad: NavigationSplitView 侧边栏)
    ├── Tab 1: Home — 我的书桌 (HomeDeskView)
    │   ├── 快捷进入 → Typewriter Editor (新建/继续上次/写日记/写信/做明信片)
    │   ├── 点击打字机预览 → Typewriter Picker (Sheet)
    │   ├── 点击今日心情 → Mood Picker (Sheet)
    │   └── 点击最近作品 → Journal Detail / Letter Preview / Postcard Preview
    │
    ├── Tab 2: Journal — 日记 (JournalRootView)
    │   ├── 视图切换：Journal Calendar (月历) ⇄ Journal Timeline (时间轴)
    │   ├── 搜索栏 + 心情/标签/收藏筛选条
    │   ├── 新建日记 → Typewriter Editor (.journal 模式)
    │   └── 点击条目 → Journal Detail
    │       ├── 编辑 → Typewriter Editor (.journal 模式)
    │       └── 导出 → Export Preview
    │
    ├── Tab 3: Letters — 信件与明信片 (CorrespondenceRootView)
    │   ├── 分段 A：Letter Collection (信件草稿 / 已完成 / 收藏)
    │   │   ├── 新建信件 → Letter Template Picker → Letter Editor (统一打字机引擎 .letter 模式)
    │   │   ├── 预览与装封 → Letter Preview → Envelope Customization → Export Preview
    │   │   └── 点击已有信件 → Letter Preview
    │   └── 分段 B：Postcard Collection (明信片草稿 / 已完成 / 收藏)
    │       ├── 新建明信片 → Postcard Editor (正面照片/滤镜 + 背面统一打字机引擎 .postcard 模式)
    │       ├── 翻转预览 → Postcard Preview → Export Preview
    │       └── 点击已有明信片 → Postcard Preview
    │
    └── Tab 4: Studio — 创作工作室 (StudioView)
        ├── Typewriter Picker (机型收藏与预览)
        ├── Paper Picker (纸张库)
        ├── Ink Picker (油墨库)
        ├── Font / Sound / Envelope / WaxSeal / Stamp / Sticker 预览分类
        └── Settings (应用设置 / 音效触觉 / 键盘模式 / 写作提示 / 外观 / 语言 / 许可)
```

---

## 2. 全量 21 个页面导航关系图

```mermaid
flowchart TD
    OB["Onboarding"] --> HOME["Home / My Desk"]
    HOME -->|"<=2 次点击"| EDITOR["Typewriter Editor (Unified)"]
    HOME --> TWP["Typewriter Picker"]
    HOME --> MOOD["Mood Picker"]
    HOME --> JDETAIL["Journal Detail"]
    HOME --> LPREV["Letter Preview"]
    HOME --> PPREV["Postcard Preview"]

    JCAL["Journal Calendar"] <--> JTIME["Journal Timeline"]
    JCAL --> JDETAIL
    JTIME --> JDETAIL
    JCAL --> EDITOR
    JTIME --> EDITOR
    JDETAIL --> EDITOR
    JDETAIL --> EXPORT["Export Preview"]

    LCOL["Letter Collection"] --> LTPL["Letter Template Picker"]
    LTPL --> LEDIT["Letter Editor (Unified Engine)"]
    LCOL --> LPREV
    LEDIT --> LPREV
    LPREV --> ENV["Envelope Customization"]
    ENV --> EXPORT
    LPREV --> EXPORT

    PCOL["Postcard Collection"] --> PEDIT["Postcard Editor (Front + Unified Engine Back)"]
    PCOL --> PPREV
    PEDIT --> PPREV
    PPREV --> EXPORT

    EDITOR --> PAPER["Paper Picker"]
    EDITOR --> TWP
    EDITOR --> INK["Ink Picker"]
    EDITOR --> MOOD
    EDITOR --> EXPORT

    STUDIO["Studio / Asset Library"] --> TWP
    STUDIO --> PAPER
    STUDIO --> INK
    STUDIO --> SETTINGS["Settings"]
```

### 2.1 导航承载模式规范
| 目标页面 | 呈现方式 | 原因 |
|---|---|---|
| `Typewriter Editor` / `Letter Editor` / `Postcard Editor` | `fullScreenCover`（沉浸全屏） | 彻底隐藏底部 Tab Bar 与多余导航栏，保障书桌打字沉浸感与键盘空间。 |
| `Paper Picker` / `Typewriter Picker` / `Ink Picker` / `Mood Picker` | `sheet`（中高度 / 自适应 detent） | 轻量切换素材并实时预览纸面变化，关闭即回到写作，不破坏光标。 |
| `Journal Detail` / `Letter Preview` / `Postcard Preview` / `Settings` | `NavigationStack` Push | 保持标准 iOS 右滑返回与阅读层级清晰。 |
| `Letter Template Picker` / `Envelope Customization` / `Export Preview` | `sheet` 或流程内 Push | 形成明确的仪式感线性向导，避免迷路。 |

---

## 3. 核心端到端用户流程

### 流程 A：首次打开与 2 步开始写作（Onboarding → Home → Editor）
1. **首次启动**展示简洁 3 屏 `Onboarding`：
   - 第 1 屏：复古打字机静物氛围 + 品牌定位（支持点击试敲 1 个体验键，立即感受声/触/动画）。
   - 第 2 屏：挑选第一台打字机（Classic Black 默认选中）与第一张纸张。
   - 第 3 屏：进入书桌（“无需登录，所有文字仅存于你的设备”）。右上角始终提供 **跳过**。
2. **进入 Home / 我的书桌**：
   - **路径 1（1 次点击）**：直接点击主 CTA「开始写作」或「继续上次创作」→ 进纸动画 → 进入 `Typewriter Editor`。
   - **路径 2（1 次点击）**：点击快捷卡片「写日记」→ 直接进入今日日记编辑器（已自动填入今日日期）。
   - **路径 3（2 次点击）**：点击「写信」→ 选模板 → 进入信件编辑器；或点击「做明信片」→ 进入明信片编辑器。

### 流程 B：沉浸式打字与自动保存闭环
1. 打开编辑器 → 播放 0.35s 进纸动画（Reduce Motion 开启时淡入）→ 光标就绪。
2. 用户输入文字：
   - **系统键盘模式**：拼音组合态（`markedText != nil`）时不触发敲击声与字锤动画；上屏确认瞬间触发一次精准击打动画、随机样本按键音与轻微触感。
   - **复古英文机械键盘模式**：按下键帽即刻触发下压动画 + 声音 + 触感 + 字符写入。
   - 接近行末（剩余 ~6 字符）触发一次清脆行末铃声；回车触发滑架回归 + 卷纸上移 + 滚轴声。
3. 顶部极简浮动工具条（打字超过 1.5s 自动半透明淡隐，点击纸张上方轻触唤回）：
   - 切换纸张 / 油墨 / 机型 / 键盘模式 / 装饰抽屉 / 预览与导出 / 完成退出。
4. **自动保存机制**：
   - 输入防抖 800ms 自动落盘 SwiftData；
   - 切换素材、点击返回、应用进入 `scenePhase == .background` 或 `.inactive` 时立即强制同步保存；
   - 绝不因退出编辑器或闪退丢失已保存字句。

### 流程 C：治愈系日记记录与回溯
1. **创建**：从 Home 或 Journal 点「写日记」→ 顶部轻量化元数据条可点选日期、8 种手绘心情、5 种天气、添加标签、从相册插入生活照片（自动压缩拷贝至本地 App Sandbox `FileManager`）。
2. **回溯**：
   - 在 `Journal Calendar` 浏览整月心情色彩/手绘微图标分布，点击某天展开当日全部日记（支持同日多篇）。
   - 切换至 `Journal Timeline` 按时间倒序阅读纸张风格摘要卡片。
   - 支持全文关键词搜索（标题 + 正文 + 标签）、按心情筛选、按标签筛选、仅看收藏。
3. **管理**：进入 `Journal Detail` → 阅读完整确定性油墨排版 → 支持重新编辑、收藏、复制副本、导出 PNG/PDF、删除（强二次确认并清理关联照片文件）。

### 流程 D：复古信件完整仪式感流程
```text
[新建信件]
   ↓ 1. Letter Template Picker（8 款模板，支持预览骨架与默认纸张）
   ↓ 2. Letter Editor（统一打字机引擎）
        ├─ 信件抬头区：收件人、日期、信件标题
        ├─ 纸面正文区：机械打字输入（支持随时换纸/换油墨/换字体，绝不丢字）
        └─ 落款区：寄件人、署名、可选贴纸装饰
   ↓ 3. Letter Preview（完整信纸预览，可返回修改或继续装封）
   ↓ 4. Envelope Customization（选 4 款信封 + 3 款火漆印章 + 6 款邮票）
        └─ 仪式感动画：信纸对折 → 滑入信封 → 火漆盖章 + 沉稳触觉反馈
   ↓ 5. 完成作品（status = .completed）→ Export Preview（保存高清图 / A4 PDF / 系统分享）
```

### 流程 E：双面明信片创作与导出流程
```text
[新建明信片]
   ↓ 1. Postcard Editor — 正面编辑
        ├─ 选择模板（5 款）与用户照片（PhotosUI）
        ├─ 可选复古滤镜（Warm Film / Faded Cream / Sepia / Mono / None）
        └─ 编辑正面标题、地点文字、日期
   ↓ 2. 翻转切换至背面编辑（复用统一打字机引擎）
        ├─ 左侧：打字机正文区（支持机械动画、音效、油墨与字体）
        └─ 右侧：邮票选择、邮戳样式、收件人 & 寄语/地址文本、装饰贴纸
   ↓ 3. Postcard Preview（交互式 3D 翻转查看正反面）
   ↓ 4. Export Preview
        └─ 可选导出：仅正面 / 仅背面 / 正反面组合图 / 双页 PDF → 保存相册 / Files / 系统分享
```

### 流程 F：创作工作室与全局配置
1. 进入 `Studio` → 分类卡片浏览打字机、纸张、油墨、字体、音效（支持点击试听单键+回车声）、信封、火漆、邮票、装饰。
2. 设为默认配置后，立即更新 `UserSettings`，新建作品自动继承默认配置；已保存的历史作品保留其自身独立主题配置不受破坏。
3. 进入 `Settings` → 调整音效总开关与音量、触觉开关、默认键盘模式、真实打字机模式、写作提示开关、外观模式（跟随系统/浅色/深色）、语言指引、查看隐私说明与开源许可。
