# T9 实现报告 · 五个 tab 的 HDS 系统级界面

> 实现时间 2026-11-22 14:06–14:21；上机验收 15:00–15:15（Asia/Shanghai）。
> 基线：任务书 `docs/tasks/T9-*.md`（用户 m00002 整份贴入）。
> 行数均用 `wc -l` 实测，命令与输出见第三节。

---

## 一、四段汇报

### 1. 改了什么（文件 + 行数变化）

| 文件 | 变化 | 实测行数 |
| --- | --- | --- |
| `entry/src/main/ets/pages/Index.ets` | 改：98 → 285 行（+187） | 285 |
| `entry/src/main/ets/pages/BookshelfPage.ets` | 改：179 → 198 行（+19） | 198 |
| `entry/src/main/ets/theme/Tokens.ets` | 改：84 → 103 行（+19） | 103 |
| `entry/src/main/ets/theme/MaterialRuntime.ets` | **新建** | 69 |
| `entry/src/main/resources/rawfile/icons/tab_home.svg` | **新建** | 250 字节 |
| `entry/src/main/resources/rawfile/icons/tab_bookshelf.svg` | **新建** | 318 字节 |
| `entry/src/main/resources/rawfile/icons/tab_explore.svg` | **新建** | 242 字节 |
| `entry/src/main/resources/rawfile/icons/tab_rss.svg` | **新建** | 296 字节 |
| `entry/src/main/resources/rawfile/icons/tab_my.svg` | **新建** | 246 字节 |

**行为变化**：

1. `Index.ets` 底栏由「不透明实色 + 纯文字 `Tabs`」改为两条二选一的路径：
   - `MaterialRuntime.useFloatingTabs()` 为真 → `HdsTabs` 悬浮胶囊栏（`barOverlap(true)` + `barFloatingStyle` + IMMERSIVE 材质）；
   - 否则 → 原生 `Tabs` 平铺栏（不透明实色底 + 纯文字标签，视觉与旧版一致，仅标签字号 12 → 11）。
2. 五个 tab 全部挂 `BottomTabBarStyle.of($rawfile(svg), title)`，图标语义照 MD3（房子/书架/罗盘/广播波/人形），选中态靠 `iconStyle` / `labelStyle` 双色染色，标签 11vp 在图标下方。
3. 新增能力探测层 `MaterialRuntime.ets`：`supportsHdsTabs()` 判据是 `deviceInfo.sdkApiVersion >= 23`；`materialType()` IMMERSIVE 优先、缓存、异常降级 NONE。
4. 重复点当前 tab 的处理：只有书架滚回顶部（`BookshelfPage` 新增 `scrollToTop()` + `onReady` 回调），其余四页什么都不做。

**跟任务书骨架不一样的地方（两处，均带理由）**：

- **① 重复点书架的实现方式**：任务书 5.4 的 `selectTab` 里留的是 `// TODO(书架)`。我改成在两条路径的 `Tabs` 上统一挂 `.onTabBarClick(...)`，并用 `BookshelfPage({ onReady })` 回调把实例交给主壳。理由：`selectTab` 是程序化入口、没有挂到栏项上，任务书 5.4a ②明确栏项点击由系统处理；D3 要求的「重复点」必须有一个能拿到点击事件的钩子，SDK 查证 `HdsTabsAttribute` 与原生 `TabsAttribute` 都有 `onTabBarClick(event: Callback<number>)`，它是系统切页之前触发的回调，正是上游 MD3 `MainScreen.kt:250-263` 判断重复点的时机。
- **② `measureNavBar()` 用 `UIContext` 实例方法**：任务书骨架写的是 `getContext(this)` 与全局 `px2vp()`。实测首次构建这两处各产生一条 deprecation WARN（属「与 HDS 无关的新 WARN」，违反判据 E8）。改用 `this.getUIContext().getHostContext()` 与 `uiCtx.px2vp(...)`，功能等价，两条 WARN 消除。

