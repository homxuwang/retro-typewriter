# Retro Typewriter — 素材需求清单与制作边界 (ASSET_MANIFEST)

> 文档版本：v1.0 (Phase 0 Baseline)  
> 合规红线：全部视觉素材原创或明确商业许可；严禁使用知名打字机品牌商标/Logo、未经授权的插画、字体或商业音效。

---

## 1. 工程与美术制作边界总览（Code-Generated vs. Crafted Assets）

为严格控制个人开发者制作成本并保证商业级视觉统一性，本清单明确拆分**代码可直出能力**与**需外部/原创制作资源**：

| 类别 | 代码直接实现（SwiftUI / Core Graphics / JSON） | 需原创美术 / 授权字体 / 真实音频资源 |
|---|---|---|
| **打字机机型（3 款）** | 2.5D 分层机械几何结构、键帽阵列、金属渐变、投影、动态字锤与滑架动画、颜色主题 JSON | 3 张通用极简可平铺微纹理（烤漆颗粒、拉丝金属、滚轴橡胶，<150KB）+ 3 张精致封面缩略图（可由引擎高分渲染导出） |
| **纸张主题（6 款）** | 底色、横线、装订线、方格、双线框、航空邮边斜纹、四角做旧晕影（全部矢量/Core Graphics，任意分辨率高清无锯齿） | 2 张可平铺无缝棉纸/牛皮纸纤维灰度噪点贴图（`overlay` 混合复用至全部 6 款纸张） |
| **油墨主题（5 款）** | 100% 代码实现（确定性 SplitMix64 浓淡、基线微偏、微旋转、微叠印颗粒） | 无需位图素材 |
| **字体方案（3 套）** | `CTFontDescriptor` 级联回退配置、排版度量、Dynamic Type 映射 | 引入 4 个开源商业授权字体文件（SIL OFL 1.1 / Apache 2.0） |
| **机械音效（MVP 1 套主包 + 3 机型音色参数）** | `AVAudioEngine` 多节点轮转池、随机微调音高/音量、混音不打断背景音乐、音量渐变 | **必须使用真实采集或明确 CC0 / 商业授权的机械打字机干声采样**（约 12–15 个短音频文件） |
| **心情（8）与天气（5）** | 徽章容器、选中动效、色彩光晕 | **必须原创统一画风的手绘/极简线条矢量图标（SVG/PDF）**，绝不用系统 Emoji |
| **信封（4）与火漆（3）** | 信封折痕、纸纹叠加、开合/盖章动画、火漆底色渐变 | 3 枚原创火漆浮雕中央纹章矢量（玫瑰、星月、复古印记）+ 信封邮戳线条矢量 |
| **邮票（6）与邮戳（3）** | 邮票齿孔矢量裁剪遮罩、动态日期邮戳（自动印上作品日期） | **6 枚原创复古插画邮票**（植物、山海、咖啡、信鸽、星夜、老城剪影） |
| **装饰贴纸（12）** | 标准化坐标摆放、拖拽缩放旋转、纸面微投影 | **12 个原创复古手帐装饰素材**（纸胶带、干花、回形针、复古票根、小星星等，透明背景 PNG/SVG） |
| **信件（8）与明信片（5）模板** | 100% JSON 版式配置 + Core Graphics 渲染骨架 + 中英双语文案 | 复用上述纸张、邮票、邮戳与滤镜 |

---

## 2. MVP 素材详细清单（严格对齐 Section 12 数量指标）

所有素材均在 `Resources/Themes/` 中以统一 JSON Manifest 描述，包含：`id`, `localizedNameKey`, `resourcePath`, `previewPath`, `type`, `version`, `author`, `license`, `isFree`, `isPro`, `compatibility`。

### 2.1 打字机机型（3 款）
| ID | 英文名 / 中文名 | 交付阶段 | 免费/Pro 标记 | 核心外观与手感配置 |
|---|---|---|---|---|
| `tw_classic_black` | Classic Black / 经典黑 | Phase 1 | Free | 哑光炭黑漆面 `#2A2827`、镀铬金属圆环键帽、米白键帽字符、清脆干脆击打音、默认象牙素纸 + 经典黑墨 |
| `tw_cream_white` | Cream White / 奶油白 | Phase 4 | Free (MVP) / 预留扩展 | 暖奶油漆面 `#F3EAD8`、香槟暖金金属细边、焦糖棕键帽字符、略温润击打音调、默认纯棉信纸 + 焦茶棕墨 |
| `tw_sage_green` | Sage Green / 鼠尾草绿 | Phase 4 | Free (MVP) / 预留扩展 | 柔和鼠尾草绿 `#7E8F7A`、雾面银灰金属边、象牙白枕形键帽、轻快柔和手感、默认鼠尾草方格纸 + 经典黑墨 |

