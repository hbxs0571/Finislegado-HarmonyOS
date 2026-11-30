# T9 · 五个 tab 的 HDS 系统级界面（基准：MD3 信息架构 + HDS SDK 能力）

> 这是一份**实现任务书**，直接整份粘贴给实现方即可，不需要额外解释。
> 取证时间 2026-11-22 13:40（Asia/Shanghai）。
> 证据来源：`docs/research/HDS-CAPABILITY.md`（HDS SDK 与上机实测）、`docs/research/IA-MD3.md`（信息架构）、`legado-with-MD3`（IA 与行为基准）、`wip3l/qingye-reader`（HDS 工程写法参考，GPL-3.0，**只学思路不抄代码**）。

---

## 零、起点：工程现在长什么样

工作目录 `N:\HarmonyProjects\Finislegado-HarmonyOS`（本项目，**不是** N:\HarmonyProjects\legado-with-md3-harmonyos，也**不是** `N:\HarmonyProjects\legado-with-MD3`）。

### 0.1 主壳现状（`entry/src/main/ets/pages/Index.ets`，**98 行 / 2,718 字节**，2026-11-22 13:57 实测：`wc -c -l` 得 `98 2718`）

全文结构（2026-11-22 13:15 实测）：

```
@Entry @Component struct Index
  @State currentIndex: number = 1              // 默认书架
  private readonly TABS: TabItem[] = [首页0, 书架1, 发现2, 订阅3, 我的4]
  build():
    Column()
      Tabs({ barPosition: BarPosition.End, index: this.currentIndex })
        五个 TabContent -> HomePage / BookshelfPage / DiscoverPage / RssPage / MyPage
        .tabBar(this.barItem(0..4))
      .barHeight(MIN_TOUCH_TARGET + 16)         // 56
      .barBackgroundColor(Palette.SURFACE)      // 不透明实色
      .scrollable(false)
      .animationDuration(0)
      .onChange((i: number) => { this.currentIndex = i; })
    .backgroundColor(Palette.BACKGROUND)

  @Builder barItem(index: number): 只有 Text(title)，无图标
interface TabItem { title: string; index: number }
```

`@Builder barItem(index)` 的文件内注释原文（**这条注释决定了本任务的一半**）：

> 只用文字不用图标：现阶段没有图标资源，且文字比临时凑的图标更诚实——等设计基线定下来再补图标，不先放占位方块。

并已带 `.accessibilityText(...)` / `.accessibilitySelected(...)`。

### 0.2 五个页面的现状：**标题区都是页面自己画的**（这一点是对的，不要改）

`pages/BookshelfPage.ets:69-81`：

```
// 标题区
Row() {
  Text('书架')
    .fontSize(FontSize.TITLE_L).fontWeight(FontWeight.Bold).fontColor(Palette.TEXT)
  Blank()
  Text(${this.visibleBooks().length} 本$)
    .fontSize(FontSize.BODY_S).fontColor(Palette.TEXT_TERTIARY)
}
.width('100%')
.padding({ left: Spacing.PAGE, right: Spacing.PAGE, top: Spacing.L, bottom: Spacing.M })
```

五个页面全部是这个形态：页面内一个标题 `Row()`，没有系统顶栏。这与 MD3 的「`The row owns side cutouts, child pages own top bars, and this scaffold owns the bottom.`」（`MainScreen.kt:472-520`）一致。**本任务不许引入统一顶栏。**

### 0.3 设计令牌现状（`theme/Tokens.ets`，**84 行 / 2,960 字节**，2026-11-22 13:57 实测）

已导出 `Spacing`（XS4 / S8 / M12 / L16 / XL24 / XXL32 / PAGE16 / TAB_BAR56）、`Radius`（S8 / M12 / L16 / XL24 / FULL999）、`FontSize`（CAPTION12 / BODY_S14 / BODY16 / TITLE_S18 / TITLE22 / TITLE_L28）、`Palette`（**全部用 `$r('sys.color.*')`**：background_primary / background_secondary / font_primary / font_secondary / font_tertiary / brand / comp_divider）、`Motion`（INSTANT100 / LOCAL200 / SHORT250 / FULL350）、`MIN_TOUCH_TARGET = 40`。

文件头写明了四级来源标注（H1/H2 官方、H3 样例观察、H4 House Style）。**新增 token 必须沿用这套标注，不许把 House Style 写成官方。**

`Palette` 全用 `sys.color.*` 有一个重要后果：**深浅色切换由系统自动跟随，主壳不需要自己重建。**（见第五节 5.6 的判断）

### 0.4 构建基线

- `build-profile.json5`：`compatibleSdkVersion = "6.0.0(20)"`、`targetSdkVersion = "6.0.0(20)"`、`runtimeOS = HarmonyOS`
- `entry/src/main/module.json5`：`deviceTypes = ["phone", "tablet"]`（941 行，含大量权限声明）
- 构建脚本 `scripts/build.sh`（debug / release），**必须带 `sandbox_permissions: "danger-full-access"`**（原因见 `docs/BUILD.md`：hvigorw 要在工作区外建 junction，workspace-write 必被拒，**不要重试绕法**）
- 已实测：`@since 6.1.0(23)` 的 HDS API 在 `compatibleSdkVersion 6.0.0(20)` 下**编译放行，只出 WARN 不报 ERROR**（`docs/research/HDS-CAPABILITY.md` 第六节），**不要抬基线**

### 0.5 模拟器

- 设备 `127.0.0.1:5555`，**API 26**，1280x2832，密度 3.5，深色模式
- **上机前必须排队**：`bash scripts/emu.sh claim --for "要做什么" --session <你的会话名>`，做完 `bash scripts/emu.sh release --session <同名>`
- 本项目与隔壁阅读器工程**各有一把锁，互不可见**，排队时两边都要查
- 详见 `docs/EMULATOR.md`

### 0.6 本任务与 T1 / T2 的关系（先读这段，避免重复劳动或冲突）

**与 T1 的关系：本任务书取代 T1。**

`docs/tasks/T1-HDS-FLOATING-BAR.md`（475 行，2026-11-22 06:20）写的是「把底栏换成 HDS 沉浸材质悬浮胶囊」，是**底栏这一层**的任务书，起点是当时 98 行的主壳。它仍然正确、可用，但只是本任务的一个子集。

- **冲突时以本任务书为准**（T1 写于本项目主壳 98~108 行版本之前，部分行号与现状已漂移）
- **T1 仍可查**：它的第三节（HDS API 逐字签名、2×2 上机对照实验、三个编译坑）是本任务书第三节的部分来源，两处不矛盾
- T1 的「待办账本」已并入本任务书第四节，**不重复销账**

**与 T2 的关系：本任务不依赖 T2，但必须为 T2 留挂载点。**

`docs/tasks/T2-NAVIGATION-STACK.md`（已完成 v2）定的是「主壳 = `HdsNavigation(this.pathStack)` + `.hideNavBar(true)` + `.mode(NavigationMode.Stack)` + `.navDestination(this.pageMap)`」。

本任务**先把 `HdsTabs` 挂在 `@Entry struct Index` 的根上**（与现状 `Tabs` 同一位置），不引入 `HdsNavigation`。这样：

1. 本任务可以独立完成、独立验证，不被 73 个路由的落地进度阻塞
2. 体量只有「一个容器 + 五个已存在页面」，是 AGENTS.md 要求的可独立验证垂直切片
3. T2 落地时，**整棵 `HdsTabs` 子树的挂载点从 `@Entry` 挪进 `NavDestination("home")` 的 builder 内**，子树代码一行不动

**由此产生一条必须上机验证的未知项**：`HdsTabs` 在 `NavDestination` 内部时，悬浮胶囊与 IMMERSIVE 材质是否仍然生效。本机已在「`@Entry` 根上」实测通过（v6 探针），**在 NavDestination 内未验证**。这条写进第六节判据 24，并列入第七节汇报的「什么没验」。

---

## 一、目标（一句话）

把 `Index.ets` 的五 tab 底栏从「不透明实色 + 纯文字」换成「**HDS 悬浮胶囊栏 + 图标 + 状态色**」，并在设备不支持 HDS 页签时**整棵子树降级**为平铺 `Tabs` + 纯模糊，任何一档都不能是不透明死板条。

### 必须成立的三条可观察结果

1. **深色屏上底栏是一个浮起的胶囊**，左右留边、底部离屏幕边缘有距离、拖动下方彩色内容能透过材质看见颜色变化（不是固定灰块）。
2. **五个 tab 都有图标**，选中/未选中两种颜色；标签文字 11vp 在图标下方。
3. **能力不支持时自动降级**：模拟器把 API 降到 < 23（或强制走降级分支）时，界面换成平铺 `Tabs`，**用户看到的五个 tab、顺序、默认落地页完全不变**，只是形态从胶囊变平铺。

---

## 二、上游口径（三条线各供什么，**不许混用**）

User said (m03864)：「MD3只是用来参考信息架构的」。本任务严格按三条线分工：

| 线 | 供什么 | 不许用来 |
| --- | --- | --- |
| **`legado-with-MD3`**（Android 原版） | 五个 tab 是什么、顺序、默认落地页、图标语义、底栏出现/隐藏的行为条件、标签可见性、重复点击行为 | 不许照搬 Compose 组件与视觉（它是 Material 3，不是鸿蒙） |
| **`wip3l/qingye-reader`**（GPL-3.0 第三方鸿蒙阅读器） | HDS 页签在 ArkTS 里怎么落、能力闸怎么判、降级怎么写、有哪些坑 | **不许抄代码**（GPL 传染 + 它的宿主模型与本项目不同，见附B） |
| **本机 SDK `@kit.UIDesignKit`** | API 签名、可用参数、版本门槛 | 不许假设 API 存在而不查声明文件 |

### 2.1 MD3 五个主导航项的图标（`ui/widget/components/icon/AppIcons.kt:127-159`，逐条）

`@Composable fun mainDestination(destination: MainDestination, selected: Boolean): ImageVector`，Material 双态：

| tab | 未选中 | 选中 |
| --- | --- | --- |
| Home | `Icons.Outlined.Home` | `Icons.Default.Home` |
| Bookshelf | `Icons.AutoMirrored.Outlined.LibraryBooks` | `Icons.AutoMirrored.Filled.LibraryBooks` |
| Explore | `Icons.Outlined.Explore` | `Icons.Default.Explore` |
| Rss | `Icons.Outlined.RssFeed` | `Icons.Default.RssFeed` |
| My | `Icons.Outlined.Person` | `Icons.Default.Person` |

**语义要照搬（房子 / 书架 / 罗盘 / 广播波 / 人），具体图形不照搬** —— Material 图标不是鸿蒙资产，见第五节 5.5。

（Miuix 引擎是另一套：ContactsBook / Notes / Album / Favorites / Settings。本项目用 Material 语义这一套，与 `composeEngine` 默认值 `"material"` 一致。）

### 2.2 底栏出现的完整条件（`ui/main/PlaybackPlayerAnchors.kt:14-20`，逐字）

```kotlin
/** 与主页底栏的实际组合条件一致，隐藏底栏时由全局胶囊提供锚点。 */
internal fun shouldUseHomePlaybackCapsule(
    onMainRoute: Boolean,
    showBottomView: Boolean,
    useFloatingBottomBar: Boolean,
    useRail: Boolean,
): Boolean = onMainRoute && showBottomView && useFloatingBottomBar && !useRail
```

