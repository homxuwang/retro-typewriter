# Retro Typewriter

> **A cozy vintage typewriter for journaling, heartfelt letters, postcards, and slow living.**  
> 一款融合复古机械打字机、治愈系日记、复古信件与明信片创作的 iOS 原生沉浸式生活记录应用。

---

## 产品核心特征
- **沉浸式 2.5D 机械打字机引擎**：分层机械动画、低延迟混音机械音效、Core Haptics 触觉反馈、确定性油墨模拟；原生兼容中文拼音 IME 与外接物理键盘，同时提供复古英文机械键盘。
- **治愈系日记**：8 种原创手绘心情、5 种天气、生活照片、月历与时间轴双视图、全文搜索与本地写作提示。
- **复古信件与双面明信片**：8 款信件模板 + 信封/火漆盖章仪式流程；5 款明信片模板 + 复古滤镜 + 3D 正反面翻转预览。
- **所见即所得离线导出**：支持原始比例 PNG/JPEG、4:5 社交分享图、多页/双页 A4 PDF 与系统分享。
- **Local First & 隐私优先**：iOS 17+ 原生 Swift / SwiftUI / SwiftData，无需注册登录、无后端依赖、全部私密文字与照片仅存于本地设备。

---

## 当前状态
- **当前阶段**：`Phase 0 — 产品与技术设计` 已完成，等待人工验收后启动 `Phase 1 — 核心打字机引擎`。
- 详细进度见 [`PROGRESS.md`](PROGRESS.md)。

---

## 文档导航

### 项目管理文档
- [`AGENTS.md`](AGENTS.md) — AI 协作规则与工程红线
- [`PROGRESS.md`](PROGRESS.md) — 分阶段进度与环境状态
- [`DECISIONS.md`](DECISIONS.md) — 关键产品与技术决策记录 (ADR)
- [`KNOWN_ISSUES.md`](KNOWN_ISSUES.md) — 已知问题、环境限制与待核查事项
- [`CHANGELOG.md`](CHANGELOG.md) — 版本与阶段变更日志

### 产品与工程设计文档 (`Docs/`)
- [`Docs/PRD.md`](Docs/PRD.md) — 产品需求文档
- [`Docs/COMPETITOR_ANALYSIS.md`](Docs/COMPETITOR_ANALYSIS.md) — 竞品分析与差异化定位
- [`Docs/MVP_SCOPE.md`](Docs/MVP_SCOPE.md) — MVP 边界与排期取舍
- [`Docs/USER_FLOW.md`](Docs/USER_FLOW.md) — 信息架构、21 页面导航图与端到端用户流程
- [`Docs/UI_UX_GUIDELINES.md`](Docs/UI_UX_GUIDELINES.md) — 全页面布局、页面状态、通用组件与无障碍规范
- [`Docs/DESIGN_SYSTEM.md`](Docs/DESIGN_SYSTEM.md) — 色彩、字体、纸张/油墨令牌、阴影与动效规范
- [`Docs/ARCHITECTURE.md`](Docs/ARCHITECTURE.md) — 软件架构、目录规范、八大核心技术论证与风险分析
- [`Docs/DATA_MODEL.md`](Docs/DATA_MODEL.md) — SwiftData 数据模型、文件存储与迁移策略
- [`Docs/ASSET_MANIFEST.md`](Docs/ASSET_MANIFEST.md) — MVP 素材全量清单与“代码实现 vs. 美术/音频”边界
- [`Docs/DEVELOPMENT_ROADMAP.md`](Docs/DEVELOPMENT_ROADMAP.md) — Phase 0 – Phase 6 详细任务拆解
- [`Docs/ACCEPTANCE_TESTS.md`](Docs/ACCEPTANCE_TESTS.md) — 测试体系与验收标准矩阵
- [`Docs/THIRD_PARTY_LICENSES.md`](Docs/THIRD_PARTY_LICENSES.md) — 开源许可证与素材版权审计清单

---

## 技术栈概览
- **平台**：iOS 17.0+（iPhone 优先，兼容 iPad 自适应，预留 macOS 扩展能力）
- **语言与框架**：Swift、SwiftUI、UIKit Bridging、SwiftData、AVFoundation、Core Haptics、Core Text、Core Graphics、PhotosUI、StoreKit 2（预留）
- **国际化**：String Catalog (`Localizable.xcstrings`)，MVP 支持 English & 简体中文
