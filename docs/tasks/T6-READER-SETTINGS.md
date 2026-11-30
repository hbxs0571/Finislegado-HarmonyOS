# T6 · 阅读设置面板：四个主 tab、菜单配置表、162 字段快照

> 实现任务书。前置：T5（正文阅读页，设置面板从阅读页菜单进）。
> 取证时间 2026-11-22 07:10，上游 HEAD 6755e1e。

---

## 零、起点

本项目**没有阅读设置页**。`entry/src/main/ets/pages/` 只有 Index + 五个 tab 页，`theme/Tokens.ets` 84 行没有任何排版/背景/菜单相关的 token。

阅读设置面板是阅读页的子界面，不是顶层 tab。它有两种形态（上游 `asSheet` 布尔）：
- **浮层形态**（`asSheet === true`）：从底部升起，高度由内容驱动，圆角 22，占宽 88%。
- **全屏形态**（`asSheet === false`）：撑满，圆角 0，占宽 100%。

`ReaderSettingsPage.ets:2707`：`return this.selectedSettingsTab === 3 ? '100%' : '88%'`。

---

## 一、上游规模（实测）

| 文件 | 行数 |
| --- | --- |
| `pages/ReaderSettingsPage.ets` | **4,606** |
| `data/ReaderSettingsRepository.ets` | **2,131** |

`ReaderSettingsPage.ets` 内部：`@State` **约 40 个**、`@Builder` **19 个**、内嵌 `@Component` **19 个**（`build()` 出现 19 次，从 `:3992` 到 `:4575`）。

`data/ReaderSettingsRepository.ets`：`ReaderSettingsSnapshot` 有 **162 个字段**（`sed -n '149,600p' | grep -cE "^  [a-zA-Z_]+\\??:"`），5 个 static 方法（`load` / `save` / `decodeCustomIconMap` / `encodeMoreActions` / `decodeMoreActions`）。

---

## 二、四个主 tab 的确切结构

`selectedSettingsTab`（`:373`）取 0/1/2/3，标签是 `['全局', '菜单', '信息', '更多']`（`:889`）。

`:863-884` 的分发逻辑：

```
if (this.selectedSettingsTab < 2) {
  Swiper() {
    this.globalSettingsPage()      // tab 0
    this.menuSettingsContent()     // tab 1
  }
  .index(this.selectedSettingsTab).loop(false).indicator(false)
  .onChange((index: number) => this.selectSettingsTab(index))
  .layoutWeight(this.asSheet ? 0 : 1)
  .height(this.asSheet && this.animatedHeight > 0 ? \`\${this.animatedHeight}vp\` : undefined)
  .width('100%')
} else if (this.selectedSettingsTab === 2) {
  this.informationSettingsContent()
} else {
  this.moreSettingsContent()
}
```

**注意 tab 0 与 1 在同一个 `Swiper` 里**（可以左右滑），tab 2/3 是独立分支。这个结构不是「四个并列 tab」，是「两页 Swiper + 两个单独页」。

底部标签栏只在 `selectedSettingsTab < 2` 时出现（`:884`），用 `ReaderTabRow({ titles: ['全局','菜单','信息','更多'], selectedIndex, onSelect })`。

### 2.1 tab 0「全局」（`globalSettingsPage()` `:903-1065`）

一个 `Scroll` 包 `Column`，从上到下：

