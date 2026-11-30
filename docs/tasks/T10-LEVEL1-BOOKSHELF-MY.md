# T10 · 一级界面两页：书架页 +「我的」页（实现任务书）

> **读者**：实现方（人或 AI）。这份文件是可直接使用的实现提示词，不是说明文档。
> **写于**：2026-11-25。**IA 基准**：`legado-with-MD3`（Android 原版，HEAD `bba5c64`）。**视觉/能力参照**：鸿蒙官方设计艺术（见第五节，证据分层写明哪些是 H1、哪些只是 H2）。
> **外壳现状**：28 个 `.ets` / 2,331 行，五页全是 mock 数据，后端未接入（按用户指示不接）。
> **本轮的硬边界**：只做一级界面；二级界面、导航栈、上机验证全部不进本轮（账本见第七节）。**在用户点头之前不许上机**（第七节的命令级清单）。

## 零、这份任务书要什么

### 0.1 一句话

把「书架」与「我的」两页，从现在的 mock 骨架，做到**一级界面信息完整、控件齐全、观感对齐官方**—— 用户在这一层能感知到的每一个东西（按钮、菜单、浮层、空态、加载态、开关、条件展开的从属操作）都要有，且行为可解释。

### 0.2 三件交付物

| # | 交付物 | 形态 | 为什么是它 |
| --- | --- | --- | --- |
| 1 | **书架页 IA 盘点表** | `docs/notes/T10-BOOKSHELF-IA-AUDIT.md` | 先把「一级界面上到底有什么」盘清楚，才谈得上「都有」。**动代码前先交这一份**（格式见 2.3） |
| 2 | **两页实现** | `entry/src/main/ets/pages/BookshelfPage.ets`、`MyPage.ets` 及配套组件/mock | 主体 |
| 3 | **交付说明** | 对话回复里的四件事（改了什么/为什么改/什么没改/什么没验）+ 8.1 十四条判据的逐条结果 | 让验收可执行 |

### 0.3 本轮的边界（不是禁令，是排期）

| 不入本轮 | 排到哪里 |
| --- | --- |
| 接后端 | 后端仍在高频更新（一天 +61,370 行），见 `docs/research/BACKEND-INTEGRATION-FEASIBILITY.md`（重建版；原文「三前提」已失、未恢复） |
| 二级界面（书籍详情、书源管理、替换规则……） | 用户明确「只设计一级界面」；T2 导航栈落地后逐页立项 |
| 另外三页（首页 / 发现 / 订阅） | 不在本轮，**不许顺手改**（判据 10 会查 mtime） |
| 上机与截图 | 用户要求点头后再上机（m04753） |
| 自造视觉（阴影、渐变、入场动画、运营位） | 永远不做（红线 1） |

**上游有、本轮没做的，一律写进第七节账本，并带 `文件:行号`。** 不许用「本轮不做」把事情抹掉。

### 0.4 上机约束（命令级，不是态度要求）

用户 2026-11-25 00:44 明确指示：**「让他在我点头之前不要上机测试」**。为了让这条可核查，这里写成命令表：

| 允许 | 命令 |
| --- | --- |
| 编译 | `bash scripts/build.sh`（须 `danger-full-access`，见 9.2） |
| 静态统计 | `grep` / `find` / `wc` / node 读文件 |
| 读源码 | 读本项目、读 `N:/HarmonyProjects/legado-with-MD3`、读 SDK 声明文件 |

| 禁止 | 命令 |
| --- | --- |
| 模拟器 | `scripts/emu.sh` **全部子命令**（start/stop/status/cap/tree/tap/tap-text/route/claim/release/who） |
| 设备操作 | `hdc install` / `hdc shell` / `hdc file send` / `aa start` / `aa force-stop` |
| 取证 | 截图 / 录屏 / `uitest` / `hidumper` |
| 锁 | 触碰 `tmp/emulator.lock`（本项目与阅读器工程各一把，互不可见） |

**编译不算上机。** 判据 1（BUILD SUCCESSFUL）必须在本轮跑，否则交付无法成立。

### 0.5 文件边界

| 位置 | 权限 |
| --- | --- |
| `N:/HarmonyProjects/Finislegado-HarmonyOS/**` | 可写（一切产出落在这里） |
| `N:/HarmonyProjects/legado-with-md3-harmonyos/**` | **只读，一行不改**（准备阶段约束）；不 commit、不 push |
| `N:/HarmonyProjects/legado-with-MD3/**` | 只读，不 push |
| `N:/HarmonyProjects/tmp/profile-uicheck/**` | 只读（用户提供的外部输入） |

---

## 一、起点：工程现在是什么样

### 1.1 规模（实测，2026-11-25）

**28 个 `.ets` / 2,331 行**（`wc -l` 口径）。

| 目录 | 文件数 | 说明 |
| --- | --- | --- |
| `pages/` | 6（1,016 行） | 首页 69 / 书架 **198** / 发现 168 / 订阅 190 / 我的 **106** / 主壳 `Index.ets` **285** |
| `components/` | 8 | `BookCard` / `BookCover` / `BookRow` / `BookStrip` / `EmptyState` / `GroupTabs` / `SectionHeader` / `SortBar` |
| `mock/` | 5 | `MockBooks` / `MockDiscover` / `MockHome` / `MockRss` / `MockSettings` |
| `model/` | 5 | `BookView` / `DiscoverView` / `HomeView` / `RssView` / `SettingsView` |
| `theme/` | 2 | `Tokens` / `MaterialRuntime`（HDS 能力探测） |
| `util/` | 1 | `TimeFormat` |
| `entryability/` | 1 | `EntryAbility` |

**两个必须知道的事实**：

1. **`viewmodel/` 是空目录** —— 没有任何编排层。本轮的页面状态全部写在 page 里（`@State`），不引 MVVM；接后端时再按 `viewmodel/BackupConfigViewModel.ets` 的模式补。
2. **没有 `router/` 目录** —— T2 导航栈尚未实现。所以本轮所有「跳转」都是假的（见 3.9）。

**本工程已建 git 仓库（2026-11-30）** —— 判据里凡涉及「改了什么」的核对，优先用 `git status`。本文写作时（2026-11-25）还不是仓库，当时写的是 mtime 口径；历史条目保留不改。

### 1.2 可复用件（先看这一栏，别重造）

| 件 | 位置 | 怎么用 |
| --- | --- | --- |
| 设计令牌 | `theme/Tokens.ets` | `Spacing`（XS4/S8/M12/L16/XL24/XXL32/PAGE16/TAB_BAR56）、`Radius`（S8/M12/L16/XL24/FULL999）、`FontSize`（CAPTION12/BODY_S14/BODY16/TITLE_S18/TITLE22/TITLE_L28）、`Palette`（全部 `$r('sys.color.*')`）、`Motion`、`MIN_TOUCH_TARGET = 40`。**新加的值往这里加，不许在页面里写字面色**（判据 6） |
| 顶栏规格 | `pages/HomePage.ets:23-33` | `Row` + `Text(TITLE_L, Bold)` + `padding{ left/right: PAGE(16), top: L(16), bottom: S(8) }`。五页统一，本轮沿用 |
| 空态 | `components/EmptyState.ets` | 图标 + 主文案 + 可选次文案。书架空态与搜索无结果态都用它 |
| 书封 | `components/BookCover.ets` | 有图/无图的统一封面。**注意它现在被 `BookCard` 按正方形调用**（上游是 5:7，见 3.6） |
| 分组条 | `components/GroupTabs.ets` | **要重写**（现在是胶囊 chip，上游是文本 tab + 指示条，见 3.4） |
| 排序条 | `components/SortBar.ets` | **要删**（上游没有这个工具条，排序在溢出菜单里，见 3.2） |
| 相对时间 | `util/TimeFormat.ets` | 「3 天前」这类，卡片副标题用 |
| HDS 探测 | `theme/MaterialRuntime.ets` | 只在主壳用。本轮两页**不用 HDS 组件**（理由见 5.2 做法 4） |

### 1.3 两页现状与差距

#### 书架页（现 198 行）

现在的结构：自绘标题 `Row`（`Text('书架')` + 右侧 `Text('N 本')`）→ `GroupTabs` → `SortBar` → `EmptyState` / 三列 `Grid` / `List`，配 `onAreaChange` 回填 `contentWidth` 与 `scroller`。

| 缺口 | 现状 | 本轮目标 |
| --- | --- | --- |
| 顶栏 | 只有标题与书籍数 | 标题 + 副标题 + 搜索 + 更多（双语义），编辑态另有 6 个动作（3.2） |
| 搜索 | 无 | 条件展开的搜索栏 + 清除 + 两种无结果态（3.3） |
| 分组条 | 胶囊 chip，带数量 | 文本 tab + 指示条 + 未读才出数量 + 展开按钮（3.4） |
| 内容区 | 只有网格与列表 | 五态（加载阻塞 / 空 / 文件夹根层 / 单分组 / 搜索无结果）+ 下拉刷新 + 拖拽 + 锁定分组（3.5） |
| 卡片 | 封面**正方形**；只有未读角标/本地角标/标题/作者/进度 | 5:7 竖封面、四种网格样式（做 0/1）、列表卡五层信息、分隔线、锁定模糊（3.6） |
| 编辑模式 | 无 | 编辑态 + 浮条 + 6 个批量动作（3.7） |
| 浮层 | 无 | 12 个浮层 + 1 个加载阻塞态（3.8） |
| 出口 | 无 | 统一走 `openExit`（3.9） |

#### 「我的」页（现 106 行）

现在的结构：标题 `Row` → `Scroll` → 遍历 `MOCK_SETTINGS_GROUPS` 输出组标题与行（`constraintSize({ minHeight: MIN_TOUCH_TARGET + 12 })` + `accessibilityGroup(true)`），行尾 `Text('›')`。

`mock/MockSettings.ets` 是 **4 组 15 行**：内容（书源管理 6 个 / 订阅源 4 个 / 替换规则 12 条 / 字典规则 / 朗读引擎 2 个）、外观（阅读界面 / 书架布局 网格 / 主题 跟随系统 / 深色模式 跟随系统）、数据（备份与恢复 / WebDAV 同步 未配置 / 清理缓存 24.6 MB）、关于（版本 0.1.0 / 开源许可 / 帮助与反馈）。

**上游是 3 组 14 行，且顺序、分组语义、行内层数都不同** —— 差异表见 4.6，结论是**整页重建**，不是改造。其中要删掉的是「6 个」「24.6 MB」这类**假统计**（我们没有真实数据，显示具体数字就是伪造）。
---

## 二、书架 IA 盘点法（第一件交付物怎么做）

### 2.1 为什么必须先盘

用户的要求是「一级界面上的溢出菜单、浮窗啊、控件啊，这些用户可感知的东西都要有」。这句话没法直接验收 —— 除非先有一张**穷举清单**，做完后逐条勾。没有清单，「都有」就只能靠感觉宣布，而这正是最危险的事（把「没做」说成「做了」）。

所以第一件交付物是 `docs/notes/T10-BOOKSHELF-IA-AUDIT.md`，**动代码前先交**。它不追求好看，只追求**查得到出处**。

### 2.2 四类载体（盘的时候按这个分类，不要混着数）

| 载体 | 定义 | 书架页的例子 |
| --- | --- | --- |
| **常驻** | 一直在界面上，不依赖任何状态 | 标题、搜索按钮、更多按钮、分组条、每张卡片 |
| **条件展开** | 由某个状态开关决定出现与否，出现后仍属于页面结构（不覆盖别的东西） | 搜索栏（`isSearch`）、编辑态顶栏（`isEditMode`）、编辑浮条（`isEditMode`）、下拉刷新指示器 |
| **临界浮层** | 覆盖在页面之上，有自己的一次性交互，关闭后回到原状 | 12 个 sheet / dialog / menu，加 1 个全屏加载阻塞态 |
| **出口** | 点了会离开这一页（或本该离开）的东西 | 卡片点击/长按 → 详情页、书架管理 → 缓存页、搜索结果 → 全局搜索 |

**为什么这样分**：这四类在 ArkUI 里落点完全不同（常驻 = 结构、条件展开 = 状态 + 动画、浮层 = `bindSheet`/`bindMenu`/自绘 `Stack`、出口 = 一个统一函数）。混着数会在实现时反复返工。

