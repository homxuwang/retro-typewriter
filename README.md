# Retro Typewriter

> **A cozy vintage typewriter for journaling, heartfelt letters, postcards, and slow living.**  
> 一款融合复古机械打字机、治愈系日记、复古火漆信件与双面明信片创作的原生 iOS 慢生活记录应用。

---

## 核心特性（MVP v1.0.0）

- **沉浸式 2.5D 机械打字机引擎**：3 款配置驱动复古打字机（Classic Black / Cream Ivory / Sage Green），拥有独立烤漆材质、键帽轮廓与 `AVAudioEngine` 多声道变调音色（`.ambient` 混音不打断音乐）、Core Haptics 触觉反馈、滑架横移、行末铃声、完整中文 IME 拼音隔离、外接蓝牙键盘与可选真实打字机划除模式。
- **确定性油墨与纯净排版**：正文存储为纯 Unicode，通过持久化 `renderSeed` + SplitMix64 + Core Text 实现确定性油墨微偏与浓淡；重开、缩放与离屏导出 100% 一致。
- **治愈系日记模块**：8 种原创手绘心情与 5 种手绘天气矢量（零系统 Emoji）、每日本地双语写作提示、`PhotosUI` 沙箱照片（自动剥离 GPS EXIF）、月历心情视图、时间轴、全文检索与同日多篇支持。
- **复古信件与火漆仪式**：8 款信件模板、6 款质感纸张、5 款油墨、3 套商业合规中英字体（`Courier Prime`、`Special Elite`、`LXGW WenKai Lite`），支持 4 款信封、3 款立体火漆印章与 6 枚插画邮票的折纸装封与盖章动画。
- **双面复古明信片**：5 款正面版式模板 + 5 款 CoreImage 非破坏式胶片滤镜 + 3D 翻转背面打字与动态日期邮戳。
- **12 款原创手帐贴纸与全格式离线导出**：归一化 `[0, 1]` 坐标贴纸自由拖拽/缩放/旋转，支持高清原始比例 PNG/JPEG、4:5 社交分享图、多页 A4 PDF、明信片正/背/拼图/双页 PDF 离线导出与系统分享。
- **100% Local-First 零追踪**：无需登录、无后端、无广告、无第三方统计 SDK，断网亦可完整使用。

---

## 本地构建与运行（macOS + Xcode 16+）

本仓库使用 **XcodeGen** (`project.yml`) 声明式管理工程，避免 `.xcodeproj` 冲突：

```bash
git clone https://github.com/homxuwang/retro-typewriter.git
cd retro-typewriter
brew install xcodegen
xcodegen generate
open RetroTypewriter.xcodeproj
```

- 最低系统目标：**iOS 17.0**（支持 iPhone & iPad）
- 零第三方 Swift Package 运行时依赖（纯 Apple 原生框架：SwiftUI / UIKit / SwiftData / AVFoundation / Core Haptics / Core Graphics / Core Text / CoreImage / PhotosUI）

---

## 目录导航

```text
RetroTypewriter/
  App/                  # 应用入口、依赖容器 AppEnvironment、自适应壳层 MainShellView
  Core/                 # DesignTokens、手绘矢量与贴纸、SwiftData 模型、FileStorageService、本地提示库
  Engines/              # 统一 TypewriterEngine、TextInput、InkRender、Animation、Sound、Haptic、Theme、DocumentRender
  Features/             # Onboarding、Home、Editor、Journal、Letters、Postcards、Export、Studio、Settings
  Services/             # DocumentRepository、StoreKit 2 预留权限边界 EntitlementService
  Resources/            # Assets.xcassets (含 1024×1024 AppIcon)、商业合规字体、Themes/Templates JSON、Localizable & InfoPlist.xcstrings、PrivacyInfo.xcprivacy
Tests/                  # 11 套 XCTest 单元测试（覆盖确定性油墨、IME、持久化、文件清理、多页 PDF、明信片、全量素材与 500 篇性能基准）
UITests/                # 端到端 XCUITest 核心路径自动化测试
Docs/                   # PRD、架构、数据模型、视觉规范、验收标准、隐私政策、App Store 上架手册与第三方许可证清单
```

---

## 工程文档与合规清单

- 进度追踪：[`PROGRESS.md`](PROGRESS.md)
- 变更日志：[`CHANGELOG.md`](CHANGELOG.md)
- 架构决策记录：[`DECISIONS.md`](DECISIONS.md)
- 已知问题与限制：[`KNOWN_ISSUES.md`](KNOWN_ISSUES.md)
- 验收测试标准：[`Docs/ACCEPTANCE_TESTS.md`](Docs/ACCEPTANCE_TESTS.md)
- 中英双语隐私政策：[`Docs/PRIVACY_POLICY.md`](Docs/PRIVACY_POLICY.md)
- App Store 上架与 TestFlight 手册：[`Docs/APP_STORE_SUBMISSION.md`](Docs/APP_STORE_SUBMISSION.md)
- 第三方资源与开源许可证：[`Docs/THIRD_PARTY_LICENSES.md`](Docs/THIRD_PARTY_LICENSES.md)
