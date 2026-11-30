# T8 · 设置域（MD3 15 子域 / 11 入口 / 186 个设置项）

> 取证时间：2026-11-22 08:05
> 基准：`N:\HarmonyProjects\legado-with-MD3`，HEAD `bba5c64df32bcc9d23ac2b3f2f717b00b0ea01b9`（2026-10-26 03:27:51 +0800）
> 配套证据：[IA-MD3.md](../research/IA-MD3.md)（路由与域总账）、[T2-NAVIGATION-STACK.md](T2-NAVIGATION-STACK.md)（页面栈，设置子页的压栈规则在它 2.3 节）

---

## 零、起点

### 0.1 本项目现在有什么

「我的」页是一个 106 行的 mock 演示页，没有设置域的任何真实结构：

```
entry/src/main/ets/pages/MyPage.ets            106 行
entry/src/main/ets/model/SettingsView.ets       29 行   SettingsItemView / SettingsGroupView
entry/src/main/ets/mock/MockSettings.ets        49 行
entry/src/main/resources/base/element/string.json  208 字节 / 3 条（entry_name / module_desc / entry_desc）
```

`MyPage.ets` 的 build 是：

```
Column {
  Row { Text(我的, TITLE_L, Bold) }
  Scroll {
    Column({ space: Spacing.L }) {
      ForEach(this.groups, (group: SettingsGroupView) => {
        Column {
          Text(group.title, CAPTION, TEXT_TERTIARY)
          Column { ForEach(group.items, itemRow) }.backgroundColor(SURFACE).borderRadius(Radius.L)
        }
      })
      Blank().height(Spacing.XXL)
    }
  }.layoutWeight(1)
}
```

`@Builder itemRow(item, isLast)` 只有 `Text(title, BODY)` + 可选 `Text(value, BODY_S, TEXT_TERTIARY)` + `navigable` 时一个 `Text(›)`，非末项一条 `Divider(0.5, DIVIDER)`，`accessibilityGroup(true)` + `accessibilityText(title，value)`。

**这套结构里没有一个设置项真的能改东西，也没有一个能跳走。** T8 之后它要变成 MD3 的「我的」页（3 组 13 项 + 1 个 WebDAV 服务开关块），并新增一整棵设置树。

### 0.2 相关文件现状

| 文件 | 现状 | T8 之后 |
|---|---|---|
| `pages/MyPage.ets` | 106 行 mock 演示 | 重写为 MD3 三段结构（约 220 行） |
| `model/SettingsView.ets` | 29 行 2 个 interface | 重写（约 300 行，含 15 个 Settings 类） |
| `mock/MockSettings.ets` | 49 行 | 重写为设置默认值来源（约 260 行） |
| `resources/base/element/string.json` | 3 条 | 新增 ≥200 条（本任务最大一批文案） |
| `pages/Index.ets` | 98 行，五 tab | **T2 之后**是 `HdsNavigation` + `pageMap`；T8 在 pageMap 里挂 12 个目的地 |
| `router/Routes.ets` | 不存在 | **T2 建**；T8 往里加 11 个设置路由常量 |
| `theme/Tokens.ets` | 84 行 | **不改**（T8 需要的 token 现有集合已够） |

### 0.3 工程规模（实测）

```
entry/src/main/ets 共 27 个 .ets / 2,037 行
  components/   8 个（BookCard BookCover BookRow BookStrip EmptyState GroupTabs SectionHeader SortBar）
  entryability/ 1 个
  mock/         5 个（MockBooks MockDiscover MockHome MockRss MockSettings）
  model/        5 个（BookView DiscoverView HomeView RssView SettingsView）
  pages/        6 个（BookshelfPage DiscoverPage HomePage Index MyPage RssPage）
  theme/        1 个（Tokens.ets 84 行）
  util/         1 个（TimeFormat.ets 35 行）
```

### 0.4 构建与上机

```bash
# 构建（必须 danger-full-access：hvigor 在 Windows 上对 DevEco 目录建 junction，源与目标都在工作区外）
bash scripts/build.sh
# 产物 entry/build/default/outputs/default/entry-default-unsigned.hap

# 模拟器（两把锁互不可见，本项目与阅读器工程各一把，排队必须两边都查）
bash scripts/emu.sh status
bash scripts/emu.sh claim <name>
bash scripts/emu.sh start
# hdc install 不能用正斜杠绝对路径，要先 cd 到 HAP 目录用相对名
```

---

## 一、目标

把设置域按 MD3 的 11 个入口 + 186 个设置项搭起来，并且让「我的」页变成它的真实入口。

一句话验收：**从「我的」点进「设置」，能进 11 个子页，每个子页里的设置项与 MD3 逐项对应（名称、控件类型、默认值、取值范围、条件显隐），改动写进内存状态并立刻在界面上生效。**

不是像素对齐，是**行为与条目对齐**。视觉按鸿蒙方式重做（见第五节）。

**本任务不做**（明确挂号，见 2.9）：AI 四个子页、自定义主题、封面相册、主题编辑 sheet、朗读设置 hub 的 7 个二级页。它们各自另开任务。

---

## 二、上游口径

### 2.1 设置域总账（实测）

```
ui/config/ 共 82 文件 / 14,454 行
  *Screen.kt 24 个 / 6,823 行
  15 个子域 80 文件 / 14,335 行 + 顶层 ConfigNavScreen.kt 108 + ConfigTag.kt 11
```

**设置项调用数（grep 计数，含 Clickable/Switch/Slider/Dropdown/Input/Tiny*）**：

| 子域 | 设置项数 | Screen 行数 |
|---|---|---|
| themeConfig（外观） | **46** | ThemeConfigScreen.kt 1,362 |
| readConfig（阅读界面） | **42** | ReadConfigScreen.kt 468 |
| otherConfig（高级） | **25** | OtherConfigScreen.kt 约 240 |
| coverConfig（封面设置） | **18** | CoverConfigScreen.kt 373 |
| backupConfig（备份与恢复） | **16** | BackupConfigScreen.kt 544 |
| downloadCacheConfig（下载与缓存） | **12** | DownloadCacheConfigScreen.kt 约 230 |
| privateConfig（隐私） | **11** | PrivateConfigScreen.kt 约 210 |
| ai（AI 设置） | **9** | AiConfigScreen.kt 约 200 |
| translation（翻译设置） | **4** | TranslationConfigScreen.kt 约 110 |
| labConfig（实验室） | **3** | LabConfigScreen.kt 约 120 |
| **合计** | **186** | |

> ⚠ **数字口径说明**：此前 [IA-MD3.md](../research/IA-MD3.md) 写的「211 个设置项」是 `ui/config` 15 个子域里**全部可配置字段**的口径（含没有 UI 的 Config 门面、含 WebDAV 弹窗里的字段）。本节 186 是**屏幕上真实渲染的设置项调用数**。两者不矛盾，但引用时必须说清是哪个口径。**T8 的验收按 186 算。**

### 2.2 设置 hub（`ui/config/ConfigNavScreen.kt`，108 行）

签名 12 个回调（11 个入口 + 1 个返回）：

```kotlin
fun ConfigNavScreen(
    onBackClick: () -> Unit,
    onNavigateToOther: () -> Unit,
    onNavigateToRead: () -> Unit,
    onNavigateToReadAloud: () -> Unit,
    onNavigateToCover: () -> Unit,
    onNavigateToTheme: () -> Unit,
    onNavigateToBackup: () -> Unit,
    onNavigateToAi: () -> Unit,
    onNavigateToDownloadCache: () -> Unit,
    onNavigateToTranslation: () -> Unit,
    onNavigateToLab: () -> Unit,
    onNavigateToPrivate: () -> Unit,
)
```

结构：

```
AppScaffold(
    modifier = Modifier.nestedScroll(scrollBehavior.nestedScrollConnection),
    topBar = { GlassMediumFlexibleTopAppBar(title = R.string.setting, scrollBehavior,
                                            navigationIcon = { TopBarNavigationButton(onClick = onBackClick) }) }
) { paddingValues ->
    LazyColumn(fillMaxSize, contentPadding = adaptiveContentPadding(top = paddingValues.calculateTopPadding(),
                                                                    bottom = 120.dp)) {
        item { SplicedColumnGroup { /* 11 个 ClickableSettingItem */ } }
    }
}
```

**11 个入口的文案键与顺序（逐字，不许调换）**：

| # | 文案键 | 中文 | description | 去向 |
|---|---|---|---|---|
| 1 | `theme_setting` | 外观 | — | onNavigateToTheme |
| 2 | `other_setting` | 高级 | — | onNavigateToOther |
| 3 | `read_config` | 阅读界面 | — | onNavigateToRead |
| 4 | `aloud_config` | 朗读设置 | `multi_role_rule_summary`（管理角色声音池、背景音乐池与角色配音分配） | onNavigateToReadAloud |
| 5 | `cover_config` | 封面设置 | — | onNavigateToCover |
| 6 | `download_cache_config` | 下载与缓存 | — | onNavigateToDownloadCache |
| 7 | `backup_restore` | 备份与恢复 | — | onNavigateToBackup |
| 8 | `ai_config` | AI 设置 | — | onNavigateToAi |
| 9 | `translation_config` | 翻译设置 | — | onNavigateToTranslation |
| 10 | `privacy` | 隐私 | — | onNavigateToPrivate |
| 11 | `lab_setting` | 实验室 | — | onNavigateToLab |

设置页标题：`R.string.setting` = **设置**。

`ui/config/ConfigTag.kt`（11 行，全文）6 个常量：

```kotlin
object ConfigTag {
    const val OTHER_CONFIG = "otherConfig"
    const val THEME_CONFIG = "themeConfig"
    const val BACKUP_CONFIG = "backupConfig"
    const val COVER_CONFIG = "coverConfig"
    const val READ_CONFIG = "readConfig"
    const val DOWNLOAD_CACHE_CONFIG = "downloadCacheConfig"
}
```

### 2.3 设置项组件库（`ui/widget/components/settingItem/`，8 文件 1,935 行）

| 文件 | 行 | 导出 |
|---|---|---|
| `ClickableSettingItem.kt` | 55 | ClickableSettingItem |
| `SwitchSettingItem.kt` | 62 | SwitchSettingItem |
| `SettingItem.kt` | 194 | SettingItem（底层通用） |
| `CompactSettingItems.kt` | 311 | CompactDropdown / CompactSlider / CompactSwitch / CompactClickable |
| `TinySettingItems.kt` | 827 | TinySettingItem / TinyDropdown / TinySlider / TinySwitch / TinyClickable / TinyColor / TinyColorMode / TinyClearColorMode / TinyBgImageMode（9 个） |
| `SliderSettingItem.kt` | 268 | SliderSettingItem |
| `InputSettingItem.kt` | 132 | InputSettingItem |
| `ListSettingItem.kt` | 86 | DropdownListSettingItem |

#### 2.3.1 SplicedColumnGroup（`ui/widget/components/SplicedColumnGroup.kt:42`）

```kotlin
fun SplicedColumnGroup(
    modifier: Modifier = Modifier,
    title: String = "",
    items: @Composable ColumnScope.() -> Unit,
)
```

行为逐条：

1. `Column(modifier.padding(top = 8.dp, bottom = 8.dp))`；`title` 非空时先出 `AdaptiveTitle(text, padding(start = 16.dp, bottom = 8.dp))`。
2. **圆角三分支**：`disableSplicedColumnGroupCornerRadius` → `0.dp`；`overrideBaseCardCornerRadius` → `baseCardCornerRadius.dp`；否则 **16.dp**。
3. **描边**：`overrideBaseCardBorder` 时 `BorderStroke(baseCardBorderWidth.dp, 配置色.takeIf { it != 0 }?.let(::Color) ?: outlineVariant)`，夜间取 `baseCardBorderColorNight`。
4. `val currentIndex = remember { IntArray(1) }` —— 原文注释：「组内序号只在同一轮组合里被读写，所以用普通持有者：换成 mutableStateOf 会让每轮组合都重新失效别的作用域，画面不变却持续重组」。
5. 非 miuix 分支：`Box(fillMaxWidth.animateContentSize().clip(RoundedCornerShape(cornerRadius))) { Spacer(matchParentSize.appContainerBackground(Large)); Column(fillMaxWidth, verticalArrangement = spacedBy(2.dp)) { currentIndex[0] = 0; items() } }`。

`:141 fun SplicedColumnDivider()`：`if (enableItemDivider && currentIndex() > 0) SettingItemDivider(); incrementIndex()`。

#### 2.3.2 SettingCard（`ui/widget/components/card/SettingCard.kt:21`）

```kotlin
fun SettingCard(modifier, onClick: (() -> Unit)? = null, cornerRadius: Dp = 4.dp,
                colors: CardColors? = null, elevation: Dp = 0.dp, border: BorderStroke? = null,
                content: @Composable ColumnScope.() -> Unit)
```

miuix 走 `BasicComponent`，否则走 `GlassCard`；默认色 `secondaryContainer` / `onSecondaryContainer`。

#### 2.3.3 SettingItem（`ui/widget/components/settingItem/SettingItem.kt:48`）—— 所有设置项的底座

```kotlin
fun SettingItem(
    modifier, painter: Painter? = null, imageVector: ImageVector? = null,
    color: Color? = null, cornerRadius: Dp = 4.dp,
    title: String, description: String? = null, option: String? = null,
    trailingContent: (@Composable () -> Unit)? = null,
    dropdownMenu: (@Composable (onDismiss: () -> Unit) -> Unit)? = null,
    onClick: (() -> Unit)? = null, onLongClick: (() -> Unit)? = null,
    enabled: Boolean = true,
    semanticRole: Role? = null, semanticStateDescription: String? = null,
    semanticToggleState: Boolean? = null,
    expanded: Boolean = false, onExpandChange: ((Boolean) -> Unit)? = null,
    expandContent: (@Composable ColumnScope.() -> Unit)? = null,
)
```

