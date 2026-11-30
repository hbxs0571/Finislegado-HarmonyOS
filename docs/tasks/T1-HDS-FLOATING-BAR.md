# T1 · 主壳换成 HDS 沉浸材质悬浮底栏

> 这是一份**实现任务书**，直接整份粘贴给实现方即可，不需要额外解释。
> 取证时间 2026-11-22 06:20（Asia/Shanghai）。证据文档：`docs/research/HDS-CAPABILITY.md`、`docs/research/OFFICIAL-READER-REFERENCE.md`。

---

## 零、起点：工程现在长什么样

工作目录 `N:\HarmonyProjects\Finislegado-HarmonyOS`（本项目，不是上游阅读器工程）。

### 0.1 主壳现状

`entry/src/main/ets/pages/Index.ets`，**98 行**，全文结构：

```
@Entry @Component struct Index
  @State currentIndex: number = 1
  TABS: TabItem[] = [首页0, 书架1, 发现2, 订阅3, 我的4]
  build():
    Column()
      Tabs({ barPosition: BarPosition.End, index: this.currentIndex })
        五个 TabContent -> HomePage/BookshelfPage/DiscoverPage/RssPage/MyPage
        .tabBar(this.barItem(0..4))
      .barHeight(MIN_TOUCH_TARGET + 16)          // 56
      .barBackgroundColor(Palette.SURFACE)       // 不透明实色
      .scrollable(false)
      .animationDuration(0)
      .onChange(...)
    .backgroundColor(Palette.BACKGROUND)
  @Builder barItem(index): 只有 Text，无图标
```

**这就是用户说的「背景就纯黑的，有啥好看的」「没看到一点鸿蒙特色」的根源**：底栏是一个不透明实色条，没有悬浮、没有材质、没有背景采样。

### 0.2 设计令牌现状

`entry/src/main/ets/theme/Tokens.ets`，**84 行**，导出 Spacing / Radius / FontSize / Palette / Motion / MIN_TOUCH_TARGET。
**没有任何材质、模糊、光感、档位相关 token。** 这一步要新增。

### 0.3 构建基线

- `build-profile.json5`：products[0].compatibleSdkVersion = `"6.0.0(20)"`，targetSdkVersion = `"6.0.0(20)"`，runtimeOS HarmonyOS
- `entry/src/main/module.json5`：deviceTypes `["phone","tablet"]`
- 构建脚本：`scripts/build.sh`（debug / release），必须带 `sandbox_permissions: "danger-full-access"`
- 已实测：`@since 6.1.0(23)` 的 HDS API 在 `compatibleSdkVersion 6.0.0(20)` 下**编译放行，只出 WARN 不报 ERROR**，不需要抬基线（见 `docs/research/HDS-CAPABILITY.md` 第六节）

### 0.4 模拟器

- 设备 `127.0.0.1:5555`，API 26，1280x2832，密度 3.5，深色模式
- **上机前必须先排队**：`bash scripts/emu.sh claim --for "要做什么" --session <你的会话名>`，做完 `bash scripts/emu.sh release --session <同名>`
- 详见 `docs/EMULATOR.md`

---

## 一、目标（一句话）

把 `Index.ets` 的底栏从「不透明实色 Tabs」换成「**HDS 沉浸材质悬浮胶囊底栏**」，并且当设备/系统不支持时**逐级降级**到原生 Tabs + 半透明模糊，任何一档都不能是纯色死板条。

**这不是可选优化，是用户明确要求的效果**（User said (m00797)：「我反正是没在你这个界面上看到一点鸿蒙特色，液态玻璃悬浮导航栏呢？背景就纯黑的，有啥好看的？」）。

---

## 二、上游口径（必须先对齐，不许自己发挥）

### 2.1 主导航五项与默认落地页（已对齐，不要改）

`legado-with-md3-harmonyos/entry/src/main/ets/data/MainNavigationSettings.ets`：

```
:12  export const MAIN_NAVIGATION_ROUTES: string[] = ['home', 'bookshelf', 'explore', 'rss', 'my'];
:28  export const DEFAULT_HOME_PAGE_DEFAULT: string = 'bookshelf';
:51  export const TABLET_INTERFACE_VALUES: string[] = ['auto', 'always', 'landscape', 'off'];
:71  export function shouldUseNavigationRail(tabletInterface, widthVp, heightVp): boolean
```

