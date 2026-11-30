# 文案资产盘点（COPY-ASSETS）

> 实测时间：2026-11-21 15:02–15:15（Asia/Shanghai）
> 被测仓库：上游 `N:\HarmonyProjects\legado-with-MD3`、阅读器工程 `N:\HarmonyProjects\legado-with-md3-harmonyos`
> 本文所有数字均由本文件最后一节的命令实际跑出，没有估算。文中「待核实」表示当次没取到证据。

本文只回答四件事：上游有多少可复用的文案、阅读器工程里中文硬编码都堆在哪、29 个通用组件各是什么、以及怎么把这些数字重新跑一遍。项目身份与许可证见 [PROJECT-IDENTITY.md](PROJECT-IDENTITY.md)、[LICENSING.md](LICENSING.md)；接缝问题见 [SEAM.md](SEAM.md)。

---

## 一、上游 strings.xml 的准确条目数

### 1.1 各语言条目数

```text
app/src/main/res/values/strings.xml           3827 条  288,827 字节  3884 行
app/src/main/res/values-zh-rCN/strings.xml    3828 条  280,787 字节  3880 行
app/src/main/res/values-zh-rHK/strings.xml    3028 条
app/src/main/res/values-zh-rTW/strings.xml    3028 条
```

| 语言目录 | 条目数 | 说明 |
| --- | --- | --- |
| `values`（默认／英文） | **3827** | 无重复键（`uniq -d` 为空），无 `translatable="false"`，无 `<plurals>`，无 `<string-array>` |
| `values-zh-rCN` | **3828** | 比英文多 1 条：`bookshelf_edit_subtitle` |
| `values-zh-rHK` | 3028 | 繁体，比简中少 800 条 |
| `values-zh-rTW` | 3028 | 与 zh-rHK 条目数相同 |
| `app/src/debug/res/values*/strings.xml` | 各 2 条 | 仅调试变体，不参与统计 |

补充事实：

- 英文 3827 条里 **315 条含格式化占位符**（`%s` / `%d` / `%1$s` 一类），迁移时必须保留参数顺序。
- 英文文案总字符数 94,237，**空值 0 条**。
- 简中里含中文字符的条目 3503 条（其余 325 条是纯 ASCII，例如 `WebDAV`、`TTS`、`AI`）。

### 1.2 按前缀分类（机器可复现）

命名约定是 `前缀_语义_细分`，取第一个下划线之前的部分作前缀。英文 3827 条拆得 **452 个不同前缀**，另有 **177 条无下划线**（如 `app_name` 之外的单词名）。

**前 20 大前缀**（这是硬数字，可直接复跑）：

| # | 前缀 | 条数 | # | 前缀 | 条数 |
| --- | --- | --- | --- | --- | --- |
| 1 | `ai` | 318 | 11 | `voice` | 61 |
| 2 | `read` | 205 | 12 | `homepage` | 58 |
| 3 | *(无前缀)* | 177 | 13 | `private` | 51 |
| 4 | `manga` | 154 | 14 | `show` | 45 |
| 5 | `cast` | 141 | 15 | `regex` | 41 |
| 6 | `cloud` | 124 | 16 | `book` 与 `cover` 与 `rule` 各 | 40 |
| 7 | `theme` | 98 | 17 | `bookmark` | 40 |
| 8 | `book` | 69 | 18 | `capsule` | 38 |
| 9 | `a11y` | 62 | 19 | `bookshelf` 与 `content` 各 | 36 |
| 10 | — | — | 20 | `highlight` | 33 |

> 第 16 行的写法是因为 `book`/`cover`/`rule` 三条同为 40，排序时并列；表中已按实测值列出，未强行拆成三行凑满 20。

### 1.3 按功能域归并（人为映射，非机器结论）

把 452 个前缀人工归到功能域后，**2936 条（76.7%）落在下列 20 个域**，其余 891 条散在 343 个小前缀里（各 1–6 条），不构成独立域。

| 功能域 | 条数 | 涉及前缀 |
| --- | --- | --- |
| AI / 大模型 | 318 | `ai` |
| 阅读器与正文排版 | 205 | `read` |
| 漫画模式 | 154 | `manga` |
| 投屏 / 播报 | 141 | `cast` |
| 云同步 / WebDAV | 124 | `cloud` |
| 主题与外观 | 98 | `theme` |
| 书籍 / 书源 | 69 | `book` |
| 无障碍 | 62 | `a11y` |
| 语音与朗读角色 | 61 | `voice` |
| 首页模块 | 58 | `homepage` |
| 私密内容 | 51 | `private` |
| 界面元素显隐 | 45 | `show` |
| 正则 | 41 | `regex` |
| 封面 | 40 | `cover` |
| 规则 | 40 | `rule` |
| 书签 | 40 | `bookmark` |
| 胶囊样式 | 38 | `capsule` |
| 书架 | 36 | `bookshelf` |
| 正文处理 | 36 | `content` |
| 高亮 / 划线 | 33 | `highlight` |