### 2.3 一级 vs 二级的界线（这一条最容易错）

只有三个判据，**全部通过才算一级**：

1. **进出它不改变页面栈**：上游的证据是它由页面内状态控制，而不是 `NavKey` 压栈。书架页的三个典型：①分组切换 —— 走 `pagerState.scrollToPage(index)`，**不压栈**，所以**算一级**；②文件夹根层 —— `SetInFolderRoot(false)` 同样是页面内状态，**算一级**；③卡片点击 —— 走 `onBookClick` → 导航，**是出口（二级）**。
2. **用户在不离开本页的前提下能感知到它**：能看到、能摸到、能看到它出现/消失。
3. **它的状态属于本页**（不是别的页面的状态）。

> **纪律**：清单里每一条都必须带 `文件:行号`。**不许按「我记得」写。** 上游是 Android Kotlin，行号一律指 `legado-with-MD3` 仓库里的文件（路径相对仓库根）。凡是自己推断出来、没有行号支撑的，单独标【推断】并说明推的是什么。

### 2.4 盘点表的格式（七列，不要加减）

```text
| # | 元素 | 载体 | 触发条件 | 上游证据（文件:行号） | 本轮处置 | 去向 |
```

| 列 | 填什么 | 允许的值 |
| --- | --- | --- |
| # | 序号 | A1… 便于引用 |
| 元素 | 用户看到/摸到的东西 | 具体的控件名或文案，不要写「菜单」这类笼统词 |
| 载体 | 四类之一 | 常驻 / 条件展开 / 临界浮层 / 出口 |
| 触发条件 | 什么时候出现 | 状态名（如 `isEditMode`）或手势（长按/点击） |
| 上游证据 | `文件:行号` | 没有就写【推断】+ 理由 |
| 本轮处置 | 三选一 | **做** / **空壳**（有真实控件但没有真实数据或后端行为，且必须在界面上说真话）/ **挂号**（本轮不做，进第七节账本） |
| 去向 | 点了会发生什么 | 出口写 route 名；浮层写「开/关」；纯展示写「—」 |

**「空壳」不是「假装做了」**：空壳必须让用户看出来它现在是演示态（例如 toast 说「演示数据，未接后端」）。**不许让空壳看起来像能用。**

### 2.5 已经核实过的基准（盘的时候拿这个当起点，但要用自己的行号复核）

以下四张表来自 `docs/tasks/T3-BOOKSHELF.md`（79,258 字节，已按 MD3 基准写）。**盘的时候要复核，不要直接抄**（任务书里的行号也可能已经漂移）。

#### 2.5.1 顶栏（`BookshelfScreen.kt:1328` 起）

| 位 | 内容 |
| --- | --- |
| 左（常态） | 编辑态关闭按钮的占位；标题 = `if (isLoading) "加载中…" else title.ifEmpty { "书架" }`；副标题 = `uiState.subtitle` |
| 右（常态） | 一个搜索按钮（`TopBarActionButton`，**带 `onLongClick`**，语义由 `bookshelfSearchActionDirectToSearch` 决定，默认 true = 短按直接搜索 / 长按筛选书架） |
| 左（编辑态） | 关闭按钮，`contentDescription` = 「取消选择」 |
| 右（编辑态） | 6 个动作（见 2.5.3） |
| 下方（条件） | `AnimatedVisibility(visible = uiState.isSearch)` 包 `SearchBar`（有文字出清除按钮） |
| 再下方 | 外部传入的 `bottomContent` = `AppTabRow`（分组条）+ 展开按钮 |
| 折叠行为 | 顶栏会随滚动折叠（`GlassMediumFlexibleTopAppBar`）—— **本轮不实现**，见 3.2【偏离】 |

#### 2.5.2 非编辑态的溢出菜单（11 项）

| # | 文案 | 行为 | 形态 |
| --- | --- | --- | --- |
| 1 | 远程书籍 | `AddRemoteBook` | 出口（搜索页） |
| 2 | 添加本地 | 选文件 | 出口 |
| 3 | 更新目录 | 触发刷新 | 动作（空壳） |
| 4 | 布局设置 | 开 ConfigSheet | 浮层 |
| 5 | 分组管理 | 开 GroupManageSheet | 浮层 |
| 6 | 添加书籍网址 | 开 AddUrlDialog | 浮层 |
| 7 | 选择模式 | `ToggleEditMode` | 进编辑态 |
| 8 | 书架管理 | `onNavigateToCache(groupId)` | 出口 |
| 9 | 导出书单 | 开 ExportSheet | 浮层 |
| 10 | 导入书单 | 开 ImportSheet | 浮层 |
| 11 | 日志 | 开 LogSheet | 浮层 |

#### 2.5.3 编辑态的 6 个动作

| # | 动作 | 行为 | 本轮 |
| --- | --- | --- | --- |
| 1 | 全选 | 选中当前分组的全部 | 真做 |
| 2 | 反选 | 已选的反过来 | 真做 |
| 3 | 缓存 | `BatchDownloadConfirmDialog` | 空壳 |
| 4 | 分组 | `GroupSelectSheet`（**只列 `groupId > 0` 的用户分组**） | 真做（改 mock 数据） |
| 5 | 私密 | 本地密码弹窗，**仅 `privateAccess.hasPassword` 时出现** | 空壳 |
| 6 | 删除 | `DeleteBooksConfirmDialog`（有本地书时才有「删除源文件」复选框） | 真做（改 mock 数据） |

#### 2.5.4 临界浮层（12 个 + 1 个阻塞态）

| # | 浮层 | 形态 | 本轮 |
| --- | --- | --- | --- |
| 1 | 布局面板 `BookshelfConfigSheet`（742 行，五组约 35 项） | 半模态 | 做（7 项真生效，其余只存值） |
| 2 | 分组管理 `GroupManageSheet`（377 行） | 半模态 | 空壳 |
| 3 | 本地密码 `PrivatePassword` | 对话框（**自绘**，见 6.2） | 空壳 |
| 4 | 分组编辑 `GroupEditSheet` | 半模态 | 空壳 |
| 5 | 分组选择 `GroupSelectSheet` | 半模态 | 做 |
| 6 | 添加网址 `AddUrlDialog`（`SourceInputDialog`） | 对话框 | 空壳 |
| 7 | 导入 `ImportSheet`（`FilePickerSheet`，`allowExtensions = ["json","txt"]`） | 半模态 | 空壳 |
| 8 | 导出 `ExportSheet` | 半模态 | 空壳 |
| 9 | 日志 `LogSheet`（`AppLogSheet`） | 半模态 | 空壳 |
| 10 | 批量缓存确认 `BatchDownloadConfirmDialog`（标题「提醒」，正文「是否确认开始缓存？」） | 对话框 | 空壳 |
| 11 | 删除确认 `DeleteBooksConfirmDialog`（标题「删除选中」，正文「已选N本」） | 对话框 | 真做 |
| 12 | 分组菜单 `RoundDropdownMenu`（挂顶栏展开按钮与浮条 chip） | 下拉菜单 | 做 |
| +1 | 加载阻塞态（`uiState.isLoading`，全屏 + 卡片 + 转圈 + `loadingText`） | **独立分支**，不走 `activeOverlay` | 做 |

### 2.6 除了这四张表，还要自己补盘的 8 项

这四张表**不够**。以下八项在 T3 里是分散写的，盘的时候要单独列成行：

| # | 要补什么 | 为什么 |
| --- | --- | --- |
| 1 | 分组条的**全部可见形态**：文本 tab / 隐藏标签 / 文件夹 三形态下分别长什么样、选中态、未读角标、末尾展开按钮 | 三形态共用一套组件，只盘一种会漏 |
| 2 | 卡片的**全部可见层**：封面、未读角标、本地角标、来源标签、标题（最多 2 行）、作者、最新章节、简介、标签、进度、选中背景、锁定遮罩 | 「用户可感知」主要在这些像素上 |
| 3 | **文件夹分组卡片**自己的形态（不是书卡） | 它是独立组件 `BookGroupItem`，有自己的图标与数量 |
| 4 | **锁定分组页**（`isGroupLocked` 分支）长什么样 | 与「锁定书」是两件事 |
| 5 | **下拉刷新**的两种手感：网格在顶部时能否下拉、指示器样式与 `enabled` 门控 | 上游有一条 load-bearing 注释（`:897-901`），说 `uiState` 是普通参数、用 `derivedStateOf` 会把首次值缓存死 → 关掉「允许下拉刷新」后仍能下拉。这条必须知道 |
| 6 | **每个浮层的字段清单**（不是只列名字）：例如布局面板五组各有哪些项、范围值是多少 | 实现时要一项一项写，缺一个就是缺一个 |
| 7 | **三个空态的原文**：书架空（「书架还空着，先去搜索书籍或从发现里添加吧！」）、搜索无结果（「没有书籍，尝试全局搜索」）、我的页无 | 文案要逐字搬 |
| 8 | **每个出口的 route 名** | 本项目无 `router/`，但出口名必须提前定，`openExit` 要用（3.9） |

### 2.7 自检四问（交盘点表之前自己问一遍）

1. **条目数在 60–80 之间吗？** 少于 60 说明漏了（单卡片就有 11 层、单布局面板就有 35 项）；多于 80 说明把同一个东西拆成了多条。
2. **每一条都有 `文件:行号` 或明确标了【推断】吗？** 有一条是「我记得」就不合格。
3. **「做 / 空壳 / 挂号」三栏里，有没有「做」但其实没数据支撑的？** 有就改成「空壳」，并在界面上说真话。
4. **出口那几行，route 名是不是从 `docs/research/IA-MD3.md` 的 73 个路由里挑的？** 不许自造 route 名。

---

## 三、书架页一级界面规格

> 本节的标记约定：**【上游】** = 有 `文件:行号` 支撑的原文事实；**【判断】** = 为了让 ArkUI 落地而做的设计决定，允许被讨论；**【偏离】** = 明知与上游不同，理由必须写进汇报。

### 3.1 目标结构树

```text
Column（满窗，backgroundColor = Palette.BACKGROUND）
├─ 顶栏 Row（常驻；编辑态变形）
│    ├─ 常态：左 = 标题 + 副标题；右 = [搜索] [更多]
│    └─ 编辑态：左 = [关闭]；右 = [全选][反选][缓存][分组][私密][删除]
├─ 搜索栏（条件展开：isSearch）
├─ 分组条（横向可滑 + 末尾展开按钮；文件夹根层时不显示）
├─ 内容区（layoutWeight 1，可下拉刷新）
│    ├─ 空态（书架空 / 搜索无结果）
│    ├─ 文件夹根层（分组样式 = 文件夹 且 在根层）
│    └─ 单分组（网格 / 列表；锁定分组则是锁定页）
└─ 编辑浮条（条件展开：isEditMode，浮在内容区顶部）

临界层（不走页面结构，覆盖在上面）：
  布局面板 / 分组管理 / 本地密码 / 分组编辑 / 分组选择
  添加网址 / 导入书单 / 导出书单 / 日志 / 批量缓存确认 / 删除确认 / 分组菜单
  加载阻塞态（全屏）
```

### 3.2 顶栏

**尺寸与标题规格**：沿用外壳现有五页的统一做法（`pages/HomePage.ets:23-33` 就是这个形状），不要另起一套。

```text
Row
  padding { left: 16, right: 16, top: 16, bottom: 8 }
  左：Text(标题) fontSize 28 fontWeight Bold color Palette.TEXT
       标题 = isLoading ? '加载中…' : (title 为空 ? '书架' : title)      【上游】
  左：副标题（有值才出）fontSize 14 color Palette.TEXT_SECONDARY
       = uiState.subtitle（可空）                                     【上游】
  右：动作按钮 40×40 热区，图标 24，水平间距 4
```

**常态右动作（2 个，顺序固定）**：

| # | 图标 | accessibilityText | 短按 | 长按 |
| --- | --- | --- | --- | --- |
| 1 | 搜索 | 搜索 | `bookshelfSearchActionDirectToSearch`（默认 true）→ 展开搜索栏 | 默认状态下反过来 → 打开书架筛选 |
| 2 | 更多（竖三点） | 更多操作 | 展开 11 项溢出菜单（2.4 B 表） | — |

