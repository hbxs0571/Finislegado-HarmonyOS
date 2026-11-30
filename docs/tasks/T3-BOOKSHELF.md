# T3 · 书架页（基准：legado-with-MD3）

> 取证时间：2026-11-22 07:30
> 基准仓：`N:\HarmonyProjects\legado-with-MD3`，HEAD `bba5c64df32bcc9d23ac2b3f2f717b00b0ea01b9`（2026-10-26 03:27:51 +0800）
> 配套证据：[../research/IA-MD3.md](../research/IA-MD3.md)（信息架构总账）、[T2-NAVIGATION-STACK.md](T2-NAVIGATION-STACK.md)（页面栈，书架的书点开要用它）
> **本版基准已变更**：v1（2026-11-22 06:2x，基准阅读器工程 `pages/BookshelfPage.ets` 3,003 行 / 56 字段 `BookshelfLayout`）已作废。

---

## 零、起点

### 0.1 本项目书架页现状（179 行）

`entry/src/main/ets/pages/BookshelfPage.ets` 全文 179 行，结构：

| 部分 | 行 | 现状 |
| --- | --- | --- |
| `@State` | 33-44 | `books` / `groups` / `selectedGroupId` / `sortValue` / `layout`（`'grid' | 'list'`）/ `contentWidth` |
| `visibleBooks()` | 47-71 | 按 groupId 1/2/3/4 硬编码四个筛选分支 + 三档排序 |
| `gridColumns()` | 74-76 | **写死 `return 3`** |
| 标题区 | 80-92 | `Text('书架')` + `Blank()` + `Text('N 本')` |
| 分组筛选 | 95-101 | `GroupTabs`（横向 Chip） |
| 工具条 | — | `SortBar`（排序 + 视图切换） |
| 内容区 | — | Grid / List 二选一 + `EmptyState` |

文件头注释自陈三条设计决定，**全部与上游不同，本任务要推翻**：

> 1. 排序与视图切换进工具条，不再塞进「书架管理」子页面。
> 2. 分组是筛选器不是页面层级，切换不整页重载。
> 3. 网格与列表共用同一份数据，形态切换不丢滚动位置。

这三条是本项目上一轮「自己做前端」时定的，不是上游行为。按 m01974 的基准变更，**以 MD3 为准**。

### 0.2 相关文件现状

| 文件 | 行 | 与 MD3 的关系 |
| --- | --- | --- |
| `model/BookView.ets` | 87 | `BookView` 11 字段 / `BookGroupView` 3 字段 / `SORT_OPTIONS` 7 项 / `ShelfLayout` 2 值 —— **与 MD3 的 `BookShelfItem` 23 字段 / `BookGroupUi` 8 字段 / 排序 6 档 / 布局 2×2 全不对应** |
| `mock/MockBooks.ets` | 179 | 造 `MOCK_BOOKS` + `MOCK_GROUPS`（4 个分组，含「在读 9」这类派生计数） |
| `components/BookCard.ets` | 79 | 网格卡，封面 + 标题 + 进度 |
| `components/BookRow.ets` | 81 | 列表行 |
| `components/BookCover.ets` | 71 | 封面，无图时文字占位 |
| `components/BookStrip.ets` | 59 | 首页用的横排卡（本任务不动） |
| `components/GroupTabs.ets` | 48 | 横向 Chip，注释明说「不用系统 Tabs，因为分组是筛选器不是页面层级」—— **这句要删** |
| `components/SortBar.ets` | 78 | 排序条 + 视图切换，**上游没有这个组件**，本任务要删 |
| `components/EmptyState.ets` | 46 | 空态，可复用 |
| `theme/Tokens.ets` | 84 | **本任务不加新 token**（见 5.8） |

### 0.3 工程规模（2026-11-22 07:30 实测）

`entry/src/main/ets` 共 27 个 `.ets` / 2,037 行。pages/ 6 个（Index 98 / BookshelfPage 179 / DiscoverPage 168 / HomePage 69 / MyPage 106 / RssPage 190），components/ 8 个，mock/ 5 个，model/ 5 个，util/ 1 个，theme/ 1 个。

**T2 与 T7 都还没落地到代码**，所以本任务开工时书架页仍然挂在 `Index.ets` 的第二个 `TabContent` 里，没有页面栈可用。见 5.9「本任务怎么在 T2 之前独立验收」。

### 0.4 构建与上机

- 构建：`bash scripts/build.sh debug`，**必须带 `sandbox_permissions:"danger-full-access"`**（hvigor 固定写 `C:\Users\<用户名>\.hvigor\project_caches\<hash>\workspace`，pnpm 装依赖靠符号链接）。
- 模拟器：`bash scripts/emu.sh claim --for "T3 书架上机"`，用完 `release`。**两把锁互不可见**：本项目 `Finislegado-HarmonyOS/tmp/emulator.lock` 与隔壁 `legado-with-md3-harmonyos/tmp/emulator.lock` 各查一遍。
- 装包：先 `cd` 到 HAP 所在目录再用相对文件名（正斜杠绝对路径会失败，hdc 自己拼前缀）。
- 截图：`hdc shell snapshot_display -f /data/local/tmp/x.jpeg` 再 `hdc file recv`，`export MSYS_NO_PATHCONV=1`，文件名每次换新。
- 细节见 [../EMULATOR.md](../EMULATOR.md)。

---

## 一、目标

把书架页从「一个自造的 179 行筛选列表」改成 **MD3 `ui/main/bookshelf/` 的行为对齐实现**。

一句话验收：**三形态（标签 / 隐藏标签 / 文件夹）能切、分组能左右滑、编辑模式六个动作都在、12 个浮层都能开、51 个设置字段全部生效。**

**行为对齐，不是像素对齐。** 卡片圆角、字号、间距要照抄；但阴影、材质、动效曲线允许按 ArkUI 能力等价替换（见第三节）。

---

## 二、上游口径

### 2.1 规模总账（`wc -l` 实测，全在 `app/src/main/java/io/legado/app`）

| 文件 | 行 | 是什么 |
| --- | --- | --- |
| `ui/main/bookshelf/BookshelfScreen.kt` | **1,872** | 主屏，6 个 `@Composable` |
| `ui/main/bookshelf/BookshelfViewModel.kt` | **1,436** | 55 个方法（含私有） |
| `ui/main/bookshelf/BookItem.kt` | **1,090** | 10 个 `@Composable`，卡片本体 |
| `ui/main/bookshelf/BookshelfConfigSheet.kt` | 742 | 布局设置面板，全部 `Compact*SettingItem` |
| `ui/main/bookshelf/GroupManageSheet.kt` | 377 | 分组管理 |
| `ui/main/bookshelf/BookshelfCoverPreloader.kt` | 288 | 封面预加载（本任务不做，见账本） |
| `ui/main/bookshelf/BookshelfUiState.kt` | 186 | 状态 + 12 个浮层 + 约 35 个 Intent |
| `ui/main/bookshelf/BookShelfItem.kt` | 134 | 23 字段的条目模型 |
| `ui/main/bookshelf/BookGroupUi.kt` | 27 | 8 字段的分组模型 |
| `domain/model/settings/BookshelfSettings.kt` | 57 | **50 个设置字段** |

### 2.2 六个 `@Composable`（行号）

`ui/main/bookshelf/BookshelfScreen.kt`：

| 行 | 名字 | 职责 |
| --- | --- | --- |
| `:172` | `BookshelfRouteScreen` | 路由壳，收 ViewModel |
| `:228` | `BookshelfScreen` | 主屏，18 个参数 |
| `:1328` | `BookshelfTopBar` | 顶栏，含内联搜索框 |
| `:1402` | `BookshelfOverlays` | 12 个浮层的分发 |
| `:1618` | `PrivateGroupLockedPage` | 私密分组锁定页 |
| `:1646` | `BookshelfPage` | 单个分组的内容区（网格 + 拖拽） |

`ui/main/bookshelf/BookItem.kt`：

| 行 | 名字 |
| --- | --- |
| `:80` | `BookshelfGridItem` |
| `:152` | `BookshelfListItem` |
| `:264` | `BookshelfItemCover`（private） |
| `:327` | `BookGroupCover` |
| `:452` | `BookGroupItemGrid` |
| `:491` | `BookGroupItemList` |
| `:557` | `BookGroupItemHorizontalCovers` |
| `:674` | `BookItem`（主分发） |
| `:979` | `PrivateLockedBookItem`（private） |
| `:1049` | `BookItemIntro`（private） |

### 2.3 `BookshelfSettings` 51 字段与默认值（逐字，`domain/model/settings/BookshelfSettings.kt`）

**字段与默认值是完整还原的地基，少一个后面全歪。**

```
bookGroupStyle=0            hideEmptyGroups=true        bookshelfSort=0
bookshelfSortOrder=1        showUnread=true             showUnreadNew=true
showTip=false               showBookCount=true          showLastUpdateTime=false
showBookIntro=false         bookshelfShowIntro=true     bookshelfShowTag=true
bookshelfShowCustomTags=true  bookshelfShowSourceTags=true  bookshelfShowWordCount=true
bookshelfShowLatestChapter=true  bookshelfIntroMaxLines=0  showWaitUpCount=false
showBookshelfFastScroller=false  shouldShowExpandButton=false
bookshelfRefreshingLimit=0
bookshelfLayoutModePortrait=1    bookshelfLayoutGridPortrait=3
bookshelfLayoutModeLandscape=1   bookshelfLayoutGridLandscape=7
bookshelfLayoutListPortrait=1    bookshelfLayoutListLandscape=1
bookshelfFolderLayoutModePortrait=1   bookshelfFolderLayoutGridPortrait=3
bookshelfFolderLayoutModeLandscape=1  bookshelfFolderLayoutGridLandscape=7
bookshelfFolderLayoutListPortrait=1   bookshelfFolderLayoutListLandscape=1
bookshelfGridLayout=0       bookshelfLayoutCompact=false
bookshelfListCoverCenter=true    bookshelfListIntroBelowContent=false
bookshelfShowDivider=true   bookshelfTitleSmallFont=false
bookshelfTitleCenter=true   bookshelfTitleMaxLines=2
bookshelfCoverShadow=false  bookshelfCardColor=0        bookshelfCardColorDark=0
bookshelfGroupListStyle=0   bookshelfGroupCoverCount=4
bookshelfListCoverWidth=84  bookshelfGridCoverWidth=120
bookshelfSearchActionDirectToSearch=true  autoRefreshBook=false
saveTabPosition=BookGroup.IdAll（Long，默认 -1）
```

**注意 51 这个数字**：旧版 T3 写的是「56 字段」，那是阅读器工程 `model/BookshelfLayout.ets` 的口径，**不是 MD3 的**。以本表为准。

**为什么是 51 而不是 50**：`grep -cE "^    val [a-zA-Z]+:" domain/model/settings/BookshelfSettings.kt` 实测返回 **51**（第 6–56 行）。曾经数成 50，是因为漏了最后一个 `saveTabPosition: Long = BookGroup.IdAll`——它在文件末尾、紧贴右括号，扫表时容易滑过去。**复跑命令见 [../STATUS.md](../STATUS.md) 的 13.6 节。**

### 2.4 `BookShelfItem` 23 字段（逐字，`BookShelfItem.kt`）

```
bookUrl: String           name: String              author: String
origin: String            originName: String        coverUrl: String?
customCoverUrl: String?   durChapterTitle: String? durChapterTime: Long
durChapterPos: Int        latestChapterTitle: String?  latestChapterTime: Long
lastCheckCount: Int       totalChapterNum: Int      durChapterIndex: Int
type: Int                 group: Long               order: Int
canUpdate: Boolean = true intro: String?            kind: String?
customTag: String?        wordCount: String?
```

