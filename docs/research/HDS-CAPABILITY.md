# HDS（UIDesignKit）能力取证

> 实测时间 2026-11-22 05:55。环境：DevEco Studio `DS-261.23567.138.36.2600851`、SDK HarmonyOS 26.0.0（API 26）、模拟器 `127.0.0.1:5555`（API 26 / 1280×2832 / 深色）。
> 本文只回答一件事：**本机能用的鸿蒙「系统级界面能力」到底有哪些、叫什么、在哪个文件、什么版本、能不能编过、上机有没有效果。**
> 不做设计建议，也不做实现。设计建议与实现任务书另出。

## 零、结论速览

| 能力 | 官方 API | @since | 编译（compatible 6.0.0(20)） | 上机 |
| --- | --- | --- | --- | --- |
| 液态玻璃材质 | `hdsMaterial.MaterialType.IMMERSIVE` | 6.1.0(23) | **通过**（仅 WARN） | 运行时探测返回 `[101]`（本机只支持 IMMERSIVE 一种）；**肉眼可见**：胶囊颜色随下方背景色变化（见 7.2） |
| 悬浮胶囊底栏 | `HdsTabs.barFloatingStyle` | 6.1.0(23) | **通过**（仅 WARN） | **已上机看到胶囊**：必须同时给 `barOverlap(true)`，否则只有边距不生成胶囊（见 7.2） |
| 顶栏标题栏材质 | `HdsNavigation.titleBar` 的 `systemMaterialEffect` | 6.1.0(23) | **通过** | 未上机 |
| 顶栏滚动模糊 | `ScrollEffectType.GRADIENT_BLUR` / `IMMERSIVE_GRADIENT_BLUR` | 6.0.0(20) / 6.1.0(23) | **通过** | 未上机 |
| 模糊开关策略 | `BlurStrategy.ENABLE/DISABLE/ADAPTIVE` | 6.0.0(20) | 未单独测 | 未上机 |
| `NavDestination` 侧材质 | **不存在** | — | — | — |
| 原生 `Tabs.barFloatingStyle`（非 HDS） | `FloatingTabBarStyle` | 26.0.0 | **通过** | 未上机 |

一句话：**本机确实装了华为自己的设计系统 HDS（`@kit.UIDesignKit`），阅读器工程完全没用过它（0 处 import）。而「液态玻璃」在模拟器上**已经肉眼可见**：`HdsTabs` 加上 `barOverlap(true)` 与 `systemMaterialEffect` 后，底栏变成半透明圆角胶囊，颜色随它下方的背景内容变化（见 7.2 的四张对照截图）。**

## 一、这套东西是什么、装在哪、怎么 import

HDS 是华为的 HarmonyOS Design System，随 SDK 的 **hms** 部分分发（不是 openharmony 部分），声明文件在：

```
D:\Program Files\Huawei\DevEco Studio\sdk\default\hms\ets\api\
D:\Program Files\Huawei\DevEco Studio\sdk\default\hms\ets\kits\@kit.UIDesignKit.d.ts
```

**唯一正确的 import 入口是 kit 聚合文件**，不是单个 `@hms.hds.*` 模块：

```ts
import { HdsTabs, HdsTabsFloatingStyle, hdsMaterial } from '@kit.UIDesignKit';
```

11 个声明文件、合计 9,113 行：

| 文件 | 行数 | 内容 |
| --- | --- | --- |
| `@hms.hds.hdsBaseComponent.d.ets` | 6,094 | HdsNavigation / HdsNavDestination / HdsTabs / HdsListItemCard / MultiWindowEntryInAPP / hdsEffect |
| `@hms.hds.HdsActionBar.d.ets` | 752 | 底部操作栏 |
| `@hms.hds.HdsSnackBar.d.ets` | 524 | 提示条 |
| `@hms.hds.HdsStyle.d.ets` | 479 | 通用样式 |
| `@hms.hds.HdsSideMenu.d.ets` | 283 | 侧边菜单项 |
| `@hms.hds.hdsDrawable.d.ts` | 264 | 分层图标 |
| `@hms.hds.HdsSideBar.d.ets` | 222 | 侧边栏容器 |
| `@hms.hds.HdsVisualComponent.d.ets` | 201 | 流光视觉效果 |
| `@hms.hds.HdsColorPicker.d.ets` | 142 | 取色器 |
| `@hms.hds.hdsMaterial.d.ets` | 116 | **材质（液态玻璃）** |
| `@hms.hds.symbolRegister.d.ts` | 36 | 注册自定义图标字体 |