`shouldUseNavigationRail` 逐条对齐上游 `ui/main/AppAdaptiveNavigation.kt:33-53`：

```
if (!(widthVp >= 456 && heightVp >= 480)) return false;   // 连侧栏都放不下就一律底栏
mode === 'always'    -> true
mode === 'landscape' -> widthVp > heightVp
mode === 'off'       -> false
默认 auto             -> widthVp >= 600
```

### 2.2 上游底栏的真实实现（`pages/Index.ets`，13,084 行）

底栏在 `:12868-12919` 附近，关键行逐条抄录：

```
// 侧栏档位下底栏不出现：上游是同一判据二选一（有 rail 就无 bottom bar），不是两层叠着。
if (!this.shouldUseRail() && this.themeShowBottomView &&
    (this.route === AppRoute.HOME || this.route === AppRoute.BOOKSHELF || this.route === AppRoute.DISCOVER ||
      this.route === AppRoute.SUBSCRIPTIONS || this.route === AppRoute.PROFILE)) {
  Row() {
    ForEach(this.visibleNavigationRoutes(), (navRoute: string) => {
      TabItem({
        icon: this.navigationTabIcon(navRoute),
        label: mainNavigationLabel(navRoute),
        selected: this.selectedTab === this.navigationRouteTabIndex(navRoute),
        showLabel: this.navigationLabelVisible(navRoute)
      }).layoutWeight(1)
        .clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.92 })
        .onClick(() => this.selectTab(this.navigationRouteTabIndex(navRoute)))
    }, (navRoute: string) => navRoute)
  }.width(this.themeUseFloatingBottomBar ? 'calc(100% - 32vp)' : '100%')
    .padding({
      top: 7,
      bottom: this.themeUseFloatingBottomBar ? 6 : 6 + this.appBottomInset
    })
    .margin(this.themeUseFloatingBottomBar ? { left: 16, right: 16, bottom: 8 } : 0)
    .borderRadius(this.bottomBarCornerRadius())
    .backgroundColor(this.bottomBarBackgroundColor().length > 0 ? this.bottomBarBackgroundColor()
      : (this.themePureBlackActive ? '#121212' : this.themeColorSurfaceElevated))
    .backdropBlur(this.themeEnableBlur ? this.themeBottomBarBlurRadius : 0)
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.BOTTOM])
}
```

**上游自己写的注释（原文，逐字保留）**：

> 模糊档口径与上游**不同**，这里保留本地数值，只把差异记下来：
> 上游 `AppNavigationBar.kt:76-99` 的 `baseColor` = `GlassDefaults.glassColor(noBlurColor, blurAlpha = TransparentAlpha)`，
> `TransparentAlpha = 0f`（`GlassDefaults.kt:38`），也就是「开模糊 = 面板 alpha 归零、完全透明」，靠背后的 haze 效果显形；
> 本地没有 haze 系统，全透明会让底栏彻底看不见，所以 `TopBottomBarSettings.ets:134` 乘的是 `bottomBarBlurAlpha`（默认 40）而不是 0，开模糊时是约 40% 半透明。
> 这两个旋钮的语义（模糊开关 + 不透明度）与上游一致，只是数值不能照抄。

**这段话是本任务的关键判断依据**：上游 Android 版靠 `haze` 库做玻璃，鸿蒙版没有 haze，所以只能近似。**而 HDS 的 `hdsMaterial` 恰好就是鸿蒙官方的 haze 等价物** —— 这就是本任务要补上的东西。

### 2.3 上游顶底栏 15 个设置键（`pages/Index.ets:784-799`，逐字）

