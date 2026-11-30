# T7 · 首页（MD3 双层：仪表盘 + 信息流）

> 这是一份**实现任务书**，直接整份粘贴给实现方即可，不需要额外解释。
> 取证时间 2026-11-22 07:20（Asia/Shanghai）。基准 = 上游的上游 `N:\HarmonyProjects\legado-with-MD3`（HEAD `bba5c64`，2026-10-26）。
> 配套证据文档：`docs/research/IA-MD3.md`、`docs/research/HDS-CAPABILITY.md`、`docs/tasks/T2-NAVIGATION-STACK.md`。

---

## 零、起点：工程现在长什么样

工作目录 `N:\HarmonyProjects\Finislegado-HarmonyOS`（本项目，不是上游阅读器工程，也不是 MD3）。

### 0.1 首页现状

`entry/src/main/ets/pages/HomePage.ets`，**69 行**，全文结构：

```
@Component export struct HomePage
  @State modules: HomeModuleView[] = MOCK_HOME_MODULES

  build():
    Column()
      Row() { Text('首页').fontSize(TITLE_L).fontWeight(Bold).fontColor(Palette.TEXT) }
        .padding({ left: PAGE, right: PAGE, top: L, bottom: S })
      Scroll() {
        Column() {
          ForEach(this.modules, (module) => {
            Column() {
              SectionHeader({ title: module.title, actionLabel: '更多' })
              if (module.subtitle) Text(module.subtitle)...
              BookStrip({ books: module.books })
            }.margin({ bottom: L })
          })
          Blank().height(XXL)
        }
      }
      .layoutWeight(1).scrollBar(BarState.Off).align(Alignment.Top)
    .backgroundColor(Palette.BACKGROUND)
```

文件里有一句自陈的注释，**这句话是错的，必须删掉**：

> 「不做「一屏大 banner + 推荐位」那种运营首页，因为阅读器的首页是「继续读什么」而不是「买什么」。」

MD3 的首页**恰恰是双层**：上半是仪表盘（最近在读 / 累计阅读 / 阅读时长 / 最近阅读记录 / 今日目标 / WebDAV 备份），下半是书源驱动的模块化信息流（横滑轮播、推荐卡片、网格、排行榜、错位瀑布流、按钮组……）。上半回答「继续读什么」，下半回答「还有什么可读」。两者不是二选一。

### 0.2 相关文件现状（全部要改或要新建）

| 文件 | 行数 | 现状 | 本任务的处理 |
| --- | --- | --- | --- |
| `pages/HomePage.ets` | 69 | 单层模块列表 | **整份重写** |
| `model/HomeView.ets` | 27 | `HomeModuleType = 'recentReading' \| 'continueReading' \| 'recommend' \| 'update' \| 'category'`（5 个，自创的）；`HomeModuleView { id, title, type, books, subtitle? }` | **整份重写**，与 MD3 的 9 种 `HomepageModuleType` + 14 字段 `HomeUiState` 对齐 |
| `mock/MockHome.ets` | 31 | 三个模块 h1/h2/h3 | **整份重写**，造出 MD3 的 6 段仪表盘 + 8 种模块各一份 |
| `components/BookStrip.ets` | 59 | 横向 Scroll + 固定 88vp 卡片 | 保留（Banner/Card 模块可复用其思路），但卡片宽度要按模块配置走 |
| `components/SectionHeader.ets` | 37 | 标题 + 「更多」 | 保留给分组头用；模块头另写（MD3 的 ModuleHeader 有 tab 切换） |
| `components/BookCover.ets` | — | 文字占位封面 | 保留 |
| `theme/Tokens.ets` | 84 | 无材质/模糊 token | **不许动**（材质 token 归 T1，T7 只消费） |

### 0.3 工程规模（实测，2026-11-22 07:10）

`entry/src/main/ets` 共 **27 个 .ets / 2,037 行**：components 8 个、mock 5 个、model 5 个、pages 6 个、theme 1 个、util 1 个、entryability 1 个。

### 0.4 构建与上机

- 构建：`bash scripts/build.sh debug`（或 `release`），**必须带 `sandbox_permissions: "danger-full-access"`**，否则 hvigor 建 junction 时 EPERM。脚本内部已固化 4 个必需环境变量。
- 基线：`compatibleSdkVersion` 与 `targetSdkVersion` 都是 `"6.0.0(20)"`，不要抬。
- 模拟器：`127.0.0.1:5555`，API 26，1280x2832，密度 3.5，深色模式。
- **上机前必须先排队**：`bash scripts/emu.sh claim --for "要做什么" --session <你的会话名>`，做完 `bash scripts/emu.sh release --session <同名>`。详见 `docs/EMULATOR.md`。
- 注意两把锁互不可见：本项目锁在 `Finislegado-HarmonyOS/tmp/emulator.lock`，阅读器工程锁在 `legado-with-md3-harmonyos/tmp/emulator.lock`，抢同一台模拟器时两边都要查。

---

## 一、目标（一句话）

把首页从「69 行的单层模块列表」改成 **MD3 的双层结构**：上层 6 段可开关的仪表盘（最近在读 / 累计阅读 / 阅读时长 / 最近阅读记录 / 今日阅读目标 / WebDAV 备份），下层按书源分页的模块化信息流（8 种模块类型 + 骨架屏 + 加载更多 + 下拉刷新），并用 `HdsTabs` 或 `Swiper` 实现书源集左右分页。

**这不是「加几个卡片」**：MD3 的首页是 `HomeScreen.kt` 1,433 行 + `homepage/` 19 个文件 4,983 行。本项目要做到**行为对齐**（哪些段能开关、哪些模块类型、加载态怎么表现、无限流模块为什么必须排最后），不是像素对齐。

---

## 二、上游口径（必须先对齐，不许自己发挥）

### 2.1 首页是双层，不是一个列表

`HomeScreen.kt:390-643` 的 `HomeScreen` 主体结构（逐层）：

```
AppScaffold(topBar = GlassMediumFlexibleTopAppBar(title = R.string.home, subtitle = currentPageSourceName,
                                                  actions = { 设置按钮; 更多按钮 }))
  AppPullToRefresh(isRefreshing = homepageState.isRefreshing, onRefresh = onRefreshHomepage)
    BoxWithConstraints
      Column(verticalScroll(dashboardScrollState))          // 外层：整个页面一起滚
        Spacer(height = paddingValues.calculateTopPadding() + 8.dp)
        if (hasDashboard) HomeDashboardContent(padding(horizontal = 16.dp))   // 上层：仪表盘
        Column(height = viewportHeight) {                                     // 下层：占满一屏
          if (selectedSets.isEmpty()) 居中 Text(R.string.homepage_no_source_sets_selected)
          else HorizontalPager(weight(1f), key = sourceUrl) { HomepageModuleFeed(...) }  // 按书源集分页
        }
```

三条 load-bearing 的事实：

1. **下拉刷新包住的是整个页面**（仪表盘 + 信息流），不是只包信息流。这与书架页相反（书架页 `Refresh` 只包滚动区，因为顶栏不能跟着下移）。
2. **仪表盘在上、信息流在下，两者共用同一个外层 Scroll**，靠一个手写的 `NestedScrollConnection` 把内层瀑布流滚到边界后的余量交给外层（见 2.7.3）。
3. **信息流按「书源集」分页**，不是按书源。顶部标题的副标题 `currentPageSourceName` 会随页变。

### 2.2 `home/HomeContract.kt`（115 行）：`HomeUiState` 14 字段，逐字

```kotlin
@Stable
data class HomeUiState(
    val totalReadBooks: Int = 0,
    val totalReadTimeMillis: Long = 0L,
    val todayReadTimeMillis: Long = 0L,
    val dailyGoalMinutes: Int = DEFAULT_DAILY_READING_GOAL_MINUTES,
    val recentBook: HomeRecentBookUi? = null,
    val recentBooks: ImmutableList<HomeRecentBookUi> = persistentListOf(),
    val selectedSourceSetUrl: String? = null,
    val visibleSections: ImmutableSet<HomeDashboardSection> = DEFAULT_HOME_DASHBOARD_SECTIONS.toImmutableSet(),
    val latestBackup: HomeBackupUi? = null,
    val isBackupLoading: Boolean = true,
    val isBackupLoadError: Boolean = false,
    val isBackupActionRunning: Boolean = false,
    val activeDialog: HomeDialog? = null,
    val activeSheet: HomeSheet? = null,
)

data class HomeRecentBookUi(
    val bookUrl: String?, val name: String, val author: String, val origin: String?,
    val coverPath: String?, val chapterTitle: String?, val chapterProgress: Float?,
)

data class HomeBackupUi(val name: String, val lastModify: Long)
```

**14 个字段一个都不能少。** 注意 `isBackupLoading` 默认 `true`（不是 false）—— 首页一进来就显示「正在获取备份信息…」，不是先显示「暂无备份」再跳变。

`HomeIntent` 19 个、`HomeEffect` 6 个、`HomeDialog` 2 个、`HomeSheet` 3 个（`HomeContract.kt`）：

| 类型 | 成员 |
| --- | --- |
| `HomeIntent` | RecentBookClick / RecentHistoryBookClick(bookUrl) / SelectSourceSet(sourceUrl) / DashboardSettingsClick / SetSectionVisible(section, visible) / ReadingGoalClick / UpdateReadingGoal(minutes) / BackupClick / BackupDestinationSelected(destination) / BackupDirectorySelected(destination, path) / RestoreClick / RestoreFromLocal / RestoreFromNetwork / RestoreLocalFileSelected(uri) / ConfirmRestore / BackupSettingsClick / RetryBackupInfo / DismissDialog / DismissSheet |
| `HomeEffect` | OpenBook(book) / OpenBackupSettings / SelectBackupDirectory(destination) / RequestBackupStoragePermission(destination, path) / SelectRestoreFile / ShowMessage(messageRes, detail?) |
| `HomeDialog` | SetReadingGoal(currentMinutes) / ConfirmRestore(backupName) |
| `HomeSheet` | DashboardSettings / BackupOptions / RestoreOptions |
| `HomeBackupDestination` | Local("local") / WebDav("webdav") / LocalAndWebDav("both") |

### 2.3 仪表盘 6 个 section 与「全不匹配回落全开」

`domain/model/HomeDashboard.kt`（49 行）：

```kotlin
enum class HomeDashboardSection(val storageValue: String) {
    RecentBook("recent_book"),
    TotalReadBooks("total_read_books"),
    TotalReadTime("total_read_time"),
    RecentBooks("recent_books"),
    DailyGoal("daily_goal"),
    WebDavBackup("webdav_backup");

    companion object {
        fun fromStorage(value: String): Set<HomeDashboardSection> {
            if (value.isEmpty()) return emptySet()
            return value.split(',').map(String::trim)
                .mapNotNull { v -> entries.find { it.storageValue == v } }
                .toSet()
                .ifEmpty { entries.toSet() }      // 全不匹配时回落全开
        }
    }
}
val DEFAULT_HOME_DASHBOARD_SECTIONS: Set<HomeDashboardSection> = HomeDashboardSection.entries.toSet()
const val DEFAULT_DAILY_READING_GOAL_MINUTES = 30
const val MAX_DAILY_READING_GOAL_MINUTES = 24 * 60      // 1440
```

**`ifEmpty { entries.toSet() }` 是 load-bearing 的**：存储里写了一串无效值时，结果是「全开」而不是「全关」。理由是用户手改配置写错时，宁可多显示也不要让首页空白。

存储键（`data/local/preferences/LocalPreferences.kt`）：`:56 HOME_DASHBOARD_SECTIONS = stringPreferencesKey("home_dashboard_sections")`、`:49 DAILY_READING_GOAL_MINUTES = intPreferencesKey("daily_reading_goal_minutes")`。

每日目标写入时 `coerceIn(1, 1440)`（`HomeDashboardUseCase.kt`），**0 和负数会被夹到 1，不是 0**。

### 2.4 六张卡片的视觉规格（逐字，`HomeScreen.kt`）

**① StatisticCard（:731）** — 累计阅读 / 阅读时长两张共用：