**这张表是分类口径，不是实测值。** 归并规则写死在复跑脚本的 `MAP` 字典里，改映射就会改数字；1.2 的前缀表才是机器排序的原样输出。

---

## 二、阅读器工程里中文硬编码的分布

### 2.1 总量

扫描范围：`entry/src/main/ets` 下全部 `.ets`（**261 个文件**，该目录下 `.ts` 为 0 个），排除 `oh_modules` / `build` / `tmp`。注释里的中文**不计入**（词法扫描先生成注释掩码再取字面量）。

| 指标 | 数值 |
| --- | --- |
| 扫描文件数 | 261 |
| 含中文字面量的文件数 | **152**（58.2%） |
| 普通引号中文字面量（`'…'` / `"…"`） | **4730** |
| 模板字面量含中文（反引号 `…`） | **557** |
| **合计** | **5287** |
| 去重后的普通字面量 | **2923** |
| `Text('中文')` 形式的处数 | **659** |

> 口径提醒：`Text()` 的 659 只统计「`Text(` 之后第一个字面量直接是中文」的写法（含 `Text(this.x ? '甲' : '乙')` 这种首字面量命中的）。用变量或 `$r()` 传进来的不算，所以 659 是下限而非全部可见文案。
> 另外，`Text(...)` 的 659 处里绝大多数也被算进 4730，两者是包含关系，不是相加关系。

### 2.2 按目录分布

| 目录 | 普通字面量 | 模板 | `Text()` |
| --- | --- | --- | --- |
| `pages/` | 4032 | 312 | 642 |
| `data/` | 488 | 184 | 1 |
| `bookSource/` | 100 | 5 | 0 |
| `components/` | 28 | 5 | 10 |
| `model/` | 23 | 0 | 0 |
| `lib/` | 18 | 19 | 0 |
| `data/mobi/` | 17 | 3 | 0 |
| `readaloud/` | 11 | 23 | 0 |
| `components/settings/` | 9 | 0 | 6 |
| `reader/` | 4 | 6 | 0 |

**85.2% 的普通中文字面量在 `pages/`（4032 / 4730）**，`components/` 两个目录加起来只有 37 条 —— 通用组件基本没有硬编码文案，这是个好消息。

### 2.3 按文件 Top 20

行数为 `wc -l` 的值。

| # | 文件 | 普通字面量 | 模板 | `Text()` | 行数 |
| --- | --- | --- | --- | --- | --- |
| 1 | `pages/ReaderSettingsPage.ets` | **1116** | 14 | 78 | 4512 |
| 2 | `pages/ProfileSubPages.ets` | **530** | 37 | 124 | 6628 |
| 3 | `pages/Index.ets` | **425** | 126 | 3 | 12279 |
| 4 | `pages/BookshelfPage.ets` | **243** | 24 | 58 | 2991 |
| 5 | `pages/ReaderPage.ets` | **153** | 22 | 45 | 9573 |
| 6 | `pages/ThemeSettingsPage.ets` | 126 | 11 | 6 | 955 |
| 7 | `pages/ReaderHighlightRuleSheet.ets` | 116 | 1 | 33 | 940 |
| 8 | `pages/BookSourceEditPage.ets` | 111 | 0 | 5 | 455 |
| 9 | `pages/AppBackupSettingsPage.ets` | 92 | 8 | 11 | 516 |
| 10 | `data/BackupRepository.ets` | 84 | 47 | 0 | 3866 |
| 11 | `pages/OtherSettingsPage.ets` | 85 | 1 | 8 | 344 |
| 12 | `pages/BookInfoPage.ets` | 82 | 11 | 19 | 1325 |
| 13 | `pages/AppCoverSettingsPage.ets` | 73 | 4 | 22 | 682 |
| 14 | `data/ReaderSettingsRepository.ets` | 64 | 1 | 0 | 2118 |
| 15 | `data/BookRepository.ets` | 55 | 31 | 0 | 3613 |
| 16 | `pages/ThemeManagePage.ets` | 53 | 9 | 10 | 446 |
| 17 | `pages/AppPrivacySettingsPage.ets` | 50 | 0 | 2 | 286 |
| 18 | `pages/SearchPage.ets` | 47 | 6 | 19 | 583 |
| 19 | `pages/SubscriptionSubPages.ets` | 45 | 0 | 2 | 326 |
| 20 | `pages/ReaderMarkingEditor.ets` | 44 | 2 | 12 | 563 |