派生逻辑（全部要照抄）：

| 方法 | 规则 |
| --- | --- |
| `getDisplayCover()` | `if (customCoverUrl.isNullOrEmpty()) coverUrl else customCoverUrl` |
| `isLocal` | `(type and BookType.local) > 0` |
| `isAudio` / `isImage` / `isNotShelf` | 按 `type` 位掩码 |
| `isNew` | `lastCheckCount > 0` |
| `getUnreadChapterNum()` | `max(totalChapterNum - durChapterIndex - 1, 0)` |
| `getDisplayTags(showCustomTags, showSourceTags, showWordCount)` | `customTag` 按逗号/换行切 → `kind` 去重追加 → `wordCount` 追加 |

`BookUiItem(book, displayTags: ImmutableList<String>, isPrivate = false)`；`matches(key)` 匹配 name / author / originName / displayTags。

### 2.5 `BookGroupUi` 8 字段（逐字，`BookGroupUi.kt` 全文 27 行）

```
groupId: Long   groupName: String   cover: String?   order: Int
enableRefresh: Boolean   show: Boolean   bookSort: Int   isPrivate: Boolean
```

**内置分组 ID（`data/entities/BookGroup.kt:32-43`，逐字）**：

| 常量 | 值 | 名字 |
| --- | --- | --- |
| `IdRoot` | -100 | 根 |
| `IdAll` | **-1** | 全部 |
| `IdLocal` | -2 | 本地 |
| `IdAudio` | -3 | 音频 |
| `IdNetNone` | -4 | 未分组（网络） |
| `IdLocalNone` | -5 | 未分组（本地） |
| `IdManga` | -7 | 漫画 |
| `IdText` | -8 | 小说 |
| `IdError` | -11 | 更新失败 |
| `IdReading` | -20 | 在读 |
| `IdUnread` | -21 | 未读 |
| `IdReadFinished` | -22 | 已读完 |
| `IdReadFinishedUpdate` | -23 | 读完有更新 |
| `IdReadFinishedComplete` | -24 | 读完且全订阅 |

**本项目现在用的是 0/1/2/3/4 这套自造 ID，必须换成这套负数常量。** `IdAll = -1` 同时也是 `saveTabPosition` 的默认值。

### 2.6 `BookshelfUiState` 37 字段（`BookshelfUiState.kt` 186 行）

```
items: ImmutableList<BookUiItem>          selectedIds
searchKey: String                        isSearch: Boolean
isLoading: Boolean                       isInitialLoading: Boolean = true
groups: ImmutableList<BookGroupUi>       allGroups: ImmutableList<BookGroupUi>
groupPreviews: Map<Long, List<BookUiItem>>   groupBookCounts: Map<Long, Int>
currentGroupBookCount: Int               allBooksCount: Int
selectedGroupIndex: Int                  selectedGroupId: Long
loadingText: String?                     upBooksCount: Int
updatingBooks: Set<String>               activeOverlay: BookshelfOverlay?
isEditMode: Boolean                      selectedBookUrls: Set<String>
isInFolderRoot: Boolean                  isRefreshing: Boolean
bookGroupStyle: Int                      bookshelfSort: Int
bookshelfSortOrder: Int                  title: String
subtitle: String?                        currentGroupName: String?
draggingBooks: ImmutableList<BookUiItem>?    pendingSavedBooks: ImmutableList<BookUiItem>?
visibleGroupBooks: Map<Long, List<BookUiItem>>   settings: BookshelfSettings
useRaisedBottomInset: Boolean            enableCustomTagColors: Boolean
customTagColors: ImmutableList<TagColorPair>  themeColor: Int
pendingUploadUrl: String?                privateAccess: PrivateAccessState
privateSettings: PrivateAccessSettings   pendingOpenBookUrl: String?
```

**三个 load-bearing 方法**（判定放在 UiState 而不是 ViewModel，是有原因的）：

```kotlin
fun isBookLocked(bookUi: BookUiItem) = bookUi.isLocked(privateAccess, privateSettings.verifyOnOpenBook)

// 判定放在这里而不是 ViewModel：只有锁定的是这个分组自己的内容区，
// 分页容器与相邻分组保持可交互，否则用户会被卡在锁定页里无法切走。
fun isGroupLocked(group: BookGroupUi) =
    group.isPrivate && privateSettings.verifyOnEnterGroup &&
        !privateAccess.isTargetGranted(null, group.groupId)

val selectedGroupLocked: Boolean
```

`BookUiItem.isLocked(access, verifyOnOpenBook) = isPrivate && verifyOnOpenBook && !access.isTargetGranted(book.bookUrl, book.group)`

### 2.7 `BookshelfOverlay` 12 项（逐字）

```
AddUrlDialog              PrivatePassword(target)      ImportSheet
ExportSheet               ConfigSheet                GroupManageSheet
LogSheet                  GroupMenu                  GroupSelectSheet
GroupEditSheet(groupId)   BatchDownloadConfirmDialog DeleteBooksConfirmDialog
```

**10 个 `data object` + 2 个 `data class`**（`PrivatePassword(target)` 与 `GroupEditSheet(groupId)` 带参）。

**为什么是 12 不是 13**：旧稿把「加载中」也算成一个浮层，但 `uiState.isLoading` 的遮罩是**阻塞态**，不走 `activeOverlay`（`BookshelfOverlays` 里它是 `if (uiState.isLoading)` 的独立分支，见 `BookshelfScreen.kt:1402-1615`）。浮层清单只数 `BookshelfOverlay` 这个 sealed interface 的成员：`grep -cE "^    (data object|data class) " BookshelfUiState.kt` 在 27–42 行区间是 **12**。

### 2.8 `BookshelfIntent` 约 35 项（逐字）

```
ChangeGroup(groupId)              SetSearchKey(value)           SetSearchMode(active)
ShowOverlay(overlay)              DismissOverlay                ToggleEditMode
ExitEditMode                      ClearSelection                SelectAllVisible
InvertVisibleSelection            ToggleBookSelection(bookUrl)  SetInFolderRoot(value)
MoveBooksToGroup(bookUrls, groupId)   DownloadBooks(bookUrls, allChapters=false)
DeleteBooks(bookUrls, deleteOriginal) RefreshBooks(books)       StartDragging(books)
MoveDragging(from, to, books)     FinishDragging                ScrollToTop
RefreshAll                        RefreshToc(books)             AddBookByUrl(urls)
ExportToUri(uri, books)           UploadBookshelf(books)        ImportFromUri(uri, groupId)
UpdateSetting(transform)          SetCustomTagColorsEnabled(enabled)
SetCustomTagColors(colors)        UploadResultConsumed          SetBooksPrivate(bookUrls, isPrivate)
RequestPrivateUnlock(target)      SubmitPrivatePassword(target, password)
UnlockPrivateWithBiometricPassword(target, password)  ConsumePendingOpenBook
```

`BookshelfEffect` 3 项：`ShowSnackbar(message, actionLabel?, url?)` / `RequestBiometricUnlock(target)` / `NavigateToLocalPasswordSettings`。

### 2.9 三形态与分页（`BookshelfScreen.kt:229-1330`）

**`bookGroupStyle` 三个取值**（设置面板里叫「分组样式」，`arrays.xml` 的 `group_style` = 标签 / 隐藏标签 / 文件夹）：

| 值 | 形态 | 分组怎么切 | 标题显示 |
| --- | --- | --- | --- |
| 0 | 标签 | 顶栏底部 `AppTabRow` + **`HorizontalPager` 左右滑** | `isSearchMode` 时固定「书架」，否则当前分组名 |
| 1 | 隐藏标签 | 只能从「更多分组」菜单切，**没有可见的 tab 行** | 当前分组名 |
| 2 | 文件夹 | 先看文件夹根层（分组卡片网格），点进去才看这个分组的书 | 根层是「书架」，进组后是分组名 |

**标题构建（`BookshelfViewModel.kt:921-947` 逐字意译）**：

```
baseTitle = when {
    isSearchMode && bookGroupStyle == 0 -> "书架"
    isSearchMode                        -> currentGroupName ?: "书架"
    bookGroupStyle == 1                 -> currentGroupName ?: "书架"
    bookGroupStyle == 2                 -> if (isInFolderRoot) "书架" else currentGroupName ?: "书架"
    else                                -> "书架"
}
title = when {
    isEditMode      -> "书架"
    upBooksCount > 0 -> "$baseTitle ($upBooksCount)"
    else            -> baseTitle
}
```

**分页实现（这是本任务最容易做错的一处）**：

```kotlin
val groupOrderKey = remember(uiState.groups) { uiState.groups.map { it.groupId } }
val pagerState = key(groupOrderKey) {            // 分组顺序一变就重建 pager
    rememberPagerState(
        initialPage = selectedGroupIndex.coerceAtLeast(0),
        pageCount = { groups.size }
    )
}
LaunchedEffect(pagerState) {
    snapshotFlow { pagerState.settledPage }.distinctUntilChanged().collect {
        onIntent(ChangeGroup(groups[it].groupId))
    }
}
HorizontalPager(
    state = pagerState,
    beyondViewportPageCount = 0,                 // 不预建相邻页
    key = { if (it < groups.size) groups[it].groupId else it }
) { pageIndex -> /* 每页一个 BookshelfPage */ }
```

三套独立的滚动状态：`folderGridState`（文件夹根层）/ `standaloneSearchGridState`（独立搜索分组）/ `groupGridStates: MutableMap<Long, LazyGridState>`（**每个 groupId 一个**，切回来保持位置）。

### 2.10 文件夹过渡（480ms）与锁定交叉淡化（220ms）

```kotlin
val transitionState = remember { SeekableTransitionState(isInFolderRoot) }
val folderTransition = rememberTransition(transitionState, label = "FolderTransition")
PredictiveBackHandler(enabled = bookGroupStyle == 2 && !isInFolderRoot && !isEditMode) {
    transitionState.seekTo(backEvent.progress, targetState = true)
    try { awaitCancellation() } catch (_: CancellationException) { folderTransition.animateTo(false) }
}

// transitionSpec
val easing = FastOutSlowInEasing
val duration = 480
if (targetState) {   // 进组
    (fadeIn(tween(duration, easing)) + scaleIn(initialScale = 1.2f, tween(duration, easing)))
        .togetherWith(fadeOut(tween(duration, easing)) + scaleOut(targetScale = 0.8f, tween(duration, easing)))
} else {             // 出组
    (fadeIn(tween(duration, easing)) + scaleIn(initialScale = 0.8f, tween(duration, easing)))
        .togetherWith(fadeOut(tween(duration, easing)) + scaleOut(targetScale = 1.2f, tween(duration, easing)))
}
```

锁定 ↔ 解锁：`Crossfade(targetState = isGroupLocked(group), animationSpec = tween(220))` —— **只换这个分组的内容区，分页容器不动**。

### 2.11 顶栏（`BookshelfScreen.kt:1328`）

- 左：编辑态显示关闭按钮（`TopBarNavigationButton`，contentDescription = 「取消选择」），非编辑态无。
- 标题：`if (isLoading) "加载中…" else title.ifEmpty { "书架" }`，`useCharMode = isLoading`。
- 副标题：`uiState.subtitle`。
- 动作：**一个搜索按钮**（`TopBarActionButton`，带 `onLongClick`）+ 外部传入的 `actions`。搜索按钮的短按/长按语义由 `bookshelfSearchActionDirectToSearch` 决定：
  - `true`（默认）：短按进搜索页，长按切书架过滤
  - `false`：短按切过滤，长按进搜索页
  - 文案互换：`contentDescription = if (searchFirst) "搜索" else "筛选书架"`，`onLongClickLabel` 反之。