### 复跑

```bash
SDK='/d/Program Files/Huawei/DevEco Studio/sdk/default'
ls -la "$SDK/hms/ets/api/" | grep -i hds
wc -l "$SDK"/hms/ets/api/@hms.hds.* | tail -1
```

## 二、版本分布与 syscap

来源：`$SDK/hms/ets/api/device-define/api-version/UIDesignKit.json`，共 **946 条**接口记录。

| @since | 条数 |
| --- | --- |
| 6.0.0(20) | 640 |
| 6.1.0(23) | 123 |
| 5.1.0(18) | 108 |
| 26.0.0 | 41 |
| 5.0.0(12) | 21 |
| 6.0.1(21) | 6 |
| 6.1.1(24) | 4 |
| 5.1.1(19) | 3 |

syscap 分布（**四个**，不是一个）：

| syscap | 条数 |
| --- | --- |
| `SystemCapability.UIDesign.HDSComponent.Core` | 449 |
| `SystemCapability.UIDesign.HDSPattern.Standard` | 245 |
| `SystemCapability.UIDesign.HDSComponent.Full` | 228 |
| `SystemCapability.UIDesign.Core` | 24 |

> 设备上的 syscap 清单**取不到**：`hdc shell "param get const.product.syscap"` 返回 `errNum 106`。所以「这台设备支不支持某个 syscap」不能靠 param 判断，只能靠编译 + 运行时探测（见第七节）。

## 三、液态玻璃 = `hdsMaterial`

`@hms.hds.hdsMaterial.d.ets` 全文去掉注释只有 14 行：

```ts
declare namespace hdsMaterial {
    enum MaterialType { NONE = 0, ADAPTIVE = 100, IMMERSIVE = 101 }
    enum MaterialLevel { EXQUISITE = 0, GENTLE = 1, SMOOTH = 2, ADAPTIVE = 10 }
    function getSystemMaterialTypes(): Array<MaterialType>;
}
export { hdsMaterial };
```

三个要点：

1. **`MaterialType.IMMERSIVE = 101` 就是「液态玻璃」在官方 API 里的对应物**。`ADAPTIVE = 100` 是「跟随系统材质策略」，`NONE = 0` 是关闭。
2. **`MaterialLevel` 是材质档位**，`EXQUISITE` 最重、`SMOOTH` 最轻、`ADAPTIVE` 交给系统。
3. **`getSystemMaterialTypes()` 是运行时探测**，返回本设备支持的材质列表。这是唯一可靠的「这台机器支不支持」判定方式。

### 消费点：`SystemMaterialParams`

`hdsBaseComponent.d.ets:1369`：

```ts
export declare interface SystemMaterialParams {
  materialType?: hdsMaterial.MaterialType;   // @default NONE，@since 6.1.0(23)
  materialLevel?: hdsMaterial.MaterialLevel; // @default ADAPTIVE，@since 6.1.0(23)
}
```

**只有两个地方吃这个参数**：

| 位置 | 字段 | 作用 |
| --- | --- | --- |
| `HdsTabsFloatingStyle`（`:5380`） | `systemMaterialEffect?: SystemMaterialParams` | 悬浮底栏的材质 |
| `TitleBarStyleOptions`（`:1399`） | `systemMaterialEffect?: SystemMaterialParams` | 顶栏标题栏的材质 |

**`NavDestination` 侧没有**：`component/nav_destination.d.ts` 里 `systemMaterial` / `BlurStyle` / `backgroundEffect` 全部零命中。材质只能挂在 `HdsNavigation` 的 titleBar 上，挂不到 `NavDestination` 上。

## 四、悬浮胶囊底栏 = `HdsTabs.barFloatingStyle`

`hdsBaseComponent.d.ets:5483` 起的 `HdsTabsAttribute` 里有：

```ts
barFloatingStyle(barFloatingStyle?: Optional<HdsTabsFloatingStyle>): HdsTabsAttribute;
```

`HdsTabsFloatingStyle`（`:5380`，全部字段 @since 6.1.0(23)）：