**四条全真才悬浮。** 本任务只关心其中两条（`showBottomView`、`useFloatingBottomBar`）；`useRail` 属 T4，`onMainRoute` 属 T2。

`MainScreen.kt:271-280` 的派生：

```kotlin
val useFloatingBottomBar = shouldUseHomePlaybackCapsule(
    onMainRoute = true, showBottomView = mainUiState.showBottomView,
    useFloatingBottomBar = mainUiState.useFloatingBottomBar, useRail = useRail,
)
val useLiquidGlass = useFloatingBottomBar &&
        mainUiState.useFloatingBottomBarLiquidGlass &&
        Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU
val alwaysShowLabel = labelVisibilityMode == "labeled"
val showLabel = !isUnlabeled
```

### 2.3 标签可见性四值，**实际只有两个分支**（`MainScreen.kt:269-280`）

`labelVisibilityMode` 取值 `auto` / `selected` / `labeled` / `unlabeled`，但派生只有：

- `isUnlabeled = (mode == "unlabeled")` → `showLabel = !isUnlabeled`
- `alwaysShowLabel = (mode == "labeled")`

**因此 `auto` 与 `selected` 在 MD3 里行为完全相同**（都落进「显示标签、只在选中时显示」）。这是上游的真实实现，**不许在任务书或代码里编造两者的区别**。落到 `BottomTabBarStyle`：标签要么给字符串（显示），要么给空串 `''`（不显示）—— 平台组件没有「仅选中显示」这一档，需要时只能传空串 + 自己判断当前索引重建 tabBar，**本任务首版不做**（挂号）。

### 2.4 `AppShellSettings` 底栏相关 15 字段（`domain/model/settings/AppShellSettings.kt`，共 30 字段，逐字）

```kotlin
:7   val showHome: Boolean = true,
:8   val showDiscovery: Boolean = true,
:9   val showRss: Boolean = true,
:10  val showStatusBar: Boolean = true,
:14  val showBottomView: Boolean = true,
:15  val useFloatingBottomBar: Boolean = false,
:16  val useFloatingBottomBarLiquidGlass: Boolean = false,
:19  val labelVisibilityMode: String = "auto",
:20  val defaultHomePage: String = "bookshelf",
:21  val mainNavigationOrder: String = "home,bookshelf,explore,rss,my",
:22  val navExtended: Boolean = false,
:23  val navIconHome: String = "",        ...  :27 val navIconMy: String = "",       // 5 个普通图标
:28  val navIconHomeSelected: String = "", ... :32 val navIconMySelected: String = "",  // 5 个选中图标
```

三条 load-bearing 事实：

1. **页签数量可变**：`showHome` / `showDiscovery` / `showRss` 三个开关能藏掉 Home、Explore、Rss，最少只剩 Bookshelf + My 两个
2. **`useFloatingBottomBar` 默认 `false`** —— 上游默认是**平铺**底栏，悬浮是用户开的。本项目首版**默认悬浮**（用户 m00797 明确要的效果），但要留出「将来能被设置关掉」的挂载点
3. **10 个自定义图标字段**（普通 5 + 选中 5）—— 图标可被用户替换。本任务用内置 SVG，自定义图标包挂号到 T8

### 2.5 重复点当前 tab：**只有书架会归顶**（`MainScreen.kt:250-263`）

```kotlin
if (pagerState.targetPage == index) {
    requestBookshelfScrollToTop()
    return
}
coroutineScope.launch { pagerState.animateScrollToPage(index) }
```

即：点已选中的 tab，其它四个**什么都不做**，只有书架把列表滚回顶部。本任务必须复刻这条（五个页面里只有 `BookshelfPage` 需要暴露一个「滚到顶」入口）。

`LaunchedEffect(destinations)`（`:264-268`）另有兜底：可见页签被藏到当前页之外时 `scrollToPage(destinations.lastIndex)`。**这条本任务先不做**（页签数还没接设置，挂号）。

### 2.6 MD3 底栏视图层结论（`ui/widget/components/navigation/AppNavigationBar.kt`，227 行全文已读）

- M3 走 `ShortNavigationBar`；Miuix 走 `MiuixNavigationBar(mode = IconOnly | IconAndText | IconWithSelectedLabel)`
- 不透明度 = `themeSettings.bottomBarOpacity.coerceIn(0, 100) / 100f`
- **选中指示器**（自定义图标分支，`useCustomIcon && appShell.useFloatingBottomBar`）：
  `Box().width(64.dp).height(32.dp).clip(RoundedCornerShape(16.dp)).background(m3IndicatorColor)`
  即一个 **64×32dp、圆角 16 的胶囊**，颜色 `secondaryContainer`
- `AppNavigationBarItem` 的 `m3IndicatorColor` 实参是 `GlassDefaults.glassColor(noBlurColor = LegadoTheme.colorScheme.secondaryContainer, blurAlpha = GlassDefaults.ThickBlurAlpha)`
- Miuix 自定义项：行高 **64dp**、图标 + 12sp 标签、选中 `FontWeight.Bold`、未选中 `onSurfaceContainer.copy(alpha = 0.4f)`

**这里有一条必须写进汇报的已知偏离**：`BottomTabBarStyle` 的官方注释明确「`The bottom tab style does not include an indicator`」（`tab_content.d.ts:928-929`），**HDS 悬浮胶囊栏里没有那块 64×32 的选中胶囊底**，选中态只能靠 `iconStyle.selectedColor` / `labelStyle.selectedColor` 染色（+ `TabBarSymbol` 换符号）。这是平台组件的边界，不是本任务偷懒。想要那块底只能传 `CustomBuilder` 自己画 —— 但**一旦传 CustomBuilder，系统就不再画栏，HDS 材质随之消失**，等于用放弃材质换取一粒胶囊底，不划算。**因此本任务不做底部选中胶囊，并把它写进汇报的「什么没做」。**

### 2.7 qingye-reader 的能力闸与三套降级（`utils/ImmersiveMaterialRuntime.ets`，24,081 字符）

**关键私有态**：`resolved`、`resolvedType`、`hdsMaterialSupported: boolean | null`、`immersiveSupported: boolean | null`、`deviceLevelWeak: boolean | null`。

注释原文（load-bearing）：「旧系统可能没有 `hdsMaterial`，**禁止在模块静态初始化时访问其枚举**」。

| 方法 | 判据 | 注释原文 |
| --- | --- | --- |
| `supportsHds()` | `uiMaterial.isImmersiveMaterialSupported()`，API 26 起；`deviceInfo.sdkApiVersion < 26` 直接 false | 「ArkUI uiMaterial.ImmersiveMaterial is an API 26 feature. Keep this capability separate from HDS tabs/material, which starts at API 23.」 |
| `supportsHdsTabs()` | **`deviceInfo.sdkApiVersion >= 23`**（不是判断 HDS 库版本号） | 「HDS tabs/floating bars and HDS system materials start at HarmonyOS 6/API 23.」 |
| `supportsHdsMaterial()` | `supportsHdsTabs() && getSystemMaterialTypes()` 含 `IMMERSIVE` 或 `ADAPTIVE`；异常时 warn + false | — |
| `materialType()` | 优先 `IMMERSIVE`，否则 `ADAPTIVE`，否则 `NONE`；结果缓存 | — |
| `deviceMaterialWeak()` | API 26+：`uiMaterial.getGlobalMaterialLevel() === uiMaterial.MaterialLevel.SMOOTH` | 「该档位由设备决定、用户改不了；系统在这类设备上会削减甚至不画沉浸材质。」 |
| `effectiveLevel(level)` | `level === 'adaptive' && deviceMaterialWeak() ? 'balanced' : level` | **见下方逐字** |
| `materialLevel(configured)` | `high→EXQUISITE` / `balanced→GENTLE` / `weak→SMOOTH` / 默认 `ADAPTIVE` | — |
| `reducedMaterial(level)` | `effectiveLevel` 为 `weak`/`balanced` 时 true（**显式关掉原材质**） | — |

`effectiveLevel` 的注释原文（**这是整份取证里最有价值的一段**）：

> 跟随系统的面板底色全透明、只靠系统沉浸材质着色，**弱档设备削减材质后面板会直接露出背景**；均衡档关掉原生材质、用带透明度的实色底加组件模糊，各机型都能画出来。设置页仍显示用户选的「跟随系统」。

本任务**首版不做档位设置**（用户还没得选），直接取 `materialType()` + `MaterialLevel.ADAPTIVE`；**但能力探测层的结构必须按上表建好**，因为「弱档设备露出背景」是真问题，接设置时要用到 `deviceMaterialWeak()`。

### 2.8 qingye-reader 的 `HdsTabs` 构建（`pages/Index.ets:1652-1703`，逐行结构）

```
HdsTabs({ barPosition: BarPosition.End, index: this.currentIndex, controller: this.immersiveTabsController }) {
  ForEach(this.homeTabIds(), (tabId: string, index: number) => {
    TabContent() { this.homeTabBody(tabId) }
      .height('100%')
      .align(tabId === 'bookshelf' || tabId === 'explore' ? Alignment.Center : Alignment.TopStart)
      .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.BOTTOM])
      .tabBar(this.bottomTabBar(tabId, this.homeTabTitle(tabId), index))
  }, (tabId: string) => tabId)
}
.key(this.immersiveTabsKey())
.barBackgroundColor(this.immersiveTabsBarBackgroundColor())   // 悬浮时 Color.Transparent
.barMode(BarMode.Fixed)
.barHeight(this.homeTabBarHidden() ? 0 : 56)
.barOverlap(true)
.clip(true)
.barFloatingStyle({ ... })
.scrollable(false)
.onAppear(() => this.syncBottomBarCollapse(true))
.animationDuration(Index.TAB_SWITCH_DURATION)                 // 320
.onContentWillChange((from: number, to: number): boolean => this.prepareHomeTabSwitch(from, to))
.onAnimationStart((from: number, to: number): void => { this.prepareHomeTabSwitch(from, to); })
.onChange((index: number): void => this.finishHomeTabSwitch(index))
.width('100%').height('100%')
.backgroundColor(ThemeRuntime.pageColor(this.appDarkMode))
.expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.BOTTOM])
```

**注意三点**：

1. `barPosition` / `index` / `controller` 都写在 **`HdsTabs({...})` 构造参数里**，不是链式 `.index()`
2. **全文件 `HdsNavigation` 命中 0** —— 它没有用 `HdsNavigation` 包一层
3. 它的宿主是 **`@kit.ArkUI` 的 `Router`（`router.pushUrl` / `replaceUrl`）多页模式**（`utils/HomeRoute.ets` 27 行确证），**与本项目 T2 定的 `NavDestination` 单栈模型不是一回事** —— 见附B

### 2.9 qingye 的 `barFloatingStyle` 实参（`:1674-1689`，逐字）

```
.barFloatingStyle({
  systemMaterialEffect: {
    materialType: ImmersiveMaterialRuntime.materialType(),
    materialLevel: ImmersiveMaterialRuntime.materialLevel(this.immersiveLightLevel)
  },
  barBottomMargin: this.floatingBarBottomMargin(),
  gradientMask: { maskColor: Color.Transparent, maskHeight: 96 },
  barWidth: this.globalTtsTabBarWidth(),
  barSideMargin: this.globalTtsTabBarSideMargin(),
  adaptToHandedness: this.smartGripEnabled,
  thermoCtrl: true,
  barOpacity: this.homeTabBarHidden() ? 0 : 1
})
```

