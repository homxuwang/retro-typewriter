# Retro Typewriter — 数据模型与本地存储规范 (DATA_MODEL)

> 文档版本：v1.0 (Phase 0 Baseline)  
> 持久化技术：SwiftData（iOS 17+）+ `FileManager` 本地沙箱附件存储  
> 架构原则：Local First、大文件不入库、面向未来 CloudKit 同步友好（Optional 关系与稳定 UUID 主键）。

---

## 1. 实体关系图 (ER Diagram)

```mermaid
erDiagram
    Document ||--o| JournalMetadata : "has (cascade)"
    Document ||--o| LetterMetadata : "has (cascade)"
    Document ||--o| PostcardMetadata : "has (cascade)"
    Document ||--o{ DocumentAttachment : "owns (cascade)"
    Document ||--o{ DecorationPlacement : "contains (cascade)"
    UserSettings {
        UUID id PK
        String selectedTypewriterID
        String defaultPaperID
        String defaultInkID
    }
```

> **设计说明**：`Document` 作为统一作品主实体，与三种业务扩展元数据采用 **1-to-0..1 独立扩展实体**（按 `documentType` 仅绑定对应一个元数据对象），使首页“最近作品”、全文搜索、主题切换、导出引擎和统一编辑器只需操作 `Document`，同时避免单表堆砌大量空字段。

---

## 2. SwiftData 核心实体定义（Schema v1）

### 2.1 `Document`（统一作品实体）
| 字段名 | Swift 类型 | 默认值 / 约束 | 说明 |
|---|---|---|---|
| `id` | `UUID` | `UUID()` (Indexed) | 全局唯一标识，稳定不随重命名变化 |
| `documentTypeRaw` | `String` | `"journal"` | 枚举映射：`journal` / `letter` / `postcard` |
| `title` | `String` | `""` | 作品标题（可空，导出与列表自动回退正文首行或日期） |
| `bodyText` | `String` | `""` | 纯 Unicode 正文，权威数据源，可编辑可搜索 |
| `createdAt` | `Date` | `Date()` | 创建时间 |
| `updatedAt` | `Date` | `Date()` | 最近修改时间（自动保存时刷新） |
| `documentDate` | `Date` | `Date()` | 作品归属业务日期（日记日期 / 信件日期 / 明信片日期，支持补记历史） |
| `statusRaw` | `String` | `"draft"` | 枚举映射：`draft` / `completed` / `archived` |
| `isFavorite` | `Bool` | `false` | 收藏标记 |
| `themeID` | `String` | `"theme_default"` | 预留组合主题包 ID |
| `paperID` | `String` | `"paper_ivory_plain"` | 纸张素材 ID |
| `inkID` | `String` | `"ink_classic_black"` | 油墨素材 ID |
| `typewriterID` | `String` | `"tw_classic_black"` | 创作时使用的打字机 ID |
| `fontID` | `String` | `"font_classic_typewriter"` | 字体方案 ID |
| `renderSeed` | `Int64` | 首次创建随机生成（非 0） | 确定性油墨渲染持久化随机种子（存 `Int64` 兼容 SwiftData/SQLite，计算时按 bitPattern 转 `UInt64`） |
| `schemaVersion` | `Int` | `1` | 单文档内容结构版本号 |
| `journalMetadata` | `JournalMetadata?` | `@Relationship(deleteRule: .cascade)` | 日记专属元数据 |
| `letterMetadata` | `LetterMetadata?` | `@Relationship(deleteRule: .cascade)` | 信件专属元数据 |
| `postcardMetadata` | `PostcardMetadata?` | `@Relationship(deleteRule: .cascade)` | 明信片专属元数据 |
| `attachments` | `[DocumentAttachment]?` | `@Relationship(deleteRule: .cascade)` | 关联照片/媒体引用（设 Optional 面向未来 CloudKit 兼容） |
| `decorations` | `[DecorationPlacement]?` | `@Relationship(deleteRule: .cascade)` | 纸面贴纸装饰列表 |

### 2.2 `JournalMetadata`（日记元数据）
| 字段名 | Swift 类型 | 说明 |
|---|---|---|
| `documentID` | `UUID` | 逻辑外键，便于索引与校验 |
| `moodRaw` | `String?` | 枚举：`happy`, `calm`, `excited`, `tired`, `sad`, `anxious`, `grateful`, `ordinary` |
| `weatherRaw` | `String?` | 枚举：`sunny`, `cloudy`, `rainy`, `snowy`, `windy` |
| `tags` | `[String]` | 自定义标签数组（默认 `[]`，去重规范化存储） |
| `promptID` | `String?` | 若通过今日写作提示创建，记录对应本地 Prompt ID |
| `document` | `Document?` | 反向关联 |