| 字段 | 类型 | 默认 | 含义 |
| --- | --- | --- | --- |
| `barWidth` | `HdsBarWidthRangeOptions` | — | 底栏宽度范围 |
| `barSideMargin` | `Length` | — | 左右留白（决定「浮起来」的量） |
| `barBottomMargin` | `Length` | — | 底部留白 |
| `gradientMask` | `HdsTabsBackgroundStyle` | — | 渐变遮罩 |
| `miniBar` | `HdsTabsMiniBar` | — | 迷你底栏形态 |
| `adaptToHandedness` | `boolean` | `false` | 适配左右手 |
| `lightColor` | `ResourceColor` | — | 光照色 |
| `systemMaterialEffect` | `SystemMaterialParams` | — | **材质（液态玻璃）** |
| `thermoCtrl` | `boolean` | `false` | 系统温控联动 |
| `barOpacity` | `number` | `1` | 底栏不透明度 |

`HdsTabsAttribute` 完整方法清单（`:5483-5760`，去注释）：`vertical` / `barPosition` / `scrollable` / `barMode` / `barWidth` / `barHeight` / `animationDuration` / `onChange` / `onAnimationStart` / `divider` / `barOverlap` / `barBackgroundColor` / `barBackgroundEffect` / `barBackgroundBlurStyle` / `barBackgroundStyle` / `onContentWillChange` / `onTabBarClick` / `blurStrategy` / **`barFloatingStyle`** / `onSelected` / `onUnselected` / `cachedMaxCount`。

### 原生 Tabs 也有同名 API，但版本更高

`component/tabs.d.ts:1683`：`barFloatingStyle(style: Optional<FloatingTabBarStyle>): TabsAttribute;`，**@since 26.0.0**。`FloatingTabBarStyle`（`tabs.d.ts:824`）字段：`barWidth` / `barSideMargin` / `barBottomMargin` / `maskColor` / `maskHeight` / `adaptToHandedness` / `systemMaterial`。

区别：原生版走 `uiMaterial.ImmersiveMaterial`（`@ohos.arkui.uiMaterial`，经 `@kit.ArkUI` 的 `uiMaterial` 导出）；HDS 版走 `hdsMaterial.MaterialType`。**两套材质 API 并存，不是同一个东西。**

## 五、顶栏与滚动模糊

### `HdsNavigation.titleBar`

`hdsBaseComponent.d.ets:1399` 的 `TitleBarStyleOptions`：

| 字段 | 类型 | 版本 |
| --- | --- | --- |
| `scrollEffectOpts` | `ScrollEffectOptions` | 5.1.0(18) |
| `originalStyle` | `HdsNavigationTitleBarStyle` | — |
| `scrollEffectStyle` | `HdsNavigationTitleBarStyle` | — |
| `blurStrategy` | `BlurStrategy` | 6.0.0(20)，默认 `ADAPTIVE` |
| `thermoCtrl` | `boolean` | 6.1.0(23) |
| `systemMaterialEffect` | `SystemMaterialParams` | 6.1.0(23) |

### `ScrollEffectOptions`（`:1304`）

```ts
export declare interface ScrollEffectOptions {
  enableScrollEffect?: boolean;                    // @default true
  scrollEffectType?: ScrollEffectType;             // @default COMMON_BLUR
  enableRefreshOffsetChange?: boolean;             // @default true，6.1.0(23)
  blurEffectiveStartOffset?: LengthMetrics;        // @default vp(0)
}
```

### `ScrollEffectType`（`:721`）

| 值 | 数字 | @since |
| --- | --- | --- |
| `COMMON_BLUR` | 0 | 5.1.0(18) |
| `GRADUAL_BLUR` | 1 | 6.0.0(20) |
| `GRADIENT_BLUR` | 2 | 6.0.0(20) |
| `IMMERSIVE_GRADIENT_BLUR` | 3 | 6.1.0(23) |

### `HdsNavigationBackgroundStyle`（`:1078`）

| 字段 | 类型 | 说明 |
| --- | --- | --- |
| `backgroundColor` | `ResourceColor` | 底色 |
| `maskExtraHeight` | `number` | 默认 32。注释原文：「Actual mask height equals title bar height add maskExtraHeight」 |
| `blurRadius` | `number` | **只在 `GRADIENT_BLUR` 与 `IMMERSIVE_GRADIENT_BLUR` 下生效**，取值 `[0.0, 128.0]`，6.1.0(23) |

### `BlurStrategy`（`:992`，6.0.0(20)）

`ENABLE = 0` / `DISABLE = 1` / `ADAPTIVE = 2`。

> 这条对「阅读器工程里 `backdropBlur` 有 15 处写死 12/16/20」是个直接对照：**官方提供的不是「一个模糊半径参数」，而是「模糊类型 + 策略 + 起始偏移」三件套**。

