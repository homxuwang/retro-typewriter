# Retro Typewriter — App Store 上架准备与 TestFlight 发布手册

> 版本目标：`v1.0.0 (Build 1)` — MVP 商业首发版本  
> Bundle ID：`com.homxuwang.retrotypewriter`（提审前可在 `project.yml` 替换为你的正式 Apple Developer Team Prefix）  
> 最低系统要求：`iOS 17.0`（支持 iPhone & iPad 自适应布局）

---

## 1. App Store Connect 元数据（中英双语）

### English (US / Global Primary)
- **App Name** (≤30 chars): `Retro Typewriter: Cozy Journal` (30 chars)
- **Subtitle** (≤30 chars): `Vintage Letters & Postcards` (27 chars)
- **Promotional Text** (≤170 chars):  
  `Slow down and write on a tactile vintage mechanical typewriter. Craft daily journals, wax-sealed letters, and double-sided postcards—100% offline and private.`
- **Keywords** (≤100 chars):  
  `typewriter,vintage journal,diary,letter,postcard,slow living,asmr,aesthetic,writing,paper,notes` (95 chars)
- **Category**: Primary: `Lifestyle` / Secondary: `Productivity`
- **Description**:
  ```text
  Rediscover the calm ritual of putting ink to paper.

  Retro Typewriter blends the satisfying tactile rhythm of a vintage mechanical typewriter with a cozy daily journal, heartfelt letter stationery, and double-sided travel postcards—all crafted for slow living and mindful expression.

  • TACTILE MECHANICAL TYPEWRITER EXPERIENCE
  Switch between 3 handcrafted vintage machines (Classic Black, Cream Ivory, Sage Green), each with its own enamel finish, keycap silhouette, and acoustic tone. Enjoy smooth carriage motion, margin bell chimes, ambient-safe mechanical sounds (never interrupting your music or podcasts), optional haptic feedback, and a toggleable Realistic Typewriter Mode.

  • COZY DAILY JOURNALING
  Capture ordinary moments with hand-drawn vintage mood & weather artwork, daily writing prompts, polaroid-style local photos, tags, favorites, a visual mood calendar, and instant full-text search.

  • HEARTFELT LETTERS & WAX SEALS
  Choose from 8 curated letter templates, switch papers and inks anytime without losing a single word, fold your finished letter into 4 vintage envelopes, affix 6 botanical postage stamps, and press 3 embossed wax seals with tactile animation and sound.

  • DOUBLE-SIDED VINTAGE POSTCARDS
  Style your memories with 5 vintage postcard layouts and 5 non-destructive analog film filters on the front, then flip to type your message beside authentic postage stamps and dynamic date postmarks on the back.

  • DETERMINISTIC INK, STICKERS & CLEAN OFFLINE EXPORTS
  Every keystroke carries subtle, reproducible analog ink variation powered by a persistent render seed—so your pages look identical every time you reopen or export them. Decorate with 12 original tapes & botanical stickers, then export crisp, button-free PNG, JPEG, 4:5 social cards, multi-page A4 PDFs, or combined front-and-back postcard sheets.

  • 100% LOCAL-FIRST & PRIVATE
  No account. No sign-in. No cloud tracking. No ads. Your journals, letters, and photos stay privately on your device and work completely offline.
  ```
- **What's New (1.0.0)**:  
  `Welcome to Retro Typewriter 1.0! Featuring 3 vintage mechanical typewriters, 6 tactile papers, 5 deterministic inks, 3 curated font schemes, 12 original stickers, full journaling, wax-sealed letters, double-sided postcards, and clean offline PNG/JPEG/PDF export.`

