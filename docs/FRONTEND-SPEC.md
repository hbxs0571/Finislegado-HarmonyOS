# Finislegado 前端构建规范

> 项目：**Finislegado-HarmonyOS（末页）**
> 用途：把「这个前端到底按什么规矩搭起来的」写成可照抄的条款。**依据是已经跑在模拟器上的五个一级界面**（首页、书架、发现、订阅、我的）**加两个二级页**（搜索页、设置页），不是设想。
> 与 [CODE-CONVENTIONS.md](CODE-CONVENTIONS.md) 的分工：那份管**编码规约**（命名、禁 `any`、构建命令、文档写作、证据纪律）；本份管**界面构建**（页面骨架、材质、浮层、坐标、卡片、视觉值、滚动驱动）。
> 最后核对：2026-11-27 16:30（Asia/Shanghai）。

---

## 最高说明：动手之前先查，别拿错的开始试错

**这一条优先于本文件其余全部条款。其余条款是「答案长什么样」，这一条是「怎么找到答案」。**

实现任何界面行为之前，按下面三步顺序查，**查到就停，不要跳步**：

| 顺序 | 查什么 | 具体位置 |
| --- | --- | --- |
| ① | **本仓现有实现** | `entry/src/main/ets/` 下的七个参照页（五个一级界面 + 搜索页 + 设置页）与 `components/`。同一个问题很可能已经解决过一次 |
| ② | **鸿蒙官方源码** | ① **DevEco SDK 声明文件** `D:\Program Files\Huawei\DevEco Studio\sdk\default\openharmony\ets\`——平台能力边界（某属性存不存在、某字段有没有、`@since` 是几），如 `component/common.d.ts`；② **官方应用源码** `openharmony/applications_notes`（备忘录系统应用，Apache-2.0，30 个 `.ets`）与 `code/UI/Immersive` 沉浸式案例——官方在鸿蒙上**怎么组织一个真实应用**；③ **官方文档** `developer.huawei.com/consumer/cn/doc/harmonyos-references/` |
| ③ | **上网搜** | 公开技术资料（官方文档之外的博客、Issue、示例仓库） |

**「官方源码」指鸿蒙官方，不是 `legado-with-MD3`。** 这两条线不能混（分工见项目 `AGENTS.md` 0.7.5）：

| 线 | 供什么 | 不供什么 |
| --- | --- | --- |
| `legado-with-MD3`（Android 原版） | **信息架构与行为语义**：有哪些页面、每页显示什么、点了发生什么、文案原文 | **不是官方源码**，不能当「鸿蒙官方怎么做」的证据；也不能当 ArkTS 写法参考（Kotlin/Compose 搬不成 ArkUI） |
| 鸿蒙官方源码与 SDK | 平台能力边界、官方应用的工程组织与做法 | 不供阅读器的信息架构（官方没有阅读器） |

**禁止的做法**：凭直觉先写一版、上机发现不对、再调参数试第二轮第三轮。那不是调试，是用错的起点换时间。

**这条规矩是拿真实代价换来的**：书架页底部面板「最后一行被屏幕底边裁掉」，先是自绘遮罩贴底、手凑 `padding`/`margin`/`offset`/占位行四种手段，连试多轮，量出「位移 = 占位高度 − 42px」这种荒谬规律，仍然没解决。最后按上面顺序查：① 发现 `ThemeConfigPage.ets:322` 与 `MyPage.ets:166` 早就用 `bindSheet` 做过浮层；② 读 `common.d.ts:11753` 的 `SheetOptions` 全文，确认**它根本没有安全区字段**——因为系统半模态自己避让。改完一轮就过。三种手凑手段全部作废。

**推论（写实现时同样适用）**：

- 遇到「效果不对」，先问「这个效果在系统里有没有现成承载组件」，而不是先问「我该加多少间距」。
- 平台做不到的事，要能指到 SDK 声明文件的**具体行**（见 `CODE-CONVENTIONS.md` 6.3）。指不出来就是没查清。
- 本文件写的都是**已经跑通的写法**。照抄本文件，属于走第 ① 步。

---

## 零、基线快照

写规范前先把被测对象量清楚。以下数字全部实测，复跑命令见第十三节。

| 项 | 值 | 口径 |
| --- | --- | --- |
| `.ets` 源文件 | **38 个 / 15,700 行** | 换行符计数（`wc -l` 口径）；不含 `*.ets.bak-*` 两个备份文件 |
| 有效代码行 | 12,337 | 剔除空行与注释后 |
| `pages/` | 9 个 / 11,323 行 | 同上 |
| `components/` | 11 个 / 1,609 行 | 同上 |
| `mock/` | 7 个 / 1,645 行 | 同上 |
| `model/` | 7 个 / 768 行 | 同上 |
| `theme/` | 2 个 / 212 行 | 同上 |
| `entryability/` | 1 个 / 108 行 | 同上 |
| `util/` | 1 个 / 35 行 | 同上 |

> **口径陷阱（已踩过）**：不能写 `len(text.split(chr(10)))`。末尾有换行符时 `split` 会产生一个空串、末尾无换行符时最后一段也被算作一行，**每个文件都多算 1 行**，35 个文件凭空多出 35 行。第一版基线因此报成 13,047，比真值多 35。
>
> 本项目统一用 `wc -l` 口径（数换行符个数），与 [../AGENTS.md](../AGENTS.md) 顶部状态段一致。代价是有 3 个文件末尾没换行符，`wc -l` 会漏数它们的最后一行：`Index.ets`（579 / 文本 580）、`MyPage.ets`（927 / 928）、`ThemeConfigPage.ets`（1,520 / 1,521）。**按文本行数算总计是 15,703，按 `wc -l` 是 15,700**——引用数字时必须写明是哪一个口径。

八个参照页的体量（括号内为剔除空行注释后的有效行）：

| 界面 | 文件 | 行数 |
| --- | --- | --- |
| 书架 | `entry/src/main/ets/pages/BookshelfPage.ets` | 2,097（1,631） |
| 阅读记录（二级） | `entry/src/main/ets/pages/ReadRecordPage.ets` | 1,951（1,485） |
| 搜索（二级） | `entry/src/main/ets/pages/SearchPage.ets` | 1,569（1,285） |
| 设置（二级） | `entry/src/main/ets/pages/ThemeConfigPage.ets` | 1,520（1,282） |
| 首页 | `entry/src/main/ets/pages/HomePage.ets` | 1,021（854） |
| 发现 | `entry/src/main/ets/pages/DiscoverPage.ets` | 940（679） |
| 我的 | `entry/src/main/ets/pages/MyPage.ets` | 927（729） |
| 订阅 | `entry/src/main/ets/pages/RssPage.ets` | 719（572） |
| 主壳 | `entry/src/main/ets/pages/Index.ets` | 579（396） |

关键 API 用量（这决定规范怎么写才不是空话）：

| 用法 | 处数 | 说明 |
| --- | --- | --- |
| `systemMaterial(new uiMaterial.ImmersiveMaterial` | 26 | 全部玻璃控件（顶栏圆按钮、胶囊、编辑态动作按钮） |
| `.bindSheet(` | 6 | 全部底部面板 |
| `@Builder` | 152 | 页面内所有可复用片段 |
| `@State` | 177 | 状态主力 |
| `@Prop` | 42 | 只用于向子组件传值 |
| `@Watch` | **2** | `BookshelfPage.ets:92`（浮层→页签栏联动）、`components/GoalRing.ets:21`（比例变化重绘） |
| `@StorageProp(` | 8 | 七页取 `safeAreaTop` |
| `ForEach(` | 58 | **全部带 keyGenerator**（0 处缺） |
| `HdsNavigation(` | 10 | 含书架页双层、我的页设置浮窗一层 |
| `.bindToScrollable(` | 10 | 每个产生模糊的 HdsNavigation 各一次 |
| `.ignoreLayoutSafeArea(` | 11 | 页面骨架 + 我的页设置浮窗 |
| `.onWillScroll(` | **7** | 滚动驱动统一入口，见 2.6；`onDidScroll` 已全部替换（0 处） |
| `ScrollSource.EDGE_EFFECT` | 7 | 回弹过滤，与上一条一一对应 |
| `.fadingEdge(` | 2 | 横向胶囊行右端渐隐 |
| `.hitTestBehavior(` | 3 | 透明层手势穿透 |
| `.position(` | 4 | Stack 子组件定位（`.align()` 在 Stack 里不生效，见 5.7） |
| `.accessibilityText(` | 62 | 图标按钮全覆盖 |
| `: any` / `as any` / `: unknown` | **0** | 一条都没有 |
| `.fontSize(裸数字)` | 81 | **超标项**，见 12.1 |
| 硬编码十六进制色 | 50 行 | 已排除注释与色板数据行；其中 10 行在 `EntryAbility.ets`（系统栏色，无资源入口），8 行在 `ReadRecordPage.ets`（日历热力档位），见 12.2 |
| `$r('sys.color.*')` 直接引用 | 463 | 含 `Tokens.ets` 内的 7 处 |
| `Palette.*` 引用 | 18 | 只剩主壳与四个早期组件，见 7.2 |
| `Canvas(` | 1 | `GoalRing`（半圆弧），见 5.8 |
| `Shape(` | **0** | 圆弧从 `Shape`+`Path` 迁到 `Canvas` 后归零，原因见 5.8 |

> **这张表的作用**：规范里每一条「必须」都对应上表某个真实存在的用法；每一条「超标」都在第十二节挂号，不假装已清零。

---

## 一、页面骨架

### 1.1 页面一定是「三段式」

所有一级页与二级页的 `build()` 都长这样，没有例外：

```text
build() {
  Stack({ alignContent: Alignment.Top }) {      // ① 外层 Stack：给自绘层留位
    HdsNavigation() {                            // ② 系统导航壳：顶栏材质 + 滚动模糊
      Scroll(this.scroller) {                    // ③ 唯一滚动容器
        Column() { ... }                         //    内容
      }
    }
    if (...) { this.dialogLayer() }              // ④ 自绘对话框层（可选）
  }
}
```

- ① `Stack` 承载「自绘对话框」。**即使没有对话框也保留它**——五个一级页里发现页、订阅页都没有自绘对话框，但 `Stack` 仍在，因为它同时是「顶栏自绘层叠在内容之上」的容器（书架页 `titleStack()` 就叠在这一层）。省掉后不许再往里加别的东西。
- ② `HdsNavigation` 必须包住滚动容器，否则 `bindToScrollable` 找不到滚动源。
- ③ **一个页面只有一个滚动容器**。列表不用 `List` 套在 `Scroll` 里——书架页用 `Grid`/`List` 直接当滚动容器并把它绑给 `bindToScrollable`，其余六页用 `Scroll`。
- ④ 自绘对话框（`AppAlertDialog` 类）放在 `Stack` 里、`HdsNavigation` **之外**。原因见 4.4。

**五个一级页的形态差异**（其余骨架一致）：

| 界面 | 滚动容器 | `titleMode` | 顶栏形态 | 浮层 |
| --- | --- | --- | --- | --- |
| 首页 | `Scroll` | FULL | 单层，标题行 + 2 个玻璃圆按钮 | 1 个 `bindSheet` + 2 个对话框 |
| 书架 | `Grid` / `List` | 外层 FULL + 内层 MINI | **双层**（见 1.6） | 1 个 `bindSheet`（内部 12 态）+ 对话框 |
| 发现 | `Scroll` | FULL | 单层，**折叠顶栏**（见 1.4 第三种） | 无 `bindSheet`，1 个对话框 |
| 订阅 | `Scroll` | FULL | 单层，标题行 + 2 个入口胶囊 | 无 `bindSheet`，无对话框 |
| 我的 | `Scroll` | FULL | 单层，标题行 | 1 个 `bindSheet`（内部多态） |

### 1.2 HdsNavigation 属性链是固定的五件套

七个页面逐字相同（行号见各页 `build()`）：

```text
.mode(NavigationMode.Stack)
.hideBackButton(true)
.hideToolBar(true)
.titleMode(HdsNavigationTitleMode.FULL)          // 书架页内层、我的页设置浮窗内层用 MINI，见 1.6
.titleBar(this.titleBarOptions())
.bindToScrollable([this.scroller])
.ignoreLayoutSafeArea([LayoutSafeAreaType.SYSTEM], [LayoutSafeAreaEdge.TOP, LayoutSafeAreaEdge.BOTTOM])
.width('100%')
.height('100%')
.backgroundColor($r('sys.color.background_primary'))
```

`titleMode` 全量：书架内层 MINI（`BookshelfPage.ets:329`）/ 外层 FULL（`:393`）；我的页主体 FULL（`MyPage.ets:155`）/ 设置浮窗内层 MINI（`:441`）；首页 FULL（`HomePage.ets:481`）、发现 FULL（`DiscoverPage.ets:748`）、订阅 FULL（`RssPage.ets:487`）、搜索 FULL（`SearchPage.ets:427`）、设置 FULL（`ThemeConfigPage.ets:312`）。**`ScrollEffectType` 七页全部是 `IMMERSIVE_GRADIENT_BLUR`。**

三条硬约束：

1. **`bindToScrollable` 与产生模糊的那层 HdsNavigation 必须同层**。`BookshelfPage.ets:395-396` 的注释记着实测结论：只挂在内层时「有模糊的层无滚动源」，滚动模糊完全不触发。
2. **`ignoreLayoutSafeArea` 只放行 TOP / BOTTOM**，不放行 LEFT / RIGHT。放行左右会让内容钻到曲面屏侧边。
3. `hideBackButton(true)` + `hideToolBar(true)` 是必须的：返回按钮由 `stackBuilder` 里自绘（搜索页），或由 NavPathStack 栈顶处理（设置页）。

### 1.3 顶栏材质配方：透明底 + 滚动渐变模糊

七个页面的 `titleBarOptions()` 是同一段代码的复制（`BookshelfPage.ets:432`（外层，内层在 `:481`）、`HomePage.ets:247`、`DiscoverPage.ets:320`、`RssPage.ets:177`、`MyPage.ets:194`、`SearchPage.ets:459`、`ThemeConfigPage.ets:387`）：

```text
const transparentBg: HdsNavigationBackgroundStyle = { backgroundColor: Color.Transparent, maskExtraHeight: 0 };
const transparentBar: HdsNavigationTitleBarStyle = { backgroundStyle: transparentBg };
const scrollEffectBg: HdsNavigationBackgroundStyle = {
  backgroundColor: Color.Transparent,
  maskExtraHeight: 20,          // 蒙版从标题栏底再往下 20vp，盖住滚上来的内容
  blurRadius: 13                // 强度；SDK 范围 [0,128]
};
const scrollEffectBar: HdsNavigationTitleBarStyle = { backgroundStyle: scrollEffectBg };
const scrollEffect: ScrollEffectOptions = {
  enableScrollEffect: true,
  scrollEffectType: ScrollEffectType.IMMERSIVE_GRADIENT_BLUR
};
const style: TitleBarStyleOptions = {
  originalStyle: transparentBar,
  scrollEffectStyle: scrollEffectBar,
  scrollEffectOpts: scrollEffect
};
```

- **`ScrollEffectType` 只能用 `IMMERSIVE_GRADIENT_BLUR`**。`BookshelfPage.ets:441-442` 注释记录：`GRADIENT_BLUR` 在模拟器与真机上全档位实测无模糊效果。
- `maskExtraHeight` 的取值规则：**标题栏下方还有一层自绘控件（分组栏、胶囊行）时取 0**，让那层自己保持清晰（书架页外层）；**标题栏下方直接是滚动内容时取 20**（首页、发现、订阅、我的、搜索、设置六页）。实测 18 处代码里 10 处是 0、8 处是 20——每页各写两份（`originalStyle` 用 0、`scrollEffectStyle` 用 20），书架页因双层各写两份、内层滚动态也是 20。
- 不写 `systemMaterialEffect`。整块标题栏材质会把下方的自绘玻璃糊成一片，且无法限制形状——这是 SDK 限制（`hdsMaterial` 全 SDK 只有 `hdsBaseComponent.d.ets:1455`（titleBar）与 `:5453`（HdsTabs）两个挂载点，无形状/裁剪参数）。

### 1.4 顶栏内容只能放 `stackBuilder`

**这是全篇最容易踩的一条。**

`HdsNavigation` 的 `NavBar` 有两个子节点，zIndex 不同：

| 节点 | zIndex | 含义 |
| --- | --- | --- |
| `TitleBar` | **2** | 系统标题栏层，含 `HdsTitleBar`（里面有 `StackCustomNode`）与 `EffectComponent` |
| `NavBarContent` | **0** | 你写在 `HdsNavigation(){}` 花括号里的内容 |

所以：**放在花括号里的自绘顶栏会被 `TitleBar` 盖住，点不动，玻璃也不渲染。**

三条出路，按需选：

| 场景 | 做法 | 例子 |
| --- | --- | --- |
| 顶栏高度能塞进 `StackCustomNode`（MINI 档约 56vp = 196px） | 走 `content.stackBuilder` | 我的页标题行、首页标题行、订阅页标题行 + 入口胶囊、搜索页（两行，见 1.5）、设置页 |
| 顶栏更高、或有跟手位移需求 | 双层 HdsNavigation | 书架页，见 1.6 |
| 顶栏需要**随滚动折叠**（标题行收掉、只剩一排控件） | `stackBuilder` 内**自绘叠层 + 滚动进度驱动 `offset`** | 发现页，见下 |

`stackBuilder` 的写法：

```text
const content: TitleBarContentOptions = {
  stackBuilder: (): void => {
    this.titleStack();
  }
};
```

**玻璃材质的渲染区也绑在这一条上。** `MyPage.ets:162-165` 与 `:249-253` 的注释记着两轮实测：`uiMaterial` / `systemMaterial` 只在系统认定的区域（`HdsNavigation` 标题栏的 `stackBuilder`、底栏等）里渲染；直接放在普通 `Stack`/`Column` 里或 `bindSheet` 内容里**完全不渲染**（半透明红材质零显示）。

> 推论：任何自绘玻璃控件，只要它不在 `stackBuilder` 里，就一定没有玻璃。搜索页曾把顶栏放在 `HdsNavigation` 之外的 `Stack` 里（为了绕开点不动的问题），结果四个圆按钮全是平色——后来搬回 `stackBuilder` 才有玻璃，同时状态栏避让也自动解决了。

**第三种形态：折叠顶栏**（发现页 `DiscoverPage.ets:377-488`，唯一的实现）

需求是「上滑时标题行 + 分组按钮消失，只剩一排书源胶囊与搜索按钮同排，胶囊右端渐隐到按钮背后」。做法是把这一整块放进 `stackBuilder` 的一个固定高度 `Stack` 里，**用滚动进度驱动 `offset`，不改布局**：

```text
Stack({ alignContent: Alignment.TopStart }) {
  // ① 胶囊行：折叠时上移 COLLAPSE_DISTANCE
  Column() { this.pillRow() }
    .width('100%').height(PILL_HEIGHT)
    .offset({ y: MIN_TOUCH_TARGET + PILL_ROW_GAP - COLLAPSE_DISTANCE * this.collapseProgress })
  // ② 标题行：后声明，盖在胶囊行之上
  Row() { ... }.opacity(1 - this.collapseProgress).hitTestBehavior(HitTestMode.Transparent)
}
.height(MIN_TOUCH_TARGET + PILL_ROW_GAP + PILL_HEIGHT)   // 固定高度，折叠不塌陷
```

五条要点：

1. **容器高度固定**，折叠只靠 `offset` 移动。改高度会让下方内容跟着跳。
2. **`offset` 的 `y` 正值向下**，上移必须写负值（`-COLLAPSE_DISTANCE * progress`）。曾写正值，用户一眼看出「间距反而变大了，你是不是数值写反了」。
3. **进度读绝对偏移**：`syncCollapse()` 读 `this.scroller.currentOffset().yOffset / COLLAPSE_DISTANCE` 并 clamp 到 [0,1]，差值 < 0.02 直接 return 避免每帧重建。**不要用 `onWillScroll` 的增量参数累加**——回弹与惯性会让累加值抖动。
4. **标题行必须 `hitTestBehavior(HitTestMode.Transparent)`**，否则它整条盖在胶囊行上（`Row [0,179][1280,319]` 压住 `[0,193][1280,305]`），横向拖拽全被吃掉。
5. **要收起的按钮用外层容器收宽度 + `clip(true)`**，不能直接压按钮自身的 `width`（圆角和图标会一起被挤扁）：
   ```text
   Row() { Row() { SymbolGlyph(...) }.width(36).height(36)... }
     .width((TOP_BAR_BUTTON + Spacing.S) * (1 - this.collapseProgress))
     .height(TOP_BAR_BUTTON).clip(true)
   ```

**右端渐隐只能用 `fadingEdge`，不要自绘渐变遮罩。** `Row().linearGradient({ angle: 90, colors: [[Color.Transparent, 0], [$r('sys.color.background_primary'), 1]] })` 在 `stackBuilder` 层会渲染成**硬边黑块**（Resource 色在该层解析为不透明纯黑，换 hex 也只是黑/白），并且把背后模糊的书封一起盖成死色。正确写法是在横向 `Scroll` 上挂：

```text
Scroll() { Row({ space: PILL_GAP }) { ... } }
  .scrollable(ScrollDirection.Horizontal)
  .fadingEdge(true, { fadingEdgeLength: LengthMetrics.vp(PILL_FADE_WIDTH) })
```

`fadingEdge` 只在溢出侧生效，正好等于「胶囊藏到按钮后面」。SDK：`common.d.ts:25316` `fadingEdge(enabled, options?)`；`FadingEdgeOptions`（`:15984`）只有 `fadingEdgeLength` 一个字段——**它做不了单侧定向渐隐，只适合这种「滚动容器溢出端」的场景**。项目先例 `components/GroupTabs.ets:51`。

> 同一条还有两个坑：`position` 与 `offset` 同用时 **`offset` 被忽略**（实测渐隐层停在 `top:0` 不动），垂直位移必须写进 `position.top`；`@Builder` 返回 `void`，**不能链式挂属性**（`this.pillRow().offset(...)` 报 `Property 'offset' does not exist on type 'void'`），要外面包一层 `Column()` 承载。

### 1.5 `stackBuilder` 容器高度是 56vp，不许撑高

我的页 `titleStack()` 外层 `Column` 固定 `.height(56)`，注释写明理由：**撑高会在容器里垂直居中、上溢**。

需要更大的顶栏空间时（搜索页标题行 + 搜索框两行），做法是**在 `stackBuilder` 内部自己插占位行**，而不是改容器高度：

```text
Row().width('100%').height(TITLE_TOP_GAP)   // SearchPage.ets:508 附近
```

`TITLE_TOP_GAP = 51`（`SearchPage.ets:58`）。三档实测：27 → 标题 y=137（离状态栏 15px，太紧）；43 → y=164（差 42px）；51 → y=192（差 70px，与书架页标题 71px 对齐，定稿）。

**为什么不用 padding / offset**（`SearchPage.ets:508-511` 注释）：

- `padding` 压缩容器内空间，会把搜索框压扁；
- `.offset()` 挂在 `stackBuilder` 根节点上**零位移**（像素级 diff 只有状态栏时钟那一小块）；
- 只有「真实占位行」会改变后续兄弟节点的布局位置。

### 1.6 双层 HdsNavigation（书架页特例）

只有书架页这么干，`BookshelfPage.ets:245-423`。结构：

```text
HdsNavigation()                     // 外层：FULL + stackBuilder(标题行 + 两个玻璃圆按钮)
  Stack({ alignContent: Alignment.Top })
    Refresh({ refreshing: $$this.isRefreshing, offset: 64, builder: emptyRefreshArea })
      HdsNavigation()               // 内层：MINI + 让位占位行 + 分组栏
        Stack({ alignContent: Alignment.Top }) { 内容五态 + 浮层 }
      .margin({ top: 0 })           // ★ 必须是 0，见下
      .bindToScrollable([this.scroller])
    .pullToRefresh(!this.isEditMode && this.refreshEnabled())
    .refreshOffset(56)
    this.refreshIndicator()          // 自绘指示器，必须在 Refresh 之外
  .width('100%').height('100%')
.bindToScrollable([this.scroller])   // 外层也要绑，见 1.2 第 1 条
```

三条为什么：

1. **外层固定视口**：标题行与两个玻璃圆按钮走 `stackBuilder`，下拉时限位不动。
2. **内层在 Refresh 内容流里**：整层随下拉跟手下移，分组栏一起动；上滑浏览时内层自己滚，Refresh 不触发，分组栏限位不动。单层做不到——分组栏在系统标题栏层，普通 `translate` 驱动不了（实测）。
3. **刷新指示器必须在 `Refresh` 外面**。放里面会跟着刷新位移整体下移，实测位移 349px 后落到分组栏下方、压在书卡上。

`refreshOffset` 与稳态位移同源：实测稳态位移(px) ≈ `refreshOffset`(vp) × 3.5；取 56vp → 约 196px，正好等于外层顶栏高，刷新时分组栏回到顶栏下沿。改顶栏高度必须同步改这个值。

**内层 `.margin({ top })` 必须是 0，这是「书卡能透到状态栏后面」的唯一开关。**

历史：内层原写 `.margin({ top: this.groupBarMarginTop() })`（约 50vp = 175px），结果书卡最高只能滚到内层顶 y=175，上方 175px 永远露外层黑底——用户报「书架界面的书卡透不过状态栏了，其他 4 个界面都正常」。三个探针实验排除法：给内层加 `ignoreLayoutSafeArea`、给 `Refresh` 加 `ignoreLayoutSafeArea`、给内层加 `.clip(false)` 全都无效；把 `margin.top` 改成 0 立刻解决。**根因是布局边界，不是遮挡层，也不是裁切。**

margin 归零后，让位要搬到三处，否则分组栏会压到书卡上：

| 搬去哪 | 代码 | 为什么 |
| --- | --- | --- |
| `groupBarBuilder()` 开头插真实占位行 | `Row().width('100%').height(this.groupBarMarginTop())` | 分组栏位置保持不变 |
| `innerTitleBarOptions()` 的 `BottomBuilderParams.height` 加同一段 | `(this.isSearch ? 104 : 56) + this.groupBarMarginTop()` | 容器装不下「占位行 + 分组栏」时分组栏被压成一条弧线（实测只剩 21px） |
| `shelfGridPlaceholder()` / `shelfListOffset()` / `editBarOffsetY()` **去掉**原来的 `- this.groupBarMarginTop()` 扣减 | `shelfContentStart() - ROW_GAP` / `shelfContentStart()` | 内层 margin 归零后 Grid 坐标系整体上移了这一段，再扣就会让书卡压到分组栏 |

---

## 二、垂直坐标

### 2.1 坐标系有三个来源，不许混

| 来源 | 谁提供 | 单位 | 用途 |
| --- | --- | --- | --- |
| `safeAreaTop` | `Index.ets:141` 发布到 `AppStorage` | vp | 状态栏下沿 |
| `tabBarHeight` | `Index.ets:144` = `BottomBar.FLOATING_HEIGHT + px2vp(navArea.bottomRect.height)` | vp | 页签栏让位 |
| `navIndicatorHeight` | `Index.ets:146` = `px2vp(navArea.bottomRect.height)` | vp | 手势条让位（实测 12vp） |

页面通过 `@StorageProp('safeAreaTop') safeAreaTop: number = 0;` 取用。**不要在页面里自己调 `getWindowAvoidArea`**——主壳已经量过一遍，再量一遍必然对不齐。

### 2.2 标题行纵向位置：`titleRowOffsetY()`

四个页面共用同一个公式（`MyPage.ets:239-243`、`ThemeConfigPage.ets:270-274`、`HomePage.ets:285-289`、`RssPage.ets:215-222`）：

```text
cardTop  = topAreaHeight + Spacing.L      // Scroll 起始偏移 + 内容顶部 padding = 卡片上沿
avail    = cardTop - safeAreaTop          // 「状态栏下沿 → 首张卡片上沿」这段可用高度
offsetY  = safeAreaTop + (avail - MIN_TOUCH_TARGET) / 2
```

即：**标题行在那段空白里垂直居中**，卡片位置不动。用 `.offset({ y: this.titleRowOffsetY() })` 挂在标题行 `Row` 上。

书架页另有一套（`BookshelfPage.ets:585-589`，`TITLE_BASE_CARD_TOP = 104`），因为它的顶栏下面还有分组栏要排：

```text
offsetY = safeAreaTop + ((104 - safeAreaTop) - MIN_TOUCH_TARGET) / 2
```

发现页的标题行不偏移，它由折叠 `Stack` 的固定高度自然定位（见 1.4）。

### 2.3 内容起始偏移：`contentStartOffset` 或占位行

让首屏内容从标题栏下方开始、滚动时才穿过顶栏被模糊，有**两种手段，各页二选一**：

| 手段 | 用法 | 用在哪 |
| --- | --- | --- |
| `contentStartOffset` | `.contentStartOffset(值)` 挂在滚动容器上 | 首页 88（`HomePage.ets:476`）、我的页（`MyPage.ets:150`）、设置页 `topAreaHeight + Spacing.L`（`:307`）、书架列表 `shelfListOffset()`（`:1042`） |
| 真实占位行 | `Column` 里第一项 `Row().width('100%').height(this.topAreaHeight())` | 发现页（`:743` 用 `contentStartOffset(0)`）、订阅页（完全不用 `contentStartOffset`）、搜索页 |

两条纪律：

- **占位行的值必须与 `topAreaHeight()` 用同一算式**。发现页、订阅页的 `topAreaHeight()` 都写成 `TITLE_TOP_GAP + MIN_TOUCH_TARGET + PILL_ROW_GAP + PILL_HEIGHT + PILL_TO_CONTENT_GAP - <正文 Column 的 space>`——最后那一项扣减**必须与正文 `Column({ space })` 同值**，否则正文起点整体偏移。
- 发现页折叠时，搜索框整块的间距收缩与跟随位移分两步算，**不能重复加**：
  ```text
  Column() {
    Row().height(SEARCH_ROW_GAP - (SEARCH_ROW_GAP - SEARCH_ROW_GAP_COLLAPSED) * this.collapseProgress)
    this.searchRow()
  }.offset({ y: -SEARCH_FOLLOW_SHIFT * this.collapseProgress })   // 只补跟随胶囊的 52
  ```
  间距从 24 收到 12 由占位行自身收缩完成，`offset` 只负责跟随位移。上机实测折叠态：胶囊行底 306px / 搜索框顶 348px = 42px = **12vp**。

### 2.4 间距常量必须能溯源

书架页与发现页、订阅页的间距都不是拍脑袋，是量出来的，写成了具名常量并留了推导注释：

| 常量 | 值 | 位置 | 含义 |
| --- | --- | --- | --- |
| `GAP_BTN_TO_TRAY` | 18.6 | `shelfContentStart()` | 按钮底 → 分组托盘顶 |
| `TRAY_HEIGHT` | 48 | 同上 | 分组托盘高 |
| `GAP_TRAY_TO_BOOK` | 17.1 | 同上 | 托盘底 → 首行书卡 |
| `ROW_GAP` | **8** | `BookshelfPage.ets:40` | 网格书卡行距（用户 m17221；`shelfGridPlaceholder()` 的扣减必须与 `Grid.rowsGap` 同值） |
| `ACTION_BUTTON_GAP` | 4 | `BookshelfPage.ets:36` | 编辑态 6 个动作按钮间距（6×36 + 5×4 = 236vp 塞进 365vp；用 8 会溢出） |
| `PILL_ROW_GAP` | 16 | 发现页 / 订阅页 | 标题行 → 胶囊行 |
| `PILL_TO_CONTENT_GAP` | 12 | 发现页 / 订阅页 | 胶囊行 → 正文 |
| `KIND_TITLE_GAP` | 2 | `DiscoverPage.ets:123` | 分类标题 → 书卡 |
| `SECTION_GAP` | 8 | `DiscoverPage.ets:117` | 分类与分类之间 |
| `COLLAPSE_DISTANCE` | 52 | `DiscoverPage.ets:89` | 折叠位移（展开时胶囊中心 123 − 搜索按钮中心 71） |

规范：**新加一个跨控件的固定间距，必须写成具名常量 + 一行注释说明「怎么量出来的」**，不许在表达式里直接写 `18.6`。

**量间距要取容器 bounds，不要取 Text bounds**（文字有行高 padding）。用户曾质疑「你确定你没有改错值吗，我怎么感觉你改的是分类与分类之间的边距」——就是一开始按 Text bounds 报数导致的。正确的读法：`dumpLayout` 里取 `Column`/`Row` 容器的 `bounds`，除以 density（本机 3.5）得 vp。

### 2.5 明确禁止的四种手段

| 手段 | 为什么不行 | 证据 |
| --- | --- | --- |
| `.margin({bottom})` 在 `constraintSize` 撑满的容器上 | 被忽略，坐标零变化 | 底部面板让位实验 |
| 外层 `.padding({bottom})` 给贴底面板让位 | 面板高度由内容决定，不下移 | 同上 |
| `.offset()` 挂 `stackBuilder` 根节点 | 布局位移为零 | 搜索页顶栏 |
| `if (状态) { 占位 }` 依赖 `@StorageProp` 异步写入 | `if` 分支不随异步写入重建，占位永不出现 | 底部面板让位实验 |

另外两条判断纪律：

- **`dumpLayout` 报的是布局坐标，`offset` 这类只改绘制的手段看不出效果，必须看截图。** 反过来，截图与 dumpLayout 都可能拿到缓存旧帧（曾出现四份字节数完全相同的文件），改完必须 `aa force-stop` + `aa start` 重开应用，不能只 `install -r`。
- **`dumpLayout` 也测不出「页签栏是否隐藏」**——隐藏是渲染层动画，`TabBar` 节点坐标恒为 `y2552-2720 x66-1214`，视觉上已收起时 dump 仍报这个值。判断显隐只能靠截图。

### 2.6 滚动驱动统一走 `onWillScroll` + `ScrollSource` 过滤

凡是「滚动时改变某个 UI 状态」（页签栏收起、折叠顶栏、跟手位移），一律用 `onWillScroll`，**不要用 `onDidScroll`**。全仓 `onDidScroll` 已归零。

原因有两条，都是实测：

1. **`Scroll` 组件的 `onDidScroll` 第一参恒为 0**，回调被反复触发却拿不到位移。只有 `Grid`/`List` 给的是真实单帧增量（`0.5714285714285714`）。
2. **`onDidScroll` 没有 `scrollSource` 参数**，无法区分「用户拖拽」与「回弹」。

`onWillScroll` 多一个 `scrollSource`（SDK：`scroll.d.ts:1034` `onWillScroll(handler: ScrollOnWillScrollCallback)`；`scroll.d.ts:1427` `ScrollOnWillScrollCallback = (xOffset, yOffset, scrollState, scrollSource) => void | OffsetResult`；`enums.d.ts:3909` `declare enum ScrollSource`）。

**两种签名，按容器类型选：**

```text
// Scroll（首页 / 发现 / 订阅 / 我的）
.onWillScroll((xOffset: number, yOffset: number, scrollState: ScrollState, scrollSource: ScrollSource) => {
  if (scrollSource === ScrollSource.EDGE_EFFECT) { return; }
  this.onScrollDelta?.(yOffset);
})

// Grid / List（书架）
.onWillScroll((scrollOffset: number, scrollState: ScrollState, scrollSource: ScrollSource) => {
  if (scrollSource === ScrollSource.EDGE_EFFECT) { return; }
  this.onScrollDelta?.(scrollOffset);
})
```

**必须过滤 `ScrollSource.EDGE_EFFECT`**（`enums.d.ts:3936`，注释 `Over scroll with EdgeEffect.Spring`）。不过滤的后果：回弹时 `offset` 从 overscroll 的 `300.4` 回落到 `257.37`，这 43vp 的负增量会累加过阈值，把已经收起的页签栏又唤回来。用户当时的判断是准确的：「只是回弹会导致重新唤起 tabs 而已」。

**两个已被证伪的替代判据，不要再试：**

| 判据 | 为什么不行 |
| --- | --- |
| 按增量大小过滤（如 `Math.abs(delta) < 0.3` 就 return） | 回弹的单帧位移能到 **-3.9vp**（不是 0.01 量级），量级过滤治不了 |
| 按 `scrollState` 过滤 | 实测恒为 0（`state=0` 667 次 / `state=1` 1 次），完全不可用 |

**例外：折叠顶栏的 `syncCollapse()` 放在过滤之前调用。** 它读的是绝对偏移、天然幂等，回弹时照常折叠是正确的。

页签栏联动的完整链路（`Index.ets:415`）：

```text
页面 onWillScroll → onScrollDelta(delta) 回调 → 主壳 handleTabBarScroll(delta)
  → tabBarScrollAccum += delta
  → |accum| < TAB_BAR_HIDE_THRESHOLD(8) 就 return
  → shouldHide = accum > 0（正增量 = 内容上移 = 收起）
  → 累加器复位 → 与 tabBarHidden 去重
  → hdsTabsController.applyHideAnimation / applyShowAnimation(HdsAnimationMode.SCROLL_ANIMATION)
```

书架页走赋值式回调（`Index.ets:316-320`）：`ref.onScrollDelta = (delta) => { this.handleTabBarScroll(delta); }`，其余四个一级页走构造参数 `onScrollDelta: (d: number) => { this.handleTabBarScroll(d); }`（`hdsTabs()` 与 `plainTabs()` 两条路径各 4 处，共 8 处）。

**测试陷阱**：底栏收起后点 `y=2636` 会落空。切页前必须先 `force-stop` 重启应用，否则会拍出两张字节完全相同的截图，误以为「两个页面一样」。

---

## 三、玻璃材质

### 3.1 唯一配方

```text
.systemMaterial(new uiMaterial.ImmersiveMaterial({
  style: uiMaterial.ImmersiveStyle.THIN,
  materialColor: Glass.MATERIAL_TINT,        // '#00FFFFFF'，0% 白
  interactive: true,                          // 按压形变
  lightEffect: { color: Glass.LIGHT_COLOR }   // 触点光感，'#FFFFFFFF'
}))
```

`Tokens.ets:101-123` 的注释写清了怎么定下来的：THIN 档折射层次最贴近官方；ULTRA_THIN 太清透、REGULAR 又过糊；染色从 12% → 6% → 3% → 0% 一路调，0% 在纯黑初始态轮廓不消失、滚动态透度最高。**这条比例已经定稿，新增玻璃控件一律照此办理。**

### 3.2 三个变体

| 变体 | 参数差异 | 用在哪 |
| --- | --- | --- |
| 可交互玻璃 | 全套（含 `interactive` + `lightEffect`） | 顶栏圆按钮（5 页）、分组托盘（`GroupTabs.ets`）、编辑态 6 个动作按钮（`BookshelfPage.ets:1123`）、订阅页两个入口胶囊（`RssPage.ets:509`）、发现页书源胶囊（`DiscoverPage.ets:537`） |
| 静态玻璃 | **不挂** `interactive` / `lightEffect` | 搜索框（`SearchPage.ets:625`、`DiscoverPage` / `RssPage` 的 `searchRow()`）。输入区要稳，按压形变会让光标与文字跟着抖 |
| 不裁剪玻璃 | 不挂 `.clip(true)` | 分组托盘（`GroupTabs.ets:72-86`）。材质自带外部投影，硬裁会露黑边 |

**胶囊类控件的选中态不要挂玻璃。** 发现页书源胶囊选中时是纯白实底 + 黑字：

```text
.backgroundColor(this.isSelectedSource(source) ? Color.White : Color.Transparent)
.systemMaterial(this.isSelectedSource(source) ? undefined : new uiMaterial.ImmersiveMaterial({ ... }))
```

两个理由：白底上玻璃没有意义；`systemMaterial` 会接管 `backgroundColor`，同挂会互相打架。代价是选中态没有空间动效，这是已知取舍。

**胶囊宽度靠 `layoutWeight(1)` 平分，不要写固定宽度。** 订阅页两个入口胶囊要求等宽且撑满：

```text
Row({ space: PILL_GAP }) { this.entryPill(...); this.entryPill(...) }
  .width('100%').height(PILL_HEIGHT).padding({ left: Spacing.PAGE, right: Spacing.PAGE })
// entryPill 内部：.layoutWeight(1)
```

曾试过 `constraintSize({ maxWidth: 300 })` + `justifyContent(FlexAlign.Center)`，实测**不居中**——父 `Column` 是 `alignItems(HorizontalAlign.Start)`，限宽只会靠左（胶囊组 x=[375,1050] 明显偏左）。也试过固定 `PILL_WIDTH = 132`，不适应屏宽变化，已废弃。

### 3.3 不要与背景类属性同用

`D:\Program Files\Huawei\DevEco Studio\sdk\default\openharmony\ets\component\common.d.ts:22642` 的 `systemMaterial()` 注释（`:22625-22630`）说明：它会接管 `backgroundColor` / `borderColor` / `borderWidth` / `shadow`，**官方建议不要与这些 API 同时使用**。

所以挂了 `systemMaterial` 的容器，把 `backgroundColor` 删掉。搜索页改造时就是这么做的。

### 3.4 与 `hdsMaterial` 的分工

| 用哪个 | 挂在哪 | 封装 |
| --- | --- | --- |
| `hdsMaterial.systemMaterialEffect` | `HdsNavigation` 的 `titleBar`、`HdsTabs` 的 `barFloatingStyle` | 只能在系统组件上 |
| `uiMaterial.systemMaterial()` | 任意自绘组件（但只在系统材质区渲染，见 1.4） | 通用组件属性 |

两套封装观感有细微差别，这是 SDK 限制下的取舍，`Tokens.ets:110-111` 已如实记录。**不要为了统一观感去自绘底栏**——用户明确否决过。

---

## 四、浮层

### 4.1 三类浮层，选型判据

| 类 | 用什么 | 判据 | 例子 |
| --- | --- | --- | --- |
| 底部面板 | **`bindSheet`**（系统半模态） | 上游是 `AppModalBottomSheet` 的一律走这条 | 分组管理、分组编辑、分组选择、导入、导出、日志、书架设置、搜索设置、搜索范围、内容质检、书源展开、我的页设置 |
| 居中对话框 | 自绘遮罩 + 居中卡片 | 上游是 `AppAlertDialog` 的一律走这条 | 私密密码、添加网址、批量缓存确认、删除确认、清空历史确认、空范围提示 |
| 加载阻塞 | 自绘遮罩 + 居中 `loadingBlock()`，**不可取消** | 上游 `Dialog(onDismissRequest = {})` | 书架页 `loading_block` |

**关键教训（用户 m13078 立的方法论）**：优先看现有实现 → 找不到找鸿蒙官方源码（SDK 声明文件 / 官方应用源码）→ 再找不到上网搜。**不要用错误的开始一直试错。** 底部面板曾自绘贴底、手凑 padding/margin/offset 试了七轮全部失败，改查鸿蒙官方 `SheetOptions` 定义（`common.d.ts:11753`）才确认：**`SheetOptions` 里根本没有安全区/手势条字段，因为系统半模态自己就避让了**。方向从一开始就错了。

### 4.2 `bindSheet` 标准参数

三种档位，按内容形态选：

| 档位 | `height` / `detents` | `showClose` | `dragBar` | 用在哪 |
| --- | --- | --- | --- | --- |
| 内容自适应 | `FIT_CONTENT` / `[FIT_CONTENT, LARGE]` | `false` | `false` | 书架页 12 浮层、搜索页 8 浮层 |
| 中等 | `MEDIUM` / `[MEDIUM, LARGE]` | `false` | `true` | 设置页、书架设置 |
| 大 | `LARGE` / `[LARGE]` | `false` | `true` | 我的页设置浮窗 |

**内容自适应档位下，面板内容里不许出现 `.layoutWeight(1)`。** 会把面板撑满整屏、内容下方留一片空白。改用 `.constraintSize({ maxHeight: 560 })`（`BookshelfPage.ets` 分组管理/分组选择）或 `480`（日志）。

**`sheetBody()` 末尾不许写 `.height('100%')`。** `FIT_CONTENT` 下会把面板高度算成 0，`bindSheet` 随即关闭自己。

**同一节点上只能挂一个 `bindSheet`——最后一个生效，前面的永远弹不出来。**

这是踩过的真实 bug：书架页「布局设置」菜单项写 `this.configSheetShow = true;`，对应一个独立挂的 `.bindSheet($$this.configSheetShow, this.configSheet(), {...})`；但同一节点后面又挂了 `.bindSheet($$this.sheetOverlayShow, this.sheetOverlay(), {...})`。结果点「布局设置」毫无反应，多次点击只是把菜单关掉。

正解是**把所有面板收进一个 `activeOverlay` 状态机 + 一个 `bindSheet`**：

```text
// 菜单项
this.activeOverlay = 'config_sheet';
// sheetOverlay() 内部按 activeOverlay 分流
if (this.activeOverlay === 'config_sheet') { this.configSheet() }
```

**从 `MEDIUM` 迁到 `FIT_CONTENT` 时，必须同时拆掉 `MEDIUM` 的写法。** `configSheet()` 原本是给 `SheetSize.MEDIUM` 写的：外层 `.height('100%')` + 内部 `Scroll().layoutWeight(1)`。改走 `FIT_CONTENT` 后内容被顶到中间、上方留一大片空白。修法：删外层 `.height('100%')`，`layoutWeight(1)` 换 `.constraintSize({ maxHeight: 560 })`。

### 4.3 `sheetBody()` 骨架

```text
sheetBody() {
  Column() {
    Row() {                       // 标题行，高 56
      Text(title).fontSize(FontSize.TITLE_S).fontWeight(FontWeight.Bold).layoutWeight(1)
      // 关闭按钮：40×40 玻璃圆，挂 3.1 配方
      Row() { SymbolGlyph($r('sys.symbol.xmark')).fontSize(20) }
        .width(MIN_TOUCH_TARGET).height(MIN_TOUCH_TARGET).borderRadius(Radius.FULL)
        .justifyContent(FlexAlign.Center)
        .systemMaterial(new uiMaterial.ImmersiveMaterial({ ... }))
        .accessibilityText('关闭')
        .onClick(() => { this.closeOverlay(); })
    }
    .height(56).padding({ left: Spacing.PAGE, right: Spacing.S })
    this.sheetContent();          // 按 activeOverlay 分流
  }
  .width('100%')                  // 只有 width，不要 height
}
```

> 注意：`bindSheet` 内容里的玻璃**不渲染**（4.1 的渲染区限制）。上面这个关闭按钮的 `systemMaterial` 实际不会出玻璃——它的作用是与其他页保持代码一致。我的页的做法是**在 sheet 内容里再套一层 `HdsNavigation`**（`MyPage.ets:352`，`titleMode(MINI)` + 自己的 `bindToScrollable` + `.zIndex(20)`），把标题栏搬进系统材质区。要做玻璃标题栏就照抄这个做法。

### 4.4 自绘对话框骨架

放在外层 `Stack` 里、`HdsNavigation` **之外**，两个兄弟节点：

```text
// ① 遮罩：全屏、半透明黑、可点关闭
Column().width('100%').height('100%')
  .backgroundColor('#00000066')
  .onClick(() => { this.closeOverlay(); })
// ② 卡片：居中
Column() { this.dialogOverlay() }
  .width('100%').height('100%')
  .justifyContent(FlexAlign.Center)
```

卡片本体（`BookshelfPage.ets:1306`）：

```text
.width('calc(100% - 64vp)')
.constraintSize({ maxWidth: 400 })
.backgroundColor($r('sys.color.comp_background_primary'))
.borderRadius(Radius.XL)
.padding(Spacing.XL)
```

底部动作区用统一 builder（`BookshelfPage.ets:1380`）：`Blank()` + 取消（透明底）+ 确定（brand 底，`.enabled(confirmEnabled)` + `.opacity(confirmEnabled ? 1 : 0.4)`）。

**放在 `HdsNavigation` 之外的理由**：在里面会被 `TitleBar`（zIndex=2）压住，且遮罩盖不到顶栏。搜索页正是这么放的（`SearchPage.ets:448-450`）。

**自绘对话框点遮罩外**——如果遮罩层写了 `.onClick(() => this.closeOverlay())` 才会关；书架页「从何处恢复」这类对话框实测点遮罩空白处**不关**，必须点框内按钮（该对话框「取消」在约 (420,888)）。复测前先用 `dumpLayout` 确认遮罩有没有绑 `onClick`。

**按 Back 键会直接退到桌面**，不是关面板。复测浮层时用面板内的 × 或点面板外空白。

### 4.5 面板底色跟深浅色走

`sheetBackground()` 五页同口径（`MyPage.ets:346`、`ThemeConfigPage.ets:383`、`SearchPage.ets:1139`、`HomePage.ets:1019`）：

```text
const ctx = this.getUIContext().getHostContext() as common.UIAbilityContext;
const isDark = ctx.config.colorMode === ConfigurationConstant.ColorMode.COLOR_MODE_DARK;
return isDark ? '#202020' : '#F1F3F5';
```

`bindSheet` 的 `backgroundColor` 传这个值。**不要传 `$r('sys.color.*')`**——系统半模态的底色不跟随应用级 `setColorMode`，实测会停在浅色。

### 4.6 浮层状态机：单一 `activeOverlay` + `@Watch` 派生

书架页 13 个浮层、搜索页 9 个浮层，都用一个字符串联合类型当状态：

```text
type OverlayType = 'none' | 'private_password' | 'source_input_dialog' | ... | 'loading_block';
@State @Watch('onActiveOverlayChange') activeOverlay: OverlayType = 'none';
```

**好处**：15 处赋值点都不用改，联动逻辑集中在一个 `@Watch` 里。

书架页的 `onActiveOverlayChange()`（`BookshelfPage.ets:83` 附近）做两件派生：

```text
const isBottomSheet = this.activeOverlay !== 'none'
  && this.activeOverlay !== 'loading_block'
  && !this.isDialogOverlay();
if (this.sheetOverlayShow !== isBottomSheet) { this.sheetOverlayShow = isBottomSheet; }  // 驱动 bindSheet
this.onOverlayChange?.(isBottomSheet);                                                  // 通知主壳收起页签栏
```

### 4.7 浮层期间页签栏必须收起

页签栏在 `Index.ets` 的 Tabs 层，位于页面**之外**。页面内部无论怎么加 padding 都让不开它（实测面板底边 2730 vs 页签栏顶边 2594，重叠 136px）。

正确语义是「**浮层期间收起页签栏**」，不是「给面板让位」——上游 `AppModalBottomSheet` 是 ModalBottomSheet 全屏 scrim，同样盖住底部导航。

实现链路（`Index.ets:350-368`）：

```text
页面 @Watch → onOverlayChange(open) 回调 → 主壳 setTabBarOverlayHidden(open)
  → hdsTabsController.applyHideAnimation(HdsAnimationMode.CLICK_ANIMATION)
  / applyShowAnimation(...)（恢复前判 !this.tabBarHidden，避免覆盖滚动隐藏态）
```

页面侧的入参：

```text
onOverlayChange?: (open: boolean) => void = undefined;   // 注释写明：页签栏在主壳、本页够不到
```

对话框与加载阻塞态**不**收页签栏（它们本来就该盖住一切）。

---

## 五、列表与卡片

### 5.1 卡片托盘模型：卡片是托盘，行是独立小卡

这是「我的」页与设置页的共同骨架，也是全项目列表的默认形态：

```text
卡片（托盘）                        ← .backgroundColor(comp_background_list_card).borderRadius(Radius.M)
  padding top/bottom = Spacing.XS    ← 上下各 4vp
  行（按压块）                       ← .width('calc(100% - 8vp)').borderRadius(Radius.S)
  行
  ...
```

四条：

1. **托盘圆角 `Radius.M`(12)，行按压块圆角 `Radius.S`(8)**，行宽 `calc(100% - 8vp)`（左右各让 4vp）。
2. **上下 `padding: Spacing.XS`** 与行的左右留白同宽——这样首行/末行按住时高亮块与卡片同心。
3. **卡片间距 `Spacing.S`(8)**，靠父容器 `Column({ space: Spacing.S })` 实现。
4. 行内 `padding` 同步补 4，文字/图标绝对位置不变：`.padding({ left: Spacing.L - Spacing.XS, right: Spacing.L - Spacing.XS })`。`Spacing.L - Spacing.XS` 在项目里出现 6 次，就是这个道理。

### 5.2 行高与分隔线

**行高统一 56**（`MyPage.ets:822` 的 `rowItem`、`:773` 的 `gridCell`；设置页 `tapRow` 用 `padding` 撑出等效高度）。我的页 14 行、设置页各行全部是 56，没有「双行加高」这种变体。

需要「标题 + 描述」两行文案时，描述**压在同一个 56 高度内**（`MyPage.ets:376-377` 的 `entry.desc`、设置页 `tapRow` 的 `row.desc` + `margin({top: 2})`），不额外加高。

分隔线：`Divider().strokeWidth(0.5).color($r('sys.color.comp_divider'))`，**画在本行上方、首行不加**（`if (index > 0)`），两端留白 `Spacing.L`。我的页的行列表把左端缩进到图标之后（`margin({left: 50, right: Spacing.L})`）。

### 5.3 行必须用 `Button` 拿系统按压态

```text
Button({ type: ButtonType.Normal, stateEffect: true }) { Row() { ... } }
```

项目里 6 处这么写。`stateEffect: true` 给的是系统叠色反馈，比自己 `onTouch` 加背景色靠谱。`.backgroundColor(Color.Transparent)` 让按压块本身不显底色。

### 5.4 网格卡

我的页 4 列宫格（`MyPage.ets:633`）：

```text
Grid() { ... }
  .columnsTemplate('1fr 1fr 1fr 1fr')
  .columnsGap(Spacing.XS)
  .rowsGap(Spacing.XS)
```

格单元（`gridCell`，`MyPage.ets:773`）：`Button` + 56 高 + `SymbolGlyph` 28 + `Text` `FontSize.CAPTION`。

书架网格：列数由 `gridColumns()`（`BookshelfPage.ets:241-243`，当前返回 3）决定，`columnsTemplate()`（`:2063`）按它生成 `'1fr 1fr 1fr'`，`columnsGap(Spacing.M)` / `rowsGap(ROW_GAP)`（`:964-965`，`ROW_GAP = 8`），左右 `Spacing.PAGE`。卡片宽度不用屏幕尺寸算，用 `onAreaChange` 拿到的容器宽（`cardWidth(parentWidth)`，`:2071`）——`display.getDefaultDisplaySync().width` 会编译报 `arkts-no-any-unknown`，`px2vp` 已废弃。

发现页书卡 3 列（`DiscoverPage.ets`，`BOOK_COLUMNS = 3` / `BOOK_CELL_WIDTH = 100` / `BOOK_GAP = Spacing.M`），每个分类只铺 **3 本（1 行）**，标题行右侧不显示本数（用户 m16538 要求去掉）。

### 5.5 封面比例 5:7

单一真相：`components/BookCover.ets:20` `export const COVER_RATIO = 5 / 7;`，高度统一按 `coverWidth / COVER_RATIO` 算（`BookCover.ets:55`、`BookCard.ets:115`）。

三处卡片的封面宽：

| 卡片 | 封面宽 | 位置 |
| --- | --- | --- |
| 书架网格卡 | `cardWidth`（默认 100，由列宽算出） | `BookCard.ets:20`、`:115` |
| 书架列表卡 | 56 | `BookRow.ets` |
| 搜索结果卡 | 72 | `SearchBookCard.ets` |

搜索结果卡的 `COVER_ASPECT = 7 / 5` 是同一比例的倒数写法（`SearchBookCard.ets`，注释引上游 `SearchBookItem.kt:53`/`:56`）。**新代码一律用 `COVER_RATIO`**，不要再造第三个写法。

无封面图时用**书名散列取色板**：

```text
coverColorOf(name) → CoverColors.PALETTE[hash % 12]
```

**不许用 `hsl()` 字符串**——`backgroundColor('hsl(...)')` 在 ArkUI 不生效且不报错（`docs/FRONTEND.md` 3.3 记录过）。

### 5.6 `ForEach` 必须给第三个参数

```text
ForEach(items, (item: T) => { ... }, (item: T) => item.id)
```

项目 45 处全部带，0 处缺。没有稳定 id 时用 `item.key` 或拼字符串，**不许省略**——省略会导致复用错乱。

### 5.7 `Stack` 子组件定位用 `.position()`，`.align()` 不生效

`BookCard.ets` 里「本地」角标原来写 `.margin({ top: 4, left: 4 }).align(Alignment.TopStart)` 想放左上角，实测**一直渲染在右上角**，与「+3」未读角标叠在一起——因为 `Stack` 的直接子节点只受 `alignContent` 控制，`.align()` 对它们无效。

正解：`.position({ left: 4, top: 4 })`。SDK：`common.d.ts:20390` `position(value: Position | Edges | LocalizedEdges)`；`units.d.ts:2284` `declare interface Edges`（@since 12）。

同类坑：**`position` 与 `offset` 同用时 `offset` 被忽略**（见 1.4），垂直位移要写进 `position.top`。

### 5.8 圆弧与自定义图形：用 `Canvas`，不用 `Shape` + `Path`

半圆弧进度条（`components/GoalRing.ets`）最初是 `Shape { Path(commands) }` + `strokeDashArray` 画的，踩了三个坑：

| 坑 | 现象 | 根因 |
| --- | --- | --- |
| 尺寸差 3.5 倍 | 226 单位的弧只画出 226px，占 840px 宽 `Shape` 的 1/3，贴在左上角 | `Path.commands` 的坐标与 `strokeWidth` 按 **px** 解释，而组件 `width/height` 按 **vp** 解释 |
| 圆头被切成平口 | 弧两端是平的，不是圆的 | `Shape` 会把 `Path` 几何的**包围盒归一化到组件左上角**，`strokeLineCap(Round)` 的圆头向四周各扩 `strokeWidth/2`，永远贴边被切 |
| 起点出现竖直色带 | 进度弧起点附近渲染成一条被矩形填满的竖带 | `strokeDashArray` 在该场景的渲染缺陷 |

`Shape().viewPort({ x, y, width, height })`（`shape.d.ts:187`）**也治不了**，实测弧宽仍是 257px。

正解是 `Canvas`（与上游 `HomeScreen.kt:1120-1167` 的 Canvas 手绘一致）：

```text
Canvas(this.ctx).width(ringWidth).height(ringHeight()).onReady(() => { this.draw(); })

draw() {
  this.ctx.clearRect(0, 0, this.ringWidth, this.ringHeight());
  this.ctx.lineWidth = this.strokeWidth;
  this.ctx.lineCap = 'round';
  // 轨道：完整半圆
  this.ctx.strokeStyle = this.colorOf($r('sys.color.comp_background_tertiary'));
  this.ctx.beginPath();
  this.ctx.arc(cx, cy, r, Math.PI, Math.PI * 2);
  this.ctx.stroke();
  // 进度：按比例截断终止角
  const p = Math.max(0, Math.min(1, this.ratio));
  if (p > 0) {
    this.ctx.strokeStyle = this.colorOf($r('sys.color.brand'));
    this.ctx.beginPath();
    this.ctx.arc(cx, cy, r, Math.PI, Math.PI + Math.PI * p);
    this.ctx.stroke();
  }
}
```

**`ctx.strokeStyle` 不接受 `Resource`，必须转成字符串，并且必须保留 alpha：**

```text
private colorOf(res: Resource): string {
  const ctx = this.getUIContext().getHostContext() as common.UIAbilityContext;
  const argb: number = ctx.resourceManager.getColorSync(res.id);
  const a: number = (argb >>> 24) & 0xFF;
  const r: number = (argb >>> 16) & 0xFF;
  const g: number = (argb >>> 8) & 0xFF;
  const b: number = argb & 0xFF;
  return `rgba(${r},${g},${b},${a / 255})`;
}
```

只取低 24 位（`argb & 0xFFFFFF`）会把 `comp_background_tertiary` 的半透明白（约 `#0DFFFFFF`）变成 100% 纯白，轨道渲染成刺眼的白弧。

**弧线宽不能靠截面像素宽度量。** 弧在端点处切线竖直、在顶部切线水平，只有圆心高度处的截面才等于线宽。正确算法是用包围盒反推：半圆 bbox 满足 `顶边 = cy - r - s/2`、`底边 = cy + s/2`，相减得 `r + s`；已知 `r = (ringWidth - strokeWidth)/2 × density`，即可解出 `s`。实测 `strokeWidth: 8` 时 `s = 27px = 7.7vp`（density 3.5），吻合。

---

## 六、顶栏按钮

### 6.1 尺寸：36 / 20

```text
const TOP_BAR_BUTTON: number = 36;
const TOP_BAR_ICON: number = 20;
```

`BookshelfPage.ets:30-31`，对齐上游 `SeriesIconButton.kt:52-55`（`TopBarSeriesIconButtonSize = DpSize(36.dp, 36.dp)`、`TopBarSeriesIconSize = 20.dp`）。上游 Plain 样式用 40/24，带容器样式用 36/20——**本项目顶栏按钮都是带容器的，所以 36/20**。

### 6.2 玻璃圆按钮

```text
Row() { SymbolGlyph($r(`sys.symbol.${symbol}`)).fontSize(TOP_BAR_ICON) }
  .width(TOP_BAR_BUTTON).height(TOP_BAR_BUTTON)
  .borderRadius(Radius.FULL)
  .justifyContent(FlexAlign.Center)
  .systemMaterial(new uiMaterial.ImmersiveMaterial({ ... 3.1 配方 ... }))
  .accessibilityText(label)
  .onClick(action)
```

选中态（`active`）：`backgroundColor($r('sys.color.brand'))` + 图标 `font_on_primary`（`SearchPage.ets:615` 的 `circleButton`）。

### 6.3 编辑态动作按钮：6 个全挂玻璃，靠 4vp 间距塞进

**（本条推翻了上一版「不加容器」的写法。）**

书架页编辑态顶栏有 6 个动作（全选/反选/缓存/分组/私密/删除）。上一版规范说「6 个玻璃圆球会挤成一排，所以 `topActionButton()` 只画图标、不加玻璃容器」。实际上用户明确要求「除了关闭按钮之外的 5 个按钮都没有玻璃效果和空间动效」——现在**6 个全部挂玻璃**。

能塞下的算式：`6 × 36 + 5 × ACTION_BUTTON_GAP(4) = 236vp`，加上左侧「× 36 + 间隙 8 + 已选择 N 项」正好放进 365vp 可用宽度。**用 `Spacing.S`(8) 会溢出**，所以单独定义 `ACTION_BUTTON_GAP = 4`（`BookshelfPage.ets:36`）。

```text
topActionButton(symbol, label, action) {
  Row() { SymbolGlyph(symbol).fontSize(TOP_BAR_ICON).fontColor([$r('sys.color.font_primary')]) }
    .width(TOP_BAR_BUTTON).height(TOP_BAR_BUTTON)
    .justifyContent(FlexAlign.Center)
    .borderRadius(Radius.FULL)
    .systemMaterial(new uiMaterial.ImmersiveMaterial({ ... 3.1 配方 ... }))
    .margin({ left: ACTION_BUTTON_GAP })
    .onClick(action)
    .accessibilityText(label)
}
```

**标题必须用自适应字号，不能写死。** 6 个 36vp 圆球把文字挤到只剩约 50vp，固定 `TITLE_S` 必然 Ellipsis（实测被截成「已选择 0...」）：

```text
Text(`已选择 ${this.selectedVisibleCount()} 项`)
  .maxFontSize(FontSize.TITLE_S)
  .minFontSize(FontSize.CAPTION - 2)
  .heightAdaptivePolicy(TextHeightAdaptivePolicy.MAX_LINES_FIRST)
  .maxLines(1)
```

（上游用 `AdaptiveAnimatedText` 自动降字号，`BookshelfScreen.kt:1356`；这里用等价的系统能力。）另外给标题 `Column` 加 `.padding({ right: Spacing.S })`，否则文字与第一个按钮贴在一起。

**编辑态要「彻底换掉」顶栏，不是叠加。** 用户拿官方截图要求「进入选择模式后比我们现在更彻底，直接隐藏原有的标题栏和按钮还有分组栏」。四处联动：

| 位置 | 改动 |
| --- | --- |
| `titleStack()` 标题分支 | `if (this.isEditMode)` 渲染「已选择 N 项」，`else` 渲染原页面标题 |
| `titleStack()` 搜索按钮 | 整块包进 `if (!this.isEditMode)` |
| `groupBarBuilder()` | 搜索栏 + 分组条整块包进 `if (!this.isEditMode)`，只留顶部让位占位行（书卡起点不变，进出编辑态不跳） |
| `innerTitleBarOptions()` 的 `BottomBuilderParams.height` | `this.isEditMode ? this.groupBarMarginTop() : (this.isSearch ? 104 : 56) + this.groupBarMarginTop()` |

编辑态不需要底部浮条——顶栏已有「已选择 N 项」，浮条重复且压在书卡上。`editFloatingBar()` / `editBarOffsetY()` 已删除。

### 6.4 双语义按钮：互斥手势组

搜索按钮短按跳二级页、长按切筛选（对齐上游 `BookshelfScreen.kt:569-582`，`bookshelfSearchActionDirectToSearch` 默认 true）：

```text
.gesture(
  GestureGroup(GestureMode.Exclusive,
    LongPressGesture({ repeat: false }).onAction(() => { /* 切筛选 */ }),
    TapGesture().onAction(() => { this.openRoute('Search'); })
  )
)
```

`.accessibilityText('搜索（长按切换筛选）')` 把两种语义都写进去。

---

## 七、视觉值

### 7.1 Token 分层

`theme/Tokens.ets` 文件头定的分层：**语义层（做什么用）在上，原始值在下。界面代码只许引用语义层，不许直接写 16 / 0.97 / 250 这类裸数字。**

来源分级（写进注释，不许混）：

| 级别 | 含义 |
| --- | --- |
| H1 / H2 | 华为 / OpenHarmony 官方文档 |
| H3 | 官方样例观察 |
| H4 | 本项目 House Style，**不是官方标准，不要对外说成官方要求** |

### 7.2 颜色

**统一走 `$r('sys.color.*')`。`Palette` 是历史遗留层，不再扩大使用面。**

| 写法 | 现状 | 分布 |
| --- | --- | --- |
| `$r('sys.color.*')` 直接引用 | **380 处**（含 `Tokens.ets` 内 7 处） | 八个 `pages/` 里七个全部走这条 |
| `Palette.*` | **18 处**（旧规范时 53 处） | 只剩 `Index.ets` 8 处（行 175/186/296/469/471/481/482/495）+ 四个早期组件共 10 处（`SortBar` 4、`BookStrip` 2、`EmptyState` 2、`SectionHeader` 2） |

七个参照页的系统色分布：`SearchPage` 76、`BookshelfPage` 66、`ThemeConfigPage` 54、`HomePage` 41、`MyPage` 39、`RssPage` 24、`DiscoverPage` 21，`Palette` 全部 0。**这条分界已经稳定：完成态页面一律系统色直接引用。**

`Palette` 不删除（早期组件还在用），但**新写代码一律 `$r('sys.color.*')`**。

**必须用系统语义色**，不写十六进制。现有 50 行硬编码色的豁免范围见 12.2。

常用系统色（`sysResource.js` 已核验存在）：`background_primary` / `background_secondary` / `comp_background_primary` / `comp_background_secondary` / `comp_background_list_card` / `comp_background_tertiary` / `font_primary` / `font_secondary` / `font_tertiary` / `font_on_primary` / `brand` / `comp_divider` / `warning`。

**内容区卡片用「半透明底 + 描边」模拟玻璃**（因为内容流里 `systemMaterial` 不渲染，见 1.4）：

```text
.backgroundColor('#14FFFFFF')                       // 约 8% 白
.border({ width: 0.5, color: '#1AFFFFFF' })          // 约 10% 白，0.5vp 细描边
.borderRadius(Radius.L)
```

首页的今日目标卡与 WebDav 卡都是这个配方（`HomePage.ets:626`/`:628`、`HomeCards.ets:21`/`:23`）。这是 12.2 里可消除的 hex 之一，但**目前还没有对应的系统色**，抽 `Tokens.CardGlass.FILL / STROKE` 是待办。

### 7.3 字号

阶梯：`CAPTION 12 / BODY_S 14 / BODY 16 / TITLE_S 18 / TITLE 22 / TITLE_L 28`。

**语义分工**（从七页归纳）：

| 字号 | 用在哪 |
| --- | --- |
| `TITLE_L` 28 | 页面大标题（「首页」「书架」「发现」「订阅」「我的」「搜索」） |
| `TITLE_S` 18 | 面板标题、分组名 |
| `BODY` 16 | 正文、行标题、卡片标题 |
| `BODY_S` 14 | 次要正文、搜索历史胶囊、订阅入口胶囊、发现页书源胶囊 |
| `CAPTION` 12 | 描述、计数、宫格标签、副标题 |

现状 67 处裸数字（旧规范 52 处），见 12.1。

> 未进阶梯的语义字号（项目里以裸数字形式散落）：图标 20 / 22 / 28、角标 10、栏标签 11。这些**应该补进 `Tokens.ets`** 而不是继续裸写，见 12.1。

**编辑态标题必须用自适应字号**，不写死档位（见 6.3）。

### 7.4 间距与圆角

间距：`XS 4 / S 8 / M 12 / L 16 / XL 24 / XXL 32`，页面左右 `PAGE 16`，内容底部 `SCROLL_BOTTOM 120`。

圆角：`S 8（行按压块、小控件）/ M 12（卡片托盘）/ L 16（大卡片）/ XL 24（对话框、浮层）/ FULL 999（胶囊、圆按钮）`。

**卡片间距统一 8vp（`Spacing.S`），靠父容器 `Column({ space: Spacing.S })` 实现，卡片自身不写 `margin`。** 这条是从「我的」页量出来的（`MyPage.ets:108-110` 注释：对着用户给的官方截图，1320px 宽截图里三张卡间隙都是 28px，除以 3.5 得 8vp），首页已对齐同一口径。

**两种口径不许混用**：如果卡片自带 `.margin({ left, right })`，父 `Column` 就不要再加 `.padding({ left, right })`——混用会让部分卡片贴边（首页曾出现今日目标卡与 WebDav 卡 `x=0`，而其他卡 `x=56`）。正解是父 `Column` 给 `padding`，卡片全部不写 `margin`。

### 7.5 动效

`Motion{ INSTANT 100 / LOCAL 200 / SHORT 250 / FULL 350 / TAB_SWITCH 320 }`。数值取自 OpenHarmony 公开设计参考（H2），**不是强制值**，偏离时要能解释复杂度、距离、频率。

原则：**只做有因的动效**。现状里显式动画只有五处：我的页设置浮窗的 `TransitionEffect.OPACITY.animation({duration: 200})`、页签栏收起的 `HdsAnimationMode.CLICK_ANIMATION` / 展开的 `SCROLL_ANIMATION`、折叠顶栏的跟手 `offset`、**四个页面（书架 / 发现 / 订阅 / 阅读记录）搜索栏的淡入位移过渡**、以及系统半模态自带的弹入。

**折叠顶栏的跟手位移不加 `animateTo`。** 它由 `onWillScroll` 每帧驱动 `collapseProgress`，本身已经是逐帧连续变化的；套 `animateTo` 反而会滞后。

**搜索栏的显隐必须补间，不许硬切**（用户 m20163：「这些搜索栏都是硬切出来的……让切出来的过程丝滑一点」）。两件套一起上，缺一不可：

```text
// 1) 状态切换包 animateTo，让顶栏占位高度（topAreaHeight / topExtraRowHeight）跟着补间
private toggleSearch(): void {
  this.getUIContext().animateTo({ duration: Motion.SHORT, curve: Curve.FastOutSlowIn }, () => {
    this.isSearch = !this.isSearch;
    if (!this.isSearch) { this.searchKey = ''; }
  });
}

// 2) 搜索框整块挂 transition：淡入 + 从上方 8vp 落下
Column() { Row().height(SEARCH_ROW_GAP); this.searchRow() }
  .width('100%')
  .transition(TransitionEffect.OPACITY
    .combine(TransitionEffect.translate({ y: -8 }))
    .animation({ duration: Motion.SHORT, curve: Curve.FastOutSlowIn }))
```

三条配套约束：
1. **位移只取 8vp**。整块从更高处落下会和顶栏占位高度的补间撞在一起，看起来像被拽下来，而不是展开。
2. **`if` 里的 `@Builder` 调用必须外包一层 `Column`** 才能挂 `.transition`——`@Builder` 返回 `void`，`this.searchRow().transition(...)` 编译不过（`Property 'transition' does not exist on type 'void'`）。
3. **发现页的折叠跟手位移不并进 `transition`**。折叠进度由 `offset` 逐帧驱动，`transition` 只负责出现/消失这一下，两者互不干扰。

验收方式：`snapshot_display -f` 连拍（设备端脚本循环 8–10 帧，`sleep 0.12` 后点按钮），必须能抓到一帧「搜索框半透明、内容还没完全让位」的中间态；只拍到前后两张终态说明仍是硬切。


### 7.6 玻璃配色

```text
Glass.MATERIAL_TINT = '#00FFFFFF'   // 材质染色 0% 白（定稿）
Glass.FILL_STRONG   = '#29FFFFFF'   // 玻璃内高亮层（选中胶囊）16% 白
Glass.LIGHT_COLOR   = '#FFFFFFFF'   // 触点光感反馈色
```

**这条比例已定稿，是 standing preference**（用户 m03623：「OK，以后就按这个比例做那些控件之类的东西」）。新增玻璃控件一律照此办理，不再逐次调参。

---

## 八、状态与数据

### 8.1 装饰器只用四件套

`@State`（161 处）/ `@Prop`（42 处）/ `@StorageProp`（7 处）/ `@Watch`（2 处）。不引入 `@Link` / `@Provide` / `@ObjectLink` / `@Observed`。

两处 `@Watch` 都是「派生状态集中处理」：

| 位置 | 用途 |
| --- | --- |
| `BookshelfPage.ets:92` `@State @Watch('onActiveOverlayChange') activeOverlay` | 浮层状态机 → `bindSheet` 开关 + 通知主壳收起页签栏（见 4.6） |
| `components/GoalRing.ets:21` `@Prop @Watch('onRatioChange') ratio` | 比例变化 → `Canvas` 重绘 |

跨页共享走 `AppStorage`：`safeAreaTop` / `tabBarHeight` / `navIndicatorHeight` / `navStack` 四个键，全部由 `Index.ets` 发布（`:141` / `:144` / `:146` / `:188`）。七个页面用 `@StorageProp('safeAreaTop')` 取用。

### 8.2 `@Prop` 只传小对象

`BookCard` 的五个 `@Prop`（`book` / `cardWidth` / `gridStyle` / `isSelected` / `isEditMode`）都是小对象或标量。大对象一律走回调或从 `mock` 直接读。

**视图态参数要和数据参数分开传。** `isEditMode` 是新增的例子：勾选圆圈只在编辑态显示，如果只靠 `isSelected` 判断，非编辑态会一直挂着一个空心圆（`isSelected` 恒 false）。所以给组件加一个显式的模式开关，把两态分支都包进 `if (this.isEditMode)`，并在页面两处调用（网格 `BookCard`、列表 `BookRow`）都传进去。

### 8.3 数组修改必须整体替换

`@State` 对 `push` / `splice` **不触发重建**。搜索页的 `toggleDraftGroup` / `toggleDraftSource` / `toggleSourceType` 全部改成：

```text
const next = this.draftGroups.filter((g) => g !== name);
if (没删掉) { next.push(name); }
this.draftGroups = next;              // 整体赋值才触发
```

### 8.4 派生状态不许存两份

书架页的选择集只有一个真相 `selectedIds: Set<string>`，所有显示与判断都从它派生：

```text
visibleIds()             → 当前可见书的 id 集
selectedVisibleCount()   → selectedIds ∩ visibleIds 的个数
hasVisibleSelection()    → 上面是否 > 0
```

**这不仅是代码整洁问题，是对上游语义的还原。** 上游 `BookshelfViewModel.kt:433-439`：

```text
selectedVisibleBookUrlsFlow = combine(selectedBookUrlsFlow, visibleBooksFlow) { selected, visible ->
  selected.intersect(visible.mapTo(hashSetOf()) { it.book.bookUrl })
}
```

即页面拿到的选择集**永远裁到当前可见范围**。不这么做就会出现「切到本地分组后显示已选 24 本 · 共 2 本」的矛盾。

### 8.5 行为对齐上游要留行号

每处「照上游这么做」的代码，注释里都写上上游 `文件:行号`。七页现有 30+ 处。这不是形式主义——它让下一个人能判断「这条能不能改」。

**注意区分两种上游**：`legado-with-MD3` 只供**信息架构与行为语义**（有哪些页面、每页显示什么、点了发生什么、文案原文），不供 ArkTS 写法；平台能力一律查鸿蒙 SDK 声明文件。写注释时把两者的来源分开写。

---

## 九、无障碍

| 项 | 要求 | 现状 |
| --- | --- | --- |
| 图标按钮 | 必须有 `.accessibilityText()` | **52 处** |
| 触控目标 | 不小于 `MIN_TOUCH_TARGET`(40vp)，H1 硬要求 | `Tokens.ets:126` |
| 双语义控件 | 两种语义都写进 `accessibilityText` | 「搜索（长按切换筛选）」 |
| 纯装饰元素 | 不加 accessibility 文本 | — |

顶栏玻璃圆按钮是 36×36（视觉尺寸），**小于 40**——这是对齐上游尺寸的取舍。若要严格满足触控目标，需在容器外加透明 padding，目前没做，见 12.3。

---

## 十、文件与目录

| 目录 | 放什么 | 不许放 |
| --- | --- | --- |
| `pages/` | 页面 struct + 主壳 | 可复用组件 |
| `components/` | 跨页复用的 UI 组件 | 业务状态 |
| `model/` | interface / enum / 纯函数 | UI 代码 |
| `mock/` | 演示数据 | 真实网络/存储调用 |
| `theme/` | Token、运行时材质探测 | 页面逻辑 |
| `util/` | 纯函数工具 | 有状态逻辑 |

命名：文件 PascalCase；struct 与文件同名；`private` 方法小驼峰；常量 `SCREAMING_SNAKE`。

**`*.ets.bak-*` 备份文件不许留在源码目录。** 现存两个（`BookshelfPage.ets.bak-before-dualnav`、`BookshelfPage.ets.bak-before-dynamichide`），见 12.4。

---

## 十一、验证

### 11.1 编译

```powershell
$DEVECO="D:\Program Files\Huawei\DevEco Studio"
$env:DEVECO_SDK_HOME="$DEVECO\sdk"
$env:PATH="$DEVECO\jbr\bin;$env:PATH"
$env:npm_config_cache="N:\HarmonyProjects\Finislegado-HarmonyOS\.build\npm-cache"
$env:npm_config_registry="https://repo.harmonyos.com/npm/"
Set-Location "N:\HarmonyProjects\Finislegado-HarmonyOS"
& "$DEVECO\tools\hvigor\bin\hvigorw.bat" assembleHap -p product=default -p buildMode=debug --no-daemon 2>&1 |
  Select-String -Pattern "BUILD SUCCESSFUL|BUILD FAILED|ERROR"
```

约 8-11 秒。**必须用 PowerShell**（`ops_bash` 是 bash，会报 `syntax error near unexpected token '&'`）。

### 11.2 上机

```powershell
$hdc="D:\Program Files\Huawei\DevEco Studio\sdk\default\openharmony\toolchains\hdc.exe"
$t="127.0.0.1:5555"
$hap="N:\HarmonyProjects\Finislegado-HarmonyOS\entry\build\default\outputs\default\entry-default-unsigned.hap"
& $hdc -t $t install -r $hap
& $hdc -t $t shell aa force-stop io.legado.harmonyshell
Start-Sleep 1
& $hdc -t $t shell aa start -a EntryAbility -b io.legado.harmonyshell
Start-Sleep 6
```

**必须 `force-stop` + `start` 重开**，只 `install -r` 会拿到旧帧。

### 11.3 取坐标与截图

```powershell
& $hdc -t $t shell uitest dumpLayout -p /data/local/tmp/x.json
& $hdc -t $t file recv /data/local/tmp/x.json N:\...\x.json
& $hdc -t $t shell uitest screenCap -p /data/local/tmp/x.png
& $hdc -t $t file recv /data/local/tmp/x.png N:\...\x.png
```

- `hdc shell uicmd dumpLayout` **不存在**，别试。
- 节点类型在 `n['attributes']['type']`，`n.get('type')` 恒空。
- 点击用实测 bounds，不要按比例算（点错会点到遮罩上把对话框关掉）。
- 截图文件名每次换新，不要覆盖（`docs/CODE-CONVENTIONS.md` 4.4）。
- 解析中文 JSON 必须用 Python（`C:\Users\<用户名>\AppData\Local\Programs\Python\Python312\python.exe` + `$env:PYTHONIOENCODING="utf-8"`），PowerShell 内联会乱码。写带 `$r(...)` 的字符串时尤其要写 `.py` 文件执行，内联 `-c` 的 `$r` 会被吞掉。

### 11.4 先验操作真的发生

截图没变化时，先确认点击落在目标控件上（`dumpLayout` 量 bounds），再判断功能对不对。历史上多次把「没点到」误判成「功能没实现」。

**四个已踩过的假阴性陷阱：**

| 陷阱 | 现象 | 正解 |
| --- | --- | --- |
| 页签栏收起后点旧坐标 | 点 `y=2636` 落空，切页没发生 | 切页前先 `force-stop` 重启；页签栏五 tab 中心 `y≈2636`，x = 首页 214 / 书架 427 / 发现 639 / 订阅 852 / 我的 1064 |
| `uitest screenCap` 产出 0 字节 | 文件存在但读不出 | 重拍即可，偶发 |
| 自绘对话框点遮罩外 | 面板不关，误判为「按钮失效」 | 点框内按钮；按 Back 键会直接退到桌面 |
| `dumpLayout` 测渲染层状态 | 页签栏视觉已隐藏，dump 仍报 `y2552-2720` | 显隐判断只能看截图 |

### 11.5 日志取证

页面内临时 `console.info` 是最快的定位手段（滚动增量、状态机转移、回调是否到达）。读日志：

```powershell
& $hdc -t $t shell "hilog -x | grep TabHide"
& $hdc -t $t shell "hilog -r"        # 清空
```

`hilog -T <tag>` **无效**，必须管道 `grep`。**验证完必须把临时日志删掉**——`grep` 无输出才算干净。

---

## 十二、待办账本（已知偏离）

**这一节不删项，只挂号。** 每一项都对应真实存在的偏离，做完了才划掉。

### 12.1 裸字号 81 处（应走 `FontSize`）

分布：`ReadRecordPage.ets` 14、`SearchPage.ets` 12、`BookshelfPage.ets` 10、`MyPage.ets` 10、`ThemeConfigPage.ets` 9、`SearchBookCard.ets` 5、`HomePage.ets` 4、`RssPage.ets` 4、`BookCard.ets` 3、`HomeCards.ets` 3、`DiscoverPage.ets` 3、`BookRow.ets` 2、`GroupTabs.ets` 2。

其中一部分是**语义上确实该单独取值**的（图标字号 20/22/28、角标 10、栏标签 11），`Tokens.ets` 里没有对应档位。补法：先在 `Tokens.ets` 加具名常量（如 `FontSize.ICON_S 20` / `ICON_M 22` / `BADGE 10`），再替换。

### 12.2 硬编码十六进制色 50 行

口径：按**行**统计，已排除注释行与色板数据行（一行里 ≥6 个 hex 字面量的视为色板数组）。

| 文件 | 行数 | 能否消除 |
| --- | --- | --- |
| `EntryAbility.ets` | 10 | **不能**。系统栏颜色（`setWindowBackgroundColor` / `setWindowSystemBarProperties`）只接受色值，没有资源入口 |
| `ReadRecordPage.ets` | 8 | 可消除 6 行：`'#14FFFFFF'` 卡片玻璃底 5 处（`:838`/`:924`/`:963`/`:1088`/`:1175`）、`'#1AFFFFFF'` 描边（`:840`）；不能消除 2 行：`sheetBackground()` 的 `'#202020'/'#F1F3F5'`（`:1320`）与 `'#00000066'` 遮罩（`:1746`）按现有豁免口径保留 |
| `Tokens.ets` | 7 | 本来就是色值定义处（`CoverColors.PALETTE` 12 色、`ShadowColor.LIGHT`、`Glass` 三个），正常 |
| `HomePage.ets` | 6 | 可消除 4 行：`'#14FFFFFF'`/`'#1AFFFFFF'`（卡片玻璃底与描边，两卡各一组）、`'#00000066'` 遮罩；不能消除 1 行 `sheetBackground()` |
| `HomeCards.ets` | 4 | 可消除：`CARD_FILL='#14FFFFFF'`、`CARD_STROKE='#1AFFFFFF'`、`'#CC000000'`、一处 `'#1AFFFFFF'` |
| `BookCard.ets` | 3 | 可消除：`'#000000B3'` 渐变、`'#00000066'` 遮罩、`'#0000004D'` 勾选空心圆底 |
| `SearchBookCard.ets` | 2 | 可消除：`'#94000000'` 质检蒙层（两处） |
| `BookshelfPage.ets` | 2 | 可消除：`'#00000066'` 遮罩（两处） |
| `SearchPage.ets` | 2 | 一处 `'#66000000'` 遮罩可消除；一处 `sheetBackground()` 的 `'#202020'/'#F1F3F5'` 不能（见 4.5） |
| `BookCover.ets` | 1 | 可消除：`'#00000066'` 遮罩 |
| `BookRow.ets` | 1 | 可消除：`'#0000004D'` 勾选空心圆底 |
| `DiscoverPage.ets` | 1 | 可消除：`'#00000066'` 遮罩 |
| `RssPage.ets` | 1 | 可消除：`'#00000066'` 遮罩 |
| `MyPage.ets` | 1 | 不能：`sheetBackground()` |
| `ThemeConfigPage.ets` | 1 | 不能：`sheetBackground()` |

**可消除的是三类**：遮罩类（`#00000066` / `#66000000` / `#94000000` / `#000000B3`）、卡片玻璃底（`#14FFFFFF` / `#1AFFFFFF`）、勾选空心圆底（`#0000004D`）。补法：抽成 `Tokens.Overlay.SCRIM` / `SCRIM_DEEP` / `SCRIM_QUALITY` 与 `Tokens.CardGlass.FILL` / `STROKE` / `Tokens.SelectRing.FILL`。**未做。**

`sheetBackground()` 的 `'#202020'/'#F1F3F5'` 不能改资源——系统半模态底色不跟随应用级 `setColorMode`，只能给色值。

### 12.3 顶栏按钮 36vp < 40vp 触控目标

对齐上游尺寸的取舍。要满足 H1 需在容器外加透明 padding 或改用 40。**未做。**

### 12.4 两个 `.ets.bak-*` 备份文件在源码目录

`entry/src/main/ets/pages/BookshelfPage.ets.bak-before-dualnav`（36,985 字节）、`BookshelfPage.ets.bak-before-dynamichide`（36,679 字节）。**未删。** 需要人工确认后清理。

### 12.5 私密密码浮层未上机

`hasAppPassword` 恒为 `false`（项目无密码存储），按钮根本不出现，所以这个浮层（`BookshelfPage.ets:1293` 附近）只有代码、没有验证。

### 12.6 空间动效只验了「不崩」

`interactive`（按压形变）与 `lightEffect`（触点光感）是瞬时反馈，静态截图抓不到。已验证参数合法、不崩、玻璃渲染出来；**视觉正确性未验**。

### 12.7 浅色模式未全量验

深色模式三态已上机（跟随系统/浅色/深色）。浅色模式下各页的玻璃、顶栏、浮层底色**未逐页验证**。新加的编辑态勾选圆圈（品牌色实心 + 白勾 / 半透明空心圆 + 白描边）在浅色下的对比度也**未验**。

### 12.8 我的页偏好只存 `AppStorage`

深色模式偏好杀进程重启后退回「跟随系统」，**未做持久化**。

### 12.9 书架布局模式未持久化

布局设置在面板里切成「列表」能立刻生效（上机确认），但**重启应用会回到网格**。`gridStyle` 只在内存里。

### 12.10 首页 / 发现 / 订阅三页的浮层与长按菜单未点开验证

首页（3 个 `bindSheet` + 2 个对话框 + 书源集切换 + 目标分钟数对话框）、发现页（书源长按菜单）、订阅页（长按菜单：置顶/编辑/登录/停用/删除、删除确认）**全部只有代码、没有上机点开过**。

### 12.11 `GoalRing` 的 `@Watch` 重绘未验

`@Prop @Watch('onRatioChange') ratio` 理论上在目标分钟数改变时触发 `Canvas` 重绘，但**没有改过目标分钟数并观察弧是否跟随**。当前只验了初始绘制。

### 12.12 `SCROLLER` 来源未纳入滚动过滤的验证

`ScrollSource.SCROLLER`（`scroller.scrollTo` 滚回顶部这类程序化滚动）目前**没有专门过滤**，也未测它会不会被误判成「用户上滑」而收起页签栏。现有过滤只排除了 `EDGE_EFFECT`。

---

## 十三、本文怎么复核

```powershell
# 代码规模（口径：换行符计数 = wc -l，不含 .ets.bak-*）
$root = "N:\HarmonyProjects\Finislegado-HarmonyOS\entry\src\main\ets"
$files = Get-ChildItem $root -Recurse -Filter *.ets | Where-Object { $_.Name -notlike '*.bak-*' }
"files = $($files.Count)"                                    # 预期 35
$total = 0; foreach ($x in $files) { $total += (Get-Content -LiteralPath $x.FullName).Count }
"lines = $total"                                             # 预期 13012

# 关键 API 用量（注意：PowerShell 会把注释里的名字也算进去，只适合粗查）
$files | Select-String -Pattern "systemMaterial\(new uiMaterial" | Measure-Object | Select-Object -Expand Count
$files | Select-String -Pattern "\.bindSheet\(" | Measure-Object | Select-Object -Expand Count
$files | Select-String -Pattern ": any|as any|: unknown" | Measure-Object | Select-Object -Expand Count
$files | Select-String -Pattern "\.fontSize\(\d" | Measure-Object | Select-Object -Expand Count
$files | Select-String -Pattern "\.onWillScroll\(" | Measure-Object | Select-Object -Expand Count
$files | Select-String -Pattern "ScrollSource\.EDGE_EFFECT" | Measure-Object | Select-Object -Expand Count
$files | Select-String -Pattern "Palette\." | Measure-Object | Select-Object -Expand Count
```

精确口径（排除注释行）直接跑脚本，输出与本文件零节逐项对应：

```powershell
$env:PYTHONIOENCODING = "utf-8"
& "C:\Users\<用户名>\AppData\Local\Programs\Python\Python312\python.exe" .hvigor\outputs\t10-verify\_spec_baseline.py
```

`ignoreLayoutSafeArea` / `@Builder` / `@State` 这类装饰器与属性，**PowerShell 的 `Select-String` 会把注释里提到的名字也算进去**（实测：`@Builder` 粗算 92、精确 91；`@State` 粗算 142、精确 141；`ignoreLayoutSafeArea` 粗算 8、精确 5，因为 `BookshelfPage.ets:396` 等注释行里也写了这个名字）。要精确统计请用 Python 正则并排除注释行，脚本见 `.hvigor/outputs/t10-verify/_spec_baseline.py` 与 `_spec_colors.py`。

**数字对不上时以命令输出为准，改文档而不是改标准。**

---

## 附：一句话摘要

> 页面是「Stack → HdsNavigation → 一个滚动容器」；顶栏内容只能放 `stackBuilder`（那是唯一会渲染玻璃的系统区域），三种形态：单层 / 双层 / 折叠；玻璃统一 `THIN + 0% 白 + interactive + lightEffect`（输入区不挂动效，选中胶囊不挂玻璃）；滚动驱动一律 `onWillScroll` + 过滤 `ScrollSource.EDGE_EFFECT`，不用 `onDidScroll`；底部面板一律 `bindSheet` 且一个节点只能挂一个，居中对话框自绘并放在 `HdsNavigation` 之外；卡片是托盘、行是独立小卡（12 / 8 / 8vp 三件套），卡片间距 8vp 由父 `Column` 的 `space` 给、卡片不写 `margin`；圆弧用 `Canvas` 不用 `Shape`+`Path`；派生状态不许存两份；行为对齐上游要写行号。