1. **字号卡**：`Row` 里左边 `Column`（标题「字号」+ 数值 + `Slider({value: fontSize, min:5, max:50, step:1, style: SliderStyle.OutSet})`），右边 56×56 圆角 12 的排版图标块（`$r('app.media.reader_info_text_fields')`，24×24，`fillColor(rsetTextTertiary)`，`accessibilityText('排版')`）。整卡 `padding(12)`、`backgroundColor(rsetCardBg)`、`borderRadius(cardRadius(12))`（上游 `GlobalThemePage.kt:148` 组卡 cornerRadius=12dp）。
2. **背景行**：「背景」+「长按自定义」+ 护眼图标（`app_visibility`，18×18，激活时 `rsetAccent`，长按 500ms 进护眼面板）+ 日/夜图标。
3. **背景样式横向滚动**：`Scroll(backgroundScroller)` 里 `Row`：`BackgroundShareOption` + `ForEach(backgroundStyles)` 的 `BackgroundOption({label, color, textColor, selected})` + 两个 `BackgroundStyleActionCard`（新增 / 主题列表）。高 56，`scrollable(ScrollDirection.Horizontal)`、`scrollBar(BarState.Off)`。每个 `BackgroundOption` 长按 500ms 进「编辑背景样式」。
4. **翻页动画行**：「翻页动画」+ 当前档标签（`getPageAnimationLabel()`）+ 速度图标。

### 2.2 tab 1「菜单」（`menuSettingsContent()` `:1179-1206`）

`ReaderTabRow({titles: 三档})` + `Swiper`（`.index(selectedMenuSettingsTab)`）+ `ForEach(this.getMenuSettingsEntries(tab), entry => this.menuSettingsEntry(entry))`。

**三个子 tab 的完整条目表**（`getMenuSettingsEntries(tab)` `:3529-3585`，逐字）：

**子 tab 0（顶栏相关）24 条**：

| 标题 | detail | 是否 section |
| --- | --- | --- |
| 工具栏样式 | 跟随系统 / 跟随阅读背景 / 自定义 | |
| 调色板风格 | 跟随系统颜色 / 固定风格 | |
| 菜单颜色来源 | 种子色 / 自定义颜色 | |
| 种子色 | 日间强调色 / 夜间强调色 | |
| 菜单背景颜色 | 日间与夜间背景色 | |
| 菜单容器颜色 | 日间与夜间容器色 | |
| 菜单强调颜色 | 日间与夜间强调色 | |
| **显示亮度调节控件** | | **section** |
| 显示亮度视图 | `getBrightnessViewDetail()` | |
| 亮度条位置 | `getBrightnessPositionDetail()` | |
| **菜单边框** | | **section** |
| 菜单栏边框 | 显示菜单栏边框 | |
| 菜单栏边框宽度 | 1–4 dp | |
| 菜单栏边框颜色 | 日间 / 夜间 | |
| **模糊和颜色** | | **section** |
| 菜单模糊半径 | 0–32 dp | |
| 菜单模糊透明度 | 0–100% | |
| 菜单文字颜色 | 日间 / 夜间 | |
| 菜单模糊颜色 | 日间 / 夜间 | |
| **悬浮图标设置** | | **section** |
| 显示标题栏图标 | 显示/隐藏悬浮操作图标 | |
| 标题栏悬浮图标配置 | 图标内容与显示位置 | |
| 标题栏悬浮图标位置 | 顶栏左侧 / 右侧 / 底栏左侧 / 右侧 | |
| 悬浮图标液态玻璃按钮 | 开 / 关 | |

**子 tab 1（底栏相关）9 条**：

| 标题 | detail | 是否 section |
| --- | --- | --- |
| 底栏按钮配置 | 排序、显示与长按动作 | |
| **底栏布局** | | **section** |
| 底栏圆角 | 设置底栏卡片圆角 | |
| 底栏悬浮 | 悬浮显示与位置 | |
| 底栏模糊 | 开关雾化背景 | |
| 底栏模糊样式 | 纯色 / 渐变 | |
| 底栏模糊透明度 | 调整背景透明程度 | |
| 底栏液态玻璃 | 悬浮底栏背景效果 | |
| 底栏按钮液态玻璃 | 按钮表面效果 | |

**子 tab 2（标题栏）9 条**：

| 标题 | detail |
| --- | --- |
| 标题栏胶囊 | 合并标题与章节信息 |
| 标题栏模式 | 标题与正文信息展示 |
| 标题栏操作按钮 | 按钮配置与排序 |
| 标题栏紧凑 | 开 / 关 |
| 标题栏图标样式 | 纯色 / 色调 / 描边 |
| 顶栏模糊 | 开启 / 关闭 |
| 顶栏模糊样式 | 纯色 / 渐变 |
| 顶栏液态玻璃按钮 | 开 / 关 |
| 合并标题栏按钮 | 开 / 关 |

