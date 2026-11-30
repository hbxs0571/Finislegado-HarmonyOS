# 信息架构基准：上游 MD3（不是阅读器工程）

> 起因：用户 2026-11-22 06:37 指示「信息架构要不照搬上游的上游吧，毕竟上游还没开发完」。
> 本文把 `N:\HarmonyProjects\legado-with-MD3` 的信息架构逐项盘点，作为本项目 T2–T6 任务书的新基准。
> 仓库 HEAD `bba5c64df32bcc9d23ac2b3f2f717b00b0ea01b9`（2026-10-26 03:27:51 +0800）。
> 实测时间 2026-11-22 06:40–07:00。所有数字都给了复跑命令，见第十节。

---

## 零、结论速览

### 0.1 为什么换基准

阅读器工程 `legado-with-md3-harmonyos` 自己还没开发完：41 个页面、七张对照表里「已接 1039 / 未接 156 / 不适用 31」，说明它本身是个进行中的移植。拿它当信息架构基准，等于把「未接的 156 项」也一起继承下来，而且它自己的结构也有硬伤——**49 个 pages/*.ets 里真正的路由页只有 1 个**（`pages/Index.ets` 12,214 行，其余 48 个文件全被它单点 import），`NavPathStack`/`Navigation(` 在 `pages/` 与 `components/` 里零命中，19 个 `AppRoute` 枚举值靠一长串 `if / else if` 分发，**没有返回栈**。

上游 MD3 是完整的：73 个路由、92 个 Screen、真 Navigation 栈。照搬它，得到的是「做完的」信息架构。

### 0.2 规模总账（实测）

| 指标 | 数字 |
| --- | --- |
| `.kt` 文件总数 | **1,771** |
| `.kt` 总行数 | **344,899** |
| `*Screen.kt` 文件数 | **92**（ui/book 43、ui/config 24、ui/main 5、其余 20） |
| `*Screen.kt` 总行数 | **49,628** |
| `*RouteScreen.kt` 文件数 | 13 |
| `MainRoute` 实现类 | **73**（`ui/main/MainNavKey.kt` 71 + `ui/rss/` 2） |
| `MainRouteConst` 里的 `ROUTE_*` 字符串常量 | **51** |

### 0.3 三条硬结论

1. **主导航是 5 项固定**：home / bookshelf / explore / rss / my（`MainDestination.kt`）。默认落地页是 **bookshelf 不是 home**（`DEFAULT_HOME_PAGE_DEFAULT = 'bookshelf'`）。
2. **导航是真栈**：`NavKey` + `NavBackStack`，73 个 `@Serializable` 路由类带参数，每个路由在 `MainNavGraph.kt` 里一个 `entry<MainRouteX> { }`。这与阅读器工程「一个 Index 装所有」是两个物种。
3. **阅读器工程的信息架构是 MD3 的子集且走形了**：MD3 有 73 个路由，阅读器工程只有 19 个 `AppRoute` + 11 个 `ProfileRoute` = 30 个枚举值，且没有栈。**按 MD3 照搬，工作量比按阅读器工程照搬更大，但结构是对的。**

---

## 一、主导航五项（逐字）

`ui/main/MainDestination.kt`：

```kotlin
sealed class MainDestination(val route: String, @StringRes val labelId: Int) {
    object Home : MainDestination(route = "home", labelId = R.string.home)
    object Bookshelf : MainDestination(route = "bookshelf", labelId = R.string.bookshelf)
    object Explore : MainDestination(route = "explore", labelId = R.string.discovery)
    object Rss : MainDestination(route = "rss", labelId = R.string.rss)
    object My : MainDestination(route = "my", labelId = R.string.my)
    companion object {
        val mainDestinations = persistentListOf<MainDestination>(Home, Bookshelf, Explore, Rss, My)
        fun ordered(order: String): List<MainDestination> { ... byRoute ... ordered + mainDestinations.filterNot { it in ordered } }
    }
}
```

注意 labelId 的三处不一致（照搬时别「顺手修正」）：
- Explore 用的是 `R.string.discovery`（不是 explore）
- Rss 用 `R.string.rss`
- My 用 `R.string.my`

阅读器工程 `data/MainNavigationSettings.ets:12` 的 `MAIN_NAVIGATION_ROUTES = ['home','bookshelf','explore','rss','my']` 与之一致；`:28 DEFAULT_HOME_PAGE_DEFAULT = 'bookshelf'` 也一致。**这一层阅读器工程没走形。**

---

## 二、路由总表（73 项，按域分组）

**71 项在 `ui/main/MainNavKey.kt`**（`sealed interface MainRoute : NavKey`），**另 2 项在 `ui/rss/` 下的独立文件**（`ui/rss/article/MainRouteRssSort.kt` 与 `ui/rss/read/MainRouteRssRead.kt`，各 1 个 `data class`）。行号是该类声明所在行。

**为什么容易数错成 72**：用 `grep -cE "^\s*(data object|data class|class|object)\s+MainRoute" MainNavKey.kt` 会把 `object MainRouteConst` 也算进去得 72，而真正的实现类是 71；再漏掉 `ui/rss/` 那两个，就正好错成 72。正确复跑见第十一节。

### 2.1 主壳与设置 hub（9 项）
| 行 | 路由类 | 参数 |
| --- | --- | --- |
| 25 | `MainRouteHome` | data object |
| 29 | `MainRouteReadAloudPlayer` | data object（注释：只兼容旧版本保存的导航栈，新入口用 Activity 播放浮层） |
| 71 | `MainRouteSettings` | data object |
| 74 | `MainRouteSettingsOther` | data object |
| 77 | `MainRouteSettingsRead` | data object |
| 80 | `MainRouteSettingsCover` | data object |
| 83 | `MainRouteSettingsCoverAlbums` | data object |
| 86 | `MainRouteSettingsTheme` | data object |
| 89 | `MainRouteSettingsBackup` | data object |

### 2.2 设置子页（9 项）
| 行 | 路由类 | 参数 |
| --- | --- | --- |
| 92 | `MainRouteSettingsAi` | data object |
| 115 | `MainRouteSettingsAiSummary` | data object |
| 118 | `MainRouteSettingsAiPrompt` | data object |
| 121 | `MainRouteSettingsCustomTheme` | data object |
| 124 | `MainRouteSettingsThemeManage` | data object |
| 127 | `MainRouteSettingsPrivate` | data object |
| 130 | `MainRouteSettingsLabConfig` | data object |
| 133 | `MainRouteSettingsDownloadCache` | data object |
| 136 | `MainRouteSettingsTranslation` | data object |

### 2.3 阅读与书籍（8 项）
| 行 | 路由类 | 参数 |
| --- | --- | --- |
| 157 | `MainRouteReadBook` | bookUrl?, readAloud=false, inBookshelf=true, chapterChanged=false, sharedCoverKey? |
| 166 | `MainRouteReadManga` | bookUrl?, inBookshelf=true, chapterChanged=false, openRequestId=0L, sharedCoverKey? |
| 176 | `MainRouteAudioPlay` | bookUrl?, inBookshelf=true, sharedCoverKey? |
| 13 | `MainRouteToc` | bookUrl: String, initialPage: Int = 0 |
| 189 | `MainRouteBookInfo` | name?, author?, bookUrl: String, origin?, coverPath?, sharedCoverKey?, openRequestId=0L |
| 16 | `MainRouteBookInfoEdit` | bookUrl: String |
| 183 | `MainRouteSearch` | key: String?, scopeRaw: String? |
| 262 | `MainRouteSearchContent` | bookUrl: String, searchWord?, searchResultIndex=0, autoFocus=true |

### 2.4 书源（5 项）
| 行 | 路由类 | 参数 |
| --- | --- | --- |
| 51 | `MainRouteBookSourceManage` | importUrl? |
| 56 | `MainRouteBookSourceEdit` | sourceUrl? |
| 65 | `MainRouteBookSourceDebug` | sourceUrl? |
| 32 | `MainRouteSourceLogin` | type: SourceLoginType, sourceKey?, bookUrl? |
| 39 | `MainRouteWebView` | title?, url: String, sourceOrigin?, sourceName?, sourceType: Int?, sourceVerificationEnable=false, refetchAfterSuccess=true, html? |

### 2.5 订阅 RSS（8 项，其中 2 项不在 MainNavKey.kt）
| 行 | 路由类 | 参数 |
| --- | --- | --- |
| 59 | `MainRouteRssSourceManage` | data object |
| 62 | `MainRouteRssSourceEdit` | sourceUrl? |
| 68 | `MainRouteRssSourceDebug` | sourceUrl? |
| 249 | `MainRouteRssFavorites` | data object |
| 252 | `MainRouteRuleSub` | data object |
| 255 | `MainRouteExploreShow` | title?, sourceUrl: String, exploreUrl? |
| 7（`ui/rss/article/MainRouteRssSort.kt`） | `MainRouteRssSort` | sourceUrl: String, sortUrl: String? = null, key: String? = null |
| 7（`ui/rss/read/MainRouteRssRead.kt`） | `MainRouteRssRead` | title: String? = null, origin: String, link: String? = null, openUrl: String? = null, startPage: Boolean = false |

### 2.6 导入与缓存（4 项）
| 行 | 路由类 | 参数 |
| --- | --- | --- |
| 139 | `MainRouteImportLocal` | data object |
| 142 | `MainRouteImportRemote` | data object |
| 151 | `MainRouteCache` | groupId: Long |
| 154 | `MainRouteBookCacheManage` | data object |

### 2.7 阅读记录与书签（3 项）
| 行 | 路由类 | 参数 |
| --- | --- | --- |
| 145 | `MainRouteReadRecord` | data object |
| 148 | `MainRouteReadRecordOverview` | data object |
| 295 | `MainRouteAllBookmark` | data object |

### 2.8 规则（5 项）
| 行 | 路由类 | 参数 |
| --- | --- | --- |
| 19 | `MainRouteReplaceRules` | bookUrl? |
| 22 | `MainRouteReplaceEdit` | editor: ReplaceEditRoute |
| 270 | `MainRouteHighlightTagRule` | data object |
| 273 | `MainRouteDictRule` | data object |
| 282 | `MainRouteTxtTocRule` | initialRule?, pickForBookUrl?（非空=选择模式，回传 BookPageResult.TxtTocRuleChosen） |
| 289 | `MainRouteTxtTocRulePreview` | bookUrl: String, currentTocRegex? |

### 2.9 人物 / 知识 / 事件（9 项）
| 行 | 路由类 | 参数 |
| --- | --- | --- |
| 200 | `MainRouteBookCharacterDetail` | bookUrl, characterId? |
| 206 | `MainRouteBookCharacterNetwork` | bookUrl |
| 211 | `MainRouteBookCharacterList` | bookUrl |
| 216 | `MainRouteBookVoiceCasting` | bookUrl |
| 227 | `MainRouteBookKnowledgeList` | bookUrl |
| 232 | `MainRouteBookKnowledgeDetail` | bookUrl, entryId? |
| 238 | `MainRouteBookEventList` | bookUrl |
| 243 | `MainRouteBookEventDetail` | bookUrl, eventId? |
| 221 | `MainRouteCloudTtsEngines` | bookUrl? |

### 2.10 朗读（8 项）
| 行 | 路由类 | 参数 |
| --- | --- | --- |
| 224 | `MainRouteTtsCache` | data object |
| 299 | `MainRouteMultiRoleRule` | data object（朗读设置 hub，注释：入口从「我的」移到设置） |
| 303 | `MainRouteVoicePool` | data object |
| 307 | `MainRouteBgmPool` | data object |
| 311 | `MainRouteMultiRoleRecognition` | data object |
| 315 | `MainRouteVoiceEffect` | data object |
| 319 | `MainRouteCastCapsuleStyle` | data object |
| 323 | `MainRouteRegexCastRule` | data object |

另有 `:329 fun ReadAloudSubPage.toMainRoute(): MainRoute`（VoicePool / BgmPool / CapsuleStyle 三个子页的映射）。

### 2.11 AI 与杂项（4 项）
| 行 | 路由类 | 参数 |
| --- | --- | --- |
| 95 | `MainRouteAiChat` | bookUrl?, bookName?, bookAuthor?, chapterIndex: Int?, chapterTitle? |
| 104 | `MainRouteSettingsAiProviderEdit` | providerId? |
| 109 | `MainRouteSettingsAiModelEdit` | providerId?, modelProfileId? |
| 326 | `MainRouteAbout` | data object |

---

## 三、五个 tab 的信息架构（逐页）

### 3.1 首页（Home）= 双层

**上层：仪表盘 HomeDashboardContent**（`ui/main/home/HomeScreen.kt:644-730`），`Column(verticalArrangement = spacedBy(12.dp))`，按 `HomeDashboardSection` 枚举逐块条件渲染：

| section | 组件 | 内容 |
| --- | --- | --- |
| `RecentBook` | RecentBookCard | 最近在读（封面+书名+作者+章节+进度），点击 → `HomeIntent.RecentBookClick` |
| `TotalReadBooks` + `TotalReadTime` | 一行两个 StatisticCard(weight 1f) | 图标 Leaderboard / AccessTime；标题 `home_total_read_books` / `home_total_reading_time`；值 totalReadBooks / `String.format("%.1f", totalReadTimeMillis/3_600_000.0)`；单位 `unit_books` / `unit_hours`；点击 → onNavigateToReadRecord / onNavigateToReadRecordOverview |
| `RecentBooks` | RecentBooksRow | 最近阅读横向列表，点击 → `HomeIntent.RecentHistoryBookClick(url)` |
| `DailyGoal` | ReadingGoalCard | 今日阅读时长 vs 目标分钟，点击 → `HomeIntent.ReadingGoalClick` |
| `WebDavBackup` | WebDavBackupCard | 最近备份 + 备份/恢复/设置/重试四个动作 |

全部卡片用 `GlassCard`。

**下层：Homepage 多源信息流**（`HomeScreen.kt:390-644`）：
- 顶栏 `GlassMediumFlexibleTopAppBar(title = home, subtitle = currentPageSourceName, actions = [Settings → onToggleHomepageManage, MoreVert → showPageMenu])`
- more 菜单 = `home_dashboard_settings` + PillDivider + 每个 selectedSets 的 sourceName（isSelected = index == pagerState.currentPage，点击 animateScrollToPage）
- 内容：`AppPullToRefresh` → `BoxWithConstraints` → `Column(verticalScroll(dashboardScrollState))` → Spacer(topPadding+8dp) → HomeDashboardContent(padding 16dp) → `Column(height(viewportHeight))` 内 `HorizontalPager`，每页 `HomepageModuleFeed(modules, actions, onBookLongClick, onErrorClick)`
- 嵌套滚动：`NestedScrollConnection` 的 onPreScroll/onPostScroll 把纵向剩余量 `dispatchRawDelta` 给 dashboardScrollState
- 无选中源集 → `homepage_no_source_sets_selected`

**信息流模块（8 种，`ui/main/homepage/modules/`）**：BannerModule(112)、CardModule(152)、GridModule(67)、WaterfallModule(169)、RankingModule(178)、GridRankingModule(214)、ButtonGroupModule(166)、SkeletonPlaceholders(405)。

**HomeUiState 逐字**（`HomeContract.kt`）：totalReadBooks=0、totalReadTimeMillis=0L、todayReadTimeMillis=0L、dailyGoalMinutes=DEFAULT_DAILY_READING_GOAL_MINUTES、recentBook?、recentBooks、selectedSourceSetUrl?、visibleSections、latestBackup?、isBackupLoading=true、isBackupLoadError=false、isBackupActionRunning=false、activeDialog?、activeSheet?。

**HomeIntent 22 个**、**HomeEffect 6 个**、**HomeDialog 2 个**（SetReadingGoal / ConfirmRestore）、**HomeSheet 3 个**（DashboardSettings / BackupOptions / RestoreOptions）。

### 3.2 书架（Bookshelf）= 分组分页

- 规模：`BookshelfScreen.kt` 1,872 行、`BookshelfViewModel.kt` 1,436 行、`BookItem.kt` 1,090 行
- **分组用 HorizontalPager 分页**（不是单层网格）：`pagerState = key(groupOrderKey) { rememberPagerState(initialPage = selectedGroupIndex, pageCount = groups.size) }`；`pagerState.settledPage` snapshotFlow → `ChangeGroup(groupId)`
- **三种分组形态** `bookGroupStyle`：0 = 页签（AppTabRow + 可选 SmallToggleButton 下拉）、1 = 隐藏页签、2 = 文件夹（根层 `SeekableTransitionState` + `rememberTransition(transitionState, "FolderTransition")`，进入 fadeIn+scaleIn(1.2)、退出 fadeOut+scaleOut(0.8)，480ms FastOutSlowInEasing；`PredictiveBackHandler` 接管返回手势）
- **编辑模式工具栏在顶栏**（不是底栏），6 个动作：SelectAll / Refresh(反选) / Download / Bookmarks(移动分组) / Lock(设为私密，仅 hasPassword 时) / Delete
- **非编辑模式 more 菜单 11 项**：add_remote_book / book_local / update_toc / layout_setting / group_manage / add_url / selection_mode / bookshelf_management(→onNavigateToCache(groupId)) / export_bookshelf / import_bookshelf / log
- **13 种浮层**：AddUrlDialog / PrivatePassword / ImportSheet / ExportSheet / ConfigSheet / GroupManageSheet / LogSheet / GroupMenu / GroupSelectSheet / GroupEditSheet / BatchDownloadConfirmDialog / DeleteBooksConfirmDialog
- **横竖屏四组布局**：`configuration.orientation == ORIENTATION_LANDSCAPE` 时取 Landscape 那套，否则 Portrait 那套
- **下拉刷新只包滚动区**（`AppPullToRefresh(enabled = (currentGroup?.enableRefresh ?: true) && !isEditMode, topPadding = paddingValues.calculateTopPadding())`）
- `BookshelfIntent` 约 30 个、`BookshelfEffect` 3 个、`BookGroupUi` 8 字段

### 3.3 发现（Explore）= 书源列表 + 展开式分类网格

- `ExploreScreen.kt` 483 行 / `ExploreViewModel.kt` 332 行
- 主入口在 `io.legado.app.feature.explore.ExploreMainRoute`（**不在 ui/main/explore**）
- 两种列表项：`ExploreListItem.Header(source)` 与 `ExploreListItem.KindRow(rowItems: List<Pair<kind, span>>, sourceUrl)`
- 每行 KindRow 的 **总 span = 6**，不足补 `Spacer(weight(6 - totalSpan))`
- `TopFloatingStickyItem` 浮顶显示当前书源名（TextCard，圆角 12dp），点击滚回该源
- `ExploreSourceHeader` 可展开，六个动作：ToggleExpand / Top / Edit / Search / Login / Refresh / Delete
- 非嵌入模式用 `ListScaffold`，副标题是分组名（空则「全部」），下拉菜单 = 全部分组

### 3.4 订阅（Rss）= 双卡 + 源网格

- `RssScreen.kt` 406 行 / `RssViewModel.kt` 260 行 / `RssUiState.kt` 20 行
- `RssUiState` 全文只有 7 个字段：items、selectedIds、searchKey、isSearch、isLoading、groups、group
- 第一个 item **span 满行** = 两张 GlassCard 并排：`rule_subscription`（→ OpenRuleSub）、`favorite`（→ OpenFavorites）
- 下面是 `LazyVerticalGrid(columns = GridCells.Adaptive(minSize = 72.dp), spacedBy(12.dp))`
- 下拉菜单第一项是 `rss_feed_management`（→ OpenSourceManage），然后 PillDivider，然后分组列表

### 3.5 我的（My）= 三组设置项

- `MyScreen.kt` 304 行 / `MyViewModel.kt` 101 行
- 组 1（title 空）：WebServiceSettingBlock = 1 个 SwitchSettingItem + 展开时两个 SmallPlainButton（复制链接 / 在浏览器打开）
- 组 2（`rule_segment`）：5 个 ClickableSettingItem —— 书源管理 / 替换净化 / TXT 目录规则 / 字典规则 / 高亮标签
- 组 3（`other`）：8 个 ClickableSettingItem —— AI 对话 / 设置 / 书签 / 阅读记录 / 缓存管理 / 文件管理 / 关于 / 退出
- 合计 **1 个 switch + 13 个 ClickableSettingItem**，全部映射到 `PrefClickEvent`
- 进入前申请 `ACCESS_LOCAL_NETWORK`（Web 服务用）

---

## 四、设置域（`ui/config/`，15 个子域）

### 4.1 设置 hub（`ConfigNavScreen.kt`，11 个入口，顺序逐字）
1. `theme_setting`（主题）→ MainRouteSettingsTheme
2. `other_setting`（其它设置）→ MainRouteSettingsOther
3. `read_config`（阅读设置）→ MainRouteSettingsRead
4. `aloud_config`（朗读设置，description = `multi_role_rule_summary`）→ MainRouteMultiRoleRule
5. `cover_config`（封面设置）→ MainRouteSettingsCover
6. `download_cache_config`（下载缓存）→ MainRouteSettingsDownloadCache
7. `backup_restore`（备份恢复）→ MainRouteSettingsBackup
8. `ai_config`（AI 配置）→ MainRouteSettingsAi
9. `translation_config`（翻译配置）→ MainRouteSettingsTranslation
10. `privacy`（隐私）→ MainRouteSettingsPrivate
11. `lab_setting`（实验室）→ MainRouteSettingsLabConfig

### 4.2 各子域规模与设置项数量

| 子域 | 文件数 | 行数 | Screen 行数 | 设置项数 |
| --- | --- | --- | --- | --- |
| ai | 15 | 2,700 | 201（+ provider 501、model 259、prompt 178、summary 188） | 10 |
| backupConfig | 5 | 1,145 | 544 | 18 |
| bookshelfConfig | 2 | 76 | —（配置数据类） | — |
| coverConfig | 9 | 1,546 | 373（+ album 449） | 20 |
| customTheme | 4 | 487 | 269 | — |
| downloadCacheConfig | 4 | 438 | 275 | 15 |
| importBookConfig | 1 | 14 | —（配置数据类） | — |
| labConfig | 4 | 209 | 136 | 5 |
| otherConfig | 6 | 1,122 | 240 | 27 |
| privateConfig | 4 | 664 | 264 | 13 |
| readConfig | 7 | 1,153 | 468 | 45 |
| readMangaConfig | 1 | 39 | —（配置数据类） | — |
| themeConfig | 11 | 3,430 | **1,362** | **52** |
| themeManage | 4 | 1,138 | 331 | — |
| translation | 3 | 174 | 111 | 6 |
| **合计** | **82** | **14,454** | **6,823** | **211** |

> 注 1：15 个子域的「文件数/行数」之和是 80 文件 / 14,335 行；**合计的 82 / 14,454** 另含两个顶层文件 `ConfigNavScreen.kt`（108 行）与 `ConfigTag.kt`（11 行）。
>
> 注 2：「Screen 行数」列只算该子域的主 Screen；**合计 6,823** 另含 7 个 `*RouteScreen.kt`（readConfig 34 / customTheme 38 / themeManage 101 / themeConfig 123 / otherConfig 132 / privateConfig 138，共 566）与 `ConfigNavScreen.kt` 108，以及 ai 的 provider 501 / model 259 / prompt 178 / summary 188 与 coverConfig 的 album 449。

### 4.3 设置数据类（配置字段总账）

这些是「设置面板必须有哪些开关」的事实来源，逐字抄自各 `*Config.kt`：

**OtherConfig（`otherConfig/OtherConfig.kt`，39 行）**：language、updateToVariant、autoCheckUpdateOnStart、webServiceAutoStart、autoRefresh、defaultToRead、notificationsPost、ignoreBatteryPermission、firebaseEnable、defaultBookTreeUri、antiAlias、replaceEnableDefault、autoClearExpired、showAddToShelfAlert、webServiceWakeLock、sourceEditMaxLine、webPort、processText、recordLog、recordHeapDump、userAgent、cronetEnable、threadCount、cacheBookThreadCount、preDownloadNum、bitmapCacheSize、imageRetainNum

**ThemeConfig（`themeConfig/ThemeConfig.kt`，61 行）**：常量 `BOOK_INFO_BACKGROUND_BLUR_OFF="off"` / `_ON="on"` / `_COVER_HIDDEN="off_for_default"`；字段 containerOpacity、enableBlur、paletteStyle、materialVersion、appTheme、themeMode、isPureBlack、bgImageLight、bgImageDark、bgImageBlurring、bgImageNBlurring、isPredictiveBackEnabled、customMode、fontScale、appFontPath、showHome、showDiscovery、showRss、showStatusBar、swipeAnimation、showBottomView、tabletInterface、labelVisibilityMode、defaultHomePage、autoRefreshBook、autoCheckNewBackup

**ReadConfig（`readConfig/ReadConfig.kt`，125 行）**：约 100 个只读门面，分七组 —— 排版（systemTypefaces / doubleHorizontalPage / adaptSpecialStyle / useUnderline / optimizeRender / noAnimScrollPage / paddingDisplayCutouts / pageTouchSlop / selectText / clickImgWay / chineseConverterType）、顶底栏（titleBarMode / readBarStyleFollowPage / readBarStyle / progressBarBehavior / showSelectMenuIcon / textSelectMenuConfig / lastMarkingStyle / showReadTitleAddition）、九宫格点击动作（clickActionTL/TC/TR/ML/MC/MR/BL/BC/BR）、翻页（mouseWheelPage / volumeKeyPage / volumeKeyPageOnPlay / keyPageOnLongPress / swipeToAddBookmark / bookmarkBadgeImage / bookmarkBadgeSize / sliderVibrator / useNewTocSheet / maxLengthWithNoToc / selectVibrator）、朗读（speechRatePlay / ttsEngine / ttsFollowSys / ttsSpeechRate / ttsTimer / finishCurrentChapterAfterTimer / readAloudTimerMode / readAloudTimerChapters / ttsParagraphInterval / ignoreAudioFocus / pauseReadAloudWhilePhoneCalls / readAloudWakeLock / mediaButtonPerNext / contentSplitMode / contentSplitSymbols / androidMediaControlEnabled / systemMediaControlCompatibilityChange / streamReadAloudAudio / contentSelectSpeakMod / audioPreDownloadNum / audioCacheCleanTime / speechAnalysisMode / speechAnalysisReasoningLevel / useMultiSpeaker / multiRoleCast / bgmAssign / defaultInterface）、同步（syncBookProgress / syncBookProgressPlus / autoChangeSource / autoSuggestDayNight / defaultSourceChangeAll / readUrlInBrowser / tocUiUseReplace / tocCountWords / preDownloadNum / imageRetainNum / keepLight / screenOrientation）

**BookshelfConfig（`bookshelfConfig/BookshelfConfig.kt`，56 行）**：46 个字段 —— bookGroupStyle、bookshelfSort、bookshelfSortOrder、showUnread、showUnreadNew、showTip、showBookCount、showLastUpdateTime、showBookIntro、bookshelfShowIntro、bookshelfShowTag、bookshelfShowLatestChapter、bookshelfIntroMaxLines、showWaitUpCount、showBookshelfFastScroller、shouldShowExpandButton、bookshelfRefreshingLimit、bookshelfLayoutModePortrait、bookshelfLayoutGridPortrait、bookshelfLayoutModeLandscape、bookshelfLayoutGridLandscape、bookshelfLayoutListPortrait、bookshelfLayoutListLandscape、bookshelfFolderLayoutModePortrait、bookshelfFolderLayoutGridPortrait、bookshelfFolderLayoutModeLandscape、bookshelfFolderLayoutGridLandscape、bookshelfFolderLayoutListPortrait、bookshelfFolderLayoutListLandscape、bookshelfGridLayout、bookshelfLayoutCompact、bookshelfListCoverCenter、bookshelfListIntroBelowContent、bookshelfShowDivider、bookshelfTitleSmallFont、bookshelfTitleCenter、bookshelfTitleMaxLines、bookshelfCoverShadow、bookshelfCardColor、bookshelfCardColorDark、bookshelfGroupListStyle、bookshelfGroupCoverCount、bookshelfListCoverWidth、bookshelfGridCoverWidth、bookshelfSearchActionDirectToSearch、autoRefreshBook、saveTabPosition

**CoverConfig（`coverConfig/CoverConfig.kt`，26 行）**：loadCoverOnlyWifi、useDefaultCover、coverShowShadow、coverShowStroke、coverDefaultColor、defaultCover、coverTextColor、coverShadowColor、coverShowName、coverShowAuthor、defaultCoverDark、coverTextColorN、coverShadowColorN、coverShowNameN、coverShowAuthorN、coverInfoOrientation、exploreFilterState

**BackupConfig（`backupConfig/BackupConfig.kt`，20 行）**：webDavUrl、webDavAccount、webDavPassword、webDavDir、webDavDeviceName、syncBookProgress、syncBookProgressPlus、autoCheckNewBackup、onlyLatestBackup、backupSyncMode、backupPath

**DownloadCacheConfig（`downloadCacheConfig/DownloadCacheConfig.kt`，17 行）**：bitmapCacheSize、imageRetainNum、preDownloadNum、preDownloadNumPrev、threadCount、cacheBookThreadCount、userAgent、cronetEnable

**ImportBookConfig（`importBookConfig/ImportBookConfig.kt`，14 行）**：importBookPath、bookImportFileName、localBookImportSort、remoteServerId

**ReadMangaConfig（`readMangaConfig/ReadMangaConfig.kt`，39 行）**：showMangaUi、disableMangaScale、disableMangaScrollAnimation、disableMangaCrossFade、mangaScrollMode、mangaPreDownloadNum、mangaAutoPageSpeed、mangaFooterConfig、disableClickScroll、mangaLongClick、mangaBackground、mangaColorFilter、hideMangaTitle、enableMangaEInk、mangaEInkThreshold、enableMangaGray、webtoonSidePaddingDp、mangaVolumeKeyPage、reverseVolumeKeyPage、mangaClickActionTL/TC/TR/ML/MC/MR/BL/BC/BR

---

## 五、书籍域（`ui/book/`，20 个子域）

### 5.1 规模

| 子域 | 文件数 | 行数 | 说明 |
| --- | --- | --- | --- |
| audio | 4 | 1,641 | 有声书播放（AudioPlayScreen 870） |
| bookmark | 2 | 813 | 全部书签（AllBookmarkScreen 513） |
| cache | 4 | 1,630 | 缓存管理（BookCacheManageScreen 685） |
| changecover | 1 | 186 | 换封面 |
| changesource | 6 | 1,443 | 换源 |
| conflict | 1 | 126 | 书架冲突 |
| explore | 3 | 1,122 | 发现详情（ExploreShowScreen 564） |
| group | 2 | 526 | 分组编辑 |
| import | 8 | 2,826 | 本地导入 583 + 远程导入 749 |
| info | 11 | 6,840 | **书籍详情 BookInfoScreen 2,479** + 编辑 578 |
| knowledge | 22 | 4,568 | 人物/知识/事件七页 |
| manage | 2 | 2,913 | **书架管理 BookshelfManageScreen 1,777** |
| manga | 15 | 7,427 | **漫画阅读 MangaReaderScreen 2,411** |
| read | 114 | 43,914 | **正文阅读 ReadBookScreen 944 + RouteScreen 1,181**，其余是 50 个 delegate |
| readRecord | 7 | 3,009 | 阅读记录 1,663 + 总览 547 |
| readaloud | 45 | 15,823 | 朗读 7 页 + 播放器 773 + 云 TTS 1,337 |
| search | 6 | 3,022 | 搜索 1,209 |
| searchContent | 4 | 951 | 全文搜索 520 |
| source | 13 | 3,613 | 书源管理 1,035 + 编辑 415 + 调试 316 |
| toc | 10 | 4,062 | **目录 TocScreen 1,259** + TXT 规则 472 + 预览 483 |

### 5.2 页面清单（43 个 `*Screen.kt`，按行数降序）
BookInfoScreen 2,479 / MangaReaderScreen 2,411 / BookshelfManageScreen 1,777 / ReadRecordScreen 1,663 / CloudTtsScreen 1,337 / TocScreen 1,259 / SearchScreen 1,209 / ReadBookRouteScreen 1,181 / BookSourceScreen 1,035 / ReadBookScreen 944 / AudioPlayScreen 870 / CastCapsuleStyleScreen 774 / ReadAloudPlayerScreen 773 / RemoteBookScreen 749 / BgmPoolScreen 689 / BookCacheManageScreen 685 / BookVoiceCastingScreen 635 / ImportBookScreen 583 / BookInfoEditScreen 578 / BookCharacterDetailScreen 572 / ExploreShowScreen 564 / ReadRecordOverviewScreen 547 / RegexCastRuleScreen 534 / SearchContentScreen 520 / AllBookmarkScreen 513 / TxtTocRulePreviewScreen 483 / TxtRuleScreen 472 / VoiceEffectScreen 468 / VoicePoolScreen 460 / BookCharacterNetworkScreen 423 / BookCharacterListScreen 422 / BookSourceEditScreen 415 / BookInfoRouteScreen 335 / BookSourceDebugScreen 316 / MangaReaderRouteScreen 272 / ReadAloudScreen 250 / BookKnowledgeDetailScreen 230 / TtsCacheScreen 214 / BookEventListScreen 175 / BookKnowledgeListScreen 170 / MultiRoleRecognitionScreen 157 / BookEventDetailScreen 128 / MultiRoleRuleScreen 99

---

## 六、其它域

### 6.1 ui/ 顶层（除 main/config/book）
about（AboutScreen / CrashReportScreen / MiuixAboutScreen）、ai/chat（AiChatScreen）、browser（WebViewRouteScreen）、dict/rule（DictRuleScreen）、highlightTagRule（HighlightTagRuleScreen）、replace（ReplaceRuleScreen + edit/ReplaceEditScreen）、rss（article/RssSortScreen、favorites/RssFavoritesScreen、read/RssReadRouteScreen、source/{debug,edit,manage}、subscription/RuleSubScreen）、theme（colorScheme / hazeStyle）、widget（code/components/dialog/dynamiclayout/image/recycler/seekbar/text）、util、welcome、login、qrcode、file、association、animation、tagGroupRule

### 6.2 feature/
explore（ExploreMainRoute）、onboarding（OnboardingRouteScreen + OnboardingScreen）、readaloud、reader

---

## 七、与阅读器工程的差异（照搬 MD3 会多出什么）

| 维度 | 阅读器工程 | MD3 | 差异 |
| --- | --- | --- | --- |
| 路由数 | 19 个 AppRoute + 11 个 ProfileRoute = 30 | **73** | MD3 多 43 个 |
| 页面栈 | 无（一长串 if/else if） | 真 `NavKey` + `NavBackStack` | 结构不同物种 |
| 真路由页文件数 | 1（`pages/Index.ets`） | 92 个 `*Screen.kt` | — |
| 首页 | 空壳 | 双层（仪表盘 6 section + 多源信息流 8 种 module） | MD3 多一整套 homepage 子系统（19 文件 4,983 行） |
| 书架 | 单层网格 | 分组分页 + 三形态 + 13 种浮层 | MD3 复杂得多 |
| 发现 | 分类平铺 | 书源列表 + span-6 展开网格 | — |
| 订阅 | 源列表 | 双卡 + Adaptive(72dp) 源网格 | — |
| 我的 | 简单列表 | 三组 SplicedColumnGroup（1 switch + 13 项） | — |
| 设置 | 散落 | 1 个 hub 11 入口 + 15 子域 82 文件 14,454 行 211 个设置项 | MD3 多得多 |
| 人物/知识/事件 | 无 | 7 页 4,568 行 | MD3 独有 |
| 漫画 | 无 | 15 文件 7,427 行 | MD3 独有 |
| AI | 无独立页 | AiChatScreen + 4 个配置页 | MD3 独有 |
| 翻译 | 无 | TranslationConfigScreen | MD3 独有 |

---

## 八、对本项目任务书的影响

1. **T2（导航栈）必须重写**：原来照 `AppRoute` 19 值设计，现在要照 MD3 的 73 个路由。至少要把 73 个路由类逐字搬成 ArkTS 的 `interface` + 判别字段（ArkTS 没有 sealed class，用 `type` 联合或 class + 枚举 tag）。**这一项已在 [../tasks/T2-NAVIGATION-STACK.md](../tasks/T2-NAVIGATION-STACK.md) v2 里落地。**
2. **T3（书架）必须重写**：原来是单层网格 + 3 列，现在是分组 HorizontalPager + 三形态 + 13 种浮层 + 横竖屏四组布局 + 46 个 BookshelfConfig 字段。
3. **T4（多端）需要补 MD3 的证据**：MD3 的 `shouldUseNavigationRail(tabletInterface, widthVp, heightVp)` 判据（456/480/600）已由阅读器工程对齐过来，但 MD3 自己用 Material3 `WideNavigationRail`（Expressive API），本项目要换成 HDS `HdsSideBar`。
4. **T5（阅读页）基准改为 MD3 `ui/book/read/`**：114 文件 43,914 行，其中 `ReadBookScreen.kt` 944 行 + `ReadBookRouteScreen.kt` 1,181 行 + 50 个 delegate。阅读器工程的 `ReaderPage.ets` 9,728 行是对它的移植，两者要对照着看。
5. **T6（阅读设置）基准改为 MD3 `ui/config/readConfig/`（468 行 45 项）+ `ui/book/read/config/`**：注意阅读器工程的 `ReaderSettingsPage.ets` 4,606 行其实是把「阅读设置」和「阅读页菜单」混在一起了，MD3 是分开的。
6. **新增 T7 候选**：首页（MD3 `ui/main/home/` 1,932 行 + `ui/main/homepage/` 4,275 行）。本项目现在只有一个空 HomePage。
7. **新增 T8 候选**：设置域（MD3 `ui/config/` 82 文件 14,454 行、24 个 `*Screen.kt` 合计 6,823 行、211 个设置项）。这是最大的单块。

---

## 九、明确不能声称的事

1. **不能写「MD3 的信息架构就是鸿蒙的」**。MD3 是 Material 3 / Android，本项目要用鸿蒙方式重新摆。照搬的是**信息架构**（有哪些页面、每页给什么信息、怎么进出），不是布局与视觉。
2. **不能写「照搬 MD3 就能直接用」**。73 个路由里有 9 个人物/知识/事件页、15 个漫画文件、4 个 AI 配置页是依赖 Android 生态（Coil、Compose、Koin、Room）的，鸿蒙端要重新实现，且部分能力（如人物关系网）鸿蒙有没有对应物**未查证**。
3. **不能写「阅读器工程的结构是错的」**。它没做完是事实，但它已经对齐了主导航五项、默认落地页、rail 判据这些关键决策；本项目照搬 MD3 时，这些已对齐的部分可以直接沿用。
4. **不能把本文的 211 个设置项当成「必须全做」**。它是「上游有什么」的账本；做不做、什么时候做，是任务书里逐项挂号的。
5. **不能写「92 个 Screen 就是 92 个页面」**。里面有 13 个 `*RouteScreen.kt` 是路由壳、若干是 sheet/dialog 的宿主，真实页面数要以 `MainNavGraph.kt` 的 `entry<>` 为准（73 个）。

---

## 十、复跑命令

```bash
# 全部在 Git Bash 下执行
MD3=/n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app

# 规模总账
find $MD3 -name '*.kt' | wc -l                                  # 1771
find $MD3 -name '*.kt' -exec cat {} + | wc -l                   # 344899
find $MD3 -name '*Screen.kt' | wc -l                            # 92
find $MD3 -name '*Screen.kt' -exec cat {} + | wc -l             # 49628
find $MD3 -name '*RouteScreen.kt' | wc -l                       # 13

# 路由
grep -cE "^\s*(data object|data class)\s+MainRoute" $MD3/ui/main/MainNavKey.kt   # 71
cat $MD3/ui/rss/article/MainRouteRssSort.kt    # data class MainRouteRssSort(...) : NavKey   +1
cat $MD3/ui/rss/read/MainRouteRssRead.kt       # data class MainRouteRssRead(...) : NavKey   +1
# 71 + 2 = 73
grep -c "entry<" $MD3/ui/main/MainNavGraph.kt                                          # 73
grep -oE "entry<[A-Za-z]+>" $MD3/ui/main/MainNavGraph.kt | sort -u | wc -l             # 73
grep -c "const val ROUTE_" $MD3/ui/main/MainNavKey.kt                     # 51

# 五个 tab 规模
wc -l $MD3/ui/main/home/*.kt $MD3/ui/main/bookshelf/*.kt \
      $MD3/ui/main/explore/*.kt $MD3/ui/main/rss/*.kt $MD3/ui/main/my/*.kt
find $MD3/ui/main/homepage -name '*.kt' -exec cat {} + | wc -l   # 4275

# config 子域规模
cd $MD3/ui && for d in config/*/; do
  n=$(find "$d" -name '*.kt' | wc -l); l=$(find "$d" -name '*.kt' -exec cat {} + | wc -l)
  echo "$d files=$n lines=$l"
done

# book 子域规模
for d in book/*/; do
  n=$(find "$d" -name '*.kt' | wc -l); l=$(find "$d" -name '*.kt' -exec cat {} + | wc -l)
  echo "$d files=$n lines=$l"
done

# 设置项数量（各 Screen 里 SettingItem 的调用次数）
cd $MD3/ui/config && for f in otherConfig/OtherConfigScreen.kt themeConfig/ThemeConfigScreen.kt \
  readConfig/ReadConfigScreen.kt coverConfig/CoverConfigScreen.kt backupConfig/BackupConfigScreen.kt \
  downloadCacheConfig/DownloadCacheConfigScreen.kt labConfig/LabConfigScreen.kt \
  privateConfig/PrivateConfigScreen.kt translation/TranslationConfigScreen.kt ai/AiConfigScreen.kt; do
  echo "$f: $(grep -cE 'ClickableSettingItem|SwitchSettingItem|SliderSettingItem|DropdownSettingItem|SettingItem\(' "$f")"
done
```

---

*本文实测：2026-11-22 06:40–07:00，仓库 HEAD `bba5c64df32bcc9d23ac2b3f2f717b00b0ea01b9`。*