```
GlassCard(onClick)
  Row(padding = start 16 / top 10 / end 16 / bottom 8, horizontalArrangement = spacedBy(12.dp))
    AppIcon(icon, size 20.dp, tint = primary)
    Column
      AppText(title, bodySmall, color = onSurfaceVariant)
      Row
        AppText(value, titleMediumEmphasized, maxLines = 1, basicMarquee, alignBy = FirstBaseline)
        AppText(unit, bodySmall, color = onSurfaceVariant, weight = 1f, padding(start = 2.dp))
```

- 累计阅读：`icon = Icons.Default.Leaderboard`、`title = R.string.home_total_read_books`、`value = totalReadBooks.toString()`、`unit = R.string.unit_books`、点击 → `onNavigateToReadRecord`
- 阅读时长：`icon = Icons.AutoMirrored.Filled.AccessTime`、`title = R.string.home_total_reading_time`、`value = String.format("%.1f", totalReadTimeMillis / 3_600_000.0)`、`unit = R.string.unit_hours`、点击 → `onNavigateToReadRecordOverview`
- **两张卡在同一 Row 里，各 `weight(1f)`，间距 12.dp。** 不是上下堆。

**② RecentBookCard（:793）** — 最近在读，是首页最复杂的一张：

```
GlassCard(onClick 仅当 book?.bookUrl != null)
  Box
    if (book?.chapterProgress != null) RecentReadingProgress(...) 贴 BottomCenter, fillMaxWidth
    Column(padding = start 16 / end 16 / top 16 / bottom 14, verticalArrangement = spacedBy(10.dp))
      Row(spacedBy(10.dp))
        AppIcon(Icons.Default.Book, tint = primary)
        AppText(R.string.home_recent_reading, titleMediumEmphasized)
      if (book == null)
        Row(fillMaxWidth, height 96.dp, 居中) { AppText(R.string.home_no_recent_reading, bodyMedium, onSurfaceVariant) }
      else
        Row(spacedBy(14.dp))
          BookshelfCover(width 56.dp, aspectRatio 5f/7f, sharedCoverKey = "home_recent_" + bookUrl)
          Column(weight 1f, spacedBy(6.dp))
            书名  titleMediumEmphasized, maxLines 2, Ellipsis
            作者  bodySmall, onSurfaceVariant, maxLines 1
            章节行 Row(spacedBy(6.dp))
              章节名 weight 1f, basicMarquee, bodySmall, onSurfaceVariant, maxLines 1, softWrap false, Clip
              进度 TextCard("${percent}%", bg = secondaryContainer, fg = onSecondaryContainer,
                            cornerRadius 6.dp, hPadding 6.dp, vPadding 2.dp)
```

**③ RecentReadingProgress（:934）** — 卡片底部的辉光进度条，48.dp 高，用 Canvas 画：

```kotlin
barHeight   = 3.dp.toPx()
glowHeight  = size.height - barHeight
stripHeight = 1.dp.toPx().coerceAtLeast(1f)
maxDiffusion = 48.dp.toPx()
var y = 0f
while (y <= glowHeight) {
    val distanceFromTop = (y / glowHeight).coerceIn(0f, 1f)
    val alpha     = 0.18f * distanceFromTop * distanceFromTop      // 二次衰减，越靠上越淡
    val diffusion = maxDiffusion * (1f - distanceFromTop)          // 越靠上扩散越大
    val fadeStart = progressWidth - diffusion * 0.15f
    val fadeEnd   = progressWidth + diffusion
    drawRect(
        brush = Brush.horizontalGradient(listOf(progressColor.copy(alpha), progressColor.copy(0f)),
                                         startX = fadeStart, endX = fadeEnd),
        topLeft = Offset(0f, y),
        size = Size(fadeEnd, size.height)
    )
    y += stripHeight
}
// 底部：trackColor = onSurface.copy(alpha = 0.10f) 全宽 3dp；progressColor 画进度段
```

ArkTS 侧用 `Canvas` + `CanvasRenderingContext2D.createLinearGradient` 逐条画，或用 `Stack` + 多层 `linearGradient` 背景。**两种都可以，但必须保留「越靠上越淡、扩散越大」这两个方向**，否则就不是辉光而是实心条。

**④ RecentBooksRow（:997）+ RecentHistoryBookCard（:1016）**：

```
LazyRow(horizontalArrangement = spacedBy(8.dp))
  每项 RecentHistoryBookCard(width 60.dp, aspectRatio 5f/7f, clip RoundedCornerShape(12.dp),
                            clickable(role = Button),
                            semantics { contentDescription = bookAccessibilityLabel(name, author); role = Button })
```

`bookAccessibilityLabel(name, author)`（:1428）= `if (author.isBlank()) name else "$name, $author"`。

**⑤ ReadingGoalCard（:1047）+ SemiCircleProgress（:1120）**：

```
GlassCard(onClick)
  Column(padding 16.dp, horizontalAlignment = CenterHorizontally, spacedBy(8.dp))
    Row(spacedBy(10.dp))
      AppIcon(Icons.Default.TrackChanges, tint = primary)
      AppText(R.string.home_today_reading_goal, titleMediumEmphasized)
      Spacer(weight 1f)
      MediumTonalButton(onClick, icon = Icons.Default.Edit, contentDescription = R.string.home_set_goal)
    SemiCircleProgress(progress, width 240.dp, padding vertical 8.dp, aspectRatio 2f)
      Column(CenterHorizontally)
        AppText(stringResource(R.string.home_today_goal_value, todayMinutes, goalMinutes), headlineSmall, Bold)
        AppText(R.string.home_minutes, bodySmall, onSurfaceVariant)

progress = (todayReadTimeMillis / 60_000f / goalMinutes).coerceIn(0f, 1f)
```

`SemiCircleProgress`：`Box(contentAlignment = BottomCenter, semantics { progressBarRangeInfo = ProgressBarRangeInfo(progress, 0f..1f) })`；Canvas 里 `strokeWidth = 14.dp.toPx()`、`arcSize = size.width - strokeWidth`、`topLeft = (strokeWidth/2, strokeWidth/2)`，先画轨道 `drawArc(trackColor = surfaceContainerHighest, startAngle = 180f, sweepAngle = 180f, useCenter = false, Stroke(width, cap = Round))`，再画进度 `drawArc(progressColor = primary, sweepAngle = 180f * animatedProgress)`。**是半圆（180°），不是整圆。**

**⑥ WebDavBackupCard（:1170）** — 四种状态文案：

| 状态 | 文案 |
| --- | --- |
| `isLoading` | `R.string.home_loading_webdav_backup`（正在获取备份信息…） |
| `latestBackup != null` | `DateFormat.getDateTimeInstance(MEDIUM, SHORT).format(Date(lastModify))` 套 `R.string.home_latest_backup_value`（最近备份：%1$s） |
| `isLoadError` | `R.string.home_webdav_backup_load_error`（无法获取备份信息），**颜色用 error** |
| 其他 | `R.string.home_no_webdav_backup`（暂无 WebDAV 备份） |

结构：`GlassCard(fillMaxWidth)` → `Column(padding 16.dp, spacedBy 12.dp)` → 头部 `Row(spacedBy 10.dp)`：`AppIcon(Icons.Default.CloudSync, primary, offset y 1.dp)` + `Column(weight 1f)`（标题 titleMediumEmphasized + 状态文案 bodySmall）+ 加载中/操作中时 `AppContainedLoadingIndicator(24.dp)`。
底部：`isLoadError && !isLoading` 时一个 `SmallTonalButton(fillMaxWidth, icon = Refresh, text = R.string.retry)`；否则 `Row(spacedBy 8.dp)` 三个 `SmallTonalButton(weight 1f, enabled = !isActionRunning)`：CloudUpload/backup、CloudDownload/restore、Settings/setting。

**仪表盘整段的排列（`HomeDashboardContent` :645-729）**：`Column(verticalArrangement = spacedBy(12.dp))`，按 `visibleSections` 条件渲染，顺序固定：
1. RecentBook → RecentBookCard
2. TotalReadBooks + TotalReadTime → **同一 Row**（见上）
3. RecentBooks → 仅当 `recentBooks` 非空
4. DailyGoal → ReadingGoalCard
5. WebDavBackup → WebDavBackupCard

### 2.5 仪表盘设置面板（`HomeDashboardSettingsSheet` :1275）

`AppModalBottomSheet` 里 `Column(padding vertical 8.dp, spacedBy 4.dp)`，`for (section in HomeDashboardSection.entries)` 生成一行 `TinySwitchSettingItem(title = section.labelRes(), checked = section in visibleSections)`。

`labelRes()` 映射（:1419）：RecentBook→`home_recent_reading`、TotalReadBooks→`home_total_read_books`、TotalReadTime→`home_total_reading_time`、RecentBooks→`home_recent_books`、DailyGoal→`home_today_reading_goal`、WebDavBackup→`home_webdav_backup`。

### 2.6 两个弹窗（`HomeDialogs` :1304）

- **SetReadingGoal**：`OutlinedTextField`，只保留数字（`filter(Char::isDigit)`），`label = R.string.home_goal_minutes_label`、`singleLine`、`KeyboardType.Number`；`isGoalValid = goalMinutes != null && goalMinutes in 1..MAX_DAILY_READING_GOAL_MINUTES`，**无效时 `confirmText` 传 null（按钮禁用）**，不是点了报错。
- **ConfirmRestore**：`text = stringResource(R.string.home_webdav_restore_confirmation, backupName)`。

### 2.7 信息流（下半屏）

#### 2.7.1 `homepage/HomepageContract.kt`（140 行）

```kotlin
data class HomepageUiState(
    val modules: ImmutableList<HomepageModuleUi>,
    val isManageMode: Boolean = false,
    val isRefreshing: Boolean = false,
    val manageState: HomepageManageUiState = HomepageManageUiState(),
    val bookshelfConflict: BookshelfConflict? = null,
    val isResolvingBookshelfConflict: Boolean = false,
)

data class HomepageModuleUi(
    val sourceUrl: String, val setName: String, val globalId: String,
    val type: HomepageModuleType, val title: String,
    val exploreUrl: String?, val customSetId: String?, val layoutConfig: String?,
    val state: ModuleLoadState = ModuleLoadState.Loading,
    val config: Map<String, String> = emptyMap(),
)

sealed interface ModuleLoadState {
    data object Loading : ModuleLoadState
    data class Loaded(val books: ImmutableList<HomepageBookItemUi>, val hasMore: Boolean = false,
                      val isLoadingMore: Boolean = false, val page: Int = 1) : ModuleLoadState
    data class Buttons(val kinds: ImmutableList<ExploreKind>) : ModuleLoadState
    data class Rankings(val sources: ImmutableList<HomepageRankingSourceUi>) : ModuleLoadState
    data class Error(val message: String) : ModuleLoadState
}
```

`HomepageFeedActions` **6 个回调**：`onModuleHeaderClick(String, String?, String?)` / `onRetryModule(String)` / `onLoadMoreModule(String)` / `onBookClick(SearchBook, String?)` / `onKindUrlClick(String, String, String)` / `onRefreshButtonGroup(String)`。

`HomepageManageActions` **17 个回调**（管理面板用，见 2.9）：onToggleSet / onGetSourceModules / onSyncSourceModules / onToggleModule / onJoinModule / onAddCustomModule / onAddButtonGroupFromKinds / onAddRankingFromKinds / onGetExploreKinds / onUpdateModule / onDeleteModule / onReorderModules / onReorderSets / onSetCustomSetTitle / onCreateCustomSet / onRenameCustomSet / onDeleteCustomSet / onAssignModuleToCustomSet。

#### 2.7.2 9 种模块类型与 `globalId`（`domain/model/HomepageModels.kt` 75 行）