内部结构（照抄这几条就够还原）：

- `SettingCard(containerColor = color ?: surfaceContainerLow)`
- `ListItem(...)` 上 `.semantics(mergeDescendants = true) { role / stateDescription / toggleableState / disabled }`
- `.combinedClickable(enabled, role = semanticRole, onClick = when { dropdownMenu != null -> showMenu = true; isExpandable -> onExpandChange(!expanded); else -> onClick?.invoke() }, onLongClick = { if (dropdownMenu != null) showMenu = true; onLongClick?.invoke() })`
- `leadingContent`：有 painter/imageVector 时 `Icon(tint = onSurfaceVariant)`
- `supportingContent`：description 或 option 存在时 `Column(spacedBy 2.dp) { AppText(description, bodySmallEmphasized, onSurface.copy(alpha = 0.7f)); AppText(option, labelMediumEmphasized, primary) }`
- `trailingContent`：`Box(Center) { isExpandable && trailingContent == null → Icon(KeyboardArrowDown, rotate(animateFloatAsState(expanded ? 180f : 0f))); else trailingContent?.invoke(); dropdownMenu?.let { RoundDropdownMenu(expanded = showMenu, onDismissRequest = { showMenu = false }) { menu { showMenu = false } } } }`
- 主标题：`AppText(title, titleMedium)`
- `isExpandable` 时 `AnimatedVisibility(expanded, expandVertically(Alignment.Top), shrinkVertically(Alignment.Top)) { Column(fillMaxWidth.padding(start = 16.dp, end = 16.dp, bottom = 12.dp, top = 8.dp)) { expandContent() } }`

#### 2.3.4 四种列表项

**DropdownListSettingItem**（`ListSettingItem.kt:19`）

```kotlin
fun DropdownListSettingItem(title: String, selectedValue: String,
                            displayEntries: Array<String>, entryValues: Array<String>,
                            description: String? = null, imageVector: ImageVector? = null,
                            onValueChange: (String) -> Unit)
```

先 `SplicedColumnDivider()`，然后 `SettingItem(title, description, option = displayEntries.getOrNull(entryValues.indexOf(selectedValue)) ?: selectedValue, imageVector, onClick = {}, dropdownMenu = { onDismiss -> displayEntries.forEachIndexed { i, d -> RoundDropdownMenuItem(text = d, onClick = { onValueChange(entryValues[i]); onDismiss() }, trailingIcon = if (selectedValue == entryValues[i]) Check(18.dp) else null) } })`。

> **要点**：`displayEntries` 是显示文案，`entryValues` 是存储值，两者按下标对应。`option` 显示的是**当前值的显示文案**，不是存储值。

**SliderSettingItem**（`SliderSettingItem.kt:48`）

```kotlin
fun SliderSettingItem(title: String, color: Color? = null,
                      value: Float, defaultValue: Float,
                      valueRange: ClosedFloatingPointRange<Float>, steps: Int = 0,
                      description: String? = null, valueLabel: ((Float) -> String)? = null,
                      decimal: Boolean = false, onValueChange: (Float) -> Unit)
```

三条关键行为（写错就不像）：

1. **吸附**：`snap(v) = if (decimal) (v * 10).roundToInt() / 10f else v.roundToInt().toFloat()` —— 默认按整数吸附。
2. **数值显示**：`format(v) = if (v % 1f == 0f) v.toInt().toString() else v.toString()`；`displayDescription = when { valueLabel != null -> valueLabel(sliderValue); sliderValue != value -> format(sliderValue); else -> description }` —— **拖动中标题下的数值实时跟随，松手才 onValueChange**。
3. **输入框模式**：`isInputMode` 时展开一个 TextField，`commitValue()` 解析输入并 `coerceIn(valueRange)`。

**InputSettingItem**（`InputSettingItem.kt:30`）

```kotlin
fun InputSettingItem(title: String, value: String, defaultValue: String? = "",
                     description: String? = null, onConfirm: (String) -> Unit)
```

点击展开 → 显示 TextField → 确认走 `onConfirm`，取消回 `defaultValue`。

**ClickableSettingItem / SwitchSettingItem**（55 / 62 行）

```kotlin
fun ClickableSettingItem(title: String, modifier, description: String? = null,
                         option: String? = null, imageVector: ImageVector? = null,
                         onLongClick: (() -> Unit)? = null,
                         trailingContent: (@Composable () -> Unit)? = null,
                         onClick: () -> Unit)

fun SwitchSettingItem(title: String, description: String? = null, checked: Boolean,
                      imageVector: ImageVector? = null, color: Color? = null,
                      enabled: Boolean = true, onCheckedChange: (Boolean) -> Unit)
```

两者都先 `SplicedColumnDivider()`。`ClickableSettingItem` 的 `trailingContent` 默认是 `Icon(ChevronRight, tint = onSurfaceVariant)`。`SwitchSettingItem` 的整行可点（`semanticRole = Role.Switch`，`semanticToggleState = checked`，点行 = `onCheckedChange(!checked)`），开关本身 `clearAndSetSemantics {}` 避免重复播报。

### 2.4 十一个子页的逐项清单

> 格式：`行号 组件 | 文案键`。行号是 `*Screen.kt` 里的源码行，用来复核；写代码时按文案键与顺序落地。

#### 2.4.1 外观 `themeConfig/ThemeConfigScreen.kt`（1,362 行，46 项 + 2 个非 settingItem 控件）

7 个 `SplicedColumnGroup`：

**组 1 `:185` title = `R.string.theme`（外观）**

| 行 | 控件 | 文案键 | 说明 |
|---|---|---|---|
| 187 | Dropdown | `theme_mode` | 数组 `theme_mode` / `theme_mode_v` |
| 199 | Switch | `miuix_monet` | `theme.useMiuixMonet` |
| 212 | Dropdown | `theme` | 数组 `themes_item`，动态 |
| — | ThemeModeSelector + ThemeColorSelector | — | 非 settingItem，见 2.4.1.1 |

**组 2 `:255`（无 title）**

| 行 | 控件 | 文案键 | 说明 |
|---|---|---|---|
| 255 | Switch | `pure_black` | `theme.isPureBlack` |
| 263 | Clickable | `font_setting` | → `ThemeConfigSheet.Font` |
| 268 | Clickable | `custom_theme_colors` | **条件：`theme.appTheme == "12"`** |
| 273 | Dropdown | `compose_engine` | 数组 `composeEngine` / `composeEngine_value` |
| 284 | Clickable | `change_icon` | → `ThemeConfigSheet.LauncherIcon` |
| 291 | Switch | `predictive_back` | `appShell.predictiveBackEnabled` |
| 301 | Switch | `reader_shared_element` | `appShell.readerSharedElementEnabled` |
| 309 | Slider | `font_scale` | 8f..16f，steps 7，默认 10f，`valueLabel = { getString(R.string.font_scale_summary, it / 10f) }` |
| 324 | Clickable | `theme_pack` | → 主题包管理 |
| 329 | Clickable | `background_image` | description 是**中文字面量**「日间/夜间背景图与背景虚化」→ `ThemeConfigSheet.BackgroundImage(App)` |

**组 3 `:344` title = `R.string.main_activity`（主界面）**

| 行 | 控件 | 文案键 | 说明 |
|---|---|---|---|
| 345 | Clickable | `main_navigation_settings` | → `ThemeConfigSheet.MainNavigation` |
| 352 | Switch | `show_status` | `appShell.showStatusBar` |
| 362 | Switch | `show_swipe_animation` | `appShell.swipeAnimation` |
| 371 | Clickable | `top_bottom_bar_settings` | → `ThemeConfigSheet.TopBottomBar` |
| 378 | Dropdown | **title 为空** | `selectedValue = appShell.tabletInterface`，数组 `tabletInterface` / `tabletInterface_value` |
| 389 | Dropdown | `multi_pane_layout` | 数组 `multi_pane_layout_entries` / `multi_pane_layout_values` |

**组 4 `:398` title = `R.string.book_info_page`（详情页）**

| 行 | 控件 | 文案键 | 说明 |
|---|---|---|---|
| 399 | Switch | `book_info_follow_cover_color` | 默认 true |
| 407 | Dropdown | `book_info_network_cover_background` | 数组 `book_info_background_blur_entries` / `_values`，默认 `"on"` |
| 416 | Dropdown | `book_info_default_cover_background` | 同上，默认 `"on"` |
| 425 | Switch | `book_info_author_search_fallback` | 默认 false |

**组 5 `:435` title = `R.string.eye_protection`（护眼）**

| 行 | 控件 | 文案键 | 说明 |
|---|---|---|---|
| 436 | Switch | `eye_protection_enabled` | 默认 false |
| 445 | Switch | `eye_protection_auto_night` | 默认 false |
| 456 | Slider | `color_temperature` | 0f..100f，默认 50f |
| 470 | Switch | `eye_protection_schedule` | 默认 false |
| 481 | Clickable | `eye_protection_start_time` | option = `theme.eyeProtectionStartTime`，默认 `"22:00"` → `ThemeConfigDialog.TimePicker(EyeProtectionStart)` |
| 493 | Clickable | `eye_protection_end_time` | 默认 `"07:00"` → `TimePicker(EyeProtectionEnd)` |

**组 6 `:511` title = `R.string.blur_effects`（模糊效果）**

| 行 | 控件 | 文案键 |
|---|---|---|
| 512 | Switch | `is_blur_enable`（`theme.enableBlur`，默认 false） |
| 518 | Switch | `is_blur_progressive_enable`（`theme.enableProgressiveBlur`，默认 false） |

**组 7 `:532` title = `R.string.theme_manage_section_container`（容器）**

| 行 | 控件 | 文案键 / 中文 | 说明 |
|---|---|---|---|
| 533 | Switch | **中文字面量「容器背景图」** | `theme.enableContainerBackgroundImage` |
| 545 | Clickable | **中文字面量「大容器背景图片」** | → `BackgroundImage(LargeContainer)` |
| 564 | Clickable | **中文字面量「项目背景图片」** | → `BackgroundImage(Item)` |
| 585 | Slider | `container_opacity` | 0f..100f，默认 100f |
| 598 | Switch | `disable_spliced_group_corner_radius` | 默认 false |
| 608 | Switch | `base_card_corner_radius_override` | 默认 false |
| 617 | Slider | `base_card_corner_radius` | 0f..40f，steps 79，默认 16f |
| 630 | Switch | `base_card_border_override` | 默认 false |
| 640 | Slider | `border_width` | 0f..5f，steps 49，默认 1f |
| 652 | BaseCardBorderColorSettingItem | `base_card_border_color_day` | 私有 @Composable（`:974`）→ `BaseCardBorderColor(dark = false)` |
| 663 | 同上 | `base_card_border_color_night` | → `BaseCardBorderColor(dark = true)` |
| 676 | Switch | `show_divider_line` | `theme.enableItemDivider` |
| 684 | Slider | `theme_config_divider_width` | 0f..5f，steps 49，默认 1f |
| 696 | Slider | `theme_config_divider_length` | 30f..100f，steps 14，默认 80f |
| 707 | Clickable | `tip_divider_color` | → `ThemeConfigSheet.DividerColor` |
| 737 | Clickable | `theme_config_reset_defaults` | → `ThemeConfigDialog.ResetDefaults` |

#### 2.4.1.1 两个非 settingItem 控件（`ThemeConfigScreen.kt`）

- `:1004 ThemeModeSelector`：三个模式按钮（跟随系统 / 亮色 / 暗色），`R.array.theme_mode` 三值。
- `:1043 ThemeColorSelector`：调色板风格选择，`R.array.paletteStyle` 9 项 + `customMode` 2 项，内部 `:1077 ThemeColorButton` 画色块、`:1186 ThemeCard` 画主题卡、`:1299 getThemeColorPalette` / `:1330 getThemeColors` 取色。

**T8 建议**：这两块在 T8 里**只做 ThemeModeSelector（三选一段控）**，ThemeColorSelector 挂号（它依赖 14 套主题包的取色表，属于主题包任务）。

#### 2.4.1.2 ThemeConfigSheet 7 个（`ThemeConfigContract.kt:18-26`）

```kotlin
sealed interface ThemeConfigSheet {
    data class BackgroundImage(val target: BackgroundImageTarget) : ThemeConfigSheet
    data object MainNavigation : ThemeConfigSheet
    data object TopBottomBar : ThemeConfigSheet
    data object LauncherIcon : ThemeConfigSheet
    data object DividerColor : ThemeConfigSheet
    data class BaseCardBorderColor(val dark: Boolean) : ThemeConfigSheet
    data object Font : ThemeConfigSheet
}

enum class BackgroundImageTarget { App, LargeContainer, Item }

sealed interface ThemeConfigDialog {
    data object ResetDefaults : ThemeConfigDialog
    data class TimePicker(val field: ThemeTimeField, val currentValue: String) : ThemeConfigDialog
}

enum class ThemeTimeField { EyeProtectionStart, EyeProtectionEnd }
```

7 个 sheet 文件与行数：`BackgroundImageManageSheet.kt` 199 / `LabelColorManageSheet.kt` 161 / `LauncherIconPickerSheet.kt` 198 / `MainNavigationSettingsSheet.kt` 195 / `NavIconManageSheet.kt` 225 / `TopBottomBarSettingsSheet.kt` 177（合计 1,155）。