### 2.3 `LetterMetadata`（信件元数据）
| 字段名 | Swift 类型 | 说明 |
|---|---|---|
| `documentID` | `UUID` | 逻辑外键 |
| `templateID` | `String` | 信件模板 ID（8 款模板之一，默认 `"tpl_blank"`） |
| `recipient` | `String` | 收件人称呼 |
| `sender` | `String` | 寄件人名称 |
| `signature` | `String` | 落款/祝福语（如 "Yours truly,"） |
| `envelopeID` | `String` | 信封素材 ID（4 款之一） |
| `waxSealID` | `String` | 火漆印章 ID（3 款之一） |
| `stampID` | `String?` | 信封邮票 ID（6 款之一，可选） |
| `sealedAt` | `Date?` | 装封并盖章完成的时间戳 |
| `unlockAt` | `Date?` | **Phase 6 预留**：“写给未来的自己”本地解锁日期 |
| `document` | `Document?` | 反向关联 |

### 2.4 `PostcardMetadata`（明信片元数据）
| 字段名 | Swift 类型 | 说明 |
|---|---|---|
| `documentID` | `UUID` | 逻辑外键 |
| `layoutID` | `String` | 明信片模板 ID（5 款之一，如 `"pc_classic"`） |
| `locationText` | `String` | 地点文字（如 `"Kyoto, Japan"`） |
| `recipient` | `String` | 收件人姓名 |
| `addressText` | `String` | 背面右侧地址/寄语行文本（纯展示用途，不做真实寄送校验） |
| `frontImageID` | `UUID?` | 指向 `DocumentAttachment.id` 的正面主图引用 |
| `filterID` | `String` | 正面复古滤镜 ID（`"none"`, `"warm_film"`, `"faded_cream"`, `"sepia"`, `"vintage_mono"`） |
| `stampID` | `String` | 邮票素材 ID |
| `postmarkID` | `String` | 邮戳样式 ID |
| `document` | `Document?` | 反向关联 |

### 2.5 `DocumentAttachment`（媒体附件索引，二进制存文件系统）
| 字段名 | Swift 类型 | 说明 |
|---|---|---|
| `id` | `UUID` | 附件唯一 ID |
| `documentID` | `UUID` | 所属作品 ID |
| `assetTypeRaw` | `String` | `"photo"` / `"thumbnail"` |
| `localFilePath` | `String` | **相对路径**（相对于 App `Application Support/RetroTypewriter/Media/`），避免 App 重装升级容器 UUID 变化导致绝对路径失效！ |
| `checksum` | `String` | SHA-256 校验和，用于完整性检测与去重 |
| `createdAt` | `Date` | 导入时间 |
| `metadataJSON` | `String?` | 扩展 JSON（宽高、原始方向、裁剪参数等） |
| `sortOrder` | `Int` | 多图展示顺序 |
| `document` | `Document?` | 反向关联 |

### 2.6 `DecorationPlacement`（标准化坐标装饰）
| 字段名 | Swift 类型 | 说明 |
|---|---|---|
| `id` | `UUID` | 放置实例 ID |
| `documentID` | `UUID` | 所属作品 ID |
| `assetID` | `String` | 对应 `AssetCatalog` 中的贴纸/装饰 ID |
| `pageIndex` | `Int` | 所属页码（从 `0` 开始；明信片 `0` 为正面、`1` 为背面） |
| `normalizedX` | `Double` | 相对纸张宽度的中心点 X (`0.0 ... 1.0`) |
| `normalizedY` | `Double` | 相对纸张高度的中心点 Y (`0.0 ... 1.0`) |
| `scale` | `Double` | 相对基准宽度的缩放比例（默认 `1.0`，约束 `0.4 ... 2.5`） |
| `rotation` | `Double` | 旋转角度（弧度制，默认 `0.0`） |
| `zIndex` | `Int` | 叠放层级 |
| `document` | `Document?` | 反向关联 |