```kotlin
enum class HomepageModuleType(val key: String, val title: String) {
    Banner("banner", "横滑轮播"),
    Ranking("ranking", "排行榜"),
    GridRanking("gridRanking", "网格排行榜"),
    Grid("grid", "网格"),
    Card("card", "推荐卡片"),
    InfiniteGrid("infiniteGrid", "无限网格"),
    ButtonGroup("buttonGroup", "按钮组"),
    Waterfall("waterfall", "错位瀑布流"),
    Unknown("", "未知");
    companion object { fun fromKey(key: String) = entries.find { it.key == key } ?: Unknown }
}

data class ModuleDef(val key: String = "", val type: String = "", val title: String = "",
                     val args: String? = null, val layoutConfig: String? = null,
                     val url: String? = null, val sourceUrl: String = "") {
    val globalId get() = globalIdOf(sourceUrl, key)
    companion object {
        fun globalIdOf(sourceUrl: String, key: String, setId: String? = null): String {
            val targetSetId = setId ?: "src_$sourceUrl"
            return "$targetSetId::$sourceUrl::$key"
        }
    }
}
```

`ModuleItem` 有 **16 个字段**：id / sourceUrl / moduleKey / type / title / customTitle? / customSetTitle? / args? / layoutConfig? / url? / isEnabled=true / customSetId? / isUserCreated=false / sortOrder=0 / sourceJsonHash? / syncedAt=0；`displayTitle = customTitle ?: title`。

`CustomSetItem(id="", name="", sortOrder=0)`。

#### 2.7.3 `HomepageModuleFeed.kt`（584 行）的渲染规则

**① 无限流模块永远被挪到最后一个**（:开头）：

```kotlin
val isInfinite = { m: HomepageModuleUi -> m.type == Waterfall || m.type == InfiniteGrid }
val infinite = modules.firstOrNull(isInfinite)
val others   = modules.filter { !isInfinite(it) }
val processedModules = if (infinite != null) others + infinite else others
```

**这是 load-bearing 的**：只有无限流模块能无限加载，它必须排在最后，否则后面所有模块都被挤到「永远加载不完」的下方，用户永远看不到。ArkTS 侧必须照做。

**② 列数取自无限模块的 `layout_columns` 配置**：`gridColumns = 无限模块?.config?.get("layout_columns")?.toIntOrNull() ?: 2`。

**③ 骨架屏与错误态用 `AnimatedContent` 交叉淡入**（`fadeIn(tween(300)) togetherWith fadeOut(tween(300))`），`contentKey = it::class`。

**④ 错误态卡片**：`GlassCard(onClick = onErrorClick(message), containerColor = errorContainer.copy(alpha = 0.6f))` → 内部 `Row(padding 16/16, spacedBy 12.dp)`（`AppIcon(Outlined.Info, error)` + `AppText(message, error, bodySmall, weight 1f, maxLines 2)`）+ `HorizontalDivider(error.copy(alpha = 0.3f))` + `Box(fillMaxWidth, clickable { onRetryModule }, padding vertical 10.dp, 居中)` 里 `Row(spacedBy 8.dp)`（`AppIcon(Refresh, error)` + `AppText(R.string.retry, error, labelMedium)`）。

**⑤ 按类型分发**：

| `moduleUi.type` | 渲染 |
| --- | --- |
| Waterfall | `itemsIndexed` 每项 `WaterfallItem`，末尾一个 `FullLine` item 放 `LoadMoreFooter` |
| InfiniteGrid | 同上但用 `SearchBookGridItem` |
| Grid | `rows = config["layout_rows"] ?: 2`、`columns = config["layout_columns"] ?: 3`，整块放一个 `FullLine` item 里 `GridModule(columns, maxRows = rows)` |
| Banner / Card / Ranking / GridRanking | 各一个 `FullLine` item 放对应 Module |
| ButtonGroup | `ButtonGroupModule(kinds, ..., columns = config["layout_columns"] ?: 5)` |

**⑥ `ModuleHeader`（:503）**：`Row(fillMaxWidth, padding vertical 4.dp, CenterVertically)`；若 `sourceTabItems.size > 1` → `LazyRow(weight 1f, spacedBy 12.dp)` 每项 `ModuleHeaderTab(title, selected = selectedSourceTitle == source.title)`；否则单个 `ModuleHeaderTab(title, selected = true, highlightSelected = false, weight 1f)`。末尾 `onNavigate != null` 时 `SmallTonalButton(icon = ArrowForward, contentDescription = R.string.homepage_show_all)`。

**⑦ `ModuleHeaderTab`（:557）** 的颜色三分支（**必须照抄，不要简化**）：
- `selected && highlightSelected` → `primary`
- `selected` → `Color.Unspecified`（不指定颜色，跟随父级）
- 其他 → `onSurfaceVariant.copy(alpha = 0.72f)`
- `maxLines 1`；`modifier.selectable(selected, role = Role.Tab, onClick).padding(vertical 4.dp)`

**⑧ 底部内边距**：`contentPadding = adaptiveContentPadding(top = ..., bottom = if (useFloatingBottomBar || theme.enableBlur) 120.dp else 8.dp)`。**开了悬浮底栏或模糊时底部留 120.dp**，因为悬浮栏会盖住内容。

#### 2.7.4 八种模块组件签名（`homepage/modules/`）

| 文件 | 行 | 签名要点 |
| --- | --- | --- |
| `BannerModule.kt` | 112 | `BannerModule(books, onClick, onLongClick? = null, modifier, sharedTransitionScope, animatedVisibilityScope, sharedCoverKeySourceId? = null)` |
| `ButtonGroupModule.kt` | 166 | `ButtonGroupModule(kinds: List<ExploreKind>, sourceUrl, globalId, onOpenKind(sourceUrl, url, title), onRefreshKinds(globalId), modifier, icon: String? = null, columns: Int = 5, layoutConfig: String? = null)` |
| `CardModule.kt` | 152 | `CardModule(books, onClick, onLongClick?, modifier, ..., sharedCoverKeySourceId?)` |
| `GridModule.kt` | 67 | `GridModule(books, onClick, onLongClick?, modifier, columns: Int = 3, maxRows: Int? = null, ...)` |
| `GridRankingModule.kt` | 214 | `GridRankingModule(books, onClick, onLongClick?, modifier, rows: Int = 4, ...)`；内部 `GridRankingItem(rank, item, onClick, onLongClick?, ...)` |
| `RankingModule.kt` | 178 | `RankingModule(books, onClick, onLongClick?, modifier, ...)`；内部 `RankingItem(rank, book, shelfState, onClick, onLongClick?, ...)` |
| `WaterfallModule.kt` | 169 | `WaterfallItem(item: HomepageBookItemUi, onClick: () -> Unit, onLongClick?, modifier, ..., sharedCoverKey: String? = null)` |
| `SkeletonPlaceholders.kt` | 405 | 11 个骨架：`rememberShimmerBrush(:39)` / `SkeletonBox(:68, cornerRadius 8.dp)` / `WaterfallSkeletonItem(:82)` / `GridSkeletonItem(:137)` / `GridSkeletonModule(:155, columns=3, rows=2)` / `BannerSkeletonModule(:180, itemCount=6)` / `CardSkeletonItem(:202)` / `CardSkeletonModule(:232, itemCount=5)` / `RankingSkeletonModule(:249, rows=5)` / `GridRankingSkeletonModule(:299, rows=4)` / `HomepageModuleSkeleton(:349, type, modifier, columns=3, rows=2)` |

#### 2.7.5 `HomepageViewModel.kt`（1197 行）的行为清单

构造注入 9 个依赖：bookSourceRepository / gateway(HomepageModulesGateway) / homepageSettingsGateway / searchRepository / exploreBooksUseCase / saveSearchBooksUseCase / resolveBookShelfStateUseCase / addToBookshelfUseCase / resolveBookshelfConflictUseCase。

内部 14 个 StateFlow：`_bookshelf`(Set<BookShelfKey>) / `_effects`(extraBufferCapacity=8) / `conflictController` / `loadJobs`(ConcurrentHashMap<String, Job>) / `exploreSourcePartsFlow` / `_isRefreshing` / `_isManageMode` / `_configVersion` / `_moduleContentStates`(Map<String, ModuleLoadState>) / `_bookSourcesCache` / `_bookSourcePartsCache` / `_layoutConfigCache` / `_pendingEnabled` / `_pendingUserModules`。

**`loadJobs` 是「同一模块不并发加载」的实现**：每个 globalId 一个 Job，新请求先 cancel 旧的。ArkTS 侧对应做法是每个模块 id 记一个「请求代次」编号，回来时对不上就丢弃。

公开方法（行号）：loadModule(:466 private) / loadMoreModule(:584) / refreshButtonGroup(:638) / onKindUrlClick(:645) / onRefresh(:648) / retryModule(:663) / toggleManageMode(:667) / setModuleVisible(:669) / toggleSourceFilter(:688) / addCustomModule(:711) / getSourceExploreKinds(:748，**目前 return emptyList()，未实现**) / updateModule(:750) / setModuleCustomSetTitle(:785) / deleteModule(:794) / reorderJoinedModules(:803) / reorderCustomSets(:810) / getJoinedModules(:818) / getAllModulesGroupedBySource(:832) / getSourceName(:836) / assignModuleToCustomSet(:841) / syncSourceModules(:880) / getSourceModules(:884) / addButtonGroupFromKinds(:911) / addRankingFromKinds(:941) / joinModule(:1001) / uiFromModule(:1004 private) / createCustomSet(:1019) / renameCustomSet(:1023) / deleteCustomSet(:1026) / getCurrentBookShelfState(:1038) / onAddToShelf(:1047)。

### 2.8 顶栏与书源集分页（`HomeScreen.kt:390-643`）

- 顶栏：`GlassMediumFlexibleTopAppBar(title = R.string.home, subtitle = currentPageSourceName, actions = { 设置按钮; 更多按钮 })`
- 设置按钮 → `onToggleHomepageManage`（进入管理态）；更多按钮 → `showPageMenu`
- `RoundDropdownMenu` 内容：**第一项** `R.string.home_dashboard_settings` → `HomeIntent.DashboardSettingsClick`；`PillDivider`；然后 `ForEach selectedSets` 每项 `RoundDropdownMenuItem(text = source.sourceName, isSelected = index == currentPage)` → `animateScrollToPage`
- 分页：`rememberPagerState(pageCount = { selectedSets.size.coerceAtLeast(1) })`；`LaunchedEffect(pagerState)` 里 `snapshotFlow { currentPage }.distinctUntilChanged().collect { onIntent(HomeIntent.SelectSourceSet(url)) }`；反向 `LaunchedEffect(state.selectedSourceSetUrl)` 找到 index 就 `animateScrollToPage`。**双向同步，两个方向都要有。**
- `AppPullToRefresh(isRefreshing = homepageState.isRefreshing, onRefresh = onRefreshHomepage)`

### 2.9 首页模块管理面板（`HomepageModuleManageSheet.kt` 533 行 + `manage/` 6 文件 1,046 行）

`HomepageModuleManageSheet<T>(data: T?, onDismissRequest, state: HomepageManageUiState, actions: HomepageManageActions)`，内部 14 个局部状态（selectingSetUrl / browsingSourceUrl / showSourceBrowser / renameSetId / showCreateSetDialog / addDialogPrefill / editingModule / deleteConfirmId / deleteSetConfirmId / customSetTitleEdit / groupFilter / browsingDetail / browseTab / browseModuleType / selectedKindTitles / showCustomSetAddModules / showAddKindGroupDialog / tempKindGroupTitle）。

标题按状态切换（`when` 六分支）：`homepage_add_module` / 书源名 / `homepage_module_list` / `homepage_browse_source_modules` / 自定义集名 / 默认。

配套子页：`SetListPage.kt`(127) / `SetDetailPage.kt`(200) / `BrowseSourcesPage.kt`(44) / `SourceBrowseDetailPage.kt`(399) / `AddCustomModuleDialog.kt`(185) / `CustomSetAddModulesPage.kt`(91)。

**这一块（2.9）本任务不做**，挂号到 T7b。理由：它依赖书源与「发现」域的完整数据，属于「管理」而非「首页浏览」。见第四节待办账本第 15 项。

### 2.10 文案（`values-zh-rCN/strings.xml`，逐字）