其中三条取值方式值得照学：

- `floatingBarBottomMargin()`（`:1856-1858`）= `this.navBarHeight > 0 ? this.navBarHeight : 8` —— **用系统导航条实际高度，取不到才回落 8**
- `barWidth` 传 `undefined` = 交给系统按页签数算（它只在「朗读中」或用户关了自适应宽度时才传死值）
- `barBackgroundColor` 悬浮时 **必须 `Color.Transparent`**（不然材质没有可透出的内容，胶囊变成不透明块）

以及它的隐藏方式（`:408-411`、`:1670`、`:1688`）：**`barHeight(0)` + `barOpacity(0)` 两条一起给**，不是 `visibility`。
---

## 三、HDS 能力事实（全部来自本机 SDK 声明文件，可复跑）

### 3.1 导入（唯一的正式入口）

```ts
import { HdsTabs, HdsTabsController } from '@kit.UIDesignKit';
```

需要枚举时再补：`HdsAnimationMode`、`HdsBarStyle`（3.6 节）也从同一个 kit 导入。**不要从 `@ohos.arkui.component` 或其他路径找 `HdsTabs`，那里没有。**

声明文件位置：`D:\Program Files\Huawei\DevEco Studio\sdk\default\hms\ets\api\@hms.hds.hdsBaseComponent.d.ets`（**在 `api/` 不在 `component/`**）；聚合入口 `D:\Program Files\Huawei\DevEco Studio\sdk\default\hms\ets\kits\@kit.UIDesignKit.d.ts`。

### 3.2 `HdsTabs` 的构造与全方法面（`:5046` / `:5922` / `:5483`）

```ts
export declare const HdsTabs: HdsTabsInterface;                              // :5046
declare type HdsTabsInterface = (options?: HdsTabsOptions) => HdsTabsAttribute;   // :5922
declare interface HdsTabsOptions extends TabsOptions {
  controller?: HdsTabsController;                                           // :5865-5875
}
declare class HdsTabsAttribute extends CommonMethod<HdsTabsAttribute> {     // :5483
```

| 方法 | 行号 | 备注 |
| --- | --- | --- |
| `vertical(value: boolean)` | :5493 | |
| `barPosition(value: BarPosition)` | :5503 | |
| `scrollable(value: boolean)` | :5513 | |
| `barMode(value: HdsBarMode, options?: ScrollableBarModeOptions)` | :5524 | 见 3.4 |
| `barWidth(value: Length)` | :5535 | |
| `barHeight(value: Length)` | :5546 | |
| `animationDuration(value: number)` | :5556 | |
| `onChange(event: Callback<number>)` | :5566 | |
| `onAnimationStart(handler: OnTabsAnimationStartCallback)` | :5576 | 回调两个参数 (from, to) |
| `divider(value: Optional<HdsDividerStyle>)` | :5586 | |
| **`barOverlap(value: boolean)`** | :5596 | **悬浮胶囊的必要前提**，见 3.8 |
| `barBackgroundColor(value: ResourceColor)` | :5606 | 悬浮时必须 Transparent |
| `barBackgroundEffect(options: BackgroundEffectOptions)` | :5616 | 降级分支用 |
| `barBackgroundBlurStyle(style: BlurStyle, options?)` | :5627 | 降级分支用 |
| `barBackgroundStyle(backgroundStyle: Optional<HdsTabsBackgroundStyle>)` | :5637 | |
| `onContentWillChange(handler: OnTabsContentWillChangeCallback)` | :5650 | 返回 boolean |
| `onTabBarClick(event: Callback<number>)` | :5660 | 比 onChange 更早，未拦截 |
| `blurStrategy(value: BlurStrategy)` | :5670 | |
| **`barFloatingStyle(barFloatingStyle?: Optional<HdsTabsFloatingStyle>)`** | :5680 | @since 6.1.0(23) |
| `onSelected(event: Callback<number>)` | :5714 | |
| `onUnselected(event: Callback<number>)` | :5729 | |
| `cachedMaxCount(count: number, mode: TabsCacheMode)` | :5740 | @since 6.1.0(23) |

### 3.3 `HdsTabsFloatingStyle` 全字段（`:5380`，**全部 @since 6.1.0(23)**）

```ts
export declare interface HdsTabsFloatingStyle {
  barWidth?: HdsBarWidthRangeOptions;      // 见下
  barSideMargin?: Length;                  // 左右留边
  barBottomMargin?: Length;                // 距屏幕底边
  gradientMask?: HdsTabsBackgroundStyle;   // 上沿渐隐遮罩
  miniBar?: HdsTabsMiniBar;                // 见 3.7，本项目不用
  adaptToHandedness?: boolean;             // @default false，本项目不用
  lightColor?: ResourceColor;
  systemMaterialEffect?: SystemMaterialParams;   // 见下，材质入口
  thermoCtrl?: boolean;                    // @default false
  barOpacity?: number;                     // @default 1
}

export declare interface HdsBarWidthRangeOptions {   // :5085
  smallWidth?: Length;      // tabs 宽 < 440vp 时用
  mediumWidth?: Length;     // 440-600vp，或 600-840vp 且宽高比 < 0.8
  largeWidth?: Length;
}

export declare interface SystemMaterialParams {
  materialType?: hdsMaterial.MaterialType;    // @default NONE
  materialLevel?: hdsMaterial.MaterialLevel;  // @default ADAPTIVE
}
```

`hdsMaterial` 的枚举（`@hms.hds.hdsMaterial.d.ets`）：

```ts
enum MaterialType { NONE = 0, ADAPTIVE = 100, IMMERSIVE = 101 }
enum MaterialLevel { EXQUISITE = 0, GENTLE = 1, SMOOTH = 2, ADAPTIVE = 10 }
```

`getSystemMaterialTypes()` 返回设备**实际支持**的类型数组。**本机模拟器实测返回 `[101]`（只支持 IMMERSIVE，不支持 ADAPTIVE）** —— 见 3.8。

准确签名（`D:\Program Files\Huawei\DevEco Studio\sdk\default\hms\ets\api\@hms.hds.hdsMaterial.d.ets:114`，在 `declare namespace hdsMaterial` 内）：

```ts
function getSystemMaterialTypes(): Array<MaterialType>;
```

两个枚举的成员值（同文件 `:29` / `:67`）：`MaterialType { NONE = 0, ADAPTIVE = 100, IMMERSIVE = 101 }`、`MaterialLevel { EXQUISITE = 0, GENTLE = 1, SMOOTH = 2, ADAPTIVE = 10 }`。

### 3.4 `HdsBarMode`（`:5884` / `:5893`）

```ts
export declare type HdsBarMode = ExtendBarMode | BarMode;
export declare enum ExtendBarMode {
  HALF_SCREEN_FIXED = 100,    // @since 6.0.0(20)，注释：TabBar items half screen center alignment layout
}
```

即 `.barMode()` 既吃原生 `BarMode.Fixed` / `BarMode.Scrollable`，也吃 `ExtendBarMode.HALF_SCREEN_FIXED`（栏项只占半屏居中）。

**本任务用 `BarMode.Fixed`**：五个 tab 必须等分铺满，不能用 HALF_SCREEN_FIXED（那是给「栏项很少、居中半屏」的场景）。

### 3.5 `BottomTabBarStyle` 全方法（`tab_content.d.ts:741`，**原生 ArkUI，不是 HDS**）

```ts
declare class BottomTabBarStyle {
  constructor(icon: ResourceStr | TabBarSymbol, text: ResourceStr);         // :753
  static of(icon: ResourceStr | TabBarSymbol, text: ResourceStr): BottomTabBarStyle;  // :767
  labelStyle(value: LabelStyle): BottomTabBarStyle;                        // :779
  padding(value: Padding | Dimension | LocalizedPadding): BottomTabBarStyle;  // :800 默认 left/right 4vp、top/bottom 0
  layoutMode(value: LayoutMode): BottomTabBarStyle;                        // :813 默认 VERTICAL
  verticalAlign(value: VerticalAlign): BottomTabBarStyle;                  // :826 默认 Center
  symmetricExtensible(value: boolean): BottomTabBarStyle;                  // :843 默认 false
  id(value: string): BottomTabBarStyle;                                    // :855
  iconStyle(style: TabBarIconStyle): BottomTabBarStyle;                    // :867 @since 12
}
```

配套类型：

```ts
declare class TabBarSymbol {          // :494 @since 12
  normal: SymbolGlyphModifier;        // 默认 fontColor #66182431 / MULTIPLE_OPACITY / fontSize 24vp
  selected?: SymbolGlyphModifier;     // 默认 fontColor #ff007dff
}
interface LabelStyle {                // :329
  selectedColor?: ResourceColor;      // :425
  unselectedColor?: ResourceColor;    // :438
}
interface TabBarIconStyle {           // 约 :466 / :483
  selectedColor?: ResourceColor;
  unselectedColor?: ResourceColor;
}
declare enum LayoutMode { AUTO = 0, VERTICAL = 1, ... }   // :68
```

**两条必须知道的边界**：

1. `tab_content.d.ts:928-929` 官方注释：「`The bottom tab style does not include an indicator`」—— **`BottomTabBarStyle` 没有选中指示器**（没有胶囊底、没有下划线）。选中态只能靠 `iconStyle` / `labelStyle` 的两个颜色字段 + `TabBarSymbol` 换符号表达。
2. `TabContentAttribute.tabBar` 有两个重载（`:926` 吃 CustomBuilder，`:944` 吃 `BottomTabBarStyle`）。**传 CustomBuilder 会让系统不再画栏**，HDS 悬浮胶囊与材质一并消失。**本任务必须传 `BottomTabBarStyle`。**

### 3.6 `HdsTabsController` 与两个枚举

```ts
export declare class HdsTabsController extends TabsController {   // :5805
  bindScroller(value: number, scroller: Scroller, parentScroller?: Scroller): void;  // :5817
  unbindScroller(scroller: Scroller): void;                                          // :5827
  applyMiniBarStyle(style: HdsBarStyle): void;                                       // :5836
  applyHideAnimation(mode: HdsAnimationMode): void;                                  // :5845
  applyShowAnimation(mode: HdsAnimationMode): void;                                  // :5854
}
export declare enum HdsAnimationMode { SCROLL_ANIMATION = 0, CLICK_ANIMATION = 1 }   // :5355 @since 6.1.0(23)
export declare enum HdsBarStyle { COLLAPSE = 0, EXPAND = 1 }                         // :5124 @since 6.1.0(23)
export declare enum HdsTabsBarChangeMode { NORMAL = 0, USER_CLICK = 1, APP_TRIGGER = 2 }  // :5150
```

`HdsTabsController` **继承 `TabsController`**，所以 `changeIndex(index)` `//` `preloadItems` 等原生方法照常可用。

> **必须用 `HdsTabsController` 的实例，不能传 `TabsController`。** 传错类型编译直接报错（`arkts-no-any-unknown` / 类型不匹配）。

### 3.7 `HdsTabsMiniBar`（`:5229`）—— 本任务**不用**，挂号

字段：`miniBarBuilder: CustomBuilder | ComponentContent`（必填）、`miniBarWidth?: HdsBarWidthRangeOptions`、`miniBarStyle?: HdsBarStyle`、`enableMiniBarBackground?: boolean`、`enableMiniBarClip?: boolean`、三个回调。

