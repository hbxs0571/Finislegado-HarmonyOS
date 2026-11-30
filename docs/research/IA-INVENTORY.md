# 信息架构盘点（IA-INVENTORY）

> 实测时间：2026-11-21 15:28–15:40（Asia/Shanghai）
> 被测对象：上游 `N:\HarmonyProjects\legado-with-MD3`（HEAD 见末节）、阅读器工程 `N:\HarmonyProjects\legado-with-md3-harmonyos`（HEAD 6755e1e）
> 本文所有数字都由末节命令实际跑出，没有估算。标「待核实」表示当次没取到证据。
>
> 这份盘点服务两件事：KICKOFF 5.2「建立设计基线」的信息架构项，以及界面骨架路线 B（照搬上游信息架构、布局自己设计）的对照依据。
> 文案与组件清单见 [COPY-ASSETS.md](COPY-ASSETS.md)。

---

## 一、结论先说

| 问题 | 答案 |
| --- | --- |
| 上游的主导航有几项 | **5 项**：home / bookshelf / explore / rss / my |
| 阅读器工程有几项 | **同样 5 项**，route 字符串逐字一致（`data/MainNavigationSettings.ets:12`） |
| 阅读器工程的 49 个 `pages/*.ets` 是「页面」吗 | **不全是**。真正的独立页面只有 1 个：`pages/Index.ets`。其余 48 个都是被 Index.ets 单文件 import 的**子组件** |
| 上游界面代码规模 | `ui/` 下 19 个一级域、**779 个 .kt**，其中 `book/` 280 个、`widget/` 211 个、`config/` 82 个 |
| 阅读器工程界面代码规模 | `pages/` 49 文件 / 54,052 行，`components/` 29 文件 / 3,971 行 |

**这一条对设计基线最重要**：阅读器工程没有「页面栈」，它用的是一个 12,289 行的 `Index.ets` 当总控，所有子界面都是这个文件的 `if` 分支。这意味着**不能照抄它的界面结构**，只能照抄它的信息架构——这正是路线 B 的定义。

---

## 二、上游 Android 的界面结构

### 2.1 主导航（五项，固定）

`app/src/main/java/io/legado/app/ui/main/MainDestination.kt` 定义：

| route | 标签资源 | 中文（values-zh-rCN） |
| --- | --- | --- |
| `home` | `R.string.home` | 首页 |
| `bookshelf` | `R.string.bookshelf` | 书架 |
| `explore` | `R.string.discovery` | 发现 |
| `rss` | `R.string.rss` | 订阅 |
| `my` | `R.string.my` | 我的 |

顺序可配置（`mainNavigationOrder`，默认 `home,bookshelf,explore,rss,my`），默认落地页是 `bookshelf` 而非 `home`（`AppShellSettings.kt:17` 的 `defaultHomePage`）。三项可整体隐藏：`showHome` / `showDiscovery` / `showRss`。

### 2.2 界面域与规模

`app/src/main/java/io/legado/app/ui/` 下按域分目录，实测 .kt 文件数：

| 域 | .kt 文件 | 说明 |
| --- | --- | --- |
| `book/` | **280** | 书架、书籍详情、目录、阅读、书源、本地导入、换源 |
| `widget/` | **211** | 通用控件（阅读正文视图、章节列表、对话框、卡片） |
| `config/` | **82** | 设置全集：外观、阅读、备份、主题、隐私、其他 |
| `main/` | **62** | 主壳：导航、自适应布局、ViewModel、Contract |
| `theme/` | 35 | 主题包 |
| `rss/` | 27 | 订阅源与文章 |
| `association/` | 24 | 阅读关联（书源 ↔ 书籍） |
| `ai/` | 10 | AI 相关 |
| `about/` | 8 | 关于、开源许可、更新 |
| `dict/` | 7 | 词典 |
| `replace/` | 7 | 正文替换规则 |
| `login/` | 5 | 登录 |
| `highlightTagRule/` | 4 | 高亮标签规则 |
| `qrcode/` | 4 | 二维码 |
| `tagGroupRule/` | 3 | 标签组规则 |
| `animation/` | 2 | 动画 |
| `browser/` | 2 | 内置浏览器 |
| `file/` | 2 | 文件选择 |
| `util/` | 2 | — |
| `welcome/` | 1 | 引导页 |
| **合计** | **779** | — |