### 2.2 纸张主题（6 款）
| ID | 英文名 / 中文名 | 交付阶段 | 实现方式 |
|---|---|---|---|
| `paper_ivory_plain` | Warm Ivory / 暖象牙素纸 | Phase 1 | `#FFF9EE` + 共享棉纸纤维贴图（12% 透明叠加） |
| `paper_cream_lined` | Cream Lined / 奶油横线纸 | Phase 1 | `#FBF4E4` + 动态对齐当前行高的暖棕细横线 + 左侧双红线 |
| `paper_aged_parchment` | Aged Parchment / 泛黄旧笺 | Phase 4 | `#F0E2C6` + 粗纤维贴图 + 四角柔和径向做旧晕影 |
| `paper_cotton_letter` | Cotton Letter / 纯棉信纸 | Phase 3 | `#FAF7F0` + 矢量双细线信笺框 + 顶部居中装饰菱标 |
| `paper_botanical_grid` | Sage Grid / 鼠尾草方格纸 | Phase 4 | `#F5F6F0` + 极淡鼠尾草 16pt 矢量方格线 |
| `paper_airmail_vintage` | Airmail / 复古航空信纸 | Phase 3 | `#F7F4EC` + 四周原创复古红蓝（降饱和）平行斜条纹边框 |

### 2.3 油墨主题（5 款）
| ID | 英文名 / 中文名 | 交付阶段 | Hex |
|---|---|---|---|
| `ink_classic_black` | Classic Black / 经典炭黑 | Phase 1 | `#2B2825` |
| `ink_faded_black` | Faded Black / 褪色旧墨 | Phase 1 | `#4F4B46` |
| `ink_vintage_blue` | Vintage Blue / 复古蓝墨 | Phase 4 | `#2F4866` |
| `ink_burgundy_red` | Burgundy Red / 酒红印墨 | Phase 4 | `#7D323B` |
| `ink_sepia_brown` | Sepia Brown / 焦茶棕墨 | Phase 4 | `#5D4332` |

### 2.4 字体方案（3 套）
| ID | 英文名 / 中文名 | 交付阶段 | 包含字体文件 | 预估体积 |
|---|---|---|---|---|
| `font_classic_typewriter` | Classic Typewriter / 经典打字机 | Phase 1 | `CourierPrime-Regular.ttf` + `NotoSerifSC-Regular`（精简/常用子集） | ~6–8 MB |
| `font_vintage_press` | Vintage Press / 旧时光铅印 | Phase 4 | `SpecialElite-Regular.ttf` + 复用 `NotoSerifSC-Regular` | ~0.2 MB 增量 |
| `font_literary_letter` | Literary Letter / 文艺手书 | Phase 4 | 复用 `CourierPrime` + `LXGWWenKaiLite-Regular.ttf` | ~6–8 MB |

### 2.5 音效包（SoundPack）
MVP 准备 1 套高质量基础机械音效包 `sound_classic_mechanical`（16-bit / 44.1kHz 单声道 CAF/WAV，总计 < 1.5 MB），并可通过 `AVAudioUnitTimePitch` 为不同机型微调共鸣音色：
- `key_01.caf` ~ `key_06.caf`（6 个略有差异的机械按键击打声，防机械重复感）
- `space.caf`（低沉略闷的空格大键声）
- `backspace.caf`（清脆的棘轮回退声）
- `carriage_return.caf`（滑架归位 + 齿轮卷纸复合声）
- `margin_bell.caf`（清亮柔和的金属行末铃声）
- `platen_roll.caf`（纸张载入/卷纸摩擦声）
- `paper_eject.caf`（抽纸离机摩擦声）
- `wax_seal_stamp.caf`（Phase 3：低沉温润的火漆压印声）

### 2.6 原创手绘心情（8 种）与天气（5 种）— Phase 2
- **8 种心情**（统一暖棕细线条 + 淡彩水彩晕染风格，SVG/PDF 矢量，32pt 基准）：
  `mood_happy`（开心）、`mood_calm`（平静）、`mood_excited`（雀跃）、`mood_tired`（疲惫）、`mood_sad`（低落）、`mood_anxious`（焦虑）、`mood_grateful`（感恩）、`mood_ordinary`（平常）。
- **5 种天气**（同画风单色暖棕细线矢量）：
  `weather_sunny`（晴朗）、`weather_cloudy`（多云）、`weather_rainy`（小雨）、`weather_snowy`（落雪）、`weather_windy`（微风）。

### 2.7 信封（4 款）、火漆印章（3 款）、邮票（6 款）— Phase 3
- **4 款信封**（JSON + 纸纹程序渲染信封轮廓与三角封口折线）：
  1. `env_kraft_classic`（复古牛皮纸信封 `#D6C09F`）
  2. `env_ivory_cotton`（纯棉象牙白信封 `#F6F0E4`）
  3. `env_sage_linen`（鼠尾草亚麻信封 `#B5C0B0`）
  4. `env_dusty_rose`（尘玫瑰礼封 `#D7B4B4`）