### 2.3 tab 2「信息」（`informationSettingsContent()` `:1774-1869`）

`ReaderTabRow({titles: ['页眉','页脚'], selectedIndex: infoSubTab, trailingIcon: $r('app.media.app_padding'), onSelect, onTrailing: 打开页边距})`，然后 `Scroll` 里：

- 「内容」小标题（`fontSize(BODY_SMALL)`、`fontColor(themeColorAccent)`）
- `ReaderInfoSettingRow({iconKind: 0, title: '页眉'/'页脚', choices: [getInfoModeLabel()]})` → 打开「显示模式」（不显示 / 章节信息 / 阅读进度 / 自定义内容）
- `ForEach(['左侧','中间','右侧'])` 三行 `ReaderInfoSettingRow`（`iconKind` 1/2/3，`choices: getInfoTipChoices()`，`selectedIndex: READ_INFO_TIP_VALUES.indexOf(getInfoTipValue(...))`）

**`READ_INFO_TIP_VALUES` 是 21 项乱序表**（`:46`）：`[0, 7, 1, 12, 17, 2, 3, 15, 13, 14, 10, 4, 5, 11, 6, 8, 16, 9, 19, 20, 18]`。**这个顺序不能改**——它是「选项索引 ↔ 存储值」的映射表，改了存量设置全错位。

### 2.4 tab 3「更多」（`moreSettingsContent()` `:1870-2085`）

`Scroll` 里按小标题分组：

**屏幕设置**：屏幕方向（`MenuSettingOption`，跟随系统/竖屏/横屏）、屏幕超时（`['0','60','300','600','-1']`）、隐藏状态栏（`MenuSettingSwitch`）、隐藏导航栏、填充刘海区域、扩展到刘海、适配特殊样式、使用自定义中文分行、护眼模式。

**翻页控制**：滑动翻页阈值（`MenuSettingSlider`，0–1000，step 10，「0 = 系统默认值」）、按键翻页、鼠标滚轮翻页等。

---

## 三、`ReaderSettingsSnapshot` 的 162 字段（分组）

`data/ReaderSettingsRepository.ets:149` 起。字段太多，按语义分组列出**必须逐字照抄的**：

**排版（30+）**：`fontSize`(24)、`paragraphSpacing`(6)、`lineSpacing`(10)、`letterSpacing`(0)、`paragraphIndent`('　　')、`textFont`、`titleFont`、`systemTypefaces`、`textItalic`、`textBold`(0)、`textShadow`、`shadowRadius`(16)、`shadowDx`(1)、`shadowDy`(1)、`textShadowColor`('#3E3D3B')、`textShadowColorN`、`underline`、`dottedLine`、`underlineColor`、`underlineColorNight`、`underlineHeight`(1)、`underlinePadding`(10)、`underlineExtend`、`dottedBase`(6)、`dottedRatio`(6)、`textFullJustify`(true)、`textBottomJustify`(true)

**背景（5）**：`paperIndex`(0)、`dayPaperIndex`(0)、`nightPaperIndex`(0)、`backgroundStyles`、`readerNightMode`(true)

**底栏/顶栏动作（4）**：`bottomActions`、`topActions`、`showBottomActionText`(false)、`bottomIconStyle`(0)、`bottomItemsPerRow`(5)、`bottomRowCount`(1)

**进度与翻页（6）**：`progressBehavior`('page')、`readSliderMode`('0')、`pageAnimation`(0)、`pageAnimationEInk`(4)、`animationSpeed`(2)、`pageTouchSlop`(0)

**点击区域（1）**：`clickRegionActions`（默认 `READER_CLICK_REGION_DEFAULTS`）