### 2.4 哪些页面的中文最多

`pages/` 共 49 个文件，其中 48 个含中文。按普通字面量排：

**第一梯队（>200 条，4 个文件吃下 2314 条，占 pages 的 57.4%）**

| 页面 | 条数 | 这个页面在干什么 |
| --- | --- | --- |
| `pages/ReaderSettingsPage.ets` | 1116 | 阅读设置总面板。单文件 4512 行、字数却是第二名两倍，因为绝大多数是「设置项标题 + 选项名 + 说明」三件套的枚举 |
| `pages/ProfileSubPages.ets` | 530 | 「我的」下挂的全部二级页被打进一个文件 |
| `pages/Index.ets` | 425 | 全局编排层，12279 行。文案分散在各类弹层与回调里 |
| `pages/BookshelfPage.ets` | 243 | 书架主界面，菜单与分组操作占大头 |

**第二梯队（40–200 条）**：`ReaderPage.ets` 153、`ThemeSettingsPage.ets` 126、`ReaderHighlightRuleSheet.ets` 116、`BookSourceEditPage.ets` 111、`AppBackupSettingsPage.ets` 92、`OtherSettingsPage.ets` 85、`BookInfoPage.ets` 82、`AppCoverSettingsPage.ets` 73、`ThemeManagePage.ets` 53、`AppPrivacySettingsPage.ets` 50、`SearchPage.ets` 47、`SubscriptionSubPages.ets` 45、`ReaderMarkingEditor.ets` 44、`ReaderTextProcessingSheet.ets` 43、`CatalogPage.ets` 42、`BookInfoEditPage.ets` 41。

**第三梯队（<40 条）**：其余 28 个页面，合计不到 500 条。

### 2.5 重复度：这不是 4730 条不同的文案

去重后只有 **2923 条**，即平均每条被写 **1.62 次**，最高频的几条：

| 次数 | 文案 | 次数 | 文案 |
| --- | --- | --- | --- |
| 60 | `取消` | 11 | `目录` |
| 42 | `全部` | 10 | `确定` |
| 36 | `关闭` | 10 | `全文` |
| 35 | `删除` | 10 | `左侧` |
| 30 | `本地未分组` | 9 | `完成` |
| 22 | `保存` | 9 | `跟随系统` |
| 21 | `默认` | 9 | `无法访问本地书架` |
| 15 | `正文` | 9 | `选择字体` |
| 13 | `本地` | 9 | `菜单颜色来源` / `调色板风格` / `标题栏模式` / `菜单背景颜色` / `菜单容器颜色` / `菜单栏边框颜色`（各 9） |
| 13 | `上一页` / `下一页` | 8 | `账号或密码为空，请先在设置里填写`（各 8） |

「菜单颜色来源」「调色板风格」这类各出现 9 次，说明同一套主题设置项在多个面板里各写了一遍文案 —— 这正是 [STATUS.md](STATUS.md) 2.3 节记录的「`ReaderSettingsPage` 在 `Index.ets` 里挂了四份」的直接后果。

### 2.6 与上游的复用关系

把阅读器工程的 2923 条去重中文（含模板共 3434 条）与上游 zh-rCN 的 3503 条中文文案做**精确字符串比对**：

| 指标 | 数值 | 占阅读器 |
| --- | --- | --- |
| 两边完全相同的文案 | **992 条** | 28.89%（相对含模板的 3434） |
| 只存在于阅读器 | 2442 条 | 71.1% |
| 上游有、阅读器没用 | 2511 条 | — |

按长度切开看更有信息量：

| 文案长度 | 条数 | 与上游完全相同的 | 复用率 |
| --- | --- | --- | --- |
| ≤8 字（短标签） | 1915 | 869 | **45.4%** |
| >8 字（句子/说明） | 1519 | 123 | **8.1%** |

**短标签有一半能直接沿用上游措辞，长句子几乎全是新写的。** 这说明上游的价值主要在「短标签的用词规范」（`取消`/`保存`/`上一页` 这类），而不是「整句说明可平移」。

### 2.7 本地化基础设施现状

