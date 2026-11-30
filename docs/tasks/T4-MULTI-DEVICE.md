# T4 · 多端适配：断点、导航形态、四组布局参数

> 实现任务书。前置：T1（HDS 悬浮底栏）、T2（Navigation 栈）、T3（书架页对齐上游）。
> 取证时间 2026-11-22 06:45。

---

## 零、起点

本项目 `entry/src/main/module.json5:8`：`"deviceTypes": ["phone", "tablet"]`，注释写「多端是本项目目标之一，但 deviceTypes 要等适配策略定了再扩，先与阅读器工程一致」。

`build-profile.json5`：`compatibleSdkVersion: "6.0.0(20)"`、`targetSdkVersion: "6.0.0(20)"`、`runtimeOS: "HarmonyOS"`。

全仓 `mediaquery` / `breakpoint` / `GridRow` **零命中**。唯一与尺寸有关的是 `BookshelfPage.ets:120` 的 `onAreaChange`。

**上游阅读器工程的适配现状同样是零**：`breakpoint` / `mediaquery` 零命中，`deviceTypes` 只有 `["phone","tablet"]`，但有 `TABLET_INTERFACE_VALUES = ['auto','always','landscape','off']` 这个设置项——**设置有了，适配没实现**。

---

## 一、上游其实已经定义好了适配规则（只是没接上）

`legado-with-md3-harmonyos/entry/src/main/ets/data/MainNavigationSettings.ets:71`：

```
export function shouldUseNavigationRail(tabletInterface, widthVp, heightVp): boolean {
  if (!(widthVp >= 456 && heightVp >= 480)) return false;
  // always -> true; landscape -> width > height; off -> false; auto -> width >= 600
}
```

注释写明对齐上游 `ui/main/AppAdaptiveNavigation.kt:33-53`。

`pages/Index.ets:3365` 的 `shouldUseRail()` 调它；`:10390` `if (this.shouldUseRail()) { this.NavigationRail() }`；`:12862` 底栏条件是 `if (!this.shouldUseRail() && this.themeShowBottomView && ...)`——**rail 与底栏互斥**。

`NavigationRail()`（`:3318-3362`）是手画的 88vp 宽 `Column`，每项 `height(56)` + `borderRadius(28)` + 选中态 `backgroundColor(themeColorSurfaceElevated)`。

**关键：这套判据（456/480/600 三个阈值 + 四档 tabletInterface）是上游的口径，本项目应当照抄这套数字，而不是自己发明断点。**

---

## 二、ArkUI 提供的适配能力（有 SDK 证据）

### 2.1 断点：`GridRow` + `BreakPoints`

`component/grid_row.d.ts:314`：

```
declare interface BreakPoints {
  value?: Array<string>;                              // @default ["320vp", "600vp", "840vp"]
  reference?: BreakpointsReference;                   // @default BreakpointsReference.WindowSize
}
```

`BreakpointsReference`（`:230`）：`WindowSize` / `ComponentSize`。

`GridRowOptions`（`:355`）的 `columns`：**API 20 起默认 `{ xs: 2, sm: 4, md: 8, lg: 12, xl: 12, xxl: 12 }`**；API 20 之前默认 12。

`GridCol` 的 `span` / `offset`（`component/grid_col.d.ts:139/153`）可接受 `GridColColumnOption`：`{ xs, sm, md, lg, xl, xxl }`（`:49-97`）。

**注意 `grid_row.d.ts:99-111` 的原文**：「In versions earlier than API version 20: When **GridRow** column spans are configured only at specific breakpoints, unconfigured breakpoints inherit values from the next smaller configured breakpoint. If no smaller breakpoint exists, the default column count (12) is used... **Recommendation: Explicitly configure GridRow column spans for all required breakpoints to prevent unexpected behavior.**」

### 2.2 媒体查询：`mediaquery`

