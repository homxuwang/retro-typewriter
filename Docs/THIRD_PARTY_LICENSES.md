# Retro Typewriter — 第三方资源与开源许可证清单 (THIRD_PARTY_LICENSES)

> 文档版本：v1.0 (Phase 0 Baseline)  
> 维护原则：任何第三方代码、字体、图片、纹理、音效在进入仓库 `Resources/` 或代码依赖前，必须先完成许可证审查并登记于本文件。禁止引入 GPL/AGPL 等传染性许可或“仅限非商业使用 (NC)”素材。

---

## 1. 商业发布许可证准入规则

| 状态 | 许可类型 | 使用要求 |
|---|---|---|
| **允许（推荐）** | MIT、BSD-2/3、Apache-2.0、SIL OFL 1.1、CC0 (Public Domain)、原创自制、已购商业免版税授权 | 保留必要版权声明、许可证文本或归属文案（App 内“设置 → 开源与素材许可”展示）。 |
| **谨慎评估** | CC-BY 4.0（需署名）、商业字体按年/按 App 授权 | 需明确 App 内署名位置；商业授权需保留发票与授权协议备份。 |
| **严禁引入** | GPL / LGPL / AGPL、CC-BY-NC（非商用）、CC-BY-ND（禁止衍生，视资源形态）、无明确许可证的网图/音效、知名品牌打字机商标/Logo | 一律禁止合入仓库。 |

---

## 2. 候选字体方案许可证审计（Phase 1 引入前终审）

| 字体名称 | 拟定用途 | 来源 / 版权方 | 许可证 | 商业 App 嵌入 | 合规义务 | 当前状态 |
|---|---|---|---|---|---|---|
| **Courier Prime** | 作品正文：经典等宽打字机（拉丁） | Quote-Unquote Apps (`github.com/quoteunquoteapps/CourierPrime`) | **SIL Open Font License 1.1 (OFL-1.1)** | 允许 | 已附带 `RetroTypewriter/Resources/Fonts/CourierPrime-OFL.txt` 并随 App 打包；不可单独转售字体文件。 | **已入库 (Phase 1)** |
| **Special Elite** | 作品正文：做旧油墨打字机（拉丁） | Astigmatic / Google Fonts (`fonts.google.com/specimen/Special+Elite`) | **Apache License 2.0** | 允许 | 打包附带 Apache-2.0 许可证与 NOTICE（如有）。 | 候选待下载 (Phase 4) |
| **Noto Serif SC**（Regular 单字重或子集） | 作品正文 / 文艺标题：中文字体（宋体书卷感） | Google / Adobe (`notofonts.github.io`) | **SIL Open Font License 1.1 (OFL-1.1)** | 允许 | 打包附带 `OFL.txt` 版权声明。体积控制见 `DECISIONS.md`。 | 候选待下载 (Phase 4，Phase 1 先采用系统宋体/苹方级联) |
| **LXGW WenKai / LXGW WenKai Lite（霞鹜文楷）** | 作品正文：文艺手写楷体中文方案 | LXGW (`github.com/lxgw/LxgwWenKai`) | **SIL Open Font License 1.1 (OFL-1.1)** | 允许 | 打包附带 `OFL.txt` 版权声明；推荐采用 Lite 或 Regular 单字重控制安装包体积。 | 候选待下载 (Phase 4) |
| **Apple 系统字体**（New York `.serif`、SF Pro、PingFang SC、Songti SC、Courier New） | UI 标题/正文与系统级 CJK/生僻字兜底回退 | Apple Inc. (iOS SDK 内置) | Apple iOS SDK 许可 | 允许（系统调用，不可提取外发） | 仅在 iOS 运行时调用，不复制字体文件入仓。 | **已启用 (Phase 1)** |

---

## 3. 开源参考项目审计（仅研究机制，当前未复制代码）

| 项目 | 仓库地址 | 许可证 | 使用方式 | 当前状态 |
|---|---|---|---|---|
| **Platen** | https://github.com/winchxyz/platen | **MIT License** | 仅研究打字机机械节奏与声画调度思路，未复制代码或素材。 | 仅参考 |
| **Virtual Typewriter** | https://github.com/hoodini/virtual-typewriter | **MIT License** | 仅研究桌面键位映射与打字机交互思路，未复制代码或素材。 | 仅参考 |
| **Lexetype** | https://www.lexetype.com/ | 专有闭源 | 仅做竞品体验参考；**严禁复制任何代码、素材或文案**。 | 仅竞品分析 |
| **OverType** | https://uniqcode.com/typewriter/ | 专有闭源 | 仅做竞品体验参考；**严禁复制任何代码、素材或文案**。 | 仅竞品分析 |

---

## 4. 音效与视觉素材清单（Phase 1 更新）

| 资源 ID | 类型 | 文件路径 | 来源与作者 | 许可证 / 购买凭证 | 商业用途确认 | 引入阶段 |
|---|---|---|---|---|---|---|
| `sound_classic_mechanical` (内置物理建模基线) | 程序合成 PCM 音频 | `RetroTypewriter/Engines/SoundEngine/MechanicalSoundSynthesizer.swift` | 项目原创代码合成 | 原创自有 | 允许（后续可将真实录音 `key_01..06.caf` 等直接放入 `Resources/Sounds/` 无缝替换） | **已实现 (Phase 1)** |
| `CourierPrime-Regular.ttf` / `CourierPrime-Italic.ttf` | TrueType 字体 | `RetroTypewriter/Resources/Fonts/` | Quote-Unquote Apps | SIL OFL 1.1（附 `CourierPrime-OFL.txt`） | 允许 | **已入库 (Phase 1)** |
| *(待替换)* `sfx_classic_key_01..06` 等真实录音包 | 音频 (WAV/CAF) | `RetroTypewriter/Resources/Sounds/` | 待自录或采购 CC0 / 商业免版税真实机械录音包 | 待登记 | 待核查 | Phase 1 终验 / Phase 4 |
| *(待制作)* `art_mood_*`, `art_weather_*`, `art_stamp_*`, `art_seal_*`, `art_sticker_*` | 矢量/插画 | `RetroTypewriter/Resources/Assets.xcassets/` | 100% 原创定制（SVG/PDF/PNG） | 自有版权 | 原创 | Phase 2 – 4 |

---

## 5. 第三方代码依赖清单

- **MVP 策略**：尽量零第三方 Swift Package 运行时依赖，完全基于 Apple 官方框架（SwiftUI、UIKit、SwiftData、AVFoundation、Core Haptics、Core Graphics、Core Text、PhotosUI、StoreKit 2）。
- **构建工具（开发期，不进入 App 二进制）**：
  - 推荐使用 **XcodeGen**（MIT License）管理 `project.yml`，生成 `.xcodeproj`，避免个人协作中工程文件冲突；若开发者偏好纯 Xcode 手动管理工程，亦可无缝切换。

---

## 6. App 内归属展示要求
- 在 `Settings → Acknowledgements / 开源与素材许可` 页面中，必须动态读取并完整展示所有已合入的 SIL OFL 1.1、Apache 2.0、MIT 与 CC-BY（如有）许可证全文及版权声明。