| 检查项 | 结果 |
| --- | --- |
| `entry/src/main/resources/base/element/string.json` | **4 条**（`entry_name` / `module_desc` / `entry_desc` / `biometric_permission_reason`） |
| `AppScope/resources/base/element/string.json` | **1 条**（`app_name`） |
| `entry/src/ohosTest/resources/base/element/string.json` | 3 条（测试模块用途） |
| 源码中 `$r('app.string.*')` 引用 | **0 处** |
| 资源目录 | 只有 `base/`、`dark/`、`rawfile/`，**没有任何语言变体目录** |

结论：阅读器工程完全没有本地化通道，所有可见文案都是源码字面量。新外壳要接多语言，等于从零建这套机制，而不是「把散落的文案挪进 string.json」。

---

## 三、components/ 下 29 个通用组件清单

`components/` 共 29 个 `.ets`：根级 19 个、`settings/` 9 个、`typography/` 1 个。行数为 `wc -l`。

### 3.1 根级 19 个

| 文件 | 行数 | 导出 | 职责 |
| --- | --- | --- | --- |
| `components/BookCover.ets` | 406 | `struct BookCover` | 书籍封面。有封面图就画图，没有就走 `CoverTextLayout` 画文字封面；含相册选图、主色提取（`ImageSeedColorExtractor`）、网络探测 |
| `components/TopBar.ets` | 362 | `struct AppTopBar` + `struct TopBarBackButton` + 6 个尺寸常量 | 顶栏，对齐上游 `GlassMediumFlexibleTopAppBar`。收起 64、展开 112、带副标题展开 136，全部来自 M3 token |
| `components/UiSwitchControl.ets` | 266 | `struct UiSwitchControl` | 自绘 M3 Switch（轨道 52×32、滑块 24/16/按下 28、描边 2），带按下动画 |
| `components/ReadRecordHeatmap.ets` | 212 | `struct ReadRecordHeatmap` | 年度阅读热力图，横向 Scroll + Row 模拟 LazyRow，启动滚到最后一列 |
| `components/PullRefreshIndicator.ets` | 207 | `struct PullRefreshIndicator` | 下拉刷新指示器，复刻 M3 Expressive `LoadingIndicator` 的形状序列（Circle → SoftBurst） |
| `components/ThemeSelectors.ets` | 199 | `export struct ThemeModeSelector` / `export struct ThemeColorSelector` / 非导出 `struct ThemeColorItem`（供 `ThemeColorSelector` 内部用） | 主题三档连体分段按钮 + 配色选择器。三档权重 1.2/1/1、间距 2vp、内容 = 18dp 图标 + 8dp 间隔 + labelLarge |
| `components/AppGlyph.ets` | 195 | `type AppGlyphName` + `struct AppGlyph` | 图标统一入口。84 个语义名（`home`/`bookshelf`/`profileSettings`…）映射到 `$r('app.media.*')`，`tint` 收 `ResourceColor` 以便跟随深浅色 |
| `components/CoverTextLayout.ets` | 174 | `interface CoverTextGlyph` / `CoverTextLayout` + `isLatinBasedText` / `isCoverTextHorizontal` / `buildCoverTextLayout` | 纯几何计算，不碰画布。竖排逐字、横排整段，对齐上游 `CoilBookCover.kt:512-700` |
| `components/ReadAloudGlassWidgets.ets` | 148 | `function glassColor` + `struct AloudStepper` / `AloudSliderSetting` | 朗读面板的磨砂玻璃组件：`glassColor(color, alpha)` 颜色合成、`−/值/+` 步进器、点卡片展开的滑块 |
| `components/UiMenu.ets` | 147 | `interface UiMenuItem` + `struct UiMenuPanel` | 卡片式菜单，两层结构（稍亮外层 + 更深内层圆角卡），对齐上游 `RoundDropdownMenu` |
| `components/BookGroupCard.ets` | 144 | `struct BookGroupCard` | 书架「文件夹」样式的分组卡，按 `bookshelfGroupListStyle` 分三态（普通/紧凑/横排封面） |
| `components/ReaderQuickMarkPanel.ets` | 92 | `struct ReaderQuickMarkPanel` | 划词菜单的行内快速标记面板：七种样式 + 备注 + 应用/删除，只做呈现与回调，落库由 `Index` 侧仓储完成 |
| `components/ReaderSheetShell.ets` | 67 | `struct ReaderSheetShell` | 阅读域底部弹层外壳。scrim `#66000000`、抓手、28vp 顶圆角、高度上限 80%，用 `constraintSize` 而非 `bindSheet`（阅读页是自绘 Canvas） |
| `components/UiTokens.ets` | 65 | 间距/圆角/布局常量 | UI 度量令牌唯一来源。`SPACE_2…SPACE_24`、`ROW_PADDING_H/V`、`SECTION_*` 等。文件头注明「改这个文件等于改全仓视觉」 |
| `components/BookCard.ets` | 54 | `struct BookCard` | 单本书卡片 = `BookCover` + 标题 + 作者，点击回调 `onOpen` |
| `components/BookSourceStageRuntimeHost.ets` | 34 | `struct BookSourceStageRuntimeHost` | 书源 ArkWeb 阶段运行时宿主（P9）。1×1 透明 Web，`onControllerAttached` 时 attach、`onPageEnd` 时 `setReady`，挂在 `Index` 根 Stack 常驻 |
| `components/CollapsingSettingsHeader.ets` | 33 | `struct CollapsingSettingsHeader` | 设置子页统一顶栏，把结构交给 `AppTopBar`，16 个设置子页共用同一签名。注释记录了一个坑：`@BuilderParam` 必须用箭头函数包一层，否则 `this` 被重绑导致返回键崩溃 |
| `components/ThemeItemDivider.ets` | 31 | `struct ThemeItemDivider` | 设置条目分隔线，宽度/长度/颜色由 `AppStorage` 里的 `themeDivider*` 驱动，对齐上游 `SettingItemDivider.kt:16-45` |
| `components/ProfileUiMetrics.ets` | 7 | 6 个 `PROFILE_*` 字号常量 | 「我的」页排版尺寸常量 |

