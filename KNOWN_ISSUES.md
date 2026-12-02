# KNOWN_ISSUES.md — 已知问题、环境限制与待核查事项

> 最后更新：2026-12-01（Phase 0）

---

## 1. 环境与工具链限制

| ID | 级别 | 描述 | 影响范围 | 缓解 / 解决路径 |
|---|---|---|---|---|
| **KI-001** | 高（环境约束） | 当前云端沙箱为 Ubuntu 24.04 Linux，未安装 Xcode、Swift SDK 或 iOS Simulator，无法在当前容器本地执行 `xcodebuild` / XCTest / XCUITest。 | Phase 1 – Phase 5 的编译、运行与测试验证 | Phase 1 引入 GitHub Actions `macos-15` CI 自动编译与跑测，并结合开发者本机 Mac + 真机进行体验与视觉验收。 |

---

## 2. 竞品与外部信息待核查项

| ID | 级别 | 描述 | 影响范围 | 解决路径 |
|---|---|---|---|---|
| **KI-002** | 低 | 在 2026-12-01 的公开网页调研中，未能匹配到确切名为 **Plumetra** 的 iOS App Store 公开页面。 | `Docs/COMPETITOR_ANALYSIS.md` | 请开发者按目标地区 App Store 核查该产品名称或提供链接，如有补充随时更新竞品分析。 |

---

## 3. 后续阶段素材前置依赖（Phase 1 – Phase 4 前置准备）

| ID | 级别 | 描述 | 阻塞阶段 | 建议方案 |
|---|---|---|---|---|
| **KI-003** | 中 | 真实机械打字机干声采样（6 个按键变体 + 空格/退格/回车/铃声/滚轴/退纸）尚未入库。 | Phase 1 音效终验 | Phase 1 初期可先完成 `SoundEngine` 架构与程序合成占位测试音（明确标记非最终素材），在 Phase 1 验收前替换为真实录制或 CC0 / 商业免版税音效包并登记于 `Docs/THIRD_PARTY_LICENSES.md`。 |
| **KI-004** | 中 | 4 个开源字体文件（Courier Prime、Special Elite、Noto Serif SC 精简版、LXGW WenKai Lite）尚未下载打包入 `Resources/Fonts/`。 | Phase 1 / Phase 4 | Phase 1 工程初始化时从官方源下载并附带 `OFL.txt` / `LICENSE-2.0.txt` 入库。 |
| **KI-005** | 中 | 34 枚原创统一画风视觉资产（8 心情、5 天气、6 邮票、3 火漆纹章、12 贴纸）尚未绘制。 | Phase 2 / Phase 3 / Phase 4 | 建议按 `Docs/ASSET_MANIFEST.md` 统一色板与 `1.5pt` 暖棕线宽分批制作（Phase 2 先交付 8 心情 + 5 天气；Phase 3 交付 6 邮票 + 3 火漆纹章；Phase 4 交付 12 贴纸）。 |