`api/@ohos.mediaquery.d.ts`：`function matchMediaSync(condition: string): MediaQueryListener`（`:146`），`interface MediaQueryListener extends MediaQueryResult`（`:87`）。

**已标注 deprecated**：`@useinstead ohos.arkui.UIContext.MediaQuery#matchMediaSync`（`:144`）。**新代码应该用 `uiContext.getMediaQuery().matchMediaSync(condition)`**，`api/@ohos.arkui.UIContext.d.ts:122` 有 `matchMediaSync(condition: string): mediaQuery.MediaQueryListener`。

### 2.3 Navigation 自带的 Split 模式

`component/navigation.d.ts`：
- `NavigationMode.Stack`（`:131`）/ `Split`（`:159`）/ `Auto`（`:176`）/ `AUTO_WITH_ASPECT_RATIO`（@since 24）。
- **`Auto` 的判据（`:161-164` 原文）**：「In API version 10 and later versions: If the window width is greater than or equal to **600 vp**, the Split mode is used; otherwise, the Stack mode is used. **600 vp = minNavBarWidth (240 vp) + minContentWidth (360 vp)**.」
- `navBarWidthRange(value: [Dimension, Dimension])`（`:2204`）设最小/最大宽；`minContentWidth` 默认 360（`:2212`）。
- `NavBarPosition.Start` / `End`（`:203/212`）。

**`NavigationMode.Auto` 的 600vp 与上游 `shouldUseNavigationRail` 的 600vp 阈值完全一致。** 这不是巧合——两边都是从 Material 3 的 compact/medium/expanded 断点来的。

### 2.4 HDS 的 `HdsSideBar`（`@hms.hds.HdsSideBar.d.ets`，`@ComponentV2`）

```
@Param contentAreaMask?: boolean      // @default true
@Param isShowSideBar?: boolean        // @default true
@Event $isShowSideBar?: Callback<boolean>
@Param minSideBarWidth?: Length
@Param maxSideBarWidth?: Length
@Param minContentWidth?: Length
@Param sideBarColor?: ResourceColor
@Param contentColor?: ResourceColor
@Param sideBarWidth?: Length
@Param autoHide?: boolean
@Param isSideBarBlur?: boolean
@Param sideBarPosition?: SideBarPosition
@Param onChange?: Callback<boolean>
@BuilderParam sideBarPanelBuilder: CustomBuilder   // :169 必填
@BuilderParam contentPanelBuilder: CustomBuilder   // :180 必填
@Param sideBarContainerType?: SideBarContainerType
@Param swipeEnabled?: boolean         // @default false, @since 6.1.0(23)
@Param scaleContentEnabled?: boolean  // @default true, @since 6.1.0(23)
```

**注意是 `@ComponentV2` + `@Param` / `@Event` / `@BuilderParam`，不是 `@Component` + `@Prop` / `@Link`。** 混用 V1/V2 状态管理会报错。

---

## 三、待办账本

| # | 事项 | 上游位置 | 状态 |
| --- | --- | --- | --- |
| 1 | `deviceTypes` 扩到 `["phone","tablet","2in1"]` | 本项目 `module.json5:8` | 未做，挂号 |
| 2 | `shouldUseNavigationRail()` 判据（456/480/600 + 四档） | `data/MainNavigationSettings.ets:71` | 未做，挂号 |
| 3 | `TABLET_INTERFACE_VALUES` 设置项 + 界面 | `:51-62` | 未做，挂号 |
| 4 | 侧栏（rail）实现 | `pages/Index.ets:3318-3362` | 未做，挂号 |
| 5 | rail 与底栏互斥 | `:12862` | 未做，挂号 |
| 6 | 窗口尺寸监听（`navigatorWidthVp/HeightVp`） | `:778-779`、`:12914-12915` | 未做，挂号 |
| 7 | 横竖屏两套书架布局（4 组 × 3 项） | `model/BookshelfLayout.ets:16-21`、`:62-75` | 未做，挂号 |
| 8 | 断点驱动布局（`GridRow` / `mediaquery`） | 上游**零命中**，是新增能力 | 未做，挂号 |
| 9 | 折叠屏适配 | 上游零命中 | 未做，挂号 |
| 10 | 分屏 / 自由窗口下的宽度变化 | 上游零命中 | 未做，挂号 |