| key | 中文 |
| --- | --- |
| home_recent_reading | 最近阅读 |
| home_recent_books | 最近阅读记录 |
| home_dashboard_settings | 首页组件 |
| home_no_recent_reading | 暂无阅读记录 |
| home_total_read_books | 累计阅读 |
| home_total_reading_time | 阅读时长 |
| unit_books | 本 |
| unit_hours | 小时 |
| home_today_reading_goal | 今日阅读目标 |
| home_set_goal | 设定目标 |
| home_today_goal_value | %1$d / %2$d |
| home_minutes | 分钟 |
| home_set_reading_goal | 设定阅读目标 |
| home_goal_minutes_label | 目标（分钟） |
| home_webdav_backup | WebDAV 备份 |
| home_latest_backup_value | 最近备份：%1$s |
| home_no_webdav_backup | 暂无 WebDAV 备份 |
| home_loading_webdav_backup | 正在获取备份信息… |
| home_webdav_backup_load_error | 无法获取备份信息 |
| home_webdav_restore_confirmation | 恢复 WebDAV 备份 %1$s？当前数据可能被覆盖。 |
| homepage_no_source_sets_selected | 未选择任何书源集 |
| homepage_add_module_definition | 请在书源中添加首页模块定义 |
| homepage_show_all | 显示全部 |
| homepage_quick_actions | 快捷操作 |
| homepage_load_more_failed | 加载更多失败: %1$s |

**文案必须落进 `entry/src/main/resources/base/element/string.json`，不许写成中文字面量。** 本项目现在 string.json 只有 4 条，本任务要新增至少 25 条。原因见 `docs/research/COPY-ASSETS.md`：上游 3,827 条文案是现成资产，而阅读器工程把文案写死成 4,249 条字面量，这是本项目要避免的。

---

## 三、ArkUI 能力事实（有 SDK 证据，不许质疑也不许超用）

SDK 根：`D:\Program Files\Huawei\DevEco Studio\sdk\default\openharmony\ets\component`。

### 3.1 三种列表容器怎么选

| 需求 | 用哪个 | 证据 |
| --- | --- | --- |
| 错位瀑布流（Waterfall / InfiniteGrid 模块） | `WaterFlow` | `component/water_flow.d.ts:509 columnsTemplate(value: string)`、`:554 itemConstraintSize(ConstraintSizeOptions)`、`:586 columnsGap(value: Length)`、`:599 rowsGap(value: Length)`、`:679 cachedCount(value: number)`、`:773 onReachEnd(event: () => void)` |
| 规则网格（Grid / GridRanking 模块） | `Grid` | `component/grid.d.ts:371 columnsTemplate(value: string)`、`:395 columnsTemplate(value: string \| ItemFillPolicy)` |
| 横滑轮播（Banner 模块） | `Swiper` | `component/swiper.d.ts:943 (controller?: SwiperController): SwiperAttribute`、`:1471 indicator(value: DotIndicator \| DigitIndicator \| boolean)`、`:29 declare class SwiperController` |

**`WaterFlow` 的分段能力**：`declare class WaterFlowSections`（`water_flow.d.ts:148`）配 `push(section: SectionOptions): boolean`（:195）、`update(sectionIndex: number, section: SectionOptions): boolean`（:213）、`length(): number`（:235）。`SectionOptions`（:41）字段：`itemsCount: number` / `crossCount?: number` / `onGetItemMainSizeByIndex?: GetItemMainSizeByIndex` / `columnsGap?: Dimension` / `rowsGap?: Dimension` / `margin?: Margin | Dimension`。

**用 WaterFlowSections 还是逐模块堆？** MD3 用的是 `LazyVerticalStaggeredGrid`（一个网格，每模块的 header 与内容都是 item，跨列靠 `span = FullLine`）。ArkTS 的 `WaterFlow` 没有「跨列 item」概念，所以**本任务的推荐做法**是：

- 每个模块 = 一个独立容器（`Column`），模块之间用外层 `Scroll` 串起来；只有 Waterfall/InfiniteGrid 模块内部用 `WaterFlow`。
- 代价：不能像 MD3 那样让瀑布流与别的模块在同一网格里混排。
- 这是**已知的偏离**，必须写进汇报。理由：ArkUI `WaterFlow` 无跨列 item 能力，硬做要自己算高度，属于重造轮子。

### 3.2 下拉刷新

`component/refresh.d.ts`：`RefreshInterface (value: RefreshOptions): RefreshAttribute`（:268）；`RefreshOptions`（:121）字段 `refreshing: boolean`（:134，支持 `$$` 双向绑定）、`offset?: number | string`（:150，**已废弃**）、`friction?: number | string`（:166，**已废弃**）、`promptText?: ResourceStr`（:182）、`builder?: CustomBuilder`（:204）、`refreshingContent?: ComponentContent`（:223）。
`RefreshAttribute` 方法：`onStateChange(callback: (state: RefreshStatus) => void)`（:293）、`onRefreshing(callback: () => void)`（:305）、`refreshOffset(value: number)`（:320）、`pullToRefresh(value: boolean)`（:352）、`pullDownRatio(ratio: Optional<number>)`（:400）。
`RefreshStatus`（:28）：`Inactive` / `Drag` / `OverDrag` / `Refresh` / `Done`。

**本任务只做默认指示器**（不给 `builder`），理由：MD3 的 `AppPullToRefresh` 在 M3 引擎下用 Compose 的 `PullToRefreshBox`，视觉是 M3 的；本项目要鸿蒙化，但 T7 的任务是信息架构对齐，刷新指示器视觉归 T1/后续。`promptText` 也别设，用系统默认。

### 3.3 嵌套滚动

`component/common.d.ts:25328 nestedScroll(value: NestedScrollOptions): T`；`NestedScrollOptions`（:16025）字段 `scrollForward: NestedScrollMode`、`scrollBackward: NestedScrollMode`。
`NestedScrollMode`（`component/enums.d.ts:3858`）：`SELF_ONLY` / `SELF_FIRST` / `PARENT_FIRST` / `PARALLEL`。

**这正好对应 MD3 手写的 `NestedScrollConnection`**：MD3 的 `onPreScroll`（available.y < 0 时把余量给外层）+ `onPostScroll`（available.y > 0 时把余量给外层）语义等价于 `nestedScroll({ scrollForward: NestedScrollMode.SELF_FIRST, scrollBackward: NestedScrollMode.SELF_FIRST })`。

**不要自己手写 onPreScroll/onPostScroll 逻辑**——ArkUI 没有 `NestedScrollConnection`，但有声明式的 `nestedScroll`。先试 `SELF_FIRST`，行为不对再考虑 `PARENT_FIRST` 或 `PARALLEL`。

### 3.4 横竖屏与尺寸

`component/common.d.ts:20062 onAreaChange(event: (oldValue: Area, newValue: Area) => void): T`。

**尺寸一律用 `onAreaChange` 拿父容器实测宽高，不用 `display.getDefaultDisplaySync()`**：分屏/折叠屏/自由窗口下屏幕尺寸 ≠ 可用宽度。这条与 T4 一致。

### 3.5 HDS 组件用不用

| HDS 能力 | 本任务用不用 | 理由 |
| --- | --- | --- |
| `HdsTabs` + `barFloatingStyle` | **不用** | 主壳底栏归 T1，首页不碰 |
| `HdsNavigation` 的 titleBar 材质 | **不用** | 主壳归 T2；且 MD3 首页顶栏是「随滚动折叠」的 `MediumFlexibleTopAppBar`，ArkUI 原生 `Navigation` 的 titleBar 没有折叠能力，HDS 的也没有 |
| `HdsListItemCard` | **可以用** | 书源集下拉菜单项、管理面板的模块行 |
| `HdsSnackBar` | **可以用** | 备份/恢复的提示 |
| `hdsEffect.HdsEffectBuilder` | **不用** | 首页没有需要光感的元素 |

**顶栏怎么办**：本任务**不实现折叠顶栏**，用一个固定的 `Row`（标题 + 副标题 + 两个按钮）代替。理由：ArkUI 的 `Navigation` 标题栏没有 `collapsedFraction` 那种连续折叠能力，HDS 的 `TitleBarStyleOptions.scrollEffectOpts` 只做「滚动到一定距离后切模糊」，不是连续折叠。这一项挂号到 T2 的顶栏材质探针。

### 3.6 骨架屏的闪烁动画

MD3 用 `rememberShimmerBrush`（`SkeletonPlaceholders.kt:39`）做左右扫光。ArkTS 侧做法：
- 用 `@State shimmerOffset: number` + `animateTo({ duration: 1200, curve: Curve.Linear, iterations: -1, playMode: PlayMode.Normal }, () => { this.shimmerOffset = 1 })`
- 每个骨架块用 `Stack` + 一层 `linearGradient({ angle: 90, colors: [[0x00FFFFFF, 0], [0x1AFFFFFF, this.shimmerOffset], [0x00FFFFFF, 1]] })`
- **必须能被打断**：页面离开时 `aboutToDisappear` 里停掉，不许让动画在后台跑（性能预算）。

---

## 四、待办账本（上游有、本地没有 —— 全部要做，逐条销账）

状态说明：「未做，挂号」= 本任务要做的；「不在本任务」= 明确交给别的任务书。