它做的是「栏在滚动时收缩成一个小条、再展开」的迷你形态。**本项目五页都是 mock 轻列表，没有长滚动页面，做了只会让底栏无故抖动。** 挂号到将来有真实长列表时再做。

### 3.8 本机实测能力（2026-11-22，模拟器 API 26）

以下**全部在模拟器上跑过**，不是读文档推出来的：

| 结论 | 证据 |
| --- | --- |
| `getSystemMaterialTypes()` 运行时返回 `[101]` | 日志打印；即只支持 `IMMERSIVE`，**不支持 `ADAPTIVE`** |
| `barOverlap(true)` 是胶囊出现的前提 | 2×2 分离变量实验：只给边距（16→100）**不产生胶囊**；给 `barOverlap(true)` 才出 |
| `IMMERSIVE` 材质**确实采样背景色** | 让胶囊压在蓝色带上 → 呈深藏青；压在橙色带上 → 呈棕橙。**不是固定色遮罩** |
| `HdsTabs` **不自动生成 `tabBar`** | 不写 `.tabBar(...)` 时栏区域为空，必须显式给 |
| `@since 6.1.0(23)` 的 API 在 `compatibleSdkVersion 6.0.0(20)` 下**通过编译** | WARN 原文：「The 'barFloatingStyle' API is supported since SDK version 6.1.0(23). However, the current compatible SDK version is 6.0.0(20). It is recommended to use apiAvailable to safeguard API compatibility.」**只有 WARN 没有 ERROR** |

归档截图：`docs/screenshots/v6-a.jpeg`（无胶囊）、`v6-b.jpeg`（有胶囊）、`v6-c.jpeg`、`v6-d.jpeg`（压彩色带显材质）、`hds-v5-v2.jpeg`。

**警告的处理方式**：这些 WARN 不可避免（不抬基线）。第六节判据里有一条「WARN 不增加」—— **本任务允许这 `barFloatingStyle` / `HdsTabsFloatingStyle` 相关的 WARN 存在，但不许出现新的、与 HDS 无关的 WARN**。在汇报里列出 WARN 原样文本。

### 3.9 三个 ArkTS 编译坑（**会逐个撞上，先看这里省时间**）

| 坑 | 症状 | 正确写法 |
| --- | --- | --- |
| ① 导入路径 | `HdsTabs` / `HdsTabsAttribute` 从 `@ohos.arkui.advanced.Tabs` 之类找不到 | 只从 `@kit.UIDesignKit` 导入 |
| ② 对象字面量直接塞进链式调用 | `arkts-no-untyped-obj-literals` | **先声明带类型的常量再传**：`const style: HdsTabsFloatingStyle = { ... };` 然后 `.barFloatingStyle(style)` |
| ③ 控制器类型 | `Type 'TabsController' is not assignable to type 'HdsTabsController'` | `private controller: HdsTabsController = new HdsTabsController();` |

坑② 的完整正确形态：

```ts
// 先建带类型常量，不要写成 .barFloatingStyle({ ... })
const floatingStyle: HdsTabsFloatingStyle = {
  systemMaterialEffect: {
    materialType: MaterialRuntime.materialType(),
    materialLevel: MaterialRuntime.materialLevel()
  },
  barSideMargin: AppSpacing.M,
  barBottomMargin: this.barBottomMargin()
};
```

注意：`systemMaterialEffect` 这个**内层**对象字面量目前直接写在带类型的 `floatingStyle` 里可以编译通过（外层已标注类型，内层由上下文推导）。如果编译器仍然报 `arkts-no-untyped-obj-literals`，就把内层也提出来：

```ts
const mat: SystemMaterialParams = {
  materialType: MaterialRuntime.materialType(),
  materialLevel: MaterialRuntime.materialLevel()
};
const floatingStyle: HdsTabsFloatingStyle = {
  systemMaterialEffect: mat,
  barSideMargin: AppSpacing.M,
  barBottomMargin: this.barBottomMargin()
};
```

### 3.10 **本任务不能声称的五件事**

这几条会被写进实现方的汇报里检查。**任何一条写成成立，就是伪造证据。**

1. **不能声称「真机已验证」** —— 全部实测都在模拟器（API 26、1280×2832、密度 3.5）。真机（尤其折叠屏与平板）未测。
2. **不能把「胶囊可见」等同于「材质完整实现」** —— 胶囊出现只证明 `barOverlap` 生效；材质是否按背景色实时采样，只能靠「压在彩色带上看颜色变化」证明（3.8 第 3 行）。
3. **不能写「模拟器不支持 HDS」** —— 它支持，`getSystemMaterialTypes()` 返回 `[101]`，只是**不支持 `ADAPTIVE`**。
4. **不能把 HDS 说成官方设计规范** —— HDS 是 SDK 里的设计系统组件库（UIDesignKit），规则文档见 `docs/research/HDS-CAPABILITY.md` 第几节写的边界。引用具体数值时必须标来源等级。
5. **不能把 `IMMERSIVE` 直接等同于「液态玻璃」写死在文档或注释里** —— 上游 MD3 的 `useFloatingBottomBarLiquidGlass` 是 Android 概念；HDS 的 `IMMERSIVE` 是它的**鸿蒙对应物**，但两者渲染实现不同，`=` 号不能写。

> 另有一条**订正**要记：阅读器工程 `data/ReaderSettingsRepository.ets:458` 的注释写「只在 API 33+ 的液态玻璃材质下生效，ArkUI 无对应材质」—— **这句是错的**，HDS `hdsMaterial.MaterialType.IMMERSIVE` 就是对应物。本任务不修改那个文件（准备阶段不动阅读器工程），只在汇报里提一句。
---

## 四、待办账本（50 项，逐项可销账）

> 状态列只有两种写法：**做**（本任务必须完成）、**未做，挂号**（本任务不完成，但要留位置并说明挂到哪）。
> 「上游依据」列写 `文件:行号`；没有上游依据的写 `HDS` 行号或 `无（本任务自定）`。

### A 组：主壳容器（12 项）

| # | 项 | 上游依据 | 状态 |
| --- | --- | --- | --- |
| A1 | `pages/Index.ets` 的 `Tabs` 换成 `HdsTabs`（同一个根位置，不引 `HdsNavigation`） | `pages/Index.ets` 现状 98 行 | 做 |
| A2 | `barPosition` / `index` / `controller` 写进 `HdsTabs({...})` **构造参数**，不是链式 `.index()` | qingye `Index.ets:1652` | 做 |
| A3 | 控制器用 `HdsTabsController` 实例（不是 `TabsController`） | HDS `:5865-5875` | 做 |
| A4 | **保留现状的显式五段 `TabContent`**（不用 `ForEach`）—— 页签固定五项、顺序压死；qingye 用 `ForEach` 是因为它页签数 2~4 可变。**留下的教训**：将来若接 `showHome`/`showDiscovery`/`showRss` 变页签数，必须改 `ForEach` 且**不许在中间插空 `if` 分支**（会错位一格） | qingye `:1655-1662` + 注释「…会错位一格」；本项目 `pages/Index.ets:30-50` 现状 | 做 |
| A5 | 每个 `TabContent` 挂 `.tabBar(this.bottomTabBar(i))` | qingye `:1661` | 做 |
| A6 | `.height('100%')` + `.expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.BOTTOM])` | qingye `:1658-1660` | 做 |
| A7 | `.barMode(BarMode.Fixed)` | qingye `:1674` | 做 |
| A8 | `.barOverlap(true)`（**胶囊的必要前提，实测缺它不出胶囊**） | 3.8 第 2 行 | 做 |
| A9 | `.clip(true)`（**不加圆角**：屏幕圆角由系统裁） | qingye `:1676` + 注释 | 做 |
| A10 | `.scrollable(false)` | qingye `:1678` | 做 |
| A11 | 五个页面的标题区**保持现状不动**，不引入统一顶栏 | `BookshelfPage.ets:69-81` + MD3 `MainScreen.kt:472-520` 注释 | 做 |
| A12 | 根容器 `.backgroundColor(Palette.BACKGROUND)` 保留 | `pages/Index.ets` 现状 | 做 |

### B 组：图标与标签（12 项）

| # | 项 | 上游依据 | 状态 |
| --- | --- | --- | --- |
| B1 | 五个 tab 各一张 SVG 图标进 `entry/src/main/resources/rawfile/icons/`（**只需未选中一套**，选中态靠染色） | 语义照 MD3 `AppIcons.kt:127-159` | 做 |
| B2 | 图标语义：Home 房子 / Bookshelf 书架 / Explore 罗盘 / Rss 广播波 / My 人形 | `AppIcons.kt:127-159` | 做 |
| B3 | `BottomTabBarStyle.of(icon, title)`，icon 传 `ResourceStr`（`$rawfile(...)`） | `tab_content.d.ts:767` | 做 |
| B4 | `.labelStyle({ font: { size: 11 }, selectedColor, unselectedColor })` | qingye `:1756` | 做 |
| B5 | 标签字号 **11**（vp），不跟 `FontSize.CAPTION12` | qingye `:1756`（H3 样例观察） | 做 |
| B6 | `.iconStyle({ selectedColor, unselectedColor })` 染色 | `tab_content.d.ts:867` | 做 |
| B7 | 选中色 `Palette.ACCENT`（= `sys.color.brand`），未选中色 `Palette.TEXT_SECONDARY`（= `sys.color.font_secondary`）；**token 名以 `theme/Tokens.ets` 实际导出为准，没有 `Palette.BRAND` 这个名字** | 现状 `pages/Index.ets` barItem 已在用这两个 | 做 |
| B8 | `.padding({ left: Spacing.XS, right: Spacing.XS, top: 0, bottom: 0 })` | qingye `:1758` | 做 |
| B9 | `.layoutMode(LayoutMode.VERTICAL)` + `.verticalAlign(VerticalAlign.Center)`（**显式写，不靠默认值**） | `tab_content.d.ts:813/826` | 做 |
| B10 | 无障碍：`.accessibilityText` / `.accessibilitySelected` 迁到 `TVG` 或 `BottomTabBarStyle` 无法覆盖时用包裹层 | `pages/Index.ets` 现状已有 | 做 |
| B11 | **不做「仅选中时显示标签」**（平台无此档，`TabBarStyle` 只有显示/不显示两态） | 2.3 节结论 + `MainScreen.kt:269-280` | 未做，挂号 T8（设置未接） |
| B12 | **不做底部 64×32 选中胶囊**（`BottomTabBarStyle` 无 indicator，传 CustomBuilder 会丢材质） | `tab_content.d.ts:928-929` | 未做，挂号（平台边界，非取舍） |

### C 组：材质与几何（11 项）