**【上游】长按语义**：两个动作的文案随 `bookshelfSearchActionDirectToSearch` 互换。默认 true = 短按进搜索、长按开筛选。**不许只做一个方向**——这是上游明确的双击语义。

**【判断】长按提示**：长按不弹菜单时，给一次 `promptAction.showToast`（「长按：筛选书架」）让用户知道这个手势存在。理由：桌面图标长按有系统反馈，自绘按钮没有，不给提示等于藏起来。

**编辑态右动作（6 个，顺序固定）**：全选 / 反选 / 缓存 / 移入分组 / 设为私密 / 删除。

- 「设为私密」**只在 `privateAccess.hasPassword = true` 时出现**，其余五个恒在。 【上游】
- 左侧换成一个关闭按钮（图标 ×），`accessibilityText = '取消选择'`。 【上游】
- 选中数量**不在顶栏重复**：由编辑浮条承担（3.6）。 【判断】

**【偏离】顶栏不折叠**：上游 `GlassMediumFlexibleTopAppBar` 是可折叠 medium 顶栏（滚动时大标题收起为小标题）。ArkUI 没有「按滚动比例连续折叠」的现成能力，硬做要自己算 offset 并逐帧改字号/高度，收益低且容易出现中间态错位。本任务书要求**固定高度顶栏**，与 T7 首页的同类决定保持一致。折叠能力挂号，不实现。

### 3.3 搜索栏（条件展开）

**【上游】** 位置在顶栏**下方**（`bottomContent`），不是替换顶栏。展开动画 `expandVertically() + fadeIn()`，收起 `shrinkVertically() + fadeOut()`。

ArkUI 落点：`Column` + `transition(TransitionEffect.OPACITY.combine(TransitionEffect.asymmetric(TransitionEffect.move(TransitionEdge.TOP), TransitionEffect.move(TransitionEdge.TOP))))` 不够精确——ArkUI 没有「高度从 0 撑开」的单一 API，用下列做法：

```text
外层 Column 固定给 .visibility(this.isSearch ? Visibility.Visible : Visibility.None)
内层 TextInput 用 .height(this.isSearch ? 44 : 0).opacity(this.isSearch ? 1 : 0)
两处都包在 animateTo({ duration: 200, curve: Curve.FastOutSlowIn }) 里改状态
```

时长依据：SKILL §6.2「局部列表变化 ~200ms」。

搜索栏内容：`TextInput`（placeholder 照上游搜索页文案）+ 有文字时右侧清除按钮（图标 ×）。 【上游】

**【判断】** 搜索框圆角用 `Radius.FULL`（胶囊），背景 `Palette.SURFACE`，内边距左 16。理由：M3 搜索栏是填充式胶囊，这是本仓唯一一个搜索控件，形状要和分组 chip 同族。

### 3.4 分组条

**【现状问题】** `components/GroupTabs.ets` 现在是「胶囊 chip + 选中填充 ACCENT + 文案『名 数』」，且**没有展开更多分组的按钮**。上游是 `AppTabRow` + 一个独立的展开按钮（受 `showMoreGroups` 控制），两者语义不同：分组条是导航，展开按钮是「还有更多分组没显示」。

**要求的形态**：

| 元素 | 规格 |
| --- | --- |
| 容器 | 横向 `Scroll`，`scrollBar(BarState.Off)`，左右 padding 16 |
| 单项 | 高度 32；左右 padding 12；字号 14；选中 = 字色 `Palette.ACCENT` + 字重 Medium + 下方 2vp 指示条（宽 = 文本宽，圆角 1）；未选中 = 字色 `Palette.TEXT_SECONDARY` |
| 文案 | 分组名。**数量只在有未读数时显示**（「分组名 3」），且数量用 `Palette.ACCENT`。无未读不显示 0 |
| 间距 | 项与项 8 |
| 长按 | 打开分组编辑（仅用户建的组，`groupId > 0`）；内置组长按无动作，但要长按提示「内置分组不可编辑」 |
| 展开按钮 | 分组条末尾（固定，不随滚动），40×40 热区，图标 chevron-down；受 `showMoreGroups` 控制；点击展开全部分组的溢出菜单 |
| 文件夹根层 | **不显示分组条**（根层本身承担导航） 【判断】 |

**【判断】为什么把 chip 改成带指示条的文本 tab**：分组条下面 8vp 就是内容区，胶囊 chip 的填充色会和网格里的卡片形成两块同权重的实心色，视线会在两者之间跳。文本 + 细指示条把分组条压成一层「标签」，让卡片是页面上唯一的视觉主体。这是 M3 tab 的原始做法，也是上游 AppTabRow 的形态。

**【偏离】** 上游项数多时可能整条可横向滚动且带边缘渐隐。ArkUI 的 `Scroll` 没有「两端渐隐遮罩」现成属性；本任务书要求不加渐隐（无证据说上游有），只用横向滚动。

### 3.5 内容区

**五种状态，按优先级从上到下判**：

| 优先级 | 状态 | 判据 | 渲染 |
| --- | --- | --- | --- |
| 1 | 加载阻塞 | `isLoading` | 内容区上方盖全屏遮罩（3.9），**不走任何浮层队列** 【上游】 |
| 2 | 书架空 | `groups.isEmpty() && !isSearch` | 空态「书架还空着，先去搜索书籍或从发现里添加吧！」+ 底部留 120 空白 【上游】 |
| 3 | 文件夹根层 | `groupStyle === 文件夹 && isRoot && !isUsingStandaloneSearchGroup` | 文件夹卡片网格（3.5.2） 【上游】 |
| 4 | 单分组 | 其余 | 网格 / 列表；若该分组已锁定 → 锁定页 【上游】 |
| 5 | 搜索无结果 | `isSearch && 当前组无书` | 空态「没有书籍，尝试全局搜索」+ 一个「全局搜索」按钮（出口） 【上游】 |

**3.5.1 下拉刷新**

**【上游】** 用 `AppPullToRefresh`，`enabled = (当前分组.enableRefresh ?? true) && !isEditMode`。**编辑态不许下拉**；**分组关掉刷新后不许下拉**。

**【判断】ArkUI 落点**：`Refresh({ refreshing: this.isRefreshing })` 包内容区，`.onRefreshing(() => this.doRefresh())`。`Refresh` 的 `.enabled` 属性在 API 12+ 可用；若目标 SDK 不支持，退化做法是「`!enabled` 时把 onRefreshing 里直接 `isRefreshing = false` 并 toast 一句『该分组已关闭下拉刷新』」——**不许静默失效**。

**3.5.2 文件夹根层**

**【上游】** 分组卡片网格：`folderColumns = if (folderLayoutMode === 0) folderLayoutList else folderLayoutGrid`；`contentPadding horizontal = 4`；`spacedBy(if (isGridMode) 8 else 0)`；`showFastScroll = showBookshelfFastScroller`。

点击分组卡片 → `pagerState.scrollToPage(index)` + `SetInFolderRoot(false)`（**不压栈**，留在本页换根层）；长按 → `GroupEditSheet(groupId)`。 【上游】

**【判断】展开动画**：上游用 `folderTransition.AnimatedContent`（容器变换）。ArkUI 无同名能力，用 `Column` + `.transition(TransitionEffect.OPACITY.animation({duration: 200}))` 做淡入淡出，并在汇报里写「不是上游的容器变换，是替代实现」。

**3.5.3 网格与列表**

**【上游】** 列数与封面宽都来自设置（竖屏 / 横屏各一套）：`columns = if (layoutMode === 0) listCount else gridCount`；`contentPadding horizontal = 8`。

**【判断】** 本轮设置项用 mock 常量（默认竖屏网格 3 列、列表 1 列、封面宽 100），但**必须通过一个 `BookshelfLayoutConfig` 类读取**，不能把 3 写死在 Grid 里。理由：布局面板要能真的改这些值（3.7），写死后改不动。

**3.5.4 快速滚动条**

**【上游】** `showFastScroll = settings.showBookshelfFastScroller`，`FastScrollLazyVerticalGrid` 带一个悬浮的快速滚动指示器（拖动可跳转）。

**【判断】ArkUI 落点**：ArkUI 的 `Grid`/`List` 只有 `scrollBar(BarState.Auto)`（系统滚动条），**没有可拖动的自定义快速滚动条组件**。本轮做法：`scrollBar(BarState.Auto)`，并在汇报里挂号「快速滚动条未实现（ArkUI 无对应组件，需自绘拖动条 + 手动 scrollTo）」。**不许假装做了**。

**3.5.5 拖拽排序**

**【上游】** `canReorderBooks = isEditMode && !isSearch && (分组排序 ?? 全局排序) === 3 && isSelectedGroup` —— **只有排序模式 3（手动排序）才能拖**。拖动中 `alpha = 0.5f`。

**【判断】ArkUI 落点**：`GridItem`/`ListItem` 上 `.onDragStart` / `.onDrop`，配合 `onDragMove` 算插入位置。**【偏离】** ArkUI 拖拽由系统接管拖动预览，「原位半透明」做不到（拖起的那个 item 会被系统画成浮起态）。要求：**不伪装成半透明**，改用「拖起时给原 item 加一圈虚线边框」，并在汇报里写清这是替代。

### 3.6 卡片：网格与列表

**这是本轮视觉改动最大的一块。** 现状 `components/BookCard.ets` 有三处与上游不符：

| # | 现状 | 上游 | 后果 |
| --- | --- | --- | --- |
| 1 | 封面是**正方形**（`BookCover({ coverSize: cardWidth })` + `.height(cardWidth)`） | `aspectRatio(5f/7f)` 竖版 【上游 `BookItem.kt:80` 起】 | 书封是竖的，正方形会把封面裁成中段，视觉上不像书 |
| 2 | 卡片没有圆角容器、没有选中态背景 | 外层 `clip(RoundedCornerShape(4.dp))` + 选中 `background(secondaryContainer)` 【上游】 | 编辑态看不出哪几本被选中 |
| 3 | 信息层只有「封面 + 未读角标 + 本地角标 + 标题 + 作者 + 进度」 | 还有所属分组、最新章节名、等待更新数、标签、简介（列表形态）、来源、更新时间 | 网格卡偏空，列表卡信息密度远低于上游 |

**3.6.1 网格卡（目标）**

```text
Column                                  // 外层，clip 4vp，选中时背景 secondaryContainer
├─ Stack（封面区）                        // padding 4
│   ├─ 封面  width 100% aspectRatio 5/7 clip 4vp
│   │        右上角标：未读/更新（warning 底 + 白字，圆角 4，hPad 4）
│   │        左上角标：本地 (#00000066 底 + 白字)
│   ├─ 锁定遮罩（锁定态：模糊 + 遮罩淡入）
│   └─ 底部渐变（仅「标题压封面」样式）：Transparent → #000000B3 竖向渐变
├─ 标题（压封面样式时移到 Stack 内底部，白字 + 黑 0.5 阴影，maxLines 2）
├─ 作者 / 最新章节（bodySmall 12，TEXT_SECONDARY，maxLines 1）
├─ 简介（可选，labelSmall，TEXT_TERTIARY，maxLines = 配置值，0 则不显示）
└─ 标签行（可选，胶囊标签，与进度同行）
```

**三种网格样式**（`gridStyle` 0/1/2）【上游】

| gridStyle | 标题位置 | 说明 |
| --- | --- | --- |
| 0 标准 | 封面**下方**（padding start/end 4, bottom 4） | 默认 |
| 1 紧凑 | **压**在封面底部（白字 + 渐变 + 2 行） | 信息密度最高 |
| 2 仅封面 | 不显示标题 | 纯图模式 |

**【判断】本轮只做 0 与 1**，2（仅封面）挂号：仅封面形态在没有「长按看详情」的情况下会让书无法被识别，收益小于风险。写进汇报。

**3.6.2 列表卡（目标）**

**【上游】** `NormalCard(cornerRadius = 8)` + 选中背景 `secondaryContainer`；左侧封面宽 `coverWidth`（40–120，可配），封面对齐方式由 `bookshelfListCoverCenter` 决定（Center 或 Top）；右侧 Column padding `{ top: 4, bottom: 4, start: 4, end: 8 }`：

