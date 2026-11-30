# 术语表

本表定义「在本项目里读到这个词时它指什么」，以及最容易怎么被用错。每条格式：**术语**：定义。_避免_：误用。

术语按域分组；同一条目不在别处重复定义，需要细节时给链接。本表只收**本项目会用到的**词，不搬阅读器工程与上游的专有名词。

> 最后复核：**2026-11-25**。本表随代码与文档口径更新；改动时同一条目只改一处，别在别处复写定义。

---

## 一、项目与基准

**末页（Finislegado-HarmonyOS）**：本项目的中文名与工程名，目录 `N:\HarmonyProjects\Finislegado-HarmonyOS`。它是一个**外壳工程**：只做界面与交互，复用阅读器工程的后端能力。
_避免_：把「末页」当成阅读器工程的新版本或分支；也不要把它写成「Legado 官方版」。

**外壳工程**：只负责界面层（页面、组件、主题、动效、多端适配），不实现阅读、书源、排版、朗读、数据存储。本项目的一切代码都属于这一层。
_避免_：在外壳里重写后端逻辑（那是阅读器工程的职责）；也避免把「外壳」理解成「空壳」——它要能承载真实后端，不是几个静态页面。

**阅读器工程**：`N:\HarmonyProjects\legado-with-md3-harmonyos`，本项目的**唯一后端来源**。它已经把 Android 版 Legado 的阅读、书源、排版、朗读、数据层移植到鸿蒙。
_避免_：把它当信息架构基准（它自己还没开发完）；准备阶段修改它一行代码。

**上游**：`N:\HarmonyProjects\legado-with-MD3`，Android 原版 Legado（Material 3 版），本项目的**信息架构基准**。只借 IA，不借视觉。
_避免_：把「上游」指阅读器工程——本项目说「上游」默认指 Android 原版；要指阅读器工程时写全名。

**IA（信息架构）**：有哪些页面、每页显示什么、点了发生什么、文案原文。本项目只从上游取 IA。
_避免_：把 IA 当成视觉规范——配色、圆角、控件外观不来自上游，来自官方应用的做法与华为阅读的产品画像。

**MD3**：Material Design 3，上游使用的设计语言。本项目**只借它的信息架构**，不照搬它的配色与控件外观。
_避免_：把「按 MD3 重写」理解成「按 Material 3 的样子画」；也避免把 MD3 的组件尺寸当成本项目的验收标准。

**官方（「像官方」）**：指鸿蒙系统官方应用的做法（如 `applications_notes` 备忘录、`code/UI/Immersive` 沉浸式案例）与华为阅读的产品画像。**鸿蒙官方没有阅读器源码**，这是已取证的事实（见 [OFFICIAL-READER-REFERENCE.md](research/OFFICIAL-READER-REFERENCE.md)）。
_避免_：写「我们参考了官方阅读器源码」——这是伪证；也不要把华为阅读截图当像素级规格（动效、手势阈值、精确色值读不出来）。

---

## 二、鸿蒙与 HDS

**HDS（HarmonyOS Design System）**：华为的设计系统，本机以 `@kit.UIDesignKit` 提供。11 个声明文件 9,113 行、946 条接口；版本分布 6.0.0(20)=640 / 6.1.0(23)=123 / 5.1.0(18)=108 / 26.0.0=41。完整取证见 [HDS-CAPABILITY.md](research/HDS-CAPABILITY.md)。
_避免_：把 HDS 说成「官方设计规范」——它是组件与能力库，规则里的 H1–H4 是来源等级；也不要把 House Style 的数值说成官方要求。

**UIDesignKit**：HDS 的唯一入口模块，`import { ... } from '@kit.UIDesignKit'`。`HdsTabs`、`HdsTabsController`、`HdsTabsFloatingStyle` 都必须从这里导入。
_避免_：从 `@kit.ArkUI` 找 HdsTabs——那里没有；也不要把 `@ohos.*` 与 `@kit.*` 混着 import 同一个组件。