| # | 项 | 上游依据 | 状态 |
| --- | --- | --- | --- |
| C1 | 新建 `theme/MaterialRuntime.ets`，按 2.7 节结构建能力探测层 | qingye `utils/ImmersiveMaterialRuntime.ets` | 做 |
| C2 | `materialType()`：`IMMERSIVE` 优先 → `ADAPTIVE` → `NONE`，结果缓存 | 同上 | 做 |
| C3 | `materialLevel()` 本任务恒返回 `MaterialLevel.ADAPTIVE`（10） | 无（设置未接） | 做 |
| C4 | `.barFloatingStyle(floatingStyle)`，`floatingStyle` 必须是**带类型常量** | 3.9 坑② | 做 |
| C5 | `barBottomMargin` 用系统导航条实际高度，取不到才回落 **8** | qingye `:1856-1858` | 做 |
| C6 | `barSideMargin = Spacing.L`（16）—— **注意 `Spacing.M` 是 12 不是 16**，别写错 | 无（本任务自定） | 做 |
| C7 | `barWidth` **不传**（`undefined` = 交系统按页签数算） | qingye `:1288-1294` | 做 |
| C8 | 悬浮时 `barBackgroundColor(Color.Transparent)`（**否则材质无可透出内容**） | qingye `:1541-1544` + 2.9 末段 | 做 |
| C9 | `gradientMask: { maskColor: Color.Transparent, maskHeight: 96 }` | qingye `:1681` | 做 |
| C10 | `thermoCtrl: true` + `barOpacity: 1`（隐藏时 0） | qingye `:1686-1688` | 做 |
| C11 | **不做 `miniBar`**（本项目无长滚动页，会让底栏无故抖动）/ **不做 `adaptToHandedness`** / **不做档位设置与其他 5 档材质** | HDS `:5229` / 2.7 节 | 未做，挂号（HDS `:5380` 字段存在，位置已留） |

### D 组：状态与交互（7 项）

| # | 项 | 上游依据 | 状态 |
| --- | --- | --- | --- |
| D1 | 切 tab 走 `controller.changeIndex(index)`，**不直接改 `@State index`** | qingye `:1446-1453` 注释「直接改 index 会跳过内容滑移」 | 做 |
| D2 | `.onChange(index => { this.currentIndex = index; })` 同步回 `@State` | `pages/Index.ets` 现状 | 做 |
| D3 | 重复点当前 tab：**只有书架滚回顶部**，其余四页什么都不做 | MD3 `MainScreen.kt:250-263` | 做（书架需暴露 `scrollToTop()` 入口） |
| D4 | 底栏隐藏用 **`barHeight(0) + barOpacity(0)` 两条一起**，不用 `visibility` | qingye `:408-411` + `:1670` | 做 |
| D5 | 底栏隐藏的**触发条件**本任务只留一个 `@State bottomBarHidden`，不接业务 | 无（业务触发属各页，未做） | 未做，挂号（书架多选/搜索态等） |
| D6 | `.animationDuration(320)`，抽成 `Motion.TAB_SWITCH = 320` | qingye `TAB_SWITCH_DURATION = 320` | 做 |
| D7 | `.onContentWillChange` / `.onAnimationStart` **本任务不接**（无页面预加载需求） | qingye `:1682-1684` | 未做，挂号 |

### E 组：降级与配套（8 项）

| # | 项 | 上游依据 | 状态 |
| --- | --- | --- | --- |
| E1 | `supportsHdsTabs()` = `deviceInfo.sdkApiVersion >= 23`（**不是判断 HDS 库版本号**） | qingye `ImmersiveMaterialRuntime` 逐字 | 做 |
| E2 | `useFloatingTabs()` = `supportsHdsTabs()`（本任务无设置项，故只有能力一条） | qingye `:1462-1470` | 做 |
| E3 | **整棵子树二选一**：`if (useFloatingTabs()) { this.hdsTabs() } else { this.plainTabs() }`，不是同一棵树切属性 | qingye `:1462-1470` | 做 |
| E4 | 降级分支 = 原生 `Tabs` + **保持现状的不透明实色底**（`Palette.SURFACE`），**不加模糊**——本项目五个页面都是不透明底色，底栏下方没有可透出的内容，加模糊是纯开销。qingye 的纯模糊做法建立在它页面有可透内容之上，不适用 | qingye `compatTabs()` `:1705-1744` 的**取舍判断**，见附B 第 7 条 | 做 |
| E5 | **降级不改写任何用户可见设置**（本任务无设置可改写，但要写出这条原则） | qingye 文件头注释「存的值不改」 | 做 |
| E6 | **禁止模块静态初始化访问 `hdsMaterial` 枚举**（旧系统没有该模块，import 时求值会崩） | qingye 逐字注释 | 做 |
| E7 | `.key(...)` 绑**可见页签 id 串**（`showHome` 等开关将来可变） | qingye `immersiveTabsKey()` 的取舍判断（附B 第 3 条） | 做 |
| E8 | 新增 WARN 只允许 HDS 版本相关（3.8 表格第 5 行），**不许出现其他新 WARN** | 无 | 做 |

### 账本之外必须承认的未验证项（6 条，写进汇报，不许写成已验证）

| # | 未验证 | 原因 |
| --- | --- | --- |
| U1 | **`HdsTabs` 在 `NavDestination` 内部是否仍出胶囊与材质** | 本机只在 `@Entry` 根上实测过；T2 落地后挂载点会挪进去 |
| U2 | 真机 / 折叠屏 / 平板上的胶囊几何与材质 | 全部实测在模拟器（API 26、1280×2832、密度 3.5） |
| U3 | 深色/浅色两套配色下材质的表现 | 模拟器当前深色；浅色未跑 |
| U4 | 弱档设备（`MaterialLevel.SMOOTH`）会否「露出背景」 | 2.7 节引用的 qingye 注释是它的观察，**本机未复现**；本任务恒用 `ADAPTIVE`，暂不触发 |
| U5 | 横屏 / 窗口宽度变化时胶囊三档宽度（`smallWidth` / `mediumWidth` / `largeWidth`） | 未传 `barWidth`，交系统算；未在宽窗口测 |
| U6 | 五个 SVG 图标在胶囊栏里的实际视觉重量 | 资产尚未产出，见 5.5 |

---
---

## 五、实现规格（照这一节写代码）

### 5.1 文件清单

| 动作 | 文件 | 说明 |
| --- | --- | --- |
| **新建** | `entry/src/main/ets/theme/MaterialRuntime.ets` | 能力探测层，约 90 行（5.2） |
| **改** | `entry/src/main/ets/pages/Index.ets` | 98 行 → 约 240 行（5.4） |
| **改** | `entry/src/main/ets/theme/Tokens.ets` | 末尾新增 6 个常量（5.3），**已有令牌一个都不改** |
| **新建** | `entry/src/main/resources/rawfile/icons/tab_home.svg` 等 5 个 | 见 5.5 |
| **改** | `entry/src/main/ets/pages/BookshelfPage.ets` | 暴露一个 `scrollToTop()` 入口（D3），改动不超过 10 行 |

**不许新建**的文件：不要建 `components/BottomBar.ets` 之类的中间层。底栏就是 `Index.ets` 的一部分，抽出去只会让「哪份代码拥有底栏」变模糊。

### 5.2 `theme/MaterialRuntime.ets`（能力探测层，约 90 行）

**结构照 2.7 节，但只实现本任务需要的部分**。三条硬约束：

1. **不许在模块静态初始化时访问 `hdsMaterial` 的枚举** —— 旧系统模块可能不存在，import 时求值会崩。所有 `hdsMaterial` 的访问必须发生在函数体内、首次调用时。
2. **探测结果缓存**，不要每次 build 都调 `getSystemMaterialTypes()`。
3. **异常一律降级为 `false` 并打 warn**，不许把异常抛到 UI。

```ts
import { deviceInfo } from '@kit.BasicServicesKit';
import { hdsMaterial } from '@kit.UIDesignKit';

export class MaterialRuntime {
  private static resolvedType: hdsMaterial.MaterialType | null = null;
  private static tabsSupported: boolean | null = null;

  /**
   * HDS 页签能力闸。
   *
   * 判据是设备 API 版本 >= 23，不是 HDS 库的版本号：
   * HDS tabs / 悬浮栏 / 系统材质都从 HarmonyOS 6 / API 23 起。
   */
  static supportsHdsTabs(): boolean {
    if (MaterialRuntime.tabsSupported === null) {
      MaterialRuntime.tabsSupported = deviceInfo.sdkApiVersion >= 23;
    }
    return MaterialRuntime.tabsSupported;
  }

  /**
   * 本任务恒返回 true —— 五个 tab 首版固定走 HDS。
   * 留这个函数是为了将来接「底栏样式」设置项时，
   * 把设置值并进来改一处即可（上游 useFloatingBottomBar 默认 false）。
   */
  static useFloatingTabs(): boolean {
    return MaterialRuntime.supportsHdsTabs();
  }

  /** 材质类型：IMMERSIVE 优先，其次 ADAPTIVE，都没有则 NONE。结果缓存。 */
  static materialType(): hdsMaterial.MaterialType {
    if (MaterialRuntime.resolvedType !== null) {
      return MaterialRuntime.resolvedType;
    }
    let picked: hdsMaterial.MaterialType = hdsMaterial.MaterialType.NONE;
    try {
      const types: Array<hdsMaterial.MaterialType> = hdsMaterial.getSystemMaterialTypes();
      if (types.indexOf(hdsMaterial.MaterialType.IMMERSIVE) >= 0) {
        picked = hdsMaterial.MaterialType.IMMERSIVE;
      } else if (types.indexOf(hdsMaterial.MaterialType.ADAPTIVE) >= 0) {
        picked = hdsMaterial.MaterialType.ADAPTIVE;
      }
    } catch (e) {
      console.warn('[MaterialRuntime] getSystemMaterialTypes threw: ' + JSON.stringify(e));
    }
    MaterialRuntime.resolvedType = picked;
    return picked;
  }

  /**
   * 材质档位。本任务恒 ADAPTIVE（= 跟随系统）。
   * 将来接到用户档位设置时，在这里把 weak / balanced / high 映射成
   * SMOOTH / GENTLE / EXQUISITE，并按 qingye 的规则处理「弱档设备露出背景」。
   */
  static materialLevel(): hdsMaterial.MaterialLevel {
    return hdsMaterial.MaterialLevel.ADAPTIVE;
  }
}
```

**本机实测提醒**：模拟器 `getSystemMaterialTypes()` 返回 `[101]`，即只含 `IMMERSIVE`，不含 `ADAPTIVE`。上表代码会正确走到 `IMMERSIVE` 分支。

### 5.3 `theme/Tokens.ets` 末尾新增（**已有令牌不许改值**）

```ts
/**
 * 底部栏几何。
 * 悬浮胶囊与平铺栏高度不同，两个都要留，不许写成一个然后到处区分。
 */
export class BottomBar {
  /** 悬浮胶囊栏的高度（内容区高度，不含外边距）。H3 样例观察 */
  static readonly FLOATING_HEIGHT: number = 56;
  /** 平铺栏的高度。H3 样例观察 */
  static readonly FLAT_HEIGHT: number = 50;
  /** 底座距屏幕底边的回落值（取不到系统导航条高度时用）。H4 */
  static readonly BOTTOM_MARGIN_FALLBACK: number = 8;
  /** 栏项标签字号。H3 样例观察（比 Caption 12 小一号） */
  static readonly LABEL_SIZE: number = 11;
  /** 栏上方的渐隐遮罩高度。H3 样例观察 */
  static readonly GRADIENT_MASK: number = 96;
}
```

并在 `Motion` 类里**追加**（不改动已有四值）：

```ts
/** 顶层页签横移时长。H3 样例观察 */
static readonly TAB_SWITCH: number = 320;
```

**注意 `Spacing.TAB_BAR = 56` 已存在**，它和 `BottomBar.FLOATING_HEIGHT = 56` 数值相同但语义不同（前者是「页面要给底栏让位多少」，后者是「栏本身多高」）。**两个都留着，不许互相替代** —— 将来悬浮与平铺并存时，让位值要按实际形态取。