**屏幕（7）**：`hideStatusBar`(false)、`hideNavigationBar`(false)、`screenOrientation`('0')、`keepLight`('0')、`paddingDisplayCutouts`、`readBodyToLh`、`adaptSpecialStyle`

**按键（5）**：`volumeKeyPage`(true)、`keyPageOnLongPress`(false)、`prevKeys`('')、`nextKeys`('')、`mouseWheelPage`(true)、`noAnimScrollPage`(false)

**页眉页脚（20+）**：`headerMode`、`footerMode`、`showHeaderLine`、`showFooterLine`、`tipHeaderLeft/Middle/Right`、`tipFooterLeft/Middle/Right`、`customTipHeaderLeft/Middle/Right`、`customTipFooterLeft/Middle/Right`、`headerFont`、`footerFont`、`headerFontSize`、`footerFontSize`、`applyHeaderStyle`、`tipHeaderColor`、`tipHeaderColorNight`、`tipFooterColor`、`tipFooterColorNight`、`tipDividerColor`

**其他**：`lastMarkingStyle`('')、`tocUseReplace`(false)、`tocShowWordCount`(true)、`clickImageBehavior`('2')、`showQuickActions`(false)、`autoReadSpeed`(10)、`paddingSettings`、`shareLayout`(false)

**注意 `save()` 有一个串行队列**（`:803`）：`private static saveQueue: Promise<void> = Promise.resolve()`——所有写盘串行排队，不能并发。照抄。

---

## 四、待办账本

| # | 事项 | 上游位置 | 状态 |
| --- | --- | --- | --- |
| 1 | `ReaderSettingsSnapshot` 162 字段 + 默认值 | `data/ReaderSettingsRepository.ets:149-600` | 未做，挂号 |
| 2 | `ReaderSettingsRepository.load/save`（含 saveQueue 串行） | `:805` / `:1598` | 未做，挂号 |
| 3 | `ReaderInfoSettings` / `ReaderPaddingSettings` / `updateReaderInfoSettings` / `copy*` | `:4-148` | 未做，挂号 |
| 4 | `ReaderBackgroundStyle` + `READER_BACKGROUND_STYLES`（5 份预设）+ `READER_STYLE_PRESET_COUNT` | `:742-800` | 未做，挂号 |
| 5 | `READER_ACTION_OPTIONS`（28 项）+ `isReaderActionApplicable` + `getReaderActionScopeLabel` + `isReaderActionMigrated` | `:648-741` | 未做，挂号 |
| 6 | `READER_CLICK_REGION_ACTIONS`（15 项）+ `READER_CLICK_REGION_DEFAULTS`（9 项） | `:640-646` | 未做，挂号 |
| 7 | 主 tab 骨架（`selectedSettingsTab` + Swiper(0/1) + 2/3 独立分支 + 底部 `ReaderTabRow`） | `:863-900` | 未做，挂号 |
| 8 | 浮层/全屏双形态（`asSheet`，宽 88%/100%，圆角 22/0，`animatedHeight` 弹簧过渡 220ms Friction） | `:2707`、`:1055-1065` | 未做，挂号 |
| 9 | tab 0 全局页（字号卡 + 背景行 + 背景样式横滚 + 翻页动画行） | `:903-1065` | 未做，挂号 |
| 10 | tab 1 菜单页（三子 tab + `getMenuSettingsEntries` 42 条表） | `:1179-1206`、`:3529-3585` | 未做，挂号 |
| 11 | tab 2 信息页（页眉/页脚 + 6 槽 + `READ_INFO_TIP_VALUES` 21 项乱序表） | `:1774-1869`、`:46` | 未做，挂号 |
| 12 | tab 3 更多页（屏幕/翻页控制/按键/无障碍等分组） | `:1870-2085` | 未做，挂号 |
| 13 | `TypographySettingsPage`（正文/标题/页眉/页脚四子页） | `:1067-1144`、`:45` | 未做，挂号 |
| 14 | `detailSheet`（详情选择浮层，含字号/颜色/权重/主题网格） | `:2711-3680` | 未做，挂号 |
| 15 | `bottomActionConfigurationSheet` / `topActionConfigurationSheet`（拖拽排序 + 长按动作） | `:3681-3886` / `:3887-3990` | 未做，挂号 |
| 16 | `ThemeGridCard` / `ThemeManageAction`（主题网格 + 管理模式多选） | `:2215-2280` | 未做，挂号 |
| 17 | 拖拽换位（`topDragIndex/topDragOffset` / `bottomDrag*` / `textMenuDrag*`，行高 68） | `:406-414`、`:44` `BOTTOM_ACTION_ROW_HEIGHT` | 未做，挂号 |
| 18 | `ReaderHighlightRuleSheet`（划线规则） | `pages/ReaderHighlightRuleSheet.ets` | 未做，挂号 |
| 19 | 字体选择（`ReaderFontRepository` + `picker` 导入字体） | `data/ReaderFontRepository.ets` | 未做，挂号 |
| 20 | 19 个内嵌 `@Component`（`ReaderTabRow` / `ReaderInfoSettingRow` / `MenuSettingOption` / `MenuSettingSwitch` / `MenuSettingSlider` / `BackgroundOption` / `BackgroundStyleActionCard` / `BackgroundShareOption` 等） | `:3992-4575` | 未做，挂号 |