| # | 上游行为 | 上游位置 | 本任务状态 |
| --- | --- | --- | --- |
| 1 | `HomeUiState` 14 字段 | `home/HomeContract.kt` | 未做，挂号 |
| 2 | `HomeRecentBookUi` 7 字段 / `HomeBackupUi` 2 字段 | 同上 | 未做，挂号 |
| 3 | `HomeIntent` 19 / `HomeEffect` 6 / `HomeDialog` 2 / `HomeSheet` 3 | 同上 | 未做，挂号 |
| 4 | `HomeDashboardSection` 6 个 + `fromStorage` 的 ifEmpty 回落全开 | `domain/model/HomeDashboard.kt` | 未做，挂号 |
| 5 | `DEFAULT_DAILY_READING_GOAL_MINUTES = 30` / `MAX = 1440` / `coerceIn(1, 1440)` | 同上 + `HomeDashboardUseCase.kt` | 未做，挂号 |
| 6 | 存储键 `home_dashboard_sections` / `daily_reading_goal_minutes` | `LocalPreferences.kt:49/:56` | 未做，挂号（先落 Preferences，不接数据库） |
| 7 | `HomeDashboardUseCase.currentDate()` 的「跨零点自动刷新」 | `HomeDashboardUseCase.kt` | 未做，挂号 |
| 8 | StatisticCard（图标 20dp + 标题 bodySmall + 值 titleMediumEmphasized + 单位 weight 1f） | `HomeScreen.kt:731` | 未做，挂号 |
| 9 | RecentBookCard 全套（封面 56dp / 5:7、书名 2 行、作者 1 行、章节 marquee、进度 TextCard） | `:793` | 未做，挂号 |
| 10 | RecentReadingProgress 辉光进度条（48dp Canvas，二次衰减 + 扩散） | `:934` | 未做，挂号 |
| 11 | RecentBooksRow（LazyRow 60dp 封面 + 12dp 圆角 + 无障碍标签） | `:997` / `:1016` | 未做，挂号 |
| 12 | ReadingGoalCard + SemiCircleProgress（180° 半圆，14dp 线宽，Round cap） | `:1047` / `:1120` | 未做，挂号 |
| 13 | WebDavBackupCard 四状态文案 + 三个按钮 + 错误态重试 | `:1170` | 未做，挂号 |
| 14 | HomeDashboardSettingsSheet（6 个开关） | `:1275` | 未做，挂号 |
| 15 | 首页模块管理面板（533 行 + manage/ 6 文件 1,046 行） | `homepage/HomepageModuleManageSheet.kt` | **不在本任务**（T7b） |
| 16 | SetReadingGoal 弹窗（只收数字、1..1440、无效时按钮禁用） | `:1304` | 未做，挂号 |
| 17 | ConfirmRestore 弹窗 | `:1304` | 未做，挂号 |
| 18 | BackupOptionSheet（本地 / 网络 / 两者） | `:1362` | 未做，挂号（**只做 UI，不接真实备份**） |
| 19 | RestoreOptionSheet（本地 / 网络） | `:1362` | 未做，挂号（**只做 UI**） |
| 20 | `HomepageModuleType` 9 种 + `fromKey` | `domain/model/HomepageModels.kt` | 未做，挂号 |
| 21 | `ModuleDef.globalIdOf`（`"$setId::$sourceUrl::$key"`） | 同上 | 未做，挂号 |
| 22 | `ModuleItem` 16 字段 | 同上 | 未做，挂号 |
| 23 | `ModuleLoadState` 5 态 | `HomepageContract.kt` | 未做，挂号 |
| 24 | 无限流模块永远排最后 | `HomepageModuleFeed.kt` | 未做，挂号（**最容易漏，必须做**） |
| 25 | 列数取自无限模块的 `layout_columns`，默认 2 | 同上 | 未做，挂号 |
| 26 | 骨架屏 8 种（按模块类型）+ 扫光动画 | `SkeletonPlaceholders.kt` 405 行 | 未做，挂号 |
| 27 | 错误态卡片（errorContainer 0.6 alpha + 重试行） | `HomepageModuleFeed.kt` | 未做，挂号 |
| 28 | ModuleHeader 的 tab 切换（多排行来源时） | `:503` | 未做，挂号 |
| 29 | ModuleHeaderTab 颜色三分支 | `:557` | 未做，挂号（**不许简化成两分支**） |
| 30 | Banner 模块（横滑轮播 + 指示器） | `BannerModule.kt` 112 行 | 未做，挂号 |
| 31 | Card 模块 | `CardModule.kt` 152 行 | 未做，挂号 |
| 32 | Grid 模块（rows/columns 可配） | `GridModule.kt` 67 行 | 未做，挂号 |
| 33 | Ranking 模块（带名次 + 在架状态） | `RankingModule.kt` 178 行 | 未做，挂号 |
| 34 | GridRanking 模块 | `GridRankingModule.kt` 214 行 | 未做，挂号 |
| 35 | Waterfall 模块（错位） | `WaterfallModule.kt` 169 行 | 未做，挂号 |
| 36 | ButtonGroup 模块（分类按钮组） | `ButtonGroupModule.kt` 166 行 | 未做，挂号 |
| 37 | InfiniteGrid 模块 | 复用 Waterfall 逻辑 | 未做，挂号 |
| 38 | 加载更多页脚（isLoading / isEnd / onRetry） | `LoadMoreFooter.kt` | 未做，挂号 |
| 39 | 书源集左右分页 + 双向同步 | `HomeScreen.kt:390-643` | 未做，挂号 |
| 40 | 下拉刷新包住整页 | 同上 | 未做，挂号 |
| 41 | 外层 Scroll 与内层瀑布流的嵌套滚动 | 同上（NestedScrollConnection） | 未做，挂号 |
| 42 | 底部内边距按「悬浮底栏/模糊」给 120dp | `HomepageModuleFeed.kt` | 未做，挂号 |
| 43 | 空态文案 `homepage_no_source_sets_selected` / `homepage_add_module_definition` | 同上 | 未做，挂号 |
| 44 | 顶栏副标题显示当前书源集名 | `HomeScreen.kt` | 未做，挂号 |
| 45 | 顶栏两个按钮（设置 → 管理态；更多 → 菜单） | 同上 | 未做，挂号（**菜单内容本任务只放「首页组件」一项 + 书源集列表**） |
| 46 | 文案落 string.json（≥25 条） | `values-zh-rCN/strings.xml` | 未做，挂号 |
| 47 | 无障碍标签 `bookAccessibilityLabel(name, author)` | `HomeScreen.kt:1428` | 未做，挂号 |
| 48 | `getSourceExploreKinds` 在 MD3 里也是空实现 | `HomepageViewModel.kt:748` | **上游也没做，不挂号**（记录在案，避免后人以为漏了） |

**账本共 48 项，本任务做 47 项，第 15 项交 T7b，第 48 项上游自己也没做。**

---

## 五、实现规格

### 5.1 文件清单（本任务要碰的全部文件）

| 动作 | 文件 | 现在 | 目标 |
| --- | --- | --- | --- |
| **改写** | `entry/src/main/ets/model/HomeView.ets` | 27 行，5 种假类型 | 重写为 MD3 的完整类型层（见 5.2） |
| **改写** | `entry/src/main/ets/mock/MockHome.ets` | 31 行，3 个模块 | 重写为覆盖 9 种模块类型的最小 mock（见 5.3） |
| **新建** | `entry/src/main/ets/components/home/StatisticCard.ets` | 无 | 见 5.4.1 |
| **新建** | `entry/src/main/ets/components/home/RecentBookCard.ets` | 无 | 见 5.4.2（含 RecentReadingProgress） |
| **新建** | `entry/src/main/ets/components/home/RecentBooksRow.ets` | 无 | 见 5.4.3 |
| **新建** | `entry/src/main/ets/components/home/ReadingGoalCard.ets` | 无 | 见 5.4.4（含 SemiCircleProgress） |
| **新建** | `entry/src/main/ets/components/home/WebDavBackupCard.ets` | 无 | 见 5.4.5 |
| **新建** | `entry/src/main/ets/components/home/ModuleHeader.ets` | 无 | 见 5.4.6 |
| **新建** | `entry/src/main/ets/components/home/ModuleSkeleton.ets` | 无 | 见 5.4.7（8 种骨架 + 扫光） |
| **新建** | `entry/src/main/ets/components/home/modules/BannerModule.ets` | 无 | 见 5.4.8 |
| **新建** | `entry/src/main/ets/components/home/modules/CardModule.ets` | 无 | 见 5.4.9 |
| **新建** | `entry/src/main/ets/components/home/modules/GridModule.ets` | 无 | 见 5.4.10 |
| **新建** | `entry/src/main/ets/components/home/modules/RankingModule.ets` | 无 | 见 5.4.11 |
| **新建** | `entry/src/main/ets/components/home/modules/GridRankingModule.ets` | 无 | 见 5.4.12 |
| **新建** | `entry/src/main/ets/components/home/modules/WaterfallModule.ets` | 无 | 见 5.4.13 |
| **新建** | `entry/src/main/ets/components/home/modules/ButtonGroupModule.ets` | 无 | 见 5.4.14 |
| **新建** | `entry/src/main/ets/components/home/LoadMoreFooter.ets` | 无 | 见 5.4.15 |
| **改写** | `entry/src/main/ets/pages/HomePage.ets` | 69 行 | 重写为双层结构（见 5.5） |
| **改写** | `entry/src/main/resources/base/element/string.json` | 4 条 | 新增 ≥25 条（见 5.6） |
| **不改** | `entry/src/main/ets/theme/Tokens.ets` | 84 行 | **不加任何新 token**（见 5.7） |
| **不改** | `entry/src/main/ets/pages/Index.ets` | 98 行 | 主壳归 T1/T2 |
| **不改** | 其余四个 tab 页、8 个现有组件、其余 mock/model | — | 一行不动 |

### 5.2 `model/HomeView.ets` 重写

**现在的内容是错的**：`export type HomeModuleType = 'recentReading' | 'continueReading' | 'recommend' | 'update' | 'category'` —— 这 5 个值和 MD3 的 9 种 `HomepageModuleType` 完全对不上（MD3 是 banner / ranking / gridRanking / grid / card / infiniteGrid / buttonGroup / waterfall / unknown）。必须整体替换。

新文件结构（全部用 `export interface` / `export enum`，不用 `type` 别名做联合）：

```typescript
// 首页仪表盘状态（对齐 MD3 HomeUiState，14 字段）
export interface HomeRecentBookView {
  bookUrl?: string;
  name: string;
  author: string;
  origin?: string;
  coverPath?: string;
  chapterTitle?: string;
  chapterProgress?: number;   // 0..1
}

export interface HomeBackupView {
  name: string;
  lastModify: number;         // epoch millis
}

export interface HomeDashboardState {
  totalReadBooks: number;
  totalReadTimeMillis: number;
  todayReadTimeMillis: number;
  dailyGoalMinutes: number;
  recentBook?: HomeRecentBookView;
  recentBooks: HomeRecentBookView[];
  selectedSourceSetUrl?: string;
  visibleSections: HomeDashboardSection[];
  latestBackup?: HomeBackupView;
  isBackupLoading: boolean;
  isBackupLoadError: boolean;
  isBackupActionRunning: boolean;
}

// 6 个可显隐 section，storageValue 必须逐字一致
export enum HomeDashboardSection {
  RECENT_BOOK = 'recent_book',
  TOTAL_READ_BOOKS = 'total_read_books',
  TOTAL_READ_TIME = 'total_read_time',
  RECENT_BOOKS = 'recent_books',
  DAILY_GOAL = 'daily_goal',
  WEBDAV_BACKUP = 'webdav_backup',
}

// 9 种模块类型，key 必须逐字一致
export enum HomepageModuleType {
  BANNER = 'banner',
  RANKING = 'ranking',
  GRID_RANKING = 'gridRanking',
  GRID = 'grid',
  CARD = 'card',
  INFINITE_GRID = 'infiniteGrid',
  BUTTON_GROUP = 'buttonGroup',
  WATERFALL = 'waterfall',
  UNKNOWN = '',
}
```

**`HomeDashboardSection` 的 `storageValue` 必须是那 6 个字符串**（`recent_book` / `total_read_books` / `total_read_time` / `recent_books` / `daily_goal` / `webdav_backup`），因为它们要落进 Preferences，与 MD3 的存储值必须能互通（将来接后端时）。

**模块与加载态**：

```typescript
export interface HomepageBookItemView {
  book: BookView;              // 复用现有 model/BookView.ets
  shelfState: number;          // 0 = 不在架，其余见 T3 的 BookShelfState
}

export interface HomepageModuleView {
  sourceUrl: string;
  setName: string;
  globalId: string;
  type: HomepageModuleType;
  title: string;
  exploreUrl?: string;
  customSetId?: string;
  layoutConfig?: string;
  config: Map<string, string>;
}

// 加载态用带 tag 的联合（ArkTS 没有 sealed，用可辨识联合）
export type ModuleLoadStateKind = 'loading' | 'loaded' | 'buttons' | 'rankings' | 'error';

export interface ModuleLoadStateView {
  kind: ModuleLoadStateKind;
  books?: HomepageBookItemView[];
  hasMore?: boolean;
  isLoadingMore?: boolean;
  page?: number;
  kinds?: ExploreKindView[];
  rankings?: HomepageRankingSourceView[];
  message?: string;
}

export interface ExploreKindView { title: string; url: string; }
export interface HomepageRankingSourceView { title: string; url?: string; state: ModuleLoadStateView; }

export interface HomepageState {
  modules: HomepageModuleView[];
  isManageMode: boolean;
  isRefreshing: boolean;
}
```

**为什么用 `kind` 字段做可辨识联合**：ArkTS 不支持 Kotlin 的 `sealed interface`，也不支持 TS 的字面量类型收窄（`state.kind === 'loaded'` 之后自动收窄 `books` 非空）。所以每个分支的字段都必须是可选的，**读的时候必须自己判空**。这是 ArkTS 的限制，不是设计选择，汇报里要写。

**`globalId` 的生成规则必须照抄**（`HomepageModels.kt` 的 `ModuleDef.globalIdOf`）：

```typescript
export function globalIdOf(sourceUrl: string, key: string, setId?: string): string {
  const targetSetId = setId !== undefined ? setId : 'src_' + sourceUrl;
  return targetSetId + '::' + sourceUrl + '::' + key;
}
```

**注意 `setId` 缺省时不是空串，是 `'src_' + sourceUrl`。** 这一条错了会导致同一模块在不同书源集下的 id 冲突。

### 5.3 `mock/MockHome.ets` 重写

现在只有 3 个模块（继续阅读 / 最近更新 / 最近阅读）。重写为**覆盖 9 种模块类型各一个**的最小 mock，让 8 个模块组件都能在页面上被看到：