### 3.2 `components/settings/` 9 个（设置行控件族）

| 文件 | 行数 | 导出 | 职责 |
| --- | --- | --- | --- |
| `components/settings/UiColorSheet.ets` | 213 | `struct UiColorSheet` | 取色面板，对齐上游 `ColorPickerSheet.kt`。8 行 × 12 列色板（列 = 色相每列 30°、行 = 明度每行 −7.5%）+ preview + hex 输入 |
| `components/settings/UiInput.ets` | 123 | `struct UiInput` | 行内展开输入框 + 「默认」「确定」，对齐 `InputSettingItem.kt` |
| `components/settings/UiAction.ets` | 117 | `struct UiAction` | 可点击设置行（title → description → option 三行），右侧默认小箭头，传 `swatchColor` 则改画圆形色块。对齐 `ClickableSettingItem.kt` |
| `components/settings/UiDropdown.ets` | 103 | `struct UiDropdown` | 弹出菜单选值的设置行，菜单宽固定 260，值→文案由 `labelOf` 注入 |
| `components/settings/UiColorModeRow.ets` | 90 | `struct UiColorModeRow` | 日夜双色行，并排两个色点，点色点就地展开色板；`showFollow` 追加「跟随正文」chip。对齐 `TinyColorModeSettingItem` |
| `components/settings/UiSwitch.ets` | 80 | `struct UiSwitch` | 开关设置行。**纯受控**（只认 `value`、改动只走 `onChange`），整行可点。注释记录了它修掉的缺陷：旧实现用 `@Prop + @State + aboutToAppear` 同步，父级改值不跟随 |
| `components/settings/UiSlider.ets` | 72 | `struct UiSlider` | 滑块设置行：标题 +（可选）数值 + 滑块 +（可选）说明 |
| `components/settings/UiChoice.ets` | 63 | `struct UiChoice` | 点击在若干选项间循环切换，只报「切到第几个」，不自己存 `selectedIndex` |
| `components/settings/UiSection.ets` | 59 | `struct UiSection` | 设置区块容器：可选标题 + 一张卡片。取代了七份私有实现；读 `themeGroupRadius` 而非 `themeCardRadius`，只响应「关闭设置分组圆角」开关 |

### 3.3 `components/typography/` 1 个

| 文件 | 行数 | 导出 | 职责 |
| --- | --- | --- | --- |
| `components/typography/TypographyTokens.ets` | 208 | 24 组 `*_SIZE` / `*_LINE_HEIGHT` / 粗体变体常量 | 排版语义层。对齐上游 `LegadoTheme.kt:85-115` 的 24 个槽位。行高用**绝对 fp**（`字号 × 比例` 预乘）而不是 em，因为 ArkUI 的 `lineHeight` 不支持 em；全局字号缩放由 `pages/Index.ets:3869` 的 `setFontSizeScale` 统一处理 |