- `bottomContent`：`AnimatedVisibility(visible = uiState.isSearch, enter = expandVertically() + fadeIn(), exit = shrinkVertically() + fadeOut())` 里放 `SearchBar`，有文字时右侧出现清除按钮；然后是外部 `bottomContent`（`AppTabRow` + 展开按钮）。

**actions 两态（`:600-800` 逐条）**：

编辑态 6 个：
| 图标 | 文案 | 动作 |
| --- | --- | --- |
| SelectAll | 全选 | `SelectAllVisible` |
| Refresh | 反选 | `InvertVisibleSelection` |
| Download | 缓存 | `BatchDownloadConfirmDialog` |
| Bookmarks | 移入分组 | `GroupSelectSheet` |
| Lock | 设为私密 | 仅 `privateAccess.hasPassword` 时出现，`SetBooksPrivate` |
| Delete | 删除 | `DeleteBooksConfirmDialog` |

非编辑态：一个 MoreVert 菜单 **11 项**：
`add_remote_book 远程书籍` / `book_local 添加本地` / `update_toc 更新目录` / `layout_setting 布局设置`（`ConfigSheet`）/ `group_manage 分组管理`（`GroupManageSheet`）/ `add_url 添加书籍网址`（`AddUrlDialog`）/ `selection_mode 选择模式`（`ToggleEditMode`）/ `bookshelf_management 书架管理`（→ `onNavigateToCache(groupId)`）/ `export_bookshelf 导出书单`（`ExportSheet`）/ `import_bookshelf 导入书单`（`ImportSheet`）/ `log 日志`（`LogSheet`）

### 2.12 内容区（`:900-1330`）

```kotlin
AppPullToRefresh(
    isRefreshing = uiState.isRefreshing,
    onRefresh = { onIntent(RefreshBooks(uiState.items)) },
    enabled = (currentGroup?.enableRefresh ?: true) && !isEditMode,
    topPadding = paddingValues.calculateTopPadding(),
    scrollBehavior = scrollBehavior,
) {
    folderTransition.AnimatedContent(transitionSpec = {...}) { isRoot ->
        when {
            groups.isEmpty() && !isSearch -> EmptyMessage("书架还空着，先去搜索书籍或从发现里添加吧！", padding bottom 120.dp)
            bookGroupStyle == 2 && isRoot && !isUsingStandaloneSearchGroup -> 文件夹根层网格
            else -> HorizontalPager { Crossfade(isGroupLocked) { 锁定页 / BookshelfPage } }
        }
    }
}
```

**一条 load-bearing 注释（`:897-901`）**：

> `uiState` 是普通参数而不是快照状态：用 `remember { derivedStateOf { … } }` 会把首次组合时的 `uiState` 永久缓存下来，之后分组开关（`enableRefresh`）改了也读不到，于是「允许下拉刷新」关掉后依然能下拉。这里直接读取，随重组刷新即可。

**文件夹根层**（`:970-1050`）：

```kotlin
val folderColumns = if (bookshelfFolderLayoutMode == 0) bookshelfFolderLayoutList else bookshelfFolderLayoutGrid
val isGridMode = bookshelfFolderLayoutMode != 0
FastScrollLazyVerticalGrid(
    columns = GridCells.Fixed(folderColumns.coerceAtLeast(1)),
    state = folderGridState,
    contentPadding = adaptiveContentPaddingBookshelf(
        top = paddingValues.calculateTopPadding(),
        bottom = if (uiState.useRaisedBottomInset) 120.dp else 8.dp,
        horizontal = 4.dp,
    ),
    verticalArrangement = spacedBy(if (isGridMode) 8.dp else 0.dp),
    horizontalArrangement = spacedBy(if (isGridMode) 8.dp else 0.dp),
    showFastScroll = settings.showBookshelfFastScroller,
) {
    itemsIndexed(groups, key = { _, it -> it.groupId }) { index, group ->
        val groupLocked = uiState.isGroupLocked(group)
        val countText = if (settings.showBookCount && !groupLocked)
            stringResource(R.string.book_count, groupBookCounts[group.groupId]) else null
        val previewBooks = if (groupLocked) emptyList() else groupPreviews[group.groupId] ?: emptyList()
        if (bookshelfFolderLayoutMode == 0) BookGroupItemList(...) else BookGroupItemGrid(...)
    }
}
```

分组卡片点击 → `pagerState.scrollToPage(index)` + `SetInFolderRoot(false)`；长按 → `GroupEditSheet(groupId)`。

### 2.13 单个分组的内容区（`BookshelfPage` `:1646`）

- 空态两分支：搜索态「没有书籍，尝试全局搜索」+ 按钮「全局搜索」；非搜索态「书架还空着…」，都在 `!isInitialLoading` 时才出。
- 横竖屏各取一套布局：`bookshelfLayoutMode` / `bookshelfLayoutGrid` / `bookshelfLayoutList` 各有 Portrait 与 Landscape 两个字段。
- 列数：`columns = if (layoutMode == 0) listCount else gridCount`。
- `FastScrollLazyVerticalGrid`，`contentPadding horizontal = 8.dp`，`vertical/horizontal arrangement = spacedBy(if (isGridMode) 8.dp else 0.dp)`。
- 拖拽：`rememberReorderableLazyGridState(gridState) { from, to -> onMoveBook(from.index, to.index, displayBooks) }`；`displayBooks = draggingBooks ?: pendingSavedBooks ?: books`。
- `canReorderBooks = isEditMode && !isSearch && (group.bookSort.takeIf { it >= 0 } ?: bookshelfSort) == 3 && isSelectedGroup` —— **排序模式 3（手动排序）才是拖拽**，其余排序方式下不能拖。
- 拖拽时的视觉：`graphicsLayer { alpha = if (isDragging) 0.5f else 1f }`。
- 点击三分支：编辑态 → 切换选中；锁定 → `onLockedBookClick`；否则 → `onBookClick(book, sharedCoverKey)`。
- 长按：拖拽模式下为 `null`；否则编辑态切换选中、非编辑态进详情页。注释：「长按一律进详情页：脱敏渲染在详情页内完成，不给『长按只弹验证、进不去详情』的分叉」。

### 2.14 编辑模式浮条（`:1200-1270`）

`TopFloatingStickyItem` 挂在 `align(TopCenter)` + `padding(top = paddingValues.calculateTopPadding() + 6.dp)`：

- `NormalCard(cornerRadius = 32.dp, containerColor = surfaceContainer)` 内 `Row(padding 8.dp)`：
  - 关闭按钮：`TextCard(icon = Close, cornerRadius = 16.dp, backgroundColor = surfaceContainerHighest, verticalPadding = 8, horizontalPadding = 8)`
  - `Spacer(8.dp)`
  - 「已选%1$d本」（`labelSmallEmphasized`）
  - 「 · 共%1$d本」（同字号）
  - `Spacer(8.dp)`
  - `bookGroupStyle != 0` 时显示分组名 chip：`TextCard(text = groupName, cornerRadius = 16, backgroundColor = surfaceContainerHighest, verticalPadding = 8, horizontalPadding = 12)`，点击开 `GroupMenu`
- 分组菜单里点某项：`animateScrollToPage(targetIndex)` + `ChangeGroup` + （`bookGroupStyle == 2` 时）`SetInFolderRoot(false)`

### 2.15 12 个浮层 + 1 个阻塞态（`:1402-1615`）

| 浮层 | 组件 | 关键点 |
| --- | --- | --- |
| `ConfigSheet` | `BookshelfConfigSheet` | 见 2.16 |
| `GroupManageSheet` | `GroupManageSheet` | 见 2.17 |
| `PrivatePassword` | `AppAlertDialog` + `AppTextField` | 标题「输入本地密码」，确认「确认」/ 取消「取消」 |
| `GroupEditSheet` | `GroupEditSheet` | 按 `activeOverlay.groupId` 从 `allGroups` 找 |
| `GroupSelectSheet` | `GroupSelectSheet` | `groups.filter { it.groupId > 0 }`（只列用户建的组）；确认后 `MoveBooksToGroup` + `DismissOverlay` + `clearSelection` |
| `AddUrlDialog` | `SourceInputDialog` | 标题「添加书籍网址」，确认后 `AddBookByUrl(url)` |
| `ImportSheet` | `FilePickerSheet` | 标题「导入书单」，`allowExtensions = ["json","txt"]`；手动输入转 `AddUrlDialog` |
| `ExportSheet` | `FilePickerSheet` | 标题「导出书单」，选目录 → `exportLauncher.launch("bookshelf.json")`；上传 → `UploadBookshelf` |
| `LogSheet` | `AppLogSheet` | — |
| `BatchDownloadConfirmDialog` | `AppAlertDialog` | 标题「提醒」，正文「是否确认开始缓存？」 |
| `DeleteBooksConfirmDialog` | `AppAlertDialog` | 标题「删除选中」，正文「已选N本」；**有本地书时**才显示「删除源文件」复选框，`remember { mutableStateOf(false) }` 每次打开从 false 起步 |
| `GroupMenu` | `RoundDropdownMenu` | 不是独立弹窗，挂在顶栏展开按钮 / 浮条分组 chip 上 |

以上 **12 项**就是 `BookshelfOverlay` 的全部成员。

**另有一个不走 `activeOverlay` 的阻塞态**（实现时要做，但不计入浮层数）：

| 状态 | 组件 | 关键点 |
| --- | --- | --- |
| 加载中 | `Dialog` + `NormalCard` | `uiState.isLoading` 时全屏阻塞，`AppCircularProgressIndicator` + `loadingText`；由 `BookshelfOverlays` 里的独立 `if (uiState.isLoading)` 分支渲染，**不是** `ShowOverlay` 触发的 |

### 2.16 布局设置面板（`BookshelfConfigSheet.kt` 742 行）

标题「书架布局」。五个 `PillHeaderDivider` 分组，全部用 `Compact*SettingItem`：

**分组**（`:82`）
| 控件 | 字段 | 说明 |
| --- | --- | --- |
| Dropdown「分组样式」 | `bookGroupStyle` | 标签 / 隐藏标签 / 文件夹 |
| Switch「隐藏空分组」 | `hideEmptyGroups` | — |

**排序**（`:103`）
| 控件 | 字段 | 说明 |
| --- | --- | --- |
| Dropdown「排序」 | `bookshelfSort` | 按阅读时间 / 按更新时间 / 按书名 / 手动排序 / 综合排序 / 按作者 |
| Dropdown「排序方向」 | `bookshelfSortOrder` | 升序 / 降序 |

