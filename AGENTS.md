# AGENTS.md — Retro Typewriter AI 协作与开发规范

本文件约束参与 **Retro Typewriter** 研发的 AI 编码助手（Codex / Antigravity 等）在每个阶段必须遵守的工程纪律、架构红线与交付标准。

---

## 1. 每次开工前必读顺序
在修改任何代码或文档前，必须先阅读：
1. `PROGRESS.md`（核对当前所处阶段与已完成事项）
2. `DECISIONS.md`（遵守既有架构决策，不擅自推翻）
3. `KNOWN_ISSUES.md`（了解已知风险与阻塞项）
4. 当前阶段对应的 `Docs/` 文档（尤其是 `Docs/ARCHITECTURE.md`、`Docs/DATA_MODEL.md`、`Docs/DESIGN_SYSTEM.md`、`Docs/ACCEPTANCE_TESTS.md`）

---

## 2. 强制分阶段开发纪律
每个阶段必须按以下流程执行：
1. 阅读当前代码与文档，核查既有能力。
2. 输出本阶段任务计划，分模块小步实现。
3. 编译工程并执行相关单元测试 / UI 测试（若当前环境无法执行 `xcodebuild`，必须明确说明并走 macOS CI 或本机 Xcode 验收，**严禁伪造编译或测试通过结果**）。
4. 核对核心页面、空态、中英双语与深色模式。
5. 更新 `PROGRESS.md`、`CHANGELOG.md`、`DECISIONS.md`、`KNOWN_ISSUES.md` 及 `Docs/THIRD_PARTY_LICENSES.md`（如新增素材或依赖）。
6. 输出标准阶段验收报告（含：已完成事项、修改的文件、技术决策、测试结果、未完成事项、已知问题、风险、下一阶段建议、人工验收清单）。
7. **等待开发者人工验收确认后，才可进入下一阶段。**

---

## 3. 架构与质量硬性红线（绝不允许违反）
- **原生实现**：严禁将主应用封装成 WebView。
- **统一编辑器**：日记、信件、明信片必须共用 `Engines/TypewriterEngine`，严禁复制三套编辑器实现。
- **配置驱动**：打字机机型、纸张、油墨、字体、信封、火漆、邮票、模板必须通过 `ThemeEngine` + Manifest 驱动，严禁靠复制巨型 View 硬编码扩展机型。
- **确定性油墨与纯净文本**：正文必须存储为纯 Unicode 文本；油墨效果必须由持久化 `renderSeed` 确定性生成，保证重开、缩放与导出 100% 一致。
- **中文 IME 兼容**：必须通过 `UITextView` 桥接并隔离 `markedTextRange != nil` 状态，禁止在拼音组合期间触发重字或重复音效；大段粘贴必须批处理节流。
- **离线导出**：严禁使用截屏实现导出；`DocumentRenderEngine` 必须与编辑器共享排版规则，确保无按钮污染、无文字裁切。
- **Local First 与零私密外传**：严禁接入第三方统计/广告 SDK、严禁接入收费 API、严禁未经许可上传用户日记/信件/照片。
- **设计令牌收敛**：颜色、字体、间距、圆角、阴影必须来自 `Core/DesignSystem/DesignTokens.swift`，严禁在各页面散落硬编码色值。
- **版权与许可证合规**：引入任何外部代码、字体、音效、贴图前，必须先完成商业许可检查并登记于 `Docs/THIRD_PARTY_LICENSES.md`。
- **禁止虚假完成**：不得用占位文案、空方法、假数据宣称功能完成；不得将未实测的性能指标标记为已通过；不得擅自删除已有功能或未经说明进行大规模重写。