### 简体中文（中国大陆及华语区）
- **应用名称**：`复古打字机 - 治愈日记与信件`
- **副标题**：`机械手感、火漆信封与明信片`
- **宣传文本**：`放慢节奏，在一台专属复古机械打字机上书写生活。记录治愈日记、制作火漆封蜡复古信件与双面旅行明信片，纯本地离线私密保存。`
- **关键词**：`打字机,复古日记,手帐,写信,情书,明信片,火漆,慢生活,治愈,机械键盘音效,ASMR,排版`
- **应用介绍**：
  ```text
  重新找回落笔生香的慢生活仪式感。

  「复古打字机」将拟真机械打字机的敲击愉悦感、治愈系生活日记、复古火漆信件与双面旅行明信片融为一体，为你留出一张远离喧嚣的私人书桌。

  【沉浸式复古机械打字体验】
  • 3 款精致复古打字机（经典黑、奶油白、鼠尾草绿），各自具备独特烤漆质感、键帽造型与专属机械音色，支持现场试听。
  • 优雅的滑架横移、行末清脆铃声、复古色带与拟真触觉反馈；音频采用混音模式，绝不打断你正在聆听的音乐或播客。
  • 完整兼容中文拼音输入法与外接蓝牙键盘，并附带一键切换的复古英文机械键盘与可选“真实打字机划除模式”。

  【治愈系日常日记】
  • 原创手绘水彩质感 8 种心情与 5 种天气图标、每日温柔写作提示便签、拍立得风格照片记录。
  • 支持月历心情视图、时间轴浏览、同日多篇、标签/收藏筛选与全文检索。

  【有温度的复古信件与火漆仪式】
  • 内置 8 款书信模板、6 款质感纸张、5 款油墨色带与 3 套中英适配字体（含霞鹜文楷与复古铅印体），换纸换字绝不丢字。
  • 写毕后可挑选 4 款复古信封、6 枚插画邮票与 3 款浮雕火漆印章，体验折纸装封与压印火漆的完整仪式。

  【双面复古旅行明信片】
  • 正面支持 5 款版式模板与 5 种非破坏式胶片滤镜；轻点 3D 翻转至背面，用打字机写下问候并盖上动态日期邮戳。

  【确定性油墨、手帐贴纸与纯净离线导出】
  • 独创确定性油墨算法，每个字迹的浓淡与微偏持久化锁定，重开与导出 100% 一致。
  • 附带 12 款原创和纸胶带、干花与复古车票贴纸；支持离线导出无按钮污染的高清 PNG / JPEG、4:5 社交图、多页 A4 PDF 与明信片正反面拼图。

  【Local-First 纯本地隐私保护】
  • 无需注册、无需登录、无广告、无第三方追踪统计，所有日记、信件与照片仅存于本机沙箱，断网亦可完整使用。
  ```

---

## 2. App Privacy、年龄分级与合规核查表

| 合规项 | 配置 / 填写值 | 代码与清单佐证 |
|---|---|---|
| **App Privacy Nutrition Label** | **Data Not Collected**（不收集任何数据） | `PrivacyInfo.xcprivacy` 声明 `NSPrivacyTracking = false`、`NSPrivacyCollectedDataTypes = []`，代码审计零网络上传与第三方 SDK |
| **Required Reason APIs** | `UserDefaults (CA92.1)`、`FileTimestamp (C617.1)` | 已在 `RetroTypewriter/Resources/PrivacyInfo.xcprivacy` 准确声明并通过单元测试校验 |
| **权限弹窗文案** | `NSPhotoLibraryAddUsageDescription`（仅存相册时按需触发） | 已在 `InfoPlist.xcstrings` 提供英文与简体中文双语说明 |
| **出口合规（Export Compliance）** | `ITSAppUsesNonExemptEncryption = false` | 已写入 `project.yml` → `Info.plist`，仅使用 Apple 平台标准 API，无自研加密 |
| **年龄分级（Age Rating）** | `4+` | 无暴力、无成人内容、无用户生成公开社区、无外部广告 |
| **App Icon** | `1024×1024` 不透明 RGB PNG（无 Alpha 通道） | 已入库 `RetroTypewriter/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png` |
| **开源字体归属** | App 内设置页完整展示许可证全文 | `CourierPrime-OFL.txt`、`SpecialElite-Apache-2.0.txt`、`LXGWWenKaiLite-OFL.txt` 均随包分发并可在“设置 → 开源字体致谢与许可证”查阅 |