**布局**（`:129`，随当前横竖屏只改对应那一套字段）
| 控件 | 字段 | 范围 / 可见条件 |
| --- | --- | --- |
| Dropdown「文件夹布局模式」 | `bookshelfFolderLayoutMode{Portrait,Landscape}` | 列表 / 网格；仅 `bookGroupStyle == 2` |
| Slider「每行列数」 | `bookshelfFolderLayoutGrid{...}` | 1..15，仅文件夹网格 |
| Slider「每行列数」 | `bookshelfFolderLayoutList{...}` | 1..5，仅文件夹列表 |
| Slider「列表封面宽度」 | `bookshelfListCoverWidth` | 40..120 |
| Dropdown「文件夹列表样式」 | `bookshelfGroupListStyle` | 分组 / 紧凑列表 / 横排封面数量；仅文件夹 + 列表 |
| Slider「横排封面数量」 | `bookshelfGroupCoverCount` | 1..10，仅 `bookshelfGroupListStyle == 2` |
| Dropdown「布局模式」 | `bookshelfLayoutMode{...}` | 列表 / 网格 |
| Dropdown「网格模式」 | `bookshelfGridLayout` | 标准 / 紧凑 / 仅封面；仅网格 |
| Slider「每行列数」 | `bookshelfLayoutGrid{...}` | 1..15；仅网格 |
| Switch「紧凑标题字体」 | `bookshelfTitleSmallFont` | 仅网格 |
| Switch「标题居中」 | `bookshelfTitleCenter` | 仅网格 |
| Slider「网格封面宽度」 | `bookshelfGridCoverWidth` | 40..150；仅网格 |
| Switch「显示分隔线」 | `bookshelfShowDivider` | 仅列表 |
| Clickable「日间卡片背景颜色」 | `bookshelfCardColor` | 开 ColorPickerSheet；非 0 时右侧显示 20dp 圆形色块 |
| Clickable「夜间卡片背景颜色」 | `bookshelfCardColorDark` | 同上 |
| Switch「紧凑详情」 | `bookshelfLayoutCompact` | 仅列表 |
| Slider「列表封面宽度」 | `bookshelfListCoverWidth` | 40..120；仅列表 |
| Slider「每行列数」 | `bookshelfLayoutList{...}` | 1..5；仅列表 |
| Switch「显示更多信息」 | `showBookIntro` | 仅列表 |
| ↳ Switch「封面垂直居中」 | `bookshelfListCoverCenter` | 副标题「关闭时，封面顶部对齐。」 |
| ↳ Switch「显示最新章节」 | `bookshelfShowLatestChapter` | — |
| ↳ Switch「显示简介」 | `bookshelfShowIntro` | — |
| ↳ ↳ Switch「简介显示在封面和信息下方」 | `bookshelfListIntroBelowContent` | 仅 `bookshelfShowIntro && layoutMode == 0` |
| ↳ ↳ Slider「简介行数」 | `bookshelfIntroMaxLines` | 0..10；0 时副标题「显示全部简介」，否则「显示 N 行简介」 |
| ↳ Switch「显示标签」 | `bookshelfShowTag` | — |
| ↳ ↳ Clickable「标签显示内容」 | `bookshelfShowCustomTags` / `ShowSourceTags` / `ShowWordCount` | 打开子对话框三项勾选；副标题是已选项用「 · 」连起来，空则「未选择显示内容」 |
| ↳ ↳ Switch「自定义标签颜色」 | `enableCustomTagColors` | — |
| ↳ ↳ Clickable「管理标签颜色」 | `customTagColors` | 仅 `enableCustomTagColors`，开 `LabelColorManageSheet` |

**角标与信息**（`:558`）
| 控件 | 字段 |
| --- | --- |
| Switch「显示未读标志」 | `showUnread` |
| Switch「显示新章节更新标志」 | `showUnreadNew` |
| Switch「显示等待更新数量」 | `showWaitUpCount` |
| Switch「显示分组书籍数量」 | `showBookCount` |
| Switch「显示上次更新时间」 | `showLastUpdateTime` |
| Switch「显示书籍类型」 | `showTip` |

**其他**（`:614`）
| 控件 | 字段 | 说明 |
| --- | --- | --- |
| Switch「搜索按钮优先打开搜索页面」 | `bookshelfSearchActionDirectToSearch` | 副标题「开启：点击搜索，长按筛选；关闭：点击筛选，长按搜索。」 |
| Switch「显示快速滚动条」 | `showBookshelfFastScroller` | — |
| Switch「显示更多分组按钮」 | `shouldShowExpandButton` | — |
| Slider「书架更新数量限制」 | `bookshelfRefreshingLimit` | 0..100；0 时「无限制」，否则「N 本」 |

**通用项**（在两个分支之外，:539/:549）
| 控件 | 字段 | 范围 |
| --- | --- | --- |
| Slider「标题最大行数」 | `bookshelfTitleMaxLines` | 1..5 |
| Switch「封面阴影」 | `bookshelfCoverShadow` | — |

**注意两个不受布局模式限制的项**（`:539` 与 `:549` 在 `AnimatedVisibility` 外面）：标题最大行数与封面阴影在任何布局下都显示。

### 2.17 分组管理面板（`GroupManageSheet.kt` 377 行）

标题两态：非编辑「分组管理」/ 编辑「编辑分组」。
- 顶部 + 按钮（contentDescription「添加」），点开菜单 4 项：「新建分组」/「AI 自动分组」/「新建标签分组」/「同步标签分组」。
- 网格里每项有编辑按钮（contentDescription「编辑」）。

### 2.18 卡片视觉规格（`BookItem.kt`，逐字）

**`BookshelfGridItem`（:80）**

```kotlin
Box(modifier.fillMaxWidth()
        .clip(RoundedCornerShape(4.dp))
        .then(if (isSelected) background(secondaryContainer) else Modifier)
        .combinedClickable(role = Button, onClick, onLongClick)
        .semantics(mergeDescendants = true) { contentDescription = label; role = Button; if (isSelected) selected = true }
) {
    Column(horizontalAlignment = CenterHorizontally, modifier = align(Center).width(coverWidth.dp)) {
        BookshelfItemCover(coverShadow) {
            if (gridStyle == 1) {   // 紧凑：标题压在封面上
                AppText(title,
                    style = (if (titleSmallFont) labelSmall else labelMedium).copy(color = White, shadow = Shadow(Black@0.5, blur 4f)),
                    textAlign = if (titleCenter) Center else Start,
                    maxLines = 2, overflow = Ellipsis,
                    modifier = align(BottomStart).fillMaxWidth()
                        .background(Brush.verticalGradient([Transparent, Black@0.7f]))
                        .padding(4.dp))
            }
        }
        if (gridStyle == 0) {       // 标准：标题在封面下
            AppText(title,
                style = if (titleSmallFont) labelSmall else labelMedium,
                maxLines = titleMaxLines, overflow = Ellipsis,
                textAlign = if (titleCenter) Center else Start,
                modifier = fillMaxWidth().padding(start = 4, end = 4, bottom = 4))
        }
    }
}
// gridStyle == 2（仅封面）两个分支都不进，只画封面
```

`BookshelfItemCover`：`padding(4.dp).fillMaxWidth().aspectRatio(5f/7f).then(if (coverShadow) shadow(4.dp, RoundedCornerShape(4.dp))).clip(RoundedCornerShape(4.dp))`

**`BookshelfListItem`（:152）**

```kotlin
NormalCard(
    modifier.fillMaxWidth().padding(vertical = 4.dp).semantics(...),
    cornerRadius = 8.dp,
    containerColor = if (isSelected) secondaryContainer
                     else if (cardColor != 0) Color(cardColor)
                     else cardContainer,
) {
    Row(fillMaxWidth, CenterVertically) {
        Box(align(if (bookshelfListCoverCenter) CenterVertically else Top).width(coverWidth.dp)) {
            BookshelfItemCover(coverShadow) { cover }
        }
        Column(weight(1f).padding(top = 4, bottom = 4, end = 8, start = 4), Center) {
            Row(Top) {
                AppText(title, titleMediumEmphasized, maxLines = titleMaxLines, Ellipsis, weight(1f))
                titleEnd?.let { Box(padding(top = 4, start = 4)) { it() } }
            }
            subTitle?.let { AppText(it, bodySmall, maxLines = 1, Ellipsis) }
            if (!isCompact) {
                descAnnotated?.let { AppText(it, labelSmallEmphasized, maxLines = descMaxLines) }
                    ?: desc?.let { AppText(it, labelSmallEmphasized, maxLines = descMaxLines) }
            }
            extra?.let { Row(CenterVertically, content = it) }
            columnContent?.invoke(this)
        }
    }
    bottomContent?.invoke()
}
if (bookshelfShowDivider) {
    HorizontalDivider(padding(horizontal = 16.dp), thickness = 0.5.dp,
        color = outlineVariant.copy(alpha = 0.5f))
}
```

**`BookItem` 主分发（:674）的组装规则**：

| 字段 | 列表模式下传什么 |
| --- | --- |
| `title` | `if (locked) "" else book.name` |
| `titleEnd` | 锁定或未读数为 0 时 null；否则 `TextCard(unreadText, icon = if (showUpdateBadge) Update else null, iconSize = 12.dp, cornerRadius = 4.dp, hPad = 4, vPad = 0)` |
| `subTitle` | 锁定 null；紧凑模式 `stringResource(R.string.author_read, author, unreadCount)`（「%1$s • %2$d章未读」）；否则 `book.author` |
| `desc` | 锁定 ""；否则 `book.durChapterTitle ?: ""` |
| `columnContent` | 锁定 null；`showListDetails`（列表 + 非紧凑 + `showBookIntro`）时才是标签行 + 简介 |
| `bottomContent` | 仅 `showIntroBelowContent` 时，`GlassCard(padding 4, cornerRadius 4)` 里放简介 |
| `extra` | `showListDetails && bookshelfShowLatestChapter` 时：`showLastUpdateTime && !isLocal` 先出「N 前」时间，再出最新章节（weight 1f，maxLines 1，颜色 onSurface@0.5） |

**标签行**：`Row(fillMaxWidth, padding vertical 4, horizontalScroll)` + `spacedBy(4.dp)`，每个 `TextCard(text, backgroundColor = 自定义色或 secondaryContainer, contentColor = 自定义色或 primary, cornerRadius = 4, hPad = 6, vPad = 2, textStyle = labelSmallEmphasized)`。

**简介缓存（`:213-250`，load-bearing）**：`object formattedIntroCache` —— `LinkedHashMap<String, String?>(64, 0.75f, accessOrder = true)`，`MAX_ENTRIES = 500`，key = `"$maxLines|$intro"`，`synchronized` 内查写。注释原文：

> LazyGrid/LazyList 滚出可视范围的条目会离开组合，其 remember 被丢弃，滚回来又重建，于是每本含长简介的书会被反复 Jsoup 解析——400+ 本书上下滚动时足够把主线程打爆。

`maxLines == 0` 时用 `formatIntroText`（全量），否则 `formatSummaryText`（摘要）。

**锁定书（`:979`）**：封面模糊 `animateDpAsState(if (locked && RuntimeBlurSupported) PrivateLockedCoverBlurRadius else 0.dp, tween(320))`、遮罩 `animateFloatAsState(if (locked) 1f else 0f, tween(260))`。注释：

> 之所以不整体模糊卡片，是因为整体 blur 会把封面的圆角与阴影一起糊掉。

锁定态**不渲染**：未读角标、来源标签、书名、章节、标签、简介、最新章节 —— 它们都是真实信息。

### 2.19 文案表（`values-zh-rCN/strings.xml`，逐字）

**页面与空态**
| key | 中文 |
| --- | --- |
| bookshelf | 书架 |
| bookshelf_empty | 书架还空着，先去搜索书籍或从发现里添加吧！ |
| bookshelf_empty_global_search | 没有书籍，尝试全局搜索 |
| global_search | 全局搜索 |
| bookshelf_selected_count | 已选%1$d本 |
| bookshelf_total_count | 共%1$d本 |
| book_count | %1$d 本 |
| cancel_select | 取消选择 |
| selection_mode | 选择模式 |
| bookshelf_filter | 筛选书架 |

**顶栏菜单 11 项**：add_remote_book 远程书籍 / book_local 添加本地 / update_toc 更新目录 / layout_setting 布局设置 / group_manage 分组管理 / add_url 添加书籍网址 / selection_mode 选择模式 / bookshelf_management 书架管理 / export_bookshelf 导出书单 / import_bookshelf 导入书单 / log 日志