---

## 五、实现规格

### 5.1 数据先行

**先写 `data/ReaderSettingsRepository.ets`，162 字段一个不少，默认值逐字照抄。** 理由：面板上每一个控件都绑一个字段，字段缺一个，控件就得造假值；默认值错一个，用户第一次打开就看到错的。

验收时会用 `diff` 对照上游 `:149-600`，**不许「差不多的默认值」**。

### 5.2 HDS 在这里能用什么

这是本项目**最适合用 HDS 的页面**之一，因为它是「一堆设置行」。

**`HdsListItem` + `HdsListItemCardOptions`**（`@hms.hds.hdsBaseComponent.d.ets:4819`）就是为这种场景设计的：

```
HdsListItemCardOptions {
  prefixItem?: PrefixItem      // PrefixIcon / PrefixImage / PrefixBadge
  textItem?: TextItem          // 主标题 + 副标题
  suffixItem?: SuffixItem      // SuffixText / SuffixArrow / SuffixSwitch / SuffixSelect / SuffixCheckbox ...
  onClick?: () => void
  cardHeight?: Length
  cardBackgroundColor?: ResourceColor
  cardBorderRadius?: Length
  cardPrefixMargin?: Length
}
```

**42 条菜单设置项**（`getMenuSettingsEntries` 的三张表）几乎可以一对一映射：

| 上游控件 | HDS 对应 |
| --- | --- |
| `MenuSettingOption({title, detail})`（点开浮层选） | `HdsListItemCardOptions` + `SuffixText(detail)` + `SuffixArrow()` |
| `MenuSettingSwitch({title, detail, checked})` | `HdsListItemCardOptions` + `SuffixSwitch()` |
| `MenuSettingSlider` | `HdsListItemCardOptions` + `SuffixCustomBuilder()` 里放 `Slider` |
| `ReaderInfoSettingRow({iconKind, title, choices})` | `PrefixIcon` + `SuffixSelect()` |
| section 分组标题（`entry.section === true`） | `HdsListItemCardOptions` 不带 suffix，或直接 `Text` 小标题（上游本来就是纯文本分组头） |

**`HdsActionBar`**（752 行）可用于配置面板底部的「取消 / 保存」按钮组：`ActionBarButton` 有 `baseIcon`/`altIcon`/`iconFillColor`/`accessibilityText`，`ActionBarStyle` 有 `backgroundBlurStyle`。

**`HdsSnackBar`** 可用于保存成功/失败的提示。

### 5.3 不要做的

- **不要给设置面板加 `HdsTabs` 悬浮底栏**。这里的「四个 tab」是 `Swiper` + `ReaderTabRow`，不是顶层导航。
- **不要把 `READ_INFO_TIP_VALUES` 的乱序表「整理」成顺序表**。它是存量设置的存储值映射，动了就错位。
- **不要把 `save()` 的串行队列去掉**改成并发写。上游 `:803` 的 `saveQueue` 是有原因的（多个 slider 拖动时每帧都触发保存）。