### 2. 为什么这么改（逐条对应账本编号）

| 账本 | 落到哪一行 / 哪个决策 |
| --- | --- |
| A1 | `Index.ets` 根位置换 `HdsTabs`，未引 `HdsNavigation` |
| A2 | `HdsTabs({ barPosition, index, controller })` 写在构造参数里 |
| A3 | `private hdsTabsController: HdsTabsController = new HdsTabsController()` |
| A4 | 保留显式五段 `TabContent`，未用 `ForEach` |
| A5 | 每段挂 `.tabBar(this.bottomTabBarStyle(i))` |
| A6 | `.height('100%')` + `.expandSafeArea([SYSTEM],[BOTTOM])` |
| A7 | `.barMode(BarMode.Fixed)`（两条路径都给） |
| A8 | `.barOverlap(true)` |
| A9 | `.clip(true)`，未加圆角 |
| A10 | `.scrollable(false)`（两条路径都给） |
| A11 | 五个页面标题区一字未动（实测时间戳：四页仍是昨天 15:44–15:56，只有 BookshelfPage 被改） |
| A12 | 根 `Column` 保留 `.backgroundColor(Palette.BACKGROUND)` |
| B1 | 5 个 SVG 新建于 `resources/rawfile/icons/`，`viewBox 0 0 24 24`、stroke-width 2、fill=black 占位 |
| B2 | 语义：房子 / 三本书 / 罗盘 / 广播波 / 人形 |
| B3 | `BottomTabBarStyle.of(this.TAB_ICONS[i], tab.title)` |
| B4 | `.labelStyle({ font, selectedColor, unselectedColor })` |
| B5 | `BottomBar.LABEL_SIZE = 11` |
| B6 | `.iconStyle({ selectedColor, unselectedColor })` |
| B7 | `Palette.ACCENT` / `Palette.TEXT_SECONDARY`（实际导出名，非 `Palette.BRAND`） |
| B8 | `.padding({ left: Spacing.XS, right: Spacing.XS, top: 0, bottom: 0 })` |
| B9 | `.layoutMode(LayoutMode.VERTICAL)` + `.verticalAlign(VerticalAlign.Center)` 显式写 |
| B10 | **部分完成**：平铺路径保留 `.accessibilityText/.accessibilitySelected`；悬浮路径的 `BottomTabBarStyle` 在 SDK 里无 accessibility 方法，见「什么没验」判据 25 |
| B11 | 未做「仅选中显示标签」，挂号 T8（见附 C） |
| B12 | 未做 64×32 底部选中胶囊（`BottomTabBarStyle` 官方注明无 indicator，传 CustomBuilder 会丢材质） |
| C1 | 新建 `MaterialRuntime.ets`，结构照 2.7 节但只实现本任务需要的部分 |
| C2 | `materialType()` IMMERSIVE → ADAPTIVE → NONE，缓存到 `resolvedType` |
| C3 | `materialLevel()` 恒 `MaterialLevel.ADAPTIVE` |
| C4 | `floatingStyle()` 返回**带类型常量**（`const mat: SystemMaterialParams` + `const style: HdsTabsFloatingStyle`） |
| C5 | `bottomMargin()` 用 `navBarHeight`，取不到回落 `BottomBar.BOTTOM_MARGIN_FALLBACK=8` |
| C6 | `barSideMargin: Spacing.L`（16，不是 `Spacing.M`） |
| C7 | 不传 `barWidth`，交系统按页签数算 |
| C8 | `.barBackgroundColor(Color.Transparent)` |
| C9 | `gradientMask: { maskColor: Color.Transparent, maskHeight: BottomBar.GRADIENT_MASK(96) }` |
| C10 | `thermoCtrl: true` + `barOpacity: 1`（隐藏时 0） |
| C11 | 未做 miniBar / adaptToHandedness / 档位设置，挂号（字段位置在 `HdsTabsFloatingStyle` 里已留） |
| D1 | `selectTab()` 走 `hdsTabsController.changeIndex(index)` |
| D2 | `.onChange(index => this.currentIndex = index)` 两条路径都有 |
| D3 | `onTabBarClick` 里只有 index===1 时调 `bookshelfRef.scrollToTop()` |
| D4 | 悬浮路径 `barHeight(0)` + `barOpacity(0)` 两条一起给 |
| D5 | 只留 `@State bottomBarHidden`，不接业务触发 |
| D6 | `.animationDuration(Motion.TAB_SWITCH)` = 320 |
| D7 | 未接 `onContentWillChange` / `onAnimationStart`，挂号 |
| E1 | `supportsHdsTabs() = deviceInfo.sdkApiVersion >= 23` |
| E2 | `useFloatingTabs() = supportsHdsTabs()` |
| E3 | `build()` 里 `if/else` 整棵子树二选一 |
| E4 | 降级 = 原生 `Tabs` + `Palette.SURFACE` 不透明实色，未加模糊 |
| E5 | 降级不改写任何用户可见设置（本任务无设置可写） |
| E6 | `MaterialRuntime` 顶层静态字段初值均为 `null`，`hdsMaterial.*` 求值全在函数体内 |
| E7 | `.key(this.tabsKey())` 绑 `tabs_0_1_2_3_4` 页签 id 串 |
| E8 | **有偏离，如实记录**：除 7 条 HDS 版本 WARN 外，另有 2 条 `.key()` deprecation WARN（任务书内部矛盾：E7 要求加 `.key()`，而 ArkTS 对该 API 出 WARN）。`getContext`/`px2vp` 两条已消除，见 1.② |