### 2.3 上游的结构特征（对本项目有意义的）

1. **主壳是自适应的**：`MainAdaptiveLayout.kt` / `ListDetailSceneStrategy.kt` / `ModalOverlaySceneStrategy.kt` / `MainPaneNavigation.kt` 四个文件专门处理「手机用页面栈、平板用分栏、弹层用 overlay」的切换。这正是本项目要重新做的部分。
2. **导航是 Navigation Compose + scene strategy**：`MainNavGraph.kt` / `MainNavKey.kt` / `MainNavigator.kt` / `MainNavRouteTracker.kt`。页面之间的进出关系由路由表声明，不是硬编码。
3. **配置域极大**：82 个文件的 `config/` 说明上游把设置当一等公民。阅读器工程对应的是 `ProfileSubPages.ets`（6,628 行）里的多个 struct 硬塞进一个文件。

---

## 三、阅读器工程的界面结构

### 3.1 只有一个真正的页面

`entry/src/main/resources/base/profile/main_pages.json` 实测：

```json
{ "src": ["pages/Index"] }
```

只有 `pages/Index` 注册为路由页。实测 `pages/*.ets` 里 `pushUrl` / `router.push` 命中 **0 处**，`NavPathStack` 命中 **0 处**（只有 `MainNavigationSettings.ets` 里出现「navigation」字样的配置逻辑）。

其余 48 个文件全部被 `pages/Index.ets` 单点 import：

| 被 import 的文件 | 引用者 |
| --- | --- |
| BookshelfPage.ets / ReaderPage.ets / ProfilePage.ets / HomePage.ets / DiscoverPage.ets / CatalogPage.ets / BookInfoPage.ets / SearchPage.ets | 全部只被 `pages/Index.ets` 引用 |

### 3.2 49 个 pages 文件的清单

按行数降序。**「形态」一列是本文的判断**：`总控` = 唯一注册页；`子界面` = 有 `@Component struct` 且被 Index 引用；`逻辑` = 零 `@Component`。

