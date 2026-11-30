# HDS 官方文档取证（HdsTabs / 悬浮页签 / 沉浸光感 / hdsMaterial / BottomTabBarStyle）

> 取证时间：2026-11-22 13:20（Asia/Shanghai）
> 来源：华为开发者联盟官方文档的 markdown 镜像仓 [liasica/harmonyos-skills](https://github.com/liasica/harmonyos-skills)
> 原文 URL 与 doc_updated_at 逐条列在下面各节，**数值一律以官方文档为准，本文件只是搬运**
> 用途：给 T9（HDS 五 tab 主壳）提供可引用的官方口径。SDK 声明级取证另见 [HDS-CAPABILITY.md](HDS-CAPABILITY.md)

---

## 零、四份原文的出处

| 文档 | 原文 URL | doc_updated_at | 抓取时 content_hash 前缀 |
| --- | --- | --- | --- |
| HdsTabs (底部页签) | https://developer.huawei.com/consumer/cn/doc/harmonyos-references/ui-design-hdstabs | 2026-11-11 | sha256:6f9d2a25d62a1afe |
| 设置页签栏的悬浮样式 | https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/ui-design-hds-tabs-bar-floating | 2026-07-28 | sha256:6489ff3a5411d1ab |
| 沉浸光感 | https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/ui-design-hds-component-material | 2026-09-09 | sha256:63ad2974b1579b1d |
| hdsMaterial | https://developer.huawei.com/consumer/cn/doc/harmonyos-references/ui-design-hdsmaterial | 2026-08-29 | sha256:3a2cf3fe7f39418f |
| BottomTabBarStyle / TabBarSymbol | https://developer.huawei.com/consumer/cn/doc/harmonyos-references/ts-container-tabcontent | — | — |

```
# 复跑（Git Bash）
curl -sL "https://raw.githubusercontent.com/liasica/harmonyos-skills/master/harmonyos/references/harmonyos-references/ui-design-hdstabs.md" \
  | sed 's/<[^>]*>//g' | head -100
```

---

## 一、HdsTabs 的三条硬约束（不满足就只是普通 Tabs）

1. **悬浮页签**必须同时满足：`barPosition(BarPosition.End)` + `vertical(false)` + `barOverlap(true)` + `barFloatingStyle({...})`。
2. **悬浮样式只接受两种 tabBar**：`BottomTabBarStyle`（底部标签栏样式）或 `CustomBuilder`（自定义构建器）。传字符串 / `SubTabBarStyle` 不成立。
3. **渐变模糊**（`barBackgroundStyle`）还额外要求：去掉 TabBar 节点默认模糊，即 `barBackgroundBlurStyle(BlurStyle.NONE)`。

原文（悬浮样式文档「约束条件」节）逐条：
> 1. 布局位置：设置 barPosition 为 BarPosition.End 且 vertical 为 false，使页签栏置于容器底部。
> 2. 层级叠加：设置 barOverlap 为 true，使 TabBar 悬浮于 TabContent。
> 3. 样式限制，当前仅支持以下样式配置：BottomTabBarStyle（底部标签栏样式）、CustomBuilder（自定义构建器）

---

## 二、HdsTabs 属性默认值（官方口径，不是 SDK 声明）

| 属性 | 默认值 | 备注 |
| --- | --- | --- |
| `vertical` | false | 横向 Tabs。设 height 为 auto 时高度自适应 |
| `barPosition` | BarPosition.Start | 悬浮页签必须改 End |
| `scrollable` | true | 是否可滑动切页 |
| `barWidth` | vertical=false → **HdsTabs 组件宽度**；vertical=true → **96vp** | 设值 <0 或 >Tabs 宽度时按默认值 |
| `barHeight` | vertical=false → **48vp**；vertical=true → HdsTabs 高度；**悬浮样式 → 56vp** | 'auto' 仅横向有效 |
| `animationDuration` | 存在 BottomTabBarStyle 时 **0**；全部非 BottomTabBarStyle 时 **300** | 单位 ms |
| `barOverlap` | false | **设 true 时会把 barBackgroundBlurStyle 默认值改成 BlurStyle.COMPONENT_THICK** |
| `barBackgroundColor` | Color.Transparent | |
| `barBackgroundStyle` | 浅色 `#CCFFFFFF` / 深色 `#CC000000`；高度 = TabBar 高度 + **32vp** | 需 barOverlap(true) 且默认模糊置 NONE |
| `divider` | mode = **DividerMode.FOLLOW_SCROLL**；style = `{strokeWidth:'1px', color:'#33000000'}` | 跟手渐变依赖 `controller.bindScroller(index, scroller)` |
| `cachedMaxCount(count, mode)` | mode = **TabsCacheMode.CACHE_BOTH_SIDE** | count ≥ 0 |

`barMode` 取值 = `ExtendBarMode | BarMode`。`ExtendBarMode.HALF_SCREEN_FIXED = 100` 的三个附加条件（原文）：
> 1. 依赖页签位于侧边栏，vertical 设置为 true。2. 依赖页签使用 BottomTabBarStyle 样式。3. 所有页签总高度之和为 HdsTabs 组件高度的四分之一，且处在二分之一屏的居中位置。

---

## 三、HdsTabsFloatingStyle —— 11 个字段与全部默认值

**起始版本 6.1.0(23)。** 官方文档比 SDK 声明多一个 `barBackgroundColor`（26.0.1）。

| 字段 | 类型 | 默认值（官方原文） |
| --- | --- | --- |
| `barWidth` | HdsBarWidthRangeOptions | 页签数 ≤3 且 HdsTabs 宽 <600vp → `76vp × 页签数 + 8vp`；宽 ≥600vp → `80vp × 页签数 + 8vp`；**页签数 ≥4 → 最大宽度不超过 328vp** |
| `barSideMargin` | Length（不支持百分比） | HdsTabs 宽 <600vp → **16vp**；600–840vp → **24vp**；>840vp → **32vp** |
| `barBottomMargin` | Length（不支持百分比） | **0vp** |
| `gradientMask` | HdsTabsBackgroundStyle | 浅色 **`#CCF1F3F5`** / 深色 **`#99000000`**；高度 = 页签栏默认高度 + **16vp**；**不可设为 0** |
| `miniBar` | HdsTabsMiniBar | undefined（没有迷你栏） |
| `adaptToHandedness` | boolean | **false**。左右手跟手依赖底层硬件，部分历史设备不支持 |
| `lightColor` | ResourceColor | 深色 **`#33E5E5E5`** / 浅色 **`#33FFFFFF`** |
| `barOpacity` | number | **1**，取值 [0,1] |
| `thermoCtrl` | boolean | **false**（开启后由系统温控接管样式） |
| `systemMaterialEffect` | SystemMaterialParams | undefined（没有新材质） |
| `barBackgroundColor` | ResourceColor | 迷你栏与页签栏背景色，**起始版本 26.0.1** |

### HdsBarWidthRangeOptions 的三档判据（官方原文）

| 字段 | 生效条件（原文） |
| --- | --- |
| `smallWidth` | HdsTabs 宽度 **小于 440vp** |
| `mediumWidth` | 宽度在 **440–600vp** 之间，**或**宽度在 600–840vp 之间且**高宽比小于 0.8** |
| `largeWidth` | 宽度 **大于 840vp**，**或**宽度在 600–840vp 之间且**高宽比大于 0.8** |

三档都不支持百分比单位。迷你栏最大宽度同样不超过 **328vp**。

### HdsTabsMiniBar 的 11 个字段

`miniBarBuilder`（必填，CustomBuilder | ComponentContent）、`miniBarWidth`、`miniBarStyle`（**仅 HdsTabs 宽度 <600vp 时生效**；首次创建默认折叠，宽度 >600vp 则默认展开）、`onBarStyleChange`、`onMiniBarAnimationStart`、`onMiniBarAnimationEnd`、`onTabBarAnimationStart`、`enableMiniBarBackground`（默认 true）、`enableMiniBarClip`（默认 true）、`barLayoutMode`（6.1.1(24)）。

原文关于左右布局的三条特殊行为：
> 若 HdsTabs 组件宽度小于 440vp，且出现「迷你栏展开、页签栏折叠」或「迷你栏折叠、页签栏展开」的情况，页签栏和迷你栏将整体底部居中显示。
> 若 HdsTabs 组件宽度在 440vp–600vp 之间，且出现上述情况，展开的页签栏或迷你栏将底部居中显示。
> 若 HdsTabs 组件宽度大于 600vp，且出现页签栏和迷你栏同时展开的情况，页签栏和迷你栏将整体底部居中显示。

### 回调与更新模式

`HdsTabsBarChangeMode`：`NORMAL = 0`（屏幕尺寸更新触发）/ `USER_CLICK = 1`（用户点击折叠的迷你栏或页签栏触发）/ `APP_TRIGGER = 2`（应用通过控制器触发）。
`BarStyleChangeCallback = (miniBarStyle, tabBarStyle, miniBarWidth, tabBarWidth, mode) => void`
`MiniBarAnimationStartCallback = (style, width) => void`（width 是**动效结束时的宽度**）
`TabBarAnimationStartCallback = (style, width) => void`

### 控制器

`HdsTabsController extends TabsController`，一个控制器**不能**控制多个 HdsTabs。
- `bindScroller(value: number, scroller: Scroller, parentScroller?: Scroller)` —— 把页签索引绑到内容区滚动组件，跟手分割线依赖它
- `unbindScroller(scroller)`
- `applyMiniBarStyle(style: HdsBarStyle)`（6.1.0(23)）
- `applyHideAnimation(mode: HdsAnimationMode)` / `applyShowAnimation(mode)`（6.1.0(23)）

### 事件

`onChange`（切换后下标）/ `onAnimationStart`（animationDuration 为 0 时不触发）/ `onContentWillChange`（五个触发条件，返回是否拦截）/ `onTabBarClick` / `onSelected` / `onUnselected`（后两个 6.1.0(23)）。

### 另外两个不在 Core 里的东西

- `bleedIconStyle(builder: CustomTabBuilder): void`，**@Builder 装饰器**，系统能力是 `SystemCapability.UIDesign.HDSPattern.Standard`（**不是 Core**），在 TabContent 上设置自定义出血图标。
- `HdsTabsModifier`（6.1.0(23)）继承 `HdsTabsAttribute`，提供 `applyNormalAttribute?(instance: HdsTabsAttribute)`。

### 导入

**6.0.1(21) 及之前**：`import { HdsTabs, HdsTabsAttribute, HdsTabsController, bleedIconStyle, CustomTabBuilder } from '@kit.UIDesignKit'`（不手动导入 HdsTabsAttribute 会编译报错）。
**6.0.2(22) 及之后**：工具链自动导入，手写 `HdsTabsAttribute` 会置灰，删掉也无影响。

---

## 四、沉浸光感（6.1.0(23)）：官方给的是两套姿势

原文抬头：
> 从 6.1.0(23) 版本开始，新增支持 HDS 组件的沉浸光感材质能力。
> - **HDS 导航**：通过设置 TitleBarStyleOptions 的 systemMaterialEffect 参数，可为标题栏按钮设置沉浸光感视效。
> - **HDS 底部页签**：通过设置 HdsTabsFloatingStyle 的 systemMaterialEffect 参数，可为底部页签设置沉浸光感视效。

**消费点只有这两处** —— 与 SDK 声明取证一致。

### 姿势 A：系统自适应（官方推荐）

```typescript
.barFloatingStyle({
  barBottomMargin: 28,
  systemMaterialEffect: {
    materialType: hdsMaterial.MaterialType.ADAPTIVE,
    materialLevel: hdsMaterial.MaterialLevel.ADAPTIVE
  }
})
```
原文：「推荐使用系统自适应的沉浸光感效果，系统会根据当前设备的算力动态调整组件的材质效果，实现性能与显示效果的最佳平衡体验。」

### 姿势 B：自定义（先查能力再选等级）

```typescript
aboutToAppear(): void {
  let materialTypes: Array<hdsMaterial.MaterialType> = hdsMaterial.getSystemMaterialTypes();
  if (materialTypes.indexOf(hdsMaterial.MaterialType.IMMERSIVE) >= 0) {
    this.customMaterialLevel = hdsMaterial.MaterialLevel.EXQUISITE;
  }
}
```
原文两条判定：
> 1. 如果查询结果显示当前设备支持 IMMERSIVE 材质类型，可选用 EXQUISITE 或 GENTLE 效果。
> 2. 如果查询结果显示当前设备不支持 IMMERSIVE 材质类型，则建议使用 SMOOTH 效果，以降低卡顿和发热风险，保障用户体验。

**注意官方示例里材质类型写的是 `MaterialType.ADAPTIVE`、等级才换** —— 不是把类型换成 IMMERSIVE。

### 官方示例的完整骨架（照抄这一份最省事）

```typescript
HdsNavigation() {
  HdsTabs({ controller: this.controller }) {
    ForEach(MENU_CONFIG, (item: MenuItem) => {
      TabContent() {
        Stack() {
          Scroll(this.scrollerForScroll) { Column() { ... } }
        }
        .clipContent(ContentClipMode.SAFE_AREA)
        .height('100%')
      }
      .tabBar(new BottomTabBarStyle({
        normal: item.symbolGlyph, selected: item.symbolGlyph1
      }, item.label))
    })
  }
  .barOverlap(true)
  .vertical(false)
  .barPosition(BarPosition.End)
  .barFloatingStyle({ ... })
}
.mode(NavigationMode.Stack)
.titleBar({ content: {...}, style: {...}, avoidLayoutSafeArea: false, enableComponentSafeArea: false })
.bindToScrollable([this.scrollerForScroll])
.hideBackButton(false)
.titleMode(HdsNavigationTitleMode.MINI)
.ignoreLayoutSafeArea([LayoutSafeAreaType.SYSTEM], [LayoutSafeAreaEdge.TOP, LayoutSafeAreaEdge.BOTTOM])
```
**注意 `.bindToScrollable([scroller])`** —— 标题栏的滚动联动（gradient blur）靠它，光给 HdsTabs 绑 scroller 不够。

### 悬浮样式的官方数值（示例里写死的）

```typescript
.barFloatingStyle({
  barWidth: { smallWidth: 200, mediumWidth: 300, largeWidth: 400 },
  barBottomMargin: 28,
  gradientMask: { maskColor: '#66F1F3F5', maskHeight: 92 },
  systemMaterialEffect: {
    materialType: hdsMaterial.MaterialType.IMMERSIVE,
    materialLevel: hdsMaterial.MaterialLevel.ADAPTIVE
  },
  miniBar: { miniBarBuilder: () => this.miniBarBuilder() }
})
```
**这是示例值不是规范值**：200/300/400 对应的是 3 个页签；gradientMask 92 = 56(悬浮栏默认高) + 36。

---

## 五、hdsMaterial 枚举（逐字）

导入：`import { hdsMaterial } from '@kit.UIDesignKit';`，起始版本 6.1.0(23)。

`MaterialType`：**NONE = 0**（无材质效果）/ **ADAPTIVE = 100**（自适应系统材质，**默认为沉浸式材质**）/ **IMMERSIVE = 101**（沉浸式材质，新材质）。

`MaterialLevel`：**EXQUISITE = 0**（精美，性能开销更多）/ **GENTLE = 1**（轻柔）/ **SMOOTH = 2**（流畅，性能开销较少）/ **ADAPTIVE = 10**（材质生效策略由系统决定）。

`getSystemMaterialTypes(): Array<MaterialType>` —— 「获取设备支持的所有材质类型」，**支持在 ArkTS 卡片中使用**，要 try/catch 接 `BusinessError`。

---

## 六、BottomTabBarStyle 与 TabBarSymbol（图标是 SymbolGlyph 双态）

`constructor(icon: ResourceStr | TabBarSymbol, text: ResourceStr)`；静态版 `BottomTabBarStyle.of(...)`（API 10）。
如果 icon 用 svg 格式图源，**必须删掉 svg 内置的宽高属性**，否则图标大小跟随 svg 自身宽高。

`TabBarSymbol`（API 12）：
| 字段 | 类型 | 必填 | 默认值（原文） |
| --- | --- | --- | --- |
| `normal` | SymbolGlyphModifier | 是 | `fontColor: #66182431`、`renderingStrategy: MULTIPLE_OPACITY`、`fontSize: 24vp` |
| `selected` | SymbolGlyphModifier | 否 | `fontColor: #ff007dff`、同 `MULTIPLE_OPACITY`、`24vp` |

链式方法：`padding`（默认 `{left:4, right:4, top:0, bottom:0}`，支持 LocalizedPadding 镜像）、`verticalAlign`（默认 Center）、`layoutMode`（默认 **VERTICAL**，即图标在上文字在下）、`symmetricExtensible`（默认 false）、`labelStyle`、`id`（API 11）、`iconStyle`（API 12）。

**layoutMode 默认是竖向（图标上、文字下）** —— 横向排列要显式 `.layoutMode(LayoutMode.HORIZONTAL)`。

### 官方示例用的系统资源键

- 选中 / 未选中图标色：`$r('sys.color.ohos_id_color_activated')` / `$r('sys.color.ohos_id_color_bottom_tab_icon_off')`
- 辅助色：`$r('sys.color.ohos_id_color_bottom_tab_icon_auxcolor_off02')` / `$r('sys.color.ohos_id_color_primary_contrary')`
- 交互：`$r('sys.color.ohos_id_color_hover')` / `$r('sys.color.ohos_id_color_click_effect')`
- 图标：`sys.symbol.*`（如 `sys.symbol.alarm_fill_1`）+ `SymbolRenderingStrategy.MULTIPLE_COLOR`

---

## 七、`tabBarVisibility`（26.0.1，基线 6.0.0(20) 不可用）

`tabBarVisibility(visibility: TabVisibility, displayMode?: TabBarDisplayMode)` —— 起始版本 **26.0.1**，比本项目基线高两个大版本。要做「隐藏某个页签」，底线方案是用 ForEach 按列表生成 TabContent（见 qingye-reader 的取证与 T2 的三条注释），**不要靠这个 API**。

---

## 八、不能声称的六件事

1. **不能把示例值当规范值。** 200/300/400、28、92 是官方示例挑的一组数，官方未声明它们等于设计规范。
2. **不能写「沉浸光感 = 液态玻璃」。** 官方术语是「沉浸光感 / 沉浸式材质」，`IMMERSIVE` 是其中一种材质类型；液态玻璃是另一套（iOS 口径）。
3. **不能写「HDS 是华为官方设计规范文档」。** 它是 SDK 组件库 + 使用指南，规则等级见 [HDS-CAPABILITY.md](HDS-CAPABILITY.md) 与 harmonyos-design skill 的 H1–H4 分级。
4. **不能写「模拟器不支持沉浸光感」。** 已上机实测 `getSystemMaterialTypes()` 在模拟器返回 `[101]`，材质确实采样背景（见 [HDS-CAPABILITY.md](HDS-CAPABILITY.md) 上机对照表）。
5. **不能写「PC/2in1 也能直接调」。** 官方原文：`SystemMaterialParams` 在 `Phone、Tablet` 可正常调用，**PC/2in1 需先调 `getSystemMaterialTypes()`**；TV 无效果。
6. **不能写「barFloatingStyle 能挂到任意组件」。** 它只存在于 `HdsTabsAttribute`；NavDestination 侧零命中（见 [HDS-CAPABILITY.md](HDS-CAPABILITY.md)）。

---

## 九、复跑命令

```bash
# 官方文档镜像（Git Bash / Linux）
B=https://raw.githubusercontent.com/liasica/harmonyos-skills/master/harmonyos/references
curl -sL "$B/harmonyos-references/ui-design-hdstabs.md"                 | sed 's/<[^>]*>//g' > /tmp/hdstabs.md
curl -sL "$B/harmonyos-guides/ui-design-hds-tabs-bar-floating.md"       | sed 's/<[^>]*>//g' > /tmp/floating.md
curl -sL "$B/harmonyos-guides/ui-design-hds-component-material.md"      | sed 's/<[^>]*>//g' > /tmp/material.md
curl -sL "$B/harmonyos-references/ui-design-hdsmaterial.md"             | sed 's/<[^>]*>//g' > /tmp/hdsmaterial.md
wc -l /tmp/hdstabs.md /tmp/floating.md /tmp/material.md /tmp/hdsmaterial.md

# SDK 声明级交叉核对
SDK="/d/Program Files/Huawei/DevEco Studio/sdk/default/hms/ets/api"
grep -n "barFloatingStyle\|HdsTabsFloatingStyle\|HdsBarWidthRangeOptions" "$SDK/@hms.hds.hdsBaseComponent.d.ets" | head
```