## 六、编译实测：@since 6.1.0(23) 在 compatibleSdkVersion 6.0.0(20) 下放行

工程 `build-profile.json5` 的 `compatibleSdkVersion` 与 `targetSdkVersion` 都是 `"6.0.0(20)"`。

探针 `entry/src/main/ets/pages/Probe.ets` 写：

```ts
import { HdsTabs, HdsTabsFloatingStyle, hdsMaterial } from '@kit.UIDesignKit';

HdsTabs({ barPosition: BarPosition.End }) { /* 五个 TabContent */ }
  .barHeight(64)
  .barFloatingStyle({
    barSideMargin: 16,
    barBottomMargin: 16,
    adaptToHandedness: true,
    systemMaterialEffect: {
      materialType: hdsMaterial.MaterialType.IMMERSIVE,
      materialLevel: hdsMaterial.MaterialLevel.GENTLE,
    },
  })
```

**结果：`BUILD SUCCESSFUL in 11s 20ms`，7 条 WARN，0 ERROR。**

警告原文模板：

```
The 'barFloatingStyle' API is supported since SDK version 6.1.0(23).
However, the current compatible SDK version is 6.0.0(20).
It is recommended to use apiAvailable to safeguard API compatibility.
```

同样只 WARN 的还有 `hdsMaterial` / `MaterialType` / `IMMERSIVE` / `MaterialLevel` / `GENTLE`。

**结论：不需要抬 `compatibleSdkVersion` 就能用 HDS。** 代价是编译期一堆 WARN，以及运行时在低版本设备上可能不存在（本机 API 26，不受影响）。

> 对照：原生 `Tabs.barFloatingStyle`（@since 26.0.0）在同一个 6.0.0(20) 基线下也照样编译放行，同样只有 WARN。

### 编译期踩过的一个坑

探针 v3 里给 `TitleBarStyleOptions.scrollEffectOpts` 写了 `{ scrollEffectType: ..., enableScrollEffect: true } as object`，编译失败：

```
ERROR: ArkTS Compiler Error
10605038 ArkTS Compiler Error
COMPILE RESULT:FAIL {ERROR:2 WARN:15}
> hvigor ERROR: BUILD FAILED in 8 s 682 ms
```

根因：**`as object` 在 ArkTS 严格模式下不被接受**。改用真实字段名（见第五节 `ScrollEffectOptions`）即可。

## 七、上机实测：模拟器上「看得见」和「看不见」的

### 7.1 运行时材质探测 —— 有确切答案

在 `aboutToAppear` 里调 `hdsMaterial.getSystemMaterialTypes()` 并打到屏幕上：

```
支持材质 = [101]
```

**`101` 就是 `MaterialType.IMMERSIVE`。也就是说这台模拟器只支持「沉浸材质」一种，`ADAPTIVE(100)` 与 `NONE(0)` 不在返回列表里。**

### 7.2 探针 v5/v6：分离变量后，悬浮胶囊与材质都出现了

2026-11-22 06:01–06:08 补测（模拟器空闲，按 [docs/EMULATOR.md](../EMULATOR.md) 先占锁 `lead-hds-probe`）。

上一轮 7.2 的结论「边距 16 看不出效果」是**只测了一个变量组合**得出的，漏了 `barOverlap`。探针 v6 把两个变量拆开做 2x2：

| 变体 | `barOverlap` | `barSideMargin` / `barBottomMargin` | 上机结果 | 截图 |
| --- | --- | --- | --- | --- |
| A | `false` | 16 / 16 | 底栏贴在最底部、全宽、无圆角、无胶囊、无材质 | `docs/screenshots/v6-a.jpeg` |
| B | `true` | 16 / 16 | **出现深棕色圆角胶囊**，贴底，左右各 16 边距 | `docs/screenshots/v6-b.jpeg` |
| C | `false` | 100 / 100 | 底栏仍贴底、**全宽无胶囊**（边距单独不产生胶囊） | `docs/screenshots/v6-c.jpeg` |
| D | `true` | 100 / 100 | **胶囊明显浮起**，左右各 100 边距、距底 100，半透明、透出下方橙色 | `docs/screenshots/v6-d.jpeg` |

**两条硬结论：**

