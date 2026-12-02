# Retro Typewriter — 设计系统规范 (DESIGN_SYSTEM)

> 文档版本：v1.0 (Phase 0 Baseline)  
> 工程原则：全部颜色、字体、圆角、间距、阴影与动效参数必须统一收敛于 `Core/DesignSystem/DesignTokens.swift`，**严禁在业务 View 中硬编码色值、字号或阴影参数**。

---

## 1. 色彩系统 (Color Tokens)

### 1.1 品牌核心色板（浅色模式默认）

| Token 名称 | Hex | 语义用途 | 对比度说明 |
|---|---|---|---|
| `Color.deskBackground` | `#F6F0E6` | 全局书桌背景（Background Cream） | 柔和温暖底色，避免刺眼纯白 |
| `Color.paperIvory` | `#FFF9EE` | 默认信纸与内容承载体（Paper Ivory） | 与 `inkBlack` 对比度 > 13:1 (AAA) |
| `Color.sageAccent` | `#879783` | 鼠尾草绿主题色、治愈标签、自然系点缀 | 用于图标、激活态描边与淡底色 |
| `Color.dustyRose` | `#C89999` | 尘玫瑰粉、情书/温馨氛围点缀 | 用于情感徽章、柔和次级强调 |
| `Color.warmBrown` | `#806754` | 主按钮、选中边框、复古木质/皮革装饰 | 与纯白/纸白文字对比度 ≥ 5.1:1 (AA) |
| `Color.vintageBurgundy` | `#894D53` | 复古酒红、火漆印章、收藏心形与高仪式感强调 | 与纸白文字对比度 ≥ 6.4:1 (AA+) |
| `Color.inkBlack` | `#302D29` | 一级正文与默认经典油墨色 | 温暖炭黑，比 `#000000` 更具纸墨亲和力 |
| `Color.secondaryText` | `#8B8075` | 次级说明文字、日期副标、未选中图标 | 与 `paperIvory` 对比度满足可读要求（关键操作文字加深至 `#6E6358` 达 AA 4.5:1） |
| `Color.hairlineDivider` | `#E3D9C8` | 极细分割线（0.5pt–1pt） | 低干扰编辑部线条 |
| `Color.destructiveRust` | `#A94438` | 删除确认与危险操作警示 | 保持复古铁锈红，不刺眼 |

### 1.2 深色模式策略（Dark Desk, Authentic Paper）
深色模式不是简单反色，而是模拟 **“台灯下的深夜木质书桌”**：

| Token 名称 | Dark Mode Hex | 设计意图 |
|---|---|---|
| `Color.deskBackground` | `#1C1917` | 深夜暖黑核桃木书桌 |
| `Color.surfaceElevated` | `#26221F` | 暖灰棕容器与导航卡片 |
| `Color.inkPrimaryUI` | `#EDE4D5` | 温暖米白 UI 文字 |
| `Color.secondaryText` | `#A89E92` | 次级暖灰 UI 文字 |
| `Color.hairlineDivider` | `#38322D` | 暖色细线 |
| **作品纸张本身** | **保留纸张真实材质**（亮度微调 `-8%` 护眼柔光，例如象牙纸 `#EFE7D8`，或提供“夜间黑卡纸”主题） | 遵循 Section 13.2：深色模式下保留纸张与打字机真实材质特点，且**导出作品始终以纸张自身真实颜色为准**，不受系统深色模式污染。 |

### 1.3 油墨主题色板（5 款 MVP 油墨）

| Ink ID | 英文名 / 中文名 | 主色 Hex | 透明度基准区间 | 纸面观感 |
|---|---|---|---|---|
| `ink_classic_black` | Classic Black / 经典炭黑 | `#2B2825` | `0.86 – 0.96` | 饱满新色带，经典清晰 |
| `ink_faded_black` | Faded Black / 褪色旧墨 | `#4F4B46` | `0.62 – 0.84` | 使用已久的碳带，年代感强 |
| `ink_vintage_blue` | Vintage Blue / 复古蓝墨 | `#2F4866` | `0.80 – 0.94` | 钢笔与旧式蓝黑打字带 |
| `ink_burgundy_red` | Burgundy Red / 酒红印墨 | `#7D323B` | `0.82 – 0.95` | 经典双色带红墨，适合情书批注 |
| `ink_sepia_brown` | Sepia Brown / 焦茶棕墨 | `#5D4332` | `0.78 – 0.93` | 旧信笺与老照片手记质感 |

### 1.4 纸张主题色板（6 款 MVP 纸张）

| Paper ID | 英文名 / 中文名 | 底色 Hex | 纹理与版式特征 |
|---|---|---|---|
| `paper_ivory_plain` | Warm Ivory / 暖象牙素纸 | `#FFF9EE` | 细腻棉纸纤维噪点，无横线（默认） |
| `paper_cream_lined` | Cream Lined / 奶油横线纸 | `#FBF4E4` | 浅暖棕横线（`#E4D7C1`）+ 左侧淡红装订线 |
| `paper_aged_parchment` | Aged Parchment / 泛黄旧笺 | `#F0E2C6` | 四角微做旧晕影 + 轻微纤维斑点 |
| `paper_cotton_letter` | Cotton Letter / 纯棉信纸 | `#FAF7F0` | 柔和压纹双线边框 + 顶部日期饰线 |
| `paper_botanical_grid` | Sage Grid / 鼠尾草方格纸 | `#F5F6F0` | 极淡鼠尾草方格（5mm 感），适合手帐日记 |
| `paper_airmail_vintage` | Airmail / 复古航空信纸 | `#F7F4EC` | 边缘经典复古红蓝斜纹邮边（原创比例与柔和复古降饱和色） |