- **3 款火漆印章**（程序蜡质立体光影 + 原创中央矢量浮雕）：
  1. `seal_burgundy_rose`（酒红玫瑰印 `#894D53`）
  2. `seal_antique_gold_star`（古金星月印 `#B69155`）
  3. `seal_forest_leaf`（松林枝叶印 `#556B57`）
- **6 款邮票**（原创复古插画 + 矢量齿孔裁剪，统一 4:5 比例）：
  1. `stamp_botanical_fern`（蕨类植物）
  2. `stamp_coastal_lighthouse`（海岸灯塔）
  3. `stamp_evening_crescent`（晚风新月）
  4. `stamp_coffee_cup`（手冲咖啡）
  5. `stamp_vintage_camera`（胶片相机）
  6. `stamp_post_bird`（传信青鸟）
- **3 款动态邮戳**（100% Core Graphics 矢量，自动印上作品日期与可选地点）：
  1. `postmark_circle_waves`（经典圆戳 + 波浪销票线）
  2. `postmark_airmail_rect`（复古航空矩形双框戳）
  3. `postmark_botanical_ring`（细线星点纪念圆戳）

### 2.8 装饰素材（12 个）— Phase 4
统一柔和复古水彩/剪贴画风，透明背景高分矢量或 @3x PNG：
1. `sticker_tape_cream`（半透明米色纸胶带）
2. `sticker_tape_sage`（鼠尾草格纹纸胶带）
3. `sticker_tape_rose`（尘玫瑰条纹纸胶带）
4. `sticker_dried_lavender`（干薰衣草枝）
5. `sticker_pressed_leaf`（压花银杏/橄榄叶）
6. `sticker_brass_clip`（复古黄铜回形针）
7. `sticker_vintage_ticket`（旧电影/火车票根）
8. `sticker_coffee_ring`（极淡咖啡杯渍环）
9. `sticker_tiny_stars`（手绘金色微星）
10. `sticker_wax_heart`（迷你火漆爱心）
11. `sticker_date_label`（复古边框日期小标签）
12. `sticker_cat_silhouette`（治愈系趴睡小猫线描）

### 2.9 模板清单（8 信件 + 5 明信片）— Phase 3
- **8 款信件模板**：
  1. `tpl_love_letter`（Love Letter / 情书 — 尘玫瑰氛围 + 纯棉信纸 + 酒红火漆）
  2. `tpl_future_me`（Dear Future Me / 写给未来的自己 — 泛黄旧笺 + 牛皮信封）
  3. `tpl_birthday`（Birthday Letter / 生日祝福 — 奶油横线 + 复古金印）
  4. `tpl_thank_you`（Thank You Letter / 感谢信 — 象牙素纸 + 鼠尾草信封）
  5. `tpl_friendship`（Friendship Letter / 友情信件 — 航空信纸 + 复古蓝墨）
  6. `tpl_to_family`（To My Family / 写给家人 — 暖象牙纸 + 焦茶棕墨）
  7. `tpl_to_myself`（A Letter to Myself / 写给自己 — 鼠尾草方格 + 经典黑墨）
  8. `tpl_blank`（Blank Letter / 空白信件 — 极简无预设抬头）
- **5 款明信片模板**：
  1. `pc_classic`（Classic Postcard / 经典明信片 — 白边满幅照片 + 右下角小字标题）
  2. `pc_travel_memory`（Travel Memory / 旅行记忆 — 底部留白拍立得风 + 地点与日期印戳）
  3. `pc_botanical`（Botanical / 植物手记 — 柔和双细线复古框 + 鼠尾草底色）
  4. `pc_minimal_cream`（Minimal Cream / 极简奶油 — 宽奶油留白 + 居中精致画框）
  5. `pc_vintage_photo`（Vintage Photography / 复古胶片 — 暗角微暖底片感 + 底部胶片日期印）

---

## 3. 个人开发者素材生产建议
- **Phase 1 启动最小阻塞资产**：仅需 2 个免费开源字体（`Courier Prime`、`Noto Serif SC`）+ 1 套商用/CC0 机械打字机音频采样（~12 个短音）+ 程序生成的纸纹即可完成全功能闭环。
- **Phase 2 – Phase 4 美术资产**：8 心情 + 5 天气 + 6 邮票 + 3 火漆中心纹章 + 12 贴纸共计 **34 个小尺寸插画/图标**，建议同一批统一色板与线宽（`1.5pt` 暖棕 `#5C4A3D` 主线条 + 低饱和水彩底色）由个人绘制、委托 1 位固定画师打包定制，或通过原创矢量精修统一风格，确保视觉高度一致且版权 100% 干净。