- `MOCK_DASHBOARD: HomeDashboardState` —— totalReadBooks 37、totalReadTimeMillis 4.2 小时、todayReadTimeMillis 18 分钟、dailyGoalMinutes 30、recentBook 一本、recentBooks 5 本、visibleSections 全 6 个、latestBackup `{ name: 'backup-2026-11-20.zip', lastModify: ... }`
- `MOCK_MODULES: HomepageModuleView[]` —— 9 项，按 `banner → card → grid → ranking → gridRanking → buttonGroup → waterfall` 的顺序，**waterfall 必须放最后一项**（照 2.7.3 的规则，让「无限流排最后」这条在 mock 里就能看出来）
- `MOCK_MODULE_STATES: Map<string, ModuleLoadStateView>` —— 每个 globalId 一个 state；其中 **至少留一个 loading 态、一个 error 态**，否则骨架屏和错误卡片永远看不到

**mock 数据必须复用现有 `MOCK_BOOKS`**（`mock/MockBooks.ets`），不要新造书。理由：现有 5 个 mock 文件共用一套书数据，新造会让两处对不上。

### 5.4 `components/home/` 下的组件

**通用纪律**（全部组件适用）：
1. 每个组件一个文件，一个 `@Component`，`export struct`。
2. 入参一律 `@Prop`（简单值）或 `@ObjectLink`/`@Prop` + interface（复杂对象）。**不要 `@State` 接外部数据**。
3. 颜色一律取 `Palette.*`（`theme/Tokens.ets` 已有 7 个），尺寸一律取 `Spacing.*` / `Radius.*` / `FontSize.*`。**不许写魔法数字**——除非上游就是魔法数字（如辉光进度条的 0.18 / 48dp），此时在注释里写「上游 HomeScreen.kt:934 硬编码」。
4. 文案一律 `$r('app.string.xxx')`，**不许中文字面量**。
5. 可点击元素一律 `constraintSize({ minHeight: MIN_TOUCH_TARGET })`。

#### 5.4.1 `StatisticCard.ets`

对应 `HomeScreen.kt:731`。

```typescript
@Component
export struct StatisticCard {
  @Prop icon: Resource = $r('sys.symbol.leaderboard');   // 上游用 Icons.Default.Leaderboard / AccessTime
  @Prop title: ResourceStr = '';
  @Prop value: string = '';
  @Prop unit: ResourceStr = '';
  onCardClick: () => void = () => {};

  build() {
    Column() {
      Row({ space: Spacing.M }) {
        SymbolGlyph(this.icon).fontSize(20).fontColor([Palette.ACCENT])
        Column({ space: Spacing.XS }) {
          Text(this.title).fontSize(FontSize.BODY_S).fontColor(Palette.TEXT_SECONDARY)
          Row() {
            Text(this.value).fontSize(FontSize.BODY).fontWeight(FontWeight.Medium)
              .fontColor(Palette.TEXT).maxLines(1)
            Text(this.unit).fontSize(FontSize.BODY_S).fontColor(Palette.TEXT_SECONDARY)
              .layoutWeight(1).padding({ left: 2 })
          }.alignItems(VerticalAlign.Bottom)
        }.layoutWeight(1).alignItems(HorizontalAlign.Start)
      }
      .padding({ left: Spacing.L, right: Spacing.L, top: 10, bottom: 8 })
      .width('100%')
    }
    .backgroundColor(Palette.SURFACE)
    .borderRadius(Radius.L)
    .constraintSize({ minHeight: MIN_TOUCH_TARGET })
    .onClick(() => this.onCardClick())
  }
}
```

**上游细节**：值的 `maxLines 1` + `basicMarquee`（数字太长时跑马灯）；单位 `weight 1f` 是为了把剩余宽度吃掉、让值靠左。ArkTS 侧 `maxLines(1)` + `textOverflow({ overflow: TextOverflow.Ellipsis })` 即可，**不要用 marquee**（ArkUI 没有对应能力，且数字本来不该滚动）。

#### 5.4.2 `RecentBookCard.ets`（含 `RecentReadingProgress`）

对应 `HomeScreen.kt:793`（卡片）+ `:934`（辉光进度条）。

**卡片结构**：
- 外层 `Stack({ alignContent: Alignment.Bottom })`
- 若有 `chapterProgress` → 底部贴 `RecentReadingProgress`（`width('100%')`）
- 内层 `Column({ space: 10 })`，padding `{ left: 16, right: 16, top: 16, bottom: 14 }`：
  1. `Row({ space: 10 })`：`SymbolGlyph(sys.symbol.book)` 20 + `Text('home_recent_reading')` `titleMediumEmphasized`
  2. 书名空时：`Row` `width('100%')` `height(96)` 居中 → `Text('home_no_recent_reading')`
  3. 否则 `Row({ space: 14 })`：
     - `BookCover` `width(56)` `aspectRatio(5/7)`
     - `Column({ space: 6 })` `layoutWeight(1)`：书名（2 行省略）→ 作者（1 行）→ 章节行

**章节行**：`Row({ space: 6 })` = 章节名（`layoutWeight(1)`，`maxLines(1)` 省略）+ 进度徽标（`Text(percent + '%')`，背景 `secondaryContainer`、文字 `onSecondaryContainer`、`borderRadius(6)`、`padding({ left: 6, right: 6, top: 2, bottom: 2 })`）。

**`RecentReadingProgress` 的辉光算法（必须逐行照抄，这是上游最讲究的一段）**：

```typescript
// 上游 HomeScreen.kt:934 RecentReadingProgress
// 参数：progress 0..1
private readonly BAR_HEIGHT: number = 3;      // 3.dp
private readonly GLOW_MAX_DIFFUSION: number = 48; // 48.dp
private readonly GLOW_MAX_ALPHA: number = 0.18;
private readonly TRACK_ALPHA: number = 0.10;

build() {
  Canvas(this.ctx)
    .width('100%')
    .height(48)
    .onReady(() => {
      const w = this.ctx.width;
      const h = this.ctx.height;
      const barH = this.BAR_HEIGHT;
      const glowH = h - barH;
      const stripH = 1;                        // 1.dp.coerceAtLeast(1f)
      const progressW = w * this.progress;
      // 上半部：48 条 1dp 横带叠出来的辉光
      for (let y = 0; y < glowH; y += stripH) {
        const fromTop = Math.min(1, Math.max(0, y / glowH));
        const alpha = this.GLOW_MAX_ALPHA * fromTop * fromTop;   // 二次衰减
        const diffusion = this.GLOW_MAX_DIFFUSION * (1 - fromTop);
        const fadeStart = progressW - diffusion * 0.15;
        const fadeEnd = progressW + diffusion;
        this.ctx.createLinearGradient(fadeStart, 0, fadeEnd, 0);
        this.ctx.addColorStop(0, 'rgba(...,' + alpha + ')');
        this.ctx.addColorStop(1, 'rgba(...,0)');
        this.ctx.fillStyle = /* gradient */;
        this.ctx.fillRect(0, y, fadeEnd, stripH);
      }
      // 底部：3dp 轨道 + 进度段
      this.ctx.fillStyle = /* onSurface @ 0.10 */;
      this.ctx.fillRect(0, glowH, w, barH);
      this.ctx.fillStyle = /* primary */;
      this.ctx.fillRect(0, glowH, progressW, barH);
    })
}
```

**三个必须照抄的点**：
1. **二次衰减** `alpha = 0.18 * fromTop * fromTop` —— 不是线性。线性会让辉光看起来像一块实心色块。
2. **扩散宽度** `diffusion = 48 * (1 - fromTop)` —— 越靠上扩散越宽（底部最窄、顶部最宽），这才是「光晕」而不是「渐隐条」。
3. **渐变起点偏移** `fadeStart = progressW - diffusion * 0.15` —— 起点要往左偏一点点，否则进度条边缘会有硬切。

**动画**：上游用 `animateFloatAsState`。ArkTS 侧用 `@State displayProgress: number` + `animateTo({ duration: Motion.FULL, curve: Curve.EaseOut }, () => { this.displayProgress = this.progress })` 在 `aboutToAppear` 里触发。

#### 5.4.3 `RecentBooksRow.ets`

对应 `HomeScreen.kt:997` + `:1016`。

- `List({ space: 8 })` + `.listDirection(Axis.Horizontal)` + `.scrollBar(BarState.Off)`
- 每项：`Column` `width(60)` `aspectRatio(5/7)` `borderRadius(12)` `clip(true)` → `BookCover`
- `accessibilityGroup(true)` + `accessibilityText(name + (author 空 ? '' : '，' + author))`
- **上游没有文字**，只有封面。不要自作主张加书名。

#### 5.4.4 `ReadingGoalCard.ets`（含 `SemiCircleProgress`）

对应 `HomeScreen.kt:1047` + `:1120`。

- 外层卡片，`Column({ space: 8 })` 居中，padding 16
- 头部 `Row({ space: 10 })`：`SymbolGlyph(sys.symbol.target)` + 标题 + `Blank()` + 编辑按钮（`SymbolGlyph(sys.symbol.square_and_pencil)`，`accessibilityText('home_set_goal')`）
- 中部 `SemiCircleProgress`：`width(240)` `aspectRatio(2)`（**2:1 = 半圆**），padding vertical 8
- 圆心内容：`Column` 居中 = `Text('home_today_goal_value')`（`headlineSmall`、Bold）+ `Text('home_minutes')`（`bodySmall`、次要色）

**`SemiCircleProgress` 的绘制**：

```typescript
// 上游 HomeScreen.kt:1120
const strokeW = 14;                    // 14.dp
const arcSize = w - strokeW;           // 半径区域
const left = strokeW / 2;
const top = strokeW / 2;
// 轨道：180° 起，扫 180°
ctx.beginPath();
ctx.arc(w / 2, top + arcSize / 2, arcSize / 2, Math.PI, 0, false);  // 上半圆
ctx.lineWidth = strokeW;
ctx.lineCap = 'round';
ctx.strokeStyle = /* surfaceContainerHighest */;
ctx.stroke();
// 进度：同样起点，扫 180 * progress
ctx.beginPath();
ctx.arc(w / 2, top + arcSize / 2, arcSize / 2, Math.PI, Math.PI + Math.PI * progress, false);
ctx.strokeStyle = /* primary */;
ctx.stroke();
```

**注意**：上游 `drawArc(startAngle = 180f, sweepAngle = 180f, useCenter = false)` 在 Compose 里角度是顺时针从 3 点钟方向起算，所以 180° 是左边、扫到右边，画的是**上半圆**。ArkUI Canvas 的 `arc` 用的是弧度 + 逆时针/顺时针标志，**换算要小心**：`Math.PI` 到 `2*Math.PI`（`anticlockwise = false`）在 ArkUI 里是下半圆；上半圆要用 `Math.PI` 到 `0` 且 `anticlockwise = true`，或者直接 `Math.PI` 到 `2*Math.PI` 再 `translate` 翻转。**这一处必须在真机/模拟器上目视确认是上半圆不是下半圆**，写错了会得到一个倒挂的仪表。

#### 5.4.5 `WebDavBackupCard.ets`

对应 `HomeScreen.kt:1170`。**四种文案状态**（顺序不能错）：

| 条件 | 文案 key | 颜色 |
| --- | --- | --- |
| `isBackupLoading` | `home_loading_webdav_backup` | 次要 |
| `latestBackup != null` | `home_latest_backup_value`（参数 = 格式化时间） | 次要 |
| `isBackupLoadError` | `home_webdav_backup_load_error` | **error 色** |
| 其他 | `home_no_webdav_backup` | 次要 |

- 头部 `Row({ space: 10 })`：`SymbolGlyph(sys.symbol.cloud)`（偏移 y 1）+ `Column`（标题 + 上面那个状态文案）+ 右侧 `LoadingProgress`（24，仅 `isLoading || isActionRunning` 时）
- 底部：`isLoadError && !isLoading` → 一个全宽重试按钮；否则 `Row({ space: 8 })` 三个等宽按钮（备份 / 恢复 / 设置），`enabled(!isActionRunning)`
- **本任务不接真实 WebDAV**：三个按钮点了只改 mock 状态（`isBackupActionRunning` 置 true 再 1 秒后置 false），并弹一个 SnackBar 说「未接后端」。这是**明确的降级**，必须写进汇报。

#### 5.4.6 `ModuleHeader.ets`

对应 `HomepageModuleFeed.kt:503` + `:557`。

