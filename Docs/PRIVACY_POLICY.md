# Privacy Policy / 隐私政策 — Retro Typewriter

**Effective Date / 生效日期**: 2026-12-06  
**Developer / 开发者**: Retro Typewriter Studio (Independent Developer)  
**App Bundle ID**: `com.homxuwang.retrotypewriter`

---

## English Version

### 1. Our Local-First Privacy Promise
**Retro Typewriter** is designed as a private, offline-first analog writing desk. Your journals, heartfelt letters, postcards, and personal photos belong solely to you.

- **No Account or Sign-In**: We do not require registration, login, email addresses, phone numbers, or user profiles.
- **No Cloud Upload by Default**: All documents, metadata (moods, weather, tags, dates), and attached photos are stored exclusively on your device inside the iOS app sandbox (`SwiftData` + local `Application Support` directory).
- **No Analytics, Tracking, or Advertising SDKs**: Retro Typewriter contains zero third-party analytics SDKs, zero advertising networks, zero cross-app tracking (`NSPrivacyTracking = false`), and zero external AI API calls.
- **Offline Ready**: All core writing, customization, and PNG/JPEG/PDF export features work completely offline with zero network connectivity.

### 2. Data Collected by the Developer
**None (`Data Not Collected`).** We do not collect, transmit, sell, or share any personal data, usage telemetry, crash logs containing personal content, or device identifiers.

### 3. System Permissions We Request (Only When Needed)
1. **Photo Library Selection (`PhotosUI`)**: When you attach a photo to a journal entry or postcard front, Retro Typewriter uses Apple's privacy-preserving system `PhotosPicker`, which grants access **only** to the specific photo(s) you explicitly select. Before saving a local copy into your app sandbox, Retro Typewriter redraws the image to strip sensitive GPS location EXIF metadata.
2. **Add Photos to Library (`NSPhotoLibraryAddUsageDescription`)**: Requested **only** when you explicitly tap **"Save to Photos"** inside the Export Preview screen so we can save your rendered PNG or JPEG artwork to your Photos library.

### 4. Data Retention & Deletion
Because all data resides strictly on your device:
- Deleting any journal, letter, or postcard inside the app permanently deletes its database record and associated sandbox photo folder immediately after confirmation.
- Uninstalling **Retro Typewriter** from iOS permanently removes all local app data from your device (unless backed up privately via your own Apple iCloud Device Backup / Finder encrypted backup, governed by Apple's privacy policy).

### 5. Children's Privacy
Retro Typewriter does not knowingly collect personal information from anyone, including children under 13 (or the equivalent minimum age in your jurisdiction).

### 6. Changes to This Policy & Contact
If future optional features (such as optional iCloud CloudKit private sync or StoreKit 2 Pro packs) are introduced, this policy will be updated prior to release and remain strictly opt-in.  
For privacy questions or support, please open an issue on the project support page or contact the developer via the App Store Support URL.

---

## 简体中文版

### 1. Local-First 本地优先隐私承诺
**复古打字机（Retro Typewriter）** 致力于为你打造一张安静、私密、离线可用的复古书桌。你的日记、信件、明信片与生活照片完全属于你个人。

- **无需注册与登录**：本应用不要求创建账号，不收集手机号、邮箱或个人身份信息。
- **默认纯本地存储**：所有作品正文、心情/天气/标签元数据及你插入的照片，均仅保存在你的设备本地 iOS 沙箱目录（`SwiftData` 与本地 `Application Support` 目录）中，默认绝不上传至任何服务器。
- **零统计、零广告、零追踪**：本应用不接入任何第三方统计 SDK、广告 SDK 或跨应用追踪技术（`NSPrivacyTracking = false`），不接入任何第三方 AI 接口。
- **离线可用**：写作、排版、贴纸装饰及高清 PNG / JPEG / PDF 导出均可在完全断网的飞行模式下独立完成。

### 2. 开发者收集的数据
**不收集任何数据（Data Not Collected）**。开发者不会收集、上传、出售或共享你的任何个人写作内容、照片、使用行为或设备标识符。

### 3. 按需申请的系统权限
1. **相册选图（系统 `PhotosUI`）**：当你为日记或明信片正面挑选照片时，应用仅调用 Apple 隐私保护的 `PhotosPicker` 系统选择器，仅访问你明确选中的单张/多张照片；在保存至应用本地沙箱前，应用会通过图像重绘自动剥离照片中的 GPS 定位等 EXIF 隐私信息。
2. **仅写入相册权限（`NSPhotoLibraryAddUsageDescription`）**：仅在你于导出预览页主动点击“保存至相册”时申请，用于将离线生成的复古图片作品保存至系统相册。

### 4. 数据保留与彻底删除
所有数据均由你在本地完全掌控：
- 在应用内二次确认删除任意日记、信件或明信片时，对应的本地数据库记录与沙箱照片目录会被同步彻底清除。
- 卸载本应用后，设备本地沙箱内的全部数据将随系统卸载一同移除（如你自行开启了 Apple iCloud 整机备份，则受 Apple 隐私政策约束）。

### 5. 未成年人隐私
本应用不向任何用户（包括 13 周岁或当地法定年龄以下儿童）收集个人信息。

### 6. 政策更新与联系方式
若后续版本新增可选的 iCloud 私有同步或 StoreKit 2 买断拓展包，我们将在发布前更新本隐私政策，且任何云端同步均保持严格可选（默认关闭）。如有任何隐私疑问，请通过 App Store 技术支持链接与开发者联系。