```text
Row
├─ 封面（宽 coverWidth，高 = coverWidth × 7/5）
└─ Column
    ├─ Row [ 标题 titleMediumEmphasized maxLines = titleMaxLines | 未读角标（12 图标 + 数字，圆角 4，hPad 4, vPad 0）]
    ├─ 副标题 bodySmall：最新章节名 或 作者
    ├─ 简介 labelSmallEmphasized（isCompact 时不出）
    ├─ extra 行：来源 / 分组 / 更新时间（按配置显示）
    └─ columnContent：进度 / 等待更新数 / 标签
└─ 分隔线（bookshelfShowDivider 时）：horizontal 16, thickness 0.5, color = outlineVariant @ 50%
```

**【判断】卡片高度不固定**：网格卡高度由「封面 5:7 + 文字行数」决定；列表卡由内容决定。**不许给卡片写死高度**——上游是按内容撑开的，写死会在「简介 3 行」时溢出。

**3.6.3 锁定书**（分组加密码后）

**【上游】** 封面单独模糊（`PrivateLockedCoverBlurRadius`，`tween(320)`）+ 遮罩 `alpha 0→1`（`tween(260)`）；**不整体模糊卡片**，因为会把封面的圆角与阴影一起糊掉。锁定态**不渲染**未读角标 / 来源 / 书名 / 章节 / 标签 / 简介。

**【判断】** ArkUI 用 `.blur(radius)`。要求：先试 `.blur(20)` 加一层 `#00000066` 遮罩；模糊半径最终值等上机目视再定（本轮写 20 为初值，标注「未验」）。

### 3.7 编辑模式

**进入**：溢出菜单第 7 项「选择模式」。 【上游】
**为什么不做长按进编辑**：上游长按卡片「一律进详情页」，编辑只能从菜单进。**不许自作主张加长按进编辑**——那会和「长按看详情」冲突。

**顶栏**：见 3.2（左关闭 + 右 6 动作）。

**浮条**（`isEditMode` 时出现，浮在内容区顶部）【上游 `BookshelfScreen.kt:1200-1270`】

```text
位置：对齐 TopCenter，top = 内容区已滚动偏移 + 6
外壳：Row，圆角 32，背景 Palette.SURFACE（surfaceContainer 近似），padding 8，内间距 8
├─ 关闭按钮：40×40，圆角 16，背景比 SURFACE 深一档，图标 ×
├─ Text(已选 N 本)  fontSize 12, Medium
├─ Text( · 共 N 本)  fontSize 12, TEXT_SECONDARY
└─ 分组 chip（仅分组样式不等于「隐藏标签」时出现）：圆角 16, hPad 12, 图标 chevron-down, 点击开分组菜单
```

**【判断】浮条必须悬在内容之上而不是挤在内容里**：用 `Stack({ alignContent: Alignment.Top })` 让浮条与内容区叠放，否则滚动时浮条会被顶出视口。

**6 个动作的行为边界（关键裁剪）**：

| 动作 | 本轮做到哪一步 | 不许做什么 |
| --- | --- | --- |
| 全选 / 反选 | **真做**（选中集合是纯界面状态，不需要后端） | — |
| 缓存 | 打开确认弹窗；确认后 toast「已开始缓存 N 本（演示数据，未接后端）」 | 不许显示进度条或「缓存完成」 |
| 移入分组 | 打开分组选择（只列 `groupId > 0`）；选中后**真的把 mock 书的 groupId 改掉**并关闭 | 不许假装改完但列表不变 |
| 设为私密 | 打开密码弹窗；输入非空 → 关闭 + toast「已设为私密（演示）」；空输入 → 原地提示「密码不能为空」 | 不许保存任何真密码，不许做解锁流程 |
| 删除 | 打开删除确认；确认后**真的从 mock 列表移除**（内存态） | 不许「删除源文件」（无文件系统） |

### 3.8 布局面板（`BookshelfConfigSheet` 742 行）

**【上游】** 标题「书架布局」，五组，用 `PillHeaderDivider` 分组，控件是 `DropdownSettingItem` / `SwitchSettingItem` / `SliderSettingItem`（T8 里有这套设置行组件的完整规格，直接照用）。

| 组 | 项数（约） | 控件类型 |
| --- | --- | --- |
| 分组 | 2 | Dropdown ×1（分组样式：标签 / 隐藏标签 / 文件夹）+ Switch ×1（隐藏空分组） |
| 排序 | 2 | Dropdown ×2（排序六值 / 排序方向） |
| 布局 | 19 | Dropdown / Slider / Switch 混合（列数、封面宽、分隔线、紧凑详情……） |
| 角标与信息 | 6 | Switch ×6 |
| 其他 | 4 | Switch ×3 + 数字输入 ×1（书架更新数量限制 0–100） |
| 通用 | 2 | Slider（标题最大行数 1–5）+ Switch（封面阴影）；**这两项不在任何 AnimatedVisibility 内，任何布局都显示** |

**本轮要求**：

1. **全部控件都要渲染出来**，分组标题、顺序、文案照上游。这是「用户可感知」的主体，不许因为「后面再接后端」就砍成 3 个开关。
2. **下列 7 项必须真的影响书架渲染**（改完立刻能在面板后面看到变化）：

| 设置项 | 影响 |
| --- | --- |
| 分组样式 `bookGroupStyle` | 切换「有标签 / 无标签 / 文件夹根层」三种一级形态 |
| 布局模式 `bookshelfLayoutMode` | 网格 ↔ 列表 |
| 网格列数 `bookshelfLayoutGrid` | Grid 的 `columnsTemplate` |
| 列表列数 `bookshelfLayoutList` | 本轮列表固定单列，此项只存值并 toast「列表多列需宽屏，本轮固定 1 列」 |
| 网格封面宽度 `bookshelfGridCoverWidth` | 卡片宽度 |
| 封面阴影 `bookshelfCoverShadow` | `.shadow()` 开关 |
| 显示分隔线 `bookshelfShowDivider` | 列表卡下方分隔线 |

3. **其余项**：改的是面板自己的状态对象，点了会变、会记住，但暂不影响书架渲染。**汇报里必须逐项列出哪些「只存值」，不许说成「都生效了」。**
4. **落地形态**：`bindSheet`（半模态）而不是二级页面——它是浮层。 【判断】理由：上游是 sheet；ArkUI 的 `bindSheet` 有系统级手势（下拉关闭）与遮罩，比自绘快且不像「另开一页」。

### 3.9 出口口径与裁剪表

**问题**：本项目**没有 `router/` 目录**（T2 导航栈尚未实现），所以「点出去」没有地方可去。但顶栏溢出菜单 11 项里有 5 项是出口（远程书籍、添加本地、书架管理、导入、导出），卡片点击也是出口（详情页）。**不许因为没有导航栈就不做这些条目**。

**统一出口函数**（新建 `entry/src/main/ets/nav/Exit.ets`）：

```text
// 本轮所有「离开当前页」的入口都走这里，不要各写各的 toast
export function openExit(route: string, label: string, param?: string): void
  → promptAction.showToast({ message: 页面「label」由 T2 导航栈实现，本轮未做, duration: 1500 })
  → 并打一条 hilog：route / label / param，方便 T2 落地时对照
```

**为什么用 toast 而不是「什么都不发生」**：用户点了必须知道「点了有反应、但还没做」。静默失败会让人以为界面坏了。这是真话反馈，不是假成功。

**裁剪表（三类，逐项）**：

| 类别 | 项 | 判据 |
| --- | --- | --- |
| **做（真生效）** | 标题/副标题、搜索栏展开收起与清除、搜索结果过滤 mock、分组条切换与展开、网格/列表切换、下拉刷新（只做 1.2s 转圈后停，**不谎报有新书**）、编辑模式进入退出与选中、浮条、全选/反选/移入分组/删除、布局面板 7 项、空态两分支、锁定页、加载态、卡片全部信息层、文件夹根层 | 纯界面状态，不需要后端 |
| **做（空壳）** | 溢出菜单 11 项全部条目、编辑态缓存、设为私密弹窗、导入/导出 sheet、日志 sheet、添加网址弹窗、分组管理 sheet、分组编辑 sheet、分组菜单 | 界面全对，确认动作给真话 toast，不改数据 |
| **挂号（不做）** | 所有二级目标页（书籍详情、书架管理页、书源管理……）、快速滚动条、折叠顶栏、拖拽原位半透明、网格样式 2（仅封面）、列表多列 | 见第七节账本 |

### 3.10 mock 数据要扩的字段

**【现状】** `mock/MockBooks.ets` 的 `BookView` 只有标题、作者、封面、进度、新章节数、是否本地、阅读状态、分组。**不够画 3.6 的卡片。**

**要求扩到这些字段**（字段名照上游 `BookShelfItem` 的语义，不要自造）：

```text
id / title / author / coverUri            // 已有
latestChapterTitle      // 列表副标题、网格第二行
intro                   // 简介（长文本，用来验证 maxLines 与截断）
tags: string[]          // 标签，2~3 个，其中一个长标签用来验证挤压
unreadCount             // 未读章节数（与 newChapterCount 不同：一个是总数一个是新增）
waitingUpdateCount      // 等待更新数
totalChapterCount
lastUpdateTime          // 相对时间，用 util/TimeFormat 渲染
readState               // 已有，取值 reading / unread / finished
isLocal / isManga / isAudio
groupIds: number[]      // 一本书可属多组（编辑态「移入分组」要用）
progress                // 已有（0~100）
isLocked                // 单本锁定（与分组锁定不同）
```

**数据量**：至少 24 本，且必须刻意构造边界样本：

| 样本 | 为什么必须有 |
| --- | --- |
| 1 本超长书名（20 字以上） | 验证 maxLines 2 截断与列表标题挤压 |
| 1 本无封面 | 验证占位封面 |
| 1 本简介 3 段 200 字 | 验证简介 maxLines 与滚动性能 |
| 1 本 0 章但等待更新数大 | 验证「等待更新」显示 |
| 1 本已读完（progress 100） | 验证完成态颜色 |
| 1 本超长标签 + 3 个短标签 | 验证标签行溢出 |
| 3 本同属「在读」 + 1 个自建分组 | 验证多组归属与「移入分组」 |

**分组 ID 必须换成上游的内置组负数**：`IdAll = -1` / `IdLocal = -2` / `IdReading = -20` / `IdUnread = -21` / `IdReadFinished = -22`，用户自建组用 `> 0`。**现在的 0/1/2/3/4 要全部改掉**——否则「只列 `groupId > 0` 的用户分组」这条规则永远选不出东西。 【上游 T3 已核】
---

## 四、「我的」页一级界面规格

> 事实来源：`MyScreen.kt` 304 行（`MyScreen` :111 起 + `WebServiceSettingBlock` :255 起）、`MyViewModel.kt` 101 行、User 提供的「「我的」页 · 信息架构」（452 行 / 32,082 字节，比对过阅读器工程 `pages/ProfilePage.ets`）。
> **注意**：那份 IA 文档里「本地 x」列写的是**阅读器工程的现状**（自绘 Column、硬编码灰、1vp 分隔线），**不是我们的目标**。目标永远是上游 M3 形态那一列。

### 4.1 上游事实摘要（先看这个，别翻原文档）

| 项 | 事实 |
| --- | --- |
| 页面类型 | **全局功能入口页**。自身不持数据，唯一的值是运行态（Web 服务开关 + 地址），深度 1 |
| 结构 | 3 组 / **14 行**：无标题组（Web 服务块，1 开关行 + 2 按钮）+ 「规则」5 行 + 「其它」8 行 |
| 顶栏 | 标题「我的」，**actions = {}，没有任何动作** |
| 溢出菜单 | **没有**。整页唯一会浮起来的东西是退出。（**不许自造）** |
| 行结构 | leading 图标 24 + headline 16sp Medium + supporting 12sp Medium @70% + trailing（ChevronRight 24 或 Switch） |
| 行尺寸 | 单行 56 / 双行 72；行与行间距 **2**；行本身是独立小卡（圆角 4 + `surfaceContainerLow`） |
| 分组 | 组内上下内边距 8+8；组与组 16；组标题与组体 8；组标题左缩进 16；组标题色 `primary` |
| 内容区 | 左右 16；顶部 = 顶栏高 **+16**；底部 120 |
| 退出 | 最后一行，**无二次确认**（`onExit()` 直接走） |
| 特殊 | AI 对话与设置**单独走回调**（`onNavigateToChat` / `onOpenSettings`），因为它们是「切到别的顶层页」不是「压一页」 |