**编辑态 6 项**：select_all 全选 / invert_selection 反选 / draw 提醒（缓存确认标题）/ move_to_group 移入分组 / private_group 设为隐私分组 / delete_selected 删除选中

**弹窗**
| key | 中文 |
| --- | --- |
| sure_cache_book | 是否确认开始缓存？ |
| delete | 删除 |
| delete_book_file | 删除源文件 |
| add_book_url | 添加书籍网址 |
| ok / cancel | 确认 / 取消 |

**设置面板**：bookshelf_layout 书架布局 / group 分组 / group_style 分组样式 / hide_empty_groups 隐藏空分组 / sort 排序 / sort_order 排序方向 / ascending_order 升序 / descending_order 降序 / bookshelf_section_layout 布局 / bookshelf_section_badge 角标与信息 / other 其他 / folder_layout_mode 文件夹布局模式 / folder_list_style 文件夹列表样式 / number_rows_columns 每行列数 / list_cover_width 列表封面宽度 / grid_cover_width 网格封面宽度 / layout_mode 布局模式 / layout_mode_list 列表 / layout_mode_grid 网格 / grid_style 网格模式 / compact_title_font 紧凑标题字体 / center_aligned_title 标题居中 / show_divider_line 显示分隔线 / day_card_bg_color 日间卡片背景颜色 / night_card_bg_color 夜间卡片背景颜色 / compact_details 紧凑详情 / show_more_info 显示更多信息 / center_cover_vertically 封面垂直居中 / center_cover_vertically_description 关闭时，封面顶部对齐。 / show_latest_chapter 显示最新章节 / show_synopsis 显示简介 / show_synopsis_below_content 简介显示在封面和信息下方 / synopsis_lines 简介行数 / show_all_synopsis 显示全部简介 / show_lines_synopsis 显示 %1$d 行简介 / show_tags 显示标签 / bookshelf_tag_content 标签显示内容 / bookshelf_tag_custom 用户标签 / source_categories 书源分类 / bookshelf_tag_word_count 字数 / bookshelf_tag_none 未选择显示内容 / custom_tag_colors 自定义标签颜色 / manage_tag_colors 管理标签颜色 / max_title_lines 标题最大行数 / cover_shadow 封面阴影 / show_unread 显示未读标志 / show_unread_new 显示新章节更新标志 / show_wait_up_count 显示等待更新数量 / show_book_count 显示分组书籍数量 / show_last_update_time 显示上次更新时间 / show_tip 显示书籍类型 / search_filter_first 搜索按钮优先打开搜索页面 / bookshelf_search_button_hint 开启：点击搜索，长按筛选；关闭：点击筛选，长按搜索。 / show_bookshelf_fast_scroller 显示快速滚动条 / show_bookshelf_tab_menu 显示更多分组按钮 / bookshelf_update_limit 书架更新数量限制 / refresh_limit_unlimited 无限制 / refresh_limit_books %1$d 本 / screen_landscape 横向 / screen_portrait 竖向 / horizontal_cover_count 横排封面数量

**排序 6 档**：bookshelf_px_0 按阅读时间 / bookshelf_px_1 按更新时间 / bookshelf_px_2 按书名 / bookshelf_px_3 手动排序 / bookshelf_px_4 综合排序 / bookshelf_px_5 按作者

**分组样式 3 档**（`arrays.xml` `group_style`）：标签 / 隐藏标签 / 文件夹
**网格模式 3 档**（`arrays.xml` `bookshelf_grid_layout`）：标准 / 紧凑 / 仅封面

**私密**
| key | 中文 |
| --- | --- |
| private_locked_group_title | 该分组已隐藏 |
| private_locked_group_desc | 验证后查看该分组内的书籍。 |
| private_content_no_password | 请先设置本地密码，才能使用私密分组与私密书籍。 |
| private_verify_and_view | 验证并查看 |
| set_local_password | 设置本地密码 |
| private_unlock_password_title | 输入本地密码 |
| private_hidden_label | 已隐藏 |

**书籍类型**：audio 音频 / manga 漫画 / noval 小说 / local 本地 / web_file 网页文件 / is_unread 未读 / author_read %1$s • %2$d章未读

**分组管理**：group_manage 分组管理 / group_edit 编辑分组 / group_add 新建分组 / ai_auto_group AI 自动分组 / tag_group_add_rule 新建标签分组 / tag_group_sync 同步标签分组 / group_name 分组名称 / add 添加 / edit 编辑 / all 全部 / hide 隐藏

---


## 三、ArkUI 能力事实（动笔前必须知道的边界）

> 这一节只写「上游那么做，本机 ArkUI 能不能照做」。能照做的给签名；做不到的明确写「已知偏离」并说明代价，**不许在实现时悄悄换成别的行为**。

### 3.1 分组横滑：用 Swiper，不用 Tabs

上游是 `HorizontalPager`（Compose），本机对应物是 `Swiper`。

签名（`component/swiper.d.ts`，逐字）：
- `(controller?: SwiperController): SwiperAttribute`（:943）
- `index(value: number): SwiperAttribute`（:1397）
- `loop(value: boolean): SwiperAttribute`（:1533）
- `duration(value: number): SwiperAttribute`（:1556）
- `curve(value: Curve | string | ICurve): SwiperAttribute`（:1859）
- `indicator(value: DotIndicator | DigitIndicator | boolean): SwiperAttribute`（:1471）
- `onChange(event: Callback<number>): SwiperAttribute`（:1880）
- `onAnimationStart(event: OnSwiperAnimationStartCallback)`（:2029）/ `onAnimationEnd(...)`（:2046）/ `onGestureSwipe(...)`（:2063）
- `cachedCount(value: number): SwiperAttribute`（:1631）
- `nestedScroll(value: SwiperNestedScrollMode): SwiperAttribute`（:2086）

`SwiperController`（:29 起的类）：`showNext()`、`showPrevious()`、`changeIndex(index: number, useAnimation?: boolean)`、`changeIndex(index: number, animationMode?: SwiperAnimationMode | boolean)`、`finishAnimation(callback?: VoidCallback)`。

对应关系表：

| 上游（Compose） | 本机（ArkUI） | 注意 |
| --- | --- | --- |
| `HorizontalPager(state)` | `Swiper(controller)` | 必须 `.loop(false)`（上游不分页循环） |
| `pagerState.animateScrollToPage(i)` | `controller.changeIndex(i, true)` | |
| `pagerState.scrollToPage(i)` | `controller.changeIndex(i, false)` | |
| `snapshotFlow { settledPage }` | `.onChange((index) => ...)` | Swiper 的 onChange 在动画结束时触发，语义接近 settledPage |
| `beyondViewportPageCount = 0` | `.cachedCount(0)` | |
| `key = { groups[it].groupId }` | **无直接对应** | 见下 |
| `rememberPagerState(initialPage)` | `.index(initialIndex)` | |

**两条必须知道的差异**：

1. **`.index(n)` 不是双向绑定**。设了 `.index(2)` 之后用户横滑到第 3 页，再把它设回 2 不会生效（值没变）。所以 `onChange` 里必须把 index 同步回 `@State selectedGroupIndex`，需要主动跳页时再设同一个字段。
2. **分组数量变化时 Swiper 的页内容要能重建**。上游用 `key(groupOrderKey)` 强制重建 pagerState。本机做法：`Swiper` 里用 `ForEach(this.groups, ..., (g) => String(g.groupId))`，keyGenerator 取 groupId，数量变化时 ArkUI 会按 key 复用/重建。

**为什么不用 Tabs**：Tabs 的 `barPosition` 会把 tabBar 画出来。「隐藏标签」形态（bookGroupStyle==1）下 tabBar 必须不出现，用 Tabs 就得 `.barHeight(0)` 再处理手势冲突；「文件夹」形态（==2）下横滑根本不该存在。Swiper 没有 bar，语义就是「一组可横滑的页」，三种形态都能用同一套。

### 3.2 拖拽排序

签名（`component/grid.d.ts` / `component/list.d.ts`）：
- `editMode(value: boolean): GridAttribute`（grid.d.ts:633）/ `editMode(value: boolean)`（list.d.ts:1151）
- `supportAnimation(value: boolean)`（grid.d.ts:765）
- `onItemDragStart(event: OnItemDragStartCallback)`（grid.d.ts:799 / list.d.ts:1744）—— 回调返回拖拽预览的 builder
- `onItemDragEnter(event: OnItemDragEnterCallback)`（grid.d.ts:811）
- `onItemDragMove(event: ItemDragInfo, itemIndex: number, insertIndex: number)`（grid.d.ts:823 / list.d.ts:1768）
- `onItemDragLeave(event: OnItemDragLeaveCallback)`（grid.d.ts:835）
- `onItemDrop(event: ItemDragInfo, itemIndex: number, insertIndex: number, isSuccess: boolean)`（grid.d.ts:848 / list.d.ts:1800）
- `editModeOptions(value: EditModeOptions)`（grid.d.ts:969 / list.d.ts:1507）

**已知偏离（必须写进汇报）**：上游 `rememberReorderableLazyGridState` 在拖拽时把被拖项留在原位并降到 50% 透明、其余项带让位动画；ArkUI 的拖拽是**被拖项从原位移除、系统另画一个预览跟手指**，`onItemDrop` 之后才重排。所以「原位留半透明」做不到。不要为了像而上自己写一套手势模拟——那会和系统拖拽打架。

触发条件照抄上游：`canReorderBooks = isEditMode && !isSearch && (group.bookSort >= 0 ? group.bookSort : bookshelfSort) == 3 && isSelectedGroup`。**只有排序模式 3（手动排序）才允许拖**。

### 3.3 下拉刷新

签名（`component/refresh.d.ts`）：
- `(value: RefreshOptions): RefreshAttribute`（:268）
- `RefreshOptions`（:121）：`refreshing: boolean`（:134，支持 `$$` 双向绑定）、`promptText?: ResourceStr`（:182）、`builder?: CustomBuilder`（:204）、`refreshingContent?: ComponentContent`（:223）；`offset?`（:150）与 `friction?`（:166）**已 deprecated since 11，不要用**
- `onStateChange(callback: (state: RefreshStatus) => void)`（:293）
- `onRefreshing(callback: () => void)`（:305）
- `pullToRefresh(value: boolean)`（:352）
- `pullDownRatio(ratio: Optional<number>)`（:400）
- `RefreshStatus`（:28）：Inactive / Drag / OverDrag / Refresh / Done

**两条约束**：
1. `Refresh` 只能包一个滚动容器。上游 `AppPullToRefresh` 也只包滚动区，注释「包整个 Column 的话顶栏会跟着一起下移」——这一点两边一致，照做。
2. 内容不足一屏时也要能下拉。ArkUI 的 Grid 若不撑满高度，Refresh 的下拉区域会缩小。做法：Grid 外层 `Column().height('100%')`，Grid `.layoutWeight(1)`。

### 3.4 12 个浮层 + 1 个阻塞态怎么落