---

## 四、实现规格

### 4.1 判据照抄，不要自己发明

新建 `entry/src/main/ets/data/MainNavigationSettings.ets`，**逐字照抄**上游同名文件里的：

```
MAIN_NAVIGATION_ROUTES = ['home','bookshelf','explore','rss','my']
MAIN_NAVIGATION_ORDER_DEFAULT = 'home,bookshelf,explore,rss,my'
DEFAULT_HOME_PAGE_DEFAULT = 'bookshelf'
LABEL_VISIBILITY_VALUES = ['auto','selected','labeled','unlabeled']
TABLET_INTERFACE_VALUES = ['auto','always','landscape','off']
shouldUseNavigationRail(tabletInterface, widthVp, heightVp): boolean
orderedMainNavigation(order) / joinMainNavigation(routes) / moveNavigationUp/Down
```

**这三个阈值（456 / 480 / 600）是上游从 `AppAdaptiveNavigation.kt:33-53` 抄来的，不许改。** 如果要改，必须在汇报里写明「偏离上游，理由是 X」，并且能说清为什么上游的值在本机不成立。

### 4.2 窗口尺寸从哪来

**不要用 `display.getDefaultDisplaySync()` 的屏幕尺寸**——分屏、折叠屏、自由窗口下屏幕尺寸不等于可用宽度。

上游用的是 `onAreaChange` 回填（`:12914-12915`）：

```
.onAreaChange((oldValue, newValue) => {
  this.navigatorWidthVp = Number(newValue.width);
  this.navigatorHeightVp = Number(newValue.height);
})
```

本项目照这个来。**这也是本项目 `BookshelfPage.ets:120` 已经在用的手法**，只是现在只用来算卡片宽。

### 4.3 侧栏用 HDS 还是自己画

两个选项，**必须选一个并在汇报里说明理由**：

**选项 A：`HdsSideBar`**（HDS 官方侧栏）
- 优点：`isSideBarBlur` 自带模糊、`swipeEnabled` 自带滑动手势、`autoHide` 自带自适应隐藏。
- 代价：`@ComponentV2`，与现有 `@Component` 页面混用要小心；`@BuilderParam` 两个都是必填。

**选项 B：照上游手画 `Column`**（`:3318-3362`）
- 优点：与上游逐行对应，好验收。
- 代价：模糊/手势/自适应都要自己写。

**建议选项 A**，理由是「本项目要做鸿蒙化，不是照抄 Material 3」——这正是本项目存在的理由。但**必须在汇报里明说这是偏离上游的实现方式**，不能说成「照上游做的」。

### 4.4 断点用法

```
GridRow({
  columns: { xs: 4, sm: 4, md: 8, lg: 12, xl: 12, xxl: 12 },
  breakpoints: { value: ['320vp', '600vp', '840vp'], reference: BreakpointsReference.WindowSize },
  gutter: { x: 8, y: 8 }
}) {
  ForEach(books, (book) => {
    GridCol({ span: { xs: 1, sm: 1, md: 2, lg: 3, xl: 3, xxl: 3 } }) { BookCard({...}) }
  })
}
```

**注意 `grid_row.d.ts:99-111` 的告诫：每个断点都要显式配，不要依赖「继承下一个更小的」。**

### 4.5 书架四组布局参数

上游 `model/BookshelfLayout.ets` 有 4 组 × 3 项：