### 5.4 浮层高度的弹簧过渡

`:1055-1065`：

```
private animatePanelTo(target: number): void {
  animateTo({ duration: 220, curve: Curve.Friction }, () => {
    this.animatedHeight = target;
  });
}
```

`recordPageHeight(tab, area)`（`:1031-1045`）在每页 `onAreaChange` 时记录实测高度，切页时把 `animatedHeight` 补间到目标值。注释原文：「对齐上游 `PagerHeight.kt:30` 的弹簧过渡（`ReadStyleSheet.kt:86` 把该高度作用到 `HorizontalPager` 自身，不是整个面板外壳）」。

**这个「先测高、再补间」的做法要照抄**——直接写死高度会让不同页之间的切换跳一下。

---

## 六、验收判据

| # | 判据 | 怎么验 | 通过标准 |
| --- | --- | --- | --- |
| 1 | 编译通过 | `bash scripts/build.sh debug` | `BUILD SUCCESSFUL` |
| 2 | 162 字段一个不少 | 与上游 `:149-600` 逐行 diff | 字段名与默认值全一致 |
| 3 | 四个主 tab 能切 | 逐个点 | 全局/菜单/信息/更多 各自内容正确 |
| 4 | tab 0/1 能左右滑 | 在 tab 0 上左滑 | 切到 tab 1（Swiper 生效） |
| 5 | 42 条菜单项齐全 | 数三张表 | 24 + 9 + 9 = 42 |
| 6 | `READ_INFO_TIP_VALUES` 未改 | `grep -n "READ_INFO_TIP_VALUES"` | 21 项乱序表逐字一致 |
| 7 | 浮层高度弹簧过渡 | 在浮层形态下切页 | 高度平滑变化，不跳 |
| 8 | `save()` 串行 | 连续拖 slider | 不报并发写错误 |
| 9 | 拖 slider 后重启 App | 杀掉重开 | 值还在（真的落盘了） |
| 10 | 待办账本逐项更新 | 改任务书第四节 | 每项「已做，见 <文件:行号>」 |

**判据 2、6 是「数据地基」**，判据 9 是「真的存下来了」——只改 `@State` 不写盘的实现，重启就全丢。

---

## 七、汇报格式

同 T1。另外必须回答：

- 42 条菜单项里，哪些用了 `HdsListItem`，哪些没用，为什么。
- 162 字段里，哪些是「有 UI 但没落盘」、哪些是「有落盘但没 UI」、哪些是「两边都没有」——逐类给数量。
- 浮层形态在模拟器上的实际高度是多少（`animatedHeight` 实测值）。

---

## 八、三条真红线

1. 不许加上游没有的装饰、图标、过渡、色位、语义。
2. 不许伪造证据。
3. 上游阅读器工程只读。

---

## 九、已知会撞的坑

| 现象 | 对策 |
| --- | --- |
| 19 个内嵌 `@Component` 全塞进一个文件，文件到 4,606 行 | 上游就是这么干的；如果拆分，要在汇报里说明拆分口径，不许「顺手重构」 |
| `Swiper` 的 `height` 传 `undefined` 在 ArkTS 严格模式可能报类型错 | 上游写 `: undefined`，照抄；报错就用条件属性 |
| `READ_INFO_TIP_VALUES` 看似乱序 | 是存储值映射，不许整理 |
| 多 slider 同时拖动触发并发保存 | `saveQueue` 串行 |
| `HdsListItem` 的 `isSelected` 在 `selectable: false` 时不能设 true | 上游原文：「When configuring selectable as false in ListItemModifier, do not set this item to true.」 |
| 面板在浮层形态下高度写死会跳 | 先测高再 `animateTo` 补间 |

---

> 任务书版本：v1，2026-11-22 07:10。