```
@State themeUseFloatingBottomBar: boolean = false;             // :791
@State themeUseFloatingBottomBarLiquidGlass: boolean = false;   // :792
@State themeBottomBarLensRadius: number = BOTTOM_BAR_LENS_RADIUS_DEFAULT;  // :793
@State themeBottomBarBlurRadius: number = BOTTOM_BAR_BLUR_RADIUS_DEFAULT;  // :795
@State themeBottomBarBlurAlpha: number = BOTTOM_BAR_BLUR_ALPHA_DEFAULT;    // :797
@State themeBottomBarOpacity: number = BOTTOM_BAR_OPACITY_DEFAULT;         // :799
@State themeEnableBlur: boolean = false;                        // :785
@State themeShowBottomView: boolean = true;                     // :790
```

阅读域的液态玻璃开关（`data/ReaderSettingsRepository.ets`）：

```
:319  底栏是否悬浮；上游 readMenuFloatingBottomBar: Boolean = true（ReadSettings.kt:95）  -> :323 字段, :925 默认 true
:326  存储键同名（PreferKey.kt:396）。0 关闭 / 1 液态玻璃 / 2 雾化（PreferKey.kt:498-502）
:335  readMenuBottomBarLiquidGlassButtons（上游默认 false）  -> :338 字段, :928 默认 false
:381  readMenuTopBarLiquidGlassButtons（上游默认 false）      -> :384 字段, :937 默认 false
:440  readMenuFloatingIconLiquidGlass（ReadSettings.kt:102，默认 false） -> :441, :961
:458  「只在 API 33+ 的液态玻璃材质下生效，ArkUI 无对应材质」  <- 这句是错的，见第三节
```

**第 :458 行的注释是错的，本任务要顺手订正**：HDS 的 `hdsMaterial.MaterialType.IMMERSIVE` 就是对应物，已在本机模拟器实测可见（`docs/research/HDS-CAPABILITY.md` 第七节）。

### 2.4 上游「首页与导航」设置项（`data/MainNavigationSettings.ets`）

- `MAIN_NAVIGATION_ORDER_DEFAULT = 'home,bookshelf,explore,rss,my'`（:25）
- `LABEL_VISIBILITY_VALUES = ['auto','selected','labeled','unlabeled']`（:30），`DEFAULT='auto'`（:32）
- `TABLET_INTERFACE_VALUES = ['auto','always','landscape','off']`（:51），`DEFAULT='auto'`（:53）

---

## 三、HDS 能力事实（有 SDK 证据，不许质疑也不许超用）

SDK 根：`D:\Program Files\Huawei\DevEco Studio\sdk\default`

### 3.1 import 入口（唯一正确写法）

```ts
import { HdsTabs, HdsTabsController, HdsTabsFloatingStyle, hdsMaterial } from '@kit.UIDesignKit';
```

**不要**写 `@ohos.hds.*`、`@hms.hds.*` 这类直接路径，聚合入口是 `@kit.UIDesignKit`（`hms/ets/kits/@kit.UIDesignKit.d.ts`）。

### 3.2 悬浮底栏 API（逐字签名）

`@hms.hds.hdsBaseComponent.d.ets`：

```
:5483  HdsTabsAttribute 内：
       barFloatingStyle(barFloatingStyle?: Optional<HdsTabsFloatingStyle>): HdsTabsAttribute;   // @since 6.1.0(23)

:5380  export declare interface HdsTabsFloatingStyle {
         barWidth?: HdsBarWidthRangeOptions;
         barSideMargin?: Length;
         barBottomMargin?: Length;
         gradientMask?: HdsTabsBackgroundStyle;
         miniBar?: HdsTabsMiniBar;
         adaptToHandedness?: boolean;          // @default false
         lightColor?: ResourceColor;
         systemMaterialEffect?: SystemMaterialParams;
         thermoCtrl?: boolean;                 // @default false
         barOpacity?: number;                  // @default 1
       }                                       // 全部 @since 6.1.0(23)

:5085  export declare interface HdsBarWidthRangeOptions {
         smallWidth?: Length; mediumWidth?: Length; largeWidth?: Length;
       }

:5015  export declare interface HdsTabsBackgroundStyle {
         maskColor?: ResourceColor; maskHeight?: number;
       }
```

### 3.3 材质（「液态玻璃」的官方对应物）

`@hms.hds.hdsMaterial.d.ets` 全文去掉注释只有 14 行：