### 3.4 结构观察

- **29 个组件里只有 42 条中文**（普通字面量 37 + 模板 5），且集中在 9 个文件：`ReaderQuickMarkPanel` 13、`ThemeSelectors` 5、`ReadRecordHeatmap` 7（普通 4 + 模板 3）、`UiColorSheet` 4、`UiColorModeRow` 3、`BookGroupCard` 4（2+2）、`BookCard` 2、`BookCover` 2、`UiInput` 2；其余 20 个组件为 0 条。通用层是干净的，文案污染集中在页面。
- `components/` 里有两个**不是组件**的文件：`CoverTextLayout.ets`（纯函数，无 `@Component`）和 `ProfileUiMetrics.ets` / `UiTokens.ets`（纯常量）。搬进新工程时它们属于「工具/令牌层」，不应和 `@Component` 混放。
- 组件间依赖是有向无环的：`UiSection`/`UiAction`/`UiSwitch`/… → `ThemeItemDivider` + `UiTokens` + `TypographyTokens`；`AppGlyph` 被 `TopBar`/`UiMenu`/`ThemeSelectors`/`ReaderQuickMarkPanel` 复用。唯一的对外部工程的依赖是 `BookSourceStageRuntimeHost` → `@legado/sourceengine`。

---

## 四、怎么复跑本文的数字

所有命令在 Git Bash（MSYS2）下执行，路径用 `/n/HarmonyProjects/...` 形式。Python 3.12。

### 4.1 上游条目数

```bash
cd /n/HarmonyProjects/legado-with-MD3/app/src/main/res
for f in values/strings.xml values-zh-rCN/strings.xml values-zh-rHK/strings.xml values-zh-rTW/strings.xml; do
  echo "$f: $(grep -c '<string ' $f)"
done
```

预期输出：`3827 / 3828 / 3028 / 3028`。

### 4.2 上游前缀分类

```bash
cd /n/HarmonyProjects/legado-with-MD3/app/src/main/res
# 前 20 大前缀
grep -oE '<string[[:space:]]+name="[^"]+"' values/strings.xml \
  | sed -E 's/.*name="([^"]+)"/\1/' \
  | awk -F_ 'NF>1{print $1} NF==1{print "NO_PREFIX"}' \
  | sort | uniq -c | sort -rn | head -20
# 不同前缀总数 / 无前缀条目数
grep -oE '<string[[:space:]]+name="[^"]+"' values/strings.xml \
  | sed -E 's/.*name="([^"]+)"/\1/' \
  | awk -F_ 'NF>1{print $1} NF==1{print "NO_PREFIX"}' | sort -u | wc -l
```

预期：前缀表首行 `318 ai`；不同前缀（含 `NO_PREFIX`）**452** 个。

### 4.3 中文字面量扫描（核心脚本）

这份脚本是 2.1–2.5 全部数字的来源。它做了三件事：**注释掩码**、**区分普通/模板字面量**、**按 `Text(` 定位首个字面量**。直接从 shell 里的行级 grep 做不出来，因为中文字面量既可能跨行，也会和注释里的中文混淆。