### 5.4 `pages/Index.ets` 完整骨架（可直接照抄，改完约 240 行）

```ts
import { HomePage } from './HomePage';
import { BookshelfPage } from './BookshelfPage';
import { DiscoverPage } from './DiscoverPage';
import { RssPage } from './RssPage';
import { MyPage } from './MyPage';
import { Spacing, Palette, Motion, BottomBar } from '../theme/Tokens';
import { MaterialRuntime } from '../theme/MaterialRuntime';
import { HdsTabs, HdsTabsController, HdsTabsFloatingStyle, SystemMaterialParams } from '@kit.UIDesignKit';
import { window } from '@kit.ArkUI';

/**
 * 主壳。
 *
 * 五项主导航与上游逐字一致：首页 / 书架 / 发现 / 订阅 / 我的
 * （上游 MainDestination.kt 的 home/bookshelf/explore/rss/my）。
 * 默认落在书架，也对齐上游 DEFAULT_HOME_PAGE_DEFAULT='bookshelf'。
 *
 * 底栏有两条实现路径，二选一（不是同一棵树切属性）：
 * - HDS 悬浮胶囊栏（设备 API >= 23）：HdsTabs + barFloatingStyle + 系统材质
 * - 平铺栏（其他设备）：原生 Tabs + 不透明实色底
 * 两条路径的五个页面、顺序、默认落地页完全一致。
 *
 * 为什么还不引 Navigation：T2 落地后，整棵 HdsTabs 子树的挂载点会挪进
 * NavDestination("home") 的 builder 内，子树代码不动。
 */
@Entry
@Component
struct Index {
  @State currentIndex: number = 1;
  /** 底栏显隐。本任务只留入口，不接业务触发（见账本 D5）。 */
  @State bottomBarHidden: boolean = false;
  /** 系统导航条高度（vp）。取不到时为 0，由 bottomMargin() 回落。 */
  @State navBarHeight: number = 0;

  private hdsTabsController: HdsTabsController = new HdsTabsController();

  private readonly TABS: TabItem[] = [
    { title: '首页', index: 0 },
    { title: '书架', index: 1 },
    { title: '发现', index: 2 },
    { title: '订阅', index: 3 },
    { title: '我的', index: 4 }
  ];

  /**
   * 栏项图标。
   * $rawfile 的实参必须是字面量（不能是变量），所以图标单独成数组，
   * 不塞进 TABS 里；否则要么编译不过，要么运行期取不到资源。
   */
  private readonly TAB_ICONS: Resource[] = [
    $rawfile('icons/tab_home.svg'),
    $rawfile('icons/tab_bookshelf.svg'),
    $rawfile('icons/tab_explore.svg'),
    $rawfile('icons/tab_rss.svg'),
    $rawfile('icons/tab_my.svg')
  ];

  aboutToAppear(): void {
    this.measureNavBar();
  }

  /** 取系统导航条（手势条）高度。取不到就保持 0，由 bottomMargin() 回落。 */
  private async measureNavBar(): Promise<void> {
    try {
      const win = await window.getLastWindow(getContext(this));
      const area = win.getWindowAvoidArea(window.AvoidAreaType.TYPE_NAVIGATION_INDICATOR);
      this.navBarHeight = px2vp(area.bottomRect.height);
    } catch (e) {
      console.warn('[Index] measureNavBar failed: ' + JSON.stringify(e));
    }
  }

  /** 胶囊距屏幕底边：优先系统导航条实际高度，取不到才回落 8。 */
  private bottomMargin(): number {
    return this.navBarHeight > 0 ? this.navBarHeight : BottomBar.BOTTOM_MARGIN_FALLBACK;
  }

  build() {
    Column() {
      if (MaterialRuntime.useFloatingTabs()) {
        this.hdsTabs()
      } else {
        this.plainTabs()
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Palette.BACKGROUND)
  }

  /** HDS 悬浮胶囊栏。 */
  @Builder
  hdsTabs() {
    HdsTabs({
      barPosition: BarPosition.End,
      index: this.currentIndex,
      controller: this.hdsTabsController
    }) {
      TabContent() { HomePage() }
        .height('100%')
        .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.BOTTOM])
        .tabBar(this.bottomTabBarStyle(0))

      TabContent() { BookshelfPage() }
        .height('100%')
        .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.BOTTOM])
        .tabBar(this.bottomTabBarStyle(1))

      TabContent() { DiscoverPage() }
        .height('100%')
        .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.BOTTOM])
        .tabBar(this.bottomTabBarStyle(2))

      TabContent() { RssPage() }
        .height('100%')
        .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.BOTTOM])
        .tabBar(this.bottomTabBarStyle(3))

      TabContent() { MyPage() }
        .height('100%')
        .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.BOTTOM])
        .tabBar(this.bottomTabBarStyle(4))
    }
    .key(this.tabsKey())
    .barBackgroundColor(Color.Transparent)   // 悬浮样式必须透明，材质才有可透出的内容
    .barMode(BarMode.Fixed)
    .barHeight(this.bottomBarHidden ? 0 : BottomBar.FLOATING_HEIGHT)
    .barOverlap(true)                        // 胶囊出现的前提，缺它不出
    .clip(true)                              // 不加圆角：屏幕圆角由系统裁
    .barFloatingStyle(this.floatingStyle())
    .scrollable(false)
    .animationDuration(Motion.TAB_SWITCH)
    .onChange((index: number) => {
      this.currentIndex = index;
    })
    .width('100%')
    .height('100%')
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.BOTTOM])
  }

  /** 平铺栏（降级路径）。 */
  @Builder
  plainTabs() {
    Tabs({ barPosition: BarPosition.End, index: this.currentIndex }) {
      TabContent() { HomePage() }
        .tabBar(this.plainBarItem(0))
      TabContent() { BookshelfPage() }
        .tabBar(this.plainBarItem(1))
      TabContent() { DiscoverPage() }
        .tabBar(this.plainBarItem(2))
      TabContent() { RssPage() }
        .tabBar(this.plainBarItem(3))
      TabContent() { MyPage() }
        .tabBar(this.plainBarItem(4))
    }
    .key(this.tabsKey())
    .barMode(BarMode.Fixed)
    .barHeight(this.bottomBarHidden ? 0 : BottomBar.FLAT_HEIGHT)
    .barBackgroundColor(Palette.SURFACE)
    .scrollable(false)
    .animationDuration(Motion.TAB_SWITCH)
    .onChange((index: number) => {
      this.currentIndex = index;
    })
    .width('100%')
    .height('100%')
  }

  /**
   * 胶囊栏的栏项。
   *
   * 选中/未选中两种颜色都由 iconStyle / labelStyle 的两个字段交给系统切换，
   * 本函数不读 this.currentIndex —— 切 tab 时栏项不会被重建。
   */
  private bottomTabBarStyle(index: number): BottomTabBarStyle {
    const tab: TabItem = this.TABS[index];
    return BottomTabBarStyle.of(this.TAB_ICONS[index], tab.title)
      .labelStyle({
        font: { size: BottomBar.LABEL_SIZE },
        selectedColor: Palette.ACCENT,
        unselectedColor: Palette.TEXT_SECONDARY
      })
      .iconStyle({
        selectedColor: Palette.ACCENT,
        unselectedColor: Palette.TEXT_SECONDARY
      })
      .padding({ left: Spacing.XS, right: Spacing.XS, top: 0, bottom: 0 })
      .layoutMode(LayoutMode.VERTICAL)
      .verticalAlign(VerticalAlign.Center);
  }

  /** 平铺栏的栏项：保留原来的纯文字形态（降级路径视觉效果与现状一致）。 */
  @Builder
  plainBarItem(index: number) {
    Column({ space: Spacing.XS }) {
      Text(this.TABS[index].title)
        .fontSize(BottomBar.LABEL_SIZE)
        .fontColor(this.currentIndex === index ? Palette.ACCENT : Palette.TEXT_SECONDARY)
        .fontWeight(this.currentIndex === index ? FontWeight.Medium : FontWeight.Normal)
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .accessibilityText(this.TABS[index].title)
    .accessibilitySelected(this.currentIndex === index)
  }

  /**
   * 页签数或顺序变了要整棵重建。
   * 本任务五项压死，但它绑住「可见页签 id 串」——
   * 将来接 showHome / showDiscovery / showRss 时这里自动生效。
   */
  private tabsKey(): string {
    return 'tabs_' + this.TABS.map((t: TabItem) => t.index).join('_');
  }

  /** 悬浮栏几何与材质。必须返回带类型常量，不能写成内联字面量。 */
  private floatingStyle(): HdsTabsFloatingStyle {
    const mat: SystemMaterialParams = {
      materialType: MaterialRuntime.materialType(),
      materialLevel: MaterialRuntime.materialLevel()
    };
    const style: HdsTabsFloatingStyle = {
      systemMaterialEffect: mat,
      barSideMargin: Spacing.L,               // 16
      barBottomMargin: this.bottomMargin(),
      gradientMask: {
        maskColor: Color.Transparent,
        maskHeight: BottomBar.GRADIENT_MASK
      },
      thermoCtrl: true,
      barOpacity: this.bottomBarHidden ? 0 : 1
    };
    return style;
  }

  /**
   * 切到某个 tab。
   *
   * 走控制器不直接改 @State：直接改 index 会跳过原生内容滑移动画。
   */
  private selectTab(index: number): void {
    if (index === this.currentIndex) {
      // 重复点当前 tab：只有书架滚回顶部，其余四页什么都不做
      if (index === 1) {
        // TODO(书架): 调 BookshelfPage 暴露的滚动入口
      }
      return;
    }
    this.hdsTabsController.changeIndex(index);
  }
}

/** 底部导航项的数据形状。 */
interface TabItem {
  title: string;
  index: number;
}
```

### 5.4a 骨架里四处需要说明的写法

**① 为什么 `bottomTabBarStyle` 是普通方法不是 `@Builder`**

`.tabBar(value: BottomTabBarStyle)` 要的是**一个对象**，不是一棵 UI 树。写 `@Builder` 只能返回 UI 树（且 `@Builder` 不许 presence 于 `.tabBar(...)` 的实参位置返回对象），所以必须是返回 `BottomTabBarStyle` 的普通方法。

**② 为什么不需要 `selectTab` 挂到 UI 上**

`HdsTabs` 的栏项点击由系统自己处理并触发 `onChange` / `onSelected`，不需要自己写 `onClick`。`selectTab` 是留给「程序化切页」（比如空页的「去书架」按钮）用的入口，不是栏项处理器。

**③ $rawfile 的实参必须是字面量**

`$rawfile('icons/x.svg')` 里的路径不能换成变量。所以图标单独成 `TAB_ICONS` 数组，每个元素都是字面量调用 —— 不要图省事写成 `$rawfile(tab.icon)`。

**④ `.key()` 为什么还要给**

本项目的 `Palette` 全用 `sys.color.*`，深浅色切换由系统自动跟随，**不需要**像 qingye 那样把 themeRevision / dark 编进 key。key 只绑「可见页签 id 串」。

### 5.5 图标资产：三条路线，选第一条

#### 路线 A：自制 SVG 进 `rawfile` —— **本任务选这条**