**T8 只做 DividerColor（颜色选择）与 BaseCardBorderColor（颜色选择）两个 sheet**，其余 5 个（背景图管理 / 主界面导航设置 / 顶底栏设置 / 启动图标 / 字体）**挂号到 T8b**——它们各自要文件选择器、图标资源、字体枚举，是独立工作量。

#### 2.4.2 高级 `otherConfig/OtherConfigScreen.kt`（25 项，3 组）

顶栏标题 `R.string.other_setting` = **高级**。

**组 1（无 title）**

| 行 | 控件 | 文案键 | 说明 |
|---|---|---|---|
| 54 | Dropdown | `language` | 数组 `language`，切换应用语言 |
| 62 | Dropdown | `update_to_variant_title` | desc `update_to_variant_summary`，数组 `default_app_variant` / `default_app_variant_value`，默认 `"official_version"` |
| 71 | Switch | `auto_check_update_on_start_title` | 默认 false |
| 78 | Switch | `web_service_auto_start` | 默认 false |
| 87 | Switch | `pt_auto_refresh` | desc `ps_auto_refresh`，默认 false |
| 94 | Switch | `pt_default_read` | desc `ps_default_read`，默认 false |
| 104 | Clickable | `book_tree_uri_t` | option = `state.defaultBookTreeUri` |
| 110 | Switch | `anti_alias` | 默认 false |
| 117 | Switch | `replace_enable_default_t` | 默认 true |
| 124 | Switch | `media_button_on_exit_title` | 默认 false |
| 131 | Switch | `read_aloud_by_media_button_title` | 默认 false |
| 138 | Switch | `ignore_audio_focus_title` | 默认 false |
| 145 | Switch | `auto_clear_expired` | 默认 true |
| 152 | Switch | `show_add_to_shelf_alert_title` | 默认 true |
| 159 | Switch | `show_manga_ui` | 默认 true |

**组 2 `:85` title = `R.string.main_activity`（主界面）**

| 行 | 控件 | 文案键 | 说明 |
|---|---|---|---|
| 168 | Clickable | `background_battery_optimization_title` | 系统电池优化白名单 |
| 177 | Switch | `web_service_wake_lock` | 默认 false |

**组 3 `:102` title = `R.string.read`（阅读）**

| 行 | 控件 | 文案键 | 说明 |
|---|---|---|---|
| 184 | Input | `source_edit_text_max_line` | `value = state.sourceEditMaxLine.toString()`，`defaultValue = "500"`；**上游实际默认是 `Int.MAX_VALUE`**（见 2.6） |

**组 4 `:166` title = `R.string.other_setting`（其他）**

| 行 | 控件 | 文案键 | 说明 |
|---|---|---|---|
| 191 | Clickable | `direct_link_upload_rule` | 直链上传规则 |
| 197 | Input | `web_port_title` | `value = state.webPort.toString()`，默认 1122 |
| 203 | Clickable | `clear_webview_data` | 清 WebView 数据 |
| 209 | Switch | `block_source_browser` | 默认 false |
| 216 | Switch | `add_to_text_context_menu_t` | `checked = state.processText`，默认 true |
| 223 | Switch | `record_log` | 默认 false |
| 230 | Switch | `record_heap_dump_t` | 默认 false |

#### 2.4.3 阅读界面 `readConfig/ReadConfigScreen.kt`（42 项，3 组）

顶栏标题 `R.string.read_config` = **阅读界面**。

**组 1 `:56` title = `R.string.screen_settings`（屏幕）**

| 行 | 控件 | 文案键 | 说明 |
|---|---|---|---|
| 57 | Dropdown | `screen_direction` | 数组 `screen_direction_title` / `screen_direction_value`（6 项），默认 `"0"` |
| 67 | Dropdown | `keep_light` | 数组 `screen_time_out` / `screen_time_out_value`（5 项），默认 `"0"` |
| 77 | Switch | `pt_hide_status_bar` | 默认 false |
| 85 | Switch | `pt_hide_navigation_bar` | 默认 false |
| 93 | Switch | `padding_display_cutouts` | 默认 false |
| 101 | Dropdown | `title_bar_mode` | 数组 `title_bar_mode` / `title_bar_mode_value`（4 项），默认 `"1"` |
| 111 | Slider | `menu_alpha` | `value = settings.readMenuBlurAlpha`，0f..100f，默认 60f |
| 122 | Switch | `read_body_to_lh` | 默认 true |
| 130 | Switch | `read_change_all` | desc `read_change_all_s`，默认 true |
| 139 | Switch | `text_full_justify` | 默认 true |
| 147 | Switch | `text_bottom_justify` | 默认 true |
| 155 | Switch | `adapt_special_style` | 默认 true |
| 163 | Switch | `use_zh_layout` | 默认 false |
| 171 | Clickable | `eye_protection` | option 按当前状态分支 → `ReadConfigSheet.EyeProtection` |
| 181 | Dropdown | `show_brightness_view` | 数组 `brightness_bar_mode_title` / `_value`，默认 `"0"` |
| 192 | Dropdown | `brightness_bar_position` | 数组 `brightness_bar_position_title` / `_value`，默认 `"1"` |
| 203 | Switch | `use_underline` | 默认 false |

**组 2 `:212` title = `R.string.page_control`（翻页）**

| 行 | 控件 | 文案键 | 说明 |
|---|---|---|---|
| 213 | Dropdown | `read_slider_mode` | 数组 `read_slider_mode` / `_value`，默认 `"0"` |
| 223 | Dropdown | `double_page_horizontal` | 数组 `double_page_title` / `_value`（4 项），默认 `"0"` |
| 233 | Dropdown | `progress_bar_behavior` | 数组 `progress_bar_behavior_title` / `_value`，默认 `"page"` |
| 243 | Switch | `mouse_wheel_page` | 默认 true |
| 251 | Switch | `volume_key_page` | 默认 true |
| 259 | Switch | `volume_key_page_on_play` | 默认 true |
| 267 | Switch | `key_page_on_long_press` | 默认 false |
| 275 | Slider | `page_touch_slop_title` | 0f..1000f，默认 0f（**0 = 系统默认值**） |

**组 3 `:290` title = `R.string.other`（其他）**

| 行 | 控件 | 文案键 | 说明 |
|---|---|---|---|
| 291 | Switch | `enable_slider_vibrator` | 默认 false |
| 299 | Switch | `use_new_toc_sheet` | 默认 true |
| 307 | Slider | `no_toc_split_length_title` | 3000f..100000f，默认 3000f |
| 321 | Switch | `enable_select_vibrator` | 默认 false |
| 329 | Switch | `auto_change_source` | 默认 true |
| 337 | Switch | `auto_switch_theme_reminder_title` | 默认 false |
| 346 | Switch | `reading_anchor` | 默认 true |
| 355 | Switch | `read_aloud_detach_reminder` | 默认 false |
| 364 | Switch | **title 为空** | `checked = settings.selectText`，默认 true |
| 372 | Switch | `no_anim_scroll_page` | 默认 false |
| 380 | Dropdown | `click_image_way` | 数组 `click_image_way_title` / `_value`，默认 `"2"` |
| 390 | Switch | `enable_optimize_render` | 默认 false |
| 398 | Clickable | `click_regional_config` | → `ReadConfigSheet.ClickActions` |
| 403 | Switch | `disable_return_key` | 默认 false |
| 411 | Clickable | `custom_page_key` | → `ReadConfigSheet.PageKeys` |
| 416 | Switch | `show_read_title_addition` | 默认 true |
| 424 | Switch | `show_menu_icon` | 默认 false |

> ⚠ **第 364 行的 title 是空字符串**，不是 `no_anim_scroll_page`。扫描脚本会把 364 与 372 两行都报成同一个键，因为 364 那项没有 title 参数。落地时按 `checked = settings.selectText` 判断是哪一项。

`ReadConfigSheet` 3 个（`ReadConfigContract.kt:57`）：`PageKeys` / `ClickActions` / `EyeProtection`。**T8 只做 EyeProtection 的跳转占位**（护眼模式在 T8 里由 themeConfig 的 4 个字段承担），PageKeys 与 ClickActions 是两个独立编辑页，挂号 T8b。

#### 2.4.4 封面设置 `coverConfig/CoverConfigScreen.kt`（18 项，5 组）

顶栏标题 `R.string.cover_config` = **封面设置**。

**组 1（无 title）` :95`**

| 行 | 控件 | 文案键 | 说明 |
|---|---|---|---|
| 96 | Switch | `only_wifi` | 默认 false |
| 105 | Clickable | `cover_rule` | → `CoverConfigSheet.Rule`（挂号） |
| 111 | Switch | `use_default_cover` | 默认 false |
| 120 | Clickable | `default_cover` | → `CoverConfigSheet.Album`（挂号） |
| 134 | Switch | `cover_show_shadow` | 默认 false |
| 142 | Switch | `cover_show_stroke` | 默认 true |
| 150 | Switch | `default_color` | 默认 true |
| 158 | Switch | `cover_restrict_ratio` | 默认 **true**（开启时搜索/发现/详情页封面固定 5:7） |

**组 2（无 title）`:168`**

| 行 | 控件 | 文案键 | 说明 |
|---|---|---|---|
| 169 | Dropdown | `cover_info_orientation` | `entryValues` 硬编码 `arrayOf("0", ...)`，默认 `"0"` |

**组 3 `:183` title = `R.string.network_book_badge_setting`（网络书角标）**

| 行 | 控件 | 文案键 | 说明 |
|---|---|---|---|
| 184 | Dropdown | `network_book_badge_setting` | `selectedValue = settings.exploreFilterState.toString()`，硬编码数组，默认 0 |

**组 4 `:200` title = `R.string.day`（日间）**

| 行 | 控件 | 文案键 | 说明 |
|---|---|---|---|
| 201 | Clickable | `text_color` | option = `"#" + hex(settings.textColor)`，默认 `-16777216`（黑）→ `CoverConfigSheet.Color(Text)` |
| 222 | Clickable | `text_shadow_color` | 默认 `-16777216` → `Color(Shadow)` |
| 243 | Switch | `cover_show_name` | 默认 true |
| 252 | Switch | `cover_show_author` | **`enabled = settings.showName`**，默认 true |

**组 5 `:263` title = `R.string.night`（夜间）**

| 行 | 控件 | 文案键 | 说明 |
|---|---|---|---|
| 264 | Clickable | `text_color` | `textColorDark`，默认 `-1`（白）→ `Color(TextDark)` |
| 285 | Clickable | `text_shadow_color` | 默认 `-1` → `Color(ShadowDark)` |
| 306 | Switch | `cover_show_name` | `showNameDark`，默认 true |
| 315 | Switch | `cover_show_author` | `showAuthorDark`，**`enabled = showNameDark`**，默认 true |

`CoverConfigSheet` 3 个（`CoverConfigContract.kt:21`）：`Rule` / `Album` / `Color(field: CoverColorField)`；`enum class CoverColorField { Text, Shadow, TextDark, ShadowDark }`。**T8 做 Color 一个，Rule 与 Album 挂号 T8b。**

#### 2.4.5 备份与恢复 `backupConfig/BackupConfigScreen.kt`（16 项，2 组）

顶栏标题 `R.string.backup_restore` = **备份与恢复**。

**组 1 `:169` title = `R.string.web_dav_set`（WebDAV）**

| 行 | 控件 | 文案键 | 说明 |
|---|---|---|---|
| 170 | Input | `web_dav_url` | 默认 `""` |
| 177 | Clickable | `web_dav_account` | → `BackupConfigDialog.WebDavAuth` |
| 182 | Input | `sub_dir` | `value = webDavDir`，默认 `"legado"` |
| 188 | Input | `webdav_device_name` | 默认 `""` |
| 194 | Clickable | `test_sync_t` | 测试连接 |
| 199 | Switch | `sync_book_progress_t` | 默认 true |
| 206 | Switch | `sync_book_progress_plus_t` | 默认 false |
| 215 | Switch | `auto_check_new_backup_t` | 默认 true |
| 223 | Dropdown | `backup_sync_mode` | 数组 `backup_sync_mode` / `_value`（3 项），默认 `"both"` |

**组 2 `:232` title = `R.string.backup_restore`（备份与恢复）**

| 行 | 控件 | 文案键 | 说明 |
|---|---|---|---|
| 233 | Clickable | `backup_path` | `description = backupPath ?: R.string.select_backup` |
| 240 | Clickable | `backup` | 备份 |
| 247 | Clickable | `restore` | 恢复 |
| 254 | Clickable | `restore_ignore` | 恢复忽略清单 |
| 259 | Clickable | `backup_ignore` | 备份忽略清单 |
| 264 | Clickable | `menu_import_old_version` | 导入旧版本备份 |
| 269 | Switch | `only_latest_backup_t` | 默认 true |

`BackupConfigSheet` 7 个（`BackupConfigContract.kt:28`）：`ChooseBackupPath` / `ChooseBackupAndRun` / `BackupOptions` / `RestoreOptions` / `RestoreFiles` / `IgnoreRestoreItems` / `IgnoreBackupItems`；`BackupConfigDialog` 2 个：`WebDavAuth(account, password, passwordVisible)` / `ConfirmLocalRestoreFallback(error)`。**T8 只做界面与状态，备份恢复的真实文件读写挂号到后端阶段（本任务不接后端）。**

#### 2.4.6 下载与缓存 `downloadCacheConfig/DownloadCacheConfigScreen.kt`（12 项，5 组）

顶栏标题 `R.string.download_cache_config` = **下载与缓存**。

**组 1 `:69` title = `R.string.http_cache`（HTTP 缓存）**