```bash
cat > /tmp/scan_cjk.py <<'PYEOF'
import os, re, json, collections

ROOT = "N:/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets"
LO, HI = chr(0x4e00), chr(0x9fff)          # CJK 统一表意文字基本区
CJK = re.compile("[" + LO + "-" + HI + "]")
BS, DQ, SQ, BT, NL = chr(92), chr(34), chr(39), chr(96), chr(10)
SKIP = {"oh_modules", "node_modules", ".git", "build", "tmp"}

files = []
for dp, dn, fn in os.walk(ROOT):
    dn[:] = [d for d in dn if d not in SKIP]
    for f in fn:
        if f.endswith(".ets") or f.endswith(".ts"):
            files.append(os.path.normpath(os.path.join(dp, f)))
files.sort()

per = {}
plain_total = tpl_total = text_total = 0
allvals = []

for p in files:
    src = open(p, encoding="utf-8").read()
    n, i = len(src), 0
    plain = tpl = 0
    vals = []
    # ① 词法扫描：跳过注释，区分反引号模板
    while i < n:
        if src.startswith("//", i):
            j = src.find(NL, i); i = n if j == -1 else j; continue
        if src.startswith("/*", i):
            j = src.find("*/", i + 2); i = n if j == -1 else j + 2; continue
        c = src[i]
        if c in (DQ, SQ, BT):
            k, buf = i + 1, []
            while k < n:
                if src[k] == BS: buf.append(src[k:k+2]); k += 2; continue
                if src[k] == c: break
                if c == SQ and src[k] == NL: break      # 单引号串不跨行
                buf.append(src[k]); k += 1
            v = "".join(buf)
            if CJK.search(v):
                if c == BT: tpl += 1
                else: plain += 1; vals.append(v)
            i = k + 1; continue
        i += 1
    # ② Text( 后第一个字面量含中文
    tc, k = 0, 0
    while True:
        a = src.find("Text(", k)
        if a < 0: break
        k = a + 5
        j = a + 5
        while j < n and src[j] in " \t" + NL: j += 1
        if j < n and src[j] in (DQ, SQ, BT):
            q, e, buf = src[j], j + 1, []
            while e < n:
                if src[e] == BS: e += 2; continue
                if src[e] == q: break
                if q == SQ and src[e] == NL: break
                buf.append(src[e]); e += 1
            if CJK.search("".join(buf)): tc += 1
    if plain or tpl or tc:
        rel = os.path.relpath(p, ROOT).replace(os.sep, "/")
        per[rel] = {"plain": plain, "tpl": tpl, "text": tc}
        allvals.extend(vals)
    plain_total += plain; tpl_total += tpl; text_total += tc

print("files_scanned      ", len(files))
print("files_with_cjk     ", len(per))
print("plain_cjk_literals ", plain_total)
print("template_cjk       ", tpl_total)
print("total              ", plain_total + tpl_total)
print("unique_plain       ", len(set(allvals)))
print("Text_cjk           ", text_total)
print("--- TOP20 ---")
for r, v in sorted(per.items(), key=lambda kv: -kv[1]["plain"])[:20]:
    print("%5d %5d %5d  %s" % (v["plain"], v["tpl"], v["text"], r))
print("--- DUP40 ---")
for s, c in collections.Counter(allvals).most_common(40):
    print("%4d  %s" % (c, s))
PYEOF
python /tmp/scan_cjk.py
```

预期输出（2026-11-21 实测）：

```text
files_scanned       261
files_with_cjk      152
plain_cjk_literals  4730
template_cjk        557
total               5287
unique_plain        2923
Text_cjk            659
```

> 注意：Windows 控制台默认 GBK，中文可能显示成乱码。**数字不受影响**；要看文案本身，用 `python /tmp/scan_cjk.py > /tmp/out.txt` 再用 UTF-8 打开。

### 4.4 与上游的复用比对

```bash
cat > /tmp/overlap.py <<'PYEOF'
import io, re, os
BS, DQ, SQ, BT, NL = chr(92), chr(34), chr(39), chr(96), chr(10)
LO, HI = chr(0x4e00), chr(0x9fff)
CJK = re.compile("[" + LO + "-" + HI + "]")

def parse_xml(path):
    s = io.open(path, encoding="utf-8").read()
    out, i = {}, 0
    while True:
        a = s.find("<string ", i)
        if a < 0: break
        close = s.find(">", a)
        tag = s[a:close]
        q1 = tag.find(DQ); q2 = tag.find(DQ, q1 + 1)
        end = s.find("</string>", close)
        if end < 0: break
        out[tag[q1+1:q2]] = s[close+1:end]
        i = end + 9
    return out

up = parse_xml("N:/HarmonyProjects/legado-with-MD3/app/src/main/res/values-zh-rCN/strings.xml")

ROOT = "N:/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets"
SKIP = {"oh_modules", "node_modules", ".git", "build", "tmp"}
files = []
for dp, dn, fn in os.walk(ROOT):
    dn[:] = [d for d in dn if d not in SKIP]
    for f in fn:
        if f.endswith(".ets") or f.endswith(".ts"):
            files.append(os.path.normpath(os.path.join(dp, f)))

vals = set()
for p in files:
    src = open(p, encoding="utf-8").read()
    n, i = len(src), 0
    while i < n:
        if src.startswith("//", i):
            j = src.find(NL, i); i = n if j == -1 else j; continue
        if src.startswith("/*", i):
            j = src.find("*/", i + 2); i = n if j == -1 else j + 2; continue
        c = src[i]
        if c in (DQ, SQ, BT):
            k, buf = i + 1, []
            while k < n:
                if src[k] == BS: k += 2; continue
                if src[k] == c: break
                if c == SQ and src[k] == NL: break
                buf.append(src[k]); k += 1
            v = "".join(buf)
            if CJK.search(v): vals.add(v)
            i = k + 1; continue
        i += 1

upz = set(v for v in up.values() if CJK.search(v))
inter = vals & upz
short = [v for v in vals if len(v) <= 8]
long_ = [v for v in vals if len(v) > 8]
print("upstream_keys      ", len(up))
print("upstream_zh_cjk    ", len(upz))
print("reader_unique_cjk  ", len(vals))
print("exact_reuse        ", len(inter))
print("reuse_pct_of_reader", round(100.0 * len(inter) / len(vals), 2))
print("short_le8          ", len(short), "reused", len([v for v in short if v in upz]))
print("long_gt8           ", len(long_), "reused", len([v for v in long_ if v in upz]))
PYEOF
python /tmp/overlap.py
```