```
declare namespace hdsMaterial {
    enum MaterialType { NONE = 0, ADAPTIVE = 100, IMMERSIVE = 101 }
    enum MaterialLevel { EXQUISITE = 0, GENTLE = 1, SMOOTH = 2, ADAPTIVE = 10 }
    function getSystemMaterialTypes(): Array<MaterialType>;
}
export { hdsMaterial };
```

消费点只有两处（`hdsBaseComponent.d.ets:1369`）：

```
export declare interface SystemMaterialParams {
    materialType?: hdsMaterial.MaterialType;    // @default NONE
    materialLevel?: hdsMaterial.MaterialLevel;  // @default ADAPTIVE
}
```

1. `HdsTabsFloatingStyle.systemMaterialEffect`（:5380）—— 悬浮底栏
2. `TitleBarStyleOptions.systemMaterialEffect`（:1399）—— 顶栏标题栏

**`NavDestination` 侧没有材质 API**（`component/nav_destination.d.ts` 里 `systemMaterial`/`BlurStyle`/`backgroundEffect` 零命中）。材质只能挂 `HdsTabs` 悬浮栏与 `HdsNavigation` 标题栏，不能挂在 `NavDestination` 上。

### 3.4 本机能力（已实测，不是推断）

| 项 | 值 | 怎么测的 |
| --- | --- | --- |
| 模拟器 API | 26 | `hdc shell param get const.ohos.apiversion` |
| `hdsMaterial.getSystemMaterialTypes()` | **`[101]`**，即只支持 IMMERSIVE | 探针页运行时打印到屏幕 |
| 胶囊是否可见 | **可见**，但必须 `barOverlap(true)` | 2x2 对照实验，见下 |
| IMMERSIVE 是否采样背景色 | **是**，压蓝带呈深藏青、压橙带呈棕橙 | 同一配置换背景色对比 |

**2x2 对照实验结果（决定性）**：

| 变体 | barOverlap | 边距 | 结果 |
| --- | --- | --- | --- |
| A | false | 16 | 底栏贴底、全宽、无圆角、无胶囊、无材质 |
| B | true | 16 | **深色圆角胶囊出现**，贴底，左右各 16 |
| C | false | 100 | 底栏仍贴底、**全宽无胶囊** |
| D | true | 100 | **胶囊明显浮起**，左右各 100、距底 100，半透明透出下方橙色 |

**两条硬结论**：
1. **`barOverlap(true)` 是胶囊出现的前提。** A 与 C 对比证明：边距 16→100 形态完全不变，胶囊根本不生成。
2. **IMMERSIVE 材质确实采样背景色**，不是固定色遮罩。

### 3.5 三个必踩的 ArkTS 编译坑（已在探针上逐个撞过，直接照做即可避开）

| 报错 | 根因 | 修法 |
| --- | --- | --- |
| `10505001 Cannot find name 'HdsTabs'` | 没 import | `import { HdsTabs } from '@kit.UIDesignKit';` |
| `10605038 Object literal must correspond to some explicitly declared class or interface (arkts-no-untyped-obj-literals)` | 直接把对象字面量塞进 `.barFloatingStyle({...})` | 先声明 `const style: HdsTabsFloatingStyle = {...}; return style;` 再 `.barFloatingStyle(this.floatingStyle())` |
| `10505001 Type 'TabsController' is missing the following properties from type 'HdsTabsController': bindScroller, unbindScroller, applyMiniBarStyle, applyHideAnimation, applyShowAnimation` | 用了原生 `TabsController` | `private controller: HdsTabsController = new HdsTabsController();` |

另外：**`as object` 在 ArkTS 严格模式不被接受**，会报 `10605038 ArkTS Compiler Error`。不要用它绕过类型检查。

---

## 四、待办账本（上游有、本地没有 —— 全部要做，逐条销账）

