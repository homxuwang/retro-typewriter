# KNOWN_ISSUES.md — 已知问题、环境限制与待核查事项

> 最后更新：2026-12-01（Phase 0）

---

## 1. 环境与工具链限制

| ID | 级别 | 描述 | 影响范围 | 缓解 / 解决路径 |
|---|---|---|---|---|
| **KI-001** | 高（环境约束） | 当前云端沙箱为 Ubuntu 24.04 Linux，未安装 Xcode、Swift SDK 或 iOS Simulator，无法在当前容器本地执行 `xcodebuild` / XCTest / XCUITest。 | Phase 1 – Phase 5 的编译、运行与测试验证 | 已接入 GitHub Actions `macos-15` CI 自动编译与跑测，结合开发者本机 Mac + 真机进行体验与视觉验收。 |
| **KI-006** | 高（当前推送阻塞） | 推送 Phase 1 修复提交 `0bac110` 时，GitHub 返回 `HTTP 403: You must verify your email address (https://github.com/settings/emails)`，导致修复后的提交暂未推送以触发第二轮 macOS CI 单元测试验证。 | Phase 1 CI 绿灯复验 | 请开发者在 GitHub 账号设置完成邮箱验证后通知重新 `git push`（或本机拉取后直接运行 `xcodegen generate` 与 Xcode 测试）。 |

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
| **KI-005** | 中 | 34 枚原创统一画风视觉资产（8 心情、5 天气、6 邮票、3 火漆纹章、12 贴纸）尚未绘制。 | Phase 2 / Phase 3 / Phase 4 | 建议按 `Docs/ASSET_MANIFEST.md` 统一色板与 `1.5pt` 暖棕线宽分批制作。 |