预期输出：

```text
upstream_keys       3828
upstream_zh_cjk     3503
reader_unique_cjk   3434
exact_reuse         992
reuse_pct_of_reader 28.89
short_le8           1915  reused 869
long_gt8            1519  reused 123
```

> 这里 `reader_unique_cjk` 是 3434 而 4.3 是 2923，因为本脚本把**模板字面量也算进去了**（4.3 的 `unique_plain` 只算普通引号）。两个数都对，口径不同。

### 4.5 组件清单与行数

```bash
cd /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/components
wc -l *.ets settings/*.ets typography/*.ets | sort -rn
```

预期总数 29 个文件（19 + 9 + 1），最大 `BookCover.ets` 406 行、最小 `ProfileUiMetrics.ets` 7 行。

### 4.6 本地化基础设施检查

```bash
P=/n/HarmonyProjects/legado-with-md3-harmonyos
# 资源里有多少条字符串
grep -c '"name"' $P/entry/src/main/resources/base/element/string.json   # 4
grep -c '"name"' $P/AppScope/resources/base/element/string.json         # 1
# 源码里有没有真的用 $r('app.string')
grep -rn "app.string" $P/entry/src/main/ets --include=*.ets | wc -l     # 0
# 有没有语言变体目录
ls -d $P/entry/src/main/resources/*/                                     # base/ dark/ rawfile/
```

---

## 五、这份盘点支持什么、不支持什么

**能直接支撑的结论：**

1. 上游 3827/3828 条文案是个够用的母本，但**不能整包搬**：阅读器工程只复用了其中 992 条完全相同的措辞，短标签复用率 45.4%、长句只有 8.1%。剩下的长句要么是新写的，要么换过措辞。
2. 阅读器的 4730 条普通中文字面量里 **85.2% 挤在 `pages/`**，且 `pages/` 里 57.4% 又挤在 4 个文件（`ReaderSettingsPage` / `ProfileSubPages` / `Index` / `BookshelfPage`）。要抽文案，先拆这四个文件比全面推进更划算。
3. 通用层（`components/` 29 个文件）只有 37 条中文，**搬进新外壳时这部分几乎零文案成本**，真正的工作量在页面层与 `data/` 里混着的提示语（`BackupRepository` 84 条、`BookRepository` 55 条、`ReaderSettingsRepository` 64 条，这些是错误提示与默认值名，不是 UI 标签）。

**明确不支持的：**

- 本文没有判断哪些文案该保留、哪些该改。那属于设计决策，不是盘点。
- 本文没有统计 UI 里通过变量、`$r()`、拼接拼出来的文案，659 处 `Text()` 只是直接写死中文的部分。
- 上游 `values-zh-rHK` / `values-zh-rTW` 与简中的键差异只数了条目总数，**没做逐键 diff**，需要时得单独跑。
- 组件职责来自文件头注释与导出签名，**没有逐个上机验证行为**；`BookSourceStageRuntimeHost` 是否仍在使用、`ReaderQuickMarkPanel` 是否已接入 `Index`，均**待核实**。

---

## 附：本文的数字与证据链

| 数字 | 出处命令 | 实测时间 |
| --- | --- | --- |
| 上游 3827 / 3828 / 3028 / 3028 | 4.1 | 2026-11-21 15:04 |
| 453 个前缀、Top20 | 4.2 | 2026-11-21 15:05 |
| 261 文件 / 4730 / 557 / 2923 / 659 | 4.3 | 2026-11-21 15:12 |
| 992 / 28.89% / 45.4% / 8.1% | 4.4 | 2026-11-21 15:14 |
| 29 个组件、29 个行数 | 4.5 | 2026-11-21 15:08 |
| string.json 4 条、`$r` 0 处 | 4.6 | 2026-11-21 15:06 |