| # | 事项 | 上游位置 | 本地现状 | 状态 |
| --- | --- | --- | --- | --- |
| 1 | 悬浮底栏（胶囊） | `pages/Index.ets:12900-12905`（`.width(calc(100%-32vp))` + `.margin({left:16,right:16,bottom:8})` + `.borderRadius()`） | 无，底栏全宽贴底 | 未做，挂号 |
| 2 | 沉浸材质 | `AppNavigationBar.kt:76-99` + `GlassDefaults.kt:38`（haze 玻璃） | 无，`Palette.SURFACE` 不透明实色 | 未做，挂号 |
| 3 | 底栏模糊 | `pages/Index.ets:12915` `.backdropBlur(this.themeEnableBlur ? this.themeBottomBarBlurRadius : 0)` | 无 | 未做，挂号 |
| 4 | 底栏安全区让位 | `pages/Index.ets:12908-12910` `.padding({bottom: 6 + appBottomInset})` + `:12917` `.expandSafeArea([SYSTEM],[BOTTOM])` | 无，底栏直接贴底 | 未做，挂号 |
| 5 | 按压缩放 | `pages/Index.ets:12885` `.clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.92 })` | 无 | 未做，挂号 |
| 6 | 标签显隐四档 | `data/MainNavigationSettings.ets:30-38` `labelVisibilityLabel()` | 无，永远显示文字 | 未做，挂号 |
| 7 | 导航顺序可配置 | `MainNavigationSettings.ets:25` + `orderedMainNavigation()`（:80） | 无，TABS 数组写死 | 未做，挂号 |
| 8 | 主导航项显隐 | `visibleMainNavigation()`（Index.ets:132 引入） | 无 | 未做，挂号 |
| 9 | 平板侧栏 | `MainNavigationSettings.ets:71` `shouldUseNavigationRail()` | 无，`deviceTypes` 只有 phone/tablet 但没实现适配 | 未做，挂号 |
| 10 | 底栏图标 | `pages/Index.ets:12878` `icon: this.navigationTabIcon(navRoute)` | 无，`barItem` 只有 Text（注释自陈「现阶段没有图标资源」） | 未做，挂号 |
| 11 | 无障碍 | 上游 `contentDescription`/`semantics` 1,017 处 | 本地 `accessibilityText` 14 处（`barItem` 里已有 2 处） | 部分，挂号 |
| 12 | 自定义底栏圆角 | `bottomBarCornerRadius()`（Index.ets:3472）+ `resolveBottomBarCornerRadius` | 无 | 未做，挂号 |

**第 10 项特别说明**：现在没有图标资源，可以先用 `SymbolGlyph` + 系统符号（`$r('sys.symbol.house')` 等），**不要画占位方块**，也**不要凭空造图标**。系统符号名要能在 SDK 里查到再用。

---

## 五、实现规格

### 5.1 能力探测层（新建文件）

新建 `entry/src/main/ets/theme/MaterialRuntime.ets`，照第三方成熟实现的做法（`wip3l/qingye-reader` 的 `entry/src/main/ets/utils/ImmersiveMaterialRuntime.ets`，GPL-3.0，**只能学思路，不许整段复制**）：

必须提供的静态方法（语义照抄，代码自己写）：

| 方法 | 语义 |
| --- | --- |
| `supportsHdsTabs(): boolean` | `deviceInfo.sdkApiVersion >= 23`。HDS 悬浮栏从 API 23 起 |
| `supportsHdsMaterial(): boolean` | 先过 `supportsHdsTabs()`，再 `hdsMaterial.getSystemMaterialTypes()` 含 IMMERSIVE 或 ADAPTIVE。全程 try/catch，失败按不支持 |
| `materialType(): hdsMaterial.MaterialType` | 优先 IMMERSIVE，退 ADAPTIVE，再退 NONE。结果缓存 |
| `materialLevel(): hdsMaterial.MaterialLevel` | 本阶段固定 GENTLE（模拟器实测 EXQUISITE 未验，不要冒进） |

**关键约束（第三方实现踩过的坑，直接照做）**：
- 旧系统可能没有 `hdsMaterial`，**禁止在模块静态初始化时访问其枚举**。用 `private static resolvedType: hdsMaterial.MaterialType | null = null;` 延迟到方法内。
- 每次调用都 try/catch，catch 里 `console.warn` 并降级，**不许让探测异常冒泡到 build()**。

### 5.2 主壳改造（`Index.ets`）

结构要求：