**任务书没覆盖的情况，我怎么判断的**：

- `BookshelfPage` 的滚顶入口：任务书只说"暴露一个 `scrollToTop()` 入口"，没说主壳怎么拿到实例。我查了 SDK，ArkTS 里 `@Component struct` 的实例可以作为回调参数传递（构建通过），所以选了 `onReady` 回调而非全局 Store——后者会引入跨任务的状态层，超出 T9 范围。
- 平铺路径同样挂 `onTabBarClick`：任务书 D3 只说"重复点书架滚顶"，没限定只在悬浮路径生效；两条路径共用一个处理函数更符合"用户看到的五个 tab、行为完全一致"（第一节目标第 3 条）。

### 3. 什么没改（5.9 节全表逐项确认）

| 不许动的东西 | 状态 |
| --- | --- |
| 五个页面文件里的标题区 `Row()` | ✅ 一字未动。实测 `BookshelfPage.ets` 标题区仍为原样（报告第三节有 sed 输出） |
| `theme/Tokens.ets` 已有的任何令牌值 | ✅ 只在 `Motion` 末尾追加 `TAB_SWITCH`，末尾新增 `BottomBar` 类；已有 20 个令牌值未改 |
| `entry/src/main/ets/mock/` 五个文件 | ✅ 未动（时间戳仍是昨天 15:43–15:56） |
| `module.json5` 的 `deviceTypes = ["phone","tablet"]` | ✅ 未动 |
| `build-profile.json5` 的 SDK 基线 | ✅ 未动（仍 `6.0.0(20)`，HDS WARN 编译放行） |
| `main_pages.json`（仍只有 `pages/Index`） | ✅ 未动 |
| 阅读器工程 `legado-with-md3-harmonyos` 任何文件 | ✅ 未动（只读查过它的锁文件） |

**账本标「未做，挂号」的项**：

| 项 | 挂到哪 |
| --- | --- |
| B11 标签可见性四值（auto/selected/labeled/unlabeled） | T8 设置 + 平台无「仅选中」档，需自绘 |
| B12 底部 64×32 选中胶囊 | 平台边界（`tab_content.d.ts:928-929` 官方注明无 indicator），不做 |
| C11 miniBar / adaptToHandedness / 档位设置 | 朗读功能落地后 / T8 设置 |
| D5 底栏隐藏的业务触发 | T3 书架 / T7 首页 / T8 我的 |
| D7 onContentWillChange / onAnimationStart | 有页面预加载需求时 |