| 组 | 布局模式 | 网格列数 | 列表行数 |
| --- | --- | --- | --- |
| 竖屏 | `bookshelfLayoutModePortrait`(1) | `bookshelfLayoutGridPortrait`(3) | `bookshelfLayoutListPortrait`(1) |
| 横屏 | `bookshelfLayoutModeLandscape`(1) | `bookshelfLayoutGridLandscape`(7) | `bookshelfLayoutListLandscape`(1) |
| 文件夹竖屏 | `bookshelfFolderLayoutModePortrait`(1) | `bookshelfFolderLayoutGridPortrait`(3) | `bookshelfFolderLayoutListPortrait`(1) |
| 文件夹横屏 | `bookshelfFolderLayoutModeLandscape`(1) | `bookshelfFolderLayoutGridLandscape`(7) | `bookshelfFolderLayoutListLandscape`(1) |

（括号内是上游默认值，取自 `DEFAULT_BOOKSHELF_LAYOUT` `:181-231`。）

**注意横屏网格默认 7 列、竖屏 3 列。** 本项目现在写死 3 列（`BookshelfPage.ets:gridColumns()`），必须改成读布局。

「横竖屏」的判定：上游用 `resolveWindowOrientation()`（`pages/BookshelfPage.ets:361`）。本项目用 `navigatorWidthVp > navigatorHeightVp` 即可。

---

## 五、验收判据

| # | 判据 | 怎么验 | 通过标准 |
| --- | --- | --- | --- |
| 1 | 编译通过 | `bash scripts/build.sh debug` | `BUILD SUCCESSFUL` |
| 2 | 判据三阈值未改 | `grep -n "456\|480\|600" data/MainNavigationSettings.ets` | 与上游一致 |
| 3 | 手机竖屏出底栏 | 模拟器默认 | 底栏在，rail 不在 |
| 4 | 平板/横屏出侧栏 | 改窗口尺寸或 `tabletInterface='always'` | rail 在，底栏不在 |
| 5 | rail 与底栏互斥 | 上面两条 | 任何时刻只有一种 |
| 6 | 书架横屏 7 列 | 横屏截图 | 网格是 7 列不是 3 列 |
| 7 | 断点生效 | 拖动窗口宽度跨 600vp | 布局按断点切换 |
| 8 | 四组布局参数各读各的 | 改 `bookshelfLayoutGridLandscape` | 横屏网格列数跟着变，竖屏不变 |

**判据 4 在模拟器上可能验不了**（模拟器是固定 1280x2832，密度 3.5，即 365x809vp）。这时要：
- 用 `tabletInterface='always'` 强制走 rail 分支来验；
- 并在汇报里**明说「真平板/折叠屏未验」**。

---

## 六、汇报格式

同 T1。另外必须回答：

- 侧栏选了 A 还是 B，理由是什么，这是不是偏离上游。
- 判据 4、5、7 在模拟器上验到了什么、没验到什么。

---

## 七、三条真红线

1. 不许加上游没有的装饰、图标、过渡、色位、语义。
2. 不许伪造证据（模拟器验不了就写验不了，不许用「应该能」）。
3. 上游阅读器工程只读。

---

## 八、已知会撞的坑

| 现象 | 对策 |
| --- | --- |
| `HdsSideBar` 是 `@ComponentV2`，用 `@State` 传参会报状态管理版本混用错误 | 要么整页 V2，要么用 `@ObservedV2`/`@Local` 那一套；不确定就先用选项 B |
| `GridRow` 断点不配全会继承小断点 | 每个断点显式配 |
| `matchMediaSync` 从 `@ohos.mediaquery` 导入是 deprecated | 用 `uiContext.getMediaQuery().matchMediaSync()` |
| `NavigationMode.Auto` 的 600vp 与 rail 判据的 600vp 是两套独立逻辑 | 不要假设它们会自动一致，rail 是「换导航形态」，Auto 是「导航内部分栏」 |
| 改 `deviceTypes` 后要重新签名/装包 | 增量安装可能不生效，先 `hdc uninstall` |

---

> 任务书版本：v1，2026-11-22 06:45。