```
@Entry @Component struct Index
  @State currentIndex: number = 1
  private hdsController: HdsTabsController = new HdsTabsController()
  @State useHdsBar: boolean = false          // aboutToAppear 里赋值，不要直接初始化成 MaterialRuntime.supportsHdsTabs()

  build():
    Stack() {
      if (this.useHdsBar) { this.hdsTabs() } else { this.compatTabs() }
    }.width('100%').height('100%')

  @Builder hdsTabs():
    HdsTabs({ barPosition: BarPosition.End, index: this.currentIndex, controller: this.hdsController }) {
      五个 TabContent（内容组件不变）
        .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.BOTTOM])
        .tabBar(this.hdsBarItem(i))
    }
    .barMode(BarMode.Fixed)
    .barHeight(56)
    .barOverlap(true)                        // ← 少了这行胶囊不出现，实测证明
    .clip(true)
    .barFloatingStyle(this.floatingStyle())
    .barBackgroundColor(Color.Transparent)
    .scrollable(false)
    .animationDuration(0)
    .onChange((i: number) => { this.currentIndex = i; })
    .width('100%').height('100%')
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.BOTTOM])

  private floatingStyle(): HdsTabsFloatingStyle     // 显式类型返回，避开 arkts-no-untyped-obj-literals
    const style: HdsTabsFloatingStyle = {
      barSideMargin: 16,
      barBottomMargin: 16,
      adaptToHandedness: true,
      thermoCtrl: true,
      barOpacity: 1,
      gradientMask: { maskColor: Color.Transparent, maskHeight: 96 },
      systemMaterialEffect: {
        materialType: MaterialRuntime.materialType(),
        materialLevel: MaterialRuntime.materialLevel()
      }
    };
    return style;

  @Builder compatTabs():                      // 降级分支，原生 Tabs
    Tabs({ barPosition: BarPosition.End, index: this.currentIndex }) { ... }
    .barHeight(56)
    .barOverlap(true)
    .barBackgroundColor(Palette.SURFACE)
    .barBackgroundBlurStyle(BlurStyle.NONE)   // 先关掉系统默认带底色的模糊
    .barBackgroundEffect({ radius: 20, ... }) // 再按需加纯模糊
    .scrollable(false)
    .animationDuration(0)
```

### 5.3 新增 token（`theme/Tokens.ets`）

新增 `Material` 类，语义分层，全部标来源等级：

```
export class Material {
  /** 悬浮底栏高度。H4（对齐上游 56） */
  static readonly BAR_HEIGHT: number = 56;
  /** 悬浮底栏左右边距。H4（对齐上游 margin left/right 16） */
  static readonly BAR_SIDE_MARGIN: number = 16;
  /** 悬浮底栏距底边距。H4（对齐上游 margin bottom 8，HDS 实测 16 更明显） */
  static readonly BAR_BOTTOM_MARGIN: number = 16;
  /** 悬浮底栏渐变遮罩高度。H4（第三方实现用 96） */
  static readonly BAR_MASK_HEIGHT: number = 96;
  /** 降级分支的模糊半径。H4（对齐上游 themeBottomBarBlurRadius 默认） */
  static readonly FALLBACK_BLUR_RADIUS: number = 20;
}
```

**每个数值都要标 H1/H2/H3/H4。H4 是我们自己的 House Style，不许对外说成官方标准。**

### 5.4 页面内容不许动

`HomePage.ets` / `BookshelfPage.ets` / `DiscoverPage.ets` / `RssPage.ets` / `MyPage.ets` 这五个文件**本任务不改**。
理由：底栏是壳层问题，改内容会把两件事混在一起，验收时分不清是谁的效果。

如果实现过程中发现必须动它们（比如要加 `expandSafeArea` 让内容延伸到手势条下），**走申报**：写清「需要动 `entry/src/main/ets/pages/BookshelfPage.ets:<行号>`，因为上游 `pages/Index.ets:12917` 对底栏做了 `expandSafeArea([SYSTEM],[BOTTOM])`，内容不加会让底栏盖住最后一行」。

---

## 六、验收判据

**注意：判据 ≠ 行为边界。** 下表只判这些项，表外的事项（图标、侧栏、顺序配置等）仍要做，只是本任务不单独出判据。