**hdsMaterial / 系统材质**：HDS 的材质能力。`MaterialType`：NONE=0 / ADAPTIVE=100 / IMMERSIVE=101；`MaterialLevel`：EXQUISITE=0 / GENTLE=1 / SMOOTH=2 / ADAPTIVE=10。消费点只有两处：`HdsTabsFloatingStyle.systemMaterialEffect` 与 `TitleBarStyleOptions.systemMaterialEffect`；**NavDestination 侧零命中**。运行期 `getSystemMaterialTypes()` 实测返回 `[101]`（只支持 IMMERSIVE）。
_避免_：把 IMMERSIVE 直接等同「液态玻璃」写死——它是材质类型，实际效果取决于设备与背景；也不要说「所有组件都能挂材质」。

**悬浮胶囊**：HdsTabs 在 `barOverlap(true)` 时出现的悬浮底栏形态。**`barOverlap(true)` 是前提**；只改边距（16→100）不产生胶囊（v6 2x2 分离变量实测）。
_避免_：把「胶囊可见」当成「材质完整实现」——两件事要分别验。

**barOverlap**：HdsTabs 的属性，决定底栏是否与内容重叠。本项目 `hdsTabs()` 路径里必须给 `true` 才出胶囊。
_避免_：只设 `barFloatingStyle` 不设 `barOverlap`，然后说「胶囊没出来」。

**双路径（HDS 路径 / 降级路径）**：本项目主壳同时保留两条渲染路径：`MaterialRuntime.useFloatingTabs()` 为真走 `hdsTabs()`（HdsTabs + 悬浮胶囊 + 系统材质），否则走 `plainTabs()`（原生 `Tabs`）。两条路径承载同样五个页面。
_避免_：只改一条路径导致另一条行为分叉；也避免把降级路径当「临时方案」删掉——低版本设备要靠它。

**HdsTabsController**：HdsTabs 的控制器类型，**不是** `TabsController`。写法 `new HdsTabsController()`。
_避免_：用 `TabsController` 传给 `HdsTabs`——类型不对，编译期或运行期会失败。

**NavDestination / HdsNavigation**：页面栈的承载组件。主壳用 `HdsNavigation(this.pathStack)` + `.hideNavBar(true)` + `.mode(NavigationMode.Stack)` + `.navDestination(this.pageMap)`。**`hideNavBar(true)` 必须给**，否则宽窗口会自动 Split，把悬浮底栏顶掉。
_避免_：把 NavDestination 当成能挂 HDS 材质的地方——实测 NavDestination 侧零材质 API；也不要省略 `hideNavBar(true)`。

**@since / 版本门**：SDK 声明文件里每个接口的起始 API 版本。本项目基线声明 `6.0.0(20)`，而本机 SDK 是 **API 26**（`sdk-pkg.json` → `apiVersion: 26` / HarmonyOS 26.0.0；模拟器 `OpenHarmony-7.0.0.105` / `const.ohos.apiversion = 26`）。`@since 6.1.0(23)` 的接口在 20 基线下**只报 WARN、不报 ERROR**（实测）。
_避免_：把「能编过」当成「能在 20 设备上跑」——WARN 就是警告；也不要凭记忆断言某 API 的 `@since`，去声明文件查。

**HAP / HAR / HSP**：鸿蒙的三种包形态。HAP 是应用安装包（本项目产物 `entry-default-unsigned.hap`）；HAR 是静态共享包（代码与资源复用）；HSP 是动态共享包。
_避免_：把 HAP 说成「APK」；也不要以为未签名 HAP 能装真机——实测只能装模拟器。

---

## 三、设计与代码

**设计基线**：新项目开工前必须建立的 11 项结构产出（定位、用户、场景、IA、视觉、组件、动效、无障碍、多端、性能、验收）。本项目按 `harmonyos-design` skill 的流程建立。
_避免_：跳过基线直接写页面——页面会各自发明一套间距与字号，最后无法统一。

**Token（设计令牌）**：把间距、圆角、字号、颜色、动效时长抽成语义常量。本项目在 `theme/Tokens.ets`（143 行）：`Spacing` / `Radius` / `FontSize` / `Palette` / `Motion`，另有 `theme/MaterialRuntime.ets`（69 行）管材质可用性判断。
_避免_：在页面里直接写 `16`、`#FFFFFF`、`250` 这类裸值——Token 的意义就是不这么写。

**语义层 / 原始值**：Token 分两层。语义层是「做什么用」（如 `Palette.TEXT_SECONDARY`），原始值是具体数值（如 `#999999`）。界面代码只许引用语义层。
_避免_：绕过语义层直接引原始值；也避免把两个语义相同、色值不同的 Token 并存。