| 行 | 控件 | 文案键 |
|---|---|---|
| 70 | Clickable | `cover_cache`（封面缓存） |
| 84 | Clickable | `manga_cache`（漫画缓存） |

**组 2 `:100` title = `R.string.download_setting`（下载设置）**

| 行 | 控件 | 文案键 | 范围 / 默认 |
|---|---|---|---|
| 101 | Slider | `threads_num_title` | 1f..256f，默认 8f |
| 112 | Slider | `cache_book_threads_num_title` | 1f..`CacheBook.maxDownloadConcurrency`，默认同 |
| 127 | Slider | `pre_download` | 0f..100f，默认 10f |
| 141 | Slider | `pre_download_prev` | 0f..100f，默认 0f |

**组 3 `:156` title = `R.string.image_cache`（图片缓存）**

| 行 | 控件 | 文案键 | 范围 / 默认 |
|---|---|---|---|
| 157 | Slider | `bitmap_cache_size` | 1f..2047f，默认 32f |
| 171 | Slider | `image_retain_number` | 0f..100f，默认 10f |

**组 4 `:186` title = `R.string.network`（网络）**

| 行 | 控件 | 文案键 | 说明 |
|---|---|---|---|
| 187 | Input | `user_agent` | 默认 `""` |
| 193 | Switch | `Cronet` | `checked = settings.cronetEnabled`，默认 false |

**组 5 `:203` title = `R.string.other_setting`（其他）**

| 行 | 控件 | 文案键 |
|---|---|---|
| 204 | Clickable | `clear_cache` |
| 216 | Clickable | `shrink_database` |

#### 2.4.7 隐私 `privateConfig/PrivateConfigScreen.kt`（11 项，3 组）

顶栏标题 `R.string.privacy` = **隐私**。

**组 1 `:66` title = `R.string.private_credential_title`（凭据）**

| 行 | 控件 | 文案键 | 说明 |
|---|---|---|---|
| 67 | Switch | `private_feature_enabled` | 默认 false |
| 76 | Clickable | `set_local_password` | → `ShowPasswordDialog` |
| 88 | Switch | `private_content_biometric` | **`enabled = state.hasLocalPassword && state.biometricSupported`** |

**组 2 `:109` title = `R.string.private_verify_timing_title`（验证时机）**

| 行 | 控件 | 文案键 | 说明 |
|---|---|---|---|
| 110 | Switch | `private_verify_on_enter_group` | **`enabled = hasLocalPassword`**，默认 true |
| 119 | Switch | `private_verify_on_open_book` | 默认 true |
| 128 | Switch | `private_verify_on_app_start` | 默认 false |
| 137 | Dropdown | `private_unlock_scope_title` | `selectedValue = unlockScope.name`，硬编码数组 |
| 158 | Dropdown | `private_background_grace_title` | `selectedValue = backgroundGraceSeconds.toString()`，硬编码数组，默认 0 |

**组 3 `:182` title = `R.string.private_permission_title`（权限）**

| 行 | 控件 | 文案键 | 说明 |
|---|---|---|---|
| 183 | Clickable | `notification_permission` | 通知权限 |
| 188 | Clickable | `background_permission` | 后台权限 |
| 196 | Switch | `firebase_enable_title` | 默认 true |

#### 2.4.8 实验室 `labConfig/LabConfigScreen.kt`（3 项，3 组）

顶栏标题 `R.string.lab_setting` = **实验室**。

| 组 | 行 | 控件 | 文案键 |
|---|---|---|---|
| 无 title `:87` | 88 | Switch | `lab_enabled_title` |
| `lab_display` `:96` | 97 | Switch | `lab_eink_display_title` |
| `lab_diagnostics` `:108` | 109 | Clickable | `lab_page_estimate_diagnostics_title` |

#### 2.4.9 翻译设置 `translation/TranslationConfigScreen.kt`（4 项，2 组 + 1 嵌套）

顶栏标题 `R.string.translation_config` = **翻译设置**。

| 组 | 行 | 控件 | 文案键 | 说明 |
|---|---|---|---|---|
| `translation_provider` `:67` | 68 | Dropdown | `llm_provider` | `TranslationConstants.providerValues` / `providerDisplayNames`，默认 `PROVIDER_GOOGLE` |
| `translation_options` `:78` | 79 | Dropdown | `llm_target_language` | `TranslationConstants.targetLanguages`，默认 `"zh"` |
| 同上 | 86 | Slider | `llm_max_chars_per_chunk` | 1000f..10000f，steps 17，默认 10000f |
| 嵌套 `ai_config` `:100` | 101 | Clickable | `translation_app_ai_provider` | → onNavigateToAi（AI 子页，挂号 T8c） |

#### 2.4.10 AI 设置 `ai/AiConfigScreen.kt`（9 项，5 组）

顶栏标题 `R.string.ai_config` = **AI 设置**。

| 组 | 行 | 控件 | 文案键 | 说明 |
|---|---|---|---|---|
| `ai_provider_database` `:100` | 102 | Clickable | 动态 | `option = provider.protocol + " / " + provider.modelCount`，`description = provider.baseUrl` |
| 同上 | 109 | Clickable | `ai_new_provider` | 新增服务商 |
| `ai_model_database` `:117` | 118 | Clickable | `ai_current_model` | 当前模型 |
| `ai_tasks` `:133` | 134 | Clickable | `translation_config` | AI 翻译 |
| 同上 | 138 | Clickable | `ai_chapter_summary` | 章节摘要 |
| 同上 | 142 | Clickable | `ai_prompt_config` | 提示词配置 |
| `ai_skills` `:151` | 152 | Clickable | `ai_new_skill` | 新增技能 |
| 动态组 `:169` | 171 / 181 | Clickable | — | 每个 provider 一组，列它的模型（`description = model.modelId`） |

**T8 只做 AI 设置的入口页骨架（9 项结构 + 空数据态）**，四个子页（AiProviderEditScreen 501 / AiModelEditScreen 259 / AiPromptConfigScreen 178 / AiSummaryConfigScreen 188）挂号 T8c。

#### 2.4.11 朗读设置 `ui/book/readaloud/cast/MultiRoleRuleScreen.kt`（99 行，7 项）

> ⚠ **这不是 `ui/config` 下的屏**。`ConfigNavScreen.kt:74` 的 `aloud_config` → `onNavigateToReadAloud` → `ui/main/MainNavGraph.kt:666` `onNavigateToReadAloud = { pushRoute(MainRouteMultiRoleRule) }`。注释原文：「朗读规则 hub：入口从「我的」移到设置，页面标题与这里统一叫「朗读设置」」。

顶栏标题 `R.string.aloud_config` = **朗读设置**。

全文只有一个 `SplicedColumnGroup`（无 title），7 个 `ClickableSettingItem`，**只做菜单跳转，没有开关也没有滑杆**：

| # | 文案键 | 中文标题 | description 键 | 去向 |
|---|---|---|---|---|
| 1 | `cast_voice_pool` | 角色声音池 | `cast_voice_pool_summary` | onNavigateToVoicePool |
| 2 | `cast_bgm_pool` | 背景音乐池 | `cast_bgm_pool_summary` | onNavigateToBgmPool |
| 3 | `voice_effect` | 变声器 | `voice_effect_hub_summary` | onNavigateToVoiceEffect |
| 4 | `capsule_style_title` | 朗读胶囊外观 | `capsule_style_hub_summary` | onNavigateToCapsuleStyle |
| 5 | `read_aloud_engines_and_voices` | 朗读引擎与音色 | `cast_tts_engines_summary` | onNavigateToEngines |
| 6 | `multi_role_recognition` | 角色识别 | `multi_role_recognition_summary` | onNavigateToRecognition |
| 7 | `regex_cast_rule` | 正则配音规则 | `regex_cast_rule_summary` | onNavigateToRegexCast |

源文件头注释（load-bearing）：「只做菜单跳转：声音池、背景音乐池、变声器、胶囊外观、引擎、角色识别各自是独立页面。角色声音池 / 背景音乐池 / 朗读胶囊外观在阅读界面的「朗读设置」卡片里也各有一个入口（角色与配乐 / 常规 tab）；这里是设置侧的完整入口，两处指向同一批页面。」

**T8 只做这一页的 7 个入口骨架**，7 个二级页（VoicePool / BgmPool / VoiceEffect / CastCapsuleStyle / TtsCache / MultiRoleRecognition / RegexCastRule）挂号 T8c。

### 2.5 「我的」页（`ui/main/my/MyScreen.kt`，304 行）—— 设置的真实入口

签名：

```kotlin
fun MyScreen(
    state: MyUiState,
    onIntent: (MyIntent) -> Unit,
    onOpenSettings: () -> Unit,
    onNavigateToChat: () -> Unit,
    onNavigate: (PrefClickEvent) -> Unit,
)
```

三段 `SplicedColumnGroup`（顺序即渲染顺序）：

**组 1（无 title）**：`WebServiceSettingBlock`
- `SwitchSettingItem(title = R.string.web_service, description = 运行中显示 webServiceAddress 否则 R.string.web_service_desc, checked = 服务运行中)`
- 展开后两个 `SmallPlainButton`：「复制地址」/「在浏览器打开」

**组 2 `title = R.string.rule_segment`（规则）** —— 5 个 `ClickableSettingItem`，都带 `imageVector`：

| # | 文案键 | 中文 | 去向 |
|---|---|---|---|
| 1 | `book_source_manage` | 书源管理 | 书源管理页 |
| 2 | `replace_purify` | 替换净化 | 替换规则页 |
| 3 | `txt_toc_rule` | TXT 目录规则 | TXT 目录规则页 |
| 4 | `dict_rule` | 字典规则 | 字典规则页 |
| 5 | `highlight_tag_config` | 标签规则 | 高亮标签规则页 |

**组 3 `title = R.string.other`（其它）** —— 8 个 `ClickableSettingItem`：

| # | 文案键 | 中文 | 去向 |
|---|---|---|---|
| 1 | `ai_chat` | AI 对话 | MainRouteAiChat |
| 2 | `setting` | 设置 | **onOpenSettings ← 设置 hub 的唯一入口** |
| 3 | `bookmark` | 书签 | MainRouteAllBookmark |
| 4 | `read_record` | 阅读记录 | MainRouteReadRecord |
| 5 | `cache_management` | 缓存管理 | MainRouteCache |
| 6 | `file_manage` | 文件管理 | 导入/导出 |
| 7 | `about` | 关于 | MainRouteAbout |
| 8 | `exit` | 退出 | 退出应用 |

顶栏：`GlassMediumFlexibleTopAppBar(title = R.string.my, actions = {})`（**actions 是空 lambda，一个按钮都没有**），`contentWindowInsets = WindowInsets.systemBars.only(Horizontal + Top)`，内容 `padding(bottom = 120.dp)`。

> **关键事实**：设置 hub **不在底栏**，它是「我的」里第 7 项。T2 的 `pageMap` 里必须有 `settings` 这个目的地，而它的唯一入口是这里。

### 2.6 十五个设置模型的字段总账（`domain/model/settings/*.kt`）

| 文件 | 行 | 字段数 | 本任务是否落地 |
|---|---|---|---|
| `AppShellSettings.kt` | 34 | **30** | **是** |
| `ThemeSettings.kt` | 116 | **72** | **是** |
| `ReadSettings.kt` | 122 | **114** | **只落地屏幕可见的 42 项对应字段**，其余挂号 |
| `BookshelfSettings.kt` | 57 | **51** | 否（T3 已做） |
| `MangaSettings.kt` | 55 | **46** | 否 |
| `ReadAloudSettings.kt` | 108 | **36** | 否（T8c） |
| `OtherSettings.kt` | 30 | **26** | **是** |
| `CoverSettings.kt` | 26 | **18** | **是** |
| `BackupSettings.kt` | 15 | **11** | **是** |
| `DownloadCacheSettings.kt` | 12 | **8** | **是** |
| `LabSettings.kt` | 7 | **3** | **是** |
| `PrivateAccessSettings.kt` | 34 | **6** | **是** |
| `TranslationSettings.kt` | 11 | **5** | **是** |
| `ImportBookSettings.kt` | 8 | **4** | 否 |
| `HomepageSettings.kt` | 5 | **1** | 否（T7） |

目录合计 899 行（另有 `ThemeExportData.kt` 120 / `ReadStyleState.kt` 42 / `AppUiConfiguration.kt` 51 / `BookExportSettings.kt` 14 / `ChangeSourceSettings.kt` 32）。

#### 2.6.1 `ThemeSettings` 全 72 字段（逐字，含默认值）