### 4. 上机验收结果（2026-11-22 15:00–15:15，模拟器 API 26 / 1280×2832 / 密度 3.5）

上机前置：两把模拟器锁均空闲（隔壁 `lead-booksource-ui-impl` 已释放）。本项目 `bash scripts/emu.sh claim --session lead-t9-verify` 持锁至本节写完；`hdc install -r entry-default-unsigned.hap` + `aa start -a EntryAbility -b io.legado.harmonyshell` 成功。共拍 15 张 `t9-*.jpeg`（`docs/screenshots/`）。15:15 已恢复全部临时改动、重建最终悬浮态并重装。

**已上机通过的判据**：

| # | 判据 | 证据（截图 / 数据） |
| --- | --- | --- |
| 7 | 胶囊浮起：左右留边 66px、底边离屏 196px、高 56vp | t9-1；tree 读 Stack bounds `[66,2440][1214,2636]` |
| 8 | 材质采样背景色 | t9-5；像素采样：同一条 y=2605 上，压棕封 (65,54,50) 偏暖、压蓝封 (51,56,75) 偏蓝、压红角标 (74,49,55)、压紫封 (64,50,75) 偏紫；t9-2 纯黑页胶囊中性灰 (19~30 三通道相等) |
| 9 | 五 tab 都有图标，选中蓝/未选灰 | t9-8（发现选中：罗盘蓝、其余灰）；判据 26 同证 |
| 10 | 标签在图标下方，11vp | t9-1/tree：Column 内图标在上、Text 在下 |
| 11 | 高 56vp、四角全圆角 | t9-1/tree 高度换算；目视无方角 |
| 12 | 96 高渐隐 | t9-7：滚到底部后末行文字淡出 |
| 13 | 切页几何不变 | t9-1 vs t9-2：胶囊位置逐点一致 |
| 15 | 重复点书架滚顶 | t9-6：从雪国/百年孤独滚回山茶文具店/长夜将尽 |
| 16 | 重复点其余四页无反应 | 发现页滚动后重复点，前后截图 md5 完全相同 `b069531d...` |
| 18 | 五 tab 不错位 | 书架/发现/我的逐页切换，选中态与实际页一致 |
| 19 | 隐藏后栏消失且不占位 | t9-14：底栏消失，第三行书延伸到屏底 |
| 20 | 强制平铺，五 tab 一致且五页可切 | t9-11/t9-12：`useFloatingTabs()` 临时改 false，平铺栏五项同序，「我的」页可切 |
| 21 | 阈值 >=99 自动降级 | t9-13：`supportsHdsTabs()` 阈值临时改 99，自动平铺，用户可见内容不变 |
| 26 | SVG 被染色（选中变色） | t9-8：选中项图标由黑占位变蓝、未选灰 —— 染色生效，无需备用双套 SVG |

**判据 22（降级无新 HDS WARN）**：降级态构建零 ERROR、WARN 仍为 10 条，与悬浮态完全相同 —— 没有新增 HDS WARN，符合判据字面。但要说明：改的是运行时分支、源码里 HDS API 引用仍在，所以那 7 条 HDS 版本 WARN 在降级构建里并未消失（与判据括号里"它不该引用 HDS API"的理想预期有出入，如实记录）。

**静态判据（非上机，复核通过）**：1（BUILD SUCCESSFUL，最终交付态 9s560ms）、2（零 ERROR，WARN 原文见 3.3）、3（`grep "new TabsController"` 0 命中）、4（10 处 `.tabBar()` 无 CustomBuilder）、5（顶层静态初值全 null）、6（新增中文字面量只在 `TABS.title` 与注释）、23（五页标题区与 mock 未动）。