**House Style（H4）**：本项目自己的风格约定，**不是**华为/OpenHarmony 官方标准。HDS 规则文件里 H1–H4 是来源等级，H4 就是 House Style。
_避免_：把「按压缩放 0.97」这类 House Style 数值说成「鸿蒙官方规定」。

**BookView / mock**：本项目的假数据视图模型。`model/` 5 个文件 261 行、`mock/` 5 个文件 828 行。它们只提供「数据长什么样」，不提供「数据从哪来」。
_避免_：把 mock 当后端接口；也不要把 `BookView` 当成阅读器工程的 `Book` 实体——字段是投影过的。

**@State / @Prop / @StorageProp**：本项目在用的三种状态装饰器。`@State` 39 处（页面内部状态）、`@Prop` 26 处（父传子，值拷贝）、`@StorageProp` 5 处（AppStorage 单向读）。**本项目没有用** `@Link` / `@Provide` / `@ObservedV2` / `@Trace`。
_避免_：在 `@Prop` 里传大数组或大对象（26 处里有 3 处是数组）——`@Prop` 是深拷贝，列表越大越卡；也避免新引入一套与现有三件套并行的状态方案。

---

## 四、流程与证据

**任务书 / 实现提示词**：`docs/tasks/*.md`，一份可以整份交给实现方的九节文档。它不是给人读的规范，是给实现方逐条执行的指令。
_避免_：把任务书当设计文档读；也不要在任务书里写「不做什么」当禁令。

**取证 / 判断 / 提示词**：本项目的工作三段。取证 = 拿到上游/官方源码行号、SDK 声明、截图判读；判断 = 哪条能做、哪条做不到、代价是什么；提示词 = 写成任务书。**默认不自己写实现。**
_避免_：跳过取证直接写判断；也避免把「我觉得」写进任务书。

**待办账本 / 挂号**：任务书里「上游有、本地没有」的条目列表，每条带 `文件:行号`，状态写「未做，挂号」。做不完体现在报告里，不体现在任务书里删项。
_避免_：把没做的条目从任务书里删掉，让任务书看起来「全做完」。

**三种状态（做不到 / 没验证 / 没做）**：三件不同的事。**做不到** = 平台没能力 / 上游不这么做 / 当前形态不成立，要给证据；**没验证** = 能做但本轮没跑；**没做** = 本轮没动。
_避免_：把「没验」写成「已验证」；把「没做」写成「做不到」；用「近似实现」冒充「做到」。

**三类红线**：① 不许加上游没有的装饰、图标、过渡、色位与语义；② 不许伪造证据；③ 上游仓只读、不 push。
_避免_：把「好看」当理由加装饰；把「大概是这样」当证据。

**盘面（parity rows）**：阅读器工程 `python scripts/parity-rows.py` 统计的七表总数（当前 1,226 行：已接 / 未接 / 不适用）。**本项目没有自己的盘面**；引用阅读器工程的数字时必须写明出处与口径。
_避免_：把阅读器工程的盘面当成外壳工程的完成度；也不要自己写切列脚本重算（口径一定会错）。

**模拟器锁**：`scripts/emu.sh claim --for <用途> --session <标识>` 占用的互斥标记，落在 `tmp/emulator.lock/owner`，TTL 默认 90 分钟，过期不自动清。**两把锁互不可见**：本项目与阅读器工程各一把，但抢同一台模拟器。
_避免_：只看本项目锁就动手——隔壁可能正占着；也不要自动清别人的锁。

**密度 / 视口**：模拟器正常 `Density = 3.5`、视口 365×809vp（1280×2832、560dpi）。跑久了会掉到 1.5（视口 853×1888vp），表现为整屏 UI 偏小。
_避免_：把密度异常当成「应用写死了尺寸」；也不要用 `wm density` 修（鸿蒙没有这个命令）。

---

## 维护约定

- 新增术语时先问：它的误用会导致什么？答不出来，说明这条不值得收。
- 每条只写一次。发现两处定义冲突时，以本节为准，把另一处改成链接。
- 术语表不写教程；需要操作步骤的，链到 [EMULATOR.md](EMULATOR.md) / [BUILD.md](BUILD.md) / [CODE-CONVENTIONS.md](CODE-CONVENTIONS.md)。