1. **`barOverlap(true)` 是悬浮胶囊出现的前提。** 不给 `barOverlap`，`barFloatingStyle` 的 `barSideMargin` / `barBottomMargin` 只影响底栏内部留白，不会把底栏变成一个浮起来的胶囊（A 与 C 的对比证明：边距从 16 拉到 100，底栏形态不变）。
2. **`IMMERSIVE` 材质确实采样背景色。** 同一份 `systemMaterialEffect` 配置下，胶囊颜色随它下方的内容带变化：

   | 胶囊下方内容 | 胶囊外观 | 截图 |
   | --- | --- | --- |
   | 蓝色带（`#007AFF`） | 深藏青半透明 | `docs/screenshots/hds-v5-v2.jpeg` |
   | 橙色带（`#FF9500`） | 棕橙半透明 | `docs/screenshots/v6-b.jpeg` / `v6-d.jpeg` |

   胶囊不是固定色的遮罩，而是把背景色吸上来再压暗——这就是「液态玻璃 / 沉浸材质」的可观测行为。

### 7.3 对上一轮结论的订正

旧文写「参数生效，但肉眼没变化」。**订正为**：上一轮探针**漏了 `barOverlap`**，所以胶囊根本没生成，看起来才是一条透明全宽文字行。补上 `barOverlap(true)` 后胶囊与材质都可见。

旧文那三条「不能推出的结论」依然成立，且现在有了正面证据：

- 「HDS 不支持悬浮底栏」——**已证伪**：v6 的 B/D 变体给出了胶囊。
- 「模拟器不支持材质」——**已证伪**：胶囊颜色随背景变化。
- 「液态玻璃在鸿蒙上不存在」——**已证伪**。

### 7.4 `HdsTabs` 不自动生成 tab 项（此结论不变）

探针 v1 只写了 `HdsTabs { TabContent... }` 没给 `.tabBar()`，结果底栏区域只剩一条细白横线，五个 tab 文字完全没渲染（截图 `hds1.jpeg`，91,401 字节）。

**HDS 的 `HdsTabs` 不像原生 `Tabs` 那样默认渲染 tabBar，必须显式给 `.tabBar()`。**

### 7.5 踩到的三个 ArkTS 编译坑（都不是 HDS 的问题）

| 报错 | 原因 | 正确写法 |
| --- | --- | --- |
| `10505001 Cannot find name 'HdsTabs'` | `HdsTabs` 不在自动导入范围 | `import { HdsTabs, hdsMaterial } from '@kit.UIDesignKit'` |
| `10605038 Object literal must correspond to some explicitly declared class or interface (arkts-no-untyped-obj-literals)` | 直接把对象字面量塞进 `.barFloatingStyle({...})` | 先声明 `const style: HdsTabsFloatingStyle = {...}; return style;`，再 `.barFloatingStyle(this.floatingStyle())` |
| `Type 'TabsController' is missing the following properties from type 'HdsTabsController': bindScroller, unbindScroller, applyMiniBarStyle, applyHideAnimation, applyShowAnimation` | `HdsTabs` 的 controller 类型不同 | `private controller: HdsTabsController = new HdsTabsController();` |

另：`HdsTabsOptions extends TabsOptions`，只多一个 `controller?: HdsTabsController`（`@hms.hds.hdsBaseComponent.d.ets:5865`）。

### 7.6 仍未验

| 项 | 状态 |
| --- | --- |
| `HdsNavigation.titleBar` 的 `systemMaterialEffect` 上机 | 未做 |
| `ScrollEffectType` 四档（`COMMON_BLUR` / `GRADUAL_BLUR` / `GRADIENT_BLUR` / `IMMERSIVE_GRADIENT_BLUR`）视觉对比 | 未做 |
| `gradientMask` / `miniBar` / `thermoCtrl` / `barOpacity` / `lightColor` 各自的作用 | 未做 |
| 真机（非模拟器）上的材质表现 | 未做，本机没有真机 |
| `MaterialLevel` 四档（`EXQUISITE` / `GENTLE` / `SMOOTH` / `ADAPTIVE`）差异 | 未做，一直用的 `GENTLE` |

## 八、其它 HDS 组件（已提取签名，未上机）

### 8.1 `HdsActionBar`（752 行）

`ActionBarButton`：`width` / `backgroundColor` / `shadowStyle` / `enabled` / `baseIcon` / `altIcon` / `iconFillColor` / `iconSize` / `baseIconSymbolGlyphModifier` / `altIconSymbolGlyphModifier` / `accessibilityText`。
`ActionBarStyle`：`height` / `backgroundBlurStyle` / `backgroundColor` / `innerSpace` / `startSpace` / `endSpace` / `isHorizontal`。
options：`primaryButton` / `startButtons` / `endButtons` / `actionBarStyle` / `isExpand` / `blurStrategy` / `width` / `backgroundColor` / `shadowStyle`。