### 4.2 目标结构树

```text
Column（满窗，backgroundColor = Palette.BACKGROUND）
├─ 顶栏 Row（只有标题「我的」，右侧空）
└─ Scroll（layoutWeight 1）
    └─ Column（左右 16，上 16，下 120）
        ├─ 组 1（无标题）
        │    └─ 卡片内：
        │         ├─ Row：图标 + [标题「Web 服务」+ 描述位] + 右侧 Switch
        │         └─ Row（条件展开，仅运行时）：两个小按钮，右对齐，间距 12
        ├─ 组 2「规则」：书源管理 / 替换净化 / TXT 目录规则 / 字典规则 / 标签规则
        ├─ 组 3「其它」：AI 对话 / 设置 / 书签 / 阅读记录 / 缓存管理 / 文件管理 / 关于 / 退出
        └─（组与组之间 16 空）
```

**组 1 为什么没有标题**：它不是「一类入口」，是一个状态型控制（开关 + 它的从属操作）。给它加标题会让它看起来像「Web 服务这一类的入口列表」，而它其实只有一个开关。 【上游语义】

**组 2 为什么是这 5 行且这个顺序**：书源 → 替换净化 → TXT 目录规则 → 字典规则 → 标签规则，是一条**内容处理流水线**（书源产出内容 → 规则清洗 → 目录解析 → 查词 → 标注）。改顺序会破坏阅读线索。 【上游语义】

**组 3 的排序依据**：常用（AI 对话、设置）→ 少用（书签、阅读记录、缓存、文件）→ 危险（关于、退出）。 【上游语义】

### 4.3 14 行矩阵（逐行，含去向）

| # | 组 | 文案（上游原文） | leading 图标（上游 Material） | 描述位 | trailing | 去向 |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | 无标题 | Web 服务 | `Filled.Web` | **动态**：未运行 = 上游固定文案；运行中 = 服务地址 | **Switch** | （开关，不跳转） |
| 2 | 规则 | 书源管理 | `Filled.Source` | 「新建 · 导入 · 编辑或管理书源」 | ChevronRight | `BOOK_SOURCE_MANAGE` |
| 3 | 规则 | 替换净化 | `Filled.FindReplace` | **无** | ChevronRight | `REPLACE_RULES` |
| 4 | 规则 | TXT 目录规则 | `AutoMirrored.Filled.Rule` | 无 | ChevronRight | `TXT_TOC_RULES` |
| 5 | 规则 | 字典规则 | `AutoMirrored.Filled.LibraryBooks` | 无 | ChevronRight | `DICTIONARY_RULES` |
| 6 | 规则 | 标签规则 | `Filled.Sell` | 无 | ChevronRight | `HIGHLIGHT_TAG_RULES` |
| 7 | 其它 | AI 对话 | `Filled.AutoAwesome` | 无 | ChevronRight | `AI_CHAT`（**顶层页**） |
| 8 | 其它 | 设置 | `Filled.Settings` | 无 | ChevronRight | `APP_SETTINGS`（**顶层页**） |
| 9 | 其它 | 书签 | `Filled.Bookmark` | 无 | ChevronRight | `ALL_BOOKMARKS` |
| 10 | 其它 | 阅读记录 | `Filled.History` | 无 | ChevronRight | `READ_RECORDS` |
| 11 | 其它 | 缓存管理 | `Filled.Download` | 无 | ChevronRight | `CACHE_MANAGEMENT` |
| 12 | 其它 | 文件管理 | `Filled.Folder` | 无 | ChevronRight | `FILE_MANAGER` |
| 13 | 其它 | 关于 | `Filled.Info` | 无 | ChevronRight | `ABOUT` |
| 14 | 其它 | 退出 | `AutoMirrored.Filled.ExitToApp` | 无 | **无**（不画箭头） | 直接执行 |

**七条硬规则**：

1. **只有第 2 行有描述**。其余 13 行不许加副标题——上游就是这样，多写一句就变成另一种界面。
2. **第 14 行没有箭头**，因为它是动作不是入口。
3. 第 14 行放在组 3 最后，**不单独成组**。
4. 组 3 顺序不许调。
5. 两行的行高不同（有描述 72，无描述 56），**不许统一成一个高度**。
6. 整行可点（不只是右侧箭头可点），点击热区 = 整张行卡片。
7. 每行要 `accessibilityGroup(true)`，`accessibilityText` = 文案 + （有描述时拼描述）。

### 4.4 Web 服务块（整页唯一「活的」控件）

**【上游】** `SwitchSettingItem` 一行 + `AnimatedVisibility(isWebServiceRun)` 内的 `Row(End)` 两个 `SmallPlainButton`。

**三个状态**（`MyUiState` 只有 2 个字段，但用户能感知到 3 种）：

| 状态 | 描述位 | 按钮区 | 开关 |
| --- | --- | --- | --- |
| 未开启 | 上游固定文案（取 `strings.xml` 原文） | 不出现 | 关 |
| 已开启 | **服务地址**（`http://<本机IP>:<端口>`，用较长文本测截断） | 出现：`复制地址` / `打开` | 开 |
| 权限未授予 | 上游固定文案 + 一行提示 | 不出现 | 关（切回关） |

**【判断】权限那一档本轮的诚实做法**：真实实现里点开关要先请求本地网络权限，拒绝则回落到「未开启并提示」。本项目**没有真实服务**，所以：**开关只在「演示态」之间切换**，点了立刻切换并改描述位，同时在描述位后面加一句「（演示数据，未启动服务）」。理由：不能显示一个不存在的服务地址让用户以为服务在跑。

**【判断】地址文本**：用 `192.168.1.100:1122` 这种明显像示例的地址，**不要写本机真实 IP**（获取真实 IP 需要网络能力，且会让人以为真在监听）。

**两个按钮**：`复制地址` → `pasteboard`（系统剪贴板，真能复制）；`打开` → `openExit('WEB_SERVICE', '浏览器打开')`（本轮没有浏览器跳转能力，不许假装跳了）。

### 4.5 行的视觉规格（逐值）

```text
行卡片
  height: 有描述 72 / 无描述 56
  margin: 行与行之间 2（用 Row({space:2}) 或逐行 margin-bottom:2）
  borderRadius: 4
  backgroundColor: surfaceContainerLow 近似 → 先用 Palette.SURFACE，若与页面底色区分度不够，改用 $r('sys.color.comp_background_list_card')
  padding: 左右 16
  leading 图标: 24×24, 颜色 onSurfaceVariant 近似 → Palette.TEXT_TERTIARY
  headline: 16, FontWeight.Medium, onSurface → Palette.TEXT
  supporting: 12, FontWeight.Medium, onSurface@70% → Palette.TEXT_SECONDARY
  trailing 箭头: 24×24, onSurfaceVariant → Palette.TEXT_TERTIARY
  图标与文字间距: 16（M3 列表项标准）
组
  卡片容器：圆角 16（AppContainerBackgroundType.Large 的近似值）, 背景 = 比行卡片低一档（用 Palette.SURFACE 时行卡片要更亮）
  组内上下内边距 8 + 8
  组标题: 字号 14, Medium, 色 primary → Palette.ACCENT；左缩进 16；与组体间距 8
组与组之间: 16
```

**【判断】「组卡片 + 行卡片」两层容器**：上游确实是两层（组是一张 Large 卡片，行是组内的小卡）。如果照抄会出现「卡片套卡片」的双层圆角。上游能这么做是因为行与组之间有 8vp 内边距 + 2vp 行间距，视觉上是「一组小纸片放在一张托盘上」。**要求照做**，但必须在汇报里写「上机目视检查双层圆角是否显得脏；若脏，退化为「组无卡片、行有卡片」并在汇报里说明」。

**【判断】分隔线**：上游 `enableItemDivider` 主题可控，本页默认**不出分隔线**（行卡片之间靠 2vp 间距分开就够）。若上机后觉得行卡片连成一片，再加居中收窄的分隔线，不要在实现时凭感觉加。

### 4.6 与现状 mock 的差异（必须整页替换）

| 维度 | 现状 `MyPage.ets` + `MockSettings.ets` | 目标 |
| --- | --- | --- |
| 组数 / 行数 | 4 组 15 行（内容 5 / 外观 4 / 数据 3 / 关于 3） | **3 组 14 行**（无标题 1+2 / 规则 5 / 其它 8） |
| 组标题 | 4 个都有标题（内容/外观/数据/关于） | **第 1 组无标题** |
| 行内元素 | 标题 + 右侧值（`6 个` / `网格` / `24.6 MB`）+ `›` 字符 | 图标 + 标题 + 描述位 + 箭头图标 **或** 开关 |
| 图标 | 无 | 每行都有（14 个） |
| 行容器 | 一组一个大圆角容器，行之间靠 `Divider`？ | **行是独立小卡**（圆角 4），组是托盘（圆角 16） |
| 右侧数值 | `6 个` / `12 条` / `24.6 MB` 这类**统计值** | **去掉**。上游只有 Web 服务那一行有动态描述位 |
| 开关 | 无 | 1 个（Web 服务） |
| 条件展开 | 无 | 有（Web 服务的两个按钮） |
| 危险色 | `清理缓存` 用 `$r('sys.color.warning')` | **没有危险色行**。退出是最后一行，但不涂红 |

**结论：不要在这份 mock 上改字，要按 4.2 重建 `MockSettings` 的数据结构与 `MyPage` 的渲染。**

**【判断】为什么删掉「6 个 / 12 条 / 24.6 MB」这些右侧数值**：它们是「看一眼就知道状态」的信息，但上游没有——因为上游的这类统计在各自子页里。一级界面放统计值会让这一页变成「仪表盘」，而它上游的定位是**入口页**。这是「不许自造」的直接应用：我们手上没有真实统计，造出来就是假数据。

### 4.7 「我的」页上没有任何浮层

上游 actions = {}，退出无二次确认，没有 sheet、没有 dialog、没有菜单。**整页只有一个开关、两个条件按钮、13 个出口。**

所以本任务对「我的」页的浮层要求是**零**。**不许为了「控件齐全」给这一页加溢出菜单、加设置快捷入口、加用户头像卡片。** 用户要的是「一级界面上的东西都要有」，不是「每页都塞满东西」。

**一个例外要写清楚**：退出在本项目里**不能真退出**（会关掉演示 App，用户就没界面可看了）。做法：点击 → `promptAction.showToast({ message: '演示版不退出应用（真实版本此处关闭进程）' })`，并 hilog 记录。这是**降级 + 真话**，不是「做了退出」。
---

## 五、什么叫「官方的前端设计艺术」（这一节决定「像不像」）

User said (m04739)：「一定要结合官方的前端设计艺术」。这一节把它拆成能执行的东西：**证据分层 → 六条做法 → 三条禁止 → 一个检验**。

### 5.1 证据分层（引用前先看这个表）

| 等级 | 来源 | 能证明什么 | 不能证明什么 |
| --- | --- | --- | --- |
| **H1** | 上游 `N:/HarmonyProjects/legado-with-MD3`（Kotlin / Compose 源码，可直接读） | 信息架构、字段、文案、几何值、状态机 | 不代表鸿蒙官方怎么做 |
| **H1** | 官方应用 `openharmony/applications_notes`（备忘录，Apache-2.0，已克隆并逐文件读过） | 官方工程的结构选择（四层分家、断点 520/840、`@CustomDialog`、webview 富文本） | 它的实现有 3 处功能性失效（正则不生效 / 权限申请错 / 无效语句），**不许照抄代码**；也**没用到 HDS** |
| **H2** | 本机 SDK 声明文件：`@kit.UIDesignKit`、`symbolglyph.d.ts`、`@hms.hds.symbolRegister.d.ts` | 系统提供哪些能力、签名、`@since` 版本 | 不能证明「某个 App 实际用了它」 |
| **H2** | 本机 `harmonyos-design` skill（SKILL.md 15,674 字节 + 6 个 references） | 设计原则、动效时长参考表、ArkUI 映射 | 它不是华为官方规范，只是设计基线；**本机这一版里 `HD-*` 规则 ID 一个都没有** |
| **H3** | 华为官方文档站点 | 待查证项（如应用市场 GPL 口径） | **未查证的一律不许写成结论** |