### 2.7 `UserSettings`（用户全局设置单例）
| 字段名 | Swift 类型 | 默认值 | 说明 |
|---|---|---|---|
| `id` | `String` | `"singleton"` | 单例主键 |
| `selectedTypewriterID` | `String` | `"tw_classic_black"` | 当前书桌打字机 |
| `defaultPaperID` | `String` | `"paper_ivory_plain"` | 默认新建纸张 |
| `defaultInkID` | `String` | `"ink_classic_black"` | 默认新建油墨 |
| `defaultFontID` | `String` | `"font_classic_typewriter"` | 默认新建字体方案 |
| `soundEnabled` | `Bool` | `true` | 打字机音效总开关 |
| `soundVolume` | `Double` | `0.8` | 音效音量 (`0.0 ... 1.0`) |
| `hapticsEnabled` | `Bool` | `true` | 触觉反馈开关 |
| `keyboardModeRaw` | `String` | `"system"` | `"system"` / `"retroMechanical"`（默认系统键盘保障中文用户开箱即用） |
| `realisticModeEnabled` | `Bool` | `false` | 真实打字机只进不退模式（默认关闭，不强迫普通用户） |
| `writingPromptsEnabled` | `Bool` | `true` | 首页每日写作提示显示开关 |
| `locale` | `String` | `"system"` | 语言偏好标记（实际跟随 iOS Per-App Language） |
| `appearanceRaw` | `String` | `"system"` | `"system"` / `"light"` / `"dark"` |
| `hasCompletedOnboarding` | `Bool` | `false` | 引导页完成状态 |

---

## 3. 删除规则、文件存储与孤立文件清理策略

### 3.1 文件系统目录规范（严禁将大图直接存为 SwiftData `Data`）
```text
<App Sandbox>/
├── Library/Application Support/RetroTypewriter/
│   ├── RetroTypewriter.store       # SwiftData SQLite 主库（开启 NSFileProtectionCompleteUntilFirstUserAuthentication）
│   └── Media/
│       └── <documentID>/
│           ├── <attachmentID>.jpg  # 原图规范化压缩（长边 ≤ 2400px，JPEG 0.85，剥离 GPS EXIF 隐私）
│           └── <attachmentID>_thumb.jpg  # 列表缩略图（长边 ≤ 480px）
└── tmp/
    └── Exports/                    # 导出分享临时 PNG/JPEG/PDF（启动时自动清理 >24h 临时文件）
```

### 3.2 级联删除与文件清理流程
1. 用户触发删除作品 → 必须先经过二次确认弹窗。
2. `DocumentRepository.delete(document)` 执行两阶段安全删除：
   - **Step 1**：记录该 `Document` 全部 `attachments` 的 `localFilePath` 列表；
   - **Step 2**：在 SwiftData 中删除 `Document`（触发 `.cascade` 自动删除关联 Metadata、Attachment 记录与 DecorationPlacement）并执行 `modelContext.save()`；
   - **Step 3**：数据库保存成功后，通过 `FileStorageService` 删除 `Media/<documentID>/` 目录（先提交 DB 后删文件，避免 DB 回滚导致图片丢失）。
3. **孤立文件自愈扫描（Orphan Media GC）**：App 每次冷启动延迟 5 秒在低优先级后台任务中比对 `Media/` 文件夹与数据库中现存的 `Document.id`，清理因极端异常崩溃残留的孤立文件夹（仅清理创建时间超过 10 分钟的目录，防止误删正在创建的草稿照片）。

---

## 4. 自动保存与崩溃恢复机制
- **输入防抖自动保存**：编辑器正文或元数据变更后，800ms 防抖触发 `AutoSaveCoordinator.saveNow()`。
- **生命周期兜底保存**：监听 `scenePhase` 切换至 `.inactive` / `.background`，以及关闭编辑器、切换素材主题、进入导出预览时，立即同步落盘。
- **单向容错**：任何保存失败不静默吞错，保留内存草稿状态并向用户展示轻量化重试提示。

---

## 5. 数据库迁移策略 (Schema Migration)
- 从 v1.0 起即使用 SwiftData `VersionedSchema`（`RetroSchemaV1`）与 `SchemaMigrationPlan`（`RetroMigrationPlan`），**绝不在生产版本直接修改未版本化的 `@Model` 字段导致启动崩溃**。
- 每次结构演进遵循：
  1. 优先采用轻量级新增可选字段或带默认值的非可选字段；
  2. 需要字段重命名或数据转换时，编写 `MigrationStage.custom` 并在 `Tests/` 中使用真实旧版 `.store` 样本文件编写迁移回归测试；
  3. 数据模型字段设计全程规避 CloudKit 不兼容项（无 `@Attribute(.unique)` 强冲突主键、关系全部为 Optional 并显式声明 inverse），为 Phase 6 可选 CloudKit 同步扫清障碍。