```
val appTheme: String = "0"  val useMiuixMonet: Boolean = false
val isPureBlack: Boolean = false  val paletteStyle: String = "tonalSpot"
val materialVersion: String = "material3"  val customContrast: String = "Default"
val customMode: String = "tonalSpot"  val appFontPath: String? = null
val customPrimary: Int = 0  val customNightPrimary: Int = 0
val enableDeepPersonalization: Boolean = false  val themeColor: Int = 0
val secondaryThemeColor: Int = 0  val primaryTextColor: Int = 0
val secondaryTextColor: Int = 0  val themeBackgroundColor: Int = 0
val labelContainerColor: Int = 0  val themeColorNight: Int = 0
val secondaryThemeColorNight: Int = 0  val primaryTextColorNight: Int = 0
val secondaryTextColorNight: Int = 0  val themeBackgroundColorNight: Int = 0
val labelContainerColorNight: Int = 0  val containerOpacity: Int = 100
val overrideBaseCardCornerRadius: Boolean = false  val baseCardCornerRadius: Float = 16f
val overrideBaseCardBorder: Boolean = false  val baseCardBorderWidth: Float = 1f
val baseCardBorderColor: Int = 0  val baseCardBorderColorNight: Int = 0
val disableSplicedColumnGroupCornerRadius: Boolean = false  val topBarOpacity: Int = 100
val bottomBarOpacity: Int = 100  val enableBlur: Boolean = false
val enableProgressiveBlur: Boolean = false  val topBarBlurRadius: Int = 24
val bottomBarBlurRadius: Int = 8  val topBarBlurAlpha: Int = 73
val bottomBarBlurAlpha: Int = 40  val bottomBarLensRadius: Float = 24f
val useFlexibleTopAppBar: Boolean = true  val topBarButtonStyle: String = "tonal"
val mergeTopBarActions: Boolean = false  val bookInfoFollowCoverColor: Boolean = true
val bookInfoNetworkCoverBackground: String = "on"  val bookInfoDefaultCoverBackground: String = "on"
val bookInfoAuthorSearchFallback: Boolean = false  val bookInfoInputColor: Int = 0
val backgroundImageLight: String? = null  val backgroundImageDark: String? = null
val backgroundImageBlurring: Int = 0  val backgroundImageDarkBlurring: Int = 0
val largeContainerBackgroundImageLight: String? = null  val largeContainerBackgroundImageDark: String? = null
val itemBackgroundImageLight: String? = null  val itemBackgroundImageDark: String? = null
val enableContainerBackgroundImage: Boolean = false  val appColumnBackgroundOpacity: Int = 100
val glassCardBackgroundOpacity: Int = 100  val enableItemDivider: Boolean = false
val itemDividerWidth: Float = 1f  val itemDividerLength: Float = 80f
val itemDividerColor: Int = 0  val eyeProtectionEnabled: Boolean = false
val colorTemperature: Int = 50  val eyeProtectionAutoNight: Boolean = false
val eyeProtectionSchedule: Boolean = false  val eyeProtectionStartTime: String = "22:00"
val eyeProtectionEndTime: String = "07:00"  val showRefactorTip: Boolean = true
val enableCustomTagColors: Boolean = false  val customTagColorsJson: String? = null
```

派生成员（一并实现）：
- `ThemeSettings.isEyeProtectionConfigured = eyeProtectionEnabled || eyeProtectionAutoNight`
- `data class ThemeCustomColors(primary, secondary, primaryText, secondaryText, background, labelContainer)` + `hasCustomColor`
- `fun ThemeSettings.customColors(isDark)`：夜间取 `xxxNight.takeIf { it != 0 } ?: xxx`
- `fun ThemeSettings.hasBackgroundImage(isDark)`

三个常量（`bookInfoNetworkCoverBackground` / `bookInfoDefaultCoverBackground` 的取值）：

```
BOOK_INFO_BACKGROUND_BLUR_OFF = "off"
BOOK_INFO_BACKGROUND_BLUR_ON = "on"
BOOK_INFO_BACKGROUND_BLUR_COVER_HIDDEN = "off_for_default"
```

#### 2.6.2 `AppShellSettings` 全 30 字段

```
val themeMode: String = "0"  val fontScale: Int = 10
val composeEngine: String = "material"  val showHome: Boolean = true
val showDiscovery: Boolean = true  val showRss: Boolean = true
val showStatusBar: Boolean = true  val swipeAnimation: Boolean = true
val predictiveBackEnabled: Boolean = true  val readerSharedElementEnabled: Boolean = true
val showBottomView: Boolean = true  val useFloatingBottomBar: Boolean = false
val useFloatingBottomBarLiquidGlass: Boolean = false  val tabletInterface: String = "auto"
val multiPaneMode: String = "auto"  val labelVisibilityMode: String = "auto"
val defaultHomePage: String = "bookshelf"  val mainNavigationOrder: String = "home,bookshelf,explore,rss,my"
val navExtended: Boolean = false  val navIconHome: String = ""
val navIconBookshelf: String = ""  val navIconExplore: String = ""
val navIconRss: String = ""  val navIconMy: String = ""
val navIconHomeSelected: String = ""  val navIconBookshelfSelected: String = ""
val navIconExploreSelected: String = ""  val navIconRssSelected: String = ""
val navIconMySelected: String = ""  val launcherIcon: String = "ic_launcher"
```

#### 2.6.3 `OtherSettings` 全 26 字段

```
updateToVariant="official_version"  autoCheckUpdateOnStart=false  webServiceAutoStart=false
autoRefresh=false  defaultToRead=false  notificationsPost=true  ignoreBatteryPermission=true  firebaseEnable=true
defaultBookTreeUri=null  antiAlias=false  replaceEnableDefault=true  autoClearExpired=true
showAddToShelfAlert=true  showMangaUi=true  webServiceWakeLock=false
sourceEditMaxLine=Int.MAX_VALUE  webPort=1122  processText=true
recordLog=false  recordHeapDump=false  audioPlayUseWakeLock=false
importKeepName=false  importKeepGroup=false  importKeepEnable=false  fontSort=0  blockSourceBrowser=false
```

#### 2.6.4 `CoverSettings` 全 18 字段

```
loadOnlyOnWifi=false  useDefaultCover=false  restrictCoverRatio=true
showShadow=false  showStroke=true  useDefaultColor=true
textColor=-16777216  shadowColor=-16777216  showName=true  showAuthor=true
textColorDark=-1  shadowColorDark=-1  showNameDark=true  showAuthorDark=true
infoOrientation="0"  exploreFilterState=0  defaultCover=""  defaultCoverDark=""
```

`restrictCoverRatio` 的源码注释（load-bearing）：「开启时搜索/发现/详情页封面固定 5:7，关闭后按原图宽高比自适应，书架与网格不受影响」。

#### 2.6.5 其余七个小模型

```
BackupSettings (11)
  webDavUrl=""  webDavAccount=""  webDavPassword=""  webDavDir="legado"  webDavDeviceName=""
  syncBookProgress=true  syncBookProgressPlus=false  autoCheckNewBackup=true  onlyLatestBackup=true
  backupSyncMode="both"  backupPath=null

DownloadCacheSettings (8)
  bitmapCacheSize=50  imageRetainNum=0  preDownloadNum=10  preDownloadNumPrev=0
  threadCount=16  cacheBookThreadCount=16  userAgent=""  cronetEnabled=false

LabSettings (3)
  enabled=false  eInkDisplay=false  eyeProtection=false

PrivateAccessSettings (6)
  verifyOnEnterGroup=true  verifyOnOpenBook=true  verifyOnAppStart=false
  unlockScope=PrivateUnlockScope.AppSession  enabled=false  backgroundGraceSeconds=0
  // 注释：enabled 放末尾是为了不破坏按位置构造的调用方

TranslationSettings (5)
  provider=TranslationConstants.PROVIDER_GOOGLE  targetLanguage="zh"
  maxCharsPerChunk=10000  concurrentChunks=1  retryCount=2

ImportBookSettings (4)   importBookPath=null  bookImportFileName=null  localBookImportSort=0  remoteServerId=0L
HomepageSettings (1)     hiddenSourceUrlsJson=""
```

#### 2.6.6 `ReadSettings` 里屏幕可见的 42 项对应字段

```
screenOrientation="0"  keepLight="0"  hideStatusBar=false  hideNavigationBar=false
paddingDisplayCutouts=false  titleBarMode="1"  menuAlpha=100
readBodyToLh=true  defaultSourceChangeAll=true  textFullJustify=true  textBottomJustify=true
adaptSpecialStyle=true  useZhLayout=false  showBrightnessView="0"  brightnessVwPos="1"  useUnderline=false
readSliderMode="0"  doubleHorizontalPage="0"  progressBarBehavior="page"
mouseWheelPage=true  volumeKeyPage=true  volumeKeyPageOnPlay=true  keyPageOnLongPress=false  pageTouchSlop=0
sliderVibrator=false  useNewTocSheet=true  maxLengthWithNoToc=3000  selectVibrator=false
autoChangeSource=true  autoSuggestDayNight=false  readingAnchorEnabled=true
readAloudDetachReminderEnabled=false  selectText=true  noAnimScrollPage=false  clickImgWay="2"
optimizeRender=false  disableReturnKey=false  showReadTitleAddition=true  showMenuIcon=false
```

### 2.7 文案数组（`app/src/main/res/values-zh-rCN/arrays.xml`，262 行）

`values/arrays.xml` 共 **47 个** `string-array`，值多为 `@string/xxx` 间接引用；中文实体在 `values-zh-rCN/arrays.xml`。逐字：

| 数组名 | 中文取值 |
|---|---|
| `theme_mode` | 跟随系统 / 亮色主题 / 暗色主题 |
| `tabletInterface` | 自动 / 侧栏导航（空间足够时）/ 横向窗口使用侧栏 / 底部导航 |
| `paletteStyle` | 柔和 / 中性 / 鲜艳 / 表现力 / 彩虹 / 水果拼盘 / 单色 / 仿真 / 内容取色（9 项） |
| `composeEngine` | Material Design / Miuix |
| `customMode` | 全局 / 仅强调色 |
| `read_slider_mode` | 常驻 / 不显示 |
| `click_image_way_title` | 新版行为 / 预览图片 / 经典 / 禁用点击 / 双击 |
| `title_bar_mode` | 在应用栏上显示 / 在独立行上显示 / 仅显示标题 / 不显示 |
| `screen_time_out` | 默认 / 1分钟 / 5分钟 / 10分钟 / 常亮 |
| `bookshelf_grid_layout` | 标准 / 紧凑 / 仅封面 |
| `bookshelf_layout` | 列表 / 紧凑列表 / 网格 / 紧凑网格 / 封面网格（经 `@string/list` 等间接） |
| `top_bar_button_style` | 普通 / 填充 / 描边 / 半透明 / 液态玻璃 |
| `customContrast` | 默认 / 较强 / 最强 |
| `double_page_title` | 全局单页 / 全局双页 / 横屏双页 / 平板横屏双页 |
| `group_style` | 标签 / 隐藏标签 / 文件夹 |
| `layout_type` | 列表 / 单列 / 双列 / 瀑布 / 三列 |
| `themes_item` | 动态取色 / 草野 / 柠檬 / 黑白 / 电子书 / 晴空 / 八月 / 新浪潮 / 春 / 千禧年 / 隐海修会 / 乐队 / 自定义 / 透明（14 项） |
| `materialVersion` | Material 3 (2021) / Material 3 Expressive (2025) |
| `default_home_page` | 首页 / 书架 / 发现 / 订阅 / 我的 |
| `screen_direction_title` | 未指定 / 竖屏 / 横屏 / 传感器 / 反向竖屏 / 反向横屏（6 项） |
| `brightness_bar_mode_title` | 关闭 / 水平 / 垂直 |
| `brightness_bar_position_title` | 左侧 / 右侧 |
| `book_info_background_blur_entries` | 关闭 / 开启 / 默认封面时关闭 |

`values-zh-rCN/strings.xml` 共 **3,828** 条 `<string name=`。

> ⚠ **`label_vis_mode` 在 `values/arrays.xml` 与 `values-zh-rCN/arrays.xml` 里都找不到**（全库 grep NOT FOUND），但 `ThemeConfigScreen` 引用了它。落地时若用到，标注「上游此处断链，取值按 `labelVisibilityMode` 的三个合法值 auto/selected/labeled/unlabeled 自行补中文」。

> ⚠ **`multi_pane_layout_entries` / `multi_pane_layout_values` 也不在 arrays.xml 里**（grep 无命中），`ThemeConfigScreen.kt:389` 引用了。同样标注「上游断链」。

### 2.8 条件显隐与联动规则（漏一条就少一个状态）

上游设置项大量条件渲染。逐条列出，实现时必须照抄判据：

| 位置 | 条件 | 效果 |
|---|---|---|
| ThemeConfig 组 2 | `theme.appTheme == "12"` | 才显示 `custom_theme_colors`（自定义颜色） |
| ThemeConfig 组 4 | `theme.bookInfoNetworkCoverBackground` / `bookInfoDefaultCoverBackground` 取值 | `book_info_default_cover_background` 在 `bookInfoNetworkCoverBackground == "off_for_default"` 时才有意义（取值语义见 2.6.1） |
| ThemeConfig 组 5 | `theme.isEyeProtectionConfigured` | `color_temperature` / `eye_protection_schedule` / 起止时间才有意义 |
| ThemeConfig 组 5 | `theme.eyeProtectionSchedule == true` | 才显示 `eye_protection_start_time` / `eye_protection_end_time` |
| ThemeConfig 组 7 | `theme.overrideBaseCardCornerRadius == true` | 才显示 `base_card_corner_radius` 滑杆 |
| ThemeConfig 组 7 | `theme.overrideBaseCardBorder == true` | 才显示 `border_width` + 日夜边框颜色两项 |
| ThemeConfig 组 7 | `theme.enableItemDivider == true` | 才显示 `theme_config_divider_width` / `theme_config_divider_length` / `tip_divider_color` |
| CoverConfig 组 4 | `settings.showName == true` | 才启用 `cover_show_author` |
| CoverConfig 组 5 | `settings.showNameDark == true` | 才启用 `cover_show_author`（夜间） |
| PrivateConfig 组 1 | `state.hasLocalPassword && state.biometricSupported` | 才启用 `private_content_biometric` |
| PrivateConfig 组 2 | `state.hasLocalPassword` | 才启用 `private_verify_on_enter_group` |
| PrivateConfig 组 2 | `state.settings.enabled` | 整个验证时机组才有意义（隐私总开关） |
| ReadConfig 组 1 | 护眼相关状态 | `eye_protection` 的 `option` 文案分支（开启/关闭） |
| AiConfig | provider 列表非空 | 才渲染动态的 provider 组与模型组 |
| OtherConfig | 语言切换 | `language` 变更会重建整个应用（T8 只改状态不重建） |