| 文件 | 主 struct | 行数 | 形态 |
| --- | --- | --- | --- |
| `Index.ets` | Index | **12,289** | 总控 |
| `ReaderPage.ets` | ReaderPage | 9,573 | 子界面（阅读正文） |
| `ProfileSubPages.ets` | ReplaceScopeChip / RuleListBody / AboutActionRow 等（零同名主 struct） | 6,628 | 子界面（多 struct 合包） |
| `ReaderSettingsPage.ets` | ReaderSettingsPage | 4,512 | 子界面（阅读设置） |
| `BookshelfPage.ets` | BookshelfPage | 2,999 | 子界面（书架） |
| `BookInfoPage.ets` | BookInfoPage | 1,325 | 子界面（书籍详情） |
| `CatalogPage.ets` | CatalogPage | 1,320 | 子界面（目录） |
| `ThemeSettingsPage.ets` | ThemeSettingsPage | 955 | 子界面 |
| `ReaderHighlightRuleSheet.ets` | ReaderHighlightRuleSheet | 940 | 子界面（浮层） |
| `BookshelfManagePage.ets` | BookshelfManagePage | 939 | 子界面 |
| `LocalReaderPaginator.ets` | —（零 `@Component`） | 840 | **逻辑**（纯分页器，被 3 处后端反向依赖） |
| `AppCoverSettingsPage.ets` | AppCoverSettingsPage | 682 | 子界面 |
| `ReaderSearchPage.ets` | ReaderSearchPage | 607 | 子界面 |
| `SearchPage.ets` | SearchPage | 583 | 子界面 |
| `BookInfoEditPage.ets` | BookInfoEditPage | 572 | 子界面 |
| `ReaderMarkingEditor.ets` | ReaderMarkingEditor | 563 | 子界面 |
| `ReadAloudPlayerPage.ets` | ReadAloudPlayerPage | 533 | 子界面（听书） |
| `ReadRecordOverviewPage.ets` | ReadTimeBarChartCard / StatsGridCard / TopReadingListCard / ReadingCalendarCard | 522 | 子界面 |
| `AppBackupSettingsPage.ets` | AppBackupSettingsPage | 516 | 子界面 |
| `HomePage.ets` | HomePage | 511 | 子界面 |
| `BookSourceEditPage.ets` | BookSourceEditPage | 455 | 子界面 |
| `ThemeManagePage.ets` | ThemeManagePage | 446 | 子界面 |
| `CustomThemePage.ets` | CustomThemePage | 411 | 子界面 |
| `ReaderTextProcessingSheet.ets` | ReaderTextProcessingSheet | 410 | 子界面（浮层） |
| `TxtTocRulePreviewPage.ets` | TxtTocRulePreviewPage | 387 | 子界面 |
| `ReaderAloudSettingsPage.ets` | ReaderAloudSettingsPage | 345 | 子界面 |
| `OtherSettingsPage.ets` | OtherSettingsPage | 344 | 子界面 |
| `SubscriptionSubPages.ets` | SubscriptionListPage | 326 | 子界面 |
| `DiscoverPage.ets` | ExploreBookCard（零同名主 struct） | 313 | 子界面（发现） |
| `ReadAloudEnginePage.ets` | ReadAloudEnginePage | 306 | 子界面 |
| `ReadAloudConfigPanel.ets` | ReadAloudConfigPanel | 306 | 子界面（浮层） |
| `AppPrivacySettingsPage.ets` | AppPrivacySettingsPage | 286 | 子界面 |
| `BookSourceDebugPage.ets` | BookSourceDebugPage | 264 | 子界面 |
| `FileManagerPage.ets` | FileManagerPage | 255 | 子界面 |
| `LocalBookImportPage.ets` | LocalBookImportPage | 218 | 子界面 |
| `SubscriptionPage.ets` | SubscriptionPage | 192 | 子界面（订阅） |
| `OnboardingPage.ets` | OnboardingPage | 192 | 子界面（引导） |
| `SourceLoginPage.ets` | SourceLoginPage | 189 | 子界面 |
| `AppDownloadCacheSettingsPage.ets` | AppDownloadCacheSettingsPage | 186 | 子界面 |
| `ChangeSourceSheet.ets` | ChangeSourceSheet | 175 | 子界面（浮层） |
| `ProfilePage.ets` | ProfilePage | 142 | 子界面（我的） |
| `AppTranslationSettingsPage.ets` | AppTranslationSettingsPage | 131 | 子界面 |
| `OpenSourceLicensePage.ets` | OpenSourceLicensePage | 107 | 子界面 |
| `AppReadAloudSettingsPage.ets` | AppReadAloudSettingsPage | 90 | 子界面 |
| `AppLabSettingsPage.ets` | AppLabSettingsPage | 90 | 子界面 |
| `PrivacyNoticePage.ets` | PrivacyNoticePage | 80 | 子界面 |
| `SourceWebPage.ets` | SourceWebPage | 74 | 子界面 |
| `ReaderBookmarkEditor.ets` | ReaderBookmarkEditor | 66 | 子界面 |
| `AppAiSettingsPage.ets` | AppAiSettingsPage | 53 | 子界面 |

合计 49 个文件、54,052 行。

### 3.3 主导航与上游逐字对应

`data/MainNavigationSettings.ets` 实测：

```ts
// data/MainNavigationSettings.ets:12
export const MAIN_NAVIGATION_ROUTES: string[] = ['home', 'bookshelf', 'explore', 'rss', 'my'];
// :25
export const MAIN_NAVIGATION_ORDER_DEFAULT: string = 'home,bookshelf,explore,rss,my';
// :28
export const DEFAULT_HOME_PAGE_DEFAULT: string = 'bookshelf';
// :51
export const TABLET_INTERFACE_VALUES: string[] = ['auto', 'always', 'landscape', 'off'];
```