- 位置：`entry/src/main/resources/rawfile/icons/`，五个文件：`tab_home.svg` / `tab_bookshelf.svg` / `tab_explore.svg` / `tab_rss.svg` / `tab_my.svg`
- 规格：`viewBox="0 0 24 24"`、纯线条（不用大面积填充）、线条宽度 2、末梢圆角。**只做一套（未选中形态）**，选中态由 `iconStyle.selectedColor` 染色出颜色差异
- 语义照 MD3（2.1 节）：房子 / 书架 / 罗盘 / 广播波 / 人形。**图形自己画，不导入 Material 图标**（那是 Google 资产，语义可学、文件不可搬）
- SVG 的 `fill` 先写黑色占位，由系统染色替换；**这条染色行为必须上机验证**（见 5.5 末的未验证项）

选它的三条理由：

1. **一套资源出两态**，资产量减半，也不会出现「两套图标画风不一致」
2. **不依赖系统符号库的名字清单** —— 见路线 B 的障碍
3. 图标语义来自 MD3，但图形是自绘，不引入第三方资产许可问题

#### 路线 B：`TabBarSymbol` + 系统符号 —— **本任务不做，挂号**

`tab_content.d.ts:494` 定义 `TabBarSymbol { normal: SymbolGlyphModifier; selected?: SymbolGlyphModifier }`（@since 12），即图标可以是系统符号而非必须自制 SVG。

**障碍是查不到符号名清单。** 已在 SDK 里逐处查证：

- `D:\Program Files\Huawei\DevEco Studio\sdk\default\hms\ets\api\@hms.hds.symbolRegister.d.ts`（37 行）**只**提供 `registerSymbol(ttfSrc, jsonSrc): boolean`（@since 5.1.1(19)，@syscap SystemCapability.UIDesign.Core），用途是**注册自定义 symbol 字体与动画参数**，不提供系统符号名
- `openharmony/ets/component/symbolglyph.d.ts` 与 `symbol_span.d.ts` 只有组件与注解类型，没有名字清单
- `@kit.UIDesignKit` 的聚合入口只导入了 `symbolRegister` 这一个与符号相关的名字

**结论**：想用 `sys.symbol.*` 必须先拿到符号名全表（在系统资源里，不在 SDK 声明文件里），**本任务没有这份证据**，所以不走 B。挂号到「有符号名清单之后」。

#### 路线 C：`symbolRegister.registerSymbol` 注册自制符号字体 —— **不做**

要提供 `ttf` + `json`（动画参数）两份资源，并且要处理 `1012600002 TTF or JSON resource out of size` / `1012600003 resource content error` 两个错误码。本任务只要一张静态图标，用不着动画符号，**代价远超收益**。

**未验证项（并入第四节 U6）**：`rawfile` 里的 SVG 被 `BottomTabBarStyle.iconStyle` 染色是否真的生效。若上机发现不染色（图标一色灰），备用方案是**每个 tab 准备两份 SVG**（普通 / 选中），在 `bottomTabBarStyle` 里按 `this.currentIndex` 选 —— 但那会让栏项随选中态重建，**必须先试染色**。

### 5.6 切 tab 的状态机（比 qingye 简单很多，原因见下）

本任务只有三条规则，**不搬 qingye 的过渡态记录**：

1. **用户点栏项** → 系统自己切 → `.onChange(index)` → `this.currentIndex = index`
2. **程序化切页**（空态里的「去书架」之类）→ `this.hdsTabsController.changeIndex(index)`，**不直接改 `@State`**（会跳过原生滑移动画）
3. **重复点当前 tab** → 只有书架滚回顶部，其余四页什么都不做（MD3 `MainScreen.kt:250-263`）

**为什么不搬 qingye 的 `homeTransitionFrom` / `homeTransitionTo` / `homeTransitionStartedAt` 三个状态**：

它记录过渡态是为了解决「手动挂载/卸载 + 快速连点」的竞态（`finishHomeTabSwitch` 要判断「前一次原生动画的结束通知不能覆盖最后一次选择」）。本任务**不做手动挂载/卸载**（五个页面常驻，见附B 第 2 条），也不做页面重建，`onChange` 每来一次就是一次真实选择，没有竞态可解。**多一层状态只会多一个出错的地方。**

**不接的两个回调**（账本 D7）：`.onContentWillChange`（内容将变化，可拦截）与 `.onAnimationStart`（动画开始，两个参数 from/to）。qingye 用它们做「切换前挂载目标页」；本任务五个页面常驻，没有可挂载的东西。

### 5.7 底栏隐藏

**两条一起给**，缺一条会出现「栏没了但还占位置」或「栏透明了但还能点」：

```ts
.barHeight(this.bottomBarHidden ? 0 : BottomBar.FLOATING_HEIGHT)   // 悬浮路径
.barOpacity(this.bottomBarHidden ? 0 : 1)                          // 在 barFloatingStyle 里
```

平铺路径只有 `barHeight` 一条（`Tabs` 没有 `barOpacity` 这个属性 —— **不要为它在平铺路径上编属性名**）。

**本任务只留 `@State bottomBarHidden`，不接业务触发。** 上游的触发条件是「书架多选 / 首页搜索层打开 / 我的搜索打开」，那些状态都住在各页内部，跨页通信属 T2/T3 的职责。账本 D5 挂着。

### 5.8 降级路径的取舍（代码见 5.4 的 `plainTabs`）

降级 = 原生 `Tabs` + 不透明实色底 + 纯文字标签，**视觉与 98 行版本基本一致**，只是标签字号从 `FontSize.CAPTION`（12）改成 `BottomBar.LABEL_SIZE`（11）以与悬浮路径对齐。

**为什么不加 `barBackgroundEffect` 模糊**：

本项目五个页面都是不透明底色（`Palette.BACKGROUND`），底栏下面没有可透出的内容，模糊只会消耗一次离屏渲染、什么也看不见。qingye 的纯模糊做法建立在它页面有可透内容之上（它的 `flatBarColor` 带透明度）。**这个判断写进附B 第 7 条。**

**降级不改写任何用户可见的东西**：五个 tab、顺序、默认落地页、标签文字完全相同。qingye 文件头的原则照抄（不是抄代码，是抄那条原则）：「存的值不改」。

### 5.9 不许动的东西

| 不许动 | 原因 |
| --- | --- |
| 五个页面文件里的标题区 `Row()` | 0.2 节：标题区归页面自己，不引入统一顶栏 |
| `theme/Tokens.ets` 里已有的任何令牌值 | 它们已被五页引用；改值会连带改变五个页面的视觉，超出本任务范围 |
| `entry/src/main/ets/mock/` 五个文件 | 本任务不碰数据 |
| `module.json5` 的 `deviceTypes = ["phone", "tablet"]` | 多端属 T4 |
| `build-profile.json5` 的 `compatibleSdkVersion / targetSdkVersion` | 0.4 节：实测不需要抬基线 |
| `main_pages.json`（仍只有 `pages/Index`） | 单页，T2 改 |
| 阅读器工程 `N:\HarmonyProjects\legado-with-md3-harmonyos` 任何文件 | 准备阶段红线（本项目 `AGENTS.md` 第二节） |

---
---

## 六、验收判据（26 条，逐条可查）

> 每条都必须是**能看见**或**能复跑**的。写「已完成」之前先逐条自查 —— 把没做到写成做到，比做不到本身危害更大。

### 编译与静态检查（1–6）

| # | 判据 | 怎么查 |
| --- | --- | --- |
| 1 | `bash scripts/build.sh` 返回 **BUILD SUCCESSFUL** | 命令原文与尾部输出贴进汇报（构建需 `danger-full-access`） |
| 2 | **零 ERROR**；新增 WARN **只允许**与 HDS 版本相关（3.8 表格第 5 行的模板） | 把 WARN 原文整段贴进汇报，不许只写「有几个 WARN」 |
| 3 | 全文不出现 `new TabsController()` | `grep -rn "new TabsController" entry/src/main/ets/` 应为 0 命中 |
| 4 | **没有任何 `.tabBar(...)` 传 CustomBuilder**（传了系统不画栏，材质消失） | 逐个 `.tabBar(` 调用人工看实参类型 |
| 5 | `MaterialRuntime.ets` 里 **`hdsMaterial.` 的运行期求值只发生在函数体内**；模块顶层的静态字段**允许**用 `hdsMaterial.MaterialType` 作**类型标注**（编译期擦除，不求值），但**不许**在顶层写 `= hdsMaterial.MaterialType.NONE` 这类初始值 | 读文件确认；静态初始化求值会在旧系统上崩 |
| 6 | 新增的中文字面量**只允许**出现在 `TABS` 的 `title`（既有）与注释里 | `git diff` 逐行看 |

### 视觉（7–13，**必须上机看，不许只看代码**）

| # | 判据 | 怎么查 |
| --- | --- | --- |
| 7 | 深色屏上底栏是**浮起的胶囊**：左右留边 > 0、底边离屏幕边缘 > 0 | 截图 `docs/screenshots/t9-1.jpg` |
| 8 | **材质确实采样背景色**：让胶囊压在一段彩色内容上（书目封面色即可），胶囊下方呈现该色的暗调，换个颜色的书就换色调 | 同一屏两张截图对比 `t9-2.jpg` |
| 9 | 五个 tab **都有图标**，选中态与未选中态**颜色不同** | 截图放大底部 |
| 10 | 标签在图标**下方**（`VERTICAL`），字号 11 | 目视 + 读代码 |
| 11 | 胶囊内容高度 56，四角是**全圆角**且**没有被切成方角** | 截图看四角 |
| 12 | 底栏上方有一条**透明渐隐**（`gradientMask` 96 高），内容滚到底部时不是硬切 | 把书架滚到底部截图 |
| 13 | 切到「我的」再切回，**胶囊几何位置不变**（不许随页面内容抖动） | 连拍两张对比 |

### 交互（14–19）

| # | 判据 | 怎么查 |
| --- | --- | --- |
| 14 | 点 tab 时**内容横移**，不是瞬切 | 录屏或肉眼 |
| 15 | **重复点书架 tab** → 列表滚回顶部 | 先滚到中间再点书架 |
| 16 | **重复点其余四个 tab** → 无任何反应（不重载、不闪烁、不滚顶） | 逐个试 |
| 17 | 程序化切页（`selectTab`）也走滑移动画，不瞬切 | 从空态按钮触发一次 |
| 18 | 切完 tab 后**选中项与实际页面一致**（不错位一格） | 五个 tab 依次点一遍 |
| 19 | 把 `bottomBarHidden` 置 true：栏**消失且不占位置**，五个页面内容区延伸到屏幕底 | 改代码试，试完改回 |

### 降级（20–22）

| # | 判据 | 怎么查 |
| --- | --- | --- |
| 20 | 把 `MaterialRuntime.useFloatingTabs()` 临时改成 `return false` → 界面变**平铺栏**，**五个 tab 与顺序完全一致**，五页都能切 | 改代码试，试完改回 |
| 21 | 把 `supportsHdsTabs()` 的阈值临时改成 `>= 99` → **自动**走平铺，不改任何用户可见内容 | 改代码试，试完改回 |
| 22 | 降级路径下**没有新的 HDS 相关 WARN**（它不该引用 HDS API） | 看构建输出 |

### 无回归与边界（23–26）

