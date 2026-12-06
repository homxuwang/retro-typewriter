# KNOWN_ISSUES.md — 已知问题、环境限制与待核查事项

> 最后更新：2026-12-01（Phase 0）

---

## 1. 环境与工具链限制

| ID | 级别 | 描述 | 影响范围 | 缓解 / 解决路径 |
|---|---|---|---|---|
| **KI-001** | 高（环境约束） | 当前云端沙箱为 Ubuntu 24.04 Linux，未安装 Xcode、Swift SDK 或 iOS Simulator，无法在当前容器本地执行 `xcodebuild` / XCTest / XCUITest。 | Phase 1 – Phase 5 的编译、运行与测试验证 | 已接入 GitHub Actions `macos-15` CI（Xcode 16.4）自动编译与跑测，Run `#46820009203` 已实测绿灯通过，并结合开发者本机 Mac + 真机进行体验与视觉验收。 |
| **KI-006** | 已解决 | GitHub 账号邮箱验证完成，`git push` 403 限制已解除，Run `#46820009203` 已全绿通过。 | — | 已关闭（2026-12-01）。 |

---

## 2. 竞品与外部信息待核查项

| ID | 级别 | 描述 | 影响范围 | 解决路径 |
|---|---|---|---|---|
| **KI-002** | 低 | 在 2026-12-01 的公开网页调研中，未能匹配到确切名为 **Plumetra** 的 iOS App Store 公开页面。 | `Docs/COMPETITOR_ANALYSIS.md` | 请开发者按目标地区 App Store 核查该产品名称或提供链接，如有补充随时更新竞品分析。 |

---

## 3. 后续阶段素材前置依赖（Phase 1 – Phase 4 前置准备）

| ID | 级别 | 描述 | 阻塞阶段 | 建议方案 |
|---|---|---|---|---|
| **KI-003** | 中 | 真实录制的机械打字机干声采样（`key_01..06.caf` 等）尚未入库；Phase 1 已内置 `MechanicalSoundSynthesizer` 物理建模 PCM 合成基线保证完整可听体验与零版权风险。 | Phase 1 音效终验 / Phase 4 | 只需将真实录音 `key_01..06.caf`、`space.caf`、`backspace.caf`、`carriage_return.caf`、`margin_bell.caf`、`platen_roll.caf`、`paper_eject.caf` 放入 `RetroTypewriter/Resources/Sounds/`，引擎会自动优先加载无需改代码。 |
| **KI-004** | 低 | `Courier Prime` (SIL OFL 1.1) 已于 Phase 1 入库；其余 3 个字体（Special Elite、Noto Serif SC 精简版、LXGW WenKai Lite）计划于 Phase 4 入库（Phase 1 中文采用系统宋体/苹方级联回退）。 | Phase 4 | Phase 4 下载并登记许可证入库。 |
| **KI-005** | 低 | 8 心情、5 天气、6 邮票、3 火漆纹章、3 动态邮戳均已于 Phase 2–3 通过原创矢量渲染完成；剩余 Phase 4 资产为 12 个装饰贴纸（连同 2 款新增纸张与 2 款新增打字机主题一并交付）。 | Phase 4 | Phase 4 按 `Docs/ASSET_MANIFEST.md` 统一复古手帐画风交付。 |