### 8.2 `HdsSnackBar`（524 行）

`constructor(uiContext: UIContext)`；`show(icon, message, operation, style?)`、`dismiss()`。样式：`backgroundColor` / `backgroundBlurStyle` / `duration` / `isHeightAdaptive` / `blurStrategy` / `theme`。

### 8.3 `HdsListItemCard`（`hdsBaseComponent.d.ets:4819/4976/4995`）

`prefix` 体系：`PrefixImage` / `PrefixIcon` / `PrefixBadge` / `PrefixSwitch` / `PrefixToggleButton` / `PrefixButton` / `PrefixCustomBuilder`。
`suffix` 体系：`SuffixText` / `SuffixImage` / `SuffixLoadingProgress` / `SuffixRadio` / `SuffixCheckbox` / `SuffixSwitch` / `SuffixArrow` / `SuffixBadge` / `SuffixButton` / `SuffixIcon` / `SuffixSubIcon` / `SuffixSelect` / `SuffixToggleButton` / `SuffixBadgeAndArrow` / `SuffixTextAndArrow` / `SuffixArrowIconText` / `SuffixCustomBuilder`。

> 这是**列表项**的官方形态，一套 `prefix + suffix` 组合覆盖了书架行、目录行、设置行的绝大多数形态。阅读器工程里这些全是手写的 `Row { ... }`。

### 8.4 `HdsSideBar`（222 行）

`contentAreaMask` / `isShowSideBar` / `minSideBarWidth` / `maxSideBarWidth` / `minContentWidth` / `sideBarColor` / `contentColor` / `sideBarWidth` / `autoHide` / `isSideBarBlur` / `sideBarPosition` / `onChange` / `sideBarPanelBuilder` / `contentPanelBuilder` / `sideBarContainerType` / `swipeEnabled`(6.1.0(23)) / `scaleContentEnabled`。

### 8.5 `HdsSideMenu`（283 行）

`HdsSideMenuMainItemParam { count, value, itemId, label, action, badge, icon, symbol, hdsSideMenuSubItem }`、`HdsSideMenuMainItem`（`getSideMenuSubItem` / `updateBadge`）、`HdsSideMenuSubItem`。容器参数：`items` / `selectedIndex` / `maxItemTextLines`。

### 8.6 `hdsEffect` 命名空间（`:22-686`）—— 光效

`PressShadowType`（`NONE` / `BLEND_GRADIENT` / `BLEND_WHITE`）、`PointLightSourceType`（`NONE` / `SOFT` / `BRIGHT`）、`PointLightIlluminatedType`（`NONE` / `BORDER` / `CONTENT` / `BORDER_CONTENT` / `DEFAULT_FEATHERING_BORDER = 20`）、`PointLightOptions { color, intensity, height, bloom }`、`EffectType`（`DUAL_EDGE_FLOW_LIGHT = 0` / `UV_BACKGROUND_FLOW_LIGHT = 1`）、`FrameRateType`（15 / 30 / 60）、`EdgeFlowLightParam { startPos, endPos, color }`、`ShaderEffectController`（`play` / `pause` / `resume` / `reverse` / `stop` / `setEffectParams`）。

`class HdsEffectBuilder { pressShadow(type); pointLight(value); shaderEffect(params); buildEffect(): VisualEffect }`。

### 8.7 `HdsVisualComponent`（201 行，6.0.0(20)）

`HdsSceneType.DUAL_EDGE_FLOW_LIGHT_WITH_BACKGROUND_MASK = 0`、`DualEdgeFlowLightWithMaskParam { backgroundMaskColors, firstEdgeFlowLight, secondEdgeFlowLight }`、`class HdsSceneController`（`start` / `pause` / `resume` / `stop` / `setSceneParams`）、`scene(sceneType, controller, callback?, frameRateRange?)`。

### 8.8 `hdsDrawable`（264 行）

`getHdsLayeredIcon` / `getHdsIcon` / `getHdsIcons` / `getHdsLayeredIcons` / `getHdsLayeredIconAsync` / `getHdsIconAsync`。`LayeredIcon { bundleName, layeredDrawableDescriptor }`、`Icon { bundleName, pixelMap }`、`Options { size, hasBorder?, parallelNumber? }`。

### 8.9 `HdsColorPicker`（142 行）