**仍未验 / 无法验**：

| # / 项 | 原因 |
| --- | --- |
| 判据 24：`HdsTabs` 在 `NavDestination` 内 | T2 未落地，本任务挂载点仍是 `@Entry` 根 —— 任务书明定本任务只能"未验" |
| 判据 14：点 tab 内容横移（非瞬切） | 已设 `animationDuration(320)`，切换肉眼有过渡，但无录屏，横移方向未严格确证 |
| 判据 17：程序化切页走动画 | `selectTab` 本任务没有 UI 触发点，无法触发（任务书 5.6 同述） |
| 判据 25：读屏读出标题与选中态 | 未开读屏；悬浮路径 `BottomTabBarStyle` 无 accessibility 方法（见 B10） |
| U1 | 同判据 24 |
| U2 | 真机/折叠屏/平板 —— 本机只有模拟器 |
| U3 | 浅色配色 —— 模拟器当前深色 |
| U4 | 弱档 SMOOTH —— 本任务恒 ADAPTIVE，未触发 |
| U5 | 横屏/宽窗口三档宽度 —— 未传 `barWidth`，未在宽窗口测 |
| U6 | 五个 SVG 视觉重量已见（判据 9/26），房子/书架/罗盘/广播波/人形清晰可辨 |

---

## 二、销账表（50 项，逐项状态）

> 状态：`✅` = 代码完成且已验证（静态可查或已上机）；`⏳` = 代码完成但需上机确认（本报告 15:16 已全部上机收口）；`📌` = 未做，挂号。

### A 组：主壳容器（12 项）

| # | 项 | 状态 |
| --- | --- | --- |
| A1 | `Tabs` → `HdsTabs`（同一根位置，不引 `HdsNavigation`） | ✅ |
| A2 | `barPosition`/`index`/`controller` 写进构造参数 | ✅ |
| A3 | 控制器用 `HdsTabsController` 实例 | ✅ |
| A4 | 保留显式五段 `TabContent`，不用 `ForEach` | ✅ |
| A5 | 每段挂 `.tabBar(this.bottomTabBarStyle(i))` | ✅ |
| A6 | `.height('100%')` + `.expandSafeArea([SYSTEM],[BOTTOM])` | ✅ |
| A7 | `.barMode(BarMode.Fixed)` | ✅ |
| A8 | `.barOverlap(true)` | ✅（上机 t9-1：胶囊浮起、内容透出） |
| A9 | `.clip(true)`，不加圆角 | ✅（上机 t9-1：全圆角无方角） |
| A10 | `.scrollable(false)` | ✅ |
| A11 | 五页标题区保持现状，不引统一顶栏 | ✅ |
| A12 | 根容器保留 `Palette.BACKGROUND` | ✅ |

### B 组：图标与标签（12 项）

| # | 项 | 状态 |
| --- | --- | --- |
| B1 | 5 张 SVG 进 `rawfile/icons/` | ✅ |
| B2 | 语义房子/书架/罗盘/广播波/人形 | ✅ |
| B3 | `BottomTabBarStyle.of(icon, title)`，icon 传 `$rawfile` | ✅ |
| B4 | `.labelStyle({font:{size:11}, selectedColor, unselectedColor})` | ✅ |
| B5 | 标签字号 11 | ✅ |
| B6 | `.iconStyle({selectedColor, unselectedColor})` | ✅（上机 t9-8：染色生效，选中蓝/未选灰） |
| B7 | `Palette.ACCENT` / `Palette.TEXT_SECONDARY` | ✅ |
| B8 | `.padding({left:XS, right:XS, top:0, bottom:0})` | ✅ |
| B9 | `.layoutMode(VERTICAL)` + `.verticalAlign(Center)` | ✅ |
| B10 | 无障碍标注 | ⏳ 部分：平铺路径有；悬浮路径受 `BottomTabBarStyle` 平台限制 |
| B11 | 不做「仅选中时显示标签」 | 📌 T8 设置 + 平台无此档 |
| B12 | 不做底部 64×32 选中胶囊 | 📌 平台边界，非取舍 |