**一条硬规则**：**不许引用 `HD-FOUNDATION-004` / `HD-ADAPT-002` / `HD-NAV-004` / `HD-VISUAL-002` / `HD-ASYNC-001` / `HD-FOUNDATION-006` 这类规则 ID。** 本机技能文件里 grep 不到这些 ID（可能旧版有、已被移除），写进任务书就是伪证。要引用就引节号与原文（如 SKILL.md §6.2 的时长参考表）。

### 5.2 六条做法

#### 做法 1：颜色只从系统语义色取

`theme/Tokens.ets` 里的 `Palette` 已经全是 `$r('sys.color.*')`（`background_primary` / `background_secondary` / `font_primary` / `font_secondary` / `font_tertiary` / `brand` / `comp_divider`）。

**要求**：本轮新增的任何颜色，**不许出现 `#RRGGBB` 字面量**（唯一例外是封面底部渐变 `#000000B3` 与遮罩 `#00000066`——那是叠在图片上的压暗层，不是主题色）。需要新语义时，往 `Palette` 里加一个 `$r('sys.color.*')`，并在注释里写「哪个上游语义 → 对应哪个 sys 色」。

**为什么**：深色模式、高对比度模式、系统主题换色，全靠语义色自动跟随。写死 `#FFFFFF` 在深色模式下就是一块白斑。SKILL.md §5.1「系统能力优先」与 §5.7「可访问默认」都指向这条。

#### 做法 2：能用的系统控件一律用系统的，不自绘

| 需求 | 用系统什么 | 不要自绘 |
| --- | --- | --- |
| 开关 | `Toggle({ type: ToggleType.Switch })` | 自己画圆轨 |
| 下拉刷新 | `Refresh` 组件 | 自己算下拉位移 |
| 半模态面板 | `bindSheet` | 自己画遮罩 + 上滑动画 |
| 输入框 | `TextInput`（系统光标、选择、粘贴菜单、无障碍都自带） | 自己画下划线 |
| 图标 | `SymbolGlyph` | 用 `Text('›')` 拼 |
| 长按菜单 | `bindMenu` / `MenuItem` | 自己画浮层 |
| 搜索 | `Search` 组件（可选）或 `TextInput` + 自绘清除按钮 | 自绘整个搜索框 |

**【判断】搜索栏用哪个**：上游 `SearchBar` 是 M3 高度定制的。ArkUI 的 `Search` 组件自带放大镜图标、清除按钮、取消按钮，但高度与内部间距不好改到 M3 的样子。本轮要求：**先试 `Search`（`SearchOptions` + `.searchButton('搜索')`）**；若改不出 M3 的「填充胶囊 + 左图标 + 右清除」，退化为 `TextInput` + 自绘图标，并在汇报里写「用的是自绘，因为 `Search` 的 XX 属性改不动」。

#### 做法 3：图标用系统符号，不是图片也不是字符

这是这两页**最能拉开「像官方 / 不像官方」差距**的一条，也是 MD3 做不到的事。详见 6.1。

一句话：`SymbolGlyph($r('sys.symbol.magnifyingglass'))` 不是「一个矢量图」，它是**系统符号字体的一员**——会跟着系统字号缩放、支持多层渲染、支持点击时的缩放/弹跳动效。SVG 图片做不到这些。

#### 做法 4：HDS 只用在该用的层

| 该用 | 不该用 | 理由 |
| --- | --- | --- |
| 主壳的 `HdsTabs` 悬浮胶囊（已落地，`pages/Index.ets`） | 这两页里塞 `HdsTabs` | 底栏已由主壳提供 |
| 提示类用 `HdsSnackBar`（若不用系统 toast） | 用 `HdsListItemCard` 做「我的」页的行 | 那是横向信息卡（prefix + 文本 + suffix），装不下「图标 + 标题 + 描述 + 开关」四层 |
| — | 用 `HdsNavigation` 替代本轮结构 | 本轮没有导航栈（T2 未实现） |

**为什么不能为了「用上 HDS」硬塞**：HDS 组件是为**特定形态**设计的（卡片、列表项、导航）。形态不匹配时硬用，结果是「为了用组件而改变信息结构」——那是伪官方。**这两页只用系统控件 + 自绘容器，是正确选择**，不是偷懒。

#### 做法 5：动效只做「有因」的，不加入场动画

| 场合 | 曲线 | 时长 | 依据 |
| --- | --- | --- | --- |
| 搜索栏展开 / 收起 | `Curve.FastOutSlowIn` | 200 | SKILL §6.2「局部列表变化 ~200ms」 |
| 编辑浮条出现 / 消失 | `Curve.FastOutSlowIn` | 250 | 局部、短距离 |
| 分组样式切换（标签 ↔ 文件夹根层） | `Curve.FastOutSlowIn` | 200 | 内容替换 |
| 半模态面板 | 用系统 `bindSheet` 自带 | 不指定 | 系统的转场就是官方转场 |
| 卡片选中 / 取消 | `Curve.EaseInOut` | 100 | 简单颜色或透明度变化 |
| 锁定封面模糊 | `Curve.EaseInOut` | 320 | 上游 `tween(320)` |

**【判断】不许加的东西**：网格/列表切换时的逐项淡入、卡片入场动画（stagger）、页面进入时的平移、任何「渐变装饰」。**理由**：这些动画没有承载状态变化，只是让东西动起来。上游 MD3 也没有——Compose 默认不加入场动画。加了会让界面「像演示」而不是「像系统」。

**一条自检**：每个动画都要能回答「它表达的是哪个状态变化」。答不出来就删掉。

#### 做法 6：无障碍与热区默认就有，不是补丁

| 要求 | 数值 | 出处 |
| --- | --- | --- |
| 最小点按热区 | 40×40 vp（`MIN_TOUCH_TARGET`） | 项目 `Tokens.ets` 已有；SKILL §5.7 |
| 每行 / 每卡合并成一个可读节点 | `accessibilityGroup(true)` | 项目现有代码已用 |
| 有意义的朗读文本 | `accessibilityText`（书名 + 作者 + 进度 / 分组名 + 数量） | 同上 |
| 选中态 | `accessibilitySelected` | `GroupTabs.ets` 已用 |
| 图标按钮必须有文本 | `accessibilityText`（「搜索」「更多操作」「取消选择」） | 纯图标按钮的唯一标签 |

**注意一个坑**：`accessibilityGroup(true)` 会把子节点合并成一个，**合并后 `TextInput` 就读不到了**。所以输入类行（搜索框）**不许**加 `accessibilityGroup`。

### 5.3 三条禁止

| # | 禁止 | 为什么 |
| --- | --- | --- |
| 1 | **不加装饰**：不加卡片阴影（除封面阴影这个上游开关）、不加渐变背景、不加彩色图标底、不加「更多」按钮 | 上游没有。加了就是「像某个模板」，不是「像官方」 |
| 2 | **不造假状态**：不显示假的服务地址、不显示「缓存完成」、不显示统计值（6 个 / 24.6 MB）、下拉刷新不谎报新书 | 假数据比空着更糟：用户会照着它做判断 |
| 3 | **不引假证据**：不引 `HD-*` 规则 ID、不引没读过的文档、不把「我记得上游是」写成「上游是」 | 见 5.1 |

### 5.4 一个检验（交付前自己回答）

> **把这两页的所有文字抹掉，只看形状、色块、间距、动效——还能认出这是鸿蒙应用吗？**

如果只能认出「一个列表」和「一堆卡片」，说明只是换了皮。能认出的标志：系统符号的笔画粗细与系统字号一致、语义色跟着系统深浅色走、开关是系统开关、面板是系统半模态（下拉可关）、点击有系统级的反馈。**这些都不是「画出来像」，是「真的在用系统的东西」。**

---

## 六、ArkUI 落点（含实测签名与坑）

### 6.1 图标体系：SymbolGlyph（本轮必须用）

**【现状】** 本项目 5 个底栏图标是 `$rawfile('icons/tab_*.svg')` 自绘 SVG（`pages/Index.ets` 的 `TAB_ICONS`），**全工程 `sys.symbol` 命中 0**。

**本轮要求**：两页新增的图标**一律用 `SymbolGlyph`**。底栏那 5 个 SVG 不动（主壳不在本轮范围），但**挂账**「全工程图标体系统一」——因为同一屏里一半是 SVG 一半是系统符号，笔画粗细会不一致。

**实测签名**（来源 `D:/Program Files/Huawei/DevEco Studio/sdk/default/openharmony/ets/component/symbolglyph.d.ts`，逐行核对）：

| 属性 | 签名 | 行号 |
| --- | --- | --- |
| `fontSize` | `(value: number \| string \| Resource)` | :641 |
| `fontColor` | `(value: Array<ResourceColor>)` | :659 |
| `fontWeight` | `(value: number \| FontWeight \| string)` | :695 |
| `effectStrategy` | `(value: SymbolEffectStrategy)` | :727 |
| `renderingStrategy` | `(value: SymbolRenderingStrategy)` | :745 |
| `symbolEffect` | `(symbolEffect: SymbolEffect, isActive?: boolean)` / `(symbolEffect, triggerValue: number)` | :761 / :777 |
| `shaderStyle` | `(shader: Array<ShaderStyle \| undefined> \| ShaderStyle)` | :847 |

**枚举值**（同文件）：

```text
SymbolRenderingStrategy { SINGLE = 0, MULTIPLE_COLOR = 1, MULTIPLE_OPACITY = 2 }
SymbolEffectStrategy    { NONE = 0, SCALE = 1, HIERARCHICAL = 2 }
SymbolEffect 子类：ScaleSymbolEffect / HierarchicalSymbolEffect / AppearSymbolEffect /
                   DisappearSymbolEffect / BounceSymbolEffect / ReplaceSymbolEffect / PulseSymbolEffect
```

**三个必须知道的坑**：

1. **`fontColor` 收的是数组不是单值**。写 `.fontColor(Palette.TEXT)` 编译不过，要写 `.fontColor([Palette.TEXT])`。多色渲染时数组里按层给色。
2. **symbol 名写错不会编译报错，是运行期空白**。所以必须逐个验证（见下）。
3. **`symbolEffect` 的 `triggerValue` 版本**是在「同一个效果要重复触发」时用的——给不同的数字就重播。做「点击弹一下」用 `isActive` 版本并把状态摆回去会抖，**优先用 `triggerValue`**。

**怎么验证一个 symbol 名存在**（本轮允许编译，不许上机）：

```text
1) 新建 entry/src/main/ets/pages/SymbolProbe.ets，把候选名全列成 SymbolGlyph($r('sys.symbol.xxx'))
2) main_pages.json 临时登记它，bash scripts/build.sh
3) 编译报 resource not found 的，从候选表里划掉
4) 验完把 Probe.ets 删除、main_pages.json 还原（不许留在工程里）
```

**候选名表**（按语义给，**必须逐个验证**；验不过的按下文兜底链处理）：

| 用在哪 | 候选 `sys.symbol.` 名 |
| --- | --- |
| 搜索 | `magnifyingglass` |
| 更多（竖三点） | `ellipsis` |
| 关闭 | `xmark` |
| 展开箭头 | `chevron_down` / `chevron_right` |
| 缓存 / 下载 | `arrow_down_to_line` |
| 删除 | `trash` |
| 锁定 / 私密 | `lock` |
| 分组 / 文件夹 | `folder` |
| 全选 | `checkmark_square` |
| 反选 | `square_dashed` |
| 书源 | `doc_text` |
| 替换净化 | `arrow_left_arrow_right` |
| TXT 目录规则 | `list_bullet` |
| 字典规则 | `book` |
| 标签规则 | `tag` |
| AI 对话 | `sparkles` |
| 设置 | `gearshape` |
| 书签 | `bookmark` |
| 阅读记录 | `clock` |
| 文件管理 | `folder` |
| 关于 | `info_circle` |
| 退出 | `rectangle_arrow_right` |
| Web 服务 | `globe` |

**兜底链（按顺序，不许跳级）**：

```text
① sys.symbol 里有语义接近的 → 用它（哪怕名字不完全对应语义）
② 没有 → 在 resources/rawfile/icons/ 补一个 24×24 的 SVG，用 Image 加载
③ 都不行 → 才允许用文字符号（如 ×），且必须在汇报里列出来
不许用 emoji。
```