> 表格里「才显示」= 条件为 false 时**该行不渲染**；「才启用」= 该行仍渲染但 `enabled = false`（灰掉，仍可见）。这两者视觉与无障碍语义都不同，不许混。

### 2.9 本任务明确挂号、不在 T8 里做的（带文件与行数）

| 项 | 上游位置 | 规模 | 挂号去向 |
|---|---|---|---|
| AI 服务商编辑页 | `ui/config/ai/AiProviderEditScreen.kt` | 501 行 | T8c |
| AI 模型编辑页 | `ui/config/ai/AiModelEditScreen.kt` | 259 行 | T8c |
| AI 提示词配置页 | `ui/config/ai/prompt/AiPromptConfigScreen.kt` | 178 行 | T8c |
| AI 章节摘要配置页 | `ui/config/ai/summary/AiSummaryConfigScreen.kt` | 188 行 | T8c |
| 自定义主题页 | `ui/config/customTheme/CustomThemeScreen.kt` | 269 行 | T8b |
| 封面相册管理页 | `ui/config/coverConfig/CoverAlbumManageScreen.kt` | 449 行 | T8b |
| 主题编辑 sheet | `ui/config/themeManage/EditThemeSheet.kt` | 403 行 | T8b |
| 背景图管理 sheet | `ui/config/themeConfig/BackgroundImageManageSheet.kt` | 199 行 | T8b（要文件选择器） |
| 标签颜色管理 sheet | `ui/config/themeConfig/LabelColorManageSheet.kt` | 161 行 | T8b |
| 启动图标选择 sheet | `ui/config/themeConfig/LauncherIconPickerSheet.kt` | 198 行 | T8b（要图标资源） |
| 主界面导航设置 sheet | `ui/config/themeConfig/MainNavigationSettingsSheet.kt` | 195 行 | T8b |
| 导航图标管理 sheet | `ui/config/themeConfig/NavIconManageSheet.kt` | 225 行 | T8b |
| 顶底栏设置 sheet | `ui/config/themeConfig/TopBottomBarSettingsSheet.kt` | 177 行 | T8b |
| 翻页按键设置 sheet | `ui/config/readConfig/PageKeySheet.kt` | — | T8b |
| 点击区域设置 sheet | `ui/config/readConfig/PageKeySheet.kt`（ClickActions 部分） | — | T8b |
| 朗读设置 7 个二级页 | `ui/book/readaloud/**` | 15,823 行（整个 readaloud 域） | T8c |
| ThemeColorSelector 调色板 | `ThemeConfigScreen.kt:1043` | — | T8b（依赖 14 套主题包取色表） |
| 备份恢复真实文件读写 | `backupConfig/**` | — | 后端阶段 |
| 语言切换真实生效 | `otherConfig` `language` | — | 后端阶段 |
| 主题包应用（14 套） | `themeManage/**` | — | T8b |

**这张表就是「完整还原上游」的账本。T8 交付时逐行核对：做了的写「已做，见 <文件:行号>」，没做的保持「未做，挂号」。不许把这张表删掉或改写成语焉不详的一句话。**

---

## 三、ArkUI 能力事实

### 3.1 设置项的四种控件怎么映射

| MD3 组件 | ArkUI 落点 | 理由 |
|---|---|---|
| `ClickableSettingItem` | `Row { Text + Blank + 可选 option 文本 + ChevronRight }` + `.onClick()` | 无原生对应，自己画 12 行 |
| `SwitchSettingItem` | `Row { Text + Blank + Toggle({ type: ToggleType.Switch }) }`，整行 `.onClick` 也切 | 与上游「点行 = 切换」一致 |
| `SliderSettingItem` | `Row { Text + 数值 }` + 下一行 `Slider({ value, min, max, step, style: SliderStyle.OutSet })` | ArkUI Slider 无内置标题行 |
| `DropdownListSettingItem` | `Row { Text + option + ChevronRight }` + `.bindMenu(menuItems)` | `bindMenu` 的 `MenuElement[]` 天然是「文案 + action」，与 `displayEntries`/`entryValues` 下标对应 |
| `InputSettingItem` | 点击展开 → `TextInput` + 确认/取消两个按钮 | ArkUI 无「点开展开输入框」的原生组件 |

### 3.2 `bindMenu` 的签名（SDK `component/common.d.ts`）

```typescript
bindMenu(content: Array<MenuElement> | CustomBuilder, options?: MenuOptions): T;      // :21466
bindMenu(isShow: boolean, content: Array<MenuElement> | CustomBuilder, options?: MenuOptions): T;  // :21480
```

`MenuElement` 字段：`value: ResourceStr`、`icon?: ResourceStr`、`enabled?: boolean`、`action: () => void`。

**用法**：下拉项不需要自己维护展开状态，`.bindMenu(this.menuItems())` 即可；但**「当前选中项打勾」需要自己画**（`MenuElement` 没有选中态），做法是在 `value` 前拼一个 `✓ ` 或者用 `CustomBuilder` 版本自己画 `Row { Text; Blank; if (selected) SymbolGlyph }`。

### 3.3 `bindSheet` 的签名（`component/common.d.ts`）

```typescript
bindSheet(isShow: boolean, builder: CustomBuilder, options?: SheetOptions): T;   // :21649
declare interface SheetOptions extends BindOptions { ... }                       // :11753
```

**关键约束**：`isShow` 是单向入参，**必须配 `onDisappear` 或 `shouldDismiss` 把状态写回 `@State`**，否则用户下滑关闭后 `@State` 还是 `true`，下次点同一个 sheet 不会重新弹出。这是 ArkUI 最常见的一个坑（见第九节坑 4）。

### 3.4 `AlertDialog`（`component/alert_dialog.d.ts`）

```typescript
declare interface AlertDialogParam { ... }                    // :340
declare interface AlertDialogParamWithButtons extends AlertDialogParam { ... }   // :965
```

用法：`AlertDialog.show({ title, message, primaryButton: { value, action }, secondaryButton: { value, action } })`。

**约束**：`AlertDialog` 是静态方法，不能在它内部放 `TextInput` 并双向绑定 `@State`（拿不到组件上下文）。**需要输入框的对话框（改阅读目标分钟数、设密码、WebDAV 账号）必须自己画 `Stack` 遮罩 + 卡片**，不能用 `AlertDialog.show`。

### 3.5 `TimePicker` / `TextPicker`（时间与枚举选择）

```typescript
// time_picker.d.ts
declare interface TimePickerOptions {          // :124
  selected?: Date;                            // :139
  format?: TimePickerFormat;                   // :152
}

// text_picker.d.ts
declare interface TextPickerOptions {          // :97
  range: string[] | string[][] | Resource | TextPickerRangeContent[] | TextCascadePickerRangeContent[];  // :120
  value?: ResourceStr | ResourceStr[];         // :145
  selected?: number | number[];                // :167
}
```

**护眼起止时间**（`"22:00"` / `"07:00"` 这种 `HH:mm` 字符串）用 `TimePicker({ selected: parseHm(v) })` + `.onChange((value: TimePickerResult) => ...)`，回调里 `value.hour` / `value.minute` 拼回 `HH:mm`。

### 3.6 状态管理：为什么用 `class` 不用 `interface`

ArkTS 的 `@State` 对 **class 实例的字段赋值**能触发刷新，对 **interface 类型对象的字段赋值**也能，但对 **`Map`/`Set` 的内部增删**不会触发。所以：

- 15 个 Settings 全部用 `class`（不是 `interface`），字段带默认值，与上游 `data class` 的默认值逐字一致。
- 设置项集合用 `Array` 不用 `Map`（`ForEach` 的 key 用文案键，不用 index）。
- 改一个字段后要整对象重新赋值一次（`this.settings = { ...this.settings, fontSize: v }` 这种写法在 ArkTS 里对 class 不成立，要用 `this.settings.fontSize = v; this.settings = this.settings;` 或者把每类设置拆成独立的 `@State` 字段）。**推荐做法见 5.3。**

### 3.7 本任务用不用 HDS 组件

| HDS 组件 | 用不用 | 理由 |
|---|---|---|
| `HdsListItem` / `HdsListItemCard` | **不用** | 设置行是「标题 + 描述 + 选项文本 + 右侧控件」四层，`HdsListItemCard` 是「prefix + 文本 + suffix」三层横向卡，装不下 `description` 与 `option` 同时存在的情况。自己画 `Row` 更贴近上游 `SettingItem`。 |
| `HdsSnackBar` | **用** | 对应上游 `ShowToast` / `ShowSnackbar`（如「已恢复默认」「已复制」） |
| `HdsActionBar` | **不用** | 上游设置页没有底部动作条 |
| `HdsTabs` | **不用** | 设置子页是独立目的地，不是 tab |
| `HdsSideBar` | **不用** | 归 T4 |
| `hdsEffect` | **不用** | 上游设置项无按压光效 |
| `hdsMaterial` | **不用** | 设置页不做材质面板（材质归 T1/T2 的顶栏） |

**这条表要写进汇报**：本任务只消费 1 个 HDS 组件（HdsSnackBar），其余一律自己画。理由不是「HDS 不好」，而是上游设置行的信息密度与 HDS 列表项的三段式不匹配。
---

## 四、待办账本

> 状态列全部是「**未做，挂号**」。做完一项就改成「已做，见 <文件:行号>」。不许整表删除，不许改成一句「设置域已对齐上游」。

### 4.1 数据层（15 个 Settings 类）

| # | 项 | 字段数 | 状态 |
|---|---|---|---|
| 1 | `ThemeSettings` 类 | 72 | 未做，挂号 |
| 2 | `AppShellSettings` 类 | 30 | 未做，挂号 |
| 3 | `OtherSettings` 类 | 26 | 未做，挂号 |
| 4 | `CoverSettings` 类 | 18 | 未做，挂号 |
| 5 | `BackupSettings` 类 | 11 | 未做，挂号 |
| 6 | `DownloadCacheSettings` 类 | 8 | 未做，挂号 |
| 7 | `LabSettings` 类 | 3 | 未做，挂号 |
| 8 | `PrivateAccessSettings` 类 | 6 | 未做，挂号 |
| 9 | `TranslationSettings` 类 | 5 | 未做，挂号 |
| 10 | `ReadSettings` 类（**只 42 个屏幕可见字段**） | 42 | 未做，挂号 |
| 11 | `ThemeCustomColors` + `customColors(isDark)` + `hasBackgroundImage(isDark)` + `isEyeProtectionConfigured` 四个派生 | — | 未做，挂号 |
| 12 | 三个常量 `BOOK_INFO_BACKGROUND_BLUR_OFF/ON/COVER_HIDDEN` | 3 | 未做，挂号 |
| 13 | 所有默认值与上游 `domain/model/settings/*.kt` 逐行一致 | — | 未做，挂号 |

### 4.2 设置项组件（4 个自绘控件 + 2 个容器）

| # | 项 | 上游对应 | 状态 |
|---|---|---|---|
| 14 | `SettingRowClickable`（标题 + 可选描述 + 可选选项文本 + ChevronRight） | `ClickableSettingItem.kt` | 未做，挂号 |
| 15 | `SettingRowSwitch`（标题 + 可选描述 + Toggle，整行可点） | `SwitchSettingItem.kt` | 未做，挂号 |
| 16 | `SettingRowSlider`（标题 + 实时数值 + Slider，**拖动中数值跟随、松手才写值**） | `SliderSettingItem.kt` | 未做，挂号 |
| 17 | `SettingRowDropdown`（标题 + 当前显示文案 + bindMenu，**选中项带勾**） | `DropdownListSettingItem.kt` | 未做，挂号 |
| 18 | `SettingRowInput`（点击展开 TextInput + 确认/取消） | `InputSettingItem.kt` | 未做，挂号 |
| 19 | `SettingGroup`（分组容器：可选标题 + 16dp 圆角 + 2vp 项间距 + 可选描边） | `SplicedColumnGroup.kt` | 未做，挂号 |
| 20 | `SettingDivider`（组内分隔线，**首项前不画**） | `SplicedColumnDivider()` | 未做，挂号 |

### 4.3 设置 hub 与「我的」页

| # | 项 | 状态 |
|---|---|---|
| 21 | 设置 hub 页 `SettingsHubPage.ets`：11 个入口，顺序与文案键逐字一致 | 未做，挂号 |
| 22 | 「我的」页重写：3 组（Web 服务 / 规则 5 项 / 其它 8 项） | 未做，挂号 |
| 23 | 「我的」→「设置」的唯一入口（组 3 第 2 项） | 未做，挂号 |
| 24 | 「我的」页顶栏：标题 `my` + **空 actions**（一个按钮都不加） | 未做，挂号 |
| 25 | Web 服务块：开关 + 展开后两个按钮（复制地址 / 在浏览器打开） | 未做，挂号 |

### 4.4 十一个子页