### C 组：材质与几何（11 项）

| # | 项 | 状态 |
| --- | --- | --- |
| C1 | 新建 `MaterialRuntime.ets` 能力探测层 | ✅ |
| C2 | `materialType()` IMMERSIVE 优先、缓存 | ✅ |
| C3 | `materialLevel()` 恒 `ADAPTIVE` | ✅ |
| C4 | `.barFloatingStyle()` 传带类型常量 | ✅ |
| C5 | `barBottomMargin` 用系统导航条高度，回落 8 | ✅ |
| C6 | `barSideMargin = Spacing.L`(16) | ✅ |
| C7 | 不传 `barWidth` | ✅ |
| C8 | 悬浮时 `barBackgroundColor(Color.Transparent)` | ✅ |
| C9 | `gradientMask: {Transparent, 96}` | ✅（上机 t9-7：末行文字淡出） |
| C10 | `thermoCtrl: true` + `barOpacity: 1` | ✅ |
| C11 | 不做 miniBar / adaptToHandedness / 档位设置 | 📌 朗读落地后 / T8 |

### D 组：状态与交互（7 项）

| # | 项 | 状态 |
| --- | --- | --- |
| D1 | 程序化切页走 `changeIndex`，不直接改 @State | ✅ |
| D2 | `onChange` 同步 @State | ✅ |
| D3 | 重复点当前 tab：只有书架滚顶 | ✅（上机 t9-6 滚顶 + t9-10 重复点发现无反应） |
| D4 | 隐藏用 `barHeight(0)` + `barOpacity(0)` | ✅ |
| D5 | 底栏隐藏业务触发不接，只留 @State | ✅（入口已留）📌 触发挂 T3/T7/T8 |
| D6 | `.animationDuration(320)` = `Motion.TAB_SWITCH` | ✅ |
| D7 | 不接 `onContentWillChange` / `onAnimationStart` | 📌 有预加载需求时 |

### E 组：降级与配套（8 项）

| # | 项 | 状态 |
| --- | --- | --- |
| E1 | `supportsHdsTabs() = sdkApiVersion >= 23` | ✅ |
| E2 | `useFloatingTabs() = supportsHdsTabs()` | ✅ |
| E3 | 整棵子树二选一 `if/else` | ✅ |
| E4 | 降级 = 原生 Tabs + 不透明实色，不加模糊 | ✅（上机 t9-11/t9-13：平铺实色五 tab） |
| E5 | 降级不改写用户可见设置 | ✅ |
| E6 | 禁止模块静态初始化访问 `hdsMaterial` 枚举 | ✅ |
| E7 | `.key()` 绑可见页签 id 串 | ✅（带来 2 条 WARN，见 E8） |
| E8 | 新增 WARN 只允许 HDS 相关 | ⚠️ 偏离：另有 2 条 `.key()` WARN，任务书内部矛盾，如实记录 |

---

## 三、命令原文与证据

### 3.1 构建命令

```bash
cd /n/HarmonyProjects/legado-harmony-shell
bash scripts/build.sh debug
```
（DSH `danger-full-access`；脚本内封装 4 个必需环境变量，见 `scripts/build.sh`）

> 注：项目目录于 2026-11-25 更名为 `Finislegado-HarmonyOS`（中文名「末页」）。本节命令与下文 WARN 原文保留 2026-11-22 当时的路径 `legado-harmony-shell`，未回改——那是当时的真实输出，改了等于篡改记录。按本节复跑时把路径换成新名即可。

### 3.2 尾部 20 行（原文，2026-11-22 14:19 全量重编译）