- `Row` `width('100%')` padding vertical 4，垂直居中
- `sourceTabs.length > 1` → 横向 `List`（`layoutWeight(1)`，space 12），每项一个 tab；否则单个 tab（`highlightSelected = false`）
- 末尾 `onNavigate` 存在时：小号 tonal 按钮 + `SymbolGlyph(sys.symbol.arrow_right)` + `accessibilityText('homepage_show_all')`

**tab 颜色三分支（必须三条，不许简化）**：

```typescript
private tabColor(selected: boolean, highlight: boolean): ResourceColor {
  if (selected && highlight) { return Palette.ACCENT; }
  if (selected) { return Palette.TEXT; }        // 上游是 Color.Unspecified，即跟随父级
  return Palette.TEXT_SECONDARY;                // 上游是 onSurfaceVariant.copy(alpha = 0.72f)
}
```

**上游用 `Color.Unspecified` 是有意的**：它让「选中但不高亮」的 tab 跟随父级文字颜色（在深色模式下就是白），而不是被钉死成某个色。ArkTS 侧等价做法是 `Palette.TEXT`（主文字色），**不要写成 `Palette.ACCENT`**——那就变成两条分支了。

第三个分支的 `alpha 0.72` 在 ArkTS 里要用 `Palette.TEXT_SECONDARY` 本身（它已经是次要色），或者显式 `'#B8' + 颜色`。**不要叠加两层透明度**（既用次要色又乘 0.72，会变得几乎看不见）。

#### 5.4.7 `ModuleSkeleton.ets`

对应 `SkeletonPlaceholders.kt`（405 行，11 个函数）。本任务要 8 个：

| 上游 | ArkTS |
| --- | --- |
| `SkeletonBox(cornerRadius = 8.dp)` | 基础块，圆角 `Radius.S` |
| `WaterfallSkeletonItem` | 封面 + 两行文字 |
| `GridSkeletonItem` | 方形封面 |
| `GridSkeletonModule(columns=3, rows=2)` | `Grid` 3 列 2 行 |
| `BannerSkeletonModule(itemCount=6)` | 横向 6 个卡片 |
| `CardSkeletonModule(itemCount=5)` | 纵向 5 个横卡 |
| `RankingSkeletonModule(rows=5)` | 5 行（序号 + 封面 + 两行字） |
| `GridRankingSkeletonModule(rows=4)` | 4 行两列 |
| `HomepageModuleSkeleton(type, columns, rows)` | **按 type 分发到上面 7 个之一** |

**扫光动画**：

```typescript
@State shimmer: number = 0;

aboutToAppear(): void {
  animateTo({
    duration: 1200, curve: Curve.Linear, iterations: -1, playMode: PlayMode.Normal
  }, () => { this.shimmer = 1; });
}

aboutToDisappear(): void {
  // 必须能停：页面离开时把动画收掉，不让它在后台跑
  this.shimmer = 0;
}
```

每个骨架块叠一层 `linearGradient`，高光位置跟 `shimmer` 走。**`aboutToDisappear` 里必须处理**——这是性能预算要求，不是可选项。

#### 5.4.8–5.4.14 七个模块组件

| 组件 | 上游行数 | 关键规格 |
| --- | --- | --- |
| `BannerModule.ets` | 112 | `Swiper` + `indicator(new DotIndicator())`；每页一个封面 + 书名；`loop(true)` + `autoPlay(false)`（上游不自动播） |
| `CardModule.ets` | 152 | 纵向列表，每行：封面 56×5/7 + 书名 + 作者 + 简介（若有） |
| `GridModule.ets` | 67 | `Grid` `columnsTemplate('1fr '.repeat(columns).trim())`；`maxRows` 给了就 `height(rowH * maxRows + gap * (maxRows-1))` 并 `scrollBar(Off)` |
| `RankingModule.ets` | 178 | 5 行：序号（1/2/3 用强调色，其余次要色）+ 封面 + 书名 + 作者；`shelfState` 影响角标 |
| `GridRankingModule.ets` | 214 | `Grid` 两列，每项：序号徽标压在封面左上 + 书名 1 行 |
| `WaterfallModule.ets` | 169 | `WaterFlow` + `columnsTemplate('1fr 1fr')` + `columnsGap(12)` + `rowsGap(12)` + `onReachEnd` → 触发加载更多；每项封面高度不等（按 `layoutConfig` 或书对象里的宽高比） |
| `ButtonGroupModule.ets` | 166 | `Grid` `columns = config['layout_columns'] ?? 5`；每项一个按钮（图标 + 标题）；点击 → `onKindUrlClick` |

**`InfiniteGrid` 模块复用 `WaterfallModule` 的实现**，只是每项封面用 `SearchBookGridItem` 那种「方图 + 两行字」而非不等高。**不要新建第三个文件**，加一个 `isInfiniteGrid: boolean` 入参分支即可。

**`Waterfall` 的列数**：MD3 的列数来自**无限模块**的 `layout_columns`（默认 2），不是每个模块自己配。所以 `columnsTemplate` 由父组件传下来，组件内不硬编码。

#### 5.4.15 `LoadMoreFooter.ets`

对应 `LoadMoreFooter.kt`。三态：
- `isLoadingMore` → `LoadingProgress` + 文案
- `!hasMore` → 「没有更多了」
- 出错 → 文案 + 重试按钮

文案本任务用三条新 string（`homepage_load_more_failed` 已有，另两条要新增，见 5.6）。

### 5.5 `pages/HomePage.ets` 重写

**现在 69 行，重写后预计 300–400 行。** 结构：

```typescript
@Entry
@Component
export struct HomePage {
  @State dashboard: HomeDashboardState = MOCK_DASHBOARD;
  @State modules: HomepageModuleView[] = MOCK_MODULES;
  @State moduleStates: Map<string, ModuleLoadStateView> = MOCK_MODULE_STATES;
  @State isRefreshing: boolean = false;
  @State currentSetIndex: number = 0;
  @State showDashboardSettings: boolean = false;
  @State showGoalDialog: boolean = false;
  @State goalInput: string = '';
  @State viewportWidth: number = 0;

  build() {
    Column() {
      this.topBar()                       // 固定 Row，不折叠
      Refresh({ refreshing: $$this.isRefreshing }) {
        Scroll(this.outerScroller) {
          Column({ space: 12 }) {
            if (this.hasVisibleDashboard()) { this.dashboardSection() }
            this.feedSection()            // 书源集分页 + 模块列表
            Blank().height(120)           // 悬浮底栏留白
          }
          .padding({ left: 16, right: 16 })
        }
        .scrollBar(BarState.Off)
        .nestedScroll({ scrollForward: NestedScrollMode.SELF_FIRST,
                        scrollBackward: NestedScrollMode.SELF_FIRST })
      }
      .onRefreshing(() => this.doRefresh())
    }
    .backgroundColor(Palette.BACKGROUND)
    .onAreaChange((_o, n) => { this.viewportWidth = Number(n.width); })
  }
}
```

**五个必须注意的点**：

1. **`Refresh` 只包 `Scroll`，不包顶栏。** 上游 `AppPullToRefresh` 也是这么做的（`HomeScreen.kt` 里顶栏在 `AppScaffold` 层，Refresh 在内容层）。包住顶栏的话下拉时顶栏会跟着下移。
2. **`Blank().height(120)` 不能省。** 主壳有悬浮底栏时，最后一行会被盖住。
3. **`nestedScroll` 给 `SELF_FIRST`**（见 3.3）。给错了表现为：瀑布流滚到底之后外层不跟着滚，或者反过来外层先滚。
4. **顶栏不折叠**（见 3.5）。就是 `Row`：`Text('首页')` + `Text(当前书源集名)`（次要色、小字）+ `Blank()` + 两个按钮。
5. **书源集分页用 `Swiper`**，`loop(false)` + `indicator(false)`，`onChange` 里同步 `currentSetIndex`。

**仪表盘 section 的显隐**：`visibleSections` 里有哪个就渲染哪个，顺序固定为 recentBook → (totalReadBooks, totalReadTime) 同一行 → recentBooks → dailyGoal → webdavBackup。**顺序不许按 `visibleSections` 数组顺序排**——上游是 `if (section in visibleSections)` 五个固定位置，数组只决定显隐不决定顺序。

**两个弹窗**：
- 目标设置：`CustomDialogController` + `TextInput` `type(InputType.Number)`；`isGoalValid = input 非空 && 1 <= n <= 1440`，无效时确认按钮 `enabled(false)`
- 恢复确认：纯文案 + 确认/取消

### 5.6 `string.json` 新增条目

现有 4 条。新增 **27 条**（含 2 条本任务自造、上游没有的：加载中 / 没有更多）：

```json
{ "name": "home_recent_reading",        "value": "最近阅读" },
{ "name": "home_recent_books",          "value": "最近阅读记录" },
{ "name": "home_dashboard_settings",    "value": "首页组件" },
{ "name": "home_no_recent_reading",     "value": "暂无阅读记录" },
{ "name": "home_total_read_books",      "value": "累计阅读" },
{ "name": "home_total_reading_time",    "value": "阅读时长" },
{ "name": "unit_books",                 "value": "本" },
{ "name": "unit_hours",                 "value": "小时" },
{ "name": "home_today_reading_goal",    "value": "今日阅读目标" },
{ "name": "home_set_goal",              "value": "设定目标" },
{ "name": "home_today_goal_value",      "value": "%1$d / %2$d" },
{ "name": "home_minutes",               "value": "分钟" },
{ "name": "home_set_reading_goal",      "value": "设定阅读目标" },
{ "name": "home_goal_minutes_label",    "value": "目标（分钟）" },
{ "name": "home_webdav_backup",         "value": "WebDAV 备份" },
{ "name": "home_latest_backup_value",   "value": "最近备份：%1$s" },
{ "name": "home_no_webdav_backup",      "value": "暂无 WebDAV 备份" },
{ "name": "home_loading_webdav_backup", "value": "正在获取备份信息…" },
{ "name": "home_webdav_backup_load_error", "value": "无法获取备份信息" },
{ "name": "home_webdav_restore_confirmation", "value": "恢复 WebDAV 备份 %1$s？当前数据可能被覆盖。" },
{ "name": "homepage_no_source_sets_selected", "value": "未选择任何书源集" },
{ "name": "homepage_add_module_definition",   "value": "请在书源中添加首页模块定义" },
{ "name": "homepage_show_all",               "value": "显示全部" },
{ "name": "homepage_load_more_failed",       "value": "加载更多失败: %1$s" },
{ "name": "homepage_loading_more",           "value": "正在加载…" },
{ "name": "homepage_no_more",                "value": "没有更多了" },
{ "name": "common_confirm",                  "value": "确定" }
```

**`home_today_goal_value` 是 `%1$d / %2$d`（两个整数占位）**，不是「18/30 分钟」整串。ArkTS 侧用 `$r('app.string.home_today_goal_value', today, goal)`。**如果 ArkTS 的 `$r` 不支持双参数格式化**（需要验证），就退回 `today + ' / ' + goal` 拼接并在注释里写明「上游是带格式的 string，ArkTS 侧降级为拼接」。

### 5.7 不许动的东西

1. **`theme/Tokens.ets` 不加任何新 token。** 现有 8 组 token 够用；不够就说明规格写错了，回来改规格，不要扩 token。理由：Token 层是全工程共用的，为单个页面加 token 会污染设计基线。
2. **五个 tab 页里除 `HomePage.ets` 之外一行不改。**
3. **`mock/MockBooks.ets` 不改**（`MockHome` 引用它）。
4. **`Index.ets` 不改**（主壳归 T1/T2）。
5. **不新建 `util/` 下的工具文件**，除非是「时间格式化」这种确实要复用的（届时加一个 `util/DateFormat.ets`，并在汇报里说明）。

---

## 六、验收判据（逐条可勾，勾不上就是没做完）