---

## 2. 字体排版系统 (Typography Tokens)

### 2.1 界面 UI 字体（支持 Dynamic Type）
| Token | 样式与字体 | 用途 |
|---|---|---|
| `Typography.editorialDisplay` | `.system(.largeTitle, design: .serif)` (New York / 中文回退宋体) | 书桌问候语、引导页大标题 |
| `Typography.editorialTitle` | `.system(.title2, design: .serif)` | 页面主标题、日记/信件卡片标题 |
| `Typography.editorialSubhead` | `.system(.headline, design: .serif)` | 分区标题、月历月份 |
| `Typography.uiBody` | `.system(.body, design: .default)` (SF Pro / PingFang SC) | 设置项、按钮、弹窗说明、搜索框 |
| `Typography.uiCaption` | `.system(.caption, design: .default)` | 辅助提示、时间戳、字数微标 |
| `Typography.monoMeta` | `.system(.footnote, design: .monospaced)` | 复古日期印戳（如 `DEC 01, 2026`）、页码 |

### 2.2 作品纸面字体方案（3 套 MVP，预览与导出 100% 一致）

| Font Scheme ID | 英文名 / 中文名 | 拉丁字体 | 中文字体（主 / 回退） | 许可证 | 气质定位 |
|---|---|---|---|---|---|
| `font_classic_typewriter` | Classic Typewriter / 经典打字机 | **Courier Prime** Regular | **Noto Serif SC** Regular（兜底系统 `PingFang SC`） | SIL OFL 1.1 | 清晰克制、经典机械打字机与宋体书卷感（默认） |
| `font_vintage_press` | Vintage Press / 旧时光铅印 | **Special Elite** Regular | **Noto Serif SC** Regular（结合油墨微颗粒增强复古感） | Apache 2.0 + SIL OFL 1.1 | 浓厚复古油墨斑驳感，适合诗歌、明信片与短句 |
| `font_literary_letter` | Literary Letter / 文艺手书 | **Courier Prime** Regular/Italic | **LXGW WenKai Lite（霞鹜文楷）** Regular（兜底 `PingFang SC`） | SIL OFL 1.1 | 温润亲切、手写书信感，极受中文日记/情书用户喜爱 |

> **关键实现保障**：所有纸面文字均通过 `CTFontDescriptor` 配置显式 Cascade Fallback List（主拉丁字体 → 对应中文字体 → Apple 系统 CJK / 符号回退），彻底杜绝缺字豆腐块（□）与错误断行。

---

## 3. 间距、圆角与阴影体系

### 3.1 间距栅格 (4pt 基准)
- `Spacing.xxs = 4`, `xs = 8`, `sm = 12`, `md = 16`, `lg = 24`, `xl = 32`, `xxl = 48`
- 页面水平安全边距：iPhone `20pt`，iPad `32pt`（正文容器最大阅读宽度 `680pt`）。

### 3.2 克制圆角策略（拒绝过度大圆角）
| 元素类型 | 圆角 | 理由 |
|---|---|---|
| 纸张、明信片、拍立得照片 | `2pt – 4pt` | 真实纸片边缘微锐，绝不做 24pt 大圆角卡片 |
| 信封、封面卡片 | `6pt – 8pt` | 模拟厚卡纸折叠边缘 |
| UI 容器卡片、底部 Sheet 内部模块 | `12pt – 14pt` | 温润但不臃肿 |
| 筛选胶囊、主 CTA 按钮 | `Capsule` 或 `12pt` | 触感柔和明确 |

### 3.3 柔和自然投影 (Soft Analog Shadow)
- 统一采用暖棕色调投影（`#302D29` 透明度 `0.06 – 0.14`），绝不使用纯黑 `#000000` 生硬阴影：
  - `Shadow.paperResting`：双层投影（贴边 `y: 1, r: 2, a: 0.08` + 环境 `y: 6, r: 16, a: 0.07`）
  - `Shadow.paperLifted`（选中/拖拽/翻面）：`y: 12, r: 24, a: 0.14`
  - `Shadow.keycap`：机械键帽下方短促硬朗阴影（`y: 2.5, r: 2, a: 0.28`），按下时收缩为 `y: 0.5, r: 0.5`。

---

## 4. 动效规范 (Motion Tokens)

| 动效场景 | 曲线与时长 | Reduce Motion 降级 |
|---|---|---|
| 按键下压 / 回弹 | `interpolatingSpring(stiffness: 520, damping: 28)` (~85ms) | 仅保留键帽颜色压暗反馈（60ms） |
| 字锤击打脉冲 | 40ms 加速出击 + 65ms 回弹（GPU Layer） | 关闭字锤位移动画 |
| 滑架步进偏移 | `easeOut(duration: 0.07)` | 静态居中排版 |
| 回车滑架回归 + 卷纸 | `spring(response: 0.28, dampingFraction: 0.82)` | 即时换行滚动 |
| 新建文档进纸 / 完成退纸 | `easeInOut(duration: 0.36)` | `opacity` 淡入/淡出（0.2s） |
| 信纸折入信封 & 火漆盖章 | 分段编排（折纸 0.35s → 入封 0.35s → 盖章回弹 0.25s） | 状态直接切换 + 淡入（0.2s） |
| 明信片正反面翻转 | `spring(response: 0.52, dampingFraction: 0.85)` 3D Y 轴旋转 | `opacity` 交叉淡入淡出（0.22s） |