| # | 子页 | 项数 | 状态 |
|---|---|---|---|
| 26 | 外观 `ThemeConfigPage.ets` | 46 | 未做，挂号 |
| 27 | 外观：`ThemeModeSelector`（三选一） | 1 | 未做，挂号 |
| 28 | 外观：`DividerColor` sheet | 1 | 未做，挂号 |
| 29 | 外观：`BaseCardBorderColor` sheet（日夜两个） | 1 | 未做，挂号 |
| 30 | 外观：护眼起止时间 `TimePicker` 对话框 | 2 | 未做，挂号 |
| 31 | 外观：`ResetDefaults` 确认对话框 | 1 | 未做，挂号 |
| 32 | 高级 `OtherConfigPage.ets` | 25 | 未做，挂号 |
| 33 | 阅读界面 `ReadConfigPage.ets` | 42 | 未做，挂号 |
| 34 | 封面设置 `CoverConfigPage.ets` | 18 | 未做，挂号 |
| 35 | 封面设置：`Color` sheet（四个字段共用） | 1 | 未做，挂号 |
| 36 | 备份与恢复 `BackupConfigPage.ets` | 16 | 未做，挂号 |
| 37 | 备份：`WebDavAuth` 对话框（账号 + 密码 + 密码可见切换） | 1 | 未做，挂号 |
| 38 | 下载与缓存 `DownloadCacheConfigPage.ets` | 12 | 未做，挂号 |
| 39 | 隐私 `PrivateConfigPage.ets` | 11 | 未做，挂号 |
| 40 | 实验室 `LabConfigPage.ets` | 3 | 未做，挂号 |
| 41 | 翻译设置 `TranslationConfigPage.ets` | 4 | 未做，挂号 |
| 42 | AI 设置 `AiConfigPage.ets`（骨架 + 空数据态） | 9 | 未做，挂号 |
| 43 | 朗读设置 `ReadAloudHubPage.ets`（7 个入口） | 7 | 未做，挂号 |

### 4.5 条件显隐与联动（15 条，逐条核对 2.8 表）

| # | 项 | 状态 |
|---|---|---|
| 44 | 15 条条件显隐全部实现（2.8 表逐行） | 未做，挂号 |
| 45 | 「才显示」与「才启用」两种语义分开实现（前者不渲染，后者灰掉） | 未做，挂号 |
| 46 | `readConfig` 第 364 行的无 title 开关（`selectText`）落地 | 未做，挂号 |

### 4.6 路由与状态

| # | 项 | 状态 |
|---|---|---|
| 47 | `router/Routes.ets` 里加 11 个设置路由常量（`settings` + 10 个子页 + `read_aloud_hub`） | 未做，挂号 |
| 48 | `Index.ets` 的 `pageMap` 里挂 12 个 `HdsNavDestination`（设置 hub + 11 子页） | 未做，挂号 |
| 49 | 每个子页的返回按钮走 `Navigator.back()`（T2 建） | 未做，挂号 |
| 50 | 设置状态在页面间共享（`AppStorage` 或单例 Store），不因返回而丢失 | 未做，挂号 |

### 4.7 文案与资源

| # | 项 | 状态 |
|---|---|---|
| 51 | `string.json` 新增 ≥200 条（11 个子页标题 + 186 项文案 + 分组标题 + 按钮） | 未做，挂号 |
| 52 | 数组型文案（23 个中文字典）落成 `resources/base/element/strarray.json` 或代码内常量 | 未做，挂号 |
| 53 | 所有 `.ets` 里中文字面量为 0（除注释） | 未做，挂号 |

### 4.8 挂号到别处的（本任务不做，见 2.9）

| # | 项 | 去向 |
|---|---|---|
| 54 | AI 四个子页（501+259+178+188 行） | T8c |
| 55 | 朗读设置 7 个二级页（readaloud 域 15,823 行） | T8c |
| 56 | 自定义主题 / 主题编辑 / 主题包 / ThemeColorSelector | T8b |
| 57 | 封面相册管理 / 封面规则 sheet | T8b |
| 58 | 六个 themeConfig sheet（背景图 / 标签颜色 / 启动图标 / 主界面导航 / 导航图标 / 顶底栏） | T8b |
| 59 | 翻页按键 sheet / 点击区域 sheet | T8b |
| 60 | 备份恢复真实文件读写 | 后端阶段 |
| 61 | 语言切换真实生效 | 后端阶段 |

**合计：本任务做 53 项，挂号 8 项。**
---

## 五、实现规格

### 5.1 文件清单

| 文件 | 动作 | 预估行 | 内容 |
|---|---|---|---|
| `model/SettingsModel.ets` | **新建** | 620 | 10 个 Settings class + ThemeCustomColors + 4 个派生方法 + 3 个常量 |
| `model/SettingsModel.ets` 里的默认值来源 | — | — | 与上游 `domain/model/settings/*.kt` 逐字一致（2.6 节） |
| `mock/MockSettings.ets` | **重写** | 200 | 导出 `createDefaultSettings()`，不再 mock 假数据 |
| `model/SettingsView.ets` | **重写** | 180 | `SettingItemKind` 枚举 + `SettingItemView`（id/title/description/option/kind）+ `SettingGroupView` |
| `components/settings/SettingGroup.ets` | **新建** | 90 | 分组容器（可选标题 + 圆角 + 2vp 间距 + 可选描边） |
| `components/settings/SettingRowClickable.ets` | **新建** | 70 | 点击行 |
| `components/settings/SettingRowSwitch.ets` | **新建** | 80 | 开关行（整行可点） |
| `components/settings/SettingRowSlider.ets` | **新建** | 110 | 滑杆行（拖动中数值跟随、松手写值） |
| `components/settings/SettingRowDropdown.ets` | **新建** | 110 | 下拉行（bindMenu + 选中打勾） |
| `components/settings/SettingRowInput.ets` | **新建** | 120 | 输入行（点击展开） |
| `components/settings/SettingDivider.ets` | **新建** | 30 | 组内分隔线 |
| `components/settings/ColorPickerSheet.ets` | **新建** | 180 | 颜色选择 sheet（DividerColor / BaseCardBorderColor / CoverColor 共用） |
| `pages/SettingsHubPage.ets` | **新建** | 130 | 11 个入口 |
| `pages/ThemeConfigPage.ets` | **新建** | 600 | 外观 46 项 |
| `pages/OtherConfigPage.ets` | **新建** | 340 | 高级 25 项 |
| `pages/ReadConfigPage.ets` | **新建** | 540 | 阅读界面 42 项 |
| `pages/CoverConfigPage.ets` | **新建** | 260 | 封面设置 18 项 |
| `pages/BackupConfigPage.ets` | **新建** | 250 | 备份与恢复 16 项 |
| `pages/DownloadCacheConfigPage.ets` | **新建** | 190 | 下载与缓存 12 项 |
| `pages/PrivateConfigPage.ets` | **新建** | 180 | 隐私 11 项 |
| `pages/LabConfigPage.ets` | **新建** | 80 | 实验室 3 项 |
| `pages/TranslationConfigPage.ets` | **新建** | 110 | 翻译设置 4 项 |
| `pages/AiConfigPage.ets` | **新建** | 150 | AI 设置骨架 9 项 |
| `pages/ReadAloudHubPage.ets` | **新建** | 110 | 朗读设置 7 个入口 |
| `pages/MyPage.ets` | **重写** | 220 | 三段结构 |
| `router/Routes.ets` | **改**（T2 建的） | +25 | 11 个设置路由常量 + 参数 interface |
| `pages/Index.ets` | **改**（T2 改过的） | +20 | pageMap 里挂 12 个目的地 |
| `resources/base/element/string.json` | **改** | +200 条 | 全部文案 |
| `resources/base/element/strarray.json` | **新建** | 23 数组 | 枚举型文案 |
| `theme/Tokens.ets` | **不改** | — | 现有 token 够用 |

**新增文件 20 个，改写 3 个，改动 3 个。合计预估 5,000 行左右。**

> 这个体量比 T3（书架 79,258 字节任务书 / 预计 3,000 行代码）和 T7（首页 82,845 字节 / 预计 3,500 行）都大。**允许分两次交付**：第一次交付 hub + 我的页 + 外观 + 高级 + 阅读界面（26–33 项），第二次交付剩下 7 个子页。两次都要各自能上机。

### 5.2 `model/SettingsModel.ets` 的写法

**全部用 `class`，不用 `interface`**（理由见 3.6）。每个类带完整默认值。骨架：

```typescript
// 主题设置：72 个字段，默认值逐字照 2.6.1
export class ThemeSettings {
  appTheme: string = "0";
  useMiuixMonet: boolean = false;
  isPureBlack: boolean = false;
  // ... 其余 72 个
  enableCustomTagColors: boolean = false;
  customTagColorsJson: string | null = null;

  // 派生：护眼是否已配置（eyeProtectionEnabled || eyeProtectionAutoNight）
  isEyeProtectionConfigured(): boolean {
    return this.eyeProtectionEnabled || this.eyeProtectionAutoNight;
  }

  // 派生：按明暗取自定义色，夜间取 xxxNight.takeIf { it != 0 } ?: xxx
  customColors(isDark: boolean): ThemeCustomColors {
    const c: ThemeCustomColors = new ThemeCustomColors();
    c.primary = isDark && this.customPrimaryNight !== 0 ? this.customPrimaryNight : this.customPrimary;
    // ... 其余 5 个
    return c;
  }
}
```

**十个类的字段清单直接照 2.6.1–2.6.6 抄，一个都不许少。** 少一个字段 = 那个设置项无处可存。

### 5.3 设置状态的共享与刷新（关键设计）

ArkTS 里跨页面共享可变对象最稳的做法是 `AppStorage` + `@StorageLink`，但 **`AppStorage` 存 class 实例时，改内部字段不会触发订阅者刷新**（只有整体替换才触发）。三种方案：

| 方案 | 做法 | 优点 | 缺点 |
|---|---|---|---|
| A | 每个子页各自 `@State` 一份 Settings，返回时写回全局 | 刷新可靠 | 容易漏写回 |
| **B（推荐）** | 一个 `SettingsStore` 单例类，内部每个 Settings 各存一份，**每个字段用 `@Observed` 标记的包装类** | 改字段即刷新 | 代码量大 |
| C | `AppStorage` 里存 **JSON 字符串**，改字段 = 重新 `setOrCreate` 整个字符串 | 实现最简单，刷新可靠 | 每次改动都要序列化整个对象（本任务量级可接受，<50KB） |

**推荐 C**：`AppStorage.setOrCreate<SettingsBundle>("settings", JSON.stringify(bundle))`；每个页面 `@StorageLink("settings") settingsJson: string` + `aboutToAppear` 里 `JSON.parse` 成局部对象，改字段后重新 `JSON.stringify` 写回。

理由：本任务**不接后端**，设置的真实持久化本来就归后端阶段；C 方案让「改了就立刻生效、返回不丢」这个验收点能通过，且不需要为 15 个类写 200 多个 `@Observed` 包装。

**唯一注意**：`JSON.parse` 出来的对象**不是 class 实例**，调用 `customColors()` 这类方法会报错。做法是 parse 后逐个 `Object.assign(new ThemeSettings(), parsed.theme)` 还原成实例。这一步必须写，否则派生方法全部失效。

### 5.4 四个自绘控件的视觉规格

统一规格（四者共用）：

```
行高：        最小 56vp（MIN_TOUCH_TARGET 之上留白）
左右内边距：  16vp
上下内边距：  12vp
标题：        FontSize.BODY（16vp），Palette.TEXT
描述：        FontSize.CAPTION（12vp），Palette.TEXT_SECONDARY，标题下 2vp
选项文本：    FontSize.BODY_S（14vp），Palette.ACCENT，靠右，ChevronRight 左侧 8vp
ChevronRight：14vp，Palette.TEXT_TERTIARY
分隔线：      0.5vp，Palette.DIVIDER，左起 16vp（与标题左缘对齐，不是整宽）
分组圆角：    16vp（Radius.L 是 16，直接用）
分组内项间距：2vp
分组上下外边距：8vp
分组左右外边距：16vp
分组背景：    Palette.SURFACE
```

**滑杆行**（`SettingRowSlider`）多两条：
- 标题行右侧显示**当前值**（拖动中实时跟随，格式 `format(v) = v % 1 === 0 ? String(v) : v.toString()`）。
- Slider 本体在标题行下方独占一行，`style: SliderStyle.OutSet`，`trackThickness` 用默认值。

**下拉行**（`SettingRowDropdown`）多一条：
- 用 `.bindMenu(this.menuBuilder())`，`menuBuilder` 里 `Menu() { ForEach(entries) { MenuItem({ content: 文案 }).onClick(...) } }`，**选中项在文案前加 `✓ `**（`MenuItem` 无选中态）。

### 5.5 十一个子页的统一骨架

每个子页都是同一个形状，差异只在「有几组、每组几项」：

```typescript
@Component
export struct ThemeConfigPage {
  @StorageLink("settings") settingsJson: string = "";
  private settings: SettingsBundle = new SettingsBundle();
  @State sheetKind: string = "";          // "" 表示无 sheet
  @State dialogKind: string = "";

  aboutToAppear(): void {
    this.settings = parseBundle(this.settingsJson);   // 内部 Object.assign 还原成 class 实例
  }

  private commit(): void {
    AppStorage.setOrCreate("settings", JSON.stringify(this.settings));
  }

  build() {
    Column() {
      // 顶栏：返回 + 标题（标题走 T2 的 HdsNavDestination title，或自己画 Row）
      Scroll() {
        Column() {
          SettingGroup({ title: $r("app.string.theme_setting") }) {
            // 组 1 的 3 项
          }
          SettingGroup({ title: $r("app.string.main_activity") }) {
            // 组 3 的 6 项
          }
          // ...
          Blank().height(Spacing.XXL)
        }
      }.layoutWeight(1).scrollBar(BarState.Off)
    }
  }
}
```

**每项落地时的形状**（以「深色模式」下拉为例）：