```
> hvigor Finished :entry:default@CompileArkTS... after 3 s 568 ms 
> hvigor UP-TO-DATE :entry:default@GeneratePkgModuleJson...  
> hvigor Finished :entry:default@ProcessCompiledResources...  
> hvigor Finished :entry:default@PackageHap... after 443 ms 
> hvigor Finished :entry:default@PackingCheck... after 5 ms 
> hvigor WARN: No signingConfig found for product default
> hvigor Finished :entry:default@SignHap... after 2 ms 
> hvigor Finished :entry:default@CollectDebugSymbol... after 2 ms 
> hvigor Finished :entry:assembleHap... after 1 ms 
> hvigor BUILD SUCCESSFUL in 9 s 890 ms 

33 tasks in total: 17 executed, 16 up-to-date
```

完整日志：`docs/t9-build.log`（含全部 WARN 原文）。

### 3.3 WARN 完整原文（10 条，去 ANSI 色）

```
WARN: ArkTS:WARN File: N:/HarmonyProjects/legado-harmony-shell/entry/src/main/ets/theme/MaterialRuntime.ets:46:44
 The 'hdsMaterial' API is supported since SDK version 6.1.0(23). However, the current compatible SDK version is 6.0.0(20).
 It is recommended to use apiAvailable to safeguard API compatibility.

WARN: ArkTS:WARN File: N:/HarmonyProjects/legado-harmony-shell/entry/src/main/ets/theme/MaterialRuntime.ets:46:56
 The 'MaterialType' API is supported since SDK version 6.1.0(23). However, the current compatible SDK version is 6.0.0(20).
 It is recommended to use apiAvailable to safeguard API compatibility.

WARN: ArkTS:WARN File: N:/HarmonyProjects/legado-harmony-shell/entry/src/main/ets/theme/MaterialRuntime.ets:46:69
 The 'NONE' API is supported since SDK version 6.1.0(23). However, the current compatible SDK version is 6.0.0(20).
 It is recommended to use apiAvailable to safeguard API compatibility.

WARN: ArkTS:WARN File: N:/HarmonyProjects/legado-harmony-shell/entry/src/main/ets/theme/MaterialRuntime.ets:67:12
 The 'hdsMaterial' API is supported since SDK version 6.1.0(23). However, the current compatible SDK version is 6.0.0(20).
 It is recommended to use apiAvailable to safeguard API compatibility.

WARN: ArkTS:WARN File: N:/HarmonyProjects/legado-harmony-shell/entry/src/main/ets/theme/MaterialRuntime.ets:67:24
 The 'MaterialLevel' API is supported since SDK version 6.1.0(23). However, the current compatible SDK version is 6.0.0(20).
 It is recommended to use apiAvailable to safeguard API compatibility.

WARN: ArkTS:WARN File: N:/HarmonyProjects/legado-harmony-shell/entry/src/main/ets/theme/MaterialRuntime.ets:67:38
 The 'ADAPTIVE' API is supported since SDK version 6.1.0(23). However, the current compatible SDK version is 6.0.0(20).
 It is recommended to use apiAvailable to safeguard API compatibility.

WARN: ArkTS:WARN File: N:/HarmonyProjects/legado-harmony-shell/entry/src/main/ets/pages/Index.ets:132:6
 'key' can only be used for testing directories 

WARN: ArkTS:WARN File: N:/HarmonyProjects/legado-harmony-shell/entry/src/main/ets/pages/Index.ets:138:6
 The 'barFloatingStyle' API is supported since SDK version 6.1.0(23). However, the current compatible SDK version is 6.0.0(20).
 It is recommended to use apiAvailable to safeguard API compatibility.

WARN: ArkTS:WARN File: N:/HarmonyProjects/legado-harmony-shell/entry/src/main/ets/pages/Index.ets:165:6
 'key' can only be used for testing directories 
```
（另有 1 条构建期 `No signingConfig found for product default`，与代码无关。）