**一条附加发现（写进账本，本轮不做）**：HDS 提供 `symbolRegister.registerSymbol(ttfSrc: Resource, jsonSrc: Resource): boolean`（`@hms.hds.symbolRegister.d.ts`，`@since 5.1.1(19)`，`@syscap SystemCapability.UIDesign.Core`），可以把**自定义 symbol 图标 TTF + 动画参数 JSON** 注册进系统符号体系。这意味着「我们自有的图标（例如阅读器专属的排版图标）」将来可以做成一套符号字体，享受与系统符号同样的动效与渲染策略。**本轮不做**（要做 TTF 工具链，成本远超两页），但它是「用上鸿蒙特性」的真实路径，比画 SVG 更进一步。

### 6.2 组件与 API 落点表

| 需求 | 用什么 | 关键写法 / 坑 |
| --- | --- | --- |
| 顶栏 | `Row` + `Text` | 沿用现有五页写法（`pages/HomePage.ets:23-33`）；不要引入 `Navigation`（本轮无导航栈） |
| 顶栏动作按钮 | `Row` + 40×40 容器 + `SymbolGlyph` 24 | 容器 `.width(40).height(40).justifyContent(FlexAlign.Center).borderRadius(20)`，`.onClick` 挂在容器上；`accessibilityText` 必给 |
| 搜索栏 | `Search` 或 `TextInput` | 先试 `Search`；`TextInput` 需要自己画左图标与清除按钮。**搜索框不许加 `accessibilityGroup`** |
| 分组条 | `Scroll(ScrollDirection.Horizontal)` + `Row` | 指示条用绝对定位的 `Row`/`Column` 叠在选中项下方，或用 `Divider` + `.translate`；**不要用 `Tabs`**（会带整页切换语义） |
| 网格 | `Grid` + `GridItem` | `columnsTemplate` 按列数拼 `'1fr '.repeat(n)`；**不设 `rowsTemplate`** 让行高自适应；`.scrollBar(BarState.Auto)` |
| 列表 | `List` + `ListItem` | `.divider({ strokeWidth: 0.5, color: ..., startMargin: 16, endMargin: 16 })` —— ArkUI 的 `List` 有 `.divider()`，不用手画 |
| 下拉刷新 | `Refresh` | `.onRefreshing()` 里做 1.2s 定时后 `isRefreshing = false`；`.enabled()` 若目标 API 不支持，退化见 3.5.1 |
| 编辑浮条 | `Stack({ alignContent: Alignment.Top })` | 浮条与内容区叠放；`.hitTestBehavior(HitTestMode.Transparent)` 让浮条外的区域仍能滚 |
| 溢出菜单 | `.bindMenu()` + `MenuElement[]` | **`MenuElement` 没有选中态**，要显示勾选就在文案前手拼 `✓ `；图标用 `MenuElement.startIcon`（`Resource`） |
| 半模态面板 | `.bindSheet(isShow, builder, options)` | `SheetOptions` 里 `height: SheetSize.MEDIUM` / `detents: [SheetSize.MEDIUM, SheetSize.LARGE]`；关闭时回调里把 `isShow = false`（**不摆回去会弹不第二次**） |
| 输入式弹窗（本地密码） | **自绘 `Stack` 遮罩 + 卡片** | **不要用 `AlertDialog.show`**：它是静态方法，拿不到其中的 `TextInput` 值（T8 已实测）。自绘时用 `Stack` + 全屏 `#00000066` + 居中卡片 + `TextInput` |
| 确认弹窗 | `AlertDialog.show({ ... buttons })` | 纯确认（无输入）可以用系统对话框，按钮回调里执行 |
| 开关 | `Toggle({ type: ToggleType.Switch, isOn })` | `.onChange()` 里同步回 `@State`；`.selectedColor(Palette.ACCENT)` |
| 提示 | `promptAction.showToast({ message, duration: 1500 })` | 需要 `UIContext`：`this.getUIContext().getPromptAction().showToast(...)`。**不要用已废弃的全局 `promptAction`** |
| 复制地址 | `@kit.BasicServicesKit` 的 `pasteboard` | `pasteboard.getSystemPasteboard().setData(pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, '...'))`；成功给 toast |
| 拖拽 | `GridItem`/`ListItem` 的 `.onDragStart/.onDragEnter/.onDrop` | 见 3.5.5；**不许伪装「原位半透明」** |
| 状态变更动画 | `this.getUIContext().animateTo({ duration, curve }, () => { this.state = x })` | 状态赋值必须**在回调里**；`animateTo` 不能包异步操作 |
| 相对时间 | `util/TimeFormat.ets` | 已有，直接调 |

**一个通用坑**：`.fontColor()` 在 `Text` 上收单值、在 `SymbolGlyph` 上收**数组**。两者同名不同签名，TypeScript 不会提示，只会在编译期报「Argument of type ResourceColor is not assignable to Array<ResourceColor>」。

---

## 七、待办账本

> 口径（照工作区根 `AGENTS.md` 第五节）：**上游有、本地没有的，列成账本，写清文件与行号，状态写「未做，挂号」。** 不写成「不做什么」的禁令。

### 7.1 书架页

| # | 项 | 上游证据 | 本轮状态 |
| --- | --- | --- | --- |
| A1 | 顶栏副标题（`uiState.subtitle`） | `BookshelfScreen.kt:1328` | 做 |
| A2 | 搜索按钮的双语义（短按/长按由 `bookshelfSearchActionDirectToSearch` 决定） | 同上 | 做 |
| A3 | 搜索栏展开/收起 + 清除 | 同上 `bottomContent` | 做 |
| A4 | 分组条（含未读数、长按编辑、横向滚动） | `AppTabRow` | 做（重写 `GroupTabs`） |
| A5 | 「展开更多分组」按钮 | `showMoreGroups` | 做 |
| A6 | 文件夹根层（分组样式 = 文件夹） | `:900-1330` 第二支 | 做 |
| A7 | 锁定分组页 | `Crossfade(isGroupLocked)` | 做（视觉页，解锁流程不做） |
| A8 | 下拉刷新及门控（编辑态不许、分组可关） | `AppPullToRefresh(enabled = ...)` | 做 |
| A9 | 编辑模式进入/退出 | `ToggleEditMode` | 做 |
| A10 | 编辑浮条（已选/共/分组 chip） | `:1200-1270` | 做 |
| A11 | 全选 / 反选 | 编辑态 6 动作 | 做 |
| A12 | 缓存（确认弹窗） | `BatchDownloadConfirmDialog` | 做（空壳） |
| A13 | 移入分组（只列 `groupId > 0`） | `GroupSelectSheet` | 做 |
| A14 | 设为私密（仅 `hasPassword` 时出现） | `PrivatePassword` | 做（空壳） |
| A15 | 删除选中（含「删除源文件」复选框条件） | `DeleteBooksConfirmDialog` | 做 |
| A16 | 布局面板（五组全项） | `BookshelfConfigSheet.kt` 742 行 | 做（7 项真生效，其余只存值） |
| A17 | 分组管理 sheet | `GroupManageSheet.kt` 377 行 | 做（空壳） |
| A18 | 分组编辑 sheet | `GroupEditSheet` | 做（空壳） |
| A19 | 添加书籍网址弹窗 | `SourceInputDialog` | 做（空壳） |
| A20 | 导入书单 sheet | `FilePickerSheet`（json/txt） | 做（空壳） |
| A21 | 导出书单 sheet | `ExportSheet` | 做（空壳） |
| A22 | 日志 sheet | `AppLogSheet` | 做（空壳） |
| A23 | 分组下拉菜单 | `RoundDropdownMenu` | 做 |
| A24 | 加载阻塞态（全屏，独立分支） | `if (uiState.isLoading)` | 做 |
| A25 | 网格卡：5:7 封面、4vp 圆角、选中背景、角标、标签、简介 | `BookItem.kt:80` 起 | 做 |
| A26 | 列表卡：8vp 圆角、封面宽可配、标题+角标、副标题、简介、extra、分隔线 | `BookItem.kt:152` 起 | 做 |
| A27 | 锁定书封面单独模糊 + 遮罩、隐藏全部文字 | `:979` | 做（半径待上机定） |
| A28 | 拖拽排序（仅手动排序模式 3） | `rememberReorderableLazyGridState` | 做 |
| A29 | 快速滚动条 | `FastScrollLazyVerticalGrid` | **未做，挂号**（ArkUI 无可拖动快速滚动条组件，需自绘） |
| A30 | 卡片点击 → 详情页 | `onBookClick(book, sharedCoverKey)` | 做（出口，`openExit`） |
| A31 | 长按卡片 → 详情页 | 同上 | 做（出口） |
| A32 | 网格样式 1（标题压封面） | `gridStyle == 1` | 做 |
| A33 | 网格样式 2（仅封面） | `gridStyle == 2` | **未做，挂号**（见 3.6.1 判断） |
| A34 | 搜索无结果态 + 「全局搜索」按钮 | `BookshelfPage` 空态两分支 | 做 |
| A35 | 书架空态 | `EmptyMessage(...)` | 做 |
| A36 | `formattedIntroCache`（简介截断缓存 500 条） | `:213-250` | **不做**（本轮 24 本数据，无性能问题；接后端时必做） |
| A37 | 顶栏折叠（`GlassMediumFlexibleTopAppBar`） | 上游顶栏 | **未做，挂号**（见 3.2 偏离） |

### 7.2 我的页

| # | 项 | 上游证据 | 本轮状态 |
| --- | --- | --- | --- |
| B1 | 重建数据结构为「3 组 / 14 行」 | `MyScreen.kt:111` 起 | 做（替换 `MockSettings.ets`） |
| B2 | 顶栏只有标题「我的」，无动作 | `actions = {}` | 做 |
| B3 | 组 1 无标题 | `SplicedColumnGroup(title = "")` | 做 |
| B4 | Web 服务开关行（图标 + 标题 + 动态描述 + Switch） | `WebServiceSettingBlock :255` | 做 |
| B5 | 运行时条件展开的两个小按钮 | 同上 `AnimatedVisibility(isWebServiceRun)` | 做 |
| B6 | 「复制地址」真能复制 | `CopyUrl(url)` | 做（真 pasteboard） |
| B7 | 「打开」跳浏览器 | `OpenUrl(url)` | 做（出口，`openExit`） |
| B8 | 组 2「规则」5 行（顺序固定） | `MyScreen.kt` 组 2 | 做 |
| B9 | 组 3「其它」8 行（常用→少用→危险） | 组 3 | 做 |
| B10 | 行内四层（图标/标题/描述/尾随） | `ClickableSettingItem` / `SwitchSettingItem` | 做 |
| B11 | 行是独立小卡（圆角 4）、组是托盘（16） | `SplicedColumnGroup` + `AppContainerBackgroundType.Large` | 做（双层圆角需上机目视） |
| B12 | 双行 72 / 单行 56（不统一） | 同上 | 做 |
| B13 | 13 个出口（唯第 2 行有描述，唯第 14 行无箭头） | 14 行矩阵 | 做 |
| B14 | 退出无二次确认 | `onExit()` | 做（降级：toast 说明演示版不退出） |
| B15 | 无溢出菜单 | `actions = {}` | **不做**（这是「不做」不是「漏做」） |
| B16 | 本地网络权限申请（`RequestLocalNetworkPermission` effect） | `MyViewModel` | **未做，挂号**（无真实服务，申请权限无意义） |

### 7.3 跨两页 / 基础设施

| # | 项 | 说明 | 状态 |
| --- | --- | --- | --- |
| C1 | `nav/Exit.ets` 统一出口 | 见 3.9 | 做 |
| C2 | `SymbolProbe` 验证图标名（验完删除） | 见 6.1 | 做 |
| C3 | `theme/Tokens.ets` 补语义色与尺寸 | 只加声明色，不加字面色 | 做 |
| C4 | 两页无障碍（热区 / group / text / selected） | 见 5.2 做法 6 | 做 |
| C5 | **文案资源化**（`string.json` + `$r('app.string.*')`） | 上游 3,827 条文案尚未导入本项目 | **未做，挂号**（理由见 7.4） |
| C6 | 全工程图标体系统一（SVG → SymbolGlyph） | 底栏 5 个 SVG 仍是自绘 | **未做，挂号** |

### 7.4 挂号清单（本轮明确不做，但记在账上）