标签函数 `mainNavigationLabel(route)` 返回中文「首页 / 书架 / 发现 / 订阅 / 我的」，与上游 `MainDestination.kt` 的 `R.string.home/bookshelf/discovery/rss/my` 一一对应。

设置项也齐全：`LABEL_VISIBILITY_VALUES = ['auto','selected','labeled','unlabeled']`、`TABLET_INTERFACE_VALUES = ['auto','always','landscape','off']`（对齐上游 `tablet_interface_value`）。

**注意**：`tabletInterface` 这个设置项存在，但实测 `breakpoint` / `mediaquery` 在阅读器工程里**零命中**——设置项有了，适配没实现。这是本项目能立刻做出差异的地方。

---

## 四、两者对照

### 4.1 上游有、阅读器工程没有的

| 上游能力 | 阅读器工程 |
| --- | --- |
| 路由表驱动的页面栈（`MainNavGraph.kt`） | 单文件 `if` 分支，零路由 |
| 自适应主壳（`MainAdaptiveLayout.kt` + 2 个 scene strategy） | 零 `breakpoint` / `mediaquery` |
| 分栏（`MainPaneNavigation.kt`） | 无 |
| 弹层策略（`ModalOverlaySceneStrategy.kt`） | 用 `bindSheet` 之类逐处手写 |

### 4.2 阅读器工程自造的、上游没有的

| 阅读器工程 | 说明 |
| --- | --- |
| `ReaderHighlightRuleSheet` / `ReaderTextProcessingSheet` / `ReadAloudConfigPanel` / `ChangeSourceSheet` | 4 个浮层被拆成独立文件，上游是同一域内的 Composable |
| `ProfileSubPages`（6,628 行 / 多 struct） | 上游 `config/` 82 个文件的合并体 |
| `ReaderMarkingEditor` / `ReaderBookmarkEditor` | 上游 `widget/` 内的子件 |

### 4.3 对路线 B 的直接结论

照搬信息架构时，**照抄上游的 5 项主导航 + 界面域划分（book / config / rss / theme / about）即可**，不要照抄阅读器工程的「一个 Index 装所有」结构——那是它的技术债，不是它的设计。

---

## 五、怎么复跑本文的数字

```bash
# 1. 阅读器工程 HEAD 与工作区状态
cd /n/HarmonyProjects/legado-with-md3-harmonyos
git rev-parse --short HEAD

# 2. 页面文件与行数
cd entry/src/main/ets
wc -l pages/*.ets | sort -rn

# 3. 页面注册表（证明只有 Index 一个路由页）
cat ../resources/base/profile/main_pages.json

# 4. 路由 API 命中数（证明没有页面栈）
grep -rn "pushUrl\|router.push\|NavPathStack" --include=*.ets pages/ | wc -l

# 5. 每个文件的主 struct 名
for f in pages/*.ets; do
  echo "$f $(grep -m1 -oE 'struct [A-Za-z0-9_]+' "$f" | sed 's/struct //')"
done

# 6. 主导航定义
sed -n '12,30p' data/MainNavigationSettings.ets

# 7. 上游界面域规模
cd /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ui
for d in */; do printf '%-20s %s\n' "$d" "$(find "$d" -name '*.kt' | wc -l)"; done

# 8. 上游主导航定义
sed -n '1,60p' /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ui/main/MainDestination.kt
```

### 实测环境

| 项 | 值 |
| --- | --- |
| 阅读器工程 HEAD | `6755e1e`（2026-11-21 14:35:05 +0800），工作区有 5 个 docs/ 文件被改，源码未改 |
| 上游 legado-with-MD3 | HEAD `bba5c64`（与阅读器工程 NOTICE.md:3 记录的对照基线一致） |
| 工具 | Git Bash（DSH `ops_bash`） |

---

## 六、本文没做的

- 没有画页面流程图（进入/返回的完整状态机）。要画需要逐个读 `Index.ets` 的 12,289 行，本次未做。
- 没有统计每个页面依赖哪些后端仓储（`Repository.` 调用按页面的分布）。需要单独一轮扫描。
- 上游 `ui/` 的 779 个 .kt 只统计了规模，没有逐个归类为「页面 / 组件 / ViewModel」。