`HdsColorPickerOptions { initialColor, onColorSelected, initialFavoriteColors, onFavoriteColorsUpdate, options }`、`HdsColorPickerTabType`、`circleRadius`、`tabs`。

### 8.10 `MultiWindowEntryInAPP`（`:6084`）

`params { want: Want, ... }`，应用内多窗入口。

### 8.11 `symbolRegister`（36 行）

`registerSymbol(ttfSrc: resourceManager.Resource, jsonSrc: resourceManager.Resource): boolean`。

## 九、`HdsNavigation` / `HdsNavDestination` 的完整方法面

### `HdsNavigationAttribute`（`:2195-2509`）

`titleBar(options?)` / `titleMode` / `toolbarConfiguration` / `hideToolBar` / `hideTitleBar` / `hideBackButton` / `navBarWidth` / `navBarPosition` / `mode(NavigationMode)` / `divider` / `hideNavBar` / `navDestination(builder)` / `navBarWidthRange` / `minContentWidth` / `ignoreLayoutSafeArea` / `systemBarStyle(originalStyle, scrollEffectStyle)` / `recoverable` / `onNavBarStateChange` / `onNavigationModeChange` / `dynamicHideTitleBar` / `bindToScrollable` / `bindToNestedScrollable` / `enableDragBar` / `enableModeChangeAnimation` / `onTitleModeChange` / `customNavContentTransition` / `withTheme` / `splitPlaceholder` / `enableVisibilityLifecycleWithContentCover`。

### `HdsNavDestinationAttribute`（`:2537-2867`）

`titleBar` / `hideTitleBar` / `hideBackButton` / `mode` / `toolbarConfiguration` / `hideToolBar` / `onShown`（两个重载）/ `onHidden`（两个重载）/ `onReady` / `onWillAppear` / `onWillDisappear` / `onWillShow` / `onWillHide` / `ignoreLayoutSafeArea` / `systemBarStyle` / `recoverable` / `dynamicHideTitleBar` / `bindToScrollable` / `bindToNestedScrollable` / `systemTransition` / `customTransition` / `onBackPressed` / `titleMode` / `onActive` / `onInactive` / `withTheme` / `onResult` / `onNewParam`。

### 与原生 `Navigation` 的差异点（值得注意的三条）

1. **`systemBarStyle(originalStyle, scrollEffectStyle)` 是双参**，原生 `Navigation` 是单参。这是「静止态一套样式、滚动后另一套」的直接支持。
2. **`bindToScrollable(Array<Scroller>)` 接数组**，可以同时绑定多个滚动容器（书架横向分组 + 纵向列表）。
3. **`dynamicHideTitleBar(DynamicHideParams)`**，标题栏随滚动动态隐藏 —— 原生侧没有同名 API。

## 十、对阅读器工程的对照（这不是巧合，是缺口）

`N:\HarmonyProjects\legado-with-md3-harmonyos` 的 `entry/src/main/ets` 下：

| 检索项 | 命中 |
| --- | --- |
| `@kit.UIDesignKit` | **0** |
| `Hds` 前缀组件 | **0** |
| `hdsMaterial` | **0** |
| 液态玻璃相关代码 | 只有配置字段与备份映射，**无渲染实现** |
| `backdropBlur` | 26 行命中，其中 **21 处是真实调用**，5 行是注释/文档。真实调用里 **15 处写死数字**（只用 12/16/20 三个值），**6 处读偏好变量**（`components/ReaderSheetShell.ets:61`、`components/TopBar.ets:230`、`pages/Index.ets:12902`、`pages/ReaderPage.ets:8620/8789/8814`） |

具体：`data/ReaderSettingsRepository.ets:326` 注释「0 关闭 / 1 液态玻璃 / 2 雾化（PreferKey.kt:498-502）」；`:335` `readMenuBottomBarLiquidGlassButtons`（上游默认 `false`）；`:381` `readMenuTopBarLiquidGlassButtons`；`:440` `readMenuFloatingIconLiquidGlass`；`:458` 注释原文「只在 API 33+ 的液态玻璃材质下生效，**ArkUI 无对应材质**」。`data/ThemePackageRepository.ets:92` `useFloatingBottomBarLiquidGlass`。

**`ReaderSettingsRepository.ets:458` 那句注释是错的**：本机 ArkUI/HDS 有对应材质（`hdsMaterial.MaterialType.IMMERSIVE`，6.1.0(23)），只是阅读器工程没接。写任务书时可以直接引用这条对照。

## 十一、明确不能声称的事