| 上游浮层 | 本机手段 | 理由 |
| --- | --- | --- |
| ConfigSheet（书架布局，742 行） | `bindSheet` | 大面板，需要拖拽关闭与半模态 |
| GroupManageSheet | `bindSheet` | 同上 |
| LogSheet | `bindSheet` | 同上 |
| ImportSheet / ExportSheet | `bindSheet` | 同上 |
| GroupMenu（分组切换） | `bindMenu` | 下拉菜单语义 |
| 顶栏非编辑态 11 项菜单 | `bindMenu` | 同上 |
| PrivatePassword | `AlertDialog`（含 TextInput） | 需要键盘 |
| BatchDownloadConfirmDialog | `AlertDialog` | 确认框 |
| DeleteBooksConfirmDialog | `AlertDialog` + 复选框 | 确认框 + 一个可选勾选 |
| GroupSelectSheet（选目标分组） | `bindSheet` | 列表选择 |
| GroupEditSheet（改分组名） | `bindSheet` + TextInput | 表单 |
| AddUrlDialog | `AlertDialog` + TextInput | 单行输入 |
| 加载中遮罩（阻塞态，不计入 12） | 自绘全屏 Stack | 不走 `activeOverlay`，由 `isLoading` 独立分支渲染 |
| 编辑态浮条 | 自绘 Stack 顶部吸附 | 上游也是自绘的 |

签名：`bindSheet(isShow: boolean, builder: CustomBuilder, options?: SheetOptions)`（common.d.ts:21649）；`bindMenu(content, options?)`（:21466）、`bindMenu(isShow: boolean, content, options?)`（:21480）；`bindPopup(show, popup)`（:21452）。

**互斥的保证方式**：上游 `activeOverlay` 是**单个字段**，同一时刻只可能有一个浮层。本机必须照做——用**一个** `@State activeOverlay: string = ''`（取值就是那 12 个名字），所有 `isShow` 都从它派生。**不许每个浮层各给一个 `@State showXxx: boolean`**，那会让「同时打开两个」变成可能，而上游不允许。

### 3.5 文件夹过渡与预测性返回

上游：`SeekableTransitionState` + `PredictiveBackHandler` + 480ms + scale 1.2/0.8，**返回手势能跟手拖**。

本机能做到的：`animateTo({ duration: 480, curve: Curve.FastOutSlowIn }, () => { this.isInFolderRoot = !this.isInFolderRoot })` 配合 `TransitionEffect.OPACITY.combine(TransitionEffect.scale({ x: 1.2, y: 1.2 }))`（进）/ `scale({ x: 0.8, y: 0.8 })`（出）。

**已知偏离（必须写进汇报）**：ArkUI **没有预测性返回 API**。`onBackPress` 只能返回 `true`/`false`，拿不到手势进度，所以返回键是「按下即播完 480ms」，不能跟手。不要伪造一个假的跟手动画（那违反 T1 定的红线：动效不得虚假表达）。

### 3.6 快速滚动条

上游 `FastScrollLazyVerticalGrid` 自带常驻快速滚动条 + 拖动时显示分组/字母预览。ArkUI 的 `Grid.scrollBar(BarState.On)` 只是系统滚动条，**没有拖动预览**。

降级为 `Grid.scrollBar(this.settings.showBookshelfFastScroller ? BarState.On : BarState.Off)`，并在汇报里写明「拖动预览未实现」。

### 3.7 HDS 组件用不用

| HDS 组件 | 用不用 | 理由 |
| --- | --- | --- |
| `HdsSnackBar` | **用** | 对应上游 `ShowSnackbar` 效果，签名 `constructor(uiContext: UIContext)` + `show(icon, message, operation, style?)` |
| `HdsListItem` / `HdsListItemCard` | **不用** | 上游列表行是 4~5 层信息（标题+副标题+章节+横向标签行+折叠简介），`textItem`/`suffixItem` 体系装不下横向滚动标签行 |
| `HdsActionBar` | **不用** | 上游编辑态 6 个动作在**顶栏**不是底栏，搬到 HdsActionBar 会改变位置（违反红线一） |
| `HdsSideBar` | **不用** | 分组管理是浮层不是侧栏；侧栏属于 T4 多端 |
| `hdsEffect`（按压阴影/点光） | **不用** | 上游书架没有这两种效果，加了就是「上游没有的装饰」 |

一句话：本任务 HDS 只用于 Snackbar，其余不匹配。

### 3.8 LazyForEach 与简介缓存

- 网格/列表必须用 `LazyForEach`（上游 `LazyVerticalGrid`/`LazyList`，注释「只创建视口内 + cachedCount 的项」）。需要实现 `IDataSource`（`totalCount` / `getData` / `registerDataChangeListener` / `unregisterDataChangeListener`）。
- 简介缓存照抄上游思路（500 条上限、key 为「行数|简介」），但 **ArkTS 的 `Map` 放在 `@State` 里不会触发刷新**，必须放普通私有字段：`private introCache: Map<string, string> = new Map()`，配一个 `private introCacheKeys: string[] = []` 做 LRU 淘汰。

---

## 四、待办账本

> 状态一栏只有两种合法取值：`未做，挂号` 或 `已做，见 <文件:行号>`。**不许写「基本完成」「部分实现」。**
> 本任务（T3）负责第 1–33 项；第 34–40 项挂号到别处；第 41–52 项是配套资产。

### 4.1 数据层（1–6）

| # | 待办 | 上游位置 | 状态 |
| --- | --- | --- | --- |
| 1 | `BookshelfSettings` 51 字段全量（含默认值逐字） | `domain/model/settings/BookshelfSettings.kt` | 未做，挂号 |
| 2 | `BookGroup` 14 个内置 ID 常量（负数） | `data/entities/BookGroup.kt:32-43` | 未做，挂号 |
| 3 | `BookShelfItem` 23 字段 + 7 个派生方法 | `ui/main/bookshelf/BookShelfItem.kt` | 未做，挂号 |
| 4 | `BookGroupUi` 8 字段 | `ui/main/bookshelf/BookGroupUi.kt` | 未做，挂号 |
| 5 | `BookshelfUiState` 37 字段（含 3 个锁定判定方法） | `ui/main/bookshelf/BookshelfUiState.kt` | 未做，挂号 |
| 6 | `BookshelfOverlay` 12 项 + `BookshelfIntent` 35 项 + `BookshelfEffect` 3 项 | `BookshelfUiState.kt` | 未做，挂号 |

### 4.2 主壳与顶栏（7–13）

| # | 待办 | 上游位置 | 状态 |
| --- | --- | --- | --- |
| 7 | 标题四分支构建（含 `(N)` 尾巴） | `BookshelfViewModel.kt:921-947` | 未做，挂号 |
| 8 | 顶栏：加载中态 / 副标题 / 编辑态关闭按钮 | `BookshelfScreen.kt:1328` | 未做，挂号 |
| 9 | 搜索按钮双语义（短按/长按由 `bookshelfSearchActionDirectToSearch` 决定） | `BookshelfScreen.kt:1328` | 未做，挂号 |
| 10 | 内联搜索框展开/收起（expandVertically + fadeIn） | `BookshelfScreen.kt:1328` | 未做，挂号 |
| 11 | 编辑态 6 个动作 | `BookshelfScreen.kt:1328` | 未做，挂号 |
| 12 | 非编辑态 11 项菜单 | `BookshelfScreen.kt:1328` | 未做，挂号 |
| 13 | 编辑态浮条（已选 N 本 / 共 M 本 / 分组名 chip） | `BookshelfScreen.kt:1200-1270` | 未做，挂号 |

### 4.3 三形态与内容区（14–24）

| # | 待办 | 上游位置 | 状态 |
| --- | --- | --- | --- |
| 14 | bookGroupStyle=0 标签形态（顶栏底部 tab 行 + 横滑分页） | `BookshelfScreen.kt:229-1330` | 未做，挂号 |
| 15 | bookGroupStyle=1 隐藏标签形态（无可见 tab 行） | 同上 | 未做，挂号 |
| 16 | bookGroupStyle=2 文件夹形态（根层分组卡片网格） | 同上 | 未做，挂号 |
| 17 | 文件夹进出过渡 480ms + scale 1.2/0.8 | 同上 | 未做，挂号 |
| 18 | 分组锁定只锁内容区（Crossfade 220ms，相邻分组仍可滑） | 同上 | 未做，挂号 |
| 19 | 空态两分支（搜索态带「全局搜索」按钮 / 非搜索态） | `BookshelfScreen.kt:1646` | 未做，挂号 |
| 20 | 横竖屏各一套布局（4 组字段 × 2 方向） | 同上 | 未做，挂号 |
| 21 | 拖拽排序（仅排序模式 3） | 同上 | 未做，挂号 |
| 22 | 点击三分支 / 长按两分支 | 同上 | 未做，挂号 |
| 23 | 下拉刷新（enabled 由分组 enableRefresh 与编辑态共同决定） | 同上 | 未做，挂号 |
| 24 | 每个分组独立滚动位置（groupGridStates） | 同上 | 未做，挂号 |

### 4.4 卡片（25–30）

| # | 待办 | 上游位置 | 状态 |
| --- | --- | --- | --- |
| 25 | 网格卡三种 gridStyle（标准 / 紧凑 / 仅封面） | `BookItem.kt:80` | 未做，挂号 |
| 26 | 列表卡（封面居中/顶部、紧凑、分隔线、卡片底色） | `BookItem.kt:152` | 未做，挂号 |
| 27 | 列表卡四层信息（标题+未读角标 / 副标题 / 章节 / 标签行 / 简介 / 最新章节） | `BookItem.kt:674` | 未做，挂号 |
| 28 | 简介 500 条 LRU 缓存 | `BookItem.kt:213-250` | 未做，挂号 |
| 29 | 锁定书（封面模糊 + 遮罩 + 全部文字脱敏） | `BookItem.kt:979` | 未做，挂号 |
| 30 | 分组卡片三种列表样式（分组 / 紧凑列表 / 横排封面数量） | `BookItem.kt:327/452/491/557` | 未做，挂号 |

### 4.5 浮层（31–33）

| # | 待办 | 上游位置 | 状态 |
| --- | --- | --- | --- |
| 31 | 布局设置面板 30+ 项（5 个分组、条件显隐、slider 区间逐字） | `BookshelfConfigSheet.kt` 742 行 | 未做，挂号 |
| 32 | 分组管理面板（编辑态两标题、+ 菜单 4 项、每项编辑按钮） | `GroupManageSheet.kt` 377 行 | 未做，挂号 |
| 33 | 其余 10 个浮层（12 个减掉上面两个） | `BookshelfScreen.kt:1402-1615` | 未做，挂号 |

### 4.6 挂号到别处（34–40）

| # | 待办 | 为什么不在本任务 | 归到 |
| --- | --- | --- | --- |
| 34 | 书籍详情页（点书进入） | 是 T2 的 5.6 详情页骨架 | T2 |
| 35 | 全局搜索页 | T2 待办账本第 8 项 | T2 |
| 36 | 书架管理页（`BookshelfManageScreen` 1,777 行） | 独立页面，规模与本页相当 | T9（待立项） |
| 37 | 导入/导出书单的真实文件读写 | 依赖 FilePicker 与文件系统权限 | T8 |
| 38 | 书源更新（`upAllBookToc` / `upToc` / 等待队列） | 依赖书源与网络层 | 后端接入阶段 |
| 39 | 生物识别解锁 | 依赖 `@kit.UserAuthenticationKit` | T8 |
| 40 | 侧栏形态（宽屏） | 属多端适配 | T4 |

### 4.7 配套资产（41–52）