| # | 项 | 为什么不做 | 什么时候该做 |
| --- | --- | --- | --- |
| D1 | 全部二级页面（书籍详情、书架管理页、书源管理、替换规则……） | User 明确「只设计一级界面，二级界面先忽略」 | T2 导航栈落地后逐页立项 |
| D2 | `router/` 导航栈（`NavPathStack`） | 同上 | T2 |
| D3 | 快速滚动条 | ArkUI 无可拖动快速滚动组件（见 A29） | 自绘拖动条 + `scrollTo` 专项 |
| D4 | 顶栏折叠 | ArkUI 无连续折叠能力（见 A37） | 有官方做法可参考时再评估 |
| D5 | 网格样式 2（仅封面） | 无详情页时不可识别（见 A33） | 详情页可用后 |
| D6 | 简介截断缓存 | 24 本数据无性能问题（见 A36） | 接后端后（真书可能 400+ 本） |
| D7 | 文案资源化 | 上游 3,827 条未导入；现在抽几条会造成「一半资源一半字面量」 | 文案资产导入专项（可单独一份任务书） |
| D8 | 图标体系统一 | 主壳不在本轮范围 | 主壳重构时 |
| D9 | 接后端 | 后端仍在高频更新（一天 +61,370 行） | 见 `docs/research/BACKEND-INTEGRATION-FEASIBILITY.md`（重建版；原文「三前提」已失、未恢复） |
| D10 | 多端适配（平板 / 分栏 / 折叠屏） | T4 尚未按 MD3 基准改写 | T4 |
| D11 | 用 `symbolRegister` 做自有图标字体 | 需要 TTF 工具链 | 有专属图标需求时 |
| D12 | 上机验证与截图 | User 要求点头后再上机（m04753） | 用户点头后 |

---

## 八、验收判据

### 8.1 现在就能验（静态 + 编译，不用设备）

| # | 判据 | 怎么验 |
| --- | --- | --- |
| 1 | 编译通过 | `bash scripts/build.sh` → `BUILD SUCCESSFUL`，**ERROR 数 0** |
| 2 | 新增 WARN 数 = 0 | 构建日志里搜 `WARN`，逐条列出；本次新增 WARN 必须为 0（HDS 的 `@since` WARN 是既有的，不算新增） |
| 3 | 两页元素齐全 | 逐条对照你在 `docs/notes/T10-BOOKSHELF-IA-AUDIT.md` 里的盘点表，勾选「做」的项 |
| 4 | 出口数对 | `grep -c "openExit(" entry/src/main/ets/pages/BookshelfPage.ets` ≥ 5；`MyPage.ets` ≥ 13 |
| 5 | 图标都是系统符号 | `grep -c "SymbolGlyph" entry/src/main/ets/pages/*.ets` 两页均 > 0；`grep -rn "Text('›')" entry/src/main/ets` = 0 |
| 6 | 没有字面色（除两个压暗层） | `grep -rnE "#[0-9A-Fa-f]{6}" entry/src/main/ets/pages entry/src/main/ets/components` → 只允许 `#000000B3` 与 `#00000066`（若用于封面渐变/遮罩），其余为违规 |
| 7 | mock 数据达标 | `MockBooks` ≥ 24 本；7 类边界样本都在（见 3.10）；`MOCK_GROUPS` 里不再出现 0..4 正数内置组 |
| 8 | 我的页组数与行数 | 代码里组数 = 3，行数 = 14（不含条件展开的 2 个按钮） |
| 9 | 没有自造浮层 | `MyPage.ets` 里 `bindSheet` / `bindMenu` / `AlertDialog` 命中 **0** |
| 10 | 没有改动另外三页 | `git status`（已建仓库；若无仓库则用文件修改时间）—— `HomePage.ets` / `DiscoverPage.ets` / `RssPage.ets` 的 mtime 不变 |
| 11 | 没有新增 `router/` | `ls entry/src/main/ets/router` 不存在 |
| 12 | 没有留下探针文件 | `SymbolProbe.ets` 已删；`main_pages.json` 条目数未变 |
| 13 | TypeScript 严格性 | 无 `any`、无 `as unknown as`（ArkTS 也不允许） |
| 14 | 文案来源可追 | 每条文案能指向上游 `strings.xml` 键名，或标「本项目自拟」（自拟只允许「演示数据，未接后端」这类诚实提示） |

### 8.2 必须目视（本轮未验，等用户点头后上机）

| # | 判据 | 为什么静态验不了 |
| --- | --- | --- |
| M1 | 5:7 封面比例在 3 列下好不好看 | 比例对但可能偏窄/偏长，要眼睛判断 |
| M2 | 双层圆角（组托盘 16 + 行卡 4）是否显脏 | 视觉判断 |
| M3 | 锁定封面模糊半径 20 是否合适 | 上游半径值未知，只能目视 |
| M4 | 系统符号的笔画粗细与字号是否协调 | 依赖实际 symbol 形态 |
| M5 | 下拉刷新手感与指示器样式 | 触觉/动画 |
| M6 | 半模态面板的下拉关闭是否顺畅 | 系统手势 |
| M7 | 拖拽排序时的「虚线边框」替代是否可接受 | 体验判断 |
| M8 | 搜索栏展开动画是否有跳变 | 动画中间态 |
| M9 | 深色模式下语义色对比是否足够 | 需要切深色 |
| M10 | 编辑浮条遮挡是否影响第一行卡片 | 布局实测 |

**汇报时必须写清**：M1–M10 **全部未验**，原因是 User m04753 要求点头前不上机。**不许把「编译通过」写成「验证通过」。**

---

## 九、三条真红线与已知的坑

### 9.1 三条真红线（其余都是可讨论的）

| # | 红线 | 具体含义 |
| --- | --- | --- |
| 1 | **不加装饰** | 不加阴影（除上游的封面阴影开关）、不加渐变色块、不加卡片入场动画、不加运营位 |
| 2 | **不伪造证据** | 不写「已验证」「上游是这样」而实际没查；不引 `HD-*` 假规则 ID；不显示假数据 |
| 3 | **上游只读** | `N:/HarmonyProjects/legado-with-MD3` 只读（不 push、不改）；`N:/HarmonyProjects/legado-with-md3-harmonyos` **一行不改**（准备阶段），不 `git commit`、不 `push` |

### 9.2 已知的坑（会反复撞，先看这里再动手）

| 现象 | 原因与对策 |
| --- | --- |
| 构建报权限错误（`EPERM` / junction 失败） | `hvigorw` 在 Windows 上会对 DevEco 目录建 junction，源/目标都在工作区外。**必须逐次申请 `danger-full-access`**。不要试 `HVIGOR_USER_HOME` / `npm_config_node_linker` / 声明 hvigor 依赖——已全部失败，不要重试 |
| 整份文件 diff 变全文件重写 | 本工程 CRLF / LF / mixed 并存。写文件前先看 `file` 或用 node 读原始字节；新增文件统一 LF |
| `$rawfile` 参数不能是变量 | 必须是字面量。图标要单独存成 `Resource[]` 常量数组，不要拼字符串 |
| `SymbolGlyph.fontColor` 收数组 | 见 6.1 坑 1 |
| `bindMenu` 的 `MenuElement` 无选中态 | 在文案前手拼 `✓ ` |
| `AlertDialog.show` 里的 `TextInput` 拿不到值 | 自绘 `Stack` 遮罩（见 6.2） |
| `bindSheet` 第二次弹不出来 | 关闭回调里没把 `isShow` 摆回 `false` |
| `grep -c` 宽匹配导致数字错 | 统计用 `-E` 精确锚定（本项目的路由数、字段数、设置项数全栽在这上面） |
| heredoc 超 3KB 静默截断 | 大段写入用 node `fs.writeFileSync`/`appendFileSync` 分块 |
| 沙箱拦出站连接 | `workspace-write` 下 `curl` 返回 `000`。本轮无联网需求；若确需联网，申请 `danger-full-access` |
| 模拟器被隔壁工程占用 | 本项目与阅读器工程各有一把锁（`tmp/emulator.lock`）。**本轮不许碰任何一把**（m04753） |

### 9.3 交付时怎么汇报

按工作区根 `AGENTS.md` 第三节的四件事写：

```text
1. 改了什么     —— 文件清单 + 行数变化 + 新增文件
2. 为什么改     —— 对应本任务书哪一节 / 上游哪个证据
3. 什么没改     —— 另外三页 / 主壳 / 后端 / 上游仓
4. 什么没验     —— 8.2 的 M1–M10 全部，并写明「等用户点头后上机」
```

另外必须附：

- `docs/notes/T10-BOOKSHELF-IA-AUDIT.md` 的**最终版**（条目总数、做/空壳/挂号各多少）
- 编译日志的 `BUILD SUCCESSFUL` 行 + WARN 清单（新增 0 的证据）
- 8.1 十四条判据的逐条结果（哪条过、哪条没过、为什么）

**不许写「基本完成」「大致对齐」这类模糊表述。** 没过就是没过，挂账就是挂账。

---

## 十、动手顺序（建议）

| 步 | 做什么 | 产出 |
| --- | --- | --- |
| 1 | 盘书架 IA（2.3 的七列表） | `docs/notes/T10-BOOKSHELF-IA-AUDIT.md` |
| 2 | 验证 symbol 名（6.1 的 Probe 流程） | 一份「哪些名可用」的清单，删掉探针 |
| 3 | 扩 mock（3.10） | `MockBooks` 24 本 + 新字段；`MockSettings` 重建 14 行 |
| 4 | 做「我的」页（第四节） | 一页完整，因为它结构最简单、能最快把「行 / 组 / 图标 / 开关」的视觉基线定下来 |
| 5 | 做书架骨架（顶栏 / 分组条 / 网格 / 列表） | 能看到书 |
| 6 | 做卡片（3.6） | 视觉主体 |
| 7 | 做搜索 / 编辑 / 浮条（3.3、3.7） | 一级交互 |
| 8 | 做 12 个浮层（3.8、3.9 空壳清单） | 可感知的东西齐 |
| 9 | 补出口与无障碍（3.9、5.2） | 收尾 |
| 10 | 跑 8.1 十四条判据 + 写汇报 | 交付 |

**为什么第 4 步先做「我的」页**：它的结构是「组 + 行 + 图标」，是这两页里最小、最完整的视觉单元。把它做到位，书架的卡片与浮条就有了「行高、图标、圆角、间距」的基准；反过来先做书架，会在 40 多个元素里同时调这些值。

---

## 附：本任务书引用的文件与文档

| 文件 | 用途 |
| --- | --- |
| `docs/tasks/T3-BOOKSHELF.md`（79,258 字节） | 书架页全量实事来源：三形态、顶栏、11 项溢出、12 浮层、布局面板、卡片规格、文案表 |
| `docs/tasks/T8-SETTINGS.md`（93,067 字节） | 设置行组件（5 类）、`bindMenu`/`AlertDialog` 的实测坑、C 方案状态共享 |
| `docs/tasks/T7-HOME.md`（82,845 字节） | 「不实现折叠顶栏」的既有决策与理由 |
| `docs/research/IA-MD3.md`（34,698 字节） | 73 个路由总表（出口 route 名以此为准） |
| `docs/research/OFFICIAL-APPS-INVENTORY.md`（24,757 字节） | 43 个官方应用仓库与 9 个克隆实测；HDS 在官方应用里的真实使用情况 |
| `docs/research/OFFICIAL-NOTES-STUDY.md`（37,759 字节） | 官方备忘录 5,412KB 源码的逐文件阅读结论（含 10 条不宜照抄） |
| `docs/research/HDS-CAPABILITY.md`（27,773 字节） | HDS 能力实测（`hdsMaterial`、`HdsTabs`、悬浮胶囊 2×2 对照） |
| `docs/reference/huawei-read/INDEX.md`（1,211 字节） | 华为阅读截图接收目录（**至今零张**，所以本任务书里没有华为阅读的证据） |
| User 提供的「「我的」页 · 信息架构」 | `N:/HarmonyProjects/tmp/profile-uicheck/information-architecture.md`（452 行 / 32,082 字节） |

**关于华为阅读**：该目录至今没有收到任何截图，所以本任务书**没有**任何「华为阅读是这样」的说法。若你手上拿到了截图，先按 `INDEX.md` 的规则归档，再单独出一份对齐说明——**不要直接改这两页**。