1. **不能写「液态玻璃已在真机上验证」**。已验证的只有模拟器（API 26 模拟器镜像）。真机上的材质表现本机无法验证——没有真机。
2. **不能把「胶囊可见」等同于「材质完整实现」**。已观测到的是「半透明圆角胶囊 + 颜色随背景变化」这一层；色散、折射、模糊半径这些更细的材质特征，本文没有测量手段，也没有测量。
3. **不能写「模拟器不支持 HDS」**。' + BT + 'getSystemMaterialTypes()' + BT + ' 返回 ' + BT + '[101]' + BT + ' 是正面证据，胶囊也真的画出来了。
4. **不能写「HDS 是官方设计规范」**。它是 SDK 里的一套组件库 + 材质 API，有没有配套的设计规范文档，本文没查证。
5. **不能把 ' + BT + 'MaterialType.IMMERSIVE' + BT + ' 等同于「液态玻璃」写死**。官方声明文件里没有「liquid glass」这个词，只有 ' + BT + 'IMMERSIVE' + BT + '。这个对应关系是**推断**，依据是语义与消费点位置，不是官方命名。
6. **不能写「阅读器工程的液态玻璃设置项能生效」**。它是 ' + BT + 'PreferKey' + BT + ' 的移植，没有渲染消费者。

## 十二、下一步该验什么（按信息价值排序）

| 序 | 要验的 | 为什么 | 怎么验 | 状态 |
| --- | --- | --- | --- | --- |
| 1 | ' + BT + 'barFloatingStyle' + BT + ' 到底能不能出胶囊 | 决定「悬浮底栏」这条路走不走得通 | 探针 v6，2x2 分离 ' + BT + 'barOverlap' + BT + ' 与边距 | **已完成**（见 7.2） |
| 2 | ' + BT + 'HdsNavigation.titleBar({ systemMaterialEffect })' + BT + ' 在顶栏的效果 | 顶栏材质是第二个消费点 | 探针页换成 ' + BT + 'HdsNavigation' + BT + '，配长列表滚动 | 未做 |
| 3 | ' + BT + 'ScrollEffectType' + BT + ' 四档的视觉差别 | 决定顶栏滚动模糊用哪档 | 同页放长列表，四档各截一张 | 未做 |
| 4 | ' + BT + 'gradientMask' + BT + ' / ' + BT + 'miniBar' + BT + ' / ' + BT + 'barOpacity' + BT + ' / ' + BT + 'lightColor' + BT + ' / ' + BT + 'thermoCtrl' + BT + ' 各自的作用 | 胶囊形态的其余可调项 | 一次一个变量，同法 2x2 | 未做 |
| 5 | ' + BT + 'MaterialLevel' + BT + ' 四档（EXQUISITE/GENTLE/SMOOTH/ADAPTIVE）的差别 | 决定材质强度用哪档 | 固定背景，四档各截一张 | 未做 |
| 6 | ' + BT + 'HdsListItemCard' + BT + ' 的 ' + BT + 'prefix/suffix' + BT + ' 覆盖度 | 决定书架行能不能直接用官方组件 | 写一页对照 | 未做 |
| 7 | 真机（非模拟器）上同样代码的效果 | 模拟器可能不渲染色散/折射 | 需要真机，本机没有 | 未做 |

## 附：本文所有结论的复跑入口

```bash
SDK='/d/Program Files/Huawei/DevEco Studio/sdk/default'

# 1. HDS 文件清单
ls -la "$SDK/hms/ets/api/" | grep -i hds

# 2. 材质枚举
grep -n 'enum MaterialType\|enum MaterialLevel\|getSystemMaterialTypes' "$SDK/hms/ets/api/@hms.hds.hdsMaterial.d.ets"

# 3. 悬浮底栏
grep -n 'barFloatingStyle\|interface HdsTabsFloatingStyle\|systemMaterialEffect' "$SDK/hms/ets/api/@hms.hds.hdsBaseComponent.d.ets"

# 4. 版本分布
python -c "import json;d=json.load(open(r'$SDK/hms/ets/api/device-define/api-version/UIDesignKit.json'));print(len(d))"

# 5. 阅读器工程有没有用过 HDS
grep -rn 'UIDesignKit\|hdsMaterial\|HdsTabs' /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets | wc -l
```

---

实测时间 2026-11-22 05:55（SDK 取证）／2026-11-22 06:08（探针 v6 上机判读）。本文数字全部来自上述命令或本文正文标注的编译/上机记录。**凡是推断都标了「推断」或「待查」。**