| # | 待办 | 说明 | 状态 |
| --- | --- | --- | --- |
| 41 | `string.json` 新增 ≥90 条文案 | 见 2.19，逐条照抄 | 未做，挂号 |
| 42 | 排序 6 档文案数组 | `bookshelf_px_0`..`_5` | 未做，挂号 |
| 43 | 分组样式 3 档文案数组 | 标签 / 隐藏标签 / 文件夹 | 未做，挂号 |
| 44 | 网格模式 3 档文案数组 | 标准 / 紧凑 / 仅封面 | 未做，挂号 |
| 45 | 删除 `components/GroupTabs.ets` | 上游没有「分组是筛选器」这个设计 | 未做，挂号 |
| 46 | 删除 `components/SortBar.ets` | 上游排序在布局设置面板里，没有工具条 | 未做，挂号 |
| 47 | 重写 `model/BookView.ets` | 11 字段 → 23 字段 + 派生 | 未做，挂号 |
| 48 | 重写 `mock/MockBooks.ets` | 要能演示三形态、锁定、拖拽、空态 | 未做，挂号 |
| 49 | `components/BookCard.ets` / `BookRow.ets` 重写 | 对齐 25–27 项 | 未做，挂号 |
| 50 | `components/BookCover.ets` 保留但补 5:7 与圆角 4 | 上游 `aspectRatio(5f/7f)` + `RoundedCornerShape(4.dp)` | 未做，挂号 |
| 51 | `EmptyState.ets` 支持「带按钮」变体 | 搜索态空态有「全局搜索」按钮 | 未做，挂号 |
| 52 | 无障碍标签（`contentDescription` + `selected` 语义） | 上游 `semantics(mergeDescendants=true){contentDescription; role; selected}` | 未做，挂号 |

---

## 五、实现规格

> 这一节按文件写。**每个文件先说「为什么建它」，再说「里面必须有什么」。**
> 不许把 3,000 行塞进一个 `BookshelfPage.ets`——那是阅读器工程「一个 Index 装所有」的老路，本项目不重复。

### 5.1 文件清单

| 文件 | 动作 | 行数量级 | 理由 |
| --- | --- | --- | --- |
| `model/BookView.ets` | **重写** | 220 | 11 字段 → 23 字段 + 7 派生 + BookGroup 14 个 ID 常量 |
| `model/BookshelfView.ets` | **新建** | 180 | BookshelfUiState 37 字段、BookshelfOverlay 12 项、BookshelfIntent 35 项 |
| `model/BookshelfSettings.ets` | **新建** | 160 | 51 字段 + 默认值 + 6 档排序枚举 |
| `mock/MockBooks.ets` | **重写** | 260 | 要能演示三形态 / 锁定 / 拖拽 / 空态 |
| `pages/BookshelfPage.ets` | **重写** | 420 | 只做「组装」，不做卡片细节 |
| `components/bookshelf/ShelfTopBar.ets` | 新建 | 200 | 第 8–13 项 |
| `components/bookshelf/ShelfGridItem.ets` | 新建 | 150 | 第 25 项（三种 gridStyle） |
| `components/bookshelf/ShelfListItem.ets` | 新建 | 220 | 第 26–27 项（四层信息） |
| `components/bookshelf/ShelfGroupCard.ets` | 新建 | 170 | 第 30 项（三种列表样式） |
| `components/bookshelf/ShelfEditBar.ets` | 新建 | 110 | 第 13 项（编辑态浮条） |
| `components/bookshelf/ShelfLockedPanel.ets` | 新建 | 90 | 第 18 项（分组锁定页） |
| `components/bookshelf/ShelfConfigSheet.ets` | 新建 | 620 | 第 31 项（30+ 设置项） |
| `components/bookshelf/ShelfGroupManageSheet.ets` | 新建 | 260 | 第 32 项 |
| `components/bookshelf/ShelfOverlays.ets` | 新建 | 340 | 第 33 项（其余 11 个） |
| `components/bookshelf/IntroCache.ets` | 新建 | 70 | 第 28 项（500 条 LRU） |
| `resources/base/element/string.json` | **追加** | +90 条 | 第 41–44 项 |
| `components/GroupTabs.ets` | **删除** | — | 第 45 项 |
| `components/SortBar.ets` | **删除** | — | 第 46 项 |
| `components/EmptyState.ets` | 修改 | +30 | 第 51 项（带按钮变体） |
| `components/BookCover.ets` | 修改 | +10 | 第 50 项（5:7 + 圆角 4） |

**不许动**：`theme/Tokens.ets`（不加新 token）、`pages/Index.ets`（主壳归 T2）、其余四个 tab 页、`components/BookStrip.ets`（首页用）。

### 5.2 model/BookView.ets

必须包含：

```ts
// 与上游 data/entities/BookGroup.kt:32-43 逐字一致，不许改成 0/1/2/3
export const BOOK_GROUP_ID_ROOT: number = -100;
export const BOOK_GROUP_ID_ALL: number = -1;
export const BOOK_GROUP_ID_LOCAL: number = -2;
export const BOOK_GROUP_ID_AUDIO: number = -3;
export const BOOK_GROUP_ID_NET_NONE: number = -4;
export const BOOK_GROUP_ID_LOCAL_NONE: number = -5;
export const BOOK_GROUP_ID_MANGA: number = -7;
export const BOOK_GROUP_ID_TEXT: number = -8;
export const BOOK_GROUP_ID_ERROR: number = -11;
export const BOOK_GROUP_ID_READING: number = -20;
export const BOOK_GROUP_ID_UNREAD: number = -21;
export const BOOK_GROUP_ID_READ_FINISHED: number = -22;
export const BOOK_GROUP_ID_READ_FINISHED_UPDATE: number = -23;
export const BOOK_GROUP_ID_READ_FINISHED_COMPLETE: number = -24;
```

`BookShelfItem` 23 个字段逐个照 2.5。**注意 ArkTS 没有 Kotlin 的 `val ... get()`，派生方法写成普通方法**：

```ts
export class BookShelfItem {
  bookUrl: string = '';
  // ... 22 个字段
  displayCover(): string { return this.customCoverUrl && this.customCoverUrl.length > 0 ? this.customCoverUrl : this.coverUrl; }
  isLocal(): boolean { return (this.type & BOOK_TYPE_LOCAL) > 0; }
  isNew(): boolean { return this.lastCheckCount > 0; }
  unreadChapterNum(): number { return Math.max(this.totalChapterNum - this.durChapterIndex - 1, 0); }
  displayTags(showCustom: boolean, showSource: boolean, showWordCount: boolean): string[] { /* 见 2.5 */ }
}
```

**为什么用 class 不用 interface**：ArkTS 的 `@State` 对 class 实例的字段变更能触发刷新，对 interface 字面量需要整体替换。卡片里要就地改字段（如选中态），用 class 省事。

### 5.3 model/BookshelfView.ets

三个必须的联合类型。ArkTS 不支持 Kotlin 的 sealed interface，用「字符串 tag + 可选字段」：

```ts
export type OverlayKind = '' | 'addUrl' | 'privatePassword' | 'import' | 'export' | 'config'
  | 'groupManage' | 'log' | 'groupMenu' | 'groupSelect' | 'groupEdit'
  | 'batchDownload' | 'deleteBooks';

export interface ShelfOverlay {
  kind: OverlayKind;
  groupId?: number;       // groupEdit 用
  targetBookUrl?: string; // privatePassword 用
}
```

**为什么不用一个 `@State showXxx: boolean` 各管一个**：上游 `activeOverlay` 是单值，同一时刻只能有一个浮层。用 12 个 boolean 会让「同时开两个」变成可能。

### 5.4 pages/BookshelfPage.ets 结构

```
Column
├── ShelfTopBar（@Builder 传入编辑态 6 动作 / 非编辑态菜单）
├── 编辑态浮条（绝对定位吸附）
└── Refresh（只包滚动区）
    └── Stack / Swiper
        ├── 文件夹根层（bookGroupStyle==2 && isInFolderRoot）→ Grid + LazyForEach(ShelfGroupCard)
        └── Swiper（loop(false)、indicator(false)、cachedCount(0)、onChange 同步 selectedGroupIndex）
            └── ForEach(groups, key=groupId) → TabContent 语义的一页
                └── if (isGroupLocked(group)) ShelfLockedPanel else 内容区
                    └── Grid/List + LazyForEach(ShelfGridItem / ShelfListItem)
```

**Swiper 里不能直接放普通 Column 当「一页」**——Swiper 的子组件必须是 `TabContent` 或普通组件？**实测结论：Swiper 的子组件可以是任意组件**（与 Tabs 不同，Tabs 必须 TabContent）。所以这里直接 `ForEach` 生成 `Column`。

### 5.5 标题构建（第 7 项）

逐字照 `BookshelfViewModel.kt:921-947`：

```ts
private buildTitle(): string {
  let base: string = '书架';
  if (this.isSearch && this.settings.bookGroupStyle === 0) {
    base = '书架';
  } else if (this.isSearch) {
    base = this.currentGroupName.length > 0 ? this.currentGroupName : '书架';
  } else if (this.settings.bookGroupStyle === 1) {
    base = this.currentGroupName.length > 0 ? this.currentGroupName : '书架';
  } else if (this.settings.bookGroupStyle === 2) {
    base = this.isInFolderRoot ? '书架' : (this.currentGroupName.length > 0 ? this.currentGroupName : '书架');
  }
  if (this.isEditMode) { return '书架'; }
  if (this.upBooksCount > 0) { return base + ' (' + this.upBooksCount + ')'; }
  return base;
}
```

**注意**：`base` 的初值就是「书架」，四个分支里三个都赋「书架」——这不是冗余，是上游原文的结构（`when` 的 else 分支也是 `书架`）。照抄，别「优化」。

### 5.6 三形态切换

```ts
// bookGroupStyle 变了要同步 isInFolderRoot（照 BookshelfViewModel.kt:1037）
private updateBookGroupStyle(style: number): void {
  this.settings.bookGroupStyle = style;
  if (style === 2) { this.isInFolderRoot = true; } else { this.isInFolderRoot = false; }
}
```

`toggleEditMode` 同理：在文件夹根层时先退出根层（`BookshelfViewModel.kt:990`）。

### 5.7 卡片渲染参数怎么算

```ts
// 方向判定：不用 display.getDefaultDisplaySync()，用 onAreaChange 拿到的可用宽度
private isLandscape(): boolean { return this.contentWidth > this.contentHeight; }

private layoutMode(): number {
  return this.isLandscape() ? this.settings.bookshelfLayoutModeLandscape : this.settings.bookshelfLayoutModePortrait;
}
private gridCount(): number {
  return this.isLandscape() ? this.settings.bookshelfLayoutGridLandscape : this.settings.bookshelfLayoutGridPortrait;
}
private listCount(): number {
  return this.isLandscape() ? this.settings.bookshelfLayoutListLandscape : this.settings.bookshelfLayoutListPortrait;
}
private folderColumns(): number {
  const folderMode: number = this.isLandscape()
    ? this.settings.bookshelfFolderLayoutModeLandscape : this.settings.bookshelfFolderLayoutModePortrait;
  if (folderMode === 0) {
    return this.isLandscape()
      ? this.settings.bookshelfFolderLayoutListLandscape : this.settings.bookshelfFolderLayoutListPortrait;
  }
  return this.isLandscape()
    ? this.settings.bookshelfFolderLayoutGridLandscape : this.settings.bookshelfFolderLayoutGridPortrait;
}
```

**为什么不用 `display.getDefaultDisplaySync()`**：分屏、折叠屏、自由窗口下屏幕尺寸 ≠ 可用宽度。T4 任务书已定这条，这里照办。

### 5.8 简介缓存（第 28 项）