| # | 判据 | 怎么验 | 通过标准 |
| --- | --- | --- | --- |
| 1 | 编译通过 | `bash scripts/build.sh debug` | `BUILD SUCCESSFUL`，**0 个 ERROR**（WARN 允许） |
| 2 | 装上能起 | `hdc install -r` + `aa start -a EntryAbility -b io.legado.harmonyshell` | 进程不崩，首帧出得来 |
| 3 | **胶囊真的出现** | 上机截图 | 底栏是**圆角胶囊**，左右有边距，**不贴屏幕左右边** |
| 4 | **材质真的采样背景** | 书架页顶部放一张彩色封面，滑到底看底栏 | 胶囊颜色随下方内容变化，**不是固定灰** |
| 5 | 降级分支可用 | 临时把 `useHdsBar` 强制 false 再跑一次 | 底栏仍能用，点击切换正常，不崩 |
| 6 | 五个 tab 都能切 | 逐个点 | 内容正确切换，`currentIndex` 跟着变 |
| 7 | 深色模式 | 模拟器已是深色 | 底栏文字可读，胶囊不糊成一片 |
| 8 | 安全区 | 截图看底部 | 底栏不被手势条压住，也不悬空过高 |

**截图必须落盘到 `docs/screenshots/`，文件名 `t1-<描述>.jpeg`，1280x2832。**
**截图前必须先 `bash scripts/emu.sh claim` 排队。**

### 6.1 不构成通过的情况（明确排除）

- 「编译过了」不算通过 —— 第 3、4 条必须有截图
- 「胶囊出现了」但材质是固定色 —— 第 4 条不过
- 「参数都写了」但没上机 —— 全部不算
- 用 `as object` / `@ts-ignore` / 关掉严格模式绕过类型检查 —— 直接退回

---

## 七、汇报格式（做完按这个写）

```
## 改了什么
<逐文件，带行号>

## 为什么这么改
<每条对着上游哪一处、哪个 SDK 证据>

## 什么没改
<明确列出没动的文件与原因>

## 什么没验
<明确列出没上机的部分、没测的设备档位>

## 待办账本销账
<第四节 12 项，逐条标 已做 / 未做 + 证据>

## 截图
<docs/screenshots/ 下的文件名>
```

**不许把「没做」写成「做了」，不许把「没验」写成「已验证」。做不到时说清卡在哪、试过什么、证据是什么。**

---

## 八、只有三条真红线

1. **不许加上游没有的装饰、图标、过渡、色位、语义。** 上游没有的不许自己发明。现在 `barItem` 只有文字没有图标，是因为没有图标资源 —— 可以补 `SymbolGlyph` 系统符号，但不许画方块、不许造图标、不许加阴影装饰。
2. **不许伪造证据。** 没上机就说没上机。截图必须是真实设备截的，不许 P、不许复用旧图。
3. **上游阅读器工程 `legado-with-md3-harmonyos` 只读，不许 push、不许改。**

除此之外没有权限闸。需要动名单外的文件就走申报，写清理由。

---

## 九、已知会撞的坑

| 现象 | 对策 |
| --- | --- |
| `hvigor` 报 EPERM | 构建必须带 `sandbox_permissions: "danger-full-access"` |
| `00303217 Invalid value of 'DEVECO_SDK_HOME'` | `scripts/build.sh` 已设 4 个环境变量，用脚本别手敲 |
| `00308018 spawn java ENOENT` | 同上，脚本已把 jbr/bin 加进 PATH |
| `hdc install -r N:/...` 报 `Error opening file` | 先 `cd` 到 HAP 目录再用相对文件名 |
| 截图 `hdc file recv` 复用旧文件 | 每次换新文件名；`export MSYS_NO_PATHCONV=1` |
| `barFloatingStyle` 写了没效果 | 检查是不是漏了 `.barOverlap(true)` |
| 底栏文字看不见 | 检查 `.barBackgroundColor(Color.Transparent)` 与 `gradientMask.maskColor` 是否都是透明，深色模式下可能需要给 `lightColor` |
| 写到一半报 `file access denied` | 用 `ops_bash` + heredoc，或 node `fs.writeFileSync` |

---

> 任务书版本：v1，2026-11-22 06:20。