---

## 3. App Store 视觉截图故事板（6.7" / 6.5" iPhone & 13" iPad）

> 视觉要求：暖奶油底色 `#F6F0E6` + 编辑部衬线大标题（2 行内）+ 柔和真实设备阴影，避免高饱和渐变与堆叠卖点气泡。

| 序号 | 英文标题 | 中文标题 | 画面内容 |
|---|---|---|---|
| **1** | *Your Cozy Vintage Typewriter* | **你的私人复古打字机书桌** | 首页 `HomeDeskView`（Cream Ivory 或 Classic Black 机型 + 今日心情 + 写作提示便签） |
| **2** | *Tactile Ink on Cotton Paper* | **真实油墨与棉纸触感** | 统一编辑器 `TypewriterEditorView`（双语短文 + 2.5D 打字机 + 贴纸点缀） |
| **3** | *Seal Every Heartfelt Letter* | **装封与压印一枚复古火漆** | `EnvelopeCustomizationView` 装封完成态（酒红玫瑰火漆 + 蕨叶邮票 + 牛皮信封） |
| **4** | *Craft Double-Sided Postcards* | **制作双面复古旅行明信片** | `PostcardPreviewView` 正面复古胶片滤镜照片 + 背面打字机寄语与动态日期邮戳拼图 |
| **5** | *A Gentle Home for Daily Memories* | **手绘心情月历与治愈日记** | `JournalCalendarView`（手绘水彩心情日历 + 同日日记卡片） |
| **6** | *3 Machines, 6 Papers & Clean Exports* | **3 款机型、6 种纸张与纯净导出** | `TypewriterPickerSheet` + `CorrespondenceExportSheet` 4:5 社交分享图预览 |

---

## 4. 本机 Mac → TestFlight 构建与真机性能审计操作手册

在你的 Mac 上完成最后一步实测与提审打包：

1. **同步最新代码并生成 Xcode 工程**：
   ```bash
   git pull origin main
   brew install xcodegen   # 如未安装
   xcodegen generate
   open RetroTypewriter.xcodeproj
   ```
2. **配置签名团队**：
   - 在 Xcode 选中 `RetroTypewriter` Target → `Signing & Capabilities` → 选择你的 Apple Developer Team，核对 Bundle Identifier（默认 `com.homxuwang.retrotypewriter`）。
3. **真机核心体验与 Instruments 性能实测**（对照 `Docs/ACCEPTANCE_TESTS.md`）：
   - **AT-TYP-01~07**：使用系统中文拼音高速输入、粘贴 3,000+ 字文章、后台播放 Apple Music 测试 `.ambient` 混音、开启/关闭真实打字机划除模式。
   - **AT-PRF-01（Core Animation）**：在真实 iPhone 上连续敲击与滚动，确认帧率稳定接近 60 FPS。
   - **AT-PRF-02~04（Allocations）**：测试 10,000 字长文与多页 A4 PDF / 4:5 导出内存曲线平稳，无异常泄漏或 OOM。
   - **AT-PRF-05（Time Profiler / Energy）**：静止停留书桌页与编辑器页 1 分钟，确认空闲 CPU 接近 0%。
4. **归档上传 TestFlight**：
   - 切换目标设备为 **Any iOS Device (arm64)** → 菜单 `Product → Archive`。
   - 在 Organizer 中点击 `Distribute App → TestFlight & App Store` 上传至 App Store Connect。
   - 在 App Store Connect 填写本手册第 1–2 节的元数据与隐私政策链接（可将 `Docs/PRIVACY_POLICY.md` 托管至 GitHub Pages），经 TestFlight 内部试测无误后再由你本人手动提交审核。