分类：7 条 HDS 版本 WARN（任务书允许）+ 2 条 `.key()` WARN（E7 带来的偏离，如实记录）+ 1 条签名配置 WARN（构建基线既有）。**零 ERROR。**

### 3.4 静态判据命令与输出

```
$ grep -rn "new TabsController" entry/src/main/ets/
（0 命中）

$ grep -rn "\.tabBar(" entry/src/main/ets/pages/Index.ets
110/115/120/125/130 行 → this.bottomTabBarStyle(0..4)   # BottomTabBarStyle 对象
155/157/159/161/163 行 → this.plainBarItem(0..4)         # @Builder 文字树
（无 CustomBuilder）

$ wc -l entry/src/main/ets/pages/Index.ets ... 
285 entry/src/main/ets/pages/Index.ets
198 entry/src/main/ets/pages/BookshelfPage.ets
 69 entry/src/main/ets/theme/MaterialRuntime.ets
103 entry/src/main/ets/theme/Tokens.ets

$ ls -l entry/build/default/outputs/default/*.hap
327750 bytes, Nov 22 14:19 entry-default-unsigned.hap
```

### 3.5 模拟器锁状态（原文）

```
$ bash scripts/emu.sh who
空闲（无锁）

$ cat ../legado-with-md3-harmonyos/tmp/emulator.lock/owner
session=lead-booksource-ui-impl
purpose=booksource UI 收窄上机验证（第 15~16 轮改动）
since=2026-11-22 14:01:30
```
（以上是 14:19 实现时的锁状态。15:00 上机前复查：两把锁均已空闲，隔壁已释放；本项目 `claim --session lead-t9-verify` 持锁至 15:16 写完本节，随后 `release` 复位。）

### 3.6 截图证据

15:00–15:15 上机产出 `docs/screenshots/t9-*.jpeg` 共 15 张，均为本任务实现后的真实形态（不是历史 v6 探针）：

| 文件 | 内容 |
| --- | --- |
| t9-1-default-shelf.jpeg | 默认书架 + 悬浮胶囊 |
| t9-2-mine.jpeg | 我的页（纯黑底，材质中性灰对照） |
| t9-3-back-shelf.jpeg | 从我的切回书架 |
| t9-4-material.jpeg / t9-5-material-overlap.jpeg | 彩色书封压胶囊下（判据 8 采样图） |
| t9-6-repeat-shelf.jpeg | 重复点书架滚顶后 |
| t9-7-gradient-mask.jpeg | 滚到底部（判据 12 渐隐） |
| t9-8-discover.jpeg / t9-9-discover-scrolled.jpeg / t9-10-discover-reclick.jpeg | 发现页选中染色 + 重复点无反应 |
| t9-11-degrade-flat.jpeg / t9-12-degrade-mine.jpeg | 判据 20 强制平铺 |
| t9-13-threshold99-flat.jpeg | 判据 21 阈值 99 自动降级 |
| t9-14-hidden-bar.jpeg | 判据 19 隐藏底栏 |
| t9-15-final-floating.jpeg | 恢复后的最终交付态（悬浮胶囊） |

材质像素采样数据（`tmp/t9_sample_pixels.py` / `tmp/t9_sample_row.py`，Pillow）见第一节第 4 条判据 8。

---

## 四、三条真红线自查

- **8.1 不加装饰**：✅ 未加底部选中胶囊、未加缩放/弹跳、未加阴影/发光、未盖自定义渐变、未加第六个入口、未加统一顶栏。
- **8.2 不伪造证据**：✅ 判据 24 仍标未验（T2 未落地）；判据 26 已上机（t9-8）如实记通过；WARN 原文整段保留；上机结论均附截图/像素/哈希证据，未写「真机验证」（只在模拟器上验）。
- **8.3 上游仓只读**：✅ 未写 `legado-with-MD3` 与 `legado-with-md3-harmonyos`；所有产出落在本项目内（`docs/tasks/T9-REPORT.md`、`docs/t9-build.log`、代码与 SVG）。