```ts
// 不放 @State：Map 的变更不会触发 UI 刷新，放进去只会白白多一次深比较
class IntroCache {
  private static readonly MAX: number = 500;
  private store: Map<string, string> = new Map<string, string>();
  private keys: string[] = [];

  get(maxLines: number, intro: string): string {
    const key: string = maxLines + '|' + intro;
    const hit: string | undefined = this.store.get(key);
    if (hit !== undefined) { return hit; }
    const value: string = maxLines === 0 ? this.fullText(intro) : this.summary(intro, maxLines);
    if (this.keys.length >= IntroCache.MAX) {
      const oldest: string = this.keys.shift() as string;
      this.store.delete(oldest);
    }
    this.store.set(key, value);
    this.keys.push(key);
    return value;
  }
  private fullText(intro: string): string { /* 去 HTML 标签 + 折叠空白 */ }
  private summary(intro: string, maxLines: number): string { /* 按 maxLines 截断 */ }
}
```

**上限 500 与 key 形状照抄上游**（`BookItem.kt:213-250`）。

### 5.9 布局设置面板（第 31 项）

30+ 项里有一半是**条件显隐**，必须照抄条件：

| 设置项 | 显隐条件 |
| --- | --- |
| 文件夹布局模式 / 每行列数×2 / 文件夹列表样式 / 横排封面数量 | `bookGroupStyle === 2` |
| 网格模式 / 每行列数（网格） / 紧凑标题字体 / 标题居中 / 网格封面宽度 | `layoutMode === 1`（网格） |
| 显示分隔线 / 紧凑详情 / 列表封面宽度 / 每行列数（列表） / 显示更多信息 | `layoutMode === 0`（列表） |
| 显示更多信息展开块 | `showBookIntro && layoutMode === 0` |
| 简介显示在封面和信息下方 | `bookshelfShowIntro && layoutMode === 0` |
| 标签显示内容 / 管理标签颜色 | `bookshelfShowTag` 开 |
| 横排封面数量 | `bookshelfGroupListStyle === 2` |
| 标题最大行数 / 封面阴影 | **无条件**（在 AnimatedVisibility 外面） |

slider 区间逐字：`bookshelfFolderLayoutGrid 1..15`、`bookshelfFolderLayoutList 1..5`、`bookshelfLayoutGrid 1..15`、`bookshelfLayoutList 1..5`、`bookshelfListCoverWidth 40..120`、`bookshelfGridCoverWidth 40..150`、`bookshelfGroupCoverCount 1..10`、`bookshelfIntroMaxLines 0..10`、`bookshelfTitleMaxLines 1..5`、`bookshelfRefreshingLimit 0..100`。

**「0 = 无限制」这类文案分支也要照抄**：`bookshelfRefreshingLimit === 0` 显示「无限制」，否则「N 本」；`bookshelfIntroMaxLines === 0` 显示「显示全部简介」，否则「显示 N 行简介」。

### 5.10 不许动的东西

- `theme/Tokens.ets`：不加新 token。需要色值时用 `$r('sys.color.*')` 直接取。
- `pages/Index.ets`：主壳归 T2。
- 其余四个 tab 页：`HomePage` / `DiscoverPage` / `RssPage` / `MyPage` 一行不改。
- `components/BookStrip.ets`：首页在用。

---

## 六、验收判据

> 每条都要能自己举证。**「看起来对了」不算。**

1. `BookshelfSettings` **51 个字段一个不少**，默认值逐字一致。举证方式：把任务书 2.3 的 51 条默认值逐行 diff 到代码里；并贴出 `grep -cE "^    val [a-zA-Z]+:"` 的结果证明是 51。
2. `BookGroup` 14 个内置 ID 是负数常量，且 `BOOK_GROUP_ID_ALL === -1`。举证：贴出常量块。
3. `BookShelfItem` 23 个字段 + 7 个派生方法齐全。举证：贴出类定义。
4. 三种 `bookGroupStyle` 都能切出来，且形态正确：0 有 tab 行能横滑、1 无 tab 行但能通过菜单切、2 先出分组卡片网格点进去才见书。
5. 文件夹进出有 480ms 过渡，且 scale 从 1.2 收到 1.0（进）/ 从 0.8 涨到 1.0（出）。
6. 分组锁定只锁内容区：锁定分组显示锁定页，但**仍能横滑到相邻分组**。这条必须上机点一次验证。
7. 编辑态：点书能选中、浮条显示「已选 N 本 · 共 M 本」、顶栏变 6 个动作。
8. 非编辑态 11 项菜单一项不少。
9. 拖拽只在排序模式 3 下可用；切到模式 0 后长按不进拖拽。
10. 网格三种 gridStyle 都出得来；「仅封面」模式没有标题。
11. 列表卡四层信息按设置显隐：`showBookIntro` 关掉后标签行与简介整块消失。
12. 锁定书：封面模糊、书名不显示、章节不显示、标签不显示、简介不显示、未读角标不显示。
13. 布局设置面板 30+ 项全部存在，且**条件显隐照 5.9 的表**。举证：逐项列出并标注显隐条件。
14. slider 区间逐字（10 个区间）。
15. 简介缓存 500 条上限生效。举证：造 600 本带简介的书，滚动后 `store.size <= 500`。
16. 空态两分支：搜索态有「全局搜索」按钮，非搜索态没有。
17. `string.json` 新增文案 ≥90 条，且 `grep -c '[一-龥]'` 在 `.ets` 里除注释外为 0（文案必须走 `$r`）。
18. `components/GroupTabs.ets` 与 `components/SortBar.ets` 已删除，且全仓无引用。
19. 构建通过：`bash scripts/build.sh debug` BUILD SUCCESSFUL，且新增 WARN 数 = 0。
20. 上机：五张截图（标签形态 / 隐藏标签形态 / 文件夹根层 / 列表卡 / 锁定页），全部 1280×2832，放进 `docs/screenshots/`。

### 6.1 以下情况不构成通过

- 「界面看起来像了」不构成通过——判据 1/2/3 是数据层，必须先过。
- 「卡片画出来了」不构成通过——判据 11 要求按设置显隐。
- 「用了 `$r`」不构成通过——判据 17 要求字面量清零。
- 「构建通过」不构成通过——判据 19 还要求 WARN 不增加。
- 「上游也没做」不构成不做的理由。上游做了 51 字段、12 浮层、30+ 设置项，全都要做。唯一例外是待办账本第 34–40 项（已明确挂号到别处）。

---

## 七、汇报格式

汇报必须按这五段写，一段不许省：

```
一、改了什么
   - 新建 <文件>（N 行）：<一句话作用>
   - 重写 <文件>（N 行）：<一句话作用>
   - 删除 <文件>
二、为什么这么改
   - <决策> 因为 <上游行为 / SDK 限制 / 已知偏离>
三、什么没改
   - theme/Tokens.ets 未动（举证：git diff 为空 / 文件字节数未变）
   - pages/Index.ets 未动
   - 其余四个 tab 页未动
四、什么没验
   - <明确列出没上机验证的项>
五、待办账本销账
   - 第 N 项：已做，见 <文件:行号>
   - 第 M 项：未做，挂号（原因：<...>）
   覆盖率：<已做数>/52
```

**「覆盖率」必须给分数，不许写「基本完成」。**

---

## 八、只有三条真红线

1. **不许加上游没有的东西**。具体点名：不加「猜你喜欢」这类运营位、不给卡片加入场动画、不加回 `SectionHeader` 那种「更多」按钮、不加卡片阴影（上游 `bookshelfCoverShadow` 默认 false，只有用户开了才画）、不加顶栏返回按钮（书架是顶层 tab，没有上一页）。
2. **不许伪造证据**。截图必须是真上机拍的，行号必须是真 grep 出来的，「已做」必须能指到文件行号。
3. **上游仓只读不 push**。`N:\HarmonyProjects\legado-with-MD3` 只读。

**除这三条外，没有「不许改」的文件名单。** 需要动名单外的文件，写清楚「需要动 `<文件:行号>`，因为上游 `<行为>` 如此」，然后动。唯一该停下来的是另一个会话正在写同一个文件（协调问题，不是权限问题）。

---

## 九、已知会撞的坑

| 坑 | 现象 | 对策 |
| --- | --- | --- |
| Swiper 的 `.index()` 不是双向绑定 | 设了 index 后用户横滑，再设同一个值不生效 | `onChange` 里同步回 `@State selectedGroupIndex`，主动跳页时改同一个字段 |
| Swiper 子组件不是 TabContent | —— | Swiper 的子组件可以是任意组件（与 Tabs 不同，Tabs 必须 TabContent） |
| `LazyForEach` 必须实现 `IDataSource` | 直接传数组编译不过 | 写一个 `BasicDataSource implements IDataSource`，四个方法都要实现 |
| `LazyForEach` 的 keyGenerator 不能用 index | 数据变化后错位 | key 用 `bookUrl` / `groupId` |
| `@State` 里的 Map 变更不触发刷新 | 缓存写了但界面不更新 | 缓存放普通私有字段（见 5.8） |
| `Refresh` 只能包一个滚动容器 | 包两层 Refresh 行为异常 | 只包 Grid/List，顶栏在外面 |
| `Refresh` 内容不足一屏时下拉区域变小 | 空态下拉不了 | 外层 `Column().height('100%')`，Grid `.layoutWeight(1)` |
| `bindSheet` 的 builder 里不能用 `this` 的 `@State` 双向绑定 | 面板内开关不动 | builder 里用 `@Builder` 方法而不是内联箭头函数 |
| `AlertDialog` 里放 TextInput 拿不到值 | 输入读不到 | 用一个 `@State` 字段承载，`onChange` 写回 |
| `Grid.editMode(true)` 与 `onClick` 冲突 | 编辑态点不中 | 编辑态用 `onClick` 切选中，拖拽靠长按（`onItemDragStart` 前需 `editMode(true)`） |
| ArkTS 不支持对象字面量赋给未声明类型的参数 | `arkts-no-untyped-obj-literals` | 先声明显式类型的 `const` 再传（T1 已验证） |
| 构建必须 `danger-full-access` | 否则 EPERM | `sandbox_permissions: "danger-full-access"` |
| 上机前必须排队 | 两把锁互不可见 | `bash scripts/emu.sh who` + 查隔壁 `legado-with-md3-harmonyos/tmp/emulator.lock` |
| `hdc install` 不能用正斜杠绝对路径 | `Error opening file` | 先 `cd` 到 HAP 目录再用相对文件名 |
| 截图不能用 `hdc file recv` | 复用旧文件 | `cd` 到目标目录 + `export MSYS_NO_PATHCONV=1` + 文件名每次换新 |

---

## 附：不做的挂号到别处

| 项 | 挂号到 | 原因 |
| --- | --- | --- |
| 书籍详情页 | T2 5.6 | 已在 T2 任务书里定义 |
| 全局搜索页 | T2 待办第 8 项 | 同上 |
| 书架管理页（1,777 行） | T9（待立项） | 独立页面，规模与本页相当 |
| 导入/导出真实文件读写 | T8 | 依赖 FilePicker 与权限 |
| 书源更新与等待队列 | 后端接入阶段 | 依赖书源与网络 |
| 生物识别解锁 | T8 | 依赖 `@kit.UserAuthenticationKit` |
| 侧栏形态 | T4 | 多端适配 |
| 预测性返回跟手 | **不挂号，永久做不到** | ArkUI 无预测性返回 API |
| 拖拽原位半透明 | **不挂号，永久做不到** | ArkUI 拖拽由系统接管预览 |

---

**本任务书基准**：`legado-with-MD3` HEAD `bba5c64df32bcc9d23ac2b3f2f717b00b0ea01b9`（2026-10-26 03:27:51 +0800）
**取证时间**：2026-11-22 07:40
**上一版（v1，基准阅读器工程 `BookshelfPage.ets` 3,003 行 / `BookshelfLayout` 56 字段）已作废。**