| # | 判据 | 怎么查 |
| --- | --- | --- |
| 23 | 五个页面的**标题区一字未变**、mock 数据一字未变 | `git diff entry/src/main/ets/pages/{Home,Bookshelf,Discover,Rss,My}Page.ets` 只应有 `BookshelfPage` 的滚顶入口 |
| 24 | **`HdsTabs` 在 `NavDestination` 内是否仍出胶囊与材质** —— **本任务无法验证**（T2 未落地） | 不查，**写进汇报的「什么没验」**。T2 落地后补测 |
| 25 | 无障碍：五个栏项能被读屏读出**标题**与**选中态** | 开读屏点一遍；或确认 `accessibilityText` / `accessibilitySelected` 仍在生效路径上 |
| 26 | `rawfile` 的 SVG **被染色**（选中变色） | 若发现图标一色灰 → 触发 5.5 末的备用方案，并在汇报里写明「染色未生效，改用双套 SVG」 |

**判据 24 与 26 是「不许写成通过」的两条。** 24 在本任务里只能是「未验」；26 若没验就写「未验」，验了但不生效就写「不生效 + 已换方案」。

---

## 七、汇报格式（四件事，缺一不可）

```
改了什么：
  - 逐条列文件与行数变化（Index.ets 99 → N 行；新增文件路径与行数）
  - 说清做法与取舍，尤其是「跟 qingye 不一样的地方」和为什么

为什么这么改：
  - 每条对应本任务书的账本编号（A1/A2/... 或 C4/C8/...）
  - 遇到本任务书没覆盖的情况，写清你怎么判断的、依据是什么

什么没改：
  - 五页标题区、mock、deviceTypes、SDK 基线、Tokens 既有值（5.9 节全表）
  - 账本里标「未做，挂号」的项逐条列出挂到哪

什么没验：
  - 第四节 U1–U6 六条，一条不许漏
  - 判据 24（NavDestination 内的胶囊）必列
```

**另附三份证据**：

1. **销账表**：账本 50 项逐项打勾/挂账（照抄原表，补一列状态）
2. **命令原文**：`bash scripts/build.sh` 的完整命令与尾部 20 行输出；WARN 原文整段
3. **截图**：`docs/screenshots/t9-*.jpg` 至少三张（正常态 / 压彩色内容 / 降级态），文件名带序号不复用

**不许写的东西**：

- 「已完成，无遗留」而账本里有挂账项
- 「材质已实现」而没有判据 8 的两张对比截图
- 「真机验证通过」—— 本任务只在模拟器上做过
- 「HDS 是官方设计规范」「IMMERSIVE 就是液态玻璃」（3.10 第 4、5 条）

---
---

## 八、三条真红线（其余细节允许按证据判断，这三条不许动）

### 8.1 不加装饰

界面里**只许出现任务书要求的东西**。以下全部禁止，理由都是「它不在上游、也不在 HDS 的能力范围内，是本任务自己发明的」：

- ❌ 底部 64×32 选中胶囊（`BottomTabBarStyle` 没有 indicator，见 B12）
- ❌ 栏项选中时的缩放 / 弹跳 / 呼吸动画
- ❌ 胶囊外层再套一层阴影或发光
- ❌ 在材质之上盖自定义渐变（会把 IMMERSIVE 的采样结果盖掉）
- ❌ 加第六个隐藏入口、加「更多」按钮、加角标（上游也没有，属别的任务）
- ❌ 给五个页面加统一顶栏（0.2 节明确标题区归页面）

### 8.2 不伪造证据

- ❌ 判据 24（NavDestination 内胶囊）、判据 26（SVG 染色）**不许写成通过**
- ❌ 不许把 qingye 的观察（例如「弱档设备会露出背景」）写成本机实测
- ❌ WARN 原文不许删改缩写，「有几个 WARN」不算证据
- ❌ 「已上机验证」只许在真的走过 `emu.sh claim` → 装 HAP → 看过屏幕之后写

### 8.3 上游仓只读，产物不出本项目

- `N:\HarmonyProjects\legado-with-MD3` **只读**，不许 commit / push / 改文件
- `N:\HarmonyProjects\legado-with-md3-harmonyos` **一行都不许改**（准备阶段红线）
- 一切产出（代码、截图、日志、临时文件）只许落在 `N:\HarmonyProjects\Finislegado-HarmonyOS` 内
- 文档与注释里**不得写**「本项目独立开发」「可闭源」「商业版不公开源码」（GPL-3.0 衍生工程，见 `AGENTS.md` 第六节）

---

## 九、已知会撞的坑（省时间的清单）

| 坑 | 处置 |
| --- | --- |
| `arkts-no-untyped-obj-literals` | 先声明带类型常量再传，见 3.9 坑② 与 5.4 的 `floatingStyle` |
| `Type 'TabsController' is not assignable to 'HdsTabsController'` | 控制器必须 `new HdsTabsController()` |
| 找不到 `HdsTabs` | 只从 `@kit.UIDesignKit` 导入 |
| 构建报 `EPERM` / junction 相关 | `hvigorw` 要在工作区外建 junction，`workspace-write` 必被拒 → **每次构建都申请 `danger-full-access`，不要试绕法**（四条绕法都失败了，见 `docs/BUILD.md`） |
| 模拟器被别人占着 | 先 `bash scripts/emu.sh status`；两把锁互不可见，**隔壁阅读器工程的锁也要查**（`legado-with-md3-harmonyos/tmp/emulator.lock/owner`） |
| `hdc install` 报路径错误 | **不能用正斜杠绝对路径**，先 `cd` 到 HAP 所在目录再用相对文件名 |
| 截图文件名冲突 | `export MSYS_NO_PATHCONV=1`，且**每次换新文件名**，不复用 |
| 整份文件 diff 变成全文件重写 | 写文件前先 `git ls-files --eol <path>`，仓里 CRLF/LF/mixed 并存 |
| 把 `108 行` 之类的旧数字抄进新文档 | 动手前先 `wc -l` 实测；本文所有行数都带实测时间 |

---

## 附A · 与 T1 的关系（哪些条被本任务取代）

`docs/tasks/T1-HDS-FLOATING-BAR.md` 475 行，写于 2026-11-22 06:20，起点是当时 98 行的主壳。**本任务书取代它**，但**不是全盘否定**：

| T1 的内容 | 在本任务里的位置 |
| --- | --- |
| HDS API 逐字签名 | → 本任务第三节（更全，含 `HdsTabsAttribute` 全部 18 个方法） |
| 2×2 分离变量上机实验（`barOverlap` 是胶囊前提） | → 本任务 3.8 表格第 2 行 |
| IMMERSIVE 采样背景色的实测 | → 本任务 3.8 表格第 3 行 + 判据 8 |
| 三个 ArkTS 编译坑 | → 本任务 3.9 |
| 底栏待办账本 | → 并入本任务第四节 |
| 「只换底栏、不动页面」的范围界定 | → 本任务 5.9「不许动的东西」 |

**T1 仍然值得留着**：它的上机实验过程记录比本任务详细，将来材质出问题时回去查那一份。**两份冲突时以本任务为准。**

## 附B · 不照搬 qingye-reader 的七件事（逐条给理由）

> 它是 GPL-3.0 项目，**只学思路不抄代码**。以下七条是「看到了、想过了、决定不这么做」。

**第 1 条 · 宿主模型**
它用 `@kit.ArkUI` 的 `Router`（`router.pushUrl` / `replaceUrl`，见 `utils/HomeRoute.ets` 27 行）多页模式；本项目 T2 已定 `NavDestination` 单栈。**照搬会把两套导航模型叠在一起** —— 本任务先不引导航（0.6 节），T2 落地后挪挂载点。

**第 2 条 · 手动挂载/卸载状态机**
它用 `homeTabIsMounted(index) = index===0 || index===currentIndex || index===homeTransitionFrom || index===homeTransitionTo` 手动决定哪页挂载，注释说「书架从首页启动起常驻…只延长离场保留时间无法避免返回时的这一闪烁」。**本项目五个页面都是 mock 轻页面，没有加载闪烁问题。** 做了只会多一层状态（见 5.6）。

**第 3 条 · 把 themeRevision / dark 编进 `.key()`**
它需要，因为它自己管主题背景图与两套颜色。**本项目 `Palette` 全用 `sys.color.*`，深浅色由系统自动跟随**，不需要重建。key 只绑可见页签 id 串（5.4 ④）。

**第 4 条 · 页签数 2~4 可变、索引全算出来**
它的 `exploreTabIndex()` / `extraTabIndex()` / `mineTabIndex()` 全部由开关算。**本项目首版固定五项、顺序压死**（5.4 显式五段）。将来接 MD3 的 `showHome` / `showDiscovery` / `showRss` 时才需要算索引。

**第 5 条 · 朗读伴生条 / 智感握姿 / 迷你栏**
`TTS_BAR_*` 那一整套常量、`applyHideAnimation`、`HdsTabsMiniBar`、`adaptToHandedness` —— **本项目还没有朗读功能，也没有长滚动页面**。挂号（账本 C11、D7）。

**第 6 条 · 用 `ForEach` 生成 `TabContent`**
它必须用，因为页签数可变。**本项目保留现状的显式五段**（账本 A4）。但它的那条注释必须记住：「三页签时若在『我的』前面留一个空的 `if` 分支，系统更新页签栏项时会错位一格」—— 将来改动态页签时这是第一个坑。

**第 7 条 · 平铺栏用纯模糊**
它的 `flatBarFrostEffect` 返回 `{ radius: 32, saturation: 1.05, brightness: 1 }`，配合带透明度的 `flatBarColor` 使用。**本项目五个页面都是不透明底色，栏下没有可透出的内容**，模糊纯属开销（5.8）。

## 附C · 挂账汇总（本任务不做，各自归到哪）

| 挂账项 | 归到 |
| --- | --- |
| 底栏隐藏的业务触发（书架多选 / 搜索层） | T3 书架 / T7 首页 / T8 我的 |
| 页签数可变（`showHome` / `showDiscovery` / `showRss`） | T8 设置（底栏设置页） |
| 标签可见性四值（auto/selected/labeled/unlabeled） | T8 设置 + 平台无「仅选中」档，需自绘 |
| 10 个自定义图标字段（普通 5 + 选中 5） | T8 设置（图标包） |
| 材质档位设置（high / balanced / weak / 跟随系统） | T8 设置 + MaterialRuntime 已留位置 |
| 弱档设备「露出背景」的处置 | 接档位设置时一起做（U4 未复现） |
| `HdsTabsMiniBar` / `adaptToHandedness` / 朗读伴生条 | 朗读功能落地后 |
| `onContentWillChange` / `onAnimationStart` | 有页面预加载需求时 |
| `sys.symbol.*` 符号图标（路线 B） | 拿到符号名清单后 |
| `symbolRegister` 自定义 symbol 字体（路线 C） | 需要动画符号时 |
| 横屏 / 平板 / 折叠屏的胶囊几何 | T4 多端 |
| `HdsTabs` 挪进 `NavDestination` 后的胶囊验证 | T2 落地后补测（判据 24） |

---

> 本文所有数字均可复跑：行数用 `wc -l`，签名行号指向 `D:\Program Files\Huawei\DevEco Studio\sdk\default` 下的声明文件，上游行为指向 `N:\HarmonyProjects\legado-with-MD3` 的具体 `文件:行号`。
> 取证时间 2026-11-22 13:40–13:52（Asia/Shanghai），模拟器 API 26。