```typescript
SettingRowDropdown({
  title: $r("app.string.theme_mode"),
  selectedValue: this.settings.theme.appTheme,
  displayEntries: this.themeModeLabels,     // ["跟随系统","亮色主题","暗色主题"]
  entryValues: ["0", "1", "2"],
  onValueChange: (v: string) => {
    this.settings.theme.appTheme = v;
    this.commit();
  }
})
```

### 5.6 `string.json` 的新增条目（分组列出，共 200+ 条）

**11 个子页标题（12 条，含 hub）**：

```
settings_hub       设置
settings_theme     外观
settings_other     高级
settings_read      阅读界面
settings_read_aloud 朗读设置
settings_cover     封面设置
settings_download  下载与缓存
settings_backup    备份与恢复
settings_ai        AI 设置
settings_translation 翻译设置
settings_privacy   隐私
settings_lab       实验室
```

**分组标题（22 条）**：`group_theme` 主题模式、`group_main_activity` 主界面、`group_book_info` 书籍详情页、`group_eye_protection` 护眼模式、`group_blur` 模糊效果、`group_container` 容器设置、`group_screen` 屏幕显示与亮度、`group_page_control` 翻页控制、`group_other` 其它、`group_webdav` WebDav 设置、`group_http_cache` HTTP缓存、`group_download` 下载、`group_image_cache` 图片缓存、`group_network` 网络、`group_private_credential` 解锁凭据、`group_private_timing` 验证时机、`group_private_permission` 权限与数据、`group_lab_display` 显示、`group_lab_diagnostics` 诊断、`group_translation_provider` 翻译提供商、`group_translation_options` 翻译选项、`group_rule` 规则。

**设置项标题与描述（约 165 条）**：逐条对应 2.4 的十张表，键名直接照抄上游（`theme_mode` / `miuix_monet` / `pure_black` / …），中文取 `values-zh-rCN/strings.xml` 的原值。

**按钮与提示（约 10 条）**：`common_confirm` 确定、`common_cancel` 取消、`common_save` 保存、`common_reset` 恢复默认、`settings_saved` 已保存、`webdav_auth_title` WebDAV 账号、`webdav_account` 账号、`webdav_password` 密码、`webdav_show_password` 显示密码、`copy_address` 复制地址、`open_in_browser` 在浏览器打开。

> **键名规范**：上游用的是 `theme_mode` 这种裸键名，本项目 `string.json` 里要加前缀避免与 T3/T7 的键撞车吗？**不加。** 理由：上游键名本身就是全局唯一的（3,828 条），照抄能让后续对照上游时一眼认出来。若真撞了，在 T8 里改名并记录。

### 5.7 `strarray.json` 的 23 个数组

`resources/base/element/` 下新建 `strarray.json`（ArkUI 的字符串数组资源），把 2.7 表里的 23 个中文字典落进去。若 ArkTS 的 `$r("app.strarray.xxx")` 在本工程 SDK 版本下不可用，退化为 `model/SettingLabels.ets` 里的 `const` 数组（**要在汇报里说明用了哪种**）。

### 5.8 不许动的东西

- `theme/Tokens.ets` 一行不改（现有 84 行的 token 够用；要加新 token 就在汇报里说明为什么不够）。
- T3 的书架页、T7 的首页、其余三个 tab 页一行不改。
- `components/` 下现有 8 个组件一行不改（新增的都放 `components/settings/` 子目录）。
- 已有的 5 个 model 与 5 个 mock 里，只有 `SettingsView.ets` 与 `MockSettings.ets` 可改，其余不动。
---

## 六、验收判据

逐条自查，能贴命令结果的贴命令结果，能截图的截图。

1. **15 个 Settings 类的字段数与上游逐行 diff 一致**。贴出：
   ```bash
   cd /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/domain/model/settings
   for f in ThemeSettings AppShellSettings OtherSettings CoverSettings BackupSettings DownloadCacheSettings LabSettings PrivateAccessSettings TranslationSettings; do
     printf "%-24s" "$f"; sed -n '/^data class '"$f"'(/,/^)/p' $f.kt | grep -cE '^    (val|var) [a-zA-Z]'
   done
   ```
    预期：ThemeSettings 72 / AppShellSettings 30 / OtherSettings 26 / CoverSettings 18 / BackupSettings 11 / DownloadCacheSettings 8 / LabSettings 3 / PrivateAccessSettings 6 / TranslationSettings 5。

2. **默认值逐字一致**。抽 20 个字段（每个类至少 2 个）与上游比对，把两边的值并列写进汇报。

3. **设置 hub 的 11 个入口顺序与文案键与 2.2 表逐行一致**。截图一张。

4. **186 个设置项一个不少**。贴出每个子页的设置项数（外观 46 / 高级 25 / 阅读界面 42 / 封面 18 / 备份 16 / 下载缓存 12 / 隐私 11 / AI 9 / 翻译 4 / 实验室 3 = 186；朗读设置 7 项是**入口**不是设置项，不计入）。

5. **15 条条件显隐全部生效**。逐条造状态截图或贴代码行号。重点验这三条：
   - 外观：`overrideBaseCardCornerRadius = false` 时「圆角」滑杆**不出现**；置 true 后出现。
   - 隐私：`hasLocalPassword = false` 时「进入分组时验证」**灰掉但仍可见**（不是消失）。
   - 封面：日间「显示作者」随「显示书名」开关灰掉/恢复。

6. **滑杆拖动中数值跟随、松手才写值**。录 3 秒屏或截图两帧（拖动中 / 松手后）。

7. **下拉的选中项带勾**。截图。

8. **改动立刻生效且返回不丢**。流程：进「外观」→ 把字体大小从 10 拖到 14 → 返回「设置」→ 再进「外观」→ 值仍是 14。截图两张。

9. **「我的」页三段结构与 2.5 逐项一致**（Web 服务块 + 规则 5 项 + 其它 8 项），且「设置」是组 3 第 2 项。截图。

10. **「我的」页顶栏没有多余按钮**。贴代码说明 `actions` 为空。

11. **12 个目的地全部能进能回**。逐个点进去、点返回，回到上一页（不是回到首页）。

12. **`.ets` 里中文字面量为 0**。贴命令：
    ```bash
    cd /n/HarmonyProjects/Finislegado-HarmonyOS/entry/src/main/ets
    grep -rnP "[\x{4e00}-\x{9fa5}]" --include="*.ets" . | grep -v "^\s*//" | grep -v "//.*[\x{4e00}-\x{9fa5}]"
    ```
    允许的例外只有注释行。**若有中文字面量在字符串里，判据不通过。**

13. **`string.json` 条目数 ≥ 200**。贴 `grep -c "\"name\"" string.json`。

14. **构建成功且新增 WARN 为 0**。贴 `bash scripts/build.sh` 的输出尾部与 WARN 计数。

15. **上机跑通**。截图至少 8 张：设置 hub / 外观（上）/ 外观（下）/ 高级 / 阅读界面 / 隐私 / 我的页 / 一个下拉展开态。

16. **改了什么、为什么改、什么没改、什么没验，四件事写清**。

### 6.1 这些情况不构成通过

- **「设置页能打开」不算通过。** 要 186 项逐项对照。
- **「看着像」不算通过。** 控件类型错了（该 Switch 做成 Clickable）就是没做。
- **「用了 `$r` 就算做了文案」不算通过。** 键名要对得上上游，中文要对得上 `values-zh-rCN`。
- **「构建通过」不算通过。** 构建通过只证明语法对，不证明行为对。
- **「上游也没有」不能当不做的理由。** 唯一的例外是 2.9 挂号表里那 21 项——它们是**任务边界**，不是「上游没有」。
- **「挂号的项我顺手做了」要单独说明。** 不许混在 53 项里一起报。

---

## 七、汇报格式

```
## T8 设置域交付

### 做了什么
- <逐项，对应第四节的编号>

### 为什么这么做
- <关键决策 + 理由。至少覆盖：状态共享选 C 方案、只用一个 HDS 组件、10 个 Settings 用 class、
   子页骨架统一、string.json 不加前缀>

### 什么没做
- <第四节点 54–61 的挂号项，逐条列出，不许合并成一句>

### 什么没验
- <比如「真机未验」「平板未验」「深色模式未逐项验」>

### 数字
- 新增文件 20 个 / 改写 3 个 / 改动 3 个
- 代码行数：<实际>
- string.json：<实际条数>
- 设置项：186 / 186
- 构建：BUILD SUCCESSFUL，WARN <n> 条（新增 0）

### 截图
- <8 张的路径>
```

---

## 八、只有三条真红线

1. **不许加上游没有的东西**。具体点名：不给设置项加图标（上游只有「我的」页的规则组 5 项带 `imageVector`，设置子页里一个图标都没有）/ 不给分组加卡片阴影 / 不给行加点击水波纹以外的动效 / 不加「重置本页」按钮（上游只有外观页有 `theme_config_reset_defaults` 一项）/ 不加设置项搜索框（上游没有）。
2. **不许伪造证据**。没上机就说没上机，没截图就说没截图。判据 15 要求的 8 张截图一张都不能用「类似」的顶替。
3. **上游仓只读不 push**。`N:\HarmonyProjects\legado-with-MD3` 与 `legado-with-md3-harmonyos` 都只读。

**除这三条外没有「不许改」的文件名单。** 要动 5.8 名单外的文件，在汇报里写「需要动 <文件:行号>，因为上游 <行为> 如此」。

---

## 九、已知会撞的坑

| # | 现象 | 原因与对策 |
|---|---|---|
| 1 | `JSON.parse` 出来的对象调派生方法报 `is not a function` | `JSON.parse` 产出的是普通对象不是 class 实例。parse 后必须 `Object.assign(new ThemeSettings(), parsed.theme)` 逐个还原（5.3） |
| 2 | 改了设置项但界面不刷新 | `@StorageLink` 只在**整体替换**字符串时触发。每次改动都要 `AppStorage.setOrCreate("settings", JSON.stringify(...))`，不能只改局部对象 |
| 3 | `bindMenu` 的选中项打勾没生效 | `MenuElement` 没有选中态字段。要在 `value` 文案前拼 `✓ `，或用 `CustomBuilder` 版本自己画 |
| 4 | 下滑关闭 sheet 后，再点同一项弹不出来 | `bindSheet(isShow, ...)` 的 `isShow` 是单向入参。必须配 `shouldDismiss` 或 `onDisappear` 把 `@State` 写回 `false` |
| 5 | `AlertDialog.show` 里放 `TextInput` 拿不到值 | `AlertDialog` 是静态方法，没有组件上下文。需要输入框的对话框自己画 `Stack` 遮罩（3.4） |
| 6 | `Slider` 拖动时数值不跟随 | 要用 `onChange((value: number, mode: SliderChangeMode) => ...)` 里的 `value` 更新一个**独立的 `@State` 显示值**，`onChange` 的 `mode === SliderChangeMode.End` 时才写进 settings |
| 7 | `TimePicker` 回调的 `hour` / `minute` 是 `number` 不是 `string` | 拼 `HH:mm` 要自己补零：`String(h).padStart(2, "0") + ":" + String(m).padStart(2, "0")` |
| 8 | `$r("app.strarray.xxx")` 编译报找不到资源 | 本工程 SDK 版本下 `strarray.json` 可能不支持。退化方案：`model/SettingLabels.ets` 里写 `const` 数组，**并在汇报里说明用了哪种** |
| 9 | 11 个子页都写 `@StorageLink("settings")` 但值不同步 | 所有页面必须用**同一个 key**。key 写错一个字符就变成两个独立存储 |
| 10 | `ForEach` 的 key 用 index 导致开关状态错位 | key 用文案键（`theme_mode` 这种），不用 index |
| 11 | `Toggle` 放在 `Row` 里，点整行没反应 | 整行 `.onClick` 与 `Toggle` 自身的点击会打架。做法：`Toggle` 设 `.hitTestBehavior(HitTestMode.None)`，只让整行接点击 |
| 12 | 分组圆角裁掉了第一个项的背景 | `SettingGroup` 的 `Column` 要 `.clip(true)` + `.borderRadius(Radius.L)`，子项不要各自加圆角 |
| 13 | `arkts-no-untyped-obj-literals` 报错 | 对象字面量必须先声明显式类型的 `const`，再传进去（T1/T2 都撞过） |
| 14 | 构建报 EPERM | 必须 `danger-full-access`（hvigor 对 DevEco 目录建 junction，源与目标都在工作区外） |
| 15 | 上机时发现模拟器被别人占着 | 两把锁互不可见：`bash scripts/emu.sh who` 与 `legado-with-md3-harmonyos/tmp/emulator.lock/owner` 都要查 |
| 16 | `hdc install` 报路径错误 | 不能用正斜杠绝对路径，要先 `cd` 到 HAP 目录用相对名 |

---

## 附：本任务与其它任务的关系

| 任务 | 关系 |
|---|---|
| **T2 页面栈** | T8 依赖它的 `Navigator` 与 `pageMap`。**T2 没做完 T8 无法开始**（12 个目的地无处可挂） |
| T1 悬浮底栏 | 无直接关系。设置子页是栈内目的地，底栏在主壳 |
| T3 书架 | 无直接关系。但 T3 的 `BookshelfSettings` 51 字段与 T8 的 15 个类**不重叠**，别重复实现 |
| T7 首页 | 无直接关系。`AppShellSettings.defaultHomePage` 是首页的默认落地页，字段在 T8 落地、T7 消费 |
| T4 多端 | `AppShellSettings.tabletInterface` / `multiPaneMode` 两个字段的**判据**在 T4 实现，**设置项**在 T8 落地。两边要约定好取值 |
| T5/T6 阅读页 | `ReadSettings` 的字段 T6 也要用。**T8 只落地 42 个屏幕可见字段**，其余归 T6 |