| # | 判据 | 怎么验 |
| --- | --- | --- |
| 1 | `model/HomeView.ets` 里 `HomepageModuleType` 是 9 个枚举值，key 与 MD3 逐字一致（`banner`/`ranking`/`gridRanking`/`grid`/`card`/`infiniteGrid`/`buttonGroup`/`waterfall`/`''`） | 打开文件对照本文 2.7.2 的 Kotlin 原文 |
| 2 | `HomeDashboardSection` 6 个枚举值的字符串与 MD3 的 `storageValue` 逐字一致 | 同上，对照 2.3 |
| 3 | `globalIdOf(sourceUrl, key)` 缺 `setId` 时返回 `'src_' + sourceUrl + '::' + sourceUrl + '::' + key` | 写一个临时用例打印，或直接在 mock 里目视检查 globalId 字段 |
| 4 | `HomeDashboardState` 字段数 = 12（上游 14 字段减去 `activeDialog`/`activeSheet` 两个 UI 状态，因为 ArkTS 侧用 `@State` 单独管） | 数一遍 |
| 5 | 6 张卡片在页面上一一出现且顺序为 最近阅读 → 累计阅读/阅读时长 → 最近阅读记录 → 今日目标 → WebDAV 备份 | 上机截图 |
| 6 | 关掉某个 section 后（改 mock 的 `visibleSections`）该卡片消失、**其余卡片顺序不变** | 改 mock 重编，截图对比 |
| 7 | 辉光进度条是「二次衰减 + 上宽下窄扩散」，不是一条实心渐隐条 | 放大截图看进度条右端：应该越往上越虚、越往右越宽 |
| 8 | 半圆进度条是**上半圆**（开口朝下），不是下半圆 | 上机目视；这条最容易做反 |
| 9 | WebDAV 卡四种状态文案按 加载中 → 有备份 → 加载失败 → 无备份 的优先级正确切换 | 改 mock 里三个 boolean 各试一次 |
| 10 | 9 种模块类型在 mock 里都能被渲染出来（含 loading 态与 error 态各至少一个） | 上机滚动截图，逐种点认 |
| 11 | **waterfall / infiniteGrid 模块永远排在最后一项**，即使 mock 数组里它不是最后 | 故意把 waterfall 放在 mock 数组第一位，重编看它是否被挪到末尾 |
| 12 | 骨架屏在 loading 态出现且**扫光动画在跑**；离开页面后不再跑 | 上机看动画；再用 DevEco Profiler 或日志确认 `aboutToDisappear` 被调到 |
| 13 | 错误态卡片有 errorContainer 底色 + 两行文案 + 重试行 | 上机截图 |
| 14 | ModuleHeader 的 tab 在只有 1 个来源时不显示 tab 行（只显示标题）；多个来源时可横滑切换 | 改 mock 试两种 |
| 15 | ModuleHeaderTab 未选中态是次要色，选中态是主文字色，选中且高亮才是强调色 | 上机截图对比三态 |
| 16 | 下拉刷新只让内容下移，顶栏不动 | 上机拉一下 |
| 17 | 瀑布流滚到底之后，外层页面继续跟着滚（嵌套滚动生效） | 上机滚到底部继续滚 |
| 18 | 页面底部有 120vp 留白，最后一行不被底栏盖住 | 滚到底截图 |
| 19 | 书源集分页可左右滑，顶栏副标题跟着变 | 上机滑 |
| 20 | 目标设置弹窗：输入 `0` 或 `1441` 时确认按钮禁用；输入 `30` 时可点 | 上机 |
| 21 | 所有文案都来自 `string.json`，`pages/HomePage.ets` 与 `components/home/` 下**零中文字面量** | `grep -rn "'[^']*[\u4e00-\u9fa5]" entry/src/main/ets/components/home entry/src/main/ets/pages/HomePage.ets` 应为 0 命中（注释除外） |
| 22 | `string.json` 至少 27 条新增，且 `ohos build` 无 ERROR | 构建日志 |
| 23 | 所有可点元素 `minHeight >= 40vp` | 逐个查 |
| 24 | 无障碍：封面有 `accessibilityText`，卡片有 `accessibilityGroup(true)` | 开读屏或查代码 |
| 25 | `theme/Tokens.ets` **一行未改** | `git diff`（本项目不是 git 仓库，则用文件字节数与本文 0.2 的表对比） |
| 26 | 其余四个 tab 页、8 个现有组件、`Index.ets` 一行未改 | 同上 |
| 27 | `bash scripts/build.sh debug` BUILD SUCCESSFUL，且**新增 WARN 数为 0**（除已有的 API 版本警告） | 构建日志 |
| 28 | 上机后首页是「仪表盘 + 信息流」两段，不是现在的「三行 SectionHeader + BookStrip」 | 截图对比 |

### 6.1 什么不算通过

以下情况**不算**做到：

1. **「看起来像」不算**。判据 7、8、11、12、15 是行为/算法判据，肉眼「差不多」不够——辉光要能说出「二次衰减」在哪一行，半圆要确认开口方向，waterfall 要故意打乱顺序验。
2. **「8 个模块组件都写了」不算**。判据 10 要求**在页面上能看到**每一种，包括 loading 与 error。
3. **「文案用了 $r」不算**。判据 21 要求零中文字面量，注释里的中文不算，但 `Text('首页')` 这种算。
4. **「构建通过」不算**。判据 27 还要求 WARN 不增加。
5. **「没动 Tokens.ets」必须自己举证**，不能只说「我没改」。给出文件字节数或 diff。
6. **不许把「上游也没有」当成不做的理由**。唯一例外是待办账本第 48 项（`getSourceExploreKinds`），因为上游自己也是空实现，已经在账本里标明。

---

## 七、汇报格式（做完后按这个说，缺一条就是没汇报）

1. **改了什么**：按文件列，每个文件一行「文件路径 — 新增/改写/删除 — 行数变化」。
2. **为什么这么改**：只写有决策的地方。至少要说清三件事：
   - 为什么 waterfall 用 `WaterFlow` 而不是 `Grid`（上游是错位瀑布流）
   - 为什么顶栏不折叠（ArkUI 能力边界，见 3.5）
   - 为什么用「每个模块一个 Column + 外层 Scroll」而不是一个 `WaterFlow` 混排（ArkUI 无跨列 item，见 3.1）
3. **什么没改**：`Tokens.ets` / `Index.ets` / 其余四页 / `MockBooks` —— 逐条说「未改」，并给出证据（字节数或 grep 结果）。
4. **什么没验**：至少要说清
   - 真机（只上过模拟器）
   - 横屏/平板（`deviceTypes` 还是 `["phone","tablet"]`，但布局没做断点）
   - WebDAV 真实备份（本任务只做 UI）
   - 首页模块管理面板（T7b）
   - `$r` 双参数格式化是否可用（若做了降级，说明降级点在哪）
5. **待办账本销账**：把第四节 48 项逐条改状态，做到的在「本任务状态」列写「已做，见 `<文件:行号>`」，没做的写「未做」并说明为什么。
6. **偏离清单**：本任务有 **4 处已知偏离**，必须逐条列出：
   - WaterFlow 无跨列 item → 模块各自独立容器
   - 顶栏不折叠 → 固定 Row
   - WebDAV 三按钮只改 mock 状态 → 不接真实备份
   - `home_today_goal_value` 若 `$r` 不支持双参数 → 降级为字符串拼接

---

## 八、只有三条真红线

1. **不许加上游没有的装饰、图标、过渡、色位、语义。**
   - 不加「猜你喜欢」「为你推荐」这类运营位（上游首页没有）。
   - 不给卡片加阴影（MD3 的 GlassCard 靠色位分层，`elevation = 0.dp`）。
   - 不加 `animateTo` 做卡片入场动画（上游首页没有入场动画）。
   - 不把 SectionHeader 的「更多」按钮加回来（那是本项目旧实现，上游首页没有这个东西）。
2. **不许伪造证据。** 截图必须真拍、行号必须真查、构建日志必须真跑。判据 7/8/11 这种算法判据，做不到就说「没验」，不许写「已验证」。
3. **上游仓只读不 push。** `N:\HarmonyProjects\legado-with-MD3` 与 `legado-with-md3-harmonyos` 一律只读。

**除这三条外，没有「不许改」的文件名单。** 需要动名单外的文件（例如发现 `model/BookView.ets` 缺字段），直接改，并在汇报里写「需要动 `model/BookView.ets:12`，因为上游 `HomepageBookItemUi` 带 `shelfState` 而本地没有」。唯一该先停下来问的情况是：**另一个会话正在写同一个文件**（协调问题，不是权限问题）。

---

## 九、已知会撞的坑

| # | 坑 | 现象 | 处理 |
| --- | --- | --- | --- |
| 1 | `Map<string, string>` 在 ArkTS 里不能直接 `this.config.get(k)` 后当 `string` 用 | 返回 `string \| undefined`，赋给 `string` 报错 | 用 `this.config.get(k) ?? ''`，或改 `Record<string, string>` |
| 2 | `Canvas` 的 `onReady` 只触发一次，尺寸变了不会重画 | 横竖屏切换后辉光条错位 | 在 `onAreaChange` 里重新 `draw`，把绘制逻辑抽成独立方法 |
| 3 | `ctx.createLinearGradient` 返回的对象不能跨帧复用 | 第二次 `onReady` 报错或画不出 | 每帧重建 gradient |
| 4 | `animateTo` 在 `aboutToAppear` 里直接调可能拿不到上下文 | 动画不跑 | 用 `setTimeout(() => {...}, 0)` 包一层，或改在 `onAppear` |
| 5 | `Refresh` 的 `refreshing` 用 `$$` 双向绑定，但 `@State` 必须同名 | 编译报「找不到符号」 | `Refresh({ refreshing: $$this.isRefreshing })`，字段名必须就叫 `isRefreshing` |
| 6 | `WaterFlow` 的 `onReachEnd` 在内容不足一屏时也会触发 | 无限加载被立刻触发 | 加守卫：`if (this.isLoadingMore || !this.hasMore) return;` |
| 7 | `Swiper` 里嵌 `WaterFlow` 会争手势 | 左右滑切书源集时瀑布流上下滚不动，或反过来 | `Swiper` 的 `nestedScroll` 要给对；实在不行把 `Swiper` 换成手动分页 |
| 8 | `ForEach` 的 key 用 `index` 会导致复用错乱 | 切换书源集后卡片内容串台 | key 用 `globalId` |
| 9 | `@Prop` 传 `interface` 是浅拷贝，改内部字段不触发刷新 | 数据变了 UI 不动 | 用 `@ObjectLink` + `@Observed`，或每次整体替换对象 |
| 10 | `string.json` 的 `%1$d` 在 ArkTS 的 `$r` 里可能不支持 | 运行时显示原文 `%1$d / %2$d` | 先写一个最小用例验证；不支持就降级为拼接（见 5.6） |
| 11 | `SymbolGlyph` 的 `sys.symbol.*` 名称不一定存在 | 编译报「resource not found」 | 用 `$r('sys.symbol.xxx')` 前先在 SDK 里查；查不到就改用 `Image` + 现有资源 |
| 12 | 构建必须 `danger-full-access` | `EPERM` | 见 `docs/BUILD.md` |
| 13 | 上机前必须排队 | 抢了别人的模拟器 | `bash scripts/emu.sh claim --for "..." --session <name>`；**两边锁都要查**（本项目与阅读器工程各一把） |

---

## 附：本任务不做的、明确挂号到别处的

| 项 | 归哪 |
| --- | --- |
| 首页模块管理面板（`HomepageModuleManageSheet.kt` 533 行 + `manage/` 6 文件 1,046 行） | **T7b**（新任务书，待写） |
| 折叠顶栏（`GlassMediumFlexibleTopAppBar` 的 `collapsedFraction` 连续插值） | **T2** 的顶栏材质探针 |
| 主壳底栏（`HdsTabs.barFloatingStyle`） | **T1**（已完成） |
| 页面栈与路由（首页的两个跳转出口：打开书 → BookInfo、模块头 → ExploreShow） | **T2**；本任务的按钮先调 `console.info` 占位 |
| 书架页 | **T3-MD3**（待改写） |
| 设置域 211 项 | **T8**（待写） |
| 正文页 | **T5-MD3**（待改写） |
| 阅读设置面板 | **T6-MD3**（待改写） |
| 多端适配（首页在平板/横屏下的双栏） | **T4** 补注 |
